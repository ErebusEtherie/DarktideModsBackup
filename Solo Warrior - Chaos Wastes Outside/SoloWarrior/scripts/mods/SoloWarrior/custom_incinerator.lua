local mod = get_mod("SoloWarrior")

local BREED_NAME = "solo_warrior_incinerator"
local DISPLAY_NAME = "loc_breed_display_name_solo_warrior_incinerator"
local PACKMASTER_BACKPACK_ITEM = "content/items/characters/minions/chaos_ogryn/attachments_gear/houndmaster_armour_01"
local FLAMER_WEAPON_ITEM = "content/items/weapons/minions/ranged/chaos_traitor_guard_flamer_01"
local REAPER_HEAD_ITEM = "content/items/characters/minions/chaos_ogryn/attachments_base/head_b"
local REAPER_HEAD_ATTACHMENT_ITEM = "content/items/characters/minions/chaos_ogryn/attachments_base/skin_attachment_02_b"
local FLAMER_RANGE_MULTIPLIER = 3
local FLAMER_WIDTH_MULTIPLIER = 2
local INCINERATOR_TRAJECTORY_MAX_TIME = 2.5
local INCINERATOR_TRAJECTORY_MAX_SPEED = 30
local INCINERATOR_TRAJECTORY_MAX_STEPS = 60
local FLAMER_WEAPON_SCALE = 2
local PACKMASTER_BACKPACK_SCALE = 2

local Breeds = require("scripts/settings/breed/breeds")
local Difficulty = require("scripts/settings/difficulty/minion_difficulty_settings")
local Dialogue = require("scripts/settings/dialogue/dialogue_breed_settings")
local Lookup = require("scripts/network_lookup/network_lookup")
local VisualLoadouts = require("scripts/settings/minion_visual_loadout/minion_visual_loadout_templates")
local BreedActions = require("scripts/settings/breed/breed_actions")
local FlamerSettings = require("scripts/settings/specials/renegade_flamer_settings")
local Trajectory = require("scripts/utilities/trajectory")

local incinerator_units = setmetatable({}, { __mode = "k" })

-- The stock beam solver stops its trajectory trace after 1.5 seconds. Extend
-- that trace only for this breed; leave every other flamer/action untouched.
mod:hook_require("scripts/extension_systems/behavior/nodes/actions/bt_shoot_liquid_beam_action", function(BeamAction)
	if BeamAction._solo_warrior_incinerator_range_hooked then return end
	BeamAction._solo_warrior_incinerator_range_hooked = true

	mod:hook(BeamAction, "_try_get_trajectory", function(func, self, scratchpad, action_data, from_position, to_position, ...)
		if not scratchpad or not scratchpad.breed or scratchpad.breed.name ~= BREED_NAME then
			return func(self, scratchpad, action_data, from_position, to_position, ...)
		end
		if to_position == nil then return false end

		local _, distance_to_from = self:_get_from_shoot_pos(scratchpad.unit, scratchpad, action_data)
		local speed = math.clamp(action_data.trajectory_config.initial_speed + (distance_to_from or 1) * 2, 8, INCINERATOR_TRAJECTORY_MAX_SPEED)
		local gravity = action_data.trajectory_config.gravity
		local angle, estimated_position = Trajectory.angle_to_hit_moving_target(
			from_position, to_position, speed, Vector3.zero(), gravity, 1
		)
		if angle == nil then return false end

		local velocity = Trajectory.get_trajectory_velocity(from_position, estimated_position, gravity, speed, angle)
		local _, segments, total_length = Trajectory.ballistic_raycast(
			scratchpad.physics_world, action_data.collision_filter, from_position, velocity, angle, gravity,
			INCINERATOR_TRAJECTORY_MAX_STEPS, INCINERATOR_TRAJECTORY_MAX_TIME
		)
		return segments, total_length
	end)
end)

local BehaviorTrees = require("scripts/extension_systems/behavior/trees/behavior_trees")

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

local function variation(template, zone, index)
	local choices = template and (template[zone] or template.default)
	return choices and (choices[index] or choices[1])
end

