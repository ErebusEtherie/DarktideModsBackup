---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_blocks_tree then
	return mod.hud_studio_blocks_tree
end

local Session = mod:core(mod.hud_studio_session, "document/session")
local NodeGroups = mod:core(mod.hud_studio_node_groups, "document/node_groups")
local Rebind = mod:core(mod.hud_studio_rebind, "document/rebind")
local WorkspaceFunctions = mod:core(mod.hud_studio_workspace_functions, "document/workspace_functions")
local BlocksPanel = mod:core(mod.hud_studio_blocks_panel_component, "hud/editor/elements/blocks_panel/blocks_panel")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local Row = mod:core(mod.hud_studio_row_component, "hud/editor/elements/row/row")
local Geometry = mod:core(mod.hud_studio_editor_geometry, "hud/editor/geometry")
local Block = mod:core(mod.hud_studio_block, "blocks/block")

local index_of = Geometry.index_of

local COLLAPSED_KEY = "__hs_collapsed_blocks"

local FOLDERS_COLLAPSED_KEY = "__hs_collapsed_folders"

local AUTOSCROLL_INTERVAL = 0.06

---@param block Block
---@param node Node
---@return number x, number y
local function node_screen_position(block, node)
	local zoom = Session.scale_of(block)
	local anchor_x, anchor_y = Block.scale_anchor_offset(block, zoom)
	local block_offset = block.offset or { 0, 0 }
	local node_offset = node.offset or { 0, 0 }
	return (block_offset[1] or 0) + anchor_x + (node_offset[1] or 0) * zoom,
		(block_offset[2] or 0) + anchor_y + (node_offset[2] or 0) * zoom
end

---@param block Block
---@param node Node
---@param screen_x number
---@param screen_y number
local function place_node_at_screen_position(block, node, screen_x, screen_y)
	local zoom = Session.scale_of(block)

	local anchor_x, anchor_y = Block.scale_anchor_offset(block, zoom)
	local block_offset = block.offset or { 0, 0 }
	node.offset = node.offset or { 0, 0 }
	node.offset[1] = math.floor((screen_x - (block_offset[1] or 0) - anchor_x) / zoom + 0.5)
	node.offset[2] = math.floor((screen_y - (block_offset[2] or 0) - anchor_y) / zoom + 0.5)
end

---@param key string
---@return table<string, boolean>
local function load_collapsed_names(key)
	local names = {}
	local stored = mod:get(key)
	if type(stored) ~= "string" then
		return names
	end
	for name in stored:gmatch("[^,]+") do
		names[name] = true
	end
	return names
end

---@class TreeRow
---@field kind "folder"|"slot"|"pad"|"block"|"node"|"bin"|"delnode"
---@field bi integer|nil          block index into Session.blocks()
---@field ni integer|nil          node index within that block (the real array index)
---@field di integer|nil          index into the block's deleted_nodes
---@field folder string|nil
---@field root boolean|nil        slot row: the root drop row
---@field empty boolean|nil       slot row: nothing sits in its folder / at root
---@field depth integer|nil       indent level
---@field last boolean|nil        block row: last block of its folder
---@field trunks table|nil        child row: which ancestor guide lines still run past it

---@class BlocksTree : ScrollView
---@field rows TreeRow[]                       flattened Blocks-tree rows, rebuilt per frame
---@field scroll integer                       rows scrolled off the top of the panel
---@field accum number                         fractional mouse-wheel accumulator for that scroll
---@field collapsed table<Block, boolean>      blocks whose node rows are folded (weak keys, by instance)
---@field collapsed_names table<string, true>  the same set as persisted: block name -> true
---@field collapsed_seeded table<Block, true>  blocks already seeded from collapsed_names (weak keys)
---@field collapsed_folders table<string, true> folded FOLDER rows, keyed by name
---@field open_bins table<Block, boolean>      blocks whose deleted-node bin is UNFOLDED (weak keys)
---@field hover_row integer|nil                row index under the cursor, or nil
---@field autoscroll_at number|nil             next time a held reorder drag steps the edge auto-scroll
---@field blocks_panel fun(): table            resolves the editor's Blocks panel
local BlocksTree = {}

