-- FILE: psyker_mark_tag.lua
-- Draws a customizable box (plus an optional name tag above it) around any
-- enemy currently marked by the Psyker's Disrupt Destiny keystone. The base
-- game's own mark (a faint blue glow) is easy to lose in combat clutter --
-- this repeats the exact same "psyker_marked_target" outline detection
-- already proven in target_priority.lua, but renders something far more
-- visible.
--
-- Rendering approach: immediate-mode drawing (Gui.rect/Gui2.slug_text),
-- modeled on Darktide-Lua-ESP (espenis.lua), which draws colored boxes and
-- name labels around enemies by hooking
-- mod:hook_safe("HudElementCrosshair", "update", ...) -- no
-- widget/scenegraph/material system involved at all.
--
-- All box/name settings (thickness, size, RGB color, text size, font
-- weight) are read live from mod:get(...) every frame -- cheap table
-- lookups, and it means changes in the options menu apply immediately
-- without needing a restart. The box_color/name_color option groups in
-- gambits_data.lua are each a bare r/g/b slider triplet on purpose: the
-- separately-installed Alfs_DMF_Extensions mod auto-detects that shape and
-- swaps in a combined slider+live-preview-swatch widget, the same way it
-- already does for Fury of the Faithful Enhanced's own color sliders.

local mod = get_mod("darktide-lua-gambits")
local Breed = require("scripts/utilities/breed")
local UIFonts = require("scripts/managers/ui/ui_fonts")

local OUTLINE_NAME = "psyker_marked_target"

-- Name tag font weight setting is a 1-3 slider (Light/Medium/Bold) since
-- those are the only three proxima_nova weights the game ships
-- (scripts/managers/ui/ui_fonts_definitions.lua) -- there's no continuous
-- "thickness" the engine exposes for slug_text, so this snaps between the
-- three real font variants instead of faking a stroke/outline effect.
local FONT_WEIGHT_PATHS = {
	[1] = "proxima_nova_light",
	[2] = "proxima_nova_medium",
	[3] = "proxima_nova_bold",
}

local _font_cache_weight = nil
local _font_cache_path = nil
local function font_path_for_weight(weight)
	if _font_cache_weight ~= weight then
		local font_type = FONT_WEIGHT_PATHS[weight] or "proxima_nova_bold"
		local font_data = UIFonts.data_by_type(font_type)
		_font_cache_weight = weight
		_font_cache_path = font_data and font_data.path
	end
	return _font_cache_path
end

local text_dimension_cache = {}

local function unit_is_psyker_marked(outline_system, unit)
	local ok, result = pcall(outline_system.has_outline, outline_system, unit, OUTLINE_NAME)
	return ok and result == true
end

