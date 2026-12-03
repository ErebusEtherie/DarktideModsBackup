local WeaponTemplate = require("scripts/utilities/weapon/weapon_template")
local BuffSettings = require("scripts/settings/buff/buff_settings")
local ScrierState = get_mod("Automation"):io_dofile("Automation/scripts/mods/Automation/modules/ScrierState")

local WarpController = {}
WarpController.__index = WarpController

local PSYCHIC_FORTRESS = BuffSettings.keywords and BuffSettings.keywords.psychic_fortress
local SCRIERS_PROTECTION_BUFFS = {
	psyker_overcharge_stance = true,
	psyker_overcharge_stance_cool_off = true,
	psyker_overcharge_stance_infinite_casting = true,
}

local FORCE_STAFF_INPUTS = {
	action_one_hold = true,
	action_one_pressed = true,
	action_two_hold = true,
	action_two_pressed = true,
}

local FORCE_SWORD_INPUTS = {
	weapon_extra_hold = true,
	weapon_extra_pressed = true,
	weapon_extra = true,
}

local BLITZ_INPUTS = {
	action_one_hold = true,
	action_one_pressed = true,
	action_two_hold = true,
	action_two_pressed = true,
}

local MANAGED_INPUTS = {
	action_one_hold = true,
	action_one_pressed = true,
	action_two_hold = true,
	action_two_pressed = true,
	weapon_extra = true,
	weapon_extra_hold = true,
	weapon_extra_pressed = true,
	weapon_reload = true,
	weapon_reload_hold = true,
}

local FULL_PERIL = 1
local FULL_PERIL_EPSILON = 0.0001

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

local function unit_is_alive(unit)
	if not unit then
		return false
	end

	if HEALTH_ALIVE then
		return HEALTH_ALIVE[unit] == true
	end

	return Unit and Unit.alive(unit) or false
end

local function read_component_field(component, field_name)
	return component[field_name]
end

local function component_field(component, field_name)
	if not component then
		return nil
	end

	if type(component) == "table" then
		local config = rawget(component, "__config")

		if type(config) == "table" and config[field_name] == nil then
			return nil
		end
	end

	local ok, value = pcall(read_component_field, component, field_name)

	return ok and value or nil
end

local function local_player()
	local player_manager = Managers and Managers.player

	return player_manager and player_manager:local_player_safe(1)
end

local function template_name(template)
	return template and (template.name or template.__data and template.__data.name or template.weapon_template)
end

local function has_keyword(template, keyword)
	local keywords = template and template.keywords

	if not keywords then
		return false
	end

	for index = 1, #keywords do
		if keywords[index] == keyword then
			return true
		end
	end

	return false
end

local function buff_template_name(buff_instance)
	if not buff_instance then
		return nil
	end

	local template = buff_instance._template

	if not template and type(buff_instance.template) == "function" then
		local ok, value = pcall(buff_instance.template, buff_instance)

		template = ok and value or nil
	end

	return template and template.name
end

local function buff_stack_count(buff_instance)
	local context = buff_instance and buff_instance._template_context
	local stack_count = context and tonumber(context.stack_count)

	if stack_count ~= nil and stack_count == stack_count and stack_count < math.huge then
		return math.max(0, stack_count)
	end

	return 0
end

local function scriers_stacks_in_buffs(buffs)
	if not buffs then
		return 0, false
	end

	local stacks, found = 0, false

	for _, buff_instance in pairs(buffs) do
		if SCRIERS_PROTECTION_BUFFS[buff_template_name(buff_instance)] then
			stacks = math.max(stacks, buff_stack_count(buff_instance))
			found = true
		end
	end

	return stacks, found
end

function WarpController:new(mod)
	return setmetatable({
		_mod = mod,
        _scrier_state = ScrierState:new(),
		_player = nil,
		_player_unit = nil,
		_unit_data = nil,
		_weapon_action = nil,
		_warp_charge = nil,
		_buff_extension = nil,
		_phase = "idle",
		_committed_action = nil,
		_scriers_cache_time = -math.huge,
		_scriers_cached_stacks = 0,
		_faulted = false,
	}, self)
end

function WarpController:clear()
    self._scrier_state:clear()
	self._player = nil
	self._player_unit = nil
	self._unit_data = nil
	self._weapon_action = nil
	self._warp_charge = nil
	self._buff_extension = nil
	self._phase = "idle"
	self._committed_action = nil
	self._scriers_cache_time = -math.huge
	self._scriers_cached_stacks = 0
	self._faulted = false