---@param blocks_panel fun(): table  resolves the editor's live Blocks panel (for its y)
---@return BlocksTree
function BlocksTree.new(blocks_panel)
	---@type BlocksTree
	local tree = {}

	tree.blocks_panel = blocks_panel

	tree.rows = {}

	tree.scroll = 0
	tree.accum = 0

	tree.collapsed = setmetatable({}, { __mode = "k" })
	tree.collapsed_names = load_collapsed_names(COLLAPSED_KEY)
	tree.collapsed_seeded = setmetatable({}, { __mode = "k" })

	tree.collapsed_folders = load_collapsed_names(FOLDERS_COLLAPSED_KEY)

	tree.open_bins = setmetatable({}, { __mode = "k" })

	tree.hover_row = nil

	tree.autoscroll_at = nil

	return tree
end

function BlocksTree.seed_collapsed(tree)
	local blocks = Session.blocks()
	for i = 1, #blocks do
		local block = blocks[i]
		if not tree.collapsed_seeded[block] then
			tree.collapsed_seeded[block] = true
			if block.name and tree.collapsed_names[block.name] then
				tree.collapsed[block] = true
			end
		end
	end
end

---@param block Block|nil
---@return boolean
function BlocksTree.is_collapsed(tree, block)
	return tree.collapsed[block] == true or Session.is_mod_block(block)
end

---@return TreeRow[]
function BlocksTree.build_rows(tree)
	BlocksTree.seed_collapsed(tree)
	local collapsed_folders = tree.collapsed_folders
	local bins = tree.open_bins
	return BlocksPanel.build_rows(Session.blocks(), function(block)
		return BlocksTree.is_collapsed(tree, block)
	end, {
		order = Session.folder_order(),

		trash = Session.TRASH_FOLDER,
		collapsed = function(name)
			return collapsed_folders[name] == true
		end,

		bin_open = function(block)
			return bins[block] == true
		end,
	})
end

---@return TreeRow[]
function BlocksTree.rebuild(tree)
	tree.rows = BlocksTree.build_rows(tree)
	return tree.rows
end

---@return TreeRow[]
function BlocksTree.current_rows(tree)
	return tree.rows or BlocksTree.build_rows(tree)
end

---@param cy number  cursor y, design px
---@return number fpos      cursor position in flat rows
---@return TreeRow[] rows   this frame's row list
---@return number top       design-px y of the first visible row
function BlocksTree.row_pos(tree, cy)
	local panel = tree.blocks_panel()
	local top = panel.y + BlocksPanel.ROWS_TOP
	return (cy - top) / Row.ROW_H + (tree.scroll or 0), BlocksTree.current_rows(tree), top
end

---@param panel table      the Blocks panel box
---@param flat_row integer
---@return number
function BlocksTree.row_y(tree, panel, flat_row)
	local vis_idx = flat_row - (tree.scroll or 0)
	return panel.y + BlocksPanel.ROWS_TOP + (vis_idx - 1) * Row.ROW_H
end

---@param flat_row integer
---@return number
function BlocksTree.row_indent(tree, flat_row)
	local r = tree.rows and tree.rows[flat_row]
	return ((r and r.depth) or 0) * Row.ROW_INDENT
end

---@param selection SelectionState
---@return integer|nil
function BlocksTree.selected_row(tree, selection)
	local rows = tree.rows
	if not rows then
		return nil
	end
	local folder_name = selection.sel_folder and selection.sel_folder.name
	local found
	for i = 1, #rows do
		local row = rows[i]
		if row.kind == "folder" then
			if folder_name and row.folder == folder_name then
				return i
			end
		elseif row.bi == selection.sel_block and (row.kind == "block" or row.kind == "node") then
			if row.ni == selection.sel_node then
				return i
			elseif row.kind == "block" then
				found = i
			end
		end
	end
	return found
