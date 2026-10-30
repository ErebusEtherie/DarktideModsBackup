-- Shared native button styling and terminal-panel construction.
-- Labels, widget ids, layout and decorative passes belong to each view.
local UI = {}

-- Release a widget's renderer-owned material and retained drawing state using
-- the renderer that created it. Callers keep ownership and container cleanup.
local function release_widget(widget_api, ui_renderer, widget, hide)
	if type(widget) ~= "table" then return false end
	if hide and type(widget.content) == "table" then widget.content.visible = false end
	if not ui_renderer or type(widget_api) ~= "table"
			or type(widget_api.destroy) ~= "function" then
		return false
	end
	return pcall(widget_api.destroy, ui_renderer, widget)
end

function UI.destroy_widget(widget_api, ui_renderer, widget)
	return release_widget(widget_api, ui_renderer, widget, true)
end

-- Release renderer-owned materials while leaving the owner's widget list intact.
-- This is for reload boundaries where the UI owner survives the mod instance.
function UI.release_widgets(widget_api, ui_renderer, widgets)
	if type(widgets) ~= "table" then return end
	for i = #widgets, 1, -1 do
		release_widget(widget_api, ui_renderer, widgets[i], false)
	end
end

function UI.destroy_widgets(widget_api, ui_renderer, widgets)
	if type(widgets) ~= "table" then return end
	for i = #widgets, 1, -1 do
		release_widget(widget_api, ui_renderer, widgets[i], true)
		widgets[i] = nil
	end
end

-- Callers choose their missing-resolution policy. Stats requires a live
-- inverse scale; Loadout can use unscaled dimensions until it is available.
function UI.design_size(fallback_width, fallback_height, fallback_inverse)
	local lookup = rawget(_G, "RESOLUTION_LOOKUP") or {}
	local inverse = tonumber(lookup.inverse_scale) or fallback_inverse
	if not inverse or inverse <= 0 then return fallback_width, fallback_height end
	local width, height = tonumber(lookup.width), tonumber(lookup.height)
	return width and width * inverse or fallback_width,
		height and height * inverse or fallback_height
end

function UI.clamp_rect(x, y, width, height, screen_width, screen_height, margin)
	return math.max(margin, math.min(x, screen_width - width - margin)),
		math.max(margin, math.min(y, screen_height - height - margin))
end

local function control_color(content, normal, hovered, disabled, selected)
	local hotspot = content.hotspot or {}
	if hotspot.disabled then return disabled end
	if hotspot.is_selected and selected then return selected end
	return (hotspot.is_hover or hotspot.is_focused or hotspot.is_selected) and hovered or normal
end

-- Theme both native button families through the same path. Keep all materials,
-- visibility and callbacks, including native text/gamepad handling.
function UI.button_passes(template, theme, use_native)
	local passes = table.clone(template)
	if not theme then return passes end
	local colors = theme.ui_colors()
	for i, pass in ipairs(passes) do
		-- terminal_basic renders a tint at about a third of its brightness, so a
		-- palette color only shows as chosen on a flat fill inside the ornate frame.
		if pass.style_id == "background" and pass.value == "content/ui/materials/backgrounds/terminal_basic" then
			table.insert(passes, i + 1, {pass_type = "rect", style_id = "ground", style = {
				horizontal_alignment = "center", vertical_alignment = "center",
				size_addition = {-24, -14}, offset = {0, 0, 1}, color = {0, 0, 0, 0},
			}})
			break
		end
	end
	for _, pass in ipairs(passes) do
		local style, id, pass_type = pass.style, pass.style_id, pass.pass_type
		local original_change = pass.change_function
		if style and pass_type ~= "hotspot" then
			local key = pass_type == "text" and "text_color" or "color"
			local original_color = theme.copy_color(style[key] or {255, 255, 255, 255})
			pass.change_function = function(content, current_style, ...)
				if original_change then original_change(content, current_style, ...) end
				if use_native and use_native() then
					if not original_change then
						current_style[key] = current_style[key] or {}
						theme.copy_color(original_color, current_style[key])
					end
					return
				end
				local color
				if pass_type == "text" then
					color = control_color(content, colors.value, colors.value, colors.muted)
				elseif id == "background" or id == "ground" then
					color = control_color(content, colors.button_ground, colors.button_ground_hover,
						colors.button_ground_disabled, colors.button_ground_selected)
				elseif id == "background_gradient" then color = colors.panel_gradient
				elseif id == "outer_shadow" then color = colors.drop_shadow
				elseif id == "frame" or id == "corner" then
					-- These thin inner outlines sit under the ornate outer frame.
					-- Panel-strength borders make a second, glaring rectangle.
					color = theme.opacity(control_color(content, colors.frame, colors.corner_selected, colors.muted),
						id == "frame" and 0.35 or 0.6)
				elseif pass_type == "rect" then color = colors.button_ground_disabled
				-- The primary-button material already contains its gold coloring.
				else color = colors.white end
				current_style[key] = current_style[key] or {}
				theme.copy_color(color, current_style[key])
			end
		end
	end
	return passes
end

function UI.primary_button_passes(font_size, theme, use_native)
	local templates = require("scripts/ui/pass_templates/button_pass_templates")
	local passes = UI.button_passes(templates.default_button, theme, use_native)
	for _, pass in ipairs(passes) do
		if pass.pass_type == "text" and pass.style then
			pass.style.font_size = font_size or 16
			pass.style.offset = {0, 0, 4}
		elseif pass.style and (pass.style_id == "background_gradient"
				or pass.style_id == "frame" or pass.style_id == "corner") then
			-- Inset the stock 347x76 face for the What mods' compact controls.
			pass.style.size_addition = {-28, -18}
		end
	end
	return passes
end

local function scaled_alpha(color, opacity)
	local fraction = opacity / 100
	local scaled = {}
	for key, value in pairs(color) do scaled[key] = value end
	scaled[1] = math.floor((color[1] or 255) * fraction + 0.5)
	if color._what_theme_owner then
		scaled._what_theme_factor = (color._what_theme_factor or 1) * fraction
		scaled._what_theme_base_alpha = scaled[1]
	end
	return scaled
end

local function texture_pass(material, width, height, x, y, z, color, scale)
	return {
		pass_type = "texture", value = material,
		style = {
			horizontal_alignment = "left", vertical_alignment = "top",
			scale_to_material = scale or nil,
			strict_lifetime = not scale,
			offset = {x, y, z}, size = {width, height},
			color = color, default_color = color, disabled_color = color, hover_color = color,
		},
	}
end

function UI.terminal_panel_passes(width, height, options)
	local opacity = math.max(0, math.min(100, tonumber(options.opacity) or 100))
	return {
		{pass_type = "rect", style = {
			horizontal_alignment = "left", vertical_alignment = "top",
			color = scaled_alpha(options.backdrop_color, opacity),
			offset = {0, 0, 0}, size = {width, height},
		}},
		texture_pass("content/ui/materials/backgrounds/terminal_basic",
			width - 4, height - 4, 2, 2, 1, scaled_alpha(options.panel_color, opacity), true),
		texture_pass("content/ui/materials/gradients/gradient_vertical",
			width - 4, height - 4, 2, 2, 2, scaled_alpha(options.gradient_color, opacity), false),
		texture_pass("content/ui/materials/frames/frame_tile_2px",
			width, height, 0, 0, 5, options.frame_color, true),
	}
end

return UI
