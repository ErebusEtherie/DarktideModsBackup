
local mod = get_mod("hud_studio")

local important, lines, rt = mod.dl.loc_helpers.important, mod.dl.loc_helpers.lines, mod.dl.str.rich_text

return {
	tooltip_chip_disabled = {
		en = "DISABLED",
	},
	tooltip_chip_error = {
		en = "ERROR",
	},
	tooltip_chip_on = {
		en = "ON",
	},
	tooltip_chip_off = {
		en = "OFF",
	},

	tooltip_chip_force_shown = {
		en = "FORCE-SHOWN",
	},
	tooltip_chip_force_hidden = {
		en = "FORCE-HIDDEN",
	},

	tooltip_chip_perf = {
		en = "IMPACT: %s",
	},
	tooltip_chip_perf_none = {
		en = "NONE",
	},
	tooltip_chip_perf_low = {
		en = "LOW",
	},
	tooltip_chip_perf_medium = {
		en = "MED",
	},
	tooltip_chip_perf_high = {
		en = "HIGH",
	},
	form_tab_performance_tooltip = {
		en = lines("Auto Rate: %s", "", "Choose how frequently this %s updates."),
	},
	form_tab_performance_tooltip_description = {
		en = lines(
			"Override only when Auto is wrong: lower to save performance, raise if it looks choppy.",
			"",
			"Data Rate [%s]: game values (health, ammo).",
			"",
			"Animation Rate [%s]: motion and anything driven by code.",
			"",
			"Frame Rate: every frame, ignoring the rate settings. Only for mod APIs that need a call each frame."
		),
	},
	panel_block_edit_script_tooltip = {
		en = "Edit this block's script",
	},
	panel_block_save_library_tooltip = {
		en = "Save this block to its workspace",
	},
	panel_mod_block_save_library_tooltip = {
		en = "Save a copy to My workspace",
	},
	panel_mod_block_save_library_tooltip_description = {
		en = "The copy is yours to edit, with your variable values as its own. It no longer updates with the mod.",
	},
	unsaved_changes_tooltip_chip = {
		en = "UNSAVED CHANGES",
	},
	block_row_unsaved_tooltip = {
		en = "Unsaved Changes",
	},
	block_row_unsaved_tooltip_description = {
		en = "This element is saved to your library, but was modified on canvas without saving.",
	},
	panel_block_show_in_library_tooltip = {
		en = "Edit this block's library entry",
	},
	panel_block_show_in_library_tooltip_disabled = {
		en = "Save the block first",
	},
	panel_group_show_in_library_tooltip = {
		en = "Edit this group's library entry",
	},
	panel_group_show_in_library_tooltip_disabled = {
		en = "Save the group first",
	},
	panel_group_save_library_tooltip = {
		en = "Save this group to its workspace",
	},
	add_folder_tooltip = {
		en = "Add Group",
	},
	add_block_tooltip = {
		en = "Add Block",
	},
	add_block_tooltip_description = {
		en = "A block is a grouping of nodes.\n\nTo add nodes (progress bars, text, rectangles) you must first add a block",
	},
	copy_selection_tooltip = {
		en = "Duplicate the selected block or node",
	},
	delete_selection_tooltip = {
		en = "Delete the selected block or node",
	},
	add_text_tooltip = {
		en = "Add Text Node",
	},

	add_progress_bar_tooltip = {
		en = "Add Progress Bar Node",
	},

	add_rect_tooltip = {
		en = "Add Rectangle/Texture Node",
	},

	add_node_disabled_tooltip = {
		en = "Select a block first",
	},
	quick_conditions_tooltip = {
		en = "Choose from a few convenience visibility conditions",
	},
	visibility_eye_dynamic_tooltip = {
		en = "Visibility controlled dynamically",
	},
	visibility_eye_dynamic_tooltip_description = {
		en = "Conditions, code, a data source or a filter decide this every frame.\n\nClick to override: force hidden, force shown, then back to automatic.",
	},
	visibility_eye_tooltip_hide_block = {
		en = "Hide Block",
	},
	visibility_eye_tooltip_hide_node = {
		en = "Hide Node",
	},
	visibility_eye_tooltip_show_block = {
		en = "Show Block",
	},
	visibility_eye_tooltip_show_node = {
		en = "Show Node",
	},
	color_picker_open_tooltip = {
		en = "Open Color Picker",
	},
	color_channel_alpha_tooltip = {
		en = "Alpha (Opacity) Channel",
	},
	color_channel_red_tooltip = {
		en = "Red Channel",
	},
	color_channel_green_tooltip = {
		en = "Green Channel",
	},
	color_channel_blue_tooltip = {
		en = "Blue Channel",
	},
	thresholds_open_tooltip = {
		en = "Open Threshold Designer",
	},

	field_tooltip_full_color_range = {
		en = "Overdraws the bar to support full color",
	},
	field_tooltip_full_color_range_description = {
		en = lines(
			"The shader for Curved bars will turn certain colors transparent. The only way around this is to stack the bar multiple times.",
			"",
			"Bright, warm colors need none. Dark, blue, green or see-through ones draw each cell up to 16 times."
		),
	},
	field_update_rate_tooltip = {
		en = "How often this node's bindings run\nAutomatic: the data rate if nothing on the node is code, else the animation rate.\nEvery Frame ignores the rate settings: use only for mod APIs that expect a call every frame",
	},
	b_form_follow_camera_tooltip = {
		en = "Lags behind camera turns",
	},
	b_form_follow_camera_tooltip_description = {
		en = "The block drifts against the way you look and settles back. Adds to Offset's Code",
	},
	function_form_rate_tooltip = {
		en = "How often the shared result is worked out again",
	},
	function_form_rate_tooltip_description = {
		en = "Data Rate and Animation Rate follow each player's own rate settings, as node update rates do, so the function costs what they chose. Prefer them: a fixed Custom rate ignores those settings.",
	},
	b_form_follow_motion_tooltip = {
		en = "Moves with your motion or the crosshair",
	},
	b_form_follow_motion_tooltip_description = {
		en = "Camera Sway: rides the camera's jump, landing and walk bob.\nCrosshair: moves with the crosshair, recoil included.\nAdds to Follow Camera and Offset's Code",
	},
	b_form_follow_intensity_tooltip = {
		en = "Multiplier on the movement",
	},
	b_form_follow_intensity_tooltip_disabled = {
		en = "Controlled by Settings > Interface > Camera Sway",
	},
	b_form_follow_intensity_tooltip_description = {
		en = "Crosshair: 1 moves exactly with the crosshair.\nCamera Sway: your in-game setting; at 0 this has no visible effect",
	},
	b_form_rate_cap_tooltip = {
		en = "Caps how often this block's nodes update, whatever their own Update Rate",
	},
	value_mode_tooltip = {
		en = "Whether this node's value is one field or up to ten concatenated",
	},
	texture_browser_open_tooltip = {
		en = "Open Texture Browser…",
	},
	glyph_picker_open_tooltip = {
		en = "Insert Glyph…",
	},
	dictionary_open_tooltip = {
		en = "Pick ID…",
	},
	side_panel_open_tooltip = {
		en = "Look up…",
	},

	option_buff_id_tooltip = {
		en = "Buff ID",
	},
	text_chain_hidden_tooltip = {
		en = "Currently Hidden",
	},
	text_chain_hidden_tooltip_description = {
		en = "Its condition is false, or its value is zero.",
	},
	text_chain_add_tooltip = {
		en = "Add Segment",
	},
	text_chain_move_left_tooltip = {
		en = "Move Segment Left",
	},
	text_chain_move_right_tooltip = {
		en = "Move Segment Right",
	},
	text_chain_delete_tooltip = {
		en = "Delete Segment",
	},
	text_chain_open_tooltip = {
		en = "Open Text Chain Editor…",
	},
	text_chain_open_tooltip_description = {
		en = "Edit each segment's value, affixes, color and visibility.",
	},
	text_chain_copy_tooltip = {
		en = "Copy the whole chain",
	},
	text_chain_paste_tooltip = {
		en = "Paste the copied chain",
	},
	text_chain_paste_tooltip_description = {
		en = "Replaces every segment of this chain.",
	},
	text_chain_paste_tooltip_disabled = {
		en = "No chain copied",
	},

	image_mod_tooltip = {
		en = "Image folder",
	},
	image_mod_tooltip_description = {
		en = "Which mod's assets folder the image is in. Only mods that have an assets folder are listed.\n\nPut your own images in mods/hud_studio/assets/\n\nRequires the SimpleAssets mod.",
	},

	font_mod_tooltip = {
		en = "Font folder",
	},
	font_mod_tooltip_description = {
		en = "Which mod's assets/fonts folder the font is in.\n\nPut your own fonts in mods/hud_studio/assets/fonts/\n\nRequires the SimpleAssets mod.",
	},
	font_file_tooltip = {
		en = "Font file",
	},
	font_file_tooltip_description = {
		en = "The .slug fonts in that folder. See assets/README.txt for making one from a .ttf / .otf.",
	},
	image_file_tooltip = {
		en = "Image file",
	},
	image_file_tooltip_description = {
		en = "The PNG, JPEG and DDS files in that folder, subfolders included.\n\nA file added just now shows once this node is selected again.",
	},
	b_form_scale_anchor_tooltip = {
		en = "Leave as [Origin] unless animating",
	},
	b_form_scale_anchor_tooltip_description = {
		en = "Dictates from which direction does the block grow\n\nUseful for animating.\n\nThere are issues with dragging if anchor is not Origin and scale is above or below 1",
	},
	field_size_anchor_tooltip = {
		en = "Where the size grows from",
	},
	field_size_anchor_tooltip_description = {
		en = "The point of the box that stays put while your code changes the size.",
	},
	field_size_delta_tooltip = {
		en = "Add to the Static size",
	},
	field_size_delta_tooltip_description = {
		en = "On: your code sets `size_delta`, which is added to the Static size, so { -15, -15 } shrinks the box by 15 each way.\n\nOff: your code sets `size`, the whole size.",
	},
	field_size_static_tooltip = {
		en = "Static size",
	},
	field_size_static_tooltip_disabled = {
		en = "Edited in Static mode. Your code works from it under Delta, and the anchor holds it in place.",
	},
	b_form_scale_anchor_frozen_tooltip = {
		en = "Dynamic Scale",
	},
	b_form_scale_anchor_frozen_tooltip_disabled = {
		en = "The mod author is animating this block's scale",
	},
	block_row_mod_chip_tooltip = {
		en = "[READ ONLY] Duplicate it to edit",
	},
	chip_deleted_tooltip = {
		en = "Right-click to restore or delete permanently",
	},
	block_row_hidden_chip_tooltip = {
		en = "Hidden while in editor - change this in Mod Canvas or Top Toolbar",
	},
	canvas_toggle_hidden_in_editor_tooltip = {
		en = "Toggle Hidden",
	},
	canvas_toggle_hidden_in_editor_tooltip_description = {
		en = "While editor is open, choose to make hidden blocks invisible",
	},
	canvas_show_hidden_tooltip = {
		en = "Show Hidden Blocks in Editor",
	},
	toolbar_expand_all_tooltip = {
		en = "Expand All Blocks",
	},
	toolbar_collapse_all_tooltip = {
		en = "Collapse All Blocks",
	},
	toolbar_open_code_editor_tooltip = {
		en = "Open Code Editor",
	},
	toolbar_open_code_editor_tooltip_error = {
		en = "A script in this document has errors",
	},
	toolbar_side_toolbar_tooltip = {
		en = "More Tools",
	},
	toolbar_toggle_raw_row_names_tooltip = {
		en = "Show IDs",
	},
	toolbar_toggle_raw_row_names_tooltip_description = {
		en = "Choose between showing IDs or labels on rows",
	},
	toolbar_import_export_tooltip = {
		en = "Import/Export Files",
	},
	toolbar_import_export_tooltip_description = {
		en = "Share blocks and groups as a file",
	},
	toolbar_help_tooltip = {
		en = "Help",
	},
	toolbar_help_tooltip_description = {
		en = "Guides to the editor",
	},
	toolbar_profiler_tooltip = {
		en = "Profiler",
	},
	toolbar_profiler_tooltip_description = {
		en = "What your HUD costs per frame",
	},

	profiler_canvas_blocks_tooltip = {
		en = "Work not tied to any one block",
	},
	profiler_canvas_blocks_tooltip_description = {
		en = "Evaluate + Draw, minus every block's own time. This is looping over blocks, draw setup and the profiler's own timers.",
	},
	profiler_canvas_draw_tooltip = {
		en = "Draw time outside the node draws",
	},
	profiler_canvas_draw_tooltip_description = {
		en = "Walking blocks and nodes, working out positions, and the profiler's own timers.",
	},
	profiler_block_visible_tooltip = {
		en = "Deciding if the block shows",
	},
	profiler_block_visible_tooltip_description = {
		en = "Its visibility rules and events. A hidden block's cleanup counts here too.",
	},
	profiler_block_script_tooltip = {
		en = "Running the block script and variables",
	},
	profiler_block_script_tooltip_description = {
		en = "Runs ahead of the block's visibility rules and nodes. Skipped while the block is off at the eye or filtered out.",
	},
	profiler_block_nodes_tooltip = {
		en = "Evaluating the block's nodes",
	},
	profiler_block_nodes_tooltip_description = {
		en = "Bindings and rules, plus any data source they are first to read this frame.",
	},
	profiler_block_transform_tooltip = {
		en = "Resolving the block's zoom and offset",
	},
	profiler_block_draw_tooltip = {
		en = "Submitting the block's nodes to draw",
	},
	profiler_block_draw_tooltip_description = {
		en = "CPU time only. GPU cost is not in this table.",
	},
	profiler_block_updates_tooltip = {
		en = "How often this block's nodes update",
	},
	profiler_block_updates_tooltip_description = {
		en = "Counted across all its nodes. Lower update rates reduce it.",
	},
	profiler_overview_eval_tooltip = {
		en = "Working out what the HUD shows",
	},
	profiler_overview_eval_tooltip_description = {
		en = "Visibility, bindings and data reads, averaged over every frame.",
	},
	profiler_overview_evaluated_tooltip = {
		en = "Share of frames that did evaluate work",
	},
	profiler_overview_evaluated_tooltip_description = {
		en = "The rest redraw the last result, thanks to update rates.",
	},
	profiler_overview_nodes_tooltip = {
		en = "Nodes in an average evaluate",
	},
	profiler_overview_us_per_node_tooltip = {
		en = "Evaluate time per node, in microseconds",
	},
	profiler_overview_providers_tooltip = {
		en = "Data sources refreshed per frame",
	},
	profiler_overview_providers_tooltip_description = {
		en = "A source only runs when something reads it.",
	},
	profiler_overview_binding_calls_tooltip = {
		en = "Bindings run per frame",
	},
	profiler_overview_us_per_call_tooltip = {
		en = "Average time per binding, in microseconds",
	},
	profiler_overview_draw_tooltip = {
		en = "Submitting the HUD to draw",
	},
	profiler_overview_draw_tooltip_description = {
		en = "CPU time only. GPU cost shows in the HUD Studio line at the top.",
	},
	profiler_overview_quads_tooltip = {
		en = "Draw primitives submitted per frame",
	},
	profiler_overview_text_draws_tooltip = {
		en = "Text draws submitted per frame",
	},
	profiler_overview_text_chars_tooltip = {
		en = "Characters in those draws",
	},
	profiler_overview_text_shadowed_tooltip = {
		en = "Text draws that have a shadow",
	},
	profiler_overview_text_formats_tooltip = {
		en = "Numbers turned into text per frame",
	},
	profiler_overview_text_formats_tooltip_description = {
		en = "Only happens when the number changes.",
	},
	profiler_overview_text_fits_tooltip = {
		en = "Shrink-to-fit text draws per frame",
	},
	profiler_overview_text_fit_misses_tooltip = {
		en = "Shrink-to-fit sizes not in the cache",
	},
	profiler_overview_text_fit_misses_tooltip_description = {
		en = "A miss measures the text again. Text that keeps changing misses often.",
	},
	profiler_overview_eval_kb_tooltip = {
		en = "Lua memory Evaluate allocates per frame",
	},
	profiler_overview_eval_kb_tooltip_description = {
		en = "More allocation means more garbage collection.",
	},
	profiler_overview_draw_kb_tooltip = {
		en = "Lua memory Draw allocates per frame",
	},
	profiler_overview_draw_kb_tooltip_description = {
		en = "More allocation means more garbage collection.",
	},
	profiler_overview_canvas_ticks_tooltip = {
		en = "Share of frames on a canvas update tick",
	},
	profiler_overview_canvas_ticks_tooltip_description = {
		en = "Set by the update rates.",
	},
	profiler_overview_animation_ticks_tooltip = {
		en = "Animation-rate block updates per frame",
	},
	profiler_overview_data_ticks_tooltip = {
		en = "Data-rate block updates per frame",
	},
	profiler_overview_between_tooltip = {
		en = "Blocks with nodes due between their ticks",
	},
	profiler_overview_between_tooltip_description = {
		en = "Faster nodes in a slower block still update. Counted on canvas ticks.",
	},
	panel_library_title_tooltip = {
		en = "Block Library",
	},
	panel_library_title_tooltip_description = {
		en = "A repository of your own saved HUD elements and elements registered by other mods",
	},
	lib_bind_spectated_tooltip = {
		en = "Spectated Player (or you, when alive)",
	},
	lib_bind_spectated_tooltip_disabled = {
		en = "This block reads no player",
	},

	lib_clear_tag = {
		en = "Clear Tag",
	},
	close_button_tooltip = {
		en = "Close",
	},
	search_clear_tooltip = {
		en = "Clear search",
	},
	ide_sidebar_explorer = {
		en = "Explorer (Ctrl+Shift+E)",
	},
	ide_sidebar_search = {
		en = "Search (Ctrl+Shift+F)",
	},
	ide_sidebar_search_description = {
		en = "Find scripts by name or contents",
	},
	help_code_copy_tooltip = {
		en = "Click to copy",
	},
	help_link_tooltip = {
		en = "Open in Help",
	},
	help_link_tooltip_disabled = {
		en = "No such article",
	},
	help_link_copy_tooltip = {
		en = "Copy link",
	},

	field_position_pinned_tooltip = {
		en = "Position",
	},
	field_position_pinned_tooltip_disabled = {
		en = "Size is set to Screen, which places this node itself.",
	},
	field_mode_tooltip = {
		en = "Value Mode",
	},
	field_mode_tooltip_description = {
		en = "Where this field gets its value. Only the modes that suit the field are offered.",
	},
	ide_open_tooltip = {
		en = "Edit this binding's code",
	},
	field_source_tooltip = {
		en = "Which data source to read",
	},
	field_variable_tooltip = {
		en = "Which of the block's variables to read",
	},
	field_variable_tooltip_description = {
		en = "Lists the variables whose type this field takes. Add them on the block's Variables tab.",
	},
	field_variable_alpha_tooltip = {
		en = "Tweak this variable's opacity",
	},
	field_variable_alpha_tooltip_description = {
		en = "Multiplies the original color's alpha channel.\n\nIf the color is already at 150 alpha, an opacity of 50%% will bring it down to 75",
	},
	field_variable_lightness_tooltip = {
		en = "Tweak this variable's lightness",
	},
	field_variable_lightness_tooltip_description = {
		en = lines(
			"100 is the variable's color, 0 is black, 200 is twice as bright.",
			"",
			"Each channel is multiplied, so black stays black, and bright colors shift toward white."
		),
	},
	variable_read_tooltip = {
		en = "Which variable to read",
	},
	variable_read_tooltip_description = {
		en = "Lists the variables above this one of the same type.",
	},
	variable_read_toggle_tooltip = {
		en = "Value, image, variable or data source",
	},
	variable_read_toggle_tooltip_description = {
		en = "Click to switch between:\n- a typed value\n- value from variable above\n- value from a data source\n- value from an image file (materials only)",
	},
	variable_read_toggle_tooltip_disabled = {
		en = "No variable above or data source of this type",
	},
	variable_add_tooltip = {
		en = "Pick a type to add a variable",
	},
	variable_case_add_tooltip = {
		en = "Add a case",
	},
	variable_case_add_tooltip_description = {
		en = "The first case whose conditions are true gives the value. A case with no conditions never does.",
	},
	variable_case_value_tooltip = {
		en = "The value while this case is true",
	},
	variable_case_drag_tooltip = {
		en = "Drag to reorder",
	},
	variable_case_drag_tooltip_description = {
		en = "The first true case wins.",
	},
	variable_case_delete_tooltip = {
		en = "Delete this case",
	},
	variable_delete_tooltip = {
		en = "Delete this variable",
	},
	variable_delete_used_tooltip = {
		en = important("WARNING: This variable is used in %d fields.") .. "\n\nDelete this variable",
	},
	variable_copy_tooltip = {
		en = "Copy the selected variables",
	},
	variable_copy_select_tooltip = {
		en = "Variables to copy",
	},
	variable_copy_select_tooltip_disabled = {
		en = "This block has no variables",
	},
	variable_paste_select_tooltip = {
		en = "Variables to paste",
	},
	variable_paste_select_tooltip_disabled = {
		en = "No variables copied",
	},
	variable_options_tooltip = {
		en = "Choices, separated by commas",
	},
	variable_exposed_tooltip = {
		en = "Which variables players can set",
	},
	variable_exposed_tooltip_description = {
		en = "Once this block ships in a mod, a player who adds it sees these in its Properties tab and can set their own values. Their values survive an update. Only Static variables can be picked.",
	},
	variable_exposed_tooltip_disabled = {
		en = "No Static variables to pick",
	},
	chip_user_editable_tooltip = {
		en = "Players can set this",
	},
	chip_user_editable_tooltip_description = {
		en = "A player who adds this block from your mod can set their own value for it in the Properties tab.",
	},
	variable_user_value_tooltip = {
		en = "Your value",
	},
	variable_user_value_tooltip_description = {
		en = "The block's author lets you set this. It is kept when the block updates.",
	},
	variable_copy_tooltip_description = {
		en = "To copy a single variable, right click or CTRL+C over a variable row.",
	},
	variable_copy_tooltip_disabled = {
		en = "Select variables to copy",
	},
	variable_paste_tooltip = {
		en = "Paste the selected variables",
	},
	variable_paste_tooltip_description = {
		en = "Adds them to the end of the list.",
	},
	variable_paste_tooltip_disabled = {
		en = "Select variables to paste, with room left in the list",
	},
	variable_duplicate_tooltip = {
		en = "Duplicate Variable",
	},

	variable_duplicate_tooltip_disabled = {
		en = "This block has all the variables it can hold",
	},
	variable_move_up_tooltip = {
		en = "Move up",
	},
	variable_move_up_tooltip_description = {
		en = "Variables run top to bottom: one can read those above it from the same update.",
	},
	variable_move_up_tooltip_disabled = {
		en = "Already first, or it reads the variable above it",
	},
	variable_move_down_tooltip = {
		en = "Move down",
	},
	variable_move_down_tooltip_disabled = {
		en = "Already last, or the variable below it reads it",
	},
	variable_id_tooltip = {
		en = "What code calls this variable",
	},
	variable_id_tooltip_description = {
		en = "Follows the name until something uses the variable, then it stays put.",
	},
	variable_current_tooltip = {
		en = "Evaluated value",
	},
	variable_current_tooltip_disabled = {
		en = "This is a preview, not an input",
	},
	variable_name_tooltip = {
		en = "The variable's name",
	},
	variable_type_tooltip = {
		en = "What it holds, and which fields can read it",
	},
	variable_type_tooltip_disabled = {
		en = "Locked while something reads this variable",
	},
	variable_default_tooltip = {
		en = "Its value",
	},
	variable_default_tooltip_description = {
		en = "In Code mode: what it is while the code returns nothing or fails. In Cases mode: what it is while no case is true.",
	},
	field_field_tooltip = {
		en = "Which value to read from the source (type to search)",
	},
	fade_duration_tooltip = {
		en = "Fade duration (seconds)",
	},
	fade_ease_tooltip = {
		en = "Easing for fade in / out",
	},
	field_rotation_tooltip = {
		en = "Degrees clockwise",
	},
	field_rotation_rect_tooltip = {
		en = "Degrees clockwise",
	},
	field_rotation_rect_tooltip_description = {
		en = "A rectangle only rotates once it has a material: a plain colour has nothing to turn.",
	},
	field_clip_tooltip = {
		en = "Direction the texture is cropped from",
	},
	field_clip_amount_tooltip = {
		en = "Percent of the texture kept",
	},
	field_clip_amount_y_tooltip = {
		en = "Vertical percent",
	},
	field_clip_amount_y_tooltip_description = {
		en = "Amount then sizes the width alone.",
	},
	field_flip_tooltip = {
		en = "Mirror horizontally, vertically or both",
	},
	field_fallback_tooltip = {
		en = "Used when the bound value resolves to nothing",
	},
	field_material_tooltip = {
		en = "Image to draw",
	},
	field_material_tooltip_description = {
		en = lines(
			"A simple material costs almost nothing over a plain colour.",
			"",
			"Each distinct material is its own draw batch. Animated and effect materials cost more the larger they are on screen."
		),
	},
	field_hide_zero_tooltip = {
		en = "Hide While the Number Is 0",
	},
	field_hide_zero_tooltip_description = {
		en = "An empty segment is always hidden.",
	},
	field_decimals_tooltip = {
		en = "Decimal places shown for this segment's number",
	},
	field_loc_id_tooltip = {
		en = "Localization key, resolved when the text is drawn",
	},
	field_font_type_tooltip = {
		en = "Typeface",
	},
	field_font_size_tooltip = {
		en = "Letter size",
	},
	field_align_tooltip = {
		en = "Point the text anchors to",
	},
	field_align_rotated_disabled = {
		en = "Rotated or flipped text ignores alignment",
	},
	field_backing_color_tooltip = {
		en = "Plate behind each line of text",
	},
	field_backing_color_tooltip_description = {

		en = lines(
			"Draws one rectangle per wrapped line, each as wide as its contents.",
			"",
			"Static text is only fitted once; dynamic text, such as a timer, is re-calculated on every distinct content change"
		),
	},
	field_shadow_tooltip = {
		en = "A drop shadow behind the text",
	},
	field_shadow_tooltip_description = {
		en = lines(
			"This option requires the game to draw the text twice.",
			"",
			"Performance impact heavily depends on the number of letters visible."
		),
	},
	field_shadow_mode_tooltip = {
		en = "Where the shadow's color comes from",
	},
	field_shadow_mode_tooltip_description = {
		en = lines(
			"Engine: the game's own dark shadow.",
			"Text color: follows the text, including its thresholds and bindings.",
			"Static: one color you pick."
		),
	},
	field_shadow_lightness_tooltip = {
		en = "Shadow brightness, as a percent of the text color",
	},
	field_shadow_lightness_tooltip_description = {
		en = lines(
			"100 is the text color, 0 is black, 200 is twice as bright.",
			"",
			"Each channel is multiplied, so black text stays black, and bright colors shift toward white."
		),
	},
	field_shadow_opacity_tooltip = {
		en = "Shadow opacity, as a percent of the text's",
	},
	field_shadow_color_tooltip = {
		en = "The shadow's color",
	},
	field_shadow_color_tooltip_description = {
		en = "It still fades with the text.",
	},
	field_shadow_color_engine_disabled = {
		en = "The engine's shadow is always this color",
	},
	field_shrink_to_fit_tooltip = {
		en = "Shrink text to fit the node's width",
	},
	field_shrink_to_fit_tooltip_description = {
		en = lines(
			"Static text is only fitted once; dynamic text, such as a timer, is re-calculated on every distinct content change"
		),
	},
	field_segments_tooltip = {
		en = "Number of cells",
	},
	field_segments_tooltip_description = {
		en = lines(
			"Each cell is drawn separately: background, then fill.",
			"",
			"Cost grows with the cell count, much faster on a Curved bar with Full color range."
		),
	},
	field_segment_gap_tooltip = {
		en = "Gap between cells",
	},
	field_orientation_tooltip = {
		en = "Which way the bar fills",
	},
	field_orientation_tooltip_description = {
		en = "Center on a Straight bar counts Segments per side: twice the cells.",
	},
	field_fill_fit_tooltip = {
		en = "How the fill texture follows the filled part",
	},
	field_fill_fit_tooltip_description = {
		en = lines(
			"Reveal uncovers the texture as the bar fills.",
			"Stretch scales the whole texture to the filled part."
		),
	},
	field_shape_tooltip = {
		en = "How the bar is drawn",
	},
	field_shape_tooltip_description = {
		en = lines("Straight: plain rectangles, the cheapest.", "Curved / Ring: every cell goes through a shader."),
	},
	field_bar_color_tooltip = {
		en = "Fill color",
	},
	field_bar_color_tooltip_description = {
		en = "In Code mode, return a list of colors to color each cell: `{ red, red, green }`.",
	},
	field_bg_color_tooltip = {
		en = "Track behind the fill",
	},
	field_bg_color_tooltip_description = {
		en = lines(
			"One more shape per cell. Transparent draws nothing.",
			"",
			"On a Straight bar, a solid fill skips the track it covers."
		),
	},
	field_outline_color_tooltip = {
		en = "Line around the fill",
	},
	field_outline_color_tooltip_description = {
		en = "Same shader and draw as the fill: no extra cost.",
	},
	field_fill_shadow_color_tooltip = {
		en = "Glow around the fill",
	},
	field_fill_shadow_color_tooltip_description = {
		en = "One more textured shape per filled cell.",
	},
	field_ghost_color_tooltip = {
		en = "Trail left where the fill dropped",
	},
	field_ghost_color_tooltip_description = {
		en = "Holds, then drains down to the fill. Gains snap.",
	},
	field_tint_lightness_tooltip = {
		en = "Brightness, as a percent of the fill color",
	},
	field_tint_lightness_tooltip_description = {
		en = lines(
			"100 is the fill color, 0 is black, 200 is twice as bright.",
			"",
			"Each channel is multiplied, so black stays black, and bright colors shift toward white."
		),
	},
	field_tint_opacity_tooltip = {
		en = "Opacity, as a percent of the fill's",
	},
	field_ghost_speed_tooltip = {
		en = "How fast the trail drains",
	},
	field_ghost_delay_tooltip = {
		en = "Seconds the trail holds before draining",
	},
	field_thickness_tooltip = {
		en = "Arc thickness",
	},
	field_outline_thickness_tooltip = {
		en = "Outline width",
	},
	field_fill_texture_tooltip = {
		en = "Pattern inside the fill",
	},
	field_bg_material_tooltip = {
		en = "Image the track is drawn with",
	},
	field_bg_material_tooltip_description = {
		en = "Tinted by Background. Spans the whole bar.",
	},
	field_fill_material_tooltip = {
		en = "Image the fill is drawn with",
	},
	field_fill_material_tooltip_description = {
		en = lines(
			"A textured fill may be see-through, so the whole track is drawn under it.",
			"A Solid fill skips the track it covers."
		),
	},

	field_screen_anchor_tooltip = {
		en = "Where on screen this block lands when someone adds it from the library",
	},
	field_mod_version_tooltip = {
		en = "Raised by one on each export of a changed entry",
	},

	workspace_form_folder_tooltip = {
		en = "The folder inside your mod that blocks are exported to",
	},
	workspace_form_folder_tooltip_disabled = {
		en = "Every mod's blocks go in the same folder",
	},

	workspace_form_needs_id = {
		en = "Type a Mod ID first",
	},

	workspace_form_id_too_long = {
		en = "Shorten the Mod ID first",
	},
	workspace_form_mod_name_tooltip = {
		en = "The name players see for your mod",
	},
	workspace_form_mod_name_tooltip_disabled = {
		en = "Edit Mod Name in your mod's info.json",
	},
	workspace_form_author_tooltip = {
		en = "Who the mod credits",
	},
	workspace_form_author_tooltip_disabled = {
		en = "Edit Author in your mod's info.json",
	},

	workspace_form_info_json_description = {
		en = "HUD Studio reads a mod's name and author from the info.json in its folder. A new mod gets one written from these two fields.",
	},
	b_form_filter_tooltip = {
		en = "Nothing ticked = no filter",
	},

	visibility_option_alive_tooltip = {
		en = "Show only while %s is alive",
	},
	visibility_option_in_play_tooltip = {
		en = "Show only while %s is alive and not hogtied",
	},
	visibility_option_hogtied_tooltip = {
		en = "Show only while %s is hogtied, awaiting rescue",
	},
	visibility_option_dead_tooltip = {
		en = "Show only while %s is dead",
	},
	visibility_option_in_party_tooltip = {
		en = "Show only while %s is in your party",
	},
	visibility_option_spectating_tooltip = {
		en = "Show only while you are spectating",
	},
	b_form_filter_gamemode_tooltip = {
		en = "Show only in %s",
	},
	b_form_filter_class_tooltip = {
		en = "Show only for %s",
	},
	b_form_rebind_from_tooltip = {
		en = "Source to replace",
	},
	b_form_rebind_to_tooltip = {
		en = "Source to use instead",
	},
	b_form_rebind_rewrite_code_tooltip = {
		en = "Also rewrite source names inside Code bodies",
	},
	b_form_rebind_rewrite_script_tooltip = {
		en = "Also rewrite source names inside the block script",
	},

	td_scale_tooltip = {
		en = "How each band's start value is read",
	},
	td_behaviour_tooltip = {
		en = "How one band gives way to the next",
	},
	td_behaviour_tooltip_description = {
		en = "Step: colors snap instantly on change\nSmooth: snaps, with a short fade\nGradient: blends by value between bands",
	},
	td_preview_tooltip = {
		en = "Sweep through the bands",
	},
	td_band_delete_tooltip = {
		en = "Delete this band",
	},
	td_band_edit_tooltip = {
		en = "Edit band %d",
	},
	td_band_select_tooltip = {
		en = "Select this band",
	},
	td_ratio_tooltip = {
		en = "Where Current and Max come from",
	},
	td_ratio_tooltip_description = {
		en = "Node: the node's own Current / Max, edited in its Value section.\nCustom: inputs set here.",
	},
	td_mirror_tooltip = {
		en = "Node value",
	},
	td_mirror_tooltip_disabled = {
		en = "Value Mode is set to Node, so Current and Max comes from this node's Value section.\n\nIf you wish Set custom values, change mode to Custom in the Values heading",
	},
	td_band_value_tooltip = {
		en = "Value used while in this band",
	},

	lib_bind_tooltip = {
		en = "Bind this block's data sources to this party slot",
	},
	lib_bind_tooltip_disabled = {
		en = "This block reads no player",
	},
	lib_add_tooltip = {
		en = "Adds a copy bound to the slot chosen above",
	},
	lib_edit_tooltip = {
		en = "Edit the saved copy's details",
	},
	lib_preview_delete_tooltip = {
		en = "Delete this block's preview image",
	},
	lib_preview_create_tooltip = {
		en = "Screenshot this block for its preview",
	},
	lib_edit_requires_tooltip = {
		en = "Mods this block needs installed",
	},
	lib_edit_requires_tooltip_description = {
		en = "Comma separated, e.g. true_level, hud_studio",
	},
	lib_edit_subject_tooltip = {
		en = "The player Read From replaces",
	},
	lib_edit_subject_tooltip_description = {
		en = "Automatic is the player the block reads most.",
	},
	lib_edit_offer_tooltip = {
		en = "Who a user can point the block at",
	},
	lib_edit_offer_tooltip_description = {
		en = "Untick everyone to never offer Read From.",
	},
	lib_edit_code_tooltip = {
		en = "Which code follows Read From",
	},
	lib_edit_code_tooltip_description = {
		en = "Code left out keeps reading the original player.",
	},
	lib_delete_tooltip = {
		en = "Delete this saved copy",
	},
	lib_delete_tooltip_description = {
		en = "There is no undo.",
	},
	lib_edit_tooltip_description = {
		en = "Blocks already on your canvas are not changed.",
	},
	lib_preview_create_tooltip_description = {
		en = "Hides the editor; drag a box around the block. Shown under its description, and shipped with a workspace's export. Escape cancels.",
	},

	add_folder_tooltip_description = {
		en = "A group collects blocks in this list, and hides or shows them together.",
	},
	add_text_tooltip_description = {
		en = "Text: static, or bound to live values.",
	},
	add_progress_bar_tooltip_description = {
		en = "A straight or curved bar filled from a Current and a Max value.",
	},
	add_rect_tooltip_description = {
		en = "A coloured rectangle, or a material / texture from the game.",
	},
	toolbar_open_code_editor_tooltip_description = {
		en = "Every script in this document in one place: block scripts and Code-mode fields.",
	},
	dt_canvas_dodge_stamina_description = {
		en = "Can also be switched off in the game's own settings.",
	},
	dt_canvas_subtitles_description = {
		en = "Can also be switched off in the game's own settings.",
	},
	toolbar_open_dt_canvas_description = {
		en = "Hide or move parts of the game's own HUD.",
	},
	toolbar_open_darktide_grid_description = {
		en = "Alignment lines for the editor only: not drawn in game.",
	},
	guides_generate_tooltip = {
		en = "Replace every guide with an even grid",
	},
	guides_generate_tooltip_description = {
		en = "Rows and Cols count cells: 3 makes two lines.",
	},
	guides_add_tooltip = {
		en = "Add a guide",
	},
	guides_remove_tooltip = {
		en = "Delete this guide",
	},
	cb_open_tooltip_description = {
		en = "Build a list of rules joined by And / Or. The field is true while they hold.",
	},
	thresholds_open_tooltip_description = {
		en = "Split a value's range into bands and give each band its own result.",
	},
	glyph_picker_open_tooltip_description = {
		en = "Pick one of the game font's icon glyphs to add to the text.",
	},
	option_buff_id_tooltip_description = {
		en = "The buff template to read, as the game names it. Pick the buff the buff bar shows, not the talent's own passive: that one is often a hidden controller that never stacks or times out. Search lists every buff, with the ones on you right now first.",
	},
	side_panel_open_tooltip_description = {
		en = "Open a list to pick from, beside this panel.",
	},
	dictionary_open_tooltip_description = {
		en = "Search the game's internal IDs by name.",
	},
	texture_browser_open_tooltip_description = {
		en = "Browse the game's materials by category, with previews.",
	},

	cb_join_tooltip = {
		en = "Click to switch between And / Or",
	},
	cb_negate_tooltip = {
		en = "Click to negate this condition",
	},
	cb_op_tooltip = {
		en = "Comparison. The ones offered depend on the left operand's type",
	},
	cb_operand_tooltip = {
		en = "Click to edit this operand",
	},
	cb_collapse_tooltip = {
		en = "Collapse",
	},
	cb_drag_tooltip = {
		en = "Drag to reorder",
	},
	cb_copy_code_tooltip = {
		en = "Copy these conditions as code",
	},
	cb_copy_code_tooltip_description = {
		en = "Paste it into the Code Editor with the field in Code mode.",
	},
	cb_remove_row_tooltip = {
		en = "Remove this condition",
	},
	cb_open_tooltip = {
		en = "Open Condition Builder",
	},
	cb_copy_tooltip = {
		en = "Copy every condition here, to paste onto another binding",
	},
	cb_paste_tooltip = {
		en = "Replace these conditions with the copied ones",
	},
	cb_linger_tooltip = {
		en = "Seconds to keep visible after change from true to false",
	},
	cb_delay_tooltip = {
		en = "Seconds to keep hidden after change from false to true",
	},

	event_add_tooltip = {
		en = "Add an event: run an action when something changes",
	},
	event_sound_logger_tooltip = {
		en = "Log last 20 game sounds that just played; click to copy",
	},
	event_sound_logger_copy_tooltip = {
		en = "Copy this sound's name",
	},
	event_sound_logger_clear_tooltip = {
		en = "Forget the logged sounds",
	},
	event_sound_logger_play_tooltip = {
		en = "Test this sound",
	},
	event_sound_logger_tooltip_disabled = {
		en = "Needs the SimpleAudio mod, which is not installed or is switched off",
	},
	event_enabled_tooltip = {
		en = "Switch this event on or off without deleting it",
	},
	event_test_tooltip = {
		en = "Test this sound",
	},
	event_delete_tooltip = {
		en = "Delete this event",
	},
	event_when_sound_tooltip = {
		en = "Game sound to fire on",
	},
	event_when_sound_tooltip_description = {
		en = "Paste a name from the Wwise Logger",
	},
	event_match_tooltip = {
		en = "How the text is held against a sound's name. Is fires on that one sound only; Pattern takes a Lua pattern",
	},
	field_label_event_run_hidden_tooltip = {
		en = "Fire events when block is not visible",
	},
	field_label_event_run_hidden_tooltip_description = {
		en = "Off: this event only fires when the block is visible.\n\nOn: This even always fires\n\nForced-Visible and Gamemode / Class filters stop it either way",
	},
	field_label_event_mute_tooltip = {
		en = "Mute the game sound",
	},
	field_label_event_mute_tooltip_description = {
		en = "The actions play instead of it. Only When applies to this too",
	},
	event_edge_tooltip = {
		en = "Which change fires the event",
	},
	event_edge_tooltip_description = {
		en = "Is True: runs the actions while the trigger is true. One that cannot be held runs once\n\nNumbers and text can only fire on a change",
	},
	field_label_event_loop_tooltip = {
		en = "Loop",
	},
	field_label_event_loop_tooltip_description = {
		en = lines(
			"Gapless: repeats faster, but can start/end loops early",
			"",
			"Retrigger: good for short, sharp sounds e.g. gunshots",
			"",
			"Custom: repeats on a custom timing (Repeat Every)",
			"",
			"Off: plays once, cut off if the condition drops first"
		),
	},
	field_label_event_fade_out_tooltip = {
		en = "Seconds to fade the sound out over when the condition drops",
	},
	field_label_event_fade_out_tooltip_description = {
		en = "At 0, Off stops at once and Custom Timing lets the last repeat finish",
	},
	field_label_event_linger_tooltip = {
		en = "Seconds to keep going after the trigger drops",
	},
	field_label_event_linger_tooltip_disabled = {
		en = "Only with the Is True edge",
	},
	event_file_tooltip = {
		en = "The audio file to play",
	},
	event_file_tooltip_description = {
		en = lines(
			"NOTE: If this is for a mod, place sounds in there!",
			"",
			"Otherwise, place sounds in hud_studio/audio"
		),
	},
	event_subfolder_tooltip = {
		en = "Folder to play sounds from",
	},
	event_subfolder_tooltip_description = {
		en = "Only the files directly in it, not its subfolders",
	},
	event_pattern_tooltip = {
		en = "Game sounds to silence, by name",
	},
	event_pattern_tooltip_description = {
		en = "A Lua pattern, e.g. play_weapon_lasgun or loc_tech_priest_a\n\nIs True: silent while the trigger is true\nAny other edge: always silent",
	},
	event_action_add_tooltip = {
		en = "Add another action to run off the same trigger",
	},
	event_action_delete_tooltip = {
		en = "Delete this action",
	},
	event_sound_tooltip = {
		en = "A game sound: wwise/events/... or a loc_... dialogue line",
	},
	field_label_event_volume_mode_tooltip = {
		en = "How the volume %% gets its value",
	},
	field_label_event_volume_value_tooltip = {
		en = "Percent of the file's own volume: 100 is unchanged, 200 is double",
	},
	field_label_event_delay_tooltip = {
		en = "How long the condition must hold for",
	},
	field_label_event_delay_tooltip_description = {
		en = "The condition must hold for this amount of time (secs) for this event to fire.\n\n0 fires the event as soon as the condition passes the test",
	},
	field_label_event_delay_tooltip_disabled = {
		en = "Changes and signals are instant: nothing to hold",
	},
	field_label_event_cooldown_tooltip = {
		en = "Seconds before it can fire again",
	},
	field_label_event_cooldown_tooltip_description = {
		en = "0 is no limit",
	},
	field_label_event_cooldown_tooltip_disabled = {
		en = "Not with the Is True edge",
	},
	field_label_event_wait_tooltip = {
		en = "Seconds before this action runs",
	},
	field_label_event_wait_tooltip_description = {
		en = "Counted from the trigger, not from the action above",
	},
	field_label_event_wait_tooltip_disabled = {
		en = "A held action starts with the trigger",
	},
	field_label_event_every_tooltip = {
		en = "Seconds between repeats",
	},
	field_label_event_every_tooltip_description = {
		en = "Repeats until the trigger drops, or the game sound's stop event plays\n\n0 runs once",
	},
	field_label_event_every_tooltip_disabled = {
		en = "Needs the Is True edge, or a Game Sound with a stop sound",
	},
	event_when_stop_tooltip = {
		en = "Game sound that ends the repeats",
	},
	event_when_stop_tooltip_description = {
		en = "Blank: the sound's own stop event (play becomes stop), when the match is Is",
	},
	toolbar_profile_tooltip = {
		en = "Profile",
	},
	toolbar_profile_tooltip_description = {
		en = "Each profile is its own canvas. A profile tied to a class is picked when you play that class; Default is used for the rest.",
	},
}
