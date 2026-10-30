local Dump = {}
local mod = get_mod and get_mod("what_loadout")
local Json = mod and mod.what_loadout_load_module("what_common/json")
	 or require("what_common/json")
local Compatibility = mod and mod.what_loadout_load_module("what_loadout_talent_compatibility")
	or require("what_loadout_talent_compatibility")

local function message(mod, key, fallback, ...)
	if type(mod.localize) == "function" then
		return mod:localize(key, ...)
	end

	return string.format(fallback, ...)
end

Dump.EXPORT_FORMAT = "what_loadout_build"
Dump.EXPORT_VERSION = 1

local function scalar(value)
	local kind = type(value)

	if kind == "string" or kind == "number" or kind == "boolean" then
		return value
	end

	return nil
end

local function safe_method(object, method, ...)
	if object == nil then
		return false, nil
	end

	local lookup_ok, callback = pcall(function()
		return object[method]
	end)

	if not lookup_ok or type(callback) ~= "function" then
		return false, nil
	end

	return pcall(callback, object, ...)
end

local function safe_field(object, field)
	if object == nil then
		return nil
	end

	local ok, value = pcall(function()
		return object[field]
	end)

	return ok and value or nil
end

local function method_scalar(object, method)
	local ok, value = safe_method(object, method)

	return ok and scalar(value) or nil
end

local function profile_snapshot(profile)
	if type(profile) ~= "table" then
		return nil
	end

	local archetype = safe_field(profile, "archetype")

	return {
		ready = true,
		name = scalar(safe_field(profile, "name")),
		archetype = scalar(safe_field(archetype, "name")),
		level = tonumber(safe_field(profile, "current_level")),
	}
end

local function member_snapshot(member, index, kind)
	if member == nil then
		return nil
	end

	local profile_ok, profile = safe_method(member, "profile")
	local profile_data = profile_ok and profile_snapshot(profile) or nil
	local name = method_scalar(member, "name") or (profile_data and profile_data.name)

	return {
		index = index,
		kind = kind,
		unique_id = method_scalar(member, "unique_id"),
		account_id = method_scalar(member, "account_id"),
		peer_id = method_scalar(member, "peer_id"),
		slot = method_scalar(member, "slot"),
		name = name,
		presence = method_scalar(member, "presence_name"),
		online = method_scalar(member, "is_online"),
		connected = method_scalar(member, "is_connected"),
		human = method_scalar(member, "is_human_controlled"),
		party_player = method_scalar(member, "is_party_player"),
		profile = profile_data,
	}
end

