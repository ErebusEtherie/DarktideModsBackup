---@class mod : DMFMod
local mod = get_mod("hud_studio")

if mod.hud_studio_store then
	return mod.hud_studio_store
end

local Schema = mod:core(mod.hud_studio_schema, "document/schema")
local Serialize = mod:core(mod.hud_studio_serialize, "document/serialize")
local ModInfo = mod:core(mod.hud_studio_mod_info, "document/mod_info")
local History = mod:core(mod.hud_studio_history, "document/history")
local Variables = mod:core(mod.hud_studio_variables, "document/variables")
local WorkspaceFunctions = mod:core(mod.hud_studio_workspace_functions, "document/workspace_functions")

local _io = Mods.lua.io
local _os = Mods.lua.os
local _loadstring = Mods.lua.loadstring
local setfenv = setfenv

local File = mod.dl.file

---@class LibraryEntry
---@field name string       on-disk name, also the filename under blocks/library/
---@field label string      display label, seeded from the block's own at save time
---@field summary string?    the details pane's description
---@field kind "block"|"folder"  a single block, or a bundle of them saved as a folder
---@field block_count integer?   members, on folder entries only
---@field requires string[]?     mod ids the saved block (or any member of a folder) needs
---@field tags string[]?         the block's own tags
---@field saved_at string?  save stamp
---@field relpath string?   mod workspaces: the block's path inside the mod, pinned at first export
---@field synced boolean?   mod workspaces: exported since it was last saved. A save drops it.

---@class WorkspaceIndex
---@field entries LibraryEntry[]  library grid order, and the manifest order
---@field id string?          mod workspaces: the mod id, case preserved. Also the mod's folder name
---@field broken string?      why the file on disk did not read. Set, the index takes no write
---@field hidden boolean?     mod workspaces: removed from the library, its folder kept
---@field functions WorkspaceFunctionRecord[]  the workspace's functions (document/workspace_functions). Shipped by every manifest write
---@field functions_dirty boolean?  mod workspaces: a function changed since the last manifest write

---@class Store
local Store = {}

---@return string
local function root_dir()
	return File.appdata()
end

---@type string?
local active_profile
local profile_resolved = false
---@type fun()
local resolve_profile

---@return string
local function blocks_dir()
	if not profile_resolved then
		resolve_profile()
	end
	if active_profile then
		return root_dir() .. "profiles/" .. active_profile .. "/"
	end
	return root_dir() .. "blocks/"
end

---@param name string
---@return string
local function block_path(name)
	return blocks_dir() .. name .. ".lua"
end

local function index_path()
	return blocks_dir() .. "index.lua"
end

local function canvas_path()
	return blocks_dir() .. "canvas.lua"
end

---@param text string
---@param chunk_name string
---@param untrusted boolean?
---@return table? value
---@return string? reason
local function compile_table(text, chunk_name, untrusted)

	if untrusted and text:byte(1) == 27 then
		return nil, "not a text file"
	end

	local chunk, err = _loadstring(text, chunk_name)
	if not chunk then
		return nil, err
	end
	if untrusted then
		setfenv(chunk, {})
	end

	local ok, value = pcall(chunk)
	if not ok then
		return nil, tostring(value)
	end
	if type(value) ~= "table" then
		return nil, "file did not return a table"
	end
	return value
end

---@param path string
---@param chunk_name string
---@return table? value
---@return string? reason
local function read_table(path, chunk_name)
	local text, missing = File.read(path)
	if not text then
		return nil, missing
	end
	return compile_table(text, chunk_name)
end

---@param path string
---@param value table
---@return boolean ok
---@return string? reason
local function write_table(path, value)
	local ok, body = pcall(Serialize.to_source, value)
	if not ok then
		return false, "serialize failed: " .. tostring(body)
	end

	File.ensure_dir(File.dir_of(path))

	local f = _io.open(path, "w+")
	if not f then
		return false, "could not open file for writing"
	end
	local wrote, write_err = f:write(body)
	f:close()
	if not wrote then
		return false, "write failed: " .. tostring(write_err)
	end
	return true
end

---@param path string
---@return table? value
---@return string? reason
function Store.read_untrusted(path)
	local text, missing = File.read(path)
	if not text then
		return nil, missing
	end
	return compile_table(text, path, true)
end

Store.write_table = write_table

---@return table? index
---@return string? reason
local function read_index()
	local idx, reason = read_table(index_path(), "hud_studio_index")
	if not idx then
		if reason == "no such file" then
			return { blocks = {} }
		end
		return nil, reason
	end
	local valid, why = Schema.validate_index(idx)
	if not valid then
		return nil, why
	end
	return idx
end

---@return string[]
function Store.list()
	local idx, reason = read_index()
	if not idx then
		mod.dl.log.error(
			"%s does not read, so no block is listed: %s",
			Store.display_path(index_path()),
			tostring(reason)
		)
		return {}
	end
	return idx.blocks
end

---@param names string[]
---@return boolean ok
---@return string? reason
function Store.write_index(names)
	local idx = { version = Schema.CURRENT_VERSION, blocks = names }
	local valid, reason = Schema.validate_index(idx)
	if not valid then
		return false, reason
	end

	local on_disk, why = read_index()
	if not on_disk then
		return false, "index.lua on disk does not read: " .. tostring(why)
	end
	return write_table(index_path(), idx)
end

---@return CanvasData? canvas
---@return string? reason
function Store.load_canvas()
	local canvas, reason = read_table(canvas_path(), "hud_studio_canvas")
	if not canvas then
		return nil, reason
	end
	local valid, why = Schema.validate_canvas(canvas)
	if not valid then
		return nil, why
	end
	return canvas
end

---@param canvas CanvasData
---@return boolean ok
---@return string? reason
function Store.save_canvas(canvas)
	local valid, reason = Schema.validate_canvas(canvas)
	if not valid then
		return false, reason
	end
	return write_table(canvas_path(), canvas)
end

---@param name string
---@return BlockData? block
---@return string? reason
function Store.load_block(name)
	if not Schema.is_valid_name(name) then
		return nil, "invalid block name"
	end
	local block, reason = read_table(block_path(name), "hud_studio_block:" .. name)
	if not block then
		return nil, reason
	end
	local valid, why = Schema.validate_block(block)
	if not valid then
		return nil, why
	end

	block.name = name

	if block.version < Schema.CURRENT_VERSION then
		local backup = blocks_dir() .. "backup/" .. name .. ".v" .. tostring(block.version) .. ".lua"
		if not File.file_exists(backup) then
			File.copy(block_path(name), backup)
		end
	end
	return Schema.migrate_block(block)
