-- Author: ImperialSkoom

local mod = get_mod("OpeningSalvo")

local Managers = Managers
local ScriptUnit = ScriptUnit

local PRIMARY_FIRE_INPUTS = {
	action_one_hold = true,
	action_one_pressed = true,
}

local OPENING_SALVO_BUFF_NAME = "power_bonus_on_first_shot"

local player_weapon_extension = nil
local setting_enabled = true

local function refresh_enabled_setting()
	local stored_value = mod:get("enable_salvo_gate")

	setting_enabled = stored_value == nil and true or stored_value

	return setting_enabled
end

local function local_player()
	local player_manager = Managers and Managers.player

	return player_manager and player_manager:local_player_safe(1)
end

local function local_player_unit()
	local player = local_player()

	return player and player.player_unit
end

local function ui_using_input()
	return Managers and Managers.ui and Managers.ui.using_input and Managers.ui:using_input() or false
end

local function raw_input_value(input_service, action_name)
	local action_rule = input_service and input_service._actions and input_service._actions[action_name]

	if not action_rule then
		return nil
	end

	if action_rule.filter then
		return action_rule.eval_func(action_rule.eval_obj, action_rule.eval_param)
	end

	local value = action_rule.default_func()
	local action_type = action_rule.type
	local action_type_data = InputService and InputService.ACTION_TYPES and InputService.ACTION_TYPES[action_type]
	local combiner = action_type_data and action_type_data.combine_func

	if not combiner then
		return value
	end

	for _, callback in ipairs(action_rule.callbacks or {}) do
		value = combiner(value, callback())
	end

	return value
end

local function refresh_weapon_extension()
	local player_unit = local_player_unit()

	if not player_unit then
		player_weapon_extension = nil

		return nil
	end

	if not player_weapon_extension or player_weapon_extension._unit ~= player_unit then
		player_weapon_extension = ScriptUnit.has_extension(player_unit, "weapon_system")
	end

	return player_weapon_extension
end

local function buff_template_and_context(buff_instance)
	if not buff_instance then
		return nil, nil
	end

	local template = type(buff_instance.template) == "function" and buff_instance:template() or buff_instance._template
	local context = type(buff_instance.template_context) == "function" and buff_instance:template_context() or buff_instance._template_context

	return template, context
end

local function wielded_weapon_has_opening_salvo(weapon_extension, slot_name)
	local buff_extension = weapon_extension and weapon_extension._buff_extension
	local buffs = buff_extension and buff_extension._buffs

	if not buffs then
		return false
	end

	for _, buff_instance in pairs(buffs) do
		local template, context = buff_template_and_context(buff_instance)
		local template_name = template and template.name
		local item_slot_name = context and context.item_slot_name

		if item_slot_name == slot_name
			and template_name
			and string.find(template_name, OPENING_SALVO_BUFF_NAME, 1, true) then
			return true
		end
	end

	return false
end

local function opening_salvo_ready()
	local weapon_extension = refresh_weapon_extension()
	local inventory_component = weapon_extension and weapon_extension._inventory_component

	if not inventory_component or inventory_component.wielded_slot ~= "slot_secondary" then
		return nil
	end

	if not wielded_weapon_has_opening_salvo(weapon_extension, inventory_component.wielded_slot) then
		return nil
	end

	local player_unit = local_player_unit()
	local unit_data_extension = player_unit and ScriptUnit.has_extension(player_unit, "unit_data_system")
	local shooting_status = unit_data_extension and unit_data_extension:read_component("shooting_status")

	if not shooting_status then
		return nil
	end

	return shooting_status.num_shots == 0
end

local function should_control_input(input_service, action_name)
	return input_service.type == "Ingame"
		and PRIMARY_FIRE_INPUTS[action_name]
		and mod:is_enabled()
		and setting_enabled
		and not ui_using_input()
end

local function input_hook(func, self, action_name)
	local original_value = func(self, action_name)

	if not should_control_input(self, action_name) then
		return original_value
	end

	local ok, held = pcall(raw_input_value, self, "action_one_hold")

	if not ok or not held then
		return original_value
	end

	local ready_ok, ready = pcall(opening_salvo_ready)

	if not ready_ok or ready == nil then
		return original_value
	end

	-- Return both pressed and held while ready. This lets semi-automatic weapons
	-- receive a fresh trigger press without requiring the player to release the
	-- physical button between native Opening Salvo recovery windows.
	return ready
end

mod:hook_safe(CLASS.PlayerUnitWeaponExtension, "on_slot_wielded", function(self)
	local player = local_player()

	if player and self._player == player then
		player_weapon_extension = self
	end
end)

mod:hook_safe(CLASS.PlayerUnitWeaponExtension, "fixed_update", function(self, unit)
	if unit == local_player_unit() then
		player_weapon_extension = self
	end
end)

mod:hook(CLASS.InputService, "_get", input_hook)
mod:hook(CLASS.InputService, "_get_simulate", input_hook)

mod.on_setting_changed = function(setting_id)
	if setting_id == "enable_salvo_gate" then
		refresh_enabled_setting()
	end
end

mod.on_enabled = function()
	refresh_enabled_setting()
end

mod.on_disabled = function()
	player_weapon_extension = nil
end

mod.on_game_state_changed = function()
	player_weapon_extension = nil
end

mod.on_unload = function()
	player_weapon_extension = nil
end

refresh_enabled_setting()
