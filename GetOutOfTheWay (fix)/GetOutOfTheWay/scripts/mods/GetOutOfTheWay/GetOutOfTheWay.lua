local mod = get_mod("GetOutOfTheWay")

local DEFAULT_NODE_NAME = "j_spine"
local SUPPORT_ITEM_CHECK_INTERVAL = 0.25

local RESCUE_STATES = {
	hogtied = true,
	knocked_down = true,
	ledge_hanging = true,
	netted = true,
}

local SUPPORT_ITEM_TEMPLATES = {
	ammo_cache_pocketable = true,
	medical_crate_pocketable = true,
	syringe_ability_boost_pocketable = true,
	syringe_corruption_pocketable = true,
	syringe_power_boost_pocketable = true,
	syringe_speed_boost_pocketable = true,
}

local fade_profiles = {}
local rescue_visibility_active = {}
local support_item_visibility_active = false
local support_item_check_timer = 0
local fade_system_instance

local function clear_fade_state()
	fade_profiles = {}
	rescue_visibility_active = {}
	support_item_visibility_active = false
	support_item_check_timer = 0
	fade_system_instance = nil
end

local function get_local_player_unit()
	local player_manager = Managers and Managers.player
	local player = player_manager and player_manager:local_player_safe(1)

	return player and player.player_unit
end

local function should_override_fade(owner, unit, breed_name, local_player_unit)
	if unit == local_player_unit then
		return mod:get("prevent_own_player_fade")
	end

	if not owner then
		return false
	end

	if owner.player_unit == unit then
		return not mod:get("only_ogryn") or breed_name == "ogryn"
	end

	if breed_name == "companion_dog" then
		if owner.player_unit == local_player_unit then
			return mod:get("apply_to_my_cyber_mastiff")
		end

		if mod:get("only_ogryn") then
			return false
		end

		return mod:get("apply_to_cyber_mastiff")
	end

	if breed_name == "companion_servo_skull" then
		if owner.player_unit == local_player_unit then
			return mod:get("apply_to_my_servo_skull")
		end

		if mod:get("only_ogryn") then
			return false
		end

		return mod:get("apply_to_servo_skull")
	end

	return false
end

local function replace_fade_registration(unit, profile)
	local native_fade_system = fade_system_instance and fade_system_instance._fade_system
	local registered_units = fade_system_instance and fade_system_instance._unit_to_extension_map

	if not native_fade_system
		or not unit
		or (ALIVE and not ALIVE[unit])
		or not registered_units
		or not registered_units[unit] then
		return false
	end

	local profiles = fade_profiles[unit]
	local applied = profiles and profiles.applied

	if applied
		and applied.min_distance == profile.min_distance
		and applied.max_distance == profile.max_distance
		and applied.max_height_difference == profile.max_height_difference
		and applied.node_name == profile.node_name then
		return true
	end

	Fade.unregister_unit(native_fade_system, unit)

	if profiles then
		profiles.applied = nil
	end

	Fade.register_unit(
		native_fade_system,
		unit,
		profile.min_distance,
		profile.max_distance,
		profile.max_height_difference,
		profile.node_name
	)

	if profiles then
		profiles.applied = profile
	end

	return true
end

local function apply_player_fade_profile(unit)
	local profiles = fade_profiles[unit]

	if not profiles or not profiles.is_player then
		return false
	end

	local use_official_profile = profiles.is_local_player
		and not mod:get("prevent_own_player_fade")
		or profiles.is_remote_player
		and (mod:get("keep_allies_visible_while_holding_support_items")
			and support_item_visibility_active
			or rescue_visibility_active[unit] == true)
	local profile = use_official_profile and profiles.official or profiles.normal

	return replace_fade_registration(unit, profile)
end

mod.on_setting_changed = function(setting_id)
	if setting_id == "prevent_own_player_fade" then
		apply_player_fade_profile(get_local_player_unit())
	end
end

mod.on_settings_reset = function()
	mod.on_setting_changed("prevent_own_player_fade")
end

local function set_rescue_visibility(unit, visible)
	local profiles = fade_profiles[unit]
	local is_active = rescue_visibility_active[unit] == true

	if not profiles or is_active == visible then
		return
	end

	if visible and not mod:get("keep_rescue_targets_visible") then
		return
	end

	local previous_state = rescue_visibility_active[unit]

	rescue_visibility_active[unit] = visible or nil

	if not apply_player_fade_profile(unit) then
		rescue_visibility_active[unit] = previous_state
	end
end

local function is_holding_support_item()
	if not mod:get("keep_allies_visible_while_holding_support_items") then
		return false
	end

	local player_unit = get_local_player_unit()

	if not player_unit or ALIVE and not ALIVE[player_unit] then
		return false
	end

	local unit_data_extension = ScriptUnit.has_extension(player_unit, "unit_data_system")
	local inventory = unit_data_extension
		and unit_data_extension.read_component
		and unit_data_extension:read_component("inventory")
	local wielded_slot = inventory and inventory.wielded_slot

	if wielded_slot ~= "slot_pocketable" and wielded_slot ~= "slot_pocketable_small" then
		return false
	end

	local visual_loadout_extension = ScriptUnit.has_extension(player_unit, "visual_loadout_system")
	local weapon_template = visual_loadout_extension
		and visual_loadout_extension:weapon_template_from_slot(wielded_slot)

	return weapon_template and SUPPORT_ITEM_TEMPLATES[weapon_template.name] == true or false
