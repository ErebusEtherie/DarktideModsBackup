---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_anchor_grids then
	return mod.hud_studio_anchor_grids
end

local Block = mod:core(mod.hud_studio_block, "blocks/block")
local Session = mod:core(mod.hud_studio_session, "document/session")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")

---@class AnchorGrids
local AnchorGrids = {}

local ANCHOR_GRID = {
	{ id = "top_left", column = 0, row = 0 },
	{ id = "top", column = 1, row = 0 },
	{ id = "top_right", column = 2, row = 0 },
	{ id = "left", column = 0, row = 1 },
	{ id = "center", column = 1, row = 1 },
	{ id = "right", column = 2, row = 1 },
	{ id = "bottom_left", column = 0, row = 2 },
	{ id = "bottom", column = 1, row = 2 },
	{ id = "bottom_right", column = 2, row = 2 },
}
---@type table<string, { id: string, column: integer, row: integer }>
local ANCHOR_GRID_BY_ID = {}
for i = 1, #ANCHOR_GRID do
	ANCHOR_GRID_BY_ID[ANCHOR_GRID[i].id] = ANCHOR_GRID[i]
end

local ANCHOR_GRID_CONFIG = { columns = 3 }
---@type DropdownGridOption
local ANCHOR_SPACER = { is_spacer = true }

local ANCHOR_FRAME_COLOR = { 255, 120, 120, 120 }
local ANCHOR_DOT_COLOR = { 255, 225, 225, 225 }
local ANCHOR_CELL_INSET = 2

local ANCHOR_DOT_FRACTION = 0.26
local ANCHOR_DOT_MIN = 3

---@param d Draw
local function draw_frame(d, x, y, z, w, h, color)
	d:rect(x, y, z, w, 1, color)
	d:rect(x, y + h - 1, z, w, 1, color)
	d:rect(x, y, z, 1, h, color)
	d:rect(x + w - 1, y, z, 1, h, color)
end

---@param d Draw
---@return number dot_x, number dot_y, number dot_size
local function draw_anchor_frame(d, slot_x, slot_y, slot_z, slot_w, slot_h, column, row)
	local frame_x, frame_y = slot_x + ANCHOR_CELL_INSET, slot_y + ANCHOR_CELL_INSET
	local frame_w, frame_h = slot_w - ANCHOR_CELL_INSET * 2, slot_h - ANCHOR_CELL_INSET * 2
	draw_frame(d, frame_x, frame_y, slot_z, frame_w, frame_h, ANCHOR_FRAME_COLOR)
	local dot = math.max(ANCHOR_DOT_MIN, math.floor(math.min(frame_w, frame_h) * ANCHOR_DOT_FRACTION))
	return frame_x + (frame_w - dot) * column * 0.5, frame_y + (frame_h - dot) * row * 0.5, dot
end

---@param column integer
---@param row integer
---@return DropdownGridSlotDrawCallback
local function anchor_slot_draw(column, row)
	return function(slot_x, slot_y, slot_z, slot_w, slot_h, slot_state)
		local d = slot_state.draw
		local dot_x, dot_y, dot = draw_anchor_frame(d, slot_x, slot_y, slot_z, slot_w, slot_h, column, row)
		d:rect(dot_x, dot_y, slot_z + 1, dot, dot, ANCHOR_DOT_COLOR)
	end
end

---@type DropdownGridOption[]
local ANCHOR_POINT_OPTIONS = {}
for i = 1, #ANCHOR_GRID do
	local point = ANCHOR_GRID[i]
	ANCHOR_POINT_OPTIONS[i] = {
		value = point.id,
		text = mod:localize("anchor_" .. point.id),
		slot_draw = anchor_slot_draw(point.column, point.row),
	}
end

