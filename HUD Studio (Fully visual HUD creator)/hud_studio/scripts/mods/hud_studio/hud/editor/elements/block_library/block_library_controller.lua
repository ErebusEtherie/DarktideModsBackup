---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_controller then
	return mod.hud_studio_block_library_controller
end

local Layout = mod:core(mod.hud_studio_block_library_layout, "hud/editor/elements/block_library/block_library_layout")
local LibraryPanel =
	mod:core(mod.block_library_panel_component, "hud/editor/elements/block_library/block_library_panel")
local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local Store = mod:core(mod.hud_studio_store, "document/store")
local Session = mod:core(mod.hud_studio_session, "document/session")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")
local PanelHeader = mod:core(mod.panel_header_component, "hud/editor/elements/panel/panel_header")
local TextField = mod:core(mod.hud_studio_text_field, "hud/editor/editors/text_field")
local Geometry = mod:core(mod.editor_geometry, "hud/editor/layout/geometry")
local Dropdown = mod:core(mod.hud_studio_dropdown_component, "hud/editor/elements/field/dropdown")
local DropdownController = mod:core(mod.hud_studio_dropdown_controller, "hud/editor/elements/field/dropdown_controller")
local DragController = mod:core(mod.hud_studio_drag_controller, "hud/editor/input/drag_controller")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/text_metrics")
local C = mod:core(mod.editor_constants, "hud/editor/constants")

local in_rect = Geometry.in_rect

---@class BlockLibraryState
---@field cat integer          index into the category array
---@field expanded integer?    the category whose tag rows are folded out in the column, nil for none
---@field cat_scroll integer?  rows the category column is scrolled past ("All" is pinned above it)
---@field cat_scroll_accum number?  its fractional wheel remainder
---@field scroll_row integer
---@field scroll_accum number  fractional wheel remainder (see handle_scroll)
---@field selected string?     the selected entry's id
---@field bind_to string?      the slot the block will be re-pointed at on Add
---@field status string?       result of the last Add / Delete, shown in the caption
---@field delete_open boolean?    the delete menu's option popup is open
---@field editing boolean?     the details pane is showing the edit form
---@field edit string[]?       its live values, in EDIT_FIELDS order (name / summary / tags)
---@field search string?       the search box's live value; nil / "" is no search
---@field tag string?          the tag filter, nil for "All tags" (see ANY_TAG)
---@field tag_catalogue table?  the catalogue the tag filter was last reconciled against (sync_tags)
---@field tag_menu table?     the tag dropdown's open popup (DropdownController.open_state), nil = shut
---@field tag_ctrls table?     the tag dropdown's control record per category key, plus the

---@field _details table?      memo: the last details pane composed (see LibraryController.details)
---@field _details_id string?  the selection it was composed for
---@field _details_catalogue LibraryCatalogueEntry[]?  the catalogue table it was composed against

---@class BlockLibraryHover
---@field cats boolean?
---@field close boolean?
---@field slot integer?
---@field edit_field integer?    over one of the edit form's inputs
---@field delete boolean?        over the delete menu's trigger
---@field delete_option integer?  the popup row under the cursor
---@field search boolean?        over the search box
---@field tag boolean?           over the tag dropdown's trigger
---@field tag_option integer?    its popup row under the cursor

---@class BlockLibraryCtx
---@field state BlockLibraryState?
---@field panel table            the floating panel box { id, title, x, y, w }
---@field lay LibraryLayout?     this frame's geometry, nil before the first layout
---@field hover BlockLibraryHover
---@field drag table?            the editor's live drag, to spot a title-drag of this panel
---@field press_textbox fun(ctrl: table, box: Rect, cx: number, cy: number, is_numeric: boolean)
---@field close fun()
---@field reveal fun(index: integer)  select the freshly inserted block and show it in the tree
---@field begin_drag fun(cx: number, cy: number)

---@class BlockLibraryController
local LibraryController = {}

---@param cat LibraryCategory?
---@return string
local function cat_caption(cat)
	if not cat then
		return "?"
	end
	if cat.kind == "all" then
		return mod:localize("lib_cat_all")
	elseif cat.kind == "saved" then
		return mod:localize("lib_cat_saved")
	end
	return cat.label
end

---@param cats LibraryCategory[]
---@return { caption: string, external : boolean}[]
local function cat_buttons(cats)
	local out = {}
	for i = 1, #cats do
		out[i] = {
			caption = cat_caption(cats[i]),
			external = cats[i].kind == "mod",
		}
	end
	return out
end

local SEARCH_TOKEN = "block_library/search"

local TAG_SEARCH_TOKEN = "block_library/tag_search"