end

function WarpController:_refresh_player()
	local player = local_player()
	local player_unit = player and player.player_unit
	if player ~= self._player or player_unit ~= self._player_unit or not unit_is_alive(player_unit) then
		self:clear()
	end
	self._player = player
	self._player_unit = player_unit

	if unit_is_alive(player_unit) then
		self._unit_data = self._unit_data or ScriptUnit.has_extension(player_unit, "unit_data_system")
		self._buff_extension = self._buff_extension or ScriptUnit.has_extension(player_unit, "buff_system")

		if self._unit_data then
			if not self._weapon_action then
				local ok, component = pcall(self._unit_data.read_component, self._unit_data, "weapon_action")
				self._weapon_action = ok and component or nil
			end
			if not self._warp_charge then
				local ok, component = pcall(self._unit_data.read_component, self._unit_data, "warp_charge")
				self._warp_charge = ok and component or nil
			end
		end
	else
		return nil
	end

	return player_unit
end

function WarpController:player_unit()
	return self:_refresh_player()
end

function WarpController:unit_data_extension()
	self:_refresh_player()

	return self._unit_data
end

function WarpController:smart_targeting_extension()
	local player_unit = self:_refresh_player()

	return player_unit and ScriptUnit.has_extension(player_unit, "smart_targeting_system")
end

function WarpController:current_template()
	self:_refresh_player()

	if not self._weapon_action then
		return nil
	end

	local ok, template = pcall(WeaponTemplate.current_weapon_template, self._weapon_action)

	return ok and template or nil
end

function WarpController:current_template_name()
	self:_refresh_player()

	return component_field(self._weapon_action, "template_name") or template_name(self:current_template())
end

function WarpController:current_action_name()
	self:_refresh_player()

	return component_field(self._weapon_action, "current_action_name")
end

function WarpController:warp_percentage()
	self:_refresh_player()

	if not self._warp_charge then
		return 0
	end

	if component_field(self._warp_charge, "state") == "exploding" then
		return 1
	end

	local percentage = tonumber(component_field(self._warp_charge, "current_percentage")) or 0

	return math.max(0, math.min(1, percentage))
end

function WarpController:warp_state()
	self:_refresh_player()

	return component_field(self._warp_charge, "state")
end

function WarpController:warp_starting_percentage()
	self:_refresh_player()
	local percentage = tonumber(component_field(self._warp_charge, "starting_percentage")) or 0

	return math.max(0, math.min(1, percentage))
end

local function read_scriers_stacks(buff_extension)
	-- This is the same protection predicate used by WarpCharge in the game.
	-- Damage/finesse stacks and an expired buff record cannot override it.
	local native_protection
	if PSYCHIC_FORTRESS and buff_extension and type(buff_extension.has_keyword) == "function" then
		local ok, value = pcall(buff_extension.has_keyword, buff_extension, PSYCHIC_FORTRESS)
		if ok and type(value) == "boolean" then
			native_protection = value
			if not value then
				return 0
			end
		end
	end
	local buffs_by_index = buff_extension and buff_extension._buffs_by_index
	local stacks_by_index, found_by_index = scriers_stacks_in_buffs(buffs_by_index)

	if found_by_index then
		return native_protection and math.max(1, stacks_by_index) or stacks_by_index
	end

	local buffs = buff_extension and buff_extension._buffs
	local stacks, found = 0, false

	if buffs ~= buffs_by_index then
		stacks, found = scriers_stacks_in_buffs(buffs)
	end

	if found then
		return native_protection and math.max(1, stacks) or stacks
	end

	return native_protection and 1 or 0
end

function WarpController:_read_scriers_stacks()
	self:_refresh_player()
	local ok, stacks = pcall(read_scriers_stacks, self._buff_extension)

	return ok and tonumber(stacks) or 0
end

function WarpController:scriers_stacks()
	self:_refresh_player()
	local now = gameplay_time()

	-- InputService asks for several actions during the same frame. Reuse that
	-- frame's result without carrying a positive state into the next frame after
	-- the final stack expires.
	if now == self._scriers_cache_time and self._scriers_cached_stacks > 0 then
		return self._scriers_cached_stacks
	end

	local stacks = self:_read_scriers_stacks()

	self._scriers_cache_time = now
	self._scriers_cached_stacks = stacks

	return stacks
