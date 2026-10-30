---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_threshold_preview then
	return mod.hud_studio_threshold_preview
end

local Thresholds = mod:core(mod.hud_studio_thresholds, "blocks/thresholds")

---@class ThresholdPreview
local ThresholdPreview = {}

ThresholdPreview.SECONDS_PER_BAND = 1

---@param spec table
---@param t number      seconds since the preview started
---@param state table   the preview's own scratch (a fade in flight, the blend's table)
---@return number position  0..1 across the bar
---@return any held  the colour or number the spec shows there; may be a table `state` owns
function ThresholdPreview.sample(spec, t, state)
	local payload = Thresholds.payload(spec)
	local bands = Thresholds.bands(spec.list, nil, spec.scale)
	local count = #bands

	local period = count * ThresholdPreview.SECONDS_PER_BAND
	local phase = t % (period * 2)
	local position = (phase <= period) and phase / period or (period * 2 - phase) / period

	local behaviour = Thresholds.behaviour(spec)
	if behaviour == "gradient" then

		local from_index, k = Thresholds.bar_pair(count, position)
		local held = Thresholds.held(bands[from_index].entry, payload)
		local to = bands[from_index + 1]
		if to then
			state.out = state.out or {}
			held = Thresholds.blend(held, Thresholds.held(to.entry, payload), k, state.out)
		end
		return position, held
	end

	local index = math.min(math.floor(position * count) + 1, count)
	local band = bands[index]
	local held = Thresholds.held(band.entry, payload)
	if behaviour == "smooth" then
		state.smooth = state.smooth or {}

		held = Thresholds.smooth(state.smooth, band.entry or index, held, t)
	end
	return position, held
end

mod.hud_studio_threshold_preview = ThresholdPreview

return ThresholdPreview
