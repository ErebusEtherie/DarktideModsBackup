---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_combo then
	return mod.hud_studio_player_combo
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Player = mod.dl.player
local AttackTiming = mod:core(mod.hud_studio_attack_timing_fields, "sources/player/fields/combo/attack_timing")

---@type PlayerField
local Field = {
	fields = {
		combo = {
			heavy_is_charging = DataTypes.field("boolean", "whether a heavy attack is being charged up right now"),
			heavy_is_ready = DataTypes.field("boolean", "whether releasing now gives the heavy attack"),
			heavy_is_special = DataTypes.field(
				"boolean",
				"whether the charge-up is a weapon-special one, or started with the special active"
			),
			heavy_ready_total_time = DataTypes.field(
				"number",
				"seconds from the start of the charge-up until the heavy can be released; 0 when not charging, or when it is releasable from the start"
			),
			heavy_ready_time_remaining_seconds = DataTypes.field(
				"number",
				"seconds until the heavy can be released; 0 when not charging"
			),
			progress_percent_to_heavy_ready = DataTypes.field(
				"%",
				"[0..100] % of the way to the heavy being releasable; 0 when not charging"
			),
			heavy_max_total_time = DataTypes.field(
				"number",
				"seconds from the start of the charge-up until it can be held no longer (forced swing, or the heavy is lost); 0 when not charging or when there is no limit"
			),
			heavy_max_time_remaining_seconds = DataTypes.field(
				"number",
				"seconds until the charge-up can be held no longer; 0 when not charging"
			),
			progress_percent_to_heavy_max = DataTypes.field(
				"%",
				"[0..100] % of the way to the charge-up's hold limit; 0 when not charging"
			),
			heavy_stage = DataTypes.field("integer", "how many charge ticks have fired this charge-up"),
			heavy_stage_max = DataTypes.field(
				"integer",
				"how many charge ticks fit before the hold limit; 0 when not charging or when there is no limit"
			),
			heavy_stage_time_remaining_seconds = DataTypes.field(
				"number",
				"seconds until the next charge tick; 0 when not charging or at the last one"
			),
			progress_percent_to_next_heavy_stage = DataTypes.field(
				"%",
				"[0..100] % of the way to the next charge tick; 100 at the last one, 0 when not charging"
			),
			is_swinging = DataTypes.field("boolean", "whether a melee swing (light or heavy) is in progress"),
			swing_total_time = DataTypes.field(
				"number",
				"seconds from the start of the swing until the next attack can start (well before its animation ends); 0 when not swinging"
			),
			swing_time_remaining_seconds = DataTypes.field(
				"number",
				"seconds until the next attack can start; 0 when not swinging"
			),
			progress_percent_to_swing_finish = DataTypes.field(
				"%",
				"[0..100] % of the way to the next attack being available; 0 when not swinging"
			),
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
}

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local combo = values.combo or {}
	values.combo = combo

	local unit_data, action_input

	if unit then
		unit_data, action_input = Player.extensions(unit, "unit_data_system", "action_input_system")
	end

	if not unit_data or not pcall(AttackTiming.write, combo, unit_data, action_input) then
		AttackTiming.write_defaults(combo)
	end
end

mod.hud_studio_player_combo = Field
return Field
