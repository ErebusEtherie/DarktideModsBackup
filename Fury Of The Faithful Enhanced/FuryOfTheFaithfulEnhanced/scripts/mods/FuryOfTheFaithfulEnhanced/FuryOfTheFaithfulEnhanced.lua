--edit the color_vector variable with custom RGB value, the maax isn't really 255, play with values
--THE default from havoc buff
--{
-- 	0,
-- 	10.75,
-- 	0.005,
-- }
local mod = get_mod("FuryOfTheFaithfulEnhanced")
--local HitZone = require("scripts/utilities/attack/hit_zone")
--local hit_zone_names = HitZone.hit_zone_names
local LagCompensation = require("scripts/utilities/lag_compensation")
local Breed = require("scripts/utilities/breed")

-- Maps each dropdown "value" (must match the option values in FuryOfTheFaithfulEnhanced_data.lua)
-- to the particle package path, plus the material name/parameter to try for recoloring.
-- "outline"/"Color1" is CONFIRMED to work on buff_taunted_1p. For the others it's a guess
-- based on naming (e.g. "enrage_head_outline" strongly implies an "outline" material) - but
-- it's now SAFE to guess, because _spawn_effects checks World.has_particles_material() before
-- calling the setter. That check is the same guard the game's own particle_effect.lua script
-- uses; if the guessed material name doesn't exist on a given effect, we just skip tinting it
-- instead of crashing.
local TARGETING_FX_DATA = {
	buff_taunted_1p = {
		path = "content/fx/particles/enemies/buff_taunted_1p",
		material_name = "outline",
		material_param = "Color1",
	},
	enrage_head_outline = {
		path = "content/fx/particles/enemies/enrage_head_outline",
		material_name = "outline",
		material_param = "Color1",
	},
	precision_stance_target_effect = {
		path = "content/fx/particles/abilities/cryptic/precision_stance_target_effect",
		material_name = "outline",
		material_param = "Color1",
	},
}

local function load_resource(package_id, callback)
	local load_id = 0
	if package_id ~= nil and Application.can_get_resource("package", package_id) then
		load_id = Managers.package:load(package_id, "FuryOfTheFaithfulEnhanced", function()
			if callback then
				callback(package_id)
			end
		end)
	else
		if callback then
			callback(package_id)
		end
	end
	return load_id
end

-- Kept as an upvalue so the mod-options callback (below) can re-apply the FX
-- whenever the player changes the dropdown, not just on first require.
local _ability_template = nil

local function get_current_fx_data()
	local choice = mod:get("targeting_fx_choice") or "buff_taunted_1p"
	return TARGETING_FX_DATA[choice] or TARGETING_FX_DATA.buff_taunted_1p
end

local function get_current_color_vector()
	local r = mod:get("targeting_fx_color_r") or 100
	local g = mod:get("targeting_fx_color_g") or 1
	local b = mod:get("targeting_fx_color_b") or 100
	return Vector3(r, g, b)
end

local function apply_targeting_fx()
	if not _ability_template then
		return
	end

	local fx_data = get_current_fx_data()

	load_resource(fx_data.path, function(resource_name)
		_ability_template.equipped_ability_effect_scripts_tweak_data.targeting_fx.effect_name = resource_name
	end)
end

mod:hook_require("scripts/settings/ability/ability_templates/zealot_dash", function(ability_template)
	_ability_template = ability_template
	apply_targeting_fx()
end)

-- Fired by DMF whenever a mod option changes (dropdown selection included).
mod.on_setting_changed = function(setting_id)
	if setting_id == "targeting_fx_choice" then
		apply_targeting_fx()
	end
end

--local SPAWN_POS = Vector3Box(400, 400, 400)
--local hit_zone_names = HitZone.hit_zone_names
local function get_positions(self, target_unit)
	local target_unit_data_extension = ScriptUnit.extension(target_unit, "unit_data_system")
	local target_unit_breed_name = target_unit_data_extension:breed_name()

	local node = Unit.node(target_unit, "j_head")
	local head_pos = Unit.world_position(target_unit, node)
	local z = 0
	if target_unit_breed_name == "chaos_ogryn_executor" then --raise indicator a bit for crusher head
		z = 0.1
	elseif target_unit_breed_name == "cultist_mutant" then --raise indicator a bit for MUTANT head
		z = 0.1
	elseif target_unit_breed_name == "chaos_plague_ogryn" then --raise indicator a bit for MUTANT head
		z = 0.2
	end
	Vector3.set_z(head_pos, head_pos[3] + z)
	--local hit_zone_name = hit_zone_names.head
	--local target_pos = HitZone.hit_zone_center_of_mass(target_unit, hit_zone_name)
	return head_pos, target_unit_breed_name
