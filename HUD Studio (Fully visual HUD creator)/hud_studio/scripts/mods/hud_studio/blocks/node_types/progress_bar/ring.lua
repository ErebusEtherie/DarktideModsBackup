---@class mod : DL_Mod
local mod = get_mod("hud_studio")

local DrawCalls = mod:core(mod.hud_studio_draw_calls, "hud/editor/elements/draw_calls")
local math_rad = math.rad
local math_cos = math.cos
local math_sin = math.sin
local tonumber = tonumber

local TRACK_MATERIAL = "content/ui/materials/hud/crosshairs/charge_up"
local MASK_MATERIAL = "content/ui/materials/hud/crosshairs/charge_up_mask"

local RIGHT_ART = { track_u = { 0, 1 }, track_flip = false, mask_u = { 0, 1 }, mask_flip = true }
local LEFT_ART = { track_u = { 1, 0 }, track_flip = false, mask_u = { 1, 0 }, mask_flip = false }

local function orientation(art, rotation, reversed)
	return {
		art = art,
		rotation = rotation,
		swap_axes = rotation ~= 0,
		reversed = reversed,
	}
end

local ORIENTATIONS = {
	ring_right = orientation(RIGHT_ART, 0, false),
	ring_left = orientation(LEFT_ART, 0, false),
	ring_top = orientation(RIGHT_ART, 90, true),
	ring_bottom = orientation(RIGHT_ART, -90, false),
	ring_right_reversed = orientation(RIGHT_ART, 0, true),
	ring_left_reversed = orientation(LEFT_ART, 0, true),
	ring_top_reversed = orientation(RIGHT_ART, 90, false),
	ring_bottom_reversed = orientation(RIGHT_ART, -90, true),
}

---@enum ProgressBarRingShapeOrientation
local orientations = {
	"ring_left",
	"ring_top",
	"ring_left_reversed",
	"ring_top_reversed",
	"ring_right",
	"ring_bottom",
	"ring_right_reversed",
	"ring_bottom_reversed",
}

---@class ProgressBarRingShape : ProgressBarShape
local Ring = {
	material = TRACK_MATERIAL, 
	orientations = orientations,
}

local FRAME = {
	d = nil,
	center_x = 0,
	center_y = 0,
	local_w = 0,
	local_h = 0,
	reversed = false,
	rotation = 0,
	cos_a = 1,
	sin_a = 0,
}

local PIECE_UVS = { { 0, 0 }, { 1, 1 } }

local function draw_piece(material, near, far, u, flip, color, z)
	if far <= near then
		return
	end
	local frame = FRAME
	local top, bottom
	if frame.reversed then
		top, bottom = near, far
	else
		top, bottom = frame.local_h - far, frame.local_h - near
	end

	local v_top = top / frame.local_h
	local v_bottom = bottom / frame.local_h
	if flip then
		v_top, v_bottom = 1 - v_top, 1 - v_bottom
	end
	PIECE_UVS[1][1], PIECE_UVS[1][2] = u[1], v_top
	PIECE_UVS[2][1], PIECE_UVS[2][2] = u[2], v_bottom

	local height = bottom - top
	local offset_y = top + height * 0.5 - frame.local_h * 0.5
	local turned_x = offset_y * frame.sin_a
	local turned_y = offset_y * frame.cos_a
	frame.d:texture(
		material,
		frame.center_x + turned_x - frame.local_w * 0.5,
		frame.center_y + turned_y - height * 0.5,
		z,
		frame.local_w,
		height,
		color,
		PIECE_UVS,
		frame.rotation
	)
end

---@param ctx ProgressBarDrawCtx
function Ring.draw(ctx)
	local fill_color, track_color = ctx.fill_color, ctx.bg_color
	local segment_colors = ctx.segment_colors
	local draw_fill = segment_colors ~= nil or fill_color[1] > 0
	local draw_track = track_color[1] > 0
	local ghost = ctx.ghost_fraction
	if ghost and ghost <= ctx.fraction then
		ghost = nil
	end
	if not draw_fill and not draw_track and not ghost then
		return
	end

	local o = ORIENTATIONS[ctx.orientation] or ORIENTATIONS[Ring.orientations[1]]
	local w, h = ctx.w, ctx.h
	local frame = FRAME
	frame.d = DrawCalls.bind(ctx.ui_renderer)
	frame.center_x, frame.center_y = ctx.x + w * 0.5, ctx.y + h * 0.5
	frame.local_w = o.swap_axes and h or w
	frame.local_h = o.swap_axes and w or h
	frame.reversed = o.reversed
	frame.rotation = o.rotation + (tonumber(ctx.rotation) or 0)
	local radians = math_rad(frame.rotation)
	frame.cos_a, frame.sin_a = math_cos(radians), math_sin(radians)

	local segments = ctx.segments
	local gap = segments > 1 and ctx.segment_gap * ctx.scale or 0
	local cell = (frame.local_h - gap * (segments - 1)) / segments
	if cell < 0 then
		cell = 0
	end

	for i = 0, segments - 1 do
		local near = i * (cell + gap)
		if draw_track then
			draw_piece(TRACK_MATERIAL, near, near + cell, o.art.track_u, o.art.track_flip, track_color, ctx.z)
		end
		local lit = ctx.fraction * segments - i
		if draw_fill and lit > 0 then
			local fill_far = near + cell * ((lit < 1) and lit or 1)
			local cell_color = segment_colors and segment_colors[i + 1] or fill_color
			draw_piece(MASK_MATERIAL, near, fill_far, o.art.mask_u, o.art.mask_flip, cell_color, ctx.z + 1)
		end

		if ghost then
			local ghost_lit = ghost * segments - i
			if ghost_lit > 0 then
				local lit_clamped = (lit < 0) and 0 or ((lit < 1) and lit or 1)
				local ghost_far = near + cell * ((ghost_lit < 1) and ghost_lit or 1)
				local ghost_near = near + cell * lit_clamped
				draw_piece(MASK_MATERIAL, ghost_near, ghost_far, o.art.mask_u, o.art.mask_flip, ctx.ghost_color, ctx.z + 1)
			end
		end
	end
end

mod.hud_studio_progress_bar_ring = Ring
return Ring
