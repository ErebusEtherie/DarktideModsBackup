local BuildFile = {}
local owner = rawget(_G, "get_mod") and get_mod("what_loadout")
local load_module = owner and owner.what_loadout_load_module
local SharedFile = type(load_module) == "function" and load_module("what_common/file")
if not SharedFile then SharedFile = require("what_common/file") end
local Json = type(load_module) == "function" and load_module("what_common/json")
if not Json then Json = require("what_common/json") end

BuildFile.FORMAT = "what_loadout_build_collection"
BuildFile.VERSION = 2
BuildFile.LEGACY_VERSION = 1
BuildFile.FILE_NAME = "what_loadout_builds.json"

local function host_libraries(deps)
	deps = deps or {}
	local mods = rawget(_G, "Mods")
	local lua = mods and mods.lua

	return deps.io or (lua and lua.io), deps.os or (lua and lua.os)
end

local function remove_file(path, os_lib)
	if not os_lib or type(os_lib.remove) ~= "function" then return true end
	return SharedFile.remove(path, os_lib)
end

local function read_text(path, io_lib)
	local text, status, err = SharedFile.read_all(path, io_lib, "r")
	if text then return text end
	return nil, status == "missing" and "missing" or status, tostring(err)
end

local function write_raw(path, text, io_lib, os_lib)
	return SharedFile.restore_backup(path, text, io_lib, os_lib, "w", false)
end

local function write_file(path, text, io_lib, os_lib, atomic)
	if atomic then return SharedFile.write_atomic(path, text, io_lib, os_lib, "w", false) end
	return SharedFile.write_checked(path, text, io_lib, os_lib, "w", false)
end

function BuildFile.path(deps)
	deps = deps or {}

	if type(deps.path) == "string" and deps.path ~= "" then
		return deps.path
	end

	local _, os_lib = host_libraries(deps)
	local appdata = deps.appdata

	if not appdata and os_lib and type(os_lib.getenv) == "function" then
		appdata = os_lib.getenv("APPDATA")
	end

	if type(appdata) ~= "string" or appdata == "" then
		return nil, "APPDATA is unavailable"
	end

	local microsoft_store = SharedFile.microsoft_store_client(rawget(_G, "Application"), deps.microsoft_store)
	local directory = SharedFile.game_directory(appdata, microsoft_store, os_lib)

	return directory .. "/" .. BuildFile.FILE_NAME
end

local function same_value(a, b, seen)
	if type(a) ~= type(b) then
		return false
	elseif type(a) == "number" then
-- Normalize float noise before comparing saved builds.
		return math.abs(a - b) <= 0.000001
	elseif type(a) ~= "table" then
		return a == b
	end

	seen = seen or {}

	if seen[a] == b then
		return true
	end

	seen[a] = b

	for key, value in pairs(a) do
		if not same_value(value, b[key], seen) then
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

-- Only build content participates in identity.  Character name, level,
-- comments, timestamps, and render-only fields must not turn the same build
-- into a second library entry.
local function item_content(item)
	if type(item) ~= "table" then
		return nil
	end

	return {
		master_id = item.master_id,
		item_level = item.item_level,
		base_item_level = item.base_item_level,
		rarity = item.rarity,
		item_type = item.item_type,
		base_stats = item.base_stats,
		perks = item.perks,
		blessings = item.blessings,
	}
end

-- Talents follow from the selected nodes on a given tree, and saves made on
-- 1.13 before the tier fix kept almost none, so nodes decide when present.
-- Very old records may only have talents, or just the compact signature map.
local function identity_talents(player)
	local nodes = player.selected_nodes
	if type(nodes) == "table" and next(nodes) ~= nil then
		return nil
	end

	local talents = player.talents

	if type(talents) ~= "table" or next(talents) == nil then
		talents = player.signature_talents
	end

	return talents
end

