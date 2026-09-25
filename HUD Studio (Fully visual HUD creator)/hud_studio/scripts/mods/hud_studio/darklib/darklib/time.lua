local now = os.clock

---@class DarkLib
---@field time DL_Time

local _now = now()

local _gameplay = nil

return function(mod)
	---@class DL_Time
	local Time = {}

	function Time.tick()
		_now = now()

		local time_manager = Managers and Managers.time
		_gameplay = time_manager and time_manager:has_timer("gameplay") and time_manager:time("gameplay") or nil
	end

	function Time.now()
		return _now
	end

	---@return number | nil
	function Time.gameplay()
		return _gameplay
	end

	return Time
end
