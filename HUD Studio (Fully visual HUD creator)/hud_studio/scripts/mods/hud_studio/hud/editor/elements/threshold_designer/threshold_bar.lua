
local mod = get_mod("hud_studio")

if mod.hud_studio_threshold_bar_component then
	return mod.hud_studio_threshold_bar_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Thresholds = mod:core(mod.hud_studio_thresholds, "blocks/thresholds")
local Format = mod:core(mod.hud_studio_editor_format, "hud/editor/format")

local COLOR = {
	LABEL = C.COLOR.TITLE_TEXT,
}

local LABEL_SIZE = 13

local GRADIENT_SLICES = 32

local SMOOTH_REACH = 0.12
local SMOOTH_SLICES = 128

local MATERIAL = "content/ui/materials/frames/achievements/tab_frame_horizontal"

local NUMBER_PAYLOAD = Thresholds.PAYLOADS.number

local slice_color = {}
local material_color = { 255, 255, 255, 255 }
local material_uv = { { 0, 0 }, { 1, 1 } }

---@class ThresholdBarOpts
---@field labels boolean?    print each band's number (its state, on the boolean scale) in its segment
---@field percent boolean?   the labels carry a "%"
---@field gradient boolean?  blend centre to centre instead of flat segments (colour only)
---@field smooth boolean?    flat segments with a short blend across each edge (colour only)
---@field material boolean?  the numeric payload: one material, each band's number as its opacity

local ThresholdBar = {}

local function edge(box, i, count)
	return math.floor(box.x + box.w * i / count + 0.5)
end

function ThresholdBar.segment(box, index, count)
	local x0 = edge(box, index - 1, count)
	return x0, edge(box, index, count) - x0
end

function ThresholdBar.draw_material(d, x, y, z, w, h, opacity, u0, u1)
	if opacity < 0 then
		opacity = 0
	elseif opacity > 1 then
		opacity = 1
	end
	material_color[1] = 255 * opacity
	material_uv[1][1], material_uv[2][1] = u0, u1
	d:texture(MATERIAL, x, y, z + 1, w, h, material_color, material_uv, nil, true)
end

function ThresholdBar.draw(d, list, box, z, scale, opts)
	local bands = Thresholds.bands(list, nil, scale)
	local count = #bands
	local material = opts and opts.material

	local reach = nil
	if opts and count > 1 and not material then
		if opts.gradient then
			reach = 0.5
		elseif opts.smooth then
			reach = SMOOTH_REACH
		end
	end
	local slices = (reach == nil and count) or (reach < 0.5 and SMOOTH_SLICES) or GRADIENT_SLICES
	if reach then

		slices = math.max(count, math.min(slices, math.floor(box.w * 0.5)))
	end

	for slice = 1, slices do
		local x0, x1 = edge(box, slice - 1, slices), edge(box, slice, slices)
		local from, to, k = bands[slice], nil, 0
		if reach then
			local index
			index, k = Thresholds.bar_pair(count, (slice - 0.5) / slices, reach)
			from, to = bands[index], bands[index + 1]
		end
		if material then
			local opacity = Thresholds.held(from.entry, NUMBER_PAYLOAD)
			ThresholdBar.draw_material(d, x0, box.y, z, x1 - x0, box.h, opacity, (slice - 1) / slices, slice / slices)
		else
			local color = from.color
			if to then
				color = Thresholds.blend(color, to.color, k, slice_color)
			end
			d:rect(x0, box.y, z, x1 - x0, box.h, color)
		end
	end

	if opts and opts.labels then
		for i = 1, count do
			local x, w = ThresholdBar.segment(box, i, count)
			local text
			if scale == "boolean" then
				text = Thresholds.BOOL_ROWS[bands[i].index].text
			else
				local entry = bands[i].entry
				text = Format.value(entry and entry.pct or 0) .. (opts.percent and "%" or "")
			end
			d:text_center(text, LABEL_SIZE, x, box.y, z + 2, w, box.h, COLOR.LABEL, nil, true)
		end
	end

	return bands
end

mod.hud_studio_threshold_bar_component = ThresholdBar

return ThresholdBar
