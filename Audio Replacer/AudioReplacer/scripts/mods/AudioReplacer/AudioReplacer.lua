local mod = get_mod("AudioReplacer")
local SimpleAudio

local AttackingUnitResolver = require("scripts/utilities/attack/attacking_unit_resolver")

local enemy_sound_replacements = mod:io_dofile("AudioReplacer/scripts/mods/AudioReplacer/tables/sound_replacements")
local override_paths = mod:io_dofile("AudioReplacer/scripts/mods/AudioReplacer/tables/override_paths")
local options_categories = mod:io_dofile("AudioReplacer/scripts/mods/AudioReplacer/tables/options_categories")
local VOLUME_OVERRIDE = mod:io_dofile("AudioReplacer/scripts/mods/AudioReplacer/tables/volume_overrides")

local enemy_wwise_path = "wwise/events/minions/"

local enemies = {
	"cultist_mutant",
	"chaos_hound",
	"player",
	"renegade_netgunner",
	"pox_bomber",
	"renegade_radio_operator",
	"adamant_dog",
	"chaos_ogryn_gunner",
	"renegade_plasma_gunner",
	"renegade_grenadier",
	--"cultist_flamer"
}

local ongoing_sounds = {}

-- This is for long playing sounds you want interrupted by another.
-- <The interrupting sound> = "<the sound to be interrupted>"
-- In this case the rage_stop is interrupting the rage_start
local ongoing_sound_replacements = {
	play_player_ability_broker_rage_stop = "play_player_ability_broker_rage_start",
	play_player_ability_broker_focus_stop = "play_player_ability_broker_focus_start",
	play_syringe_broker_stop = "play_syringe_broker_start",
	play_player_ability_veteran_killshot_stance_off = "play_player_ability_veteran_killshot_stance_on",
	play_zealot_ability_invisible_off = "play_zealot_ability_invisible_on",
	stop_ability_active_cryptic_precision_stance = "play_ability_active_cryptic_precision_stance",
}

local suppressed_events = {}
local SUPPRESSED_EVENT_TTL = 300 -- seconds before a suppressed event entry is considered stale

local unit_alive = Unit.alive
local unit_world_position = Unit.world_position
local vector3_distance = Vector3.distance

local source_lookup = {}
mod.SOURCE_ID_TO_UNIT_LOOKUP = source_lookup

-- Loads of player sounds (slides, ability activations, stance loops) get fired off with no source attached at all, so we keep an eye on which unit is making a sound while the game is busy with it.
local sound_owner_unit

-- Check unit is alive
local function detect_alive(unit)
	if not unit or not HEALTH_ALIVE[unit] then
		return false
	end

	return unit_alive(unit)
end

-- Return position and rotation of the player.
-- Takes into account the rotation and position of the camera
-- More accurate for first person. Nil if theres no camera up yet.
local function player_position_rotation()
	local local_player = Managers.player and Managers.player:local_player_safe(1)

	if not local_player or not Managers.state.camera then
		return nil
	end

	local listener_pose = Managers.state.camera:listener_pose(local_player.viewport_name)
	if not listener_pose then
		return nil
	end

	return Matrix4x4.translation(listener_pose), Matrix4x4.rotation(listener_pose)
end

-- Return absolute vector3 position of the player
-- Just the world position of the player unit, less accurate than above
local function get_player_position()
	local local_player = Managers.player and Managers.player:local_player(1)
	if not local_player then
		return nil
	end

	local player_unit = local_player.player_unit
	if not detect_alive(player_unit) then
		return nil
	end

	local ok, world_position = pcall(unit_world_position, player_unit, 1)
	return ok and world_position or nil
end

-- Return the absolute vector3 position of a unit or a raw position
local function get_position(pos_or_unit, node_index)
	-- No position found at all
	if type(pos_or_unit) ~= "userdata" then
		return nil, "no position"
	end

	-- Is a position, so just return itself.
	if pcall(vector3_distance, pos_or_unit, pos_or_unit) then
		return pos_or_unit, "position"
	end

	-- Not a position, so it should be a unit.
	local ok, world_position = pcall(unit_world_position, pos_or_unit, node_index or 1)
	if not ok then
		return nil, "bad unit"
	end

	return world_position, world_position and "unit" or "dead unit"
