local mod = get_mod("WeaponSpecialCooldown")
local UIFontSettings = require("scripts/managers/ui/ui_font_settings")
local UIWidget = require("scripts/managers/ui/ui_widget")

local color_defaults = mod.phase_color_defaults
local DIMMED_ACTIVE = { 255, 120, 120, 120 }
local ICON_MATERIAL = "content/ui/materials/icons/weapons/hud/"
-- Horizontal bounds of the painted outlines in the 512-pixel HUD textures (alpha > 64).
local silhouette_bounds = {
	[ICON_MATERIAL .. "chainaxe_p1_m1"] = { 108 / 512, 434 / 512 },
	[ICON_MATERIAL .. "chainaxe_p1_m2"] = { 94 / 512, 418 / 512 },
	[ICON_MATERIAL .. "chainsword_2h_p1_m1"] = { 37 / 512, 477 / 512 },
	[ICON_MATERIAL .. "chainsword_2h_p1_m2"] = { 29 / 512, 484 / 512 },
	[ICON_MATERIAL .. "chainsword_p1_m1"] = { 60 / 512, 455 / 512 },
	[ICON_MATERIAL .. "chainsword_p1_m2"] = { 56 / 512, 458 / 512 },
	[ICON_MATERIAL .. "combataxe_p3_m2"] = { 53 / 512, 459 / 512 },
	[ICON_MATERIAL .. "combataxe_p3_m3"] = { 49 / 512, 462 / 512 },
	[ICON_MATERIAL .. "forcesword_2h_p1_m1"] = { 11 / 512, 496 / 512 },
	[ICON_MATERIAL .. "forcesword_2h_p1_m2"] = { 13 / 512, 496 / 512 },
	[ICON_MATERIAL .. "forcesword_p1_m1"] = { 23 / 512, 484 / 512 },
	[ICON_MATERIAL .. "forcesword_p1_m2"] = { 24 / 512, 484 / 512 },
	[ICON_MATERIAL .. "forcesword_p1_m3"] = { 13 / 512, 478 / 512 },
	[ICON_MATERIAL .. "ogryn_club_p1_m2"] = { 68 / 512, 444 / 512 },
	[ICON_MATERIAL .. "ogryn_club_p1_m3"] = { 70 / 512, 442 / 512 },
	[ICON_MATERIAL .. "ogryn_powermaul_p1_m1"] = { 63 / 512, 449 / 512 },
	[ICON_MATERIAL .. "powermaul_2h_p1_m1"] = { 33 / 512, 483 / 512 },
	[ICON_MATERIAL .. "powermaul_2h_p1_m2"] = { 36 / 512, 480 / 512 },
	[ICON_MATERIAL .. "powermaul_p3_m1"] = { 51 / 512, 458 / 512 },
	[ICON_MATERIAL .. "powersword_2h_p1_m1"] = { 16 / 512, 494 / 512 },
	[ICON_MATERIAL .. "powersword_2h_p1_m2"] = { 18 / 512, 485 / 512 },
	[ICON_MATERIAL .. "powersword_p1_m1"] = { 32 / 512, 467 / 512 },
	[ICON_MATERIAL .. "powersword_p1_m2"] = { 45 / 512, 467 / 512 },
	[ICON_MATERIAL .. "powersword_p2_m1"] = { 64 / 512, 442 / 512 },
	[ICON_MATERIAL .. "powersword_p2_m2"] = { 64 / 512, 445 / 512 },
	[ICON_MATERIAL .. "shotgun_p1_m1"] = { 74 / 512, 448 / 512 },
	[ICON_MATERIAL .. "shotgun_p1_m2"] = { 74 / 512, 440 / 512 },
	[ICON_MATERIAL .. "shotgun_p1_m3"] = { 72 / 512, 448 / 512 },
	[ICON_MATERIAL .. "shotgun_p4_m1"] = { 41 / 512, 472 / 512 },
	[ICON_MATERIAL .. "shotgun_p4_m2"] = { 41 / 512, 471 / 512 },
	[ICON_MATERIAL .. "thunderhammer_2h_p1_m1"] = { 56 / 512, 467 / 512 },
	[ICON_MATERIAL .. "thunderhammer_2h_p1_m2"] = { 51 / 512, 457 / 512 },
}
local DIM_STYLE_ID = "weapon_special_cooldown_dim"
local FILL_STYLE_ID = "weapon_special_cooldown_fill"
local TIMER_STYLE_ID = "weapon_special_cooldown_timer"
local fill_definition = UIWidget.create_definition({
	{
		pass_type = "texture_uv",
		value_id = "icon",
		style_id = DIM_STYLE_ID,
		style = {
			inherit_pass_transform = "icon",
			offset = { 0, 0, 1 },
			scale = { 1, 1 },
		},
	},
	{
		pass_type = "texture_uv",
		value_id = "icon",
		style_id = FILL_STYLE_ID,
		style = {
			inherit_pass_transform = "icon",
			horizontal_alignment = "right",
			offset = { 0, 0, 1 },
			scale = { 1, 1 },
		},
	},
})