local function build_inventory(crusher, reaper, houndmaster, flamer)
	if not crusher or not reaper or not houndmaster or not flamer then return nil end
	local result = clone_table(crusher)
	for zone, choices in pairs(result) do
		for index, loadout in ipairs(choices) do
			local ogryn_reaper = variation(reaper, zone, index)
			local packmaster = variation(houndmaster, zone, index)
			local renegade_flamer = variation(flamer, zone, index)
			local slots = loadout and loadout.slots
			local reaper_slots = ogryn_reaper and ogryn_reaper.slots
			local packmaster_slots = packmaster and packmaster.slots
			local flamer_slots = renegade_flamer and renegade_flamer.slots
			if slots then
				local ranged_weapon = flamer_slots and flamer_slots.slot_ranged_weapon
				local packmaster_backpack = packmaster_slots and packmaster_slots.slot_gear_attachment
				if ranged_weapon then slots.slot_ranged_weapon = clone_table(ranged_weapon) end
				if packmaster_backpack then
					slots.slot_variation_gear = clone_table(packmaster_backpack)
					slots.slot_variation_gear.items = { PACKMASTER_BACKPACK_ITEM }
				end
				if reaper_slots and reaper_slots.slot_head then
					slots.slot_head = clone_table(reaper_slots.slot_head)
					slots.slot_head.items = { REAPER_HEAD_ITEM }
					slots.slot_base_attachment = clone_table(reaper_slots.slot_base_attachment or {})
					slots.slot_base_attachment.items = { REAPER_HEAD_ATTACHMENT_ITEM }
					-- Keep Crusher's torso gear; remove the armored head attachment.
					slots.slot_head_attachment = nil
				end
				-- The Incinerator wields the flamer and must not carry a Crusher club.
				slots.slot_melee_weapon = nil
			end
		end
	end
	local default = result.default and result.default[1] and result.default[1].slots
	return default and default.slot_ranged_weapon and default.slot_variation_gear
		and default.slot_head and default.slot_gear_attachment and result or nil
end

local function build_actions_and_tree()
	local gunner_actions = BreedActions.chaos_ogryn_gunner
	local flamer_actions = BreedActions.renegade_flamer
	local gunner_tree = BehaviorTrees.chaos_ogryn_gunner
	if not gunner_actions or not gunner_actions.shoot or not flamer_actions or not flamer_actions.shoot or not gunner_tree then
		return false
	end

	local actions = clone_table(gunner_actions)
	local shoot = clone_table(flamer_actions.shoot)
	local gunner_shoot = gunner_actions.shoot
	-- Keep Reaper/Ogryn aim and locomotion animations while using the stock
	-- Flamer fire action, VFX, hit logic and liquid-area placement.
	for _, key in ipairs({ "aim_anim_events", "aim_duration", "aim_rotation_anims", "shoot_turn_anims",
		"start_move_anim_data", "start_move_rotation_timings", "start_rotation_durations",
		"cooldown_anim_events", "strafe_anim_events", "strafe_speeds", "considerations",
		"utility_weight", "attack_intensity_type", "attack_intensities", "line_of_sight_id",
		"clear_shot_line_of_sight_id" }) do
		if gunner_shoot[key] ~= nil then shoot[key] = clone_table(gunner_shoot[key]) end
	end
	-- The Gunner's has_clear_shot condition reads this field. The Flamer
	-- shoot action omits it, so inheriting only line_of_sight_id still crashes.
	shoot.clear_shot_line_of_sight_id = shoot.clear_shot_line_of_sight_id or "gun"
	-- The stock Flamer action is a continuous liquid beam, not a hitscan shot.
	-- Preserve its native effect/liquid-area action node in the Gunner tree.
	shoot.aim_stances = {}
	for _, anim_event in ipairs(gunner_shoot.aim_anim_events or {}) do
		shoot.aim_stances[anim_event] = "standing"
	end
	shoot.max_distance_to_target = FlamerSettings.range * FLAMER_RANGE_MULTIPLIER
	shoot.range = FlamerSettings.range * FLAMER_RANGE_MULTIPLIER
	-- BtShootLiquidBeamAction uses these radii for its sphere sweep, so the
	-- Incinerator's damage stream is twice as wide without changing other flamers.
	local base_radius = shoot.radius or FlamerSettings.radius
	shoot.radius = base_radius * FLAMER_WIDTH_MULTIPLIER
	shoot.dodge_radius = (shoot.dodge_radius or base_radius) * FLAMER_WIDTH_MULTIPLIER
	actions.shoot = shoot
	-- The random-utility action resolver uses this name to find the action node
	-- in the cloned Gunner tree. Renaming it to the breed name makes that lookup
	-- return nil when the Incinerator starts its first attack.
	actions.name = gunner_actions.name
	local replacements = { [gunner_actions.shoot] = shoot }
	local function clone_tree(node, seen)
		if type(node) ~= "table" then return node end
		if replacements[node] then return replacements[node] end
		seen = seen or {}
		if seen[node] then return seen[node] end
		local copy = {}
		seen[node] = copy
		for key, value in pairs(node) do copy[clone_tree(key, seen)] = clone_tree(value, seen) end
		return setmetatable(copy, getmetatable(node))
	end
	local tree = clone_tree(gunner_tree)
	tree.name = BREED_NAME
	local function replace_shoot_node(node, seen)
		if type(node) ~= "table" then return false end
		seen = seen or {}
		if seen[node] then return false end
		seen[node] = true
		if node.name == "shoot" and node[1] == "BtShootAction" then
			node[1] = "BtShootLiquidBeamAction"
			node.action_data = shoot
			return true
		end
		local replaced = false
		for _, value in pairs(node) do
			if replace_shoot_node(value, seen) then replaced = true end
		end
		return replaced
	end
	if not replace_shoot_node(tree) then return false end
	BehaviorTrees[BREED_NAME] = tree
	return true
