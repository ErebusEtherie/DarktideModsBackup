local BrainController = {}
BrainController.__index = BrainController

local START_TIMEOUT = 0.6
local CYCLE_TIMEOUT = 4
local FAILED_RETRY_DELAY = 0.35
local USE_POWER_ACTION = "action_use_power"
local CHARGE_ACTIONS = {
	action_charge_target = true,
	action_charge_target_sticky = true,
	action_charge_target_lock_on = true,
}
local STICKY_ACTIONS = {
	action_charge_target_sticky = true,
	action_charge_target_lock_on = true,
}

local function gameplay_time()
	local time_manager = Managers and Managers.time
	if not time_manager or type(time_manager.has_timer) ~= "function" or type(time_manager.time) ~= "function" then
		return 0
	end
	local timer_ok, exists = pcall(time_manager.has_timer, time_manager, "gameplay")
	if not timer_ok or not exists then
		return 0
	end
	local ok, time = pcall(time_manager.time, time_manager, "gameplay")
	return ok and type(time) == "number" and time == time and time < math.huge and time > 0 and time or 0
end

local function idle_action(action_name)
	return action_name == nil or action_name == "" or action_name == "none" or action_name == "action_wield"
end

function BrainController:new(mod, targeting, warp_controller)
	return setmetatable({
		_mod = mod,
		_targeting = targeting,
		_warp = warp_controller,
		_player_unit = nil,
		_cooldown_until = 0,
		_locked_target = nil,
		_synthetic_hold = false,
		_request_started_at = 0,
		_action_seen = false,
	}, self)
end

function BrainController:clear()
	self._player_unit = nil
	self._cooldown_until = 0
	self._locked_target = nil
	self._synthetic_hold = false
	self._request_started_at = 0
	self._action_seen = false
end

function BrainController:_refresh_player(player_unit)
	if player_unit ~= self._player_unit then
		self:clear()
		self._player_unit = player_unit
	end
end

function BrainController:_reset_cycle(clear_target)
	self._synthetic_hold = false
	self._request_started_at = 0
	self._action_seen = false

	if clear_target then
		self._locked_target = nil
	end
end

function BrainController:_use_locked_target(player_unit, smart_targeting_extension, sticky)
	-- Native sticky targeting retains its target through occlusion after lock.
	-- Acquisition still requires LOS, and death/range/priority remain checked.
	if
		sticky
		and self._targeting:is_valid_committed_target(player_unit, self._locked_target, self._mod.settings.brain_range)
	then
		return self._locked_target
	end
	if sticky then
		self._locked_target = nil
		return nil
	end
	if
		self._targeting:is_valid_locked_target(
			player_unit,
			smart_targeting_extension,
			self._locked_target,
			self._mod.settings.brain_range
		)
	then
		return self._locked_target
	end

	self._locked_target = nil

	return nil
end

function BrainController:_select_target(player_unit, smart_targeting_extension, preserve_lock, sticky)
	local locked_target = self:_use_locked_target(player_unit, smart_targeting_extension, sticky)

	if preserve_lock and (locked_target or self._synthetic_hold) then
		return locked_target
	end

	local candidate = self._targeting:brain_target(
		player_unit,
		smart_targeting_extension,
		self._mod.settings.brain_range,
		self._mod.settings.brain_scan_interval
	)

	if
		candidate
		and not self._targeting:is_valid_locked_target(
			player_unit,
			smart_targeting_extension,
			candidate,
			self._mod.settings.brain_range
		)
	then
		candidate = nil
	end

	if locked_target and candidate and candidate ~= locked_target then
		local locked_priority = self._targeting:priority_for_unit(player_unit, locked_target)
		local candidate_priority = self._targeting:priority_for_unit(player_unit, candidate)

		if candidate_priority <= locked_priority then
			candidate = locked_target
		end
	end

	self._locked_target = candidate or locked_target

	return self._locked_target
end

function BrainController:update_target(action_module)
	local component = action_module and action_module._component
	local player_unit = action_module and action_module._player_unit

	if not component or not player_unit then
		return
	end
	self:_refresh_player(player_unit)

	local current_action = self._warp:current_action_name()
	if current_action == USE_POWER_ACTION or gameplay_time() < self._cooldown_until then
		return
	end
	if not idle_action(current_action) and not CHARGE_ACTIONS[current_action] then
		return
	end

	local preserve_lock = self._synthetic_hold or not idle_action(current_action)
	if
		not self._locked_target
		and STICKY_ACTIONS[current_action]
		and self._targeting:is_valid_committed_target(
			player_unit,
			component.target_unit_1,
			self._mod.settings.brain_range
		)
	then
		self._locked_target = component.target_unit_1
	end
	local target_unit = self:_select_target(
		player_unit,
		action_module._smart_targeting_extension,
		preserve_lock,
		STICKY_ACTIONS[current_action]
	)

	component.target_unit_1 = target_unit
	self._locked_target = target_unit
end

function BrainController:_finish_cycle(now)
	local was_synthetic = self._synthetic_hold

	self:_reset_cycle(true)
	self._cooldown_until = math.max(self._cooldown_until, now + self._mod.settings.brain_repeat_delay)

	if was_synthetic then
		return false
	end

	return nil
end

function BrainController:_fail_cycle(now)
	local was_synthetic = self._synthetic_hold

	self:_reset_cycle(true)
	self._cooldown_until = math.max(self._cooldown_until, now + FAILED_RETRY_DELAY)

	if was_synthetic then
		return false
	end

	return nil
end

function BrainController:override_input(input_name, chained_value, ui_active)
	if
		input_name ~= "action_one_hold"
		or not self._mod:is_operational()
		or not self._mod.settings.brain_enabled
		or self._warp:current_template_name() ~= "psyker_smite"
	then
		if input_name == "action_one_hold" then
			self:_reset_cycle(false)
		end

		return nil
	end

	self:_refresh_player(self._warp:player_unit())
	if chained_value or ui_active then
		self:_reset_cycle(false)

		return nil
	end

	local now = gameplay_time()
	local current_action = self._warp:current_action_name()
	if now <= 0 then
		self:_reset_cycle(true)
		return nil
	end

	if current_action == USE_POWER_ACTION then
		return self:_finish_cycle(now)
	end
	if not idle_action(current_action) and not CHARGE_ACTIONS[current_action] then
		-- Do not fight manual quelling, unwielding, inspection or another action.
		self:_reset_cycle(true)
		return nil
	end

	if now < self._cooldown_until then
		return nil
	end

	if self._synthetic_hold then
		if not idle_action(current_action) then
			self._action_seen = true
		end

		local elapsed = now - self._request_started_at

		if (not self._action_seen and elapsed > START_TIMEOUT) or elapsed > CYCLE_TIMEOUT then
			return self:_fail_cycle(now)
		end
	end

	if not self._warp:can_generate_peril() then
		return self:_fail_cycle(now)
	end

	local player_unit = self._warp:player_unit()
	local smart_targeting = self._warp:smart_targeting_extension()
	local previous_target = self._locked_target
	local target_unit =
		self:_select_target(player_unit, smart_targeting, self._synthetic_hold, STICKY_ACTIONS[current_action])

	if not target_unit then
		return self:_fail_cycle(now)
	end

	if not self._synthetic_hold or target_unit ~= previous_target then
		self._request_started_at = now
		self._action_seen = not idle_action(current_action)
	end

	self._synthetic_hold = true

	return true
end

return BrainController
