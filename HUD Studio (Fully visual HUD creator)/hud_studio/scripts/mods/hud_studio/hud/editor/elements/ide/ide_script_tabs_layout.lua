
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_script_tabs_layout then
	return mod.hud_studio_ide_script_tabs_layout
end

local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local Singleton = mod:core(mod.hud_studio_layout_singleton, "hud/editor/elements/layout/singleton")
local NodeRow = mod:core(mod.hud_studio_node_row_component, "hud/editor/elements/row/node_row")
local ScriptList = mod:core(mod.hud_studio_ide_script_list_component, "hud/editor/elements/ide/ide_script_list")
local IdeTarget = mod:core(mod.hud_studio_ide_target_component, "hud/editor/elements/ide/ide_target")

local rect, set, at, trim = Singleton.rect, Singleton.set, Singleton.at, Singleton.trim

local TAB_H = ScriptList.HEADER_H 
local CRUMB_H = 20
local FONT_SIZE = 12
local PAD = 10 
local CLOSE_W = 14
local CLOSE_GAP = 4 
local CHROME_W = PAD * 2 + CLOSE_GAP + CLOSE_W 
local LABEL_FALLBACK_W = 80 
local SEPARATOR = "  >  "
local OWNER_MAX_CHARS = 9

---@param target IdeTarget
---@return string full, string short  `short` capped at OWNER_MAX_CHARS
local function owner(target)
	local full = target.node and NodeRow.label(target.node)
		or (target.block and (target.block.label or target.block.name))
		or (target.workspace_function and IdeTarget.function_owner_label(target))
		or "?"
	if #full <= OWNER_MAX_CHARS then
		return full, full
	end
	return full, full:sub(1, OWNER_MAX_CHARS - 3) .. "..."
end

---@class IdeScriptTabsModel
---@field tabs IdeScriptTab[]  see IdeScriptTabsController.tabs
---@field ide IdeTarget        the open target
---@field block Block|nil    nil for a workspace function
---@field node Node|nil
---@field segments string[]    the open target's path (IdeTargetDesc.segments)

---@class IdeScriptTabsLayout
---@field row Rect          the tab row
---@field crumb Rect        the breadcrumb row
---@field crumb_text string "block_1 > text_1 > Visible > Conditions > Row 1 > Lhs", cut to fit
---@field list IdeScriptTab[]
---@field tabs Rect[]       one per `list` entry
---@field closes Rect[]     each tab's close button
---@field labels string[]   each tab's label, its owner cut to OWNER_MAX_CHARS
---@field texts string[]    each tab's label uncut: "<block or node label>: <path>"
---@field active integer    the open script's tab, 0 when it has none
---@field h number          both rows

local Layout = {}

Layout.FONT_SIZE = FONT_SIZE
Layout.PAD = PAD

---@type IdeScriptTabsLayout
local L = {
	row = rect(),
	crumb = rect(),
	crumb_text = "",
	tabs = {},
	closes = {},
	labels = {},
	texts = {},
	active = 0,
	h = TAB_H + CRUMB_H,
}

---@param model IdeScriptTabsModel
---@param x number
---@param y number
---@param w number
---@param ui_renderer table|nil
---@return IdeScriptTabsLayout
function Layout.prepare(model, x, y, w, ui_renderer)
	local list = model.tabs
	local count = #list

	set(L.row, x, y, w, TAB_H)
	set(L.crumb, x, y + TAB_H, w, CRUMB_H)

	local close_y = y + math.floor((TAB_H - CLOSE_W) / 2)
	local active = 0
	local tab_x = x
	for i = 1, count do
		local tab = list[i]
		local owner_full, owner_short = owner(tab.target)
		L.texts[i] = owner_full .. ": " .. tab.label

		local label, label_w = owner_short .. ": " .. tab.label, LABEL_FALLBACK_W
		if ui_renderer then
			label_w = math.ceil(TextMetrics.measure(ui_renderer, label, false, FONT_SIZE))
		end
		local tab_w = label_w + CHROME_W
		set(at(L.tabs, i), tab_x, y, tab_w, TAB_H)
		set(at(L.closes, i), tab_x + tab_w - PAD - CLOSE_W, close_y, CLOSE_W, CLOSE_W)
		L.labels[i] = label
		if tab.target == model.ide then
			active = i
		end
		tab_x = tab_x + tab_w
	end
	trim(L.tabs, count)
	trim(L.closes, count)
	trim(L.labels, count)
	trim(L.texts, count)

	local crumb = model.block and model.block.name or IdeTarget.function_owner_label(model.ide)
	local node = model.node
	if node then
		crumb = crumb .. SEPARATOR .. (node.id or NodeRow.label(node))
	end
	crumb = crumb .. SEPARATOR .. table.concat(model.segments, SEPARATOR)
	if ui_renderer then
		crumb = ScriptList.fit(ui_renderer, crumb, w - PAD * 2, FONT_SIZE)
	end

	L.crumb_text = crumb
	L.list = list
	L.active = active
	return L
end

mod.hud_studio_ide_script_tabs_layout = Layout

return Layout
