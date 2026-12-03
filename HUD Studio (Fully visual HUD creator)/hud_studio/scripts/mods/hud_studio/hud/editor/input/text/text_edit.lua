---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_text_edit then
	return mod.hud_studio_text_edit
end

local Keyboard = rawget(_G, "Keyboard")
local Clipboard = mod.dl.clipboard

local TAB_WIDTH = 4
local INDENT = string.rep(" ", TAB_WIDTH)

local Utf8 = mod.dl.utf8
local str_len, str_insert, str_sub, str_delete = Utf8.length, Utf8.insert, Utf8.sub, Utf8.remove

local DECODES_UTF8 = rawget(_G, "Utf8") ~= nil
local byte, byte_sub = string.byte, string.sub

local advance_of = nil
local advance_key = nil

---@param text string
---@param wrap_w number|nil
---@param by_word boolean|nil

---@return { start: integer, len: integer, hard: boolean, byte_start: integer, byte_len: integer }[]
local function build_rows_uncached(text, wrap_w, by_word)
	local rows = {}
	local byte_count = #text
	local row_start, row_byte = 1, 1
	local row_w = 0

	local last_space, last_space_byte = nil, nil
	local word_w = 0
	local i, at = 1, 1 
	local wrapping = wrap_w ~= nil and advance_of ~= nil
	while at <= byte_count do
		local lead = byte(text, at)
		if lead == 10 then 
			rows[#rows + 1] =
				{ start = row_start, len = i - row_start, hard = true, byte_start = row_byte, byte_len = at - row_byte }
			i, at = i + 1, at + 1
			row_start, row_byte = i, at
			row_w = 0
			last_space = nil
		else
			local size = 1
			if DECODES_UTF8 and lead >= 0xC0 then
				size = lead < 0xE0 and 2 or lead < 0xF0 and 3 or 4
			end

			local w = wrapping and advance_of(byte_sub(text, at, at + size - 1), by_word) or 0
			if wrapping and i > row_start and row_w + w > wrap_w then
				local next_start = last_space and last_space + 1 or i
				local next_byte = last_space and last_space_byte + 1 or at
				rows[#rows + 1] = {
					start = row_start,
					len = next_start - row_start,
					hard = false,
					byte_start = row_byte,
					byte_len = next_byte - row_byte,
				}
				row_start, row_byte = next_start, next_byte
				row_w = last_space and word_w or 0
				last_space = nil
			end
			row_w = row_w + w
			if by_word then
				if lead == 32 then 
					last_space, last_space_byte = i, at
					word_w = 0
				else
					word_w = word_w + w
				end
			end
			i, at = i + 1, at + size
		end
	end

	rows[#rows + 1] =
		{ start = row_start, len = i - row_start, hard = true, byte_start = row_byte, byte_len = byte_count - row_byte + 1 }
	return rows
end

local ROWS_CACHE_MAX = 16
local _rows_cache = {}
local _rows_cache_count = 0
local _wrapped_cache = {}
local _wrapped_cache_count = 0

local function wrap_key(wrap_w, by_word)
	local key = wrap_w or 0
	return by_word and -key or key
end

local function cache_get(cache, text, key)
	local by_text = cache[key]
	return by_text and by_text[text]
end

local function cache_clear(cache)
	for key in pairs(cache) do
		cache[key] = nil
	end
end

local function cache_put(cache, count, text, key, value)
	if count >= ROWS_CACHE_MAX then
		cache_clear(cache)
		count = 0
	end
	local by_text = cache[key]
	if not by_text then
		by_text = {}
		cache[key] = by_text
	end
	by_text[text] = value
	return count + 1
end

local function set_char_metrics(advance, key)
	advance_of = advance
	if key ~= advance_key then
		advance_key = key
		cache_clear(_rows_cache)
		cache_clear(_wrapped_cache)
		_rows_cache_count = 0
		_wrapped_cache_count = 0
	end
end

local function build_rows(text, wrap_w, by_word)
	local key = wrap_key(wrap_w, by_word)
	local cached = cache_get(_rows_cache, text, key)
	if cached then
		return cached
	end
	local rows = build_rows_uncached(text, wrap_w, by_word)
	_rows_cache_count = cache_put(_rows_cache, _rows_cache_count, text, key, rows)
	return rows
end

local function wrap_text(text, wrap_w, by_word)
	text = tostring(text or "")
	local key = wrap_key(wrap_w, by_word)
	local cached = cache_get(_wrapped_cache, text, key)
	if cached then
		return cached
	end
	local rows = build_rows(text, wrap_w, by_word)
	local out = {}
	for r = 1, #rows do
		local row = rows[r]
		out[r] = byte_sub(text, row.byte_start, row.byte_start + row.byte_len - 1)
	end
	_wrapped_cache_count = cache_put(_wrapped_cache, _wrapped_cache_count, text, key, out)
	return out
end

local _indices_ready
local _idx = {}

local SLASH = "oem_2 (? /)"
local function ensure_indices()
	if _indices_ready then
		return
	end
	_indices_ready = true
	if Keyboard and Keyboard.button_index then
		for _, name in ipairs({
			"enter",
			"numpad enter",
			"esc", 
			"left shift",
			"right shift",
			"left ctrl",
			"right ctrl",
			"left alt",
			"right alt",
			"tab",
			"space",
			"a",
			"c",
			"g",
			"s",
			"v",
			"x",
			"y",
			"z",
			SLASH,
		}) do
			_idx[name] = Keyboard.button_index(name)
		end
	end
end

local function held(name)
	local i = _idx[name]
	return i ~= nil and Keyboard.button and Keyboard.button(i) > 0.5
end

local function pressed_idx(name)
	local i = _idx[name]
	return i ~= nil and Keyboard.pressed and Keyboard.pressed(i)
end

local function shift_down()
	return held("left shift") or held("right shift")
end

local function ctrl_down()
	return held("left ctrl") or held("right ctrl")
end

local function alt_down()
	return held("left alt") or held("right alt")
end

---@class TextEditContext
---@field token string
---@field text string
---@field caret integer                       1-based; 1 = before first char, len+1 = end
---@field anchor integer                       selection anchor; == caret means no selection
---@field on_commit fun(text: string)|nil
---@field multiline boolean                    Enter inserts \n (commit is Ctrl+Enter / click-away)
---@field code boolean                         multiline only: bracket pairing, auto-indent, soft tabs
---@field by_word boolean                      multiline prose: rows break at spaces (see build_rows_uncached)
---@field max_paragraphs integer|nil           multiline only: see TextEdit.clamp_paragraphs
---@field wrap_w number|nil                    soft-wrap width in design px; nil = no wrap
---@field desired_col integer|nil              sticky column for successive Up/Down (see move_vertical)
---@field scroll_x number                       single-line horizontal scroll offset in design px (see scroll_x)
---@field on_tab fun(direction: integer)|nil   single-line: Tab (1) / Ctrl+Tab (-1) moves focus instead
---@field tab_taken boolean|nil                the host's key hook took this Tab press (see nav_takes_tab)
---@field enter_repeat_at number|nil           time a held Enter next repeats; nil = not held since a press here

---@class TextEdit
local TextEdit = {}

---@param text string
---@param wrap_w number|nil  soft-wrap width in design px (nil -> no soft wrap)
---@param by_word boolean|nil  prose wrapping: break at spaces (a multiline box that is not code)
---@return string[]
function TextEdit.wrap_text(text, wrap_w, by_word)
	return wrap_text(text, wrap_w, by_word)
end

---@param advance fun(ch: string): number
---@param key any
TextEdit.set_char_metrics = set_char_metrics

---@param text string
---@param wrap_w number|nil
---@param by_word boolean|nil
---@return integer[]
function TextEdit.line_rows(text, wrap_w, by_word)
	text = tostring(text or "")
	local rows = build_rows(text, wrap_w, by_word)
	local line_rows = rows.line_rows
	if not line_rows then
		line_rows = {}

		for r = 1, #rows do
			if r == 1 or rows[r - 1].hard then
				line_rows[#line_rows + 1] = r
			end
		end
		rows.line_rows = line_rows
	end
	return line_rows
end

---@type TextEditContext|nil
local ctx = nil

---@class TextEditOpts
---@field multiline boolean?
---@field code boolean?  a multiline field holding code (the Code Editor); prose leaves it off
---@field max_paragraphs integer?  the most paragraphs a multiline buffer takes
---@field wrap_w number?
---@field on_tab (fun(direction: integer))?
---@field max_length integer?  the most characters the buffer takes

---@param token string
---@param initial string|nil
---@param on_commit fun(text: string)|nil
---@param opts TextEditOpts|nil
function TextEdit.focus(token, initial, on_commit, opts)
	local multiline = opts ~= nil and opts.multiline == true
	local text = initial ~= nil and tostring(initial) or ""
	if not multiline then

		text = text:gsub("[\r\n]", " ")
	end
	local n = str_len(text)
	ctx = {
		token = token,
		text = text,
		caret = n + 1,
		anchor = n + 1,
		on_commit = on_commit,
		multiline = multiline,
		code = multiline and opts.code == true,
		by_word = multiline and opts.code ~= true,
		max_paragraphs = multiline and opts.max_paragraphs or nil,
		wrap_w = opts and opts.wrap_w or nil,
		on_tab = not multiline and opts and opts.on_tab or nil,

		max_length = opts and opts.max_length or nil,
		desired_col = nil,
		scroll_x = 0,
		undo_stack = {},
		redo_stack = {},
		undo_kind = nil,
	}
end

---@return number
function TextEdit.scroll_x()
	return ctx and ctx.scroll_x or 0
end

---@param x number
function TextEdit.set_scroll_x(x)
	if ctx then
		ctx.scroll_x = x
	end
end

---@param wrap_w number|nil
function TextEdit.set_wrap(wrap_w)
	if ctx then
		ctx.wrap_w = (wrap_w and wrap_w > 0) and wrap_w or nil
	end
end

---@return boolean
function TextEdit.any_focused()
	return ctx ~= nil
end

---@param token string
---@return boolean
function TextEdit.is_focused(token)
	return ctx ~= nil and ctx.token == token
end

---@return boolean
function TextEdit.is_code()
	return ctx ~= nil and ctx.code == true
end

---@return string|nil
function TextEdit.token()
	return ctx and ctx.token
end

---@return string
function TextEdit.text()
	return ctx and ctx.text or ""
end

---@return integer
function TextEdit.caret()
	return ctx and ctx.caret or 1
end

---@return integer
function TextEdit.length()
	return ctx and str_len(ctx.text) or 0
end

---@param n integer
---@return string
function TextEdit.prefix(n)
	if not ctx then
		return ""
	end
	if n <= 0 then
		return ""
	end
	return str_sub(ctx.text, 1, n)
end

---@return string
function TextEdit.text_before_caret()
	if not ctx then
		return ""
	end
	return str_sub(ctx.text, 1, ctx.caret - 1)
end

---@return boolean
function TextEdit.shift_down()
	ensure_indices()
	return shift_down()
end

---@return boolean
function TextEdit.has_selection()
	return ctx ~= nil and ctx.anchor ~= ctx.caret
end

---@return integer|nil lo, integer|nil hi
function TextEdit.selection_range()
	if not ctx or ctx.anchor == ctx.caret then
		return nil, nil
	end
	if ctx.anchor < ctx.caret then
		return ctx.anchor, ctx.caret
	end
	return ctx.caret, ctx.anchor
end

---@return string
function TextEdit.selected_text()
	local lo, hi = TextEdit.selection_range()
	if not lo then
		return ""
	end
	return str_sub(ctx.text, lo, hi - 1)
end

local function clamp_caret(pos)
	local n = str_len(ctx.text)
	if pos < 1 then
		return 1
	elseif pos > n + 1 then
		return n + 1
	end
	return pos
end

---@param index integer
---@param extend boolean|nil
function TextEdit.set_caret(index, extend)
	if not ctx then
		return
	end
	ctx.caret = clamp_caret(index)
	if not extend then
		ctx.anchor = ctx.caret
	end

	ctx.desired_col = nil

	ctx.undo_kind = nil
end

---@param line integer
function TextEdit.caret_to_line(line)
	if not ctx then
		return
	end
	local text, from = ctx.text, 1
	for _ = 2, line do
		local newline = text:find("\n", from, true)
		if not newline then
			break
		end
		from = newline + 1
	end
	TextEdit.set_caret(str_len(text:sub(1, from - 1)) + 1)
end

---@param anchor integer
---@param caret integer
function TextEdit.set_selection(anchor, caret)
	if not ctx then
		return
	end
	TextEdit.set_caret(anchor, false)
	TextEdit.set_caret(caret, true)
end

function TextEdit.select_all()
	if not ctx then
		return
	end
	ctx.anchor = 1
	ctx.caret = str_len(ctx.text) + 1
	ctx.desired_col = nil
end

local function ctx_rows()
	return build_rows(ctx.text, ctx.multiline and ctx.wrap_w or nil, ctx.by_word)
end

local function rc_to_index(rows, r, col)
	if r < 1 then
		r = 1
	elseif r > #rows then
		r = #rows
	end
	local row = rows[r]
	if col < 0 then
		col = 0
	elseif col > row.len then
		col = row.len
	end
	return row.start + col
end

---@return integer row, integer col
function TextEdit.caret_rc()
	if not ctx then
		return 1, 0
	end
	local rows = ctx_rows()
	local c = ctx.caret
	for r = 1, #rows do
		local row = rows[r]
		local e = row.start + row.len
		if row.hard then
			if c >= row.start and c <= e then
				return r, c - row.start
			end
		else
			if c >= row.start and c < e then
				return r, c - row.start
			end
		end
	end
	local last = rows[#rows]
	return #rows, last.len
end

---@return string[]
function TextEdit.visual_rows()
	if not ctx then
		return {}
	end
	return wrap_text(ctx.text, ctx.multiline and ctx.wrap_w or nil, ctx.by_word)
end

---@return integer
function TextEdit.row_count()
	if not ctx then
		return 0
	end
	return #ctx_rows()
end

---@param r integer
---@return integer|nil lo, integer|nil hi
function TextEdit.selection_on_row(r)
	if not ctx then
		return nil, nil
	end
	local lo, hi = TextEdit.selection_range()
	if not lo then
		return nil, nil
	end
	local rows = ctx_rows()
	local row = rows[r]
	if not row then
		return nil, nil
	end
	local rhi = row.start + row.len 
	local slo = (lo > row.start) and lo or row.start
	local shi = (hi < rhi) and hi or rhi
	if shi <= slo then
		return nil, nil
	end
	return slo - row.start, shi - row.start
end

---@param r integer
---@return boolean
function TextEdit.blank_row_selected(r)
	local lo, hi = TextEdit.selection_range()
	local row = lo and ctx_rows()[r]
	return row ~= nil and row.len == 0 and lo <= row.start and row.start < hi
end

---@param r integer
---@param col integer
---@param extend boolean|nil
function TextEdit.set_caret_rc(r, col, extend)
	if not ctx then
		return
	end
	TextEdit.set_caret(rc_to_index(ctx_rows(), r, col), extend)
end

---@param r integer
---@param col integer
---@return integer
function TextEdit.index_at_rc(r, col)
	if not ctx then
		return 1
	end
	return rc_to_index(ctx_rows(), r, col)
end

local function move_vertical(dir, extend)
	if not ctx then
		return
	end
	local rows = ctx_rows()
	local r, col = TextEdit.caret_rc()
	if ctx.desired_col == nil then
		ctx.desired_col = col
	end
	local tr = r + dir
	if tr < 1 or tr > #rows then

		ctx.caret = tr < 1 and 1 or str_len(ctx.text) + 1
		ctx.desired_col = nil
	else
		ctx.caret = clamp_caret(rc_to_index(rows, tr, ctx.desired_col))
	end
	if not extend then
		ctx.anchor = ctx.caret
	end
end

local TEXT_UNDO_CAP = 100

local function snapshot(kind)
	if not ctx then
		return
	end
	local undo = ctx.undo_stack
	if kind and kind == ctx.undo_kind and #undo > 0 then
		return
	end
	ctx.undo_kind = kind
	undo[#undo + 1] = { text = ctx.text, caret = ctx.caret }
	if #undo > TEXT_UNDO_CAP then
		table.remove(undo, 1)
	end
	ctx.redo_stack = {}
end

local function restore(from, to)
	local snap = from[#from]
	if not snap then
		return false
	end
	from[#from] = nil
	to[#to + 1] = { text = ctx.text, caret = ctx.caret }
	ctx.text = snap.text
	ctx.caret = snap.caret
	ctx.anchor = snap.caret
	ctx.desired_col = nil
	ctx.undo_kind = nil
	return true
end

---@return boolean applied
function TextEdit.undo()
	return ctx ~= nil and restore(ctx.undo_stack, ctx.redo_stack)
end

---@return boolean applied
function TextEdit.redo()
	return ctx ~= nil and restore(ctx.redo_stack, ctx.undo_stack)
end

local function delete_selection(no_snap)
	local lo, hi = TextEdit.selection_range()
	if not lo then
		return false
	end
	if not no_snap then
		snapshot(nil)
	end
	ctx.text = str_delete(ctx.text, lo, hi - lo)
	ctx.caret = lo
	ctx.anchor = lo
	ctx.desired_col = nil
	return true
end

---@param text string
---@param max integer
---@return string
local function clamp_paragraphs(text, max)
	local breaks = 0
	return (
		text:gsub("\n+", function(run)
			breaks = breaks + 1
			if breaks >= max then
				return " "
			end
			return #run > 2 and "\n\n" or run
		end)
	)
end

local function insert_chunk(chunk)
	if chunk == nil or chunk == "" then
		return
	end

	if ctx.max_paragraphs and chunk:find("\n", 1, true) then
		local text, caret = ctx.text, ctx.caret
		local lo, hi = TextEdit.selection_range()
		if lo then
			text, caret = str_delete(text, lo, hi - lo), lo
		end
		local joined = str_insert(text, caret, chunk)
		if clamp_paragraphs(joined, ctx.max_paragraphs) ~= joined then
			chunk = chunk:gsub("\n+", " ")
			if chunk == " " then
				return
			end
		end
	end

	snapshot(str_len(chunk) == 1 and chunk ~= "\n" and "type" or nil)
	delete_selection(true)

	if ctx.max_length then
		local room = ctx.max_length - str_len(ctx.text)
		if room <= 0 then
			return
		end
		chunk = str_sub(chunk, 1, room)
	end
	ctx.text = str_insert(ctx.text, ctx.caret, chunk)
	ctx.caret = ctx.caret + str_len(chunk)
	ctx.anchor = ctx.caret
	ctx.desired_col = nil
end

---@param chunk string
function TextEdit.insert(chunk)
	if ctx then
		insert_chunk(chunk)
	end
end

local WRAP_PAIRS = { ["{"] = "}", ["("] = ")", ["["] = "]" }

local QUOTE_PAIRS = { ['"'] = '"', ["'"] = "'" }

local AUTO_PAIRS = {}

local CLOSE_PAIRS = {}
for _, group in ipairs({ WRAP_PAIRS, QUOTE_PAIRS }) do
	for open, close in pairs(group) do
		AUTO_PAIRS[open] = close
		CLOSE_PAIRS[close] = open
	end
end

local function auto_pair(ks)
	if not ctx.code or TextEdit.has_selection() then
		return false
	end
	if CLOSE_PAIRS[ks] and str_sub(ctx.text, ctx.caret, ctx.caret) == ks then
		TextEdit.set_caret(ctx.caret + 1, false)
		return true
	end
	local close = AUTO_PAIRS[ks]

	if not close or str_sub(ctx.text, ctx.caret, ctx.caret):match("[^%s%)%}%],]") then
		return false
	end

	if QUOTE_PAIRS[ks] then
		local before = str_sub(ctx.text, ctx.caret - 1, ctx.caret - 1)
		if before == ks or before:match("[%w_]") then
			return false
		end
	end
	snapshot(nil)
	ctx.text = str_insert(ctx.text, ctx.caret, ks .. close)
	ctx.caret = ctx.caret + 1
	ctx.anchor = ctx.caret
	ctx.desired_col = nil
	return true
end

local function delete_empty_pair()
	if not ctx.code or TextEdit.has_selection() or ctx.caret <= 1 then
		return false
	end
	local open = str_sub(ctx.text, ctx.caret - 1, ctx.caret - 1)
	local close = AUTO_PAIRS[open]
	if not close then
		return false
	end
	local n = str_len(ctx.text)
	local at = ctx.caret

	while not QUOTE_PAIRS[open] and at <= n and str_sub(ctx.text, at, at):match("%s") do
		at = at + 1
	end
	if str_sub(ctx.text, at, at) ~= close then
		return false
	end
	snapshot(nil)

	ctx.text = str_delete(ctx.text, ctx.caret - 1, at - ctx.caret + 2)
	ctx.caret = ctx.caret - 1
	ctx.anchor = ctx.caret
	ctx.desired_col = nil
	return true
end

local function line_start_at(index)
	local i = index
	while i > 1 and str_sub(ctx.text, i - 1, i - 1) ~= "\n" do
		i = i - 1
	end
	return i
end

local function line_end_at(index)
	local n = str_len(ctx.text)
	local i = index
	while i <= n and str_sub(ctx.text, i, i) ~= "\n" do
		i = i + 1
	end
	return i
end

---@param index integer|nil
---@return integer|nil lo, integer|nil hi
function TextEdit.line_range_at(index)
	if not ctx then
		return nil, nil
	end
	local at = clamp_caret(index or ctx.caret)
	return line_start_at(at), clamp_caret(line_end_at(at) + 1)
end

---@return integer count, integer width
local function leading_ws(start)
	local n = str_len(ctx.text)
	local count, width = 0, 0
	local i = start
	while i <= n do
		local ch = str_sub(ctx.text, i, i)
		if ch == " " then
			width = width + 1
		elseif ch == "\t" then
			width = width + TAB_WIDTH - (width % TAB_WIDTH)
		else
			break
		end
		count = count + 1
		i = i + 1
	end
	return count, width
end

local function line_is_blank(start, ws_count)
	local ch = str_sub(ctx.text, start + ws_count, start + ws_count)
	return ch == "" or ch == "\n"
end

local function snap_indent(width)

	return math.ceil(width / TAB_WIDTH) * TAB_WIDTH
end

local function set_line_indent(start, count, width)

	if width == count then
		return 0
	end
	ctx.text = str_insert(str_delete(ctx.text, start, count), start, string.rep(" ", width))
	return width - count
end

local BLOCK_OPENERS = { "%f[%w_]then$", "%f[%w_]do$", "%f[%w_]function%s*[%w_.:]*%s*%b()$" }

local BLOCK_CLOSERS = { ["end"] = true, ["else"] = true, ["elseif"] = true }

local function block_wants_end(start, width)
	if TextEdit.has_selection() then
		return nil
	end
	local stop = line_end_at(ctx.caret)
	if str_sub(ctx.text, ctx.caret, stop - 1):match("%S") then
		return nil
	end
	local head = str_sub(ctx.text, start, ctx.caret - 1):gsub("%s+$", "")

	if head:find("--", 1, true) then
		return nil
	end
	local opens = false
	for i = 1, #BLOCK_OPENERS do
		opens = opens or head:match(BLOCK_OPENERS[i]) ~= nil
	end
	if not opens then
		return nil
	end
	local n = str_len(ctx.text)
	local at = stop + 1
	while at <= n do
		local count, next_width = leading_ws(at)
		if not line_is_blank(at, count) then
			local word = str_sub(ctx.text, at + count, line_end_at(at) - 1):match("^%a+")
			if next_width > width or (next_width == width and BLOCK_CLOSERS[word]) then
				return nil
			end
			break
		end
		at = line_end_at(at) + 1
	end
	return stop
end

local function insert_newline()
	if not ctx.code then
		insert_chunk("\n")
		return
	end
	local start = line_start_at(ctx.caret)
	local _, width = leading_ws(start)
	local indent = string.rep(" ", snap_indent(width))
	local inner = indent .. INDENT
	local before = str_sub(ctx.text, ctx.caret - 1, ctx.caret - 1)
	local opened = WRAP_PAIRS[before]
	if not opened then
		local stop = block_wants_end(start, width)
		if not stop then
			insert_chunk("\n" .. indent)
			return
		end

		ctx.anchor, ctx.caret = ctx.caret, stop
		insert_chunk("\n" .. inner .. "\n" .. indent .. "end")
		TextEdit.set_caret(ctx.caret - str_len(indent) - 4, false)
		return
	end
	if opened == str_sub(ctx.text, ctx.caret, ctx.caret) then
		insert_chunk("\n" .. inner .. "\n" .. indent)
		TextEdit.set_caret(ctx.caret - str_len(indent) - 1, false)
	else
		insert_chunk("\n" .. inner)
	end
end

local function touched_line_starts()
	local lo, hi = TextEdit.selection_range()
	local starts = { line_start_at(lo or ctx.caret) }
	if lo then
		for i = starts[1], str_len(ctx.text) do
			if str_sub(ctx.text, i, i) == "\n" then
				if i + 1 >= hi then
					break
				end
				starts[#starts + 1] = i + 1
			end
		end
	end
	return starts
end

local function reindent(step)
	local lo, hi = TextEdit.selection_range()
	local starts = touched_line_starts()

	local counts, widths = {}, {}
	local needs_snap = false
	for k = 1, #starts do
		counts[k], widths[k] = leading_ws(starts[k])

		if widths[k] % TAB_WIDTH ~= 0 and not line_is_blank(starts[k], counts[k]) then
			needs_snap = true
		end
	end

	local edits, delta, caret_delta = {}, 0, 0
	for k = #starts, 1, -1 do
		local target
		if line_is_blank(starts[k], counts[k]) then
			target = nil
		elseif needs_snap then
			target = widths[k] % TAB_WIDTH ~= 0 and snap_indent(widths[k]) or nil
		elseif step > 0 then
			target = widths[k] + TAB_WIDTH
		elseif widths[k] > 0 then
			target = widths[k] - TAB_WIDTH
			if target < 0 then
				target = 0
			end
		end
		if target and target ~= widths[k] then
			edits[#edits + 1] = { start = starts[k], count = counts[k], target = target }
		end
	end
	if #edits == 0 then
		return false
	end

	snapshot(nil)
	for i = 1, #edits do
		local edit = edits[i]
		local changed = set_line_indent(edit.start, edit.count, edit.target)
		delta = delta + changed
		if edit.start < ctx.caret then
			caret_delta = caret_delta + changed
		end
	end

	if lo then

		ctx.anchor = starts[1]
		ctx.caret = clamp_caret(hi + delta)
	else

		local indent_count = leading_ws(starts[1])
		local at = ctx.caret + caret_delta
		if at < starts[1] + indent_count then
			at = starts[1] + indent_count
		end
		ctx.caret = clamp_caret(at)
		ctx.anchor = ctx.caret
	end
	ctx.desired_col = nil
	return true
end

local function selection_spans_lines()
	local lo, hi = TextEdit.selection_range()
	return lo ~= nil and str_sub(ctx.text, lo, hi - 1):find("\n", 1, true) ~= nil
end

local function selection_covers_line()
	local lo, hi = TextEdit.selection_range()
	if not lo or lo ~= line_start_at(lo) then
		return false
	end
	local after = str_sub(ctx.text, hi, hi)
	return after == "" or after == "\n"
end

local function tab_out()
	if TextEdit.has_selection() or not str_sub(ctx.text, ctx.caret, ctx.caret):match("[%)%]}\"']") then
		return false
	end
	local start = line_start_at(ctx.caret)
	if start + leading_ws(start) >= ctx.caret then
		return false
	end
	TextEdit.set_caret(ctx.caret + 1, false)
	return true
end

local function apply_tab(ctrl)
	if not ctx.code then
		return
	end
	if ctrl then
		reindent(-1)
	elseif selection_spans_lines() or selection_covers_line() then
		reindent(1)
	elseif not tab_out() then
		insert_chunk(INDENT)
	end
end

local function toggle_comment()
	local starts = touched_line_starts()
	local lines = {}
	local all_commented, min_indent = true, math.huge
	for k = 1, #starts do
		local count = leading_ws(starts[k])
		if not line_is_blank(starts[k], count) then
			local text_at = starts[k] + count
			lines[#lines + 1] = { start = starts[k], text_at = text_at }
			all_commented = all_commented and str_sub(ctx.text, text_at, text_at + 1) == "--"
			min_indent = math.min(min_indent, count)
		end
	end
	if #lines == 0 then
		return
	end

	local edits = {}
	for k = 1, #lines do
		local line = lines[k]
		if all_commented then
			local spaced = str_sub(ctx.text, line.text_at + 2, line.text_at + 2) == " "
			edits[k] = { at = line.text_at, removed = spaced and 3 or 2, added = 0 }
		else
			edits[k] = { at = line.start + min_indent, removed = 0, added = 3 }
		end
	end

	local function moved(index, stay)
		local shift = 0
		for k = 1, #edits do
			local edit = edits[k]
			if index > edit.at or (index == edit.at and edit.added > 0 and not stay) then
				shift = shift + edit.added - math.min(edit.removed, index - edit.at)
			end
		end
		return index + shift
	end

	local lo, hi = TextEdit.selection_range()
	snapshot(nil)
	for k = #edits, 1, -1 do
		local edit = edits[k]
		if edit.removed > 0 then
			ctx.text = str_delete(ctx.text, edit.at, edit.removed)
		else
			ctx.text = str_insert(ctx.text, edit.at, "-- ")
		end
	end
	if lo then
		local anchor_first = ctx.anchor < ctx.caret
		lo, hi = moved(lo, true), moved(hi, false)
		ctx.anchor, ctx.caret = anchor_first and lo or hi, anchor_first and hi or lo
	else
		ctx.caret = clamp_caret(moved(ctx.caret, false))
		ctx.anchor = ctx.caret
	end
	ctx.desired_col = nil
end

local function duplicate()
	local lo, hi = TextEdit.selection_range()
	snapshot(nil)
	if lo then
		ctx.text = str_insert(ctx.text, hi, str_sub(ctx.text, lo, hi - 1))
		ctx.anchor, ctx.caret = hi, hi + (hi - lo)
	else
		local stop = line_end_at(ctx.caret)
		local line = str_sub(ctx.text, line_start_at(ctx.caret), stop - 1)
		ctx.text = str_insert(ctx.text, stop, "\n" .. line)
		ctx.caret = ctx.caret + str_len(line) + 1
		ctx.anchor = ctx.caret
	end
	ctx.desired_col = nil
end

local function cut_line()
	local n = str_len(ctx.text)
	if n == 0 then
		return
	end
	local start, stop = line_start_at(ctx.caret), line_end_at(ctx.caret)
	Clipboard.copy(str_sub(ctx.text, start, stop - 1) .. "\n")
	local from = start
	if stop > n and start > 1 then
		from = start - 1
	end
	snapshot(nil)
	ctx.text = str_delete(ctx.text, from, stop - from + 1)
	ctx.caret = clamp_caret(from)
	ctx.anchor = ctx.caret
	ctx.desired_col = nil
end

local function copy_line()
	local n = str_len(ctx.text)
	if n == 0 then
		return
	end
	local start, stop = line_start_at(ctx.caret), line_end_at(ctx.caret)
	ctx.anchor = start
	ctx.caret = math.min(stop + 1, n + 1)
	ctx.desired_col = nil
	Clipboard.copy(TextEdit.selected_text())
end

local function wrap_selection(open, close)
	local lo, hi = TextEdit.selection_range()
	if not lo then
		return false
	end
	snapshot(nil)
	local inner = str_sub(ctx.text, lo, hi - 1)
	ctx.text = str_insert(str_delete(ctx.text, lo, hi - lo), lo, open .. inner .. close)
	ctx.anchor = lo + 1
	ctx.caret = ctx.anchor + str_len(inner)
	ctx.desired_col = nil
	return true
end

local function sanitize(s, multiline)
	if multiline then

		s = s:gsub("\r\n", "\n"):gsub("\r", "\n"):gsub("\t", INDENT)

		return (s:gsub("[%z\1-\9\11-\31\127]", ""))
	end
	return (s:gsub("[%z\1-\31\127]", ""))
end

---@type table<string, integer>
local blurred_carets = {}

function TextEdit.commit()
	if not ctx then
		return
	end
	local cb, text = ctx.on_commit, ctx.text
	blurred_carets[ctx.token] = ctx.caret
	ctx = nil
	if cb then
		cb(text)
	end
end

TextEdit.clip = Utf8.clip
TextEdit.clamp_paragraphs = clamp_paragraphs

---@param text any
---@return string
function TextEdit.trim(text)
	return (tostring(text or ""):match("^%s*(.-)%s*$"))
end

---@param token string
---@param text string
---@param chunk string
---@return string
function TextEdit.insert_at_blurred(token, text, chunk)
	local caret = math.min(blurred_carets[token] or math.huge, str_len(text) + 1)
	blurred_carets[token] = caret + str_len(chunk)
	return str_insert(text, caret, chunk)
end

function TextEdit.cancel()
	ctx = nil
end

---@param token string
function TextEdit.commit_if(token)
	if ctx and ctx.token == token then
		TextEdit.commit()
	end
end

local function spaces_before(caret)
	local count = 0
	local i = caret - 1
	while i >= 1 and count < TAB_WIDTH and str_sub(ctx.text, i, i) == " " do
		count = count + 1
		i = i - 1
	end
	return count
end

local function class_at(k)
	local char = str_sub(ctx.text, k, k)
	if char == "" then
		return nil
	elseif char:match("%s") then
		return "space"
	elseif char:match("[%w_]") then
		return "word"
	end
	return "punct"
end

local function prev_class_run(caret)
	local i = caret
	if i <= 1 then
		return 1
	end
	local class = class_at(i - 1)
	while i > 1 and class_at(i - 1) == class do
		i = i - 1
	end
	return i
end

local function next_class_run(caret)
	local n = str_len(ctx.text)
	local i = caret
	if i > n then
		return n + 1
	end
	local class = class_at(i)
	while i <= n and class_at(i) == class do
		i = i + 1
	end
	return i
end

---@param k integer
---@return boolean
local function camel_break(k)
	local before = str_sub(ctx.text, k - 1, k - 1)
	if not str_sub(ctx.text, k, k):match("%u") then
		return false
	end
	return before:match("[%l%d]") ~= nil
		or (before:match("%u") ~= nil and str_sub(ctx.text, k + 1, k + 1):match("%l") ~= nil)
end

local function prev_subword(caret)
	local stop = prev_class_run(caret)
	if class_at(caret - 1) ~= "word" then
		return stop
	end
	local i = caret
	while i > stop and str_sub(ctx.text, i - 1, i - 1) == "_" do
		i = i - 1
	end
	while i > stop do
		i = i - 1
		if str_sub(ctx.text, i - 1, i - 1) == "_" or camel_break(i) then
			break
		end
	end
	return i
end

local function next_subword(caret)
	local stop = next_class_run(caret)
	if class_at(caret) ~= "word" then
		return stop
	end
	local i = caret
	while i < stop and str_sub(ctx.text, i, i) == "_" do
		i = i + 1
	end
	while i < stop do
		i = i + 1
		if str_sub(ctx.text, i, i) == "_" or camel_break(i) then
			break
		end
	end
	return i
end

---@param index integer|nil
---@return integer|nil lo, integer|nil hi
function TextEdit.word_range_at(index)
	if not ctx then
		return nil, nil
	end
	local n = str_len(ctx.text)
	if n == 0 then
		return nil, nil
	end
	local at = index or ctx.caret
	if at < 1 then
		at = 1
	end

	if at > n or str_sub(ctx.text, at, at) == "\n" then
		if at == 1 or str_sub(ctx.text, at - 1, at - 1) == "\n" then
			return at, at
		end
		at = at - 1
	end
	local class = class_at(at)
	local lo = at
	while lo > 1 and class_at(lo - 1) == class and str_sub(ctx.text, lo - 1, lo - 1) ~= "\n" do
		lo = lo - 1
	end
	local hi = at
	while hi <= n and class_at(hi) == class and str_sub(ctx.text, hi, hi) ~= "\n" do
		hi = hi + 1
	end
	return lo, hi
end

---@param index integer|nil
function TextEdit.select_word_at(index)
	local lo, hi = TextEdit.word_range_at(index)
	if not lo then
		return
	end

	ctx.anchor = lo
	ctx.caret = hi
	ctx.desired_col = nil
end

local function apply_commands()
	if not ctrl_down() then
		return false
	end
	if pressed_idx("a") then
		TextEdit.select_all()
		return true
	elseif pressed_idx("c") then
		if TextEdit.has_selection() then
			Clipboard.copy(TextEdit.selected_text())
		elseif ctx.multiline then
			copy_line()
		end
		return true
	elseif pressed_idx("x") then
		if TextEdit.has_selection() then
			Clipboard.copy(TextEdit.selected_text())
			delete_selection()
		elseif ctx.multiline then
			cut_line()
		end
		return true
	elseif ctx.code and pressed_idx("g") then
		duplicate()
		return true
	elseif pressed_idx("v") then
		local paste = Clipboard.paste()
		if paste ~= "" then
			insert_chunk(sanitize(paste, ctx.multiline))
		end
		return true
	end
	return false
end

local function move_caret(to, extend, collapse_edge)
	if not extend and collapse_edge and TextEdit.has_selection() then
		local lo, hi = TextEdit.selection_range()
		TextEdit.set_caret(collapse_edge == "lo" and lo or hi, false)
		return
	end
	TextEdit.set_caret(to, extend)
end

---@param on_nav TextEditNav|nil
local function nav_takes_tab(on_nav)
	if not ctx.tab_taken and on_nav and on_nav("tab") then
		ctx.tab_taken = true
	end
	return ctx.tab_taken == true
end

---@param on_nav TextEditNav|nil
local function apply_keystrokes(on_nav)
	if not (Keyboard and Keyboard.keystrokes) then
		return
	end
	local shift = shift_down()
	local ctrl = ctrl_down()
	local subword = ctrl and alt_down()
	local strokes = Keyboard.keystrokes()
	for i = 1, #strokes do
		local ks = strokes[i]
		if type(ks) == "string" then
			local b = string.byte(ks)
			if ks == "\t" then

				if not ctrl and not nav_takes_tab(on_nav) then
					apply_tab(false)
				end
			elseif b == 127 or b == 8 then

				if not delete_selection() and ctx.caret > 1 then
					local from = subword and prev_subword(ctx.caret)
						or ctrl and prev_class_run(ctx.caret)
						or (ctx.caret - 1)
					snapshot("del")
					ctx.text = str_delete(ctx.text, from, ctx.caret - from)
					ctx.caret = from
					ctx.anchor = from
					ctx.desired_col = nil
				end
			else

				if not ctrl and (b == nil or b >= 32) and b ~= 127 then

					local close = WRAP_PAIRS[ks] or (ctx.code and QUOTE_PAIRS[ks])
					if not ((close and wrap_selection(ks, close)) or auto_pair(ks)) then
						insert_chunk(ks)
					end
				end
			end
		elseif ks == Keyboard.TAB then

			if not ctrl and not nav_takes_tab(on_nav) then
				apply_tab(false)
			end
		elseif ks == Keyboard.BACKSPACE then
			if not delete_selection() and not delete_empty_pair() and ctx.caret > 1 then

				local from

				if subword then
					from = prev_subword(ctx.caret)
				elseif ctrl then
					from = prev_class_run(ctx.caret)
				elseif ctx.code and spaces_before(ctx.caret) == TAB_WIDTH then
					from = ctx.caret - TAB_WIDTH
				else
					from = ctx.caret - 1
				end
				snapshot("del")
				ctx.text = str_delete(ctx.text, from, ctx.caret - from)
				ctx.caret = from
				ctx.anchor = from
				ctx.desired_col = nil
			end
		elseif ks == Keyboard.DELETE then
			if not delete_selection() and ctx.caret <= str_len(ctx.text) then

				local to = subword and next_subword(ctx.caret) or ctrl and next_class_run(ctx.caret) or (ctx.caret + 1)
				snapshot("fwddel")
				ctx.text = str_delete(ctx.text, ctx.caret, to - ctx.caret)
				ctx.anchor = ctx.caret
			end
		elseif ks == Keyboard.LEFT then

			if subword then
				TextEdit.set_caret(prev_subword(ctx.caret), true)
			else
				local to = ctrl and prev_class_run(ctx.caret) or ctx.caret - 1
				move_caret(to, shift, "lo")
			end
		elseif ks == Keyboard.RIGHT then
			if subword then
				TextEdit.set_caret(next_subword(ctx.caret), true)
			else
				local to = ctrl and next_class_run(ctx.caret) or ctx.caret + 1
				move_caret(to, shift, "hi")
			end
		elseif ks == Keyboard.HOME then

			if not ctrl then
				if ctx.multiline then
					local rows = ctx_rows()
					local r = TextEdit.caret_rc()
					move_caret(rows[r].start, shift, nil)
				else
					move_caret(1, shift, nil)
				end
			end
		elseif ks == Keyboard.END then
			if not ctrl then
				if ctx.multiline then
					local rows = ctx_rows()
					local r = TextEdit.caret_rc()
					move_caret(rows[r].start + rows[r].len, shift, nil)
				else
					move_caret(str_len(ctx.text) + 1, shift, nil)
				end
			end
		elseif ks == Keyboard.UP then
			if not (on_nav and on_nav("up")) then
				move_vertical(-1, shift)
			end
		elseif ks == Keyboard.DOWN then
			if not (on_nav and on_nav("down")) then
				move_vertical(1, shift)
			end
		end
	end
end

local ENTER_REPEAT_DELAY = 0.4
local ENTER_REPEAT_INTERVAL = 0.04

---@alias TextEditNav fun(key: "esc" | "up" | "down" | "tab" | "space"): boolean

---@param on_nav TextEditNav|nil
---@param t number  frame time in seconds (paces a held Enter)
---@return string|nil
function TextEdit.update(on_nav, t)
	if not ctx then
		return nil
	end
	ensure_indices()

	if pressed_idx("esc") then

		if on_nav and on_nav("esc") then
			return "editing"
		end

		if ctx.code then
			TextEdit.commit()
		else
			TextEdit.cancel()
		end
		return "cancel"
	end
	if not held("tab") then
		ctx.tab_taken = nil
	elseif not ctrl_down() and pressed_idx("tab") then
		nav_takes_tab(on_nav)
	end

	local enter = pressed_idx("enter") or pressed_idx("numpad enter")
	if enter and (not ctx.multiline or ctrl_down()) then
		TextEdit.commit()
		return "commit"
	end

	if enter then
		ctx.enter_repeat_at = t + ENTER_REPEAT_DELAY
	elseif not (held("enter") or held("numpad enter")) or ctrl_down() then
		ctx.enter_repeat_at = nil
	elseif ctx.enter_repeat_at and t >= ctx.enter_repeat_at then
		ctx.enter_repeat_at = t + ENTER_REPEAT_INTERVAL
		enter = true
	end

	if ctx.code and ctrl_down() and pressed_idx("s") then
		local kept = ctx
		TextEdit.commit()
		ctx = ctx or kept
		mod:notify(mod:localize("ide_save_notification"))
		return "editing"
	end

	if ctrl_down() then
		if pressed_idx("y") then
			TextEdit.redo()
		elseif pressed_idx("z") then
			if shift_down() then
				TextEdit.redo()
			else
				TextEdit.undo()
			end
		end
	end

	if ctx.on_tab and pressed_idx("tab") then
		ctx.on_tab(ctrl_down() and -1 or 1)
		return "editing"
	end

	if ctrl_down() and pressed_idx("tab") then
		apply_tab(true)
	end
	if ctx.code and ctrl_down() and pressed_idx(SLASH) then
		toggle_comment()
	end

	if ctrl_down() and pressed_idx("space") and on_nav then
		on_nav("space")
	end

	local ctrl_command = apply_commands()
		or (ctrl_down() and (held("z") or held("y") or held("s") or held("g") or held("space") or held(SLASH)))
	if not ctrl_command then
		if enter and ctx.multiline then

			insert_newline()
		end
		apply_keystrokes(on_nav)
	end
	return "editing"
end

mod.hud_studio_text_edit = TextEdit

return TextEdit
