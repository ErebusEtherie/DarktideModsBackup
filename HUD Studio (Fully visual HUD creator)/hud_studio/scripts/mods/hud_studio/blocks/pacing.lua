---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_pacing then
	return mod.hud_studio_pacing
end

---@class PacingTimer
---@field debt number     time owed toward the next update
---@field elapsed number  frame time accumulated since the last update

---@class Pacing
local Pacing = {}

Pacing.TOLERANCE = 0.9

Pacing.EVERY_FRAME = math.huge

local EFFECTIVE_HZ = { [60] = 55 }
Pacing.EFFECTIVE_HZ = EFFECTIVE_HZ

---@alias NodeRateTier "auto"|"data"|"animation"|"frame"
Pacing.NODE_RATES = { "auto", "data", "animation", "frame" }

local NODE_RATE_SET = { auto = true, data = true, animation = true, frame = true }

---@param node Node
---@return NodeRateTier
function Pacing.node_tier(node)
	local rate = node and node.update_rate
	if rate and NODE_RATE_SET[rate] then
		return rate
	end
	return "auto"
end

---@return PacingTimer
function Pacing.new()
	return { debt = 0, elapsed = 0 }
end

---@param setting any
---@return number
function Pacing.effective_hz(setting)
	local hz = tonumber(setting) or 0
	if hz <= 0 then
		return Pacing.EVERY_FRAME
	end
	return EFFECTIVE_HZ[hz] or hz
end

---@return number animation_hz
---@return number data_hz
function Pacing.global_rates()
	local animation = Pacing.effective_hz(mod:get("hud_animation_rate"))
	local data = Pacing.effective_hz(mod:get("hud_data_rate"))
	if data > animation then
		data = animation
	end
	return animation, data
end

---@param timer PacingTimer
function Pacing.reset(timer)
	timer.debt = 0
	timer.elapsed = 0
end

---@param timer PacingTimer
---@param dt number
---@param hz number   Pacing.EVERY_FRAME (or <= 0) = every frame
---@param force boolean?
---@return boolean due
---@return number elapsed   0 when not due
function Pacing.due(timer, dt, hz, force)
	local elapsed = timer.elapsed + dt
	if force or hz == Pacing.EVERY_FRAME or hz <= 0 then
		timer.debt = 0
		timer.elapsed = 0
		return true, elapsed
	end
	local interval = 1 / hz
	local debt = timer.debt + dt
	if debt < interval * Pacing.TOLERANCE then
		timer.debt = debt
		timer.elapsed = elapsed
		return false, 0
	end
	debt = debt - interval
	if debt > interval then
		debt = interval
	elseif debt < 0 then
		debt = 0
	end
	timer.debt = debt
	timer.elapsed = 0
	return true, elapsed
end

mod.hud_studio_pacing = Pacing

return Pacing
