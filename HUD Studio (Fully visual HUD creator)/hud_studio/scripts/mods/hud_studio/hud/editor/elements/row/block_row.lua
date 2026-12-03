
local mod = get_mod("hud_studio")

if mod.hud_studio_block_row_component then
	return mod.hud_studio_block_row_component
end

local Row = mod:core(mod.hud_studio_row_component, "hud/editor/elements/row/row")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local Session = mod:core(mod.hud_studio_session, "document/session")

local Block = {}

local hidden_chip_ids = setmetatable({}, { __mode = "k" })
local mod_chip_ids = setmetatable({}, { __mode = "k" })

local function chip_id(store, block)
	local id = store[block]
	if not id then
		id = {}
		store[block] = id
	end
	return id
end

local MOD_CHIP_TOOLTIP = mod:localize("block_row_mod_chip_tooltip")

function Block.draw(d, block, x, row_y, w, z, state)
	local indent, trashed = state.indent, state.trashed
	Row.draw(d, x, row_y, w, z, {
		label = Block.label(block, state.show_raw),
		row_color = block.row_color,

		tag = (block.row_tag or state.editing) and {
			text = block.row_tag,
			key = block,
			on_press = not trashed and state.on_tag_press or nil,
			block_index = state.block_index,
		} or nil,

		caret = { open = not state.collapsed, disabled = Session.is_mod_block(block) },

		lock = block.locked and not trashed and {
			id = state.lock_id,
			on_unlock = state.on_unlock,
			block_index = state.block_index,
		} or nil,

		selected = state.selected,
		hovered = state.hovered,
		editing = state.editing,
		indent = indent,

		tree = (indent and indent > 0) and { last = state.last or false } or nil,

		chips = Block.chips(block, state.hide_hidden and not trashed, state.is_hidden),
		unsaved = Session.block_unsaved(block),

		eye = not trashed and {
			id = block,
			is_block = true,
			dynamic = Visibility.block_is_dynamic(block),
			on = Visibility.block_shown(block),
			state = Visibility.block_eye_state(block),
			on_toggle = state.on_toggle,
			on_set_state = state.on_set_state,
			error = state.script_error,
		} or nil,
	})
end

local CHIP_COLORS = {
	MOD = { 255, 255, 200, 255 },
	HIDDEN = { 255, 250, 190, 90 },
}

function Block.chips(block, hide_hidden, is_hidden)
	local origin = Session.is_mod_block(block) and block.origin or nil
	if not origin and not hide_hidden then
		return nil
	end

	local chips = {}
	if origin then
		chips[#chips + 1] = {
			id = chip_id(mod_chip_ids, block),
			text = mod:localize("block_row_mod_chip_text"),
			tooltip = MOD_CHIP_TOOLTIP,
			show = true,
			color = CHIP_COLORS.MOD,
		}
	end

	if hide_hidden then
		chips[#chips + 1] = {
			id = chip_id(hidden_chip_ids, block),
			text = mod:localize("block_row_hidden_chip_text"),
			tooltip = mod:localize("block_row_hidden_chip_tooltip"),
			show = is_hidden and true or false,
			color = CHIP_COLORS.HIDDEN,
		}
	end
	return chips
end

function Block.label(block, show_raw)
	if not block then
		return "?"
	end
	if not show_raw and block.label and block.label ~= "" then
		return block.label
	end
	if block.name and block.name ~= "" then
		return block.name
	end
	return "?"
end

mod.hud_studio_block_row_component = Block

return Block