end

mod.update = function(dt)
	if not fade_system_instance then
		return
	end

	support_item_check_timer = support_item_check_timer + dt

	if support_item_check_timer < SUPPORT_ITEM_CHECK_INTERVAL then
		return
	end

	support_item_check_timer = 0

	local active = is_holding_support_item()
	local support_changed = active ~= support_item_visibility_active
	support_item_visibility_active = active
	local rescue_enabled = mod:get("keep_rescue_targets_visible")

	for unit, profiles in pairs(fade_profiles) do
		if profiles.is_remote_player then
			local character_state = profiles.character_state
			local rescue_active = rescue_enabled
				and character_state
				and RESCUE_STATES[character_state.state_name] == true
				or false

			if rescue_active ~= (rescue_visibility_active[unit] == true) then
				set_rescue_visibility(unit, rescue_active)
			elseif support_changed then
				apply_player_fade_profile(unit)
			end
		end
	end
end

mod:hook(CLASS.FadeSystem, "on_add_extension", function(func, self, world, unit, extension_name)
	local state = Managers.state
	local player_unit_spawn = state and state.player_unit_spawn
	local owner = player_unit_spawn and player_unit_spawn:owner(unit)
	local local_player_unit = get_local_player_unit()
	local is_local_player = unit == local_player_unit

	if not owner and not is_local_player then
		return func(self, world, unit, extension_name)
	end

	local unit_data_extension = ScriptUnit.has_extension(unit, "unit_data_system")
	local breed = unit_data_extension and unit_data_extension:breed()
	local fade = breed and breed.fade
	local breed_name = breed and breed.name
	local override_fade = fade
		and should_override_fade(owner, unit, breed_name, local_player_unit)
	local track_fade = fade and (override_fade or is_local_player)
	local registered_min_distance = override_fade
		and (is_local_player and 0 or mod:get("min_distance") or fade.min_distance)
	local registered_max_distance = override_fade
		and (is_local_player and 0
			or math.max(registered_min_distance, mod:get("max_distance") or fade.max_distance))
	local registered_max_height_difference = override_fade
		and (is_local_player and 0
			or math.max(registered_min_distance, mod:get("max_height_difference") or fade.max_height_difference))
	local registered_node_name = fade and fade.node_name or DEFAULT_NODE_NAME
	local official_profile = track_fade and {
		min_distance = fade.min_distance,
		max_distance = fade.max_distance,
		max_height_difference = fade.max_height_difference,
		node_name = registered_node_name,
	}
	local extension

	if override_fade then
		local old_min_distance = fade.min_distance
		local old_max_distance = fade.max_distance
		local old_max_height_difference = fade.max_height_difference

		fade.min_distance = registered_min_distance
		fade.max_distance = registered_max_distance
		fade.max_height_difference = registered_max_height_difference

		local success, extension_or_error = xpcall(
			func,
			debug.traceback,
			self,
			world,
			unit,
			extension_name
		)

		fade.min_distance = old_min_distance
		fade.max_distance = old_max_distance
		fade.max_height_difference = old_max_height_difference

		if not success then
			error(extension_or_error, 0)
		end

		extension = extension_or_error
	else
		extension = func(self, world, unit, extension_name)
	end

	if fade_system_instance and fade_system_instance ~= self then
		clear_fade_state()
	end

	fade_system_instance = self

	if track_fade then
		local is_remote_player = not is_local_player
			and owner
			and owner.player_unit == unit
			or false
		local is_player = is_local_player or is_remote_player

		fade_profiles[unit] = {
			normal = {
				min_distance = is_local_player and 0 or registered_min_distance,
				max_distance = is_local_player and 0 or registered_max_distance,
				max_height_difference = is_local_player and 0 or registered_max_height_difference,
				node_name = registered_node_name,
			},
			official = official_profile,
			is_player = is_player,
			is_local_player = is_local_player,
			is_remote_player = is_remote_player,
		}

		fade_profiles[unit].applied = override_fade
			and fade_profiles[unit].normal
			or fade_profiles[unit].official

		if is_remote_player then
			local character_state = unit_data_extension
				and unit_data_extension.read_component
				and unit_data_extension:read_component("character_state")

			fade_profiles[unit].character_state = character_state

			if character_state and RESCUE_STATES[character_state.state_name] then
				set_rescue_visibility(unit, true)
			end

			if support_item_visibility_active and rescue_visibility_active[unit] ~= true then
				apply_player_fade_profile(unit)
			end
		end
	end

	return extension
end)

mod:hook_safe(CLASS.FadeSystem, "on_remove_extension", function(self, unit, extension_name)
	fade_profiles[unit] = nil
	rescue_visibility_active[unit] = nil
end)

mod:hook_safe(CLASS.FadeSystem, "destroy", function(self)
	if fade_system_instance == self then
		clear_fade_state()
	end
end)

mod.on_unload = function(exit_game)
	if not exit_game then
		for unit, profiles in pairs(fade_profiles) do
			replace_fade_registration(unit, profiles.official)
		end
	end

	clear_fade_state()
end
