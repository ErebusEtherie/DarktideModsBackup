---@class mod : DL_Mod
local mod = get_mod("hud_studio")

local DrawCalls = mod:core(mod.hud_studio_draw_calls, "hud/editor/elements/draw_calls")
local CompositeMaterial = mod:core(mod.hud_studio_composite_material, "blocks/composite_material")
local MaterialDeps = mod:core(mod.hud_studio_material_deps, "document/material_deps")
local Pixel = mod.dl.pixel
local math_floor = math.floor
local math_ceil = math.ceil
local math_abs = math.abs
local math_rad = math.rad
local math_cos = math.cos
local math_sin = math.sin
local tonumber = tonumber

local FILL_MATERIALS = {
	"content/ui/materials/bars/heavy/fill_electric",

	"content/ui/materials/frames/talents/stimm_path_filled",
	"content/ui/materials/backgrounds/scanner/scanner_noise",
	"content/ui/materials/bars/exp_fill",
	"content/ui/materials/icons/appearances/background_selected",
	"content/ui/materials/hud/backgrounds/player_health_fill",
	"content/ui/materials/hud/backgrounds/boss_toughness_fill",
	"content/ui/materials/hud/backgrounds/player_toughness_fill",
	"content/ui/materials/hud/backgrounds/player_corruption_fill",
	"content/ui/materials/backgrounds/continue",
	"content/ui/materials/backgrounds/continue_top",
	"content/ui/materials/effects/forward_arrows",
	"content/ui/textures/patterns/diagonal_lines_pattern",

	"content/ui/materials/effects/wide_upward_glow",
	"content/ui/materials/hud/backgrounds/objective_update",
	"content/ui/materials/hud/backgrounds/interaction_background",
	"content/ui/materials/hud/backgrounds/objective_update_background",
	"content/ui/materials/effects/button_attention",
	"content/ui/materials/buttons/background_selected_edge",
	"content/ui/materials/backgrounds/scanner/scanner_lines",
	"content/ui/materials/mission_board/mission_line",
	"content/ui/materials/hud/backgrounds/location_update",

	"content/ui/materials/frames/talents/talents_bg",
	"content/ui/materials/backgrounds/mastery_tree/bg",
	"content/ui/materials/buttons/list_big_hover_02",

	"content/ui/materials/bars/simple/fill",
	"content/ui/materials/bars/contracts_progress_overall_fill",

	"content/ui/materials/gradients/gradient_vertical",
	"content/ui/materials/frames/dropshadow_heavy",
	"content/ui/materials/frames/inner_shadow_medium",
}

local DEFAULT_FILL_FIT = "reveal"

local FILL_SHADOW_MATERIAL = "content/ui/materials/frames/frame_glow_01"

local FILL_SHADOW_PAD = 8
local FILL_SHADOW_Z_OFFSET = 0.5

local FADED_SHADOW_COLOR = { 0, 0, 0, 0 }

---@enum ProgressBarStraightOrientation
local orientations = {
	"left_right",
	"right_left",
	"top_bottom",
	"bottom_top",
	"center",
	"center_vertical",
}

---@class ProgressBarStraightShape : ProgressBarShape
local Straight = {
	fill_materials = FILL_MATERIALS,
	orientations = orientations,
}

---@class BandFrame
---@field d Draw
---@field x number
---@field y number
---@field w number
---@field h number
---@field z number
---@field vertical boolean
---@field u0 number
---@field u1 number
---@field rotate boolean
---@field rotation number?
---@field pivot_x number
---@field pivot_y number
---@field cos_a number
---@field sin_a number
---@field fill_material string|userdata|nil
---@field fill_flip_x boolean
---@field fill_flip_y boolean
---@field uv_start number  px where u = 0 along the fill axis
---@field uv_length number  px from u = 0 to u = 1
---@field track_uv_start number  likewise for the track's material, which always spans the whole bar
---@field track_uv_length number
---@field track_flip_x boolean
---@field track_flip_y boolean

