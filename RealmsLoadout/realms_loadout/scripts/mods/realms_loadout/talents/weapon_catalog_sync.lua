-- Realms Loadout local-item catalog validation and rebuilding.
--
-- The submitted profile's loadout_item_data owns the equipped item values;
-- the local catalogs only supply metadata missing from older saved profiles. The
-- official inventory view (used by the inspection button) has no rebuild step,
-- so a teammate can only see the modified weapon once the receiving client
-- knows the owner's catalog entry.
--
-- The v2 loadout transaction submits the trimmed equipped-item catalog beside
-- the packed profile and talent build. Validation is side-effect free; the
-- controller publishes the prepared catalog only after the profile commits.
local mod = get_mod("realms_loadout")
if mod._weapon_catalog_sync then return mod._weapon_catalog_sync end

local WeaponCatalog = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/weapon_catalog")
local AttachmentCatalog = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/attachment_catalog")
local Storage = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/storage")

local MasterItems = require("scripts/backend/master_items")

local CATALOG_VERSION = 1

local KIND_WEAPON = "weapon"
local KIND_ATTACHMENT = "attachment"

local MAX_ENTRIES = 12
local MAX_ENTRY_BYTES = 8 * 1024
local MAX_TOTAL_BYTES = 64 * 1024
local MAX_SANITIZE_DEPTH = 8
local MAX_SANITIZE_NODES = 4000
local MAX_PERKS = WeaponCatalog.MAX_MODIFIER_SLOTS
local MAX_TRAITS = WeaponCatalog.MAX_MODIFIER_SLOTS
local MAX_BASE_STATS = 8
local MAX_SLOTS = 6

local OVERRIDE_KEYS = {
	"ver",
	"rarity",
	"characterLevel",
	"itemLevel",
	"baseItemLevel",
	"base_stats",
	"perks",
	"traits",
	"slot_weapon_skin",
	"attachments",
}

local INTEGER_OVERRIDE_KEYS = {
	"ver",
	"rarity",
	"characterLevel",
	"itemLevel",
	"baseItemLevel",
}

local state = {
	official_ui_profiles = {},
	suspended = false,
}

-- remote[peer][local_player_id][character_id] = { by_source = { [source_gear_id] = entry }, revision, received_at }
-- Memory only: another player's catalog must never reach the local JSON files
-- or WeaponCatalog's cache, or it would show up in the local forge.
local remote = {}

local function normalize_peer_id(peer_id)
	return peer_id and string.lower(tostring(peer_id)) or nil
end

local function local_peer_id()
	local player = Managers.player and Managers.player:local_player_safe(1)

	return player and normalize_peer_id(player:peer_id())
end

local function profile_key(peer_id, local_player_id)
	return string.format("%s|%s", normalize_peer_id(peer_id) or "local", tostring(local_player_id or 1))
end

local function player_for_peer(peer_id, local_player_id)
	local player_manager = Managers.player

	if not player_manager then
		return nil
	end

	return player_manager:player(peer_id, local_player_id)
		or player_manager:player(normalize_peer_id(peer_id), local_player_id)
end

-- remote[peer][local_player_id][character_id]
local function remote_store(peer, local_player_id, character_id)
	local by_peer = remote[peer]
	local by_player = by_peer and by_peer[local_player_id]

	return by_player and by_player[character_id] or nil
end

--------------------------------------------------------------------------------
-- Payload: the equipped local items only, trimmed of the master item snapshot.
-- __master_item is 86% of a catalog entry (~18 KB of ~21 KB measured) and the
-- receiving client resolves the same master item from its own game data.
--------------------------------------------------------------------------------

local function trim_entry(entry, kind, item_data)
	local source_gear_id = item_data and item_data.source_gear_id or entry and entry.source_gear_id
	local master_id = item_data and item_data.id or entry and entry.id

	if type(source_gear_id) ~= "string" or source_gear_id == "" then
		return nil
	end
	if type(master_id) ~= "string" or master_id == "" then
		return nil
	end

	local result = {
		kind = kind,
		source_gear_id = source_gear_id,
		id = master_id,
		name = entry and entry.name or master_id,
		slots = entry and entry.slots or nil,
		item_type = entry and entry.item_type or nil,
		rarity = entry and entry.rarity or nil,
		itemLevel = entry and entry.itemLevel or nil,
		baseItemLevel = entry and entry.baseItemLevel or nil,
		characterLevel = entry and entry.characterLevel or nil,
		weapon_template = entry and entry.weapon_template or nil,
		overrides = item_data and item_data.overrides or entry and entry.overrides or nil,
	}
	local overrides = result.overrides
	local level_keys = { "rarity", "itemLevel", "baseItemLevel", "characterLevel" }

	for i = 1, #level_keys do
		local key = level_keys[i]
		local value = type(overrides) == "table" and overrides[key] or item_data and item_data[key]

		if value ~= nil then
			result[key] = value
		end
	end

	return result
