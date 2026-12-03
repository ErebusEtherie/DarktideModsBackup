local mod = get_mod("SoloWarrior")

local BREED_NAME = "solo_warrior_elite_burster"
local DISPLAY_NAME = "loc_breed_display_name_solo_warrior_elite_burster"
local FIRE_GRENADE_COUNT_MIN = 3
local FIRE_GRENADE_COUNT_MAX = 5
local GAS_GRENADE_COUNT_MIN = 1
local GAS_GRENADE_COUNT_MAX = 3
local GRENADE_RANGE_MULTIPLIER = 1 / 1.5

local Breeds = require("scripts/settings/breed/breeds")
local Difficulty = require("scripts/settings/difficulty/minion_difficulty_settings")
local Dialogue = require("scripts/settings/dialogue/dialogue_breed_settings")
local Lookup = require("scripts/network_lookup/network_lookup")
local MinionProjectileTemplates = require("scripts/settings/projectile/minion_projectile_templates")
local ExplosionTemplates = require("scripts/settings/damage/explosion_templates")
local Items = require("scripts/utilities/items")
local MasterItems = require("scripts/backend/master_items")
local VisualLoadouts = require("scripts/settings/minion_visual_loadout/minion_visual_loadout_templates")

local SCAB_BOMBER_BELT = "content/items/characters/minions/chaos_traitor_guard/attachments_gear/special_grenadier"
local DREG_BOMBER_BELT = "content/items/characters/minions/chaos_cultists/attachments_gear/special_grenadier"
local EXECUTOR_HELMET = "content/items/characters/minions/chaos_traitor_guard/attachments_gear/executor_helmet_01_a"
local EMPTY_ITEM = "content/items/characters/minions/generic_items/empty_minion_item"
local ELITE_BURSTER_ACCESSORY_SCALE = 1.3
local elite_burster_units = setmetatable({}, { __mode = "k" })
local elite_burster_accessories = {
	[SCAB_BOMBER_BELT] = true,
	[DREG_BOMBER_BELT] = true,
	[EXECUTOR_HELMET] = true,
}

local function clone_table(source, seen)
	if type(source) ~= "table" then return source end
	seen = seen or {}
	if seen[source] then return seen[source] end
	local copy = {}
	seen[source] = copy
	for key, value in pairs(source) do copy[clone_table(key, seen)] = clone_table(value, seen) end
	return setmetatable(copy, getmetatable(source))
end

local function variation(template, zone, index)
	local choices = template and (template[zone] or template.default)
	return choices and (choices[index] or choices[1])
end

local function build_elite_burster_inventory()
	local poxburster = VisualLoadouts.chaos_poxwalker_bomber
	local scab_grenadier = VisualLoadouts.renegade_grenadier
	local dreg_grenadier = VisualLoadouts.cultist_grenadier
	local executor = VisualLoadouts.renegade_executor
	if not poxburster or not scab_grenadier or not dreg_grenadier or not executor then return nil end

	local inventory = clone_table(poxburster)
	for zone, variations in pairs(inventory) do
		for index, loadout in ipairs(variations) do
			local slots = loadout and loadout.slots
			local scab_slots = variation(scab_grenadier, zone, index)
			local dreg_slots = variation(dreg_grenadier, zone, index)
			local executor_slots = variation(executor, zone, index)
			if not slots or not scab_slots or not dreg_slots or not executor_slots then return nil end

			local scab_gear = scab_slots.slots and scab_slots.slots.slot_variation_gear
			local dreg_gear = dreg_slots.slots and dreg_slots.slots.slot_variation_gear
			local executor_head = executor_slots.slots and executor_slots.slots.slot_head
			if not scab_gear or not dreg_gear or not executor_head then return nil end

			slots.slot_variation_gear = clone_table(scab_gear)
			slots.slot_variation_gear.items = { SCAB_BOMBER_BELT }
			slots.slot_gear_attachment = clone_table(dreg_gear)
			slots.slot_gear_attachment.items = { DREG_BOMBER_BELT }
			slots.slot_head = clone_table(executor_head)
			slots.slot_head.items = { EXECUTOR_HELMET }
			if slots.slot_horn then slots.slot_horn.items = { EMPTY_ITEM } end
		end
	end

	return inventory
