---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_blitz_refill_read then
	return mod.hud_studio_player_blitz_refill_read
end

local Buff = mod:core(mod.hud_studio_player_buff_read, "sources/player/reads/buff_read")

local buff_list, buff_where, buff_template_data = Buff.list, Buff.find_where, Buff.template_data
local gameplay_now = mod.dl.time.gameplay
local pcall, math_clamp, math_max = pcall, math.clamp, math.max

---@param buff_instance DL_BuffInstance
---@return boolean
local function is_refill_timer(buff_instance)
	local template_data = buff_template_data(buff_instance)
	return template_data ~= nil and template_data.missing_charges ~= nil
end

---@class BlitzRefillRead
local BlitzRefill = {}

---@param unit Unit | nil
---@return DL_BuffInstance | nil
function BlitzRefill.find(unit)
	local buffs = buff_list(unit)
	return buffs and buff_where(buffs, is_refill_timer) or nil
end

---@param buff_instance DL_BuffInstance
---@param is_missing_charge boolean
---@return number progress  0..1 toward the next charge
---@return number seconds
function BlitzRefill.timer(buff_instance, is_missing_charge)
	local next_grenade_t = buff_template_data(buff_instance).next_grenade_t
	if not is_missing_charge then
		return 1, 0
	end
	if not next_grenade_t then
		return 0, 0
	end

	local gameplay_time = gameplay_now()
	local ok, progress = pcall(buff_instance.duration_progress, buff_instance)
	return ok and math_clamp(progress or 0, 0, 1) or 0,
		gameplay_time and math_max(next_grenade_t - gameplay_time, 0) or 0
end

mod.hud_studio_player_blitz_refill_read = BlitzRefill
return BlitzRefill
