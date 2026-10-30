---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_state then
	return mod.hud_studio_block_library_state
end

local Layout = mod:core(mod.hud_studio_block_library_layout, "hud/editor/elements/block_library/block_library_layout")
local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local Store = mod:core(mod.hud_studio_store, "document/store")
local Query = mod:core(mod.hud_studio_block_library_query, "hud/editor/elements/block_library/block_library_query")
local DeleteMenu =
	mod:core(mod.hud_studio_block_library_delete_menu, "hud/editor/elements/block_library/block_library_delete_menu")
local EditForm =
	mod:core(mod.hud_studio_block_library_edit_form, "hud/editor/elements/block_library/block_library_edit_form")

---@class BlockLibraryState : ScrollView
---@field cat integer          index into the category array

---@field expanded integer?

---@field cats ScrollView
---@field scroll integer       entry rows scrolled off the top
---@field accum number         fractional wheel remainder
---@field selected string?     the selected entry's id
---@field bind_to string?      the slot the block will be re-pointed at on Add
---@field status string?       result of the last Add / Delete, shown in the caption
---@field delete_ctrl FormControl?  the delete menu's control: its open list is keyed by it
---@field preview_ctrl FormControl?  the edit form's preview image area (see Preview.ctrl)
---@field editing boolean?     the details pane is showing the edit form
---@field grid boolean?        the entry list is the Grid of tiles, not Rows; `scroll` is then in grid rows

---@field organising boolean?
---@field dragging string?     the id of the entry an Organise drag holds

---@field anim_id string?
---@field anim_prev string?
---@field anim_at number?
---@field anim_drawn boolean?  a frame has drawn, so a change from here on animates
---@field sidebar_open boolean?  the category sidebar is shown (or fading in)
---@field sidebar_at number?     when it was last toggled, frame clock seconds
---@field sidebar_from number?   its alpha at that toggle
---@field edit LibraryEditState?  the edit form's live values while `editing`

---@field edit_ctrls FormControl[]?
---@field search string?       the search box's live value; nil / "" is no search
---@field search_ctrl FormControl?  the search box's control, built once (see Filters.search_ctrl)
---@field tag string?          the tag filter, nil for "All tags" (see Query.ANY_TAG)

---@field tag_catalogue table?

---@field tag_menu table?

---@field tag_ctrl table?

---@field tag_menu_ctx table?

---@field handlers table?

---@field _details LibraryDetailsView?
---@field _details_id string?  the selection it was composed for
---@field _details_catalogue LibraryCatalogueEntry[]?  the catalogue table it was composed against

---@field _rows { catalogue: LibraryCatalogueEntry[], cat: integer, search: string?, tag: string?, rows: LibraryRow[], entries: LibraryCatalogueEntry[] }?

---@field _binds { catalogue: LibraryCatalogueEntry[], by_id: table<string, LibraryDetails|false> }?

---@field _header { catalogue: LibraryCatalogueEntry[], cat: integer, revision: integer, header: LibraryBanner? }?

---@field _cat_buttons { cats: LibraryCategory[], buttons: { caption: string, external: boolean }[] }?

---@class BlockLibraryStateModule
local State = {}

local CAT_KEY = "__hs_lib_cat"
local TAG_KEY = "__hs_lib_tag"
local ENTRY_KEY = "__hs_lib_entry"

local GRID_KEY = "__hs_lib_grid"

local CAT_REDIRECT_TO_HUD_STUDIO_KEY = "__hs_lib_cat_redirect_1.9.5"
if not mod:get(CAT_REDIRECT_TO_HUD_STUDIO_KEY) and mod:get("show_hud_studio_library") ~= false then
	mod:set(CAT_KEY, "hud_studio")
	mod:set(CAT_REDIRECT_TO_HUD_STUDIO_KEY, true)
end

---@param state BlockLibraryState
function State.remember(state)
	local cat = BlockLibrary.categories()[state.cat]
	mod:set(CAT_KEY, cat and cat.key or nil)
	mod:set(TAG_KEY, state.tag)
	mod:set(ENTRY_KEY, state.selected)
end

---@param state BlockLibraryState
---@param entry LibraryCatalogueEntry
function State.select_entry(state, entry)
	state.selected = entry.id
	state.status = nil
	DeleteMenu.reset(state)

	EditForm.close(state)

	local data = BlockLibrary.load(entry.id)

	if not data then
		state.status = mod:localize("lib_status_could_not_load")
	end
	local details = data and BlockLibrary.details(data)
	state.bind_to = details and details.bind_from or nil
	State.remember(state)
