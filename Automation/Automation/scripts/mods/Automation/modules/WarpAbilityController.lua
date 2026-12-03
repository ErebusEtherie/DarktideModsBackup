local WarpAbilityController = {}
WarpAbilityController.__index = WarpAbilityController

local ABILITY_INPUT = "combat_ability_pressed"
local ABILITY_TYPE = "combat_ability"
local REQUEST_WINDOW = 0.24
local PULSE_INTERVAL = 0.05
local ACCEPT_COOLDOWN = 1
local RETRY_COOLDOWN = 0.35
local RENEWAL_PERIL = 0.90
local MIN_RENEWAL_PROTECTION = REQUEST_WINDOW + 0.10
local SUPPORTED_ABILITIES = {
	psyker_overcharge_stance = "scriers",
	psyker_stance = "scriers",
	psyker_shout = "venting_shriek",
	psyker_discharge_shout = "venting_shriek",
	psyker_discharge_shout_improved = "venting_shriek",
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

local function read_component_field(component, field_name)
	return component[field_name]
end

local function read_ability_name(extension)
	local abilities = extension._equipped_abilities
	local ability = abilities and abilities[ABILITY_TYPE]
	return ability and ability.name
end

local function component_field(component, field_name)
	if not component then
		return nil
	end

	local ok, value = pcall(read_component_field, component, field_name)

	return ok and value or nil
end

function WarpAbilityController:new(mod, warp_controller)
	return setmetatable({
		_mod = mod,
		_warp = warp_controller,
		_player_unit = nil,
		_ability_extension = nil,
		_action_component = nil,
		_request_until = 0,
		_next_pulse_at = 0,
		_pulse_time = -math.huge,
		_retry_after = 0,
		_initial_charges = nil,
		_requested_kind = nil,
		_faulted = false,
		_accepted_until = 0,
		_accepted_renewal = false,
		_last_time = 0,
		_request_renewal = false,
		_request_expiry = nil,
		_renewal_done_expiry = nil,
	}, self)
end

function WarpAbilityController:clear()
	self._player_unit = nil
	self._ability_extension = nil
	self._action_component = nil
	self._request_until = 0
	self._next_pulse_at = 0
	self._pulse_time = -math.huge
	self._retry_after = 0
	self._initial_charges = nil
	self._requested_kind = nil
	self._faulted = false
	self._accepted_until = 0
	self._accepted_renewal = false
	self._last_time = 0
	self._request_renewal = false
	self._request_expiry = nil
	self._renewal_done_expiry = nil
end

function WarpAbilityController:is_managed_input(input_name)
	return input_name == ABILITY_INPUT
end

function WarpAbilityController:_refresh()
	local player_unit = self._warp:player_unit()

	if player_unit == self._player_unit and self._ability_extension and self._action_component then
		return true
	end

	if player_unit ~= self._player_unit then
		self:clear()
	end

	self._player_unit = player_unit
	self._ability_extension = player_unit and ScriptUnit.has_extension(player_unit, "ability_system")
	local unit_data = self._warp:unit_data_extension()

	if unit_data then
		local ok, component = pcall(unit_data.read_component, unit_data, "combat_ability_action")
		self._action_component = ok and component or nil
	else
		self._action_component = nil
	end

	return self._ability_extension ~= nil and self._action_component ~= nil
end

function WarpAbilityController:_ability_name()
	if not self:_refresh() then
		return nil
	end

	local ok, name = pcall(read_ability_name, self._ability_extension)

	return ok and name or nil
end

function WarpAbilityController:_remaining_charges()
	local extension = self._ability_extension

	if not extension or type(extension.remaining_ability_charges) ~= "function" then
		return nil
	end

	local ok, charges = pcall(extension.remaining_ability_charges, extension, ABILITY_TYPE)

	charges = ok and tonumber(charges) or nil
	return charges and charges == charges and charges >= 0 and charges < math.huge and charges or nil
end

function WarpAbilityController:_ready()
	local extension = self._ability_extension

	if not extension then
		return false
	end

	if type(extension.can_use_ability) == "function" then
		local ok, can_use = pcall(extension.can_use_ability, extension, ABILITY_TYPE)

		if not ok then
			return false
		end

		if can_use ~= nil then
			return can_use == true
		end
	end

	local charges = self:_remaining_charges()

	return charges ~= nil and charges > 0
end

function WarpAbilityController:_action_active()
	local action_name = component_field(self._action_component, "current_action_name")

	return type(action_name) == "string" and action_name ~= "" and action_name ~= "none"
end

function WarpAbilityController:_clear_request(cooldown_until)
	self._request_until = 0
	self._next_pulse_at = 0
	self._pulse_time = -math.huge
	self._initial_charges = nil
	self._requested_kind = nil
	self._request_renewal = false
	self._request_expiry = nil
	self._retry_after = math.max(self._retry_after, cooldown_until or 0)
end

function WarpAbilityController:_request_was_accepted(now)
	if self._request_until <= 0 then
		return false
	end

	local charges = self:_remaining_charges()
	local charge_spent = charges and self._initial_charges and charges < self._initial_charges
	local stage=self._warp.scriers_stage and self._warp:scriers_stage()
	local expiry=self._warp.protection_expiry and self._warp:protection_expiry()
	local protection_renewed=self._request_renewal and (stage=="building"
		or type(expiry)=="number" and type(self._request_expiry)=="number" and expiry>self._request_expiry+0.05)
	local scriers_started = self._requested_kind == "scriers" and self:_protected()
		and (not self._request_renewal or protection_renewed)

	if self:_action_active() or charge_spent or scriers_started then
		self._accepted_renewal=self._request_renewal
		if self._request_renewal then
			self._renewal_done_expiry=self._request_expiry or false
			self._mod.diagnostics:event("warp_renewal","accepted",charge_spent and "native charge consumed" or self:_action_active() and "native ability action" or "new protection")
		end
		self:_clear_request(now + ACCEPT_COOLDOWN)
		self._accepted_until = now + REQUEST_WINDOW

		return true
	end

	return false
end

function WarpAbilityController:_protected()
	if self._warp.overload_protection_active then
		return self._warp:overload_protection_active()
	end
	return self._warp:scriers_stacks() > 0
end

function WarpAbilityController:observe_protection()
    local stage=self._warp.scriers_stage and self._warp:scriers_stage()
    local expiry=self._warp.protection_expiry and self._warp:protection_expiry()
    local done=self._renewal_done_expiry
    if done~=nil and (stage=="building" or type(done)=="number" and type(expiry)=="number" and expiry>done+0.05) then
        self._renewal_done_expiry=nil
        self._mod.diagnostics:event("warp_renewal","confirmed","new native protection observed")
    end
    self:_request_was_accepted(gameplay_time())
    if self:_renewal_due() then self:safe_override_input(ABILITY_INPUT,false,false) end
end

function WarpAbilityController:_renewal_due()
    local settings=self._mod.settings
    if not settings.warp_enabled or not settings.warp_abilities_enabled then return false end
    if not self._warp.scriers_stage or not self._warp.protection_remaining then return false end
    local stage=self._warp:scriers_stage()
    if stage~="ending" and stage~="ending_unknown" then return false end
    if self._warp:warp_percentage()<RENEWAL_PERIL-0.0001 or not self:_protected() then return false end
    local expiry=self._warp.protection_expiry and self._warp:protection_expiry()
    local done=self._renewal_done_expiry
    return not (done==false and expiry==nil or done~=nil and done==expiry)
        and SUPPORTED_ABILITIES[self:_ability_name()]=="scriers"
end

function WarpAbilityController:renewal_in_flight()
    local now=gameplay_time()
    local settings=self._mod.settings
    if not settings.warp_enabled or not settings.warp_abilities_enabled or self._faulted then return false end
    local pending=self._request_renewal and self._request_until>now
        or self._accepted_renewal and self._accepted_until>now
    if not pending or not self:_protected() then return false end
    local remaining=self._warp.protection_remaining and self._warp:protection_remaining()
    return type(remaining)=="number" and remaining>MIN_RENEWAL_PROTECTION
end

function WarpAbilityController:available_for_peril()
    local settings=self._mod.settings
    if not settings.warp_enabled or not settings.warp_abilities_enabled or self._faulted then return false end
    local now=gameplay_time()
    if now<=0 or not self:_refresh() then return false end
    if self._request_until>now or self._accepted_until>now then return true end
    local kind=SUPPORTED_ABILITIES[self:_ability_name()]
    return kind~=nil and not self:_action_active() and self:_ready() and now>=self._retry_after
end

function WarpAbilityController:_danger_requires_ability(kind)
    if self:_protected() and kind=="scriers" then return self:_renewal_due() end
    return kind~=nil and self._warp:warp_percentage()>=0.99-0.0001
end

function WarpAbilityController:should_defer_quell()
	-- Prepare the same bounded request independent of input poll order.
	-- This does not submit an ability: only the actual native input poll does.
	-- Missing polls/acknowledgement expire and normal quelling resumes.
	self:safe_override_input(ABILITY_INPUT, false, false)
	local now = gameplay_time()
	return not self._faulted
		and self._mod:is_operational()
		and self._mod.settings.warp_enabled
		and self._mod.settings.warp_abilities_enabled
		and now > 0
		and (not (self._accepted_renewal or self._request_renewal) or self:_protected())
		and (self._request_until > now or self._accepted_until > now)
end

function WarpAbilityController:override_input(input_name, chained_value, physical_value)
	-- InputService queries other actions between ability polls. Those queries
	-- must never reset an outstanding pulse window.
	if input_name ~= ABILITY_INPUT then
		return nil
	end

	if
		not self._mod:is_operational()
		or not self._mod.settings.warp_enabled
		or not self._mod.settings.warp_abilities_enabled
	then
		self:_clear_request(0)
		self._accepted_until = 0

		return nil
	end

    if self._mod.controls and self._mod.controls:manual_ability_pending() then
        self:_clear_request(0)
        return nil
    end
	local now = gameplay_time()

	if now <= 0 or not self:_refresh() then
		return nil
	end
	if now < self._last_time then
		self:_clear_request(0)
		self._retry_after = 0
		self._accepted_until = 0
	end
	self._last_time = now

	-- Any real or already chained request wins. The automatic controller never
	-- suppresses or duplicates the player's combat ability input.
	if physical_value == true or chained_value == true then
		self._accepted_renewal=false
		-- A continuously asserted upstream "pressed" must not renew the grace
		-- forever. A manual input is forwarded even when unsupported/unavailable.
		if now >= self._retry_after and SUPPORTED_ABILITIES[self:_ability_name()] and self:_ready() then
			self._accepted_until = now + REQUEST_WINDOW
		end
		self:_clear_request(now + RETRY_COOLDOWN)

		if physical_value == true and not chained_value then
			return true
		end

		return nil
	end

	if self:_request_was_accepted(now) then
		return nil
	end

	if self:_protected() and not self:_renewal_due()
		and not (self._warp.emergency_due and self._warp:emergency_due()) then
		self:_clear_request(0)
		self._accepted_until = 0

		return nil
	end

	if self._request_until > 0 and now >= self._request_until then
		if self._request_renewal then self._mod.diagnostics:event("warp_renewal","fallback","request expired without acceptance") end
		self:_clear_request(now + RETRY_COOLDOWN)
	end

	local ability_kind = SUPPORTED_ABILITIES[self:_ability_name()]

	if
		self:_action_active()
		or not ability_kind
		or not self:_danger_requires_ability(ability_kind)
		or not self:_ready()
	then
		self:_clear_request(0)

		return nil
	end

	if self._requested_kind and self._requested_kind ~= ability_kind then
		self:_clear_request(now + RETRY_COOLDOWN)
	end

	if self._request_until <= 0 then
		if now < self._retry_after then
			return nil
		end

		self._requested_kind = ability_kind
		self._accepted_renewal=false
		self._request_renewal = self:_protected() and ability_kind=="scriers"
		self._request_expiry = self._request_renewal and self._warp.protection_expiry and self._warp:protection_expiry() or nil
		self._initial_charges = self:_remaining_charges()
		self._request_until = now + REQUEST_WINDOW
		self._next_pulse_at = now
		if self._request_renewal then self._mod.diagnostics:event("warp_renewal","requested","Scrier ending; Peril at least 90%") end
	end

	if now == self._pulse_time then
		return true
	end

	if now >= self._next_pulse_at then
		self._pulse_time = now
		self._next_pulse_at = now + PULSE_INTERVAL

		return true
	end

	return nil
end

function WarpAbilityController:safe_override_input(input_name, chained_value, physical_value)
    local diagnostics = self._mod.diagnostics
    if diagnostics:retrying("warp_abilities") then self:clear() end
    local ok, result = diagnostics:call("warp_abilities", self.override_input, self, input_name, chained_value, physical_value)
    if ok then self._faulted = false; return result end
    self._faulted = true
    self:_clear_request(0)
    return nil
end

return WarpAbilityController
