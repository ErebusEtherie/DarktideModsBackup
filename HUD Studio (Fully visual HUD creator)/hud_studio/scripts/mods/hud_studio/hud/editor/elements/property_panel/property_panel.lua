
local mod = get_mod("hud_studio")

if mod.hud_studio_property_panel_component then
	return mod.hud_studio_property_panel_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Session = mod:core(mod.hud_studio_session, "document/session")
local NodeTypes = mod:core(mod.hud_studio_node_registry, "blocks/registry")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local Geometry = mod:core(mod.hud_studio_editor_geometry, "hud/editor/geometry")
local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")
local PropertyForm = mod:core(mod.hud_studio_property_form, "hud/editor/forms/property_form")
local NodeForm = mod:core(mod.hud_studio_node_form, "hud/editor/forms/node_form")
local BlockForm = mod:core(mod.hud_studio_block_form, "hud/editor/forms/block_form")
local FolderForm = mod:core(mod.hud_studio_folder_form, "hud/editor/forms/folder_form")
local GuidesForm = mod:core(mod.hud_studio_guides_form, "hud/editor/forms/guides_form")
local Guides = mod:core(mod.hud_studio_guides, "document/guides")
local BlockSaveForm = mod:core(mod.hud_studio_block_save_form, "hud/editor/forms/block_save_form")
local Kinds = mod:core(mod.hud_studio_field_kinds, "hud/editor/elements/field/kinds")
local Dropdown = mod:core(mod.hud_studio_dropdown_component, "hud/editor/elements/field/dropdown")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local SideToolbar = mod:core(mod.hud_studio_side_toolbar_component, "hud/editor/elements/panel/side_toolbar")
local SidePanel = mod:core(mod.hud_studio_side_panel_component, "hud/editor/elements/panel/side_panel")
local ToolbarConstants =mod:core(mod.hud_studio_toolbar_constants, "hud/editor/elements/panel/toolbar_constants")
local FeatureNotice =
	mod:core(mod.hud_studio_property_feature_notice, "hud/editor/elements/property_panel/feature_notice")

local PANEL = C.PANEL

local WORKSPACE_TEXT_PAD = 20

local WORKSPACE_MAX_SHARE = 0.6
local WORKSPACE_GAP = 8

local workspace_header_opts = { right_w = 0 }

local TRANSPARENT = { 0, 0, 0, 0 }
---@type DropdownOpts
local WORKSPACE_DROPDOWN_OPTS = {
	styles = {
		backing = {
			neutral = { color = TRANSPARENT },
			hover = { color = TRANSPARENT },
			active = { color = { 255, 65, 65, 65 } },
		},
		outline = { neutral = false, hover = false, active = true },

		arrow = {
			neutral = { color = TRANSPARENT },
			hover = { color = TRANSPARENT },
			active = { color = { 255, 65, 65, 65 } },
		},
	},
}

local DODGE_PAD = 100

local CLEAR_GAP = 8

local PLACE = {
	MIN_COVER = 1 / 3, 
	TARGET_WEIGHT = 1, 
	BLOCKS_WEIGHT = 0.6, 
	TRAVEL_WEIGHT = 0.5, 
	MAX_TRAVEL = 1 / 3, 
	OVER_TRAVEL = 2, 
}

local SCREEN_MARGIN = 8

local MIN_BODY_CAP = 200

---@class PropertyPanelState
---@field form PropertyFormState
---@field side_toolbar SideToolbarState
---@field side_items SideToolbarItem[]|nil  the block's or the group's actions; nil = no toolbar
---@field on_side_press fun(item: SideToolbarItem)
---@field form_block Block|nil     the editable block the selection is in (block or node level)
---@field form_group FolderData|nil  the selected group's record, when it is the user's to save
---@field actions_for Block|FolderData|nil  what side_items was built for
---@field script_broken boolean|nil  form_block's script was broken last frame
---@field guides_revision integer|nil  the Guides.revision the guides' form was built at
---@field workspace_record Block|FolderData|nil  what the title bar's workspace selector edits
---@field workspace_ctrl FormControl|nil         built once per record (its popup is keyed by it)
---@field dodge boolean|nil       hold the panel back one frame, then move it clear of the cursor
---@field clear_blocks boolean|nil  next frame, move the panel off the Blocks panel (a tree row press)
---@field clear_target boolean|nil  next frame, move the panel off the selection (a canvas press)

local PropertyPanel = {}