---@type BandFrame
local BAND = {
	x = 0,
	y = 0,
	w = 0,
	h = 0,
	z = 0,
	vertical = false,
	u0 = 0,
	u1 = 0,
	rotate = false,
	rotation = nil,
	pivot_x = 0,
	pivot_y = 0,
	cos_a = 1,
	sin_a = 0,
	fill_material = nil,
	fill_flip_x = false,
	fill_flip_y = false,
	uv_start = 0,
	uv_length = 1,
	track_uv_start = 0,
	track_uv_length = 1,
	track_flip_x = false,
	track_flip_y = false,
}

local FILL_UVS = { { 0, 0 }, { 1, 1 } }

local FILL_FLIPS = {
	flip_x = { true, false },
	flip_y = { false, true },
	flip_xy = { true, true },
}
local NO_FLIP = { false, false }

---@param values table
---@param style table?
---@return string?
function Straight.implicit_material(values, style)
	return CompositeMaterial.base(values.fill_material or (style and style.fill_material))
end

---@param a number
---@param b number
---@param color number[]
---@param z_offset number
---@param material string|userdata|nil  textures the band, uvs from BAND.uv_start / uv_length
---@param pad number?  px the band grows by on every side; its material then draws whole (no uvs)
---@param track boolean?  uvs and flips from BAND.track_*
local function draw_band(a, b, color, z_offset, material, pad, track)
	if b <= a then
		return
	end
	local band = BAND
	local u0, u1 = band.u0, band.u1
	local pa = u0 + (u1 - u0) * a
	local pb = u0 + (u1 - u0) * b
	local lo = (pa < pb) and pa or pb
	local hi = (pa < pb) and pb or pa

	local band_x, band_y, band_w, band_h
	if band.vertical then
		band_x, band_y, band_w, band_h = band.x, lo, band.w, hi - lo
	else
		band_x, band_y, band_w, band_h = lo, band.y, hi - lo, band.h
	end

	local uvs
	if pad then
		band_x, band_y, band_w, band_h = band_x - pad, band_y - pad, band_w + pad * 2, band_h + pad * 2
	elseif material then
		local uv_start = track and band.track_uv_start or band.uv_start
		local uv_length = track and band.track_uv_length or band.uv_length
		local u_lo = (lo - uv_start) / uv_length
		local u_hi = (hi - uv_start) / uv_length
		local u_top, v_top, u_bottom, v_bottom
		if band.vertical then
			u_top, v_top, u_bottom, v_bottom = 0, u_lo, 1, u_hi
		else
			u_top, v_top, u_bottom, v_bottom = u_lo, 0, u_hi, 1
		end
		local flip_x, flip_y = band.fill_flip_x, band.fill_flip_y
		if track then
			flip_x, flip_y = band.track_flip_x, band.track_flip_y
		end
		if flip_x then
			u_top, u_bottom = 1 - u_top, 1 - u_bottom
		end
		if flip_y then
			v_top, v_bottom = 1 - v_top, 1 - v_bottom
		end
		uvs = FILL_UVS
		uvs[1][1], uvs[1][2], uvs[2][1], uvs[2][2] = u_top, v_top, u_bottom, v_bottom
	end

	if not band.rotate then
		if material then
			band.d:texture(material, band_x, band_y, band.z + z_offset, band_w, band_h, color, uvs)
		else
			band.d:rect(band_x, band_y, band.z + z_offset, band_w, band_h, color)
		end

		return
	end

	local cos_a, sin_a = band.cos_a, band.sin_a
	local offset_x = band_x + band_w * 0.5 - band.pivot_x
	local offset_y = band_y + band_h * 0.5 - band.pivot_y
	local turned_x = offset_x * cos_a + offset_y * sin_a
	local turned_y = offset_y * cos_a - offset_x * sin_a
	local turned_band_x = band.pivot_x + turned_x - band_w * 0.5
	local turned_band_y = band.pivot_y + turned_y - band_h * 0.5
	if material then
		band.d:texture(
			material,
			turned_band_x,
			turned_band_y,
			band.z + z_offset,
			band_w,
			band_h,
			color,
			uvs,
			band.rotation
		)
	else
		band.d:rect(turned_band_x, turned_band_y, band.z + z_offset, band_w, band_h, color, band.rotation)
	end
end

