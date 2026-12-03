
local mod = get_mod("hud_studio")

if mod.hud_studio_table_component then
	return mod.hud_studio_table_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Band = mod:core(mod.hud_studio_layout_band, "hud/editor/elements/layout/band")
local Singleton = mod:core(mod.hud_studio_layout_singleton, "hud/editor/elements/layout/singleton")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local Fuzzy = mod.dl.fuzzy

local rect, set, at, trim = Singleton.rect, Singleton.set, Singleton.at, Singleton.trim

local ROW_H = 21 
local FONT_SIZE = 12
local CELL_PAD = 4 
local COL_GAP = 10
local DEPTH_INDENT = 14 
local FOLD_W = 14 
local SCROLLBAR_W = 5

local MIN_QUALITY = 0.5

local WORDS_SCORE = 0.1

local COLOR = {
	HEADING = C.COLOR.NOTE_TEXT,
	RULE = { 255, 66, 66, 66 },
	TEXT = C.COLOR.ROW_TEXT, 
	NOTE = C.COLOR.NOTE_TEXT, 
	FOLD = C.COLOR.NOTE_TEXT,
	HOVER_BG = { 255, 44, 49, 58 },
	SCROLL_THUMB = { 255, 40, 40, 40 },
}

---@class TableColumn
---@field label string
---@field weight number   a share of the width, against the other columns' weights
---@field search "fuzzy"|"words"|nil  a query matches this column: fuzzily (names), or by its words (prose)
---@field extra number|nil  px on top of its weighted share, taken out of the width the weights split

---@class TableCell
---@field text string|nil
---@field color table|nil
---@field slot_draw fun(d: Draw, x: number, y: number, w: number, h: number, z: number)|nil  draws the cell instead of `text`
---@field fit boolean|nil    one line, its font shrunk to the cell's width instead of wrapping

---@class TableRow
---@field key string            stable across rebuilds: the open rows are kept by it
---@field cells (string|TableCell)[]
---@field children TableRow[]|nil
---@field on_click fun(row: TableRow)|nil  replaces the fold on a press
---@field icon string | fun(d: Draw, x: number, y: number, z: number, w: number, h: number, color: table)|nil  in the fold caret's place
---@field search string|nil       hidden text a query also fuzzy-matches (a docs row's dotted path)
---@field tooltip string|TooltipSpec|nil  shown while the row is hovered; a spec is read every frame, so build it once
---@field always_open boolean|nil  its children always shown; not foldable

---@class TableView : ScrollView
---@field open table<string, true>  the unfolded rows, by key
---@field version integer|nil       bumped on a fold, which the layout memo keys on

---@class TableModel
---@field id string                 press ids are built from it
---@field columns TableColumn[]|nil
---@field hide_headings boolean|nil  lay the columns out with no heading row over them
---@field rows TableRow[]
---@field searchable boolean|nil    the host shows a search box for it
---@field always_open boolean|nil   every row unfolded, none foldable
---@field empty_text string|nil     drawn when there are no rows
---@field row_borders boolean|nil   a rule under every row
---@field text_color table|nil      every cell's text colour (a cell's own `color` still wins)
---@field view TableView
---@field lay TableLayout|nil       its layout, made by the first prepare

---@class TableEntry
---@field row TableRow
---@field depth integer
---@field line integer      its first line, counted from the table's top
---@field lines string[][]  per column, the cell's wrapped text
---@field count integer     lines it takes
---@field parent TableEntry|nil  the shown row it is nested under

---@class TableLayout
---@field model TableModel
---@field x number
---@field w number
---@field heading_y number|nil  nil with no columns, or with their headings hidden
---@field rows_rect Rect
---@field cols Rect[]         one per column (one with none), the heading row's height
---@field indent_from number  the first column's text starts this far in, past its depth's indent
---@field searching boolean     a query is filtering: every shown row is unfolded
---@field entries TableEntry[]  the ones at least partly in the window
---@field sticky TableEntry[]   open headings scrolled off the top, outermost first, pinned over it
---@field sticky_lines integer  the lines they cover
---@field visible integer       lines in the window
---@field scroll integer
---@field max_scroll integer
---@field line_count integer

