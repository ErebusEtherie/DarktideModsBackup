local mod = get_mod and get_mod("what_loadout")
local I18n = mod and mod.what_loadout_load_module("utilities/ui/i18n")
	or require("utilities/ui/i18n")
local Dump = mod and mod.what_loadout_load_module("managers/builds/dump")
	or require("managers/builds/dump")
local Curios = { deps = {} }
local function optional_require(path)
	local ok, value = pcall(require, path)
	return ok and value or {}
end
Curios.deps.traits = optional_require("scripts/settings/equipment/weapon_traits/weapon_trait_templates")
Curios.deps.buffs = optional_require("scripts/settings/buff/buff_templates")
Curios.deps.settings = optional_require("scripts/settings/buff/buff_settings")

-- Stacking rule per real game stat id. Mirrors buff_settings.stat_buff_types.
Curios.STACK_MODE = {
	max_health_modifier = "add",
	toughness_bonus = "add",
	extra_max_amount_of_wounds = "value",
	stamina_modifier = "value",
	corruption_taken_multiplier = "multiply",
	corruption_taken_grimoire_multiplier = "multiply",
	mission_reward_xp_modifier = "percent_value",
	mission_reward_credit_modifier = "percent_value",
	mission_reward_gear_instead_of_weapon_modifier = "add",
	block_cost_multiplier = "multiply",
	sprinting_cost_multiplier = "multiply",
	revive_speed_modifier = "add",
	toughness_regen_rate_modifier = "add",
	toughness_regen_delay_multiplier = "multiply",
	ability_cooldown_modifier = "add",
	combat_ability_resource_cost_per_use_modifier = "add",
	stamina_regeneration_modifier = "add",
	damage_taken_by_chaos_hound_multiplier = "multiply",
	damage_taken_by_chaos_hound_mutator_multiplier = "multiply",
	damage_taken_by_chaos_armored_hound_multiplier = "multiply",
	damage_taken_by_renegade_sniper_multiplier = "multiply",
	damage_taken_by_cultist_mutant_multiplier = "multiply",
	damage_taken_by_cultist_mutant_mutator_multiplier = "multiply",
	damage_taken_by_cultist_gunner_multiplier = "multiply",
	damage_taken_by_renegade_gunner_multiplier = "multiply",
	damage_taken_by_chaos_ogryn_gunner_multiplier = "multiply",
	damage_taken_by_cultist_flamer_multiplier = "multiply",
	damage_taken_by_renegade_flamer_multiplier = "multiply",
	damage_taken_by_renegade_flamer_mutator_multiplier = "multiply",
	damage_taken_by_chaos_poxwalker_bomber_multiplier = "multiply",
	damage_taken_by_renegade_grenadier_multiplier = "multiply",
	damage_taken_by_cultist_grenadier_multiplier = "multiply",
}

-- Display labels only for the id shown as a curio's own line (see primary_stat_for_trait).
Curios.LABEL = {
	max_health_modifier = "wl_label_max_health_modifier",
	toughness_bonus = "wl_label_toughness_bonus",
	extra_max_amount_of_wounds = "wl_label_extra_max_amount_of_wounds",
	stamina_modifier = "wl_label_stamina_modifier",
	corruption_taken_multiplier = "wl_label_corruption_taken_multiplier",
	corruption_taken_grimoire_multiplier = "wl_label_corruption_taken_grimoire_multiplier",
	mission_reward_xp_modifier = "wl_label_mission_reward_xp_modifier",
	mission_reward_credit_modifier = "wl_label_mission_reward_credit_modifier",
	mission_reward_gear_instead_of_weapon_modifier = "wl_label_mission_reward_gear_instead_of_weapon_modifier",
	block_cost_multiplier = "wl_label_block_cost_multiplier",
	sprinting_cost_multiplier = "wl_label_sprinting_cost_multiplier",
	revive_speed_modifier = "wl_label_revive_speed_modifier",
	toughness_regen_rate_modifier = "wl_label_toughness_regen_rate_modifier",
	toughness_regen_delay_multiplier = "wl_label_toughness_regen_delay_multiplier",
	ability_cooldown_modifier = "wl_label_ability_cooldown_modifier",
	combat_ability_resource_cost_per_use_modifier = "wl_label_ability_cooldown_modifier",
	stamina_regeneration_modifier = "wl_label_stamina_regeneration_modifier",
	damage_taken_by_chaos_hound_multiplier = "wl_label_damage_taken_by_chaos_hound_multiplier",
	damage_taken_by_renegade_sniper_multiplier = "wl_label_damage_taken_by_renegade_sniper_multiplier",
	damage_taken_by_cultist_mutant_multiplier = "wl_label_damage_taken_by_cultist_mutant_multiplier",
	damage_taken_by_cultist_gunner_multiplier = "wl_label_damage_taken_by_cultist_gunner_multiplier",
	damage_taken_by_cultist_flamer_multiplier = "wl_label_damage_taken_by_cultist_flamer_multiplier",
	damage_taken_by_chaos_poxwalker_bomber_multiplier = "wl_label_damage_taken_by_chaos_poxwalker_bomber_multiplier",
	damage_taken_by_renegade_grenadier_multiplier = "wl_label_damage_taken_by_renegade_grenadier_multiplier",
}

