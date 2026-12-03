---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_combo then
	return mod.hud_studio_player_combo
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Player = mod.dl.player
local AttackTiming = mod:core(mod.hud_studio_attack_timing_fields, "sources/player/fields/combo/attack_timing")
local player_extensions, write, write_defaults = Player.extensions, AttackTiming.write, AttackTiming.write_defaults
local pcall = pcall

---@type PlayerField
local Field = {
	fields = {
		combo = {
			heavy_is_charging = DataTypes.boolean({ short = "Charged attack is a heavy now?" }),
			heavy_is_ready = DataTypes.boolean({ short = "Releasing now gives a heavy attack?" }),
			heavy_is_special = DataTypes.boolean({
				short = "Charged heavy attack is weapon special?",
			}),
			heavy_ready_total_time = DataTypes.number({
				short = "Duration required for charged attack to be a heavy",
			}),
			heavy_ready_time_remaining_seconds = DataTypes.number({
				short = "Seconds until heavy attack ready",
			}),
			progress_percent_to_heavy_ready = DataTypes.percent({
				short = "% progress to ready heavy attack",
			}),
			heavy_max_total_time = DataTypes.number({
				short = "Total seconds until charged attack hold-limit",
			}),
			heavy_max_time_remaining_seconds = DataTypes.number({
				short = "Seconds until charged attack at hold-limit",
			}),
			progress_percent_to_heavy_max = DataTypes.percent({
				short = "% progress to charged attack hold-limit",
			}),
			heavy_stage = DataTypes.integer({ short = "Current heavy attack stage" }),
			heavy_stage_max = DataTypes.integer({
				short = "How many heavy attack stages does the weapon have?",
			}),
			heavy_stage_time_remaining_seconds = DataTypes.number({
				short = "Seconds until next heavy attack stage",
				long = "0 when not charged; 0 when at the last one",
			}),
			progress_percent_to_next_heavy_stage = DataTypes.percent({
				short = "% progress to next heavy attack stage",
				long = "100 at the last one; 0 when not charging",
			}),
			is_swinging = DataTypes.boolean({ short = "Is any swing in progress?" }),
			swing_total_time = DataTypes.number({
				short = "Total seconds until next swing can start",
				long = "Well before its animation ends; 0 when not swinging",
			}),
			swing_time_remaining_seconds = DataTypes.number({
				short = "Seconds remaining until next swing can start",
				long = "0 when not swinging",
			}),
			progress_percent_to_swing_finish = DataTypes.percent({
				short = "% progress until next swing can start",
				long = "0 when not swinging",
			}),
		},
	},
	sections = {
		{ id = "heavy_charge", label = "Heavy Charge" },
		{ id = "heavy_stages", label = "Heavy Charge Stages" },
		{ id = "swing", label = "Swing" },
	},
	field_meta = {
		["combo.heavy_is_charging"] = { section = "heavy_charge" },
		["combo.heavy_is_ready"] = { section = "heavy_charge" },
		["combo.heavy_is_special"] = { section = "heavy_charge" },
		["combo.heavy_ready_total_time"] = { section = "heavy_charge" },
		["combo.heavy_ready_time_remaining_seconds"] = { section = "heavy_charge" },
		["combo.progress_percent_to_heavy_ready"] = { section = "heavy_charge" },
		["combo.heavy_max_total_time"] = { section = "heavy_charge" },
		["combo.heavy_max_time_remaining_seconds"] = { section = "heavy_charge" },
		["combo.progress_percent_to_heavy_max"] = { section = "heavy_charge" },
		["combo.heavy_stage"] = { section = "heavy_stages" },
		["combo.heavy_stage_max"] = { section = "heavy_stages" },
		["combo.heavy_stage_time_remaining_seconds"] = { section = "heavy_stages" },
		["combo.progress_percent_to_next_heavy_stage"] = { section = "heavy_stages" },
		["combo.is_swinging"] = { section = "swing" },
		["combo.swing_total_time"] = { section = "swing" },
		["combo.swing_time_remaining_seconds"] = { section = "swing" },
		["combo.progress_percent_to_swing_finish"] = { section = "swing" },
	},
	write = function(values, player, unit, time_now)
		local combo = values.combo or {}
		values.combo = combo

		local unit_data, action_input

		if unit then
			unit_data, action_input = player_extensions(unit, "unit_data_system", "action_input_system")
		end

		if not unit_data or not pcall(write, combo, unit_data, action_input) then
			write_defaults(combo)
		end
	end,
}

mod.hud_studio_player_combo = Field
return Field
