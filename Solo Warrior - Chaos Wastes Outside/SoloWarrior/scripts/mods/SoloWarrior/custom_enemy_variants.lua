local mod = get_mod("SoloWarrior")

local Rampart = "solo_warrior_rampart"
local DisplayNames = { [Rampart] = "loc_breed_display_name_solo_warrior_rampart" }

local Breeds = require("scripts/settings/breed/breeds")
local Difficulty = require("scripts/settings/difficulty/minion_difficulty_settings")
local Dialogue = require("scripts/settings/dialogue/dialogue_breed_settings")
local Lookup = require("scripts/network_lookup/network_lookup")

local function clone_table(source, seen)
	if type(source) ~= "table" then return source end
	seen = seen or {}
	if seen[source] then return seen[source] end
	local copy = {}
	seen[source] = copy
	for key, value in pairs(source) do
		copy[clone_table(key, seen)] = clone_table(value, seen)
	end
	return setmetatable(copy, getmetatable(source))
end

local function register_lookup(lookup, name)
	if type(lookup) ~= "table" then return false end
	local existing = rawget(lookup, name)
	if existing then return rawget(lookup, existing) == name end
	local index = #lookup + 1
	rawset(lookup, index, name)
	rawset(lookup, name, index)
	return true
end

local function copy_difficulty_settings(name, source_name)
	local health = Difficulty.health and Difficulty.health[source_name]
	if type(health) == "table" then Difficulty.health[name] = table.clone(health) end
	if Difficulty.hit_mass then Difficulty.hit_mass[name] = Difficulty.hit_mass[source_name] end
	if Dialogue[source_name] then Dialogue[name] = table.clone(Dialogue[source_name]) end
	if not register_lookup(Lookup.breed_names, name) then
		mod:warning("Could not register " .. name .. " in the network breed lookup")
	end
	if Dialogue[name] and not register_lookup(Lookup.dialogue_breed_names, name) then
		mod:warning("Could not register " .. name .. " in the network dialogue lookup")
	end
end

local function crusher_armor_with_bulwark_weapon(crusher_inventory, bulwark_inventory)
	local inventory = clone_table(crusher_inventory)
	for loadout_name, variations in pairs(inventory or {}) do
		local shield_variations = bulwark_inventory and (bulwark_inventory[loadout_name] or bulwark_inventory.default)
		for index, variation in ipairs(variations) do
			local shield_variation = shield_variations and (shield_variations[index] or shield_variations[1])
			local shield_slots = shield_variation and shield_variation.slots
			if variation.slots and shield_slots then
				for slot_name, slot in pairs(shield_slots) do
					if slot_name == "slot_melee_weapon" or string.find(slot_name, "shield", 1, true) then
						variation.slots[slot_name] = clone_table(slot)
					end
				end
			end
		end
	end
	return inventory
end

local bulwark = Breeds.chaos_ogryn_bulwark
local crusher = Breeds.chaos_ogryn_executor
if bulwark and crusher then
	if not Breeds[Rampart] then
		local breed = table.clone(bulwark)
		breed.name = Rampart
		breed.display_name = DisplayNames[Rampart]
		breed.tags = table.clone(bulwark.tags or {})
		-- Use Crusher armor visuals and stats while keeping the Bulwark shield, animations, and AI.
		breed.inventory = crusher_armor_with_bulwark_weapon(crusher.inventory, bulwark.inventory)
		breed.armor_type = crusher.armor_type
		Breeds[Rampart] = breed
	end
	copy_difficulty_settings(Rampart, "chaos_ogryn_executor")
else
	mod:warning("Could not register Rampart: stock Bulwark or Crusher breed is unavailable")
end

return { rampart = Rampart }
