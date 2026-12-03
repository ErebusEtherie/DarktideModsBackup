local mod = get_mod("SoloWarrior")

local BREED_NAME = "solo_warrior_dreg_grenadier"
local DISPLAY_NAME = "loc_breed_display_name_solo_warrior_dreg_grenadier"
local PROJECTILE_NAME = "solo_warrior_dreg_grenadier_grenade"
local BEHAVIOR_TREE_NAME = "solo_warrior_dreg_grenadier"

local Breeds = require("scripts/settings/breed/breeds")
local Difficulty = require("scripts/settings/difficulty/minion_difficulty_settings")
local Dialogue = require("scripts/settings/dialogue/dialogue_breed_settings")
local Lookup = require("scripts/network_lookup/network_lookup")
local BreedActions = require("scripts/settings/breed/breed_actions")
local BehaviorTrees = require("scripts/extension_systems/behavior/trees/behavior_trees")
local VisualLoadouts = require("scripts/settings/minion_visual_loadout/minion_visual_loadout_templates")
local ProjectileTemplates = require("scripts/settings/projectile/minion_projectile_templates")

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

local function inventory_with_wizard_helmet()
	local grenadier = VisualLoadouts.cultist_grenadier
	local wizard = VisualLoadouts.renegade_wizard
	if not grenadier or not wizard then return nil end

	local inventory = clone_table(grenadier)
	for zone, variations in pairs(inventory) do
		local wizard_variations = wizard[zone] or wizard.default
		for index, variation in ipairs(variations) do
			local wizard_variation = wizard_variations
				and (wizard_variations[index] or wizard_variations[1])
			local wizard_slots = wizard_variation and wizard_variation.slots
			local wizard_helmet = wizard_slots and wizard_slots.slot_head
			if variation.slots and wizard_helmet then
				-- Keep the Grenadier's own head and replace only its empty head slot
				-- with the stock Renegade Wizard helmet.
				variation.slots.slot_head = clone_table(wizard_helmet)
			end
		end
	end
	local default_slots = inventory.default and inventory.default[1] and inventory.default[1].slots
	return default_slots and default_slots.slot_head
		and default_slots.slot_head.items
		and default_slots.slot_head.items[1] == "content/items/characters/minions/chaos_traitor_guard/attachments_gear/helmet_wizard"
		and inventory or nil
end

local function configure_behavior_tree(projectile_template)
	local source_actions = BreedActions.cultist_grenadier
	local source_tree = BehaviorTrees.cultist_grenadier
	if not source_actions or not source_tree then return false end

	local actions = clone_table(source_actions)
	local replacements = {}
	for action_name, action in pairs(source_actions) do
		if type(action) == "table" and action.throw_config
			and action.throw_config.projectile_template == ProjectileTemplates.cultist_grenadier_grenade then
			local action_copy = clone_table(action)
			action_copy.throw_config.projectile_template = projectile_template
			actions[action_name] = action_copy
			replacements[action] = action_copy
		end
	end
	if not replacements[source_actions.follow] or not replacements[source_actions.throw_grenade]
		or not replacements[source_actions.quick_throw_grenade] then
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
		for key, value in pairs(node) do
			copy[clone_tree(key, seen)] = clone_tree(value, seen)
		end
		return setmetatable(copy, getmetatable(node))
	end

	local tree = clone_tree(source_tree)
	tree.name = BEHAVIOR_TREE_NAME .. "_GENERATED"
	BehaviorTrees[BEHAVIOR_TREE_NAME] = tree
	BreedActions[BREED_NAME] = actions
	return true
end

local source_projectile = ProjectileTemplates.cultist_grenadier_grenade
local twin_mine = ProjectileTemplates.twin_grenade
local projectile_ready = false
if source_projectile and twin_mine then
	local projectile = ProjectileTemplates[PROJECTILE_NAME]
	if not projectile then
		projectile = clone_table(source_projectile)
		projectile.damage.fuse.liquid_area_template = nil
		projectile.damage.fuse.cluster = {
			number = 3,
			item = twin_mine.item_name,
			projectile_template = twin_mine,
			start_speed = { min = 12, max = 14 },
			start_fuse_time = twin_mine.damage.fuse.fuse_time or 1,
			fuse_time_steps = { min = 0, max = 0 },
		}
		ProjectileTemplates[PROJECTILE_NAME] = projectile
	end
	projectile_ready = configure_behavior_tree(projectile)
	if not projectile_ready then mod:warning("Could not configure Dreg Grenadier grenade actions") end
else
	mod:warning("Could not register Dreg Grenadier grenade: stock grenades are unavailable")
end

local parent = Breeds.cultist_grenadier
local inventory = inventory_with_wizard_helmet()
if parent and inventory and projectile_ready and not Breeds[BREED_NAME] then
	local breed = table.clone(parent)
	breed.name = BREED_NAME
	breed.display_name = DISPLAY_NAME
	breed.inventory = inventory
	-- Keep the stock Grenadier unit, rig, animations, and AI.
	breed.behavior_tree_name = BEHAVIOR_TREE_NAME
	breed.tags = table.clone(parent.tags or {})
	Breeds[BREED_NAME] = breed

	if Difficulty.health and Difficulty.health.cultist_grenadier then
		Difficulty.health[BREED_NAME] = clone_table(Difficulty.health.cultist_grenadier)
	end
	if Difficulty.hit_mass then Difficulty.hit_mass[BREED_NAME] = Difficulty.hit_mass.cultist_grenadier end
	if Dialogue.cultist_grenadier then Dialogue[BREED_NAME] = clone_table(Dialogue.cultist_grenadier) end
	if not register_lookup(Lookup.breed_names, BREED_NAME) then
		mod:warning("Could not register Dreg Grenadier in the network breed lookup")
	end
	if Dialogue[BREED_NAME] then register_lookup(Lookup.dialogue_breed_names, BREED_NAME) end
elseif not parent then
	mod:warning("Could not register Dreg Grenadier: stock Cultist Grenadier is unavailable")
elseif not inventory then
	mod:warning("Could not register Dreg Grenadier: Grenadier or Wizard helmet visuals are unavailable")
elseif not projectile_ready then
	mod:warning("Could not register Dreg Grenadier: its grenade behavior is unavailable")
end

local function register_spawner_category()
	local spawner = get_mod("creature_spawner")
	if not spawner then return end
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
