
local mod = get_mod("hud_studio")

if mod.hud_studio_help_panel_component then
	return mod.hud_studio_help_panel_component
end

local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local IdeRichText = mod:core(mod.hud_studio_ide_rich_text_component, "hud/editor/elements/ide/ide_rich_text")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local Link = mod:core(mod.hud_studio_link_component, "hud/editor/elements/link/link")

local plt = mod.dl.component_color.new(C.COLOR.CTRL_BG, C.COLOR.CTRL_TEXT)

local COLOR = {
	BG = { 255, 20, 20, 22 },
	HR = { 255, 120, 120, 120 },
	TABLE_RULE = { 255, 78, 78, 78 },
	HEADER_BG = { 255, 36, 36, 40 },
	HEADER_BG_ACTIVE = { 255, 30, 30, 30 },
	TEXT = { 205, 250, 250, 255 },
	CODE_BG = C.COLOR.IDE_BG,
	CODE_BG_HOVER = { 255, 50, 55, 64 },
	ITEM_ACTIVE = { 255, 35, 35, 35 },
	ITEM_ACTIVE_HOVER = { 255, 35, 35, 35 },

	HIT = { 40, 255, 196, 110 },
	SNIPPET = plt.text:darken(0.2),
	WHITE = { 255, 255, 255, 255 },
	CONTENT_SCROLLBAR = { 255, 78, 78, 78 },
}

local FONT, FONT_BOLD = TextMetrics.FONT, TextMetrics.FONT_BOLD
local FONT_MEDIUM = mod.dl.fonts.fonts("proxima_nova_medium")
local TEXT_SIZE = TextMetrics.CONTROL_FONT_SIZE - 1

local HEADING_SIZES = { 22, 16, 14 }
local BULLET = "•"
local CODE_PAD = 6

local TABLE_BOX_SLACK = 8

local TREE_INDENT = 16

---@return ButtonTextStyles
local item_text = function(color, pad_x)
	return {
		neutral = {
			align = "left",
			size = 13,
			pad = { h = pad_x or 8, v = 0 },
			font = FONT_MEDIUM,
			color = color or plt.text.neutral,
		},
		hover = {
			font = FONT_BOLD,
		},
	}
end

local TRANSPARENT = { 0, 0, 0, 0 }

local BACKING_STYLE_ACTIVE = {
	neutral = { color = { 255, 26, 26, 29 } },
	hover = { color = { 255, 26, 26, 29 } },
	active = { color = { 255, 26, 26, 29 } },
}
local BACKING_STYLE = {
	neutral = {
		color = TRANSPARENT,
	},
	hover = { color = TRANSPARENT },
	active = {
		color = TRANSPARENT,
	},
}

---@type ButtonStyles
local ITEM_STYLES = {
	text = item_text(plt.text:darken(0.05)),
	backing = BACKING_STYLE,
}
---@type ButtonStyles
local ITEM_STYLES_SELECTED = {
	text = item_text(plt.text.neutral),
	backing = BACKING_STYLE_ACTIVE,
}
---@type ButtonStyles
local FOLDER_STYLES = {
	text = item_text(plt.text:darken(0.05), 24),
	backing = BACKING_STYLE,
}

---@type HelpPanelCtx
local _ctx

local HEADER_OPTS = { close = {}, color = COLOR.HEADER_BG, color_active = COLOR.HEADER_BG_ACTIVE }

local SEARCH_FILL = BACKING_STYLE_ACTIVE.neutral
local SEARCH_BORDER = { color = COLOR.HEADER_BG }
local SEARCH_BACKING = { neutral = SEARCH_FILL, hover = SEARCH_FILL, active = SEARCH_FILL }
local SEARCH_OPTS = {
	placeholder = mod:localize("search_placeholder"),
	styles = { backing = SEARCH_BACKING, outline = { neutral = false, hover = SEARCH_BORDER, active = SEARCH_BORDER } },
}
local SEARCH_CLEAR_OPTS = {
	styles = { backing = SEARCH_BACKING, outline = { neutral = false, hover = SEARCH_BORDER, active = SEARCH_BORDER } },
	tooltip = { id = "search_clear_tooltip" },
	on_mousedown = function()
		TextEdit.commit_if(_ctx.search_ctrl.token)
		_ctx.search_ctrl.set("")
	end,
}