local TIMER_WIDTH = 64
local timer_style = table.clone(UIFontSettings.hud_body)
timer_style.font_size = 22
timer_style.inherit_pass_transform = "icon"
timer_style.size = { TIMER_WIDTH }
timer_style.offset = { -TIMER_WIDTH - 8, 0, 3 }
timer_style.offset_scale = { 0, 0 }
timer_style.text_horizontal_alignment = "right"
timer_style.text_vertical_alignment = "center"
local timer_definition = UIWidget.create_definition({
	{
		pass_type = "text",
		value = "",
		value_id = TIMER_STYLE_ID,
		style_id = TIMER_STYLE_ID,
		style = timer_style,
	},
})

local icon_tints = setmetatable({}, { __mode = "k" })

local activation_color, cooldown_color, ready_color, dimmed_cooldown

local function read_color(setting_id)
	local color = mod:get(setting_id)
	if type(color) ~= "table" or type(color[2]) ~= "number" or type(color[3]) ~= "number" or type(color[4]) ~= "number" then
		return color_defaults[setting_id]
	end
	color[1] = 255
	return color
end

local function refresh_colors()
	activation_color = read_color("special_activation_color")
	cooldown_color = read_color("special_cooldown_color")
	ready_color = read_color("special_ready_color")
	dimmed_cooldown = { 255, cooldown_color[2] * 0.5, cooldown_color[3] * 0.5, cooldown_color[4] * 0.5 }
end

refresh_colors()

local function flash_pulse(remaining)
	if not remaining or remaining <= 0 or not mod:get("special_icon_flash") then
		return
	end

	local start = tonumber(mod:get("special_icon_flash_start")) or 2
	if remaining <= start then
		-- Start on a bright peak and pulse three times per second of gameplay.
		return (1 + math.cos((start - remaining) * 6 * math.pi)) * 0.5
	end
end

local function set_color(color, alpha, source, highlight)
	local red, green, blue = source[2], source[3], source[4]
	if highlight > 0 then
		red = math.lerp(red, 255, highlight)
		green = math.lerp(green, 255, highlight)
		blue = math.lerp(blue, 255, highlight)
	end
	if color[1] ~= alpha or color[2] ~= red or color[3] ~= green or color[4] ~= blue then
		color[1], color[2], color[3], color[4] = alpha, red, green, blue
		return true
	end
end

