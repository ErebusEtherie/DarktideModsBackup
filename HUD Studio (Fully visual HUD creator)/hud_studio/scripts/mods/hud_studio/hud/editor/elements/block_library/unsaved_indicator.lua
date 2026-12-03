---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_unsaved_indicator_component then
	return mod.hud_studio_unsaved_indicator_component
end

local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")

---@class UnsavedIndicatorComponent
local UnsavedIndicatorComponent = {}

local MATERIAL = "content/ui/materials/symbols/new_item_indicator"
local COLOR = Color.orange(220, true)
local SIZE = 34
local OFFSET = math.floor(SIZE / 2)
local VIS_OFFSET = (OFFSET / 2) + 4
local NUDGE = 2

function UnsavedIndicatorComponent.draw(d, x, y, z, target_w, opts)
	x = (x - OFFSET - NUDGE) + target_w
	y = y - OFFSET + NUDGE + 1

	if opts and opts.draw_tooltip and d:in_rect(x + VIS_OFFSET, y + VIS_OFFSET, 10, 10) then
		Tooltip.draw(d, {
			id = "block_row_unsaved_tooltip",
		})
	end
	d:texture(MATERIAL, x, y, z, SIZE, SIZE, COLOR)
end

mod.hud_studio_unsaved_indicator_component = UnsavedIndicatorComponent

return UnsavedIndicatorComponent
