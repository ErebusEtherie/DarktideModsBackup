---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_organise then
	return mod.hud_studio_block_library_organise
end

local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local Query = mod:core(mod.hud_studio_block_library_query, "hud/editor/elements/block_library/block_library_query")
local Layout = mod:core(mod.hud_studio_block_library_layout, "hud/editor/elements/block_library/block_library_layout")
local EntriesLayout =
	mod:core(mod.hud_studio_block_library_entries_layout, "hud/editor/elements/block_library/block_library_entries_layout")

local AUTOSCROLL_SECONDS = 0.15

local CELL_GAP = 2

---@class LibraryReorderDrag
---@field kind "library_reorder"
---@field entry LibraryCatalogueEntry  the one being dragged, held by reference
---@field changed boolean?
---@field scrolled_at number?
---@field move fun(cx: number, cy: number, now: number)
---@field release fun()

---@class BlockLibraryOrganise
local Organise = {}

---@param state BlockLibraryState
---@return LibraryCatalogueEntry[]?
local function live_list(state)
	local cat = BlockLibrary.categories()[state.cat]
	if not (cat and cat.kind == "workspace") then
		return nil
	end
	local entries = Query.grid_entries(state)
	if not state.grid and Query.rows(state) ~= entries then
		return nil
	end
	return entries
end

---@param list table
---@param value any
---@return integer?
local function index_of(list, value)
	for i = 1, #list do
		if list[i] == value then
			return i
		end
	end
	return nil
end

---@param state BlockLibraryState
---@param er LibraryEntries
---@return integer?
local function index_under(state, er, cx, cy)
	if state.grid then
		local base = state.scroll * Layout.GRID_COLUMNS
		for s = 1, #er.tiles do
			local b = er.tiles[s].bounds
			if cx >= b.x and cx < b.x + b.w and cy >= b.y and cy < b.y + b.h then
				return base + s
			end
		end
		return nil
	end
	for s = 1, #er.cells do
		local r = er.cells[s]
		if cy >= r.y and cy < r.y + r.h + CELL_GAP then
			return state.scroll + s
		end
	end
	return nil
end

---@param state BlockLibraryState
---@param er LibraryEntries
---@param drag LibraryReorderDrag
---@return number cx
---@return number cy
local function autoscroll(state, er, drag, cx, cy, now)
	local area = er.scrollbar
	local dir = (cy < area.y and -1) or (cy >= area.y + area.h and 1) or 0
	if dir ~= 0 and now - (drag.scrolled_at or -math.huge) >= AUTOSCROLL_SECONDS then
		drag.scrolled_at = now
		state.scroll = math.max(0, math.min(er.max_scroll or 0, state.scroll + dir))
	end
	local content = er.content

	return math.max(content.x, math.min(cx, content.x + content.w - 1)),
		math.max(area.y, math.min(cy, area.y + area.h - 1 - EntriesLayout.CELL_H / 2))
end

---@param state BlockLibraryState
---@param list LibraryCatalogueEntry[]
local function save(state, list)
	local cat = BlockLibrary.categories()[state.cat]
	if not (cat and cat.kind == "workspace") then
		return
	end
	local names = {}
	for i = 1, #list do
		names[i] = list[i].name
	end
	local ok, reason = BlockLibrary.reorder(names, cat.workspace)
	if not ok then
		state.status = mod:localize("lib_status_reorder_failed")
		mod.dl.log.error("block library: could not save the order of '%s': %s", tostring(cat.label), tostring(reason))
	elseif reason then
		mod.dl.log.error("block library: saved the order of '%s', but not its mod's list: %s", cat.label, reason)
	end
end

---@param ctx BlockLibraryCtx
---@param entry LibraryCatalogueEntry
---@return LibraryReorderDrag
function Organise.drag(ctx, entry)
	---@type LibraryReorderDrag
	local drag = { kind = "library_reorder", entry = entry }
	ctx.state.dragging = entry.id
	function drag.move(cx, cy, now)
		local state, lay = ctx.state, ctx.lay
		local list = state and lay and live_list(state)
		if not list then
			return
		end
		local er = lay.entries
		cx, cy = autoscroll(state, er, drag, cx, cy, now)
		local to = index_under(state, er, cx, cy)
		local from = index_of(list, entry)
		if not (to and from) or to == from then
			return
		end
		to = math.min(to, #list)
		table.remove(list, from)
		table.insert(list, to, entry)
		drag.changed = true
	end
	function drag.release()
		local state = ctx.state
		if state then
			state.dragging = nil
		end
		local list = state and drag.changed and live_list(state)
		if list then
			save(state, list)
		end
	end
	return drag
end

mod.hud_studio_block_library_organise = Organise

return Organise