-- Non-rectangle shapes are drawn as an outline of straight segments -- there's
-- no native "draw circle/triangle outline" call, but Gui.rect_3d (a rotated
-- rect) plus Rotation2D gives an arbitrary-angle line of any thickness, the
-- same technique the shipped SMOG mod uses for its circular meter/needle
-- (SMOG_HUD.lua's draw_line/_draw_circle). One helper handles every shape:
-- turn the shape into a list of (x,y) vertices, then connect each to the
-- next (wrapping back to the first) as a thick line.
local CIRCLE_SEGMENTS = 24

local function draw_outline_segment(gui, x1, y1, x2, y2, thickness, color, layer)
	local xd = x2 - x1
	local yd = y2 - y1
	local length = math.sqrt(xd * xd + yd * yd)
	if length <= 0 then
		return
	end
	local angle = -math.atan2(yd, xd)
	local transform = Rotation2D(Vector2(x1, y1), angle)
	Gui.rect_3d(gui, transform, Vector2(0, 0), layer, Vector2(length, thickness), color)
end

local function draw_polygon_outline(gui, points, thickness, color, layer)
	local count = #points
	for i = 1, count do
		local p1 = points[i]
		local p2 = points[(i % count) + 1]
		draw_outline_segment(gui, p1[1], p1[2], p2[1], p2[2], thickness, color, layer)
	end
end

local function build_shape_points(shape, box_min_x, box_min_y, box_max_x, box_max_y, center_x, center_y)
	if shape == "circle" or shape == "oval" then
		local rx = (box_max_x - box_min_x) * 0.5
		local ry = (box_max_y - box_min_y) * 0.5
		local points = {}
		for i = 1, CIRCLE_SEGMENTS do
			local theta = (i / CIRCLE_SEGMENTS) * math.pi * 2
			points[i] = { center_x + rx * math.cos(theta), center_y + ry * math.sin(theta) }
		end
		return points
	elseif shape == "triangle" then
		return {
			{ center_x, box_min_y },
			{ box_max_x, box_max_y },
			{ box_min_x, box_max_y },
		}
	elseif shape == "diamond" then
		return {
			{ center_x, box_min_y },
			{ box_max_x, center_y },
			{ center_x, box_max_y },
			{ box_min_x, center_y },
		}
	end
	-- rectangle / square: same 4-corner shape, the difference between them is
	-- just the width/height ratio the caller already baked into the box bounds
	return {
		{ box_min_x, box_min_y },
		{ box_max_x, box_min_y },
		{ box_max_x, box_max_y },
		{ box_min_x, box_max_y },
	}
end

mod:hook_safe("HudElementCrosshair", "update", function (self, dt, t, ui_renderer, render_settings, input_service)
	local player = Managers.player and Managers.player:local_player(1)
	if not player or not player:unit_is_alive() then
		return
	end

	local camera = Managers.state and Managers.state.camera and Managers.state.camera:camera(player.viewport_name)
	if not camera then
		return
	end

	local extension_manager = Managers.state and Managers.state.extension
	if not extension_manager then
		return
	end

	local outline_system = extension_manager:has_system("outline_system") and extension_manager:system("outline_system")
	if not outline_system then
		return
	end

	local gui = ui_renderer and ui_renderer.gui
	if not gui then
		return
	end

	local box_enabled = mod:get("psyker_mark_box_enabled")
	if box_enabled == nil then
		box_enabled = true
	end
	local name_enabled = mod:get("psyker_mark_name_enabled")
	if name_enabled == nil then
		name_enabled = true
	end
	if not box_enabled and not name_enabled then
		return
	end

	local entities = extension_manager:get_entities("MinionHuskLocomotionExtension")
	if next(entities) == nil then
		entities = extension_manager:get_entities("MinionLocomotionExtension")
		if next(entities) == nil then
			return
		end
	end

	local box_shape = mod:get("psyker_mark_box_shape") or "rectangle"
	local box_thickness = mod:get("psyker_mark_box_thickness") or 2
	local box_size_scale = mod:get("psyker_mark_box_size") or 1
	-- Square/Circle get an equal-sided footprint; the others keep the
	-- original person-shaped (taller-than-wide) footprint.
	local width_ratio = (box_shape == "square" or box_shape == "circle") and 1 or 0.5
	local box_color = Color(
		255,
		mod:get("psyker_mark_box_color_r") or 0,
		mod:get("psyker_mark_box_color_g") or 220,
		mod:get("psyker_mark_box_color_b") or 200
	)

	local name_text_size = mod:get("psyker_mark_name_text_size") or 14
	local name_font_weight = mod:get("psyker_mark_name_font_weight") or 3
	local name_color = Color(
		255,
		mod:get("psyker_mark_name_color_r") or 200,
		mod:get("psyker_mark_name_color_g") or 140,
		mod:get("psyker_mark_name_color_b") or 255
	)
	local name_font_path = font_path_for_weight(name_font_weight)

	local screen_w, screen_h = RESOLUTION_LOOKUP.width, RESOLUTION_LOOKUP.height
	local z_depth = 999

	local cam_pos = Camera.world_position(camera)
	local cam_rot = Camera.world_rotation(camera)
	local cam_forward = Quaternion.forward(cam_rot)

	for unit, _ in pairs(entities) do
		if Unit.alive(unit) and unit_is_psyker_marked(outline_system, unit) then
			local unit_pos = Unit.world_position(unit, 1)
			local to_unit = unit_pos - cam_pos

			if Vector3.dot(cam_forward, to_unit) > 0 then
				local foot_screen = Camera.world_to_screen(camera, unit_pos)

				if foot_screen and foot_screen.z > 0 then
					local head_world = Vector3(unit_pos.x, unit_pos.y, unit_pos.z + 2.0)
					local head_screen = Camera.world_to_screen(camera, head_world)

					if head_screen and head_screen.z > 0 then
						local natural_height = math.abs(head_screen.y - foot_screen.y)

						if natural_height >= 5 then
							local height = natural_height * box_size_scale
							local width = height * width_ratio
							local center_x = (foot_screen.x + head_screen.x) * 0.5
							local center_y = (foot_screen.y + head_screen.y) * 0.5
							local half_w = width * 0.5
							local half_h = height * 0.5

							local box_min_x = math.clamp(center_x - half_w, 0, screen_w)
							local box_max_x = math.clamp(center_x + half_w, 0, screen_w)
							local box_min_y = math.clamp(center_y - half_h, 0, screen_h)
							local box_max_y = math.clamp(center_y + half_h, 0, screen_h)

							local w = box_max_x - box_min_x
							local h = box_max_y - box_min_y

							if box_enabled and w > 0 and h > 0 then
								if box_shape == "rectangle" or box_shape == "square" then
									-- Axis-aligned edges: cheaper than 4 rotated segments and
									-- pixel-crisp, so keep the direct Gui.rect path for these two.
									Gui.rect(gui, Vector3(box_min_x, box_min_y, z_depth), Vector2(w, box_thickness), box_color)
									Gui.rect(gui, Vector3(box_min_x, box_max_y - box_thickness, z_depth), Vector2(w, box_thickness), box_color)
									Gui.rect(gui, Vector3(box_min_x, box_min_y, z_depth), Vector2(box_thickness, h), box_color)
									Gui.rect(gui, Vector3(box_max_x - box_thickness, box_min_y, z_depth), Vector2(box_thickness, h), box_color)
								else
									local shape_points = build_shape_points(box_shape, box_min_x, box_min_y, box_max_x, box_max_y, center_x, center_y)
									draw_polygon_outline(gui, shape_points, box_thickness, box_color, z_depth)
								end
							end

							if name_enabled and name_font_path then
								local unit_data_ext = ScriptUnit.has_extension(unit, "unit_data_system")
								local breed = unit_data_ext and unit_data_ext:breed()

								if breed and breed.display_name then
									local enemy_name = Localize(breed.display_name)
									local cached = text_dimension_cache[enemy_name]
									local text_w, text_h

									if cached then
										text_w, text_h = cached.width, cached.height
									else
										local tmin, tmax = Gui2.slug_text_max_extents(gui, enemy_name, name_font_path, name_text_size, "flags")
										local tmin_x, tmin_y = Vector3.to_elements(tmin)
										local tmax_x, tmax_y = Vector3.to_elements(tmax)
										text_w, text_h = tmax_x - tmin_x, tmax_y - tmin_y
										if text_w > 0 and text_h > 0 then
											text_dimension_cache[enemy_name] = { width = text_w, height = text_h }
										else
											text_w, text_h = 0, 0
										end
									end

									local text_x = center_x - (text_w * 0.5)
									local text_y = box_min_y - text_h - 2
									local pos = Vector3(text_x, text_y, z_depth)
									Gui2.slug_text(gui, enemy_name, name_font_path, name_text_size, pos, Vector2(math.huge, math.huge), { shadow = false, color = name_color })
								end
							end
						end
					end
				end
			end
		end
	end
end)
