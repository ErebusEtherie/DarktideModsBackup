---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_effects then
	return mod.hud_studio_player_effects
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")

local Player = mod.dl.player
local pcall = pcall
local player_extensions = Player.extensions
local player_local_player = Player.local_player

---@class EffectLeaf
---@field id string          the leaf name
---@field section string     the Field-dropdown heading it sits under
---@field short string
---@field long string|nil
---@field keywords string[]  BuffSettings.keywords values; any one makes the leaf true

---@type EffectLeaf[]
local LEAVES = {
	{ id = "unkillable", section = "survival", short = "Health can't drop below 1?", keywords = { "unkillable" } },
	{ id = "invulnerable", section = "survival", short = "Takes no damage at all?", keywords = { "invulnerable" } },
	{
		id = "death_save_ready",
		section = "survival",
		short = "Next lethal hit will be survived?",
		long = "e.g. Until Death off cooldown",
		keywords = { "resist_death" },
	},

	{ id = "immune_to_stun", section = "immunity", short = "Can't be stunned?", keywords = { "stun_immune" } },
	{
		id = "immune_to_slowdown",
		section = "immunity",
		short = "Can't be slowed by hits?",
		keywords = { "slowdown_immune" },
	},
	{
		id = "immune_to_suppression",
		section = "immunity",
		short = "Can't be suppressed by ranged fire?",
		keywords = { "suppression_immune" },
	},
	{
		id = "uninterruptible",
		section = "immunity",
		short = "Hits can't interrupt actions?",
		keywords = { "uninterruptible" },
	},

	{ id = "invisible", section = "stealth", short = "Enemies can't see you?", keywords = { "invisible" } },

	{ id = "burning", section = "affliction", short = "On fire or standing in fire?", keywords = { "burning" } },
	{ id = "in_toxic_gas", section = "affliction", short = "Standing in toxic gas?", keywords = { "in_toxic_gas" } },
	{ id = "puked_on", section = "affliction", short = "Covered in Poxburster bile?", keywords = { "puked_on" } },
	{
		id = "toughness_regen_blocked",
		section = "affliction",
		short = "Toughness won't replenish?",
		long = "Abilities may still restore it",
		keywords = {
			"prevent_toughness_replenish",
			"prevent_toughness_replenish_except_abilities",
			"prevent_toughness_replenish_except_all_combat_abilities",
		},
	},

	{
		id = "guaranteed_crit",
		section = "offence",
		short = "Next attack of some kind guaranteed crit?",
		keywords = {
			"guaranteed_critical_strike",
			"guaranteed_melee_critical_strike",
			"guaranteed_ranged_critical_strike",
		},
	},
	{
		id = "guaranteed_melee_crit",
		section = "offence",
		short = "Next melee attack guaranteed crit?",
		keywords = { "guaranteed_critical_strike", "guaranteed_melee_critical_strike" },
	},
	{
		id = "guaranteed_ranged_crit",
		section = "offence",
		short = "Next ranged attack guaranteed crit?",
		keywords = { "guaranteed_critical_strike", "guaranteed_ranged_critical_strike" },
	},
	{ id = "free_ammo", section = "offence", short = "Shots consume no ammo?", keywords = { "no_ammo_consumption" } },
}

local GROUP = "effects"

local group_fields = {}
local field_meta = { [GROUP] = { label = mod:localize("data_source_effects") } }

for i = 1, #LEAVES do
	local leaf = LEAVES[i]
	group_fields[leaf.id] = DataTypes.boolean({ short = leaf.short, long = leaf.long, local_only = true })
	field_meta[GROUP .. "." .. leaf.id] = { section = leaf.section }
end

---@param effects table<string, boolean>
local function clear(effects)
	for i = 1, #LEAVES do
		effects[LEAVES[i].id] = false
	end
end

---@param effects table<string, boolean>
---@param unit Unit
local function sample(effects, unit)
	local buff_extension = player_extensions(unit, "buff_system")

	local active_keywords = buff_extension and buff_extension.keywords and buff_extension:keywords() or nil

	if not active_keywords then
		clear(effects)
		return
	end

	for i = 1, #LEAVES do
		local leaf = LEAVES[i]
		local keywords = leaf.keywords
		local active = false
		for k = 1, #keywords do
			if active_keywords[keywords[k]] then
				active = true
				break
			end
		end
		effects[leaf.id] = active
	end
end

---@type PlayerField
local Field = {
	fields = { [GROUP] = group_fields },
	sections = {
		{ id = "survival", label = "Survival" },
		{ id = "immunity", label = "Immunity" },
		{ id = "stealth", label = "Stealth" },
		{ id = "affliction", label = "Affliction" },
		{ id = "offence", label = "Offence" },
	},
	field_meta = field_meta,
	write = function(values, player, unit)
		local effects = values[GROUP] or {}
		values[GROUP] = effects

		if not (unit and player and player == player_local_player()) or not pcall(sample, effects, unit) then
			clear(effects)
		end
	end,
}

mod.hud_studio_player_effects = Field
return Field
