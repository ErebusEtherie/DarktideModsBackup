-- Shared native tooltip construction and text layout for the What mods.
-- Content, caching, hover detection and positioning stay with the owning mod.
local Tooltips = {
	API_VERSION = 2,
	FONT_SCALE = 0.75,
	TOP_PADDING = 14,
	BOTTOM_PADDING = 20,
	TITLE_GAP = 10,
}

local FRAME_ROLES = {
	background = "panel_dark", background_gradient = "panel_gradient",
	outer_shadow = "drop_shadow", frame = "frame", corner = "corner",
}

local function copy_color(color)
	local result = {}
	for key, value in pairs(color) do result[key] = value end
	return result
end

-- Keep the native frame materials, with live color roles from the owning mod.
-- text_color remains supported for callers without a complete UI palette.
function Tooltips.create(name, extend_definition, text_color, ui_colors)
	local UIWidget = require("scripts/managers/ui/ui_widget")
	local definitions = require("scripts/ui/views/talent_builder_view/talent_builder_view_definitions")
	local source = definitions.widget_definitions and definitions.widget_definitions.tooltip
	local scenegraph = definitions.overlay_scenegraph_definition
	local native_size = scenegraph and scenegraph.tooltip and scenegraph.tooltip.size
	if type(source) ~= "table" or type(native_size) ~= "table" then return nil end

	local definition = table.clone(source)
	definition.scenegraph_id = "screen"
	definition.size = {native_size[1], 0}
	if extend_definition then extend_definition(UIWidget, definition) end
	local widget = UIWidget.init(name, definition)
	-- Extension passes receive the same initialization and font scaling.
	for _, pass in ipairs(widget.passes) do
		local style = widget.style[pass.style_id]
		if pass.pass_type == "text" then
			widget.content[pass.value_id] = ""
			style.font_size = style.font_size * Tooltips.FONT_SCALE
			if text_color and (pass.value_id == "description" or pass.value_id == "talent_type_title") then
				style.text_color = copy_color(text_color)
			elseif ui_colors and pass.value_id == "title" then
				style.text_color = copy_color(ui_colors.terminal_title)
			end
		elseif ui_colors then
			local role = FRAME_ROLES[pass.style_id] or (pass.pass_type == "rect" and "shadow")
			if role then style.color = copy_color(ui_colors[role]) end
		end
	end
	widget.content.visible = false
	widget.offset = {0, 0, 0}
	return widget, native_size[1]
end

function Tooltips.text_height(ui_renderer, widget, id, width, value)
	local style = widget.style[id]
	if not style then return 0 end
	if value == nil then value = widget.content[id] end
	if value == nil or value == "" then return 0 end
	local Text = require("scripts/utilities/ui/text")
	local addition = style.size_addition and style.size_addition[1] or 0
	-- Initialized styles include the engine's line spacing and shadow defaults.
	return math.ceil(Text.text_height(ui_renderer, value, style, {width + addition, 20}, true))
end

function Tooltips.layout_text(widget, ui_renderer, ids, width, safe_measurement)
	local y = Tooltips.TOP_PADDING
	for _, id in ipairs(ids) do
		local style = widget.style[id]
		if style then
			local height
			if safe_measurement then
				local ok, measured = pcall(Tooltips.text_height, ui_renderer, widget, id, width)
				height = ok and type(measured) == "number" and measured or 0
			else
				height = Tooltips.text_height(ui_renderer, widget, id, width)
			end
			style.offset[2] = y
			style.size[2] = height
			y = y + height + (id == "title" and Tooltips.TITLE_GAP or 0)
		end
	end
	return y
end

function Tooltips.finish(widget, width, y)
	local height = y + Tooltips.BOTTOM_PADDING
	if type(widget.content.size) == "table" then
		widget.content.size[1] = width
		widget.content.size[2] = height
	end
	widget.dirty = true
	return width, height
end

return Tooltips
