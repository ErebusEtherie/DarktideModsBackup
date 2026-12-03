
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_script_tabs_controller then
	return mod.hud_studio_ide_script_tabs_controller
end

local Session = mod:core(mod.hud_studio_session, "document/session")
local IdeTarget = mod:core(mod.hud_studio_ide_target_component, "hud/editor/elements/ide/ide_target")

local SETTING = "ide_script_tabs"
local MAX_TABS = 8

---@class IdeScriptTab
---@field target IdeTarget  anchored
---@field label string      the path under its block / node: "Opacity → Thresholds → Current"
---@field pinned boolean
---@field used integer      stamp of its last open; higher is more recent
---@field view ScrollView   its code's scroll, in lines

local Controller = {}

Controller.MAX_TABS = MAX_TABS

---@type IdeScriptTab[]|nil  nil until first read
local _tabs = nil

local _clock = 0
local _pruned_frame = nil

local ANCHOR = { block = true, node = true }

---@param a IdeTarget
---@param b IdeTarget
---@return boolean
local function same(a, b)
	for key, value in pairs(a) do
		if b[key] ~= value then
			return false
		end
	end
	for key in pairs(b) do
		if a[key] == nil then
			return false
		end
	end
	return true
end

---@param target IdeTarget
---@return boolean
local function alive(target)
	if target.workspace_function then
		return IdeTarget.record(target) ~= nil
	end
	local _, block = IdeTarget.anchor(target)
	return block ~= nil and not Session.is_trashed(block) and IdeTarget.record(target) ~= nil
end

local function save()
	local out = {}
	for i = 1, #_tabs do
		local tab = _tabs[i]
		local markers = {}
		for key, value in pairs(tab.target) do
			if not ANCHOR[key] then
				markers[key] = value
			end
		end
		out[i] = {

			block = tab.target.block and tab.target.block.name,
			node = tab.target.node and tab.target.node.id or nil,
			target = markers,
			pinned = tab.pinned,
			used = tab.used,
			scroll = tab.view.scroll,
		}
	end
	mod:set(SETTING, out)
end

local function load()
	_tabs = {}
	local saved = mod:get(SETTING) or {}
	local blocks = Session.blocks()
	for i = 1, #saved do
		local entry = saved[i]

		local target = {}
		for key, value in pairs(entry.target or {}) do
			target[key] = value
		end
		for bi = 1, #blocks do
			if blocks[bi].name == entry.block then
				target.block = blocks[bi]
				break
			end
		end
		local nodes = entry.node and target.block and target.block.nodes or {}
		for ni = 1, #nodes do
			if nodes[ni].id == entry.node then
				target.node = nodes[ni]
				break
			end
		end
		local anchored = target.workspace_function or (target.block and (target.node or not entry.node))
		if anchored and alive(target) then
			local used = entry.used or 0
			_clock = math.max(_clock, used)
			_tabs[#_tabs + 1] = {
				target = target,
				label = IdeTarget.describe(target).path,
				pinned = entry.pinned == true,
				used = used,
				view = { scroll = entry.scroll or 0, accum = 0 },
			}
		end
	end
end

function Controller.reset()
	_tabs = {}
	mod:set(SETTING, nil)
end

---@param frame integer?  the editor's frame counter
---@return IdeScriptTab[]
function Controller.tabs(frame)
	if not _tabs then
		load()
	end
	if frame == nil or frame ~= _pruned_frame then
		_pruned_frame = frame
		for i = #_tabs, 1, -1 do
			if not alive(_tabs[i].target) then
				table.remove(_tabs, i)
			end
		end
	end
	return _tabs
end

---@return IdeScriptTab|nil tab
---@return integer index  0 when there are none
function Controller.recent()
	local tabs = Controller.tabs()
	local recent = 0
	for i = 1, #tabs do
		if recent == 0 or tabs[i].used > tabs[recent].used then
			recent = i
		end
	end
	return tabs[recent], recent
end

---@param target IdeTarget  anchored
function Controller.opened(target)
	local tabs = Controller.tabs()
	local _, current = Controller.recent()
	_clock = _clock + 1

	local preview = nil
	for i = 1, #tabs do
		local tab = tabs[i]
		if tab.target == target or same(tab.target, target) then
			tab.target, tab.used = target, _clock
			return save()
		end
		if not tab.pinned then
			preview = i
		end
	end

	if preview then
		table.remove(tabs, preview)
		if preview <= current then
			current = current - 1
		end
	end
	table.insert(tabs, current + 1, {
		target = target,
		label = IdeTarget.describe(target).path,
		pinned = false,
		used = _clock,
		view = { scroll = 0, accum = 0 },
	})

	if #tabs > MAX_TABS then
		local oldest = 1
		for i = 2, #tabs do
			if tabs[i].used < tabs[oldest].used then
				oldest = i
			end
		end
		table.remove(tabs, oldest)
	end
	save()
end

---@param tab IdeScriptTab
function Controller.pin(tab)
	tab.pinned = true
	save()
end

---@param target IdeTarget  the editor's own table (see IdeScriptTab.target)
function Controller.edited(target)
	local tabs = Controller.tabs()
	for i = 1, #tabs do
		if tabs[i].target == target and not tabs[i].pinned then
			return Controller.pin(tabs[i])
		end
	end
end

---@type ScrollView
local SPARE_VIEW = { scroll = 0, accum = 0 }

---@param target IdeTarget  the editor's own table (see IdeScriptTab.target)
---@return ScrollView
function Controller.view(target)
	if not _tabs then
		load()
	end
	for i = 1, #_tabs do
		if _tabs[i].target == target then
			return _tabs[i].view
		end
	end
	return SPARE_VIEW
end

function Controller.scrolled()
	save()
end

---@param owner string
---@param old_name string
---@param new_name string
function Controller.renamed(owner, old_name, new_name)
	if not _tabs then
		load()
	end

	local tabs = _tabs
	for i = 1, #tabs do
		local target = tabs[i].target
		if target.workspace_function == old_name and target.function_owner == owner then
			target.workspace_function = new_name
			tabs[i].label = IdeTarget.describe(target).path
		end
	end
	save()
end

---@param tab IdeScriptTab
---@return IdeScriptTab|nil recent  the most recent tab left, for the caller to open in its place
function Controller.close(tab)
	local tabs = Controller.tabs()
	for i = #tabs, 1, -1 do
		if tabs[i] == tab then
			table.remove(tabs, i)
		end
	end
	save()
	return (Controller.recent())
end

mod.hud_studio_ide_script_tabs_controller = Controller

return Controller
