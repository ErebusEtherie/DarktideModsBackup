---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_context_menu_registry then
	return mod.hud_studio_context_menu_registry
end

local Icons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local ScriptList = mod:core(mod.hud_studio_ide_script_list_component, "hud/editor/elements/ide/ide_script_list")
local NodeRow = mod:core(mod.hud_studio_node_row_component, "hud/editor/elements/row/node_row")
local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")

---@class ContextMenuItem
---@field id string|nil
---@field label string|nil
---@field icon_draw function|nil
---@field slot integer|nil               a toolbar tool's fixed position (1..slots)
---@field slots integer|nil              a toolbar item's slot count; nil == the panel's default
---@field toolbar ContextMenuItem[]|nil  a strip of icon tools (each with a `slot`), drawn in place
---@field children ContextMenuItem[]|nil hovering the row opens these beside the card
---@field checked boolean|nil            a child row that is the current choice
---@field highlighted boolean|nil        a row for the right-clicked thing, drawn darker
---@field heading string|nil             a group title
---@field sep boolean|nil                a spacer

---@class ContextMenuGrouping
---@field first integer|nil  the selected nodes are adjacent: they span first..last
---@field last integer|nil
---@field run_first integer|nil  the right-clicked node's group spans run_first..run_last; nil = not in one
---@field run_last integer|nil
---@field whole boolean|nil  every member of that group is selected
---@field edge boolean|nil   selected alone, at the group's first or last slot: it can leave
---@field in_tree boolean    opened on a Blocks tree row (Duplicate Group / Remove From Group show only there)
---@field indices integer[]  the selected nodes
---@field unlock boolean     every one of them is locked: the Lock row unlocks

---@class ContextMenuMulti
---@field unlock boolean       every one is locked: the Lock row unlocks
---@field live boolean         one at least is not in the trash
---@field vis_dynamic boolean  one at least has an Auto eye position
---@field eye EyeState|nil     the eye position they all hold; nil when they differ

---@class ContextMenuRegistry
local ContextMenuRegistry = {}

local HEADING = {
	actions = { heading = mod:localize("cm_actions") },
	grouped_nodes = { heading = mod:localize("cm_grouped_nodes") },
	insert = { heading = mod:localize("cm_insert") },
	folder = { heading = mod:localize("cm_folder_heading") },
	block = { heading = mod:localize("cm_block_heading") },
	node = { heading = mod:localize("cm_node_heading") },
	library = { heading = mod:localize("cm_library") },
	tags = { heading = mod:localize("cm_tags") },
	field = { heading = mod:localize("cm_field") },
}

local INSERT_BLOCK =
	{ id = "add_block", label = mod:localize("cm_add_block"), icon_draw = Icons.draw_add_block_icon_simple }

local INSERT_NODES = {
	{
		id = "add_node_text",
		label = mod:localize("cm_add_node_text"),
		icon_draw = Icons.draw_add_text_node_icon_simple,
	},
	{
		id = "add_node_rect",
		label = mod:localize("cm_add_node_rect"),
		icon_draw = Icons.draw_add_rect_node_icon_simple,
	},
	{
		id = "add_node_progress_bar",
		label = mod:localize("cm_add_node_progress_bar"),
		icon_draw = Icons.draw_add_progress_bar_node_icon_simple,
	},
}

local INSERT_NODE_MENU = {
	id = "insert_node_menu",
	label = mod:localize("cm_insert_node_menu"),
	icon_draw = Icons.draw_insert_plus_icon,
	children = INSERT_NODES,
}

local SAVE_TO_LIBRARY =
	{ id = "save_to_library", label = mod:localize("cm_save_to_library"), icon_draw = Icons.draw_save_to_library_icon }

