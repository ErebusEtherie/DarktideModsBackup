---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_query then
	return mod.hud_studio_block_library_query
end

local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local Captions =
	mod:core(mod.hud_studio_block_library_captions, "hud/editor/elements/block_library/block_library_captions")
local BannerModel =
	mod:core(mod.hud_studio_block_library_banner_model, "hud/editor/elements/block_library/block_library_banner_model")

---@alias LibraryRow LibraryCatalogueEntry|{ heading: string }

---@class BlockLibraryQuery
local Query = {}

Query.ANY_TAG = "*"

Query.EMPTY = {}

---@param entry LibraryCatalogueEntry
---@param tag string
---@return boolean
function Query.has_tag(entry, tag)
	for i = 1, #entry.tags do
		if entry.tags[i] == tag then
			return true
		end
	end
	return false
end

---@param state BlockLibraryState?
---@return string?
local function search_query(state)
	return state and state.search and state.search ~= "" and string.lower(state.search) or nil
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

---@param cats LibraryCategory[]
---@return integer?
function Query.first_mod_cat(cats)
	for i = 1, #cats do
		if cats[i].kind == "mod" then
			return i
		end
	end
	return nil
end

---@param state BlockLibraryState?
---@return LibraryCatalogueEntry[]
function Query.entries(state)
	local cats = BlockLibrary.categories()
	local cat = state and cats[state.cat]
	local entries = BlockLibrary.entries_in(cat)
	if not state then
		return entries
	end

	local query = search_query(state)
	local tag = state.tag
	if not query and not tag then
		return entries
	end

	local out = {}
	for i = 1, #entries do
		local entry = entries[i]
		if (not query or matches_search(entry, query)) and (not tag or Query.has_tag(entry, tag)) then
			out[#out + 1] = entry
		end
	end
	return out
end

---@param state BlockLibraryState
---@return LibraryRow[]
function Query.rows(state)
	local catalogue = BlockLibrary.catalogue()
	local memo = state._rows
	if
		memo
		and memo.catalogue == catalogue
		and memo.cat == state.cat
		and memo.search == state.search
		and memo.tag == state.tag
	then
		return memo.rows
	end

	local entries = Query.entries(state)
	local rows = entries
	if not BannerModel.banner(state) then
		local cats = BlockLibrary.categories()
		local last_index = nil
		rows = {}
		for i = 1, #entries do
			local index = BlockLibrary.category_index_of(entries[i])
			if index ~= last_index then
				last_index = index
				rows[#rows + 1] = { heading = Captions.cat_caption(cats[index]) }
			end
			rows[#rows + 1] = entries[i]
		end
	end

	state._rows =
		{ catalogue = catalogue, cat = state.cat, search = state.search, tag = state.tag, rows = rows, entries = entries }
	return rows
end

---@param state BlockLibraryState
---@return LibraryCatalogueEntry[]
function Query.grid_entries(state)
	Query.rows(state)
	return state._rows.entries
end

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
function Query.tag_options(state)
	local options = { { text = mod:localize("lib_tag_filter_all"), value = Query.ANY_TAG } }
	local cat = state and BlockLibrary.categories()[state.cat]
	if not cat then
		return options
	end
	local names = cat_tags(cat, search_query(state), state.tag)
	for i = 1, #names do
		options[#options + 1] = { text = names[i], value = names[i] }
	end
	return options
end

---@param state BlockLibraryState?
---@return string[] names
---@return integer? active  the row holding state.tag
function Query.expanded_tags(state)
	if not state or not state.expanded then
		return Query.EMPTY, nil
	end
	local cat = BlockLibrary.categories()[state.expanded]
	if not cat or cat.kind == "all" then
		return Query.EMPTY, nil
	end
	local names = cat_tags(cat, search_query(state), state.cat == state.expanded and state.tag or nil)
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

mod.hud_studio_block_library_query = Query

return Query
