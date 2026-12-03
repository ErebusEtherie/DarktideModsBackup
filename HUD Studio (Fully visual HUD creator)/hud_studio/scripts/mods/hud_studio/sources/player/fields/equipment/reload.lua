---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_reload_fields then
	return mod.hud_studio_reload_fields
end

local WeaponTemplate = require("scripts/utilities/weapon/weapon_template")
local ReloadStates = require("scripts/extension_systems/weapon/utilities/reload_states")
local Ammo = require("scripts/utilities/ammo")
local RELOAD_KINDS = ReloadStates.reload_kinds

local math_max = math.max
local math_min = math.min
local math_clamp = math.clamp
local pairs, pcall, string_find = pairs, pcall, string.find
local current_weapon_template = WeaponTemplate.current_weapon_template
local uses_reload_states, read_reload_state = ReloadStates.uses_reload_states, ReloadStates.reload_state
local current_ammo_in_clips, max_ammo_in_clips = Ammo.current_ammo_in_clips, Ammo.max_ammo_in_clips
local current_ammo_in_reserve = Ammo.current_ammo_in_reserve

local gameplay_now = mod.dl.time.gameplay

local RELOAD_ACTION_RANK = {
	action_start_reload = 1,
	action_reload = 2,
}
local reload_action_by_template = {}

---@param weapon_template table
---@return table | nil
local function reload_action_settings(weapon_template)
	local cached = reload_action_by_template[weapon_template]

	if cached == nil then
		cached = false

		local best_rank, best_name

		for action_name, action_settings in pairs(weapon_template.actions or {}) do
			if RELOAD_KINDS[action_settings.kind] then
				local rank = RELOAD_ACTION_RANK[action_name] or (string_find(action_name, "loop", 1, true) and 4 or 3)

				if not best_rank or rank < best_rank or (rank == best_rank and action_name < best_name) then
					best_rank, best_name, cached = rank, action_name, action_settings
				end
			end
		end

		reload_action_by_template[weapon_template] = cached
	end

	return cached or nil
end

---@param action_settings table
---@param weapon_extension table | nil
---@param buff_extension table | nil
---@return number
local function action_time_scale(action_settings, weapon_extension, buff_extension)
	local time_scale = 1
	local handling_name = action_settings.weapon_handling_template

	if handling_name and weapon_extension and weapon_extension._weapon_tweak_template then

		local ok, handling_template =
			pcall(weapon_extension._weapon_tweak_template, weapon_extension, "weapon_handling", handling_name)

		if ok and handling_template and handling_template.time_scale then
			time_scale = handling_template.time_scale
		end
	end

	local stat_buff_names = action_settings.time_scale_stat_buffs
	local stat_buffs = stat_buff_names and buff_extension and buff_extension.stat_buffs and buff_extension:stat_buffs()

	if stat_buffs then
		local applied_count, total_modifier = 0, 0

		for index = 1, #stat_buff_names do
			local stat_buff_value = stat_buffs[stat_buff_names[index]]

			if stat_buff_value then
				total_modifier = total_modifier + stat_buff_value
				applied_count = applied_count + 1
			end
		end

		if applied_count > 0 then
			time_scale = time_scale * (total_modifier - (applied_count - 1))
		end
	end

	return time_scale > 0 and time_scale or 1
end

---@param weapon_template table
---@param action_settings table
---@param slot_component table | nil
---@return number seconds
local function reload_leg_seconds(weapon_template, action_settings, slot_component)
	local reload_template = weapon_template.reload_template

	if reload_template and slot_component and uses_reload_states(slot_component) then
		local reload_state = read_reload_state(reload_template, slot_component)

		if reload_state and reload_state.time then
			return reload_state.time
		end
	end

	return action_settings.total_time or 0
end

---@param weapon_template table
---@param action_settings table
---@param slot_component table | nil
---@param leg_seconds number
---@return number seconds
local function reload_refill_seconds(weapon_template, action_settings, slot_component, leg_seconds)
	local reload_template = weapon_template.reload_template

	if reload_template and slot_component and uses_reload_states(slot_component) then
		local reload_state = read_reload_state(reload_template, slot_component)
		local functionality = reload_state and reload_state.functionality

		return functionality and functionality.refill_ammunition or 0
	end

	local reload_settings = action_settings.reload_settings

	return reload_settings and reload_settings.refill_at_time or leg_seconds
end

local SHELL_GAP_HOLD_SECONDS = 0.25

---@class ShellReloadState
---@field leg_start_t number | nil      start_t of the leg last seen
---@field leg_magazine number           magazine as that leg was first seen
---@field seen_at number | nil          gameplay time a leg was last seen running; nil once let go

---@type table<table, ShellReloadState>
local shell_reload_by_out = setmetatable({}, { __mode = "k" })

---@param slot_component table
---@param leg_magazine number | nil
---@param shells_per_leg number
---@param progress_percent_to_refill number
---@return number
local function shell_fill_percent(slot_component, leg_magazine, shells_per_leg, progress_percent_to_refill)
	local magazine = current_ammo_in_clips(slot_component)
	local full = math_min(max_ammo_in_clips(slot_component), magazine + current_ammo_in_reserve(slot_component))

	if full <= 0 then
		return 100
	end

	local loading = leg_magazine and magazine <= leg_magazine and progress_percent_to_refill / 100 * shells_per_leg or 0

	return math_clamp((magazine + loading) / full, 0, 1) * 100
end

