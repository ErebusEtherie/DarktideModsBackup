
local mod = get_mod("hud_studio")

if mod.hud_studio_blank_folder_row_component then
	return mod.hud_studio_blank_folder_row_component
end

local Row = mod:core(mod.hud_studio_row_component, "hud/editor/elements/row/row")

local GHOST_ALPHA = 0.3

local Folder = {}

function Folder.draw(d, x, row_y, w, z, ghost)
	if not ghost then
		return
	end
	local alpha = d:alpha()
	d:set_alpha(alpha * GHOST_ALPHA)

	Row.draw(d, x, row_y, w, z, { label = "", indent = Row.ROW_INDENT, tree = { last = true }, is_ghost_row = true })
	d:set_alpha(alpha)
end

mod.hud_studio_blank_folder_row_component = Folder

return Folder
