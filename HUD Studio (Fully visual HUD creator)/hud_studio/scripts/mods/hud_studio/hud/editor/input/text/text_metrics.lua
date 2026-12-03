---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_text_metrics then
	return mod.hud_studio_text_metrics
end

local UIRenderer = require("scripts/managers/ui/ui_renderer")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local SimpleAssets = mod:core(mod.hud_studio_simple_assets, "blocks/simple_assets")

local RESOLUTION_LOOKUP = rawget(_G, "RESOLUTION_LOOKUP")
local Utf8 = mod.dl.utf8

local FONT = mod.dl.fonts.validated("proxima_nova_medium")

local FONT_BOLD = mod.dl.fonts.validated("proxima_nova_bold")
local CONTROL_FONT_SIZE = 14

local CODE_FONT_REF = "sa:ide/FiraCode-Retina.slug"

local CODE_FONT_SIZE = CONTROL_FONT_SIZE - 3

local function ui_scale(ui_renderer)
	return (ui_renderer and ui_renderer.scale) or (RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.scale) or 1
end

local function inverse_scale(ui_renderer, scale)
	return (ui_renderer and ui_renderer.inverse_scale)
		or (RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.inverse_scale)
		or (scale ~= 0 and 1 / scale)
		or 1
end

---@class TextMetrics
local TextMetrics = {}

local _advance_ui = nil
local _advance_scale = nil
local _advance_font_size = nil
local _advance_fn = nil

TextMetrics.FONT = FONT
TextMetrics.FONT_BOLD = FONT_BOLD
TextMetrics.CONTROL_FONT_SIZE = CONTROL_FONT_SIZE

local MEASURE_SENTINEL = "|"

local MEASURE_CACHE_MAX = 4096
local _measure_cache = {}
local _measure_cache_count = 0
local _measure_cache_scale = nil

local _sentinel_pair_w = {}

local _height_cache = {}

local function reset_measure_cache(scale)
	_measure_cache = {}
	_measure_cache_count = 0
	_measure_cache_scale = scale
	_sentinel_pair_w = {}
	_height_cache = {}
end

local function size_cache_of(font_cache, font, font_size)
	local by_size = font_cache[font]
	if not by_size then
		by_size = {}
		font_cache[font] = by_size
	end
	local size_cache = by_size[font_size]
	if not size_cache then
		size_cache = {}
		by_size[font_size] = size_cache
	end
	return size_cache
end

local function measure_height(ui_renderer, text, scale, inv, font_size, font)
	local size_cache = size_cache_of(_height_cache, font, font_size)
	local cached = size_cache[text]
	if cached then
		return cached
	end
	local ok, h = pcall(UIRenderer.text_height, ui_renderer, text, font, font_size * scale)
	if not ok or type(h) ~= "number" then
		return font_size
	end
	h = h * inv
	size_cache[text] = h
	return h
end

---@param ui_renderer UIRenderer
---@param text string
---@param want_height boolean?
---@param font_size number?
---@param font string?  default FONT
---@return number width, number? height
function TextMetrics.measure(ui_renderer, text, want_height, font_size, font)
	text = tostring(text)
	if text == "" then
		if want_height then
			return 0, 0
		end
		return 0
	end
	local scale = ui_scale(ui_renderer)
	if scale ~= _measure_cache_scale then
		reset_measure_cache(scale)
	end
	local inv = inverse_scale(ui_renderer, scale)
	font_size = font_size or CONTROL_FONT_SIZE
	font = font or FONT
	local size_cache = size_cache_of(_measure_cache, font, font_size)
	local cached = size_cache[text]
	if cached then
		if want_height then
			return cached, measure_height(ui_renderer, text, scale, inv, font_size, font)
		end
		return cached
	end

	local size = font_size * scale

	local ok1, w_guarded =
		pcall(UIRenderer.text_size, ui_renderer, MEASURE_SENTINEL .. text .. MEASURE_SENTINEL, font, size)
	local ok2 = true
	local pairs_by_size = _sentinel_pair_w[font]
	if not pairs_by_size then
		pairs_by_size = {}
		_sentinel_pair_w[font] = pairs_by_size
	end
	local pair_w = pairs_by_size[font_size]
	if pair_w == nil then
		ok2, pair_w = pcall(UIRenderer.text_size, ui_renderer, MEASURE_SENTINEL .. MEASURE_SENTINEL, font, size)
		if ok2 and type(pair_w) == "number" then
			pairs_by_size[font_size] = pair_w
		end
	end

	local width
	if ok1 and ok2 and type(w_guarded) == "number" and type(pair_w) == "number" then
		local w = w_guarded - pair_w
		width = (w > 0 and w or 0) * inv
	else

		local guess = #text * font_size * 0.5
		if want_height then
			return guess, font_size
		end
		return guess
	end

	if _measure_cache_count >= MEASURE_CACHE_MAX then
		reset_measure_cache(scale)
		size_cache = size_cache_of(_measure_cache, font, font_size)
	end
	size_cache[text] = width
	_measure_cache_count = _measure_cache_count + 1
	if want_height then
		return width, measure_height(ui_renderer, text, scale, inv, font_size, font)
	end
	return width
