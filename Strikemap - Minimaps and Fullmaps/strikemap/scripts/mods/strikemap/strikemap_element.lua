local UIWidget = require("scripts/managers/ui/ui_widget")
local UIWorkspaceSettings = require("scripts/settings/ui/ui_workspace_settings")
local UISettings = require("scripts/settings/ui/ui_settings")

require("scripts/ui/hud/elements/hud_element_base")

local mod = get_mod("strikemap")

local Shared = mod._strikemap_shared or mod:io_dofile("strikemap/scripts/mods/strikemap/strikemap_shared")

mod._strikemap_shared = Shared

local SCREEN_W = UIWorkspaceSettings.screen.size[1]
local SCREEN_H = UIWorkspaceSettings.screen.size[2]

-- The static 1920x1080 workspace is only the size of the screen at 16:9. On
-- ultrawide the virtual space is wider (real resolution / UI scale), and
-- anchoring to 1920 pushes "right"/"center" well left of where they belong.
local function virtual_screen_size(draw_scale)
	local rl = rawget(_G, "RESOLUTION_LOOKUP")
	local w = rl and tonumber(rl.width)
	local h = rl and tonumber(rl.height)

	if w and h and draw_scale and draw_scale > 0 then
		return w / draw_scale, h / draw_scale
	end

	return SCREEN_W, SCREEN_H
end

local MARGIN_X = 28
local MARGIN_TOP = 140
local MARGIN_BOTTOM = 170

-- Clamp the rendered panel, leaving saved offsets intact so returning to a
-- wider display restores the preferred position. Reserve room for the bezel.
local function clamp_panel(left, top, size, width, height)
	local pad = 16
	size = math.max(1, math.min(size, width - pad * 2, height - pad * 2))
	return math.max(pad, math.min(left, width - size - pad)),
		math.max(pad, math.min(top, height - size - pad)), size
end

mod.__test_clamp_panel = clamp_panel

local BASE_LAYER = 120
local ICON_LAYER = 150
-- Icon layers by importance: threats always paint above pickups.
local PICKUP_ICON_LAYER = ICON_LAYER + 3
local ENEMY_ICON_LAYER = ICON_LAYER + 6
local MAX_TRIS_PER_FRAME = 1400
local SKIN_POOL = 24
-- Icons are queued in priority order (objectives, threats, stations, then
-- loose pickups), so a room full of loot can only ever starve other loot.
local ICON_POOL = 256
local TEXT_POOL = 110

-- Full-map (overview) projection tuning.
local FM_MARGIN = 84
local FM_TITLE_H = 60
local FM_TILT = 0.60       -- vertical squash: cos of the viewing pitch
local FM_HEIGHT = 0.55     -- screen rise per metre of elevation (x fit)

-- Pitch presets, cycled with the strikemap key while the full map is open.
local FM_PITCH_PRESETS = {
	{ tilt = 1.0, lift = 0, label = "FLAT" },
	{ tilt = FM_TILT, lift = FM_HEIGHT, label = "TACTICAL" },
	{ tilt = 0.38, lift = 0.85, label = "LOW ORBIT" },
}
local FM_BAND = 2.5        -- metres per height/shading band
local FM_MAX_BAND = 22
local MAX_FULLMAP_TRIS = 12000

-- Once elevation is anchored to the navmesh under the player, small ramps,
-- kerbs and recording noise should remain one floor. 1.5 m is comfortably
-- above a one-foot step while still separating Darktide's actual decks.
local CURRENT_FLOOR_DZ = 1.5
local FAR_BELOW_DZ = 7
local FLOOR_CROSSFADE_DZ = 0.75
-- Markers this far off the player's floor get dimmed.
local MARKER_DIM_DZ = 4.5
local SIGHT_CONE_RANGE = 90
local SIGHT_CONE_HALF_ANGLE = 62 * math.pi / 180
local SIGHT_CONE_SEGMENTS = 9

-- Quiet neutral elevation palette. The current deck carries the contrast;
-- other decks recede mostly through opacity instead of competing hues.
local FLOOR_RGB = {
	far_below = { 58, 66, 78 },
	below = { 92, 102, 116 },
	current = { 168, 178, 190 },
	above = { 120, 140, 160 },
}