---@param out table
---@param slot_component table
---@param start_t number | nil
---@param gameplay_time number | nil
---@return ShellReloadState
local function track_shell_leg(out, slot_component, start_t, gameplay_time)
	local state = shell_reload_by_out[out]

	if not state then
		state = { leg_magazine = 0 }
		shell_reload_by_out[out] = state
	end

	if state.leg_start_t ~= start_t then
		state.leg_start_t = start_t
		state.leg_magazine = current_ammo_in_clips(slot_component)
	end

	state.seen_at = gameplay_time

	return state
end

---@param out table
---@param slot_component table | nil
---@param action_name string | nil
---@return number | nil   the held percent, or nil when nothing is held
local function held_shell_percent(out, slot_component, action_name)
	local state = shell_reload_by_out[out]
	local seen_at = state and state.seen_at

	if not seen_at then
		return nil
	end

	local gameplay_time = gameplay_now()

	if slot_component and action_name == "none" and gameplay_time and gameplay_time - seen_at <= SHELL_GAP_HOLD_SECONDS then
		return shell_fill_percent(slot_component, nil, 0, 0)
	end

	state.seen_at = nil

	return nil
end

---@class ReloadFields : FieldWriter
local ReloadFields = {}

---@param out table
local function assign(
	out,
	is_reloading,
	refill_seconds,
	refill_seconds_remaining,
	progress_percent_to_refill,
	animation_seconds,
	animation_seconds_remaining,
	progress_percent_to_animation_end,
	progress_percent_to_full
)
	out.is_reloading = is_reloading
	out.reload_total_time = refill_seconds
	out.reload_time_remaining_seconds = refill_seconds_remaining
	out.progress_percent_to_reload_finish = progress_percent_to_refill
	out.reload_animation_total_time = animation_seconds
	out.reload_animation_time_remaining_seconds = animation_seconds_remaining
	out.progress_percent_to_reload_animation_finish = progress_percent_to_animation_end
	out.progress_percent_to_full_reload = progress_percent_to_full
end

---@param out table
---@param unit_data_extension table | nil
---@param wielded_slot string
---@param slot_component table | nil
---@param weapon_extension table | nil
---@param buff_extension table | nil
---@return boolean is_reloading
---@return number refill_seconds
---@return number refill_seconds_remaining
---@return number progress_percent_to_refill
---@return number animation_seconds
---@return number animation_seconds_remaining
---@return number progress_percent_to_animation_end
---@return number progress_percent_to_full
local function read_reload(out, unit_data_extension, wielded_slot, slot_component, weapon_extension, buff_extension)
	if not unit_data_extension or wielded_slot == "none" then
		return false, 0, 0, 0, 0, 0, 0, 0
	end

	local action_component = unit_data_extension:read_component("weapon_action")
	local weapon_template = action_component and current_weapon_template(action_component)
	local opening_action = weapon_template and reload_action_settings(weapon_template)

	if not opening_action then
		return false, 0, 0, 0, 0, 0, 0, 0
	end

	local action_name = action_component.current_action_name
	local running_action = action_name and weapon_template.actions[action_name]
	local is_reloading = running_action ~= nil and RELOAD_KINDS[running_action.kind] ~= nil
	local action_settings = is_reloading and running_action or opening_action

	local time_scale = is_reloading and action_component.time_scale
		or action_time_scale(opening_action, weapon_extension, buff_extension)

	if not time_scale or time_scale <= 0 then
		time_scale = 1
	end

	local leg_seconds = reload_leg_seconds(weapon_template, action_settings, slot_component)
	local animation_seconds = leg_seconds / time_scale
	local refill_seconds = reload_refill_seconds(weapon_template, action_settings, slot_component, leg_seconds)
		/ time_scale

	if not is_reloading then
		return false,
			refill_seconds,
			0,
			0,
			animation_seconds,
			0,
			0,
			held_shell_percent(out, slot_component, action_name) or 0
	end

	local gameplay_time = gameplay_now()
	local start_t = action_component.start_t
	local elapsed_seconds = gameplay_time and start_t and math_max(gameplay_time - start_t, 0) or 0

	local progress_percent_to_refill = refill_seconds > 0 and math_clamp(elapsed_seconds / refill_seconds, 0, 1) * 100
		or 100

	local progress_percent_to_full = progress_percent_to_refill

	if action_settings.kind == "reload_shotgun" and slot_component then
		local state = track_shell_leg(out, slot_component, start_t, gameplay_time)
		local reload_settings = action_settings.reload_settings
		local shells_per_leg = reload_settings and reload_settings.refill_amount or 1
		progress_percent_to_full =
			shell_fill_percent(slot_component, state.leg_magazine, shells_per_leg, progress_percent_to_refill)
	end

	return true,
		refill_seconds,
		math_max(refill_seconds - elapsed_seconds, 0),
		progress_percent_to_refill,
		animation_seconds,
		math_max(animation_seconds - elapsed_seconds, 0),
		animation_seconds > 0 and math_clamp(elapsed_seconds / animation_seconds, 0, 1) * 100 or 100,
		progress_percent_to_full
end

---@param out table
local function write_defaults_local(out)
	assign(out, false, 0, 0, 0, 0, 0, 0, 0)
end

ReloadFields.write_defaults = write_defaults_local

function ReloadFields.clear_cached()
	reload_action_by_template = {}
end

---@param out table
---@param unit_data_extension table | nil
---@param wielded_slot string
---@param slot_component table | nil   the wielded slot's unit_data component
---@param weapon_extension table | nil
---@param buff_extension table | nil
function ReloadFields.write(out, unit_data_extension, wielded_slot, slot_component, weapon_extension, buff_extension)
	return assign(
		out,
		read_reload(out, unit_data_extension, wielded_slot, slot_component, weapon_extension, buff_extension)
	)
end

mod.hud_studio_reload_fields = ReloadFields

return ReloadFields