end

local function valid_node(unit, node_name)
	if node_name == nil then return nil end
	if tonumber(node_name) ~= nil then return tostring(node_name) end
	local ok, exists = pcall(Unit.has_node, unit, node_name)
	return ok and exists and node_name or nil
end

local function reattach_elite_burster_visuals(unit, item_slot_data, item_definitions)
	if not elite_burster_units[unit] or not item_slot_data or not item_slot_data.items then return nil end
	local targets = {
		[SCAB_BOMBER_BELT] = "j_spine1",
		[DREG_BOMBER_BELT] = "j_spine2",
		[EXECUTOR_HELMET] = "head",
	}
	local found
	for _, item_name in ipairs(item_slot_data.items) do
		if targets[item_name] then found = item_name; break end
	end
	if not found then return nil end

	local item_definitions = item_definitions or MasterItems.get_cached()
	local original = item_definitions and item_definitions[found]
	if not original then return nil end
	local attach_node
	if found == EXECUTOR_HELMET then
		local poxburster = VisualLoadouts.chaos_poxwalker_bomber
		local default = poxburster and poxburster.default and poxburster.default[1]
		local horn = default and default.slots and default.slots.slot_horn
		local horn_item_name = horn and horn.items and horn.items[1]
		local horn_item = horn_item_name and item_definitions[horn_item_name]
		attach_node = horn_item and valid_node(unit, horn_item.unwielded_attach_node or horn_item.attach_node)
			or valid_node(unit, "j_head") or valid_node(unit, "head")
	else
		attach_node = valid_node(unit, targets[found])
	end
	attach_node = attach_node or valid_node(unit, "1")
	if not attach_node then return nil end

	local safe_definitions = table.clone(item_definitions)
	local safe_data = clone_table(original)
	safe_data.attach_node = attach_node
	safe_data.unwielded_attach_node = attach_node
	safe_data.wielded_attach_node = attach_node
	safe_definitions[found] = safe_data
	return safe_definitions
end

local function scale_elite_burster_visual(item_unit, attachments, item_data)
	if not item_unit or not item_data or not elite_burster_accessories[item_data.name] then return end
	local seen_units = {}
	local function scale_unit(unit)
		if not unit or seen_units[unit] then return end
		seen_units[unit] = true
		local count_ok, object_count = pcall(Unit.num_objects, unit)
		if not count_ok or type(object_count) ~= "number" or object_count < 1 then object_count = 1 end
		for object = 1, object_count do
			pcall(Unit.set_local_scale, unit, object, Vector3(
				ELITE_BURSTER_ACCESSORY_SCALE, ELITE_BURSTER_ACCESSORY_SCALE, ELITE_BURSTER_ACCESSORY_SCALE))
		end
		local children_ok, children = pcall(Unit.get_child_units, unit)
		if children_ok and type(children) == "table" then
			for _, child_unit in pairs(children) do scale_unit(child_unit) end
		end
	end
	local function scale_attachments(value, seen_tables)
		if type(value) ~= "table" then return end
		seen_tables = seen_tables or {}
		if seen_tables[value] then return end
		seen_tables[value] = true
		for key, attachment in pairs(value) do
			if type(attachment) == "table" then scale_attachments(attachment, seen_tables)
			else scale_unit(attachment) end
			if type(key) == "userdata" then scale_unit(key) end
		end
	end
	scale_unit(item_unit)
	scale_attachments(attachments)
end

local function reapply_elite_burster_accessory_scales(self)
	local unit = self and self._unit
	if not unit or not elite_burster_units[unit] then return end
	for _, slot_name in ipairs({ "slot_variation_gear", "slot_gear_attachment", "slot_head" }) do
		local slot = self._slots and self._slots[slot_name]
		if slot then scale_elite_burster_visual(slot.unit, slot.attachments, slot.item_data) end
	end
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

local stock_breed = Breeds.chaos_poxwalker_bomber
local elite_burster_inventory = build_elite_burster_inventory()
local fire_projectile = MinionProjectileTemplates.renegade_grenadier_fire_grenade
local gas_projectile = MinionProjectileTemplates.cultist_grenadier_grenade
local stock_explosion = ExplosionTemplates.poxwalker_bomber
local elite_burster_registered = Breeds[BREED_NAME] ~= nil