local function attach_passes(icon, definition)
	local fragment = UIWidget.init(icon.name, definition)
	for _, pass in ipairs(fragment.passes) do
		icon.passes[#icon.passes + 1] = pass
		icon.style[pass.style_id] = fragment.style[pass.style_id]
	end
	icon.dirty = true
	return fragment
end

local function detach_passes(icon, fragment, renderer)
	if not fragment then
		return
	end

	UIWidget.destroy(renderer, fragment)
	for _, pass in ipairs(fragment.passes) do
		local index = table.index_of(icon.passes, pass)
		if index > 0 then
			table.remove(icon.passes, index)
		end
		icon.style[pass.style_id] = nil
	end
	icon.dirty = true
end

local function clear_icon(icon, state)
	detach_passes(icon, state.fill, state.renderer)
	detach_passes(icon, state.timer, state.renderer)
	icon.content[TIMER_STYLE_ID] = nil
	icon_tints[icon] = nil
	icon.dirty = true
end

local function clear_tints()
	for icon, state in pairs(icon_tints) do
		clear_icon(icon, state)
	end
end

local function update_readout(icon, state, readout, remaining, color, left_edge)
	if remaining and remaining > 0 then
		readout = string.format("%.1f", math.ceil(remaining * 10) / 10)
	end
	if not readout then
		if state.timer then
			detach_passes(icon, state.timer, state.renderer)
			state.timer = nil
			icon.content[TIMER_STYLE_ID] = nil
		end
		return
	end

	state.timer = state.timer or attach_passes(icon, timer_definition)
	local timer = icon.style[TIMER_STYLE_ID]
	local text = tostring(readout)
	if icon.content[TIMER_STYLE_ID] ~= text or timer.text_color ~= color or timer.offset_scale[1] ~= left_edge then
		icon.content[TIMER_STYLE_ID] = text
		timer.text_color = color
		timer.offset_scale[1] = left_edge
		icon.dirty = true
	end
end

mod:hook("HudElementPlayerWeapon", "_draw_widgets", function(func, tile, dt, t, input_service, ui_renderer, ...)
	local mode = mod:get("special_cooldown_style")
	if mode == "off" or not tile:is_weapon() then
		return func(tile, dt, t, input_service, ui_renderer, ...)
	end

	local icon = tile._widgets_by_name.icon
	local style = icon and icon.style.icon
	if not style then
		return func(tile, dt, t, input_service, ui_renderer, ...)
	end

	local remaining, fraction, phase, readout = mod.weapon_special_status(tile._parent:player_extensions(), tile:slot_name())
	local state = icon_tints[icon]
	if not fraction or style.visible == false then
		if state then
			clear_icon(icon, state)
		end
		return func(tile, dt, t, input_service, ui_renderer, ...)
	end

	if not state then
		state = { color = {}, renderer = ui_renderer }
		icon_tints[icon] = state
	end
	local native_color = style.color
	local active = phase == "active"
	local cooling = phase == "cooldown"
	local base_color = active and DIMMED_ACTIVE or cooling and dimmed_cooldown or ready_color
	local base_opacity = cooling and 0.62 or 0.35
	local fill_color = active and activation_color or cooling and cooldown_color or ready_color
	local split = fraction > 0 and fraction < 1
	local full = fraction == 1
	local pulse = flash_pulse(remaining)
	-- Keep untimed ready and armed states distinct even when their colors match.
	local ready_opacity = phase == "ready" and not remaining and 0.65 or 1
	local opacity = pulse and math.lerp(0.45, 1, pulse) or ready_opacity
	local highlight = (pulse or 0) * 0.45
	local fill_alpha = native_color[1] * opacity
	local base_alpha = native_color[1] * math.lerp(base_opacity * opacity, 1, highlight)
	local tint = state.color

	-- In the split state, keep the stock pass's transform without drawing a second silhouette over the slices.
	if set_color(tint, split and 0 or full and fill_alpha or base_alpha, full and fill_color or base_color, highlight) then
		icon.dirty = true
	end

	local bounds = silhouette_bounds[icon.content.icon]
	if split then
		state.fill = state.fill or attach_passes(icon, fill_definition)

		local dim_style = icon.style[DIM_STYLE_ID]
		local fill_style = icon.style[FILL_STYLE_ID]
		dim_style.material_values = style.material_values
		fill_style.material_values = style.material_values
		local dim_changed = set_color(dim_style.color, base_alpha, base_color, highlight)
		local fill_changed = set_color(fill_style.color, fill_alpha, fill_color, highlight)
		local cut = 1 - fraction
		if bounds then
			cut = math.lerp(bounds[1], bounds[2], cut)
		end
		if fill_style.uvs[1][1] ~= cut or dim_changed or fill_changed then
			-- Move the split across the painted silhouette, using the same cut for geometry and UVs.
			dim_style.scale[1] = cut
			dim_style.uvs[2][1] = cut
			fill_style.scale[1] = 1 - cut
			fill_style.uvs[1][1] = cut
			icon.dirty = true
		end
	else
		detach_passes(icon, state.fill, state.renderer)
		state.fill = nil
	end
	local numeric = mode == "numeric"
	update_readout(icon, state, numeric and readout, numeric and remaining, fill_color, bounds and bounds[1] or 0)

	-- Override only this retained draw so the stock icon animations can still update its style.
	style.color = tint
	func(tile, dt, t, input_service, ui_renderer, ...)
	style.color = native_color
end)

mod:hook_safe("HudElementPlayerWeapon", "destroy", function(tile)
	local icon = tile._widgets_by_name.icon
	if icon then
		icon_tints[icon] = nil
	end
end)

function mod.on_setting_changed(setting_id)
	if setting_id == "special_cooldown_style" or setting_id == "show_additional_specials" then
		clear_tints()
	elseif color_defaults[setting_id] then
		refresh_colors()
	end
end

mod.on_disabled = clear_tints
mod.on_unload = clear_tints