local RESULT_HOVER = { color = { 255, 36, 36, 41 } }
---@type ButtonStyles
local RESULT_STYLES = {
	backing = {
		neutral = { color = TRANSPARENT },
		hover = RESULT_HOVER,
		active = RESULT_HOVER,
	},
}

---@type HelpItemButton[]
local _result_buttons = {}

---@param index integer
---@return HelpItemButton
local function result_button(index)
	local button = _result_buttons[index]
	if not button then
		button = {
			id = "help_result_" .. index,
			opts = {
				styles = RESULT_STYLES,
				on_mousedown = function()
					_ctx.on_pick(index)
				end,
			},
		}
		_result_buttons[index] = button
	end
	return button
end

---@class HelpItemButton
---@field id string
---@field opts ButtonOpts

---@type ButtonStyles
local CODE_STYLES = {
	text = {
		neutral = {},
	},
	backing = {
		neutral = { color = COLOR.CODE_BG },
		hover = { color = COLOR.CODE_BG_HOVER },
		active = { color = COLOR.CODE_BG_HOVER },
	},
}

---@class HelpCodeButton: HelpItemButton
---@field rows HelpMarkdownRow[]
---@field first integer  the run's first row in `rows`

---@type table<integer, HelpCodeButton>
local _code_buttons = {}