end

local function resolve_position(position_or_unit_or_id, optional_owner_unit)
	local pos, resolved_from

	if type(position_or_unit_or_id) ~= "number" then
		pos, resolved_from = get_position(position_or_unit_or_id)
	else
		local source = source_lookup[position_or_unit_or_id]

		if source then
			pos, resolved_from = get_position(source.target, source.node)
		else
			resolved_from = "unknown source"
		end
	end

	if pos or not optional_owner_unit then
		return pos, resolved_from
	end

	-- Nothing to go on, so drop it on whoever was making the noise rather than in our own ears
	local owner_pos = get_position(optional_owner_unit)

	if owner_pos then
		return owner_pos, "sound owner"
	end

	return nil, resolved_from
end

-- Return the player from a unit object
local function player_from_unit(unit)
	local player_unit_spawn = Managers.state and Managers.state.player_unit_spawn
	return player_unit_spawn and unit and player_unit_spawn:owner(unit) or nil
end

-- Return the player object the passed unit belongs to
local function resolved_player(unit)
	if not detect_alive(unit) then
		return nil
	end

	local resolved_unit = AttackingUnitResolver.resolve(unit)
	if resolved_unit and detect_alive(resolved_unit) then
		local resolved_player = player_from_unit(resolved_unit)

		if resolved_player then
			return resolved_player
		end
	end

	local resolved_player = player_from_unit(unit)
	if resolved_player then
		return resolved_player
	end
	return nil
end

-- NEW: Distance volume tuning...
-- Volume used to fall off on a straight line down to nothing at max_distance, which doesn't really sound natural at all...
-- Reworked to use a db calculation, so the end result should mean sounds sound more natural at distances.
local full_volume_distance = 8 -- The close-cutoff range, so anything under this value is at max volume (in meters)
local silent_distance = 100 -- The far-cutoff range. This is the REAL max_distance.
local falloff_db = 25 -- How quick the sound gets quiter.

-- Grab the value of the volume slider...
-- Read from settings (0-150%) and convert to 0-1.5.
local function get_master_volume()
	local v = mod:get("master_volume")
	if v == nil then
		return 1 -- if for some reason the setting can't be grabbed, play at full volume :)
	end
	v = tonumber(v) or 80
	if v < 0 then
		v = 0
	end
	if v > 150 then
		v = 150
	end
	return v / 100
end

local min_distance = 0 -- The minimum distance at which the sound can be heard
local max_distance = 10000 -- The maximum distance at which the sound can be heard (Should be kept at 10000, to adjust the REAL volume distance, adjust "silent_distance" above :))
local flat_distance = 2 -- Any closer than this and the sound plays flat instead of in 3d

-- Overall loudness for a sound at the given distance.
local distance_volume = function(distance)
	local mv = get_master_volume()

	if not distance then
		return mv
	end

	if distance >= silent_distance then
		return 0
	end

	if distance <= full_volume_distance then
		return mv
	end

	local ratio = (distance - full_volume_distance) / (silent_distance - full_volume_distance)

	return mv * (10 ^ (-falloff_db * ratio / 20))
end

