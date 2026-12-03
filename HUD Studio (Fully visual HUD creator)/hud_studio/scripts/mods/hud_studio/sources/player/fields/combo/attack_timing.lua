---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_attack_timing_fields then
	return mod.hud_studio_attack_timing_fields
end

local WeaponTemplate = require("scripts/utilities/weapon/weapon_template")

local math_max = math.max
local math_min = math.min
local math_floor = math.floor
local math_clamp = math.clamp
local math_huge = math.huge
local type, pairs, pcall = type, pairs, pcall

local gameplay_now = mod.dl.time.gameplay

local HEAVY_INPUT_NAMES = { "heavy_attack", "special_action_heavy", "heavy_attack_special" }

local DEFAULT_STAGE_INTERVAL_SECONDS = 0.25
local STAGE_EPSILON = 1e-6

---@class WindupTiming

---@field input_name string

---@field release_seconds number

---@field hold_seconds number

---@field deadline_seconds number

---@field first_stage_seconds number
---@field stage_interval_seconds number

---@field is_special_input boolean

---@type table<table, WindupTiming | false>
local timing_by_action = {}

---@param chain_action table
---@return number seconds
local function chain_seconds(chain_action)
	local chain_time = chain_action.chain_time

	if chain_time == nil and chain_action[1] then
		chain_time = chain_action[1].chain_time
	end

	if type(chain_time) == "table" then
		chain_time = chain_time.default
	end

	return chain_time or 0
end

