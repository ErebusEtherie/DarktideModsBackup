---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_help_markdown then
	return mod.hud_studio_help_markdown
end

local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")

local Str = mod.dl.str
local Icons = mod.dl.icons.icons

local RESET = "{#reset()}"

local STAR_GUARD = "\1"
local UNDERSCORE_GUARD = "\2"
local GREATER_GUARD = "\3"
local ITEM_INDENT = 14

local NUMBER_INDENT = 22

local HEADING_ROWS = 2

local TABLE_COLUMN_GAP = 16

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
---@field emphasis argb_table  *one* or _one_
---@field strong argb_table  **two**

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
---@field indent number?  text only: design px in from the left
---@field bullet boolean?  text only: the first row of a list item
---@field bullet_indent number?  text only: design px in from the left to the bullet
---@field marker string?  the first row of a numbered item: "3.", drawn where the bullet would be
---@field block HelpMarkdownBlock?  the block this row opens: set on its first row only (its heading row, for a heading)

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

---@param text string
---@param colors HelpMarkdownColors
---@return string
local function inline(text, colors)
	local function emphasised(emphasis)
		return Str.rich_text(emphasis, { color = colors.emphasis })
	end

	text = text:gsub("`([^`]+)`", function(code)
		local action = code:lower():gsub("[-%s]+", " ")
		local glyph = MOUSE_ACTION_GLYPHS[action]

		if action == "left click" or action == "right click" or action == "middle click" then
			code = code:gsub("[-%s]+", "-")
		end

		code = code:gsub("%->", GLYPHS.arrow_right)
		code = code:gsub("%*", STAR_GUARD):gsub("_", UNDERSCORE_GUARD):gsub(">", GREATER_GUARD)
		return Str.rich_text(glyph and (glyph .. " " .. code) or code, { color = colors.code })
	end)

	text = text:gsub("%->", GLYPHS.arrow_right):gsub(">", GLYPHS.caret)
	text = text:gsub("%*%*(%S[^*]*)%*%*", function(strong)
		return Str.rich_text(strong, { color = colors.strong })
	end)
	text = text:gsub("%*(%S[^*]*)%*", emphasised)

	text = text:gsub("%f[%w_]_(%S.-)_%f[^%w_]", emphasised)
	return (text:gsub(STAR_GUARD, "*"):gsub(UNDERSCORE_GUARD, "_"):gsub(GREATER_GUARD, ">"))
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
---@return HelpMarkdownBlock[]
function Markdown.parse(text, colors)
	local blocks = {}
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
				open_table = { kind = "table", rows = {}, aligns = {} }
				blocks[#blocks + 1] = open_table
				open_block = nil
				item_indents, item_numbers = {}, {}
			end

			if not is_table_divider(cells) then
				for column_index, cell in ipairs(cells) do
					cells[column_index] = inline(cell, colors)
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

			open_block = { kind = "item", content = inline(item, colors), depth = depth, number = number }
			blocks[#blocks + 1] = open_block
		elseif open_block then
			open_block.content = open_block.content .. " " .. inline(line, colors)
		else
			open_block = { kind = "paragraph", content = inline(line, colors) }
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

			local file = target
				and target:gsub("%%(%x%x)", function(hex)
					return string.char(tonumber(hex, 16))
				end)

			entries[#entries + 1] = { title = title or item, depth = depth, file = file or nil }
		end
	end

	return entries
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

		if line and TextMetrics.measure(ui_renderer, Str.strip_rich_text(candidate), false, font_size) > max_w then
			lines[#lines + 1] = open_tag and (line .. RESET) or line
			line = open_tag and (open_tag .. word) or word
		else
			line = candidate
		end

		local last_tag = word:match(".*({#[^}]*})")

		if last_tag then
			open_tag = last_tag ~= RESET and last_tag or nil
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
	for _, cells in ipairs(block.rows) do
		for column_index, cell in ipairs(cells) do
			local cell_w = math.ceil(TextMetrics.measure(ui_renderer, Str.strip_rich_text(cell), false, font_size))
			widths[column_index] = math.max(widths[column_index] or 0, cell_w)
		end
	end

	local total = 0
	for _, width in ipairs(widths) do
		total = total + width
	end
	local available = max_w - TABLE_COLUMN_GAP * (#widths - 1)

	local spare_each = total < available and (available - total) / #widths or 0
	local scale = total > available and available / total or 1

	local columns = {}
	local x = 0
	for column_index, width in ipairs(widths) do
		local column_w = math.floor(width * scale + spare_each)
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

			if rows[#rows] and rows[#rows].kind ~= "blank" then
				rows[#rows + 1] = { kind = "blank" }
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

			for _ = 1, HEADING_ROWS do
				rows[#rows + 1] = { kind = "blank" }
			end
		elseif block.kind == "paragraph" or block.kind == "item" then
			local is_item = block.kind == "item"

			local bullet_indent = is_item and ITEM_INDENT * block.depth or nil
			local indent = is_item and (bullet_indent + (block.number and NUMBER_INDENT or ITEM_INDENT)) or 0

			for line_index, line in ipairs(wrap_rich(ui_renderer, block.content, max_w - indent, font_size)) do
				local is_first = is_item and line_index == 1
				rows[#rows + 1] = {
					kind = "text",
					content = line,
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
					for column_index = 1, #columns do
						line_cells[column_index] = wrapped[column_index][line_index] or ""
					end
					rows[#rows + 1] = {
						kind = "table",
						cells = line_cells,
						columns = columns,
						header = block.header and row_index == 1,
						rule = line_index == line_count,
						block = row_index == 1 and line_index == 1 and block or nil,
					}
				end
			end
		else
			rows[#rows + 1] = { kind = block.kind, content = block.content, block = block }
		end
	end

	return rows
end

mod.hud_studio_help_markdown = Markdown

return Markdown