---@param content number
---@param cell_content number
---@param cell_fraction number
---@param gap_fraction number
---@return number
local function content_to_axis(content, cell_content, cell_fraction, gap_fraction)
	local cell = math_floor(content / cell_content)
	local last_cell = math_floor(1 / cell_content + 0.5) - 1
	if cell > last_cell then
		cell = last_cell
	end
	local within = (content - cell * cell_content) / cell_content
	return cell * (cell_fraction + gap_fraction) + within * cell_fraction
end

---@param lo number
---@param hi number
---@param content_lo number
---@param cell_start number
---@param cell_end number
---@param cell_content number
---@param cell_fraction number
---@param color number[]
local function draw_ghost_slice(lo, hi, content_lo, cell_start, cell_end, cell_content, cell_fraction, color)
	local content_hi = content_lo + cell_content
	if lo < content_lo then
		lo = content_lo
	end
	if hi > content_hi then
		hi = content_hi
	end
	if hi <= lo then
		return
	end

	local band_lo = (lo <= content_lo) and cell_start or cell_start + ((lo - content_lo) / cell_content) * cell_fraction
	local band_hi = (hi >= content_hi) and cell_end or cell_start + ((hi - content_lo) / cell_content) * cell_fraction
	draw_band(band_lo, band_hi, color, 1, nil)
end

---@return number|nil band_lo, number|nil band_hi
local function cell_band(lo, hi, content_lo, cell_start, cell_end, cell_content, cell_fraction)
	local content_hi = content_lo + cell_content
	if lo < content_lo then
		lo = content_lo
	end
	if hi > content_hi then
		hi = content_hi
	end
	if hi <= lo then
		return nil
	end
	local band_lo = (lo <= content_lo) and cell_start or cell_start + ((lo - content_lo) / cell_content) * cell_fraction
	local band_hi = (hi >= content_hi) and cell_end or cell_start + ((hi - content_lo) / cell_content) * cell_fraction
	return band_lo, band_hi
end

---@param a number[]
---@param b number[]
---@return boolean
local function same_color(a, b)
	return a == b or (a[1] == b[1] and a[2] == b[2] and a[3] == b[3] and a[4] == b[4])
end