end

local gunner = Breeds.chaos_ogryn_gunner
local crusher = Breeds.chaos_ogryn_executor
local houndmaster = Breeds.chaos_ogryn_houndmaster
local flamer = Breeds.renegade_flamer
local reaper_loadout = VisualLoadouts.chaos_ogryn_gunner
local packmaster_loadout = VisualLoadouts.chaos_ogryn_houndmaster
local flamer_loadout = VisualLoadouts.renegade_flamer
local inventory = build_inventory(crusher and crusher.inventory, reaper_loadout, packmaster_loadout, flamer_loadout)
local health = Difficulty.health and Difficulty.health.chaos_ogryn_executor
local hit_mass = Difficulty.hit_mass and Difficulty.hit_mass.chaos_ogryn_executor
local actions_ready = build_actions_and_tree()

if gunner and crusher and houndmaster and flamer and inventory and type(health) == "table" and type(hit_mass) == "number"
	and actions_ready and not Breeds[BREED_NAME] then
	local breed = table.clone(gunner)
	breed.name = BREED_NAME
	breed.display_name = DISPLAY_NAME
	breed.inventory = inventory
	-- The native liquid-beam action writes state/aim/control-point fields to
	-- the minion game object. Use Flamer's net schema with the Ogryn base unit.
	breed.game_object_type = flamer.game_object_type
	breed.armor_type = crusher.armor_type
	-- Match the Reaper's exposed head while Crusher armor protects the body.
	breed.hitzone_armor_override = { head = gunner.armor_type }
	breed.behavior_tree_name = BREED_NAME
	breed.health_type_override = crusher.health_type_override
	breed.power_level_type = clone_table(gunner.power_level_type or {})
	breed.power_level_type.ranged = "renegade_flamer_default"
	breed.spawn_buffs = clone_table(flamer.spawn_buffs or {})
	breed.tags = clone_table(gunner.tags or {})
	Breeds[BREED_NAME] = breed
	Difficulty.health[BREED_NAME] = clone_table(health)
	Difficulty.hit_mass[BREED_NAME] = hit_mass
	if Dialogue.chaos_ogryn_executor then Dialogue[BREED_NAME] = clone_table(Dialogue.chaos_ogryn_executor) end
	register_lookup(Lookup.breed_names, BREED_NAME)
	if Dialogue[BREED_NAME] then register_lookup(Lookup.dialogue_breed_names, BREED_NAME) end
else
	mod:warning("Could not register Incinerator: required Reaper, Crusher, Packmaster, Flamer, or action data is unavailable")
end

local function mark_incinerator(unit, extension_init_data)
	local breed = extension_init_data and extension_init_data.breed
	if breed and breed.name == BREED_NAME then
		incinerator_units[unit] = true
		return true
	end
	return false
end

local scale_incinerator_item
local reapply_incinerator_scales

mod._register_custom_minion_visual_loadout(BREED_NAME, {
	before_init = mark_incinerator,
	init_failed = function(unit)
		incinerator_units[unit] = nil
	end,
})

local function is_incinerator_item(item_data)
	local name = item_data and item_data.name
	return name == PACKMASTER_BACKPACK_ITEM or name == FLAMER_WEAPON_ITEM
end