---@param first integer
---@return HelpCodeButton
local function code_button(first)
	local button = _code_buttons[first]
	if not button then
		button = {
			id = "help_code_" .. first,
			first = first,
			opts = {
				shape = "square",
				styles = CODE_STYLES,
				tooltip = { id = "help_code_copy_tooltip" },
				on_mousedown = function()
					local rows, lines = button.rows, {}
					local index = button.first
					while rows[index] and rows[index].kind == "code" do
						lines[#lines + 1] = rows[index].content
						index = index + 1
					end
					mod.dl.clipboard.copy(table.concat(lines, "\n"), "generic")
				end,
			},
		}
		_code_buttons[first] = button
	end
	return button
end

---@type HelpItemButton[]
local _item_buttons = {}

---@param index integer
---@return HelpItemButton
local function item_button(index)
	local button = _item_buttons[index]
	if not button then
		button = {
			id = "help_article_" .. index,
			opts = {
				shape = "round",
				on_mousedown = function()
					_ctx.on_press(index)
				end,
			},
		}
		_item_buttons[index] = button
	end
	return button
end

---@type LinkOpts
local LINK_OPTS = {}
local _link_count = 0

---@param d Draw
---@param spans HelpLinkSpan[]
---@param text_x number
---@param y number
---@param z number
---@param row_h number
local function draw_links(d, spans, text_x, y, z, row_h)
	for index = 1, #spans do
		local span = spans[index]
		if not span.id then
			_link_count = _link_count + 1
			span.id = "help_link_" .. _link_count
		end
		LINK_OPTS.missing = span.missing
		Link.draw(d, span.id, text_x + span.x - 2, y + 2, z, span.w + 4, row_h - 4, "", span.target, LINK_OPTS)
	end
end

---@param d Draw
---@param runs HelpTextRun[]
---@param text_x number
---@param y number
---@param z number
---@param w number  from text_x to the box's right edge
---@param row_h number
---@param color argb_table
local function draw_runs(d, runs, text_x, y, z, w, row_h, color)
	for index = 1, #runs do
		local run = runs[index]
		d:text_left(
			run.text,
			TEXT_SIZE,
			text_x + run.x,
			y,
			z,
			w - run.x,
			row_h,
			run.bold and COLOR.WHITE or color,
			run.bold and FONT_BOLD or FONT
		)
	end
end

local HelpPanel = {}

HelpPanel.TEXT_SIZE = TEXT_SIZE

function HelpPanel.draw(d, panel, z, lay, dragging, ctx)
	PanelBody.draw(d, panel, lay.frame.h, z, { color = COLOR.BG })

	_ctx = ctx
	LINK_OPTS.on_follow = ctx.on_follow

	HEADER_OPTS.close.on_close_panel = ctx.on_close_panel
	PanelHeader.draw(d, panel, z, dragging, HEADER_OPTS)

	local body_z = z + 1

	local text_z = z + 3
	local body, body_backing = lay.body, lay.body_backing

	Scroll.claim(d, ctx.scroll_view, lay.frame.x, lay.frame.y, lay.frame.w, lay.frame.h, body_z)
	if lay.tree_max_scroll > 0 then
		local tree = lay.tree
		Scroll.claim(d, ctx.tree_view, tree.x, tree.y, tree.w, tree.h, body_z)
	end

	local search_box = lay.search
	SEARCH_OPTS.id = ctx.search_ctrl.token
	if TextInput.draw(d, ctx.search_ctrl, search_box, ctx.search_focused, body_z, SEARCH_OPTS) then
		ctx.on_press_search(search_box)
	end
	local clear_box = lay.search_clear
	Button.draw(
		d,
		"help_search_clear",
		clear_box.x,
		clear_box.y,
		body_z,
		clear_box.w,
		clear_box.h,
		"X",
		SEARCH_CLEAR_OPTS
	)

	local results = ctx.results
	if results then
		d:rect_rounded(
			body_backing.x,
			body_backing.y,
			body_z,
			body_backing.w,
			body_backing.h,
			ITEM_STYLES_SELECTED.backing.active.color
		)

		local row_h = lay.row_h
		local result_h = row_h * lay.result_rows

		if #results == 0 then
			d:text_left(
				mod:localize("help_search_no_results"),
				TEXT_SIZE,
				body.x,
				body.y,
				text_z,
				body.w,
				row_h,
				COLOR.SNIPPET,
				FONT
			)
		end

		for index = 1, #results do
			local result = results[index]
			local y = body.y + (index - 1) * result_h
			local button = result_button(index)
			Button.draw(d, button.id, body_backing.x, y, body_z + 1, body_backing.w, result_h, "", button.opts)
			d:text_left(result.path, TEXT_SIZE, body.x, y, text_z, body.w, row_h, C.COLOR.TITLE_TEXT, FONT_BOLD)
			if result.snippet then
				d:text_left(
					result.snippet,
					TEXT_SIZE,
					body.x,
					y + row_h - 4,
					text_z,
					body.w,
					row_h,
					COLOR.SNIPPET,
					FONT
				)
			end
		end
	elseif #ctx.entries > 0 then
		local rows = lay.rows
		local row_h = lay.row_h
		local visible_rows = lay.visible_rows
		local scroll_row = ctx.scroll_view.scroll or 0

		d:rect_rounded(
			body_backing.x,
			body_backing.y,
			body_z,
			body_backing.w,
			body_backing.h,
			ITEM_STYLES_SELECTED.backing.active.color
		)

		local body_bottom = body.y + visible_rows * row_h
		local y = body.y
		for row_index = scroll_row + 1, #rows do
			local row = rows[row_index]
			local this_h = row_h * (row.h or 1)
			if y + this_h > body_bottom then
				break
			end

			if ctx.hit_first and row_index >= ctx.hit_first and row_index <= ctx.hit_last then

				d:rect_rounded(body_backing.x, y, body_z + 1, body_backing.w, this_h, COLOR.HIT)
			end

			if row.kind == "heading" then

				if y + row_h * row.rows <= body_bottom then
					local size = HEADING_SIZES[row.level] or HEADING_SIZES[#HEADING_SIZES]
					local offset_y = row.level > 1 and -4 or 0
					d:text_left(
						row.content,
						size,
						body.x,
						y + offset_y,
						text_z,
						body.w,
						row_h * row.rows,
						C.COLOR.TITLE_TEXT,
						FONT_BOLD
					)

					if row.level == 1 then
						d:rect(body.x, y + row_h * row.rows, text_z, body.w, 1, COLOR.HR)
					elseif row.level == 2 then

						local hr_inset = TextMetrics.measure(d.ui_renderer, row.content, false, size) + 14
						local hr_y = y + ((row_h * row.rows) / 2) + offset_y
						d:rect(body.x + hr_inset, hr_y, text_z, body.w - hr_inset, 1, COLOR.HR)
					end
				end
			elseif row.kind == "text" then
				local indent = row.indent
				if row.bullet then

					local marker = row.marker or BULLET
					d:text_left(
						marker,
						TEXT_SIZE,
						body.x + row.bullet_indent,
						y,
						text_z,
						body.w,
						row_h,
						COLOR.TEXT,
						FONT
					)
				end
				if row.links then
					draw_links(d, row.links, body.x + indent, y, body_z + 1, row_h)
				end
				if row.runs then
					draw_runs(d, row.runs, body.x + indent, y, text_z, body.w - indent, row_h, COLOR.TEXT)
				else
					d:text_left(
						row.content,
						TEXT_SIZE,
						body.x + indent,
						y,
						text_z,
						body.w - indent,
						row_h,
						COLOR.TEXT,
						FONT
					)
				end
			elseif row.kind == "table" then
				local columns = row.columns
				local color = row.header and C.COLOR.TITLE_TEXT or COLOR.TEXT

				for column_index = 1, #columns do
					local column, cell = columns[column_index], row.cells[column_index]
					if cell ~= "" then

						local x = body.x + column.x
						local box_w = column.w + TABLE_BOX_SLACK
						local spans = row.cell_links and row.cell_links[column_index]
						local runs = row.cell_runs and row.cell_runs[column_index]

						local text_x = x
						if spans or runs then
							local text_w = row.cell_widths[column_index]
							text_x = column.align == "right" and (x - TABLE_BOX_SLACK + box_w - text_w)
								or column.align == "center" and (x - TABLE_BOX_SLACK / 2 + (box_w - text_w) / 2)
								or x
						end
						if spans then
							draw_links(d, spans, text_x, y, body_z + 1, row_h)
						end
						if runs then

							draw_runs(d, runs, text_x, y, text_z, x + box_w - text_x, row_h, color)
						elseif column.align == "right" then
							d:text_right(cell, TEXT_SIZE, x - TABLE_BOX_SLACK, y, text_z, box_w, row_h, color, FONT)
						elseif column.align == "center" then
							d:text_center(
								cell,
								TEXT_SIZE,
								x - TABLE_BOX_SLACK / 2,
								y,
								text_z,
								box_w,
								row_h,
								color,
								FONT
							)
						else
							d:text_left(cell, TEXT_SIZE, x, y, text_z, box_w, row_h, color, FONT)
						end
					end
				end

				if row.rule then
					local last_column = columns[#columns]
					local rule_w = last_column.x + last_column.w
					d:rect(body.x, y + row_h - 1, text_z, rule_w, 1, row.header and COLOR.HR or COLOR.TABLE_RULE)
				end
			elseif row.kind == "code" then

				if row_index == scroll_row + 1 or rows[row_index - 1].kind ~= "code" then
					local first = row_index
					while rows[first - 1] and rows[first - 1].kind == "code" do
						first = first - 1
					end
					local last = row_index
					while rows[last + 1] and rows[last + 1].kind == "code" do
						last = last + 1
					end
					local button = code_button(first)
					button.rows = rows

					local run_h = math.min((last - row_index + 1) * row_h, body_bottom - y)
					Button.draw(d, button.id, body_backing.x, y, body_z + 1, body_backing.w - 8, run_h, "", button.opts)
				end

				local code_w = body.w - CODE_PAD * 2
				local code = TextMetrics.ellipsize(d.ui_renderer, row.content, code_w, TEXT_SIZE)

				d:text_left(
					IdeRichText.format_string(code),
					TEXT_SIZE,
					body.x + CODE_PAD,
					y,
					text_z,
					body.w,
					row_h,
					COLOR.TEXT,
					FONT
				)
			end

			y = y + this_h
		end

		if lay.max_scroll > 0 then
			local sb = lay.scrollbar
			Scroll.draw_bar(
				d,
				sb.x,
				sb.y,
				sb.w,
				sb.h,
				body_z + 5,
				text_z,
				visible_rows,
				#rows,
				scroll_row,
				lay.max_scroll,
				24,
				COLOR.CONTENT_SCROLLBAR,
				TRANSPARENT
			)
		end
	end

	for index = 1, #lay.items do
		local r = lay.items[index]
		local entry_index = lay.tree_scroll + index
		local entry = ctx.entries[entry_index]
		local button = item_button(entry_index)
		local inset = entry.depth * TREE_INDENT
		if entry.file then
			button.opts.styles = ctx.selected == entry and ITEM_STYLES_SELECTED or ITEM_STYLES
		else
			button.opts.styles = FOLDER_STYLES
			d:caret(r.x + inset, r.y + (r.h - 7) / 2 - 8, text_z, not entry.collapsed)
		end
		Button.draw(d, button.id, r.x + inset, r.y, body_z, r.w - inset, r.h, entry.title, button.opts)
	end
end

mod.hud_studio_help_panel_component = HelpPanel

return HelpPanel