end

---@param ui_renderer UIRenderer
---@param text string
---@param font_size number?
---@param font string?  default FONT
---@return number width
function TextMetrics.fit_width(ui_renderer, text, font_size, font)
	text = tostring(text)
	if text == "" then
		return 0
	end
	font_size = font_size or CONTROL_FONT_SIZE
	font = font or FONT
	local advance_w = math.ceil(TextMetrics.measure(ui_renderer, text, false, font_size, font))
	local scale = ui_scale(ui_renderer)
	local size = font_size * scale
	local ok, ink_w = pcall(UIRenderer.text_size, ui_renderer, text, font, size)
	if not ok or type(ink_w) ~= "number" then
		return advance_w
	end
	for w = math.ceil(ink_w * inverse_scale(ui_renderer, scale)), advance_w - 1 do
		local wrapped, rows = pcall(UIRenderer.word_wrap, ui_renderer, text, font, size, w)
		if not wrapped or type(rows) ~= "table" then
			return advance_w
		end
		if #rows <= 1 then
			return w
		end
	end
	return advance_w
end

---@param ui_renderer UIRenderer
---@param text string
---@param max_w number
---@return string[] lines
function TextMetrics.wrap_words(ui_renderer, text, max_w)
	local lines = {}
	local line = nil
	for word in tostring(text):gmatch("%S+") do
		local candidate = line and (line .. " " .. word) or word
		if line and TextMetrics.measure(ui_renderer, candidate) > max_w then
			lines[#lines + 1] = line
			line = word
		else
			line = candidate
		end
	end
	lines[#lines + 1] = line or ""
	return lines
end

---@param ui_renderer UIRenderer
---@param content_w number
---@param font_size number?
---@return number wrap_w
function TextMetrics.wrap_width(ui_renderer, content_w, font_size)
	local scale = ui_scale(ui_renderer)
	if ui_renderer ~= _advance_ui or scale ~= _advance_scale or font_size ~= _advance_font_size then
		_advance_ui = ui_renderer
		_advance_scale = scale
		_advance_font_size = font_size

		_advance_fn = function(ch, by_word)
			if by_word then
				return TextMetrics.measure(ui_renderer, ch, false, font_size)
			end
			local code_font, code_size = TextMetrics.code_face()
			return TextMetrics.measure(ui_renderer, ch, false, code_size, code_font)
		end
	end

	TextEdit.set_char_metrics(_advance_fn, scale .. TextMetrics.code_face())
	return content_w
end

---@param ui_renderer UIRenderer
---@param s string
---@param col integer
---@param font_size number?
---@param font string?
---@return number
function TextMetrics.row_col_x(ui_renderer, s, col, font_size, font)
	if col <= 0 then
		return 0
	end
	local prefix = Utf8.sub(s, 1, col)
	return TextMetrics.measure(ui_renderer, prefix, false, font_size, font)
end

local sub, len = Utf8.sub, Utf8.length

---@param ui_renderer UIRenderer
---@param text string
---@param width number
---@param font_size number?
---@param font string?  default FONT
---@return string
function TextMetrics.ellipsize(ui_renderer, text, width, font_size, font)
	local slice, _, _, clipped = TextMetrics.visible_window(ui_renderer, text, 0, width, font_size, font)
	if not clipped then
		return text
	end
	local ellipsis_w = TextMetrics.measure(ui_renderer, "...", false, font_size, font)
	return TextMetrics.visible_window(ui_renderer, slice, 0, width - ellipsis_w, font_size, font) .. "..."
end

---@param ui_renderer UIRenderer
---@param text string
---@param scroll_x number
---@param inner_w number
---@param font_size number?
---@param font string?  default FONT
---@return string sub, number dx, boolean clipped_left, boolean clipped_right
function TextMetrics.visible_window(ui_renderer, text, scroll_x, inner_w, font_size, font)
	text = tostring(text or "")
	local n = len(text)
	if n == 0 then
		return "", 0, false, false
	end

	if scroll_x <= 0 and TextMetrics.measure(ui_renderer, text, false, font_size, font) <= inner_w then
		return text, 0, false, false
	end
	local right = scroll_x + inner_w

	local start_i = 0
	for i = 0, n do
		if TextMetrics.measure(ui_renderer, sub(text, 1, i), false, font_size, font) >= scroll_x then
			start_i = i
			break
		end
		start_i = i
	end

	local end_i = n
	for i = start_i, n do
		if TextMetrics.measure(ui_renderer, sub(text, 1, i), false, font_size, font) > right then
			end_i = i - 1
			break
		end
		end_i = i
	end
	if end_i < start_i then
		end_i = start_i
	end
	local dx = TextMetrics.measure(ui_renderer, sub(text, 1, start_i), false, font_size, font)
	return sub(text, start_i + 1, end_i), dx, start_i > 0, end_i < n
end

---@param ui_renderer UIRenderer
---@param left_x number
---@param caret_index integer
---@param font_size number?
---@return number
function TextMetrics.caret_x(ui_renderer, left_x, caret_index, font_size)
	return left_x + TextMetrics.measure(ui_renderer, TextEdit.prefix(caret_index - 1), false, font_size)
end

---@param ui_renderer UIRenderer
---@param left_x number
---@param target_x number
---@param font_size number?
---@return integer
function TextMetrics.caret_index_at_x(ui_renderer, left_x, target_x, font_size)
	local n = TextEdit.length()
	local best_i, best_d = 0, math.huge
	for i = 0, n do
		local d = math.abs((left_x + TextMetrics.measure(ui_renderer, TextEdit.prefix(i), false, font_size)) - target_x)
		if d < best_d then
			best_d = d
			best_i = i
		end
	end
	return best_i + 1
end

---@param ui_renderer UIRenderer
---@param ctrl table
---@param content_w number
---@param font_size number?
---@return string[] rows, number wrap_w, integer[] line_rows  line_rows: see TextEdit.line_rows
function TextMetrics.multiline_rows(ui_renderer, ctrl, content_w, font_size)
	local wrap_w = TextMetrics.wrap_width(ui_renderer, content_w, font_size)
	local text = TextEdit.is_focused(ctrl.token) and TextEdit.text() or tostring(ctrl.get() or "")

	local rows = TextEdit.wrap_text(text, wrap_w, not ctrl.code)
	return rows, wrap_w, TextEdit.line_rows(text, wrap_w, not ctrl.code)
end

---@param ui_renderer UIRenderer
---@param s string
---@param left_x number
---@param cx number
---@param font_size number?
---@param font string?
---@return integer col
function TextMetrics.row_col_at_x(ui_renderer, s, left_x, cx, font_size, font)
	local n = Utf8.length(s)

	local lo, hi = 0, n
	while lo < hi do
		local mid = math.floor((lo + hi + 1) / 2)
		if left_x + TextMetrics.row_col_x(ui_renderer, s, mid, font_size, font) <= cx then
			lo = mid
		else
			hi = mid - 1
		end
	end
	if lo >= n then
		return n
	end
	local x_lo = left_x + TextMetrics.row_col_x(ui_renderer, s, lo, font_size, font)
	local x_hi = left_x + TextMetrics.row_col_x(ui_renderer, s, lo + 1, font_size, font)
	return (math.abs(cx - x_hi) < math.abs(cx - x_lo)) and (lo + 1) or lo
end

---@param ui_renderer UIRenderer
---@param left_x number
---@param top number
---@param line_h number
---@param cx number
---@param cy number
---@param font_size number?
---@param font string?
---@return integer row, integer col
function TextMetrics.multiline_rc_at(ui_renderer, left_x, top, line_h, cx, cy, font_size, font)
	local row = math.floor((cy - top) / line_h) + 1
	if row < 1 then
		row = 1
	end
	local rows = TextEdit.visual_rows()
	if #rows == 0 then
		return 1, 0
	end
	if row > #rows then
		row = #rows
	end
	return row, TextMetrics.row_col_at_x(ui_renderer, rows[row], left_x, cx, font_size, font)
end

---@param fallback_font string?
---@param fallback_size number?
---@return string font, number size
function TextMetrics.code_face(fallback_font, fallback_size)
	local font = SimpleAssets.font(CODE_FONT_REF)
	if font then
		return font, CODE_FONT_SIZE
	end
	return fallback_font or FONT, fallback_size or CONTROL_FONT_SIZE
end

mod.hud_studio_text_metrics = TextMetrics

return TextMetrics
