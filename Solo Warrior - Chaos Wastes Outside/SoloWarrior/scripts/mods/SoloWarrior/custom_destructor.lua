local mod = get_mod("SoloWarrior")

local BREED_NAME = "solo_warrior_destructor"
local DISPLAY_NAME = "loc_breed_display_name_solo_warrior_destructor"
local POWERMAUL_ITEM = "content/items/weapons/minions/melee/chaos_traitor_guard_2h_power_maul"

local Breeds = require("scripts/settings/breed/breeds")
local Difficulty = require("scripts/settings/difficulty/minion_difficulty_settings")
local Dialogue = require("scripts/settings/dialogue/dialogue_breed_settings")
local Lookup = require("scripts/network_lookup/network_lookup")
local VisualLoadouts = require("scripts/settings/minion_visual_loadout/minion_visual_loadout_templates")
local BreedActions = require("scripts/settings/breed/breed_actions")
local BehaviorTrees = require("scripts/extension_systems/behavior/trees/behavior_trees")
local destructor_units = setmetatable({}, { __mode = "k" })
local destructor_visual_states = setmetatable({}, { __mode = "k" })

local function debug_destructor_enabled()
	return mod:get("show_progress_debug") == true
end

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

local function destructor_inventory(crusher_inventory, houndmaster_inventory, captain_inventory)
	local crusher_default = crusher_inventory and crusher_inventory.default and crusher_inventory.default[1]
	local houndmaster_default = houndmaster_inventory and houndmaster_inventory.default and houndmaster_inventory.default[1]
	local captain_default = captain_inventory and captain_inventory.default and captain_inventory.default[1]
	local crusher_weapon = crusher_default and crusher_default.slots and crusher_default.slots.slot_melee_weapon
	local packmaster_helmet = houndmaster_default and houndmaster_default.slots and houndmaster_default.slots.slot_head_attachment
	local captain_maul = captain_default and captain_default.slots and captain_default.slots.slot_powermaul
	if not crusher_weapon or not packmaster_helmet or not packmaster_helmet.items
		or not captain_maul or not captain_maul.items then
		return nil
	end
	local inventory = clone_table(crusher_inventory)
	local maul_variations = captain_inventory and (captain_inventory.default or captain_inventory)
	local houndmaster_variations = houndmaster_inventory and (houndmaster_inventory.default or houndmaster_inventory)
	for zone, variations in pairs(inventory or {}) do
		local houndmaster_zone = houndmaster_inventory and (houndmaster_inventory[zone] or houndmaster_variations)
		local captain_zone = captain_inventory and (captain_inventory[zone] or maul_variations)
		for index, variation in ipairs(variations) do
			local houndmaster = houndmaster_zone and (houndmaster_zone[index] or houndmaster_zone[1])
			local captain = captain_zone and (captain_zone[index] or captain_zone[1])
			local headgear = houndmaster and houndmaster.slots and houndmaster.slots.slot_head_attachment
			local powermaul = captain and captain.slots and captain.slots.slot_powermaul
			if variation.slots then
				if headgear then variation.slots.slot_head_attachment = clone_table(headgear) end
				if variation.slots.slot_melee_weapon and powermaul then
					variation.slots.slot_melee_weapon.items = clone_table(powermaul.items)
				end
			end
		end
	end
	return inventory
end

local function ensure_destructor_maul_flames(unit)
	if not unit or not destructor_units[unit] or destructor_visual_states[unit] then return end
	local director = mod._director
	if not director or type(director._start_maul_flame_particles) ~= "function" then return end
	local state = {}
	local ok, started, reason = pcall(director._start_maul_flame_particles, unit,
		"slot_melee_weapon", state)
	if ok and started then
		destructor_visual_states[unit] = state
		if debug_destructor_enabled() and not mod._destructor_maul_flames_logged then
			mod._destructor_maul_flames_logged = true
			mod:info("Destructor flamer particles linked to power-maul")
		end
	elseif ok and debug_destructor_enabled() and not mod._destructor_maul_flames_pending_logged then
		mod._destructor_maul_flames_pending_logged = true
		mod:info("Destructor flamer particles not attached yet: " .. tostring(reason))
	elseif not ok and not mod._destructor_maul_flames_error then
		mod._destructor_maul_flames_error = true
		mod:error("Destructor power-maul flame particles failed: " .. tostring(started))
	end
end

mod._stop_destructor_maul_flames = function(unit)
	local state = unit and destructor_visual_states[unit]
	if not state then return end
	local director = mod._director
	if director and type(director._stop_rising_visuals) == "function" then
		director._stop_rising_visuals(state)
	elseif state.visual_world then
		for _, particle_id in ipairs(state.weapon_particle_ids or {}) do
			pcall(World.stop_spawning_particles, state.visual_world, particle_id)
		end
	end
	destructor_visual_states[unit] = nil
end