---@param ctx ProgressBarDrawCtx
function Straight.draw(ctx)
	local fill_color, bg_color = ctx.fill_color, ctx.bg_color
	local segment_colors = ctx.segment_colors
	local draw_fill = segment_colors ~= nil or fill_color[1] > 0
	local draw_bg = bg_color[1] > 0
	local ghost = ctx.ghost_fraction
	if ghost and ghost <= ctx.fraction then
		ghost = nil
	end
	if not draw_fill and not draw_bg and not ghost then
		return
	end

	local x, y, w, h = ctx.x, ctx.y, ctx.w, ctx.h
	local p = ctx.fraction
	local rotation = ctx.rotation
	local segments = ctx.segments
	local orientation = ctx.orientation or Straight.orientations[1]
	local is_center = orientation == "center" or orientation == "center_vertical"

	local segments_per_side = segments
	if is_center then
		segments = segments * 2
	end

	local vertical, u0, u1
	if orientation == "top_bottom" or orientation == "center_vertical" then
		vertical, u0, u1 = true, y, y + h
	elseif orientation == "bottom_top" then
		vertical, u0, u1 = true, y + h, y
	elseif orientation == "right_left" then
		vertical, u0, u1 = false, x + w, x
	else
		vertical, u0, u1 = false, x, x + w
	end

	local fill_lo, fill_hi
	if is_center then
		fill_lo, fill_hi = 0.5 - p * 0.5, 0.5 + p * 0.5
	else
		fill_lo, fill_hi = 0, p
	end

	local ghost_lo, ghost_hi = fill_lo, fill_hi
	if ghost then
		if is_center then
			ghost_lo, ghost_hi = 0.5 - ghost * 0.5, 0.5 + ghost * 0.5
		else
			ghost_hi = ghost
		end
	end

	local rotate_bands = (tonumber(rotation) or 0) ~= 0
	local cos_a, sin_a = 1, 0
	if rotate_bands then
		local radians = math_rad(rotation)
		cos_a, sin_a = math_cos(radians), math_sin(radians)
	end

	local band = BAND
	band.d = DrawCalls.bind(ctx.ui_renderer)
	band.x, band.y, band.w, band.h, band.z = x, y, w, h, ctx.z
	band.vertical, band.u0, band.u1 = vertical, u0, u1
	band.rotate, band.rotation = rotate_bands, rotation
	band.pivot_x, band.pivot_y, band.cos_a, band.sin_a = x + w * 0.5, y + h * 0.5, cos_a, sin_a

	local style = ctx.style
	local fill_material =
		CompositeMaterial.drawable(ctx.values.fill_material or (style and style.fill_material), ctx.ui_renderer)
	local fill_flip = fill_material and style and FILL_FLIPS[style.fill_flip] or NO_FLIP
	band.fill_material = fill_material
	band.fill_flip_x, band.fill_flip_y = fill_flip[1], fill_flip[2]

	local bg_value = ctx.values.bg_material or (style and style.bg_material)
	local bg_base = CompositeMaterial.base(bg_value)
	local bg_material = nil
	if bg_value and (not bg_base or MaterialDeps.ready_to_draw(bg_base)) then
		bg_material = CompositeMaterial.drawable(bg_value, ctx.ui_renderer)
	end
	local bg_flip = bg_material and style and FILL_FLIPS[style.bg_flip] or NO_FLIP
	band.track_flip_x, band.track_flip_y = bg_flip[1], bg_flip[2]

	local shadow_color = ctx.fill_shadow_color
	if shadow_color and (shadow_color[1] <= 0 or not MaterialDeps.ready_to_draw(FILL_SHADOW_MATERIAL)) then
		shadow_color = nil
	end

	local shadow_pad = FILL_SHADOW_PAD

	local rs = ctx.ui_renderer.render_settings
	local fill_can_hide_bg = draw_fill
		and not fill_material
		and not rotate_bands
		and ((rs and rs.alpha_multiplier) or 1) >= 1

	local axis_length = vertical and h or w
	local gap_fraction = 0
	if segments > 1 and axis_length > 0 then
		gap_fraction = (ctx.segment_gap * ctx.scale) / axis_length
	end
	local cell_fraction = (1 - gap_fraction * (segments - 1)) / segments
	if cell_fraction < 0 then
		cell_fraction = 0
	end

	local cell_content = 1 / segments

	band.track_uv_start = vertical and y or x
	band.track_uv_length = (axis_length > 0) and axis_length or 1

	if fill_material then

		local axis_start = vertical and y or x
		local uv_start, uv_length = axis_start, axis_length
		if ((style and style.fill_fit) or DEFAULT_FILL_FIT) == "stretch" then
			local span_a = content_to_axis(fill_lo, cell_content, cell_fraction, gap_fraction)
			local span_b = content_to_axis(fill_hi, cell_content, cell_fraction, gap_fraction)
			local pixel_a = u0 + (u1 - u0) * span_a
			local pixel_b = u0 + (u1 - u0) * span_b
			uv_start = (pixel_a < pixel_b) and pixel_a or pixel_b
			uv_length = math_abs(pixel_b - pixel_a)
		end
		band.uv_start = uv_start
		band.uv_length = (uv_length > 0) and uv_length or 1
	end
	for i = 0, segments - 1 do
		local cell_start = i * (cell_fraction + gap_fraction)
		local cell_end = cell_start + cell_fraction
		local content_lo = i * cell_content
		local content_hi = content_lo + cell_content
		local slice_lo = (content_lo > fill_lo) and content_lo or fill_lo
		local slice_hi = (content_hi < fill_hi) and content_hi or fill_hi
		local cell_color = fill_color
		if segment_colors then

			local segment_index = i + 1
			if is_center then
				segment_index = (i < segments_per_side) and (segments_per_side - i) or (i - segments_per_side + 1)
			end
			cell_color = segment_colors[segment_index]
		end
		local has_fill = draw_fill and slice_hi > slice_lo and cell_color[1] > 0
		local band_lo, band_hi
		if has_fill then
			band_lo, band_hi =
				cell_band(fill_lo, fill_hi, content_lo, cell_start, cell_end, cell_content, cell_fraction)
		end
		if draw_bg then
			if has_fill and fill_can_hide_bg and cell_color[1] >= 255 then
				draw_band(cell_start, band_lo, bg_color, 0, bg_material, nil, true)
				draw_band(band_hi, cell_end, bg_color, 0, bg_material, nil, true)
			else
				draw_band(cell_start, cell_end, bg_color, 0, bg_material, nil, true)
			end
		end
		if shadow_color then

			local glow_lo, glow_hi = band_lo, band_hi
			if ghost and same_color(ctx.ghost_color, cell_color) then
				glow_lo, glow_hi =
					cell_band(ghost_lo, ghost_hi, content_lo, cell_start, cell_end, cell_content, cell_fraction)
			elseif not has_fill then
				glow_lo = nil
			end
			if glow_lo then

				local glow_px = math_abs(Pixel.snap(u0 + (u1 - u0) * glow_hi) - Pixel.snap(u0 + (u1 - u0) * glow_lo))
				if glow_px > 0 then
					local glow_color = shadow_color
					local fade_in = glow_px / (shadow_pad * 2)
					if fade_in < 1 then
						glow_color = FADED_SHADOW_COLOR
						glow_color[1] = shadow_color[1] * fade_in
						glow_color[2], glow_color[3], glow_color[4] = shadow_color[2], shadow_color[3], shadow_color[4]
					end
					draw_band(glow_lo, glow_hi, glow_color, FILL_SHADOW_Z_OFFSET, FILL_SHADOW_MATERIAL, shadow_pad)
				end
			end
		end
		if has_fill then
			draw_band(band_lo, band_hi, cell_color, 1, fill_material)
		end

		if ghost and content_hi > ghost_lo and content_lo < ghost_hi then
			local ghost_color = ctx.ghost_color
			draw_ghost_slice(
				fill_hi,
				ghost_hi,
				content_lo,
				cell_start,
				cell_end,
				cell_content,
				cell_fraction,
				ghost_color
			)
			draw_ghost_slice(
				ghost_lo,
				fill_lo,
				content_lo,
				cell_start,
				cell_end,
				cell_content,
				cell_fraction,
				ghost_color
			)
		end
	end
