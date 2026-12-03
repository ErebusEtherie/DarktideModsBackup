
local mod = get_mod("hud_studio")

if mod.hud_studio_condition_builder_controller then
	return mod.hud_studio_condition_builder_controller
end

local Conditions = mod:core(mod.hud_studio_conditions, "blocks/conditions")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local Block = mod:core(mod.hud_studio_block, "blocks/block")
local Session = mod:core(mod.hud_studio_session, "document/session")
local Context = mod:core(mod.hud_studio_context, "engine/context")
local Layout =
	mod:core(mod.hud_studio_condition_builder_layout, "hud/editor/elements/condition_builder/condition_builder_layout")
local ConditionFields = mod:core(mod.hud_studio_condition_fields, "hud/editor/forms/condition_fields")
local Bindings = mod:core(mod.hud_studio_form_bindings, "hud/editor/forms/bindings")
local FieldOptions = mod:core(mod.hud_studio_field_options, "hud/editor/forms/field_options")
local Kinds = mod:core(mod.hud_studio_field_kinds, "hud/editor/elements/field/kinds")
local Stack = mod:core(mod.hud_studio_layout_stack, "hud/editor/elements/layout/stack")
local History = mod:core(mod.hud_studio_history, "document/history")
local Clipboard = mod.dl.clipboard
local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local ConditionBuilderPanel = mod:core(
	mod.hud_studio_condition_builder_panel_component,
	"hud/editor/elements/condition_builder/condition_builder_panel"
)

---@class CbState
---@field node Node|nil
---@field target { spec_get: fun(): table|nil, threshold_slot: string?, field: string, event: integer?, variable: (fun(): string?)?, case: integer? }|nil
---@field field string|nil

---@class CbCtx
---@field state CbState|nil     nil when closed
---@field panel table           the floating panel box { x, y, w }
---@field lay table|nil         this frame's layout
---@field ctrls table           the row ctrl cache
---@field block Block|nil       the block the selection is in
---@field now number
---@field field_ctx FieldCtx
---@field commit fun()          recompile + save the selection's block
---@field on_close_panel fun()
---@field on_grip_press fun(i: integer)  arm a reorder drag on row i
---@field drag ReorderConditionDrag|nil  the held reorder drag, if any

---@class ConditionBuilderController
local ConditionBuilderController = {}

---@param block table|nil
---@param node Node|nil
---@param target { spec_get: fun(): table|nil, threshold_slot: string }|nil
---@return table|nil spec
function ConditionBuilderController.spec(block, node, field, target)
	if target and target.spec_get then
		return target.spec_get()
	end
	if node then
		return ConditionFields.spec(node, field)
	end
	return block and Visibility.block_conditions(block) or nil
end