function Curios.label(key)
	return Curios.LABEL[key] and I18n.text(Curios.LABEL[key]) or tostring(key or "")
end

local function is_resistance_stat(key)
	return key == "corruption_taken_multiplier"
		or key == "corruption_taken_grimoire_multiplier"
		or type(key) == "string" and key:match("^damage_taken_by_") ~= nil
end

local INNATE = {
	gadget_innate_health_increase = true,
	gadget_innate_toughness_increase = true,
	gadget_innate_max_wounds_increase = true,
	gadget_stamina_increase = true,
}

local function finite(value)
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Which real stat ids a trait's buffs can touch, independent of any roll/rarity.
local function stat_ids_for_trait(trait_name)
	local definition = Curios.deps.traits[trait_name]
	local stats = {}
	if not definition or not definition.buffs then
		return stats
	end
	for buff_name in pairs(definition.buffs) do
		local template = Curios.deps.buffs[buff_name]
		local source = template and (template.stat_buffs or template.meta_stat_buffs or template.lerped_stat_buffs)
		if type(source) == "table" then
			for stat in pairs(source) do
				stats[stat] = true
			end
		end
	end
	return stats
end

-- A trait with several simultaneous stats (enemy-family resists, regen delay)
-- has exactly one of them named in the game's own format_values tooltip path.
-- That is the id shown as the curio's own line; the rest stay in .effects only.
local primary_cache = {}
local function primary_stat_for_trait(trait_name)
	local cached = primary_cache[trait_name]
	if cached ~= nil then
		return cached or nil
	end

	local stats = stat_ids_for_trait(trait_name)
	local count, only = 0, nil
	for stat in pairs(stats) do
		count = count + 1
		only = stat
	end

	local primary
	if count == 1 then
		primary = only
	elseif count > 1 then
		local definition = Curios.deps.traits[trait_name]
		for _, config in pairs(definition.format_values or {}) do
			local path = config.find_value and config.find_value.path
			local candidate = path and path[#path]
			if candidate and stats[candidate] then
				primary = candidate
				break
			end
		end
	end

	primary_cache[trait_name] = primary or false
	return primary
end

Curios.primary_stat = primary_stat_for_trait

-- Buff._calculate_stat_buffs applies rarity overrides after evaluating lerps.
-- Preserve every real stat id a trait touches (regen has two; enemy families have several).
local function numeric_effects(data, trait_name)
	local definition = Curios.deps.traits[trait_name]
	if not definition or not definition.buffs then return nil end
	local effects = {}
	local rarity = tonumber(data.rarity) or 1 -- Buff._add_overrides_from_item
	if rarity < 1 or rarity % 1 ~= 0 then return nil end
	for buff_name, ranks in pairs(definition.buffs) do
		local template = Curios.deps.buffs[buff_name]
		if not template then return nil end
		local overrides
		for rank = math.min(rarity, #ranks), 1, -1 do
			if ranks[rank] then overrides = ranks[rank]; break end
		end
		if not overrides then return nil end
		local source = template.stat_buffs or template.meta_stat_buffs or template.lerped_stat_buffs
		if template.lerped_stat_buffs then source = overrides.lerped_stat_buffs or source end
		if type(source) ~= "table" then return nil end
		for stat, raw in pairs(source) do
			local value = raw
			if type(raw) == "table" then
				local roll = tonumber(data.value)
				if not finite(roll) or roll < 0 or roll > 1 then return nil end
				if template.class_name == "stepped_range_buff" then
					roll = math.round(roll * 100) * 0.01
					value = raw[math.round(math.lerp(1, #raw, roll))]
				elseif template.lerped_stat_buffs then
					value = (raw.lerp_value_func or math.lerp)(raw.min, raw.max, roll)
				elseif template.meta_buff then
					value = math.round_down_with_precision(math.lerp(raw.min, raw.max, roll), 2)
				else
					return nil
				end
			end
			value = overrides.stat_buffs and overrides.stat_buffs[stat] or value
			if not finite(value) or effects[stat] ~= nil then return nil end
			effects[stat] = value
		end
	end
	return effects
end

-- Confirms every real stat id in effects still stacks the way STACK_MODE assumes;
-- a game-side change to buff_settings.stat_buff_types shows up here as "unknown".
local function validated_effects(effects)
	local settings = Curios.deps.settings
	for stat in pairs(effects) do
		local mode = Curios.STACK_MODE[stat]
		if not mode then return nil end
		local kind = (settings.stat_buff_types or {})[stat] or (settings.meta_stat_buff_types or {})[stat]
		local expected = mode == "multiply" and "multiplicative_multiplier"
			or (mode == "value" or mode == "percent_value") and "value" or "additive_multiplier"
		if kind ~= expected then return nil end
	end
	return effects
end

local function base_for(mode)
	return (mode == "value" or mode == "percent_value") and 0 or 1
end

-- Compatibility only: builds saved before this file was keyed by real stat ids
-- baked a rendered snapshot under these old internal names. New reads never
-- produce them; this only lets stale on-disk data resolve to "?" instead of
-- silently vanishing.
local LEGACY_KEY = {
	health = "max_health_modifier", toughness = "toughness_bonus",
	wounds = "extra_max_amount_of_wounds", stamina = "stamina_modifier",
	corruption = "corruption_taken_multiplier", corruption_grimoires = "corruption_taken_grimoire_multiplier",
	mission_xp = "mission_reward_xp_modifier", mission_dockets = "mission_reward_credit_modifier",
	curio_reward = "mission_reward_gear_instead_of_weapon_modifier",
	block_cost = "block_cost_multiplier", sprint_cost = "sprinting_cost_multiplier",
	revive_speed = "revive_speed_modifier", cooldown = "ability_cooldown_modifier",
	stamina_regen = "stamina_regeneration_modifier",
	resist_hounds = "damage_taken_by_chaos_hound_multiplier",
	resist_snipers = "damage_taken_by_renegade_sniper_multiplier",
	resist_mutants = "damage_taken_by_cultist_mutant_multiplier",
	resist_gunners = "damage_taken_by_cultist_gunner_multiplier",
	resist_flamers = "damage_taken_by_cultist_flamer_multiplier",
	resist_bombers = "damage_taken_by_chaos_poxwalker_bomber_multiplier",
	resist_grenadiers = "damage_taken_by_renegade_grenadier_multiplier",
}

function Curios.combine(bonuses)
	local totals = {}

	if type(bonuses) ~= "table" then
		return totals
	end

	local function add(key, value)
		local mode = key and Curios.STACK_MODE[key]
		if not mode then return end
		if not finite(value) then totals[key] = false; return end
		if totals[key] ~= false then
			local current = totals[key] or base_for(mode)

			if mode == "multiply" then
				totals[key] = current * value
			else
				totals[key] = current + value
			end
		end
	end
	for i = 1, #bonuses do
		local bonus = bonuses[i]
		if bonus then
			local values = bonus.effects and validated_effects(bonus.effects)
			if values then
				for key, value in pairs(values) do add(key, value) end
			elseif bonus.effects then
				-- A changed stacking schema invalidates every affected subtotal.
				for key in pairs(bonus.effects) do add(key, false) end
				add(bonus.key, false)
			elseif bonus.key == "toughness_regen_delay" or bonus.key == "toughness_regen_rate" then
				-- Old compact snapshots stored 1 minus a rounded RATE as delay.
				-- Without original item data neither effect can be reconstructed.
				add("toughness_regen_rate_modifier", false)
				add("toughness_regen_delay_multiplier", false)
			else
				local key = LEGACY_KEY[bonus.key] or bonus.key
				add(key, bonus.value)
			end
		end
	end

	return totals
end

function Curios.as_display(key, combined)
	local mode = Curios.STACK_MODE[key]
	if combined == false and mode then return "?" end

	if type(combined) ~= "number" or not mode then
		return ""
	end

	if mode == "value" then
		return string.format("%+d", math.floor(combined + 0.5))
	end

	local delta
	if key == "combat_ability_resource_cost_per_use_modifier" then
		-- The game stores cooldown reduction as a negative resource-cost modifier.
		delta = (1 - combined) * 100
	else
		delta = (mode == "percent_value" and combined or combined - 1) * 100
	end
	-- Resistance traits store a damage-taken multiplier (e.g. 0.8 = 20% less
	-- damage taken). Present the benefit as positive resistance to match labels
	-- such as "Gunner Resistance" and the build summary.
	if is_resistance_stat(key) then delta = -delta end
	local rounded = delta >= 0 and math.floor(delta + 0.5) or -math.floor(-delta + 0.5)

	return string.format("%+d%%", rounded)
end

function Curios.single_display(key, value)
	local mode = Curios.STACK_MODE[key]

	if type(value) ~= "number" or not mode then
		return ""
	end

	return Curios.as_display(key, mode == "multiply" and value or base_for(mode) + value)
end

-- Modifier ids resolve to buff templates through MasterItems; the id tail is fallback only.
local function trait_name_from_id(id, resolve)
	if type(id) ~= "string" then
		return nil
	end

	if type(resolve) == "function" then
		local resolved = resolve(id)

		if type(resolved) == "string" and resolved ~= "" then
			return resolved
		end
	end

	return string.match(id, "([^/]+)$")
end

-- Saved curios store their intrinsic modifier under blessings.
function Curios.saved_bonus(data, resolve_trait, describe_trait, item)
	if type(data) ~= "table" then
		return nil
	end

	local trait_name = trait_name_from_id(data.id, resolve_trait)
	local key = trait_name and primary_stat_for_trait(trait_name)

	if not key then
		return nil
	end

	local description = type(describe_trait) == "function" and describe_trait(data, trait_name) or nil
	local ok, effects = pcall(numeric_effects, data, trait_name)
	effects = ok and effects or nil
	local values = effects and validated_effects(effects)
	local value = values and values[key]
	local retained_effects = values
	if not retained_effects then
		retained_effects = stat_ids_for_trait(trait_name)
		for stat in pairs(retained_effects) do retained_effects[stat] = false end
	end

	return {
		key = key,
		value = value,
		rarity = tonumber(data.rarity),
		effects = retained_effects,
		description = type(description) == "string" and description ~= "" and description or nil,
		innate = INNATE[trait_name] or false,
	}
end

local function read_entry(item, rating_fn, resolve_trait, describe_trait)
	local entry = { rating = nil, rarity = nil, bonuses = {} }

	if type(item) ~= "table" then
		return entry
	end

	entry.rarity = tonumber(item.rarity)

	entry.rating = type(rating_fn) == "function" and rating_fn(item) or tonumber(item.itemLevel)

-- Append lists separately so a nil perks list cannot hide traits.
	local sources = {}

	if type(item.perks) == "table" then
		sources[#sources + 1] = item.perks
	end

	if type(item.traits) == "table" then
		sources[#sources + 1] = item.traits
	end

	for i = 1, #sources do
		local list = sources[i]

		if list then
			for j = 1, #list do
				local data = list[j]
				local bonus = Curios.saved_bonus(data, resolve_trait, describe_trait, item)

				if bonus then
					entry.bonuses[#entry.bonuses + 1] = bonus

					if bonus.innate then
						entry.stat = bonus.key
					end
				end
			end
		end
	end

	return entry
end

function Curios.read(loadout, rating_fn, resolve_trait, describe_trait)
	local slots = {}

	for i = 1, 3 do
		local item = type(loadout) == "table" and loadout["slot_attachment_" .. i] or nil

		slots[i] = read_entry(item, rating_fn, resolve_trait, describe_trait)
	end

	return slots
end

-- Build snapshots use the export shape (`player.curios[].item`) instead of
-- the live profile's `slot_attachment_*` shape.  Re-read them through the
-- same numeric definitions so old compact cards can be repaired on display.
function Curios.read_saved_player(player, resolve_trait, describe_trait)
	local source_slots = type(player) == "table" and player.curios or nil
	local loadout = {}
	local found_item = false

	for i = 1, 3 do
		local slot = type(source_slots) == "table" and source_slots[i] or nil
		local source = type(slot) == "table" and slot.item or nil

		if type(source) == "table" then
			found_item = true
		end

		loadout["slot_attachment_" .. i] = Dump.live_item(source)
	end

	if not found_item then
		return nil
	end

	return Curios.read(loadout, function(item)
		return tonumber(item.rating or item.itemLevel or item.item_level)
	end, resolve_trait, describe_trait)
end

return Curios
