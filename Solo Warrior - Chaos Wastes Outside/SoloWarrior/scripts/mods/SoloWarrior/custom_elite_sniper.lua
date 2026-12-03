local mod = get_mod("SoloWarrior")

local BREED_NAME = "solo_warrior_elite_sniper"
local DISPLAY_NAME = "loc_breed_display_name_solo_warrior_elite_sniper"
local CAPTAIN_SHIELD_ITEM = "content/items/characters/minions/chaos_traitor_guard/attachments_gear/captain_fx_bubble"
local CAPTAIN_SHIELD_SCALE = (3 / 4) * 1.1

local Breeds = require("scripts/settings/breed/breeds")
local Difficulty = require("scripts/settings/difficulty/minion_difficulty_settings")
local Dialogue = require("scripts/settings/dialogue/dialogue_breed_settings")
local Lookup = require("scripts/network_lookup/network_lookup")
local VisualLoadouts = require("scripts/settings/minion_visual_loadout/minion_visual_loadout_templates")
local MinionToughnessTemplates = require("scripts/settings/toughness/minion_toughness_templates")
local ArmorSettings = require("scripts/settings/damage/armor_settings")
local HitZone = require("scripts/utilities/attack/hit_zone")

local function clone_table(source, seen)
	if type(source) ~= "table" then return source end
	seen = seen or {}
	if seen[source] then return seen[source] end
	local copy = {}
	seen[source] = copy
	for key, value in pairs(source) do copy[clone_table(key, seen)] = clone_table(value, seen) end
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

local function get_variation(template, zone, index)
	local variations = template and (template[zone] or template.default)
	return variations and (variations[index] or variations[1])
end

local function sniper_inventory_with_gunner_backpack_and_captain_shield()
	local sniper = VisualLoadouts.renegade_sniper
	local gunner = VisualLoadouts.renegade_gunner
	local captain = VisualLoadouts.renegade_captain
	if not sniper or not gunner or not captain then return nil end

	local inventory = clone_table(sniper)
	for zone, variations in pairs(inventory) do
		for index, variation in ipairs(variations) do
			local slots = variation and variation.slots
			local gunner_variation = get_variation(gunner, zone, index)
			local captain_variation = get_variation(captain, zone, index)
			local gunner_slots = gunner_variation and gunner_variation.slots
			local captain_slots = captain_variation and captain_variation.slots
			if slots then
				local backpack = gunner_slots and gunner_slots.slot_gear_attachment
				local captain_shield = captain_slots and captain_slots.slot_fx_void_shield
				slots.slot_shield = nil
				if backpack then slots.slot_gear_attachment = clone_table(backpack) end
				if captain_shield then slots.slot_fx_void_shield = clone_table(captain_shield) end
			end
		end
	end

	local default_slots = inventory.default and inventory.default[1] and inventory.default[1].slots
	return default_slots and default_slots.slot_gear_attachment
		and default_slots.slot_fx_void_shield and inventory or nil
end

local parent = Breeds.renegade_sniper
local captain_breed = Breeds.renegade_captain
local health = Difficulty.health and Difficulty.health.renegade_sniper
local hit_mass = Difficulty.hit_mass and Difficulty.hit_mass.renegade_sniper
local captain_toughness = MinionToughnessTemplates.renegade_captain
local sniper_toughness = clone_table(captain_toughness)
if sniper_toughness and type(sniper_toughness.max) == "table" then
	for index, amount in ipairs(sniper_toughness.max) do
		sniper_toughness.max[index] = amount / 3
	end
end
local captain_toughness_component = captain_breed and captain_breed.blackboard_component_config
	and captain_breed.blackboard_component_config.toughness
local inventory = sniper_inventory_with_gunner_backpack_and_captain_shield()

