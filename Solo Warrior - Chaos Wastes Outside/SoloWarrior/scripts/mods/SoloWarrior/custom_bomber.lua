local mod = get_mod("SoloWarrior")

local BREED_NAME = "solo_warrior_scab_grenadier"
local DISPLAY_NAME = "loc_breed_display_name_solo_warrior_scab_grenadier"
local PROJECTILE_NAME = "solo_warrior_scab_grenadier_burster_grenade"
local BEHAVIOR_TREE_NAME = "solo_warrior_scab_grenadier"

local Breeds = require("scripts/settings/breed/breeds")
local Difficulty = require("scripts/settings/difficulty/minion_difficulty_settings")
local Dialogue = require("scripts/settings/dialogue/dialogue_breed_settings")
local Lookup = require("scripts/network_lookup/network_lookup")
local BreedActions = require("scripts/settings/breed/breed_actions")
local BehaviorTrees = require("scripts/extension_systems/behavior/trees/behavior_trees")
local VisualLoadouts = require("scripts/settings/minion_visual_loadout/minion_visual_loadout_templates")
local ProjectileTemplates = require("scripts/settings/projectile/minion_projectile_templates")
local ExplosionTemplates = require("scripts/settings/damage/explosion_templates")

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

local function grenadier_visuals_with_plasma_gunner_helmet()
	local plasma = VisualLoadouts.renegade_plasma_gunner
	local grenadier = VisualLoadouts.renegade_grenadier
	if not plasma or not grenadier then return nil end
	local result = clone_table(grenadier)
	local fallback = plasma.default and plasma.default[1]
	for zone, variations in pairs(result) do
		local plasma_variations = plasma[zone] or plasma.default
		for index, variation in ipairs(variations) do
			local plasma_variation = plasma_variations
				and (plasma_variations[index] or plasma_variations[1]) or fallback
			local plasma_head = plasma_variation and plasma_variation.slots and plasma_variation.slots.slot_head
			if variation.slots and plasma_head then
				variation.slots.slot_head = clone_table(plasma_head)
			end
		end
	end
	return result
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

local function register_behavior_tree(projectile_template)
	local source_actions = BreedActions.renegade_grenadier
	local source_tree = BehaviorTrees.renegade_grenadier
	if not source_actions or not source_tree then return false end

	local actions = table.clone(source_actions)
	local action_names = { "follow", "throw_grenade", "quick_throw_grenade" }
	local replacements = {}
	for _, action_name in ipairs(action_names) do
		local action = source_actions[action_name]
		local throw_config = action and action.throw_config
		if action and throw_config then
			local copy = table.clone(action)
			copy.throw_config = table.clone(throw_config)
			copy.throw_config.projectile_template = projectile_template
			actions[action_name] = copy
			replacements[action] = copy
		end
	end
	if not replacements[source_actions.throw_grenade] or not replacements[source_actions.quick_throw_grenade]
		or not replacements[source_actions.follow] then
		return false
	end
	actions.name = BREED_NAME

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

	local tree = clone_tree(source_tree)
	tree.name = BEHAVIOR_TREE_NAME .. "_GENERATED"
	BehaviorTrees[BEHAVIOR_TREE_NAME] = tree
	return true
end

local source_projectile = ProjectileTemplates.renegade_grenadier_fire_grenade
local poxwalker_explosion = ExplosionTemplates.poxwalker_bomber
local projectile_ready = false
if source_projectile and poxwalker_explosion then
	local projectile = ProjectileTemplates[PROJECTILE_NAME]
	if not projectile then
		projectile = table.clone(source_projectile)
		projectile.damage = table.clone(source_projectile.damage)
		projectile.damage.fuse = table.clone(source_projectile.damage.fuse)
		projectile.damage.fuse.explosion_template = poxwalker_explosion
		projectile.damage.fuse.liquid_area_template = nil
		ProjectileTemplates[PROJECTILE_NAME] = projectile
	end
	projectile_ready = register_behavior_tree(projectile)
	if not projectile_ready then
		mod:warning("Could not configure Scab Grenadier grenade actions")
	end
else
	mod:warning("Could not register Scab Grenadier projectile: stock grenade or poxwalker explosion is unavailable")
end

local parent = Breeds.renegade_grenadier
local plasma_gunner = Breeds.renegade_plasma_gunner
local plasma_health = Difficulty.health and Difficulty.health.renegade_plasma_gunner
local plasma_hit_mass = Difficulty.hit_mass and Difficulty.hit_mass.renegade_plasma_gunner
local plasma_helmet_inventory = grenadier_visuals_with_plasma_gunner_helmet()
if parent and plasma_gunner and plasma_gunner.armor_type and type(plasma_health) == "table"
	and type(plasma_hit_mass) == "number" and plasma_helmet_inventory and projectile_ready and not Breeds[BREED_NAME] then
	local breed = table.clone(parent)
	breed.name = BREED_NAME
	breed.display_name = DISPLAY_NAME
	-- Preserve Grenadier visuals except for the specifically requested Plasma Gunner helmet.
	breed.armor_type = plasma_gunner.armor_type
	breed.inventory = plasma_helmet_inventory
	breed.behavior_tree_name = BEHAVIOR_TREE_NAME
	breed.tags = table.clone(parent.tags or {})
	Breeds[BREED_NAME] = breed

	Difficulty.health[BREED_NAME] = table.clone(plasma_health)
	Difficulty.hit_mass[BREED_NAME] = plasma_hit_mass
	if Dialogue.renegade_grenadier then Dialogue[BREED_NAME] = table.clone(Dialogue.renegade_grenadier) end
	if not register_lookup(Lookup.breed_names, BREED_NAME) then
		mod:warning("Could not register Scab Grenadier in the network breed lookup")
	end
	if Dialogue[BREED_NAME] and not register_lookup(Lookup.dialogue_breed_names, BREED_NAME) then
		mod:warning("Could not register Scab Grenadier in the network dialogue lookup")
	end
elseif not parent then
	mod:warning("Could not register Scab Grenadier: stock renegade grenadier breed is unavailable")
elseif not plasma_gunner then
	mod:warning("Could not register Scab Grenadier: stock Plasma Gunner breed is unavailable")
elseif not plasma_gunner.armor_type or type(plasma_health) ~= "table" or type(plasma_hit_mass) ~= "number" then
	mod:warning("Could not register Scab Grenadier: Plasma Gunner durability settings are unavailable")
	elseif not plasma_helmet_inventory then
	mod:warning("Could not register Scab Grenadier: stock Grenadier or Plasma Gunner visuals are unavailable")
elseif not projectile_ready then
	mod:warning("Could not register Scab Grenadier: its custom behavior tree is unavailable")
end

return BREED_NAME
