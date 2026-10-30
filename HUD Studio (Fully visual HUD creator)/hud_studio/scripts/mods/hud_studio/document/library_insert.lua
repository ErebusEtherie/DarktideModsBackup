---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_library_insert then
	return mod.hud_studio_library_insert
end

local Session = mod:core(mod.hud_studio_session, "document/session")
local History = mod:core(mod.hud_studio_history, "document/history")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")
local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")

local LibraryInsert = {}

---@param wanted string
---@param variables VariableData[]?  the group's variables, as the saved group carries them
---@return string? folder  nil when it could not be created
---@return string? why
function LibraryInsert.create_group(wanted, variables)
	local folder = Session.free_folder_name(Schema.is_valid_folder_name(wanted) and wanted or Schema.slugify(wanted))
	local ok, why = Session.folder_create(folder, variables)
	if not ok then
		return nil, why
	end
	return folder
end

---@param blocks BlockData[]
---@param folder string?
---@param what string  named in the log when a block fails
---@return integer added
---@return integer? last_index
function LibraryInsert.insert_blocks(blocks, folder, what)
	local added, last_index = 0, nil
	for i = 1, #blocks do
		blocks[i].folder = folder
		local index, why = Session.insert_block(blocks[i])
		if index then
			last_index = index
			added = added + 1
		else
			mod.dl.log.error("could not add a block of '%s': %s", tostring(what), tostring(why))
		end
	end
	return added, last_index
end

---@class LibraryAddResult
---@field failed "load"|"add"|nil  nothing went in: the entry did not load, or nothing inserted
---@field added integer
---@field skipped integer?         nodes prepare could not re-point
---@field folder string?           the group a saved folder came back as
---@field last_index integer?      where the last block landed, to reveal

---@param id string
---@param label string?   the entry's label, which names a group
---@param bind_from string?
---@param bind_to string?
---@return LibraryAddResult
function LibraryInsert.add_entry(id, label, bind_from, bind_to)
	local blocks, skipped, is_folder = BlockLibrary.prepare(id, nil, bind_from, bind_to)
	if not blocks then
		mod.dl.log.error("block library: could not prepare '%s': %s", tostring(id), tostring(skipped))
		return { failed = "load", added = 0 }
	end

	History.begin()
	local folder = nil
	if is_folder then
		local why
		local saved = BlockLibrary.load(id)
		folder, why = LibraryInsert.create_group(label or "", saved and saved.variables)
		if not folder then
			History.commit()
			mod.dl.log.error("block library: could not create a group for '%s': %s", tostring(id), tostring(why))
			return { failed = "add", added = 0 }
		end

		local entry = BlockLibrary.get(id)
		local record = Session.folder_record(folder)
		local source = BlockLibrary.load(id)
		if record and entry and entry.origin == "user" and source then
			record.export_mod = entry.workspace
			record.save_name = entry.name
			record.summary = source.summary
			record.tags = source.tags and { unpack(source.tags) } or nil
			record.mod_version = source.mod_version
			Session.save_canvas()
		end
	end

	local added, last_index = LibraryInsert.insert_blocks(blocks, folder, id)
	History.commit()
	return {
		failed = added == 0 and "add" or nil,
		added = added,
		skipped = skipped,
		folder = folder,
		last_index = last_index,
	}
end

---@param id string
---@param old Block  a copy on the canvas
---@return BlockData[]? blocks
local function prepared_update(id, old)
	local bind_from, bind_to = old.origin.bind_from, old.origin.bind_to
	if bind_to then
		local record = BlockLibrary.load(id)
		local derived = record and BlockLibrary.details(record)
		bind_from = derived and derived.bind_from or bind_from
	end

	local blocks, reason = BlockLibrary.prepare(id, nil, bind_from, bind_to)
	if not blocks or not blocks[1] then
		mod.dl.log.error("block library: could not load update for '%s': %s", tostring(id), tostring(reason))
		return nil
	end

	for i = 1, #blocks do
		local origin = blocks[i].origin
		if bind_to and origin and not origin.bind_to then
			origin.bind_from, origin.bind_to = bind_from, bind_to
		end
	end
	return blocks
end

---@param id string
---@param targets integer[]
---@return integer updated
---@return Block? last
local function update_blocks(id, targets)
	local updated, last = 0, nil
	for t = 1, #targets do
		local bi = targets[t]
		local blocks = prepared_update(id, Session.block_at(bi))
		if not blocks then
			break
		end
		local ok, why = Session.update_block(bi, blocks[1], blocks[1].origin)
		if ok then
			updated = updated + 1
			last = Session.block_at(bi)
		else
			mod.dl.log.error("block library: could not update block %d: %s", bi, tostring(why))
		end
	end
	return updated, last
end