if parent and captain_breed and type(health) == "table"
	and type(hit_mass) == "number" and captain_toughness and captain_toughness_component
	and inventory and sniper_toughness and not Breeds[BREED_NAME] then
	local breed = table.clone(parent)
	breed.name = BREED_NAME
	breed.display_name = DISPLAY_NAME
	breed.inventory = inventory
	-- Captain's base unit supplies its native shield actor and light. Keep the
	-- Sniper state machine and behavior tree so its ranged AI stays unchanged.
	breed.base_unit = captain_breed.base_unit or parent.base_unit
	-- ToughnessExtension writes a toughness blackboard component and replicated
	-- game-object fields; the stock Sniper contract has neither.
	breed.game_object_type = captain_breed.game_object_type
	breed.blackboard_component_config = clone_table(parent.blackboard_component_config or {})
	breed.blackboard_component_config.toughness = clone_table(captain_toughness_component)
	breed.armor_type = parent.armor_type
	breed.toughness_armor_type = ArmorSettings.types.void_shield
	breed.toughness_template = sniper_toughness
	local shield_broken_stagger_duration = captain_breed.stagger_durations
		and captain_breed.stagger_durations.shield_broken
	if type(shield_broken_stagger_duration) == "number" then
		breed.stagger_durations = clone_table(parent.stagger_durations or {})
		breed.stagger_durations.shield_broken = shield_broken_stagger_duration
	end
	breed.is_boss = nil
	breed.trigger_boss_health_bar_on_aggro = nil
	breed.tags = table.clone(parent.tags or {})

	local shield_hit_zone = nil
	for _, hit_zone in ipairs(captain_breed.hit_zones or {}) do
		if hit_zone.name == HitZone.hit_zone_names.captain_void_shield then
			shield_hit_zone = clone_table(hit_zone)
			break
		end
	end
	if shield_hit_zone then
		breed.hit_zones = clone_table(parent.hit_zones or {})
		table.insert(breed.hit_zones, 1, shield_hit_zone)
		local shield_name = HitZone.hit_zone_names.captain_void_shield
		local captain_multipliers = captain_breed.hitzone_damage_multiplier or {}
		breed.hitzone_damage_multiplier = clone_table(parent.hitzone_damage_multiplier or {})
		breed.hitzone_damage_multiplier.ranged = breed.hitzone_damage_multiplier.ranged or {}
		breed.hitzone_damage_multiplier.melee = breed.hitzone_damage_multiplier.melee or {}
		breed.hitzone_damage_multiplier.ranged[shield_name] = captain_multipliers.ranged
			and captain_multipliers.ranged[shield_name]
		breed.hitzone_damage_multiplier.melee[shield_name] = captain_multipliers.melee
			and captain_multipliers.melee[shield_name]
		local captain_shield_push = captain_breed.hit_zone_ragdoll_pushes
			and captain_breed.hit_zone_ragdoll_pushes[shield_name]
		if captain_shield_push then
			breed.hit_zone_ragdoll_pushes = clone_table(parent.hit_zone_ragdoll_pushes or {})
			breed.hit_zone_ragdoll_pushes[shield_name] = clone_table(captain_shield_push)
		end
	else
		breed.toughness_armor_type = nil
		breed.toughness_template = nil
		mod:warning("Could not add Elite Sniper's Captain shield hit zone")
	end

	Breeds[BREED_NAME] = breed
	Difficulty.health[BREED_NAME] = clone_table(health)
	Difficulty.hit_mass[BREED_NAME] = hit_mass
	if Dialogue.renegade_sniper then Dialogue[BREED_NAME] = clone_table(Dialogue.renegade_sniper) end
	if not register_lookup(Lookup.breed_names, BREED_NAME) then
		mod:warning("Could not register Elite Sniper in the network breed lookup")
	end
	if Dialogue[BREED_NAME] and not register_lookup(Lookup.dialogue_breed_names, BREED_NAME) then
		mod:warning("Could not register Elite Sniper in the network dialogue lookup")
	end
elseif not parent then
	mod:warning("Could not register Elite Sniper: stock sniper breed is unavailable")
elseif not inventory then
	mod:warning("Could not register Elite Sniper: sniper, Gunner backpack, or Captain shield visuals are unavailable")
else
	mod:warning("Could not register Elite Sniper: Captain shield, toughness component, or Mauler difficulty settings are unavailable")
end

local function is_captain_shield(item_data)
	return item_data and item_data.name == CAPTAIN_SHIELD_ITEM
end

local function apply_captain_shield_scale(shield_unit, item_data)
	if not shield_unit or not is_captain_shield(item_data) then return end
	local ok, err = pcall(Unit.set_local_scale, shield_unit, 1,
		Vector3(CAPTAIN_SHIELD_SCALE, CAPTAIN_SHIELD_SCALE, CAPTAIN_SHIELD_SCALE))
	if not ok and not mod._elite_sniper_captain_shield_scale_warning then
		mod._elite_sniper_captain_shield_scale_warning = true
		mod:warning("Elite Sniper Captain shield scale failed: " .. tostring(err))
	end
end

mod._elite_sniper_units = mod._elite_sniper_units or setmetatable({}, { __mode = "k" })
local function reapply_captain_shield_scale(self, slot_name)
	local unit = self and self._unit
	if not unit or not mod._elite_sniper_units[unit]
		or slot_name and slot_name ~= "slot_fx_void_shield" then return end
	local slot_data = self._slots and self._slots.slot_fx_void_shield
	if slot_data then apply_captain_shield_scale(slot_data.unit, slot_data.item_data) end
end

mod._register_custom_minion_visual_loadout(BREED_NAME, {
	before_init = function(unit, extension_init_data)
		local breed = extension_init_data and extension_init_data.breed
		if breed and breed.name == BREED_NAME then
			mod._elite_sniper_units[unit] = true
			return true
		end
		return false
	end,
	init_failed = function(unit)
		mod._elite_sniper_units[unit] = nil
	end,
	after_init = function(self)
		reapply_captain_shield_scale(self, "slot_fx_void_shield")
	end,
	after_slot_change = reapply_captain_shield_scale,
})