-- Tactical palette, matched to the AAA preview stills (tools/previews/).
-- One flat neutral silver carries the walkable mass; bone wall strokes carry
-- the structure; below decks keep dimmer fill so ledges never face a void.
local TACTICAL_FLOOR_RGB = {
	far_below = { 78, 86, 84 },
	below = { 110, 118, 114 },
	current = { 168, 172, 166 },
	above = { 150, 159, 161 },
}
local TACTICAL_WALL_RGB = { 228, 224, 205 }
local TACTICAL_INK_RGB = { 38, 45, 43 }
local TACTICAL_UNDER_RGB = { 8, 11, 10 }
-- The hero surface's distance gradient: warm bone near the player rolling to
-- cool steel at range (the mockup's lamp-lit fade), with one uniform faint
-- wash for every off-level deck.
local TACTICAL_NEAR_RGB = { 186, 183, 168 }
local TACTICAL_FAR_RGB = { 118, 126, 130 }
local TACTICAL_CTX_RGB = { 88, 95, 97 }
-- Full-brightness fill band around the active floor; beyond it fill dims
-- CONTINUOUSLY with height distance (never discrete tiers - they checkerboard
-- on banded terrain).
local FILL_BAND = CURRENT_FLOOR_DZ + FLOOR_CROSSFADE_DZ

-- Mockup-parity polish (mirrored by tools/render_tactical_preview.py, style
-- "aaa"): below decks carry the fine world-anchored line pattern, gentle
-- ramps carry diagonal incline ink, and a panel-space rear fade + player
-- lamp glow sit ON TOP of the static cartography. The overlays are
-- screen-anchored, so the map itself never pops while walking - explicitly
-- NOT fog of war.
local BELOW_HATCH_RGB = { 132, 140, 138 }
local FAR_HATCH_RGB = { 92, 100, 98 }
local SLOPE_INK_RGB = { 44, 52, 49 }
local REAR_VEIL_RGB = { 5, 8, 8 }
local GLOW_RGB = { 255, 241, 205 }
local REAR_VEIL_STEPS = 24
local REAR_VEIL_STEP_ALPHA = 10
local GLOW_STEPS = 14
local GLOW_STEP_ALPHA = 5
local GLOW_RADIUS_FRAC = 0.16
local SLOPE_ANCHOR_RADIUS = 3.4
local SLOPE_MIN_SPAN = 1.6

local Gui_triangle = Gui.triangle

-- All materials below were verified rendering in-game by the old radar mod.
local MAT = {
	panel = "content/ui/materials/backgrounds/terminal_basic",
	panel_fill = "content/ui/materials/backgrounds/default_square",
	panel_gradient = "content/ui/materials/gradients/gradient_vertical",
	shadow = "content/ui/materials/frames/dropshadow_heavy",
	inner_shadow = "content/ui/materials/frames/inner_shadow_medium",
	frame = "content/ui/materials/frames/frame_tile_2px",
	corner = "content/ui/materials/frames/frame_corner_2px",
	auspex = "content/ui/materials/icons/pocketables/hud/auspex_scanner",
	enemy = "content/ui/materials/hud/interactions/icons/enemy",
	enemy_priority = "content/ui/materials/hud/interactions/icons/enemy_priority",
	skull = "content/ui/materials/icons/difficulty/difficulty_skull_damnation",
	medicae = "content/ui/materials/hud/communication_wheel/icons/health",
	objective = "content/ui/materials/hud/interactions/icons/objective_main",
	ammo = "content/ui/materials/hud/interactions/icons/ammunition",
	grenade = "content/ui/materials/hud/interactions/icons/grenade",
	ammo_crate = "content/ui/materials/hud/interactions/icons/pocketable_ammo",
	med_crate = "content/ui/materials/hud/interactions/icons/pocketable_medkit",
	stimm_ability = "content/ui/materials/hud/interactions/icons/pocketable_syringe_ability",
	stimm_corruption = "content/ui/materials/hud/interactions/icons/pocketable_syringe_corruption",
	stimm_power = "content/ui/materials/hud/interactions/icons/pocketable_syringe_power",
	stimm_speed = "content/ui/materials/hud/interactions/icons/pocketable_syringe_speed",
	pickup = "content/ui/materials/hud/interactions/icons/default",
	ring = "content/ui/materials/base/ui_portrait_frame_base",
}

-- Named palette (r, g, b), shared with the options menu.
local PALETTE = Shared.PALETTE

local function palette_rgb(name, fallback)
	return PALETTE[name] or PALETTE[fallback] or PALETTE.white
end

-- `symbol` is the vector glyph (default); `material` the game icon used when
-- Pickups -> Marker Style is set to Game Icons.
local PING_KIND_VISUALS = {
	ammo = { symbol = "ammo", material = MAT.ammo, color = "amber", size = 16 },
	grenade = { symbol = "grenade", material = MAT.grenade, color = "orange", size = 16 },
	ammo_crate = { symbol = "ammo_crate", material = MAT.ammo_crate, color = "amber", size = 18 },
	med_crate = { symbol = "med_crate", material = MAT.med_crate, color = "green", size = 18 },
	medicae = { symbol = "medicae", material = MAT.medicae, color = "green", size = 18 },
	book = { symbol = "book", style = "diamond", color = "violet", size = 16 },
	material = { symbol = "material", style = "dot", color = "steel", size = 12 },
	luggable = { symbol = "square", style = "square", color = "cyan", size = 15 },
	pickup = { symbol = "material", material = MAT.pickup, color = "steel", size = 14 },
	stimm_ability = { symbol = "stimm", material = MAT.stimm_ability, color = "cyan", size = 17 },
	stimm_corruption = { symbol = "stimm", material = MAT.stimm_corruption, color = "purple", size = 17 },
	stimm_power = { symbol = "stimm", material = MAT.stimm_power, color = "red", size = 17 },
	stimm_speed = { symbol = "stimm", material = MAT.stimm_speed, color = "blue", size = 17 },
	stimm_broker = { symbol = "stimm", material = MAT.stimm_ability, color = "gold", size = 17 },
}

-- ---------------------------------------------------------------------------
-- Geometry helpers (module-level reused buffers; one element instance draws
-- once per frame so this is safe).
-- ---------------------------------------------------------------------------
local _in_x, _in_y = {}, {}
local _out_x, _out_y = {}, {}

-- Sutherland-Hodgman clip of a convex polygon against one rect edge.
-- edge: 1 = x >= bound, 2 = x <= bound, 3 = y >= bound, 4 = y <= bound
local function clip_edge(in_x, in_y, cnt, out_x, out_y, edge, bound)
	local m = 0

	for i = 1, cnt do
		local j = i % cnt + 1
		local xi, yi = in_x[i], in_y[i]
		local xj, yj = in_x[j], in_y[j]
		local inside_i, inside_j

		if edge == 1 then
			inside_i, inside_j = xi >= bound, xj >= bound
		elseif edge == 2 then
			inside_i, inside_j = xi <= bound, xj <= bound
		elseif edge == 3 then
			inside_i, inside_j = yi >= bound, yj >= bound
		else
			inside_i, inside_j = yi <= bound, yj <= bound
		end

		if inside_i then
			m = m + 1
			out_x[m], out_y[m] = xi, yi
		end

		if inside_i ~= inside_j then
			local t

			if edge <= 2 then
				t = (bound - xi) / (xj - xi)
			else
				t = (bound - yi) / (yj - yi)
			end

			m = m + 1
			out_x[m] = xi + (xj - xi) * t
			out_y[m] = yi + (yj - yi) * t
		end
	end

	return m
end

local function draw_tri(gui, scale, x1, y1, x2, y2, x3, y3, layer, color)
	Gui_triangle(
		gui,
		Vector3(x1 * scale, 0, y1 * scale),
		Vector3(x2 * scale, 0, y2 * scale),
		Vector3(x3 * scale, 0, y3 * scale),
		layer,
		color
	)
end

-- Clip triangle to rect and draw the surviving polygon as a fan.
local function draw_tri_clipped(gui, scale, x1, y1, x2, y2, x3, y3, left, top, right, bottom, layer, color)
	_in_x[1], _in_y[1] = x1, y1
	_in_x[2], _in_y[2] = x2, y2
	_in_x[3], _in_y[3] = x3, y3

	local cnt = 3
	cnt = clip_edge(_in_x, _in_y, cnt, _out_x, _out_y, 1, left)
	if cnt < 3 then
		return
	end
	cnt = clip_edge(_out_x, _out_y, cnt, _in_x, _in_y, 2, right)
	if cnt < 3 then
		return
	end
	cnt = clip_edge(_in_x, _in_y, cnt, _out_x, _out_y, 3, top)
	if cnt < 3 then
		return
	end
	cnt = clip_edge(_out_x, _out_y, cnt, _in_x, _in_y, 4, bottom)
	if cnt < 3 then
		return
	end

	for i = 2, cnt - 1 do
		draw_tri(gui, scale, _in_x[1], _in_y[1], _in_x[i], _in_y[i], _in_x[i + 1], _in_y[i + 1], layer, color)
	end
end

local function draw_rect(gui, scale, x, y, w, h, layer, color)
	draw_tri(gui, scale, x, y, x + w, y, x + w, y + h, layer, color)
	draw_tri(gui, scale, x, y, x + w, y + h, x, y + h, layer, color)
end

local function draw_rect_outline(gui, scale, x, y, w, h, thickness, layer, color)
	draw_rect(gui, scale, x, y, w, thickness, layer, color)
	draw_rect(gui, scale, x, y + h - thickness, w, thickness, layer, color)
	draw_rect(gui, scale, x, y, thickness, h, layer, color)
	draw_rect(gui, scale, x + w - thickness, y, thickness, h, layer, color)
end

-- Auspex-style corner brackets around a rect (the frame the eye expects on a
-- cogitator readout, without boxing the whole map in).
local function draw_brackets(gui, scale, x, y, w, h, len, thickness, layer, color)
	draw_rect(gui, scale, x, y, len, thickness, layer, color)
	draw_rect(gui, scale, x, y, thickness, len, layer, color)
	draw_rect(gui, scale, x + w - len, y, len, thickness, layer, color)
	draw_rect(gui, scale, x + w - thickness, y, thickness, len, layer, color)
	draw_rect(gui, scale, x, y + h - thickness, len, thickness, layer, color)
	draw_rect(gui, scale, x, y + h - len, thickness, len, layer, color)
	draw_rect(gui, scale, x + w - len, y + h - thickness, len, thickness, layer, color)
	draw_rect(gui, scale, x + w - thickness, y + h - len, thickness, len, layer, color)
end

local function draw_diamond(gui, scale, x, y, r, layer, color)
	draw_tri(gui, scale, x, y - r, x + r, y, x, y + r, layer, color)
	draw_tri(gui, scale, x, y - r, x, y + r, x - r, y, layer, color)
end

local function draw_line(gui, scale, x1, y1, x2, y2, thickness, layer, color)
	local dx, dy = x2 - x1, y2 - y1
	local len = math.sqrt(dx * dx + dy * dy)

	if len <= 0.001 then
		return
	end

	local nx = -dy / len * thickness * 0.5
	local ny = dx / len * thickness * 0.5

	draw_tri(gui, scale, x1 + nx, y1 + ny, x2 + nx, y2 + ny, x2 - nx, y2 - ny, layer, color)
	draw_tri(gui, scale, x1 + nx, y1 + ny, x2 - nx, y2 - ny, x1 - nx, y1 - ny, layer, color)
end

-- Clip a segment to a rectangle (Liang-Barsky). Stable floor vectors are
-- stored in world space and only clipped after projection; the clip boundary
-- therefore cannot invent or reorder map edges as the player moves.
local function clip_line_rect(x1, y1, x2, y2, left, top, right, bottom)
	local dx, dy = x2 - x1, y2 - y1
	local u0, u1 = 0, 1
	local p = { -dx, dx, -dy, dy }
	local q = { x1 - left, right - x1, y1 - top, bottom - y1 }

	for i = 1, 4 do
		if math.abs(p[i]) < 0.000001 then
			if q[i] < 0 then
				return nil
			end
		else
			local u = q[i] / p[i]

			if p[i] < 0 then
				if u > u1 then return nil end
				if u > u0 then u0 = u end
			else
				if u < u0 then return nil end
				if u < u1 then u1 = u end
			end
		end
	end

	return x1 + dx * u0, y1 + dy * u0, x1 + dx * u1, y1 + dy * u1
end

local function clip_line_circle(x1, y1, x2, y2, ox, oy, radius)
	local dx, dy = x2 - x1, y2 - y1
	local fx, fy = x1 - ox, y1 - oy
	local a = dx * dx + dy * dy

	if a < 0.000001 then
		return nil
	end

	local b = 2 * (fx * dx + fy * dy)
	local c = fx * fx + fy * fy - radius * radius
	local disc = b * b - 4 * a * c
	local inside1 = fx * fx + fy * fy <= radius * radius
	local ex, ey = x2 - ox, y2 - oy
	local inside2 = ex * ex + ey * ey <= radius * radius

	if disc < 0 then
		return inside1 and inside2 and x1 or nil, inside1 and inside2 and y1 or nil,
			inside1 and inside2 and x2 or nil, inside1 and inside2 and y2 or nil
	end

	local root = math.sqrt(disc)
	local ta = (-b - root) / (2 * a)
	local tb = (-b + root) / (2 * a)
	local u0 = inside1 and 0 or math.max(0, ta)
	local u1 = inside2 and 1 or math.min(1, tb)

	if u0 > u1 or u1 < 0 or u0 > 1 then
		return nil
	end

	u0, u1 = math.max(0, u0), math.min(1, u1)
	return x1 + dx * u0, y1 + dy * u0, x1 + dx * u1, y1 + dy * u1
end

-- ---------------------------------------------------------------------------
-- Circle drawing/clipping for the round theme. The circle is treated as a
-- 32-sided tangent polygon for clipping (visually indistinguishable at panel
-- sizes; boundary triangles pay 32 half-plane passes, interior ones a cheap
-- radius test).
-- ---------------------------------------------------------------------------
local NGON = 32
local _ng_nx, _ng_ny = {}, {}

for k = 1, NGON do
	local a = (k - 0.5) * (2 * math.pi / NGON)

	_ng_nx[k] = math.cos(a)
	_ng_ny[k] = math.sin(a)
end

-- Clip polygon against half-plane (x-ox)*nx + (y-oy)*ny <= d.
local function clip_halfplane(in_x, in_y, cnt, out_x, out_y, nx, ny, d, ox, oy)
	local m = 0

	for i = 1, cnt do
		local j = i % cnt + 1
		local xi, yi = in_x[i], in_y[i]
		local xj, yj = in_x[j], in_y[j]
		local vi = (xi - ox) * nx + (yi - oy) * ny - d
		local vj = (xj - ox) * nx + (yj - oy) * ny - d

		if vi <= 0 then
			m = m + 1
			out_x[m], out_y[m] = xi, yi
		end

		if (vi <= 0) ~= (vj <= 0) then
			local t = vi / (vi - vj)

			m = m + 1
			out_x[m] = xi + (xj - xi) * t
			out_y[m] = yi + (yj - yi) * t
		end
	end

	return m
end

local function draw_tri_clipped_circle(gui, scale, x1, y1, x2, y2, x3, y3, ox, oy, r, layer, color)
	_in_x[1], _in_y[1] = x1, y1
	_in_x[2], _in_y[2] = x2, y2
	_in_x[3], _in_y[3] = x3, y3

	local src_x, src_y, dst_x, dst_y = _in_x, _in_y, _out_x, _out_y
	local cnt = 3

	for k = 1, NGON do
		cnt = clip_halfplane(src_x, src_y, cnt, dst_x, dst_y, _ng_nx[k], _ng_ny[k], r, ox, oy)

		if cnt < 3 then
			return
		end

		src_x, src_y, dst_x, dst_y = dst_x, dst_y, src_x, src_y
	end

	for i = 2, cnt - 1 do
		draw_tri(gui, scale, src_x[1], src_y[1], src_x[i], src_y[i], src_x[i + 1], src_y[i + 1], layer, color)
	end
end

local function draw_circle_fill(gui, scale, ox, oy, r, segs, layer, color)
	local step = 2 * math.pi / segs
	local prev_x, prev_y = ox + r, oy

	for k = 1, segs do
		local a = k * step
		local x, y = ox + math.cos(a) * r, oy + math.sin(a) * r

		draw_tri(gui, scale, ox, oy, prev_x, prev_y, x, y, layer, color)
		prev_x, prev_y = x, y
	end
end

local function draw_circle_outline(gui, scale, ox, oy, r, thickness, segs, layer, color)
	local step = 2 * math.pi / segs
	local prev_x, prev_y = ox + r, oy

	for k = 1, segs do
		local a = k * step
		local x, y = ox + math.cos(a) * r, oy + math.sin(a) * r

		draw_line(gui, scale, prev_x, prev_y, x, y, thickness, layer, color)
		prev_x, prev_y = x, y
	end
end

-- A seamless annulus (quads between two circles). Segment-by-segment lines
-- leave notches at every joint at small radii; this does not.
local function draw_ring(gui, scale, ox, oy, r_in, r_out, segs, layer, color, from, to)
	from = from or 0
	to = to or math.pi * 2

	local step = (to - from) / segs
	local c0, s0 = math.cos(from), math.sin(from)

	for k = 1, segs do
		local a = from + k * step
		local c1, s1 = math.cos(a), math.sin(a)

		draw_tri(gui, scale, ox + c0 * r_in, oy + s0 * r_in, ox + c0 * r_out, oy + s0 * r_out,
			ox + c1 * r_out, oy + s1 * r_out, layer, color)
		draw_tri(gui, scale, ox + c0 * r_in, oy + s0 * r_in, ox + c1 * r_out, oy + s1 * r_out,
			ox + c1 * r_in, oy + s1 * r_in, layer, color)
		c0, s0 = c1, s1
	end
end

-- A rounded-end bar (labels, readouts) centred on x, y.
local function draw_pill(gui, scale, x, y, w, h, layer, color)
	if w >= h then
		local r = h * 0.5

		draw_rect(gui, scale, x - w * 0.5 + r, y - r, w - h, h, layer, color)
		draw_circle_fill(gui, scale, x - w * 0.5 + r, y, r, 10, layer, color)
		draw_circle_fill(gui, scale, x + w * 0.5 - r, y, r, 10, layer, color)
	else
		local r = w * 0.5

		draw_rect(gui, scale, x - r, y - h * 0.5 + r, w, h - w, layer, color)
		draw_circle_fill(gui, scale, x, y - h * 0.5 + r, r, 10, layer, color)
		draw_circle_fill(gui, scale, x, y + h * 0.5 - r, r, 10, layer, color)
	end
end

-- ---------------------------------------------------------------------------
-- Map symbols. One vector glyph set for every marker: crisp at any size,
-- tinted by option, and each with a dark keyline so it reads on the bright
-- floor and the dark void alike. Shapes differ as well as colours, so the
-- categories stay distinct for colour-blind players:
--   horde = dot, elite = diamond, specialist = triangle, boss = cored disc.
-- `size` is the nominal diameter in px; layers used: layer .. layer + 2.
-- ---------------------------------------------------------------------------
local KEY_RGB = { 7, 10, 10 }
local KEYLINE = 1.6

local function draw_symbol(gui, scale, style, x, y, size, rgb, alpha, layer)
	local r = size * 0.5
	local fill = Color(alpha, rgb[1], rgb[2], rgb[3])
	local key = Color(alpha * 0.9, KEY_RGB[1], KEY_RGB[2], KEY_RGB[3])
	local k = KEYLINE

	if style == "dot" then
		local rr = r * 0.62

		draw_circle_fill(gui, scale, x, y, rr + k, 12, layer, key)
		draw_circle_fill(gui, scale, x, y, rr, 12, layer + 1, fill)
	elseif style == "diamond" then
		local rr = r * 0.92

		draw_diamond(gui, scale, x, y, rr + k * 1.4, layer, key)
		draw_diamond(gui, scale, x, y, rr, layer + 1, fill)
	elseif style == "triangle" then
		local h = r * 1.02
		local w = h * 1.02

		draw_tri(gui, scale, x, y - h - k * 2, x + w + k * 1.8, y + h * 0.66 + k,
			x - w - k * 1.8, y + h * 0.66 + k, layer, key)
		draw_tri(gui, scale, x, y - h, x + w, y + h * 0.66, x - w, y + h * 0.66, layer + 1, fill)
	elseif style == "square" then
		local rr = r * 0.74

		draw_rect(gui, scale, x - rr - k, y - rr - k, (rr + k) * 2, (rr + k) * 2, layer, key)
		draw_rect(gui, scale, x - rr, y - rr, rr * 2, rr * 2, layer + 1, fill)
	elseif style == "boss" then
		-- A heavy disc with a dark core: reads as "big target" at a glance.
		draw_circle_fill(gui, scale, x, y, r + k, 18, layer, key)
		draw_circle_fill(gui, scale, x, y, r, 18, layer + 1, fill)
		draw_circle_fill(gui, scale, x, y, r * 0.38, 12, layer + 2, Color(alpha, 24, 10, 10))
	elseif style == "ring" then
		draw_ring(gui, scale, x, y, r * 0.5 - k * 0.5, r * 0.9 + k * 0.5, 16, layer, key)
		draw_ring(gui, scale, x, y, r * 0.55, r * 0.85, 16, layer + 1, fill)
	elseif style == "cross" or style == "medicae" then
		local arm, bar = r * 0.9, r * 0.32

		draw_rect(gui, scale, x - arm - k, y - bar - k, (arm + k) * 2, (bar + k) * 2, layer, key)
		draw_rect(gui, scale, x - bar - k, y - arm - k, (bar + k) * 2, (arm + k) * 2, layer, key)
		draw_rect(gui, scale, x - arm, y - bar, arm * 2, bar * 2, layer + 1, fill)
		draw_rect(gui, scale, x - bar, y - arm, bar * 2, arm * 2, layer + 1, fill)
	elseif style == "objective" then
		-- Hollow diamond with a bright pip: distinct from every enemy shape.
		draw_diamond(gui, scale, x, y, r + k * 1.4, layer, key)
		draw_diamond(gui, scale, x, y, r, layer + 1, fill)
		draw_diamond(gui, scale, x, y, r * 0.55, layer + 2, key)
		draw_diamond(gui, scale, x, y, r * 0.24, layer + 2, fill)
	elseif style == "ammo" then
		-- A cartridge: body plus pointed tip.
		local w, h = r * 0.38, r * 0.62

		draw_rect(gui, scale, x - w - k, y - h * 0.4 - k, (w + k) * 2, h * 1.4 + k * 2, layer, key)
		draw_tri(gui, scale, x, y - h * 1.25 - k * 1.6, x + w + k, y - h * 0.4, x - w - k, y - h * 0.4, layer, key)
		draw_rect(gui, scale, x - w, y - h * 0.4, w * 2, h * 1.4, layer + 1, fill)
		draw_tri(gui, scale, x, y - h * 1.25, x + w, y - h * 0.4, x - w, y - h * 0.4, layer + 1, fill)
	elseif style == "grenade" then
		local rr = r * 0.55

		draw_circle_fill(gui, scale, x, y + r * 0.12, rr + k, 12, layer, key)
		draw_rect(gui, scale, x - r * 0.18 - k, y - r * 0.72 - k, r * 0.36 + k * 2, r * 0.4 + k * 2, layer, key)
		draw_circle_fill(gui, scale, x, y + r * 0.12, rr, 12, layer + 1, fill)
		draw_rect(gui, scale, x - r * 0.18, y - r * 0.72, r * 0.36, r * 0.4, layer + 1, fill)
	elseif style == "ammo_crate" or style == "med_crate" then
		local w, h = r * 0.82, r * 0.64

		draw_rect(gui, scale, x - w - k, y - h - k, (w + k) * 2, (h + k) * 2, layer, key)
		draw_rect(gui, scale, x - w, y - h, w * 2, h * 2, layer + 1, fill)

		if style == "med_crate" then
			local arm, bar = h * 0.62, h * 0.2

			draw_rect(gui, scale, x - arm, y - bar, arm * 2, bar * 2, layer + 2, key)
			draw_rect(gui, scale, x - bar, y - arm, bar * 2, arm * 2, layer + 2, key)
		else
			draw_rect(gui, scale, x - w, y - h * 0.3, w * 2, h * 0.32, layer + 2, key)
		end
	elseif style == "stimm" then
		-- A syringe on the diagonal.
		local d = r * 0.62

		draw_line(gui, scale, x - d, y + d, x + d * 0.7, y - d * 0.7, r * 0.5 + k * 2, layer, key)
		draw_line(gui, scale, x + d * 0.6, y - d * 0.6, x + d * 1.15, y - d * 1.15, r * 0.14 + k * 2, layer, key)
		draw_line(gui, scale, x - d, y + d, x + d * 0.7, y - d * 0.7, r * 0.5, layer + 1, fill)
		draw_line(gui, scale, x + d * 0.6, y - d * 0.6, x + d * 1.15, y - d * 1.15, r * 0.14, layer + 1, fill)
	elseif style == "book" then
		local w, h = r * 0.66, r * 0.86

		draw_rect(gui, scale, x - w - k, y - h - k, (w + k) * 2, (h + k) * 2, layer, key)
		draw_rect(gui, scale, x - w, y - h, w * 2, h * 2, layer + 1, fill)
		draw_rect(gui, scale, x - w, y - h, w * 0.5, h * 2, layer + 2, Color(alpha * 0.45, 0, 0, 0))
	elseif style == "container" then
		local rr = r * 0.66

		draw_rect(gui, scale, x - rr - k, y - rr - k, (rr + k) * 2, (rr + k) * 2, layer, key)
		draw_rect(gui, scale, x - rr, y - rr, rr * 2, rr * 2, layer + 1, fill)
		draw_rect(gui, scale, x - rr * 0.45, y - rr * 0.45, rr * 0.9, rr * 0.9, layer + 2, key)
	elseif style == "respawn" then
		-- A beacon pin: a ring with a core, standing on a short stem.
		local rr = r * 0.52
		local cy0 = y - r * 0.22

		draw_ring(gui, scale, x, cy0, rr - r * 0.2 - k, rr + k, 14, layer, key)
		draw_rect(gui, scale, x - r * 0.12 - k, cy0 + rr - 1, r * 0.24 + k * 2, r * 0.72 + k, layer, key)
		draw_ring(gui, scale, x, cy0, rr - r * 0.2, rr, 14, layer + 1, fill)
		draw_rect(gui, scale, x - r * 0.12, cy0 + rr - 1, r * 0.24, r * 0.72, layer + 1, fill)
		draw_circle_fill(gui, scale, x, cy0, r * 0.14, 8, layer + 1, fill)
	elseif style == "material" then
		draw_diamond(gui, scale, x, y, r * 0.42 + k, layer, key)
		draw_diamond(gui, scale, x, y, r * 0.42, layer + 1, fill)
	else
		return false
	end

	return true
end

local GATE_EVENT_TTL = 4.5
local GATE_LABEL_TTL = 2.4

-- Draw a physical barrier rather than another point icon. Blocked gates are
-- solid and hatched; a newly-opened gate breaks into phosphor route segments.
-- Returns an optional transient callout for the pooled text layer.
local function draw_live_gate(gui, scale, gate, mission_time, project, layer, alpha_mult)
	if not gate or type(gate.x) ~= "number" or type(gate.y) ~= "number" then
		return nil
	end

	local dx, dy = gate.dx or 1, gate.dy or 0
	local half = gate.half or 1.5
	local x1, y1 = project(gate.x - dx * half, gate.y - dy * half, gate.z)
	local x2, y2 = project(gate.x + dx * half, gate.y + dy * half, gate.z)

	if not x1 or not x2 then
		return nil
	end

	local sx, sy = x2 - x1, y2 - y1
	local len = math.sqrt(sx * sx + sy * sy)

	if len <= 0.5 then
		return nil
	end

	local ux, uy = sx / len, sy / len
	local nx, ny = -uy, ux
	local mx, my = (x1 + x2) * 0.5, (y1 + y2) * 0.5
	local changed_at = tonumber(gate.changed_at)
	local age = changed_at and math.max(0, (mission_time or changed_at) - changed_at) or nil
	local rgb

	if gate.blocked then
		rgb = gate.locked and { 232, 70, 48 } or { 238, 177, 68 }
		local closing = age and (gate.event == "sealed" or gate.event == "locked") and age < 0.55
		local close_progress = closing and math.min(1, age / 0.55) or 1
		local lx, ly = x1 + sx * 0.5 * close_progress, y1 + sy * 0.5 * close_progress
		local rx, ry = x2 - sx * 0.5 * close_progress, y2 - sy * 0.5 * close_progress

		-- Two leaves slam together from the corridor edges rather than popping
		-- instantly into existence.
		draw_line(gui, scale, x1, y1, lx, ly, 5.5, layer, Color(155 * alpha_mult, 5, 7, 7))
		draw_line(gui, scale, rx, ry, x2, y2, 5.5, layer, Color(155 * alpha_mult, 5, 7, 7))
		draw_line(gui, scale, x1, y1, lx, ly, 2.5, layer + 1, Color(235 * alpha_mult, rgb[1], rgb[2], rgb[3]))
		draw_line(gui, scale, rx, ry, x2, y2, 2.5, layer + 1, Color(235 * alpha_mult, rgb[1], rgb[2], rgb[3]))

		for i = 1, math.floor(3 * close_progress + 0.01) do
			local q = i * 0.25
			local hx, hy = x1 + sx * q, y1 + sy * q

			draw_line(gui, scale, hx - nx * 4.5 - ux * 2, hy - ny * 4.5 - uy * 2,
				hx + nx * 4.5 + ux * 2, hy + ny * 4.5 + uy * 2, 1.5, layer + 2,
				Color(215 * alpha_mult, rgb[1], rgb[2], rgb[3]))
		end

		if gate.locked then
			draw_diamond(gui, scale, mx, my, 4.5, layer + 3, Color(225 * alpha_mult, rgb[1], rgb[2], rgb[3]))
			draw_diamond(gui, scale, mx, my, 2.1, layer + 4, Color(235 * alpha_mult, 12, 12, 10))
		end
	else
		rgb = { 82, 226, 185 }
		local burn = age and gate.event == "opened" and math.min(1, age / 0.7) or 1
		local bx1, by1 = mx - sx * 0.5 * burn, my - sy * 0.5 * burn
		local bx2, by2 = mx + sx * 0.5 * burn, my + sy * 0.5 * burn

		draw_line(gui, scale, bx1, by1, bx2, by2, 4.5, layer,
			Color(55 * alpha_mult, rgb[1], rgb[2], rgb[3]))

		for i = 0, 2 do
			local q0 = 0.08 + i * 0.32
			local q1 = q0 + 0.20

			draw_line(gui, scale, x1 + sx * q0, y1 + sy * q0, x1 + sx * q1, y1 + sy * q1,
				2.1, layer + 1, Color(205 * alpha_mult, rgb[1], rgb[2], rgb[3]))
		end
	end

	-- Rings and a callout for the mission's own route changes; a door a
	-- teammate works, or one off the route, changes quietly.
	if age and age <= GATE_EVENT_TTL and not gate.quiet then
		local event_rgb = (gate.event == "opened" or gate.event == "unlocked") and { 82, 238, 190 } or { 242, 74, 50 }
		local phase = age / GATE_EVENT_TTL
		local ring_alpha = 220 * (1 - phase) * alpha_mult

		for i = 0, 1 do
			local p = (phase + i * 0.42) % 1

			draw_circle_outline(gui, scale, mx, my, 7 + p * 24, 1.7, 18, layer + 4,
				Color(ring_alpha * (1 - p * 0.45), event_rgb[1], event_rgb[2], event_rgb[3]))
		end

		if age <= GATE_LABEL_TTL then
			-- Identifiers; the caller turns them into localized HUD text.
			local labels = {
				opened = "ROUTE OPEN",
				unlocked = "ACCESS GRANTED",
				sealed = "ROUTE SEALED",
				locked = "ROUTE LOCKED",
			}

			return mx, my - 13, labels[gate.event], event_rgb,
				235 * (1 - age / GATE_LABEL_TTL) * alpha_mult
		end
	end

	return mx, my
end

local OBJECTIVE_EVENT_TTL = 5.5

local function draw_tactical_event(gui, scale, event, mission_time, project, layer, alpha_mult)
	if not event or type(event.x) ~= "number" or type(event.y) ~= "number" then
		return nil
	end

	local changed_at = tonumber(event.changed_at)
	local age = changed_at and math.max(0, (mission_time or changed_at) - changed_at) or 0

	if age > OBJECTIVE_EVENT_TTL then
		return nil
	end

	local mx, my = project(event.x, event.y, event.z)

	if not mx then
		return nil
	end

	local label = event.label or "NEW OBJECTIVE"
	local rgb = label == "EXTRACTION OPEN" and { 242, 204, 92 }
		or label == "ROUTE SEALED" and { 242, 74, 50 }
		or { 82, 238, 190 }
	local life = 1 - age / OBJECTIVE_EVENT_TTL
	local base_phase = (age * 0.72) % 1

	for i = 0, 2 do
		local phase = (base_phase + i / 3) % 1
		local radius = 9 + phase * 34
		local a = 190 * life * (1 - phase * 0.55) * alpha_mult

		draw_circle_outline(gui, scale, mx, my, radius, 1.6, 20, layer + i,
			Color(a, rgb[1], rgb[2], rgb[3]))
	end

	local bracket = 9 + math.sin(age * 5) * 1.5

	draw_line(gui, scale, mx - bracket, my, mx - 3, my, 1.5, layer + 4, Color(210 * life * alpha_mult, rgb[1], rgb[2], rgb[3]))
	draw_line(gui, scale, mx + 3, my, mx + bracket, my, 1.5, layer + 4, Color(210 * life * alpha_mult, rgb[1], rgb[2], rgb[3]))
	draw_line(gui, scale, mx, my - bracket, mx, my - 3, 1.5, layer + 4, Color(210 * life * alpha_mult, rgb[1], rgb[2], rgb[3]))
	draw_line(gui, scale, mx, my + 3, mx, my + bracket, 1.5, layer + 4, Color(210 * life * alpha_mult, rgb[1], rgb[2], rgb[3]))

	return mx, my - 16, label, rgb, 235 * math.min(1, life * 2) * alpha_mult
end

-- Revision-based settings snapshot. DMF emits setting/reset events and the
-- main module advances a generation, so the renderer only walks DMF's settings
-- store after an actual change instead of re-reading ~70 ids every frame.
local _setting_values = {}
local _setting_loaded = {}
local _setting_generation = -1
local _settings_changed = false
local _colour_cache = {}

-- Must run at the top of every drawn frame so changes invalidate derived map
-- caches on the same frame as the DMF event.
local function advance_setting_frame()
	local generation = 0

	if type(mod.strikemap_settings_generation) == "function" then
		local ok, value = pcall(mod.strikemap_settings_generation)
		generation = ok and tonumber(value) or 0
	end

	_settings_changed = generation ~= _setting_generation

	if _settings_changed then
		_setting_generation = generation
		_setting_values = {}
		_setting_loaded = {}
		_colour_cache = {}
	end
end

-- True for the complete frame after a settings generation change.
local function settings_changed()
	return _settings_changed
end


local function setting(id, default)
	if not _setting_loaded[id] then
		local ok, value = pcall(mod.get, mod, id)

		if not ok then
			value = nil
		end

		_setting_values[id] = value
		_setting_loaded[id] = true
	end

	local value = _setting_values[id]

	if value ~= nil then
		return value
	end

	return default
end

-- A colour option as {r, g, b}: the colour picker's {a, r, g, b}, or a
-- palette name from older saves / older DMF builds. Cached per generation.
local function colour_setting(id, fallback_name)
	local cached = _colour_cache[id]

	if cached then
		return cached
	end

	local r, g, b = Shared.rgb_of(setting(id, nil))
	local rgb = r and { r, g, b } or palette_rgb(fallback_name or Shared.COLOR_SETTINGS[id], "white")

	_colour_cache[id] = rgb

	return rgb
end

-- Localized HUD strings, looked up once each (formatted ones every call).
local _hud_text = {}

local function hud_text(key, ...)
	local n = select("#", ...)

	if n == 0 and _hud_text[key] then
		return _hud_text[key]
	end

	local ok, text = pcall(mod.localize, mod, key, ...)

	if not ok or type(text) ~= "string" or text == "" or text:find("^<") then
		text = key
	end

	if n == 0 then
		_hud_text[key] = text
	end

	return text
end

-- Event identifiers from the tracker -> HUD text keys.
local EVENT_TEXT = {
	["EXTRACTION OPEN"] = "hud_extraction_open",
	["NEW OBJECTIVE"] = "hud_new_objective",
	["ACCESS GRANTED"] = "hud_access_granted",
	["ROUTE SEALED"] = "hud_route_sealed",
	["ROUTE LOCKED"] = "hud_route_locked",
	["ROUTE OPEN"] = "hud_access_open",
}

local function event_text(label)
	local key = EVENT_TEXT[label]

	return key and hud_text(key) or label
end

-- Cosmetic overlays (rear fade, lamp glow, decorative theme rings) are pure
-- triangle cost and carry no map data, so they are the first thing a player
-- short on frames should be able to turn down.
local function effects_quality()
	local q = setting("perf_effects_quality", "high")

	return q == "low" and "low" or q == "off" and "off" or "high"
end

-- Multiplier on step/segment counts for those overlays.
local function effects_scale()
	return effects_quality() == "low" and 0.5 or 1
end

-- Darktide exposes the same archetype symbols used by its nameplates as font
-- glyphs. Resolve them from the Player first, with the live unit-data extension
-- as a fallback for bots / partially replicated profiles. Archetype never
-- changes mid-mission, so a resolved glyph is memoised per player object
-- (weak-keyed; unresolved lookups retry so late-replicating profiles fill in).
local _archetype_icon_cache = setmetatable({}, { __mode = "k" })

local function player_archetype_icon(player)
	local icons = UISettings and UISettings.archetype_font_icon

	if not player or type(icons) ~= "table" then
		return nil
	end

	local cached = _archetype_icon_cache[player]

	if cached then
		return cached
	end

	local archetype
	local ok, value = pcall(function()
		return player.archetype_name and player:archetype_name()
	end)

	if ok then
		archetype = value
	end

	if type(archetype) ~= "string" then
		ok, value = pcall(function()
			local profile = player.profile and player:profile()
			local arch = profile and profile.archetype

			return arch and (arch.name or arch.archetype_name)
		end)

		if ok then
			archetype = value
		end
	end

	if type(archetype) ~= "string" then
		ok, value = pcall(function()
			local unit = player.player_unit
			local ext = unit and ScriptUnit.has_extension(unit, "unit_data_system")

			return ext and ext.archetype_name and ext:archetype_name()
		end)

		if ok then
			archetype = value
		end
	end

	local icon = type(archetype) == "string" and icons[archetype] or nil

	if icon then
		_archetype_icon_cache[player] = icon
	end

	return icon
end

local function draw_arc_outline(gui, scale, ox, oy, radius, thickness, progress, layer, color)
	progress = math.max(0, math.min(1, tonumber(progress) or 0))

	if progress <= 0 then
		return
	end

	local segments = 20
	local count = math.max(1, math.ceil(segments * progress))
	local start = -math.pi * 0.5
	local previous_x, previous_y = ox + math.cos(start) * radius, oy + math.sin(start) * radius

	for i = 1, count do
		local p = math.min(progress, i / segments)
		local angle = start + p * math.pi * 2
		local x, y = ox + math.cos(angle) * radius, oy + math.sin(angle) * radius

		draw_line(gui, scale, previous_x, previous_y, x, y, thickness, layer, color)
		previous_x, previous_y = x, y
	end
end

-- teammate_live_status helpers, hoisted to file scope: the old anonymous
-- pcall closures were re-created per teammate per frame (GC churn + trace
-- aborts on the hot path).
local function ally_status_health(unit, status)
	local health = ScriptUnit.has_extension(unit, "health_system")

	if health and health.current_health_percent then
		status.health = health:current_health_percent()
	end
end

-- Character states the game itself flags as "needs help" (PlayerUnitStatus).
local NEEDS_HELP = {
	knocked_down = true, netted = true, pounced = true, mutant_charged = true, warp_grabbed = true,
	consumed = true, grabbed = true, ledge_hanging = true, hogtied = true,
}

local function ally_status_state(unit, status)
	local unit_data = ScriptUnit.has_extension(unit, "unit_data_system")

	if unit_data then
		local character_state = unit_data:read_component("character_state")
		local state_name = character_state and character_state.state_name

		status.state = NEEDS_HELP[state_name] and state_name or nil
		status.downed = status.state ~= nil

		local ok, disabled = pcall(unit_data.read_component, unit_data, "disabled_character_state")

		if ok and type(disabled) == "table" and disabled.is_disabled then
			status.state = status.state or disabled.disabling_type or "disabled"
			status.downed = true
			status.captor = disabled.disabling_unit
		end
	end

	return unit_data
end

local function ally_status_facing(unit, status)
	local forward = Quaternion.forward(Unit.world_rotation(unit, 1))
	local len = math.sqrt(forward.x * forward.x + forward.y * forward.y)

	if len > 0.001 then
		status.fx, status.fy = forward.x / len, forward.y / len
	end
end

local function ally_slot_badge(visual, inventory, status, slot_name)
	local item = visual.item_from_slot and visual:item_from_slot(slot_name)
	local template = visual.weapon_template_from_slot and visual:weapon_template_from_slot(slot_name)
	local inventory_name = inventory and inventory[slot_name]
	local equipped = item ~= nil or template ~= nil
		or inventory_name ~= nil and inventory_name ~= "not_equipped" and inventory_name ~= "none"

	if not equipped then
		return
	end

	local material = template and template.hud_icon_small
	local name = string.lower(tostring(item and item.name or inventory_name or "")
		.. " " .. tostring(template and (template.name or template.swap_pickup_name or template.give_pickup_name) or ""))
	local badge

	if material and material:find("party_grimoire", 1, true) or name:find("grimoire", 1, true) then
		badge = { kind = "grimoire", material = material or "content/ui/materials/icons/pocketables/hud/small/party_grimoire" }
	elseif material and material:find("party_scripture", 1, true)
		or name:find("scripture", 1, true) or name:find("tome", 1, true) then
		badge = { kind = "scripture", material = material or "content/ui/materials/icons/pocketables/hud/small/party_scripture" }
	elseif slot_name == "slot_luggable" then
		badge = { kind = name:find("battery", 1, true) and "battery" or "objective" }
	elseif name:find("objective", 1, true) or name:find("communication", 1, true)
		or name:find("device", 1, true) or name:find("decoder", 1, true)
		or name:find("prismata", 1, true) or name:find("loot_crate", 1, true) then
		badge = { kind = "objective", material = material }
	end

	if badge and #status.badges < 2 then
		status.badges[#status.badges + 1] = badge
	end
end

local function ally_status_badges(unit, unit_data, status)
	local visual = ScriptUnit.has_extension(unit, "visual_loadout_system")
	local inventory = unit_data and unit_data:read_component("inventory")

	if not visual then
		return
	end

	ally_slot_badge(visual, inventory, status, "slot_luggable")
	ally_slot_badge(visual, inventory, status, "slot_pocketable")
	ally_slot_badge(visual, inventory, status, "slot_pocketable_small")
end

-- Health/state/badge reads are cached per unit for perf_ally_status_rate ms
-- (0 = every frame). Facing is ALWAYS re-read so ally arrows stay smooth.
-- Callers without a clock (offline harness) bypass the cache entirely.
local _ally_status_cache = setmetatable({}, { __mode = "k" })

local function teammate_live_status(unit, now)
	local rate = setting("perf_ally_status_rate", 100)

	if now and type(rate) == "number" and rate > 0 then
		local entry = _ally_status_cache[unit]

		if entry then
			local age = now - entry.at

			if age >= 0 and age * 1000 < rate then
				pcall(ally_status_facing, unit, entry.status)

				return entry.status
			end
		end
	end

	local status = { health = nil, downed = false, state = nil, captor = nil, fx = 0, fy = 1, badges = {} }

	pcall(ally_status_health, unit, status)

	local ok, unit_data = pcall(ally_status_state, unit, status)

	pcall(ally_status_facing, unit, status)
	pcall(ally_status_badges, unit, ok and unit_data or nil, status)

	if now and type(rate) == "number" and rate > 0 then
		_ally_status_cache[unit] = { status = status, at = now }
	end

	return status
end

mod.__test_teammate_live_status = teammate_live_status

-- Teammate marker furniture around the class disc:
--   slot-colour ring (solid in coherency, dashed when they have drifted
--   out), health arc (only once they are hurt, so a healthy squad stays
--   quiet), facing nub, and a red pulse while they need help.
local HEALTH_RGB_HIGH, HEALTH_RGB_MID, HEALTH_RGB_LOW = { 96, 220, 130 }, { 255, 190, 70 }, { 255, 92, 74 }
local DISTRESS_RGB = { 255, 62, 48 }

local function draw_ally_status(gui, scale, mx, my, status, rgb, dirx, diry, t, layer, alpha_mult, radius, dashed)
	radius = radius or 9

	local ring = Color(235 * alpha_mult, rgb[1], rgb[2], rgb[3])

	if dashed then
		local step = math.pi * 2 / 10

		for k = 0, 9 do
			draw_ring(gui, scale, mx, my, radius - 1.8, radius, 2, layer, ring, k * step, k * step + step * 0.55)
		end
	else
		draw_ring(gui, scale, mx, my, radius - 1.8, radius, 20, layer, ring)
	end

	local hp = type(status.health) == "number" and math.max(0, math.min(1, status.health)) or 1

	if setting("show_ally_health", true) ~= false and (status.downed or hp < 0.995) then
		local health_rgb = hp > 0.5 and HEALTH_RGB_HIGH or hp > 0.25 and HEALTH_RGB_MID or HEALTH_RGB_LOW
		local r_in, r_out = radius + 1.4, radius + 3.6
		local top = -math.pi * 0.5

		draw_ring(gui, scale, mx, my, r_in - 0.8, r_out + 0.8, 22, layer, Color(170 * alpha_mult, 6, 9, 9))

		if status.downed then
			local pulse = 0.65 + 0.35 * math.abs(math.sin((t or 0) * 5))

			draw_ring(gui, scale, mx, my, r_in, r_out, 22, layer + 1,
				Color(240 * pulse * alpha_mult, DISTRESS_RGB[1], DISTRESS_RGB[2], DISTRESS_RGB[3]))
		elseif hp > 0.005 then
			draw_ring(gui, scale, mx, my, r_in, r_out, math.max(3, math.ceil(22 * hp)), layer + 1,
				Color(240 * alpha_mult, health_rgb[1], health_rgb[2], health_rgb[3]), top, top + hp * math.pi * 2)
		end
	end

	if setting("show_ally_facing", true) ~= false and not status.downed and dirx and diry then
		local len = math.sqrt(dirx * dirx + diry * diry)

		if len > 0.001 then
			dirx, diry = dirx / len, diry / len

			local qx, qy = -diry, dirx
			local base = radius + 0.6
			local tip = radius + 5.4

			draw_tri(gui, scale,
				mx + dirx * (tip + 1.4), my + diry * (tip + 1.4),
				mx + dirx * (base - 0.6) + qx * 4.4, my + diry * (base - 0.6) + qy * 4.4,
				mx + dirx * (base - 0.6) - qx * 4.4, my + diry * (base - 0.6) - qy * 4.4,
				layer + 2, Color(200 * alpha_mult, KEY_RGB[1], KEY_RGB[2], KEY_RGB[3]))
			draw_tri(gui, scale,
				mx + dirx * tip, my + diry * tip,
				mx + dirx * base + qx * 3.1, my + diry * base + qy * 3.1,
				mx + dirx * base - qx * 3.1, my + diry * base - qy * 3.1,
				layer + 3, Color(245 * alpha_mult, rgb[1], rgb[2], rgb[3]))
		end
	end

	if setting("show_ally_distress", true) ~= false and status.downed then
		local p = ((t or 0) * 0.9) % 1

		draw_ring(gui, scale, mx, my, radius + 4 + p * 14, radius + 5.6 + p * 14, 24, layer + 3,
			Color(200 * (1 - p) * alpha_mult, DISTRESS_RGB[1], DISTRESS_RGB[2], DISTRESS_RGB[3]))
	end
end

local function draw_ally_badges(element, gui, scale, mx, my, badges, layer, alpha_mult)
	if setting("show_ally_badges", true) == false or type(badges) ~= "table" then
		return
	end

	for i = 1, math.min(2, #badges) do
		local badge = badges[i]
		local bx, by = mx + 9 + (i - 1) * 10, my - 9

		if badge.kind == "grimoire" then
			draw_symbol(gui, scale, "book", bx, by, 10, { 168, 116, 240 }, 245 * alpha_mult, layer)
		elseif badge.kind == "scripture" then
			draw_symbol(gui, scale, "book", bx, by, 10, { 240, 200, 110 }, 245 * alpha_mult, layer)
		elseif badge.kind == "battery" then
			draw_rect(gui, scale, bx - 4.2, by - 3.6, 8.4, 8.2, layer, Color(230 * alpha_mult, 7, 10, 10))
			draw_rect(gui, scale, bx - 3, by - 2.4, 6, 5.8, layer + 1, Color(245 * alpha_mult, 238, 176, 64))
			draw_rect(gui, scale, bx - 1.2, by - 4.6, 2.4, 1.6, layer + 1, Color(245 * alpha_mult, 238, 176, 64))
		else
			draw_symbol(gui, scale, "objective", bx, by, 9, { 242, 204, 92 }, 245 * alpha_mult, layer)
		end
	end
end

local function texture_widget_definition(default_material)
	return UIWidget.create_definition({
		{
			pass_type = "texture",
			value = default_material or MAT.panel_fill,
			value_id = "icon",
			style_id = "icon",
			style = {
				size = { 24, 24 },
				offset = { 0, 0, 0 },
				color = { 255, 255, 255, 255 },
			},
		},
	}, "screen")
end

local function icon_widget_definition()
	return texture_widget_definition(MAT.enemy)
end

local function text_widget_definition()
	return UIWidget.create_definition({
		{
			pass_type = "text",
			value = "",
			value_id = "text",
			style_id = "text",
			style = {
				font_size = 14,
				font_type = "machine_medium",
				text_color = { 255, 255, 255, 255 },
				text_horizontal_alignment = "center",
				text_vertical_alignment = "center",
				size = { 120, 20 },
				offset = { 0, 0, ICON_LAYER + 2 },
			},
		},
	}, "screen")
end

local _no_map_text

local function no_map_text()
	if not _no_map_text then
		local ok, text = pcall(function()
			return mod:localize("hud_no_floor_plan")
		end)

		if ok and type(text) == "string" and not text:find("^<") then
			_no_map_text = text
		else
			_no_map_text = "NO FLOOR PLAN - MARKERS ONLY"
		end
	end

	return _no_map_text
end

-- ---------------------------------------------------------------------------
local StrikemapElement = class("StrikemapElement", "HudElementBase")

function StrikemapElement:init(parent, draw_layer, start_scale)
	local defs = {}

	for i = 1, SKIN_POOL do
		defs["skin_" .. i] = texture_widget_definition(MAT.panel_fill)
	end

	for i = 1, ICON_POOL do
		defs["icon_" .. i] = icon_widget_definition()
	end

	for i = 1, TEXT_POOL do
		defs["text_" .. i] = text_widget_definition()
	end

	StrikemapElement.super.init(self, parent, draw_layer, start_scale, {
		scenegraph_definition = {
			screen = UIWorkspaceSettings.screen,
		},
		widget_definitions = defs,
	})

	self._skin_widgets = {}
	self._icon_widgets = {}
	self._text_widgets = {}

	for i = 1, SKIN_POOL do
		self._skin_widgets[i] = self._widgets_by_name["skin_" .. i]
	end

	for i = 1, ICON_POOL do
		self._icon_widgets[i] = self._widgets_by_name["icon_" .. i]
	end

	for i = 1, TEXT_POOL do
		self._text_widgets[i] = self._widgets_by_name["text_" .. i]
	end

	self._skins_used = 0
	self._icons_used = 0
	self._texts_used = 0
	self._seen = {}
	self._frame = 0

	mod._element_inited = true
end

-- Full override: widgets are a pool positioned per frame, so the base class
-- must not draw them all blindly.
function StrikemapElement:_draw_widgets(dt, t, input_service, ui_renderer, render_settings)
	-- Opens a new settings-snapshot generation: the first setting() call for an
	-- id this frame fetches it, the rest read the cached value.
	advance_setting_frame()

	self._skins_used = 0
	self._icons_used = 0
	self._texts_used = 0

	local ok, err = pcall(self._draw_map, self, ui_renderer, render_settings, t)

	if not ok then
		mod._element_error = err
	end

	mod._draw_ticks = (mod._draw_ticks or 0) + 1

	for i = 1, self._skins_used do
		UIWidget.draw(self._skin_widgets[i], ui_renderer)
	end

	for i = 1, self._icons_used do
		UIWidget.draw(self._icon_widgets[i], ui_renderer)
	end

	for i = 1, self._texts_used do
		UIWidget.draw(self._text_widgets[i], ui_renderer)
	end
end

function StrikemapElement:_queue_skin(material, x, y, w, h, rgba, layer)
	local used = self._skins_used + 1

	if used > SKIN_POOL then
		return
	end

	self._skins_used = used

	local widget = self._skin_widgets[used]
	local style = widget.style.icon

	widget.content.icon = material
	style.size[1] = w
	style.size[2] = h
	style.offset[1] = x
	style.offset[2] = y
	style.offset[3] = layer
	style.color[1] = rgba[1]
	style.color[2] = rgba[2]
	style.color[3] = rgba[3]
	style.color[4] = rgba[4]
	widget.dirty = true
end

-- Queue a pooled text widget. Centred at x, y by default; align "left" anchors
-- the text box's left edge at x instead.
function StrikemapElement:_queue_text(text, x, y, w, h, font_size, rgb, alpha, layer, align)
	local used = self._texts_used + 1

	if used > TEXT_POOL then
		return
	end

	self._texts_used = used

	local widget = self._text_widgets[used]
	local style = widget.style.text

	widget.content.text = text
	style.font_size = font_size
	style.size[1] = w
	style.size[2] = h
	style.offset[1] = align == "left" and x or (x - w * 0.5)
	style.offset[2] = y - h * 0.5
	style.offset[3] = layer or (ICON_LAYER + 2)
	style.text_horizontal_alignment = align or "center"
	style.text_color[1] = alpha
	style.text_color[2] = rgb[1]
	style.text_color[3] = rgb[2]
	style.text_color[4] = rgb[3]
	widget.dirty = true
end

-- Queue a pooled icon widget at panel position x, y (centre), virtual px.
function StrikemapElement:_queue_icon(material, x, y, size, rgb, alpha, layer)
	local used = self._icons_used + 1

	if used > ICON_POOL then
		return
	end

	self._icons_used = used

	local widget = self._icon_widgets[used]
	local style = widget.style.icon

	widget.content.icon = material
	style.size[1] = size
	style.size[2] = size
	style.offset[1] = x - size * 0.5
	style.offset[2] = y - size * 0.5
	style.offset[3] = layer or ICON_LAYER
	style.color[1] = alpha
	style.color[2] = rgb[1]
	style.color[3] = rgb[2]
	style.color[4] = rgb[3]
	widget.dirty = true
end

-- Parse a cell's packed "1,5,9,..." index string on first use. Runtime maps
-- may already contain numeric lists, so both representations share one path.
local function indexed_ids(cells, cache, key)
	local cached = cache[key]

	if cached ~= nil then
		return cached ~= false and cached or nil
	end

	local packed = cells[key]

	if type(packed) == "table" then
		cache[key] = packed
		return packed
	end

	if type(packed) ~= "string" then
		cache[key] = false
		return nil
	end

	local ids = {}
	local n = 0

	for num in packed:gmatch("[^,]+") do
		n = n + 1
		ids[n] = tonumber(num)
	end

	cache[key] = ids

	return ids
end

local function cell_ids(map, key)
	return indexed_ids(map.cells, map.cell_cache, key)
end

local function add_segment_to_grid(grid, cell, idx, x1, y1, x2, y2, cache)
	local gx0, gx1 = math.floor(math.min(x1, x2) / cell), math.floor(math.max(x1, x2) / cell)
	local gy0, gy1 = math.floor(math.min(y1, y2) / cell), math.floor(math.max(y1, y2) / cell)

	for gx = gx0, gx1 do
		for gy = gy0, gy1 do
			local key = gx .. ":" .. gy
			local ids = grid[key]

			if not ids then
				ids = {}
				grid[key] = ids

				-- A growing map can fill a cell the reader already cached as
				-- empty; drop that negative entry so the new lines show up.
				if cache and cache[key] == false then
					cache[key] = nil
				end
			end

			ids[#ids + 1] = idx
		end
	end
end

local function quantized_point_key(x, y)
	return math.floor(x * 20 + 0.5) .. ":" .. math.floor(y * 20 + 0.5)
end

-- Triangles folded into the vector layer per call. The layer used to be
-- rebuilt from scratch on every geometry revision, which on a growing
-- Expedition map meant a second-long hitch roughly once a second.
local VECTOR_TRIS_PER_FRAME = 1500

-- Expeditions grow their mesh at runtime, and legacy v1 maps have no baked
-- vector layer. Both get the same persistent world-space representation,
-- built incrementally: each call folds in the next slice of triangles, and a
-- wall edge that a later triangle closes is marked dead instead of forcing a
-- rebuild. Nothing here depends on the camera or viewport.
local function ensure_floor_vectors(map)
	if not map._fv and type(map.s) == "table" and (map.contour_count or 0) > 0
		and ((map.format_version or 1) >= 4 or (map.hatch_count or 0) > 0 and (map.format_version or 1) >= 3) then
		return
	end

	local fv = map._fv

	if not fv then
		fv = { processed = 0, buckets = {} }
		map._fv = fv
		map.c, map.contour_count, map.contour_cells, map.contour_cell_cache = {}, 0, {}, {}
		map.s, map.stair_count, map.stair_cells, map.stair_cell_cache = {}, 0, {}, {}
		map.h, map.hatch_count, map.hatch_cells, map.hatch_cell_cache = {}, 0, {}, {}
		map.contour_dead = {}
	end

	local tri_count = map.tri_count or 0

	if fv.processed >= tri_count then
		return
	end

	local tris = map.t
	local cell = map.grid_cell or 16
	local spacing = map.hatch_spacing or 2
	local buckets = fv.buckets
	local c, s, h = map.c, map.s, map.h
	local dead = map.contour_dead

	local function add_contour(ax, ay, bx, by, z)
		local n = map.contour_count + 1
		local o = (n - 1) * 5

		c[o + 1], c[o + 2], c[o + 3], c[o + 4], c[o + 5] = ax, ay, bx, by, z
		map.contour_count = n
		add_segment_to_grid(map.contour_cells, cell, n, ax, ay, bx, by, map.contour_cell_cache)

		return n
	end

	local function add_stair(ax, ay, bx, by, z1, z2)
		local n = map.stair_count + 1
		local o = (n - 1) * 6

		s[o + 1], s[o + 2], s[o + 3], s[o + 4], s[o + 5], s[o + 6] = ax, ay, bx, by, z1, z2
		map.stair_count = n
		add_segment_to_grid(map.stair_cells, cell, n, ax, ay, bx, by, map.stair_cell_cache)
	end

	local function add_hatch(ax, ay, bx, by, z)
		local n = map.hatch_count + 1
		local o = (n - 1) * 5

		h[o + 1], h[o + 2], h[o + 3], h[o + 4], h[o + 5] = ax, ay, bx, by, z
		map.hatch_count = n
		add_segment_to_grid(map.hatch_cells, cell, n, ax, ay, bx, by, map.hatch_cell_cache)
	end

	-- An edge seen once is a wall (walkable ground on one side only); the
	-- moment a second triangle shares it, it becomes interior and goes dark.
	local function remember_edge(ax, ay, bx, by, z)
		local ka, kb = quantized_point_key(ax, ay), quantized_point_key(bx, by)
		local key = ka < kb and ka .. "|" .. kb or kb .. "|" .. ka
		local bucket = buckets[key]

		if bucket then
			for i = 1, #bucket do
				local edge = bucket[i]

				if math.abs(edge.z - z) <= 1.8 then
					edge.count = edge.count + 1

					if edge.count == 2 then
						dead[edge.contour] = true
					end

					if math.abs(edge.z - z) >= 0.15 then
						add_stair(ax, ay, bx, by, math.min(edge.z, z), math.max(edge.z, z))
					end

					return
				end
			end
		else
			bucket = {}
			buckets[key] = bucket
		end

		bucket[#bucket + 1] = { z = z, count = 1, contour = add_contour(ax, ay, bx, by, z) }
	end

	local hx, hy = {}, {}

	local function hatch_triangle(ax, ay, bx, by, cx, cy, z)
		local min_k = math.min(ax + ay, bx + by, cx + cy)
		local max_k = math.max(ax + ay, bx + by, cx + cy)
		local k = math.ceil(min_k / spacing) * spacing

		while k <= max_k + 0.001 do
			local n = 0

			local function intersect(x1, y1, x2, y2)
				local d = (x2 + y2) - (x1 + y1)

				if math.abs(d) < 0.00001 then return end

				local u = (k - x1 - y1) / d

				if u < -0.001 or u > 1.001 then return end

				local x, y = x1 + (x2 - x1) * u, y1 + (y2 - y1) * u

				if n == 0 or math.abs(x - hx[1]) + math.abs(y - hy[1]) > 0.02 then
					n = n + 1
					hx[n], hy[n] = x, y
				end
			end

			intersect(ax, ay, bx, by)
			intersect(bx, by, cx, cy)
			intersect(cx, cy, ax, ay)

			if n >= 2 then
				add_hatch(hx[1], hy[1], hx[2], hy[2], z)
			end

			k = k + spacing
		end
	end

	local stop = math.min(tri_count, fv.processed + VECTOR_TRIS_PER_FRAME)

	for idx = fv.processed + 1, stop do
		local o = (idx - 1) * 7
		local ax, ay = tris[o + 1], tris[o + 2]
		local bx, by = tris[o + 3], tris[o + 4]
		local cx, cy = tris[o + 5], tris[o + 6]
		local z = tris[o + 7]

		remember_edge(ax, ay, bx, by, z)
		remember_edge(bx, by, cx, cy, z)
		remember_edge(cx, cy, ax, ay, z)
		hatch_triangle(ax, ay, bx, by, cx, cy, z)
	end

	fv.processed = stop
	map._floor_vector_revision = map.revision or 0
end

local function point_in_triangle_2d(px, py, ax, ay, bx, by, cx, cy)
	local d1 = (px - bx) * (ay - by) - (ax - bx) * (py - by)
	local d2 = (px - cx) * (by - cy) - (bx - cx) * (py - cy)
	local d3 = (px - ax) * (cy - ay) - (cx - ax) * (py - ay)
	local has_negative = d1 < -0.0001 or d2 < -0.0001 or d3 < -0.0001
	local has_positive = d1 > 0.0001 or d2 > 0.0001 or d3 > 0.0001

	return not (has_negative and has_positive)
end

-- Unit.world_position is not guaranteed to use the same vertical origin as
-- the baked navigation mesh. Find the walkable triangle under the player and
-- use its Z as the tier baseline; this prevents a small origin offset from
-- making an entire walkway look above/below the player.
local function current_floor_reference(map, tris, cell, px, py, pz)
	local ids = cell_ids(map, math.floor(px / cell) .. ":" .. math.floor(py / cell))

	if not ids then
		return pz
	end

	local best_z
	local best_vertical = math.huge
	local nearby_z
	local nearby_score = math.huge

	for i = 1, #ids do
		local base = (ids[i] - 1) * 7
		local tz = tris[base + 7]

		if tz then
			local ax, ay = tris[base + 1], tris[base + 2]
			local bx, by = tris[base + 3], tris[base + 4]
			local cx, cy = tris[base + 5], tris[base + 6]
			local vertical = math.abs(tz - pz)

			if point_in_triangle_2d(px, py, ax, ay, bx, by, cx, cy) then
				if vertical < best_vertical then
					best_vertical, best_z = vertical, tz
				end
			else
				local tx, ty = (ax + bx + cx) / 3, (ay + by + cy) / 3
				local horizontal_sq = (tx - px) * (tx - px) + (ty - py) * (ty - py)
				local score = horizontal_sq + vertical * vertical

				if horizontal_sq <= 16 and score < nearby_score then
					nearby_score, nearby_z = score, tz
				end
			end
		end
	end

	-- A containing triangle far below the player means an overhang or hole
	-- edge (the pit floor "contains" the player's xy) - never let it hijack
	-- the reference or the whole map re-tiers around the pit and blanks.
	local best = best_z or nearby_z or pz

	if best_z and math.abs(best_z - pz) > 4 and nearby_z
		and math.abs(nearby_z - pz) < math.abs(best_z - pz) then
		best = nearby_z
	end

	if math.abs(best - pz) > 4 then
		best = pz
	end

	return best
end

local function elevation_tier(dz)
	if dz < -FAR_BELOW_DZ then
		return "far_below"
	elseif dz < -CURRENT_FLOOR_DZ then
		return "below"
	elseif dz <= CURRENT_FLOOR_DZ then
		return "current"
	end

	return "above"
end

-- Blend the active deck into the neighbouring treatment over a narrow height
-- band. Ramps and stairs then crossfade across successive navmesh triangles
-- instead of flipping an entire walkway on a single frame.
local function tactical_floor_blend(dz)
	local distance = math.abs(dz)
	local start = CURRENT_FLOOR_DZ - FLOOR_CROSSFADE_DZ
	local finish = CURRENT_FLOOR_DZ + FLOOR_CROSSFADE_DZ

	if distance <= start then
		return 1
	elseif distance >= finish then
		return 0
	end

	local p = (distance - start) / (finish - start)

	-- Smoothstep avoids a visible opacity kink at either end of the band.
	return 1 - p * p * (3 - 2 * p)
end

local function smoothed_floor_reference(self, map, target_z, now)
	local clock = now or 0

	-- Only a new map snaps the floor. A growing Expedition map bumps its
	-- revision about once a second, and snapping on that made the whole
	-- plan flicker between floor treatments while you walked.
	if self._floor_map ~= map or not self._display_floor_z then
		self._floor_map = map
		self._display_floor_z = target_z
		self._floor_clock = clock
	else
		local dt = math.max(0, math.min(0.1, clock - (self._floor_clock or clock)))
		local alpha = 1 - math.exp(-dt / 0.24)
		self._display_floor_z = self._display_floor_z + (target_z - self._display_floor_z) * alpha
		self._floor_clock = clock
	end

	return self._display_floor_z
end

local function nearby_ramp_transitions(map, px, py)
	if not map.r or (map.transition_count or 0) == 0 then
		return nil
	end

	local cell = map.grid_cell or 16
	local gx, gy = math.floor(px / cell), math.floor(py / cell)
	local found, seen = {}, {}

	for ix = gx - 1, gx + 1 do
		for iy = gy - 1, gy + 1 do
			local ids = indexed_ids(map.transition_cells, map.transition_cell_cache, ix .. ":" .. iy)

			if ids then
				for i = 1, #ids do
					local id = ids[i]

					if not seen[id] then
						seen[id] = true
						found[#found + 1] = id
					end
				end
			end
		end
	end

	return found
end

-- A fine Z band still quantizes a continuous ramp into slices. Near a baked
-- boundary contact, gently pull adjacent slices into the current treatment.
-- Stacked decks do not get transition records, so they remain separated.
local function ramp_adjusted_dz(map, ramp_ids, wx, wy, tz, px, py, floor_z)
	local dz = tz - floor_z

	if not ramp_ids then
		return dz
	end

	for i = 1, #ramp_ids do
		local o = (ramp_ids[i] - 1) * 4
		local rx, ry = map.r[o + 1], map.r[o + 2]
		local z1, z2 = map.r[o + 3], map.r[o + 4]
		local pd = math.sqrt((px - rx) * (px - rx) + (py - ry) * (py - ry))
		local sd = math.sqrt((wx - rx) * (wx - rx) + (wy - ry) * (wy - ry))

		if pd < 14 and sd < 18
			and math.min(math.abs(tz - z1), math.abs(tz - z2)) < 0.75
			and math.min(math.abs(floor_z - z1), math.abs(floor_z - z2)) < 1.8 then
			local proximity = 1 - math.max(pd / 14, sd / 18)
			dz = dz * (1 - proximity * 0.72)
		end
	end

	return dz
end

local function collect_indexed_ids(cells, cache, cell, x0, y0, x1, y1)
	local ids, seen = {}, {}

	for gx = math.floor(x0 / cell), math.floor(x1 / cell) do
		for gy = math.floor(y0 / cell), math.floor(y1 / cell) do
			local found = indexed_ids(cells, cache, gx .. ":" .. gy)

			if found then
				for i = 1, #found do
					local id = found[i]

					if not seen[id] then
						seen[id] = true
						ids[#ids + 1] = id
					end
				end
			end
		end
	end

	return ids
end

local function smoothstep01(p)
	if p <= 0 then
		return 0
	elseif p >= 1 then
		return 1
	end

	return p * p * (3 - 2 * p)
end

-- Transition anchors (rdata) each cover ~1.4m of height: a long staircase is
-- a CHAIN of them. Only the connected chain describes the full climb, so the
-- chain decides "the player is on this flight" while each anchor's own z
-- slice decides which geometry lights - a deck stacked over the flight's top
-- must not light from its bottom.
local CHAIN_LINK_XY_SQ = 49 -- 7m
local CHAIN_LINK_Z = 1.2
local CHAIN_ACTIVE_Z = 1.8
local CORRIDOR_NEAR = 4.5
local CORRIDOR_FAR = 10.5
local CORRIDOR_ANCHOR_CAP = 160

local function ensure_stair_chains(map)
	if map._chains_built then
		return
	end

	map._chains_built = true

	local count = map.transition_count or 0
	local r = map.r

	if not r or count == 0 then
		return
	end

	local cell = map.grid_cell or 16
	local parent = {}

	for i = 1, count do
		parent[i] = i
	end

	local function find(a)
		while parent[a] ~= a do
			parent[a] = parent[parent[a]]
			a = parent[a]
		end

		return a
	end

	for i = 1, count do
		local o = (i - 1) * 4
		local xi, yi = r[o + 1], r[o + 2]
		local lo_i = math.min(r[o + 3], r[o + 4])
		local hi_i = math.max(r[o + 3], r[o + 4])
		local gx, gy = math.floor(xi / cell), math.floor(yi / cell)

		for ix = gx - 1, gx + 1 do
			for iy = gy - 1, gy + 1 do
				local ids = indexed_ids(map.transition_cells, map.transition_cell_cache, ix .. ":" .. iy)

				if ids then
					for k = 1, #ids do
						local j = ids[k]

						if j > i then
							local oj = (j - 1) * 4
							local dx, dy = r[oj + 1] - xi, r[oj + 2] - yi

							if dx * dx + dy * dy <= CHAIN_LINK_XY_SQ then
								local lo_j = math.min(r[oj + 3], r[oj + 4])
								local hi_j = math.max(r[oj + 3], r[oj + 4])

								if lo_i - CHAIN_LINK_Z <= hi_j and lo_j - CHAIN_LINK_Z <= hi_i then
									local pa, pb = find(i), find(j)

									if pa ~= pb then
										parent[pa] = pb
									end
								end
							end
						end
					end
				end
			end
		end
	end

	local by_root = {}
	local anchor_chain = {}

	for i = 1, count do
		local root = find(i)
		local chain = by_root[root]

		if not chain then
			chain = { anchors = {}, zlo = math.huge, zhi = -math.huge,
				xmin = math.huge, xmax = -math.huge, ymin = math.huge, ymax = -math.huge }
			by_root[root] = chain
		end

		local o = (i - 1) * 4
		local x, y = r[o + 1], r[o + 2]
		local lo = math.min(r[o + 3], r[o + 4])
		local hi = math.max(r[o + 3], r[o + 4])
		local anchors = chain.anchors
		local n = #anchors

		anchors[n + 1] = x
		anchors[n + 2] = y
		anchors[n + 3] = lo
		anchors[n + 4] = hi

		if lo < chain.zlo then
			chain.zlo = lo
		end

		if hi > chain.zhi then
			chain.zhi = hi
		end

		if x < chain.xmin then chain.xmin = x end
		if x > chain.xmax then chain.xmax = x end
		if y < chain.ymin then chain.ymin = y end
		if y > chain.ymax then chain.ymax = y end

		anchor_chain[i] = chain
	end

	-- Steep chains are real staircases/ramps (metres of climb over a short
	-- run); gentle-terrain chains span the same metres over a whole dune and
	-- must not draw stair ticks.
	for _, chain in pairs(by_root) do
		local span = chain.zhi - chain.zlo
		local extent = math.max(chain.xmax - chain.xmin, chain.ymax - chain.ymin, 3)

		chain.steep = span >= 2.6 and span / extent >= 0.22
	end

	-- Incline ink: build the diagonal slope-hatch vectors ONCE. The baked
	-- polygon-level hatch data skips the thin per-band strips ramps are made
	-- of, so instead the world hatch family (x+y=k) is clipped to every
	-- triangle near a gentle-chain anchor (steep chains keep stair ticks).
	-- Static, world-anchored data - nothing depends on the player.
	local slope_segs = {}
	local slope_grid = {}
	local seen_tri = {}
	local tris = map.t
	local spacing = map.hatch_spacing or 2
	local reach2 = (SLOPE_ANCHOR_RADIUS + 1.0) * (SLOPE_ANCHOR_RADIUS + 1.0)

	local function ink_triangle(ax, ay, bx, by, cx, cy, z)
		local min_k = math.min(ax + ay, bx + by, cx + cy)
		local max_k = math.max(ax + ay, bx + by, cx + cy)
		local k = math.ceil(min_k / spacing) * spacing

		while k <= max_k + 0.001 do
			local hx, hy = {}, {}

			local function intersect(x1, y1, x2, y2)
				local d = (x2 + y2) - (x1 + y1)

				if math.abs(d) < 0.00001 then return end

				local u = (k - x1 - y1) / d

				if u < -0.001 or u > 1.001 then return end

				local x, y = x1 + (x2 - x1) * u, y1 + (y2 - y1) * u

				if #hx == 0 or math.abs(x - hx[1]) + math.abs(y - hy[1]) > 0.02 then
					hx[#hx + 1], hy[#hy + 1] = x, y
				end
			end

			intersect(ax, ay, bx, by)
			intersect(bx, by, cx, cy)
			intersect(cx, cy, ax, ay)

			if #hx >= 2 then
				local n = #slope_segs

				slope_segs[n + 1], slope_segs[n + 2] = hx[1], hy[1]
				slope_segs[n + 3], slope_segs[n + 4] = hx[2], hy[2]
				slope_segs[n + 5] = z
				add_segment_to_grid(slope_grid, cell, n / 5 + 1, hx[1], hy[1], hx[2], hy[2])
			end

			k = k + spacing
		end
	end

	if tris then
		for _, chain in pairs(by_root) do
			if not chain.steep and chain.zhi - chain.zlo >= SLOPE_MIN_SPAN then
				local anchors = chain.anchors

				for k0 = 1, #anchors, 4 do
					local ax0, ay0 = anchors[k0], anchors[k0 + 1]
					local alo, ahi = anchors[k0 + 2], anchors[k0 + 3]
					local gx, gy = math.floor(ax0 / cell), math.floor(ay0 / cell)

					for ix = gx - 1, gx + 1 do
						for iy = gy - 1, gy + 1 do
							local ids = cell_ids(map, ix .. ":" .. iy)

							if ids then
								for i = 1, #ids do
									local idx = ids[i]

									if not seen_tri[idx] then
										local o = (idx - 1) * 7
										local tz = tris[o + 7]

										if tz >= alo - 1.2 and tz <= ahi + 1.2 then
											local mx = (tris[o + 1] + tris[o + 3] + tris[o + 5]) / 3
											local my = (tris[o + 2] + tris[o + 4] + tris[o + 6]) / 3
											local dx, dy = mx - ax0, my - ay0

											if dx * dx + dy * dy <= reach2 then
												seen_tri[idx] = true
												ink_triangle(tris[o + 1], tris[o + 2], tris[o + 3],
													tris[o + 4], tris[o + 5], tris[o + 6], tz)
											end
										end
									end
								end
							end
						end
					end
				end
			end
		end
	end

	map.slope_segs = slope_segs
	map.slope_seg_count = #slope_segs / 5
	map.slope_seg_cells = slope_grid
	map.slope_seg_cell_cache = {}

	map.anchor_chain = anchor_chain
end

-- Contour classification: keep only lines that read as architecture. A true
-- wall has walkable ground on ONE side. Interior band-lines (ground both
-- sides - terracing noise on organic terrain) and small-obstacle outlines
-- (ground reappears within a few metres past the void side - junk, crates)
-- render as scribble and are suppressed; their fill holes still show.
local function walkable_near(map, tris, cell, qx, qy, z)
	local ids = cell_ids(map, math.floor(qx / cell) .. ":" .. math.floor(qy / cell))

	if not ids then
		return false
	end

	for i = 1, #ids do
		local o = (ids[i] - 1) * 7
		local tz = tris[o + 7]

		if tz and tz > z - 2.6 and tz < z + 2.6
			and point_in_triangle_2d(qx, qy, tris[o + 1], tris[o + 2],
				tris[o + 3], tris[o + 4], tris[o + 5], tris[o + 6]) then
			return true
		end
	end

	return false
end

local function classify_contour(map, tris, cell, wx1, wy1, wx2, wy2, tz)
	local dx, dy = wx2 - wx1, wy2 - wy1
	local length = math.sqrt(dx * dx + dy * dy)

	if length < 0.7 then
		return 0
	end

	local mx, my = (wx1 + wx2) * 0.5, (wy1 + wy2) * 0.5
	local nx, ny = -dy / length, dx / length
	local side_a = walkable_near(map, tris, cell, mx + nx * 0.55, my + ny * 0.55, tz)
	local side_b = walkable_near(map, tris, cell, mx - nx * 0.55, my - ny * 0.55, tz)

	if side_a == side_b then
		return 0
	end

	local sign = side_b and 1 or -1

	if walkable_near(map, tris, cell, mx + nx * sign * 1.4, my + ny * sign * 1.4, tz)
		or walkable_near(map, tris, cell, mx + nx * sign * 2.6, my + ny * sign * 2.6, tz)
		or walkable_near(map, tris, cell, mx + nx * sign * 4.2, my + ny * sign * 4.2, tz) then
		return 0
	end

	return 1
end

-- Offline harness hooks; unused by the live HUD.
mod.__test_floor_reference = current_floor_reference
mod.__test_elevation_tier = elevation_tier
mod.__test_floor_blend = tactical_floor_blend
mod.__test_ensure_floor_vectors = ensure_floor_vectors
mod.__test_ensure_stair_chains = ensure_stair_chains
mod.__test_classify_contour = classify_contour

-- Compatibility API support: the vector layers (contours/stairs/hatches come
-- baked or from ensure_floor_vectors; slope ink + chain classification are
-- built lazily at draw time). A geometry-only consumer may request them
-- before this element ever draws, so the builders are exported for
-- get_vector_context() to trigger on demand. Idempotent and static per map.
mod._ensure_map_vectors = function(map)
	ensure_floor_vectors(map)
	ensure_stair_chains(map)
end

-- ---------------------------------------------------------------------------
-- Floor plan. Baked maps (format 4) arrive as LEVELS: whole walkable
-- surfaces that never stack over themselves (tools/rebake_maps.py). The map
-- shows ONE floor: the level you stand on, plus the same-height rooms it
-- opens onto, drawn solid with crisp walls. The floor directly below shows
-- as a faint flat silhouette with no outline, only where your floor does not
-- cover it (so a drop, pit or arena reads as a drop). Nothing above you is
-- drawn; markers up there carry an arrow instead. Nothing is shaded per
-- triangle, nothing is lit, nothing fades in piecemeal: only whole floors
-- ever change state, in one short cross-fade.
-- Runtime-built maps (Expeditions, recorded missions without a bake) have no
-- levels; their triangles are lit by height instead, with the same palette.
-- ---------------------------------------------------------------------------
local PALETTES = {
	slate = { floor = { 90, 101, 98 }, wall = { 224, 220, 200 }, below = { 54, 61, 60 },
		void = { 9, 13, 13 }, frame = { 150, 162, 154 }, text = { 236, 232, 214 } },
	stone = { floor = { 150, 156, 146 }, wall = { 236, 232, 214 }, below = { 78, 84, 82 },
		void = { 9, 13, 13 }, frame = { 150, 162, 154 }, text = { 236, 232, 214 } },
	green = { floor = { 50, 86, 72 }, wall = { 186, 236, 204 }, below = { 30, 50, 44 },
		void = { 6, 14, 11 }, frame = { 104, 176, 142 }, text = { 214, 240, 222 } },
	amber = { floor = { 98, 80, 52 }, wall = { 242, 208, 142 }, below = { 56, 46, 32 },
		void = { 14, 10, 6 }, frame = { 188, 150, 92 }, text = { 246, 226, 186 } },
	mono = { floor = { 88, 88, 88 }, wall = { 232, 232, 232 }, below = { 50, 50, 50 },
		void = { 8, 8, 8 }, frame = { 160, 160, 160 }, text = { 236, 236, 236 } },
}

local FLOOR = {
	LIT_ALPHA = 234,
	OUTLINE_STYLE_FILL = 0.25,  -- "Outlines" floor style: fill strength
	WALL_ALPHA = 240,
	WALL_PX = 1.4,
	LEDGE_ALPHA = 118,          -- an edge you can drop off, not a wall
	LEDGE_PX = 1,
	BELOW_ALPHA = 130,
	BELOW_STOREY = 7,           -- metres: "the floor directly below"
	STEP_ALPHA = 220,
	EASE = 0.16,                -- seconds; floor changes cross-fade this fast
	LIVE_BAND = 1.8,            -- runtime maps: lit within this much height
}

local _palette_cache

local function custom_rgb(id, default_rgb)
	local r, g, b = Shared.rgb_of(setting(id, nil))

	if r then
		return { r, g, b }
	end

	return default_rgb
end

-- The active palette: a preset, or the player's own colours.
local function palette()
	if _palette_cache and not settings_changed() then
		return _palette_cache
	end

	local name = setting("map_palette", "slate")
	local p = PALETTES[name]

	if not p then
		local base = PALETTES.slate

		if name == "custom" then
			local floor = custom_rgb("palette_floor", base.floor)

			p = {
				floor = floor,
				wall = custom_rgb("palette_wall", base.wall),
				void = custom_rgb("palette_void", base.void),
				below = { floor[1] * 0.6, floor[2] * 0.6, floor[3] * 0.6 },
				frame = base.frame,
				text = base.text,
			}
		else
			p = base
		end
	end

	_palette_cache = p

	return p
end

-- Which level the viewer stands on: the triangle under them whose floor is
-- nearest their feet, preferring the level they were already on so stairs
-- and ledges never make the map flicker. Also returns the stack of levels
-- at this spot (bottom to top) and where the current one sits in it.
local function level_under(map, px, py, pz, prefer, stack)
	local tris, tl, cell = map.t, map.tl, map.grid_cell or 16
	local ids = cell_ids(map, math.floor(px / cell) .. ":" .. math.floor(py / cell))

	for k in pairs(stack) do
		stack[k] = nil
	end

	if not ids then
		return nil
	end

	local best, best_score, best_z
	local near, near_score, near_z
	local seen = {}

	for i = 1, #ids do
		local idx = ids[i]
		local o = (idx - 1) * 7
		local tz = tris[o + 7]
		local dz = tz - pz
		local inside = point_in_triangle_2d(px, py, tris[o + 1], tris[o + 2], tris[o + 3], tris[o + 4],
			tris[o + 5], tris[o + 6])

		if inside then
			local lid = tl[idx]

			if not seen[lid] then
				seen[lid] = tz
				stack[#stack + 1] = lid
			end
		end

		if dz > -4.5 and dz < 3.5 then
			local score = (dz >= 0 and dz * 1.6 or -dz) + (tl[idx] == prefer and -1.2 or 0)

			if inside then
				if not best_score or score < best_score then
					best, best_score, best_z = tl[idx], score, tz
				end
			else
				local mx = (tris[o + 1] + tris[o + 3] + tris[o + 5]) / 3 - px
				local my = (tris[o + 2] + tris[o + 4] + tris[o + 6]) / 3 - py
				local d2 = mx * mx + my * my

				if d2 < 25 and (not near_score or score + d2 * 0.1 < near_score) then
					near, near_score, near_z = tl[idx], score + d2 * 0.1, tz
				end
			end
		end
	end

	table.sort(stack, function(a, b)
		return seen[a] < seen[b]
	end)

	if best then
		return best, best_z
	end

	return near, near_z
end

-- Fill alpha for a level that is not lit (0 = not drawn). Only floors below
-- are ever drawn: the one storey directly beneath you, or, with "all",
-- everything down to the Floors Below range, fading with depth.
local function below_alpha(zmax, floor_z, mode, z_below)
	if mode == "off" or zmax > floor_z - 1 then
		return 0
	end

	local distance = floor_z - zmax

	if distance <= FLOOR.BELOW_STOREY then
		return FLOOR.BELOW_ALPHA
	elseif mode ~= "all" or distance > z_below then
		return 0
	end

	return FLOOR.BELOW_ALPHA * (1 - 0.6 * smoothstep01((distance - FLOOR.BELOW_STOREY) / math.max(1, z_below - FLOOR.BELOW_STOREY)))
end

function StrikemapElement:_draw_floor(f)
	local gui, scale, map, am = f.gui, f.scale, f.map, f.am
	local px, py, pz, c, s, ppm = f.px, f.py, f.pz, f.c, f.s, f.ppm
	local left, top, right, bottom = f.left, f.top, f.right, f.bottom
	local cx, cy, round_layout, layer0 = f.cx, f.cy, f.round_layout, f.layer0
	local below_mode, z_below = f.below_mode, f.z_below
	local pal = f.palette
	local fill_scale = f.outline_only and FLOOR.OUTLINE_STYLE_FILL or 1
	local leveled = map.tl ~= nil and map.levels ~= nil

	if not leveled then
		ensure_floor_vectors(map)
	end

	local cell = map.grid_cell or 16
	local tris = map.t
	local tl = map.tl
	local clip_r = f.R - 1
	local clip_r2 = clip_r * clip_r
	local view_radius = (round_layout and (f.R + 6) or (right - left) * 0.7072) / ppm
	local clock = f.now or 0
	local dt = math.max(0, math.min(0.1, clock - (self._floor_clock2 or clock)))
	local ease = 1 - math.exp(-dt / FLOOR.EASE)
	local budget = tonumber(setting("perf_map_tri_budget", MAX_TRIS_PER_FRAME)) or MAX_TRIS_PER_FRAME

	if budget <= 0 then
		budget = math.huge
	end

	self._floor_clock2 = clock

	-- -----------------------------------------------------------------------
	-- Which levels are lit, and the floor height everything is measured from.
	-- -----------------------------------------------------------------------
	local lit = self._lit_levels

	if not lit or self._lit_map ~= map then
		lit = {}
		self._lit_levels = lit
		self._lit_map = map
		self._current_level = nil
		self._floor_stack = {}
		ease = 1
	end

	local floor_z

	if leveled then
		local stack = self._floor_stack
		local current, under_z = level_under(map, px, py, pz, self._current_level, stack)

		current = current or self._current_level
		self._current_level = current
		floor_z = smoothed_floor_reference(self, map, under_z or pz, clock)

		local target = self._lit_target or {}

		for k in pairs(target) do
			target[k] = nil
		end

		if current then
			target[current] = true

			local companions = map.companions and map.companions[current]

			if companions then
				for i = 1, #companions do
					target[companions[i]] = true
				end
			end
		end

		self._lit_target = target

		for lid in pairs(target) do
			if not lit[lid] then
				lit[lid] = 0
			end
		end

		for lid, w in pairs(lit) do
			local goal = target[lid] and 1 or 0

			w = w + (goal - w) * ease

			if goal == 0 and w < 0.004 then
				lit[lid] = nil
			else
				lit[lid] = (goal == 1 and w > 0.996) and 1 or w
			end
		end
	else
		floor_z = smoothed_floor_reference(self, map, current_floor_reference(map, tris, cell, px, py, pz), clock)
	end

	-- -----------------------------------------------------------------------
	-- Geometry in view, cached until the viewer moves ~4 m, grouped by level.
	-- -----------------------------------------------------------------------
	local geo = self._geo_cache
	local geo_key = math.floor(px * 0.25) .. ":" .. math.floor(py * 0.25) .. ":" .. math.floor(view_radius)
		.. ":" .. (map.revision or 0) .. ":" .. (map.contour_count or 0)

	if not geo or geo.map ~= map or geo.key ~= geo_key then
		local margin = 6
		local x0, y0 = px - view_radius - margin, py - view_radius - margin
		local x1, y1 = px + view_radius + margin, py + view_radius + margin
		local tri_ids = collect_indexed_ids(map.cells, map.cell_cache, cell, x0, y0, x1, y1)
		local by_level, level_list

		if leveled then
			by_level, level_list = {}, {}

			for i = 1, #tri_ids do
				local lid = tl[tri_ids[i]]
				local list = by_level[lid]

				if not list then
					list = {}
					by_level[lid] = list
					level_list[#level_list + 1] = lid
				end

				list[#list + 1] = tri_ids[i]
			end
		elseif #tri_ids > budget then
			-- Runtime maps: nearest first, so a budget trims the periphery.
			local d2 = {}

			for i = 1, #tri_ids do
				local o = (tri_ids[i] - 1) * 7
				local mx = (tris[o + 1] + tris[o + 3] + tris[o + 5]) / 3 - px
				local my = (tris[o + 2] + tris[o + 4] + tris[o + 6]) / 3 - py

				d2[tri_ids[i]] = mx * mx + my * my
			end

			table.sort(tri_ids, function(a, b)
				return d2[a] < d2[b]
			end)
		end

		geo = {
			map = map,
			key = geo_key,
			tri_ids = tri_ids,
			by_level = by_level,
			level_list = level_list,
			contour_ids = collect_indexed_ids(map.contour_cells, map.contour_cell_cache, cell, x0, y0, x1, y1),
			flight_ids = map.flight_cells and collect_indexed_ids(map.flight_cells, map.flight_cell_cache, cell,
				x0, y0, x1, y1) or nil,
		}
		self._geo_cache = geo
	end

	local function project(wx, wy)
		local dx, dy = wx - px, wy - py

		return cx + (dx * c - dy * s) * ppm, cy - (dx * s + dy * c) * ppm
	end

	local lit_rgb, lit_alpha = pal.floor, FLOOR.LIT_ALPHA * fill_scale
	local below_rgb = pal.below
	local drawn = 0

	-- One triangle, blended from its below-silhouette look (g_fill alpha) to
	-- the lit floor by w. Silhouettes on layer0+2, lit floor above on +3.
	local function fill(idx, w, g_fill)
		local o = (idx - 1) * 7
		local r, g, b, a

		if w >= 1 or g_fill <= 0 then
			r, g, b, a = lit_rgb[1], lit_rgb[2], lit_rgb[3], lit_alpha * math.min(1, w)
		else
			local u = 1 - w

			r = lit_rgb[1] * w + below_rgb[1] * u
			g = lit_rgb[2] * w + below_rgb[2] * u
			b = lit_rgb[3] * w + below_rgb[3] * u
			a = lit_alpha * w + g_fill * u
		end

		a = a * am

		if a <= 2 then
			return
		end

		local x1, y1 = project(tris[o + 1], tris[o + 2])
		local x2, y2 = project(tris[o + 3], tris[o + 4])
		local x3, y3 = project(tris[o + 5], tris[o + 6])

		if (x1 < left and x2 < left and x3 < left) or (x1 > right and x2 > right and x3 > right)
			or (y1 < top and y2 < top and y3 < top) or (y1 > bottom and y2 > bottom and y3 > bottom) then
			return
		end

		local layer = w >= 0.5 and layer0 + 3 or layer0 + 2
		local color = Color(a, r, g, b)

		if round_layout then
			local d1 = (x1 - cx) * (x1 - cx) + (y1 - cy) * (y1 - cy)
			local d2 = (x2 - cx) * (x2 - cx) + (y2 - cy) * (y2 - cy)
			local d3 = (x3 - cx) * (x3 - cx) + (y3 - cy) * (y3 - cy)

			if d1 <= clip_r2 and d2 <= clip_r2 and d3 <= clip_r2 then
				draw_tri(gui, scale, x1, y1, x2, y2, x3, y3, layer, color)
			else
				draw_tri_clipped_circle(gui, scale, x1, y1, x2, y2, x3, y3, cx, cy, clip_r, layer, color)
			end
		elseif x1 >= left and x1 <= right and y1 >= top and y1 <= bottom
			and x2 >= left and x2 <= right and y2 >= top and y2 <= bottom
			and x3 >= left and x3 <= right and y3 >= top and y3 <= bottom then
			draw_tri(gui, scale, x1, y1, x2, y2, x3, y3, layer, color)
		else
			draw_tri_clipped(gui, scale, x1, y1, x2, y2, x3, y3, left, top, right, bottom, layer, color)
		end

		drawn = drawn + 1
	end

	-- -----------------------------------------------------------------------
	-- Fills. Lit floors always draw whole. Floors below draw nearest first
	-- and only whole: a triangle budget drops a far deck, never bites a
	-- ragged edge out of a shape.
	-- -----------------------------------------------------------------------
	local shown = {}

	if leveled then
		local by_level, level_list = geo.by_level, geo.level_list
		local levels = map.levels
		local ghosts = self._ghost_queue or {}
		local ghost_dist = self._ghost_dist or {}
		local ghost_fill = self._ghost_fill or {}
		local n_ghosts = 0

		self._ghost_queue, self._ghost_dist, self._ghost_fill = ghosts, ghost_dist, ghost_fill

		for i = 1, #level_list do
			local lid = level_list[i]
			local w = lit[lid] or 0
			local g_fill = 0

			if w < 1 then
				g_fill = below_alpha(levels[(lid - 1) * 3 + 2] or floor_z, floor_z, below_mode, z_below)
			end

			if w > 0 then
				local list = by_level[lid]

				for k = 1, #list do
					fill(list[k], w, g_fill)
				end

				shown[lid] = true
			elseif g_fill > 2 then
				n_ghosts = n_ghosts + 1
				ghosts[n_ghosts] = lid
				ghost_dist[lid] = floor_z - (levels[(lid - 1) * 3 + 2] or floor_z)
				ghost_fill[lid] = g_fill
			end
		end

		for i = #ghosts, n_ghosts + 1, -1 do
			ghosts[i] = nil
		end

		table.sort(ghosts, function(a, b)
			return ghost_dist[a] < ghost_dist[b]
		end)

		for i = 1, n_ghosts do
			local lid = ghosts[i]
			local list = by_level[lid]

			if drawn + #list <= budget then
				for k = 1, #list do
					fill(list[k], 0, ghost_fill[lid])
				end
			end
		end
	else
		local tri_ids = geo.tri_ids

		for i = 1, math.min(#tri_ids, budget) do
			local idx = tri_ids[i]
			local tz = tris[(idx - 1) * 7 + 7]
			local dz = tz - floor_z
			local adz = dz >= 0 and dz or -dz
			local w = 1 - smoothstep01((adz - FLOOR.LIVE_BAND) / 0.8)

			fill(idx, w, w < 1 and below_alpha(tz, floor_z, below_mode, z_below) or 0)
		end
	end

	-- -----------------------------------------------------------------------
	-- Walls on the lit floor (layer0+6, over the fill). Doorways onto another
	-- floor are open; so is any edge with lit floor beyond it; an edge over a
	-- lower floor is a ledge (thin, dimmer), not a wall. Segments extend by
	-- half their width so corners join instead of notching.
	-- -----------------------------------------------------------------------
	local contour_ids = geo.contour_ids
	local cl, cv = map.cl, map.c
	local levels = map.levels
	local dead = map.contour_dead
	local classes = map.contour_class
	local classify_budget = 160
	local walls = 0
	local wall_rgb = pal.wall

	if not leveled and not classes then
		classes = {}
		map.contour_class = classes
	end

	for i = 1, #contour_ids do
		local idx = contour_ids[i]
		local o = (idx - 1) * 5
		local wx1, wy1, wx2, wy2, tz = cv[o + 1], cv[o + 2], cv[o + 3], cv[o + 4], cv[o + 5]
		local w, ledge
		local skip

		if leveled then
			local m = (idx - 1) * 3
			local lid, outside = cl[m + 1], cl[m + 3]

			w = lit[lid] or 0
			skip = w < 0.5 or cl[m + 2] == 2

			if not skip and outside > 0 then
				if (lit[outside] or 0) >= 0.5 then
					skip = true
				elseif (levels[(outside - 1) * 3 + 2] or tz) < tz - 0.5 then
					ledge = true
				end
			end
		else
			local class = dead and dead[idx] and 0 or classes[idx]

			if class == nil and classify_budget > 0 then
				classify_budget = classify_budget - 1
				class = classify_contour(map, tris, cell, wx1, wy1, wx2, wy2, tz)
				classes[idx] = class
			end

			local dz = tz - floor_z

			w = 1 - smoothstep01(((dz >= 0 and dz or -dz) - FLOOR.LIVE_BAND) / 0.8)
			skip = class == 0 or w < 0.5
		end

		if not skip then
			local x1, y1 = project(wx1, wy1)
			local x2, y2 = project(wx2, wy2)
			local thickness = ledge and FLOOR.LEDGE_PX or FLOOR.WALL_PX
			local ex, ey = x2 - x1, y2 - y1
			local len = math.sqrt(ex * ex + ey * ey)

			if len > 0.01 then
				local k = thickness * 0.5 / len

				x1, y1, x2, y2 = x1 - ex * k, y1 - ey * k, x2 + ex * k, y2 + ey * k
			end

			local ax, ay, bx, by

			if round_layout then
				ax, ay, bx, by = clip_line_circle(x1, y1, x2, y2, cx, cy, clip_r)
			else
				ax, ay, bx, by = clip_line_rect(x1, y1, x2, y2, left, top, right, bottom)
			end

			if ax then
				local a = (ledge and FLOOR.LEDGE_ALPHA or FLOOR.WALL_ALPHA) * w * am

				draw_line(gui, scale, ax, ay, bx, by, thickness, layer0 + 6, Color(a, wall_rgb[1], wall_rgb[2], wall_rgb[3]))
				walls = walls + 1
			end
		end
	end

	-- -----------------------------------------------------------------------
	-- Stairs and ramps on the lit floor: a step glyph (three treads and an
	-- uphill chevron) at each flight.
	-- -----------------------------------------------------------------------
	local flight_ids = geo.flight_ids
	local steps = 0

	if flight_ids and map.f then
		local fv = map.f
		local inset = 9

		for i = 1, #flight_ids do
			local o = (flight_ids[i] - 1) * 7
			local lid = fv[o + 7]

			if (lit[lid] or 0) >= 0.5 then
				local gx, gy = project(fv[o + 1], fv[o + 2])
				local visible

				if round_layout then
					visible = (gx - cx) * (gx - cx) + (gy - cy) * (gy - cy) <= (clip_r - inset) * (clip_r - inset)
				else
					visible = gx > left + inset and gx < right - inset and gy > top + inset and gy < bottom - inset
				end

				if visible then
					-- Uphill direction in panel space (same rotation as markers).
					local dx, dy = fv[o + 3], fv[o + 4]
					local ux, uy = dx * c - dy * s, -(dx * s + dy * c)

					if ux * ux + uy * uy < 0.5 then
						ux, uy = 0, -1
					end

					local vx, vy = -uy, ux -- across the flight
					local key = Color(200 * am, KEY_RGB[1], KEY_RGB[2], KEY_RGB[3])
					local ink = Color(FLOOR.STEP_ALPHA * am, wall_rgb[1], wall_rgb[2], wall_rgb[3])

					for k = -1, 1 do
						local bx, by = gx + ux * k * 2.4, gy + uy * k * 2.4

						draw_line(gui, scale, bx - vx * 4, by - vy * 4, bx + vx * 4, by + vy * 4, 2.6, layer0 + 7, key)
						draw_line(gui, scale, bx - vx * 3.4, by - vy * 3.4, bx + vx * 3.4, by + vy * 3.4, 1.1, layer0 + 8, ink)
					end

					if dx ~= 0 or dy ~= 0 then
						local tx, ty = gx + ux * 6.4, gy + uy * 6.4

						draw_tri(gui, scale, tx + ux * 1.6, ty + uy * 1.6, tx - ux * 2.6 + vx * 4.2, ty - uy * 2.6 + vy * 4.2,
							tx - ux * 2.6 - vx * 4.2, ty - uy * 2.6 - vy * 4.2, layer0 + 7, key)
						draw_tri(gui, scale, tx, ty, tx - ux * 2.4 + vx * 2.8, ty - uy * 2.4 + vy * 2.8,
							tx - ux * 2.4 - vx * 2.8, ty - uy * 2.4 - vy * 2.8, layer0 + 8, ink)
					end

					steps = steps + 1
				end
			end
		end
	end

	mod._floor_diag = {
		player_z = pz,
		target_z = floor_z,
		display_z = floor_z,
		level = self._current_level,
		stack = self._floor_stack and #self._floor_stack or 0,
		triangles = drawn,
		contours = walls,
		stairs = steps,
	}
	mod._last_geometry_drawn = drawn
end

-- ---------------------------------------------------------------------------
-- Where the map is centred and which way it faces: the tracker's view unit
-- (you, or the teammate you are spectating), then your own unit, then the
-- camera. Returns px, py, pz, yaw, unit (unit is nil on the camera path).
function StrikemapElement:_resolve_view(state)
	local parent = self._parent
	local camera = parent and parent.player_camera and parent:player_camera()
	local view = state and state.view
	local unit = view and view.unit
	local px, py, pz

	if not (unit and Unit.alive(unit)) then
		local player = Managers.player and Managers.player:local_player(1)

		unit = player and player.player_unit

		if not (unit and Unit.alive(unit)) then
			unit = nil
		end
	end

	if unit then
		local pos = Unit.world_position(unit, 1)

		px, py, pz = pos.x, pos.y, pos.z
	elseif camera then
		local pos = Camera.local_position(camera)

		px, py, pz = pos.x, pos.y, pos.z
	else
		return nil
	end

	local yaw = 0

	if camera then
		local fwd = Quaternion.forward(Camera.local_rotation(camera))

		yaw = math.atan2(fwd.x, fwd.y)
	end

	return px, py, pz, yaw, unit
end

function StrikemapElement:_draw_map(ui_renderer, render_settings, t)
	-- (The mission-report browser is a separate cursor-driven UIView, not drawn
	-- by this HUD element.)
	local state = mod.strikemap_state and mod.strikemap_state()

	if not state or not state.active then
		return
	end

	-- A compatible external renderer owns all live map presentation in this
	-- mode. Mission Debrief is a separate UIView and remains available.
	if state.geometry_only then
		return
	end

	local map = state.map

	-- Full-map overview takes over the whole screen; it works even when the
	-- corner strikemap is toggled hidden.
	if state.fullmap then
		if map and map.t and (map.tri_count or 0) > 0 then
			self:_draw_fullmap(ui_renderer, render_settings, t, map, state)
		else
			self:_draw_fullmap_empty(ui_renderer, render_settings, state)
		end

		return
	end

	if setting("enable_minimap", true) == false then
		return
	end

	if not state.visible then
		return
	end

	if not map and setting("show_when_no_map", true) == false then
		return
	end

	-- -----------------------------------------------------------------------
	-- Settings
	-- -----------------------------------------------------------------------
	local size = setting("map_size", 280)
	local opacity = setting("map_opacity", 60)
	local corner = setting("map_corner", "top_right")
	local rotate = setting("rotate_with_camera", true) ~= false
	local z_below = setting("floors_below", 16)

	-- Zoom keys glide instead of snapping (~0.12 s time constant).
	local target_zoom = math.max(10, (tonumber(setting("map_zoom", 55)) or 55) * (state.zoom_mult or 1))
	local zoom = self._zoom_display or target_zoom
	local zoom_clock = t or 0
	local zoom_dt = math.max(0, math.min(0.1, zoom_clock - (self._zoom_clock or zoom_clock)))

	self._zoom_clock = zoom_clock
	zoom = zoom + (target_zoom - zoom) * (1 - math.exp(-zoom_dt / 0.12))

	if math.abs(zoom - target_zoom) < 0.05 then
		zoom = target_zoom
	end

	self._zoom_display = zoom

	-- Theme: terminal (framed square), round (framed circle), clean / clean
	-- circle (hairline frame), ghost (frameless circle on a soft halo).
	local theme = setting("map_theme", "terminal")
	local round_layout = theme == "round" or theme == "clean_circle" or theme == "ghost"

	-- -----------------------------------------------------------------------
	-- View position + camera heading: your own unit, the teammate you are
	-- spectating while dead, or the camera itself.
	-- -----------------------------------------------------------------------
	local player_manager = Managers.player
	local player = player_manager and player_manager:local_player(1)
	local px, py, pz, yaw, view_unit = self:_resolve_view(state)

	if not px then
		return
	end

	mod._camera_forward_x = math.sin(yaw)
	mod._camera_forward_y = math.cos(yaw)

	local c, s = math.cos(yaw), math.sin(yaw)

	if not rotate then
		c, s = 1, 0
	end

	-- -----------------------------------------------------------------------
	-- Panel layout (virtual space at the current draw scale; on 16:9 this is
	-- the classic 1920x1080, on ultrawide it is proportionally wider)
	-- -----------------------------------------------------------------------
	local gui = ui_renderer.gui
	local scale = ui_renderer.scale or 1
	local vw, vh = virtual_screen_size(scale)
	local left, top

	if corner == "top_left" then
		left, top = MARGIN_X, MARGIN_TOP
	elseif corner == "bottom_left" then
		left, top = MARGIN_X, vh - MARGIN_BOTTOM - size
	elseif corner == "bottom_right" then
		left, top = vw - MARGIN_X - size, vh - MARGIN_BOTTOM - size
	elseif corner == "top_center" then
		left, top = (vw - size) * 0.5, MARGIN_TOP
	elseif corner == "bottom_center" then
		left, top = (vw - size) * 0.5, vh - MARGIN_BOTTOM - size
	elseif corner == "center" then
		-- Dead centre of the screen, for an overlay-style map. Pair it with
		-- Map Contents Opacity so it does not block what is behind it.
		left, top = (vw - size) * 0.5, (vh - size) * 0.5
	else
		left, top = vw - MARGIN_X - size, MARGIN_TOP
	end

	-- Fine positioning on top of the anchor (1080p-reference pixels).
	left = left + (setting("map_offset_x", 0) or 0)
	top = top + (setting("map_offset_y", 0) or 0)
	left, top, size = clamp_panel(left, top, size, vw, vh)

	local right = left + size
	local bottom = top + size
	local cx = left + size * 0.5
	local cy = top + size * 0.5
	local am = render_settings and render_settings.alpha_multiplier or 1
	-- Global fade for EVERYTHING the panel draws - floor, walls, markers, text.
	-- (map_opacity only ever governed the backdrop.) Folding it into the alpha
	-- multiplier here means every downstream draw inherits it for free.
	local contents = tonumber(setting("map_contents_opacity", 100)) or 100
	am = am * math.max(0.05, math.min(1, contents / 100))

	local layer0 = (render_settings and render_settings.start_layer or 0) + BASE_LAYER

	-- -----------------------------------------------------------------------
	-- Backdrop + border (per theme)
	-- -----------------------------------------------------------------------
	local pal = palette()
	local panel_alpha = math.min(235, opacity * 2.55) * am
	local R = size * 0.5
	local frame_rgb = pal.frame
	local bg = pal.void
	local text_rgb = pal.text

	-- -----------------------------------------------------------------------
	-- Backdrop + frame: flat vector chrome, one backdrop and one crisp border,
	-- with a short soft shadow that lifts the panel off a bright scene.
	-- -----------------------------------------------------------------------
	if theme == "ghost" then
		-- Frameless: the plan floats on a halo that dissolves past the rim.
		if opacity > 0 then
			local rings = 10
			local inner = R * 0.55

			draw_circle_fill(gui, scale, cx, cy, inner, 40, layer0 - 9, Color(panel_alpha * 0.85, bg[1], bg[2], bg[3]))

			for i = 0, rings - 1 do
				local p = (i + 0.5) / rings
				local r0 = inner + (R * 1.08 - inner) * i / rings
				local r1 = inner + (R * 1.08 - inner) * (i + 1) / rings

				draw_ring(gui, scale, cx, cy, r0, r1, 40, layer0 - 9,
					Color(panel_alpha * 0.85 * (1 - p) * (1 - p * 0.4), bg[1], bg[2], bg[3]))
			end
		end
	elseif round_layout then
		local framed = theme == "round"

		if opacity > 0 then
			if framed then
				for i = 1, 3 do
					draw_ring(gui, scale, cx, cy, R + i * 2 - 1, R + i * 2 + 1, 48, layer0 - 9,
						Color((54 - i * 15) * am, 0, 0, 0))
				end
			end

			draw_circle_fill(gui, scale, cx, cy, R, 48, layer0 - 7, Color(panel_alpha, bg[1], bg[2], bg[3]))
		end

		draw_ring(gui, scale, cx, cy, R, R + (framed and 2 or 1), 64, layer0 + 12,
			Color((framed and 225 or 140) * am, frame_rgb[1], frame_rgb[2], frame_rgb[3]))

		if framed then
			draw_ring(gui, scale, cx, cy, R + 2, R + 3, 64, layer0 + 12, Color(150 * am, 0, 0, 0))
		end
	else
		local framed = theme ~= "clean"

		if opacity > 0 then
			if framed then
				for i = 1, 3 do
					draw_rect_outline(gui, scale, left - i * 2 - 1, top - i * 2 - 1, size + i * 4 + 2, size + i * 4 + 2,
						2, layer0 - 9, Color((54 - i * 15) * am, 0, 0, 0))
				end
			end

			draw_rect(gui, scale, left, top, size, size, layer0 - 7, Color(panel_alpha, bg[1], bg[2], bg[3]))
		end

		local edge = framed and 1.5 or 1

		draw_rect_outline(gui, scale, left - edge, top - edge, size + edge * 2, size + edge * 2, edge, layer0 + 12,
			Color((framed and 225 or 140) * am, frame_rgb[1], frame_rgb[2], frame_rgb[3]))

		if framed then
			draw_rect_outline(gui, scale, left - edge - 1, top - edge - 1, size + edge * 2 + 2, size + edge * 2 + 2, 1,
				layer0 + 12, Color(150 * am, 0, 0, 0))
		end
	end

	local ppm = size / zoom -- pixels per metre

	-- -----------------------------------------------------------------------
	-- Floor plan (skipped gracefully when this mission has no data)
	-- -----------------------------------------------------------------------
	if map and map.t then
		self:_draw_floor({
			gui = gui,
			scale = scale,
			now = t,
			map = map,
			px = px,
			py = py,
			pz = pz,
			c = c,
			s = s,
			ppm = ppm,
			left = left,
			top = top,
			right = right,
			bottom = bottom,
			cx = cx,
			cy = cy,
			R = R,
			round_layout = round_layout,
			layer0 = layer0,
			am = am,
			below_mode = setting("floor_below", "nearest"),
			z_below = z_below,
			palette = pal,
			outline_only = setting("floor_style", "tactical") == "classic",
		})
	end

	-- -----------------------------------------------------------------------
	-- Opt-in flourishes, both off by default: a darkened rim, and a thin
	-- radar sweep. Drawn over the floor, under the walls and markers.
	-- -----------------------------------------------------------------------
	if setting("show_edge_fade", false) == true then
		local steps = 6
		local depth = R * 0.22

		for i = 1, steps do
			local a = 26 * am * (i / steps)

			if round_layout then
				draw_ring(gui, scale, cx, cy, R - depth * (1 - (i - 1) / steps), R - depth * (1 - i / steps) + 0.5, 40,
					layer0 + 5, Color(a, bg[1], bg[2], bg[3]))
			else
				local inset = depth * (1 - i / steps)
				local band = depth / steps + 0.5

				draw_rect_outline(gui, scale, left + inset, top + inset, size - inset * 2, size - inset * 2, band,
					layer0 + 5, Color(a, bg[1], bg[2], bg[3]))
			end
		end
	end

	if setting("show_scanner_sweep", false) == true then
		local angle = ((t or 0) * 1.3) % (math.pi * 2)
		local reach = round_layout and (R - 1) or size * 0.72
		local tail = 0.42
		local clip_r = R - 1

		for i = 1, 3 do
			local a0 = angle - tail * i / 3
			local a1 = angle - tail * (i - 1) / 3
			local x0, y0 = cx + math.cos(a0) * reach, cy + math.sin(a0) * reach
			local x1, y1 = cx + math.cos(a1) * reach, cy + math.sin(a1) * reach
			local colour = Color((16 - i * 4) * am, text_rgb[1], text_rgb[2], text_rgb[3])

			if round_layout then
				draw_tri_clipped_circle(gui, scale, cx, cy, x0, y0, x1, y1, cx, cy, clip_r, layer0 + 5, colour)
			else
				draw_tri_clipped(gui, scale, cx, cy, x0, y0, x1, y1, left, top, right, bottom, layer0 + 5, colour)
			end
		end

		local ex, ey = cx + math.cos(angle) * reach, cy + math.sin(angle) * reach
		local ax, ay, bx, by

		if round_layout then
			ax, ay, bx, by = clip_line_circle(cx, cy, ex, ey, cx, cy, clip_r)
		else
			ax, ay, bx, by = clip_line_rect(cx, cy, ex, ey, left, top, right, bottom)
		end

		if ax then
			draw_line(gui, scale, ax, ay, bx, by, 1, layer0 + 5, Color(70 * am, text_rgb[1], text_rgb[2], text_rgb[3]))
		end
	end

	-- -----------------------------------------------------------------------
	-- Floor stack: when floors stack where you stand, a column of pips on
	-- the left rim shows how many and which one is yours.
	-- -----------------------------------------------------------------------
	local stack = self._floor_stack

	if stack and #stack >= 2 and theme ~= "ghost" then
		local n = math.min(#stack, 6)
		local gap = 8
		local sx = round_layout and (cx - R) or left
		local sy0 = cy + (n - 1) * gap * 0.5

		draw_pill(gui, scale, sx, cy, 15, (n - 1) * gap + 15, layer0 + 14, Color(235 * am, bg[1], bg[2], bg[3]))

		for i = 1, n do
			local lid = stack[i]
			local yy = sy0 - (i - 1) * gap

			if lid == self._current_level then
				draw_circle_fill(gui, scale, sx, yy, 3.2, 12, layer0 + 15, Color(245 * am, text_rgb[1], text_rgb[2], text_rgb[3]))
			else
				draw_ring(gui, scale, sx, yy, 1.9, 3, 12, layer0 + 15, Color(190 * am, frame_rgb[1], frame_rgb[2], frame_rgb[3]))
			end
		end
	end

	-- -----------------------------------------------------------------------
	-- North: a small tab riding the frame, always pointing at world north.
	-- -----------------------------------------------------------------------
	local nx, ny = -s, -c
	local north_x, north_y

	if theme == "ghost" then
		north_x, north_y = cx + nx * (R - 11), cy + ny * (R - 11)
	elseif round_layout then
		north_x, north_y = cx + nx * (R + 1), cy + ny * (R + 1)
	else
		local reach = math.min(math.abs(nx) > 0.001 and R / math.abs(nx) or math.huge,
			math.abs(ny) > 0.001 and R / math.abs(ny) or math.huge)

		north_x, north_y = cx + nx * reach, cy + ny * reach
	end

	draw_circle_fill(gui, scale, north_x, north_y, 9.5, 20, layer0 + 14, Color(240 * am, bg[1], bg[2], bg[3]))
	draw_ring(gui, scale, north_x, north_y, 8.5, 9.8, 20, layer0 + 15,
		Color(225 * am, frame_rgb[1], frame_rgb[2], frame_rgb[3]))
	self:_queue_text("N", north_x, north_y + 0.5, 20, 16, 13, text_rgb, 245 * am, ICON_LAYER + 14)

	-- -----------------------------------------------------------------------
	-- Zoom: a readout that appears while the zoom changes, then gets out of
	-- the way.
	-- -----------------------------------------------------------------------
	local zoom_key = math.floor(target_zoom + 0.5)

	if self._zoom_label_key ~= zoom_key then
		if self._zoom_label_key then
			self._zoom_label_until = (t or 0) + 1.6
		end

		self._zoom_label_key = zoom_key
	end

	local zoom_left = (self._zoom_label_until or 0) - (t or 0)

	if zoom_left > 0 then
		local za = math.min(1, zoom_left / 0.35) * am
		local zy = round_layout and cy + R * 0.74 or bottom - 16

		draw_pill(gui, scale, cx, zy, 58, 18, layer0 + 14, Color(225 * za, bg[1], bg[2], bg[3]))
		self:_queue_text(hud_text("hud_span", zoom_key), cx, zy, 58, 16, 12, text_rgb, 240 * za, ICON_LAYER + 14)
	end

	if not map then
		self:_queue_text(no_map_text(), cx, cy + size * 0.30, size - 36, 16, 12, { 165, 205, 196 }, 150 * am)
	end

	-- -----------------------------------------------------------------------
	-- Objective strip: the vanilla objective feed, integrated into the panel
	-- (the vanilla HUD element is suppressed while this draws). Attached to
	-- the map edge facing screen centre; themed like the panel itself.
	-- -----------------------------------------------------------------------
	local obj_lines = setting("integrate_objectives", true) ~= false and state.objective_lines

	if obj_lines and #obj_lines > 0 then
		local rows = math.min(#obj_lines, 3)
		local strip_h = 12

		for i = 1, rows do
			strip_h = strip_h + (obj_lines[i].progress and 27 or 21)
		end

		local strip_w = size + 6
		local sx0 = left - 3
		-- Centre-anchored maps have room either side; hang the strip below, as
		-- the top anchors do, so it never runs off the top of the screen.
		local below = corner == "top_left" or corner == "top_right"
			or corner == "top_center" or corner == "center"
		local gap = theme == "terminal" and 10 or 6
		-- Offsets can move a top anchor near the bottom edge (or vice versa).
		-- Attach objectives on whichever side still fits on the actual screen.
		if below and bottom + gap + strip_h > vh - 8 then
			below = false
		elseif not below and top - strip_h - gap < 8 then
			below = true
		end
		local sy0 = below and (bottom + gap) or (top - strip_h - gap)

		if theme ~= "ghost" then
			draw_rect(gui, scale, sx0, sy0, strip_w, strip_h, layer0 + 3,
				Color(math.min(215, opacity * 2.1 + 70) * am, 4, 8, 8))
			draw_rect(gui, scale, sx0, sy0, strip_w, 1.5, layer0 + 4, Color(150 * am, 126, 180, 170))
			draw_rect(gui, scale, sx0, sy0 + strip_h - 1.5, strip_w, 1.5, layer0 + 4,
				Color(70 * am, 126, 180, 170))
		end

		local ty = sy0 + 9

		for i = 1, rows do
			local o = obj_lines[i]
			local bullet = o.side and { 186, 150, 238 } or { 255, 214, 120 }

			draw_diamond(gui, scale, sx0 + 13, ty + 7, 4, layer0 + 5,
				Color(235 * am, bullet[1], bullet[2], bullet[3]))
			self:_queue_text(tostring(o.text), sx0 + 24, ty + 7, strip_w - 34, 15, 12,
				{ 214, 234, 226 }, 235 * am, layer0 + 5, "left")

			if o.progress then
				local track_w = strip_w - 38
				local frac = math.max(0, math.min(1, o.progress))

				draw_rect(gui, scale, sx0 + 24, ty + 17, track_w, 3, layer0 + 5,
					Color(120 * am, 30, 48, 46))
				draw_rect(gui, scale, sx0 + 24, ty + 17, track_w * frac, 3, layer0 + 6,
					Color(230 * am, 140, 230, 205))
			end

			ty = ty + (o.progress and 27 or 21)
		end
	end

	-- -----------------------------------------------------------------------
	-- Markers + the player arrow (a separate method: this function is already
	-- close to LuaJIT's per-function upvalue limit).
	-- -----------------------------------------------------------------------
	self:_draw_markers({
		gui = gui,
		scale = scale,
		state = state,
		t = t,
		px = px,
		py = py,
		pz = pz,
		yaw = yaw,
		c = c,
		s = s,
		ppm = ppm,
		left = left,
		top = top,
		right = right,
		bottom = bottom,
		cx = cx,
		cy = cy,
		R = R,
		size = size,
		round_layout = round_layout,
		layer0 = layer0,
		am = am,
		player = player,
		player_manager = player_manager,
		view_unit = view_unit,
		theme = theme,
		corner = corner,
		palette = pal,
	})
end

-- ---------------------------------------------------------------------------
-- Minimap markers. Icons come from a fixed pool, so they are queued in
-- priority order: objectives, monsters, specialists, elites, stations,
-- teammates and pings, then the horde, then loose pickups.
-- ---------------------------------------------------------------------------
local THREAT_PULSE_TIME = 0.7
local TAG_TIME = 2.4         -- seconds a new specialist carries its name
local EDGE_ALERT_TIME = 3    -- seconds an edge-pinned new threat pulses
local MAX_EDGE_PINS = 10

-- Size multiplier from a percentage option.
local function percent(value, lo, hi)
	return math.max(lo or 0.5, math.min(hi or 2.5, (tonumber(value) or 100) / 100))
end

-- Enemy category defaults: marker, colour, base size (px) and base alpha.
local ENEMY_CATEGORIES = {
	monster = { show = "show_monsters", icon = "boss", colour = "red", size = 24, alpha = 245 },
	special = { show = "show_specials", icon = "triangle", colour = "yellow", size = 18, alpha = 240 },
	elite = { show = "show_elites", icon = "diamond", colour = "orange", size = 16, alpha = 230 },
	horde = { show = "show_horde", icon = "dot", colour = "red", size = 12, alpha = 200 },
}

-- Per-frame style resolution shared by the corner map and the full map, so
-- an enemy looks the same in both.
local function new_enemy_styles()
	return {
		categories = {},
		types = {},
		overrides = setting("enemy_type_overrides", false) == true,
	}
end

local function enemy_category_style(styles, name)
	local cat = styles.categories[name]

	if not cat then
		local def = ENEMY_CATEGORIES[name] or ENEMY_CATEGORIES.horde

		cat = {
			visible = setting(def.show, true) ~= false,
			style = setting(name .. "_icon", def.icon),
			rgb = colour_setting(name .. "_color", def.colour),
			scale = percent(setting(name .. "_scale", 100), 0.5, 2),
			colour = def.colour,
			size = def.size,
			alpha = def.alpha,
		}
		styles.categories[name] = cat
	end

	return cat
end

-- style, rgb, size multiplier for one enemy: its own style when Per-Enemy
-- Styles is on and that enemy is ticked, otherwise its group's.
local function enemy_style(styles, enemy, cat)
	local enemy_type = styles.overrides and enemy and enemy.enemy_type

	if enemy_type then
		local cached = styles.types[enemy_type]

		if cached == nil then
			local prefix = "enemy_type_" .. enemy_type

			if setting(prefix, false) == true then
				local defaults = Shared.ENEMY_TYPE_BY_KEY[enemy_type]

				cached = {
					style = setting(prefix .. "_icon", defaults and defaults.icon or cat.style),
					rgb = colour_setting(prefix .. "_color", defaults and defaults.color or cat.colour),
					scale = percent(setting(prefix .. "_scale", 100), 0.5, 2.5),
				}
			else
				cached = false
			end

			styles.types[enemy_type] = cached
		end

		if cached then
			return cached.style, cached.rgb, cached.scale
		end
	end

	return cat.style, cat.rgb, 1
end

local function slot_rgb(player)
	local slot_colors = UISettings and UISettings.player_slot_colors
	local slot = player and player.slot and select(2, pcall(player.slot, player))
	local slot_color = slot_colors and type(slot) == "number" and slot_colors[slot]

	if type(slot_color) == "table" and #slot_color >= 4 then
		return { slot_color[2], slot_color[3], slot_color[4] }
	end

	return nil
end

-- Eight-pointed star for heretic idols: drawn from triangles, so it needs no
-- texture and reads clearly at any size.
local function draw_idol_star(gui, scale, mx, my, r, layer, alpha, rgb)
	draw_circle_fill(gui, scale, mx, my, r * 0.62, 12, layer, Color(alpha * 0.55, 6, 4, 6))

	local colour = Color(alpha, rgb[1], rgb[2], rgb[3])
	local inner = r * 0.34

	for k = 0, 7 do
		local a = k * math.pi * 0.25
		local spread = 0.36

		draw_tri(gui, scale,
			mx + math.sin(a) * r, my - math.cos(a) * r,
			mx + math.sin(a + spread) * inner, my - math.cos(a + spread) * inner,
			mx + math.sin(a - spread) * inner, my - math.cos(a - spread) * inner,
			layer + 1, colour)
	end

	draw_circle_fill(gui, scale, mx, my, inner * 0.9, 10, layer + 2, colour)
	draw_circle_fill(gui, scale, mx, my, inner * 0.42, 8, layer + 3, Color(alpha, 12, 6, 10))
end

-- The horde as soft density blobs: positions are binned on a screen grid and
-- each occupied cell draws a soft disc, sized and deepened by its count. A
-- wave reads as a wave, and the crisp specialist symbols sit on top.
local function draw_horde_blobs(self, gui, scale, list, cat, am, layer, cell_px, size_mult, ox, oy, project, fade_of, dim_of,
		quality)
	local index = self._blob_index or {}
	local bx, by, bw = self._blob_x or {}, self._blob_y or {}, self._blob_w or {}
	local n = 0

	self._blob_index, self._blob_x, self._blob_y, self._blob_w = index, bx, by, bw

	for k in pairs(index) do
		index[k] = nil
	end

	for i = 1, #list do
		local e = list[i]
		local fade = fade_of(e)

		if fade > 0 then
			local mx, my = project(e.x, e.y, e.z)

			if mx then
				local gx = math.floor((mx - ox) / cell_px + 0.5) + 2048
				local gy = math.floor((my - oy) / cell_px + 0.5) + 2048
				local key = gx * 4096 + gy
				local slot = index[key]
				local w = fade * dim_of(1, e.z)

				if not slot then
					n = n + 1
					slot = n
					index[key] = slot
					bx[slot], by[slot], bw[slot] = 0, 0, 0
				end

				bx[slot] = bx[slot] + mx * w
				by[slot] = by[slot] + my * w
				bw[slot] = bw[slot] + w
			end
		end
	end

	local rgb = cat.rgb
	local base = cat.alpha * am

	for i = 1, math.min(n, 160) do
		local w = bw[i]
		local x, y = bx[i] / w, by[i] / w
		local density = math.min(1, w / 3)
		local r = (6.5 + 5 * density) * cat.scale * size_mult

		if quality == "high" then
			draw_circle_fill(gui, scale, x, y, r * 1.55, 12, layer, Color(base * (0.14 + 0.14 * density), rgb[1], rgb[2], rgb[3]))
		end

		draw_circle_fill(gui, scale, x, y, r, quality == "high" and 12 or quality == "low" and 10 or 8, layer + 1,
			Color(base * (0.42 + 0.38 * density), rgb[1], rgb[2], rgb[3]))
	end
end

function StrikemapElement:_draw_markers(ctx)
	local gui, scale, state, t = ctx.gui, ctx.scale, ctx.state, ctx.t
	local px, py, pz, yaw = ctx.px, ctx.py, ctx.pz, ctx.yaw
	local c, s, ppm = ctx.c, ctx.s, ctx.ppm
	local left, top, right, bottom = ctx.left, ctx.top, ctx.right, ctx.bottom
	local cx, cy, R, size = ctx.cx, ctx.cy, ctx.R, ctx.size
	local round_layout, layer0, am = ctx.round_layout, ctx.layer0, ctx.am
	local player, player_manager = ctx.player, ctx.player_manager
	local pal = ctx.palette
	local now = state.mission_time or 0
	local text_rgb, bg = pal.text, pal.void
	local clip_r = R - 1

	-- -----------------------------------------------------------------------
	-- project() maps a world position into panel px; with clamp it pins the
	-- point to the panel edge and reports that it did.
	-- -----------------------------------------------------------------------
	local function project(wx, wy, clamp)
		local dx, dy = wx - px, wy - py
		local mx = cx + (dx * c - dy * s) * ppm
		local my = cy - (dx * s + dy * c) * ppm
		local clamped = false
		local pad = 13

		if round_layout then
			local ox, oy = mx - cx, my - cy
			local lim = R - pad
			local d2 = ox * ox + oy * oy

			if d2 > lim * lim then
				if not clamp then
					return nil
				end

				clamped = true

				local d = math.sqrt(d2)

				mx = cx + ox / d * lim
				my = cy + oy / d * lim
			end
		elseif mx < left + pad or mx > right - pad or my < top + pad or my > bottom - pad then
			if not clamp then
				return nil
			end

			clamped = true
			mx = math.max(left + pad, math.min(right - pad, mx))
			my = math.max(top + pad, math.min(bottom - pad, my))
		end

		return mx, my, clamped
	end

	-- A line clipped to the panel.
	local function draw_clipped(x1, y1, x2, y2, thickness, layer, color)
		local ax, ay, bx, by

		if round_layout then
			ax, ay, bx, by = clip_line_circle(x1, y1, x2, y2, cx, cy, clip_r)
		else
			ax, ay, bx, by = clip_line_rect(x1, y1, x2, y2, left, top, right, bottom)
		end

		if ax then
			draw_line(gui, scale, ax, ay, bx, by, thickness, layer, color)
		end
	end

	local function draw_dashed_line(x1, y1, x2, y2, dash, gap, thickness, layer, color)
		local dx, dy = x2 - x1, y2 - y1
		local len = math.sqrt(dx * dx + dy * dy)

		if len < 0.5 then
			return
		end

		dx, dy = dx / len, dy / len

		local d = 0

		while d < len do
			local e = math.min(len, d + dash)

			draw_clipped(x1 + dx * d, y1 + dy * d, x1 + dx * e, y1 + dy * e, thickness, layer, color)
			d = d + dash + gap
		end
	end

	-- A dashed circle (hazard and coherency rings), clipped to the panel.
	local function draw_dashed_circle(ox, oy, radius, thickness, layer, color, dashes)
		local step = math.pi * 2 / dashes

		for k = 0, dashes - 1 do
			local a0 = k * step
			local a1 = a0 + step * 0.55
			local am2 = (a0 + a1) * 0.5

			draw_clipped(ox + math.cos(a0) * radius, oy + math.sin(a0) * radius,
				ox + math.cos(am2) * radius, oy + math.sin(am2) * radius, thickness, layer, color)
			draw_clipped(ox + math.cos(am2) * radius, oy + math.sin(am2) * radius,
				ox + math.cos(a1) * radius, oy + math.sin(a1) * radius, thickness, layer, color)
		end
	end

	local function dim_for_dz(base_alpha, wz)
		if wz and math.abs(wz - pz) > MARKER_DIM_DZ then
			return base_alpha * 0.5
		end

		return base_alpha
	end

	local sight_mode = setting("marker_visibility_mode", "sensor")
	local sight_filter = sight_mode ~= "all"
	local show_height = setting("show_height_arrows", true) ~= false
	local show_pulse = setting("pulse_new_threats", true) ~= false
	local show_pins = setting("show_offscreen_threats", true) ~= false
	local show_tags = setting("show_special_tags", true) ~= false
	local show_alerts = setting("show_edge_alerts", true) ~= false
	local horde_blobs = setting("horde_style", "blobs") ~= "dots"
	local icon_pickups = setting("pickup_style", "symbols") == "icons"
	-- Performance -> Effects Quality: fewer fans, dashes and halos, no pulses.
	local quality = effects_quality()

	-- 1 in sight, easing down while the memory runs out, 0 when hidden.
	local function sight_fade(entry)
		if not sight_filter or entry == nil then
			return 1
		end

		local a = entry.sight_alpha

		if a == nil then
			return entry.visible_by_sight == false and 0 or 1
		end

		return a
	end

	-- Heading in panel space: straight up while the map rotates with you.
	local hx, hy = math.sin(yaw), math.cos(yaw)
	local dirx = hx * c - hy * s
	local diry = -(hx * s + hy * c)

	-- -----------------------------------------------------------------------
	-- View wedge: four nested soft fans, no edge lines, under the walls.
	-- -----------------------------------------------------------------------
	if setting("show_sight_cones", true) ~= false then
		local reach = R * 0.62
		local colour = Color(7 * am, text_rgb[1], text_rgb[2], text_rgb[3])

		local fans = quality == "high" and 4 or quality == "low" and 2 or 0

		for k = 1, fans do
			local half = (20 + k * 9) * math.pi / 180
			local segs = quality == "high" and 6 or 4
			local prev_x, prev_y

			for i = 0, segs do
				local a = -half + half * 2 * i / segs
				local ca, sa = math.cos(a), math.sin(a)
				local ex = cx + (dirx * ca - diry * sa) * reach
				local ey = cy + (dirx * sa + diry * ca) * reach

				if prev_x then
					if round_layout then
						draw_tri_clipped_circle(gui, scale, cx, cy, prev_x, prev_y, ex, ey, cx, cy, clip_r, layer0 + 5, colour)
					else
						draw_tri_clipped(gui, scale, cx, cy, prev_x, prev_y, ex, ey, left, top, right, bottom, layer0 + 5, colour)
					end
				end

				prev_x, prev_y = ex, ey
			end
		end
	end

	-- -----------------------------------------------------------------------
	-- Coherency: the game's toughness-regen radius around you, and whether
	-- each teammate is inside it (the game's own answer when its extension
	-- reports one, else plain distance).
	-- -----------------------------------------------------------------------
	local show_coherency = setting("show_coherency", true) ~= false
	local coherency_radius = tonumber(setting("coherency_radius", 10)) or 10
	local coherent_units
	local view_unit = ctx.view_unit

	if show_coherency and view_unit then
		pcall(function()
			local ext = ScriptUnit.has_extension(view_unit, "coherency_system")

			if ext then
				local r = ext._coherency_radius or ext._radius
					or (ext.coherency_radius and ext:coherency_radius())

				if type(r) == "number" and r > 1 then
					coherency_radius = r
				end

				if ext.in_coherence_units then
					coherent_units = ext:in_coherence_units()
				end
			end
		end)

		draw_dashed_circle(cx, cy, coherency_radius * ppm, 1, layer0 + 7,
			Color(46 * am, text_rgb[1], text_rgb[2], text_rgb[3]), quality == "high" and 24 or quality == "low" and 12 or 8)
	end

	local function in_coherency(unit, wx, wy, wz)
		if not show_coherency then
			return true
		end

		if type(coherent_units) == "table" then
			return coherent_units[unit] ~= nil
		end

		local dx, dy, dz = wx - px, wy - py, (wz or pz) - pz

		return dx * dx + dy * dy + dz * dz <= coherency_radius * coherency_radius
	end

	-- Live mission topology: objective locks and route doors are barriers on
	-- the map, with a callout when the mission opens or seals a route. Only
	-- the lit floor's doors show: nothing above is drawn, and the silhouette
	-- below has no walls for a door to sit in. They cross-fade with the plan.
	if setting("show_live_gates", true) ~= false and state.gates then
		local lit = self._lit_levels

		for i = 1, #state.gates do
			local gate = state.gates[i]
			local weight

			if gate.level and lit then
				weight = lit[gate.level] or 0
			else
				weight = math.abs((gate.z or pz) - pz) <= 2.5 and 1 or 0
			end

			if weight > 0.05 then
				local lx, ly, label, rgb, label_alpha = draw_live_gate(gui, scale, gate, state.mission_time,
					function(wx, wy)
						return project(wx, wy, false)
					end, layer0 + 12, weight * am)

				if label and lx then
					self:_queue_text(event_text(label), lx, ly, 116, 15, 11, rgb, label_alpha * weight, ICON_LAYER + 8)
				end
			end
		end
	end

	if setting("show_tactical_updates", true) ~= false and state.objective_events then
		for i = 1, #state.objective_events do
			local event = state.objective_events[i]
			local lx, ly, label, rgb, label_alpha = draw_tactical_event(gui, scale, event, state.mission_time,
				function(wx, wy)
					return project(wx, wy, false)
				end, layer0 + 18, dim_for_dz(1, event.z) * am)

			if label and lx then
				self:_queue_text(event_text(label), lx, ly, 132, 16, 11, rgb, label_alpha, ICON_LAYER + 10)
			end
		end
	end

	-- A chevron on edge-pinned markers pointing off-map: "further that way".
	local function draw_clamp_pointer(mx, my, alpha, rgb, reach)
		local dx, dy = mx - cx, my - cy
		local len = math.sqrt(dx * dx + dy * dy)

		if len < 1 then
			return
		end

		dx, dy = dx / len, dy / len

		local bx, by = mx + dx * (reach or 11), my + dy * (reach or 11)
		local qx, qy = -dy, dx

		rgb = rgb or text_rgb
		draw_tri(gui, scale, bx + dx * 6.8, by + dy * 6.8, bx + qx * 5.4 - dx * 0.8, by + qy * 5.4 - dy * 0.8,
			bx - qx * 5.4 - dx * 0.8, by - qy * 5.4 - dy * 0.8, layer0 + 9, Color(alpha * 0.9, KEY_RGB[1], KEY_RGB[2], KEY_RGB[3]))
		draw_tri(gui, scale, bx + dx * 5, by + dy * 5, bx + qx * 3.6, by + qy * 3.6, bx - qx * 3.6, by - qy * 3.6,
			layer0 + 10, Color(alpha, rgb[1], rgb[2], rgb[3]))
	end

	-- One marker in the chosen style: a map symbol, or one of the game's icons.
	local function draw_marker(style_name, mx, my, msize, rgb, alpha, icon_layer)
		if draw_symbol(gui, scale, style_name, mx, my, msize, rgb, alpha, layer0 + 9) then
			return
		end

		if style_name == "skull" then
			self:_queue_icon(MAT.skull, mx, my, msize, rgb, alpha, icon_layer or ENEMY_ICON_LAYER)
		elseif style_name == "enemy_priority" then
			self:_queue_icon(MAT.enemy_priority, mx, my, msize, rgb, alpha, icon_layer or ENEMY_ICON_LAYER)
		elseif style_name == "enemy" then
			self:_queue_icon(MAT.enemy, mx, my, msize, rgb, alpha, icon_layer or ENEMY_ICON_LAYER)
		else
			draw_symbol(gui, scale, "diamond", mx, my, msize, rgb, alpha, layer0 + 9)
		end
	end

	-- A small up/down chevron beside markers on another floor.
	local function draw_height_arrow(mx, my, msize, wz, rgb, alpha)
		if not show_height or not wz then
			return
		end

		local dz = wz - pz

		if dz <= MARKER_DIM_DZ and dz >= -MARKER_DIM_DZ then
			return
		end

		local ax, ay = mx + msize * 0.42 + 3.5, my - msize * 0.42
		local h = 3.4
		local dir = dz > 0 and -1 or 1

		draw_tri(gui, scale, ax, ay + dir * (h + 1.3), ax + h + 1.4, ay - dir * (h * 0.7 + 1),
			ax - h - 1.4, ay - dir * (h * 0.7 + 1), layer0 + 12, Color(alpha * 0.85, KEY_RGB[1], KEY_RGB[2], KEY_RGB[3]))
		draw_tri(gui, scale, ax, ay + dir * h, ax + h, ay - dir * h * 0.7,
			ax - h, ay - dir * h * 0.7, layer0 + 13, Color(alpha, rgb[1], rgb[2], rgb[3]))
	end

	-- One quick ring the moment a threat first shows up.
	local function draw_new_contact(mx, my, first_seen, rgb, alpha, radius)
		if not show_pulse or quality == "off" or not first_seen then
			return
		end

		local age = now - first_seen

		if age < 0 or age > THREAT_PULSE_TIME then
			return
		end

		local p = age / THREAT_PULSE_TIME
		local r = radius + 1 + p * 9

		draw_ring(gui, scale, mx, my, r, r + 1.6, 20, layer0 + 11, Color(alpha * (1 - p), rgb[1], rgb[2], rgb[3]))
	end

	-- A label above a marker (the name of a newly detected specialist).
	local function draw_tag(text, mx, my, rgb, alpha)
		local w = 10 + #text * 5.6
		local ty = my - 16

		draw_pill(gui, scale, mx, ty, w, 13, layer0 + 12, Color(alpha * 0.85, bg[1], bg[2], bg[3]))
		self:_queue_text(text, mx, ty, w, 12, 10, rgb, alpha, ICON_LAYER + 12)
	end

	-- Player pings: one slow ripple in the pinger's colour around the item.
	local function draw_player_ping(mx, my, rgb, alpha, radius)
		if alpha <= 1 then
			return
		end

		local p = ((t or 0) * 0.8) % 1
		local r = radius * (0.3 + 0.7 * p)

		draw_ring(gui, scale, mx, my, r, r + 1.5, 20, layer0 + 10, Color(alpha * (1 - p) * 0.85, rgb[1], rgb[2], rgb[3]))
		draw_ring(gui, scale, mx, my, radius * 0.3, radius * 0.3 + 1.2, 16, layer0 + 10, Color(alpha * 0.5, rgb[1], rgb[2], rgb[3]))
	end

	local function draw_ping_item(kind, mx, my, alpha)
		local visual = kind and PING_KIND_VISUALS[kind]

		if not visual then
			draw_symbol(gui, scale, "dot", mx, my, 10, text_rgb, alpha, layer0 + 11)

			return
		end

		local item_rgb = palette_rgb(visual.color, "white")

		if icon_pickups and visual.material then
			self:_queue_icon(visual.material, mx, my, visual.size or 18, item_rgb, math.min(255, alpha * 1.08), ICON_LAYER + 9)
		else
			draw_symbol(gui, scale, visual.symbol or "dot", mx, my, visual.size or 14, item_rgb, alpha, layer0 + 11)
		end
	end

	-- -----------------------------------------------------------------------
	-- 1. Objectives (game world-marker mirror)
	-- -----------------------------------------------------------------------
	if setting("show_objectives", true) ~= false and state.objectives then
		local o_style = setting("objective_style", "diamond")
		local rgb = colour_setting("objective_color", "gold")

		for i = 1, #state.objectives do
			local o = state.objectives[i]
			local mx, my, clamped = project(o.x, o.y, true)

			if mx then
				local alpha = (clamped and 170 or 245) * am

				if o_style == "icon" then
					self:_queue_icon(MAT.objective, mx, my, clamped and 18 or 24, rgb, alpha, ICON_LAYER + 8)
				else
					draw_symbol(gui, scale, "objective", mx, my, clamped and 15 or 20, rgb, alpha, layer0 + 9)
				end

				if clamped then
					draw_clamp_pointer(mx, my, 200 * am, rgb)
				else
					draw_height_arrow(mx, my, 20, o.z, rgb, alpha)
				end
			end
		end
	end

	-- -----------------------------------------------------------------------
	-- 1b. Respawns: where the next dead teammate comes back, the seconds until
	-- the game lets them, and a warning when guards will be waiting there.
	-- -----------------------------------------------------------------------
	local respawn = state.respawn

	if respawn then
		local rgb = colour_setting("respawn_color", "mint")
		local pick = setting("show_respawn", true) ~= false and respawn.count > 0 and respawn.beacon or nil

		if setting("show_all_beacons", false) == true and respawn.beacons then
			for i = 1, #respawn.beacons do
				local beacon = respawn.beacons[i]

				if not pick or pick.unit ~= beacon.unit then
					local mx, my = project(beacon.x, beacon.y, false)

					if mx then
						draw_symbol(gui, scale, "respawn", mx, my, 13, rgb, dim_for_dz(130, beacon.z) * am, layer0 + 8)
					end
				end
			end
		end

		if pick then
			local mx, my, clamped = project(pick.x, pick.y, true)

			if mx then
				local alpha = dim_for_dz(clamped and 205 or 245, pick.z) * am
				local p = ((t or 0) * 0.5) % 1
				local seconds

				for i = 1, respawn.count do
					local left = respawn.waiting[i].seconds

					if left and (not seconds or left < seconds) then
						seconds = left
					end
				end

				local key = pick.guarded and (seconds and "hud_respawn_guarded" or "hud_respawn_guarded_now")
					or (seconds and "hud_respawn_in" or "hud_respawn_now")
				local text = seconds and hud_text(key, seconds) or hud_text(key)
				local label_rgb = pick.guarded and { 255, 120, 100 } or rgb

				draw_ring(gui, scale, mx, my, 9 + p * 11, 10.4 + p * 11, 22, layer0 + 9,
					Color(alpha * (1 - p) * 0.7, rgb[1], rgb[2], rgb[3]))
				draw_symbol(gui, scale, "respawn", mx, my, clamped and 16 or 20, rgb, alpha, layer0 + 10)

				-- Label above the glyph; below it when that would touch the top
				-- rim (and the N tab), pushed inward when pinned to the edge.
				local lx, ly = mx, my - 20

				if clamped then
					local dx, dy = cx - mx, cy - my
					local len = math.sqrt(dx * dx + dy * dy)

					if len > 1 then
						lx, ly = mx + dx / len * 28, my + dy / len * 28
					end
				elseif ly < top + 18 then
					ly = my + 21
				end

				local w = 12 + #text * 6

				draw_pill(gui, scale, lx, ly, w, 14, layer0 + 12, Color(alpha * 0.85, bg[1], bg[2], bg[3]))
				self:_queue_text(text, lx, ly, w, 13, 10, label_rgb, alpha, ICON_LAYER + 12)

				-- Second line: who has to fall back, and how far, for the earlier
				-- beacon (drawn faintly) to be chosen - or a hold warning when
				-- the lead is about to push the point on to the next one.
				local who = respawn.lead_is_local and hud_text("hud_you") or string.upper(tostring(respawn.lead_name or "?"))
				local hint, hint_rgb

				if respawn.forward and respawn.forward <= 10 then
					hint, hint_rgb = hud_text("hud_respawn_hold", who, respawn.forward), { 255, 190, 70 }
				elseif respawn.back and respawn.back <= 80 then
					hint, hint_rgb = hud_text("hud_respawn_back", who, respawn.back), rgb
				end

				if hint then
					local hw = 12 + #hint * 6
					local hy = ly + 15

					draw_pill(gui, scale, lx, hy, hw, 14, layer0 + 12, Color(alpha * 0.8, bg[1], bg[2], bg[3]))
					self:_queue_text(hint, lx, hy, hw, 13, 10, hint_rgb, alpha * 0.95, ICON_LAYER + 12)
				end

				local alt = respawn.back_beacon

				if alt and respawn.back and respawn.back <= 80 then
					local ax, ay = project(alt.x, alt.y, false)

					if ax then
						draw_symbol(gui, scale, "respawn", ax, ay, 14, rgb, dim_for_dz(150, alt.z) * am, layer0 + 8)
					end
				end

				if clamped then
					draw_clamp_pointer(mx, my, 210 * am, rgb, 12)
				else
					draw_height_arrow(mx, my, 20, pick.z, rgb, alpha)
				end
			end
		end
	end

	-- -----------------------------------------------------------------------
	-- 2. Hazards: a sleeping daemonhost's wake radius, dashed, so nobody
	-- walks into it. Only while it still sleeps (the tracker drops it once
	-- it wakes).
	-- -----------------------------------------------------------------------
	if state.hazards and #state.hazards > 0 then
		local hz_rgb = { 232, 96, 118 }

		for i = 1, #state.hazards do
			local hz = state.hazards[i]
			local fade = sight_fade(hz.entry)

			if fade > 0 then
				local dx, dy = hz.x - px, hz.y - py
				local mx = cx + (dx * c - dy * s) * ppm
				local my = cy - (dx * s + dy * c) * ppm
				local radius = (hz.radius or 10) * ppm
				local alpha = dim_for_dz(150, hz.z) * am * fade
				local pulse = 0.75 + 0.25 * math.sin((t or 0) * 2.2)

				draw_dashed_circle(mx, my, radius, 1.4, layer0 + 8, Color(alpha * pulse, hz_rgb[1], hz_rgb[2], hz_rgb[3]), 28)
				draw_dashed_circle(mx, my, radius * 0.5, 1, layer0 + 8, Color(alpha * 0.45, hz_rgb[1], hz_rgb[2], hz_rgb[3]), 14)
			end
		end
	end

	-- -----------------------------------------------------------------------
	-- 3. Enemies by category (horde later: it is the bulk of every wave)
	-- -----------------------------------------------------------------------
	local enemies = state.enemies
	local styles = new_enemy_styles()
	local pins_left = MAX_EDGE_PINS
	local tags, tag_count = self._tag_queue or {}, 0

	self._tag_queue = tags

	local function draw_enemies(name, threat)
		local list = enemies and enemies[name]
		local cat = enemy_category_style(styles, name)

		if not list or not cat.visible then
			return
		end

		local pin = threat and show_pins

		for i = 1, #list do
			local e = list[i]
			local fade = sight_fade(e)

			if fade > 0 then
				local mx, my, clamped = project(e.x, e.y, pin and pins_left > 0)

				if mx then
					local style_name, rgb, type_scale = enemy_style(styles, e, cat)
					local msize = cat.size * cat.scale * type_scale
					local alpha = dim_for_dz(cat.alpha, e.z) * am * fade
					local age = e.first_seen and (now - e.first_seen) or math.huge

					if clamped then
						-- Detected, but past the edge: a smaller pin and a chevron,
						-- both pulsing for the first seconds after detection.
						pins_left = pins_left - 1

						local pulse = (show_alerts and age < EDGE_ALERT_TIME) and (0.55 + 0.45 * math.sin(now * 9)) or 1

						draw_marker(style_name, mx, my, msize * 0.75, rgb, alpha * 0.9 * pulse)
						draw_clamp_pointer(mx, my, 215 * am * fade * pulse, rgb, msize * 0.42 + 5)
					else
						draw_marker(style_name, mx, my, msize, rgb, alpha)

						if threat or name == "elite" then
							draw_height_arrow(mx, my, msize, e.z, rgb, alpha)
						end

						if threat then
							draw_new_contact(mx, my, e.first_seen, rgb, alpha, msize * 0.5)

							if show_tags and age < TAG_TIME then
								tag_count = tag_count + 1
								local tag = tags[tag_count] or {}

								tag.x, tag.y, tag.age, tag.rgb, tag.alpha, tag.enemy = mx, my, age, rgb, alpha, e
								tags[tag_count] = tag
							end
						end
					end
				end
			end
		end
	end

	draw_enemies("monster", true)
	draw_enemies("special", true)
	draw_enemies("elite", false)

	-- Name tags for the newest detections, newest first, at most four.
	if tag_count > 0 then
		for i = #tags, tag_count + 1, -1 do
			tags[i] = nil
		end

		table.sort(tags, function(a, b)
			return a.age < b.age
		end)

		local label_of = mod.strikemap_enemy_label

		for i = 1, math.min(4, tag_count) do
			local tag = tags[i]
			local ok, label = pcall(label_of, tag.enemy)

			if ok and type(label) == "string" and label ~= "" then
				local fade = tag.age > TAG_TIME - 0.5 and (TAG_TIME - tag.age) / 0.5 or 1

				draw_tag(string.upper(label), tag.x, tag.y, tag.rgb, tag.alpha * fade)
			end
		end
	end

	-- -----------------------------------------------------------------------
	-- 4. Medicae stations
	-- -----------------------------------------------------------------------
	if setting("show_medicae", true) ~= false and state.medicae then
		local m_style = setting("medicae_style", "cross")
		local rgb = colour_setting("medicae_color", "green")

		for i = 1, #state.medicae do
			local m = state.medicae[i]
			local fade = sight_fade(m)
			local mx, my, clamped = project(m.x, m.y, true)

			if fade > 0 and mx then
				local alpha = dim_for_dz(clamped and 140 or 235, m.z) * am * fade

				if m_style == "icon" then
					self:_queue_icon(MAT.medicae, mx, my, clamped and 16 or 22, rgb, alpha, PICKUP_ICON_LAYER + 1)
				else
					draw_symbol(gui, scale, "medicae", mx, my, clamped and 12 or 17, rgb, alpha, layer0 + 9)
				end

				-- Remaining charge count, live from the station extension.
				if setting("show_medicae_charges", true) ~= false and m.charges and not clamped then
					local crgb = m.charges > 0 and rgb or { 255, 110, 96 }

					draw_pill(gui, scale, mx + 11, my - 9, 14, 11, layer0 + 12, Color(alpha * 0.85, bg[1], bg[2], bg[3]))
					self:_queue_text(tostring(m.charges), mx + 11, my - 9, 14, 11, 10, crgb, alpha, ICON_LAYER + 12)
				end

				if clamped then
					draw_clamp_pointer(mx, my, 150 * am, rgb, 9)
				end
			end
		end
	end

	-- -----------------------------------------------------------------------
	-- 5. Teammates and their companions
	-- -----------------------------------------------------------------------
	if setting("show_teammates", true) ~= false and player_manager then
		local a_style = setting("ally_style", "class_icon")
		local color_mode = setting("ally_color_mode", "slot_colors")
		local fixed_rgb = colour_setting("ally_color", "cyan")
		local show_names = setting("show_ally_names", false) == true
		local show_tethers = setting("show_rescue_tethers", true) ~= false
		local players = player_manager:players()

		for _, other in pairs(players) do
			local unit = other.player_unit

			if unit and unit ~= view_unit and Unit.alive(unit) then
				local pos = Unit.world_position(unit, 1)
				local mx, my, clamped = project(pos.x, pos.y, true)

				if mx then
					local rgb = color_mode == "slot_colors" and slot_rgb(other) or fixed_rgb
					local status = teammate_live_status(unit, t)
					local alpha = (clamped and 150 or 240) * am
					local class_icon = a_style == "class_icon" and player_archetype_icon(other)
					local coherent = in_coherency(unit, pos.x, pos.y, pos.z)

					if class_icon then
						-- Dark disc keeps the thin class glyph legible on any floor.
						draw_circle_fill(gui, scale, mx, my, 9.2, 16, layer0 + 8, Color(alpha * 0.8, KEY_RGB[1], KEY_RGB[2], KEY_RGB[3]))
						self:_queue_text(class_icon, mx, my - 0.5, 24, 24, 20, rgb, alpha, layer0 + 10)
					else
						draw_marker(a_style == "class_icon" and "diamond" or a_style, mx, my, 17, rgb, alpha)
					end

					local fdx = status.fx * c - status.fy * s
					local fdy = -(status.fx * s + status.fy * c)
					local status_am = clamped and 0.6 * am or am

					draw_ally_status(gui, scale, mx, my, status, rgb, fdx, fdy, t, layer0 + 9, status_am, 10.5, not coherent)
					draw_ally_badges(self, gui, scale, mx, my, status.badges, ICON_LAYER + 6, status_am)

					-- Needs help: a "!" badge, and a tether to whatever has them
					-- (trapper net, hound, mutant, daemonhost).
					if status.downed then
						local bx, by = mx - 10, my - 10

						draw_circle_fill(gui, scale, bx, by, 6, 12, layer0 + 12, Color(240 * status_am, 255, 62, 48))
						draw_circle_fill(gui, scale, bx, by, 6.9, 12, layer0 + 11, Color(230 * status_am, KEY_RGB[1], KEY_RGB[2], KEY_RGB[3]))
						self:_queue_text("!", bx, by + 0.5, 12, 12, 11, { 255, 246, 236 }, 250 * status_am, ICON_LAYER + 12)

						if show_tethers and status.captor and Unit.alive(status.captor) then
							local ok, cpos = pcall(Unit.world_position, status.captor, 1)

							if ok and cpos then
								local tx, ty = project(cpos.x, cpos.y, true)

								if tx then
									draw_dashed_line(mx, my, tx, ty, 4, 3, 1.4, layer0 + 8, Color(210 * status_am, 255, 92, 74))
								end
							end
						end
					end

					if clamped then
						draw_clamp_pointer(mx, my, 160 * am, rgb)
					else
						draw_height_arrow(mx, my, 22, pos.z, rgb, alpha)

						if show_names then
							local ok, name = pcall(function()
								return other.name and other:name()
							end)

							if ok and type(name) == "string" and name ~= "" then
								self:_queue_text(name, mx, my + 19, 120, 13, 11, rgb, alpha * 0.92)
							end
						end
					end
				end
			end
		end
	end

	if setting("show_companions", true) ~= false and state.companions then
		local fallback_rgb = colour_setting("companions_color", "silver")

		for i = 1, #state.companions do
			local comp = state.companions[i]
			local mx, my = project(comp.x, comp.y, false)

			if mx then
				local rgb = slot_rgb(comp.owner) or fallback_rgb
				local alpha = dim_for_dz(220, comp.z) * am
				local fx, fy = comp.fx or 0, comp.fy or 1
				local cdx = fx * c - fy * s
				local cdy = -(fx * s + fy * c)

				draw_symbol(gui, scale, "ring", mx, my, 11, rgb, alpha, layer0 + 8)
				draw_line(gui, scale, mx + cdx * 5.5, my + cdy * 5.5, mx + cdx * 8.5, my + cdy * 8.5, 1.6,
					layer0 + 9, Color(alpha, rgb[1], rgb[2], rgb[3]))
			end
		end
	end

	-- -----------------------------------------------------------------------
	-- 6. Player pings from Darktide's smart-tag system
	-- -----------------------------------------------------------------------
	if setting("show_player_pings", true) ~= false and state.pings then
		for i = 1, #state.pings do
			local ping = state.pings[i]
			local mx, my, clamped = project(ping.x, ping.y, true)

			if mx then
				local rgb = ping.rgb or PALETTE.cyan
				local fade = ping.fade or 1
				local alpha = dim_for_dz(clamped and 150 or 245, ping.z) * am * fade

				draw_player_ping(mx, my, rgb, alpha, clamped and 16 or 22)
				draw_ping_item(ping.kind, mx, my, alpha)

				if clamped then
					draw_clamp_pointer(mx, my, 150 * am * fade, rgb)
				end
			end
		end
	end

	-- -----------------------------------------------------------------------
	-- 7. The horde: soft density blobs by default (a wave reads as a wave,
	-- and specialists stay crisp on top), or one dot per enemy.
	-- -----------------------------------------------------------------------
	if horde_blobs then
		local list = enemies and enemies.horde
		local cat = enemy_category_style(styles, "horde")

		if list and #list > 0 and cat.visible then
			draw_horde_blobs(self, gui, scale, list, cat, am, layer0 + 7, 9, 1, cx, cy,
				function(wx, wy)
					return project(wx, wy, false)
				end, sight_fade, dim_for_dz, quality)
		end
	else
		draw_enemies("horde", false)
	end

	-- -----------------------------------------------------------------------
	-- 8. Loose pickups and collectibles (lowest priority): map symbols, or
	-- the game's icons when Pickups -> Marker Style says so.
	-- -----------------------------------------------------------------------
	local function draw_item_group(list, kind, colour_id, base_alpha)
		local visual = PING_KIND_VISUALS[kind] or PING_KIND_VISUALS.pickup
		local rgb = colour_setting(colour_id)
		local use_icon = icon_pickups and visual.material

		for i = 1, #list do
			local item = list[i]
			local fade = sight_fade(item)

			if fade > 0 then
				local mx, my, clamped = project(item.x, item.y, true)

				if mx and not clamped then
					local alpha = dim_for_dz(base_alpha, item.z) * am * fade

					if use_icon then
						self:_queue_icon(visual.material, mx, my, (visual.size or 16) + 3, rgb, alpha, PICKUP_ICON_LAYER)
					else
						draw_symbol(gui, scale, visual.symbol or "dot", mx, my, visual.size or 14, rgb, alpha, layer0 + 8)
					end
				end
			end
		end
	end

	if setting("show_idols", true) ~= false and state.idols then
		local rgb = colour_setting("idols_color", "magenta")

		for i = 1, #state.idols do
			local idol = state.idols[i]
			local fade = sight_fade(idol)

			if fade > 0 then
				local mx, my, clamped = project(idol.x, idol.y, true)

				if mx and not clamped then
					draw_idol_star(gui, scale, mx, my, 7.5, layer0 + 8, dim_for_dz(240, idol.z) * am * fade, rgb)
				end
			end
		end
	end

	if setting("show_books", true) ~= false and state.books then
		draw_item_group(state.books, "book", "books_color", 235)
	end

	if setting("show_supplies", true) ~= false and state.supplies then
		draw_item_group(state.supplies, "luggable", "supplies_color", 220)
	end

	if setting("show_ammo_crates", true) ~= false and state.ammo_crates then
		draw_item_group(state.ammo_crates, "ammo_crate", "ammo_crates_color", 235)
	end

	if setting("show_med_crates", true) ~= false and state.med_crates then
		draw_item_group(state.med_crates, "med_crate", "med_crates_color", 235)
	end

	if setting("show_grenades", true) ~= false and state.grenades then
		draw_item_group(state.grenades, "grenade", "grenades_color", 225)
	end

	if setting("show_ammo_pickups", true) ~= false and state.ammo then
		draw_item_group(state.ammo, "ammo", "ammo_pickups_color", 220)
	end

	if setting("show_stimms", true) ~= false and state.stimms then
		local one_colour = setting("stimms_color_mode", "by_type") == "custom"
		local custom_rgb = one_colour and colour_setting("stimms_color", "cyan")

		for i = 1, #state.stimms do
			local item = state.stimms[i]
			local fade = sight_fade(item)

			if fade > 0 then
				local visual = PING_KIND_VISUALS[item.kind] or PING_KIND_VISUALS.pickup
				local mx, my, clamped = project(item.x, item.y, true)

				if mx and not clamped then
					local rgb = custom_rgb or palette_rgb(visual.color, "cyan")
					local alpha = dim_for_dz(230, item.z) * am * fade

					if icon_pickups and visual.material then
						self:_queue_icon(visual.material, mx, my, visual.size or 19, rgb, alpha, PICKUP_ICON_LAYER)
					else
						draw_symbol(gui, scale, "stimm", mx, my, visual.size or 16, rgb, alpha, layer0 + 8)
					end
				end
			end
		end
	end

	if setting("show_materials", false) == true and state.materials then
		draw_item_group(state.materials, "material", "materials_color", 170)
	end

	-- -----------------------------------------------------------------------
	-- 9. Captions live OUTSIDE the panel: who you are watching, and the
	-- tracking status line when it is switched on.
	-- -----------------------------------------------------------------------
	local corner = ctx.corner or "top_right"
	local above = corner == "bottom_left" or corner == "bottom_right" or corner == "bottom_center"
	local caption_y = above and (top - 16) or (bottom + 16)
	local view = state.view

	if view and view.spectating then
		local caption = hud_text("hud_spectating", view.spectated_name or "?")
		local w = math.min(size, 26 + #caption * 7)

		draw_pill(gui, scale, cx, caption_y, w, 18, layer0 + 14, Color(215 * am, bg[1], bg[2], bg[3]))
		self:_queue_text(caption, cx, caption_y, w - 10, 16, 11, { 160, 226, 255 }, 240 * am, ICON_LAYER + 14)
		caption_y = caption_y + (above and -20 or 20)
	end

	if setting("show_scan_status", false) == true and mod.strikemap_scan_status then
		local ok, line = pcall(mod.strikemap_scan_status)

		if ok and type(line) == "string" then
			draw_pill(gui, scale, cx, caption_y, size, 16, layer0 + 14, Color(200 * am, bg[1], bg[2], bg[3]))
			self:_queue_text(line, cx, caption_y, size - 12, 14, 10, { 168, 214, 200 }, 215 * am, ICON_LAYER + 14)
		end
	end

	-- -----------------------------------------------------------------------
	-- You: a bold white arrow with a dark keyline, dead centre. Tinted cool
	-- while you are watching a teammate rather than playing.
	-- -----------------------------------------------------------------------
	local perpx, perpy = -diry, dirx
	local arrow_rgb = view and view.spectating and { 160, 226, 255 } or { 250, 246, 232 }
	local tip, back, half, notch = 16, 10, 9.5, 4.5

	draw_tri(gui, scale, cx + dirx * (tip + 3), cy + diry * (tip + 3),
		cx - dirx * (back + 2.4) + perpx * (half + 3), cy - diry * (back + 2.4) + perpy * (half + 3),
		cx - dirx * (back + 2.4) - perpx * (half + 3), cy - diry * (back + 2.4) - perpy * (half + 3),
		layer0 + 13, Color(230 * am, KEY_RGB[1], KEY_RGB[2], KEY_RGB[3]))

	local tipx, tipy = cx + dirx * tip, cy + diry * tip
	local notchx, notchy = cx - dirx * notch, cy - diry * notch

	draw_tri(gui, scale, tipx, tipy, cx - dirx * back + perpx * half, cy - diry * back + perpy * half, notchx, notchy,
		layer0 + 14, Color(245 * am, arrow_rgb[1], arrow_rgb[2], arrow_rgb[3]))
	draw_tri(gui, scale, tipx, tipy, notchx, notchy, cx - dirx * back - perpx * half, cy - diry * back - perpy * half,
		layer0 + 14, Color(245 * am, arrow_rgb[1], arrow_rgb[2], arrow_rgb[3]))
end

-- ---------------------------------------------------------------------------
-- Full-map overview: the entire floor plan, projected in a tilted 2.5D view
-- with floors lifted by elevation and lit from the front, opened on a hotkey.
-- ---------------------------------------------------------------------------
function StrikemapElement:_fullmap_bounds(map)
	local b = self._fm_bounds

	-- revision guards live maps (expedition scan): geometry grows in place,
	-- so table identity alone would pin stale bounds
	if b and b.map == map and b.rev == (map.revision or 0) then
		return b
	end

	local tris = map.t
	local n = map.tri_count
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	local z0, z1 = math.huge, -math.huge

	for i = 0, n - 1 do
		local o = i * 7

		for k = 0, 2 do
			local x = tris[o + 1 + k * 2]
			local y = tris[o + 2 + k * 2]

			if x < x0 then x0 = x end
			if x > x1 then x1 = x end
			if y < y0 then y0 = y end
			if y > y1 then y1 = y end
		end

		local z = tris[o + 7]

		if z < z0 then z0 = z end
		if z > z1 then z1 = z end
	end

	b = { map = map, x0 = x0, y0 = y0, x1 = x1, y1 = y1, z0 = z0, z1 = z1 }
	self._fm_bounds = b

	return b
end

function StrikemapElement:_draw_fullmap_empty(ui_renderer, render_settings, state)
	local gui = ui_renderer.gui
	local scale = ui_renderer.scale or 1
	local am = render_settings and render_settings.alpha_multiplier or 1
	local layer0 = (render_settings and render_settings.start_layer or 0) + BASE_LAYER
	local sw, sh = virtual_screen_size(scale)

	draw_rect(gui, scale, 0, 0, sw, sh, layer0, Color(212 * am, 3, 5, 6))
	self:_queue_text(hud_text("hud_fullmap_title"), sw * 0.5, sh * 0.5 - 14, 600, 34, 26,
		{ 214, 236, 228 }, 240 * am, layer0 + 100)
	self:_queue_text(no_map_text(), sw * 0.5, sh * 0.5 + 18, 600, 20, 15,
		{ 150, 190, 182 }, 175 * am, layer0 + 100)
end

-- ---------------------------------------------------------------------------
-- Full-screen map: the whole mission as flat silhouettes with ONE floor lit
-- in the minimap's language - yours, or one stepped up or down with the
-- floor keys. The tilted perspectives lift floors by their height on top of
-- the same drawing, so the floor you are reading never changes meaning.
-- ---------------------------------------------------------------------------
local FM_VIEW_TEXT = { "hud_view_top_down", "hud_view_tactical", "hud_view_low" }
local FM_FLOOR_STEP = 3.5 -- metres per floor step on maps without baked levels

-- The levels within reach of the viewer, lowest first (what the floor keys
-- step through). Cached per 8 m cell.
function StrikemapElement:_fullmap_candidates(map, px, py)
	local key = math.floor(px / 8) .. ":" .. math.floor(py / 8)
	local cache = self._fm_candidates

	if cache and cache.map == map and cache.key == key then
		return cache.list
	end

	local cell = map.grid_cell or 16
	local ids = collect_indexed_ids(map.cells, map.cell_cache, cell, px - 36, py - 36, px + 36, py + 36)
	local tl, levels = map.tl, map.levels
	local seen, list = {}, {}

	for i = 1, #ids do
		local lid = tl[ids[i]]

		if not seen[lid] then
			seen[lid] = true
			list[#list + 1] = lid
		end
	end

	table.sort(list, function(a, b)
		return levels[(a - 1) * 3 + 1] + levels[(a - 1) * 3 + 2] < levels[(b - 1) * 3 + 1] + levels[(b - 1) * 3 + 2]
	end)

	self._fm_candidates = { map = map, key = key, list = list }

	return list
end

-- Which floor the full map lights: the lit set of levels (nil on maps with
-- no levels), the height everything is measured from, and the floor offset
-- actually applied (the keys cannot step past the top or bottom).
function StrikemapElement:_fullmap_selection(map, state, px, py, pz)
	local offset = state.fullmap_floor or 0

	if not (map.tl and map.levels) then
		local base = current_floor_reference(map, map.t, map.grid_cell or 16, px, py, pz)

		return nil, base + offset * FM_FLOOR_STEP, offset
	end

	local lit = self._fm_lit or {}
	local stack = self._fm_stack or {}

	self._fm_lit, self._fm_stack = lit, stack

	for k in pairs(lit) do
		lit[k] = nil
	end

	local current, under_z = level_under(map, px, py, pz, self._current_level, stack)

	current = current or self._current_level

	local list = self:_fullmap_candidates(map, px, py)
	local index

	for i = 1, #list do
		if list[i] == current then
			index = i
		end
	end

	local selected = current

	if index then
		local j = math.max(1, math.min(#list, index + offset))

		selected, offset = list[j], j - index
	else
		offset = 0
	end

	local sel_z = under_z or pz

	if selected then
		lit[selected] = true

		local companions = map.companions and map.companions[selected]

		if companions then
			for i = 1, #companions do
				lit[companions[i]] = true
			end
		end

		if selected ~= current then
			local o = (selected - 1) * 3

			sel_z = (map.levels[o + 1] + map.levels[o + 2]) * 0.5
		end
	end

	return lit, sel_z, offset
end

function StrikemapElement:_draw_fullmap_floor(f)
	local gui, scale, map, am, proj = f.gui, f.scale, f.map, f.am, f.proj
	local pal, layer0, lit, sel_z = f.pal, f.layer0, f.lit, f.sel_z
	local lift, z0, rc, rsin, tilt = f.lift, f.z0, f.rc, f.rsin, f.tilt
	local tris, tl, levels, cl = map.t, map.tl, map.levels, map.cl
	local leveled = lit ~= nil

	if not leveled then
		ensure_floor_vectors(map)
	end

	local n = map.tri_count
	local cap = f.budget
	local count = math.min(n, cap)
	local stride = n > count and (n / count) or 1
	local pos = 1
	local floor_rgb, below_rgb = pal.floor, pal.below
	local lit_c = Color(236 * am, floor_rgb[1], floor_rgb[2], floor_rgb[3])
	local below_c = Color(108 * am, below_rgb[1], below_rgb[2], below_rgb[3])
	local above_c = Color(52 * am, floor_rgb[1], floor_rgb[2], floor_rgb[3])
	local drawn = 0

	for _ = 1, count do
		local idx = stride > 1 and math.floor(pos) or pos

		pos = pos + stride

		local o = (idx - 1) * 7
		local tz = tris[o + 7]
		local colour, lit_tri, above

		if leveled then
			local lid = tl[idx]

			if lit[lid] then
				colour, lit_tri = lit_c, true
			else
				local lo = (lid - 1) * 3

				if levels[lo + 2] < sel_z - 1 then
					colour = below_c
				elseif levels[lo + 1] > sel_z + 1 then
					colour, above = above_c, true
				else
					colour = below_c
				end
			end
		else
			local dz = tz - sel_z

			if dz >= -1.8 and dz <= 1.8 then
				colour, lit_tri = lit_c, true
			elseif dz < 0 then
				colour = below_c
			else
				colour, above = above_c, true
			end
		end

		local layer

		if lift > 0 then
			local band = math.max(0, math.min(FM_MAX_BAND, math.floor((tz - z0) / FM_BAND)))

			layer = layer0 + 4 + band * 3 + (lit_tri and 1 or 0)
		else
			layer = layer0 + (lit_tri and 8 or above and 5 or 4)
		end

		local ax, ay = proj(tris[o + 1], tris[o + 2], tz)
		local bx, by = proj(tris[o + 3], tris[o + 4], tz)
		local cx, cy = proj(tris[o + 5], tris[o + 6], tz)

		draw_tri(gui, scale, ax, ay, bx, by, cx, cy, layer, colour)
		drawn = drawn + 1
	end

	-- Walls, ledges and doorways of the lit floor only.
	local wall_rgb = pal.wall
	local wall_c = Color(238 * am, wall_rgb[1], wall_rgb[2], wall_rgb[3])
	local ledge_c = Color(120 * am, wall_rgb[1], wall_rgb[2], wall_rgb[3])
	local cv = map.c
	local dead = map.contour_dead
	local classes = map.contour_class

	for idx = 1, map.contour_count or 0 do
		local o = (idx - 1) * 5
		local tz = cv[o + 5]
		local show, ledge

		if leveled then
			local m = (idx - 1) * 3
			local lid, outside = cl[m + 1], cl[m + 3]

			show = lit[lid] and cl[m + 2] ~= 2

			if show and outside > 0 then
				if lit[outside] then
					show = false
				elseif levels[(outside - 1) * 3 + 2] < tz - 0.5 then
					ledge = true
				end
			end
		else
			show = not (dead and dead[idx]) and (not classes or classes[idx] ~= 0)
				and tz >= sel_z - 1.8 and tz <= sel_z + 1.8
		end

		if show then
			local x1, y1 = proj(cv[o + 1], cv[o + 2], tz)
			local x2, y2 = proj(cv[o + 3], cv[o + 4], tz)
			local layer = lift > 0
				and layer0 + 6 + math.max(0, math.min(FM_MAX_BAND, math.floor((tz - z0) / FM_BAND))) * 3
				or layer0 + 9

			draw_line(gui, scale, x1, y1, x2, y2, ledge and 0.9 or 1.3, layer, ledge and ledge_c or wall_c)
		end
	end

	-- Stair glyphs on the lit floor.
	if leveled and map.f then
		local fv = map.f
		local key = Color(190 * am, KEY_RGB[1], KEY_RGB[2], KEY_RGB[3])
		local ink = Color(215 * am, wall_rgb[1], wall_rgb[2], wall_rgb[3])

		for i = 1, map.flight_count or 0 do
			local o = (i - 1) * 7

			if lit[fv[o + 7]] then
				local gx, gy = proj(fv[o + 1], fv[o + 2], (fv[o + 5] + fv[o + 6]) * 0.5)
				local dx, dy = fv[o + 3], fv[o + 4]
				local ux, uy = dx * rc - dy * rsin, -(dx * rsin + dy * rc) * tilt
				local ul = math.sqrt(ux * ux + uy * uy)

				if ul < 0.5 then
					ux, uy = 0, -1
				else
					ux, uy = ux / ul, uy / ul
				end

				local vx, vy = -uy, ux
				local layer = layer0 + 10

				for k = -1, 1 do
					local bx, by = gx + ux * k * 2.2, gy + uy * k * 2.2

					draw_line(gui, scale, bx - vx * 3.6, by - vy * 3.6, bx + vx * 3.6, by + vy * 3.6, 2.4, layer, key)
					draw_line(gui, scale, bx - vx * 3, by - vy * 3, bx + vx * 3, by + vy * 3, 1, layer + 1, ink)
				end

				if dx ~= 0 or dy ~= 0 then
					local tx, ty = gx + ux * 5.8, gy + uy * 5.8

					draw_tri(gui, scale, tx + ux * 1.4, ty + uy * 1.4, tx - ux * 2.4 + vx * 3.8, ty - uy * 2.4 + vy * 3.8,
						tx - ux * 2.4 - vx * 3.8, ty - uy * 2.4 - vy * 3.8, layer, key)
					draw_tri(gui, scale, tx, ty, tx - ux * 2.2 + vx * 2.5, ty - uy * 2.2 + vy * 2.5,
						tx - ux * 2.2 - vx * 2.5, ty - uy * 2.2 - vy * 2.5, layer + 1, ink)
				end
			end
		end
	end

	mod._last_geometry_drawn = drawn

	return drawn
end

function StrikemapElement:_draw_fullmap(ui_renderer, render_settings, t, map, state)
	local gui = ui_renderer.gui
	local scale = ui_renderer.scale or 1
	local am = render_settings and render_settings.alpha_multiplier or 1
	local layer0 = (render_settings and render_settings.start_layer or 0) + BASE_LAYER
	local sw, sh = virtual_screen_size(scale)
	local pal = palette()

	-- Same view as the corner map: you, the teammate you are spectating, or
	-- the camera.
	local px, py, pz, yaw, unit = self:_resolve_view(state)

	yaw = yaw or 0
	mod._camera_forward_x = math.sin(yaw)
	mod._camera_forward_y = math.cos(yaw)

	-- Backdrop dims the game behind the overview.
	draw_rect(gui, scale, 0, 0, sw, sh, layer0, Color(218 * am, pal.void[1], pal.void[2], pal.void[3]))

	local b = self:_fullmap_bounds(map)
	local mcx, mcy = (b.x0 + b.x1) * 0.5, (b.y0 + b.y1) * 0.5
	local map_w = math.max(1, b.x1 - b.x0)
	local map_h = math.max(1, b.y1 - b.y0)
	local z_range = math.max(0, b.z1 - b.z0)

	local rotate = setting("fullmap_rotate", false) == true
	local rc, rsin = 1, 0

	if rotate then
		rc, rsin = math.cos(yaw), math.sin(yaw)
	end

	local preset = FM_PITCH_PRESETS[state.fullmap_pitch_idx or 1] or FM_PITCH_PRESETS[1]
	local tilt, lift = preset.tilt, preset.lift
	local zoom = state.fullmap_zoom or 1
	local region_w = sw - 2 * FM_MARGIN
	local region_h = sh - 2 * FM_MARGIN - FM_TITLE_H
	-- rotating can swing either world axis onto either screen axis
	local span = rotate and (map_w + map_h) * 0.72 or nil
	local span_w = span or map_w
	local span_h = span or map_h
	local proj_h = span_h * tilt + z_range * lift
	local fit = math.min(region_w / span_w, region_h / proj_h) * zoom
	local center_x = sw * 0.5
	local center_y = FM_MARGIN + FM_TITLE_H + region_h * 0.5

	local function proj(wx, wy, wz)
		local dx, dy = wx - mcx, wy - mcy
		local rx = dx * rc - dy * rsin
		local ry = dx * rsin + dy * rc

		return center_x + rx * fit,
			center_y - ry * fit * tilt - (wz - b.z0) * fit * lift
	end

	local lit, sel_z, offset

	if px then
		lit, sel_z, offset = self:_fullmap_selection(map, state, px, py, pz)
	else
		lit, sel_z, offset = nil, b.z0, 0
	end

	local low_fidelity = setting("perf_fullmap_fidelity", "high") == "low"

	self:_draw_fullmap_floor({
		gui = gui,
		scale = scale,
		map = map,
		am = am,
		proj = proj,
		pal = pal,
		layer0 = layer0,
		lit = lit,
		sel_z = sel_z,
		lift = lift,
		tilt = tilt,
		rc = rc,
		rsin = rsin,
		z0 = b.z0,
		budget = low_fidelity and 6000 or MAX_FULLMAP_TRIS,
	})

	local ctx = {
		gui = gui,
		scale = scale,
		state = state,
		t = t,
		px = px,
		py = py,
		pz = pz,
		yaw = yaw,
		unit = unit,
		proj = proj,
		b = b,
		fit = fit,
		tilt = tilt,
		lift = lift,
		rc = rc,
		rsin = rsin,
		zoom = zoom,
		preset = preset,
		center_x = center_x,
		sw = sw,
		sh = sh,
		layer0 = layer0,
		am = am,
		pal = pal,
		sel_z = sel_z,
		floor_offset = offset,
	}

	self:_draw_fullmap_markers(ctx)
	self:_draw_fullmap_chrome(ctx)
end

-- The mission's display name ("Silo Cluster 18-66/a"), cached per mission id.
local _mission_titles = {}

local function mission_title(mission)
	if type(mission) ~= "string" then
		return ""
	end

	local cached = _mission_titles[mission]

	if cached then
		return cached
	end

	local ok, title = pcall(function()
		local templates = require("scripts/settings/mission/mission_templates")
		local template = templates and templates[mission]
		local key = template and template.mission_name
		local text = key and Localize(key)

		if type(text) == "string" and text ~= "" and text ~= key and not text:find("^<") then
			return text
		end

		return nil
	end)

	cached = ok and title or mission:gsub("_", " ")
	cached = cached:upper()
	_mission_titles[mission] = cached

	return cached
end

-- "[CTRL+M]" for a keybind option, or the unbound marker.
local function keybind_label(setting_id)
	local keys = setting(setting_id, nil)

	if type(keys) ~= "table" or not keys[1] then
		return hud_text("hud_unbound")
	end

	local parts = {}

	for i = 2, #keys do
		parts[#parts + 1] = tostring(keys[i])
	end

	parts[#parts + 1] = tostring(keys[1])

	return "[" .. table.concat(parts, "+"):gsub("_", " "):upper() .. "]"
end

function StrikemapElement:_draw_fullmap_markers(ctx)
	local gui, scale, state, t = ctx.gui, ctx.scale, ctx.state, ctx.t
	local px, py, pz, yaw, unit = ctx.px, ctx.py, ctx.pz, ctx.yaw, ctx.unit
	local proj, b, fit, tilt, lift = ctx.proj, ctx.b, ctx.fit, ctx.tilt, ctx.lift
	local rc, rsin = ctx.rc, ctx.rsin
	local sw, sh = ctx.sw, ctx.sh
	local layer0, am, pal, sel_z = ctx.layer0, ctx.am, ctx.pal, ctx.sel_z
	local mlayer = layer0 + 90
	local ilayer = layer0 + 95
	local tlayer = layer0 + 100
	local now = state.mission_time or 0
	local text_rgb, bg = pal.text, pal.void
	local left, top = FM_MARGIN - 10, FM_MARGIN + FM_TITLE_H - 6
	local right, bottom = sw - FM_MARGIN + 10, sh - FM_MARGIN + 6
	local icon_pickups = setting("pickup_style", "symbols") == "icons"
	local horde_blobs = setting("horde_style", "blobs") ~= "dots"
	local show_tags = setting("show_special_tags", true) ~= false

	-- Markers on another floor than the one shown are dimmed and get an arrow.
	local function dim(alpha, wz)
		if wz and math.abs(wz - sel_z) > MARKER_DIM_DZ then
			return alpha * 0.5
		end

		return alpha
	end

	local function height_arrow(mx, my, msize, wz, rgb, alpha)
		if not wz or setting("show_height_arrows", true) == false then
			return
		end

		local dz = wz - sel_z

		if dz <= MARKER_DIM_DZ and dz >= -MARKER_DIM_DZ then
			return
		end

		local ax, ay = mx + msize * 0.42 + 4, my - msize * 0.42
		local h = 3.6
		local dir = dz > 0 and -1 or 1

		draw_tri(gui, scale, ax, ay + dir * (h + 1.3), ax + h + 1.4, ay - dir * (h * 0.7 + 1),
			ax - h - 1.4, ay - dir * (h * 0.7 + 1), mlayer + 2, Color(alpha * 0.85, KEY_RGB[1], KEY_RGB[2], KEY_RGB[3]))
		draw_tri(gui, scale, ax, ay + dir * h, ax + h, ay - dir * h * 0.7,
			ax - h, ay - dir * h * 0.7, mlayer + 3, Color(alpha, rgb[1], rgb[2], rgb[3]))
	end

	-- Ground pin for lifted markers in the tilted perspectives.
	local function stem(wx, wy, wz, rgb, a)
		if lift <= 0 then
			return
		end

		local mx, my = proj(wx, wy, wz)
		local _, gy = proj(wx, wy, b.z0)
		local drop = gy - my

		if drop > 12 then
			draw_line(gui, scale, mx, my, mx, my + math.min(drop, 40), 1.2, mlayer - 2, Color(a * 0.38, rgb[1], rgb[2], rgb[3]))
		end
	end

	local function clipped(x1, y1, x2, y2, thickness, layer, color)
		local ax, ay, bx, by = clip_line_rect(x1, y1, x2, y2, left, top, right, bottom)

		if ax then
			draw_line(gui, scale, ax, ay, bx, by, thickness, layer, color)
		end
	end

	local function dashed_circle(ox, oy, radius, thickness, layer, color, dashes)
		local step = math.pi * 2 / dashes

		for k = 0, dashes - 1 do
			local a0 = k * step
			local a1 = a0 + step * 0.55
			local a2 = (a0 + a1) * 0.5

			clipped(ox + math.cos(a0) * radius, oy + math.sin(a0) * radius * tilt,
				ox + math.cos(a2) * radius, oy + math.sin(a2) * radius * tilt, thickness, layer, color)
			clipped(ox + math.cos(a2) * radius, oy + math.sin(a2) * radius * tilt,
				ox + math.cos(a1) * radius, oy + math.sin(a1) * radius * tilt, thickness, layer, color)
		end
	end

	local function dashed_line(x1, y1, x2, y2, dash, gap, thickness, layer, color)
		local dx, dy = x2 - x1, y2 - y1
		local len = math.sqrt(dx * dx + dy * dy)

		if len < 0.5 then
			return
		end

		dx, dy = dx / len, dy / len

		local d = 0

		while d < len do
			local e = math.min(len, d + dash)

			clipped(x1 + dx * d, y1 + dy * d, x1 + dx * e, y1 + dy * e, thickness, layer, color)
			d = d + dash + gap
		end
	end

	local sight_mode = setting("marker_visibility_mode", "sensor")
	local sight_filter = sight_mode ~= "all"

	local function sight_fade(entry)
		if not sight_filter or entry == nil then
			return 1
		end

		local a = entry.sight_alpha

		if a == nil then
			return entry.visible_by_sight == false and 0 or 1
		end

		return a
	end

	local function marker(style_name, mx, my, msize, rgb, alpha)
		if draw_symbol(gui, scale, style_name, mx, my, msize, rgb, alpha, mlayer) then
			return
		end

		local material = style_name == "skull" and MAT.skull or style_name == "enemy" and MAT.enemy
			or style_name == "enemy_priority" and MAT.enemy_priority

		if material then
			self:_queue_icon(material, mx, my, msize, rgb, alpha, ilayer + 3)
		else
			draw_symbol(gui, scale, "diamond", mx, my, msize, rgb, alpha, mlayer)
		end
	end

	if setting("show_live_gates", true) ~= false and state.gates then
		for i = 1, #state.gates do
			local gate = state.gates[i]
			local lx, ly, label, rgb, label_alpha = draw_live_gate(gui, scale, gate, state.mission_time,
				function(wx, wy, wz)
					return proj(wx, wy, wz or gate.z or b.z0)
				end, mlayer + 8, am)

			if label and lx then
				self:_queue_text(event_text(label), lx, ly - 3, 150, 18, 13, rgb, label_alpha, tlayer + 4)
			end
		end
	end

	if setting("show_tactical_updates", true) ~= false and state.objective_events then
		for i = 1, #state.objective_events do
			local event = state.objective_events[i]
			local lx, ly, label, rgb, label_alpha = draw_tactical_event(gui, scale, event, state.mission_time,
				function(wx, wy, wz)
					return proj(wx, wy, wz or event.z or b.z0)
				end, mlayer + 14, am)

			if label and lx then
				self:_queue_text(event_text(label), lx, ly - 3, 180, 20, 14, rgb, label_alpha, tlayer + 6)
			end
		end
	end

	-- Objectives.
	if setting("show_objectives", true) ~= false and state.objectives then
		local rgb = colour_setting("objective_color", "gold")
		local o_style = setting("objective_style", "diamond")

		for i = 1, #state.objectives do
			local ob = state.objectives[i]
			local mx, my = proj(ob.x, ob.y, ob.z)
			local alpha = dim(245, ob.z) * am

			stem(ob.x, ob.y, ob.z, rgb, alpha)

			if o_style == "icon" then
				self:_queue_icon(MAT.objective, mx, my, 30, rgb, alpha, ilayer + 4)
			else
				draw_symbol(gui, scale, "objective", mx, my, 24, rgb, alpha, mlayer + 1)
			end

			height_arrow(mx, my, 24, ob.z, rgb, alpha)
		end
	end

	-- Respawns: the predicted beacon with its countdown, and, when asked
	-- for, every beacon in the mission.
	local respawn = state.respawn

	if respawn then
		local rgb = colour_setting("respawn_color", "mint")
		local pick = setting("show_respawn", true) ~= false and respawn.count > 0 and respawn.beacon or nil

		if setting("show_all_beacons", false) == true and respawn.beacons then
			for i = 1, #respawn.beacons do
				local beacon = respawn.beacons[i]

				if not pick or pick.unit ~= beacon.unit then
					local mx, my = proj(beacon.x, beacon.y, beacon.z)

					draw_symbol(gui, scale, "respawn", mx, my, 15, rgb, dim(140, beacon.z) * am, mlayer)
				end
			end
		end

		if pick then
			local mx, my = proj(pick.x, pick.y, pick.z)
			local alpha = dim(245, pick.z) * am
			local p = ((t or 0) * 0.5) % 1
			local seconds

			for i = 1, respawn.count do
				local left = respawn.waiting[i].seconds

				if left and (not seconds or left < seconds) then
					seconds = left
				end
			end

			local key = pick.guarded and (seconds and "hud_respawn_guarded" or "hud_respawn_guarded_now")
				or (seconds and "hud_respawn_in" or "hud_respawn_now")
			local text = seconds and hud_text(key, seconds) or hud_text(key)
			local w = 14 + #text * 6.4

			stem(pick.x, pick.y, pick.z, rgb, alpha)
			draw_ring(gui, scale, mx, my, 11 + p * 12, 12.6 + p * 12, 24, mlayer + 1,
				Color(alpha * (1 - p) * 0.7, rgb[1], rgb[2], rgb[3]))
			draw_symbol(gui, scale, "respawn", mx, my, 24, rgb, alpha, mlayer + 2)
			draw_pill(gui, scale, mx, my - 24, w, 15, mlayer + 6, Color(alpha * 0.85, bg[1], bg[2], bg[3]))
			self:_queue_text(text, mx, my - 24, w, 14, 11, pick.guarded and { 255, 120, 100 } or rgb, alpha, tlayer)

			local who = respawn.lead_is_local and hud_text("hud_you") or string.upper(tostring(respawn.lead_name or "?"))
			local hint, hint_rgb

			if respawn.forward and respawn.forward <= 10 then
				hint, hint_rgb = hud_text("hud_respawn_hold", who, respawn.forward), { 255, 190, 70 }
			elseif respawn.back and respawn.back <= 80 then
				hint, hint_rgb = hud_text("hud_respawn_back", who, respawn.back), rgb
			end

			if hint then
				local hw = 14 + #hint * 6.4

				draw_pill(gui, scale, mx, my + 22, hw, 15, mlayer + 6, Color(alpha * 0.8, bg[1], bg[2], bg[3]))
				self:_queue_text(hint, mx, my + 22, hw, 14, 11, hint_rgb, alpha * 0.95, tlayer)
			end

			local alt = respawn.back_beacon

			if alt and respawn.back and respawn.back <= 80 then
				local ax, ay = proj(alt.x, alt.y, alt.z)

				draw_symbol(gui, scale, "respawn", ax, ay, 17, rgb, dim(160, alt.z) * am, mlayer)
			end
			height_arrow(mx, my, 24, pick.z, rgb, alpha)
		end
	end

	-- Sleeping daemonhosts: wake radius.
	if state.hazards then
		local hz_rgb = { 232, 96, 118 }

		for i = 1, #state.hazards do
			local hz = state.hazards[i]
			local fade = sight_fade(hz.entry)

			if fade > 0 then
				local mx, my = proj(hz.x, hz.y, hz.z)
				local pulse = 0.75 + 0.25 * math.sin((t or 0) * 2.2)

				dashed_circle(mx, my, (hz.radius or 10) * fit, 1.4, mlayer - 1,
					Color(dim(150, hz.z) * am * fade * pulse, hz_rgb[1], hz_rgb[2], hz_rgb[3]), 28)
			end
		end
	end

	-- Enemies in the corner map's styles, horde last.
	local enemies = state.enemies
	local styles = new_enemy_styles()
	local tags, tag_count = {}, 0

	if enemies then
		local order = { "monster", "special", "elite" }

		for c = 1, #order do
			local name = order[c]
			local list = enemies[name]
			local cat = enemy_category_style(styles, name)

			if list and cat.visible then
				for i = 1, #list do
					local e = list[i]
					local fade = sight_fade(e)

					if fade > 0 then
						local style_name, rgb, type_scale = enemy_style(styles, e, cat)
						local mx, my = proj(e.x, e.y, e.z)
						local alpha = dim(cat.alpha, e.z) * am * fade
						local msize = cat.size * cat.scale * type_scale * 0.9
						local age = e.first_seen and (now - e.first_seen) or math.huge

						if c <= 2 then
							stem(e.x, e.y, e.z, rgb, alpha)
						end

						marker(style_name, mx, my, msize, rgb, alpha)
						height_arrow(mx, my, msize, e.z, rgb, alpha)

						if c <= 2 then
							if age <= THREAT_PULSE_TIME and setting("pulse_new_threats", true) ~= false then
								local p = age / THREAT_PULSE_TIME
								local r = msize * 0.5 + 1 + p * 12

								draw_ring(gui, scale, mx, my, r, r + 1.8, 22, mlayer + 2, Color(alpha * (1 - p), rgb[1], rgb[2], rgb[3]))
							end

							if show_tags and age < TAG_TIME then
								tag_count = tag_count + 1
								tags[tag_count] = { x = mx, y = my, age = age, rgb = rgb, alpha = alpha, enemy = e }
							end
						end
					end
				end
			end
		end

		local horde = enemies.horde
		local cat = enemy_category_style(styles, "horde")

		if horde and cat.visible then
			if horde_blobs then
				draw_horde_blobs(self, gui, scale, horde, cat, am, mlayer - 3, 7, 0.7, 0, 0,
					function(wx, wy, wz)
						return proj(wx, wy, wz)
					end, sight_fade, dim, effects_quality())
			else
				for i = 1, #horde do
					local e = horde[i]
					local fade = sight_fade(e)

					if fade > 0 then
						local style_name, rgb, type_scale = enemy_style(styles, e, cat)
						local mx, my = proj(e.x, e.y, e.z)

						marker(style_name, mx, my, cat.size * cat.scale * type_scale * 0.8, rgb, dim(cat.alpha, e.z) * am * fade)
					end
				end
			end
		end
	end

	if tag_count > 0 then
		table.sort(tags, function(a, b)
			return a.age < b.age
		end)

		local labels = self._tag_labels or {}

		self._tag_labels = labels

		for i = 1, math.min(6, tag_count) do
			local tag = tags[i]
			local key = tag.enemy.enemy_type or "?"
			local label = labels[key]

			if label == nil then
				local ok, text = pcall(mod.strikemap_entry_label, tag.enemy)

				label = ok and type(text) == "string" and text ~= "" and string.upper(text) or false
				labels[key] = label
			end

			if label then
				local fade = tag.age > TAG_TIME - 0.5 and (TAG_TIME - tag.age) / 0.5 or 1
				local w = 12 + #label * 6.4
				local ty = tag.y - 18

				draw_pill(gui, scale, tag.x, ty, w, 15, mlayer + 6, Color(tag.alpha * fade * 0.85, bg[1], bg[2], bg[3]))
				self:_queue_text(label, tag.x, ty, w, 14, 11, tag.rgb, tag.alpha * fade, tlayer)
			end
		end
	end

	if setting("show_medicae", true) ~= false and state.medicae then
		local rgb = colour_setting("medicae_color", "green")
		local m_style = setting("medicae_style", "cross")

		for i = 1, #state.medicae do
			local m = state.medicae[i]
			local fade = sight_fade(m)

			if fade > 0 then
				local mx, my = proj(m.x, m.y, m.z)
				local alpha = dim(235, m.z) * am * fade

				stem(m.x, m.y, m.z, rgb, alpha)

				if m_style == "icon" then
					self:_queue_icon(MAT.medicae, mx, my, 26, rgb, alpha, ilayer + 1)
				else
					draw_symbol(gui, scale, "medicae", mx, my, 20, rgb, alpha, mlayer + 1)
				end

				if setting("show_medicae_charges", true) ~= false and m.charges then
					local crgb = m.charges > 0 and rgb or { 255, 110, 96 }

					draw_pill(gui, scale, mx + 13, my - 11, 16, 13, mlayer + 4, Color(alpha * 0.85, bg[1], bg[2], bg[3]))
					self:_queue_text(tostring(m.charges), mx + 13, my - 11, 16, 13, 12, crgb, alpha, tlayer)
				end
			end
		end
	end

	-- Teammates: the corner map's glyph, ring, badges, help badge and tether.
	if setting("show_teammates", true) ~= false and Managers.player then
		local a_style = setting("ally_style", "class_icon")
		local color_mode = setting("ally_color_mode", "slot_colors")
		local fixed_rgb = colour_setting("ally_color", "cyan")
		local show_names = setting("show_ally_names", false) == true
		local show_tethers = setting("show_rescue_tethers", true) ~= false

		for _, other in pairs(Managers.player:players()) do
			local ou = other and other.player_unit

			if ou and ou ~= unit and Unit.alive(ou) then
				local p = Unit.world_position(ou, 1)
				local rgb = color_mode == "slot_colors" and slot_rgb(other) or fixed_rgb
				local class_icon = a_style == "class_icon" and player_archetype_icon(other)
				local status = teammate_live_status(ou, t)
				local mx, my = proj(p.x, p.y, p.z)
				local alpha = dim(245, p.z) * am

				stem(p.x, p.y, p.z, rgb, alpha)

				if class_icon then
					draw_circle_fill(gui, scale, mx, my, 10.5, 16, mlayer, Color(alpha * 0.8, KEY_RGB[1], KEY_RGB[2], KEY_RGB[3]))
					self:_queue_text(class_icon, mx, my - 0.5, 26, 26, 22, rgb, alpha, tlayer)
				else
					marker(a_style == "class_icon" and "diamond" or a_style, mx, my, 19, rgb, alpha)
				end

				local rhx = status.fx * rc - status.fy * rsin
				local rhy = status.fx * rsin + status.fy * rc

				draw_ally_status(gui, scale, mx, my, status, rgb, rhx, -rhy * tilt, t, mlayer + 1, am, 12)
				draw_ally_badges(self, gui, scale, mx, my, status.badges, ilayer + 8, am)
				height_arrow(mx + 4, my, 24, p.z, rgb, alpha)

				if status.downed then
					local bx, by = mx - 12, my - 12

					draw_circle_fill(gui, scale, bx, by, 7.6, 12, mlayer + 3, Color(230 * am, KEY_RGB[1], KEY_RGB[2], KEY_RGB[3]))
					draw_circle_fill(gui, scale, bx, by, 6.6, 12, mlayer + 4, Color(240 * am, 255, 62, 48))
					self:_queue_text("!", bx, by + 0.5, 14, 14, 12, { 255, 246, 236 }, 250 * am, tlayer)

					if show_tethers and status.captor and Unit.alive(status.captor) then
						local ok, cpos = pcall(Unit.world_position, status.captor, 1)

						if ok and cpos then
							local tx, ty = proj(cpos.x, cpos.y, cpos.z)

							dashed_line(mx, my, tx, ty, 5, 4, 1.5, mlayer - 1, Color(210 * am, 255, 92, 74))
						end
					end
				end

				if show_names then
					local ok, name = pcall(function()
						return other.name and other:name()
					end)

					if ok and type(name) == "string" and name ~= "" then
						self:_queue_text(name, mx, my + 22, 140, 14, 12, rgb, 230 * am, tlayer)
					end
				end
			end
		end
	end

	if setting("show_companions", true) ~= false and state.companions then
		local fallback_rgb = colour_setting("companions_color", "silver")

		for i = 1, #state.companions do
			local comp = state.companions[i]
			local rgb = slot_rgb(comp.owner) or fallback_rgb
			local mx, my = proj(comp.x, comp.y, comp.z)

			draw_symbol(gui, scale, "ring", mx, my, 12, rgb, dim(230, comp.z) * am, mlayer)
		end
	end

	-- Pickups: symbols, or the game's icons.
	local function item_group(list, kind, colour_id, base_alpha)
		local visual = PING_KIND_VISUALS[kind] or PING_KIND_VISUALS.pickup
		local rgb = colour_setting(colour_id)
		local use_icon = icon_pickups and visual.material

		for i = 1, #list do
			local item = list[i]
			local fade = sight_fade(item)

			if fade > 0 then
				local mx, my = proj(item.x, item.y, item.z)
				local alpha = dim(base_alpha, item.z) * am * fade

				if use_icon then
					self:_queue_icon(visual.material, mx, my, (visual.size or 16) + 6, rgb, alpha, ilayer)
				else
					draw_symbol(gui, scale, visual.symbol or "dot", mx, my, (visual.size or 14) + 2, rgb, alpha, mlayer)
				end
			end
		end
	end

	if setting("show_idols", true) ~= false and state.idols then
		local rgb = colour_setting("idols_color", "magenta")

		for i = 1, #state.idols do
			local idol = state.idols[i]
			local fade = sight_fade(idol)

			if fade > 0 then
				local mx, my = proj(idol.x, idol.y, idol.z)

				draw_idol_star(gui, scale, mx, my, 9, mlayer, dim(245, idol.z) * am * fade, rgb)
			end
		end
	end

	if setting("show_books", true) ~= false and state.books then
		item_group(state.books, "book", "books_color", 240)
	end

	if setting("show_supplies", true) ~= false and state.supplies then
		item_group(state.supplies, "luggable", "supplies_color", 225)
	end

	if setting("show_ammo_crates", true) ~= false and state.ammo_crates then
		item_group(state.ammo_crates, "ammo_crate", "ammo_crates_color", 240)
	end

	if setting("show_med_crates", true) ~= false and state.med_crates then
		item_group(state.med_crates, "med_crate", "med_crates_color", 240)
	end

	if setting("show_grenades", true) ~= false and state.grenades then
		item_group(state.grenades, "grenade", "grenades_color", 230)
	end

	if setting("show_ammo_pickups", true) ~= false and state.ammo then
		item_group(state.ammo, "ammo", "ammo_pickups_color", 225)
	end

	if setting("show_stimms", true) ~= false and state.stimms then
		local one_colour = setting("stimms_color_mode", "by_type") == "custom"
		local custom_rgb = one_colour and colour_setting("stimms_color", "cyan")

		for i = 1, #state.stimms do
			local item = state.stimms[i]
			local fade = sight_fade(item)

			if fade > 0 then
				local visual = PING_KIND_VISUALS[item.kind] or PING_KIND_VISUALS.pickup
				local mx, my = proj(item.x, item.y, item.z)
				local rgb = custom_rgb or palette_rgb(visual.color, "cyan")
				local alpha = dim(235, item.z) * am * fade

				if icon_pickups and visual.material then
					self:_queue_icon(visual.material, mx, my, (visual.size or 19) + 3, rgb, alpha, ilayer)
				else
					draw_symbol(gui, scale, "stimm", mx, my, (visual.size or 16) + 2, rgb, alpha, mlayer)
				end
			end
		end
	end

	if setting("show_materials", false) == true and state.materials then
		item_group(state.materials, "material", "materials_color", 180)
	end

	if setting("show_player_pings", true) ~= false and state.pings then
		for i = 1, #state.pings do
			local ping = state.pings[i]
			local rgb = ping.rgb or PALETTE.cyan
			local alpha = 245 * am * (ping.fade or 1)
			local mx, my = proj(ping.x, ping.y, ping.z)
			local p = ((t or 0) * 0.8) % 1
			local r = 30 * (0.3 + 0.7 * p)

			draw_ring(gui, scale, mx, my, r, r + 1.8, 24, mlayer + 4, Color(alpha * (1 - p) * 0.85, rgb[1], rgb[2], rgb[3]))
			draw_ring(gui, scale, mx, my, 9, 10.4, 18, mlayer + 4, Color(alpha * 0.5, rgb[1], rgb[2], rgb[3]))

			local visual = ping.kind and PING_KIND_VISUALS[ping.kind]

			if visual then
				local item_rgb = palette_rgb(visual.color, "white")

				if icon_pickups and visual.material then
					self:_queue_icon(visual.material, mx, my, (visual.size or 18) + 4, item_rgb, alpha, ilayer + 6)
				else
					draw_symbol(gui, scale, visual.symbol or "dot", mx, my, (visual.size or 14) + 2, item_rgb, alpha, mlayer + 5)
				end
			else
				draw_symbol(gui, scale, "dot", mx, my, 11, text_rgb, alpha, mlayer + 5)
			end
		end
	end

	-- Your arrow (or the spectated teammate's, in blue).
	if px then
		local mx, my = proj(px, py, pz)
		local spectating = state.view and state.view.spectating
		local arrow_rgb = spectating and { 160, 226, 255 } or { 250, 246, 232 }

		stem(px, py, pz, arrow_rgb, 246 * am)

		local hx, hy = math.sin(yaw), math.cos(yaw)
		local rhx = hx * rc - hy * rsin
		local rhy = hx * rsin + hy * rc
		local dirx, diry = rhx, -rhy * tilt
		local dl = math.sqrt(dirx * dirx + diry * diry)

		if dl > 0.001 then
			dirx, diry = dirx / dl, diry / dl
		end

		local perpx, perpy = -diry, dirx
		local tip, back, half, notch = 17, 11, 10, 5

		draw_tri(gui, scale, mx + dirx * (tip + 3), my + diry * (tip + 3),
			mx - dirx * (back + 2.4) + perpx * (half + 3), my - diry * (back + 2.4) + perpy * (half + 3),
			mx - dirx * (back + 2.4) - perpx * (half + 3), my - diry * (back + 2.4) - perpy * (half + 3),
			mlayer + 3, Color(230 * am, KEY_RGB[1], KEY_RGB[2], KEY_RGB[3]))
		draw_tri(gui, scale, mx + dirx * tip, my + diry * tip,
			mx - dirx * back + perpx * half, my - diry * back + perpy * half,
			mx - dirx * notch, my - diry * notch,
			mlayer + 4, Color(246 * am, arrow_rgb[1], arrow_rgb[2], arrow_rgb[3]))
		draw_tri(gui, scale, mx + dirx * tip, my + diry * tip,
			mx - dirx * notch, my - diry * notch,
			mx - dirx * back - perpx * half, my - diry * back - perpy * half,
			mlayer + 4, Color(246 * am, arrow_rgb[1], arrow_rgb[2], arrow_rgb[3]))
	end
end

-- Title, frame, compass, readouts, scale bar and key hints.
function StrikemapElement:_draw_fullmap_chrome(ctx)
	local gui, scale, state = ctx.gui, ctx.scale, ctx.state
	local rc, rsin, zoom, fit, tilt = ctx.rc, ctx.rsin, ctx.zoom, ctx.fit, ctx.tilt
	local center_x, sw, sh = ctx.center_x, ctx.sw, ctx.sh
	local layer0, am, pal = ctx.layer0, ctx.am, ctx.pal
	local tlayer = layer0 + 100
	local frame_rgb, text_rgb, bg = pal.frame, pal.text, pal.void
	local dim_rgb = { text_rgb[1] * 0.72, text_rgb[2] * 0.72, text_rgb[3] * 0.72 }
	local region_top = FM_MARGIN + FM_TITLE_H
	local region_left, region_w = FM_MARGIN - 10, sw - 2 * FM_MARGIN + 20
	local region_h = sh - region_top - FM_MARGIN + 12

	-- Frame and title rule.
	draw_rect_outline(gui, scale, region_left, region_top - 6, region_w, region_h, 1, layer0 + 92,
		Color(120 * am, frame_rgb[1], frame_rgb[2], frame_rgb[3]))
	draw_rect(gui, scale, FM_MARGIN, region_top - 16, sw - 2 * FM_MARGIN, 1, layer0 + 92,
		Color(140 * am, frame_rgb[1], frame_rgb[2], frame_rgb[3]))
	self:_queue_text(mission_title(state.mission), center_x, FM_MARGIN + 18, 900, 34, 26, text_rgb, 242 * am, tlayer)

	local subtitle = hud_text("hud_fullmap_title")

	if state.view and state.view.spectating then
		subtitle = subtitle .. "   -   " .. hud_text("hud_spectating", state.view.spectated_name or "?")
	end

	self:_queue_text(subtitle, center_x, FM_MARGIN + 44, 700, 20, 14, dim_rgb, 200 * am, tlayer)

	-- Compass: an N tab that points at true north even when the map rotates.
	local comp_x = sw - FM_MARGIN - 22
	local comp_y = region_top + 22
	local ndx, ndy = -rsin, -rc * tilt
	local ndl = math.sqrt(ndx * ndx + ndy * ndy)

	if ndl > 0.001 then
		ndx, ndy = ndx / ndl, ndy / ndl
	end

	draw_circle_fill(gui, scale, comp_x, comp_y, 15, 24, layer0 + 92, Color(235 * am, bg[1], bg[2], bg[3]))
	draw_ring(gui, scale, comp_x, comp_y, 14, 15.4, 24, layer0 + 93, Color(220 * am, frame_rgb[1], frame_rgb[2], frame_rgb[3]))
	draw_tri(gui, scale, comp_x + ndx * 12, comp_y + ndy * 12,
		comp_x + ndx * 3 - ndy * 4.5, comp_y + ndy * 3 + ndx * 4.5,
		comp_x + ndx * 3 + ndy * 4.5, comp_y + ndy * 3 - ndx * 4.5,
		layer0 + 93, Color(240 * am, text_rgb[1], text_rgb[2], text_rgb[3]))
	self:_queue_text("N", comp_x - ndx * 6, comp_y - ndy * 6 + 0.5, 16, 14, 11, text_rgb, 230 * am, tlayer)

	-- Readouts under the compass: floor, perspective, zoom.
	local offset = ctx.floor_offset or 0
	local floor_text

	if offset > 0 then
		floor_text = hud_text("hud_floor_up", offset)
	elseif offset < 0 then
		floor_text = hud_text("hud_floor_down", -offset)
	else
		floor_text = hud_text("hud_floor_yours")
	end

	local ry = comp_y + 32

	if offset ~= 0 then
		draw_pill(gui, scale, comp_x - 36, ry, 96, 18, layer0 + 92, Color(230 * am, text_rgb[1], text_rgb[2], text_rgb[3]))
		self:_queue_text(floor_text, comp_x - 36, ry, 96, 16, 12, bg, 250 * am, tlayer)
	else
		self:_queue_text(floor_text, comp_x - 36, ry, 120, 16, 12, dim_rgb, 200 * am, tlayer)
	end

	self:_queue_text(hud_text(FM_VIEW_TEXT[state.fullmap_pitch_idx or 1] or "hud_view_top_down"),
		comp_x - 36, ry + 18, 120, 14, 11, dim_rgb, 170 * am, tlayer)

	if math.abs(zoom - 1) > 0.01 then
		self:_queue_text(hud_text("hud_zoom", string.format("%.1f", zoom)), comp_x - 36, ry + 34, 120, 14, 11,
			dim_rgb, 170 * am, tlayer)
	end

	-- Scale bar, bottom-left.
	local bar_m = 20
	local bar_px = bar_m * fit
	local barx = FM_MARGIN + 6
	local bary = sh - FM_MARGIN + 8
	local bar_c = Color(170 * am, frame_rgb[1], frame_rgb[2], frame_rgb[3])

	draw_rect(gui, scale, barx, bary, bar_px, 2, layer0 + 92, bar_c)
	draw_rect(gui, scale, barx, bary - 4, 2, 9, layer0 + 92, bar_c)
	draw_rect(gui, scale, barx + bar_px, bary - 4, 2, 9, layer0 + 92, bar_c)
	self:_queue_text(hud_text("hud_span", bar_m), barx + bar_px * 0.5, bary - 15, 60, 14, 12, dim_rgb, 190 * am, tlayer)

	-- Key hints with the keys actually bound, bottom-right.
	local close_key = state.fullmap_peek and keybind_label("kb_peek_fullmap") or keybind_label("kb_toggle_fullmap")
	local hints = hud_text("hud_hint_close", close_key)
		.. "     " .. hud_text("hud_hint_zoom", keybind_label("kb_zoom_in"), keybind_label("kb_zoom_out"))
		.. "     " .. hud_text("hud_hint_floor", keybind_label("kb_fullmap_floor_up"), keybind_label("kb_fullmap_floor_down"))
		.. "     " .. hud_text("hud_hint_view", keybind_label("kb_toggle_strikemap"))

	self:_queue_text(hints, sw - FM_MARGIN - 380, bary - 15, 760, 14, 11, dim_rgb, 180 * am, tlayer)
end

return StrikemapElement