local function prepare_incinerator_spawn_pose(character_unit, item_data, attach_settings)
	if not incinerator_units[character_unit] or not attach_settings or not attach_settings.attach_pose then return nil end
	local name = item_data and item_data.name
	if name ~= PACKMASTER_BACKPACK_ITEM then return nil end

	local original_pose = attach_settings.attach_pose
	local ok, scaled_pose = pcall(function()
		local scale_pose = Matrix4x4.identity()
		Matrix4x4.set_scale(scale_pose, Vector3(2, 2, 2))
		local result = Matrix4x4.multiply(scale_pose, original_pose)
		Matrix4x4.set_translation(result, Matrix4x4.translation(original_pose))
		return result
	end)
	if not ok then
		if not mod._incinerator_spawn_pose_warning then
			mod._incinerator_spawn_pose_warning = true
			mod:warning("Incinerator accessory spawn-pose scaling failed: " .. tostring(scaled_pose))
		end
		return nil
	end

	attach_settings.attach_pose = scaled_pose
	if mod:get("show_progress_debug") then
		mod:info("Incinerator applied 2x spawn-pose scale before linking " .. tostring(name))
	end
	return function()
		attach_settings.attach_pose = original_pose
	end
end

scale_incinerator_item = function(unit, item_data, attachments, stage)
	if not unit or not is_incinerator_item(item_data) then return end
	local scale = item_data.name == PACKMASTER_BACKPACK_ITEM and PACKMASTER_BACKPACK_SCALE
		or FLAMER_WEAPON_SCALE
	local scale_vector = Vector3(scale, scale, scale)
	local scaled_units, scaled_objects = 0, 0
	local seen_units = {}
	local function apply_scale(item_unit)
		if not item_unit or seen_units[item_unit] then return end
		seen_units[item_unit] = true
		scaled_units = scaled_units + 1
		local count_ok, object_count = pcall(Unit.num_objects, item_unit)
		if not count_ok or type(object_count) ~= "number" or object_count < 1 then object_count = 1 end
		for object = 1, object_count do
			local ok, err = pcall(Unit.set_local_scale, item_unit, object, scale_vector)
			if ok then
				scaled_objects = scaled_objects + 1
				if mod:get("show_progress_debug") then
					local read_ok, actual_scale = pcall(Unit.local_scale, item_unit, object)
					mod:info("Incinerator scale readback " .. tostring(stage) .. " " .. tostring(item_data.name)
						.. " unit=" .. tostring(item_unit) .. " object=" .. tostring(object)
						.. " requested=" .. tostring(scale_vector)
						.. " actual=" .. (read_ok and tostring(actual_scale) or "unavailable"))
				end
			elseif not mod._incinerator_scale_warning then
				mod._incinerator_scale_warning = true
				mod:warning("Incinerator item scale failed for " .. tostring(item_data.name) .. ": " .. tostring(err))
			end
		end
		-- The backpack may link visual child units to the slot unit; scale those
		-- units too. The ranged weapon's mesh is mostly on its root unit.
		local children_ok, children = pcall(Unit.get_child_units, item_unit)
		if children_ok and type(children) == "table" then
			for _, child_unit in pairs(children) do apply_scale(child_unit) end
		end
	end
	local function scale_attachments(value, seen)
		if type(value) ~= "table" then return end
		seen = seen or {}
		if seen[value] then return end
		seen[value] = true
		for key, attachment in pairs(value) do
			-- Some loadout versions return a flat array; others keep attachment
			-- units as table keys or nest them under the root item unit.
			if type(attachment) == "table" then
				scale_attachments(attachment, seen)
			else
				apply_scale(attachment)
			end
			if type(key) == "userdata" then apply_scale(key) end
		end
	end
	apply_scale(unit)
	scale_attachments(attachments)
	if mod:get("show_progress_debug") then
		mod:info("Incinerator scaled " .. tostring(stage) .. " " .. tostring(item_data.name) .. " to " .. tostring(scale)
			.. "x across " .. tostring(scaled_units) .. " visual unit(s) and "
			.. tostring(scaled_objects) .. " object(s)")
	end
end

local function register_spawner_category()
	local spawner = get_mod("creature_spawner")
	if not spawner then return end
	spawner.unit_categories = spawner.unit_categories or {}
	spawner.unit_categories[BREED_NAME] = { "misc" }
	-- Nonempty all_units means Creature Spawner already built its lists; otherwise
	-- the data hook runs before its startup scan and the category is sufficient.
	local lists_built = type(spawner.all_units) == "table" and #spawner.all_units > 0
	if lists_built then
		for _, list in ipairs({ spawner.misc_units, spawner.all_units }) do
			if type(list) == "table" then
			local found = false
			for _, name in ipairs(list) do if name == BREED_NAME then found = true; break end end
			if not found then table.insert(list, BREED_NAME) end
			end
		end
	end
end