end

-- Fodder/Trashmob = anything that is NOT Elite, Special, or Boss.
-- Matches the same breed.tags.elite / breed.tags.special / breed.is_boss fields
-- the base game itself uses (e.g. in damage_calculation.lua, power_level.lua).
local function is_fodder_breed(breed)
	if not breed then
		return false
	end

	local tags = breed.tags
	local is_elite = tags and tags.elite
	local is_special = tags and tags.special
	local is_boss = breed.is_boss

	return not is_elite and not is_special and not is_boss
end

local function is_fodder_unit(unit)
	local unit_data_extension = ScriptUnit.extension(unit, "unit_data_system")
	local breed = unit_data_extension and unit_data_extension:breed()

	return is_fodder_breed(breed)
end

local function should_show_for_target(target_unit)
	local include_trashmobs = mod:get("targeting_include_trashmobs")

	if include_trashmobs == nil then
		include_trashmobs = true
	end

	if include_trashmobs then
		return true
	end

	return not is_fodder_unit(target_unit)
end

mod:hook_origin(CLASS.TargetedDashEffects, "_spawn_effects", function(self)
	local world = self._world
	--local spawn_pos = SPAWN_POS:unbox()
	local targeting_fx = self._targeting_fx
	--local target_node = targeting_fx.target_node or "j_head"

	local lunge_character_state_component = self._lunge_character_state_component
	local target_unit = lunge_character_state_component.lunge_target
	--World.create_particles(world, particle_name, position, rotation, scale,group_id)
	local head_pos, target_unit_breed_name = get_positions(self, target_unit)
	--print(head_pos, target_unit_breed_name)
	local effect_id = World.create_particles(world, targeting_fx.effect_name, head_pos, nil, Vector3(100, 100, 100))
	--0, 	10.75, 	0.005,
	--local color_vector = Vector3(0, 10.75, 0.005)--default havoc green head
	local fx_data = get_current_fx_data()
	if fx_data.material_name and fx_data.material_param and World.has_particles_material(world, effect_id, fx_data.material_name) then
		local color_vector = get_current_color_vector()
		World.set_particles_material_vector3(world, effect_id, fx_data.material_name, fx_data.material_param, color_vector)
	end

	self._targeting_effect_id = effect_id
end)

mod:hook_origin(CLASS.TargetedDashEffects, "update", function(self, unit, dt, t)
	local targeting_fx = self._targeting_fx
	local is_local_unit = self._is_local_unit

	if not is_local_unit or not targeting_fx then
		self:_destroy_effects()

		return
	end

	local lunge_character_state_component = self._lunge_character_state_component
	local target_unit = lunge_character_state_component.lunge_target
	local is_aiming = lunge_character_state_component.is_aiming

	if not target_unit or not is_aiming then
		self:_destroy_effects()

		return
	end

	if not should_show_for_target(target_unit) then
		self:_destroy_effects()

		return
	end

	if not self._targeting_effect_id then
		self:_spawn_effects()
	end
	local head_pos = get_positions(self, target_unit)

	self:_update_effect_positions(head_pos)
end)