---@param on_action fun(ctrl: FormControl)  a side toolbar action button was pressed
---@return PropertyPanelState
function PropertyPanel.new(on_action)
	return {
		form = PropertyForm.new(),
		side_toolbar = SideToolbar.new({
			id = "property_side",
			open_key = "editor_property_side_toolbar_open",
			tab_h = PANEL.TITLE_H,
			edge = 3, 
		}),
		on_side_press = function(item)
			on_action(item.action)
		end,
	}
end

---@return number
function PropertyPanel.width()
	return PropertyForm.label_column_on() and PANEL.DESIGNER_WIDTH_LABELLED or PANEL.DESIGNER_WIDTH
end

---@param actions FormControl[]
---@return SideToolbarItem[]
local function side_items(actions)
	local items = {}
	for i = 1, #actions do
		local action = actions[i]
		local opts = { shape = "round" }
		for key, value in pairs(action.button_opts or opts) do
			opts[key] = value
		end
		opts.styles = ToolbarConstants.ICON_BUTTON_STYLES
		opts.disabled = action.disabled
		opts.tooltip = action.tooltip
		items[i] = { id = action.id, w = action.w, text = action.text, opts = opts, action = action }
	end
	return items
end

---@param state PropertyPanelState
local function sync_side_toolbar(state)
	local block = state.form_block
	local target = block or state.form_group
	if state.actions_for ~= target then
		state.actions_for = target
		local actions = (block and BlockForm.toolbar_actions(block)) or (target and FolderForm.toolbar_actions(target))
		state.side_items = actions and side_items(actions) or nil
		state.script_broken = false
	end

	local broken = block ~= nil and block.script_error ~= nil and block:script_error() and true or false
	if broken and not state.script_broken then
		SideToolbar.unfold(state.side_toolbar)
	end
	state.script_broken = broken
end

---@param state PropertyPanelState
---@param record Block|FolderData|nil
---@param owner Block|false
local function sync_workspace(state, record, owner)
	if state.workspace_record == record then
		return
	end
	state.workspace_record = record
	state.workspace_ctrl = record and BlockSaveForm.header_workspace(record) or nil
	if state.workspace_ctrl then
		state.workspace_ctrl.owner = owner
	end
end

---@param state PropertyPanelState
function PropertyPanel.invalidate(state)
	PropertyForm.invalidate(state.form)
	state.form_block, state.form_group = nil, nil
	sync_side_toolbar(state)
	sync_workspace(state, nil, false)
end

---@param state PropertyPanelState
---@param panel EditorPanel
---@param ui_renderer table|nil
---@param frame integer|nil
local function lay_out_form(state, panel, ui_renderer, frame)
	local _, screen_h = HudScale.screen()
	local room = screen_h - SCREEN_MARGIN - panel.y - PANEL.TITLE_H - PANEL.PAD * 2
	PropertyForm.layout(state.form, panel, ui_renderer, math.max(MIN_BODY_CAP, room), frame)
end

---@param state PropertyPanelState
---@param selection SelectionState
---@param panel EditorPanel
---@param ui_renderer table|nil
---@param frame integer|nil  the editor's frame counter (see PropertyForm.layout)
function PropertyPanel.layout(state, selection, panel, ui_renderer, frame)

	if selection.multi.armed then
		PropertyPanel.invalidate(state)
		return
	end
	if selection.sel_guides then
		PropertyPanel.layout_guides(state, panel, ui_renderer, frame)
		return
	end
	local folder = selection.sel_folder
	local block = not folder and selection.sel_block and Session.block_at(selection.sel_block) or nil

	if Session.is_trashed(block) then
		PropertyPanel.invalidate(state)
		return
	end

	local mod_block = Session.is_mod_block(block)
	local node = not mod_block and block and selection.sel_node and block.nodes[selection.sel_node] or nil
	local owner = folder or node or (block and (mod_block or selection.sel_node == nil) and block) or nil
	if not owner then
		PropertyPanel.invalidate(state)
		return
	end

	state.form_block = block

	state.form_group = folder and FolderForm.savable_record(folder.name) or nil
	sync_side_toolbar(state)
	local workspace_block = not mod_block and block or nil
	sync_workspace(state, state.form_group or workspace_block, workspace_block or false)

	local mode = folder and ("folder:" .. tostring(folder.name)) or nil

	if PropertyForm.stale(state.form, owner, mode) or state.form.owner ~= (block or false) then
		local sections
		if folder then
			sections = FolderForm.build(folder)
		elseif node then
			local node_type = NodeTypes.get(node.type)
			local prefix = tostring(selection.sel_block) .. ":" .. tostring(selection.sel_node)
			sections = NodeForm.build(node, node_type, prefix, block)
		else
			sections = BlockForm.build(block)
		end

		PropertyForm.set_sections(state.form, owner, mode, sections, block or false)
	end

	lay_out_form(state, panel, ui_renderer, frame)
