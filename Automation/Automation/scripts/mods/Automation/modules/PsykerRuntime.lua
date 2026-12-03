local mod = get_mod("Automation")

local Targeting = mod:io_dofile("Automation/scripts/mods/Automation/modules/Targeting")
local WarpController = mod:io_dofile("Automation/scripts/mods/Automation/modules/WarpController")
local TemplateTuning = mod:io_dofile("Automation/scripts/mods/Automation/modules/TemplateTuning")
local SmiteTargetMerger =
	mod:io_dofile("Automation/scripts/mods/Automation/modules/SmiteTargetMerger")
local SmiteSpatialSelector =
	mod:io_dofile("Automation/scripts/mods/Automation/modules/SmiteSpatialSelector")
local WarpAbilityController =
	mod:io_dofile("Automation/scripts/mods/Automation/modules/WarpAbilityController")
local BrainController = mod:io_dofile("Automation/scripts/mods/Automation/modules/BrainController")

local smite_spatial_selector = SmiteSpatialSelector:new()
local targeting = Targeting:new(mod, smite_spatial_selector)
local warp = WarpController:new(mod)
local warp_ability = WarpAbilityController:new(mod, warp)
warp:set_ability_controller(warp_ability)
local tuning = TemplateTuning:new(mod)
local smite_targets = SmiteTargetMerger:new(targeting)
local brain = BrainController:new(mod, targeting, warp)
local hooked_classes = setmetatable({}, { __mode = "k" })


local BRAIN_TARGET_RANGE = 100
local BRAIN_SCAN_INTERVAL = 0.08
local BRAIN_REPEAT_DELAY = 0.25
local SMITE_SCAN_INTERVAL = 0.06
local SOULBLAZE_STACKS = 8

local function clamp(value, minimum, maximum)
	return math.max(minimum, math.min(maximum, value))
end

local function number_setting(setting_id, fallback, minimum, maximum)
	local value = tonumber(mod:get(setting_id)) or fallback
	if value ~= value then
		value = fallback
	end

	return clamp(value, minimum, maximum)
end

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

local function ui_has_input()
	local ui_manager = Managers and Managers.ui
	if not ui_manager or type(ui_manager.using_input) ~= "function" then
		return false
	end
	local ok, active = pcall(ui_manager.using_input, ui_manager)
	return not ok or active == true
end

local function guarded_call(feature_name, callback, ...)
    local ok, result = mod.diagnostics:call(feature_name, callback, ...)
    if ok then return result end
    return nil
end
local function reset_feature_faults() tuning:reset_faults() end

local function reset_runtime()
	targeting:clear()
	warp:clear()
	warp_ability:clear()
	smite_targets:clear()
	brain:clear()
	reset_feature_faults()
end

local function refresh_settings()
	mod.settings = mod.settings or {}
	local settings = mod.settings

	settings.master_enabled = mod:get("master_enabled") ~= false
	settings.smite_enabled = true
	settings.smite_radius = 20
	settings.smite_jumps = 8
	settings.smite_scan_interval = SMITE_SCAN_INTERVAL
	settings.warp_enabled = mod:get("warp_enabled") ~= false
	settings.warp_abilities_enabled = mod:get("warp_abilities_enabled") == true
	settings.warp_start_percent = number_setting("warp_start_percent", 95, 1, 100)
	settings.warp_stop_percent = number_setting("warp_stop_percent", 60, 0, 99)
	settings.warp_scriers_enabled = true
	settings.warp_scriers_percent = 99
	settings.warp_shriek_enabled = true
	settings.warp_shriek_percent = 99
	settings.warp_emergency_seconds = 2
	settings.brain_enabled = true
	settings.brain_range = BRAIN_TARGET_RANGE
	settings.brain_scan_interval = BRAIN_SCAN_INTERVAL
	settings.brain_repeat_delay = BRAIN_REPEAT_DELAY
	settings.soulblaze_enabled = true
	settings.soulblaze_radius = 12
	settings.soulblaze_stacks = SOULBLAZE_STACKS
	settings.soulblaze_targets = 12

	tuning:apply_smite()
	tuning:apply_soulblaze()