local function snapshot_members(source, kind, preserve_order)
	local out = {}

	if type(source) ~= "table" then
		return out
	end

	local function add(key, member)
		local entry = member_snapshot(member, key, kind)

		if entry then
			out[#out + 1] = entry
		end
	end

	if preserve_order then
		for index, member in ipairs(source) do
			add(index, member)
		end
	else
		for key, member in pairs(source) do
			add(key, member)
		end
	end

	if not preserve_order then
		table.sort(out, function(a, b)
			local a_slot = tonumber(a.slot)
			local b_slot = tonumber(b.slot)

			if a_slot and b_slot and a_slot ~= b_slot then
				return a_slot < b_slot
			elseif a_slot and not b_slot then
				return true
			elseif b_slot and not a_slot then
				return false
			end

			local a_id = tostring(a.unique_id or a.account_id or "")
			local b_id = tostring(b.unique_id or b.account_id or "")

			return a_id < b_id
		end)
	end

	return out
end

local function party_game_state_snapshot(party_manager)
	local ok, state = safe_method(party_manager, "party_game_state")

	if not ok or type(state) ~= "table" then
		return nil
	end

	local params = safe_field(state, "params")
	local game_session = safe_field(state, "game_session")

	return {
		status = scalar(safe_field(state, "status")),
		party_id = scalar(safe_field(state, "party_id")),
		version = scalar(safe_field(state, "version")),
		private_session = scalar(safe_field(params, "private_session")),
		game_session_id = scalar(safe_field(game_session, "game_session_id")),
	}
end

-- Capture the party and hub populations together. The two lists intentionally
-- remain separate: PlayerManager.players() includes every nearby hub visitor.
function Dump.party_snapshot(managers)
	local player_manager = managers and managers.player
	local party_manager = managers and managers.party_immaterium
	local local_player_ok, local_player = safe_method(player_manager, "local_player", 1)
	local players_ok, players = safe_method(player_manager, "players")
	local others_ok, other_members = safe_method(party_manager, "other_members")
	local all_ok, all_members = safe_method(party_manager, "all_members")
	local started_ok, started = safe_method(party_manager, "is_started")
	local state_ok, current_state = safe_method(party_manager, "current_state")
	local party_id_ok, party_id = safe_method(party_manager, "party_id")
	local count_ok, other_count = safe_method(party_manager, "num_other_members")

	return {
		party = {
			manager_present = party_manager ~= nil,
			is_started = started_ok and scalar(started) or nil,
			current_state = state_ok and scalar(current_state) or nil,
			party_id = party_id_ok and scalar(party_id) or nil,
			other_count = count_ok and tonumber(other_count) or (others_ok and type(other_members) == "table" and #other_members or nil),
			game_state = party_game_state_snapshot(party_manager),
			other_members_available = others_ok and type(other_members) == "table",
			all_members_available = all_ok and type(all_members) == "table",
		},
		local_player = local_player_ok and member_snapshot(local_player, 1, "local_player") or nil,
		party_members = others_ok and snapshot_members(other_members, "party_other", true) or {},
		party_all_members = all_ok and snapshot_members(all_members, "party_all", true) or {},
		hub_players = players_ok and snapshot_members(players, "player_manager", false) or {},
	}
end

local function value_text(value)
	return value == nil and "<unavailable>" or tostring(value)
end

local function profile_text(profile)
	if not profile then
		return "not-ready"
	end

	return string.format("%s/%s/lvl%s", value_text(profile.name), value_text(profile.archetype), value_text(profile.level))
end

local function member_text(entry)
	return string.format(
		"%s uid=%s account=%s peer=%s slot=%s name=%s presence=%s online=%s connected=%s human=%s party_player=%s profile=%s",
		value_text(entry.kind),
		value_text(entry.unique_id),
		value_text(entry.account_id),
		value_text(entry.peer_id),
		value_text(entry.slot),
		value_text(entry.name),
		value_text(entry.presence),
		value_text(entry.online),
		value_text(entry.connected),
		value_text(entry.human),
		value_text(entry.party_player),
		profile_text(entry.profile)
	)
end

local function echo_members(mod, label, members)
	mod:echo("  %s: %d", label, #members)

	for i = 1, #members do
		mod:echo("    [%d] %s", i, member_text(members[i]))
	end
end

function Dump.party(mod, managers)
	local snapshot = Dump.party_snapshot(managers or rawget(_G, "Managers"))
	local party = snapshot.party
	local game_state = party.game_state

	mod:echo("what_loadout: party diagnostic")
	mod:echo("  party_manager=%s started=%s state=%s party_id=%s other_count=%s", party.manager_present and "present" or "missing", value_text(party.is_started), value_text(party.current_state), value_text(party.party_id), value_text(party.other_count))
	mod:echo("  game_state status=%s party_id=%s version=%s private_session=%s game_session_id=%s", value_text(game_state and game_state.status), value_text(game_state and game_state.party_id), value_text(game_state and game_state.version), value_text(game_state and game_state.private_session), value_text(game_state and game_state.game_session_id))

	if snapshot.local_player then
		mod:echo("  local: %s", member_text(snapshot.local_player))
	else
		mod:echo("  local: <unavailable>")
	end

	echo_members(mod, "party other_members", snapshot.party_members)
	echo_members(mod, "party all_members", snapshot.party_all_members)
	echo_members(mod, "PlayerManager players (hub population)", snapshot.hub_players)

	return snapshot
end

-- Export maps as sorted records for deterministic JSON.
local function sorted_entries(source)
	local out = Json.array({})

	for key, value in pairs(type(source) == "table" and source or {}) do
		local clean = scalar(value)

		if clean ~= nil then
			out[#out + 1] = {
				key = tostring(key),
				value = clean,
			}
		end
	end

	table.sort(out, function(a, b)
		return a.key < b.key
	end)

	return out
end

-- Live profiles hold { tier, target_slot } per talent; the export keeps the tier.
local function talent_tiers(talents)
	local out = {}

	for name, data in pairs(type(talents) == "table" and talents or {}) do
		out[name] = type(data) == "table" and data.tier or data
	end

	return out
end

local function trait_entries(source, Profile)
	local out = Json.array({})

	for i = 1, #(type(source) == "table" and source or {}) do
		local entry = source[i]

		if type(entry) == "table" then
			out[#out + 1] = {
				id = scalar(entry.id),
				trait = Profile and Profile.trait_name and Profile.trait_name(entry.id) or nil,
				rarity = tonumber(entry.rarity),
				value = tonumber(entry.value),
			}
		end
	end

	return out
end


local function base_stat_entries(source)
	local out = Json.array({})

	for i = 1, #(type(source) == "table" and source or {}) do
		local entry = source[i]

		if type(entry) == "table" and entry.name then
			out[#out + 1] = {
				name = tostring(entry.name),
				value = tonumber(entry.value),
			}
		end
	end

	return out
end

local function item_snapshot(item, Profile, shaped)
	if type(item) ~= "table" then
		return nil
	end

	local stat_keys = {}
	local template
	if Profile and Profile.deps and Profile.deps.weapon_template then
		local ok, result = pcall(Profile.deps.weapon_template, item)
		template = ok and result or nil
	end
	for _, stat in ipairs(item.base_stats or {}) do
		local definition = template and template.base_stats and template.base_stats[stat.name]
		if definition and definition.display_name then stat_keys[stat.name] = definition.display_name end
	end
	return {
		master_id = scalar(item.name),
		gear_id = scalar(item.__original_gear_id or item.gear_id),
		pattern = scalar(item.parent_pattern),
		stat_keys = next(stat_keys) and stat_keys or nil,
		display_name = shaped and shaped.name or nil,
		hud_icon = shaped and scalar(shaped.hud_icon) or nil,
		rating = Profile and Profile.rating and Profile.rating(item) or tonumber(item.itemLevel),
		item_level = tonumber(item.itemLevel),
		base_item_level = tonumber(item.baseItemLevel),
		rarity = tonumber(item.rarity),
		item_type = scalar(item.item_type),
		base_stats = base_stat_entries(item.base_stats),
		perks = trait_entries(item.perks, Profile),
		blessings = trait_entries(item.traits, Profile),
	}
end

Dump.item_snapshot = item_snapshot

-- Inverse of item_snapshot: the live item shape engine stat code reads.
function Dump.live_item(snapshot, get_item)
	if type(snapshot) ~= "table" then
		return nil
	end

	local item = {}

	for key, value in pairs(snapshot) do
		item[key] = value
	end

	item.name = snapshot.master_id or snapshot.name
	item.traits = snapshot.blessings or snapshot.traits
	item.itemLevel = snapshot.item_level or snapshot.rating
	item.baseItemLevel = snapshot.base_item_level or snapshot.baseItemLevel

	if type(get_item) == "function" and type(item.name) == "string" then
		local ok, master = pcall(get_item, item.name)

		if ok and type(master) == "table" then
			setmetatable(item, { __index = master })
		end
	end

	return item
end

-- Instance IDs are lookup hints; portable build identity uses item properties.
function Dump.profile_snapshot(profile, Profile)
	if type(profile) ~= "table" then
		return nil
	end

	local loadout = type(profile.loadout) == "table" and profile.loadout or {}
	local archetype = type(profile.archetype) == "table" and profile.archetype or {}
	local melee = Profile and Profile.read_weapon and Profile.read_weapon(loadout, Profile.SLOTS.melee) or nil
	local ranged = Profile and Profile.read_weapon and Profile.read_weapon(loadout, Profile.SLOTS.ranged) or nil
	local signature_talents, signature_talent_icons, signature_talent_descriptions
	if Profile and Profile.read_talents then
		signature_talents, signature_talent_icons, signature_talent_descriptions =
			Profile.read_talents(profile)
	end
	local curios = Json.array({})

	for i = 1, 3 do
		local slot = "slot_attachment_" .. i

		curios[i] = {
			slot = slot,
			item = item_snapshot(loadout[slot], Profile),
		}
	end

	return {
		name = scalar(profile.name) or "",
		gender = scalar(profile.gender),
		archetype = scalar(archetype.name),
		level = tonumber(profile.current_level),
		talent_layout = scalar(archetype.talent_layout_file_path),
		-- Capture now, while this profile is live. Saving an older history record
		-- must preserve its original marker (including a missing legacy marker).
		talent_tree = Compatibility.capture(archetype),
		signature_talents = signature_talents,
		signature_talent_icons = signature_talent_icons,
		signature_talent_descriptions = signature_talent_descriptions,
		talents = sorted_entries(talent_tiers(profile.talents)),
		selected_nodes = sorted_entries(profile.selected_nodes),
		weapons = {
			melee = item_snapshot(loadout[Profile.SLOTS.melee], Profile, melee),
			ranged = item_snapshot(loadout[Profile.SLOTS.ranged], Profile, ranged),
		},
		curios = curios,
	}
end

-- Inverse of profile_snapshot. Talents are rebuilt from the saved nodes the
-- way ProfileUtils builds a live profile, so the main tree must be unchanged.
function Dump.saved_profile(player, Profile)
	local deps = type(Profile) == "table" and type(Profile.deps) == "table" and Profile.deps or {}
	local archetypes, parser, player_talents = deps.archetypes, deps.talent_parser, deps.player_talents
	local archetype = type(player) == "table" and type(archetypes) == "table" and archetypes[player.archetype]

	if type(archetype) ~= "table" or type(parser) ~= "table" or type(player_talents) ~= "table"
			or type(deps.talent_layout) ~= "function" then
		return nil
	end

	local layout = deps.talent_layout(archetype.talent_layout_file_path)

	if Compatibility.status(player, archetype, layout) ~= "current" then
		return nil
	end

	local selected_nodes = Profile.saved_talent_map(player.selected_nodes)
	local talents = {}

	parser.selected_talents_from_selected_nodes(layout, selected_nodes, talents)

	local specialization = deps.talent_layout(archetype.specialization_talent_layout_file_path)

	if specialization then
		parser.selected_talents_from_selected_nodes(specialization, selected_nodes, talents)
	end

	player_talents.add_archetype_base_talents(archetype, talents)
	parser.validate_talent_layouts(talents, parser.archetype_layouts(archetype), false)

	local weapons = type(player.weapons) == "table" and player.weapons or {}
	local loadout = {
		[Profile.SLOTS.melee] = Dump.live_item(weapons.melee, deps.get_item),
		[Profile.SLOTS.ranged] = Dump.live_item(weapons.ranged, deps.get_item),
	}

	for i, entry in ipairs(type(player.curios) == "table" and player.curios or {}) do
		if type(entry) == "table" then
			loadout[entry.slot or "slot_attachment_" .. i] = Dump.live_item(entry.item, deps.get_item)
		end
	end

	return {
		name = player.name,
		archetype = archetype,
		current_level = tonumber(player.level),
		talents = talents,
		selected_nodes = selected_nodes,
		loadout = loadout,
	}
end

function Dump.build_record(profile, Profile)
	local player = Dump.profile_snapshot(profile, Profile)

	if not player then
		return nil
	end

	return {
		format = Dump.EXPORT_FORMAT,
		version = Dump.EXPORT_VERSION,
		player = player,
	}
end

local function holder_profile(holder)
	if type(holder) ~= "table" then
		return nil
	end

	if type(holder.profile) == "function" then
		local ok, profile = pcall(holder.profile, holder)

		return ok and type(profile) == "table" and profile or nil
	end

	return type(holder.profile) == "table" and holder.profile or nil
end

function Dump.available_profiles(managers)
	local manager = managers and managers.player
	local out = {}
	local seen = {}

	local function add(profile)
		if type(profile) ~= "table" then
			return
		end

		local identity = profile.character_id or profile

		if not seen[identity] then
			seen[identity] = true
			out[#out + 1] = profile
		end
	end

-- Keep pcall separate because Lua logical operators collapse multiple returns.
	if manager and type(manager.human_players) == "function" then
		local ok, players = pcall(manager.human_players, manager)

		if ok and type(players) == "table" then
			for _, player in pairs(players) do
				add(holder_profile(player))
			end
		end
	end

-- Views retain profiles when PlayerManager is incomplete or already torn down.
	local ui = managers and managers.ui

	if ui and type(ui.view_instance) == "function" then
		for _, view_name in ipairs({ "lobby_view", "end_view" }) do
			local ok, view = pcall(ui.view_instance, ui, view_name)
			local slots = ok and view and view._spawn_slots

			for i = 1, #(type(slots) == "table" and slots or {}) do
				local slot = slots[i]

				add(holder_profile(slot and slot.player))
				add(holder_profile(slot and slot.player_info))
				add(slot and type(slot.profile) == "table" and slot.profile or nil)
			end
		end
	end

	if #out == 0 and manager and type(manager.local_player) == "function" then
		local ok, player = pcall(manager.local_player, manager, 1)

		if ok then
			add(holder_profile(player))
		end
	end

	table.sort(out, function(a, b)
		return tostring(a.name or "") < tostring(b.name or "")
	end)

	return out
end

function Dump.all(mod, Profile, encode, persist)
	local profiles = Dump.available_profiles(rawget(_G, "Managers"))
	local json_encode = encode or Json.encode

	if #profiles == 0 then
		mod:echo(message(mod, "wl_export_no_profiles",
			"What Loadout: no player profiles are available yet; retry after the team has loaded"))

		return 0
	end

	if type(json_encode) ~= "function" then
		mod:echo(message(mod, "wl_export_json_unavailable",
			"What Loadout: the JSON encoder is unavailable"))

		return 0
	end

	local exported_records = {}
	local written = 0

	for i = 1, #profiles do
		local record = Dump.build_record(profiles[i], Profile)
		record.index = i

		local ok, encoded = pcall(json_encode, record)

		if ok then
			written = written + 1
			exported_records[#exported_records + 1] = record
		else
			mod:error("failed to encode build for %s: %s", tostring(profiles[i].name), tostring(encoded))
		end
	end

	local saved_records = exported_records
	local path
	local save_error

	if written > 0 and type(persist) == "function" then
		local ok, records_or_error, saved_path, persist_error = pcall(persist, exported_records)

		if ok and type(records_or_error) == "table" then
			saved_records = records_or_error
			path = saved_path
		else
			save_error = ok and (persist_error or saved_path or records_or_error) or records_or_error
		end
	end

	if path then
		mod:echo(message(mod, "wl_export_saved",
			"What Loadout: saved %d/%d player builds; the library now contains %d",
			written, #profiles, #saved_records))
		mod:echo("  %s", path)
		mod:echo(message(mod, "wl_export_open_library",
			"Open the saved-build library to preview and apply a build"))
	elseif save_error then
		mod:error("build file save failed: %s", tostring(save_error))
		mod:echo(message(mod, "wl_export_save_failed",
			"What Loadout: prepared %d/%d builds in memory, but could not save the file",
			written, #profiles))
	else
		mod:echo(message(mod, "wl_export_prepared",
			"What Loadout: prepared %d/%d player builds in memory", written, #profiles))
	end

	return written, path, save_error
end

local function describe_list(mod, label, list, Profile, shaped)
	if type(list) ~= "table" or #list == 0 then
		mod:echo("    %s: none", label)

		return
	end

	for i = 1, #list do
		local entry = list[i]
		local resolved = Profile and Profile.trait_name and Profile.trait_name(entry.id)
		local card = shaped and shaped[i]
		local rendered = card and card.name
		local fields = {}

		for key, value in pairs(entry) do
			if key ~= "id" then
				fields[#fields + 1] = string.format("%s=%s", tostring(key), tostring(value))
			end
		end

		table.sort(fields)

		mod:echo("    %s[%d] trait=%s  %s", label, i, tostring(resolved), table.concat(fields, " "))

		if rendered and rendered ~= "" then
			mod:echo("            card=%s %s", rendered, tostring(card.amount or card.tier or ""))
		end
	end
end

function Dump.curios(mod, Profile)
	local player = Managers.player and Managers.player:local_player(1)
	local profile = player and player:profile()
	local loadout = profile and profile.loadout

	if not loadout then
		mod:echo("what_loadout: no local loadout available")

		return
	end

	for i = 1, 3 do
		local slot = "slot_attachment_" .. i
		local item = loadout[slot]

		if type(item) ~= "table" then
			mod:echo("  %s: empty", slot)
		else
			mod:echo("  %s  itemLevel=%s baseItemLevel=%s rating=%s type=%s", slot, tostring(item.itemLevel), tostring(item.baseItemLevel), tostring(Profile.rating(item)), tostring(item.item_type))
			describe_list(mod, "perk", item.perks, Profile)
			describe_list(mod, "trait", item.traits, Profile)
		end
	end
end

local function dump_weapon_slot(mod, Profile, loadout, slot)
	local item = type(loadout) == "table" and loadout[slot] or nil

	if type(item) ~= "table" then
		mod:echo("  %s: empty", slot)

		return
	end

	local shaped = Profile.read_weapon(loadout, slot) or {}

	mod:echo("  %s  name=%s rating=%s rarity=%s", slot, tostring(shaped.name), tostring(Profile.rating(item)), tostring(item.rarity))

	local stats = type(item.base_stats) == "table" and item.base_stats or {}
	local shaped_stats = shaped.stats or {}

	for i = 1, #stats do
		local abbrev = shaped_stats[i]

		mod:echo("    base_stat[%d] name=%s value=%s -> %s %s", i, tostring(stats[i].name), tostring(stats[i].value), tostring(abbrev and abbrev.key), tostring(abbrev and abbrev.value))
	end

	describe_list(mod, "perk", item.perks, Profile, shaped.perks)
	describe_list(mod, "trait", item.traits, Profile, shaped.blessings)
end

function Dump.weapon(mod, Profile)
	local player = Managers.player and Managers.player:local_player(1)
	local profile = player and player:profile()
	local loadout = profile and profile.loadout

	if type(loadout) ~= "table" then
		mod:echo("what_loadout: no local loadout available")

		return
	end

	dump_weapon_slot(mod, Profile, loadout, Profile.SLOTS.melee)
	dump_weapon_slot(mod, Profile, loadout, Profile.SLOTS.ranged)
end

local ASSET_KEY_WORDS = {
	"icon", "texture", "material", "mesh", "model", "unit", "preview", "display", "image",
}

local function asset_key(key)
	local text = string.lower(tostring(key))

	for i = 1, #ASSET_KEY_WORDS do
		if string.find(text, ASSET_KEY_WORDS[i], 1, true) then
			return true
		end
	end

	return false
end

local function sorted_keys(value)
	local keys = {}

	for key in pairs(type(value) == "table" and value or {}) do
		keys[#keys + 1] = key
	end

	table.sort(keys, function(a, b)
		return tostring(a) < tostring(b)
	end)

	return keys
end

local function scalar_text(value)
	local kind = type(value)

	if kind == "string" then
		return string.format("%q", value)
	elseif kind == "number" or kind == "boolean" or kind == "nil" then
		return tostring(value)
	end

	return "<" .. kind .. ">"
end

local function asset_fields(mod, value, path, depth, seen, found)
	if type(value) ~= "table" or depth > 4 or seen[value] then
		return
	end

	seen[value] = true

	for _, key in ipairs(sorted_keys(value)) do
		local child = value[key]
		local child_path = path .. "." .. tostring(key)

		if type(child) == "table" then
			asset_fields(mod, child, child_path, depth + 1, seen, found)
		elseif asset_key(key) or asset_key(path) then
			found[1] = found[1] + 1
			mod:echo("    %s = %s", child_path, scalar_text(child))
		end
	end
end

local function asset_keys(mod, label, value)
	if type(value) ~= "table" then
		mod:echo("  %s: %s", label, scalar_text(value))

		return
	end

	local keys = sorted_keys(value)
	mod:echo("  %s keys: %s", label, table.concat(keys, ", "))

	local found = { 0 }
	asset_fields(mod, value, label, 0, {}, found)

	if found[1] == 0 then
		mod:echo("    <no asset-like fields found>")
	end
end

function Dump.weapon_assets(mod, Profile)
	local player = Managers.player and Managers.player:local_player(1)
	local profile = player and player:profile()
	local loadout = profile and profile.loadout

	if type(loadout) ~= "table" then
		mod:echo("what_loadout: no local loadout available")

		return
	end

	local get_item = Profile and Profile.deps and Profile.deps.get_item

	for _, slot in ipairs({ Profile.SLOTS.melee, Profile.SLOTS.ranged }) do
		local item = loadout[slot]
		mod:echo("what_loadout: asset diagnostic %s", slot)

		if type(item) ~= "table" then
			mod:echo("  raw item: empty")
		else
			mod:echo("  raw name/master_id = %s", scalar_text(item.name))
			asset_keys(mod, "raw", item)

			if type(get_item) == "function" and type(item.name) == "string" then
				local ok, master_item = pcall(get_item, item.name)

				mod:echo("  master lookup: %s", ok and type(master_item) == "table" and "ok" or "failed")
				asset_keys(mod, "master", master_item)
			else
				mod:echo("  master lookup: unavailable")
			end
		end
	end
end

return Dump
