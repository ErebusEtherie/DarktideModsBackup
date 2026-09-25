-- Preparation rows represent committed state. A saved selection is not shown
-- as active until the host-authoritative BD transaction has reached the native
-- profile synchronizer and remained stable.
local mod = get_mod("realms_loadout")
if mod._realms_preparation_loadout then return mod._realms_preparation_loadout end

local Storage = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/storage")
local MasterItems = require("scripts/backend/master_items")

-- Realms/views/preparation_view/loadout.lua joins the three key parts with \31.
local SEPARATOR = "\31"

local state = {
	installed = false,
	cache_character_id = nil,
	cache_active_id = nil,
	cache_compact = nil,
	cache_catalog_stamp = nil,
	cache_weapons = nil,
	cache_loadout_key = nil,
}

local function normalize_peer_id(peer_id)
	return peer_id and string.lower(tostring(peer_id)) or nil
end

local function local_player()
	return Managers.player and Managers.player:local_player_safe(1)
end

local function weapon_icon(item)
	if type(item) ~= "table" then
		return nil
	end

	local master_item = item.name and MasterItems.get_item(item.name)

	return master_item and master_item.hud_icon or item.hud_icon
end

local function weapon_key_part(item)
	if type(item) ~= "table" then
		return ""
	end

	return item.gear_id or item.name or ""
end

-- Reuse the live profile's talent part so talent changes still refresh the row.
local function talent_part(loadout_key)
	if type(loadout_key) ~= "string" then
		return ""
	end

	local first = string.find(loadout_key, SEPARATOR, 1, true)

	if not first then
		return ""
	end

	local second = string.find(loadout_key, SEPARATOR, first + 1, true)

	if not second then
		return ""
	end

	return string.sub(loadout_key, second + 1)
end

local function working_weapons(profile)
	local committed = type(mod.realms_loadout_committed_profile) == "function"
		and mod.realms_loadout_committed_profile() or nil

	if not committed or committed.character_id ~= profile.character_id then
		return nil
	end

	local loadout = committed and committed.loadout

	if type(loadout) ~= "table" then
		return nil
	end

	local primary = loadout.slot_primary
	local secondary = loadout.slot_secondary
	local weapons = {
		{ icon = weapon_icon(primary), item = primary, slot = "slot_primary" },
		{ icon = weapon_icon(secondary), item = secondary, slot = "slot_secondary" },
	}
	local loadout_key = table.concat({ weapon_key_part(primary), weapon_key_part(secondary) }, SEPARATOR)

	state.cache_character_id = committed.character_id
	state.cache_active_id = Storage.get_active_profile_preset_id()
	state.cache_compact = committed
	state.cache_weapons = weapons
	state.cache_loadout_key = loadout_key

	return weapons, loadout_key
end

local function patch_rows(rows)
	local player = local_player()
	local profile = player and player:profile()

	if type(profile) ~= "table" then
		return rows
	end

	local peer_id = normalize_peer_id(player:peer_id())
	local weapons, loadout_key = working_weapons(profile)

	if not weapons then
		return rows
	end

	for i = 1, #rows do
		local row = rows[i]

		if row and row.peer_id == peer_id then
			row.weapons = weapons
			row.loadout_key = loadout_key .. SEPARATOR .. talent_part(row.loadout_key)

			break
		end
	end

	return rows
end

local function realms_preparation()
	local realms = get_mod("Realms")

	return realms and realms._preparation or nil
end

local function install()
	if state.installed then
		return true
	end

	local preparation = realms_preparation()

	if not preparation or type(preparation.player_rows) ~= "function" then
		return false
	end

	mod:hook(preparation, "player_rows", function (func, ...)
		local rows = func(...)

		if type(rows) ~= "table" then
			return rows
		end

		local ok, err = pcall(patch_rows, rows)

		if not ok then
			mod:warning("realms_loadout preparation loadout display failed: %s", tostring(err))
		end

		return rows
	end)

	state.installed = true

	return true
end

mod.update_preparation_loadout_display = function ()
	if not mod:is_enabled() then
		return
	end

	install()
end

mod:command("realms_prep_display", "Realms preparation loadout display status", function ()
	local player = local_player()
	local profile = player and player:profile()
	local saved = profile and Storage.get_active_loadout(profile)

	mod:echo("Realms preparation loadout display")
	mod:echo("  installed=" .. tostring(state.installed) .. " cached=" .. tostring(state.cache_compact ~= nil))
	mod:echo("  active_loadout=" .. tostring(saved and saved.id) .. " character=" .. tostring(profile and profile.character_id))

	local weapons = state.cache_weapons

	if weapons then
		mod:echo("  primary=" .. tostring(weapons[1] and weapons[1].item and weapons[1].item.name))
		mod:echo("  secondary=" .. tostring(weapons[2] and weapons[2].item and weapons[2].item.name))
	end
end)

install()

mod._realms_preparation_loadout = {
	install = install,
	patch_rows = patch_rows,
	working_weapons = working_weapons,
	state = state,
}

return mod._realms_preparation_loadout