local Table = {}

Table.ROW_H = ROW_H

---@param cell string|TableCell|nil
---@return string|nil
local function cell_text(cell)
	if type(cell) == "table" then
		return cell.text
	end
	return cell
end

local _wrapped = {}
---@return string[]
local function wrap(ui_renderer, text, max_w)
	local by_text = _wrapped[max_w]
	if not by_text then
		by_text = {}
		_wrapped[max_w] = by_text
	end
	local lines = by_text[text]
	if lines then
		return lines
	end
	lines = {}
	local line = nil
	for word in text:gmatch("%S+") do
		local candidate = line and (line .. " " .. word) or word
		if line and TextMetrics.measure(ui_renderer, candidate, false, FONT_SIZE) > max_w then
			lines[#lines + 1] = line
			line = word
		else
			line = candidate
		end
	end
	lines[#lines + 1] = line or ""
	by_text[text] = lines
	return lines
end

---@param words string[]  lower case
---@return boolean
local function has_words(text, words)
	local lowered = text:lower()
	for i = 1, #words do
		if not Fuzzy.has_word(lowered, words[i]) then
			return false
		end
	end
	return true
end

---@class TableQuery
---@field text string
---@field words string[]  lower case
---@field letters integer  the query's length without its spaces

---@param model TableModel
---@param row TableRow
---@param query TableQuery
---@return number|nil
local function row_score(model, row, query)
	local best = nil
	local function fuzzy(text)
		local score = text and Fuzzy.score(query.text, text)
		score = score and score / query.letters
		if score and score >= MIN_QUALITY and not (best and best >= score) then
			best = score
		end
	end
	local columns = model.columns
	for i = 1, columns and #columns or 1 do
		local mode = columns and columns[i].search or (not columns and "fuzzy")
		local text = mode and cell_text(row.cells[i])
		if mode == "fuzzy" then
			fuzzy(text)
		elseif mode == "words" and text and not best and has_words(text, query.words) then
			best = WORDS_SCORE
		end
	end
	fuzzy(row.search)
	return best
end

---@return number|nil best
local function keep(model, rows, query, kept)
	local best = nil
	for i = 1, #rows do
		local row = rows[i]
		local score = row_score(model, row, query)
		local below = row.children and keep(model, row.children, query, kept)
		if below and not (score and score >= below) then
			score = below
		end
		if score then
			kept[row] = score
			best = math.max(best or score, score)
		end
	end
	return best
end

---@param model TableModel
---@param query string
---@return table<TableRow, number>|nil
local function search(model, query)
	if not query:find("%S") then
		return nil
	end
	local view = model.view
	if view.search_rows ~= model.rows or view.search_query ~= query then
		local words = {}
		for word in query:lower():gmatch("%S+") do
			words[#words + 1] = word
		end
		local kept = {}
		keep(model, model.rows, { text = query, words = words, letters = #query:gsub("%s", "") }, kept)
		view.search_rows, view.search_query, view.search_kept = model.rows, query, kept
	end
	return view.search_kept
end

---@param rows TableRow[]
---@param kept table<TableRow, number>
---@return TableRow[]
local function ranked(rows, kept)
	local order = {}
	for i = 1, #rows do
		if kept[rows[i]] then
			order[#order + 1] = i
		end
	end
	table.sort(order, function(a, b)
		local score_a, score_b = kept[rows[a]], kept[rows[b]]
		if score_a ~= score_b then
			return score_a > score_b
		end
		return a < b
	end)
	for i = 1, #order do
		order[i] = rows[order[i]]
	end
	return order
end

---@param model TableModel
---@param row TableRow
---@return boolean
local function foldable(model, row)
	return not model.always_open and not row.always_open and row.children ~= nil and #row.children > 0
end

---@param out TableEntry[]
---@return integer line  the next free line
local function flatten(model, rows, depth, kept, lay, ui_renderer, out, line, parent)
	local columns = model.columns
	local open = model.view.open
	if kept then
		rows = ranked(rows, kept)
	end
	for i = 1, #rows do
		local row = rows[i]
		do
			local lines, count = {}, 1
			for c = 1, columns and #columns or 1 do
				local cell = row.cells[c]
				local text = cell_text(cell)
				if type(cell) == "table" and cell.slot_draw then
					lines[c] = false
				elseif type(cell) == "table" and cell.fit then
					lines[c] = { text or "" }
				elseif ui_renderer and text then
					local text_w = lay.cols[c].w - CELL_PAD
					if c == 1 then
						text_w = text_w - depth * DEPTH_INDENT - lay.indent_from
					end
					lines[c] = wrap(ui_renderer, text, text_w)
					count = math.max(count, #lines[c])
				else
					lines[c] = { text or "" }
				end
			end
			local entry = { row = row, depth = depth, line = line, lines = lines, count = count, parent = parent }
			out[#out + 1] = entry
			line = line + count
			local children = row.children
			if children and (kept or model.always_open or row.always_open or open[row.key]) then
				line = flatten(model, children, depth + 1, kept, lay, ui_renderer, out, line, entry)
			end
		end
	end
	return line
end

---@param rows TableRow[]
---@return boolean
local function any_icon_or_fold(model, rows)
	for i = 1, #rows do
		local row = rows[i]
		if row.icon or foldable(model, row) or (row.children and any_icon_or_fold(model, row.children)) then
			return true
		end
	end
	return false
end

---@param model TableModel
---@param query string|nil
---@param x number
---@param y number
---@param w number
---@param h number
---@param ui_renderer table|nil
---@return TableLayout
function Table.prepare(model, query, x, y, w, h, ui_renderer)
	local view = model.view
	view.open = view.open or {}
	local columns = model.columns

	---@type TableLayout
	local lay = model.lay
	if not lay then
		lay = { model = model, rows_rect = rect(), cols = {}, entries = {}, sticky = {} }
		model.lay = lay
	end
	lay.x, lay.w = x, w
	local headed = columns ~= nil and not model.hide_headings
	lay.heading_y = headed and y or nil
	local heading_h = headed and ROW_H or 0
	local cols = lay.cols
	local inner_w = w - SCROLLBAR_W - 1
	if columns then
		local total, extra_total = 0, 0
		for i = 1, #columns do
			total = total + columns[i].weight
			extra_total = extra_total + (columns[i].extra or 0)
		end

		local before, shift = 0, 0
		for i = 1, #columns do
			local extra = columns[i].extra or 0
			local col_x, col_w =
				Band.share(x, inner_w - extra_total, #columns, COL_GAP, i, before, columns[i].weight, total)
			set(at(cols, i), col_x + shift, y, col_w + extra, heading_h)
			before = before + columns[i].weight
			shift = shift + extra
		end
		trim(cols, #columns)
	else
		set(at(cols, 1), x, y, inner_w, 0)
		trim(cols, 1)
	end
	lay.indent_from = any_icon_or_fold(model, model.rows) and FOLD_W or 0

	local rows_top = y + heading_h
	local visible = math.max(1, math.floor((y + h - rows_top) / ROW_H))
	set(lay.rows_rect, x, rows_top, w, visible * ROW_H)

	local kept = search(model, query or "")

	local memo = view.memo
	if
		not (
			memo
			and memo.rows == model.rows
			and memo.kept == kept
			and memo.version == (view.version or 0)
			and memo.w == w
			and memo.ui_renderer == ui_renderer
		)
	then
		local all = {}
		local line_count = flatten(model, model.rows, 0, kept, lay, ui_renderer, all, 0)
		memo = {
			rows = model.rows,
			kept = kept,
			version = view.version or 0,
			w = w,
			ui_renderer = ui_renderer,
			all = all,
			line_count = line_count,
		}
		view.memo = memo
	end

	local max_scroll = Scroll.max(memo.line_count, visible)
	local scroll = ui_renderer and Scroll.clamp(view, max_scroll) or math.min(view.scroll or 0, max_scroll)
	local entries, count = lay.entries, 0
	local all = memo.all
	for i = 1, #all do
		local entry = all[i]
		if entry.line >= scroll + visible then
			break
		end
		if entry.line + entry.count > scroll then
			count = count + 1
			entries[count] = entry
		end
	end
	trim(entries, count)

	local sticky, sticky_count, covered = lay.sticky, 0, 0
	local cursor = 1
	while covered < visible - 1 do
		local at = scroll + covered
		while entries[cursor] and entries[cursor].line + entries[cursor].count <= at do
			cursor = cursor + 1
		end
		local entry = entries[cursor]
		local heading = entry
		while heading and heading.depth > sticky_count do
			heading = heading.parent
		end
		if not heading or heading == entry or heading.line >= at or heading.parent ~= sticky[sticky_count] then
			break
		end
		sticky_count = sticky_count + 1
		sticky[sticky_count] = heading
		covered = covered + heading.count
	end
	trim(sticky, sticky_count)
	lay.sticky_lines = covered

	lay.searching = kept ~= nil
	lay.visible = visible
	lay.scroll = scroll
	lay.max_scroll = max_scroll
	lay.line_count = memo.line_count
	return lay
end

local ROW_IDS = {}
local function row_id(table_id, i)
	local ids = ROW_IDS[table_id]
	if not ids then
		ids = {}
		ROW_IDS[table_id] = ids
	end
	local id = ids[i]
	if not id then
		id = "table/" .. table_id .. "/" .. i
		ids[i] = id
	end
	return id
end

---@param entry TableEntry
---@return boolean folded  a press folded or unfolded it
local function draw_entry(d, lay, entry, hit_id, row_y, row_w, from, to, z)
	local model, view = lay.model, lay.model.view
	local columns = model.columns
	local row = entry.row
	local rr = lay.rows_rect
	local shown_y = row_y + from * ROW_H
	local shown_h = (to - from) * ROW_H
	local folded = false

	local can_fold = foldable(model, row)
	local can_press = row.on_click or can_fold
	if can_press or row.tooltip then
		local hovered, _, _, pressed = CursorState.test(d, hit_id, rr.x, shown_y, row_w, shown_h, z)
		if hovered and can_press then
			d:rect(rr.x, shown_y, z, row_w, shown_h, COLOR.HOVER_BG)
		end
		if hovered and row.tooltip then
			Tooltip.draw(d, row.tooltip)
		end
		if pressed and row.on_click then
			row.on_click(row)
		elseif pressed and can_fold then
			view.open[row.key] = not view.open[row.key] or nil
			view.version = (view.version or 0) + 1
			folded = true
		end
	end

	local first = row.cells[1]
	local first_color = type(first) == "table" and first.color or COLOR.FOLD
	local indent_x = lay.cols[1].x + CELL_PAD + entry.depth * DEPTH_INDENT
	if from == 0 then
		local icon = row.icon
		if can_fold then
			icon = (lay.searching or view.open[row.key]) and mod.dl.icons.icons.caret_down
				or mod.dl.icons.icons.caret_right
		end
		if type(icon) == "function" then

			icon(d, indent_x, row_y, z - 2, FOLD_W, ROW_H, first_color)
		elseif type(icon) == "string" then
			d:text_center(icon, FONT_SIZE, indent_x, row_y, z + 10, FOLD_W, ROW_H, first_color)
		end
	end

	for c = 1, columns and #columns or 1 do
		local cell = row.cells[c]
		local col = lay.cols[c]
		local cell_x = c == 1 and (indent_x + lay.indent_from) or (col.x + CELL_PAD)
		local cell_w = col.x + col.w - cell_x
		local lines = entry.lines[c]
		if not lines then
			if from == 0 then
				cell.slot_draw(d, cell_x, row_y, cell_w, ROW_H, z + 1)
			end
		else
			local color = type(cell) == "table" and cell.color
				or model.text_color
				or (c == 1 and COLOR.TEXT or COLOR.NOTE)
			local fit = type(cell) == "table" and cell.fit
			for l = from + 1, to do
				local text = lines[l]
				if text then
					local line_y = row_y + (l - 1) * ROW_H
					if fit then
						d:text_left_fit(
							text,
							FONT_SIZE,
							cell_x,
							line_y,
							z + 1,
							cell_w,
							ROW_H,
							color,
							TextMetrics.FONT,
							nil,
							CELL_PAD
						)
					else
						d:text_left(text, FONT_SIZE, cell_x, line_y, z + 1, cell_w, ROW_H, color, TextMetrics.FONT)
					end
				end
			end
		end
	end

	if model.row_borders and to == entry.count then
		d:rect(rr.x, row_y + entry.count * ROW_H - 1, z, row_w, 1, COLOR.RULE)
	end
	return folded
end

---@param d Draw
---@param lay TableLayout
---@param z number
---@param opts? table
function Table.draw(d, lay, z, opts)
	opts = opts or {}
	local model, view = lay.model, lay.model.view
	local columns = model.columns
	local rr = lay.rows_rect
	Scroll.claim(d, view, rr.x, rr.y, rr.w, rr.h, z)

	if lay.heading_y then
		for i = 1, #columns do
			local col = lay.cols[i]
			d:text_left(
				columns[i].label,
				FONT_SIZE,
				col.x + CELL_PAD,
				col.y,
				z + 1,
				col.w - CELL_PAD,
				col.h,
				COLOR.HEADING,
				TextMetrics.FONT
			)
		end

		d:rect(lay.x, lay.heading_y + ROW_H - 1, z, lay.w, 1, COLOR.RULE)
	end

	if #lay.entries == 0 and model.empty_text then
		d:text_left(
			model.empty_text,
			FONT_SIZE,
			rr.x + CELL_PAD,
			rr.y,
			z + 1,
			rr.w,
			ROW_H,
			COLOR.NOTE,
			TextMetrics.FONT
		)
	end

	local row_w = rr.w - (lay.max_scroll > 0 and SCROLLBAR_W + 1 or 0)

	local first_line, end_line = lay.scroll + lay.sticky_lines, lay.scroll + lay.visible
	for i = 1, #lay.entries do
		local entry = lay.entries[i]

		local top_line = math.max(entry.line, first_line)
		local bottom_line = math.min(entry.line + entry.count, end_line)
		if bottom_line > top_line then
			local row_y = rr.y + (entry.line - lay.scroll) * ROW_H
			draw_entry(
				d,
				lay,
				entry,
				row_id(model.id, i),
				row_y,
				row_w,
				top_line - entry.line,
				bottom_line - entry.line,
				z
			)
		end
	end

	local sticky = lay.sticky
	if #sticky > 0 then
		local row_y = rr.y
		for i = 1, #sticky do
			local entry = sticky[i]
			if draw_entry(d, lay, entry, row_id(model.id .. "/sticky", i), row_y, row_w, 0, entry.count, z) then

				view.scroll = entry.line
			end
			row_y = row_y + entry.count * ROW_H
		end
		d:rect(rr.x, row_y - 1, z, row_w, 1, COLOR.RULE)
	end

	if lay.max_scroll > 0 then
		Scroll.draw_bar(
			d,
			rr.x + rr.w - SCROLLBAR_W,
			rr.y,
			SCROLLBAR_W,
			rr.h,
			z,
			z + 1,
			lay.visible,
			lay.line_count,
			lay.scroll,
			lay.max_scroll,
			nil,
			opts.scroll_thumb_color or COLOR.SCROLL_THUMB,
			opts.scroll_thumb_track_color
		)
	end
end

mod.hud_studio_table_component = Table

return Table