local function player_content(player)
	if type(player) ~= "table" then
		return nil
	end

	local weapons = type(player.weapons) == "table" and player.weapons or {}
	local curios = type(player.curios) == "table" and player.curios or {}
	local talents = identity_talents(player)

	local content = {
		archetype = player.archetype,
		talent_layout = player.talent_layout,
		-- The same node ids can mean different talents after a tree update.
		-- Keep new captures distinct from older or unversioned records.
		talent_tree = player.talent_tree,
		talents = talents,
		selected_nodes = player.selected_nodes,
		weapons = {
			melee = item_content(weapons.melee),
			ranged = item_content(weapons.ranged),
		},
		curios = {},
	}

	for i = 1, #curios do
		local curio = curios[i]
		content.curios[i] = type(curio) == "table" and {
			slot = curio.slot,
			item = item_content(curio.item),
		} or curio
	end

	return content
end

local function talent_content(player)
	if type(player) ~= "table" then
		return nil
	end

	local talents = identity_talents(player)

	return {
		archetype = player.archetype,
		talent_layout = player.talent_layout,
		talent_tree = player.talent_tree,
		talents = talents,
		selected_nodes = player.selected_nodes,
	}
end

function BuildFile.same_build(a, b)
	local left = type(a) == "table" and a.player or nil
	local right = type(b) == "table" and b.player or nil

	return same_value(player_content(left), player_content(right))
end

function BuildFile.same_talents(a, b)
	local left = type(a) == "table" and a.player or nil
	local right = type(b) == "table" and b.player or nil
	local function has_talent_data(player)
		if type(player) ~= "table" then
			return false
		end

		local talents = player.talents
		if type(talents) ~= "table" or next(talents) == nil then
			talents = player.signature_talents
		end

		return (type(talents) == "table" and next(talents) ~= nil)
			or (type(player.selected_nodes) == "table" and next(player.selected_nodes) ~= nil)
	end

	if not has_talent_data(left) or not has_talent_data(right) then
		return false
	end

	return same_value(talent_content(left), talent_content(right))
end

local function valid_build_id(value)
	local id = tonumber(value)

	if not id or id < 1 or id % 1 ~= 0 then
		return nil
	end

	return id
end

local function highest_build_id(records)
	local highest = 0

	for i = 1, #(type(records) == "table" and records or {}) do
		local id = valid_build_id(records[i] and records[i].build_id)

		if id and id > highest then
			highest = id
		end
	end

	return highest
end

