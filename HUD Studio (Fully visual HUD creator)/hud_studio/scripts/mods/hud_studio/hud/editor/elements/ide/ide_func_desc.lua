
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_func_desc_component then
	return mod.hud_studio_ide_func_desc_component
end

local Singleton = mod:core(mod.hud_studio_layout_singleton, "hud/editor/elements/layout/singleton")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local IdeRichText = mod:core(mod.hud_studio_ide_rich_text_component, "hud/editor/elements/ide/ide_rich_text")

local PROSE = {
	style = mod:localize("ide_prose_style"),
	visible = mod:localize("ide_prose_visible"),
	script = function(hz)
		return mod:localize("ide_prose_script", hz)
	end,
	value = mod:localize("ide_prose_value"),

	threshold = mod:localize("ide_prose_threshold"),
	condition = mod:localize("ide_prose_condition"),
	when = "Compute this event's trigger condition",
}

local RETURN_DESCRIPTION = {
	text = mod:localize("ide_return_text"),
	color = "{ a, r, g, b } 0..255",
	size = "{ w, h }",
	size_delta = mod:localize("ide_return_size_delta"),
	shift = "{ shift_x, shift_y }",

	current = mod:localize("ide_return_current"),
	max = mod:localize("ide_return_max"),
}

local RETURN_TYPES = {
	visible = "boolean",

	script = "nil",
	fill_material = "string",
	bg_material = "string",
	text = "string|number",
	color = "number[]",
	font_size = "number",
	size = "number[]",
	size_delta = "number[]",
	shadow = "boolean",
	shift = "number[]",
	opacity = "number",

	current = "number",
	max = "number",

	when = "any",
	bg_color = "number[]",
	fill_shadow_color = "number[]",
	ghost_color = "number[]",
	orientation = "string",
	rotation = "number",
	segment_gap = "number",
	segments = "number",
	offset = "number[]",
	outline_color = "number[]",
}

local FONT_SIZE = 14
local FONT = "arial"
local LINE_H = 14 
local RET_GAP = 4 
local TOP_PAD = 4
local COMMENT = "--- "
local RETURN_COLOR = { 255, 130, 175, 140 }

---@return string font, number size
local function face()
	return TextMetrics.code_face(FONT, FONT_SIZE)
end

---@param rows string[]
local function wrap_measured(ui_renderer, text, max_w, rows)
	local count = 0
	local line = ""
	local font, size = face()
	for word in tostring(text):gmatch("%S+") do
		local candidate = (line == "") and word or (line .. " " .. word)
		if line ~= "" and TextMetrics.measure(ui_renderer, candidate, false, size, font) > max_w then
			count = count + 1
			rows[count] = COMMENT .. line
			line = word
		else
			line = candidate
		end
	end
	count = count + 1
	rows[count] = COMMENT .. line
	Singleton.trim(rows, count)
end

local FuncDesc = {}

local function subject(target)
	local key = (target and target.block_level) and "ide_prose_block_subject" or "ide_prose_node_subject"
	return mod:localize(key)
end

local function carrier_phrase(target)
	return subject(target) .. string.lower(target.segments[1])
end

---@param model FuncDescModel
---@return string|nil
local function rate_label(model)
	local block = model.block
	if not (block and block.rate_of) then
		return nil
	end
	local tier, hz = block:rate_of(model.node)
	if not tier then
		return nil
	end
	local rate = hz == math.huge and "every frame" or hz
	return rate
end

local function resolve(model)
	local rv = model.rv
	local target = model.target

	if target and target.condition_slot then
		return PROSE.condition .. " Gates " .. carrier_phrase(target) .. ".", "", "any"
	end

	if target and target.threshold_slot then
		return PROSE.threshold .. " Feeds " .. carrier_phrase(target) .. ".", RETURN_DESCRIPTION[rv], RETURN_TYPES[rv]
	end

	if rv == "style" then
		local fields_class = model.node_type and model.node_type.fields_class
		return PROSE.style, fields_class and mod:localize("ide_return_style"), fields_class or "table"
	end

	if rv == "visible" then
		return PROSE.visible, nil, "boolean"
	end

	if rv == "script" then
		return PROSE.script(rate_label(model)), nil, "nil"
	end

	local type_descriptions = model.node_type and model.node_type.return_descriptions
	local description = (type_descriptions and type_descriptions[rv]) or RETURN_DESCRIPTION[rv]

	if rv == "when" then
		return PROSE.when, description, RETURN_TYPES[rv]
	end

	return PROSE.value .. subject(target) .. tostring(rv) .. " value", description, RETURN_TYPES[rv]
end

---@type FuncDescLayout
local L = Singleton.rect()
L.lines = {}
L.text = Singleton.rect()
L.ret = Singleton.rect()

function FuncDesc.prepare(model, x, y, w, ui_renderer)
	local prose, ret_text, ret_type = resolve(model)
	ret_text = ret_text or ""

	if prose ~= L.prose or w ~= L.w then
		wrap_measured(ui_renderer, prose, w, L.lines)
		L.prose = prose
	end
	if ret_type ~= L.ret_type or ret_text ~= L.ret_text then
		L.ret_type, L.ret_text = ret_type, ret_text
		L.ret_line = ret_type
				and ret_type ~= ""
				and IdeRichText.format_string(COMMENT .. "@return " .. ret_type .. " " .. ret_text)
			or nil
	end

	local text = Singleton.set(L.text, x, y + TOP_PAD, w, #L.lines * LINE_H)
	local ret = Singleton.set(L.ret, x, text.y + text.h + RET_GAP, w, LINE_H)
	local bottom = L.ret_line and (ret.y + ret.h) or (text.y + text.h)
	return Singleton.set(L, x, y, w, bottom - y)
end

function FuncDesc.draw(d, lay, z, window)
	local window_bottom = window.y + window.h
	local text = lay.text
	local font, size = face()
	for i = 1, #lay.lines do
		local line_y = text.y + (i - 1) * LINE_H
		if line_y >= window.y and line_y + LINE_H <= window_bottom then
			d:text_left(
				lay.lines[i],
				size,
				text.x,
				line_y,
				z + 1,
				text.w,
				LINE_H,
				IdeRichText.colors.COMMENT,
				font
			)
		end
	end

	local ret = lay.ret
	if lay.ret_line and ret.y >= window.y and ret.y + ret.h <= window_bottom then
		d:text_left(lay.ret_line, size, ret.x, ret.y, z + 1, ret.w, LINE_H, RETURN_COLOR, font)
	end
end

mod.hud_studio_ide_func_desc_component = FuncDesc

return FuncDesc