end

function WarpController:overload_protection_active()
	self:_refresh_player()
	local extension = self._buff_extension
	if PSYCHIC_FORTRESS and extension and type(extension.has_keyword) == "function" then
		local ok, protected = pcall(extension.has_keyword, extension, PSYCHIC_FORTRESS)
		if ok and type(protected) == "boolean" then
			return protected
		end
	end
	return self:scriers_stacks() > 0
end

function WarpController:protection_remaining()
    self:_refresh_player()
    local stage,remaining=self._scrier_state:sample(self._buff_extension)
    return remaining
end

function WarpController:scriers_stage()
    self:_refresh_player()
    return self._scrier_state:sample(self._buff_extension)
end

function WarpController:protection_expiry()
    self:_refresh_player()
    self._scrier_state:sample(self._buff_extension)
    return self._scrier_state.expires_at
end

function WarpController:emergency_due()
    self:_refresh_player()
    local stage,remaining=self._scrier_state:sample(self._buff_extension)
    local peril=self:warp_percentage()
    local stop=(self._mod.settings.warp_stop_percent or 60)/100
    if peril<=stop then return false end
    if stage=="ending_unknown" then return true end
    if stage=="none" or stage=="bonus_only" then
        -- An unrecognized protection cannot justify holding 100% Peril.
        return self:overload_protection_active() and peril>=(self._mod.settings.warp_start_percent or 95)/100
    end
    return remaining~=nil and remaining<=(self._mod.settings.warp_emergency_seconds or 2)+0.15
end

function WarpController:scriers_gaze_active()
	return self:overload_protection_active()
end

function WarpController:_is_force_staff(template)
	local name = template_name(template)

	return template
		and (
			template.force_staff
			or has_keyword(template, "force_staff")
			or type(name) == "string" and string.find(name, "force_staff", 1, true)
		)
end

function WarpController:_is_force_sword(template)
	local name = template_name(template)

	return template
		and (
			template.force_sword
			or has_keyword(template, "force_sword")
			or type(name) == "string" and string.find(name, "force_sword", 1, true)
		)
end

function WarpController:input_generates_peril(input_name, template)
	template = template or self:current_template()

	if not template then
		return false
	end

	local name = template_name(template)

	if name == "psyker_smite" or name == "psyker_chain_lightning" then
		return BLITZ_INPUTS[input_name] == true
	end

	if self:_is_force_staff(template) then
		return FORCE_STAFF_INPUTS[input_name] == true
	end

	if self:_is_force_sword(template) then
		return FORCE_SWORD_INPUTS[input_name] == true
	end

	if name == "psyker_throwing_knives" then
		return input_name == "action_one_hold" or input_name == "action_one_pressed"
	end

	return false
end

function WarpController:physical_input_value(input_name)
    local inputs = self._mod.physical_inputs
    return inputs and inputs[input_name]
end

function WarpController:_weapon_can_vent(template)
	if not template then
		return false
	end

	local actions = template.actions

	return actions and actions.action_vent ~= nil
		or self:_is_force_staff(template)
		or template_name(template) == "psyker_smite"
		or template_name(template) == "psyker_chain_lightning"
end

function WarpController:_set_phase(phase, committed_action)
	self._phase = phase
	self._committed_action = committed_action
end

function WarpController:set_ability_controller(controller)
	self._ability_controller = controller
end

function WarpController:quell_thresholds(protected)
	local settings = self._mod.settings
	local start = (settings.warp_start_percent or 100) / 100
    local ability=self._ability_controller
    if not protected and ability and ability.available_for_peril and ability:available_for_peril() then start=0.99 end
	local stop = math.min((settings.warp_stop_percent or 97) / 100, start - 0.01)
	-- Effective override only: never write saved settings from the input path.
	if protected == nil then
		protected = self:overload_protection_active()
	end
	return protected and FULL_PERIL or start, math.max(0, stop)
end