reapply_incinerator_scales = function(self, scale_accessories, stage)
	local unit = self and self._unit
	if not unit or not incinerator_units[unit] then return end
	for _, slot_name in ipairs({ "slot_ranged_weapon", "slot_variation_gear", "slot_head" }) do
		local slot = self._slots and self._slots[slot_name]
		if slot and slot.unit and slot.item_data then
			local is_accessory = slot.item_data.name == PACKMASTER_BACKPACK_ITEM
			if not is_accessory or scale_accessories == true then
				scale_incinerator_item(slot.unit, slot.item_data, slot.attachments, stage)
			end
			if mod:get("show_progress_debug") then
				mod:info("Incinerator " .. slot_name .. " visual: " .. tostring(slot.item_data.name))
			end
		elseif mod:get("show_progress_debug") then
			mod:info("Incinerator " .. slot_name .. " visual is missing")
		end
	end
end

-- Creature Spawner builds its lists during its own startup. Add our custom
-- breed after its data has initialized, and also handle an already loaded UI.
mod:hook_require("creature_spawner/scripts/mods/creature_spawner/creature_spawner_data", register_spawner_category)
register_spawner_category()

local function valid_node(unit, node_name)
	if node_name == nil then return nil end
	if tonumber(node_name) ~= nil then return tostring(node_name) end
	local ok, exists = pcall(Unit.has_node, unit, node_name)
	return ok and exists and node_name or nil
end

local function item_data_for(item_definitions, item_name)
	local data = item_name and item_definitions and item_definitions[item_name]
	if data then return data end
	local ok, cached = pcall(function() return require("scripts/backend/master_items").get_cached() end)
	return ok and cached and item_name and cached[item_name]
end

local function reattach_cross_skeleton_items(unit, item_slot_data, item_definitions)
	if not incinerator_units[unit] or not item_slot_data or not item_slot_data.items then return nil end
	local targets = {
		[PACKMASTER_BACKPACK_ITEM] = { source_breed = Breeds.chaos_ogryn_houndmaster,
			source_slot = "slot_gear_attachment", fallback = "ap_gear" },
		[FLAMER_WEAPON_ITEM] = { source_breed = Breeds.renegade_flamer,
			source_slot = "slot_ranged_weapon", fallback = "j_righthand" },
	}
	local found
	for _, item_name in ipairs(item_slot_data.items) do if targets[item_name] then found = item_name; break end end
	if not found then return nil end
	local item_data = item_data_for(item_definitions, found)
	if not item_data then return nil end
	local safe_definitions = table.clone(item_definitions or {})
	for item_name, item_target in pairs(targets) do
		local original = item_data_for(item_definitions, item_name)
		if original then
			local item_source_breed = item_target.source_breed
			local item_source_default = item_source_breed and item_source_breed.inventory
				and item_source_breed.inventory.default and item_source_breed.inventory.default[1]
			local item_source_slot = item_source_default and item_source_default.slots
				and item_source_default.slots[item_target.source_slot]
			local item_source_name = item_source_slot and item_source_slot.items and item_source_slot.items[1]
			local item_source_data = item_data_for(item_definitions, item_source_name)
			local item_attach_node = item_source_data and valid_node(unit,
				item_source_data.unwielded_attach_node or item_source_data.attach_node)
				or valid_node(unit, item_target.fallback) or "1"
			local safe_data = clone_table(original)
			safe_data.attach_node = item_attach_node
			safe_data.unwielded_attach_node = item_attach_node
			safe_data.wielded_attach_node = item_attach_node
			safe_definitions[item_name] = safe_data
		end
	end
	return safe_definitions
end

mod._register_custom_minion_visual_loadout(BREED_NAME, {
	before_base_item_spawn = prepare_incinerator_spawn_pose,
	after_init = function(self)
		reapply_incinerator_scales(self, false, "init")
	end,
	-- Apply accessories after all minion extensions finish building the loadout.
	after_extensions_ready = function(self)
		reapply_incinerator_scales(self, true, "extensions_ready")
	end,
	after_slot_change = function(self)
		reapply_incinerator_scales(self, false, "slot_change")
	end,
	before_visual_slot_entry = reattach_cross_skeleton_items,
	after_base_item_spawn = function(character_unit, item_data, item_unit)
		if incinerator_units[character_unit] then
			scale_incinerator_item(item_unit, item_data, nil, "linked_spawn")
		end
	end,
	after_visual_slot_entry = function(unit, slot_entry)
		if incinerator_units[unit] and slot_entry and slot_entry.unit and slot_entry.item_data then
			scale_incinerator_item(slot_entry.unit, slot_entry.item_data, slot_entry.attachments, "visual_slot_entry")
		end
	end,
})

return BREED_NAME