---@return integer
function ConditionBuilderController.row_count(spec)
	return math.min(#spec.rows, Layout.MAX_ROWS)
end

---@return table row
local function ensure_row(spec, i)
	for j = 1, i do
		if not spec.rows[j] then
			spec.rows[j] = Conditions.default_row()
		end
	end
	return spec.rows[i]
end
ConditionBuilderController.ensure_row = ensure_row

---@return integer|nil
local function row_index(spec, row)
	for i = 1, #spec.rows do
		if spec.rows[i] == row then
			return i
		end
	end
	return nil
end

function ConditionBuilderController.remove_row(spec, i)
	local removed = table.remove(spec.rows, i)
	local successor = spec.rows[i]
	if removed and removed.join == Conditions.UNLESS and successor then
		successor.join = Conditions.UNLESS
	end
end

local BLANK_INDEX = 0

---@param where "main"|"unless"
---@return integer|nil
local function materialise(spec, where)
	local rows = spec.rows
	if #rows >= Layout.MAX_ROWS then
		return nil
	end
	local row = Conditions.default_row()

	if FieldOptions.any_source("operand") then
		Bindings.set_mode({
			get = function()
				return row.lhs
			end,
			ensure = function()
				return row.lhs
			end,
		}, "source", "operand")
	end
	local boundary = Conditions.unless_index(rows)
	if where == "unless" then
		if not boundary then
			row.join = Conditions.UNLESS
		end
		rows[#rows + 1] = row
		return #rows
	end
	local index = boundary or (#rows + 1)
	table.insert(rows, index, row)
	return index
end

---@param mutate fun(spec: table): boolean|nil
---@return boolean edited
function ConditionBuilderController.edit_rows(block, spec, mutate)
	local before = History.copy(spec.rows)
	if mutate(spec) == false then
		return false
	end
	History.record(
		History.call("set_rows", block, spec, before),
		History.call("set_rows", block, spec, History.copy(spec.rows))
	)
	return true
end

local function row_op(spec, i)
	local row = spec.rows[i]
	return Conditions.op(row and row.op) or Conditions.op(Conditions.DEFAULT_OP)
end

---@return integer
function ConditionBuilderController.row_arity(spec, i)
	return row_op(spec, i).arity
end

local JOIN_OPTIONS = {
	{ value = "and", text = mod:localize("cb_join_and") },
	{ value = "or", text = mod:localize("cb_join_or") },
}

local function join_ctrl(spec, i)
	return Control.button({
		field = "cb_toggle_join",
		cb_toggle_join = i,
		tooltip = { id = "cb_join_tooltip" },
		text = function()
			local row = spec.rows[i]
			return (row and row.join == JOIN_OPTIONS[2].value) and JOIN_OPTIONS[2].text or JOIN_OPTIONS[1].text
		end,
	})
end

function ConditionBuilderController.toggle_join(spec, i)
	local row = ensure_row(spec, i)
	row.join = (row.join == JOIN_OPTIONS[2].value) and JOIN_OPTIONS[1].value or JOIN_OPTIONS[2].value
end

local function negate_ctrl(spec, i)
	return Control.button({
		text = function()
			local row = spec.rows[i]
			return (row and row.negate) and mod:localize("cb_is_not") or mod:localize("cb_is")
		end,
		cb_negate = i,
		tooltip = { id = "cb_negate_tooltip" },
	})
end

function ConditionBuilderController.toggle_negate(spec, i)
	local row = ensure_row(spec, i)
	row.negate = (not row.negate) or nil
end

local function op_ctrl(spec, i, cache)
	return Control.dropdown({
		tooltip = { id = "cb_op_tooltip" },

		rebinds = true,
		options = function()
			local row = spec.rows[i]
			local ops =
				Conditions.ops_for(ConditionFields.operand_type(row and row.lhs, cache.block), row_op(spec, i).id)
			local out = {}
			for k = 1, #ops do
				out[k] = { value = ops[k].id, text = mod:localize(ops[k].loc) }
			end
			return out
		end,
		get = function()
			return row_op(spec, i).id
		end,
		set = function(v)
			ensure_row(spec, i).op = v
		end,
	})
end

local function row_snapshot_ctrl(spec, i)
	return {
		rebinds = true,
		get = function()
			return spec.rows[i]
		end,
		set = function(saved)
			local row = spec.rows[i]
			for key in pairs(row) do
				row[key] = nil
			end
			for key, value in pairs(saved) do
				row[key] = History.copy(value)
			end
		end,
	}
end

---@param controls (FormControl|FormSplit)[]
---@param snapshot FormControl
local function follow_lhs_type(spec, i, controls, snapshot, block)
	for k = 1, #controls do
		local ctrl = controls[k]
		if ctrl.kind == nil then
			follow_lhs_type(spec, i, ctrl, snapshot, block)
		elseif ctrl.set then
			local set = ctrl.set
			ctrl.undo_snapshot = snapshot
			ctrl.set = function(v)
				local row = spec.rows[i]
				local type_before = ConditionFields.operand_type(row.lhs, block)
				set(v)
				local type_after = ConditionFields.operand_type(row.lhs, block)
				if type_after ~= type_before then
					row.op = Conditions.coerce_op(type_after, row.op)
				end
			end
		end
	end
end

local COLLAPSE_GLYPH = mod.dl.icons.icons.check

local collapse_plt = mod.dl.component_color.new({ 255, 53, 83, 53 }, { 255, 230, 230, 230 })
local COLLAPSE_OPTS = {
	styles = {
		outline = { neutral = { color = { 255, 84, 132, 84 } } },
		backing = {
			neutral = { color = collapse_plt.backing.neutral },
			hover = { color = collapse_plt.backing:darken(0.04) },
			active = { color = collapse_plt.backing:darken(0.08) },
		},
	},
}

local function operand_ctrl(spec, i, slot, cache)
	return Control.button({
		text = function()
			local row = spec.rows[i]
			return ConditionFields.operand_summary(row and row[slot], cache.block)
		end,
		button_opts = {
			styles = { text = { neutral = { align = "left" } } },
		},
		tooltip = { id = "cb_operand_tooltip" },

		cb_expand = { row = i, slot = slot },
		selected = function()
			return cache.expanded == i
		end,
	})
end

local function collapse_ctrl(i, slot)
	return Control.button({
		text = COLLAPSE_GLYPH,
		button_opts = COLLAPSE_OPTS,
		tooltip = { id = "cb_collapse_tooltip" },
		cb_expand = { row = i, slot = slot },
	})
end

local function remove_ctrl(spec, i)
	return Control.button({
		text = mod:localize("cb_remove_row"),
		tooltip = { id = "cb_remove_row_tooltip" },
		cb_remove = i,
	})
end

function ConditionBuilderController.toggle(cache, row)
	cache.expanded = (cache.expanded ~= row) and row or nil

	cache.operand_groups = nil
	cache.operand_groups_arity = nil
end

---@return boolean
function ConditionBuilderController.has_stash()
	return mod.hud_studio_cb_stash ~= nil
end

function ConditionBuilderController.copy(spec)
	mod.hud_studio_cb_stash = History.copy(spec.rows or {})
	mod:notify(mod:localize("cb_copied", #(spec.rows or {})))
end

---@return boolean pasted
function ConditionBuilderController.paste(block, spec)
	local stash = mod.hud_studio_cb_stash
	if not stash then
		return false
	end
	return ConditionBuilderController.edit_rows(block, spec, function(target)
		target.rows = History.copy(stash)
		return true
	end)
end

local function copy_ctrl()
	return Control.button({
		field = "cb_copy",
		text = mod:localize("cb_copy"),
		tooltip = { id = "cb_copy_tooltip" },
		cb_copy = true,
	})
end

local function paste_ctrl()
	return Control.button({
		field = "cb_paste",
		text = mod:localize("cb_paste"),
		tooltip = { id = "cb_paste_tooltip" },
		cb_paste = true,

		disabled = function()
			return not ConditionBuilderController.has_stash()
		end,
	})
end

local function copy_code_ctrl()
	return Control.button({
		field = "cb_copy_code",
		text = mod:localize("cb_copy_code"),
		tooltip = { id = "cb_copy_code_tooltip" },
		cb_copy_code = true,
	})
end

function ConditionBuilderController.paste_row(spec, i, row)
	local pasted = History.copy(row)
	pasted.join = spec.rows[i].join
	spec.rows[i] = pasted
end

---@param i integer
---@param where "main"|"unless"|nil
---@return RowClipboard
local function row_clipboard(spec, i, where, cache)
	return {
		shape = "condition_row",
		name = mod:localize("cb_row_name"),

		rebinds = true,

		no_undo = true,
		get = function()
			return spec.rows[i]
		end,
		set = function(row)
			ConditionBuilderController.edit_rows(cache.block, spec, function()
				local index = where and materialise(spec, where) or i
				if not (index and spec.rows[index]) then
					return false
				end
				ConditionBuilderController.paste_row(spec, index, row)
				if where then

					ConditionBuilderController.toggle(cache, nil)
				end
				return true
			end)
		end,

		code = not where and function()
			local row = spec.rows[i]
			if not row then
				return nil
			end
			local alone = {}
			for k, v in pairs(row) do
				alone[k] = v
			end
			alone.join = nil
			local field, threshold_slot = cache.field or Visibility.FIELD, cache.threshold_slot
			local key = tostring(cache.node and (cache.node.id or cache.node.type) or "block")
				.. "_"
				.. field
				.. (threshold_slot and ("_" .. threshold_slot) or "")
				.. "_row"
				.. i
			return Conditions.to_code({ rows = { alone } }, threshold_slot or field, key)
		end or nil,
	}
end

---@param field string
---@param threshold_slot string|nil
---@return boolean
local function has_footer(field, threshold_slot)
	return threshold_slot ~= nil and field ~= "opacity"
end

local SECONDS_MAX = 600

local function seconds_ctrl(spec, key, token)
	return Control.numeric({
		token = token,

		tooltip = { id = "cb_" .. key .. "_tooltip" },
		step = 0.1,
		min = 0,
		max = SECONDS_MAX,
		decimals = 2,
		get = function()
			return spec[key] or 0
		end,
		set = function(value)
			spec[key] = value > 0 and value or nil
		end,
	})
end

---@param where "main"|"unless"
local function blank_ctrls(spec, where, cache)
	local set = {
		join = join_ctrl(spec, BLANK_INDEX),
		negate = negate_ctrl(spec, BLANK_INDEX),
		op = op_ctrl(spec, BLANK_INDEX, cache),
		lhs = operand_ctrl(spec, BLANK_INDEX, "lhs", cache),
		rhs = operand_ctrl(spec, BLANK_INDEX, "rhs", cache),
		rhs2 = operand_ctrl(spec, BLANK_INDEX, "rhs2", cache),
	}
	for _, ctrl in pairs(set) do
		ctrl.cb_blank = where
	end
	set.clipboard = row_clipboard(spec, BLANK_INDEX, where, cache)
	set.op.set = function(v)
		local index = materialise(spec, where)
		if index then
			spec.rows[index].op = v

			ConditionBuilderController.toggle(cache, nil)
		end
	end
	return set
end

function ConditionBuilderController.ctrls(cache, block, node, field, spec, row_count, target)

	if cache.block ~= block or cache.node ~= node or cache.field ~= field or cache.spec ~= spec then
		cache.block, cache.node, cache.field, cache.spec = block, node, field, spec
		cache.join, cache.negate, cache.op = {}, {}, {}
		cache.lhs, cache.rhs, cache.rhs2, cache.remove = {}, {}, {}, {}
		cache.row_clipboard = {}
		cache.blank = { main = blank_ctrls(spec, "main", cache), unless = blank_ctrls(spec, "unless", cache) }
		cache.expanded = nil
		cache.operand_groups = nil
		cache.operand_groups_arity = nil
		cache.copy, cache.paste, cache.copy_code = nil, nil, nil
		cache.linger, cache.delay = nil, nil
	end
	cache.copy = cache.copy or copy_ctrl()
	cache.paste = cache.paste or paste_ctrl()
	cache.copy_code = cache.copy_code or copy_code_ctrl()

	local threshold_slot = target and target.threshold_slot or nil
	cache.threshold_slot = threshold_slot
	if has_footer(field, threshold_slot) then

		local prefix = "cb/"
			.. tostring(node and (node.id or node.type) or "block")
			.. "/"
			.. field
			.. "/"
			.. threshold_slot
		cache.linger = cache.linger or seconds_ctrl(spec, "linger", prefix .. "/linger")
		cache.delay = cache.delay or seconds_ctrl(spec, "delay", prefix .. "/delay")
	end
	for i = 1, row_count do
		cache.join[i] = cache.join[i] or join_ctrl(spec, i)
		cache.negate[i] = cache.negate[i] or negate_ctrl(spec, i)
		cache.op[i] = cache.op[i] or op_ctrl(spec, i, cache)
		cache.lhs[i] = cache.lhs[i] or operand_ctrl(spec, i, "lhs", cache)
		cache.rhs[i] = cache.rhs[i] or operand_ctrl(spec, i, "rhs", cache)
		cache.rhs2[i] = cache.rhs2[i] or operand_ctrl(spec, i, "rhs2", cache)
		cache.remove[i] = cache.remove[i] or remove_ctrl(spec, i)
		cache.row_clipboard[i] = cache.row_clipboard[i] or row_clipboard(spec, i, nil, cache)
	end
	return cache
end

local function control_parts(ctrl, r)
	return Kinds.parts(ctrl.kind, r.x, r.y, r.w, r.h, ctrl)
end

local function item(ctrl, rect)
	local it = Stack.item(ctrl, rect)
	it.parts = control_parts(ctrl, rect)
	return it
end

---@return table|nil lay
local function layout(panel, block, node, field, cache, truth_of, target)
	local spec = ConditionBuilderController.spec(block, node, field, target)
	if not spec then
		return nil
	end
	local row_count = ConditionBuilderController.row_count(spec)
	ConditionBuilderController.ctrls(cache, block, node, field, spec, row_count, target)

	if cache.expanded and cache.expanded > row_count then
		ConditionBuilderController.toggle(cache, nil)
	end

	local threshold_slot = target and target.threshold_slot or nil
	local prefix = "cb/"
		.. tostring(node and (node.id or node.type) or "block")
		.. "/"
		.. field
		.. (threshold_slot and ("/" .. threshold_slot) or "")

	local expanded = cache.expanded

	local expanded_arity = expanded and ConditionBuilderController.row_arity(spec, expanded) or nil
	if expanded and (not cache.operand_groups or cache.operand_groups_arity ~= expanded_arity) then
		local groups = {}
		local slots = { "lhs", "rhs", "rhs2" }
		cache.collapse = {}
		for k = 1, 1 + expanded_arity do
			local slot = slots[k]
			cache.collapse[slot] = collapse_ctrl(expanded, slot)
			groups[slot] = ConditionFields.operand_group(
				node,
				prefix,
				field,
				spec,
				expanded,
				slot,
				threshold_slot,
				target,
				block
			) or nil
		end
		if groups.lhs then
			local snapshot = row_snapshot_ctrl(spec, expanded)
			follow_lhs_type(spec, expanded, { groups.lhs.mode }, snapshot, block)
			follow_lhs_type(spec, expanded, groups.lhs.controls, snapshot, block)
		end
		cache.operand_groups = groups
		cache.operand_groups_arity = expanded_arity
	end
	local operand_groups = cache.operand_groups or nil

	local boundary = Conditions.unless_index(spec.rows)
	if boundary and boundary > row_count then
		boundary = nil
	end
	local main_count = boundary and (boundary - 1) or row_count
	local has_blank = row_count < Layout.MAX_ROWS
	local slots = {}
	for i = 1, main_count do
		slots[#slots + 1] = { index = i }
	end
	if has_blank then
		slots[#slots + 1] = { blank = "main" }
	end
	local exception_slots = (row_count - main_count) + (has_blank and 1 or 0)
	for _ = #slots + 1, Layout.MAX_ROWS - exception_slots do
		slots[#slots + 1] = { empty = true }
	end
	for i = main_count + 1, row_count do
		slots[#slots + 1] = { index = i }
	end
	if has_blank then
		slots[#slots + 1] = { blank = "unless" }
	end

	for s = 1, #slots do
		local slot = slots[s]
		if not slot.empty then
			local i = slot.index or BLANK_INDEX
			if expanded and expanded == slot.index and operand_groups then

				slot.expanded_h = 0
				for _, group in pairs(operand_groups) do
					slot.expanded_h = math.max(slot.expanded_h, Layout.stack_operand(group, 0, 0, 0, nil, nil))
				end
			end
			slot.arity = ConditionBuilderController.row_arity(spec, i)

			local opens_exception = (boundary ~= nil and slot.index == boundary)
				or (boundary == nil and slot.blank == "unless")
			slot.plate_text = (opens_exception and mod:localize("cb_unless"))
				or (s == 1 and mod:localize("cb_if"))
				or nil
			slot.plate = slot.plate_text ~= nil

			local row = spec.rows[i]
			slot.group = s > 1 and (opens_exception or (row ~= nil and row.join == JOIN_OPTIONS[2].value))
		end
	end

	local geo = Layout.layout(panel.x, panel.y, panel.w, slots, has_footer(field, threshold_slot))

	local items, labels, pills, dashes = {}, {}, {}, {}

	local slot_of = {}
	for s = 1, #slots do
		local slot = slots[s]
		if not slot.empty then
			local row = geo.rows[s]
			local cells = row.cells
			local i = slot.index
			row.plate = slot.plate_text
			row.index = i

			local blank = slot.blank and cache.blank[slot.blank]
			local first_item = #items + 1

			if i then
				slot_of[i] = s

				pills[#pills + 1] = { rect = cells.pill, truth = truth_of and truth_of(i) }
			end

			if cells.join then
				items[#items + 1] = item(blank and blank.join or cache.join[i], cells.join)
			end

			local spec_row = i and spec.rows[i]
			local function operand(name)

				local group = i and expanded == i and operand_groups and operand_groups[name]
				if group then
					local mode_rect, collapse_rect = Layout.open_operand(cells[name])
					items[#items + 1] = item(group.mode, mode_rect)
					items[#items + 1] = item(cache.collapse[name], collapse_rect)
					return
				end
				items[#items + 1] = item(blank and blank[name] or cache[name][i], cells[name])
				if ConditionFields.operand_empty(spec_row and spec_row[name]) then
					dashes[#dashes + 1] = cells[name]
				end
			end
			operand("lhs")
			items[#items + 1] = item(blank and blank.negate or cache.negate[i], cells.negate)
			items[#items + 1] = item(blank and blank.op or cache.op[i], cells.op)
			if slot.arity >= 1 and cells.rhs then
				operand("rhs")
			end
			if slot.arity >= 2 and cells.rhs2 then
				operand("rhs2")
			end

			if i then
				items[#items + 1] = item(cache.remove[i], cells.remove)
			end

			if row.expanded and operand_groups then
				local band = row.expanded
				for _, operand in ipairs({ "lhs", "rhs", "rhs2" }) do
					local group, column = operand_groups[operand], band[operand]
					if group and column then
						Layout.stack_operand(group, column.x, column.y, column.w, items, labels)
					end
				end
			end

			local unit = { clipboard = blank and blank.clipboard or cache.row_clipboard[i] }
			for k = first_item, #items do
				items[k].unit = unit
			end
		end
	end
	geo.slot_of = slot_of

	for i = 1, #items do
		local it = items[i]
		if not it.parts then
			it.parts = control_parts(it.ctrl, it.ctrl_rect)
		end
	end

	items[#items + 1] = item(cache.copy_code, geo.copy_code)
	items[#items + 1] = item(cache.copy, geo.copy)
	items[#items + 1] = item(cache.paste, geo.paste)
	if geo.linger then
		items[#items + 1] = item(cache.linger, geo.linger.ctrl)
		items[#items + 1] = item(cache.delay, geo.delay.ctrl)
		labels[#labels + 1] = {
			x = geo.linger.label.x,
			y = geo.linger.label.y,
			w = geo.linger.label.w,
			h = geo.linger.label.h,
			text = mod:localize("cb_linger"),
		}
		labels[#labels + 1] = {
			x = geo.delay.label.x,
			y = geo.delay.label.y,
			w = geo.delay.label.w,
			h = geo.delay.label.h,
			text = mod:localize("cb_delay"),
		}
	end

	geo.items = items
	geo.labels = labels
	geo.pills = pills
	geo.dashes = dashes
	return geo
end

---@param state CbState|nil
---@return string
local function field_of(state)
	return (state and state.field) or Visibility.FIELD
end

---@param ctx CbCtx
---@return table|nil spec
local function open_spec(ctx)
	local state = ctx.state
	if not (state and ctx.block) then
		return nil
	end
	return ConditionBuilderController.spec(ctx.block, state.node, field_of(state), state.target)
end

---@param ctx CbCtx
---@param node Node|nil
---@param target table|nil
---@return CbState
function ConditionBuilderController.open(ctx, node, target)

	if target then
	elseif node then
		Visibility.ensure_node_conditions(node)
	elseif ctx.block then
		Visibility.ensure_block_conditions(ctx.block)
	end
	return { node = node, target = target, field = target and target.field or nil }
end

local BLOCK_HIDDEN_KEYS = {
	eye = "cb_info_block_eye",
	gamemodes = "cb_info_block_gamemodes",
	classes = "cb_info_block_classes",
	players = "cb_info_block_players",
}

---@param block Block|BlockData
---@return string|nil
local function block_hidden_key(block)
	if block.missing_requires and block:missing_requires() then
		return "cb_info_block_requires"
	end
	if Session.folder_hidden(block) then
		return "cb_info_block_folder"
	end
	return block.hidden_by and BLOCK_HIDDEN_KEYS[block:hidden_by()] or nil
end

local NODE_FILTER_KEYS = {
	gamemodes = "cb_info_node_gamemodes",
	classes = "cb_info_node_classes",
}

---@param ctx CbCtx
---@return string|nil
function ConditionBuilderController.info_key(ctx)
	local state, block = ctx.state, ctx.block
	if not (state and block) or state.target then
		return nil
	end
	local hidden_key = block_hidden_key(block)
	local node = state.node
	if not node then
		if hidden_key then
			return hidden_key
		end
		return block.visible and block.visible.on == true and "cb_info_block_forced" or nil
	end
	if hidden_key then
		return "cb_info_node_block"
	end
	local on = node.style and node.style.visible
	if on == false then
		return "cb_info_node_eye"
	elseif on == true then
		return "cb_info_node_forced"
	end
	local failed_filter = Block.failed_filter(node, Context.current())
	if failed_filter then
		return NODE_FILTER_KEYS[failed_filter]
	elseif not Block.passes_players(node.players) then
		return "cb_info_node_players"
	end
	return nil
end

---@param ctx CbCtx
function ConditionBuilderController.close(ctx)
	Conditions.unwatch(open_spec(ctx))
end

---@param ctx CbCtx
---@return table|nil lay
function ConditionBuilderController.layout(ctx)
	local state = ctx.state
	local block = ctx.block
	if not (state and block) then
		return nil
	end

	local spec = open_spec(ctx)
	Conditions.watch(spec)
	local now = ctx.now
	local lay = layout(ctx.panel, block, state.node, field_of(state), ctx.ctrls, function(i)
		return Conditions.row_truth(spec, i, now)
	end, state.target)
	local drag = ctx.drag
	if lay and drag and drag.spec == spec then
		lay.drag_index = row_index(spec, drag.row)
	end
	if lay then
		lay.info_key = ConditionBuilderController.info_key(ctx)
	end
	return lay
end

---@param ctx CbCtx
---@param i integer
---@return table|nil spec
function ConditionBuilderController.reorder_arm(ctx, i)
	local spec = open_spec(ctx)
	if not (spec and spec.rows[i]) then
		return nil
	end
	ConditionBuilderController.toggle(ctx.ctrls, nil)
	return spec
end

---@param ctx CbCtx
---@param drag ReorderConditionDrag
---@param cy number
function ConditionBuilderController.reorder_update(ctx, drag, cy)
	local lay, spec = ctx.lay, open_spec(ctx)
	if not lay or spec ~= drag.spec then
		return
	end
	local rows = spec.rows
	local from = row_index(spec, drag.row)
	if not from then
		return
	end

	local first, last = 1, ConditionBuilderController.row_count(spec)
	local boundary = Conditions.unless_index(rows)
	if boundary and from >= boundary then
		first = boundary
	elseif boundary then
		last = boundary - 1
	end

	local function midline(i)
		local slot = lay.slot_of[i]
		local rect = slot and lay.rows[slot].rect
		return rect and (rect.y + rect.h * 0.5)
	end
	local to = nil
	local above, below = from > first and midline(from - 1), from < last and midline(from + 1)
	if above and cy < above then
		to = from - 1
	elseif below and cy > below then
		to = from + 1
	end
	if to then
		rows[from], rows[to] = rows[to], rows[from]
		if from == boundary or to == boundary then
			rows[from].join, rows[to].join = rows[to].join, rows[from].join
		end
		drag.changed = true
	end
end

---@param ctx CbCtx
---@param drag ReorderConditionDrag
function ConditionBuilderController.reorder_release(ctx, drag)
	if not drag.changed then
		return
	end
	local spec = drag.spec
	History.record(
		History.call("set_rows", drag.block, spec, drag.before),
		History.call("set_rows", drag.block, spec, History.copy(spec.rows))
	)
	ctx.commit()
end

---@param ctx CbCtx
---@param mutate fun(spec: table): boolean|nil
local function edit_open_rows(ctx, mutate)
	local spec = open_spec(ctx)
	if spec and ConditionBuilderController.edit_rows(ctx.block, spec, mutate) then
		ctx.commit()
	end
end

---@param ctx CbCtx
---@param ctrl FormControl  carries one cb_* mark saying which button it is
function ConditionBuilderController.row_action(ctx, ctrl)

	local blank = ctrl.cb_blank
	local function target_row(spec, marked)
		return blank and materialise(spec, blank) or marked
	end
	if blank then

		ConditionBuilderController.toggle(ctx.ctrls, nil)
	end
	if ctrl.cb_toggle_join then
		edit_open_rows(ctx, function(spec)
			ConditionBuilderController.toggle_join(spec, target_row(spec, ctrl.cb_toggle_join))
		end)
	elseif ctrl.cb_expand then

		local index = ctrl.cb_expand.row
		if blank then
			edit_open_rows(ctx, function(spec)
				index = materialise(spec, blank)
			end)
		end
		ConditionBuilderController.toggle(ctx.ctrls, index)
	elseif ctrl.cb_copy then

		local spec = open_spec(ctx)
		if spec then
			ConditionBuilderController.copy(spec)
		end
	elseif ctrl.cb_paste then
		local spec = open_spec(ctx)
		if spec and ConditionBuilderController.paste(ctx.block, spec) then
			table.clear(ctx.ctrls)
			ctx.commit()
		end
	elseif ctrl.cb_negate then
		edit_open_rows(ctx, function(spec)
			ConditionBuilderController.toggle_negate(spec, target_row(spec, ctrl.cb_negate))
		end)
	elseif ctrl.cb_copy_code then
		local spec = open_spec(ctx)
		if spec then

			local state = ctx.state
			local node, target = state.node, state.target
			local threshold_slot = target and target.threshold_slot
			local key = tostring(node and (node.id or node.type) or "block")
				.. "_"
				.. field_of(state)
				.. (threshold_slot and ("_" .. threshold_slot) or "")
			Clipboard.copy(Conditions.to_code(spec, threshold_slot or field_of(state), key), "generic")
		end
	else
		edit_open_rows(ctx, function(spec)
			ConditionBuilderController.remove_row(spec, ctrl.cb_remove)
		end)
	end
end

---@param block Block|nil
---@param ctrl FormControl
---@param ensure boolean
---@return table|nil spec
local function field_spec(block, ctrl, ensure)
	if ensure and not ctrl.cb_spec then
		if ctrl.cb_node then
			Visibility.ensure_node_conditions(ctrl.cb_node)
		elseif block then
			Visibility.ensure_block_conditions(block)
		end
	end
	return ctrl.get and ctrl.get() or nil
end

---@param ctx CbCtx
---@param ctrl FormControl
function ConditionBuilderController.copy_field(ctx, ctrl)
	local spec = field_spec(ctx.block, ctrl, false)
	if spec then
		ConditionBuilderController.copy(spec)
	end
end

---@param ctx CbCtx
---@param ctrl FormControl
function ConditionBuilderController.paste_field(ctx, ctrl)
	local block = ctx.block
	local spec = field_spec(block, ctrl, true)
	if block and spec and ConditionBuilderController.paste(block, spec) then

		table.clear(ctx.ctrls)
		ctx.commit()
	end
end

---@param d Draw
---@param ctx CbCtx
---@param z number
function ConditionBuilderController.draw(d, ctx, z)
	local lay = ctx.lay
	if not lay then
		return
	end
	local node = ctx.state.node
	ctx.title = string.format("%s", (node and (node.label or node.id)) or (ctx.block and ctx.block.name) or "?")
	ConditionBuilderPanel.draw(d, ctx.panel, z, lay, PanelHeader.dragging(d, ctx.panel), ctx)
end

mod.hud_studio_condition_builder_controller = ConditionBuilderController

return ConditionBuilderController
