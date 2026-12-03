
local mod = get_mod("hud_studio")

if mod.hud_studio_blocks_panel_component then
	return mod.hud_studio_blocks_panel_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local PanelToolbar =
	mod:core(mod.hud_studio_panel_toolbar_component, "hud/editor/elements/blocks_panel/blocks_panel_toolbar")
local PanelTopToolbar =
	mod:core(mod.hud_studio_panel_top_toolbar_component, "hud/editor/elements/blocks_panel/blocks_panel_top_toolbar")
local BlocksSideToolbar =
	mod:core(mod.hud_studio_blocks_side_toolbar_component, "hud/editor/elements/blocks_panel/blocks_panel_side_toolbar")
local Row = mod:core(mod.hud_studio_row_component, "hud/editor/elements/row/row")
local Session = mod:core(mod.hud_studio_session, "document/session")
local NodeGroups = mod:core(mod.hud_studio_node_groups, "document/node_groups")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local BlockRow = mod:core(mod.hud_studio_block_row_component, "hud/editor/elements/row/block_row")
local NodeRow = mod:core(mod.hud_studio_node_row_component, "hud/editor/elements/row/node_row")
local FolderRow = mod:core(mod.hud_studio_folder_row_component, "hud/editor/elements/row/folder_row")
local BlankFolderRow = mod:core(mod.hud_studio_blank_folder_row_component, "hud/editor/elements/row/blank_folder_row")
local DeletedRow = mod:core(mod.hud_studio_deleted_row_component, "hud/editor/elements/row/deleted_row")
local FeatureNotice =
	mod:core(mod.hud_studio_property_feature_notice, "hud/editor/elements/property_panel/feature_notice")

local MIN_ROWS = 4

local SCREEN_MARGIN = 8

local MIN_VISIBLE_CAP = 5
local EMPTY = {}

---@type BlockRowState
local BLOCK_ROW_STATE = {}
---@type NodeRowState
local NODE_ROW_STATE = {}

local BADGE_IDS = setmetatable({}, { __mode = "k" })
local LOCK_IDS = setmetatable({}, { __mode = "k" }) 
local SCROLLBAR_W = 3
local FADED_ALPHA = 0.25 
local FADED_SELECTED_ALPHA = 0.75

local PANEL_BG = { 255, 62, 62, 62 }
local PANEL_HEADING_BG = { 255, 44, 44, 44 }
local PANEL_GRADIENT = { 255, 58, 58, 58 }

---@param block Block|BlockData|nil
---@param node Node|nil
---@return string?
local function row_error(block, node)
	if not (block and block.row_error) then
		return nil
	end
	return block:row_error(node)
end

local BlocksPanel = {}

BlocksPanel.ROWS_TOP = PanelHeader.TITLE_H + PanelTopToolbar.HEIGHT
BlocksPanel.TOP_TOOLBAR_TOP = PanelHeader.TITLE_H

---@class TreeFolders
---@field order string[]                            folders in tree order (Session.folder_order)
---@field trash string                              the trash folder's name
---@field collapsed fun(name: string): boolean      true = the folder's member rows are folded away
---@field bin_open fun(block: Block): boolean       true = the block's deleted-node bin is unfolded

