---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_help_markdown then
	return mod.hud_studio_help_markdown
end

local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")

local FONT_BOLD = TextMetrics.FONT_BOLD

local Icons = mod.dl.icons.icons
local Str = mod.dl.str

local RESET = "{#reset()}"

local STAR_GUARD = "\1"
local UNDERSCORE_GUARD = "\2"
local GREATER_GUARD = "\3"
local BRACKET_GUARD = "\4"
local ITEM_INDENT = 14

local NUMBER_INDENT = 22

local HEADING_ROWS = 2

local PARAGRAPH_GAP = 0.5

local SECTION_GAP = 2

local TITLE_GAP = 1

local TABLE_COLUMN_GAP = 16

local LINK_OPEN = "{#hslink(%d)}"
local LINK_CLOSE = "{#hslink()}"
local BOLD_OPEN = "{#hsbold(1)}"
local BOLD_CLOSE = "{#hsbold()}"

local MARK_TAG_PATTERN = "{#hs(%a+)%((%d*)%)}"

local GLYPHS = {
	mouse_1 = Icons.mouse_left,
	mouse_2 = Icons.mouse_right,
	mouse_3 = Icons.mouse_middle,
	mouse_4 = Icons.mouse_4,
	mouse_5 = Icons.mouse_5,
	scroll = Icons.mouse_scroll,
	scroll_up = Icons.scroll_up,
	scroll_down = Icons.scroll_down,
	caret = Icons.caret_right,
	arrow_right = "→",
}

local MOUSE_ACTION_GLYPHS = {
	["left click"] = GLYPHS.mouse_1,
	["right click"] = GLYPHS.mouse_2,
	["middle click"] = GLYPHS.mouse_3,
	["mouse 4"] = GLYPHS.mouse_4,
	["mouse 5"] = GLYPHS.mouse_5,
	["scroll"] = GLYPHS.scroll,
	["scroll up"] = GLYPHS.scroll_up,
	["scroll down"] = GLYPHS.scroll_down,
}

---@class HelpMarkdownColors
---@field code argb_table  `code`
---@field underline argb_table  _one_
---@field link argb_table  [label](target)

---@class HelpLinkSpan
---@field target string  docs-root path with an optional "#anchor", or a URL
---@field x number
---@field w number
---@field missing boolean?  set by HelpController: the target names no article or heading
---@field id string?  set by the panel: its Link's hit id

---@class HelpTextRun
---@field text string  rich text, its styles closed and reopened at the cut
---@field x number
---@field bold boolean

---@alias HelpTableAlign "left" | "center" | "right"

---@class HelpMarkdownBlock
---@field kind "heading" | "paragraph" | "item" | "code" | "blank" | "table"
---@field content string?  rich text for paragraph / item, raw for heading / code
---@field level integer?  heading only: the count of `#`
---@field depth integer?  item only: 0 at the top level, one more per list it is nested in
---@field number integer?  item only: its place in a numbered list; nil = a bullet
---@field rows string[][]?  table only: each source row's cells, as rich text
---@field header boolean?  table only: the first of `rows` is the heading row
---@field aligns HelpTableAlign[]?  table only: by column, off the `|:--:|` line
---@field links string[]?  the article's link targets, shared by its blocks; LINK_OPEN indexes it

---@class HelpTableColumn
---@field x number  design px in from the body's left
---@field w number
---@field align HelpTableAlign

