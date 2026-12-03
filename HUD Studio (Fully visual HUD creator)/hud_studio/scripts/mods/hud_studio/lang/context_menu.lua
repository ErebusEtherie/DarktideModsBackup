
local mod = get_mod("hud_studio")

local dl = mod.dl
local ic = dl.icons.icons
local warning = dl.loc_helpers.warning

local important, lines, rt = dl.loc_helpers.important, dl.loc_helpers.lines, dl.str.rich_text

return {

	cm_actions = {
		en = "Actions",
	},
	cm_grouped_nodes = {
		en = "Grouped Nodes",
	},
	cm_insert = {
		en = "Insert",
	},
	cm_folder_heading = {
		en = "Group",
	},
	cm_block_heading = {
		en = "Block",
	},
	cm_node_heading = {
		en = "Node",
	},
	cm_library = {
		en = "Library",
	},
	cm_field = {
		en = "Field",
	},

	cm_add_block = {
		en = "Block",
	},
	cm_add_guide_h = {
		en = "Horizontal Guide",
	},
	cm_add_guide_v = {
		en = "Vertical Guide",
	},
	cm_remove_guide = {
		en = "Remove Guide",
	},
	cm_add_node_text = {
		en = "Text",
	},
	cm_add_node_rect = {
		en = "Rect",
	},
	cm_add_node_progress_bar = {
		en = "Progress Bar",
	},
	cm_insert_node_menu = {
		en = "Insert...",
	},

	cm_save_to_library = {
		en = "Save Block to Library",
	},
	cm_save_folder_to_library = {
		en = "Save Group to Library",
	},

	cm_visibility_menu = {
		en = "Visibility",
	},
	cm_vis_auto = {
		en = "Auto",
	},
	cm_vis_on = {
		en = "Force Show",
	},
	cm_vis_off = {
		en = "Force Hide",
	},
	cm_vis_show = {
		en = "Show",
	},
	cm_vis_hide = {
		en = "Hide",
	},
	cm_vis_code = {
		en = "Edit Visibility Code",
	},
	cm_visibility_show_folder = {
		en = "Show Group",
	},
	cm_visibility_hide_folder = {
		en = "Hide Group",
	},

	cm_empty_trash = {
		en = "Empty Trash (Deletes Files!)",
	},
	cm_restore_node = {
		en = "Restore Node",
	},
	cm_purge_node = {
		en = "Delete Node Permanently",
	},
	cm_empty_node_bin = {
		en = "Empty Deleted Nodes",
	},
	cm_restore_block = {
		en = "Restore Block",
	},
	cm_delete_block_permanently = {
		en = "Delete Block Permanently",
	},

	cm_duplicate_folder = {
		en = "Duplicate Group",
	},
	cm_delete_folder = {
		en = "Delete Group",
	},

	cm_duplicate_block = {
		en = "Duplicate Block",
	},
	cm_delete_block = {
		en = "Delete Block",
	},
	cm_unlock_block = {
		en = "Unlock Block",
	},
	cm_reset_block = {
		en = "Reset Block",
	},
	cm_reset_group = {
		en = "Reset Group",
	},
	cm_lock_block = {
		en = "Lock Block",
	},
	cm_move_back = {
		en = "Send to Back",
	},
	cm_move_front = {
		en = "Bring to Front",
	},
	cm_move_backward = {
		en = "Send Backward",
	},
	cm_move_forward = {
		en = "Bring Forward",
	},
	cm_edit_block_script = {
		en = "Edit Block Script",
	},
	cm_scripts_menu = {
		en = "Scripts",
	},
	cm_edit_scripts_menu = {
		en = "Edit Scripts",
	},

	cm_delete_blocks = {
		en = "Delete Blocks",
	},
	cm_restore_blocks = {
		en = "Restore Blocks",
	},
	cm_purge_blocks = {
		en = "Delete Blocks Permanently",
	},
	cm_lock_blocks = {
		en = "Lock Blocks",
	},
	cm_unlock_blocks = {
		en = "Unlock Blocks",
	},
	cm_save_blocks_to_library = {
		en = "Save Blocks to Library",
	},
	cm_delete_nodes = {
		en = "Delete Nodes",
	},

	cm_duplicate_node = {
		en = "Duplicate Node",
	},
	cm_delete_node = {
		en = "Delete Node",
	},
	cm_group_nodes = {
		en = "Group Nodes",
	},
	cm_ungroup_nodes = {
		en = "Ungroup Nodes",
	},
	cm_duplicate_nodes = {
		en = "Duplicate Nodes",
	},
	cm_duplicate_group = {
		en = "Duplicate Group",
	},
	cm_leave_group = {
		en = "Remove From Group",
	},
	cm_lock_node = {
		en = "Lock Node",
	},
	cm_lock_nodes = {
		en = "Lock Nodes",
	},
	cm_unlock_node = {
		en = "Unlock Node",
	},
	cm_unlock_nodes = {
		en = "Unlock Nodes",
	},

	cm_copy = {
		en = "Copy",
	},
	cm_paste = {
		en = "Paste",
	},
	cm_copy_field_value = {
		en = "Copy %s",
	},
	cm_paste_field_value = {
		en = "Paste %s",
	},
	cm_row_color = {
		en = "Color Tag",
	},
	cm_row_color_red = {
		en = "Red",
	},
	cm_row_color_orange = {
		en = "Orange",
	},
	cm_row_color_mint = {
		en = "Mint",
	},
	cm_row_color_purple = {
		en = "Purple",
	},
	cm_row_color_light_blue = {
		en = "Light Blue",
	},
	cm_row_color_white = {
		en = "White",
	},
	cm_row_color_black = {
		en = "Black",
	},
	cm_row_color_lime = {
		en = "Lime",
	},
	cm_row_color_blue = {
		en = "Blue",
	},
	cm_row_color_none = {
		en = "No Color",
	},
	cm_tags = {
		en = "Tags",
	},
	cm_row_tag = {
		en = "Glyph Tag",
	},
	cm_row_tag_pick = {
		en = "Choose Glyph...",
	},
	cm_row_tag_none = {
		en = "No Glyph",
	},

	cm_profiles = {
		en = "Profiles",
	},

	cm_profile_edit = {
		en = "Edit '%s'...",
	},
	cm_profile_new = {
		en = "New Profile...",
	},
}
