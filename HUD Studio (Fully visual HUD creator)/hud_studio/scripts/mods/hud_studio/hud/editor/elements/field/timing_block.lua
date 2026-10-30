
local mod = get_mod("hud_studio")

if mod.hud_studio_timing_block_component then
	return mod.hud_studio_timing_block_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local PropertyCard = mod:core(mod.hud_studio_property_card_component, "hud/editor/elements/field/property_card")
local Numeric = mod:core(mod.hud_studio_numeric_component, "hud/editor/elements/field/numeric")
local Dropdown = mod:core(mod.hud_studio_dropdown_component, "hud/editor/elements/field/dropdown")

local PANEL = C.PANEL

local INDENT = PANEL.LABEL_COL_W + PANEL.COL_GAP 
local EASE_W = 110

---@type PropertyCardParts
local function numeric_parts(_, x, y, w, h)
	return Numeric.parts(x, y, w, h)
end

local TimingBlock = {}

TimingBlock.HEIGHT = PropertyCard.BAR_HEIGHT + PropertyCard.COLUMNS_HEIGHT + PropertyCard.MARGIN

function TimingBlock.parts(x, y, w, h, ctrl)

	local bar = PropertyCard.bar(x + INDENT, y, w - INDENT + PANEL.PAD)
	local ease = PropertyCard.bar_member(bar, ctrl.ease, EASE_W, Dropdown.parts)
	ease.dropdown_opts = PropertyCard.BAR_DROPDOWN_OPTS
	return {
		bar = bar,
		title = PropertyCard.bar_title(bar),
		ease = ease,
		columns = PropertyCard.columns(bar, ctrl.members, numeric_parts),
	}
end

function TimingBlock.draw_frame(d, ctrl, parts, z)
	local member_z = PropertyCard.draw_bar(d, parts.bar, parts.title, ctrl.title, z, ctrl.icon, PropertyCard.EDGE_UV)
	PropertyCard.draw_column_icons(d, parts.columns, member_z)
	return member_z
end

mod.hud_studio_timing_block_component = TimingBlock

return TimingBlock