end

local function collect_candidates(profile)
	local result = {}
	local seen = {}

	local function add(item_data)
		if type(item_data) ~= "table" then
			return
		end

		local source_gear_id = item_data.source_gear_id

		if type(source_gear_id) ~= "string" or source_gear_id == "" or seen[source_gear_id] then
			return
		end

		local kind

		if item_data.local_attachment == true then
			kind = KIND_ATTACHMENT
		elseif item_data.local_weapon == true then
			kind = KIND_WEAPON
		else
			-- Official weapons/curios keep their edits in the profile's own
			-- overrides; only Realms-local items need the catalog.
			return
		end

		seen[source_gear_id] = true
		result[#result + 1] = { item_data = item_data, kind = kind }
	end

	local live = profile and profile.loadout_item_data

	if type(live) == "table" then
		for _, item_data in pairs(live) do
			add(item_data)
		end
	end

	return result
end

local function local_catalog(profile_override)
	if state.suspended then
		return nil
	end

	local player = Managers.player and Managers.player:local_player_safe(1)
	local profile = profile_override or player and player:profile()

	if type(profile) ~= "table" or type(profile.character_id) ~= "string" then
		return nil
	end

	local candidates = collect_candidates(profile)

	local entries = {}

	for i = 1, #candidates do
		local candidate = candidates[i]
		local catalog = candidate.kind == KIND_ATTACHMENT and AttachmentCatalog or WeaponCatalog
		local catalog_data = catalog.ensure_catalog(profile)
		local source_gear_id = candidate.item_data.source_gear_id
		local entry = catalog_data and catalog_data.by_source and catalog_data.by_source[source_gear_id]
		local trimmed = trim_entry(entry or {}, candidate.kind, candidate.item_data)

		if trimmed then
			entries[#entries + 1] = trimmed
		end
	end

	table.sort(entries, function (a, b)
		return tostring(a.source_gear_id) < tostring(b.source_gear_id)
	end)

	local payload = {
		character_id = profile.character_id,
		local_player_id = player:local_player_id(),
		catalog_version = CATALOG_VERSION,
		entries = entries,
	}
	local ok, signature = pcall(cjson.encode, entries)

	if not ok or type(signature) ~= "string" then
		return nil
	end

	return payload, signature
end

local function safe_local_catalog(profile_override)
	local ok, payload, signature = pcall(local_catalog, profile_override)

	if not ok then
		mod:warning("realms_loadout weapon sync could not build the local catalog: %s", tostring(payload))

		return nil
	end

	return payload, signature
end

--------------------------------------------------------------------------------
-- Validation. The host only ever stores what it can re-check against the game's
-- own data; nothing from the wire is used as-is.
--------------------------------------------------------------------------------

local function sanitize(value, depth, seen, budget)
	local value_type = type(value)

	if value_type == "table" then
		if depth > MAX_SANITIZE_DEPTH or seen[value] then
			return nil
		end

		seen[value] = true

		local result = {}

		for key, child in pairs(value) do
			budget.nodes = budget.nodes + 1

			if budget.nodes > MAX_SANITIZE_NODES then
				seen[value] = nil

				return nil
			end

			local safe_key = sanitize(key, depth + 1, seen, budget)
			local safe_child = sanitize(child, depth + 1, seen, budget)

			if safe_key ~= nil and safe_child ~= nil then
				result[safe_key] = safe_child
			end
		end

		seen[value] = nil

		return result
	elseif value_type == "number" then
		if value ~= value or value == math.huge or value == -math.huge then
			return nil
		end

		return value
	elseif value_type == "string" then
		if #value > 256 then
			return nil
		end

		return value
	elseif value_type == "boolean" then
		return value
	end

	return nil
end

local function sanitize_overrides(overrides)
	if overrides == nil then
		return nil, "missing"
	end
	if type(overrides) ~= "table" then
		return nil, "type"
	end

	local clean = sanitize(overrides, 0, {}, { nodes = 0 })

	if type(clean) ~= "table" then
		return nil, "structure"
	end

	local result = {}

	for i = 1, #OVERRIDE_KEYS do
		local key = OVERRIDE_KEYS[i]

		if clean[key] ~= nil then
			result[key] = clean[key]
		end
	end

	for i = 1, #INTEGER_OVERRIDE_KEYS do
		local value = result[INTEGER_OVERRIDE_KEYS[i]]

		if value ~= nil and (type(value) ~= "number" or value % 1 ~= 0 or value < 0 or value > 100000) then
			return nil, INTEGER_OVERRIDE_KEYS[i] .. ".integer_range"
		end
	end

	if result.perks ~= nil then
		if type(result.perks) ~= "table" then
			return nil, "perks.type"
		end
		if #result.perks > MAX_PERKS then
			return nil, "perks.count(limit=" .. MAX_PERKS .. ")"
		end

		for i = 1, #result.perks do
			local perk = result.perks[i]

			if type(perk) ~= "table" or type(perk.id) ~= "string" then
				return nil, "perks[" .. i .. "].id"
			end
		end
	end

	if result.traits ~= nil then
		if type(result.traits) ~= "table" then
			return nil, "traits.type"
		end
		if #result.traits > MAX_TRAITS then
			return nil, "traits.count(limit=" .. MAX_TRAITS .. ")"
		end

		for i = 1, #result.traits do
			local trait = result.traits[i]

			if type(trait) ~= "table" or type(trait.id) ~= "string" then
				return nil, "traits[" .. i .. "].id"
			end
		end
	end

	if result.base_stats ~= nil then
		if type(result.base_stats) ~= "table" then
			return nil, "base_stats.type"
		end
		if #result.base_stats > MAX_BASE_STATS then
			return nil, "base_stats.count(limit=" .. MAX_BASE_STATS .. ")"
		end

		for i = 1, #result.base_stats do
			local stat = result.base_stats[i]

			if type(stat) ~= "table" or type(stat.name) ~= "string" or type(stat.value) ~= "number" then
				return nil, "base_stats[" .. i .. "]"
			end
		end
	end

	return result
end

local function sanitize_slots(slots)
	if type(slots) ~= "table" then
		return nil
	end

	local result = {}

	for i = 1, #slots do
		local slot_name = slots[i]

		if type(slot_name) ~= "string" or #slot_name > 64 then
			return nil
		end

		result[#result + 1] = slot_name

		if #result > MAX_SLOTS then
			return nil
		end
	end

	return #result > 0 and result or nil
end

local function safe_number(value, maximum)
	if type(value) ~= "number" or value ~= value or value % 1 ~= 0 then
		return nil
	end
	if value < 0 or value > maximum then
		return nil
	end

	return value
end

local function same_values(left, right)
	if type(left) ~= "table" or type(right) ~= "table" then
		return left == right
	end
	for key, value in pairs(left) do
		if not same_values(value, right[key]) then
			return false
		end
	end
	for key in pairs(right) do
		if left[key] == nil then
			return false
		end
	end
	return true
end

local function valid_entry(raw)
	if type(raw) ~= "table" then
		return nil, "malformed"
	end

	local kind = raw.kind

	if kind ~= KIND_WEAPON and kind ~= KIND_ATTACHMENT then
		return nil, "kind"
	end

	local source_gear_id = raw.source_gear_id
	local master_id = raw.id

	if type(source_gear_id) ~= "string" or source_gear_id == "" or #source_gear_id > 128 then
		return nil, "source"
	end
	if type(master_id) ~= "string" or master_id == "" or #master_id > 200 then
		return nil, "id"
	end

	local master_item = MasterItems.get_item(master_id)

	if type(master_item) ~= "table" then
		return nil, "unknown_item"
	end

	local overrides, override_reason = sanitize_overrides(raw.overrides)

	if raw.overrides ~= nil and overrides == nil then
		return nil, "overrides." .. override_reason
	end

	local entry = {
		kind = kind,
		source_gear_id = source_gear_id,
		id = master_id,
		name = master_id,
		slots = sanitize_slots(raw.slots),
		item_type = master_item.item_type or (type(raw.item_type) == "string" and raw.item_type or nil),
		rarity = safe_number(raw.rarity, 1000),
		itemLevel = safe_number(raw.itemLevel, 100000),
		baseItemLevel = safe_number(raw.baseItemLevel, 100000),
		characterLevel = safe_number(raw.characterLevel, 1000),
		weapon_template = master_item.weapon_template or (type(raw.weapon_template) == "string" and raw.weapon_template or nil),
		overrides = overrides,
	}
	local ok, encoded = pcall(cjson.encode, entry)

	if not ok or #encoded > MAX_ENTRY_BYTES then
		return nil, "oversized"
	end

	return entry
end

--------------------------------------------------------------------------------
-- Instance rebuilding. WeaponCatalog.make_local_weapon_instance and
-- AttachmentCatalog.make_local_attachment_instance already do the heavy
-- lifting; the only extra step is restoring the gear id that the packed
-- profile carries, because that is what the official view matches against.
--------------------------------------------------------------------------------

local function build_instance(entry, slot_name)
	if entry.kind == KIND_ATTACHMENT then
		-- The attachment builder writes to its master-item snapshot. Never let
		-- preparing a transaction mutate the game's shared master-item cache.
		local isolated = table.clone_instance(entry)
		isolated.__master_item = table.clone_instance(MasterItems.get_item(entry.id))

		return AttachmentCatalog.make_local_attachment_instance(isolated)
	end

	return WeaponCatalog.make_local_weapon_instance(entry, slot_name)
end

local function expected_gear_id(slot_name, entry)
	if entry.kind == KIND_ATTACHMENT then
		return "realms_local_attachment_" .. tostring(entry.source_gear_id)
	end

	return "realms_local_weapon_" .. tostring(slot_name) .. "_" .. tostring(entry.source_gear_id)
end

local function match_entry(by_source, slot_name, gear_id)
	if type(by_source) ~= "table" or type(gear_id) ~= "string" then
		return nil
	end

	for source_gear_id, entry in pairs(by_source) do
		if gear_id == source_gear_id or gear_id == expected_gear_id(slot_name, entry) then
			return entry
		end
	end

	return nil
end

local function apply_synced_weapons(peer_id, local_player_id, profile)
	if type(profile) ~= "table" then
		return profile
	end

	local peer = normalize_peer_id(peer_id)

	if not peer or peer == local_peer_id() then
		return profile
	end

	local key = profile_key(peer_id, local_player_id)
	local marker = profile.tamm_custom_talents
	local marker_source = marker and marker.source

	-- The equipment transform runs before the talent transform that removes
	-- these transport markers. Keep the remote client's official profile wholly
	-- native while its own official inventory is open; otherwise a normal
	-- official gear id can be mistaken for the source of a Realms-local weapon.
	if marker_source == "realms_loadout_official_ui" then
		state.official_ui_profiles[key] = true

		return profile
	elseif marker_source == "realms_loadout_resume" then
		state.official_ui_profiles[key] = nil
	elseif state.official_ui_profiles[key] then
		return profile
	end

	local stored = remote_store(peer, local_player_id, profile.character_id)

	if not stored then
		return profile
	end

	local item_ids = profile.loadout_item_ids

	if type(item_ids) ~= "table" then
		return profile
	end

	local rebuilt

	for slot_name, gear_id in pairs(item_ids) do
		local entry = match_entry(stored.by_source, slot_name, gear_id)

		if entry then
			local item = build_instance(entry, slot_name)

			if item then
				item.gear_id = gear_id
				item.__gear_id = gear_id

				if not rebuilt then
					rebuilt = table.clone_instance(profile)
					rebuilt.loadout = rebuilt.loadout or {}
					rebuilt.visual_loadout = rebuilt.visual_loadout or {}
				end

				rebuilt.loadout[slot_name] = item
				rebuilt.visual_loadout[slot_name] = item
			end
		end
	end

	return rebuilt or profile
end

local function prepare_catalog(peer, payload, profile)
	if type(payload) ~= "table" or type(payload.character_id) ~= "string" then
		return { accepted = false, reason = "malformed" }
	end
	if payload.catalog_version ~= CATALOG_VERSION then
		return { accepted = false, reason = "version" }
	end

	local local_player_id = payload.local_player_id

	if type(local_player_id) ~= "number" or local_player_id % 1 ~= 0
		or local_player_id < 1 or local_player_id > 4 then
		return { accepted = false, reason = "identity" }
	end

	local entries = payload.entries

	if type(entries) ~= "table" or #entries > MAX_ENTRIES then
		return { accepted = false, reason = "entries" }
	end
	for key in pairs(entries) do
		if type(key) ~= "number" or key % 1 ~= 0 or key < 1 or key > #entries then
			return { accepted = false, reason = "entries" }
		end
	end

	local player = player_for_peer(peer, local_player_id)
	profile = profile or player and player:profile()

	if not player or type(profile) ~= "table" then
		return { accepted = false, retry = true, reason = "loading" }
	end
	if profile.character_id ~= payload.character_id then
		return { accepted = false, reason = "identity" }
	end

	local clean = {}
	local total_bytes = 0

	for i = 1, #entries do
		local entry, reason = valid_entry(entries[i])

		if not entry then
			if reason and reason:match("^overrides%.") then
				local slots = {}
				local item_data = profile.loadout_item_data
				for slot_name, data in pairs(type(item_data) == "table" and item_data or {}) do
					if type(slot_name) == "string" and type(data) == "table"
						and data.source_gear_id == entries[i].source_gear_id then
						slots[#slots + 1] = slot_name
					end
				end
				table.sort(slots)
				reason = reason .. " slot=" .. (#slots > 0 and table.concat(slots, ",") or "unknown") .. " stage=catalog"
			end
			return { accepted = false, reason = reason or "invalid" }
		end

		local ok, encoded = pcall(cjson.encode, entry)

		if not ok then
			return { accepted = false, reason = "invalid" }
		end

		total_bytes = total_bytes + #encoded

		if total_bytes > MAX_TOTAL_BYTES then
			return { accepted = false, reason = "oversized" }
		end

		if clean[entry.source_gear_id] then
			return { accepted = false, reason = "duplicate_source" }
		end

		clean[entry.source_gear_id] = entry
	end

	local rebuilt = table.clone_instance(profile)
	local item_ids = rebuilt.loadout_item_ids
	local item_data = rebuilt.loadout_item_data
	local used = {}

	if type(item_ids) ~= "table" or type(item_data) ~= "table" then
		return { accepted = false, reason = "loadout" }
	end

	for slot_name, data in pairs(item_data) do
		-- Storage's root marker is profile metadata, not an equipment slot.
		-- Retain it for workspace isolation; all actual slots still need tables.
		if slot_name == "custom" then
			if type(data) ~= "boolean" then return { accepted = false, reason = "loadout" } end
		elseif type(data) ~= "table" then
			return { accepted = false, reason = "loadout" }
		end

		local kind = slot_name ~= "custom" and (data.local_attachment == true and KIND_ATTACHMENT
			or data.local_weapon == true and KIND_WEAPON)

		if kind then
			local entry = clean[data.source_gear_id]
			local gear_id = item_ids[slot_name]

			if not entry or entry.kind ~= kind or entry.id ~= data.id
				or (gear_id ~= entry.source_gear_id and gear_id ~= expected_gear_id(slot_name, entry)) then
				return { accepted = false, reason = "item_identity" }
			end

			local canonical, reason = valid_entry(trim_entry(entry, kind, data))

			if not canonical then
				if reason and reason:match("^overrides%.") then
					reason = reason .. " slot=" .. tostring(slot_name) .. " stage=profile"
				end
				return { accepted = false, reason = reason or "overrides" }
			end

			-- Put all inherited levels into the same override layer that the
			-- game's pack/unpack path consumes, including for attachments.
			canonical.overrides = canonical.overrides or {}
			local level_keys = { "rarity", "itemLevel", "baseItemLevel", "characterLevel" }

			for i = 1, #level_keys do
				local key = level_keys[i]
				if canonical.overrides[key] == nil then
					canonical.overrides[key] = canonical[key]
				end
			end

			local item = build_instance(canonical, slot_name)

			if not item then
				return { accepted = false, retry = true, reason = "item_loading" }
			end

			local gear = item.__gear or item.gear
			local instance_data = gear and gear.masterDataInstance
			local overrides = instance_data and instance_data.overrides or item.overrides
			local normalized, override_reason = sanitize_overrides(overrides)

			if type(normalized) ~= "table" then
				return { accepted = false, reason = "overrides." .. override_reason .. " slot=" .. tostring(slot_name) .. " stage=instance" }
			end

			canonical.overrides = normalized
			if used[data.source_gear_id]
				and not same_values(clean[data.source_gear_id].overrides, normalized) then
				return { accepted = false, reason = "source_conflict" }
			end
			clean[data.source_gear_id] = canonical
			used[data.source_gear_id] = true
			data.overrides = table.clone_instance(normalized)
			item.gear_id = gear_id
			item.__gear_id = gear_id
			rebuilt.loadout = rebuilt.loadout or {}
			rebuilt.visual_loadout = rebuilt.visual_loadout or {}
			rebuilt.loadout[slot_name] = item
			rebuilt.visual_loadout[slot_name] = item
		end
	end

	for source in pairs(clean) do
		if not used[source] then
			return { accepted = false, reason = "unequipped_item" }
		end
	end

	return {
		accepted = true,
		profile = rebuilt,
		prepared = {
			peer = normalize_peer_id(peer),
			local_player_id = local_player_id,
			character_id = payload.character_id,
			by_source = clean,
		},
	}
end

--------------------------------------------------------------------------------
-- Display side. The official inventory view is what the inspection button
-- opens; it never calls Realms' own rebuild path.
--------------------------------------------------------------------------------

-- The equipment panel is rendered by the child inventory view, which keeps the
-- table reference handed over in the view context. Update every table the
-- parent owns so icons, stats and the wielded preview all agree.
local function set_preview_item(view, slot_name, item)
	view._preview_profile_equipped_items[slot_name] = item

	local fields = {
		"_starting_profile_equipped_items",
		"_current_profile_equipped_items",
		"_valid_profile_equipped_items",
	}

	for i = 1, #fields do
		local items = view[fields[i]]

		if type(items) == "table" then
			items[slot_name] = item
		end
	end
end

local function apply_inspect_preview(view)
	-- Only the read-only inspection view is rebuilt. The normal official
	-- inventory view must keep operating on the untouched official profile.
	if not view then
		return
	end

	local readonly = view._is_readonly == true
		or (type(view._context) == "table" and view._context.is_readonly == true)

	if not readonly then
		return
	end

	local player = view._preview_player

	if not player or player.__deleted then
		return
	end

	local items = view._preview_profile_equipped_items

	if type(items) ~= "table" then
		return
	end

	local profile = player:profile()

	if type(profile) ~= "table" then
		return
	end

	if view._is_own_player then
		-- RL swaps the local profile back to the official snapshot for the
		-- lifetime of the official view, so read the saved Realms loadout
		-- instead; this is the same source the Realms equipment view uses.
		local working = Storage.load_working_profile(profile)
		local loadout = working and working.loadout

		if type(loadout) == "table" then
			for slot_name, item in pairs(loadout) do
				if WeaponCatalog.is_local_weapon(item) or AttachmentCatalog.is_local_attachment(item) then
					set_preview_item(view, slot_name, item)
				end
			end
		end

		return
	end

	local peer = normalize_peer_id(player:peer_id())
	local stored = remote_store(peer, player:local_player_id(), profile.character_id)
	local item_ids = profile.loadout_item_ids

	if not stored or type(item_ids) ~= "table" then
		return
	end

	for slot_name, gear_id in pairs(item_ids) do
		local entry = match_entry(stored.by_source, slot_name, gear_id)

		if entry then
			local item = build_instance(entry, slot_name)

			if item then
				item.gear_id = gear_id
				item.__gear_id = gear_id
				set_preview_item(view, slot_name, item)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Public API and lifecycle.
--------------------------------------------------------------------------------

-- Transaction API. An empty entries array is authoritative and clears the
-- previous catalog, so switching back to an official item cannot resurrect a
-- stale local weapon by source id.
mod.realms_loadout_transaction_catalog = function (profile)
	local payload, signature = safe_local_catalog(profile)

	if not payload then
		return nil, nil, "catalog_loading"
	end

	return payload, signature
end

mod.realms_loadout_apply_catalog_transaction = function (peer, payload, profile)
	local result = prepare_catalog(peer, payload, profile)

	if not result.accepted then
		return nil, result.reason, result.retry
	end

	return result.profile, nil, nil, result.prepared
end

mod.realms_loadout_commit_catalog_transaction = function (peer, prepared)
	peer = normalize_peer_id(peer)
	if not peer or type(prepared) ~= "table" or prepared.peer ~= peer then
		return false
	end

	remote[peer] = remote[peer] or {}
	local by_peer = remote[peer]
	local local_player_id = prepared.local_player_id
	by_peer[local_player_id] = by_peer[local_player_id] or {}
	local by_player = by_peer[local_player_id]
	local previous = by_player[prepared.character_id]

	by_player[prepared.character_id] = {
		by_source = table.clone_instance(prepared.by_source),
		revision = (previous and previous.revision or 0) + 1,
		received_at = os.time(),
	}
	state.official_ui_profiles[profile_key(peer, local_player_id)] = nil

	return true
end

mod.realms_loadout_forget_catalog_transaction = function (peer)
	peer = normalize_peer_id(peer)
	if not peer then
		remote = {}
		state.official_ui_profiles = {}
		return
	end

	remote[peer] = nil
	for local_player_id = 1, 4 do
		state.official_ui_profiles[profile_key(peer, local_player_id)] = nil
	end
end

mod.update_weapon_catalog_sync = function () end

mod.weapon_catalog_sync_pause = function ()
	state.suspended = true
end

mod.weapon_catalog_sync_resume = function ()
	state.suspended = false
end

mod.weapon_catalog_sync_cleanup = function ()
	state.suspended = true
	remote = {}
	state.official_ui_profiles = {}
end

mod:command("realms_weapon_sync", "Realms Loadout weapon catalog sync status", function ()
	local lines = {
		"Realms weapon catalog: transaction-owned catalog=" .. tostring(CATALOG_VERSION),
	}

	for peer, by_player in pairs(remote) do
		for local_player_id, by_character in pairs(by_player) do
			for character_id, data in pairs(by_character) do
				lines[#lines + 1] = string.format("  peer=%s player=%s character=%s entries=%d revision=%d",
					tostring(peer), tostring(local_player_id), tostring(character_id),
					table.size(data.by_source or {}), data.revision or 0)
			end
		end
	end

	for i = 1, #lines do
		mod:echo(lines[i])
	end
end)

local ProfileHooks = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/realms_profile_hooks")

-- Priority 10: rebuild the synced weapon/attachment instances before the talent
-- transform (priority 20) clones the profile.
ProfileHooks.set_transform("weapon_catalog", function (peer_id, local_player_id, profile)
	if mod._realms_loadout_transaction_v2 then
		return profile
	end

	return apply_synced_weapons(peer_id, local_player_id, profile)
end, 10)

local function resolve_class(name)
	local class = rawget(_G, name)

	if class then
		return class
	end

	local classes = rawget(_G, "CLASS")

	return classes and rawget(classes, name) or nil
end

-- The official inventory view is required lazily by the game, so it may not
-- exist yet when this module loads. Install through DMF's delayed require path
-- (and immediately when the class is already available) instead of probing once
-- at startup: a missing class is a load-order timing difference, not a failure.
local hooked_inventory_views = setmetatable({}, { __mode = "k" })

local function install_inventory_view_hook(InventoryBackgroundView)
	if type(InventoryBackgroundView) ~= "table" or hooked_inventory_views[InventoryBackgroundView] then
		return
	end
	if type(InventoryBackgroundView._setup_inventory) ~= "function" then
		return
	end

	hooked_inventory_views[InventoryBackgroundView] = true

	mod:hook(InventoryBackgroundView, "_setup_inventory", function (func, self, ...)
		local result = func(self, ...)
		local ok, err = pcall(apply_inspect_preview, self)

		if not ok then
			mod:warning("realms_loadout weapon sync could not rebuild the inspection preview: %s", tostring(err))
		end

		return result
	end)
end

install_inventory_view_hook(resolve_class("InventoryBackgroundView"))

mod:hook_require("scripts/ui/views/inventory_background_view/inventory_background_view", function (InventoryBackgroundView)
	install_inventory_view_hook(InventoryBackgroundView)
end)

mod._weapon_catalog_sync = {
	state = state,
	remote = function ()
		return remote
	end,
	apply_inspect_preview = apply_inspect_preview,
	apply_synced_weapons = apply_synced_weapons,
}

return mod._weapon_catalog_sync