---@param id string
---@param folder string?
---@param indices integer[]
---@return integer updated
---@return Block? last
local function update_group(id, folder, indices)
	local fresh = prepared_update(id, Session.block_at(indices[1]))
	if not fresh then
		return 0, nil
	end
	local fresh_at = {}
	for i = 1, #fresh do
		fresh_at[fresh[i].origin.member] = i
	end

	local placed, gone = {}, {}
	local updated, last = 0, nil
	local shift_x, shift_y, shifts = 0, 0, 0
	for k = 1, #indices do
		local bi = indices[k]
		local old = Session.block_at(bi)
		local fi = fresh_at[old.origin.member]
		if not fi or placed[fi] then
			gone[#gone + 1] = old
		else

			shift_x = shift_x + (old.offset[1] - fresh[fi].offset[1])
			shift_y = shift_y + (old.offset[2] - fresh[fi].offset[2])
			shifts = shifts + 1
			local ok, why = Session.update_block(bi, fresh[fi], fresh[fi].origin)
			if ok then
				updated = updated + 1
			else
				mod.dl.log.error("block library: could not update block %d: %s", bi, tostring(why))
			end
			placed[fi] = Session.block_at(bi)
			last = placed[fi]
		end
	end

	for g = 1, #gone do

		local moved, why = Session.set_block_folder(Session.index_of(gone[g]), Session.TRASH_FOLDER)
		if not moved then
			mod.dl.log.error("block library: could not remove a block the group dropped: %s", tostring(why))
		end
	end

	if shifts > 0 then
		shift_x, shift_y = shift_x / shifts, shift_y / shifts
	end
	for fi = 1, #fresh do
		if not placed[fi] then
			local at
			for below = fi - 1, 1, -1 do
				if placed[below] then
					at = Session.index_of(placed[below]) + 1
					break
				end
			end
			for above = fi + 1, at and 0 or #fresh do
				if placed[above] then
					at = Session.index_of(placed[above])
					break
				end
			end
			local data = fresh[fi]
			data.folder = folder
			data.offset[1], data.offset[2] = data.offset[1] + shift_x, data.offset[2] + shift_y
			local index, why = Session.insert_block(data, at)
			if index then
				updated = updated + 1
				placed[fi] = Session.block_at(index)
				last = placed[fi]
			else
				mod.dl.log.error("block library: could not add a block the group gained: %s", tostring(why))
			end
		end
	end

	local shipped = BlockLibrary.load(id)
	if folder and shipped then
		Session.set_folder_variables(folder, shipped.variables)
	end
	return updated, last
end

---@param id string
---@param targets integer[]
---@return integer updated
---@return Block? last
local function update_groups(id, targets)

	local copies, order = {}, {}
	for t = 1, #targets do
		local block = Session.block_at(targets[t])
		local key = Session.folder_of(block) or ""
		if not copies[key] then
			copies[key] = {}
			order[#order + 1] = key
		end
		copies[key][#copies[key] + 1] = block
	end

	local updated, last = 0, nil
	for o = 1, #order do
		local indices = {}
		for m = 1, #copies[order[o]] do
			indices[m] = Session.index_of(copies[order[o]][m])
		end
		local count, block = update_group(id, order[o] ~= "" and order[o] or nil, indices)
		updated = updated + count
		last = block or last
	end
	return updated, last
end

---@param id string
---@param is_group boolean
---@param targets integer[]
---@return integer updated
---@return Block? last
function LibraryInsert.update_copies(id, is_group, targets)
	History.begin()
	local updated, last
	if is_group then
		updated, last = update_groups(id, targets)
	else
		updated, last = update_blocks(id, targets)
	end
	History.commit()
	return updated, last
end

---@param block Block?
---@return LibraryCatalogueEntry?
function LibraryInsert.shipped_entry(block)
	if not Session.is_mod_block(block) then
		return nil
	end
	local is_group = Session.is_group_member(block)
	local entries = BlockLibrary.catalogue()
	for i = 1, #entries do
		local entry = entries[i]
		if BlockLibrary.origin_matches(block.origin, entry) and (entry.kind == "folder") == is_group then
			return entry
		end
	end
	return nil
end

---@param name string?
---@return Block?
function LibraryInsert.group_member(name)
	local blocks = Session.blocks()
	for i = 1, #blocks do
		if Session.folder_of(blocks[i]) == name and Session.is_group_member(blocks[i]) then
			return blocks[i]
		end
	end
	return nil
end

---@param block Block?
---@return integer updated  0 when there is nothing shipped to reset to
---@return Block? last
function LibraryInsert.reset(block)
	local entry = LibraryInsert.shipped_entry(block)
	if not entry then
		return 0, nil
	end
	local is_group = entry.kind == "folder"
	local targets = {}
	if is_group then
		local folder = Session.folder_of(block)
		local blocks = Session.blocks()
		for i = 1, #blocks do
			if Session.folder_of(blocks[i]) == folder and BlockLibrary.origin_matches(blocks[i].origin, entry) then
				targets[#targets + 1] = i
			end
		end
	else
		targets[1] = Session.index_of(block)
	end
	return LibraryInsert.update_copies(entry.id, is_group, targets)
end

---@param entry LibraryCatalogueEntry?
---@return integer[] indices
function LibraryInsert.updatable(entry)
	local out = {}
	if not entry then
		return out
	end
	local is_group = entry.kind == "folder"
	local blocks = Session.blocks()
	for i = 1, #blocks do
		local block = blocks[i]
		if
			BlockLibrary.has_update(block.origin, entry)
			and (block.origin.member ~= nil) == is_group
			and not (is_group and Session.is_trashed(block))
		then
			out[#out + 1] = i
		end
	end
	return out
end

---@param owner string?
---@return integer updated  blocks written
function LibraryInsert.keep_updated(owner)

	local blocks = Session.blocks()
	local has_copy = false
	for i = 1, #blocks do
		local origin = blocks[i].origin
		if type(origin) == "table" and (owner == nil or origin.mod == owner) then
			has_copy = true
			break
		end
	end
	if not has_copy then
		return 0
	end

	local entries = BlockLibrary.catalogue()
	local updated = 0
	for i = 1, #entries do
		local entry = entries[i]
		if entry.owner and (owner == nil or entry.owner == owner) and BlockLibrary.keeps_updated(entry.owner) then
			local targets = LibraryInsert.updatable(entry)
			if #targets > 0 then
				updated = updated + LibraryInsert.update_copies(entry.id, entry.kind == "folder", targets)
			end
		end
	end
	return updated
end

mod.hud_studio_library_insert = LibraryInsert

return LibraryInsert
