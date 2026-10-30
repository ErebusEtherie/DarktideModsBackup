---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_effects then
	return mod.hud_studio_effects
end

local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")

local Player = mod.dl.player

---@class EffectLeaf
---@field id string          the leaf name
---@field section string     the Field-dropdown heading it sits under
---@field note string
---@field keywords string[]  BuffSettings.keywords values (each is its own name); any one makes the leaf true

---@type EffectLeaf[]
local LEAVES = {
	{ id = "unkillable", section = "survival", note = "health cannot drop below 1", keywords = { "unkillable" } },
	{ id = "invulnerable", section = "survival", note = "takes no damage at all", keywords = { "invulnerable" } },
	{
		id = "death_save_ready",
		section = "survival",
		note = "the next lethal hit will be survived (e.g. Until Death off cooldown)",
		keywords = { "resist_death" },
	},

	{ id = "immune_to_stun", section = "immunity", note = "cannot be stunned", keywords = { "stun_immune" } },
	{
		id = "immune_to_slowdown",
		section = "immunity",
		note = "cannot be slowed by hits",
		keywords = { "slowdown_immune" },
	},
	{
		id = "immune_to_suppression",
		section = "immunity",
		note = "cannot be suppressed by ranged fire",
		keywords = { "suppression_immune" },
	},
	{
		id = "uninterruptible",
		section = "immunity",
		note = "actions cannot be interrupted by hits",
		keywords = { "uninterruptible" },
	},

	{ id = "invisible", section = "stealth", note = "enemies cannot see you", keywords = { "invisible" } },

	{ id = "burning", section = "affliction", note = "on fire or standing in fire", keywords = { "burning" } },
	{ id = "in_toxic_gas", section = "affliction", note = "standing in toxic gas", keywords = { "in_toxic_gas" } },
	{ id = "puked_on", section = "affliction", note = "covered in Poxburster bile", keywords = { "puked_on" } },
	{
		id = "toughness_regen_blocked",
		section = "affliction",
		note = "toughness will not replenish (abilities may still restore it)",
		keywords = {
			"prevent_toughness_replenish",
			"prevent_toughness_replenish_except_abilities",
			"prevent_toughness_replenish_except_all_combat_abilities",
		},
	},

	{
		id = "guaranteed_crit",
		section = "offence",
		note = "the next attack of some kind is a guaranteed critical strike",
		keywords = {
			"guaranteed_critical_strike",
			"guaranteed_melee_critical_strike",
			"guaranteed_ranged_critical_strike",
		},
	},
	{
		id = "guaranteed_melee_crit",
		section = "offence",
		note = "the next melee attack is a guaranteed critical strike",
		keywords = { "guaranteed_critical_strike", "guaranteed_melee_critical_strike" },
	},
	{
		id = "guaranteed_ranged_crit",
		section = "offence",
		note = "the next ranged attack is a guaranteed critical strike",
		keywords = { "guaranteed_critical_strike", "guaranteed_ranged_critical_strike" },
	},
	{ id = "free_ammo", section = "offence", note = "shots consume no ammo", keywords = { "no_ammo_consumption" } },
}

local fields = {}
local field_meta = {}

local values = {}

for i = 1, #LEAVES do
	local leaf = LEAVES[i]
	fields[leaf.id] = DataTypes.field("boolean", leaf.note)
	field_meta[leaf.id] = { section = leaf.section }
	values[leaf.id] = false
end

local function clear()
	for i = 1, #LEAVES do
		values[LEAVES[i].id] = false
	end
end

local function sample()
	local player = Player.local_player()
	local unit = player and Player.unit(player) or nil
	local buff_extension = unit and Player.extensions(unit, "buff_system") or nil

	local active_keywords = buff_extension and buff_extension.keywords and buff_extension:keywords() or nil

	if not active_keywords then
		clear()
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
		values[leaf.id] = active
	end
end

Registry.register({
	id = "effects",
	kind = "pull",
	category = "player",
	label = mod:localize("data_source_effects"),

	order = 1.5,
	fields = fields,
	sections = {
		{ id = "survival", label = "Survival" },
		{ id = "immunity", label = "Immunity" },
		{ id = "stealth", label = "Stealth" },
		{ id = "affliction", label = "Affliction" },
		{ id = "offence", label = "Offence" },
	},
	field_meta = field_meta,
	example = "return effects.unkillable",
	resolve = function()

		if not pcall(sample) then
			clear()
		end
		return values
	end,
})

mod.hud_studio_effects = values
return values