---@class HelpMarkdownRow
---@field kind "heading" | "text" | "code" | "blank" | "table"
---@field content string?
---@field cells string[]?  table only: this line of each column's cell, "" where the cell has ended
---@field columns HelpTableColumn[]?  table only
---@field header boolean?  table only: a line of the heading row
---@field rule boolean?  table only: the last line of its source row, which a rule is drawn under
---@field level integer?  heading only
---@field rows integer?  heading only: rows its text is drawn across
---@field h number?  blank only: its height in rows; nil = 1
---@field indent number?  text only: design px in from the left
---@field bullet boolean?  text only: the first row of a list item
---@field bullet_indent number?  text only: design px in from the left to the bullet
---@field marker string?  the first row of a numbered item: "3.", drawn where the bullet would be
---@field block HelpMarkdownBlock?  the block this row opens: set on its first row only (its heading row, for a heading)
---@field links HelpLinkSpan[]?  text only: the links on this row
---@field runs HelpTextRun[]?  text only: set when the row holds bold, drawn in place of `content`
---@field cell_links (HelpLinkSpan[]|false)[]?  table only: by column, false for a cell without
---@field cell_runs (HelpTextRun[]|false)[]?  table only: by column, false for a cell without bold
---@field cell_widths number[]?  table only: by column, the width of this line of the cell's text,

---@class HelpMarkdown
local Markdown = {}