end

---@return BlockData[] blocks
---@return string[] failed
function Store.load_all()
	local out, failed = {}, {}
	local names = Store.list()
	for i = 1, #names do
		local block, reason = Store.load_block(names[i])
		if block then
			out[#out + 1] = block
		elseif reason ~= "no such file" then
			failed[#failed + 1] = names[i]
			mod.dl.log.error(
				"block '%s' could not be loaded and is left untouched on disk: %s",
				names[i],
				tostring(reason)
			)
		end
	end
	return out, failed
end

local RESERVED_NAME = "that name is reserved (index, canvas and hud_studio_blocks are HUD Studio's own files)"

---@param block BlockData
---@return boolean ok
---@return string? reason
function Store.save_block(block)
	local valid, reason = Schema.validate_block(block)
	if not valid then
		return false, reason
	end
	if Schema.is_reserved_name(block.name) then
		return false, RESERVED_NAME
	end
	return write_table(block_path(block.name), block)
end

---@return string?
local function stamp_now()
	return File.stamp("%Y-%m-%d %H:%M")
end

---@param workspace string?
---@return string
local function library_dir(workspace)
	if workspace then
		return root_dir() .. "workspaces/" .. workspace .. "/"
	end

	return root_dir() .. "blocks/library/"
end

---@param name string
---@param workspace string?
---@return string
local function library_path(name, workspace)
	return library_dir(workspace) .. name .. ".lua"
end

---@param workspace string?
---@return string
local function library_index_path(workspace)
	return library_dir(workspace) .. "index.lua"
end

Store.EXPORT_DIR = "hud_studio_blocks"

Store.RESERVED_IDS = { hud_studio = true, dmf = true, base = true }

---@param id string
---@return boolean
function Store.is_reserved(id)
	local lowered = string.lower(id)

	if lowered == string.lower(mod:get_name()) and mod:get("debug") then
		return false
	end
	return Store.RESERVED_IDS[lowered] == true
end

local RESERVED = "reserved workspace id"

Store.MY_WORKSPACE = ""
local MY_WORKSPACE = Store.MY_WORKSPACE

---@type table<string, WorkspaceIndex>
local library_index_cache = {}

---@param workspace string?
---@return string
local function cache_key(workspace)
	return workspace and string.lower(workspace) or MY_WORKSPACE
end

local UNREADABLE = "index.lua could not be read and is left untouched"

---@param workspace string?
---@return WorkspaceIndex
local function read_library_index(workspace)
	if workspace ~= nil and not Schema.is_valid_name(workspace) then
		return { entries = {}, functions = {} }
	end
	local cached = library_index_cache[cache_key(workspace)]
	if cached then
		return cached
	end
	local index = { entries = {}, functions = {} }
	library_index_cache[cache_key(workspace)] = index
	local idx, reason = read_table(library_index_path(workspace), "hud_studio_library_index")
	if not idx and reason == "no such file" then
		return index
	end
	if not idx or type(idx.entries) ~= "table" then
		index.broken = reason or "it has no entries"

		if workspace then
			index.id = workspace
		end
		mod.dl.log.error("%s: %s", Store.display_path(library_index_path(workspace)), index.broken)
		return index
	end
	if workspace then

		local stored_id = idx.id
		local same = type(stored_id) == "string" and string.lower(stored_id) == string.lower(workspace)
		index.id = same and stored_id or workspace
		index.hidden = idx.hidden == true or nil
		index.functions_dirty = idx.functions_dirty == true or nil
	end
	index.functions =
		WorkspaceFunctions.clean(idx.functions, mod.dl.log.error, Store.display_path(library_index_path(workspace)))
	local out = index.entries
	for i = 1, #idx.entries do
		local entry = idx.entries[i]
		if type(entry) == "table" and Schema.is_valid_name(entry.name) then
			out[#out + 1] = {
				name = entry.name,
				label = type(entry.label) == "string" and entry.label or entry.name,
				summary = type(entry.summary) == "string" and entry.summary or nil,

				kind = entry.kind == "folder" and "folder" or "block",
				block_count = type(entry.block_count) == "number" and entry.block_count or nil,
				requires = type(entry.requires) == "table" and entry.requires or nil,
				tags = type(entry.tags) == "table" and entry.tags or nil,
				saved_at = type(entry.saved_at) == "string" and entry.saved_at or nil,
				relpath = Schema.is_valid_relpath(entry.relpath) and entry.relpath or nil,
				synced = entry.synced == true or nil,
			}
		end
	end
	return index
end

---@type WorkspaceIndex[]?
local workspace_list_cache

---@type string[]?
local workspace_folders_cache

---@param workspace string?
---@param index WorkspaceIndex
---@return boolean ok
---@return string? reason
local function write_library_index(workspace, index)

	library_index_cache[cache_key(workspace)] = nil
	workspace_list_cache = nil
	if index.broken then
		return false, UNREADABLE
	end
	return write_table(library_index_path(workspace), {
		version = Schema.CURRENT_VERSION,
		id = index.id,
		hidden = index.hidden,
		entries = index.entries,
		functions = index.functions,
		functions_dirty = index.functions_dirty,
	})
end

---@return string
local function workspaces_dir()
	return root_dir() .. "workspaces/"
end

---@return string
local function legacy_list_path()
	return workspaces_dir() .. "index.lua"
end

---@param folders string[]
local function migrate_legacy_list(folders)
	local idx, reason = read_table(legacy_list_path(), "hud_studio_workspaces_index")
	if not idx and reason == "no such file" then
		return
	end
	if idx and idx.migrated == true then
		return
	end
	if not idx or type(idx.workspaces) ~= "table" then
		mod.dl.log.error(
			"%s could not be read: every workspace folder is listed",
			Store.display_path(legacy_list_path())
		)
		return
	end
	---@type table<string, boolean>
	local listed = {}
	for i = 1, #idx.workspaces do
		if type(idx.workspaces[i]) == "string" then
			listed[string.lower(idx.workspaces[i])] = true
		end
	end
	for i = 1, #folders do
		local index = read_library_index(folders[i])

		if index.id and not index.hidden and not index.broken and not listed[string.lower(folders[i])] then
			index.hidden = true
			if not write_library_index(folders[i], index) then
				mod.dl.log.error("workspace '%s' could not be hidden as the old list had it", folders[i])
			end
		end
	end
	local removed = false
	if type(_os.remove) == "function" then
		local called, result = pcall(_os.remove, legacy_list_path())
		removed = called and result ~= nil
	end
	if not removed then
		write_table(legacy_list_path(), { version = Schema.CURRENT_VERSION, migrated = true })
	end
end

function Store.drop_caches()
	Store.drop_profile_cache()
	library_index_cache = {}
	workspace_list_cache = nil
	workspace_folders_cache = nil
end

---@return WorkspaceIndex[]
function Store.list_workspaces()
	if workspace_list_cache then
		return workspace_list_cache
	end
	local folders = workspace_folders_cache
	if not folders then
		folders = File.list_dirs(workspaces_dir())
		migrate_legacy_list(folders)
		workspace_folders_cache = folders
	end
	local list = {}
	for i = 1, #folders do
		local index = read_library_index(folders[i])

		if index.id and not index.hidden and not Store.is_reserved(index.id) then
			list[#list + 1] = index
		end
	end
	workspace_list_cache = list
	return list
end

---@param id any
---@return WorkspaceIndex?
function Store.workspace(id)
	if type(id) ~= "string" then
		return nil
	end
	local wanted = string.lower(id)
	local list = Store.list_workspaces()
	for i = 1, #list do
		if string.lower(list[i].id) == wanted then
			return list[i]
		end
	end
	return nil
end

---@param id any
---@return string?
function Store.workspace_id(id)
	local index = Store.workspace(id)
	return index and index.id
end

local DEFAULT_WORKSPACE_KEY = "default_workspace"

---@return string?  a mod workspace's id, nil for My workspace
function Store.default_workspace()
	return Store.workspace_id(mod:get(DEFAULT_WORKSPACE_KEY))
end

---@param id string?  nil: My workspace
function Store.set_default_workspace(id)
	mod:set(DEFAULT_WORKSPACE_KEY, id, false)
end

---@param id string  the mod id, case preserved
---@return boolean ok
---@return string? reason
function Store.create_workspace(id)
	if not Schema.is_valid_name(id) then
		return false, "invalid workspace id"
	end
	if Store.is_reserved(id) then
		return false, RESERVED
	end
	if Store.workspace_id(id) then
		return false, "workspace already exists"
	end

	workspace_folders_cache = nil

	local index = read_library_index(id)
	if index.id then
		index.hidden = nil
		return write_library_index(id, index)
	end
	return write_library_index(id, { id = id, entries = {} })
end

---@param id string
---@return boolean ok
---@return string? reason
function Store.remove_workspace(id)
	local stored = Store.workspace_id(id)
	if not stored then
		return true
	end
	local index = read_library_index(stored)
	index.hidden = true
	return write_library_index(stored, index)
end

---@param workspace string?
---@return LibraryEntry[]
function Store.list_library(workspace)
	return read_library_index(workspace).entries
end

---@param name string
---@param workspace string?
---@return string?
function Store.library_text(name, workspace)
	if not Schema.is_valid_name(name) then
		return nil
	end
	return (File.read(library_path(name, workspace)))
end

---@param workspace string?
---@return WorkspaceFunctionRecord[]
function Store.list_functions(workspace)
	return read_library_index(workspace).functions
end

---@param workspace string
---@param functions WorkspaceFunctionRecord[]?
---@return boolean ok
---@return string? reason
---@return boolean? added  one or more came in (and were written)
function Store.adopt_functions(workspace, functions)
	local index = read_library_index(workspace)
	if not index.id then
		return false, "no such workspace"
	end
	local added = false
	for i = 1, functions and #functions or 0 do
		if not WorkspaceFunctions.find(index.functions, functions[i].name) then
			local copy = History.copy(functions[i])
			copy.exported = true
			index.functions[#index.functions + 1] = copy
			added = true
		end
	end
	if not added then
		return true
	end
	local ok, reason = write_library_index(workspace, index)
	return ok, reason, ok
end

---@param workspace string?  nil: My workspace
---@param functions WorkspaceFunctionRecord[]
---@return boolean ok
---@return string? reason
function Store.set_functions(workspace, functions)
	local index = read_library_index(workspace)
	local problem

	local cleaned = WorkspaceFunctions.clean(functions, function(fmt, where, number, reason)
		problem = problem or reason or fmt:format(where, number)
	end, "functions")
	if problem then
		return false, problem
	end
	index.functions = cleaned
	if index.id then
		index.functions_dirty = true
	end
	return write_library_index(workspace, index)
end

---@param name string
---@param workspace string?
---@return BlockData? block
---@return string? reason
function Store.load_library(name, workspace)
	if not Schema.is_valid_name(name) then
		return nil, "invalid block name"
	end
	if workspace ~= nil and not Schema.is_valid_name(workspace) then
		return nil, "invalid workspace id"
	end
	local record, reason = read_table(library_path(name, workspace), "hud_studio_library:" .. name)
	if not record then
		return nil, reason
	end
	return Schema.load_record(record)
end

---@param block BlockData
---@param name string
---@return BlockData
local function library_copy(block, name)
	local stored = {}
	for k, v in pairs(block) do
		stored[k] = v
	end
	stored.name = name
	stored.folder = nil
	stored.trashed_from = nil
	stored.edited = nil

	if stored.origin then
		if stored.origin.requires and not stored.requires then
			stored.requires = History.copy(stored.origin.requires)
		end

		stored.variables = Variables.bake(stored.variables, stored.variable_values, History.copy)
		stored.origin = nil
	end
	stored.variable_values = nil
	return stored
end

---@param block BlockData
---@param name string
---@return BlockData
local function titled_copy(block, name)
	local stored = library_copy(block, name)
	stored.label = stored.library_label or stored.label
	stored.library_label = stored.label
	return stored
end

---@param entries LibraryEntry[]
---@param name string
---@return LibraryEntry? entry
---@return integer? at
local function entry_named(entries, name)
	for i = 1, #entries do
		if entries[i].name == name then
			return entries[i], i
		end
	end
	return nil
end

---@param record BlockData|table
---@param name string
---@param label string
---@param relpath string?
---@return LibraryEntry
local function index_entry(record, name, label, relpath)
	local members = record.kind == "folder" and record.blocks or nil
	return {
		name = name,
		label = label,
		summary = record.summary,
		kind = members and "folder" or "block",
		block_count = members and #members or nil,
		requires = record.requires or (members and Schema.member_union(members, "requires")),
		tags = record.tags or (members and Schema.member_union(members, "tags")),
		saved_at = stamp_now(),
		relpath = relpath,
		synced = relpath ~= nil or nil,
	}
end

---@param entry LibraryEntry
---@param workspace string?
---@return boolean ok
---@return string? reason
local function put_library_entry(entry, workspace)
	local index = read_library_index(workspace)
	local entries = index.entries
	local existing, at = entry_named(entries, entry.name)
	if existing then

		entry.relpath = existing.relpath
		entries[at] = entry
	else
		entries[#entries + 1] = entry
	end
	return write_library_index(workspace, index)
end

---@param workspace string?
---@return boolean ok
---@return string? reason
local function workspace_writable(workspace)
	local index = read_library_index(workspace)
	if index.broken then
		return false, UNREADABLE
	end
	if workspace ~= nil and not index.id then
		return false, "no such workspace"
	end
	return true
end

---@param name string
---@param kind "block"|"folder"
---@param workspace string?
---@return boolean clash
local function exported_as_other_kind(name, kind, workspace)
	local entry = entry_named(read_library_index(workspace).entries, name)
	return entry ~= nil and entry.relpath ~= nil and (entry.kind or "block") ~= kind
end

local KIND_CLASH = "that name is already exported as a %s; save under another name"

---@param name string
---@param tags string[]?
---@param workspace string?
---@return boolean ok
---@return string? reason
local function tags_fit(name, tags, workspace)
	if workspace == nil then
		return true
	end
	local entries = read_library_index(workspace).entries
	local before, after = {}, {}
	local before_count, after_count = 0, 0
	local function count_after(tag)
		if not after[tag] then
			after[tag] = true
			after_count = after_count + 1
		end
	end
	for i = 1, #entries do
		local entry_tags = entries[i].tags
		for t = 1, type(entry_tags) == "table" and #entry_tags or 0 do
			local tag = entry_tags[t]
			if not before[tag] then
				before[tag] = true
				before_count = before_count + 1
			end

			if entries[i].name ~= name then
				count_after(tag)
			end
		end
	end
	for t = 1, type(tags) == "table" and #tags or 0 do
		count_after(tags[t])
	end
	local limit = Schema.LIMITS.tags
	if after_count > limit and after_count > before_count then
		return false,
			string.format("too many tags: the workspace would have %d, and holds %d at most", after_count, limit)
	end
	return true
end

---@param block BlockData
---@param name string?  the on-disk name; the block's own when nil
---@param label string? the entry's title; the block's library_label, else its label, when nil
---@param workspace string?
---@return boolean ok
---@return string? reason
function Store.save_library(block, name, label, workspace)
	if type(block) ~= "table" then
		return false, "no block data"
	end
	name = name or block.name
	if not Schema.is_valid_name(name) then
		return false, "invalid library name"
	end
	if Schema.is_reserved_name(name) then
		return false, RESERVED_NAME
	end
	local writable, unwritable = workspace_writable(workspace)
	if not writable then
		return false, unwritable
	end
	if exported_as_other_kind(name, "block", workspace) then
		return false, string.format(KIND_CLASH, "group")
	end

	local stored = library_copy(block, name)

	stored.library_label = stored.library_label or stored.label

	local valid, reason = Schema.validate_block(stored)
	if not valid then
		return false, reason
	end
	local fits, too_many = tags_fit(name, stored.tags, workspace)
	if not fits then
		return false, too_many
	end

	local ok, why = write_table(library_path(name, workspace), stored)
	if not ok then
		return false, why
	end

	return put_library_entry(index_entry(stored, name, label or stored.library_label or name), workspace)
end

---@param path string
---@return string
function Store.display_path(path)
	return (tostring(path or ""):gsub("^%.[\\/]%.%.[\\/]", ""))
end

local MANIFEST_NAME = "hud_studio_blocks"

---@param id string
---@return string
function Store.manifest_file(id)
	return id .. "/" .. Store.EXPORT_DIR .. "/" .. MANIFEST_NAME
end

Store.MANIFEST_GENERATOR = "hud_studio"

---@param name string  the on-disk block name, already slugified
---@param workspace string  the mod workspace's id, which is the mod's
---@return string path        full path the write would take
---@return string relpath     the path the block is registered under
---@return boolean mod_exists whether the mod's folder is there. It need not be LOADED.
---@return boolean file_exists whether a file is already sitting at `path`
function Store.export_target(name, workspace)
	local index = read_library_index(workspace)
	local entry = entry_named(index.entries, name)

	local relpath = entry and entry.relpath or Store.EXPORT_DIR .. "/" .. name

	local path = File.mods(workspace .. "/" .. relpath .. ".lua")
	local mod_exists = File.is_dir(File.mods(workspace))
	return path, relpath, mod_exists, mod_exists and File.file_exists(path) or false
end

---@param workspace string
---@return string?
function Store.manifest_path(workspace)
	local index = read_library_index(workspace)
	return index.id and Store.manifest_file(index.id) or nil
end

---@param index WorkspaceIndex
---@return string? path
---@return string? reason
local function manifest_target(index)
	local path = File.mods(Store.manifest_file(index.id) .. ".lua")
	if File.file_exists(path) then
		local existing = read_table(path, "hud_studio_manifest")
		if not existing or existing.generated_by ~= Store.MANIFEST_GENERATOR then
			return nil, MANIFEST_NAME .. ".lua is already there and was not generated by HUD Studio"
		end
	end
	return path
end

---@param index WorkspaceIndex
---@return boolean ok
---@return table|string manifest_or_reason  what was written, as register_blocks takes it
local function write_manifest(index)

	if index.broken then
		return false, UNREADABLE
	end
	if Store.is_reserved(index.id) then
		return false, RESERVED
	end
	local path, reason = manifest_target(index)
	if not path then
		return false, reason
	end
	local blocks = {}
	for i = 1, #index.entries do
		local entry = index.entries[i]

		if entry.relpath then
			blocks[#blocks + 1] = entry.relpath
		end
	end

	local info = ModInfo.read(index.id)

	local manifest = {
		generated_by = Store.MANIFEST_GENERATOR,
		author = info.author,
		label = info.name,
		blocks = blocks,
		functions = index.functions,
	}
	local ok, why = write_table(path, manifest)
	if not ok then
		return false, tostring(why)
	end

	local changed = index.functions_dirty == true
	index.functions_dirty = nil
	for i = 1, #index.functions do
		changed = changed or not index.functions[i].exported
		index.functions[i].exported = true
	end
	if changed then
		local saved, reason = write_library_index(index.id, index)
		if not saved then
			mod.dl.log.error(
				"workspace '%s': functions shipped, but not marked exported: %s",
				index.id,
				tostring(reason)
			)
		end
	end
	return true, manifest
end

---@param workspace string
---@return boolean ok
---@return table|string manifest_or_reason
function Store.write_manifest(workspace)
	local index = read_library_index(workspace)
	if not index.id then
		return false, "no such workspace"
	end
	return write_manifest(index)
end

---@param workspace string
---@return boolean ok
---@return string? reason
function Store.ensure_manifest(workspace)
	local index = read_library_index(workspace)
	if not index.id then
		return false, "no such workspace"
	end

	if not File.is_dir(File.mods(index.id)) then
		return false, "mod does not exist"
	end
	if File.file_exists(File.mods(Store.manifest_file(index.id) .. ".lua")) then
		return true
	end
	local ok, why = write_manifest(index)
	return ok, not ok and tostring(why) or nil
end

---@param workspace string
---@param relpath string  the block's path inside the mod, as it is registered
---@param registered table?  the mod's registration entry
---@return boolean ok
---@return string? reason
function Store.adopt_block(workspace, relpath, registered)
	local index = read_library_index(workspace)
	if not index.id then
		return false, "no such workspace"
	end
	if not Schema.is_valid_relpath(relpath) then
		return false, "invalid block path"
	end

	for i = 1, #index.entries do
		if index.entries[i].relpath == relpath then
			return true
		end
	end
	local block, reason = read_table(File.mods(index.id .. "/" .. relpath .. ".lua"), "hud_studio_adopt:" .. relpath)
	if not block then
		return false, reason
	end

	local stem = Schema.address(relpath:match("[^/]+$"))
	if stem == "" then
		stem = "block"
	end
	local function taken(candidate)
		if Schema.is_reserved_name(candidate) then
			return true
		end
		for i = 1, #index.entries do
			if string.lower(index.entries[i].name) == candidate then
				return true
			end
		end
		return false
	end
	local name, copies = stem, 1
	while taken(name) do
		copies = copies + 1
		name = stem .. "_" .. copies
	end

	local why
	block, why = Schema.load_record(block)
	if not block then
		return false, why
	end
	if registered then
		block.summary = block.summary or registered.summary

		for _, key in ipairs({ "tags", "requires" }) do
			local list = registered[key]
			if block[key] == nil and type(list) == "table" and list[1] ~= nil then
				block[key] = History.copy(list)
			end
		end
	end

	if block.kind == "folder" then
		local ok, write_why = write_table(library_path(name, workspace), block)
		if not ok then
			return false, write_why
		end
		return put_library_entry(index_entry(block, name, block.label or name, relpath), workspace)
	end

	local stored = library_copy(block, name)
	stored.library_label = stored.library_label or stored.label
	local ok, write_why = write_table(library_path(name, workspace), stored)
	if not ok then
		return false, write_why
	end

	return put_library_entry(index_entry(stored, name, stored.library_label or name, relpath), workspace)
end

---@param block BlockData|table  a block, or a group's bundle as the workspace holds it
---@param name string  the on-disk name, already slugified (the workspace entry's)
---@param workspace string
---@return boolean ok
---@return string relpath_or_reason
---@return table? manifest  the registration list as written
function Store.export_to_mod(block, name, workspace)
	if type(block) ~= "table" then
		return false, "no block data"
	end
	if not Schema.is_valid_name(name) then
		return false, "invalid block name"
	end
	if Schema.is_reserved_name(name) then
		return false, RESERVED_NAME
	end
	if not Schema.is_valid_name(workspace) then
		return false, "invalid mod name"
	end
	if Store.is_reserved(workspace) then
		return false, RESERVED
	end
	local index = read_library_index(workspace)
	if not index.id then
		return false, "no such workspace"
	end
	local entry = entry_named(index.entries, name)
	if not entry then
		return false, "not saved in the workspace"
	end
	local is_folder = block.kind == "folder"
	if ((entry.kind or "block") == "folder") ~= is_folder then
		return false, "saved in the workspace as a " .. (is_folder and "block" or "group")
	end

	local members = is_folder and type(block.blocks) == "table" and #block.blocks or 0
	if members > Schema.LIMITS.group_members then
		return false,
			string.format("the group has %d blocks, a mod ships %d at most", members, Schema.LIMITS.group_members)
	end

	local path, relpath, mod_exists, file_exists = Store.export_target(name, workspace)
	if not mod_exists then
		return false, "mod does not exist"
	end

	local shipped_version = nil
	if file_exists and not entry.synced then
		local previous = read_table(path, "hud_studio_export:" .. name)
		local before = previous and tonumber(previous.mod_version) or 1
		shipped_version = math.max(tonumber(block.mod_version) or 1, math.floor(before)) + 1
	end

	local _, blocked = manifest_target(index)
	if blocked then
		return false, blocked
	end

	local stored, valid, reason
	if is_folder then
		stored = block
		valid, reason = Schema.load_record(stored)
	else
		stored = titled_copy(block, name)
		valid, reason = Schema.validate_block(stored)
	end
	if not valid then
		return false, tostring(reason)
	end
	stored.mod_version = shipped_version or stored.mod_version

	local ok, why = write_table(path, stored)
	if not ok then
		return false, tostring(why)
	end

	if shipped_version then
		local record_path = library_path(name, workspace)
		local record = read_table(record_path, "hud_studio_library:" .. name)
		if record then
			record.mod_version = shipped_version
			write_table(record_path, record)
		end
	end

	entry.relpath = relpath
	entry.synced = true
	ok, why = write_library_index(workspace, index)
	if not ok then
		return false, tostring(why)
	end

	local wrote, manifest = write_manifest(index)
	if not wrote then
		return false, manifest
	end
	return true, relpath, manifest
end

---@param blocks BlockData[]
---@param name string
---@param label string?
---@param summary string?  the library's own description, edited in the details pane
---@param tags string[]?   likewise; nil falls back to the union of the members' own
---@param workspace string?
---@param mod_version integer?  the author's content version for the group (BlockData.mod_version)
---@param variables VariableData[]?  the group's variables (FolderData.variables), user values already baked in
---@return boolean ok
---@return string? reason
function Store.save_library_folder(blocks, name, label, summary, tags, workspace, mod_version, variables)
	if type(blocks) ~= "table" or #blocks == 0 then
		return false, "the group is empty"
	end
	if not Schema.is_valid_name(name) then
		return false, "invalid library name"
	end
	if Schema.is_reserved_name(name) then
		return false, RESERVED_NAME
	end
	local writable, unwritable = workspace_writable(workspace)
	if not writable then
		return false, unwritable
	end
	if exported_as_other_kind(name, "folder", workspace) then
		return false, string.format(KIND_CLASH, "block")
	end

	local stored = { kind = "folder", label = label or name, summary = summary, tags = tags, blocks = {} }
	for i = 1, #blocks do
		local member = library_copy(blocks[i], blocks[i].name)
		local valid, reason = Schema.validate_block(member)
		if not valid then
			return false, string.format("block %d (%s): %s", i, tostring(blocks[i].name), tostring(reason))
		end
		stored.blocks[i] = member
	end

	stored.mod_version = mod_version
	stored.variables = variables and #variables > 0 and History.copy(variables) or nil
	stored.requires = Schema.member_union(stored.blocks, "requires")

	local entry_tags = stored.tags or Schema.member_union(stored.blocks, "tags")
	local fits, too_many = tags_fit(name, entry_tags, workspace)
	if not fits then
		return false, too_many
	end

	local ok, why = write_table(library_path(name, workspace), stored)
	if not ok then
		return false, why
	end

	return put_library_entry(index_entry(stored, name, stored.label), workspace)
end

---@param name string
---@param workspace string?
---@return boolean
function Store.library_exists(name, workspace)
	return entry_named(read_library_index(workspace).entries, name) ~= nil
end

---@param name string
---@param workspace string?
---@return boolean
function Store.library_block_exists(name, workspace)
	local entry = entry_named(read_library_index(workspace).entries, name)
	return entry ~= nil and entry.kind ~= "folder"
end

---@param name string
function Store.delete_block_file(name)
	if Schema.is_valid_name(name) and not Schema.is_reserved_name(name) and type(_os.remove) == "function" then
		pcall(_os.remove, block_path(name))
	end
end

---@param names string[]
---@param workspace string?
---@return boolean ok
---@return string? reason  on success: why the mod's registration list was not rewritten
---@return table? manifest  the mod's registration list as rewritten
function Store.reorder_library(names, workspace)
	local index = read_library_index(workspace)
	if index.broken then
		return false, UNREADABLE
	end
	local entries = index.entries
	local slots, moved = {}, {}
	for i = 1, #names do
		local found, at = entry_named(entries, names[i])
		if not found then
			return false, "no saved block named " .. tostring(names[i])
		end
		slots[i], moved[i] = at, found
	end
	table.sort(slots)
	for i = 1, #slots do
		entries[slots[i]] = moved[i]
	end
	local ok, why = write_library_index(workspace, index)
	if not ok then
		return false, why
	end

	local exported = false
	for i = 1, #entries do
		exported = exported or entries[i].relpath ~= nil
	end

	if index.id and exported and File.is_dir(File.mods(index.id)) then
		local wrote, result = write_manifest(index)
		if not wrote then
			return true, result
		end
		return true, nil, result
	end
	return true
end

---@param name string
---@param workspace string?
---@return boolean ok
---@return string? reason  on success: why the mod's registration list still names the block
---@return table? manifest  the mod's registration list as rewritten
function Store.delete_library(name, workspace)
	if not Schema.is_valid_name(name) then
		return false, "invalid library name"
	end
	local index = read_library_index(workspace)
	if index.broken then
		return false, UNREADABLE
	end
	local found, at = entry_named(index.entries, name)
	if not found then
		return false, "no saved block named " .. name
	end

	if type(_os.remove) == "function" then
		pcall(_os.remove, library_path(name, workspace))
	end

	table.remove(index.entries, at)
	local ok, why = write_library_index(workspace, index)
	if not ok then
		return false, why
	end

	if found.relpath and File.is_dir(File.mods(index.id)) then
		local wrote, result = write_manifest(index)
		if not wrote then
			return true, result
		end
		return true, nil, result
	end
	return true
end

local TRANSFER_KIND = "hud_studio_export"
local TRANSFER_MAGIC = "HUDSTUDIO1\n"
Store.TRANSFER_EXTENSION = "hsx"

local ASSET_EXTENSIONS = {
	assets = { png = true, jpg = true, jpeg = true, dds = true },
	audio = { mp3 = true, ogg = true, wav = true, flac = true, opus = true, m4a = true, aac = true, wma = true },
}

---@param path any
---@return boolean
local function is_asset_path(path)
	if type(path) ~= "string" or path:find("..", 1, true) or path:find("[\\:%c]") or path:find("//", 1, true) then
		return false
	end
	local root, extension = path:match("^(%a+)/.*%.(%w+)$")
	local allowed = root and ASSET_EXTENSIONS[root]
	return allowed ~= nil and allowed[extension:lower()] == true
end

---@return string
function Store.import_dir()
	return root_dir() .. "import/"
end

---@return string
function Store.export_dir()
	return root_dir() .. "export/"
end

---@return string[]
function Store.list_imports()
	return File.list(Store.import_dir(), Store.TRANSFER_EXTENSION)
end

---@param path string  "assets/..." or "audio/..."
---@return string?
local function read_asset(path)
	local relative = mod:get_name() .. "/" .. path
	return File.read(File.user_mods(relative), true) or File.read(File.mods(relative), true)
end

---@class ImportedAsset
---@field path string   "assets/..." or "audio/..."
---@field bytes string

---@param file_name string  as Store.list_imports names it
---@return table[]? records
---@return string|ImportedAsset[]|nil reason_or_assets
---@return WorkspaceFunctionRecord[]? functions  the workspace functions its blocks call (a bad one dropped and logged)
function Store.read_import(file_name)
	local bytes, missing = File.read(Store.import_dir() .. file_name, true)
	if not bytes then
		return nil, missing
	end
	local text_length, text_from = bytes:match("^" .. TRANSFER_MAGIC .. "(%d+)\n()")
	text_length = tonumber(text_length)
	if not text_length or text_from + text_length - 1 > #bytes then
		return nil, "not a HUD Studio export"
	end
	local bundle, reason = compile_table(bytes:sub(text_from, text_from + text_length - 1), "hud_studio_import", true)
	if not bundle then
		return nil, reason
	end
	if bundle.kind ~= TRANSFER_KIND or type(bundle.entries) ~= "table" then
		return nil, "not a HUD Studio export"
	end

	local records = {}
	for i = 1, #bundle.entries do
		local record, why = Schema.load_record(bundle.entries[i])
		if not record then
			return nil, string.format("entry %d: %s", i, tostring(why))
		end
		records[i] = record
	end

	local assets = {}
	local from = text_from + text_length
	local listed = type(bundle.files) == "table" and bundle.files or {}
	for i = 1, #listed do
		local file = listed[i]
		local size = type(file) == "table" and file.size
		if
			not is_asset_path(type(file) == "table" and file.path)
			or type(size) ~= "number"
			or size < 0
			or size % 1 ~= 0
		then
			return nil, string.format("file %d is not one an import may write", i)
		end
		if from + size - 1 > #bytes then
			return nil, "the file is cut short"
		end
		assets[i] = { path = file.path, bytes = bytes:sub(from, from + size - 1) }
		from = from + size
	end
	return records, assets, WorkspaceFunctions.clean(bundle.functions, mod.dl.log.error, file_name)
end

---@param assets ImportedAsset[]
---@return integer written
---@return integer kept  files left alone because another of that name was there
function Store.write_import_assets(assets)
	local written, kept = 0, 0
	for i = 1, #assets do
		local asset = assets[i]
		local relative = mod:get_name() .. "/" .. asset.path
		local target = File.user_mods(relative)
		local existing = File.size(target) or File.size(File.mods(relative))
		if existing == nil then
			local ok, why = File.write(target, asset.bytes, "wb")
			if ok then
				written = written + 1
			else
				mod.dl.log.error("import: could not write '%s': %s", asset.path, tostring(why))
			end
		elseif existing ~= #asset.bytes then
			kept = kept + 1
		end
	end
	return written, kept
end

---@param file_name string
function Store.discard_import(file_name)
	if type(_os.remove) == "function" then
		pcall(_os.remove, Store.import_dir() .. file_name)
	end
end

---@param records table[]
---@param file_name string
---@param asset_paths string[]?  "assets/..." / "audio/...", each once
---@param pause (fun(done: integer, total: integer))?
---@param functions WorkspaceFunctionRecord[]?  the workspace functions the blocks call, bundled beside `entries`
---@return boolean ok
---@return string|integer reason_or_missing  on success: how many of `asset_paths` were left out
function Store.write_export(records, file_name, asset_paths, pause, functions)
	local entries = {}
	for i = 1, #records do
		local record = records[i]
		local is_folder = record.kind == "folder"
		local members = is_folder and record.blocks or { record }
		local stored = {}
		for m = 1, #members do
			stored[m] = library_copy(members[m], members[m].name)
			local valid, reason = Schema.validate_block(stored[m])
			if not valid then
				return false, string.format("%s: %s", tostring(members[m].name), tostring(reason))
			end
		end
		entries[i] = is_folder
				and { kind = "folder", label = record.label, blocks = stored, variables = record.variables }
			or stored[1]
	end

	local files, blobs, missing = {}, {}, 0
	local total = asset_paths and #asset_paths or 0
	for i = 1, total do
		local path = asset_paths[i]
		local bytes = is_asset_path(path) and read_asset(path)
		if bytes then
			files[#files + 1] = { path = path, size = #bytes }
			blobs[#blobs + 1] = bytes
		else
			missing = missing + 1
		end
		if pause then
			pause(i, total)
		end
	end
	if pause and total == 0 then
		pause(0, 0)
	end

	local serialized, text =
		pcall(Serialize.to_source, { kind = TRANSFER_KIND, entries = entries, files = files, functions = functions })
	if not serialized then
		return false, "serialize failed: " .. tostring(text)
	end

	if type(_os.remove) == "function" then
		local old = File.list(Store.export_dir(), Store.TRANSFER_EXTENSION)
		for i = 1, #old do
			pcall(_os.remove, Store.export_dir() .. old[i])
		end
	end
	local container = TRANSFER_MAGIC .. #text .. "\n" .. text .. table.concat(blobs)
	local ok, why = File.write(Store.export_dir() .. file_name, container, "wb")
	if not ok then
		return false, tostring(why)
	end
	return true, missing
end

---@class ProfileEntry
---@field id string           folder name under profiles/: a slug of the first label, never changes
---@field label string
---@field archetype string?   darklib archetype id: the class this profile is picked for
---@field hidden boolean?     removed: listed nowhere, its folder kept

---@class ProfileRegistry
---@field active string?      the active profile's id, nil for Default
---@field profiles ProfileEntry[]
---@field broken string?      why the file failed to read; writes are refused while set

---@return string
local function profiles_dir()
	return root_dir() .. "profiles/"
end

---@return string
local function registry_path()
	return profiles_dir() .. "index.lua"
end

---@type ProfileRegistry?
local registry_cache

---@return ProfileRegistry
local function read_registry()
	if registry_cache then
		return registry_cache
	end
	local registry = { profiles = {} }
	registry_cache = registry
	local stored, reason = read_table(registry_path(), "hud_studio_profiles")
	if not stored and reason == "no such file" then
		return registry
	end
	if not stored or type(stored.profiles) ~= "table" then
		registry.broken = reason or "it has no profiles"
		mod.dl.log.error(
			"%s: %s, so only the Default profile is used",
			Store.display_path(registry_path()),
			registry.broken
		)
		return registry
	end
	---@type table<string, boolean>
	local seen = {}
	for i = 1, #stored.profiles do
		local entry = stored.profiles[i]
		if type(entry) == "table" and Schema.is_valid_name(entry.id) and not seen[string.lower(entry.id)] then
			seen[string.lower(entry.id)] = true
			registry.profiles[#registry.profiles + 1] = {
				id = entry.id,
				label = type(entry.label) == "string" and entry.label ~= "" and entry.label or entry.id,
				archetype = type(entry.archetype) == "string" and entry.archetype or nil,
				hidden = entry.hidden == true or nil,
			}
		end
	end
	registry.active = type(stored.active) == "string" and stored.active or nil
	return registry
end

---@param registry ProfileRegistry
---@return boolean ok
---@return string? reason
local function write_registry(registry)
	if registry.broken then
		return false, "profiles/index.lua could not be read and is left untouched"
	end
	local ok, why = write_table(registry_path(), {
		version = Schema.CURRENT_VERSION,
		active = registry.active,
		profiles = registry.profiles,
	})
	if not ok then

		registry_cache = nil
	end
	return ok, why
end

---@param registry ProfileRegistry
---@param id any
---@param include_hidden boolean?
---@return ProfileEntry?
local function profile_entry(registry, id, include_hidden)
	if type(id) ~= "string" then
		return nil
	end
	local wanted = string.lower(id)
	for i = 1, #registry.profiles do
		local entry = registry.profiles[i]
		if string.lower(entry.id) == wanted and (include_hidden or not entry.hidden) then
			return entry
		end
	end
	return nil
end

---@param registry ProfileRegistry
---@param archetype string?
---@param except_id string?
---@return ProfileEntry?
local function archetype_owner(registry, archetype, except_id)
	if not archetype then
		return nil
	end
	for i = 1, #registry.profiles do
		local entry = registry.profiles[i]
		if not entry.hidden and entry.archetype == archetype and entry.id ~= except_id then
			return entry
		end
	end
	return nil
end

resolve_profile = function()
	profile_resolved = true
	local registry = read_registry()
	local entry = profile_entry(registry, registry.active)
	active_profile = entry and entry.id
end

function Store.drop_profile_cache()
	registry_cache = nil
end

---@return string?
function Store.active_profile()
	if not profile_resolved then
		resolve_profile()
	end
	return active_profile
end

---@return ProfileEntry[]
function Store.list_profiles()
	local registry = read_registry()
	local out = {}
	for i = 1, #registry.profiles do
		if not registry.profiles[i].hidden then
			out[#out + 1] = registry.profiles[i]
		end
	end
	return out
end

---@param id any
---@return ProfileEntry?
function Store.profile(id)
	return profile_entry(read_registry(), id)
end

---@param archetype string?
---@return string?
function Store.profile_for_archetype(archetype)
	local entry = archetype_owner(read_registry(), archetype)
	return entry and entry.id
end

---@param id string?
---@return boolean ok
---@return string? reason
function Store.set_profile(id)
	local registry = read_registry()
	local entry = profile_entry(registry, id)
	if id ~= nil and not entry then
		return false, "no such profile"
	end
	local id_now = entry and entry.id
	if registry.active ~= id_now then
		registry.active = id_now
		local ok, why = write_registry(registry)
		if not ok then

			return false, why
		end
	end
	profile_resolved = true
	active_profile = id_now
	return true
end

---@param owner ProfileEntry
---@return string
local function class_taken(owner)
	return "that class already has the profile '" .. owner.label .. "'"
end

local WINDOWS_DEVICE_NAMES = { con = true, prn = true, aux = true, nul = true }

---@param label any
---@return string?
local function clean_label(label)
	local text = type(label) == "string" and label:gsub("^%s+", ""):gsub("%s+$", "") or ""
	return text ~= "" and text or nil
end

---@param label string
---@param archetype string?
---@param copy_from_current boolean?
---@return boolean ok
---@return string? reason_or_id  the new id on success
function Store.create_profile(label, archetype, copy_from_current)
	local registry = read_registry()
	if registry.broken then
		return false, "profiles/index.lua could not be read and is left untouched"
	end
	local text = clean_label(label)
	if not text then
		return false, "a profile needs a name"
	end
	local owner = archetype_owner(registry, archetype)
	if owner then
		return false, class_taken(owner)
	end

	local base = Schema.slugify(text)
	if base == "" then
		base = "profile"
	end

	if WINDOWS_DEVICE_NAMES[base] or base:match("^com%d$") or base:match("^lpt%d$") then
		base = base .. "_profile"
	end
	local id, n = base, 2
	while profile_entry(registry, id, true) or File.is_dir(profiles_dir() .. id) do
		id = base .. "_" .. n
		n = n + 1
	end
	if copy_from_current then
		local from, to = blocks_dir(), profiles_dir() .. id .. "/"
		local files = { "index", "canvas" }
		local names = Store.list()
		for i = 1, #names do
			files[#files + 1] = names[i]
		end

		for i = 1, #files do
			local source = from .. files[i] .. ".lua"
			if File.file_exists(source) then
				local copied, copy_err = File.copy(source, to .. files[i] .. ".lua")
				if not copied then
					return false, "could not copy " .. files[i] .. ".lua: " .. tostring(copy_err)
				end
			end
		end
	end
	registry.profiles[#registry.profiles + 1] = { id = id, label = text, archetype = archetype }
	local ok, why = write_registry(registry)
	if not ok then
		table.remove(registry.profiles)
		return false, why
	end
	return true, id
end

---@param id string
---@param label string
---@param archetype string?
---@return boolean ok
---@return string? reason
function Store.update_profile(id, label, archetype)
	local registry = read_registry()
	local entry = profile_entry(registry, id)
	if not entry then
		return false, "no such profile"
	end
	local text = clean_label(label)
	if not text then
		return false, "a profile needs a name"
	end
	local owner = archetype_owner(registry, archetype, entry.id)
	if owner then
		return false, class_taken(owner)
	end
	entry.label, entry.archetype = text, archetype
	return write_registry(registry)
end

---@param id string
---@return boolean ok
---@return string? reason
function Store.hide_profile(id)
	local registry = read_registry()
	local entry = profile_entry(registry, id)
	if not entry then
		return true
	end
	if entry.id == Store.active_profile() then
		return false, "the active profile cannot be removed"
	end
	entry.hidden = true
	return write_registry(registry)
end

---@param id string?
---@return integer
function Store.profile_block_count(id)
	local dir = id and profiles_dir() .. id .. "/" or root_dir() .. "blocks/"
	local idx = read_table(dir .. "index.lua", "hud_studio_index")
	return idx and type(idx.blocks) == "table" and #idx.blocks or 0
end

mod.hud_studio_store = Store

return Store