end

---@class RowSpan
---@field start integer
---@field stop integer

---@param kind "block"|"folder"
---@return table<any, RowSpan>
function BlocksTree.spans(tree, kind)
	local rows = BlocksTree.current_rows(tree)
	local spans = {}
	if kind == "block" then
		for i = 1, #rows do
			local bi = rows[i].bi
			if bi then
				local span = spans[bi]
				if span then
					span.stop = i
				else
					spans[bi] = { start = i, stop = i }
				end
			end
		end
		return spans
	end

	local current = nil
	for i = 1, #rows do
		local row = rows[i]
		if row.kind == "folder" then
			current = row.folder
			spans[current] = { start = i, stop = i }
		elseif row.kind == "slot" and row.root then

			current = nil
		elseif current and (row.kind == "slot" or row.depth ~= nil and row.depth > 0) then
			spans[current].stop = i
		elseif row.kind ~= "node" then
			current = nil 
		end
	end
	return spans
end

---@param span RowSpan|nil
---@return number|nil
function BlocksTree.midpoint(span)
	if not span then
		return nil
	end
	return ((span.start - 1) + span.stop) / 2
end

---@param folder string|nil
---@return integer|nil first, integer|nil last
local function run_bounds(folder)
	if folder then
		return Session.folder_bounds(folder)
	end
	local blocks, first, last = Session.blocks(), nil, nil
	for i = 1, #blocks do
		if Session.folder_of(blocks[i]) == nil then
			first = first or i
			last = i
		end
	end
	return first, last
end

---@param cy number  cursor y, design px
---@param node boolean  a node is being pasted
---@return { folder: string|nil, at: integer|nil, bi: integer|nil, ni: integer|nil }|nil
function BlocksTree.paste_target(tree, cy, node)
	local fpos, rows, top = BlocksTree.row_pos(tree, cy)

	if cy < top then
		return nil
	end
	local over = math.floor(fpos) + 1
	local row = rows[over]
	local upper = fpos - (over - 1) < 0.5
	local block = row and row.bi and Session.block_at(row.bi)

	if block then
		local target = { folder = Session.folder_of(block), at = row.bi + 1 }
		local next_row = rows[over + 1]
		local has_children = next_row ~= nil and next_row.bi == row.bi
		if row.kind == "block" and not upper and not has_children then
			target.at = row.bi
		end
		if node then
			target.bi = row.bi
			if row.kind == "node" then
				target.ni = upper and row.ni + 1 or row.ni
			elseif row.kind == "block" then
				target.ni = #block.nodes + 1
			else
				target.ni = 1 
			end
		end
		return target
	end

	local folder = row and (row.kind == "folder" or row.kind == "slot") and not row.root and row.folder or nil
	local first, last = run_bounds(folder)
	if row and row.kind == "folder" and not Session.is_trash_folder(folder) then
		return { folder = folder, at = last and last + 1 }
	end
	return { folder = folder, at = first }
end

---@param block Block|nil
---@return boolean
function BlocksTree.bin_open(tree, block)
	return block ~= nil and tree.open_bins[block] == true
end

---@param block Block|nil
function BlocksTree.toggle_bin_open(tree, block)
	if not block then
		return
	end
	tree.open_bins[block] = (not tree.open_bins[block]) or nil
end

---@param name string
---@return boolean
function BlocksTree.folder_collapsed(tree, name)
	return tree.collapsed_folders[name] == true
end

