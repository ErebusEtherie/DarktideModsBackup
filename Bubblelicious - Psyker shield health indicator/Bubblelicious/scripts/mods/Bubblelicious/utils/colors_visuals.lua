local mod = get_mod("Bubblelicious")

-----------------------------------------------------------------------------------------------------------------
-- Color definitions & functions --------------------------------------------------------------------------------
-----------------------------------------------------------------------------------------------------------------

local lerp = math.lerp
local newColor = Color

mod.colors = {
	mango 	= { 255, 253, 190, 002 },
	tint4	= { 200, 060, 078, 057 },
	startc	= { 255, 000, 255, 000 },
	midc	= { 255, 255, 255, 000 },
	endc	= { 255, 255, 000, 000 },
	fstartc	= { 255, 000, 255, 000 },
	fmidc	= { 255, 255, 255, 000 },
	fendc	= { 255, 255, 000, 000 },
	noshift = { 255, 253, 190, 002 },
}

mod.colors.set_progress_colors = function()
	local colors = mod.colors
	local settings = mod.settings

	if settings.custom_colors_enabled then
		colors.fstartc, colors.fmidc, colors.fendc = settings.start_color, settings.mid_color, settings.end_color
		colors.noshift = colors.fstartc
	else
		colors.fstartc, colors.fmidc, colors.fendc = colors.startc, colors.midc, colors.endc
		colors.noshift = colors.mango
	end
end

mod.colors.lerp = function(color, origin, target, step)
	color[2] = lerp(origin[2], target[2], step)
	color[3] = lerp(origin[3], target[3], step)
	color[4] = lerp(origin[4], target[4], step)
end

mod.colors.manage_colors = function(bubble)
	local hp = 1 - bubble.current_hp --reverse direction
	local colors = mod.colors

	if hp <= 0.5 then
		colors.lerp(bubble.color, colors.fstartc, colors.fmidc, hp * 2)
	else
		colors.lerp(bubble.color, colors.fmidc, colors.fendc, (hp - 0.5) * 2)
	end
end

-----------------------------------------------------------------------------------------------------------------
-- Package Management functions ---------------------------------------------------------------------------------
-----------------------------------------------------------------------------------------------------------------

local MasterItems = require("scripts/backend/master_items")

local decal_package = "content/levels/training_grounds/missions/mission_tg_basic_combat_01"
local decal_unit = "content/levels/training_grounds/fx/decal_aoe_indicator"
local cap_bubble_unit = "content/items/characters/minions/chaos_traitor_guard/attachments_gear/captain_fx_bubble"

