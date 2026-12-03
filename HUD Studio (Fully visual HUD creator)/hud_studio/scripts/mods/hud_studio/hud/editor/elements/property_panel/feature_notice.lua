
local mod = get_mod("hud_studio")

if mod.hud_studio_property_feature_notice then
	return mod.hud_studio_property_feature_notice
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")

local search_glyph = mod.dl.icons.icons.magnifying_glass

---@alias FeatureNoticePanel "properties"|"blocks"

---@class FeatureNotice
---@field id string                 persisted once dismissed: never reuse or rename
---@field panel FeatureNoticePanel   which panel's body it covers
---@field title string
---@field lines string[]|nil        body text, one fitted line each
---@field content_height number|nil the height `draw` fills, under the lines
---@field draw (fun(d: Draw, x: number, y: number, z: number, w: number))|nil  anything else: icons, form controls

---@type FeatureNotice[]
local NOTICES = {
	{
		id = "blocks_panel_profiles",
		panel = "blocks",
		title = "Profiles",
		lines = {
			"- Switch entire HUD setups in one click",
			"- Define and auto-pick a profile per-class",
			"- Work is saved per-profile, nothing shared",
			"- Create a profile at the top of this window",
		},
	},
	{
		id = "blocks_panel_row_tag",
		panel = "blocks",
		title = "Row Tagging",
		lines = {
			"- Rows can be color & icon coded",
			"- Right click a row, menu at the bottom",
			"- Color: shows as a strip on the left edge",
			"- Glyph: shows an icon before the name",
		},
	},
	{
		id = "guides",
		panel = "properties",
		title = "Guide Lines + Snap to Guides",
		lines = {
			"- Block grids are gone",
			"- In the Blocks Tree, click the grid icon",
			"- Define guide lines there and/or generate a grid",
			"- Guides are draggable. Hold Shift to snap to guides.",
		},
	},
	{
		id = "properties_single_click",
		panel = "properties",
		title = "Single-click Canvas Deselect",
		lines = {
			"- Single clicks on canvas deselect blocks and nodes",
			"- On by default, switch back in mod settings",
		},
	},
	{
		id = "blocks_panel_compact_rows",
		panel = "blocks",
		title = "Compact Rows",
		lines = {
			"- Switch back in the mod settings",
			"- Rows get smaller",
			"- Swatches slightly bigger",
		},
	},
	{
		id = "blocks_panel_stub",
		panel = "blocks",
		title = "Share your HUD!",
		lines = {
			"Look for the  button in the toolbar!",
			"- Export everything as 1 file",
			"- Import it in the same place",
			"- Audio & images are included",
		},
	},

	{
		id = "export_tab_gone",
		panel = "properties",
		title = "Export Tab Moved",
		lines = {
			"For modders:",
			"- Export tab form now lives in Block Library Edit",
			"- For new blocks, change workspace & save with toolbar",
			"- Click 'Block Library' button to open full edit form",
			"- and more!",
		},
	},
	{
		id = "cb_dictionary",
		panel = "properties",
		title = search_glyph .. " Condition Builder Dictionary",
		lines = {
			"Static fields in the Condition Builder now have a " .. search_glyph .. " Search",
			"",
			"This is a lookup for IDs of: ",

			"- Current equipment",
			"- All abilities",
			"- All weapons",
			"- All blitzes",
			"- and more!",
			"",
			"This makes it easy to create conditions which reference \nspecific items in the game.",
		},
	},
	{
		id = "text_chain_revamp",
		panel = "properties",
		title = "Text Chain Overhaul",
		lines = {
			"New features! New UI!",
			"",
			"You can now choose (per-segment):",
			"- Color and Size",
			"- Prefix, Suffix, Separator",
			"- Visibility control",
			"- Re-ordering",
			"- MUCH nicer UI",
		},
	},
	{
		id = "threshold_revamp",
		panel = "properties",
		title = "Threshold Designer Overhaul",
		lines = {
			"New features! New UI!",
			"",
			"You can now:",
			"- Make colors transition as a gradient",
			"- Make colors transition smoothly",
			"- MUCH nicer UI",
			"",
			"To try it out, edit any node's color in Threshold mode",
		},
	},
}

local SEEN_KEY = "feature_notices_seen"
local TITLE_H = C.PANEL.TITLE_H
local PAD = C.PANEL.PAD

local Z_LIFT = 15
local DIM = { 250, 30, 30, 30 }
local TEXT = { 255, 225, 225, 225 }
local HEADING_H, LINE_H, GAP, BUTTON_W, BUTTON_H = 24, 22, 8, 80, 22

---@type table<string, boolean>
local _seen = mod:get(SEEN_KEY) or {}

---@param target FeatureNoticePanel
---@return FeatureNotice|nil
local function first_unseen(target)
	for index = 1, #NOTICES do
		local notice = NOTICES[index]
		if notice.panel == target and not _seen[notice.id] then
			return NOTICES[index]
		end
	end
end

local FeatureNotice = {}

function FeatureNotice.draw(d, target, panel, height, z)
	local notice = first_unseen(target)
	if not notice then
		return
	end
	local lines = notice.lines or {}
	local content_height = notice.draw and (notice.content_height or 0) + GAP or 0
	local total_h = HEADING_H + #lines * LINE_H + content_height + GAP + BUTTON_H

	local body_y, body_h = panel.y + TITLE_H, math.max(height - TITLE_H, total_h + PAD * 2)
	z = z + Z_LIFT
	d:rect(panel.x, body_y, z, panel.w, body_h, DIM)

	CursorState.claim(d, notice, d:in_rect(panel.x, body_y, panel.w, body_h), z)

	local inner_x, inner_w = panel.x + PAD, panel.w - PAD * 2
	local lines_x, lines_w = panel.x + (panel.w * 0.2), panel.w * 0.6
	local cursor_y = body_y + (body_h - total_h) / 2

	d:text_center_fit(notice.title, 16, inner_x, cursor_y, z + 1, inner_w, HEADING_H, TEXT)
	cursor_y = cursor_y + HEADING_H + 6
	for index = 1, #lines do
		d:text_left_fit(lines[index], 13, lines_x, cursor_y, z + 1, lines_w, LINE_H, TEXT)
		cursor_y = cursor_y + LINE_H
	end
	if notice.draw then
		notice.draw(d, inner_x, cursor_y + GAP, z + 1, inner_w)
		cursor_y = cursor_y + content_height
	end

	cursor_y = cursor_y + 20

	local button_x = panel.x + (panel.w - (BUTTON_W * 2)) / 2
	local c = Button.draw(
		d,
		SEEN_KEY .. target .. "_idc",
		button_x + BUTTON_W + 6,
		cursor_y + GAP,
		z,
		BUTTON_W,
		BUTTON_H,
		"I don't care..."
	)
	local cc = Button.draw(d, SEEN_KEY .. target .. "_c", button_x, cursor_y + GAP, z, BUTTON_W, BUTTON_H, "Cool!")
	if c or cc then
		_seen[notice.id] = true
		mod:set(SEEN_KEY, _seen, false)
	end
end

mod.hud_studio_property_feature_notice = FeatureNotice

return FeatureNotice
