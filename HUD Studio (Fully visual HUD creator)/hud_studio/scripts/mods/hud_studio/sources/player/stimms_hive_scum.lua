---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_stimms_hive_scum then
	return mod.hud_studio_player_stimms_hive_scum
end

local Ability = mod:core(mod.hud_studio_player_ability_read, "sources/player/reads/ability_read")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")

local HIVE_SCUM_ABILITY_ID = "pocketable_ability"

local scratch = {}

---@type PlayerField
local Field = {
	fields = {
		stimms = {
			hive_scum_charges = DataTypes.field("integer", "number of Hive Scum syringe charges currently available"),
			hive_scum_max_charges = DataTypes.field("integer", "maximum number of Hive Scum syringe charges"),
			hive_scum_progress_percent_to_next_charge = DataTypes.field(
				"number",
				"% progress to next Hive Scum syringe charge being ready"
			),
			hive_scum_cooldown_seconds_to_next_charge = DataTypes.field(
				"number",
				"seconds left until next Hive Scum syringe charge is ready"
			),
		},
	},
	field_meta = {
		["stimms.hive_scum_charges"] = { section = "hive_scum" },
		["stimms.hive_scum_max_charges"] = { section = "hive_scum" },
		["stimms.hive_scum_progress_percent_to_next_charge"] = { section = "hive_scum" },
		["stimms.hive_scum_cooldown_seconds_to_next_charge"] = { section = "hive_scum" },
	},
}

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local stimms = values.stimms or {}
	values.stimms = stimms

	local ability = Ability.read(unit, HIVE_SCUM_ABILITY_ID, scratch, player)
	local is_hive_scum = ability.id ~= nil

	stimms.hive_scum_charges = ability.charges
	stimms.hive_scum_max_charges = ability.max_charges
	stimms.hive_scum_progress_percent_to_next_charge = is_hive_scum and ability.progress_percent_to_next_charge or 0
	stimms.hive_scum_cooldown_seconds_to_next_charge = is_hive_scum and ability.cooldown_seconds_to_next_charge or 0
end

mod.hud_studio_player_stimms_hive_scum = Field
return Field