end

---@param state BlockLibraryState
function State.deselect(state)
	state.selected = nil
	state.status = nil
	state.bind_to = nil
	DeleteMenu.reset(state)
	EditForm.close(state)
	State.remember(state)
end

---@param state BlockLibraryState
function State.reselect(state)
	local refreshed = state.selected and BlockLibrary.get(state.selected)
	if refreshed then
		State.select_entry(state, refreshed)
	end
end

---@param state BlockLibraryState
---@param ci integer
function State.select_cat(state, ci)
	if state.cat == ci then
		return
	end
	state.cat = ci

	state.organising = nil

	state.tag = nil
	state.tag_menu = nil
	state.scroll = 0
	state.accum = 0
	State.deselect(state)
end

---@param state BlockLibraryState
function State.refocus_list(state)
	state.scroll = 0
	state.accum = 0
	local entries = Query.entries(state)
	if entries[1] then
		State.select_entry(state, entries[1])
	else

		State.remember(state)
	end
end

---@param state BlockLibraryState
---@param id string?
---@return LibraryCatalogueEntry? entry
function State.scroll_to_entry(state, id)
	if not id then
		return nil
	end
	if state.grid then
		local entries = Query.grid_entries(state)
		for i = 1, #entries do
			if entries[i].id == id then
				state.scroll = math.floor((i - 1) / Layout.GRID_COLUMNS)
				return entries[i]
			end
		end
		return nil
	end
	local rows = Query.rows(state)
	for i = 1, #rows do
		if rows[i].id == id then
			local under_heading = i > 1 and rows[i - 1].heading
			state.scroll = under_heading and i - 2 or i - 1
			return rows[i]
		end
	end
	return nil
end

---@param state BlockLibraryState
---@param grid boolean
function State.set_grid(state, grid)
	if state.grid == grid then
		return
	end
	state.grid = grid
	mod:set(GRID_KEY, grid)
	state.scroll = 0
	state.accum = 0
	State.scroll_to_entry(state, state.selected)
end

---@param focus_id string?
---@return BlockLibraryState
function State.open(focus_id)

	Store.drop_caches()
	BlockLibrary.refresh()
	---@type BlockLibraryState
	local state =
		{ cat = 1, scroll = 0, accum = 0, cats = { scroll = 0, accum = 0 }, grid = mod:get(GRID_KEY) ~= false }

	local focus = focus_id and BlockLibrary.get(focus_id)
	if focus then

		state.cat = BlockLibrary.category_index_of(focus)

		State.select_entry(state, focus)
		State.scroll_to_entry(state, focus.id)

		return state
	end

	local cats = BlockLibrary.categories()
	local last_cat = mod:get(CAT_KEY)
	for i = 1, #cats do
		if cats[i].key == last_cat then
			state.cat = i
			break
		end
	end
	state.tag = mod:get(TAG_KEY)

	local entry = State.scroll_to_entry(state, mod:get(ENTRY_KEY))
	if entry then
		State.select_entry(state, entry)
	end
	return state
end

local SIDEBAR_FADE_SECONDS = 0.1

---@param state BlockLibraryState
---@param t number  the frame clock, seconds
---@return number alpha  0..1
function State.sidebar_alpha(state, t)
	local step = (t - (state.sidebar_at or 0)) / SIDEBAR_FADE_SECONDS
	if state.sidebar_open then
		return math.min(1, (state.sidebar_from or 0) + step)
	end
	return math.max(0, (state.sidebar_from or 0) - step)
end

---@param state BlockLibraryState
---@param open boolean
---@param t number
function State.set_sidebar(state, open, t)
	if (state.sidebar_open == true) == open then
		return
	end
	state.sidebar_from = State.sidebar_alpha(state, t)
	state.sidebar_at = t
	state.sidebar_open = open

	if open then
		state.tag_menu = nil
	end
end

local TILE_ANIM_SECONDS = 0.18

---@param state BlockLibraryState
---@param t number  the frame clock, seconds
---@return number progress  0..1
function State.tick_anim(state, t)
	if state.selected ~= state.anim_id then
		state.anim_prev, state.anim_id = state.anim_id, state.selected
		state.anim_at = state.anim_drawn and t or -math.huge
	end
	state.anim_drawn = true

	return math.min(1, (t - (state.anim_at or -math.huge)) / TILE_ANIM_SECONDS)
end

mod.hud_studio_block_library_state = State

return State