function WarpController:_update_phase()
	local peril = self:warp_percentage()
	local warp_state = self:warp_state()
	local full_peril = peril >= FULL_PERIL - FULL_PERIL_EPSILON
	local protected = self:overload_protection_active()
	local start, stop = self:quell_thresholds(protected)
	if warp_state == "exploding" then
		-- Native can_vent rejects this state. Only the game/accepted ability
		-- can recover it; repeatedly holding reload is not a rescue.
		self:_set_phase("overloaded", nil)
		return self._phase, peril, full_peril
	end
	local emergency = protected and self:emergency_due()
	if emergency then start = math.min(start, peril) end
	if protected and self._ability_controller and self._ability_controller.observe_protection then
		self._ability_controller:observe_protection()
	end
	if emergency and self._ability_controller and self._ability_controller.renewal_in_flight
		and self._ability_controller:renewal_in_flight() then
		self:_set_phase("scriers",nil)
		return self._phase,peril,false
	end
	if protected and not emergency then
		self:_set_phase("scriers", nil)

		return self._phase, self:warp_percentage(), false
	end

	-- A cast begun under Scrier is not proof of safety after native protection
	-- expires. Re-enter normal recovery before accepting continuation at 100%.
	if self._phase == "scriers" and peril >= start - FULL_PERIL_EPSILON then
		self:_set_phase("quell_pending", nil)
	end

	local recovering = self._phase == "quell_pending" or self._phase == "quelling" or self._phase == "ability_wait"
	if
        not emergency
        and (recovering and peril > stop or peril >= start - FULL_PERIL_EPSILON)
		and self._ability_controller
		and self._ability_controller:should_defer_quell()
	then
		self:_set_phase("ability_wait", nil)
		return self._phase, peril, full_peril
	end

	if recovering then
		if peril <= stop then
			self:_set_phase("idle", nil)
		else
			self:_set_phase("quelling", nil)
		end

		return self._phase, peril, full_peril
	end

	local committed = warp_state == "increasing" and self:warp_starting_percentage() < FULL_PERIL - FULL_PERIL_EPSILON

	if peril >= start - FULL_PERIL_EPSILON then
		self:_set_phase("quell_pending", nil)
	elseif committed then
		-- Preserve native charge stages below the configured start threshold.
		-- At the threshold, explicit quelling takes priority over continuation.
		self:_set_phase("committed", self:current_action_name())
	else
		self:_set_phase("idle", nil)
	end

	return self._phase, peril, full_peril
end

function WarpController:phase()
	return self._phase
end

function WarpController:can_generate_peril()
	if not self._mod:is_operational() or not self._mod.settings.warp_enabled then
		self:_set_phase("idle", nil)

		return true
	end

	local phase = self:_update_phase()

	return phase == "idle" or phase == "committed" or phase == "scriers"
end

function WarpController:is_managed_input(input_name)
	return MANAGED_INPUTS[input_name] == true
end

function WarpController:override_input(input_name, chained_value, physical_value, allow_physical_restore)
	if not self._mod:is_operational() or not self._mod.settings.warp_enabled then
		self:_set_phase("idle", nil)

		return nil
	end

	if not self:is_managed_input(input_name) or gameplay_time() <= 0 then
		return nil
	end

	local player_unit = self:_refresh_player()

	if not unit_is_alive(player_unit) then
		self:_set_phase("idle", nil)

		return nil
	end

	local template = self:current_template()
	local peril_input = self:input_generates_peril(input_name, template)
	local phase = self:_update_phase()

	if phase == "scriers" then
        if allow_physical_restore~=false and peril_input and not chained_value and physical_value == true then
			return true
		end

		return nil
	end

	if peril_input then
		if phase == "quell_pending" or phase == "quelling" or phase == "overloaded" or phase == "ability_wait" then
			return false
		end

		-- A later-loaded automation mod may have replaced a legitimate physical
		-- input with false at its own conservative Peril threshold. Restore only
		-- the real player input while this controller still considers it safe.
        if allow_physical_restore~=false and physical_value == true and not chained_value then
			return true
		end
	end

	if (phase == "quell_pending" or phase == "quelling") and self:_weapon_can_vent(template) then
		if input_name == "weapon_reload" or input_name == "weapon_reload_hold" then
			return true
		end
	end

	return nil
end

function WarpController:safe_override_input(input_name, chained_value, physical_value, allow_physical_restore)
    local diagnostics = self._mod.diagnostics
    if diagnostics:retrying("warp") then self:clear() end
    local ok, result = diagnostics:call("warp", self.override_input, self, input_name, chained_value, physical_value,allow_physical_restore)
    if ok then self._faulted = false; return result end
    self._faulted = true
    self:_set_phase("idle", nil)
    return nil
end

return WarpController
