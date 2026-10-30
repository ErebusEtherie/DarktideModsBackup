-- Engine text primitives with caller-owned buffers and fitting policies.
-- The engine adapter is supplied by the owning mod; loading needs no game.
local Text = {}
local NON_BREAKING_SPACE = string.char(194, 160)

function Text.unbroken(value)
	return (string.gsub(value, " ", NON_BREAKING_SPACE))
end

function Text.measure(engine, renderer, value, style, measurement_size, single_line)
	-- The engine uses the measurement box as its wrap box. Each caller owns
	-- the reusable buffer and its height; measuring never changes the style.
	measurement_size[1] = 1000000
	return engine.text_width(renderer, single_line and Text.unbroken(value) or value,
		style, measurement_size, true)
end

function Text.crop(engine, renderer, value, style, width, measurement_size, single_line, max_attempts)
	local crop_width = width
	local cropped = engine.crop_text_width(renderer, value, style, crop_width)
	local attempts = 0
	-- The native crop helper can under-measure its ellipsis. The caller chooses
	-- whether to remeasure and how many corrective crops to allow.
	while attempts < (max_attempts or 0) and crop_width > 1 do
		local measured = Text.measure(engine, renderer, cropped, style, measurement_size, single_line)
		if measured <= width then break end
		crop_width = math.max(1, crop_width - math.max(1, math.ceil(measured - width)) - 1)
		cropped = engine.crop_text_width(renderer, value, style, crop_width)
		attempts = attempts + 1
	end
	return cropped
end

function Text.fit(engine, renderer, value, style, max_width, options, measurement_size, defaults)
	if type(value) ~= "string" or value == "" then return "" end
	if not renderer or type(style) ~= "table" or type(max_width) ~= "number" or not engine then
		return value
	end
	options = options or {}
	local single_line = options.single_line
	local safe_width = math.max(1, max_width - (options.safety_margin or defaults.safety_margin))
	measurement_size[2] = style.size and style.size[2] or defaults.default_height
	local width = Text.measure(engine, renderer, value, style, measurement_size, single_line)
	while options.auto_fit and width > safe_width and style.font_size > defaults.min_font_size do
		style.font_size = style.font_size - 1
		width = Text.measure(engine, renderer, value, style, measurement_size, single_line)
	end
	if not options.truncate or width <= safe_width then return value end
	return Text.crop(engine, renderer, value, style, safe_width,
		measurement_size, single_line, defaults.crop_attempts)
end

return Text