---@param weapon_template table
---@param action_settings table
---@return WindupTiming | false
local function build_windup_timing(weapon_template, action_settings)
	local allowed_chain_actions = action_settings.allowed_chain_actions
	local heavy_input_name, heavy_chain_action

	for index = 1, #HEAVY_INPUT_NAMES do
		local input_name = HEAVY_INPUT_NAMES[index]
		local chain_action = allowed_chain_actions and allowed_chain_actions[input_name]

		if chain_action then
			heavy_input_name, heavy_chain_action = input_name, chain_action
			break
		end
	end

	if not heavy_chain_action then
		return false
	end

	local latest_chain_seconds = 0

	for _, chain_action in pairs(allowed_chain_actions) do
		local chain_time = chain_action.chain_time

		if type(chain_time) == "table" then
			chain_time = chain_time.default
		end

		if chain_time and chain_time > latest_chain_seconds then
			latest_chain_seconds = chain_time
		end
	end

	local hold_seconds, deadline_seconds = 0, math_huge
	local action_input = weapon_template.action_inputs and weapon_template.action_inputs[heavy_input_name]
	local input_sequence = action_input and action_input.input_sequence

	for index = 1, (input_sequence and #input_sequence or 0) do
		local element = input_sequence[index]

		if element.duration then
			hold_seconds = hold_seconds + element.duration
		elseif element.time_window then
			deadline_seconds = hold_seconds + element.time_window
			break
		end
	end

	return {
		input_name = heavy_input_name,
		release_seconds = chain_seconds(heavy_chain_action),
		hold_seconds = hold_seconds,
		deadline_seconds = deadline_seconds,
		first_stage_seconds = latest_chain_seconds > 0 and latest_chain_seconds or math_huge,
		stage_interval_seconds = action_settings.proc_time_interval or DEFAULT_STAGE_INTERVAL_SECONDS,
		is_special_input = heavy_input_name ~= "heavy_attack",
	}
end

local NEXT_ATTACK_INPUT_NAMES = { "start_attack", "special_action", "special_action_hold" }

---@type table<table, number>
local next_attack_seconds_by_action = {}

---@param action_settings table
---@return number seconds
local function build_next_attack_seconds(action_settings)
	local allowed_chain_actions = action_settings.allowed_chain_actions

	for index = 1, #NEXT_ATTACK_INPUT_NAMES do
		local chain_action = allowed_chain_actions and allowed_chain_actions[NEXT_ATTACK_INPUT_NAMES[index]]

		if chain_action then
			return chain_seconds(chain_action)
		end
	end

	return action_settings.total_time or 0
end

---@param elapsed_seconds number
---@param total_seconds number
---@return number total_seconds, number seconds_remaining, number progress_percent
local function countdown(elapsed_seconds, total_seconds)
	return total_seconds,
		math_max(total_seconds - elapsed_seconds, 0),
		total_seconds > 0 and math_clamp(elapsed_seconds / total_seconds, 0, 1) * 100 or 100
end

---@class AttackTimingFields : FieldWriter
local AttackTimingFields = {}

---@param out table
local function assign_heavy(
	out,
	is_charging,
	is_ready,
	is_special,
	ready_seconds,
	ready_seconds_remaining,
	progress_percent_to_ready,
	max_seconds,
	max_seconds_remaining,
	progress_percent_to_max,
	stage,
	stage_max,
	stage_seconds_remaining,
	progress_percent_to_next_stage
)
	out.heavy_is_charging = is_charging
	out.heavy_is_ready = is_ready
	out.heavy_is_special = is_special
	out.heavy_ready_total_time = ready_seconds
	out.heavy_ready_time_remaining_seconds = ready_seconds_remaining
	out.progress_percent_to_heavy_ready = progress_percent_to_ready
	out.heavy_max_total_time = max_seconds
	out.heavy_max_time_remaining_seconds = max_seconds_remaining
	out.progress_percent_to_heavy_max = progress_percent_to_max
	out.heavy_stage = stage
	out.heavy_stage_max = stage_max
	out.heavy_stage_time_remaining_seconds = stage_seconds_remaining
	out.progress_percent_to_next_heavy_stage = progress_percent_to_next_stage
end

---@param out table
local function assign_swing(out, is_swinging, swing_seconds, swing_seconds_remaining, progress_percent_to_finish)
	out.is_swinging = is_swinging
	out.swing_total_time = swing_seconds
	out.swing_time_remaining_seconds = swing_seconds_remaining
	out.progress_percent_to_swing_finish = progress_percent_to_finish
end

---@param timing WindupTiming
---@param action_settings table
---@param special_active_at_start boolean
---@param elapsed_seconds number
---@param charge_start_seconds number
---@param time_scale number
local function read_heavy(
	timing,
	action_settings,
	special_active_at_start,
	elapsed_seconds,
	charge_start_seconds,
	time_scale
)

	elapsed_seconds = elapsed_seconds - charge_start_seconds

	local ready_seconds = math_max(timing.release_seconds / time_scale - charge_start_seconds, 0)
	local ready_total, ready_remaining, ready_percent = countdown(elapsed_seconds, ready_seconds)

	local max_seconds = math_min(
		timing.deadline_seconds - timing.hold_seconds,
		(action_settings.total_time or math_huge) / time_scale - charge_start_seconds
	)
	local has_deadline = max_seconds ~= math_huge
	local max_remaining, max_percent = 0, 0

	if has_deadline then
		max_seconds, max_remaining, max_percent = countdown(elapsed_seconds, math_max(max_seconds, 0))
	else
		max_seconds = 0
	end

	local first_stage_seconds = timing.first_stage_seconds - charge_start_seconds
	local stage_interval_seconds = timing.stage_interval_seconds
	local stage, stage_max, stage_remaining, stage_percent = 0, 0, 0, 0

	if timing.first_stage_seconds ~= math_huge then

		if has_deadline and max_seconds >= first_stage_seconds then
			stage_max = math_floor((max_seconds - first_stage_seconds) / stage_interval_seconds + STAGE_EPSILON) + 1
		end

		if elapsed_seconds >= first_stage_seconds then
			stage = math_floor((elapsed_seconds - first_stage_seconds) / stage_interval_seconds + STAGE_EPSILON) + 1
		end

		if stage_max > 0 and stage >= stage_max then
			stage, stage_percent = stage_max, 100
		else
			local next_stage_seconds = first_stage_seconds + stage * stage_interval_seconds
			local previous_stage_seconds = stage > 0 and next_stage_seconds - stage_interval_seconds or 0

			stage_remaining = next_stage_seconds - elapsed_seconds
			stage_percent = (elapsed_seconds - previous_stage_seconds)
				/ (next_stage_seconds - previous_stage_seconds)
				* 100
		end
	end

	return true,
		elapsed_seconds >= ready_seconds,
		special_active_at_start or timing.is_special_input,
		ready_total,
		ready_remaining,
		ready_percent,
		max_seconds,
		max_remaining,
		max_percent,
		stage,
		stage_max,
		stage_remaining,
		stage_percent
end

local SEQUENCE_IS_RUNNING = 1
local SEQUENCE_ELEMENT_INDEX = 2
local SEQUENCE_ELEMENT_START_T = 3

---@param action_input_extension table
---@param template_name string
---@param timing WindupTiming
---@param start_t number
---@return number | nil
local function sequence_charge_start_seconds(action_input_extension, template_name, timing, start_t)
	local parser = action_input_extension._action_input_parsers.weapon_action
	local sequence_index = parser._ACTION_INPUT_NETWORK_LOOKUP[template_name][timing.input_name]
	local sequences = parser._sequences[parser._ring_buffer_index]

	if not sequences[SEQUENCE_IS_RUNNING][sequence_index] then
		return nil
	end

	local element_start_seconds = sequences[SEQUENCE_ELEMENT_START_T][sequence_index] - start_t

	if sequences[SEQUENCE_ELEMENT_INDEX][sequence_index] == 1 then
		return element_start_seconds + timing.hold_seconds
	end

	return element_start_seconds
end

---@param out table
---@param timing WindupTiming
---@param action_input_extension table | nil
---@param template_name string
---@param start_t number | nil
---@return number seconds
local function charge_start_seconds(out, timing, action_input_extension, template_name, start_t)
	if action_input_extension and start_t then
		local ok, sequence_seconds =
			pcall(sequence_charge_start_seconds, action_input_extension, template_name, timing, start_t)

		if ok and sequence_seconds then
			out.charge_start_action_t, out.charge_start_seconds = start_t, sequence_seconds

			return sequence_seconds
		end

		if out.charge_start_action_t == start_t then
			return out.charge_start_seconds
		end
	end

	return timing.hold_seconds
end

---@param out table
local function write_defaults_local(out)
	assign_heavy(out, false, false, false, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
	assign_swing(out, false, 0, 0, 0)
end

AttackTimingFields.write_defaults = write_defaults_local

---@param out table
---@param unit_data_extension table | nil
---@param action_input_extension table | nil
function AttackTimingFields.write(out, unit_data_extension, action_input_extension)
	local action_component = unit_data_extension and unit_data_extension:read_component("weapon_action")
	local weapon_template = action_component and WeaponTemplate.current_weapon_template(action_component)
	local action_name = weapon_template and action_component.current_action_name
	local action_settings = action_name and weapon_template.actions[action_name]
	local action_kind = action_settings and action_settings.kind

	if action_kind ~= "windup" and action_kind ~= "sweep" then
		return write_defaults_local(out)
	end

	local gameplay_time = gameplay_now()
	local start_t = action_component.start_t
	local elapsed_seconds = gameplay_time and start_t and math_max(gameplay_time - start_t, 0) or 0
	local time_scale = action_component.time_scale

	if not time_scale or time_scale <= 0 then
		time_scale = 1
	end

	if action_kind == "sweep" then
		assign_heavy(out, false, false, false, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)

		local next_attack_seconds = next_attack_seconds_by_action[action_settings]

		if next_attack_seconds == nil then
			next_attack_seconds = build_next_attack_seconds(action_settings)
			next_attack_seconds_by_action[action_settings] = next_attack_seconds
		end

		return assign_swing(out, true, countdown(elapsed_seconds, next_attack_seconds / time_scale))
	end

	local timing = timing_by_action[action_settings]

	if timing == nil then
		timing = build_windup_timing(weapon_template, action_settings)
		timing_by_action[action_settings] = timing
	end

	assign_swing(out, false, 0, 0, 0)

	if not timing then
		return assign_heavy(out, false, false, false, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
	end

	local charge_start =
		charge_start_seconds(out, timing, action_input_extension, action_component.template_name, start_t)

	if elapsed_seconds < charge_start then
		return assign_heavy(out, false, false, false, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
	end

	return assign_heavy(
		out,
		read_heavy(
			timing,
			action_settings,
			action_component.special_active_at_start == true,
			elapsed_seconds,
			charge_start,
			time_scale
		)
	)
end

mod.hud_studio_attack_timing_fields = AttackTimingFields

return AttackTimingFields