-- ============================================================================================
-- Option B: make Fodder/Trashmobs "invisible" to the dash's own lock-on targeting ray, so the
-- dash can lock onto an Elite/Special/Boss standing behind them, instead of always snapping
-- to whichever Fodder unit happens to be in the crosshair's direct line first.
--
-- This is NOT our own targeting code - the ability's lock-on is computed deep in the base
-- game's shared "PrecisionTargetFinder:update_precision_target" function (used for melee
-- weapon aim-assist AND ability lock-on across every class). We can't safely rewrite that
-- function everywhere it's used (it would affect regular melee combat aim-assist for every
-- class), so instead we hook it with :hook() (not :hook_origin()), which gives us the real
-- original function to call through to. For the overwhelming majority of calls (anything
-- that isn't "Zealot actively aiming the dash with trashmob-targeting turned off"), we just
-- call the original untouched. Only in that one specific case do we run our own copy of the
-- function - identical to the original except for one added condition (marked below) that
-- forces Fodder-breed hits to be treated as invalid, letting the ray's hit-scan continue past
-- them to whatever is standing further along the same line.
-- ============================================================================================
local INDEX_POSITION = 1
local INDEX_ACTOR = 4
local EMPTY_TABLE = {}

-- Patch-safe replacement for LagCompensation.rewind_ms. Fatshark removed/renamed that
-- utility in the late-Sept 2026 patch; this uses it when present and otherwise falls back
-- to the same logic it had in 1.12.5 (only rewind when the server targets for a remote unit).
local function get_rewind_ms(self)
	if LagCompensation and LagCompensation.rewind_ms then
		return LagCompensation.rewind_ms(self._is_server, self._is_local_unit, self._player)
	end

	local player = self._player

	if self._is_server and not self._is_local_unit and player and player.lag_compensation_rewind_ms then
		return player:lag_compensation_rewind_ms()
	end

	return 0
end

-- If our copy of the vanilla function ever errors after a game patch, we stop using it and
-- hand every call back to the original instead of crashing the game. The fodder-skip feature
-- is lost until the mod is updated, but the game keeps running.
local _custom_targeting_broken = false

local function should_skip_fodder_targeting(unit)
	local include_trashmobs = mod:get("targeting_include_trashmobs")

	if include_trashmobs == nil then
		include_trashmobs = true
	end

	if include_trashmobs then
		return false
	end

	local unit_data_extension = ScriptUnit.has_extension(unit, "unit_data_system")

	if not unit_data_extension then
		return false
	end

	local lunge_component = unit_data_extension:read_component("lunge_character_state")

	if not lunge_component or not lunge_component.is_aiming then
		return false
	end

	-- Ogryn's Adamant Charge sets this same "is_aiming" flag via its own aim action
	-- (a different ability, sharing the same lunge_character_state component). Exclude
	-- Ogryn here so this only ever affects the Zealot's own dash.
	local breed_name = unit_data_extension:breed_name()

	if breed_name == "ogryn" then
		return false
	end

	return true
end

local function fodder_skipping_update_precision_target(self, unit, smart_targeting_template, ray_origin, forward, right, up, targeting_data, fixed_frame, visibility_cache, visibility_check_frame, optional_line_of_sight_cache)
	local static_hit_position_box = targeting_data.static_hit_position or Vector3Box()

	table.clear(targeting_data)

	self._num_visibility_checks_this_frame = 0

	local precision_target_settings = smart_targeting_template and smart_targeting_template.precision_target

	if not precision_target_settings then
		return
	end

	local best_score = -math.huge
	local best_unit, best_unit_is_direct_hit, best_unit_distance, best_unit_aim_position, static_hit_position, best_unit_distance_to_box, best_unit_distance_to_box_x, best_unit_distance_to_box_y
	local rewind_ms = get_rewind_ms(self)
	local physics_world = self._physics_world
	local min_range = precision_target_settings.min_range
	local max_range = precision_target_settings.max_range
	local max_unit_range = precision_target_settings.max_unit_range or max_range
	local breed_weights = precision_target_settings.breed_weights or EMPTY_TABLE
	local smart_tagging = precision_target_settings.smart_tagging
	local check_all_possible_validations = precision_target_settings.check_all_possible_validations
	local collision_filter = precision_target_settings.collision_filter or smart_tagging and "filter_player_ping_target_selection" or "filter_ray_aim_assist"
	local within_distance_to_box_x = precision_target_settings.within_distance_to_box_x or 0.7
	local within_distance_to_box_y = precision_target_settings.within_distance_to_box_y or 0.2
	local hits, num_hits, num_columns = PhysicsWorld.raycast(physics_world, ray_origin, forward, max_range, "all", "collision_filter", collision_filter, "rewind_ms", rewind_ms)
	local num_insignificant_targets = 0
	local ignore_caster = precision_target_settings.ignore_caster
	local i = 0
	local early_exit = false

	while num_hits >= i + 1 and not early_exit do
		repeat
			i = i + 1

			local hit = hits[i]
			local hit_actor = hit[INDEX_ACTOR]
			local hit_position = hit[INDEX_POSITION]
			local distance

			if not hit_actor then
				break
			end

			local hit_unit = Actor.unit(hit_actor)
			local unit_data_extension = ScriptUnit.has_extension(hit_unit, "unit_data_system")
			local is_valid, is_static = false, false
			local breed = unit_data_extension and unit_data_extension:breed()

			if ignore_caster and hit_unit == unit then
				break
			end

			if check_all_possible_validations or smart_tagging then
				local tag_extension = ScriptUnit.has_extension(hit_unit, "smart_tag_system")

				if tag_extension then
					if tag_extension:can_tag(unit) then
						local target_actor = tag_extension:target_actor()

						if not target_actor or target_actor == hit_actor then
							is_valid = true
						end
					end
				elseif not unit_data_extension then
					local ignore_raycast = Unit.get_data(hit_unit, "ignored_by_interaction_raycast")

					is_static = not ignore_raycast
				end
			end

			if check_all_possible_validations or not smart_tagging then
				if unit_data_extension and HEALTH_ALIVE[hit_unit] then
					is_valid = true

					local tags = breed.tags

					if tags.horde or tags.melee and not tags.elite then
						num_insignificant_targets = num_insignificant_targets + 1

						if num_insignificant_targets > 5 then
							is_valid = false
						end
					end

					-- >>> MOD ADDITION: treat Fodder as though it were never hit <<<
					if is_fodder_breed(breed) then
						is_valid = false
					end
					-- >>> END MOD ADDITION <<<
				elseif not unit_data_extension then
					is_static = true
				end
			end

			local is_prop = Breed.is_prop(breed) or Breed.is_living_prop(breed)
			local include_even_if_prop = not is_prop or smart_tagging

			if include_even_if_prop and is_valid and best_score ~= math.huge then
				if is_prop then
					breed = nil
				end

				do
					local hit_unit_pose, half_extents = Unit.box(hit_unit, true)
					local hit_unit_center_pos, _ = Actor.world_bounds(hit_actor)
					local object_right = Matrix4x4.right(hit_unit_pose)
					local object_forward = Matrix4x4.forward(hit_unit_pose)
					local half_width, half_height, target_weight

					if breed then
						local world_extents_right = object_right * (breed.half_extent_right or 0.3)
						local world_extents_forward = object_forward * (breed.half_extent_forward or 0.3)

						half_width = math.max(math.abs(Vector3.dot(right, world_extents_right + world_extents_forward)), math.abs(Vector3.dot(right, world_extents_right - world_extents_forward)))
						half_height = Breed.height(hit_unit, breed) * 0.5

						local breed_name = breed.name

						target_weight = breed_weights[breed_name] or 1
						min_range = half_width
					else
						local world_extents_right = object_right * half_extents.x
						local world_extents_forward = object_forward * half_extents.y

						half_width = 0.5 * math.max(math.abs(Vector3.dot(right, world_extents_right + world_extents_forward)), math.abs(Vector3.dot(right, world_extents_right - world_extents_forward)))
						half_height = half_extents.z
						target_weight = 1
					end

					distance = Vector3.length(hit_unit_center_pos - ray_origin) - half_width

					if min_range < distance and distance <= max_unit_range then
						local hit_offset = hit_position - hit_unit_center_pos
						local x_diff_no_abs = Vector3.dot(hit_offset, right)
						local x_diff = math.abs(x_diff_no_abs)
						local y_diff = math.abs(Vector3.dot(hit_offset, up))
						local epsilon = 0.01
						local direct_hit = x_diff <= half_width + epsilon and y_diff <= half_height + epsilon
						local only_direct_hit = smart_targeting_template.only_direct_hit
						local ignore_visibility_target_check = precision_target_settings.ignore_visibility_target_check
						local visible_target, aim_position

						if breed and not ignore_visibility_target_check then
							visible_target, aim_position = self:_target_visibility_and_aim_position(ray_origin, forward, right, up, hit_unit_center_pos, distance, half_width, half_height, x_diff_no_abs, hit_unit, fixed_frame, visibility_cache, visibility_check_frame)

							if optional_line_of_sight_cache and visible_target then
								optional_line_of_sight_cache[hit_unit] = 0.3
							end
						else
							visible_target, aim_position = true, hit_unit_center_pos
						end

						local hit_direction = Vector3.normalize(hit_unit_center_pos - ray_origin)
						local hit_dot = Vector3.dot(forward, hit_direction)
						local in_front_check = hit_dot > 0.7

						if not visible_target then
							break
						end

						if direct_hit and in_front_check then
							best_unit = hit_unit
							best_unit_is_direct_hit = true
							best_unit_distance = distance
							best_unit_aim_position = aim_position
							best_unit_distance_to_box = 0
							best_unit_distance_to_box_x = 0
							best_unit_distance_to_box_y = 0
							best_score = math.huge

							if not smart_tagging then
								early_exit = true
							end

							do break end
							break
						end

						if not only_direct_hit then
							local angle_width = math.atan(half_width / distance)
							local angle_height = math.atan(half_height / distance)
							local angle_x_diff = math.atan(x_diff / distance)
							local angle_y_diff = math.atan(y_diff / distance)
							local x_offset = math.max((angle_x_diff - angle_width) / angle_width, epsilon) / math.log(angle_width)
							local y_offset = math.max((angle_y_diff - angle_height) / angle_height, epsilon) / math.log(angle_height)
							local utility = 1 / (x_offset * y_offset) * target_weight
							local x_distance = math.abs(x_offset)
							local y_distance = math.abs(y_offset)
							local within_distance = x_distance <= within_distance_to_box_x and y_distance <= within_distance_to_box_y

							if best_score < utility and within_distance then
								best_unit = hit_unit
								best_unit_distance = distance
								best_unit_aim_position = aim_position
								best_unit_distance_to_box = math.max(x_distance, y_distance)
								best_unit_distance_to_box_x = x_distance
								best_unit_distance_to_box_y = y_distance
								best_score = utility
							end
						end
					end
				end

				break
			end

			if is_static then
				static_hit_position = hit_position
				early_exit = true
			end

			break
		until true
	end

	targeting_data.unit = best_unit
	targeting_data.aim_score = best_score
	targeting_data.distance = best_unit_distance

	if best_unit then
		local own_position = self._first_person_component.position
		local target_position_box = self._target_position_box

		target_position_box:store(best_unit_aim_position)

		targeting_data.target_position = target_position_box

		local current_rotation = self._first_person_component.rotation
		local target_rotation = Quaternion.look(best_unit_aim_position - own_position, Vector3.up())
		local yaw = Quaternion.yaw(target_rotation)
		local pitch = Quaternion.pitch(current_rotation)
		local roll = Quaternion.roll(current_rotation)
		local target_rotation_box = self._target_rotation_box

		target_rotation_box:store(Quaternion.from_yaw_pitch_roll(yaw, pitch, roll))

		targeting_data.target_rotation = target_rotation_box
		targeting_data.distance_to_box = best_unit_distance_to_box
		targeting_data.distance_to_box_x = best_unit_distance_to_box_x
		targeting_data.distance_to_box_y = best_unit_distance_to_box_y
	else
		targeting_data.target_position = nil
		targeting_data.target_rotation = nil
	end

	if static_hit_position then
		Vector3Box.store(static_hit_position_box, static_hit_position)

		targeting_data.static_hit_position = static_hit_position_box
	end
end

mod:hook(CLASS.PrecisionTargetFinder, "update_precision_target", function (func, self, unit, smart_targeting_template, ray_origin, forward, right, up, targeting_data, fixed_frame, visibility_cache, visibility_check_frame, optional_line_of_sight_cache)
	if _custom_targeting_broken or not should_skip_fodder_targeting(unit) then
		return func(self, unit, smart_targeting_template, ray_origin, forward, right, up, targeting_data, fixed_frame, visibility_cache, visibility_check_frame, optional_line_of_sight_cache)
	end

	local ok, err = pcall(fodder_skipping_update_precision_target, self, unit, smart_targeting_template, ray_origin, forward, right, up, targeting_data, fixed_frame, visibility_cache, visibility_check_frame, optional_line_of_sight_cache)

	if not ok then
		_custom_targeting_broken = true

		mod:error("Fodder-skip targeting disabled after a game update broke it (falling back to vanilla targeting): %s", tostring(err))

		return func(self, unit, smart_targeting_template, ray_origin, forward, right, up, targeting_data, fixed_frame, visibility_cache, visibility_check_frame, optional_line_of_sight_cache)
	end
end)