if stock_breed and elite_burster_inventory and fire_projectile and gas_projectile and stock_explosion and not Breeds[BREED_NAME] then
	local breed = table.clone(stock_breed)
	breed.name = BREED_NAME
	breed.display_name = DISPLAY_NAME
	breed.inventory = elite_burster_inventory
	breed.tags = table.clone(stock_breed.tags or {})
	breed.size_variation_range = table.clone(stock_breed.size_variation_range or { 1, 1 })
	Breeds[BREED_NAME] = breed

	if Difficulty.health and Difficulty.health.chaos_poxwalker_bomber then
		Difficulty.health[BREED_NAME] = table.clone(Difficulty.health.chaos_poxwalker_bomber)
	end
	if Difficulty.hit_mass and Difficulty.hit_mass.chaos_poxwalker_bomber then
		Difficulty.hit_mass[BREED_NAME] = Difficulty.hit_mass.chaos_poxwalker_bomber
	end
	if Dialogue.chaos_poxwalker_bomber then
		Dialogue[BREED_NAME] = table.clone(Dialogue.chaos_poxwalker_bomber)
	end
	register_lookup(Lookup.breed_names, BREED_NAME)
	if Dialogue[BREED_NAME] then register_lookup(Lookup.dialogue_breed_names, BREED_NAME) end
	elite_burster_registered = true
elseif not stock_breed then
	mod:warning("Could not register Elite Burster: stock Poxburster breed is unavailable")
elseif not elite_burster_inventory then
	mod:warning("Could not register Elite Burster visuals: required stock bomber or Executor equipment is unavailable")
elseif not fire_projectile or not gas_projectile or not stock_explosion then
	mod:warning("Could not register Elite Burster: stock grenades or Poxburster explosion are unavailable")
end

if type(mod._register_custom_minion_visual_loadout) == "function" then
	mod._register_custom_minion_visual_loadout(BREED_NAME, {
		before_init = function(unit, extension_init_data)
			local breed = extension_init_data and extension_init_data.breed
			if breed and breed.name == BREED_NAME then
				elite_burster_units[unit] = true
				return true
			end
			return false
		end,
		init_failed = function(unit)
			elite_burster_units[unit] = nil
		end,
		after_init = reapply_elite_burster_accessory_scales,
		after_extensions_ready = reapply_elite_burster_accessory_scales,
		after_slot_change = reapply_elite_burster_accessory_scales,
		before_visual_slot_entry = reattach_elite_burster_visuals,
		after_visual_slot_entry = function(unit, slot_entry)
			if elite_burster_units[unit] and slot_entry then
				scale_elite_burster_visual(slot_entry.unit, slot_entry.attachments, slot_entry.item_data)
			end
		end,
		after_base_item_spawn = function(character_unit, item_data, item_unit)
			if elite_burster_units[character_unit] then
				scale_elite_burster_visual(item_unit, nil, item_data)
			end
		end,
	})
end

