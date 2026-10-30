---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_details_model then
	return mod.hud_studio_block_library_details_model
end

local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local Session = mod:core(mod.hud_studio_session, "document/session")
local LibraryInsert = mod:core(mod.hud_studio_library_insert, "document/library_insert")

---@class LibraryDetailsView
---@field origin LibraryOrigin   "user" draws Edit and Delete
---@field is_folder boolean
---@field label string
---@field summary string?
---@field tags_line string        the tags, or "none"
---@field nodes_line string       node count, with the block count for a folder
---@field tiers_line string?      nodes per update tier
---@field tiers_warn boolean      some node updates every frame
---@field sources_line string
---@field saved_line string?
---@field requires_line string?   nil when the entry declares no requirements
---@field requires_missing boolean  some requirement is not installed: drawn as a warning
---@field update_count integer    canvas blocks this entry would update (refreshed on every read)
---@field bind_options string[]   see LibraryDetails
---@field bind_from string?

---@class BlockLibraryDetailsModel
local DetailsModel = {}

DetailsModel.updatable = LibraryInsert.updatable

---@param id string
---@return LibraryDetailsView?
local function compose(id)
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
		update_count = #DetailsModel.updatable(entry),
		label = entry.label,
		summary = entry.summary,
		tags_line = tags_line,
		nodes_line = nodes_line,
		tiers_line = derived.tiers
			and mod:localize("lib_tier_line", derived.tiers.data, derived.tiers.animation, derived.tiers.frame),
		tiers_warn = derived.tiers ~= nil and derived.tiers.frame > 0,
		sources_line = sources_line,
		saved_line = entry.saved_at and mod:localize("lib_saved_line", entry.saved_at) or nil,
		bind_options = derived.bind_options,
		bind_from = derived.bind_from,
	}
end

---@param state BlockLibraryState?
---@return LibraryDetailsView?
function DetailsModel.details(state)
	local id = state and state.selected
	if not id then
		return nil
	end

	local catalogue = BlockLibrary.catalogue()
	local cached = state._details
	if cached and state._details_id == id and state._details_catalogue == catalogue then

		cached.update_count = #DetailsModel.updatable(BlockLibrary.get(id))
		return cached
	end

	local details = compose(id)
	state._details = details
	state._details_id = id
	state._details_catalogue = catalogue
	return details
end

---@param state BlockLibraryState
---@param entry LibraryCatalogueEntry
---@return LibraryDetails?
function DetailsModel.tile_binds(state, entry)
	local catalogue = BlockLibrary.catalogue()
	local memo = state._binds
	if not memo or memo.catalogue ~= catalogue then
		memo = { catalogue = catalogue, by_id = {} }
		state._binds = memo
	end
	local derived = memo.by_id[entry.id]
	if derived == nil then
		local data = BlockLibrary.load(entry.id)
		derived = data and BlockLibrary.details(data) or false
		memo.by_id[entry.id] = derived
	end
	return derived or nil
end

mod.hud_studio_block_library_details_model = DetailsModel

return DetailsModel
