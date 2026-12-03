---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_stimms_hive_scum then
	return mod.hud_studio_player_stimms_hive_scum
end

local AbilityFields = mod:core(mod.hud_studio_ability_fields, "sources/player/fields/ability/ability")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")

local write = AbilityFields.write

local HIVE_SCUM_ABILITY_ID = "pocketable_ability"

local scratch = {}

---@type PlayerField
local Field = {
	fields = {
		stimms = {
			hive_scum_charges = DataTypes.integer({ short = "Hive Scum stimm charges" }),
			hive_scum_max_charges = DataTypes.integer({ short = "Max number of Hive Scum stimm charges" }),
			hive_scum_progress_percent_to_next_charge = DataTypes.number({
				short = "% progress to next Hive Scum stimm charge",
			}),
			hive_scum_cooldown_seconds_to_next_charge = DataTypes.number({
				short = "Seconds until next Hive Scum stimm charge",
			}),
		},
	},
	field_meta = {
		["stimms.hive_scum_charges"] = { section = "hive_scum" },
		["stimms.hive_scum_max_charges"] = { section = "hive_scum" },
		["stimms.hive_scum_progress_percent_to_next_charge"] = { section = "hive_scum" },
		["stimms.hive_scum_cooldown_seconds_to_next_charge"] = { section = "hive_scum" },
	},
	write = function(values, player, unit, time_now)
		local stimms = values.stimms or {}
		values.stimms = stimms

		local ability = write(scratch, unit, HIVE_SCUM_ABILITY_ID, player)
		local is_hive_scum = ability.id ~= nil

		stimms.hive_scum_charges = ability.charges
		stimms.hive_scum_max_charges = ability.max_charges
		stimms.hive_scum_progress_percent_to_next_charge = is_hive_scum and ability.progress_percent_to_next_charge or 0
		stimms.hive_scum_cooldown_seconds_to_next_charge = is_hive_scum and ability.cooldown_seconds_to_next_charge or 0
	end,
}

mod.hud_studio_player_stimms_hive_scum = Field
return Field
