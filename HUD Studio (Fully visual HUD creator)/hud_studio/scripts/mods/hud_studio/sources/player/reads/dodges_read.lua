---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_dodges_read then
	return mod.hud_studio_player_dodges_read
end

local math_max = math.max
local math_min = math.min
local math_round = math.round

local gameplay_now = mod.dl.time.gameplay

local Dodges = {}

---@param unit_data table
---@param weapon_extension table
---@param buff_extension table
---@return number|nil efficient_max, number|nil consecutive_used, number|nil refresh_seconds, number|nil refresh_span, boolean|nil refresh_held
function Dodges.efficient(unit_data, weapon_extension, buff_extension)
	local gameplay_time = gameplay_now()
	if not gameplay_time then
		return nil
	end

	local dodge_state = unit_data:read_component("dodge_character_state")
	local movement_state = unit_data:read_component("movement_state")
	local slide_state = unit_data:read_component("slide_character_state")
	if not dodge_state or not movement_state or not slide_state then
		return nil
	end

	local weapon_dodge_template = weapon_extension:dodge_template()
	local stat_buffs = buff_extension:stat_buffs()

	local extra_consecutive_dodges = math_round(stat_buffs.extra_consecutive_dodges or 0)
	local dr_start = (weapon_dodge_template and weapon_dodge_template.diminishing_return_start or 2)
		+ extra_consecutive_dodges
	local dr_limit = dr_start + (weapon_dodge_template and weapon_dodge_template.diminishing_return_limit or 1)

	local consecutive_dodges = math_min(dodge_state.consecutive_dodges, dr_limit + dr_start)
	local is_sliding = movement_state.method == "sliding"
	local was_in_dodge_before_slide = slide_state.was_in_dodge_cooldown
	local is_dodging = movement_state.is_dodging == true
	local is_cooled_down = dodge_state.consecutive_dodges_cooldown < gameplay_time

	local is_actually_dodging = movement_state.method ~= "vaulting" and is_dodging

	if is_cooled_down and not is_actually_dodging then
		consecutive_dodges = 0
	end
	if is_cooled_down and not was_in_dodge_before_slide and is_sliding then
		consecutive_dodges = 0
	end

	local archetype = unit_data:archetype()
	local base_dodge_template = archetype and archetype.dodge
	local weapon_consecutive_dodges_reset = weapon_dodge_template and weapon_dodge_template.consecutive_dodges_reset
		or 0
	local buff_modifier = stat_buffs.dodge_cooldown_reset_modifier
	local reset_modifier = buff_modifier and 1 - (buff_modifier - 1) or 1
	local span = (
		(base_dodge_template and base_dodge_template.consecutive_dodges_reset or 0) + weapon_consecutive_dodges_reset
	) * reset_modifier
	local remaining = math_max(dodge_state.consecutive_dodges_cooldown - gameplay_time, 0)

	local held = is_actually_dodging or (is_sliding and was_in_dodge_before_slide) or (span > 0 and remaining >= span)

	return dr_start, consecutive_dodges, remaining, span, held
end

mod.hud_studio_player_dodges_read = Dodges

return Dodges
