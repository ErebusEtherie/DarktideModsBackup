
local mod = get_mod("hud_studio")

if mod.hud_studio_folder_row_component then
	return mod.hud_studio_folder_row_component
end

local Row = mod:core(mod.hud_studio_row_component, "hud/editor/elements/row/row")
local Session = mod:core(mod.hud_studio_session, "document/session")
local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")

local Folder = {}

local GROUP_ICON = { draw = EditorIcons.draw_group_icon, color = { 255, 255, 255, 255 } }

local eye_ids = {}
local mod_chip_ids = {}

local MOD_CHIP_TEXT = mod:localize("block_row_mod_chip_text")
local MOD_CHIP_TOOLTIP = mod:localize("block_row_mod_chip_tooltip")
local MOD_CHIP_COLOR = { 255, 255, 200, 255 }

local function id_for(store, name)
	local id = store[name]
	if not id then
		id = {}
		store[name] = id
	end
	return id
end

function Folder.label(name)
	if type(name) ~= "string" or name == "" then
		return "?"
	end
	if Session.is_trash_folder(name) then

		local count = Session.trash_count()
		if count > 0 then
			return mod:localize("f_row_title_filled", count) 
		end
		return mod:localize("f_row_title")
	end
	return name
end

function Folder.draw(d, name, x, row_y, w, z, selected, hovered, on_toggle, collapsed, editing, is_mod, on_tag_press)

	local is_trash = Session.is_trash_folder(name)

	local record = Session.folder_record(name)

	Row.draw(d, x, row_y, w, z, {
		label = Folder.label(name),
		row_color = record and record.row_color,

		tag = record and (record.row_tag or editing) and {
			text = record.row_tag,
			key = name,
			on_press = on_tag_press,
			folder = name,
		} or nil,

		caret = not is_trash and { open = not collapsed } or nil,
		trash_folder = is_trash and { open = not collapsed } or nil,
		icon = not is_trash and GROUP_ICON or nil,
		selected = selected,
		hovered = hovered,
		editing = editing,
		unsaved = record and Session.edited_saves(BlockLibrary.workspace_of(record))[record.save_name],

		chip = is_mod and {
			id = id_for(mod_chip_ids, name),
			text = MOD_CHIP_TEXT,
			tooltip = MOD_CHIP_TOOLTIP,
			show = true,
			color = MOD_CHIP_COLOR,
		} or nil,
		eye = not is_trash and {
			id = id_for(eye_ids, name),
			is_block = true,

			dynamic = false,
			on = Session.folder_shown(name),
			on_toggle = on_toggle,
			tooltip = function(on)
				return on and "Hide Group (hides every block in it)" or "Show Group"
			end,
		} or nil,
	})
end

mod.hud_studio_folder_row_component = Folder

return Folder