---@param ancestor_indents integer[]
---@param indent_width integer
---@return integer depth  0 at the top level
local function nesting_depth(ancestor_indents, indent_width)
	while #ancestor_indents > 0 and ancestor_indents[#ancestor_indents] >= indent_width do
		ancestor_indents[#ancestor_indents] = nil
	end
	ancestor_indents[#ancestor_indents + 1] = indent_width
	return #ancestor_indents - 1
end

---@param target string
---@return string
local function url_decode(target)
	return (target:gsub("%%(%x%x)", function(hex)
		return string.char(tonumber(hex, 16))
	end))
end

---@param title string
---@return string
function Markdown.anchor(title)
	return (title:lower():gsub("[^%w%s%-_]", ""):gsub("%s", "-"))
end

---@param target string
---@param file string?  docs-root path of the linking article; nil = the docs root
---@return string
function Markdown.resolve(target, file)
	if target:match("^%a[%w+.%-]*:") then
		return target
	end

	local path, anchor = target:match("^([^#]*)(.*)$")
	if path == "" then
		return (file or "") .. anchor
	end

	local parts = {}
	for part in (((file or ""):match("^(.*/)") or "") .. url_decode(path)):gmatch("[^/]+") do
		if part == ".." then
			parts[#parts] = nil
		elseif part ~= "." then
			parts[#parts + 1] = part
		end
	end
	return table.concat(parts, "/") .. anchor
end

---@param text string
---@return string
local function bold(text)
	return BOLD_OPEN .. text .. BOLD_CLOSE
end

---@param text string
---@param colors HelpMarkdownColors
---@param links string[]  the parse's link targets: a link found here is added
---@param file string?  the article being parsed, to resolve links against
---@return string
local function inline(text, colors, links, file)
	text = text:gsub("`([^`]+)`", function(code)
		local action = code:lower():gsub("[-%s]+", " ")
		local glyph = MOUSE_ACTION_GLYPHS[action]

		if action == "left click" or action == "right click" or action == "middle click" then
			code = code:gsub("[-%s]+", "-")
		end

		code = code:gsub("%->", GLYPHS.arrow_right)
		code = code:gsub("%*", STAR_GUARD):gsub("_", UNDERSCORE_GUARD)
		code = code:gsub(">", GREATER_GUARD):gsub("%[", BRACKET_GUARD)
		return Str.rich_text(glyph and (glyph .. " " .. code) or code, { color = colors.code })
	end)

	text = text:gsub("%[([^%]]+)%]%(<?([^)>]-)>?%)", function(label, target)
		links[#links + 1] = Markdown.resolve(target, file)
		return LINK_OPEN:format(#links) .. Str.rich_text(label .. LINK_CLOSE, { color = colors.link, underline = true })
	end)

	text = text:gsub("%->", GLYPHS.arrow_right):gsub(">", GLYPHS.caret)
	text = text:gsub("%*%*(%S[^*]*)%*%*", bold):gsub("%*(%S[^*]*)%*", bold)

	text = text:gsub("%f[%w_]_(%S.-)_%f[^%w_]", function(underlined)
		return Str.rich_text(underlined, { color = colors.underline, underline = true })
	end)
	return (text:gsub(STAR_GUARD, "*"):gsub(UNDERSCORE_GUARD, "_"):gsub(GREATER_GUARD, ">"):gsub(BRACKET_GUARD, "["))
end

---@param line string
---@return string[]?
local function table_cells(line)
	local inner = line:match("^%s*|(.*)$")
	if not inner then
		return nil
	end

	inner = inner:gsub("|%s*$", "")

	local cells = {}
	local cell_start = 1
	local in_code = false

	for position = 1, #inner + 1 do
		local char = inner:sub(position, position)

		if char == "`" then
			in_code = not in_code
		elseif position > #inner or (char == "|" and not in_code) then
			cells[#cells + 1] = inner:sub(cell_start, position - 1):match("^%s*(.-)%s*$")
			cell_start = position + 1
		end
	end

	return cells
end

---@param cells string[]
---@return boolean
local function is_table_divider(cells)
	for _, cell in ipairs(cells) do
		if not cell:match("^:?%-+:?$") then
			return false
		end
	end
	return #cells > 0
end

---@param text string
---@param colors HelpMarkdownColors
---@param file string?  the article's docs-root path, which its links are relative to
---@return HelpMarkdownBlock[]
function Markdown.parse(text, colors, file)
	local blocks = {}

	local links = {}
	local in_fence = false

	local open_block = nil

	local item_indents = {}

	local item_numbers = {}

	local open_table = nil

	for line in (text .. "\n"):gmatch("(.-)\r?\n") do
		local previous = blocks[#blocks]
		local cells = not in_fence and table_cells(line) or nil
		if not cells then
			open_table = nil
		end
		local hashes, title = line:match("^(#+)%s+(.-)%s*$")
		local item_indent, item = line:match("^(%s*)[-*]%s+(.*)")
		local written_number = nil
		if not item then
			item_indent, written_number, item = line:match("^(%s*)(%d+)[.)]%s+(.*)")
		end

		if line:match("^```") then
			in_fence = not in_fence
			open_block = nil
			item_indents, item_numbers = {}, {}
		elseif in_fence then
			blocks[#blocks + 1] = { kind = "code", content = (line:gsub("\t", "    ")) }
		elseif cells then
			if not open_table then
				open_table = { kind = "table", rows = {}, aligns = {}, links = links }
				blocks[#blocks + 1] = open_table
				open_block = nil
				item_indents, item_numbers = {}, {}
			end

			if not is_table_divider(cells) then
				for column_index, cell in ipairs(cells) do
					cells[column_index] = inline(cell, colors, links, file)
				end
				open_table.rows[#open_table.rows + 1] = cells
			elseif #open_table.rows == 1 and not open_table.header then

				open_table.header = true
				for column_index, cell in ipairs(cells) do
					open_table.aligns[column_index] = cell:match("^:.*:$") and "center"
						or cell:match(":$") and "right"
						or "left"
				end
			end
		elseif line:match("^%s*$") then

			if previous and previous.kind ~= "blank" and previous.kind ~= "heading" then
				blocks[#blocks + 1] = { kind = "blank" }
			end
			open_block = nil
		elseif hashes then
			blocks[#blocks + 1] = { kind = "heading", content = title, level = #hashes }
			open_block = nil
			item_indents, item_numbers = {}, {}
		elseif item then
			local depth = nesting_depth(item_indents, #item_indent)
			local number = written_number and (item_numbers[depth] or (tonumber(written_number) - 1)) + 1 or nil
			item_numbers[depth] = number

			for deeper in pairs(item_numbers) do
				if deeper > depth then
					item_numbers[deeper] = nil
				end
			end

			open_block = {
				kind = "item",
				content = inline(item, colors, links, file),
				depth = depth,
				number = number,
				links = links,
			}
			blocks[#blocks + 1] = open_block
		elseif open_block then
			open_block.content = open_block.content .. " " .. inline(line, colors, links, file)
		else
			open_block = { kind = "paragraph", content = inline(line, colors, links, file), links = links }
			blocks[#blocks + 1] = open_block
			item_indents, item_numbers = {}, {}
		end
	end

	if blocks[#blocks] and blocks[#blocks].kind == "blank" then
		blocks[#blocks] = nil
	end

	return blocks
end

---@class HelpIndexEntry
---@field title string
---@field depth integer  0 at the top level
---@field file string?   the article's file name; nil = a folder

---@param text string
---@return HelpIndexEntry[]  in file order
function Markdown.parse_index(text)
	local entries = {}

	local ancestor_indents = {}

	for line in (text .. "\n"):gmatch("(.-)\r?\n") do
		local indent, item = line:match("^(%s*)[-*]%s+(.-)%s*$")

		if item then
			local depth = nesting_depth(ancestor_indents, #indent)

			local title, target = item:match("^%[(.-)%]%(<?(.-)>?%)$")
			entries[#entries + 1] = { title = title or item, depth = depth, file = target and url_decode(target) }
		end
	end

	return entries
end

---@param body string
---@return string?
local function keep_mark(body)
	if body:sub(1, 2) ~= "hs" then
		return ""
	end
end

---@param open_tag string?
---@param tag string
---@return string?
local function carry(open_tag, tag)
	local kind = tag:match("^{#hs(%a+)%(%)}$")
	if kind then
		open_tag = open_tag and open_tag:gsub("{#hs" .. kind .. "%(%d+%)}", "")
	elseif tag == RESET then
		open_tag = open_tag and open_tag:gsub("{#([^}]*)}", keep_mark)
	else
		open_tag = (open_tag or "") .. tag
	end
	return open_tag ~= "" and open_tag or nil
end

---@param ui_renderer UIRenderer
---@param line string
---@param links string[]?  the block's link targets; nil = no spans wanted
---@param font_size number?
---@return string line  without its MARK tags
---@return HelpLinkSpan[]? spans  nil when the line has no link
---@return number? text_w  the whole line's width, when it has any MARK
---@return HelpTextRun[]? runs  nil when the line has no bold
local function take_marks(ui_renderer, line, links, font_size)
	if not line:find("{#hs", 1, true) then
		return line, nil, nil, nil
	end

	local spans, runs, has_bold = nil, {}, false

	local pieces, run_x, is_bold, open_tag = {}, 0, false, nil
	local open_target, open_x = nil, 0
	local position = 1
	local text_w = 0

	while true do
		local tag_start, tag_end, kind, argument = line:find(MARK_TAG_PATTERN, position)
		local text = line:sub(position, (tag_start or 0) - 1)
		pieces[#pieces + 1] = text
		for tag in text:gmatch("{#[^}]*}") do
			open_tag = carry(open_tag, tag)
		end

		local run_text = table.concat(pieces)
		local plain = Str.strip_rich_text(run_text)
		local x = run_x + TextMetrics.measure(ui_renderer, plain, false, font_size, is_bold and FONT_BOLD or nil)
		local closes_run = not tag_start or (kind == "bold" and (argument ~= "") ~= is_bold)

		if closes_run and plain ~= "" then
			runs[#runs + 1] = { text = open_tag and (run_text .. RESET) or run_text, x = run_x, bold = is_bold }
			has_bold = has_bold or is_bold
		end
		if not tag_start then
			text_w = x
			break
		end

		if kind == "link" and links then
			if open_target then
				spans = spans or {}
				spans[#spans + 1] = { target = open_target, x = open_x, w = x - open_x }
				open_target = nil
			end
			if argument ~= "" then
				open_target, open_x = links[tonumber(argument)], x
			end
		elseif closes_run then
			pieces, run_x, is_bold = { open_tag or "" }, x, argument ~= ""
		end
		position = tag_end + 1
	end

	if open_target then
		spans = spans or {}
		spans[#spans + 1] = { target = open_target, x = open_x, w = text_w - open_x }
	end

	return (line:gsub(MARK_TAG_PATTERN, "")), spans, text_w, has_bold and runs or nil
end

---@param ui_renderer UIRenderer
---@param text string
---@param font_size number?
---@return number
local function measure_rich(ui_renderer, text, font_size)
	if not text:find("{#hsbold", 1, true) then
		return TextMetrics.measure(ui_renderer, Str.strip_rich_text(text), false, font_size)
	end
	local _, _, text_w = take_marks(ui_renderer, text, nil, font_size)
	return text_w
end

---@param ui_renderer UIRenderer
---@param text string
---@param max_w number
---@return string[] lines
local function wrap_rich(ui_renderer, text, max_w, font_size)
	local lines = {}
	local line = nil
	local open_tag = nil

	for word in text:gmatch("%S+") do
		local candidate = line and (line .. " " .. word) or word

		if line and measure_rich(ui_renderer, candidate, font_size) > max_w then
			lines[#lines + 1] = open_tag and (line .. RESET) or line
			line = open_tag and (open_tag .. word) or word
		else
			line = candidate
		end

		for tag in word:gmatch("{#[^}]*}") do
			open_tag = carry(open_tag, tag)
		end
	end

	lines[#lines + 1] = line or ""

	return lines
end

---@param block HelpMarkdownBlock
---@param max_w number
---@param ui_renderer UIRenderer
---@param font_size number?
---@return HelpTableColumn[]
local function table_columns(block, max_w, ui_renderer, font_size)
	local widths = {}
	local word_widths = {}
	for _, cells in ipairs(block.rows) do
		for column_index, cell in ipairs(cells) do
			local cell_w = math.ceil(measure_rich(ui_renderer, cell, font_size))
			widths[column_index] = math.max(widths[column_index] or 0, cell_w)
			local longest_word = word_widths[column_index] or 0

			local in_bold = false
			for word in cell:gmatch("%S+") do
				local word_w = measure_rich(ui_renderer, in_bold and (BOLD_OPEN .. word) or word, font_size)
				longest_word = math.max(longest_word, math.ceil(word_w))
				for argument in word:gmatch("{#hsbold%((%d*)%)}") do
					in_bold = argument ~= ""
				end
			end
			word_widths[column_index] = longest_word
		end
	end

	local total, wrappable = 0, 0
	for column_index, width in ipairs(widths) do
		total = total + width
		wrappable = wrappable + (width - word_widths[column_index])
	end
	local available = max_w - TABLE_COLUMN_GAP * (#widths - 1)
	local shortfall = total - available
	local spare_each = shortfall < 0 and -shortfall / #widths or 0

	local squeeze = shortfall > 0 and wrappable >= shortfall and shortfall / wrappable or nil
	local scale = shortfall > 0 and not squeeze and available / total or 1

	local columns = {}
	local x = 0
	for column_index, width in ipairs(widths) do
		local shrink = squeeze and (width - word_widths[column_index]) * squeeze or 0
		local column_w = math.floor((width - shrink) * scale + spare_each)
		columns[column_index] = { x = x, w = column_w, align = block.aligns[column_index] or "left" }
		x = x + column_w + TABLE_COLUMN_GAP
	end

	return columns
end

---@param blocks HelpMarkdownBlock[]
---@param max_w number  design px
---@param ui_renderer UIRenderer
---@param font_size number?  the size the rows are drawn at; nil = the control font's
---@return HelpMarkdownRow[]
function Markdown.layout(blocks, max_w, ui_renderer, font_size)
	local rows = {}

	for _, block in ipairs(blocks) do
		if block.kind == "heading" and block.level > 1 then

			local previous = rows[#rows]
			if previous and previous.kind == "blank" then

				if previous.block then
					previous.h = SECTION_GAP
				end
			elseif previous then
				rows[#rows + 1] = { kind = "blank", h = SECTION_GAP }
			end
			rows[#rows + 1] =
				{ kind = "heading", content = block.content, level = block.level, rows = 1, block = block }
		elseif block.kind == "heading" then
			rows[#rows + 1] = {
				kind = "heading",
				content = block.content,
				level = block.level,
				rows = HEADING_ROWS,
				block = block,
			}

			for _ = 2, HEADING_ROWS do
				rows[#rows + 1] = { kind = "blank" }
			end
			rows[#rows + 1] = { kind = "blank", h = TITLE_GAP }
		elseif block.kind == "paragraph" or block.kind == "item" then
			local is_item = block.kind == "item"

			local bullet_indent = is_item and ITEM_INDENT * block.depth or nil
			local indent = is_item and (bullet_indent + (block.number and NUMBER_INDENT or ITEM_INDENT)) or 0

			for line_index, line in ipairs(wrap_rich(ui_renderer, block.content, max_w - indent, font_size)) do
				local is_first = is_item and line_index == 1
				local text, spans, _, runs = take_marks(ui_renderer, line, block.links, font_size)
				rows[#rows + 1] = {
					kind = "text",
					content = text,
					links = spans,
					runs = runs,
					indent = indent,
					bullet = is_first,
					bullet_indent = bullet_indent,
					marker = is_first and block.number and (block.number .. ".") or nil,
					block = line_index == 1 and block or nil,
				}
			end
		elseif block.kind == "table" then
			local columns = table_columns(block, max_w, ui_renderer, font_size)

			for row_index, cells in ipairs(block.rows) do

				local wrapped = {}
				local line_count = 1
				for column_index, column in ipairs(columns) do
					wrapped[column_index] = wrap_rich(ui_renderer, cells[column_index] or "", column.w, font_size)
					line_count = math.max(line_count, #wrapped[column_index])
				end

				for line_index = 1, line_count do
					local line_cells = {}
					local cell_links, cell_runs, cell_widths = nil, nil, nil
					for column_index = 1, #columns do
						local cell, spans, text_w, runs =
							take_marks(ui_renderer, wrapped[column_index][line_index] or "", block.links, font_size)
						line_cells[column_index] = cell
						if spans or runs then
							cell_links, cell_runs, cell_widths = cell_links or {}, cell_runs or {}, cell_widths or {}
							cell_links[column_index], cell_runs[column_index] = spans or false, runs or false
							cell_widths[column_index] = text_w
						end
					end

					if cell_widths then
						for column_index = 1, #columns do
							cell_links[column_index] = cell_links[column_index] or false
							cell_runs[column_index] = cell_runs[column_index] or false
							cell_widths[column_index] = cell_widths[column_index] or 0
						end
					end
					rows[#rows + 1] = {
						kind = "table",
						cells = line_cells,
						cell_links = cell_links,
						cell_runs = cell_runs,
						cell_widths = cell_widths,
						columns = columns,
						header = block.header and row_index == 1,
						rule = line_index == line_count,
						block = row_index == 1 and line_index == 1 and block or nil,
					}
				end
			end
		elseif block.kind == "blank" then
			rows[#rows + 1] = { kind = "blank", block = block, h = PARAGRAPH_GAP }
		else
			rows[#rows + 1] = { kind = block.kind, content = block.content, block = block }
		end
	end

	return rows
end

---@param rows HelpMarkdownRow[]
---@param visible_rows integer
---@return integer
function Markdown.max_scroll(rows, visible_rows)
	local height = 0
	for row_index = #rows, 1, -1 do
		height = height + (rows[row_index].h or 1)
		if height > visible_rows then
			return row_index
		end
	end
	return 0
end

mod.hud_studio_help_markdown = Markdown

return Markdown