end

local function is_local_player_unit(player_unit)
	return player_unit and player_unit == warp:player_unit()
end

local function update_smite_targets(action_module)
	if
		not mod:is_operational()
		or not mod.settings.smite_enabled
		or not is_local_player_unit(action_module._player_unit)
	then
		return
	end

	local component = action_module._component

	if not component then
		return
	end
	local unit_data = warp:unit_data_extension()
	if unit_data and unit_data.is_resimulating then
		return
	end

	local smart_targeting = ScriptUnit.has_extension(action_module._player_unit, "smart_targeting_system")
	if not smart_targeting then
		return
	end
	local units, count = targeting:smite_targets(
		action_module._player_unit,
		smart_targeting,
		mod.settings.smite_radius,
		mod.settings.smite_scan_interval
	)

	smite_targets:merge(action_module._player_unit, component, units, count, mod.settings.smite_radius, smart_targeting)
end

local function update_brain_target(action_module)
	if
		not mod:is_operational()
		or not mod.settings.brain_enabled
		or not is_local_player_unit(action_module._player_unit)
		or not action_module._component
	then
		return
	end
	local unit_data = action_module._unit_data_extension or warp:unit_data_extension()
	if unit_data and unit_data.is_resimulating then
		return
	end

	brain:update_target(action_module)
end

local function brain_input_override(input_name, chained_value)
	return brain:override_input(input_name, chained_value, ui_has_input())
end

mod:hook_require(
	"scripts/extension_systems/weapon/actions/modules/chain_lightning_targeting_action_module",
	function(ChainLightningTargetingActionModule)
		if hooked_classes[ChainLightningTargetingActionModule] then
			return
		end

		hooked_classes[ChainLightningTargetingActionModule] = true
		mod:hook_safe(ChainLightningTargetingActionModule, "fixed_update", function(self)
			guarded_call("choque_em_area", update_smite_targets, self)
		end)
	end
)

mod:hook_require(
	"scripts/extension_systems/weapon/actions/modules/psyker_smite_targeting_action_module",
	function(PsykerSmiteTargetingActionModule)
		if hooked_classes[PsykerSmiteTargetingActionModule] then
			return
		end

		hooked_classes[PsykerSmiteTargetingActionModule] = true
		mod:hook_safe(PsykerSmiteTargetingActionModule, "fixed_update", function(self)
			guarded_call("ruptura_cerebral", update_brain_target, self)
		end)
	end
)

mod:hook_require("scripts/settings/equipment/weapon_templates/grenades/psyker_chain_lightning", function(template)
	guarded_call("configuracao_choque", tuning.register_smite_template, tuning, template)
end)

mod:hook_require("scripts/settings/talent/talent_settings_psyker", function(settings)
	guarded_call("configuracao_chama", tuning.register_talent_settings, tuning, settings)
end)

mod:hook_require("scripts/settings/buff/weapon_buff_templates", function(templates)
	guarded_call("gancho_chama", tuning.register_weapon_buffs, tuning, templates)
end)

local runtime = {warp = warp, soulblaze_stats = tuning.soulblaze_stats}
function runtime.refresh() refresh_settings() end
function runtime.clear() reset_runtime() end
function runtime.restore() tuning:restore() end
function runtime.input(input_name, value, physical_value, allow_physical_restore)
    if warp_ability:is_managed_input(input_name) then
        return warp_ability:safe_override_input(input_name, value, physical_value)
    end
    if warp:is_managed_input(input_name) then
        local override = warp:safe_override_input(input_name, value, physical_value,allow_physical_restore)
        if override ~= nil then return override end
    end
    if input_name == "action_one_hold" then
        return guarded_call("brain_input", brain_input_override, input_name, value)
    end
    return nil
end
return runtime