local crusher = Breeds.chaos_ogryn_executor
local houndmaster = VisualLoadouts.chaos_ogryn_houndmaster
local captain = VisualLoadouts.renegade_captain
local inventory = crusher and destructor_inventory(crusher.inventory, houndmaster, captain)
local health = Difficulty.health and Difficulty.health.chaos_ogryn_executor
local hit_mass = Difficulty.hit_mass and Difficulty.hit_mass.chaos_ogryn_executor

local function build_destructor_behavior_tree()
	local source_actions = BreedActions.chaos_ogryn_executor
	local source_tree = BehaviorTrees.chaos_ogryn_executor
	local moving_cleave = source_actions and source_actions.moving_melee_attack_cleave
	local overhead = source_actions and source_actions.melee_attack
	if not source_tree or not moving_cleave or not overhead then return nil end

	local standing_oobb = clone_table(overhead)
	-- The random-utility selector resolves action_data.name back to this exact
	-- behavior-tree node name. Keep the stock key while changing its behavior.
	standing_oobb.name = "moving_melee_attack_cleave"
	standing_oobb.attack_type = moving_cleave.attack_type
	standing_oobb.damage_profile = moving_cleave.damage_profile
	standing_oobb.damage_type = moving_cleave.damage_type
	standing_oobb.considerations = moving_cleave.considerations
	standing_oobb.utility_weight = moving_cleave.utility_weight
	standing_oobb.attack_intensities = clone_table(moving_cleave.attack_intensities)
	for _, key in ipairs({ "width", "range", "height", "dodge_width", "dodge_range", "dodge_height",
		"oobb_node", "oobb_use_unit_rotation", "offset_bwd", "collision_filter", "bot_power_level_modifier",
		"assault_vo_interval_t", "vo_event" }) do
		standing_oobb[key] = clone_table(moving_cleave[key])
	end
	standing_oobb.ground_impact_fx_template = moving_cleave.ground_impact_fx_template
	standing_oobb.moving_attack = nil
	standing_oobb.move_start_timings = nil
	standing_oobb.animation_move_speed_configs = nil
	standing_oobb.move_speed = nil
	standing_oobb.move_speed_variable_lerp_speed = nil
	standing_oobb.move_speed_variable_name = nil

	local tree = clone_table(source_tree)
	local replaced = false
	local function replace_moving_cleave(node, seen)
		if type(node) ~= "table" then return end
		seen = seen or {}
		if seen[node] then return end
		seen[node] = true
		if node.name == "moving_melee_attack_cleave" then
			node.action_data = standing_oobb
			replaced = true
		end
		for _, value in pairs(node) do replace_moving_cleave(value, seen) end
	end
	replace_moving_cleave(tree)
	if not replaced then return nil end
	tree.name = BREED_NAME
	BehaviorTrees[BREED_NAME] = tree
	return tree
end

local destructor_behavior_tree = build_destructor_behavior_tree()

if crusher and inventory and health and hit_mass and not Breeds[BREED_NAME] then
	local breed = table.clone(crusher)
	breed.name = BREED_NAME
	breed.display_name = DISPLAY_NAME
	breed.inventory = inventory
	breed.behavior_tree_name = destructor_behavior_tree and BREED_NAME or crusher.behavior_tree_name
	breed.tags = table.clone(crusher.tags or {})
	Breeds[BREED_NAME] = breed

	Difficulty.health[BREED_NAME] = clone_table(health)
	Difficulty.hit_mass[BREED_NAME] = hit_mass
	if Dialogue.chaos_ogryn_executor then
		Dialogue[BREED_NAME] = table.clone(Dialogue.chaos_ogryn_executor)
	end
	if not register_lookup(Lookup.breed_names, BREED_NAME) then
		mod:warning("Could not register Destructor in the network breed lookup")
	end
	if Dialogue[BREED_NAME] and not register_lookup(Lookup.dialogue_breed_names, BREED_NAME) then
		mod:warning("Could not register Destructor in the network dialogue lookup")
	end
elseif not crusher then
	mod:warning("Could not register Destructor: stock Crusher breed is unavailable")
elseif not inventory then
	mod:warning("Could not register Destructor: Crusher, Packmaster, or Captain visuals are unavailable")
else
	mod:warning("Could not register Destructor: Crusher difficulty settings are unavailable")
end

-- The Captain's power-maul item asks for the "ap_power_maul" node, which is
-- absent on the Crusher's unit. During Destructor loadout creation, map the
-- Captain maul's attach nodes to the Crusher's native melee weapon nodes.
local function reapply_destructor_maul_scale(self, slot_name)
	if not self or not destructor_units[self._unit]
		or slot_name and slot_name ~= "slot_melee_weapon" then
		return
	end
	local slot_data = self._slots and self._slots.slot_melee_weapon
	if not slot_data or not slot_data.unit or not slot_data.item_data
		or slot_data.item_data.name ~= POWERMAUL_ITEM then
		return
	end
	local scale_ok, scale_error = pcall(Unit.set_local_scale, slot_data.unit, 1, Vector3(2, 2, 2))
	if not scale_ok and not mod._destructor_maul_scale_warning then
		mod._destructor_maul_scale_warning = true
		mod:warning("Destructor maul scale failed after relink: " .. tostring(scale_error))
	elseif scale_ok and debug_destructor_enabled() and not mod._destructor_maul_relink_scale_logged then
		mod._destructor_maul_relink_scale_logged = true
		mod:info("Destructor maul scale reapplied after wield/unwield")
	end