local get_sound = function(sound_table)
	local random_sound = sound_table[math.random(1, #sound_table)]
	return random_sound
end

-- Stops any active audio replacer sounds. 
mod.stop_all_sounds = function()
	local simple_audio = SimpleAudio or get_mod("SimpleAudio")

	if not simple_audio then
		return 0
	end

	local stopped_count = 0

	for source_file, play_id in pairs(ongoing_sounds) do
		ongoing_sounds[source_file] = nil

		if play_id then
			local stopped, stop_error = simple_audio.stop_file(play_id)

			if not stopped then
				mod:echo(string.format("failed to stop %s: %s", source_file, tostring(stop_error)))
			else
				stopped_count = stopped_count + 1
			end
		end
	end

	return stopped_count
end

local replace_audio = function(sound_table, position_or_unit_or_id, source_file, sound_name, optional_owner_unit)
	local sound = get_sound(sound_table)

	if not sound then
		return
	end

	local pos, resolved_from = resolve_position(position_or_unit_or_id, optional_owner_unit)

	-- one sound cutting off another
	local interrupted_source = ongoing_sound_replacements[source_file]
	local interrupted_sound = interrupted_source and ongoing_sounds[interrupted_source]
	if interrupted_sound then
		SimpleAudio.stop_file(interrupted_sound)
		ongoing_sounds[interrupted_source] = nil
	end

	local volume = VOLUME_OVERRIDE[source_file] or 100
	local pos_string = "nil"

	if pos then
		local tx, ty, tz = Vector3.to_elements(pos)
		pos_string = string.format("(%.2f, %.2f, %.2f)", tx, ty, tz)
	end

	local sound_distance = nil

	if pos then
		local player_pos = (player_position_rotation() or get_player_position())

		if player_pos then
			sound_distance = Vector3.distance(pos, player_pos)

			if sound_distance < flat_distance then
				pos_string = pos_string .. " (flat, too close)"
				pos = nil -- close enough, just play it flat
			end
		end
	end

	-- Now we know how far away it is, calculate the distance volume
	volume = volume * distance_volume(sound_distance)

	-- my debug command, uncomment it to see info about the sounds :)
	--[[
	mod:echo(
		"pos: "
			.. pos_string
			.. " | dist: "
			.. tostring(sound_distance)
			.. " | vol: "
			.. string.format("%.1f", volume)
			.. " | from: "
			.. resolved_from
			.. " | sound_name: "
			.. tostring(sound_name)
			.. " | sound: "
			.. tostring(sound)
	)
	]]

	ongoing_sounds[source_file] = SimpleAudio.play_file(sound, {
		audio_type = "sfx",
		volume = volume,
		on_finished = function() -- SimpleAudio expects the "on_finished" event.
			ongoing_sounds[source_file] = nil
		end,
	}, pos, 0.0, min_distance, max_distance)
end

local CUSTOM_COOLDOWNS = {
	play_ability_zealot_bolstering_prayer = 10,
	play_explosion_grenade_flame = 10,
	play_ability_zealot_maniac_dash_enter = 2,
	play_enemy_radio_operator_stinger = 30,
	play_signal_horde_poxwalkers_2d = 30,
	play_minion_horde_poxwalker_ambush_2d = 30,
	play_enemy_chaos_hound_bite = 10,
	play_force_shield_block = 0.1,
	play_adamant_dog_vce_breath_loop_01 = 3,
	play_adamant_dog_vce_attack_01 = 2,
	play_enemy_mutant_charger_smash_ogryn = 3,
	play_warp_charge_build_up_critical = 5,
	play_psyker_warp_charge_overload_start = 3,
	play_player_ability_adamant_charge = 3,
	play_player_ability_broker_rage_start = 10,
	play_2h_forcesword_ability_charge_1 = 2,
}

local CURRENT_COOLDOWNS = {}

mod.get_time = function()
	local tm = Managers and Managers.time
	local fallback = os.clock() or 0
	if tm then
		if tm:has_timer("gameplay") then
			return tm:time("gameplay") or fallback
		end
		if tm:has_timer("ui") then
			return tm:time("ui") or fallback
		end
		if tm:has_timer("main") then
			return tm:time("main") or fallback
		end
	end
	return fallback
end

-- Turns each "x" in a path into a wildcard and expands the matches,
-- so "weapons/foo_x.opus" becomes every weapons/foo_1.opus, foo_2.opus, etc.
-- Paths without an "x" (and paths with no matches) are passed through untouched.
-- The file paths are relative to the /audio folder...
local function replace_x(sound_group)
	local simple_audio = get_mod("SimpleAudio")
	local expanded = {}

	for i = 1, #sound_group do
		local path = sound_group[i]
		local pattern, wildcards = path:gsub("([^%w])x", "%1*")
		local files = {}

		if simple_audio then
			local ok, matches = pcall(simple_audio.glob, "mods/AudioReplacer/audio/" .. pattern)

			if ok then
				files = matches:list()

				for j = 1, #files do
					files[j] = files[j]:gsub("^" .. "mods/AudioReplacer/audio/", "")
				end
			end
		end

		if #files > 0 then
			for j = 1, #files do
				expanded[#expanded + 1] = files[j]
			end
		else
			if wildcards > 0 then
				mod:echo(string.format("%s matched no files, using it as-is", path))
			end

			expanded[#expanded + 1] = path
		end
	end

	return expanded
end

mod.on_all_mods_loaded = function()
	SimpleAudio = get_mod("SimpleAudio")

	-- Add sounds to our map for non-units (weapons, etc). The third arg is the node the sound hangs off when its a unit, or a rotation when its a plain position.
	mod:hook(WwiseWorld, "make_manual_source", function(func, wwise_world, unit_or_position, node_or_rotation, ...)
		local source_id = func(wwise_world, unit_or_position, node_or_rotation, ...)
		if source_id then
			source_lookup[source_id] = {
				target = unit_or_position,
				node = type(node_or_rotation) == "number" and node_or_rotation or nil,
			}
			return source_id
		end
	end)

	-- Add sounds to our map for Units (grenades, enemies etc)
	mod:hook(WwiseWorld, "make_auto_source", function(func, wwise_world, unit_or_position_or_id, ...)
		local source_id = func(wwise_world, unit_or_position_or_id, ...)
		if source_id then
			source_lookup[source_id] = { target = unit_or_position_or_id }
			return source_id
		end
	end)

	-- Clean up source id mappings when sources are destroyed
	mod:hook(WwiseWorld, "destroy_manual_source", function(func, wwise_world, source_id, ...)
		if source_id then
			source_lookup[source_id] = nil
		end
		return func(wwise_world, source_id, ...)
	end)

	-- Remember the unit that is busy making a sound, so player sounds that arrive with no source can still be pinned to them rather than played flat.
	local function hook_sound_owner(class_name, method_name)
		mod:hook(class_name, method_name, function(func, extension, ...)
			local previous_owner = sound_owner_unit

			sound_owner_unit = extension._unit

			local result = func(extension, ...)

			sound_owner_unit = previous_owner

			return result
		end)
	end

	hook_sound_owner("PlayerUnitFxExtension", "trigger_wwise_event")
	hook_sound_owner("PlayerUnitFxExtension", "_trigger_looping_wwise_sound_start_event")
	hook_sound_owner("BuffExtensionBase", "_start_node_effects")

	for i = 1, #enemies do
		local enemy_name = enemies[i]
		local enabled_setting_name = enemy_name .. "_enabled"

		if mod:get(enabled_setting_name) then
			local sound_replacements = enemy_sound_replacements[enemy_name]

			if sound_replacements then
				for source_file, sound_group in pairs(sound_replacements) do
					local replacement_table = replace_x(sound_group)

					if not options_categories[source_file] or mod:get(options_categories[source_file]) then
						local path = (override_paths[source_file] or enemy_wwise_path or "")

						path = path .. source_file

						SimpleAudio.hook_sound(
							path,
							function(sound_type, sound_name, delta, position_or_unit_or_id, optional_a, optional_b)
								local t = mod.get_time()
								local cooldown = CUSTOM_COOLDOWNS[source_file]
								local owner_unit = enemy_name == "player" and sound_owner_unit or nil

								if cooldown then
									local current_cooldown = CURRENT_COOLDOWNS[source_file]
									if current_cooldown and t < current_cooldown then
										return true
									elseif not current_cooldown then
										CURRENT_COOLDOWNS[source_file] = t + cooldown
									elseif current_cooldown and t >= current_cooldown then
										CURRENT_COOLDOWNS[source_file] = t + cooldown
									end
								end

								if #replacement_table > 0 and (delta == nil or delta > 0.1) then
									replace_audio(
										replacement_table,
										position_or_unit_or_id,
										source_file,
										sound_name,
										owner_unit
									)
									suppressed_events[path] = os.clock()
									return false
								elseif #replacement_table == 0 then
									return false
								end

								return true
							end
						)

						local stop_source_file = source_file:gsub("^play_", "stop_")
						if stop_source_file ~= source_file then
							local stop_path = (override_paths[source_file] or enemy_wwise_path or "")
								.. stop_source_file
							SimpleAudio.hook_sound(stop_path, function()
								local suppressed_at = suppressed_events[path]
								if suppressed_at and (os.clock() - suppressed_at) < SUPPRESSED_EVENT_TTL then
									suppressed_events[path] = nil
									return false
								end
								suppressed_events[path] = nil
								return true
							end)
						end
					end
				end
			end
		end
	end
end