---@param blocks Block[]
---@param is_collapsed fun(block: Block): boolean|nil
---@param folders TreeFolders|nil
---@return TreeRow[]
function BlocksPanel.build_rows(blocks, is_collapsed, folders)
	local rows = {}
	local bin_open = folders and folders.bin_open

	local folder_collapsed = folders and folders.collapsed
	local function collapsed_folder(name)
		return folder_collapsed ~= nil and folder_collapsed(name) == true
	end

	local members, root = {}, {}
	for bi = #blocks, 1, -1 do
		local folder = Session.folder_of(blocks[bi])
		if folder then
			local run = members[folder]
			if not run then
				run = {}
				members[folder] = run
			end
			run[#run + 1] = bi
		else
			root[#root + 1] = bi
		end
	end

	local function emit_block(bi, depth, last)
		local block = blocks[bi]
		rows[#rows + 1] = { kind = "block", bi = bi, depth = depth, last = last }
		if is_collapsed and is_collapsed(block) then
			return
		end
		local nodes = block.nodes or {}
		local trunks = depth > 0 and { not last } or nil
		for ni = #nodes, 1, -1 do
			rows[#rows + 1] = { kind = "node", bi = bi, ni = ni, depth = depth + 1, trunks = trunks }
		end

		local bin = block.deleted_nodes
		if bin and #bin > 0 then
			rows[#rows + 1] = { kind = "bin", bi = bi, depth = depth + 1, trunks = trunks }
			if bin_open and bin_open(block) then

				local del_trunks = depth > 0 and { not last, false } or { false }
				for di = 1, #bin do
					rows[#rows + 1] = {
						kind = "delnode",
						bi = bi,
						di = di,
						depth = depth + 2,
						trunks = del_trunks,
						last = di == #bin,
					}
				end
			end
		end
	end

	local function emit_folder(name)
		local run = members[name]

		local is_mod = run ~= nil and not Session.is_trash_folder(name) and Session.is_group_member(blocks[run[1]])
		rows[#rows + 1] = { kind = "folder", folder = name, is_mod = is_mod }
		if collapsed_folder(name) then
			return 
		end
		local count = run and #run or 0
		for k = 1, count do
			emit_block(run[k], 1, k == #run)
		end

		rows[#rows + 1] = { kind = "slot", folder = name, empty = count == 0 }
	end

	local order = (folders and folders.order) or nil
	for i = 1, (order and #order or 0) do
		emit_folder(order[i])
	end
	for k = 1, #root do
		emit_block(root[k], 0, false)
	end

	if order and #order > 0 then
		rows[#rows + 1] = { kind = "slot", folder = nil, root = true }
	end

	for _ = #rows + 1, MIN_ROWS do
		rows[#rows + 1] = { kind = "pad" }
	end

	local trash = folders and folders.trash
	if trash then
		emit_folder(trash)
	end
	return rows
end

---@param panel table
---@return integer
function BlocksPanel.max_visible(panel)
	local _, screen_h = HudScale.screen()
	local room = screen_h - SCREEN_MARGIN - panel.y - BlocksPanel.ROWS_TOP - PanelToolbar.HEIGHT
	return math.max(MIN_VISIBLE_CAP, math.floor(room / Row.ROW_H))
end

---@param panel table
---@param row_count integer
---@return integer
function BlocksPanel.visible_rows(panel, row_count)
	return math.max(1, math.min(row_count, BlocksPanel.max_visible(panel)))
end

---@param panel table
---@param row_count integer
---@return integer
function BlocksPanel.max_scroll(panel, row_count)
	return Scroll.max(row_count, BlocksPanel.max_visible(panel))
end

---@param panel table
---@param row_count integer
---@return number
function BlocksPanel.height(panel, row_count)
	return BlocksPanel.ROWS_TOP + BlocksPanel.visible_rows(panel, row_count) * Row.ROW_H + PanelToolbar.HEIGHT
end

local ROW_IDS = {}
local function row_id(i)
	local id = ROW_IDS[i]
	if not id then
		id = "blocks_row/" .. i
		ROW_IDS[i] = id
	end
	return id
end

local CARET_IDS = {}
local function caret_id(i)
	local id = CARET_IDS[i]
	if not id then
		id = "blocks_caret/" .. i
		CARET_IDS[i] = id
	end
	return id
end

local mod_name = mod.blocks_panel_mod_headline
local HEADING_FONT = mod.dl.fonts.validated("mono_tide_bold")

---@class BlocksPanelCtx
---@field rows TreeRow[]
---@field blocks Block[]
---@field dt_canvas_open boolean|nil  the Darktide Canvas panel is showing
---@field sel_folder string|nil       the selected folder's name
---@field sel_block integer|nil
---@field sel_node integer|nil
---@field in_selection fun(bi: integer, ni: integer|nil): boolean
---@field no_hover boolean            a drag is in progress
---@field scroll_view table           the tree: { scroll, accum }
---@field rename_row integer|nil      the flat row being renamed (its label is suppressed)
---@field hide_hidden boolean         hidden blocks are kept off the editor canvas
---@field show_raw_row_names boolean
---@field all_collapsed boolean
---@field script_errors boolean
---@field is_hidden fun(block: Block): boolean
---@field is_collapsed fun(block: Block): boolean
---@field is_folder_collapsed fun(name: string): boolean
---@field is_bin_open fun(block: Block): boolean
---@field on_toggle_dt_canvas fun()
---@field on_toggle_folder fun(name: string, next_on: boolean)
---@field on_toggle_visible fun(bi: integer, ni: integer|nil, next_on: boolean)  fixed visibility
---@field on_set_visible_state fun(bi: integer, ni: integer|nil, state: string)  the eye override
---@field on_ungroup_nodes fun(bi: integer, ni: integer)  a node group's chain badge
---@field on_unlock fun(bi: integer, ni: integer|nil)  a locked node's padlock, or (ni nil) a locked block's
---@field on_tag_press fun(tag: table, slot: Rect)  a row's glyph tag (Row.draw's `tag`)
---@field on_copy fun()
---@field on_delete fun()
---@field on_add_folder fun()
---@field on_add_block fun()
---@field on_add_node fun(bi: integer, node_type: string)
---@field on_toggle_grid fun()
---@field on_collapse_all fun()
---@field on_open_ide fun()
---@field on_open_library fun()
---@field on_open_help fun()
---@field on_open_profiler fun()
---@field profile_label string
---@field on_open_profiles fun(x: number, y: number)
---@field on_hide_hidden fun(on: boolean)
---@field on_toggle_raw_row_names fun(on: boolean)
---@field on_open_import_export fun()

---@param d Draw
---@param panel table
---@param z number
---@param height number     from BlocksPanel.height
---@param dragging boolean  this panel is being title-dragged
---@param ctx BlocksPanelCtx
---@return integer|nil hover_row
---@return integer|nil pressed_row
---@return integer|nil pressed_caret
function BlocksPanel.draw(d, panel, z, height, dragging, ctx)
	PanelBody.draw(d, panel, height, z, { color = PANEL_BG })

	d:gradient(panel.x, panel.y + PanelTopToolbar.HEIGHT + PanelHeader.TITLE_H, z, panel.w, 30, "down", PANEL_GRADIENT)

	PanelHeader.draw(d, panel, z, dragging, {
		color = PANEL_HEADING_BG,
		title_right = mod_name,
		title_right_color = C.COLOR.NOTE_TEXT,
		title_right_font = HEADING_FONT,
	})

	local body_z = z + 1
	local x, y, panel_w = panel.x, panel.y, panel.w
	local rows = ctx.rows
	local count = #rows
	local scroll = ctx.scroll_view.scroll or 0
	local visible = BlocksPanel.visible_rows(panel, count)
	local top = y + BlocksPanel.ROWS_TOP
	local max_scroll = BlocksPanel.max_scroll(panel, count)

	local w = max_scroll > 0 and panel_w - SCROLLBAR_W - 1 or panel_w

	Scroll.claim(d, ctx.scroll_view, x, top, panel_w, visible * Row.ROW_H, body_z)

	PanelTopToolbar.draw(d, panel, body_z, y + BlocksPanel.TOP_TOOLBAR_TOP, {
		all_collapsed = ctx.all_collapsed,
		on_collapse_all = ctx.on_collapse_all,
		on_open_library = ctx.on_open_library,
		on_open_help = ctx.on_open_help,
		on_open_profiler = ctx.on_open_profiler,
		profile_label = ctx.profile_label,
		on_open_profiles = ctx.on_open_profiles,
		hide_hidden = ctx.hide_hidden,
		on_hide_hidden = ctx.on_hide_hidden,
	})

	BlocksSideToolbar.draw(d, panel, body_z - 5, y + BlocksPanel.TOP_TOOLBAR_TOP, ctx)

	local hover_row, pressed_row, pressed_caret = nil, nil, nil
	for vis = 1, visible do
		local idx = vis + scroll
		local r = rows[idx]
		if r then
			local ry = top + (vis - 1) * Row.ROW_H
			local block = ctx.blocks[r.bi]

			local row_hot, _, _, row_pressed = CursorState.test(d, row_id(vis), x, ry, w, Row.ROW_H, body_z)

			if r.kind == "folder" or (r.kind == "block" and block and not Session.is_mod_block(block)) then
				local caret_x, caret_y, caret_w, caret_h = Row.caret_rect(x, ry, (r.depth or 0) * Row.ROW_INDENT)
				local caret_hot, _, _, caret_pressed =
					CursorState.test(d, caret_id(vis), caret_x, caret_y, caret_w, caret_h, body_z + 1)
				row_hot = row_hot or caret_hot
				if caret_pressed then
					pressed_caret = idx
				end
			end
			local hovered = row_hot and not ctx.no_hover
			if hovered then
				hover_row = idx
			end
			if row_pressed then
				pressed_row = idx
			end

			local trashed = Session.is_trashed(block)
			local faded = trashed or r.kind == "bin" or r.kind == "delnode"
			if r.kind == "folder" then
				faded = not Session.is_trash_folder(r.folder) and not Session.folder_shown(r.folder)
			elseif not faded and block then
				faded = Session.folder_hidden(block)
				if not faded and (r.kind == "block" or r.kind == "node") then
					faded = Visibility.block_eye_state(block) == "off"
				end
				if not faded and r.kind == "node" then
					local node = block.nodes[r.ni]
					faded = node ~= nil and Visibility.node_eye_state(node) == "off"
				end
			end
			if faded then
				local selected
				if r.kind == "folder" then
					selected = ctx.sel_folder == r.folder
				elseif r.kind == "block" or r.kind == "node" then
					selected = (ctx.in_selection and ctx.in_selection(r.bi, r.ni))
						or (ctx.sel_block == r.bi and ctx.sel_node == r.ni)
				end
				d:set_alpha(selected and FADED_SELECTED_ALPHA or FADED_ALPHA)
			else
				d:set_alpha(1)
			end

			if r.kind == "folder" then

				local folder = r.folder
				FolderRow.draw(
					d,
					folder,
					x,
					ry,
					w,
					body_z,
					ctx.sel_folder == folder,
					hovered,
					ctx.on_toggle_folder and function(next_on)
						ctx.on_toggle_folder(folder, next_on)
					end,
					ctx.is_folder_collapsed and ctx.is_folder_collapsed(folder),
					ctx.rename_row == idx,
					r.is_mod,
					ctx.on_tag_press
				)
			elseif r.kind == "slot" or r.kind == "pad" then

				BlankFolderRow.draw(d, x, ry, w, body_z, r.empty and not r.root)
			elseif r.kind == "bin" then
				DeletedRow.draw_header(
					d,
					#((block and block.deleted_nodes) or EMPTY),
					x,
					ry,
					w,
					body_z,
					hovered,
					not (ctx.is_bin_open and ctx.is_bin_open(block)),
					(r.depth or 1) * Row.ROW_INDENT,
					r.trunks
				)
			elseif r.kind == "delnode" then
				local deleted = block and block.deleted_nodes and block.deleted_nodes[r.di]
				if deleted then
					DeletedRow.draw_node(
						d,
						deleted,
						x,
						ry,
						w,
						body_z,
						hovered,
						r.last == true,
						(r.depth or 2) * Row.ROW_INDENT,
						r.trunks,
						trashed
					)
				end
			elseif r.kind == "block" then
				local selected = ctx.in_selection and ctx.in_selection(r.bi, nil)
					or (ctx.sel_block == r.bi and ctx.sel_node == nil)
				if block then
					local bi = r.bi
					local on_toggle = ctx.on_toggle_visible
						and function(next_on)
							ctx.on_toggle_visible(bi, nil, next_on)
						end
					local on_set_state = ctx.on_set_visible_state
						and function(state)
							ctx.on_set_visible_state(bi, nil, state)
						end
					local state = BLOCK_ROW_STATE
					state.selected = selected
					state.hovered = hovered
					state.on_toggle = on_toggle
					state.on_set_state = on_set_state
					state.collapsed = ctx.is_collapsed and ctx.is_collapsed(block)
					state.editing = ctx.rename_row == idx
					state.script_error = row_error(block, nil)
					state.hide_hidden = ctx.hide_hidden
					state.show_raw = ctx.show_raw_row_names

					state.is_hidden = ctx.is_hidden ~= nil and ctx.is_hidden(block) or false
					state.indent = (r.depth or 0) * Row.ROW_INDENT
					state.last = r.last
					state.trashed = trashed
					if block.locked then
						LOCK_IDS[block] = LOCK_IDS[block] or {}
					end
					state.on_unlock = ctx.on_unlock
					state.lock_id = LOCK_IDS[block]
					state.block_index = bi
					state.on_tag_press = ctx.on_tag_press
					BlockRow.draw(d, block, x, ry, w, body_z, state)
				end
			else

				local selected = ctx.in_selection and ctx.in_selection(r.bi, r.ni)
					or (ctx.sel_block == r.bi and ctx.sel_node == r.ni)
				local node = block and block.nodes[r.ni]
				local next_r = rows[idx + 1]

				local next_kind = next_r and next_r.kind
				local is_last = next_kind ~= "node" and next_kind ~= "bin" and next_kind ~= "delnode"
				if node then
					local bi, ni = r.bi, r.ni
					local on_toggle = ctx.on_toggle_visible
						and function(next)
							ctx.on_toggle_visible(bi, ni, next)
						end
					local on_set_state = ctx.on_set_visible_state
						and function(state)
							ctx.on_set_visible_state(bi, ni, state)
						end
					local state = NODE_ROW_STATE
					state.selected = selected
					state.hovered = hovered
					state.last = is_last
					state.on_toggle = on_toggle
					state.on_set_state = on_set_state
					state.editing = ctx.rename_row == idx
					state.script_error = row_error(block, node)
					state.indent = (r.depth or 1) * Row.ROW_INDENT
					state.trunks = r.trunks

					local group_first, group_last = NodeGroups.run(block.nodes, ni)
					state.group_index = group_last and group_last - ni + 1 or nil
					state.group_count = group_last and group_last - group_first + 1 or nil

					local on_ungroup = nil
					if
						group_last
						and Row.is_badge_row(state.group_index, state.group_count)
						and not trashed
						and not Session.is_mod_block(block)
					then
						on_ungroup = ctx.on_ungroup_nodes
					end
					if on_ungroup then
						BADGE_IDS[node] = BADGE_IDS[node] or {}
					end
					state.on_ungroup = on_ungroup
					state.block_index = bi
					state.node_index = ni
					state.group_badge_id = on_ungroup and BADGE_IDS[node] or nil

					local on_unlock = nil
					if node.locked and not trashed and not Session.is_mod_block(block) then
						on_unlock = ctx.on_unlock
						LOCK_IDS[node] = LOCK_IDS[node] or {}
					end
					state.on_unlock = on_unlock
					state.lock_id = on_unlock and LOCK_IDS[node] or nil
					state.show_raw = ctx.show_raw_row_names
					state.trashed = trashed
					state.on_tag_press = ctx.on_tag_press
					NodeRow.draw(d, node, x, ry, w, body_z, state)
				end
			end
		end
	end
	d:set_alpha(1)

	if max_scroll > 0 then
		local sb_x = x + panel_w - SCROLLBAR_W
		Scroll.draw_bar(
			d,
			sb_x,
			top,
			SCROLLBAR_W,
			visible * Row.ROW_H,
			body_z,
			body_z + 3,
			visible,
			count,
			scroll,
			max_scroll,
			Row.ROW_H
		)
	end

	PanelToolbar.draw(d, panel, body_z, top + visible * Row.ROW_H, {
		selected_block = ctx.sel_block,
		on_add_folder = ctx.on_add_folder,
		on_add_block = ctx.on_add_block,
		on_add_node = ctx.on_add_node,
		on_copy = ctx.on_copy,
		on_delete = ctx.on_delete,
	})

	FeatureNotice.draw(d, "blocks", panel, height, z)

	return hover_row, pressed_row, pressed_caret
end

mod.hud_studio_blocks_panel_component = BlocksPanel

return BlocksPanel