local function spawn_grenade_cluster(position, attacking_unit, projectile_template, count_min, count_max)
	local item_name = projectile_template.item_name
	local item = MasterItems.get_cached()[item_name]
	local locomotion_template = projectile_template.locomotion_template
	local trajectory = locomotion_template and locomotion_template.trajectory_parameters
	local throw_parameters = trajectory and trajectory.throw
	local speed = throw_parameters and (throw_parameters.speed_initial or throw_parameters.speed)
	if speed then speed = speed * GRENADE_RANGE_MULTIPLIER end
	local item_base_unit = item and Items.base_unit(item, BREED_NAME)
	local side_system = Managers.state.extension:system("side_system")
	local side = side_system and side_system.side_by_unit[attacking_unit]
	local owner_side = side and side:name()
	local unit_spawner = Managers.state.unit_spawner
	local unit_template_name = projectile_template.unit_template_name or "item_projectile"
	local locomotion_state = throw_parameters and throw_parameters.locomotion_state

	if not item or not item_base_unit or not speed or not locomotion_state or not unit_spawner then
		if not mod._elite_burster_grenade_setup_error_logged then
			mod._elite_burster_grenade_setup_error_logged = true
			mod:error("Elite Burster could not prepare stock bomber grenades")
		end
		return
	end

	local count = math.random(count_min, count_max)
	for _ = 1, count do
		local angle = math.random() * math.pi * 2
		local elevation = math.pi / 12 + math.random() * (math.pi / 3 - math.pi / 12)
		local horizontal = math.cos(elevation)
		local direction = Vector3(math.cos(angle) * horizontal, math.sin(angle) * horizontal, math.sin(elevation))
		local spawn_position = position + direction * 0.65 + Vector3.up() * 0.35
		local angular_velocity = Vector3(
			math.random() * math.pi / 10,
			math.random() * math.pi,
			math.random() * math.pi / 2
		)
		local ok, err = pcall(
			unit_spawner.spawn_network_unit,
			unit_spawner,
			item_base_unit,
			unit_template_name,
			spawn_position,
			nil,
			nil,
			item,
			projectile_template,
			locomotion_state,
			direction,
			speed,
			angular_velocity,
			attacking_unit,
			nil,
			nil,
			nil,
			nil,
			nil,
			nil,
			nil,
			owner_side
		)
		if not ok and not mod._elite_burster_grenade_spawn_error_logged then
			mod._elite_burster_grenade_spawn_error_logged = true
			mod:error("Elite Burster bomber grenade spawn failed: " .. tostring(err))
		end
	end
end

local function scatter_bomber_grenades(position, attacking_unit)
	if not elite_burster_registered or not ALIVE[attacking_unit]
		or not Managers.state or not Managers.state.game_session
		or not Managers.state.game_session:is_server() then
		return
	end

	local unit_data = ScriptUnit.has_extension(attacking_unit, "unit_data_system")
	local breed = unit_data and unit_data:breed()
	if not breed or breed.name ~= BREED_NAME then return end

	local fired_units = mod._elite_burster_spread_units
	if not fired_units then
		fired_units = setmetatable({}, { __mode = "k" })
		mod._elite_burster_spread_units = fired_units
	end
	if fired_units[attacking_unit] then return end
	fired_units[attacking_unit] = true

	spawn_grenade_cluster(position, attacking_unit, fire_projectile,
		FIRE_GRENADE_COUNT_MIN, FIRE_GRENADE_COUNT_MAX)
	spawn_grenade_cluster(position, attacking_unit, gas_projectile,
		GAS_GRENADE_COUNT_MIN, GAS_GRENADE_COUNT_MAX)
end

mod:hook_require("scripts/utilities/attack/explosion", function(Explosion)
	if Explosion._solo_warrior_elite_burster_hooked then return end
	Explosion._solo_warrior_elite_burster_hooked = true
	mod:hook(Explosion, "create_explosion", function(func, world, physics_world, position, rotation,
		attacking_unit, explosion_template, ...)
		local result = func(world, physics_world, position, rotation, attacking_unit, explosion_template, ...)
		if explosion_template and explosion_template.name == "poxwalker_bomber" then
			local ok, err = pcall(scatter_bomber_grenades, position, attacking_unit)
			if not ok and not mod._elite_burster_explosion_error_logged then
				mod._elite_burster_explosion_error_logged = true
				mod:error("Elite Burster explosion grenade scatter failed: " .. tostring(err))
			end
		end
		return result
	end)
end)

local function register_spawner_category()
	local spawner = get_mod("creature_spawner")
	if not spawner or not elite_burster_registered then return end
	spawner.unit_categories = spawner.unit_categories or {}
	spawner.unit_categories[BREED_NAME] = { "misc" }
	local lists_built = type(spawner.all_units) == "table" and #spawner.all_units > 0
	if lists_built then
		for _, list in ipairs({ spawner.misc_units, spawner.all_units }) do
			if type(list) == "table" then
				local found = false
				for _, name in ipairs(list) do
					if name == BREED_NAME then found = true; break end
				end
				if not found then table.insert(list, BREED_NAME) end
			end
		end
	end
end

mod:hook_require("creature_spawner/scripts/mods/creature_spawner/creature_spawner_data", register_spawner_category)
register_spawner_category()

return BREED_NAME