local function normalized_source_names(record)
	local names = {}
	local seen = {}

	local function add(value)
		if type(value) ~= "string" or value == "" or seen[value] then
			return
		end

		seen[value] = true
		names[#names + 1] = value
	end

	if type(record) == "table" and type(record.seen_on) == "table" then
		for i = 1, #record.seen_on do
			add(record.seen_on[i])
		end
	end

	local player = type(record) == "table" and record.player or nil
	add(type(player) == "table" and player.name or nil)

	return names
end

function BuildFile.source_names(record)
	return normalized_source_names(record)
end

local function merge_source_names(retained, candidate)
	local names = normalized_source_names(retained)
	local seen = {}

	for i = 1, #names do
		seen[names[i]] = true
	end

	for _, name in ipairs(normalized_source_names(candidate)) do
		if not seen[name] then
			names[#names + 1] = name
			seen[name] = true
		end
	end

	if #names > 0 then
		retained.seen_on = Json.array(names)
	end
end

local function next_id_value(value, highest)
	local next_id = valid_build_id(value) or 1

	return math.max(next_id, highest + 1)
end

local function merge_item_hints(retained, incoming)
	if type(retained) ~= "table" or type(incoming) ~= "table" then return end
	local ids, seen = {}, {}
	local function add(id)
		if type(id) == "string" and id ~= "" and not seen[id] then
			seen[id] = true
			ids[#ids + 1] = id
		end
	end
	add(retained.gear_id)
	for _, id in ipairs(retained.gear_ids or {}) do add(id) end
	add(incoming.gear_id)
	for _, id in ipairs(incoming.gear_ids or {}) do add(id) end
	retained.gear_id = retained.gear_id or incoming.gear_id
	if #ids > 0 then table.sort(ids) retained.gear_ids = Json.array(ids) end
	retained.pattern = retained.pattern or incoming.pattern
	retained.stat_keys = retained.stat_keys or incoming.stat_keys
end

local function merge_equipment_hints(retained, incoming)
	local left, right = retained.player, incoming.player
	for _, slot in ipairs({"melee", "ranged"}) do
		merge_item_hints(left.weapons and left.weapons[slot], right.weapons and right.weapons[slot])
	end
	for i, curio in ipairs(left.curios or {}) do
		local other = right.curios and right.curios[i]
		merge_item_hints(curio.item, other and other.item)
	end
end

-- `next_build_id` is a monotonic allocator, not a row number.  It survives
-- deletion of the highest build so stable references can never point at a
-- different build later.
function BuildFile.merge(existing, incoming, date, next_build_id)
	local merged = {}
	local used_ids = {}
	local next_id = next_id_value(next_build_id, math.max(
		highest_build_id(existing), highest_build_id(incoming)))
	local result = {
		added = false,
		duplicate = false,
	}

	local function allocate_id(candidate)
		local candidate_id = valid_build_id(candidate.build_id)

		if candidate_id and not used_ids[candidate_id] then
			used_ids[candidate_id] = true
			next_id = math.max(next_id, candidate_id + 1)
			candidate.build_id = candidate_id
			return candidate_id
		end

		while used_ids[next_id] do
			next_id = next_id + 1
		end

		candidate.build_id = next_id
		used_ids[next_id] = true
		next_id = next_id + 1

		return candidate.build_id
	end

	local function add(candidate, stamp_new, report_outcome)
		if type(candidate) ~= "table" or type(candidate.player) ~= "table" then
			return
		end

		for i = 1, #merged do
			local retained = merged[i]

			if BuildFile.same_build(retained, candidate) then
				if (retained.comment == nil or retained.comment == "") and candidate.comment ~= nil and candidate.comment ~= "" then
					retained.comment = candidate.comment
				end

				retained.saved_at = retained.saved_at or candidate.saved_at
				merge_source_names(retained, candidate)
				merge_equipment_hints(retained, candidate)
				if report_outcome then result.duplicate = true end

				return
			end
		end

		allocate_id(candidate)
		merge_source_names(candidate, candidate)
		candidate.saved_at = candidate.saved_at or (stamp_new and date or nil)
		merged[#merged + 1] = candidate
		if report_outcome then result.added = true end
	end

	for i = 1, #(type(existing) == "table" and existing or {}) do
		add(existing[i], false, false)
	end

	for i = 1, #(type(incoming) == "table" and incoming or {}) do
		add(incoming[i], true, true)
	end

	for i = 1, #merged do
		merged[i].index = i
	end

	return merged, next_id, result
end

function BuildFile.load(decode, deps)
	decode = decode or Json.decode
	local io_lib = host_libraries(deps)
	local _, os_lib = host_libraries(deps)
	local path, path_error = BuildFile.path(deps)

	if not path then
		return nil, nil, "path", path_error
	end

	if not io_lib or type(io_lib.open) ~= "function" then
		return nil, path, "io", "file access is unavailable"
	end

	if type(decode) ~= "function" then
		return nil, path, "decode", "JSON decoder unavailable"
	end
	local function parse(text)
		local decode_ok, document = pcall(decode, text)
		if not decode_ok or type(document) ~= "table" then
			return nil, "decode", "build file contains invalid JSON"
		end
		local version = tonumber(document.version)
		if document.format ~= BuildFile.FORMAT
			or (version ~= BuildFile.VERSION and version ~= BuildFile.LEGACY_VERSION)
			or type(document.builds) ~= "table" then
			return nil, "format", "unsupported build-file format or version"
		end
		return document
	end
	local function candidate(candidate_path)
		local text, code, err = read_text(candidate_path, io_lib)
		if not text then return nil, nil, code, err end
		local document, parse_code, parse_error = parse(text)
		return document, text, parse_code, parse_error
	end
	local document, text, load_code, load_error = candidate(path)
	local recovered
	if not document then
		local temp_document, temp_text, temp_code, temp_error = candidate(path .. ".tmp")
		if temp_document then
			local restored, restore_error = write_raw(path, temp_text, io_lib, os_lib)
			if not restored then
				return nil, path, "recovery", "valid temporary build file found but could not restore it: " .. tostring(restore_error)
			end
			remove_file(path .. ".tmp", os_lib)
			document, text, recovered = temp_document, temp_text, "recovered_temp"
		else
			local backup_document, backup_text, backup_code, backup_error = candidate(path .. ".bak")
			if backup_document then
				local restored, restore_error = write_raw(path, backup_text, io_lib, os_lib)
				if not restored then
					return nil, path, "recovery", "valid build backup found but could not restore it: " .. tostring(restore_error)
				end
				document, text, recovered = backup_document, backup_text, "recovered_backup"
			elseif load_code == "missing" and temp_code == "missing" and backup_code == "missing" then
				return nil, path, "missing", load_error or temp_error or backup_error or "file not found"
			else
				-- A missing destination is not an empty library if a staged or
				-- backup candidate exists but cannot be read or decoded. Return the
				-- first real candidate failure so update() refuses to overwrite it.
				local failures = {
					{load_code, load_error},
					{temp_code, temp_error},
					{backup_code, backup_error},
				}
				for i = 1, #failures do
					local code, err = failures[i][1], failures[i][2]
					if code and code ~= "missing" then
						return nil, path, code, err or "build file could not be read"
					end
				end
				return nil, path, "read", "build file could not be read"
			end
		end
	end

	local records, next_build_id = BuildFile.merge({}, document.builds,
		nil, tonumber(document.version) == BuildFile.VERSION and document.next_build_id or nil)

	return records, path, nil, nil, next_build_id, recovered
end

function BuildFile.save(records, encode, deps)
	encode = encode or Json.encode
	local io_lib, os_lib = host_libraries(deps)
	local path, path_error = BuildFile.path(deps)

	if not path then
		return nil, path_error
	elseif not io_lib or type(io_lib.open) ~= "function" then
		return nil, "file access is unavailable"
	elseif type(encode) ~= "function" then
		return nil, "JSON encoder unavailable"
	end

	local next_build_id = next_id_value(deps and deps.next_build_id, highest_build_id(records))
	local document = {
		format = BuildFile.FORMAT,
		version = BuildFile.VERSION,
		next_build_id = next_build_id,
		builds = Json.array({}),
	}
	for i = 1, #(type(records) == "table" and records or {}) do
		document.builds[i] = records[i]
	end
	local encode_ok, compact = pcall(encode, document)

	if not encode_ok or type(compact) ~= "string" then
		return nil, "could not encode build file: " .. tostring(compact)
	end

	local atomic = os_lib and type(os_lib.rename) == "function"
	-- Written compact. Indenting cost more than half the file and nothing reads
	-- it by hand; any JSON decoder still loads previously indented files.
	local ok, save_error = write_file(path, compact .. "\n", io_lib, os_lib, atomic)
	if not ok then return nil, save_error end

	return path
end

function BuildFile.update(incoming, encode, decode, deps)
	local existing, path, load_code, load_error, next_build_id = BuildFile.load(decode, deps)

	if not existing and load_code ~= "missing" then
		return nil, path, load_error
	end

	local _, os_lib = host_libraries(deps)
	local date

	if os_lib and type(os_lib.date) == "function" then
		local ok, value = pcall(os_lib.date, "%Y-%m-%d %H:%M:%S")

		date = ok and value or nil
	end

	local merged, allocated_next_id, result = BuildFile.merge(existing or {}, incoming, date, next_build_id)
	local save_deps = {}

	for key, value in pairs(deps or {}) do
		save_deps[key] = value
	end

	save_deps.next_build_id = allocated_next_id
	local saved_path, save_error = BuildFile.save(merged, encode, save_deps)

	if not saved_path then
		return nil, path, save_error
	end

	return merged, saved_path, allocated_next_id, result
end

return BuildFile