---@param lead DropdownGridOption
---@return DropdownGridOption[]
local function anchor_grid_options(lead)
	local options = { lead, ANCHOR_SPACER, ANCHOR_SPACER }
	for i = 1, #ANCHOR_POINT_OPTIONS do
		options[#options + 1] = ANCHOR_POINT_OPTIONS[i]
	end
	return options
end

---@type DropdownGridOption
local ORIGIN_OPTION = {
	value = Block.SCALE_ANCHOR_ABSENT,

	text = mod:localize("anchor_" .. Block.SCALE_ANCHOR_ABSENT),
	slot_draw = function(slot_x, slot_y, slot_z, slot_w, slot_h, slot_state)
		local d = slot_state.draw
		local dot_x, dot_y, dot = draw_anchor_frame(d, slot_x, slot_y, slot_z, slot_w, slot_h, 1, 1)
		local arm = dot
		local centre_x, centre_y = math.floor(dot_x + dot * 0.5), math.floor(dot_y + dot * 0.5)
		d:rect(centre_x - arm, centre_y, slot_z + 1, arm * 2 + 1, 1, ANCHOR_DOT_COLOR)
		d:rect(centre_x, centre_y - arm, slot_z + 1, 1, arm * 2 + 1, ANCHOR_DOT_COLOR)
	end,
}

local ANCHOR_OPTIONS = anchor_grid_options(ORIGIN_OPTION)

---@param block Block
---@return FormControl
function AnchorGrids.screen_anchor_row(block)

	---@type DropdownGridOption
	local automatic = {
		value = Block.SCREEN_ANCHOR_AUTO,
		text = mod:localize("anchor_auto"),
		slot_draw = function(slot_x, slot_y, slot_z, slot_w, slot_h, slot_state)
			local d = slot_state.draw
			local point = ANCHOR_GRID_BY_ID[Block.current_screen_anchor(block)] or ANCHOR_GRID_BY_ID.center
			local dot_x, dot_y, dot =
				draw_anchor_frame(d, slot_x, slot_y, slot_z, slot_w, slot_h, point.column, point.row)
			draw_frame(d, dot_x, dot_y, slot_z + 1, dot, dot, ANCHOR_DOT_COLOR)
		end,
	}
	local options = anchor_grid_options(automatic)

	return Control.dropdown({
		label = mod:localize("field_label_screen_anchor"),
		tooltip = { id = "field_screen_anchor_tooltip" },
		token = "block/export.screen_anchor",
		dropdown_grid = ANCHOR_GRID_CONFIG,
		options = function()

			automatic.text =
				mod:localize("anchor_auto_derived", mod:localize("anchor_" .. Block.current_screen_anchor(block)))
			return options
		end,
		get = function()
			return block.screen_anchor or Block.SCREEN_ANCHOR_AUTO
		end,

		set = function(value)
			Block.set_screen_anchor(block, value)
		end,
	})
end

---@param block Block
---@return FormControl
function AnchorGrids.scale_anchor_dropdown(block)
	local function current()

		return block.scale_anchor or Block.SCALE_ANCHOR_ABSENT
	end

	return Control.dropdown({
		label = mod:localize("b_form_scale_anchor"),
		token = "block/scale.anchor",
		dropdown_grid = ANCHOR_GRID_CONFIG,
		options = function()
			return ANCHOR_OPTIONS
		end,
		get = current,

		set = function(value)
			Block.set_scale_anchor(block, value, Session.scale_of(block))
		end,
		tooltip = { id = "b_form_scale_anchor_tooltip" },
	})
end

---@param cursor { get: fun(): Binding|nil, ensure: fun(): Binding }  the size field's binding
---@param mode_get fun(): string
---@param token string
---@return FormControl
function AnchorGrids.size_anchor_dropdown(cursor, mode_get, token)
	return Control.dropdown({
		token = token,
		dropdown_grid = ANCHOR_GRID_CONFIG,
		options = function()
			return ANCHOR_OPTIONS
		end,
		get = function()
			local rec = cursor.get()
			return rec and rec.anchor or Block.SCALE_ANCHOR_ABSENT
		end,

		set = function(value)
			cursor.ensure().anchor = value ~= Block.SCALE_ANCHOR_ABSENT and value or nil
		end,
		hidden = function()
			return mode_get() ~= "code"
		end,
		tooltip = { id = "field_size_anchor_tooltip" },
	})
end

mod.hud_studio_anchor_grids = AnchorGrids

return AnchorGrids