end

---@param state PropertyPanelState
---@param panel EditorPanel
---@param ui_renderer table|nil
---@param frame integer|nil
function PropertyPanel.layout_guides(state, panel, ui_renderer, frame)
	state.form_block, state.form_group = nil, nil
	sync_side_toolbar(state)
	sync_workspace(state, nil, false)
	local revision = Guides.revision()
	if PropertyForm.stale(state.form, GuidesForm.OWNER, "guides") or state.guides_revision ~= revision then
		state.guides_revision = revision
		PropertyForm.set_sections(state.form, GuidesForm.OWNER, "guides", GuidesForm.build(), false)
	end
	lay_out_form(state, panel, ui_renderer, frame)
end

---@param state PropertyPanelState
---@return boolean
function PropertyPanel.visible(state)
	return not state.dodge and state.form.form ~= nil
end

---@param state PropertyPanelState
---@return number
function PropertyPanel.height(state)
	local form_state = state.form
	local body_h = form_state.form and form_state.body_h or PANEL.MIN_H
	return PANEL.TITLE_H + PANEL.PAD + body_h + PANEL.PAD
end

---@param state PropertyPanelState
function PropertyPanel.arm_dodge(state)
	if not PropertyPanel.visible(state) then
		state.dodge = true
	end
end

---@param state PropertyPanelState
---@param panel EditorPanel
---@param cursor_x number
---@param cursor_y number
---@return boolean moved  the caller persists the new position
function PropertyPanel.dodge_cursor(state, panel, cursor_x, cursor_y)
	state.dodge = nil
	if not PropertyPanel.visible(state) then
		return false
	end
	local bottom = panel.y + PropertyPanel.height(state)
	if not Geometry.point_in(cursor_x, cursor_y, panel.x, panel.y, panel.x + panel.w, bottom) then
		return false
	end
	local screen_w = HudScale.screen()
	local max_x = screen_w - panel.w
	local right, left = cursor_x + DODGE_PAD, cursor_x - DODGE_PAD - panel.w
	local to = (right <= max_x and right) or (left >= 0 and left) or nil
	if not to then
		return false
	end
	panel.x = to
	return true
end

---@param state PropertyPanelState
---@param panel EditorPanel
---@param other EditorPanel
---@param other_h number
---@return boolean moved  the caller persists the new position
function PropertyPanel.clear_panel(state, panel, other, other_h)
	state.clear_blocks = nil
	if not PropertyPanel.visible(state) then
		return false
	end
	local other_right = other.x + other.w
	local overlaps = panel.x < other_right
		and panel.x + panel.w > other.x
		and panel.y < other.y + other_h
		and panel.y + PropertyPanel.height(state) > other.y
	if not overlaps then
		return false
	end
	local screen_w = HudScale.screen()
	local room_right = screen_w - other_right
	local to
	if room_right >= other.x then
		to = other_right + CLEAR_GAP
	else
		to = other.x - CLEAR_GAP - panel.w
	end
	if to < 0 or to + panel.w > screen_w then
		return false
	end
	panel.x = to
	return true
end

local function covered(r, x, y, w, h)
	local area = (r[3] - r[1]) * (r[4] - r[2])
	if area <= 0 then
		return 0
	end
	local ow = math.min(x + w, r[3]) - math.max(x, r[1])
	local oh = math.min(y + h, r[4]) - math.max(y, r[2])
	if ow <= 0 or oh <= 0 then
		return 0
	end
	return ow * oh / area
end