local EDIT_FIELDS = {
	{ token = "block_library/edit_label", label_key = "field_label_label", max = 48 },
	{ token = "block_library/edit_summary", label_key = "field_label_summary", max = 300 },
	{ token = "block_library/edit_tags", label_key = "field_label_tags", max = 24 },
}

local MAX_TAG_LENGTH = 25

---@param text string?
---@return string
local function trimmed(text)
	return (tostring(text or ""):match("^%s*(.-)%s*$"))
end

---@param text string
---@param limit integer
---@return string
local function capped(text, limit)
	return #text > limit and text:sub(1, limit) or text
end

---@param text string?
---@return string[]
local function split_tags(text)
	local out = {}
	for part in tostring(text or ""):gmatch("[^,]+") do
		local tag = capped(trimmed(part), MAX_TAG_LENGTH)
		if tag ~= "" then
			out[#out + 1] = tag
			if #out >= EDIT_FIELDS[3].max then
				break
			end
		end
	end
	return out
end

local ANY_TAG = "*"

local TAG_SEP = "\1"
---@param cat_key string
---@param tag string
---@return string
local function tag_value(cat_key, tag)
	return cat_key .. TAG_SEP .. tag
end

---@param value string
---@return string? cat_key
---@return string? tag
local function tag_parts(value)
	if type(value) ~= "string" then
		return nil, nil
	end
	local at = value:find(TAG_SEP, 1, true)
	if not at then
		return nil, nil
	end
	return value:sub(1, at - 1), value:sub(at + 1)
end

---@param entry LibraryCatalogueEntry
---@param tag string
---@return boolean
local function has_tag(entry, tag)
	for i = 1, #entry.tags do
		if entry.tags[i] == tag then
			return true
		end
	end
	return false
end

local CAT_KEY = "__hs_lib_cat"
local TAG_KEY = "__hs_lib_tag"
local ENTRY_KEY = "__hs_lib_entry"

---@param state BlockLibraryState
function LibraryController.remember(state)
	local cat = BlockLibrary.categories()[state.cat]
	mod:set(CAT_KEY, cat and cat.key or nil)
	mod:set(TAG_KEY, state.tag)
	mod:set(ENTRY_KEY, state.selected)
end

---@param focus_id string?  a catalogue entry id ("user:<name>" / "mod:<relpath>" / "ext:<owner>:<relpath>")
---@return BlockLibraryState
function LibraryController.open(focus_id)
	BlockLibrary.refresh()
	local state = { cat = 1, scroll_row = 0, scroll_accum = 0 }

	local focus = focus_id and BlockLibrary.get(focus_id)
	if focus then

		state.cat = BlockLibrary.category_index_of(focus)

		LibraryController.select_entry(state, focus)

		local entries = LibraryController.entries(state)
		for i = 1, #entries do
			if entries[i].id == focus.id then
				state.scroll_row = i - 1
				break
			end
		end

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

	local last_entry = mod:get(ENTRY_KEY)
	local entries = LibraryController.entries(state)
	for i = 1, #entries do
		if entries[i].id == last_entry then
			LibraryController.select_entry(state, entries[i])
			state.scroll_row = i - 1
			return state
		end
	end
	if entries[1] then
		LibraryController.select_entry(state, entries[1])
	end
	return state
end

---@param ctx BlockLibraryCtx
function LibraryController.close(ctx)
	if ctx.state then
		LibraryController.end_edit(ctx.state)
	end
	TextField.commit_if(SEARCH_TOKEN)
	LibraryController.clear_hover(ctx)
end

---@param ctx BlockLibraryCtx
function LibraryController.clear_hover(ctx)
	local hover = ctx.hover
	hover.cats = nil
	hover.close = nil
	hover.slot = nil
	hover.edit_field = nil
	hover.delete = nil
	hover.delete_option = nil
	hover.search = nil
	hover.tag = nil
	hover.tag_option = nil
end

local DELETE_OPTIONS = {
	{ text = mod:localize("lib_confirm_delete"), value = "delete" },
}

---@param state BlockLibraryState
function LibraryController.reset_confirm(state)
	state.delete_open = nil
end

---@param state BlockLibraryState
---@param ctx BlockLibraryCtx
---@return table ctrl
function LibraryController.delete_ctrl(state, ctx)
	return {
		kind = "dropdown",
		options = DELETE_OPTIONS,
		get = function()
			return mod:localize("lib_delete_menu")
		end,
		set = function()
			LibraryController.delete(ctx)
		end,
	}
end

---@param state BlockLibraryState
---@return table ctrl
function LibraryController.search_ctrl(state)
	return {
		token = SEARCH_TOKEN,

		plain = true,
		get = function()
			return state.search or ""
		end,
		set = function(text)
			state.search = text ~= "" and text or nil

			state.scroll_row = 0
			state.scroll_accum = 0
		end,
	}
end

---@param state BlockLibraryState
---@return table ctrl
function LibraryController.tag_ctrl(state)
	local cats = BlockLibrary.categories()
	local cat = cats[state.cat]
	local key = cat and cat.key or "?"

	local catalogue = BlockLibrary.catalogue()
	local cache = state.tag_ctrls
	if not cache or cache.catalogue ~= catalogue then
		cache = { catalogue = catalogue }
		state.tag_ctrls = cache
	end
	local ctrl = cache[key]
	if ctrl then
		return ctrl
	end
	ctrl = {
		kind = "dropdown",

		searchable = true,
		options = function()
			return LibraryController.tag_options(state)
		end,
		get = function()
			if not state.tag then
				return ANY_TAG
			end
			local current = BlockLibrary.categories()[state.cat]
			return tag_value(current and current.key or "?", state.tag)
		end,
		set = function(value)
			local cat_key, tag = tag_parts(value)
			if tag then

				local all = BlockLibrary.categories()
				for i = 1, #all do
					if all[i].key == cat_key then
						state.cat = i

						state.expanded = i
						LibraryController.scroll_to_cat(state, i)
						break
					end
				end
			end
			state.tag = tag
			LibraryController.refocus_list(state)
		end,

		default_collapsed = function(options, current)
			local collapsed = {}
			local open_group = cat_caption(cat)
			local cat_key, tag = tag_parts(current)
			if tag then
				local all = BlockLibrary.categories()
				for i = 1, #all do
					if all[i].key == cat_key then
						open_group = cat_caption(all[i])
						break
					end
				end
			end
			for i = 1, #options do
				local group = Dropdown.group_key(options[i])
				if group and group ~= open_group then
					collapsed[group] = true
				end
			end
			return collapsed
		end,
	}
	cache[key] = ctrl
	return ctrl
end

---@return LibraryCategory[]
function LibraryController.categories()
	return BlockLibrary.categories()
end

---@param entry LibraryCatalogueEntry
---@param query string  already lowercased
---@return boolean
local function matches_search(entry, query)
	if string.find(string.lower(entry.label or ""), query, 1, true) then
		return true
	end
	if string.find(string.lower(entry.summary or ""), query, 1, true) then
		return true
	end
	for i = 1, #entry.tags do
		if string.find(string.lower(entry.tags[i]), query, 1, true) then
			return true
		end
	end
	return false
end

---@param state BlockLibraryState?
---@return LibraryCatalogueEntry[]
function LibraryController.entries(state)
	local cats = BlockLibrary.categories()
	local cat = state and cats[state.cat]
	local entries = BlockLibrary.entries_in(cat)
	if not state then
		return entries
	end

	local query = state.search and state.search ~= "" and string.lower(state.search) or nil
	local tag = state.tag
	if not query and not tag then
		return entries
	end

	local out = {}
	for i = 1, #entries do
		local entry = entries[i]
		if (not query or matches_search(entry, query)) and (not tag or has_tag(entry, tag)) then
			out[#out + 1] = entry
		end
	end
	return out
end

local EMPTY = {}

---@param cat LibraryCategory
---@param query string?  already lowercased
---@param keep string?
---@return string[]
local function cat_tags(cat, query, keep)
	local entries = BlockLibrary.entries_in(cat)
	local seen, names = {}, {}
	local function offer(tag)
		if not seen[tag] then
			seen[tag] = true
			names[#names + 1] = tag
		end
	end
	for i = 1, #entries do
		local entry = entries[i]
		if not query or matches_search(entry, query) then
			for t = 1, #entry.tags do
				offer(entry.tags[t])
			end
		end
	end
	if keep then
		offer(keep)
	end
	table.sort(names)
	return names
end

---@param state BlockLibraryState?
---@return table[] options
function LibraryController.tag_options(state)
	local cats = BlockLibrary.categories()
	local query = state and state.search and state.search ~= "" and string.lower(state.search) or nil
	local open_cat = state and cats[state.cat]

	local options = { { text = mod:localize("lib_tag_filter_all"), value = ANY_TAG } }
	for c = 1, #cats do
		local cat = cats[c]

		if cat.kind ~= "all" then
			local names = cat_tags(cat, query, state and cat == open_cat and state.tag or nil)
			if #names > 0 then
				options[#options + 1] = { group = true, text = cat_caption(cat) }
				for i = 1, #names do
					options[#options + 1] = { child = true, text = names[i], value = tag_value(cat.key, names[i]) }
				end
			end
		end
	end
	return options
end

---@param state BlockLibraryState?
---@return string[] names
---@return integer? active  the row holding state.tag
function LibraryController.expanded_tags(state)
	if not state or not state.expanded then
		return EMPTY, nil
	end
	local cat = BlockLibrary.categories()[state.expanded]
	if not cat or cat.kind == "all" then
		return EMPTY, nil
	end
	local query = state.search and state.search ~= "" and string.lower(state.search) or nil
	local names = cat_tags(cat, query, state.cat == state.expanded and state.tag or nil)
	local active
	if state.tag and state.cat == state.expanded then
		for i = 1, #names do
			if names[i] == state.tag then
				active = i
				break
			end
		end
	end
	return names, active
end

---@param state BlockLibraryState
---@param index integer  a row of LibraryController.expanded_tags
function LibraryController.press_tag_row(state, index)
	local names = LibraryController.expanded_tags(state)
	local tag = names[index]
	if not tag then
		return
	end
	local cat = BlockLibrary.categories()[state.expanded]

	local ctrl = LibraryController.tag_ctrl(state)

	local scrolled_to = state.cat_scroll
	ctrl.set(state.tag == tag and state.cat == state.expanded and ANY_TAG or tag_value(cat.key, tag))
	state.cat_scroll = scrolled_to
end

---@param state BlockLibraryState
---@param entry LibraryCatalogueEntry
function LibraryController.select_entry(state, entry)
	state.selected = entry.id
	state.status = nil
	LibraryController.reset_confirm(state)

	LibraryController.end_edit(state)

	local data = BlockLibrary.load(entry.id)

	if not data then
		state.status = mod:localize("lib_status_could_not_load")
	end
	local details = data and BlockLibrary.details(data)
	state.bind_to = details and details.bind_from or nil
	LibraryController.remember(state)
end

---@param state BlockLibraryState
---@param ci integer
function LibraryController.select_cat(state, ci)
	if state.cat == ci then
		return
	end
	state.cat = ci

	state.tag = nil
	state.tag_menu = nil
	LibraryController.refocus_list(state)
end

---@param state BlockLibraryState
function LibraryController.refocus_list(state)
	state.scroll_row = 0
	state.scroll_accum = 0
	local entries = LibraryController.entries(state)
	if entries[1] then
		LibraryController.select_entry(state, entries[1])
	else

		LibraryController.remember(state)
	end
end

---@param state BlockLibraryState
---@param ci integer
function LibraryController.scroll_to_cat(state, ci)
	state.cat_scroll = ci > 2 and ci - 2 or 0
	state.cat_scroll_accum = 0
end

---@param state BlockLibraryState?
---@return table? header  { label, author }
function LibraryController.header(state)
	local cats = BlockLibrary.categories()
	local cat = state and cats[state.cat]
	if not cat or cat.kind ~= "mod" or cat.shipped then
		return nil
	end
	return { label = cat.label, author = cat.author }
end

---@param state BlockLibraryState?
---@return table? details
function LibraryController.details(state)
	local id = state and state.selected
	if not id then
		return nil
	end

	local catalogue = BlockLibrary.catalogue()
	local cached = state._details
	if cached and state._details_id == id and state._details_catalogue == catalogue then

		cached.update_count = #LibraryController.updatable(BlockLibrary.get(id))
		return cached
	end

	local details = LibraryController._details(id)
	state._details = details
	state._details_id = id
	state._details_catalogue = catalogue
	return details
end

---@param id string
---@return table? details
function LibraryController._details(id)
	local entry = BlockLibrary.get(id)
	local data = entry and BlockLibrary.load(id)
	if not entry or not data then
		return nil
	end
	local derived = BlockLibrary.details(data)

	local tags_line = #entry.tags > 0 and table.concat(entry.tags, ", ") or mod:localize("lib_tags_none")

	local sources_line = mod:localize("lib_reads_nothing")
	if #derived.sources > 0 then
		sources_line = mod:localize("lib_reads_line", table.concat(derived.sources, ", "))
	end

	local nodes_line =
		mod:localize((derived.node_count == 1) and "lib_node_count_one" or "lib_node_count_many", derived.node_count)
	if derived.is_folder then
		local blocks_line = mod:localize(
			(derived.block_count == 1) and "lib_block_count_one" or "lib_block_count_many",
			derived.block_count
		)
		nodes_line = mod:localize("lib_folder_count_line", blocks_line, nodes_line)
	end

	local missing = BlockLibrary.missing_requires(entry)
	local requires_line = nil
	if #missing > 0 then
		requires_line = mod:localize("lib_requires_missing", table.concat(missing, ", "))
	elseif entry.requires and #entry.requires > 0 then
		requires_line = mod:localize("lib_requires_line", table.concat(entry.requires, ", "))
	end

	return {
		origin = entry.origin,
		is_folder = derived.is_folder,
		requires_line = requires_line,
		requires_missing = #missing > 0,
		update_count = #LibraryController.updatable(entry),
		label = entry.label,
		summary = entry.summary,
		tags_line = tags_line,
		nodes_line = nodes_line,
		sources_line = sources_line,
		saved_line = entry.saved_at and mod:localize("lib_saved_line", entry.saved_at) or nil,
		bind_options = derived.bind_options,
		bind_from = derived.bind_from,
	}
end

---@param entry LibraryCatalogueEntry?
---@return integer[] indices
function LibraryController.updatable(entry)
	local out = {}
	if not entry or entry.kind == "folder" then
		return out
	end
	local blocks = Session.blocks()
	for i = 1, #blocks do
		if BlockLibrary.has_update(blocks[i].origin, entry) then
			out[#out + 1] = i
		end
	end
	return out
end

---@param want string
---@return string
local function unique_folder_name(want)
	if want == "" then
		want = "folder"
	end
	if not Session.folder_exists(want) then
		return want
	end
	local suffix = 2
	while Session.folder_exists(want .. "_" .. suffix) do
		suffix = suffix + 1
	end
	return want .. "_" .. suffix
end

---@param ctx BlockLibraryCtx
function LibraryController.add(ctx)
	local state = ctx.state
	local details = LibraryController.details(state)
	if not state or not details then
		return
	end

	local blocks, skipped, is_folder = BlockLibrary.prepare(state.selected, nil, details.bind_from, state.bind_to)
	if not blocks then
		state.status = mod:localize("lib_status_could_not_load")
		mod.dl.log.error("block library: could not prepare '%s': %s", tostring(state.selected), tostring(skipped))
		return
	end

	local folder = nil
	if is_folder then

		local want = details.label or ""
		folder = unique_folder_name(Schema.is_valid_folder_name(want) and want or Schema.slugify(want))
		local ok, reason = Session.folder_create(folder)
		if not ok then
			state.status = mod:localize("lib_status_add_failed")
			mod.dl.log.error("block library: could not create folder '%s': %s", folder, tostring(reason))
			return
		end
	end

	local last_index, added = nil, 0
	for i = 1, #blocks do
		local index, reason = Session.insert_block(blocks[i])
		if index then

			if folder then
				local moved = Session.set_block_folder(index, folder)
				index = moved or index
			end
			last_index = index
			added = added + 1
		else
			mod.dl.log.error("block library: could not add '%s': %s", tostring(state.selected), tostring(reason))
		end
	end

	if added == 0 then
		state.status = mod:localize("lib_status_add_failed")
		return
	end

	if skipped and skipped > 0 then
		state.status = mod:localize("lib_status_added_skipped", skipped)
	elseif is_folder then
		state.status = mod:localize("lib_status_added_folder", added, folder)
	else
		state.status = mod:localize("lib_status_added")
	end
	ctx.reveal(last_index)
end

---@param ctx BlockLibraryCtx
function LibraryController.update(ctx)
	local state = ctx.state
	local entry = state and state.selected and BlockLibrary.get(state.selected)
	local targets = LibraryController.updatable(entry)
	if #targets == 0 then
		return
	end

	local origin = BlockLibrary.origin_of(entry)
	local updated, last_index = 0, nil

	for t = #targets, 1, -1 do
		local bi = targets[t]

		local blocks, reason = BlockLibrary.prepare(state.selected)
		if not blocks or not blocks[1] then
			mod.dl.log.error(
				"block library: could not load update for '%s': %s",
				tostring(state.selected),
				tostring(reason)
			)
			break
		end
		local ok, why = Session.update_block(bi, blocks[1], origin)
		if ok then
			updated = updated + 1
			last_index = bi
		else
			mod.dl.log.error("block library: could not update block %d: %s", bi, tostring(why))
		end
	end

	if updated == 0 then
		state.status = mod:localize("lib_status_update_failed")
		return
	end
	state.status = mod:localize("lib_status_updated", updated)
	ctx.reveal(last_index)
end

---@param state BlockLibraryState
function LibraryController.end_edit(state)
	for i = 1, #EDIT_FIELDS do
		TextField.commit_if(EDIT_FIELDS[i].token)
	end
	state.editing = nil
	state.edit = nil
end

---@param ctx BlockLibraryCtx
function LibraryController.toggle_edit(ctx)
	local state = ctx.state
	local entry = state and state.selected and BlockLibrary.get(state.selected)
	if not state or not entry or entry.origin ~= "user" then
		return
	end
	if state.editing then
		LibraryController.end_edit(state)
		return
	end
	LibraryController.reset_confirm(state)
	state.status = nil
	state.editing = true
	state.edit = { entry.label or entry.name, entry.summary or "", table.concat(entry.tags or {}, ", ") }
end

---@param ctx BlockLibraryCtx
function LibraryController.save_edit(ctx)
	local state = ctx.state
	local entry = state and state.editing and state.selected and BlockLibrary.get(state.selected)
	if not state or not entry or entry.origin ~= "user" then
		return
	end

	local data = BlockLibrary.load(state.selected)
	if not data then
		state.status = mod:localize("lib_status_could_not_load")
		return
	end

	local label = capped(trimmed(state.edit[1]), EDIT_FIELDS[1].max)
	if label == "" then
		label = entry.label or entry.name
	end
	local summary = capped(trimmed(state.edit[2]), EDIT_FIELDS[2].max)
	local tags = split_tags(state.edit[3])

	data.label = label
	data.summary = summary ~= "" and summary or nil
	data.tags = #tags > 0 and tags or nil

	local ok, reason
	if data.kind == "folder" then
		ok, reason = Store.save_library_folder(data.blocks, entry.name, label, data.summary, data.tags)
	else
		ok, reason = Store.save_library(data, entry.name, label)
	end
	if not ok then
		state.status = mod:localize("lib_edit_failed")
		mod.dl.log.error("block library: could not save edits to '%s': %s", entry.name, tostring(reason))
		return
	end

	LibraryController.end_edit(state)
	BlockLibrary.refresh()
	local refreshed = BlockLibrary.get(state.selected)
	if refreshed then
		LibraryController.select_entry(state, refreshed)
	end
	state.status = mod:localize("lib_edit_saved")
end

---@param ctx BlockLibraryCtx
function LibraryController.delete(ctx)
	local state = ctx.state
	local entry = state and state.selected and BlockLibrary.get(state.selected)
	if not entry or entry.origin ~= "user" then
		return
	end

	LibraryController.reset_confirm(state)
	LibraryController.end_edit(state)

	local ok, reason = Store.delete_library(entry.name)
	if not ok then
		state.status = mod:localize("lib_status_delete_failed")
		mod.dl.log.error("block library: could not delete '%s': %s", entry.name, tostring(reason))
		return
	end

	BlockLibrary.refresh()
	state.selected = nil
	state.status = mod:localize("lib_status_deleted")
	local entries = LibraryController.entries(state)
	if entries[1] then
		LibraryController.select_entry(state, entries[1])
		state.status = mod:localize("lib_status_deleted")
	end
end

---@param state BlockLibraryState
function LibraryController.sync_tags(state)
	local catalogue = BlockLibrary.catalogue()
	if state.tag_catalogue == catalogue then
		return
	end
	local was_seen = state.tag_catalogue ~= nil
	state.tag_catalogue = catalogue
	if not was_seen then

		return
	end
	state.tag_menu = nil
	if not state.tag then
		return
	end
	local cats = BlockLibrary.categories()
	local entries = BlockLibrary.entries_in(cats[state.cat])
	for i = 1, #entries do
		if has_tag(entries[i], state.tag) then
			return
		end
	end
	state.tag = nil
	state.scroll_row = 0
	state.scroll_accum = 0
end

---@param ctx BlockLibraryCtx
---@return table
local function tag_menu_ctx(ctx)
	local state = ctx.state
	return {
		state = state.tag_menu,
		search_token = TAG_SEARCH_TOKEN,
		box = ctx.lay and ctx.lay.entries.filter.tag,
		hover = ctx.hover and ctx.hover.tag_option,
		set_hover = function(index)
			ctx.hover.tag_option = index
		end,
		close = function()
			state.tag_menu = nil
		end,

		edit = function(ctrl, value)
			ctrl.set(value)
		end,
		opts = {
			no_outline = true,
		},
	}
end

---@param ctx BlockLibraryCtx
---@return LibraryLayout?
function LibraryController.layout(ctx)
	local state = ctx.state
	if not state then
		return nil
	end
	local cats = BlockLibrary.categories()
	if state.cat > #cats then
		state.cat = 1
	end

	local first_external_cat = nil
	for i = 1, #cats do
		if cats[i].kind == "mod" and not cats[i].shipped then
			first_external_cat = i
			break
		end
	end

	DropdownController.update(tag_menu_ctx(ctx))
	LibraryController.sync_tags(state)

	if TextField.is_focused(SEARCH_TOKEN) then
		local typed = TextField.text()
		if typed ~= (state.search or "") then
			LibraryController.search_ctrl(state).set(typed)
		end
	end

	local details = LibraryController.details(state)
	local n_bind = details and #details.bind_options or 0

	local can_update = details ~= nil and (details.update_count or 0) > 0

	local panel = ctx.panel
	local n_entries = #LibraryController.entries(state)
	local lay = Layout.layout(
		panel.x,
		panel.y,
		panel.w,
		#cats,
		first_external_cat,
		n_bind,
		LibraryController.header(state) ~= nil,
		can_update,
		LibraryController.action_widths(state, ctx.ui),
		state.editing == true,
		n_entries,
		state.expanded,
		#LibraryController.expanded_tags(state),
		state.cat_scroll,
		details ~= nil and details.requires_line ~= nil
	)

	state.cat_scroll = lay.categories.scroll
	lay.entries.n_entries = n_entries
	lay.entries.max_scroll = Layout.max_scroll(n_entries, lay.entries.visible_rows)
	if state.scroll_row > lay.entries.max_scroll then
		state.scroll_row = lay.entries.max_scroll
	end
	return lay
end

---@return integer row
---@return number accum
local function wheel(view_input, row, accum, max_scroll)
	local axis = view_input and view_input:get("scroll_axis")
	local delta = axis and axis[2] and (axis[2] * 2) or 0
	if delta ~= 0 then
		accum = accum + delta
	end
	while accum >= 1 do
		row = row - 1
		accum = accum - 1
	end
	while accum <= -1 do
		row = row + 1
		accum = accum + 1
	end
	if row < 0 then
		row = 0
	elseif row > max_scroll then
		row = max_scroll
	end
	return row, accum
end

---@param ctx BlockLibraryCtx
---@param view_input table?
function LibraryController.handle_scroll(ctx, view_input)
	local lay, state = ctx.lay, ctx.state
	if not lay or not state then
		return
	end

	if state.tag_menu then
		DropdownController.handle_scroll(tag_menu_ctx(ctx), view_input)
		return
	end

	if ctx.hover.cats and lay.categories.max_scroll > 0 then
		state.cat_scroll, state.cat_scroll_accum =
			wheel(view_input, state.cat_scroll or 0, state.cat_scroll_accum or 0, lay.categories.max_scroll)
		return
	end
	local max_scroll = lay.entries.max_scroll
	if max_scroll <= 0 then
		state.scroll_row = 0
		state.scroll_accum = 0
		return
	end
	state.scroll_row, state.scroll_accum = wheel(view_input, state.scroll_row, state.scroll_accum, max_scroll)
end

---@param ctx BlockLibraryCtx
---@param cx number
---@param cy number
---@param pressed boolean
---@return boolean consumed
function LibraryController.interact(ctx, cx, cy, pressed)
	local lay, state = ctx.lay, ctx.state
	if not lay or not state then
		return false
	end
	LibraryController.clear_hover(ctx)

	if in_rect(cx, cy, PanelHeader.close_rect(ctx.panel)) then
		ctx.hover.close = true
		if pressed then
			ctx.close()
		end
		return true
	end
	if in_rect(cx, cy, lay.title) then
		if pressed then
			ctx.begin_drag(cx, cy)
		end
		return true
	end

	ctx.hover.cats = in_rect(cx, cy, lay.categories.bounds) or nil

	if state.tag_menu and DropdownController.interact(tag_menu_ctx(ctx), cx, cy, pressed) then
		return true
	end

	if in_rect(cx, cy, lay.entries.filter.tag) then
		ctx.hover.tag = true
		if pressed then

			state.tag_menu = state.tag_menu == nil
					and DropdownController.open_state(LibraryController.tag_ctrl(state), TAG_SEARCH_TOKEN)
				or nil
		end
		return true
	end

	if in_rect(cx, cy, lay.entries.filter.search) then
		ctx.hover.search = true
		if pressed then

			ctx.press_textbox(LibraryController.search_ctrl(state), lay.entries.filter.search, cx, cy, false)
		end
		return true
	end

	local entries = LibraryController.entries(state)
	local base = state.scroll_row
	for s = 1, #lay.entries.cells do
		local entry = entries[base + s]
		if entry and in_rect(cx, cy, lay.entries.cells[s]) then
			ctx.hover.slot = s
			if pressed then
				LibraryController.select_entry(state, entry)
			end
			return true
		end
	end

	if state.delete_open then

		local index, option = Dropdown.option_at(lay.details.delete, DELETE_OPTIONS, 0, cx, cy)
		if option then
			ctx.hover.delete_option = index
			if pressed then
				state.delete_open = nil
				LibraryController.delete(ctx)
			end
			return true
		end
		if pressed and not in_rect(cx, cy, lay.details.delete) then
			state.delete_open = nil
		end
	end

	local details = LibraryController.details(state)
	if details and details.origin == "user" and not state.editing and in_rect(cx, cy, lay.details.delete) then
		ctx.hover.delete = true
		if pressed then
			state.delete_open = (not state.delete_open) or nil
		end
		return true
	end

	for i = 1, #lay.details.edit_fields do
		if in_rect(cx, cy, lay.details.edit_fields[i]) then
			ctx.hover.edit_field = i
			if pressed then
				ctx.press_textbox(LibraryController.edit_ctrls(state)[i], lay.details.edit_fields[i], cx, cy, false)
			end
			return true
		end
	end

	if in_rect(cx, cy, lay.frame) then

		if pressed then
			TextField.commit()
		end
		return true
	end
	return false
end

---@return integer?
local function focused_edit_field()
	for i = 1, #EDIT_FIELDS do
		if TextField.is_focused(EDIT_FIELDS[i].token) then
			return i
		end
	end
	return nil
end

---@param d Draw
---@param ctx BlockLibraryCtx
---@param z number
function LibraryController.draw(d, ctx, z)
	local lay, state = ctx.lay, ctx.state
	if not lay or not state then
		return
	end

	local cats = BlockLibrary.categories()
	local entries = LibraryController.entries(state)
	local details = LibraryController.details(state)

	local tag_rows, tag_row_active = LibraryController.expanded_tags(state)
	local title = mod:localize("panel_library_title_dynamic", cat_caption(cats[state.cat]), #entries)
	if state.status then
		title = mod:localize("panel_library_title_status", title, state.status)
	end

	LibraryPanel.draw(d, ctx.panel, z, lay, DragController.is_panel_drag(ctx.drag, ctx.panel), {
		title = title,
		close_hover = ctx.hover.close,
		cats = cat_buttons(cats),
		cat_index = state.cat,
		cat_tags = tag_rows,
		cat_tag_active = tag_row_active,
		header = LibraryController.header(state),
		search_ctrl = LibraryController.search_ctrl(state),
		search_focused = TextField.is_focused(SEARCH_TOKEN),
		search_hovered = ctx.hover.search,
		tag_ctrl = LibraryController.tag_ctrl(state),
		tag_open = state.tag_menu ~= nil,
		tag_hovered = ctx.hover.tag == true,

		draw_tag_popup = function(dd, popup_z)
			DropdownController.draw_popup(dd, tag_menu_ctx(ctx), popup_z)
		end,
		cat_scroll = state.cat_scroll or 0,
		hover_slot = ctx.hover.slot,
		entries = entries,
		selected_id = state.selected,
		scroll_row = state.scroll_row,
		details = details,
		editing = state.editing == true,
		edit_ctrls = LibraryController.edit_ctrls(state),
		edit_labels = LibraryController.edit_labels(),
		edit_focused = focused_edit_field(),
		edit_hovered = ctx.hover.edit_field,
		bind_to = state.bind_to,
		delete_ctrl = LibraryController.delete_ctrl(state, ctx),
		delete_open = state.delete_open == true,
		delete_hovered = ctx.hover.delete == true,
		delete_hover_index = ctx.hover.delete_option,
		can_add = details ~= nil,
		on_select_cat = function(idx)
			state.expanded = state.expanded ~= idx and idx or nil
			LibraryController.select_cat(state, idx)
		end,
		on_select_cat_tag = function(idx)
			LibraryController.press_tag_row(state, idx)
		end,
		on_add = function()
			LibraryController.add(ctx)
		end,
		on_bind = function(slot)
			state.bind_to = slot
		end,
		on_edit = function()
			LibraryController.toggle_edit(ctx)
		end,
		on_save_edit = function()
			LibraryController.save_edit(ctx)
		end,
		on_update = function()
			LibraryController.update(ctx)
		end,
	})
end

local BUTTON_TEXT_PAD = 12
local DROPDOWN_TEXT_PAD = 18

---@param state BlockLibraryState?
---@param ui table?  this frame's renderer; TextMetrics falls back to an average-glyph estimate
---@return table? widths  { edit_w, delete_w }
function LibraryController.action_widths(state, ui)
	local entry = state and state.selected and BlockLibrary.get(state.selected)
	if not entry or entry.origin ~= "user" then
		return nil
	end
	local edit_face = state.editing and mod:localize("lib_cancel_edit") or mod:localize("lib_edit")
	return {
		edit_w = math.ceil(TextMetrics.measure(ui, edit_face)) + BUTTON_TEXT_PAD * 2,
		delete_w = math.ceil(TextMetrics.measure(ui, mod:localize("lib_delete_menu")))
			+ DROPDOWN_TEXT_PAD * 2
			+ C.PANEL.STEP_W,
	}
end

---@param state BlockLibraryState
---@return table[] ctrls
function LibraryController.edit_ctrls(state)
	local ctrls = {}
	for i = 1, #EDIT_FIELDS do
		ctrls[i] = {
			token = EDIT_FIELDS[i].token,

			plain = true,
			get = function()
				return state.edit and state.edit[i] or ""
			end,
			set = function(text)
				if state.edit then
					state.edit[i] = text
				end
			end,
		}
	end
	return ctrls
end

---@return string[]
function LibraryController.edit_labels()
	local labels = {}
	for i = 1, #EDIT_FIELDS do
		labels[i] = mod:localize(EDIT_FIELDS[i].label_key, EDIT_FIELDS[i].max)
	end
	return labels
end

mod.hud_studio_block_library_controller = LibraryController

return LibraryController