end

mod._register_custom_minion_visual_loadout(BREED_NAME, {
	before_init = function(unit, extension_init_data)
		local breed = extension_init_data and extension_init_data.breed
		if breed and breed.name == BREED_NAME then
			destructor_units[unit] = true
			return true
		end
		return false
	end,
	init_failed = function(unit)
		destructor_units[unit] = nil
	end,
	after_init = function(self, unit)
		reapply_destructor_maul_scale(self, "slot_melee_weapon")
		ensure_destructor_maul_flames(unit)
	end,
	after_slot_change = function(self, slot_name)
		reapply_destructor_maul_scale(self, slot_name)
		ensure_destructor_maul_flames(self and self._unit)
	end,
	after_base_item_spawn = function(character_unit, item_data, item_unit)
		if destructor_units[character_unit] and item_unit and item_data
			and item_data.name == POWERMAUL_ITEM then
			pcall(Unit.set_local_scale, item_unit, 1, Vector3(2, 2, 2))
		end
	end,
})

-- Hook the utility after it is fully loaded. Registering this from the
-- customization module creates a require cycle and can leave the hook absent.
local function valid_node(unit, node_name)
	if node_name == nil then return nil end
	if tonumber(node_name) ~= nil then return tostring(node_name) end
	local ok, exists = pcall(Unit.has_node, unit, node_name)
	return ok and exists and node_name or nil
end

local function item_data_for(item_definitions, item_name)
	local data = item_name and item_definitions and item_definitions[item_name]
	if data then return data end
	local ok, cached = pcall(function()
		return require("scripts/backend/master_items").get_cached()
	end)
	return ok and cached and item_name and cached[item_name]
end

local function prepare_destructor_visual_slot(unit, item_slot_data, item_definitions)
	if not destructor_units[unit] or not item_slot_data or not item_slot_data.items then return nil end
	local contains_powermaul = false
	for _, item_name in ipairs(item_slot_data.items) do
		if item_name == POWERMAUL_ITEM then contains_powermaul = true; break end
	end
	if not contains_powermaul then return nil end
	local crusher_default = crusher and crusher.inventory and crusher.inventory.default and crusher.inventory.default[1]
	local crusher_weapon = crusher_default and crusher_default.slots and crusher_default.slots.slot_melee_weapon
	local crusher_weapon_name = crusher_weapon and crusher_weapon.items and crusher_weapon.items[1]
	local crusher_weapon_data = item_data_for(item_definitions, crusher_weapon_name)
	local captain_maul_data = item_data_for(item_definitions, POWERMAUL_ITEM)
	if not captain_maul_data then return nil end
	local crusher_attach_node = crusher_weapon_data and valid_node(unit,
		crusher_weapon_data.unwielded_attach_node or crusher_weapon_data.attach_node)
	local captain_attach_node = valid_node(unit, captain_maul_data.unwielded_attach_node or captain_maul_data.attach_node)
	local attach_node = crusher_attach_node or captain_attach_node
	if not attach_node and Unit.has_node(unit, "j_righthand") then attach_node = "j_righthand" end
	if not attach_node and Unit.has_node(unit, "ap_melee_weapon") then attach_node = "ap_melee_weapon" end
	if not attach_node then attach_node = "1" end
	local safe_definitions = table.clone(item_definitions or {})
	local safe_maul_data = clone_table(captain_maul_data)
	safe_maul_data.attach_node = attach_node
	safe_maul_data.unwielded_attach_node = attach_node
	safe_maul_data.wielded_attach_node = crusher_weapon_data
		and valid_node(unit, crusher_weapon_data.wielded_attach_node) or attach_node
	safe_definitions[POWERMAUL_ITEM] = safe_maul_data
	return safe_definitions
end

mod._register_custom_minion_visual_loadout(BREED_NAME, {
	before_visual_slot_entry = prepare_destructor_visual_slot,
	after_visual_slot_entry = function(unit, slot_entry)
		if not destructor_units[unit] or not slot_entry or not slot_entry.unit then return end
		local scale_ok, scale_error = pcall(Unit.set_local_scale, slot_entry.unit, 1, Vector3(2, 2, 2))
		if not scale_ok and not mod._destructor_maul_scale_warning then
			mod._destructor_maul_scale_warning = true
			mod:warning("Destructor maul scale failed: " .. tostring(scale_error))
		elseif scale_ok and debug_destructor_enabled() and not mod._destructor_maul_scale_logged then
			mod._destructor_maul_scale_logged = true
			mod:info("Destructor maul scale applied after visual loadout assembly")
		end
	end,
})

return BREED_NAME