---@param target number[]  x0, y0, x1, y1 of the pressed block / node, screen px
---@param blocks number[]  x0, y0, x1, y1 of the Blocks panel
---@return number|nil
function PropertyPanel.best_x(x, y, w, h, target, cursor_x, cursor_y, blocks, screen_w)
	local function over_cursor(px)
		return cursor_x >= px and cursor_x <= px + w and cursor_y >= y and cursor_y <= y + h
	end
	if not over_cursor(x) and covered(target, x, y, w, h) <= PLACE.MIN_COVER then
		return nil
	end
	local function cost(px)
		local travel = math.abs(px - x) / screen_w
		local over = travel > PLACE.MAX_TRAVEL and PLACE.OVER_TRAVEL or 0
		return covered(target, px, y, w, h) * PLACE.TARGET_WEIGHT
			+ covered(blocks, px, y, w, h) * PLACE.BLOCKS_WEIGHT
			+ travel * PLACE.TRAVEL_WEIGHT
			+ over
	end
	local candidates = {
		x,
		target[1] - CLEAR_GAP - w,
		target[3] + CLEAR_GAP,
		cursor_x - DODGE_PAD - w,
		cursor_x + DODGE_PAD,
		SCREEN_MARGIN,
		screen_w - SCREEN_MARGIN - w,
		blocks[1] - CLEAR_GAP - w,
		blocks[3] + CLEAR_GAP,
	}
	local best, best_cost
	for i = 1, #candidates do
		local px = candidates[i]
		if px >= 0 and px + w <= screen_w and not over_cursor(px) then
			local c = cost(px)
			if not best_cost or c < best_cost then
				best, best_cost = px, c
			end
		end
	end
	if best == x then
		return nil
	end
	return best
end

---@param state PropertyPanelState
---@param panel EditorPanel
---@return boolean moved  the caller persists the new position
function PropertyPanel.clear_target(state, panel, target, cursor_x, cursor_y, blocks)
	state.clear_target = nil
	if not PropertyPanel.visible(state) then
		return false
	end
	local screen_w = HudScale.screen()
	local h = PropertyPanel.height(state)
	local to = PropertyPanel.best_x(panel.x, panel.y, panel.w, h, target, cursor_x, cursor_y, blocks, screen_w)
	if not to then
		return false
	end
	panel.x = to
	return true
end

---@param state PropertyPanelState
---@param panel EditorPanel
---@return SideToolbarLayout|nil
function PropertyPanel.side_layout(state, panel)
	if not (state.side_items and PropertyPanel.visible(state)) then
		return nil
	end
	local lay = SideToolbar.layout(state.side_toolbar, panel.x, panel.w, panel.y, state.side_items)
	return lay.open and lay or nil
end

---@param d Draw
---@param panel EditorPanel
---@param pressed boolean
function PropertyPanel.press(d, panel, pressed)
	if pressed and d.hot_id_prev == panel then
		PropertyForm.press_background()
	end
end

---@param d Draw
---@param state PropertyPanelState
---@param panel EditorPanel
---@param z number
---@param dragging boolean  the panel's title bar is being dragged
---@param field_ctx FieldCtx
function PropertyPanel.draw(d, state, panel, z, dragging, field_ctx)
	if not PropertyPanel.visible(state) then
		return
	end
	PanelBody.draw(d, panel, PropertyPanel.height(state), z)
	local workspace = state.workspace_ctrl
	local workspace_w = 0
	if workspace then
		local name_w = TextMetrics.measure(d.ui_renderer, Dropdown.selected_label(workspace))
		workspace_w = math.min(
			math.ceil(name_w) + WORKSPACE_TEXT_PAD + PANEL.STEP_W,
			math.floor(panel.w * WORKSPACE_MAX_SHARE)
		)
		workspace_header_opts.right_w = workspace_w + WORKSPACE_GAP
	end
	PanelHeader.draw(d, panel, z, dragging, workspace and workspace_header_opts or nil)
	if workspace then

		local box = {
			x = panel.x + panel.w - workspace_w - PANEL.PAD,
			y = panel.y + math.floor((PANEL.TITLE_H - PANEL.FIELD_H) * 0.5),
			w = workspace_w,
			h = PANEL.FIELD_H,
		}
		Kinds.draw_dropdown(d, workspace, box, z + 3, WORKSPACE_DROPDOWN_OPTS)
	end
	if state.side_items then

		SideToolbar.draw(d, state.side_toolbar, panel, z - 4, panel.y, state.side_items, state.on_side_press)
	end
	PropertyForm.draw(d, state.form, z + 2, field_ctx)

	SidePanel.draw(d, state.form.built_for, panel, PropertyPanel.height(state), z, field_ctx)
	FeatureNotice.draw(d, "properties", panel, PropertyPanel.height(state), z)
end

mod.hud_studio_property_panel_component = PropertyPanel

return PropertyPanel
