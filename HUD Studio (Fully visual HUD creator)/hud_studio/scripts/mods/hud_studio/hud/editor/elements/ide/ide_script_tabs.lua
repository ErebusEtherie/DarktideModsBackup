
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_script_tabs_component then
	return mod.hud_studio_ide_script_tabs_component
end

local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local Layout = mod:core(mod.hud_studio_ide_script_tabs_layout, "hud/editor/elements/ide/ide_script_tabs_layout")

local FONT_SIZE = Layout.FONT_SIZE
local DOUBLE_CLICK_S = 0.4
local CLOSE_LABEL = "x"

local COLOR = {
	TAB = { 255, 33, 37, 43 },
	TAB_HOVER = { 255, 50, 56, 66 },
	TAB_TEXT = { 125, 255, 255, 255 },
	ACTIVE = { 255, 40, 44, 52 }, 
	ACTIVE_TEXT = { 255, 255, 255, 255 },
	ACTIVE_BORDER = { 255, 255, 255, 255 },
	CRUMB_TEXT = { 125, 255, 255, 255 },
	VR = { 255, 24, 26, 31 },
}

local PREVIEW_COLOR = {
	TAB = { 255, 33, 37, 43 },
	TAB_HOVER = { 255, 50, 56, 66 },
	TAB_TEXT = { 125, 255, 255, 255 },
	ACTIVE = { 255, 40, 44, 52 }, 
	ACTIVE_TEXT = { 220, 255, 255, 255 },
	ACTIVE_BORDER = { 75, 255, 255, 255 },
}

local ScriptTabs = {}

local TAB_IDS, CLOSE_IDS = {}, {}
local function slot_id(ids, prefix, i)
	local id = ids[i]
	if not id then
		id = prefix .. i
		ids[i] = id
	end
	return id
end

local _last_tab, _last_t = nil, 0

---@alias IdeScriptTabAction "pick" | "pin" | "close"

---@param d Draw
---@param lay IdeScriptTabsLayout
---@param z number
---@return IdeScriptTab|nil tab  the tab pressed this frame
---@return IdeScriptTabAction|nil action
function ScriptTabs.draw(d, lay, z)
	local row, crumb = lay.row, lay.crumb
	d:rect(row.x, row.y, z, row.w, row.h, COLOR.TAB)
	d:rect(crumb.x, crumb.y, z, crumb.w, crumb.h, COLOR.ACTIVE)
	d:text_left(
		lay.crumb_text,
		FONT_SIZE,
		crumb.x + Layout.PAD,
		crumb.y,
		z + 1,
		crumb.w - Layout.PAD * 2,
		crumb.h,
		COLOR.CRUMB_TEXT,
		TextMetrics.FONT
	)

	local picked, action = nil, nil
	for i = 1, #lay.list do
		local tab = lay.list[i]
		local r, close = lay.tabs[i], lay.closes[i]
		local is_active = i == lay.active

		local close_hovered, _, _, close_pressed = CursorState.test(
			d,
			slot_id(CLOSE_IDS, "ide_script_tab_close/", i),
			close.x,
			close.y,
			close.w,
			close.h,
			z + 1
		)
		local hovered, _, _, pressed =
			CursorState.test(d, slot_id(TAB_IDS, "ide_script_tab/", i), r.x, r.y, r.w, r.h, z)
		hovered = hovered or close_hovered

		if close_pressed or (hovered and d.middle_pressed) then
			picked, action = tab, "close"
		elseif pressed then
			local now = d.t or 0
			local is_double = _last_tab == tab and (now - _last_t) <= DOUBLE_CLICK_S
			_last_tab, _last_t = tab, now
			picked, action = tab, is_double and "pin" or "pick"
		end

		local style = tab.pinned and COLOR or PREVIEW_COLOR
		if is_active then
			d:rect(r.x, r.y, z + 1, r.w, r.h, style.ACTIVE)
			d:rect(r.x, r.y + r.h - 1, z + 2, r.w, 1, style.ACTIVE_BORDER)
		elseif hovered then
			d:rect(r.x, r.y, z + 2, r.w, r.h, style.TAB_HOVER)
		elseif not tab.pinned then

			d:rect(r.x, r.y, z + 1, r.w, r.h, style.TAB)
		end

		local color = is_active and style.ACTIVE_TEXT or style.TAB_TEXT
		local label = lay.labels[i]

		d:text_left(
			label,
			FONT_SIZE,
			r.x + Layout.PAD,
			r.y,
			z + 5,
			close.x - r.x - Layout.PAD,
			r.h,
			color,
			TextMetrics.FONT
		)
		if is_active or hovered then
			d:text_center(
				CLOSE_LABEL,
				FONT_SIZE,
				close.x,
				close.y,
				z + 5,
				close.w,
				close.h,
				close_hovered and style.ACTIVE_TEXT or color
			)
		end
		if hovered and not close_hovered and label ~= lay.texts[i] then
			Tooltip.draw(d, lay.texts[i])
		end

		d:rect(r.x + r.w, r.y, z + 10, 1, r.h, COLOR.VR)
	end

	return picked, action
end

mod.hud_studio_ide_script_tabs_component = ScriptTabs

return ScriptTabs