local Z_ORDER_TOOLBAR = {
	toolbar = {
		{
			id = "move_forward",
			label = mod:localize("cm_move_forward"),
			icon_draw = Icons.draw_move_forward_icon,
			slot = 1,
		},
		{
			id = "move_front",
			label = mod:localize("cm_move_front"),
			icon_draw = Icons.draw_move_to_front_icon,
			slot = 3,
		},
		{
			id = "move_backward",
			label = mod:localize("cm_move_backward"),
			icon_draw = Icons.draw_move_backward_icon,
			slot = 2,
		},
		{ id = "move_back", label = mod:localize("cm_move_back"), icon_draw = Icons.draw_move_to_back_icon, slot = 4 },
	},
}

local ROW_COLOR_SLOTS = 5
local SWATCH_INSET = 4

local function swatch_icon(color)
	return function(d, x, y, z, w, h)
		local size = h - SWATCH_INSET * 2
		d:rect_rounded(x + math.floor((w - size) / 2), y + SWATCH_INSET, z + 1, size, size, color)
	end
end

local function no_color_icon(d, x, y, z, w, h, color)
	local size = h - SWATCH_INSET * 2
	local box_x, box_y = x + math.floor((w - size) / 2), y + SWATCH_INSET
	d:outline(box_x, box_y, z + 1, size, size, color)
end