local get_packages = function()
	local packages = { decal_package }

	if MasterItems.has_data() then
		local item = MasterItems.get_item(cap_bubble_unit)

		if item and item.resource_dependencies then
			for package_name, _ in pairs(item.resource_dependencies) do
				packages[#packages + 1] = package_name
			end
		end
	end

	return packages
end

local ensure_packages_are_loaded = function(callback)
	local pending_packages = {}

	for _, package_name in ipairs(get_packages()) do
		if not Managers.package:has_loaded(package_name) then
			pending_packages[#pending_packages + 1] = package_name
		end
	end

	if #pending_packages == 0 then
		return true
	end

	local remaining = #pending_packages
	for _, package_name in ipairs(pending_packages) do
		Managers.package:load(package_name, "Bubblelicious", function()
			remaining = remaining - 1

			if remaining == 0 and callback then
				callback()
			end
		end)
	end

	return false
end

-----------------------------------------------------------------------------------------------------------------
-- Shield Visuals and Color functions ---------------------------------------------------------------------------
-----------------------------------------------------------------------------------------------------------------

mod.visuals = {}

local decal_diameter = 12.35
local bubble_fx_color = Vector3Box(0, 0, 0)

local is_valid = Unit.is_valid
local set_unit_local_scale = Unit.set_local_scale
local set_scalar_for_material = Unit.set_scalar_for_material
local set_scalar_for_materials = Unit.set_scalar_for_materials
local set_vec2_for_materials = Unit.set_vector2_for_materials
local set_vec3_for_materials = Unit.set_vector3_for_materials
local set_vec4_for_materials = Unit.set_vector4_for_materials
local set_vec4_for_material = Unit.set_vector4_for_material

local hide_default_bubble_visuals = function(bubble)
	local world = bubble.world
	local fx_id = bubble.effect_id

	Unit.set_unit_visibility(bubble.unit, false, true)

	if fx_id and World.are_particles_playing(world, fx_id) then
		World.destroy_particles(world, fx_id)
		bubble.effect_id = nil
	end
end

local spawn_custom_bubble = function(world, position)
	if not MasterItems.has_data() then return nil end

	local captain_bubble = MasterItems.get_item(cap_bubble_unit)
	if not captain_bubble or not captain_bubble.base_unit then return nil end

	local bubble_unit = World.spawn_unit(world, captain_bubble.base_unit, position, Quaternion.identity())
	local color_intensity = 1 - (mod:get("reflect_status_opacity") / 100) --invert for a natural feel in settings

	set_unit_local_scale(bubble_unit, 1, Vector3.one() * 5)
	set_scalar_for_materials(bubble_unit, "shield_power", color_intensity, true)
	set_vec3_for_materials(bubble_unit, "color_a", bubble_fx_color:unbox(), true)

	set_vec2_for_materials(bubble_unit, "impact_start_duration_01", Vector2(0, 0), true)
	set_vec2_for_materials(bubble_unit, "impact_start_duration_02", Vector2(0, 0), true)
	set_vec2_for_materials(bubble_unit, "impact_start_duration_03", Vector2(0, 0), true)
	set_vec2_for_materials(bubble_unit, "impact_start_duration_04", Vector2(0, 0), true)

	return bubble_unit
end

local spawn_decal = function(bubble)
	local world = bubble.world
	local position = Unit.local_position(bubble.unit, 1)
	local decal = World.spawn_unit_ex(world, decal_unit, nil, position)
	local decal_intensity = mod:get("intense_bubble_border") and 70 or 0.075

	bubble.decal_size = Vector3Box(Vector3(decal_diameter, decal_diameter, 1))
	set_unit_local_scale(decal, 1, bubble.decal_size:unbox())
	set_scalar_for_material(decal, "projector", "color_multiplier", decal_intensity)

	return decal
end

local create_visuals = function(bubble)
	if not is_valid(bubble.unit) then return end

	bubble.world = bubble.world or Unit.world(bubble.unit)

	if bubble.is_bubble then
		hide_default_bubble_visuals(bubble)

		bubble.custom_bubble = spawn_custom_bubble(bubble.world, bubble.position)
		bubble.decal = spawn_decal(bubble)
	end

	if bubble.color then
		mod.visuals.set_color(bubble)
	end
end

mod.visuals.preload = function()
	ensure_packages_are_loaded(nil)
end

mod.visuals.initialize = function(bubble)
	if not is_valid(bubble.unit) then return end

	local all_is_ready = ensure_packages_are_loaded(function()
		create_visuals(bubble)
	end)

	if all_is_ready then
		create_visuals(bubble)
	end
end

mod.visuals.set_color = function(bubble)
	local decal, custom_bubble = bubble.decal, bubble.custom_bubble
	local is_bubble, color = bubble.is_bubble, bubble.color
	if (not decal or not custom_bubble) and is_bubble then return end

	local r, g, b = color[2] / 255, color[3] / 255, color[4] / 255
	local normalized_color = newColor(r, g, b, color[1])

	if is_bubble then
		bubble_fx_color:store(r, g, b)
		set_vec3_for_materials(custom_bubble, "color_a", bubble_fx_color:unbox(), true)
		set_vec4_for_material(decal, "projector", "particle_color", normalized_color, false)
	else
		set_vec4_for_materials(bubble.unit, "particle_color", normalized_color, true)
	end
end

mod.visuals.resize_decal = function(bubble, multiplier)
	local decal = bubble.decal
	if not decal then return end

	local pulsed_size = decal_diameter * multiplier

	bubble.decal_size:store(pulsed_size, pulsed_size, 1)
	set_unit_local_scale(decal, 1, bubble.decal_size:unbox())
end

mod.visuals.destroy = function(bubble)
	local decal, custom_bubble = bubble.decal, bubble.custom_bubble

	if is_valid(decal) then
		World.destroy_unit(Unit.world(decal), decal)
	end

	if is_valid(custom_bubble) then
		World.destroy_unit(Unit.world(custom_bubble), custom_bubble)
	end

	bubble.decal = nil
	bubble.custom_bubble = nil
end

mod.visuals.destroy_all = function(bubble_table)
	for _, bubble in pairs(bubble_table) do
		mod.visuals.destroy(bubble)
	end
end