function BlocksTree.store_collapsed_folders(tree)
	local names = {}
	for name, folded in pairs(tree.collapsed_folders) do
		if folded then
			names[#names + 1] = name
		end
	end

	table.sort(names)
	mod:set(FOLDERS_COLLAPSED_KEY, table.concat(names, ","))
end

---@param name string
function BlocksTree.toggle_folder_collapsed(tree, name)
	tree.collapsed_folders[name] = (not tree.collapsed_folders[name]) or nil
	BlocksTree.store_collapsed_folders(tree)
end

function BlocksTree.store_collapsed(tree)
	local blocks = Session.blocks()
	local names = {}
	for i = 1, #blocks do
		local block = blocks[i]
		if tree.collapsed[block] and block.name then
			names[#names + 1] = block.name
		end
	end
	mod:set(COLLAPSED_KEY, table.concat(names, ","))

	local by_name = {}
	for i = 1, #names do
		by_name[names[i]] = true
	end
	tree.collapsed_names = by_name
end

---@return boolean
function BlocksTree.all_collapsed(tree)
	local blocks = Session.blocks()
	if #blocks == 0 then
		return false
	end
	for i = 1, #blocks do
		if not BlocksTree.is_collapsed(tree, blocks[i]) then
			return false
		end
	end
	return true
end

function BlocksTree.toggle_collapse_all(tree)
	BlocksTree.seed_collapsed(tree)
	local collapse = not BlocksTree.all_collapsed(tree)
	local blocks = Session.blocks()
	for i = 1, #blocks do
		tree.collapsed[blocks[i]] = collapse or nil
	end
	BlocksTree.store_collapsed(tree)
end

---@param name string
---@param next_on boolean
function BlocksTree.toggle_folder_visible(tree, name, next_on)
	local ok, reason = Session.set_folder_visible(name, next_on and true or false)
	if not ok then
		mod.dl.log.error("failed to toggle group '%s': %s", tostring(name), tostring(reason))
	end
end

---@class ReorderDrag
---@field kind "reorder"|"reorder_block"|"reorder_folder"
---@field bi integer|nil        node drag: the block the node currently lives in
---@field node Node|nil         node drag: the dragged node, by reference
---@field block Block|nil       block drag: the dragged block, by reference
---@field folder string|nil     folder drag: the dragged folder's name
---@field locked boolean|nil    folder drag: a mod or trash folder, pinned
---@field dir 1|-1|nil          node drag: remembered direction of travel
---@field last_cy number|nil    node drag: the cy `dir` was last sampled at
---@field mates_below Node[]|nil  node drag: its group mates under it in the array, in order
---@field mates_above Node[]|nil  node drag: those over it; both nil for a node dragged alone
---@field own_group integer|nil   node drag: the id the dragged rows carry outside any other group
---@field picked boolean|nil      node drag: the mates are a multi-selection's siblings, not the node's group
---@field pinned boolean|nil      node drag: the rows use variables of their block that `pinned_dest` lacks, so cannot go there
---@field pinned_dest Block|nil    node drag: the destination `pinned` was asked for (nil = not yet asked)
---@field changed boolean|nil   something moved, so the release must save
---@field saves table<integer, true>|nil  block indices whose files the release must write
---@field refiled table<Block, true>|nil  blocks whose folder membership this drag rewrote

---@class ReorderCtx
---@field sel_block integer|nil
---@field sel_node integer|nil    nil = block-level
---@field edit_block integer|nil  block in node-editing mode

---@param from Block  where the mates still are
---@param dest Block  where the dragged node now is
---@param drag ReorderDrag
local function reseat_mates(from, dest, drag)
	local below, above = drag.mates_below, drag.mates_above
	if not below then
		return
	end
	local crossed = from ~= dest
	if crossed then
		drag.own_group = NodeGroups.next_id(dest.nodes)
	end

	local function move(mate, layers_above)
		local screen_x, screen_y
		if crossed then
			screen_x, screen_y = node_screen_position(from, mate)
		end
		table.remove(from.nodes, index_of(from.nodes, mate))

		table.insert(dest.nodes, index_of(dest.nodes, drag.node) + layers_above, mate)
		if crossed then
			place_node_at_screen_position(dest, mate, screen_x, screen_y)
		end
	end
	for i = 1, #below do
		move(below[i], 0)
	end
	for i = 1, #above do
		move(above[i], i)
	end
end

---@param dest Block  where the dragged node now is
---@param drag ReorderDrag
local function settle_group(dest, drag)
	local nodes = dest.nodes
	local lowest = index_of(nodes, drag.node) - (drag.mates_below and #drag.mates_below or 0)
	local highest = lowest + #(drag.mates_below or {}) + #(drag.mates_above or {})
	local below, above = nodes[lowest - 1], nodes[highest + 1]
	local group = drag.own_group
	if below and above and below.group ~= nil and below.group == above.group then
		group = below.group
	end
	for ni = lowest, highest do
		nodes[ni].group = group
	end
end

---@param ctx ReorderCtx
---@param drag ReorderDrag
---@param cy number
function BlocksTree.update_node_reorder(tree, ctx, drag, cy)
	local block = Session.block_at(drag.bi)
	if not block then
		return
	end
	local nodes = block.nodes
	local cur = index_of(nodes, drag.node)
	if not cur then
		return
	end

	local fpos, rows = BlocksTree.row_pos(tree, cy)

	local last_cy = drag.last_cy
	if last_cy and math.abs(cy - last_cy) >= 1 then
		drag.dir = cy > last_cy and 1 or -1
		drag.last_cy = cy
	elseif not last_cy then
		drag.last_cy = cy
	end

	local over = math.floor(fpos) + 1

	local row = rows[over]
	local dest_bi, target = nil, nil
	if row and row.kind == "node" then
		dest_bi, target = row.bi, row.ni
	elseif row and row.kind == "block" and BlocksTree.is_collapsed(tree, Session.block_at(row.bi)) then

		local step = drag.dir
		if not step then
			local own_row = nil
			for idx = 1, #rows do
				local r = rows[idx]
				if r.kind == "node" and r.bi == drag.bi and r.ni == cur then
					own_row = idx
					break
				end
			end
			step = own_row and (over < own_row and -1 or 1) or nil
		end
		if step then
			for idx = over + step, step < 0 and 1 or #rows, step do
				local r = rows[idx]
				if r.kind == "node" then

					dest_bi, target = r.bi, r.ni
					break
				elseif r.kind == "block" then
					if not BlocksTree.is_collapsed(tree, Session.block_at(r.bi)) then

						dest_bi, target = r.bi, step < 0 and 1 or math.huge
						break
					end

				elseif r.kind ~= "folder" and r.kind ~= "slot" then
					break 
				end

			end
		end
	elseif row then
		dest_bi, target = row.bi, math.huge 
	else

		local first_row, top_ni, bottom_ni = nil, nil, nil
		for idx = 1, #rows do
			local r = rows[idx]
			if r.kind == "node" and r.bi == drag.bi then
				first_row = first_row or idx
				top_ni = top_ni or r.ni
				bottom_ni = r.ni
			end
		end
		dest_bi = drag.bi
		target = (first_row and over < first_row) and top_ni or bottom_ni
	end
	local dest = dest_bi and Session.block_at(dest_bi)
	if not dest or not target then
		return
	end

	if Session.is_mod_block(dest) or Session.is_mod_block(block) then
		return
	end

	if dest_bi == drag.bi then

		if math.min(target, #nodes) == cur then
			return
		end

		if
			drag.mates_below
			and math.min(target, #nodes) >= cur - #drag.mates_below
			and math.min(target, #nodes) <= cur + #drag.mates_above
		then
			return
		end
		table.remove(nodes, cur)
		target = math.min(target, #nodes + 1)
		table.insert(nodes, target, drag.node)
		reseat_mates(block, block, drag)
		block:recompile()
	else

		if drag.pinned_dest ~= dest then
			local moved = { drag.node }
			for _, mates in ipairs({ drag.mates_below or {}, drag.mates_above or {} }) do
				for i = 1, #mates do
					moved[#moved + 1] = mates[i]
				end
			end
			drag.pinned_dest = dest
			drag.pinned = Rebind.nodes_use_variables(block, moved, dest)
			if drag.pinned then
				mod:error(mod:localize("node_drag_uses_variables"))
			else

				local functions, owner = WorkspaceFunctions.owner_of(dest)
				local adds, why = WorkspaceFunctions.carry(
					{ WorkspaceFunctions.source_of(block, moved) },
					owner,
					functions,
					tostring(dest.label or dest.name)
				)
				if not adds or #adds > 0 then
					drag.pinned = true
					mod:error(why or mod:localize("node_drag_calls_functions", adds[1].name, tostring(dest.label or dest.name)))
				end
			end
		end
		if drag.pinned then
			return
		end
		drag.pinned_dest = nil

		local screen_x, screen_y = node_screen_position(block, drag.node)
		table.remove(nodes, cur)
		target = math.min(target, #dest.nodes + 1)
		table.insert(dest.nodes, target, drag.node)
		place_node_at_screen_position(dest, drag.node, screen_x, screen_y)
		reseat_mates(block, dest, drag)
		block:recompile()
		dest:recompile()

		if tree.collapsed[dest] then
			tree.collapsed[dest] = nil
			BlocksTree.store_collapsed(tree)
		end
		if ctx.edit_block == drag.bi then
			ctx.edit_block = dest_bi
		end
		drag.saves = drag.saves or {}
		drag.saves[drag.bi] = true
		drag.saves[dest_bi] = true
		drag.bi = dest_bi
	end

	settle_group(dest, drag)
	drag.changed = true

	if ctx.sel_node then
		ctx.sel_block = dest_bi
		ctx.sel_node = index_of(dest.nodes, drag.node)
	end
end

---@param ctx ReorderCtx
---@param drag ReorderDrag
---@param cy number
function BlocksTree.update_block_reorder(tree, ctx, drag, cy)
	local cur = index_of(Session.blocks(), drag.block)
	if not cur then
		return
	end

	if Session.is_group_member(drag.block) then
		return
	end
	local fpos, rows = BlocksTree.row_pos(tree, cy)

	local block_spans = BlocksTree.spans(tree, "block")

	local function swap_to(new_index, new_folder, keep_folder)
		local new_i = Session.move_block(cur, new_index)
		if not new_i then
			return
		end
		drag.changed = true
		if ctx.sel_block == cur then
			ctx.sel_block = new_i
		end
		if not keep_folder and new_folder ~= Session.folder_of(drag.block) then

			if Session.is_trash_folder(new_folder) then
				drag.block.trashed_from = Session.folder_of(drag.block)
			else
				drag.block.trashed_from = nil
			end

			local was_trashed = Session.is_trashed(drag.block)
			drag.block.folder = new_folder
			if Session.is_trash_folder(new_folder) ~= was_trashed then
				drag.block:recompile()
			end
			drag.refiled = drag.refiled or {}
			drag.refiled[drag.block] = true
		end

		BlocksTree.rebuild(tree)
	end

	local floor_i = 1
	local ceil_i = Session.count()

	local slot_index = math.floor(fpos) + 1
	local hovered = rows[slot_index]
	if hovered and hovered.kind == "slot" and hovered.root then

		if Session.folder_of(drag.block) ~= nil then
			local _, trash_last = Session.folder_bounds(Session.TRASH_FOLDER)
			swap_to(math.max((trash_last or 0) + 1, floor_i), nil)
		end
		return
	end
	if hovered and hovered.kind == "slot" and Session.is_mod_group(hovered.folder) then
		return 
	end
	if hovered and hovered.kind == "slot" and Session.folder_of(drag.block) ~= hovered.folder then

		local dest = floor_i
		for i = slot_index + 1, #rows do
			if rows[i].bi then
				dest = math.max(rows[i].bi, floor_i)
				break
			end
		end
		swap_to(dest, hovered.folder)
		return
	end

	local folder_spans = BlocksTree.spans(tree, "folder")

	---@param ni integer      the neighbouring block index
	---@param up boolean      travelling toward the front (higher indices)
	local function neighbour(ni, up)
		local other = Session.folder_of(Session.block_at(ni))
		if other and (not block_spans[ni] or Session.is_mod_group(other)) then
			local first, last = Session.folder_bounds(other)
			local header = folder_spans[other]
			if not (first and header) then
				return nil
			end
			return BlocksTree.midpoint(header), up and last or first, nil, true
		end
		if not block_spans[ni] then
			return nil
		end
		return BlocksTree.midpoint(block_spans[ni]), ni, other, false
	end

	if cur < ceil_i then
		local mid, dest, folder, keep = neighbour(cur + 1, true)
		if mid and fpos < mid then
			swap_to(dest, folder, keep)
			return
		end
	end
	if cur > floor_i then
		local mid, dest, folder, keep = neighbour(cur - 1, false)
		if mid and fpos > mid and dest >= floor_i then
			swap_to(dest, folder, keep)
		end
	end
end

---@param ctx ReorderCtx
---@param drag ReorderDrag
---@param cy number
function BlocksTree.update_folder_reorder(tree, ctx, drag, cy)
	if drag.locked then
		return 
	end
	local fpos = BlocksTree.row_pos(tree, cy)

	local folder_spans = BlocksTree.spans(tree, "folder")

	local order = Session.folder_order()
	local pos
	for i = 1, #order do
		if order[i] == drag.folder then
			pos = i
			break
		end
	end
	if not pos then
		return
	end

	local selected = ctx.sel_block and Session.block_at(ctx.sel_block)
	local function step(dir)
		if Session.move_folder(drag.folder, dir) then
			drag.changed = true
			if selected then
				ctx.sel_block = index_of(Session.blocks(), selected) or ctx.sel_block
			end
			BlocksTree.rebuild(tree)
		end
	end

	local below = order[pos + 1]
	local mid = below and BlocksTree.midpoint(folder_spans[below])
	if mid and fpos > mid then
		step(1)
		return
	end
	local above = order[pos - 1]
	mid = above and BlocksTree.midpoint(folder_spans[above])
	if mid and fpos < mid then
		step(-1)
	end
end

---@param cy number   cursor y, design px
---@param now number
function BlocksTree.drag_autoscroll(tree, cy, now)
	local rows = BlocksTree.current_rows(tree)
	local panel = tree.blocks_panel()
	local max_scroll = BlocksPanel.max_scroll(panel, #rows)
	if max_scroll <= 0 then
		tree.autoscroll_at = nil
		return
	end
	local top = panel.y + BlocksPanel.ROWS_TOP
	local bottom = top + BlocksPanel.visible_rows(panel, #rows) * Row.ROW_H
	local scroll = tree.scroll or 0

	local dir = 0
	if cy < top and scroll > 0 then
		dir = -1
	elseif cy > bottom and scroll < max_scroll then
		dir = 1
	end
	if dir == 0 then
		tree.autoscroll_at = nil
		return
	end

	if not tree.autoscroll_at then
		tree.autoscroll_at = now 
	end
	if now >= tree.autoscroll_at then
		tree.scroll = scroll + dir
		Scroll.clamp(tree, max_scroll)
		tree.autoscroll_at = now + AUTOSCROLL_INTERVAL
	end
end

---@param row integer  the flat row index
function BlocksTree.toggle_row_collapsed(tree, row)
	local r = tree.rows[row]
	if not r then
		return
	end
	if r.kind == "folder" then
		BlocksTree.toggle_folder_collapsed(tree, r.folder)
		return
	end
	local block = Session.block_at(r.bi)
	if block and not Session.is_mod_block(block) then
		tree.collapsed[block] = (not tree.collapsed[block]) or nil
		BlocksTree.store_collapsed(tree)
	end
end

mod.hud_studio_blocks_tree = BlocksTree

return BlocksTree