mod._register_custom_minion_visual_loadout(BREED_NAME, {
	after_base_item_spawn = function(character_unit, item_data, item_unit)
		if mod._elite_sniper_units[character_unit] then apply_captain_shield_scale(item_unit, item_data) end
	end,
	after_visual_slot_entry = function(unit, slot_entry)
		if mod._elite_sniper_units[unit] and slot_entry and is_captain_shield(slot_entry.item_data) then
			apply_captain_shield_scale(slot_entry.unit, slot_entry.item_data)
		end
	end,
})

-- The Captain shield can emit a shield_broken stagger, but the stock Sniper
-- behavior tree has no animation entry for that stagger type. Reuse its heavy
-- stagger animations for this breed only, and leave every other breed/action
-- data untouched.
mod:hook_require("scripts/extension_systems/behavior/nodes/actions/bt_stagger_action", function(StaggerAction)
	if StaggerAction._solo_warrior_elite_sniper_shield_stagger_hooked then return end
	StaggerAction._solo_warrior_elite_sniper_shield_stagger_hooked = true

	mod:hook(StaggerAction, "enter", function(func, self, unit, breed, blackboard, scratchpad, action_data, t, ...)
		local stagger_component = blackboard and blackboard.stagger
		if not breed or breed.name ~= BREED_NAME or not stagger_component
			or stagger_component.type ~= "shield_broken" then
			return func(self, unit, breed, blackboard, scratchpad, action_data, t, ...)
		end

		local anims = action_data and action_data.stagger_anims
		local fallback = anims and (anims.heavy or anims.medium or anims.light)
		if not fallback then
			return func(self, unit, breed, blackboard, scratchpad, action_data, t, ...)
		end

		local sniper_action_data = clone_table(action_data)
		sniper_action_data.stagger_anims.shield_broken = fallback
		return func(self, unit, breed, blackboard, scratchpad, sniper_action_data, t, ...)
	end)
end)

-- Keep the Captain schema needed by the shield. It has no Sniper laser fields,
-- so cache those two values locally for the stock laser effect instead of
-- sending incompatible fields through the Captain game-object schema.
mod:hook_require("scripts/extension_systems/behavior/nodes/actions/bt_sniper_shoot_action", function(SniperShootAction)
	if SniperShootAction._solo_warrior_elite_sniper_schema_hooked then return end
	SniperShootAction._solo_warrior_elite_sniper_schema_hooked = true
	mod._elite_sniper_laser_game_objects = mod._elite_sniper_laser_game_objects or {}

	if not mod._elite_sniper_laser_field_hooked then
		mod._elite_sniper_laser_field_hooked = true
		mod:hook(GameSession, "set_game_object_field", function(func, session, game_object_id, field_name, value, ...)
			local cached_fields = mod._elite_sniper_laser_game_objects[game_object_id]
			if cached_fields and (field_name == "laser_aim_position" or field_name == "in_sight_duration") then
				cached_fields[field_name] = value
				return
			end
			return func(session, game_object_id, field_name, value, ...)
		end)
		mod:hook(GameSession, "game_object_field", function(func, session, game_object_id, field_name, ...)
			local cached_fields = mod._elite_sniper_laser_game_objects[game_object_id]
			if cached_fields and (field_name == "laser_aim_position" or field_name == "in_sight_duration") then
				return cached_fields[field_name]
			end
			return func(session, game_object_id, field_name, ...)
		end)
	end

	mod:hook(SniperShootAction, "enter", function(func, self, unit, breed, blackboard, scratchpad, action_data, t, ...)
		if not breed or breed.name ~= BREED_NAME then
			return func(self, unit, breed, blackboard, scratchpad, action_data, t, ...)
		end

		local spawn_component = blackboard and blackboard.spawn
		local game_object_id = spawn_component and spawn_component.game_object_id
		if game_object_id then
			mod._elite_sniper_laser_game_objects[game_object_id] = { in_sight_duration = 0 }
		end
		local result = { pcall(func, self, unit, breed, blackboard, scratchpad, action_data, t, ...) }
		if not result[1] then
			if game_object_id then mod._elite_sniper_laser_game_objects[game_object_id] = nil end
			error(result[2], 0)
		end
		return unpack(result, 2)
	end)

	mod:hook(SniperShootAction, "leave", function(func, self, unit, breed, blackboard, scratchpad, action_data, t, reason, destroy, ...)
		local spawn_component = blackboard and blackboard.spawn
		local game_object_id = spawn_component and spawn_component.game_object_id
		local result = { pcall(func, self, unit, breed, blackboard, scratchpad, action_data, t, reason, destroy, ...) }
		if breed and breed.name == BREED_NAME and game_object_id then
			mod._elite_sniper_laser_game_objects[game_object_id] = nil
		end
		if not result[1] then error(result[2], 0) end
		return unpack(result, 2)
	end)
end)

return BREED_NAME