local ROW_COLOR_MENU
do
	local swatches = {}
	for i, entry in ipairs(C.ROW_COLORS) do
		swatches[i] = {
			id = "row_color_" .. entry.id,
			label = mod:localize("cm_row_color_" .. entry.id),
			icon_draw = swatch_icon(entry.color),
		}
	end
	swatches[#swatches + 1] =
		{ id = "row_color_none", label = mod:localize("cm_row_color_none"), icon_draw = no_color_icon }
	local strips = {}
	for i, swatch in ipairs(swatches) do
		local strip_index = math.ceil(i / ROW_COLOR_SLOTS)
		local strip = strips[strip_index] or { toolbar = {}, slots = ROW_COLOR_SLOTS }
		strips[strip_index] = strip
		swatch.slot = (i - 1) % ROW_COLOR_SLOTS + 1
		strip.toolbar[#strip.toolbar + 1] = swatch
	end
	ROW_COLOR_MENU = {
		id = "row_color_menu",
		label = mod:localize("cm_row_color"),
		icon_draw = swatch_icon(C.ROW_COLORS[1].color),
		children = strips,
	}
end

local ROW_TAG_MENU = {
	id = "row_tag_menu",
	label = mod:localize("cm_row_tag"),
	icon_draw = Icons.draw_glyph_board_icon,
	children = {
		{ id = "row_tag_pick", label = mod:localize("cm_row_tag_pick"), icon_draw = Icons.draw_glyph_board_icon },
		{ id = "row_tag_none", label = mod:localize("cm_row_tag_none"), icon_draw = no_color_icon },
	},
}

local function with_tags(items)
	items[#items + 1] = HEADING.tags
	items[#items + 1] = ROW_COLOR_MENU
	items[#items + 1] = ROW_TAG_MENU
	return items
end

local RESET_BLOCK = { id = "reset_mod", label = mod:localize("cm_reset_block"), icon_draw = Icons.draw_restore_icon }
local RESET_GROUP = { id = "reset_mod", label = mod:localize("cm_reset_group"), icon_draw = Icons.draw_restore_icon }

local EDIT_SCRIPT =
	{ id = "edit_script", label = mod:localize("cm_edit_block_script"), icon_draw = Icons.draw_block_script_icon }

---@param block BlockData
---@param bi integer
---@return ContextMenuItem item, table[] scripts
function ContextMenuRegistry.scripts_item(block, bi)
	local block_scripts, node_groups = ScriptList.block_scripts(block, bi)
	local scripts = {}
	local function script_row(script)
		scripts[#scripts + 1] = script
		return { id = "script_" .. #scripts, label = script.label, icon_draw = Icons.draw_code_editor_icon }
	end

	local children = { EDIT_SCRIPT }
	for i = 1, #block_scripts do

		if not block_scripts[i].target.block_script then
			children[#children + 1] = script_row(block_scripts[i])
		end
	end
	for g = 1, #node_groups do
		local group = node_groups[g]
		local rows = {}
		for i = 1, #group.scripts do
			rows[i] = script_row(group.scripts[i])
		end
		children[#children + 1] = {
			id = "scripts_node_" .. group.ni,
			label = NodeRow.label(group.node),
			icon_draw = ScriptList.icon({ kind = "node", node_type = group.node.type }),
			children = rows,
		}
	end
	return {
		id = "scripts_menu",
		label = mod:localize("cm_scripts_menu"),
		icon_draw = Icons.draw_block_script_icon,
		children = children,
	},
		scripts
end

---@param block BlockData
---@param bi integer
---@param ni integer
---@return ContextMenuItem|nil item, table[]|nil scripts
function ContextMenuRegistry.node_scripts_item(block, bi, ni)
	local _, node_groups = ScriptList.block_scripts(block, bi)
	for g = 1, #node_groups do
		local group = node_groups[g]
		if group.ni == ni then
			local children = {}
			for i = 1, #group.scripts do
				children[i] =
					{ id = "script_" .. i, label = group.scripts[i].label, icon_draw = Icons.draw_code_editor_icon }
			end
			return {
				id = "scripts_menu",
				label = mod:localize("cm_edit_scripts_menu"),
				icon_draw = Icons.draw_block_script_icon,
				children = children,
			},
				group.scripts
		end
	end
	return nil, nil
end

local function append(dst, src)
	for i = 1, #src do
		dst[#dst + 1] = src[i]
	end
	return dst
end

---@param vis_on boolean
local function folder_visibility_item(vis_on)
	if vis_on then
		return {
			id = "visibility",
			label = mod:localize("cm_visibility_hide_folder"),
			icon_draw = Icons.draw_eye_visible_icon,
		}
	end
	return {
		id = "visibility",
		label = mod:localize("cm_visibility_show_folder"),
		icon_draw = Icons.draw_eye_hidden_icon,
	}
end

---@param vis_mode VisibilityMode|nil
---@param vis_dynamic boolean
---@param eye EyeState
local function visibility_item(vis_mode, vis_dynamic, eye)
	local children
	if vis_dynamic then
		children = {
			{
				id = "vis_auto",
				label = mod:localize("cm_vis_auto"),
				icon_draw = Icons.draw_eye_dynamic_icon,
				checked = eye == "auto",
			},
			{
				id = "vis_on",
				label = mod:localize("cm_vis_on"),
				icon_draw = Icons.draw_eye_force_visible_icon,
				checked = eye == "on",
			},
			{
				id = "vis_off",
				label = mod:localize("cm_vis_off"),
				icon_draw = Icons.draw_eye_force_hidden_icon,
				checked = eye == "off",
			},
		}
		if vis_mode == "code" then
			children[#children + 1] = { sep = true }
			children[#children + 1] =
				{ id = "vis_code", label = mod:localize("cm_vis_code"), icon_draw = Icons.draw_code_editor_icon }
		end
	else
		children = {
			{
				id = "vis_on",
				label = mod:localize("cm_vis_on"),
				icon_draw = Icons.draw_eye_visible_icon,
				checked = eye == "on",
			},
			{
				id = "vis_off",
				label = mod:localize("cm_vis_hide"),
				icon_draw = Icons.draw_eye_hidden_icon,
				checked = eye == "off",
			},
		}
	end

	local icon = (eye == "auto" and Icons.draw_eye_dynamic_icon)
		or (eye == "off" and (vis_dynamic and Icons.draw_eye_force_hidden_icon or Icons.draw_eye_hidden_icon))
		or (vis_dynamic and Icons.draw_eye_force_visible_icon or Icons.draw_eye_visible_icon)
	return { id = "visibility_menu", label = mod:localize("cm_visibility_menu"), icon_draw = icon, children = children }
end

local function canvas_items()
	return {
		HEADING.insert,
		INSERT_BLOCK,
		{ id = "add_guide_h", label = mod:localize("cm_add_guide_h"), icon_draw = Icons.draw_grid_icon },
		{ id = "add_guide_v", label = mod:localize("cm_add_guide_v"), icon_draw = Icons.draw_grid_icon },
	}
end

local function guide_items()
	return {
		HEADING.actions,
		{ id = "remove_guide", label = mod:localize("cm_remove_guide"), icon_draw = Icons.draw_trash_icon },
	}
end

local function trash_items()
	return {
		HEADING.actions,
		{ id = "empty_trash", label = mod:localize("cm_empty_trash"), icon_draw = Icons.draw_trash_icon },
	}
end

local function trashed_node_items()
	return {
		HEADING.actions,
		{ id = "restore_node", label = mod:localize("cm_restore_node"), icon_draw = Icons.draw_restore_icon },
		{ id = "purge_node", label = mod:localize("cm_purge_node"), icon_draw = Icons.draw_trash_icon },
	}
end

local function node_bin_items()
	return {
		HEADING.actions,
		{ id = "empty_node_bin", label = mod:localize("cm_empty_node_bin"), icon_draw = Icons.draw_trash_icon },
	}
end

local function trashed_block_items()
	return {
		HEADING.actions,
		{ id = "restore_block", label = mod:localize("cm_restore_block"), icon_draw = Icons.draw_restore_icon },
		{ id = "delete", label = mod:localize("cm_delete_block_permanently"), icon_draw = Icons.draw_trash_icon },
	}
end

local function folder_items(vis_on, locked, resettable)
	local items = {
		HEADING.folder,
		folder_visibility_item(vis_on),
		{ id = "duplicate", label = mod:localize("cm_duplicate_folder"), icon_draw = Icons.draw_copy_icon },
		{ id = "delete_folder", label = mod:localize("cm_delete_folder"), icon_draw = Icons.draw_trash_icon },
	}
	if locked then
		if resettable then
			items[#items + 1] = RESET_GROUP
		end
		return items
	end
	return append(items, {
		HEADING.insert,
		INSERT_BLOCK,
		HEADING.library,
		{
			id = "save_folder_to_library",
			label = mod:localize("cm_save_folder_to_library"),
			icon_draw = Icons.draw_save_to_library_icon,
		},
	})
end

local function block_items(vis_mode, vis_dynamic, eye, locked, grouped, padlocked, resettable, scripts)
	local items = {}

	append(items, {
		HEADING.actions,
		{
			id = "duplicate",
			label = mod:localize(grouped and "cm_duplicate_folder" or "cm_duplicate_block"),
			icon_draw = Icons.draw_copy_icon,
		},
	})
	if not grouped then
		items[#items + 1] =
			{ id = "delete", label = mod:localize("cm_delete_block"), icon_draw = Icons.draw_trash_icon }
	end
	if resettable then
		items[#items + 1] = grouped and RESET_GROUP or RESET_BLOCK
	end
	items[#items + 1] = {
		id = "lock_block",
		label = mod:localize(padlocked and "cm_unlock_block" or "cm_lock_block"),
		icon_draw = padlocked and Icons.draw_padlock_open_icon or Icons.draw_padlock_closed_icon,
	}
	if not locked then
		items[#items + 1] = Z_ORDER_TOOLBAR
	end

	items[#items + 1] = HEADING.block

	if not locked then
		items[#items + 1] = INSERT_NODE_MENU
	end

	append(items, {
		visibility_item(vis_mode, vis_dynamic, eye),
	})

	if scripts then
		items[#items + 1] = scripts
	end

	append(items, {
		HEADING.library,
		SAVE_TO_LIBRARY,
	})

	return items
end

---@param multi ContextMenuMulti
local function blocks_items(vis_dynamic, eye, multi)
	if not multi.live then
		return {
			HEADING.actions,
			{ id = "restore_blocks", label = mod:localize("cm_restore_blocks"), icon_draw = Icons.draw_restore_icon },
			{ id = "delete", label = mod:localize("cm_purge_blocks"), icon_draw = Icons.draw_trash_icon },
		}
	end
	return {
		HEADING.actions,
		{ id = "delete", label = mod:localize("cm_delete_blocks"), icon_draw = Icons.draw_trash_icon },
		{
			id = "lock_blocks",
			label = mod:localize(multi.unlock and "cm_unlock_blocks" or "cm_lock_blocks"),
			icon_draw = multi.unlock and Icons.draw_padlock_open_icon or Icons.draw_padlock_closed_icon,
		},
		visibility_item(nil, vis_dynamic, eye),
		HEADING.library,
		{
			id = "save_blocks_to_library",
			label = mod:localize("cm_save_blocks_to_library"),
			icon_draw = Icons.draw_save_to_library_icon,
		},
	}
end

---@param grouping ContextMenuGrouping|nil
---@param multi ContextMenuMulti|nil

local function node_items(vis_mode, vis_dynamic, eye, grouping, multi, scripts, locked)
	local items = {}

	local grouped = {}

	local in_tree = grouping and grouping.in_tree
	if multi and not (in_tree and grouping.whole) then
		grouped[#grouped + 1] =
			{ id = "duplicate_nodes", label = mod:localize("cm_duplicate_nodes"), icon_draw = Icons.draw_copy_icon }
	elseif in_tree and grouping.whole then
		grouped[#grouped + 1] =
			{ id = "duplicate_group", label = mod:localize("cm_duplicate_group"), icon_draw = Icons.draw_copy_icon }
	end
	if grouping and grouping.whole then
		grouped[#grouped + 1] = {
			id = "ungroup_nodes",
			label = mod:localize("cm_ungroup_nodes"),
			icon_draw = Icons.draw_node_group_icon_larger,
		}
	elseif in_tree and grouping.edge then
		grouped[#grouped + 1] = {
			id = "leave_group",
			label = mod:localize("cm_leave_group"),
			icon_draw = Icons.draw_node_group_icon_larger,
		}
	end
	if #grouped > 0 then
		items[1] = HEADING.grouped_nodes
		append(items, grouped)
	end

	items[#items + 1] = HEADING.actions
	if not multi then
		items[#items + 1] =
			{ id = "duplicate", label = mod:localize("cm_duplicate_node"), icon_draw = Icons.draw_copy_icon }
	end
	items[#items + 1] = {
		id = "delete",
		label = mod:localize(multi and "cm_delete_nodes" or "cm_delete_node"),
		icon_draw = Icons.draw_trash_icon,
	}
	if grouping and grouping.first then
		items[#items + 1] = {
			id = "group_nodes",
			label = mod:localize("cm_group_nodes"),
			icon_draw = Icons.draw_node_group_icon_larger,
		}
	end
	if grouping then
		items[#items + 1] = {
			id = "lock_nodes",
			label = mod:localize(
				(grouping.unlock and "cm_unlock_node" or "cm_lock_node") .. (#grouping.indices > 1 and "s" or "")
			),
			icon_draw = grouping.unlock and Icons.draw_padlock_open_icon or Icons.draw_padlock_closed_icon,
		}
	end
	items[#items + 1] = Z_ORDER_TOOLBAR

	append(items, {
		HEADING.block,
		INSERT_NODE_MENU,
	})
	if not locked then
		append(items, {
			HEADING.node,
			visibility_item(vis_mode, vis_dynamic, eye),
		})
	end
	if scripts then
		items[#items + 1] = scripts
	end

	append(items, {
		HEADING.library,
		SAVE_TO_LIBRARY,
	})

	return items
end

---@param target ContextMenuFieldTarget
---@return ContextMenuItem[] items
function ContextMenuRegistry.field_items(target)
	local items = {}

	local copy_label, paste_label = target.copy_row_label, target.paste_row_label
	if copy_label or paste_label then
		items[#items + 1] = { heading = target.row.name }
		if copy_label then
			items[#items + 1] = {
				id = "row_copy",
				label = mod:localize("cm_copy_field_value", copy_label),
				icon_draw = Icons.draw_copy_icon,
			}
		end
		if paste_label then
			items[#items + 1] = {
				id = "row_paste",
				label = mod:localize("cm_paste_field_value", paste_label),
				icon_draw = Icons.draw_paste_icon,
			}
		end
		if copy_label and target.row.code then
			items[#items + 1] = {
				id = "row_copy_code",
				label = mod:localize("cb_copy_code"),
				icon_draw = Icons.draw_copy_icon,
			}
		end
	end
	if target.ctrl then
		items[#items + 1] = HEADING.field
		items[#items + 1] = { id = "field_copy", label = mod:localize("cm_copy"), icon_draw = Icons.draw_copy_icon }
		if target.can_paste then
			items[#items + 1] =
				{ id = "field_paste", label = mod:localize("cm_paste"), icon_draw = Icons.draw_paste_icon }
		end
	end
	return items
end

ContextMenuRegistry.PROFILE_PICK_PREFIX = "profile_pick_"

---@param profiles ProfileEntry[]
---@param active string?            the active profile's id, nil for Default
---@param class_text table<string, string>  archetype id -> its emblem and name
---@return ContextMenuItem[] items
function ContextMenuRegistry.profile_items(profiles, active, class_text)
	local prefix = ContextMenuRegistry.PROFILE_PICK_PREFIX
	local items = {
		{ heading = mod:localize("cm_profiles") },
		{ id = prefix, label = mod:localize("profile_default_label"), checked = active == nil },
	}
	local active_label
	for i = 1, #profiles do
		local profile = profiles[i]
		local class = profile.archetype and class_text[profile.archetype]
		items[#items + 1] = {
			id = prefix .. profile.id,
			label = class and (profile.label .. "  " .. class) or profile.label,
			checked = profile.id == active,
		}
		if profile.id == active then
			active_label = profile.label
		end
	end
	items[#items + 1] = { sep = true }
	if active_label then
		items[#items + 1] = { id = "profile_edit", label = mod:localize("cm_profile_edit", active_label) }
	end
	items[#items + 1] = { id = "profile_new", label = mod:localize("cm_profile_new") }
	return items
end

---@param scope ContextMenuTargetScope
---@param vis_mode VisibilityMode|nil  nil where there is no visibility record
---@param vis_on boolean
---@param vis_dynamic boolean
---@param eye EyeState|nil
---@param locked boolean|nil   block / node scope: a mod block. Folder scope: a group a mod shipped
---@param trashed boolean|nil  block scope: already in the trash
---@param grouping ContextMenuGrouping|nil  node scope: what Group / Ungroup would act on
---@param grouped boolean|nil  block scope: a member of a group its mod shipped
---@param padlocked boolean|nil  block scope: the block is locked on the canvas
---@param multi ContextMenuMulti|nil  blocks scope, and a node menu inside a multi-selection
---@param scripts ContextMenuItem|nil  block / node scope: the Scripts row (scripts_item), nil for none
---@param resettable boolean|nil  block / folder scope: a mod copy its mod still ships (offer Reset)
---@return ContextMenuItem[] items
function ContextMenuRegistry.items(
	scope,
	vis_mode,
	vis_on,
	vis_dynamic,
	eye,
	locked,
	trashed,
	grouping,
	grouped,
	padlocked,
	multi,
	scripts,
	resettable
)
	if scope == "canvas" then
		return canvas_items()
	elseif scope == "guide" then
		return guide_items()
	elseif scope == "trash" then
		return trash_items()
	elseif scope == "delnode" then
		return trashed_node_items()
	elseif scope == "bin" then
		return node_bin_items()
	elseif scope == "folder" then
		return with_tags(folder_items(vis_on, locked, resettable))
	elseif scope == "block" then
		if trashed then
			return trashed_block_items()
		end
		return with_tags(block_items(vis_mode, vis_dynamic, eye, locked, grouped, padlocked, resettable, scripts))
	elseif scope == "blocks" then
		local items = blocks_items(vis_dynamic, eye, multi)
		return multi.live and with_tags(items) or items
	end
	return with_tags(node_items(vis_mode, vis_dynamic, eye, grouping, multi, scripts, locked))
end

mod.hud_studio_context_menu_registry = ContextMenuRegistry

return ContextMenuRegistry