end

---@param fraction number  0..1
---@param w number
---@param h number
---@param orientation string?
---@param segments number  >= 1
---@param segment_gap number  design px
---@param rotation number?  degrees
---@return number x, number y
function Straight.fill_edge(fraction, w, h, orientation, segments, segment_gap, rotation)
	orientation = orientation or orientations[1]
	if orientation == "center" or orientation == "center_vertical" then
		segments = segments * 2
		fraction = 0.5 + fraction * 0.5
	end
	local vertical = orientation == "top_bottom" or orientation == "bottom_top" or orientation == "center_vertical"
	local axis_length = vertical and h or w
	local gap_fraction = 0
	if segments > 1 and axis_length > 0 then
		gap_fraction = segment_gap / axis_length
	end
	local cell_fraction = (1 - gap_fraction * (segments - 1)) / segments
	if cell_fraction < 0 then
		cell_fraction = 0
	end

	local filled_cells = fraction * segments
	local cell = math_ceil(filled_cells - 1e-9) - 1
	if cell < 0 then
		cell = 0
	elseif cell > segments - 1 then
		cell = segments - 1
	end
	local axis = cell * (cell_fraction + gap_fraction) + (filled_cells - cell) * cell_fraction

	local x, y
	if orientation == "right_left" then
		x, y = w - axis * w, h * 0.5
	elseif orientation == "bottom_top" then
		x, y = w * 0.5, h - axis * h
	elseif vertical then
		x, y = w * 0.5, axis * h
	else
		x, y = axis * w, h * 0.5
	end

	if (tonumber(rotation) or 0) ~= 0 then

		local radians = math_rad(rotation)
		local cos_a, sin_a = math_cos(radians), math_sin(radians)
		local offset_x, offset_y = x - w * 0.5, y - h * 0.5
		x = w * 0.5 + offset_x * cos_a + offset_y * sin_a
		y = h * 0.5 + offset_y * cos_a - offset_x * sin_a
	end
	return x, y
end

mod.hud_studio_progress_bar_straight = Straight
return Straight
