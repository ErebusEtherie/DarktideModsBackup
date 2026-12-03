
local mod = get_mod("hud_studio")

local dl = mod.dl
local ic = dl.icons.icons
local warning = dl.loc_helpers.warning

local important, lines, rt = dl.loc_helpers.important, dl.loc_helpers.lines, dl.str.rich_text

return {

	flip_x = {
		en = "Horizontal",
	},
	flip_y = {
		en = "Vertical",
	},
	flip_xy = {
		en = "Both",
	},
	flip_none = {
		en = "None",
	},
	clip_none = {
		en = "None",
	},
	clip_left = {
		en = "Keep left",
	},
	clip_right = {
		en = "Keep right",
	},
	clip_top = {
		en = "Keep top",
	},
	clip_bottom = {
		en = "Keep bottom",
	},
	clip_top_left = {
		en = "Keep top-left",
	},
	clip_top_right = {
		en = "Keep top-right",
	},
	clip_bottom_left = {
		en = "Keep bottom-left",
	},
	clip_bottom_right = {
		en = "Keep bottom-right",
	},
	clip_center = {
		en = "Keep center",
	},
	clip_center_x = {
		en = "Keep horizontal center",
	},
	clip_center_y = {
		en = "Keep vertical center",
	},
	clip_top_center = {
		en = "Keep top-center",
	},
	clip_bottom_center = {
		en = "Keep bottom-center",
	},
	clip_left_center = {
		en = "Keep left-center",
	},
	clip_right_center = {
		en = "Keep right-center",
	},
	clip_inset = {
		en = "Trim border",
	},
	left_right = {
		en = "Left to right",
	},
	right_left = {
		en = "Right to left",
	},
	top_bottom = {
		en = "Top to bottom",
	},
	bottom_top = {
		en = "Bottom to top",
	},
	center = {
		en = "Center outwards (horizontal)",
	},
	center_vertical = {
		en = "Center outwards (vertical)",
	},
	shape_straight = {
		en = "Straight",
	},
	shape_curved = {
		en = "Curved",
	},
	shape_ring = {
		en = "Ring",
	},

	form_tab_properties = {
		en = " Properties",
	},
	form_tab_details = {
		en = ic.aquila .. " Details",
	},
	form_tab_variables = {
		en = ic.usb .. " Variables",
	},
	form_tab_performance = {
		en = "Rate: %s",
	},
	form_tab_performance_auto = {
		en = "Auto Rate: %s",
	},
	rate_cap_hz_auto = {
		en = "",
	},
	rate_cap_hz = {
		en = "%shz",
	},
	panel_node_edit_style_script = {
		en = "Style Script ",
	},
	panel_node_edit_style_script_error = {
		en = "Style Script [ERROR] ",
	},

	editor_compact_properties_panel = {
		en = "Use Compact Layout",
	},
	editor_compact_properties_panel_description = {
		en = "ON: Labels sit on top of form controls\nOFF: Labels sit on the left of form controls",
	},
	editor_compact_rows = {
		en = "Compact Rows",
	},
	editor_compact_rows_description = {
		en = "Shorter rows in the Blocks panel, fitting more of the tree on screen.",
	},

	curved_top_left = {
		en = "Top-left",
	},
	curved_top_right = {
		en = "Top-right",
	},
	curved_bottom_left = {
		en = "Bottom-left",
	},
	curved_bottom_right = {
		en = "Bottom-right",
	},
	curved_top_left_reversed = {
		en = "Top-left (Reversed Fill)",
	},
	curved_top_right_reversed = {
		en = "Top-right (Reversed Fill)",
	},
	curved_bottom_left_reversed = {
		en = "Bottom-left (Reversed Fill)",
	},
	curved_bottom_right_reversed = {
		en = "Bottom-right (Reversed Fill)",
	},

	semicircle_top = {
		en = "Semicircle Top",
	},
	semicircle_bottom = {
		en = "Semicircle Bottom",
	},
	semicircle_left = {
		en = "Semicircle Left",
	},
	semicircle_right = {
		en = "Semicircle Right",
	},
	semicircle_top_reversed = {
		en = "Semicircle Top (Reversed Fill)",
	},
	semicircle_bottom_reversed = {
		en = "Semicircle Bottom (Reversed Fill)",
	},
	semicircle_left_reversed = {
		en = "Semicircle Left (Reversed Fill)",
	},
	semicircle_right_reversed = {
		en = "Semicircle Right (Reversed Fill)",
	},

	ring_right = {
		en = "Right",
	},
	ring_left = {
		en = "Left",
	},
	ring_top = {
		en = "Top",
	},
	ring_bottom = {
		en = "Bottom",
	},
	ring_right_reversed = {
		en = "Right (Reversed Fill)",
	},
	ring_left_reversed = {
		en = "Left (Reversed Fill)",
	},
	ring_top_reversed = {
		en = "Top (Reversed Fill)",
	},
	ring_bottom_reversed = {
		en = "Bottom (Reversed Fill)",
	},
	block_file_path = {
		en = "Block location: %%appdata%%/Fatshark/Darktide/hud_studio/blocks/[block_id]",
	},
	ide_panel_title = {
		en = "Code Editor",
	},

	ide_scripts_title = {
		en = "Scripts",
	},
	ide_scripts_empty = {
		en = "No code bindings yet.",
	},

	ide_workspace_mine = {
		en = "My Workspace",
	},
	ide_workspace_no_scripts = {
		en = "No scripts in this workspace",
	},

	ide_function_add = {
		en = "Add Function",
	},
	ide_function_add_description = {
		en = "A function every block in this workspace can call as workspace.<name>(...)",
	},

	field_label_function_name = {
		en = "Name",
	},
	function_form_name_help = {
		en = "Lowercase letters, digits and _",
	},
	function_form_name_invalid = {
		en = "Lowercase letters, digits and single _ between them; no leading digit",
	},
	function_form_name_taken = {
		en = "This workspace already has a function by that name",
	},

	function_form_name_ok = {
		en = "workspace.%s(...) in %s",
	},
	function_form_create_button = {
		en = "Add Function",
	},

	function_form_name_fixed = {
		en = "Name fixed: %s",
	},
	function_form_name_free = {
		en = "Renamable until something calls it or it is exported",
	},

	function_form_held_called = {
		en = "remove from all call sites first",
	},
	function_form_held_exported = {
		en = "function exported to mod",
	},

	function_form_call_sites = {
		en = "Call sites",
	},
	function_form_call_sites_none = {
		en = "Nothing calls it",
	},
	call_sites_group = {
		en = "Group",
	},
	call_sites_block = {
		en = "Block",
	},
	call_sites_node = {
		en = "Node",
	},
	call_sites_field = {
		en = "Field",
	},
	call_sites_location = {
		en = "Location",
	},
	call_sites_canvas = {
		en = "Canvas",
	},
	call_sites_trash = {
		en = "Trash",
	},
	call_sites_library = {
		en = "Library",
	},
	field_label_function_delete = {
		en = "Delete",
	},
	function_form_delete = {
		en = "Delete Function",
	},
	function_form_delete_help = {
		en = "Removes it from this workspace; Ctrl+Z brings it back",
	},

	function_carry_conflict = {
		en = "workspace.%s is different in %s: nothing was moved",
	},

	function_carry_export_file = {
		en = "another of the exported blocks' workspaces",
	},

	function_form_delete_refused = {
		en = "Cannot delete: %s",
	},

	field_label_function_param = {
		en = "Parameter %d",
	},
	field_label_function_return = {
		en = "Return %d",
	},
	function_form_param_help = {
		en = "name  type  description",
	},
	function_form_return_help = {
		en = "type  description",
	},
	field_label_function_shared = {
		en = "Shared",
	},
	field_label_function_rate = {
		en = "Rate",
	},
	field_label_function_rate_hz = {
		en = "Custom Rate",
	},

	function_form_rate_data = {
		en = "Data Rate (%s)",
	},
	function_form_rate_animation = {
		en = "Animation Rate (%s)",
	},
	function_form_rate_frame = {
		en = "Every Frame",
	},
	function_form_rate_custom = {
		en = "Custom",
	},
	function_form_shared_help = {
		en = "Off: each calling block runs its own copy",
	},
	function_form_shared_on = {
		en = "One copy for every caller; same arguments share one result per update",
	},

	function_form_param_invalid = {
		en = "'%s' is not a parameter name",
	},
	function_form_param_twice = {
		en = "Two parameters named '%s'",
	},
	function_form_vararg_last = {
		en = "... has to be the last parameter",
	},
	ide_explorer_header = {
		en = "EXPLORER",
	},
	ide_search_header = {
		en = "SEARCH",
	},
	ide_tab_problems = {
		en = "Problems",
	},
	ide_tab_scope = {
		en = "Scope",
	},
	ide_tab_globals = {
		en = "Globals",
	},
	ide_tab_types = {
		en = "Types",
	},
	ide_tab_vibe_code = {
		en = "Vibe Code",
	},

	ide_tab_placeholder = {
		en = "Coming soon.",
	},
	ide_problems_empty = {
		en = "No broken scripts.",
	},
	ide_table_name = {
		en = "Name",
	},
	ide_table_description = {
		en = "Description",
	},
	ide_table_type = {
		en = "Type",
	},
	ide_table_combination = {
		en = "Combination",
	},
	ide_block_script_declare = {
		en = "-- Do shared work here & write results to `state`; nodes read it back as `block.state`",
	},
	ide_block_script_return = {
		en = "",
	},
	ide_block_script = {
		en = "Block Script",
	},
	ide_prose_style = {
		en = "Modify this node's style table in one pass. Return only the keys you want to override.",
	},
	ide_prose_visible = {
		en = "Control this element's visibility with a code hook.",
	},
	ide_prose_script = {
		en = "Runs once every %shz, before its nodes. Time things with t and dt, not update counts. ",
	},

	ide_return_text = {
		en = "numbers are formatted by the `decimals` field",
	},
	ide_return_bar_color = {
		en = "{ a, r, g, b } 0..255, or a list of them: one per cell, in fill order",
	},
	ide_return_current = {
		en = "the `current` value, tested against `max`",
	},
	ide_return_max = {
		en = "the `max` value, which `current` tests against",
	},
	ide_return_style = {
		en = "see the Types tab for its fields",
	},
	ide_return_size_delta = {
		en = "{ w, h } added to the Static size: { -15, -15 } shrinks it",
	},
	ide_hotkeys_button_text = {
		en = "Hotkeys",
	},

	ide_prose_threshold = {
		en = "Compute one half of the ratio the threshold bands are tested against.",
	},
	ide_prose_condition = {
		en = "Compute one operand of this rule row. Compared against the other side by the row's operator.",
	},
	ide_prose_block_subject = {
		en = "this block's ",
	},
	ide_prose_node_subject = {
		en = "this node's ",
	},
	ide_prose_value = {
		en = "Compute the value bound to ",
	},
	ide_end_warning = {
		en = "Write ONLY to: state, block.state, and local variables",
	},
	quick_conditions = {
		en = "Quick Conditions ",
	},
	add_filter = {
		en = "Add Filter ",
	},
	quick_condition_shown = {
		en = " %s",
	},
	gamemodes = {
		en = "Gamemodes",
	},
	classes = {
		en = "Classes",
	},
	static = {
		en = "Static",
	},
	rows = {
		en = "Rows",
	},
	columns = {
		en = "Cols",
	},

	visibility_option_alive = {
		en = ic.person .. " ALIVE",
	},
	visibility_option_in_play = {
		en = ic.person .. " IN PLAY",
	},
	visibility_option_hogtied = {
		en = ic.padlock_closed .. " HOGTIED",
	},
	visibility_option_dead = {
		en = ic.skull_simple .. " DEAD",
	},
	visibility_option_in_party = {
		en = ic.in_party .. " IN PARTY",
	},
	visibility_option_spectating = {
		en = ic.voice_bars_circle .. " SPECTATING",
	},
	visibility_eye_force_hidden = {
		en = "[FORCED-HIDDEN] ",
	},

	class_veteran = {
		en = "VET",
	},
	class_psyker = {
		en = "PSY",
	},
	class_zealot = {
		en = "ZLT",
	},
	class_ogryn = {
		en = "OGR",
	},
	class_arbites = {
		en = "ARB",
	},
	class_hive_scum = {
		en = "HIV",
	},
	class_skitarii = {
		en = "SKT",
	},

	gamemode_mission = {
		en = "MISSION",
	},
	gamemode_hub = {
		en = "HUB",
	},
	gamemode_practice = {
		en = "TRAINING",
	},

	class_veteran_full = {
		en = "Veteran",
	},
	class_psyker_full = {
		en = "Psyker",
	},
	class_zealot_full = {
		en = "Zealot",
	},
	class_ogryn_full = {
		en = "Ogryn",
	},
	class_arbites_full = {
		en = "Arbitrator",
	},
	class_hive_scum_full = {
		en = "Hive Scum",
	},
	class_skitarii_full = {
		en = "Skitarii",
	},
	gamemode_mission_full = {
		en = "Missions",
	},
	gamemode_hub_full = {
		en = "the Mourningstar hub",
	},
	gamemode_practice_full = {
		en = "the Meat Grinder",
	},

	player_1 = {
		en = "Player 1",
	},
	player_2 = {
		en = "Player 2",
	},
	player_3 = {
		en = "Player 3",
	},
	player_4 = {
		en = "Player 4",
	},
	player_spectated = {
		en = "Spectated Player",
	},
	["?"] = {
		en = "?",
	},

	data_source_player_1 = {
		en = "Player 1 (You)",
	},
	data_source_player_2 = {
		en = "Player 2",
	},
	data_source_player_3 = {
		en = "Player 3",
	},
	data_source_player_4 = {
		en = "Player 4",
	},
	data_source_player_spectated = {
		en = "Spectated Player",
	},
	data_source_effects = {
		en = "Active Effects",
	},
	data_source_talents = {
		en = "Talents",
	},
	data_source_buffs = {
		en = "Buffs",
	},
	data_source_keys = {
		en = "Keypress",
	},

	keys = {
		en = "Keypress",
	},
	data_source_actions = {
		en = "Action",
	},

	actions = {
		en = "Action",
	},
	data_source_subtitles = {
		en = "Subtitles",
	},

	data_source_signals_player_1 = {
		en = "Player 1",
	},

	data_category_player = {
		en = "Player",
	},
	data_category_world = {
		en = "World",
	},
	data_category_controls = {
		en = "Controls",
	},
	data_category_signals = {
		en = "Signals",
	},

	field_mode_conditions = {
		en = "Conditions",
	},
	field_mode_source = {
		en = "Source",
	},
	field_mode_code = {
		en = "Code",
	},
	field_mode_cases = {
		en = "Cases",
	},
	field_mode_variable = {
		en = "Variable",
	},
	field_label_variable = {
		en = "Variable",
	},
	field_label_variable_alpha = {
		en = "Opacity",
	},
	field_variable_missing = {
		en = "%s [MISSING!]",
	},
	variable_slot_label = {
		en = "Add New",
	},
	variable_slot_type = {
		en = "- Type -",
	},
	variable_case_add = {
		en = "+ Add Case",
	},
	group_variables_left_behind = {
		en = "Reads %d group variable(s) it no longer has: those fields use their own values.",
	},
	variable_copy = {
		en = "COPY",
	},
	variable_paste = {
		en = "PASTE",
	},

	variable_row_name = {
		en = "Variable",
	},
	variable_copied = {
		en = "Copied %s variable(s)",
	},
	variable_pasted = {
		en = "Pasted %s variable(s)",
	},

	variable_select = {
		en = "- Select -",
	},
	variable_selected_count = {
		en = "%s selected",
	},
	variable_name = {
		en = "Name",
	},
	variable_type = {
		en = "Type",
	},
	variable_id = {
		en = "ID",
	},
	variable_mode = {
		en = "Mode",
	},
	variable_default = {
		en = "Default",
	},
	variable_case = {
		en = "Case",
	},
	variable_case_value = {
		en = "Value",
	},
	variable_preview = {
		en = "Preview",
	},
	variable_type_number = {
		en = "Number",
	},
	variable_type_text = {
		en = "Text",
	},
	variable_type_bool = {
		en = "Boolean",
	},
	variable_type_color = {
		en = "Color",
	},
	variable_type_material = {
		en = "Material",
	},
	variable_type_enum = {
		en = "Choice",
	},
	variable_options = {
		en = "Options",
	},
	variable_exposed = {
		en = "User-editable",
	},
	variable_exposed_none = {
		en = "None",
	},
	variable_exposed_count = {
		en = "%s variable(s)",
	},
	variable_value_true = {
		en = "true",
	},
	variable_value_false = {
		en = "false",
	},
	field_mode_fixed = {
		en = "Static",
	},

	field_mode_image = {
		en = "Image",
	},

	field_mode_font = {
		en = "Custom",
	},

	font_files_none = {
		en = "No .slug fonts in this folder",
	},

	field_mode_fill = {
		en = "Fill color",
	},

	field_mode_screen = {
		en = "Screen",
	},

	image_files_loading = {
		en = "Reading folder...",
	},
	image_files_none = {
		en = "No images in this folder",
	},
	image_simple_assets_missing = {
		en = "SimpleAssets is not enabled",
	},
	image_file_missing = {
		en = "%s  (missing)",
	},

	field_mode_data_source = {
		en = "Data Source",
	},

	field_mode_controls = {
		en = "Controls",
	},
	field_mode_sound = {
		en = "Game Sound",
	},
	event_match_exact = {
		en = "Is",
	},
	event_match_start = {
		en = "Starts With",
	},
	event_match_end = {
		en = "Ends With",
	},
	event_match_contains = {
		en = "Contains",
	},
	event_match_pattern = {
		en = "Pattern",
	},
	event_run_hidden_on = {
		en = "Even when hidden",
	},
	event_run_hidden_off = {
		en = "Only when visible",
	},
	field_label_event_mute = {
		en = "Mute",
	},
	field_label_event_only_when = {
		en = "...and...",
	},
	field_label_event_stop = {
		en = "...until",
	},
	field_label_event_wait = {
		en = "Delay",
	},
	field_label_event_every = {
		en = "Repeat Every",
	},

	field_mode_signals = {
		en = "Signals",
	},
	field_mode_thresholds = {
		en = "Thresholds",
	},

	field_mode_localized = {
		en = "Localized",
	},

	lib_save_form_save = {
		en = "Save to Library",
	},
	lib_save_form_missing_name = {
		en = "Name Required",
	},
	lib_save_form_await_blur = {
		en = "Confirm Name (Enter)",
	},
	lib_save_form_overwrite = {
		en = "Overwrite %s?",
	},
	lib_save_form_save_folder = {
		en = "Save Group to Library",
	},

	field_hint_max = {
		en = "[Max %d]",
	},
	field_hint_up_to = {
		en = "[Up to %d]",
	},
	field_label_block_name = {
		en = "Block Name",
	},
	field_label_library_name = {
		en = "Library Name",
	},
	field_label_summary = {
		en = "Summary",
	},
	field_label_mod_version = {
		en = "Version",
	},
	field_label_requires = {
		en = "Dependencies",
	},
	field_label_tags = {
		en = "Tags",
	},
	field_label_save_to = {
		en = "Save To",
	},
	lib_workspace_mine = {
		en = "My workspace",
	},
	field_label_screen_anchor = {
		en = "Screen Anchor",
	},

	field_help_block_name = {
		en = "What the block is called in the Blocks panel.",
	},
	field_help_group_name = {
		en = "What the group is called in the Blocks panel and the Block Library.",
	},
	field_help_library_name = {
		en = "The block's title and button label in the Block Library.",
	},
	field_help_summary = {
		en = "Describe the purpose or appearance. Shown in the Block Library's details pane.",
	},
	field_help_tags = {
		en = warning("A mod workspace holds up to %d tags."),
	},

	tags_pick_empty = {
		en = "Type to search or create tags",
	},
	tags_create = {
		en = 'Create "%s"',
	},
	tags_full_record = {
		en = "Full: up to %d tags each",
	},
	tags_full_workspace = {
		en = "Workspace full: %d tags",
	},
	export_form_cleanup = {
		en = "Wipe Inactive Bindings",
	},

	f_form_title = {
		en = "Group",
	},
	f_form_coming_soon = {
		en = "Coming soon!",
	},
	f_form_trash_title = {
		en = "Deleted Items",
	},
	f_form_mod_group_note = {
		en = "This group was shipped by a mod. Its blocks stay in it; hide the ones you don't want.",
	},
	f_form_trash_note = {

		en = lines(
			"Deleted Items (%d)",
			"Deleted blocks are kept here and never drawn. Drag one back up the tree to"
				.. " restore it, or delete it again to remove it for good."
		),
	},
	ide_open_button_text = {
		en = "Open Ide %s",
	},

	ide_open = {
		en = "Open IDE…",
	},
	ide_open_with_errors = {
		en = "Open IDE… (Error)",
	},
	ide_contains_errors = {
		en = "(Error)",
	},
	ide_save_notification = {
		en = "Running script",
	},
	script_edit = {
		en = "Edit Script…",
	},
	script_add = {
		en = "Add Function…",
	},

	field_label_visible = {
		en = "Visible",
	},
	field_label_source = {
		en = "Source",
	},
	field_label_field = {
		en = "Field",
	},

	field_preview_current = {
		en = "Current: %s",
	},
	field_preview_none = {
		en = "no value",
	},

	field_label_to = {
		en = "To",
	},
	field_label_name = {
		en = "Name",
	},
	field_label_value = {
		en = "Value",
	},
	field_label_value_preview = {
		en = "Value Preview",
	},

	field_preview_unset = {
		en = "Unset",
	},
	field_label_preset = {
		en = "Preset",
	},
	field_label_amount = {
		en = "Amount",
	},
	field_label_amount_y = {
		en = "Vertical",
	},
	field_label_loc_id = {
		en = "Localization ID",
	},

	field_label_width = {
		en = "Width",
	},
	field_label_delta = {
		en = "Delta",
	},
	field_label_height = {
		en = "Height",
	},
	field_label_decimals = {
		en = "Decimals",
	},
	field_label_timing = {
		en = ic.stopwatch .. " Timing",
	},

	section_events = {
		en = ic.envelope .. " Events",
	},
	event_add = {
		en = "+ Add Event",
	},
	event_sound_logger = {
		en = "WWISE LOGGER",
	},
	event_sound_logger_clear = {
		en = "Clear History",
	},

	event_sound_logger_empty = {
		en = "Listening for game sounds...",
	},

	event_summary = {
		en = "%s: %s",
	},

	event_summary_more = {
		en = "%s  (+%d)",
	},
	event_action_add = {
		en = "+ Add Action",
	},
	event_action_silence = {
		en = "Silence Game Sound",
	},
	field_label_event_pattern = {
		en = "",
	},
	field_label_event_when = {
		en = "When...",
	},
	field_label_event_edge = {
		en = "",
	},
	event_edge_true = {
		en = "Becomes True",
	},
	event_edge_false = {
		en = "Becomes False",
	},
	event_edge_changes = {
		en = "Changes",
	},
	event_edge_while = {
		en = "Is True",
	},
	field_label_event_loop = {
		en = "Loop",
	},
	event_loop_gapless = {
		en = "Gapless",
	},
	event_loop_retrigger = {
		en = "Retrigger",
	},
	event_loop_custom = {
		en = "Custom",
	},
	event_loop_off = {
		en = "Off",
	},
	field_label_event_fade_out = {
		en = "Fade Out",
	},
	field_label_event_linger = {
		en = "Linger",
	},
	event_action_audio = {
		en = "Play Audio File",
	},
	event_action_random = {
		en = "Play Random Audio File",
	},
	field_label_event_subfolder = {
		en = "",
	},
	event_folder_top = {
		en = "(top folder)",
	},
	event_folder_count = {
		en = "%s  (%d)",
	},
	event_action_wwise = {
		en = "Play Game Sound",
	},
	event_action_replay = {
		en = "Replay Sound",
	},
	field_label_event_volume = {
		en = "Volume %%",
	},
	field_label_event_volume_value = {
		en = "",
	},
	field_label_event_file = {
		en = "",
	},
	field_label_event_sound = {
		en = "",
	},
	event_sound_placeholder = {
		en = "e.g. wwise/events/weapon/...",
	},
	field_label_event_delay = {
		en = "...and holds for",
	},
	field_label_event_cooldown = {
		en = "Cooldown",
	},
	event_files_none = {
		en = "No audio files in this folder",
	},
	event_simple_audio_missing = {
		en = "SimpleAudio is not enabled",
	},
	event_simple_audio_note = {
		en = "Sound actions play through the SimpleAudio mod, which is not installed or is switched off. Nothing will sound until it is enabled.",
	},
	field_label_fade_in = {
		en = "Fade In",
	},
	field_label_fade_out = {
		en = "Fade Out",
	},
	field_label_linger = {
		en = "Linger",
	},
	field_label_delay = {
		en = "Delay",
	},
	field_label_easing = {
		en = "Easing",
	},
	field_label_duration = {
		en = "Duration",
	},
	field_label_threshold_mode = {
		en = "Threshold Mode",
	},
	behaviour_step = {
		en = "Step",
	},
	behaviour_gradient = {
		en = "Gradient",
	},
	behaviour_smooth = {
		en = "Smooth",
	},
	td_bands_label = {
		en = "Bands",
	},
	td_preview_start = {
		en = "Preview",
	},
	td_preview_stop = {
		en = "Stop",
	},

	field_label_color = {
		en = "Color",
	},
	field_label_bg_color = {
		en = "Background",
	},
	field_label_outline_color = {
		en = "Outline",
	},
	field_label_fill_shadow_color = {
		en = "Fill shadow",
	},
	field_label_ghost_color = {
		en = "Ghost trail",
	},
	field_label_ghost_speed = {
		en = "Ghost speed",
	},
	field_label_ghost_delay = {
		en = "Ghost delay",
	},
	field_label_size = {
		en = "Size",
	},
	field_label_offset = {
		en = "Position",
	},
	field_label_font_type = {
		en = "Font",
	},
	field_label_font_size = {
		en = "Font size",
	},
	field_label_text = {
		en = "Text",
	},
	field_label_material = {
		en = "Material",
	},
	field_label_material_fallback = {
		en = "Fallback",
	},
	field_label_color_fallback = {
		en = "Fallback color",
	},
	field_label_current = {
		en = "Current",
	},
	field_label_max = {
		en = "Max",
	},
	field_label_segments = {
		en = "Segments",
	},
	field_label_segment_gap = {
		en = "Segment gap",
	},
	field_label_thickness = {
		en = "Thickness",
	},
	field_label_outline_thickness = {
		en = "Outline thickness",
	},
	field_label_orientation = {
		en = "Orientation",
	},
	field_label_shape = {
		en = "Shape",
	},
	field_label_align = {
		en = "Alignment",
	},
	field_label_flip = {
		en = "Flip",
	},
	field_label_clip = {
		en = "Clip",
	},
	field_label_rotation = {
		en = "Rotation",
	},
	field_label_opacity = {
		en = "Opacity",
	},
	field_label_backing_color = {
		en = "Backing color",
	},
	field_label_shadow = {
		en = "Shadow",
	},
	field_label_shadow_mode = {
		en = "Shadow color",
	},
	field_label_shadow_lightness = {
		en = "Lightness",
	},
	shadow_mode_engine = {
		en = "Engine",
	},
	shadow_mode_text = {
		en = "Text color",
	},
	field_label_shrink_to_fit = {
		en = "Shrink to Fit",
	},
	field_label_full_color_range = {
		en = "Full Color Range",
	},
	field_label_fill_texture = {
		en = "Fill texture",
	},
	field_label_fill_material = {
		en = "Fill material",
	},
	field_label_bg_material = {
		en = "Background material",
	},
	field_label_fill_fit = {
		en = "Fill fit",
	},

	fill_texture_square = {
		en = "Square",
	},
	fill_texture_stripes_1 = {
		en = "Stripes 1",
	},
	fill_texture_stripes_2 = {
		en = "Stripes 2",
	},
	fill_texture_raster = {
		en = "Raster",
	},
	fill_texture_smoke = {
		en = "Smoke",
	},

	fill_material_solid = {
		en = "Solid",
	},
	fill_fit_reveal = {
		en = "Reveal",
	},
	fill_fit_stretch = {
		en = "Stretch",
	},

	section_title_owned = {
		en = "%s %s",
	},
	section_owner_block = {
		en = "Block",
	},
	section_script = {
		en = "Script",
	},
	section_visibility = {
		en = "Visibility",
	},
	section_transitions = {
		en = "Transitions",
	},
	section_tools = {
		en = " Tools",
	},
	section_style = {
		en = "Style",
	},
	section_customise = {
		en = "Customise",
	},
	section_value = {
		en = "Value",
	},
	section_performance_info = {
		en = "Performance Info",
	},
	section_layout = {
		en = "Layout",
	},
	section_mass_update = {
		en = "Mass Update",
	},
	field_label_update_rate = {
		en = "Update Rate",
	},
	update_rate_auto = {
		en = "Automatic",
	},
	update_rate_auto_derived = {
		en = "Automatic (%s)",
	},
	update_rate_frame = {
		en = "Frame",
	},
	b_form_rate_cap = {
		en = "Max Update Rate",
	},
	rate_cap_none = {
		en = "As Authored",
	},
	tier_summary = {
		en = "%d nodes: %d data, %d animation, %d every frame",
	},
	tier_frame_warning = {
		en = "%d node(s) update every frame, whatever the rate settings. Max Update Rate caps them.",
	},
	lib_tier_line = {
		en = "Rates: %d data, %d animation, %d every frame",
	},

	easing_linear = {
		en = "Linear",
	},
	easing_in_out = {
		en = "Ease In-Out",
	},

	align_left = {
		en = "Top-left",
	},
	align_center = {
		en = "Top-center",
	},
	align_right = {
		en = "Top-right",
	},

	align_top_left = {
		en = "Top-left",
	},
	align_top_center = {
		en = "Top-center",
	},
	align_top_right = {
		en = "Top-right",
	},
	align_center_left = {
		en = "Center-left",
	},
	align_center_center = {
		en = "Center",
	},
	align_center_right = {
		en = "Center-right",
	},
	align_bottom_left = {
		en = "Bottom-left",
	},
	align_bottom_center = {
		en = "Bottom-center",
	},
	align_bottom_right = {
		en = "Bottom-right",
	},

	scale_number = {
		en = "Number",
	},
	scale_percent = {
		en = "Percentage",
	},
	scale_boolean = {
		en = "True / False",
	},

	value_mode_single = {
		en = "Single",
	},
	value_mode_chain = {
		en = "Chain",
	},

	value_mode_action = {
		en = "%s Mode",
	},

	n_form_segment = {
		en = "Segment %d",
	},

	field_label_text_chain = {
		en = "Text Chain",
	},
	text_chain_open = {
		en = "Text Chain Editor",
	},
	text_chain_copy = {
		en = "COPY",
	},
	text_chain_paste = {
		en = "PASTE",
	},
	text_chain_copied = {
		en = "Copied text chain",
	},
	text_chain_empty = {
		en = "(empty)",
	},

	field_label_visible_if = {
		en = "Visible if",
	},

	field_mode_always = {
		en = "Always Visible",
	},
	field_label_prefix = {
		en = "Prefix",
	},
	field_label_suffix = {
		en = "Suffix",
	},
	field_label_separator = {
		en = "Separator",
	},
	field_label_segment_size = {
		en = "Size %%",
	},
	field_label_hide_zero = {
		en = "Hide when zero",
	},
	segment_color_node = {
		en = "Node Color",
	},
	segment_color_custom = {
		en = "Custom",
	},

	b_form_scale = {
		en = "Scale",
	},
	b_form_scale_factor = {
		en = "Factor",
	},
	b_form_scale_anchor = {
		en = "Anchor",
	},

	anchor_auto = {
		en = "Auto",
	},

	anchor_auto_derived = {
		en = "%s",
	},
	anchor_origin = {
		en = "Origin",
	},
	anchor_top_left = {
		en = "Top-left",
	},
	anchor_top = {
		en = "Top",
	},
	anchor_top_right = {
		en = "Top-right",
	},
	anchor_left = {
		en = "Center-left",
	},
	anchor_center = {
		en = "Center",
	},
	anchor_right = {
		en = "Center-right",
	},
	anchor_bottom_left = {
		en = "Bottom-left",
	},
	anchor_bottom = {
		en = "Bottom",
	},
	anchor_bottom_right = {
		en = "Bottom-right",
	},
	b_form_opacity = {
		en = "Opacity",
	},
	b_form_opacity_value = {
		en = "Amount",
	},
	b_form_follow_camera = {
		en = "Follow Camera",
	},
	b_form_follow_motion = {
		en = "Follow Motion",
	},
	b_form_follow_motion_off = {
		en = "Off",
	},
	b_form_follow_motion_motion = {
		en = "Camera Sway",
	},
	b_form_follow_motion_crosshair = {
		en = "Crosshair",
	},
	b_form_follow_camera_strength = {
		en = "Camera Strength",
	},
	b_form_follow_camera_delay = {
		en = "Camera Delay",
	},
	b_form_follow_intensity = {
		en = "Intensity",
	},
	b_form_follow_user_note = {
		en = "Always customisable by user",
	},

	b_form_rebind_label = {
		en = "Rebind Source",
	},
	b_form_rebind_any_player = {
		en = "Any Player",
	},
	b_form_rebind_rewrite_code = {
		en = "Rewrite Code Bodies",
	},
	b_form_rebind_rewrite_script = {
		en = "Rewrite Block Script",
	},
	b_form_rebind_button_text = {
		en = "Rebind",
	},
	b_form_rebind_button_text_changed = {
		en = "Rebind %d",
	},
	b_form_rebind_button_text_changed_and_skipped = {
		en = "Rebind %d (%d Incompatible)",
	},
	b_form_rebind_button_text_nothing_to_rebind = {
		en = "Nothing To Rebind",
	},

	b_form_mod_by = {
		en = "%s by %s",
	},
	b_form_mod_owner_missing_label = {
		en = "Status",
	},
	b_form_mod_owner_missing = {
		en = "Not installed",
	},
	b_form_mod_requires_label = {
		en = "Needs",
	},
	b_form_mod_requires_note = {
		en = important("This block is switched off because a mod it requires is disabled or uninstalled."),
	},
	b_form_mod_note = {
		en = lines(
			important("Important: "),
			"",
			"Duplicating mod blocks means you:",
			"- take ownership of errors",
			"- won't be able to update without losing your changes"
		),
	},
	b_form_mod_duplicate = {
		en = "Duplicate To Edit",
	},
	b_form_mod_duplicate_group = {
		en = "Duplicate Group To Edit",
	},

	b_form_rebind_warning = {
		en = "Points every binding on this block to another player, including inactive bindings",
	},
	b_form_cleanup_label = {
		en = "Inactive Bindings",
	},
	b_form_cleanup_button_text = {
		en = "Clean Up %d",
	},
	b_form_cleanup_button_text_nothing = {
		en = "Nothing To Clean Up",
	},
	b_form_cleanup_note = {
		en = "Wipes every binding kept behind a field's current mode, e.g. a Data Source left under Code",
	},

	block_row_mod_chip_text = {
		en = "[MOD]",
	},
	block_row_mod_chip_owner = {
		en = "From %s",
	},
	block_row_mod_chip_owner_by = {
		en = "From %s, by %s",
	},
	block_row_mod_chip_owner_missing = {
		en = "From %s (not installed)",
	},

	block_row_hidden_chip_text = {
		en = "[HIDDEN]",
	},

	chip_deleted = {
		en = "[DELETED]",
	},
	chip_info = {
		en = "INFO",
	},
	chip_in_use = {
		en = "IN USE",
	},
	chip_user_editable = {
		en = "USER-EDITABLE",
	},

	deleted_row_label = {
		en = "Deleted Nodes (%s)",
	},

	canvas_row_title = {
		en = "Mod Canvas",
	},
	canvas_title = {
		en = "Canvas",
	},

	dt_canvas_title = {
		en = "Toggle Vanilla Elements",
	},
	toolbar_open_dt_canvas = {
		en = "Toggle Vanilla Elements",
	},
	toolbar_open_darktide_grid = {
		en = "Guides",
	},
	section_guides_generate = {
		en = "Generate",
	},
	section_guides_horizontal = {
		en = "Horizontal Guides",
	},
	section_guides_vertical = {
		en = "Vertical Guides",
	},
	guides_generate = {
		en = "Generate",
	},
	guides_add = {
		en = "+ Add",
	},
	guides_empty = {
		en = "No guides",
	},
	guides_px = {
		en = "%d px",
	},
	dt_canvas_player_1 = {
		en = "Player 1 (You) Panel",
	},
	dt_canvas_player_2 = {
		en = "Player 2 Panel",
	},
	dt_canvas_player_3 = {
		en = "Player 3 Panel",
	},
	dt_canvas_player_4 = {
		en = "Player 4 Panel",
	},
	dt_canvas_dodge_stamina = {
		en = "Dodge/Stamina Meter",
	},
	dt_canvas_peril = {
		en = "Peril Indicator",
	},
	dt_canvas_ability = {
		en = "Ability Container",
	},
	dt_canvas_equipment = {
		en = "Equipment Panel",
	},
	dt_canvas_force_greatsword_charge = {
		en = "Force Greatsword (FGS) Charge Bar",
	},
	dt_canvas_weapon_charge_up = {
		en = "Weapon Charge-up Bar (Power sword, etc.)",
	},
	dt_canvas_weapon_heat = {
		en = "Weapon Heat Bar (Relic blade, etc.)",
	},
	dt_canvas_weapon_special_charges = {
		en = "Special Charge Bar (Mechanicus power sword, etc.)",
	},
	dt_canvas_move_buffs = {
		en = "Move Buff Row",
	},
	dt_canvas_move_killfeed = {
		en = "Move Kill Feed",
	},
	dt_canvas_move_objectives = {
		en = "Move Objectives",
	},
	dt_canvas_move_objective_popup = {
		en = "Move Objective Popup",
	},
	dt_canvas_move_chat = {
		en = "Move Chat",
	},
	dt_canvas_subtitles = {
		en = "Subtitles",
	},

	dt_canvas_player_1_caption = { en = "Player 1" },
	dt_canvas_player_2_caption = { en = "Player 2" },
	dt_canvas_player_3_caption = { en = "Player 3" },
	dt_canvas_player_4_caption = { en = "Player 4" },
	dt_canvas_crosshair_caption = { en = "Crosshair Bars" },
	dt_canvas_dodge_stamina_caption = { en = "Dodge / Stamina" },
	dt_canvas_peril_caption = { en = "Peril" },
	dt_canvas_subtitles_caption = { en = "Subtitles" },
	dt_canvas_move_buffs_caption = { en = "Buffs" },
	dt_canvas_move_killfeed_caption = { en = "Kill Feed" },
	dt_canvas_move_objectives_caption = { en = "Objectives" },
	dt_canvas_move_objective_popup_caption = { en = "Objective Popup" },
	dt_canvas_move_chat_caption = { en = "Chat" },
	dt_canvas_equipment_caption = { en = "Equipment" },
	dt_canvas_ability_caption = { en = "Ability" },
	dt_canvas_crosshair = {
		en = "Crosshair Area (Charge and Counter Bars)",
	},

	panel_blocks_title = {
		en = "Blocks",
	},
	f_row_title = {
		en = "Deleted Items",
	},
	f_row_title_filled = {
		en = "Deleted Items (%d)",
	},
	panel_properties_title = {
		en = "Properties",
	},
	panel_ide_title = {
		en = "Code Editor",
	},
	panel_texture_browser_title = {
		en = "Texture Browser",
	},

	panel_threshold_title = {
		en = "Threshold Designer",
	},
	panel_condition_title = {
		en = "Condition Builder",
	},
	panel_library_title = {
		en = "Block Library",
	},
	toolbar_library_label = {
		en = "Library",
	},
	search_placeholder = {
		en = "search",
	},

	dropdown_more_results = {
		en = "+ %d more",
	},
	panel_help_title = {
		en = "Help",
	},
	help_search_no_results = {
		en = "No results",
	},
	toolbar_help_label = {
		en = ic.rank .. " Help",
	},

	toolbar_profiler_label = {
		en = ic.stopwatch .. " Profiler",
	},
	panel_profiler_title = {
		en = "Profiler",
	},
	profiler_run = {
		en = "Run",
	},
	profiler_rerun = {
		en = "Re-run",
	},
	profiler_save = {
		en = "Save",
	},
	profiler_copy = {
		en = "Copy",
	},
	profiler_empty = {
		en = lines(
			mod.dl.str.rich_text("What to expect:", { underline = true }),
			"- The profiler runs for about 30 seconds",
			"- Your HUD will turn off and on several times",
			"- Open the editor again to see your results once notified",
			"",
			warning("Play in the same conditions for the entire 30 seconds"),
			warning("Uncap your FPS and turn off v-sync"),
			important("Do not open chat, the editor, or any other menu", true),
			important("Do not ALT+TAB", true)
		),
	},

	profiler_running = {
		en = "Test %d/%d - do not open the editor",
	},
	profiler_waiting = {
		en = "Warming up...",
	},

	profiler_summary = {
		en = "Summary: %.2f ms/frame (~%.0f fps), noise ±%.2f",
	},
	profiler_within_noise = {
		en = "Summary: (%.2f ms/frame, ~%.0f fps, noise ±%.2f)",
	},

	profiler_frame_line = {
		en = "Frame time: HUD on %.2f ms (%.0f fps), HUD off %.2f ms (%.0f fps)",
	},

	profiler_pinned = {
		en = lines(
			warning("Can't measure FPS impact: frametime held at %.2f ms (%.0f fps)"),
			warning("      - a driver / RTSS / G-Sync / vsync FPS cap? Uncap and re-run", false, false)
		),
	},
	profiler_canvas_line = {
		en = "Canvas: eval %.2f + draw %.2f ms/frame, over %d frames",
	},

	profiler_overhead_line = {
		en = "Measuring cost: %.2f ms/frame (factored in)",
	},

	profiler_capped = {
		en = "HUD Studio: can't measure, frame rate is capped by %s - uncap it and re-run",
	},
	profiler_cap_vsync = {
		en = "vsync",
	},
	profiler_cap_fps = {
		en = "the %d fps limit",
	},

	profiler_cannot_close = {
		en = "Can't start: something is keeping the editor open",
	},

	profiler_block_visible = {
		en = "visibility",
	},
	profiler_block_script = {
		en = "block script + variables",
	},
	profiler_block_nodes = {
		en = "node bindings",
	},
	profiler_block_transform = {
		en = "zoom + offset",
	},
	profiler_block_draw = {
		en = "draw",
	},
	profiler_block_updates = {
		en = "node updates / second",
	},

	profiler_text_node = {
		en = "%s (%.0f%% changed, %d fit misses)",
	},
	profiler_providers_leak = {
		en = "Providers ran %.1f times a frame with the HUD off",
	},

	profiler_category_overview = {
		en = "Overview",
	},
	profiler_unit_overview = {
		en = "value",
	},
	profiler_category_blocks = {
		en = "Blocks",
	},
	profiler_unit_blocks = {
		en = "ms/frame",
	},
	profiler_category_bindings = {
		en = "Bindings",
	},
	profiler_unit_bindings = {
		en = "ms/frame",
	},
	profiler_category_draw = {
		en = "Draw by node type",
	},
	profiler_unit_draw = {
		en = "ms/frame",
	},
	profiler_category_text = {
		en = "Text",
	},
	profiler_unit_text = {
		en = "ms/frame",
	},
	profiler_category_providers = {
		en = "Providers",
	},
	profiler_unit_providers = {
		en = "ms/frame",
	},
	profiler_category_tiers = {
		en = "Update tiers",
	},
	profiler_unit_tiers = {
		en = "updates/frame",
	},
	profiler_category_drivers = {
		en = "Visit drivers",
	},
	profiler_unit_drivers = {
		en = "percent of frames",
	},
	profiler_col_name = {
		en = "Name",
	},
	profiler_col_group = {
		en = "Group",
	},
	profiler_finished = {
		en = "Profile Finished - Open Editor for results",
	},
	profiler_cursor_cancelled = {
		en = "Profile Cancelled - chat or menu opened",
	},
	profiler_editor_cancelled = {
		en = "Profile Cancelled - editor opened",
	},
	profiler_focus_cancelled = {
		en = "Profile Cancelled - you alt+tabbed",
	},

	profiler_group_eval = {
		en = "Evaluate",
	},
	profiler_group_draw = {
		en = "Draw",
	},
	profiler_group_memory = {
		en = "Memory",
	},
	profiler_group_ticks = {
		en = "Ticks",
	},
	profiler_overview_eval = {
		en = "Evaluate, ms/frame",
	},
	profiler_overview_draw = {
		en = "Draw, ms/frame",
	},
	profiler_overview_evaluated = {
		en = "Frames that evaluated",
	},
	profiler_overview_nodes = {
		en = "Nodes per evaluate",
	},
	profiler_overview_us_per_node = {
		en = "Evaluate us per node",
	},
	profiler_overview_providers = {
		en = "Provider writes per frame",
	},
	profiler_overview_binding_calls = {
		en = "Binding calls per frame",
	},
	profiler_overview_us_per_call = {
		en = "Binding us per call",
	},
	profiler_overview_text_draws = {
		en = "Text draws per frame",
	},
	profiler_overview_text_chars = {
		en = "Text characters per frame",
	},
	profiler_overview_text_shadowed = {
		en = "Shadowed text draws per frame",
	},
	profiler_overview_text_formats = {
		en = "Text re-formats per frame",
	},
	profiler_overview_text_fits = {
		en = "Shrink-to-fit lookups per frame",
	},
	profiler_overview_text_fit_misses = {
		en = "Shrink-to-fit misses per frame",
	},
	profiler_overview_quads = {
		en = "Quads per frame",
	},
	profiler_overview_eval_kb = {
		en = "Evaluate KB allocated per frame",
	},
	profiler_overview_draw_kb = {
		en = "Draw KB allocated per frame",
	},
	profiler_overview_canvas_ticks = {
		en = "Frames the canvas ticked",
	},
	profiler_overview_animation_ticks = {
		en = "Animation block ticks per frame",
	},
	profiler_overview_data_ticks = {
		en = "Data block ticks per frame",
	},
	profiler_overview_between = {
		en = "Between-tick visits per frame",
	},
	profiler_text_phases = {
		en = "Phases",
	},
	profiler_text_prep = {
		en = "Prep",
	},
	profiler_text_fit = {
		en = "Shrink to fit",
	},
	profiler_text_engine = {
		en = "Engine draw",
	},
	profiler_text_nodes = {
		en = "Nodes",
	},

	profiler_tier = {
		en = "%s (%.0f nodes, each updated %d%% of frames)",
	},
	profiler_canvas = {
		en = "Canvas overhead",
	},

	profiler_misc = {
		en = "misc (%d)",
	},
	profiler_no_rows = {
		en = "Nothing measured",
	},
	profiler_saved = {
		en = "Profile saved: %s",
	},
	profiler_save_failed = {
		en = "Profile could not be saved",
	},
	profiler_save_exists = {
		en = "A saved run is already called %s",
	},
	profiler_load_failed = {
		en = "Could not load %s",
	},
	profiler_saved_runs = {
		en = "Saved runs",
	},
	profiler_name_placeholder = {
		en = "Run name",
	},
	profiler_delete = {
		en = "Delete",
	},
	profiler_delete_confirm = {
		en = "Delete the saved run %s? This can't be undone.",
	},
	profiler_delete_failed = {
		en = "Could not delete %s",
	},

	panel_threshold_title_dynamic = {
		en = "Threshold Designer - %s → %s",
	},
	panel_text_chain_title = {
		en = "Text Chain Editor",
	},

	panel_text_chain_title_dynamic = {
		en = "Text Chain Editor - %s",
	},

	text_chain_piece_empty = {
		en = "empty",
	},

	text_chain_scroll = {
		en = "Scroll",
	},
	text_chain_delete = {
		en = "Delete Segment",
	},
	text_chain_move_left = {
		en = "Move Left",
	},
	text_chain_move_right = {
		en = "Move Right",
	},

	panel_condition_title_dynamic = {
		en = "Condition Builder - %s",
	},

	panel_texture_browser_title_dynamic = {
		en = "Texture Browser - %s (%d)",
	},
	panel_library_title_dynamic = {
		en = "Block Library - %s (%d)",
	},

	panel_library_title_status = {
		en = "%s  -  %s",
	},

	texture_browser_copy_hint = {
		en = "Right-click to copy",
	},
	texture_browser_section_materials = {
		en = "Materials",
	},
	texture_browser_section_textures = {
		en = "Textures",
	},

	td_values_heading = {
		en = "Values",
	},
	td_designer_heading = {
		en = "Designer",
	},

	td_ratio_from_value = {
		en = "Node",
	},
	td_ratio_custom = {
		en = "Custom",
	},

	td_open_text_no_bands = {
		en = "No thresholds",
	},
	td_open_text_band = {
		en = "1 threshold",
	},
	td_open_text_bands = {
		en = "%d thresholds",
	},

	history_undo = {
		en = "Undo",
	},
	history_redo = {
		en = "Redo",
	},
	node_drag_uses_variables = {
		en = "Node uses variables the destination Block doesn't have - copy those over first.",
	},

	node_drag_calls_functions = {
		en = "Node calls workspace.%s, which %s doesn't have - copy and paste it instead.",
	},
	history_nothing_undo = {
		en = "Nothing to undo",
	},
	history_nothing_redo = {
		en = "Nothing to redo",
	},
	clipboard_copied_node = {
		en = "Node copied",
	},
	clipboard_copied_nodes = {
		en = "%d nodes copied",
	},
	clipboard_copied_block = {
		en = "Block copied",
	},
	cp_save_colour = {
		en = "Save Color",
	},
	cp_delete_colour = {
		en = "Delete Color",
	},
	cp_saved_full = {
		en = "Saved colours are full -- delete one first",
	},
	cp_copied = {
		en = "Copied colour %s",
	},
	cp_clipboard_not_colour = {
		en = "Clipboard is not an { A, R, G, B } colour table",
	},
	cp_values_out_of_range = {
		en = "Colour values must be 0-255",
	},
	cp_pasted = {
		en = "Pasted colour { %d, %d, %d, %d }",
	},

	lib_cat_all = {
		en = ic.diamantine .. " All",
	},
	lib_cat_saved = {
		en = "My workspace",
	},
	lib_my_workspace_author = {
		en = "by me!",
	},

	lib_mod_header_by = {
		en = "By %s",
	},

	lib_sidebar_button = {
		en = ic.playstation_menu_button .. "  Workspaces & Mods",
	},

	lib_mode_rows = {
		en = "Rows",
	},
	lib_mode_grid = {
		en = "Grid",
	},
	lib_section_workspaces = {
		en = "WORKSPACES",
	},
	lib_section_mods = {
		en = "MODS",
	},

	lib_workspace_card_line = {
		en = "by %s  |  %s",
	},

	lib_workspace_card_author = {
		en = "by %s",
	},
	lib_chip_all_in_sync = {
		en = "ALL IN-SYNC",
	},
	lib_chip_to_export = {
		en = "%d TO EXPORT",
	},
	lib_chip_canvas_ahead = {
		en = "%d EDITED, NOT SAVED",
	},

	lib_chip_previews_disabled = {
		en = "No Previews: Install SimpleAssets v2.0",
	},
	lib_chip_unsaved_changes = {
		en = "UNSAVED CHANGES",
	},
	lib_chip_no_author = {
		en = "NO AUTHOR",
	},
	lib_chip_no_mod_name = {
		en = "NO MOD NAME",
	},
	field_label_mod_id = {
		en = "Mod ID",
	},
	field_label_readable_name = {
		en = "Mod Name",
	},
	field_label_mod_author = {
		en = "Author",
	},
	field_label_export_folder = {
		en = "Export Folder",
	},

	workspace_form_id_placeholder = {
		en = "e.g. my_cool_hud_mod",
	},

	workspace_form_id_stand_in = {
		en = "<mod id>",
	},
	workspace_form_name_placeholder = {
		en = "e.g. My Cool HUD Mod",
	},
	workspace_form_author_placeholder = {
		en = "e.g. White Monster Fan 23",
	},

	workspace_form_id_help_create = {
		en = "New Mod!",
	},
	workspace_form_id_help_adopt = {
		en = "Mod found!",
	},

	workspace_form_id_help_too_long = {
		en = warning("A new mod's ID can be up to %d characters"),
	},
	workspace_form_id_help_reserved = {
		en = warning("That folder is HUD Studio's or the mod framework's, not a mod of yours"),
	},
	workspace_form_id_help_taken = {
		en = "This mod already has a workspace",
	},

	workspace_form_id_help_invalid = {
		en = "Letters, digits, _ and - only",
	},
	workspace_form_folder_help = {
		en = "Always this folder inside your mod",
	},

	workspace_form_summary_create = {
		en = '"%s" is a new mod:',
	},
	workspace_form_summary_adopt = {
		en = '"%s" exists:',
	},
	workspace_form_summary_creates = {
		en = "- HUD Studio will create the mod for you at:",
	},
	workspace_form_summary_untouched = {
		en = "- HUD Studio will not touch your mod's existing files in:",
	},
	workspace_form_summary_exports = {
		en = "- Blocks will export to:",
	},
	lib_workspace_not_loaded = {
		en = "Not loaded",
	},
	lib_workspace_not_registered = {
		en = "Not registered",
	},
	lib_workspace_by_hand = {
		en = "Registered by hand, %d not in its list",
	},
	lib_workspace_over_cap = {
		en = "%d entries, a mod registers %d at most",
	},
	lib_workspace_by_hand_missing = {
		en = "Registered by hand, %d not in its list, %d not in this workspace",
	},
	lib_workspace_manage = {
		en = ic.in_party .. "  Manage",
	},

	field_label_registration_snippet = {
		en = "Registration",
	},
	workspace_form_copy_snippet = {
		en = "Copy Registration Snippet",
	},

	workspace_form_copy_snippet_help = {
		en = "This copies a snippet to paste at the end of '%s_script.lua'",
	},
	field_label_nexus_snippet = {
		en = "Nexus Page",
	},
	workspace_form_copy_nexus = {
		en = "Copy Install Instructions",
	},
	workspace_form_copy_nexus_help = {
		en = "This copies install instructions to paste into the mod's Nexus description",
	},
	field_label_bring_in = {
		en = "Registered",
	},
	workspace_form_bring_in = {
		en = "Bring In %d Blocks",
	},
	workspace_form_bring_in_help = {
		en = "The mod registers blocks this workspace does not hold. Bringing them in copies them here; the mod's files are not changed.",
	},
	field_label_remove_workspace = {
		en = "Remove",
	},
	workspace_form_remove = {
		en = "Remove Workspace",
	},
	workspace_form_remove_help = {
		en = "Removing a workspace does not delete anything. You will have to add this workspace again to use it.",
	},
	workspace_form_close = {
		en = "Close",
	},

	field_label_step_1 = {
		en = "Step 1",
	},
	field_label_step_2 = {
		en = "Step 2",
	},
	import_export_import_heading = {
		en = "Import",
	},
	import_export_open_import = {
		en = "Open Import Folder",
	},
	import_export_open_import_help = {
		en = "Drop files exported with the form below into this folder, then return here and press Import Files",
	},

	import_export_import = {
		en = "Import %d Files",
	},
	import_export_import_help = {
		en = "A file is removed from the folder once it is imported",
	},
	import_export_imported = {
		en = "Imported %d files",
	},

	import_export_import_failed = {
		en = "Imported %d files, %d could not be read (see the log)",
	},
	import_export_export_heading = {
		en = "Export",
	},
	import_export_pick_hint = {
		en = "Select Blocks/Groups",
	},
	import_export_pick_empty = {
		en = "Nothing selected",
	},
	import_export_pick_count = {
		en = "%d selected",
	},

	import_export_group_option = {
		en = "%s (group, %d blocks)",
	},

	import_export_export = {
		en = "Export %d Selected",
	},
	import_export_export_help = {
		en = "Share the exported file as-is: images and sounds are inside it. It is only importable via the Import form above.",
	},

	import_export_exported = {
		en = "Wrote '%s'",
	},
	import_export_exporting = {
		en = "Creating export file...",
	},

	import_export_exporting_files = {
		en = "Creating export file... (%d/%d files)",
	},
	import_export_export_failed = {
		en = "Nothing was exported (see the log)",
	},

	import_export_assets_kept = {
		en = "%d image or sound files already existed and were kept",
	},

	import_export_assets_missing = {
		en = "%d image or sound files were not found and were left out",
	},
	lib_status_workspace_removed = {
		en = "workspace removed",
	},
	lib_status_workspace_remove_failed = {
		en = "could not remove the workspace",
	},
	lib_workspace_export_all = {
		en = ic.engine_cog .. "  Export All",
	},
	lib_keep_updated = {
		en = "Keep Updated",
	},
	lib_keep_updated_description = {
		en = "When this mod ships a new version of a block, your copies update at the next start. Where you placed them stays.",
	},
	lib_workspace_show_mod = {
		en = "Switch to Mod",
	},
	lib_workspace_organise = {
		en = "Organise",
	},
	lib_workspace_organise_tooltip = {
		en = "Drag entries to reorder",
	},
	lib_default_workspace = {
		en = "Default Workspace",
	},
	lib_default_workspace_description = {
		en = "New blocks are filed into this workspace.",
	},
	lib_mod_workspace = {
		en = ic.engine_cog .. " Workspace",
	},
	lib_mod_workspace_tooltip = {
		en = "Switch to Workspace",
	},

	lib_workspace_new = {
		en = "+ New",
	},
	lib_workspace_new_too_long_button = {
		en = "Mod ID Too Long",
	},
	lib_workspace_new_none_button = {
		en = "Mod ID Required",
	},
	lib_workspace_new_name_button = {
		en = "Mod Name Required",
	},
	lib_workspace_new_author_button = {
		en = "Author Required",
	},
	lib_workspace_new_create_button = {
		en = ic.bolt .. " Create Mod",
	},
	lib_workspace_new_adopt_button = {
		en = ic.bolt .. " Add Workspace",
	},
	lib_status_mod_created = {
		en = "created, restart to load it",
	},
	lib_status_workspace_added = {
		en = "workspace added",
	},
	lib_status_workspace_failed = {
		en = "could not add the workspace",
	},
	lib_status_snippet_copied = {
		en = "snippet copied",
	},
	lib_status_exported = {
		en = "exported %d",
	},

	lib_status_exported_functions = {
		en = "exported the workspace functions",
	},
	lib_status_export_failed = {
		en = "exported %d, %d failed",
	},

	lib_sync_synced = {
		en = "IN SYNC",
	},
	lib_sync_changed = {
		en = "CHANGED",
	},
	lib_sync_unexported = {
		en = "NOT EXPORTED",
	},
	lib_details_empty = {
		en = "Select a block to see what it reads.",
	},
	lib_read_from = {
		en = "Read from",
	},
	lib_add_to_canvas = {
		en = " Add to Canvas",
	},
	lib_add_folder_to_canvas = {
		en = " Add Group to Canvas",
	},

	lib_update_to_current = {
		en = "Update all on your Canvas (%d)",
	},

	lib_confirm_delete = {
		en = " Delete? NO UNDO! ",
	},

	lib_edit = {
		en = "Edit",
	},
	lib_edit_overlay = {
		en = "Click to Edit",
	},
	lib_cancel_edit = {
		en = "Cancel Edit",
	},
	lib_edit_save = {
		en = "Save",
	},
	lib_edit_failed = {
		en = "could not save",
	},
	lib_edit_failed_reason = {
		en = "could not save: %s",
	},
	lib_edit_saved = {
		en = "saved",
	},

	lib_preview_create = {
		en = "Take Screenshot",
	},

	lib_preview_save_as = {
		en = "Preview is saved as %s.png in %s",
	},

	lib_capture_hint = {
		en = lines(
			ic.mouse_left .. "Click + Drag to create a screenshot area around:",
			"",
			"%s",
			"",
			"Keep the box as close to the visible elements as possible."
		),
	},
	lib_capture_hint_unavailable = {
		en = lines(
			"Your system does not support taking screenshots in-game.",
			"",
			"Take a screenshot manually with PrtScn, or F12 to use Steam.",
			"",
			"Crop your image so it contains your visible elements only.",
			"",
			"Press Esc when done."
		),
	},
	lib_preview_saved = {
		en = "preview saved",
	},
	lib_preview_failed = {
		en = "could not save the preview",
	},
	lib_preview_deleted = {
		en = "preview deleted",
	},
	lib_preview_delete_failed = {
		en = "could not delete the preview",
	},

	lib_edit_offer = {
		en = "Offer",
	},
	lib_edit_code = {
		en = "Code Rebind",
	},
	lib_edit_auto = {
		en = "Automatic",
	},
	lib_edit_spectated = {
		en = "Spectated player",
	},
	lib_edit_offer_all = {
		en = "All players",
	},
	lib_edit_offer_none = {
		en = "Not offered",
	},
	lib_edit_code_all = {
		en = "Bindings and script",
	},
	lib_edit_code_bindings = {
		en = "Bindings only",
	},
	lib_edit_code_script = {
		en = "Script only",
	},
	lib_edit_code_none = {
		en = "Neither",
	},

	lib_section_title = {
		en = "TITLE",
	},
	lib_section_description = {
		en = "DESCRIPTION",
	},
	lib_section_tags = {
		en = "TAGS",
	},
	lib_section_meta = {
		en = "META",
	},
	lib_section_requires = {
		en = "REQUIREMENTS",
	},
	lib_tags_none = {
		en = "None",
	},

	text_input_placeholder_search = {
		en = "Search...",
	},
	text_input_placeholder_generic = {
		en = "Type here...",
	},

	glyph_category_all = {
		en = "All",
	},
	glyph_remove = {
		en = "Remove Glyph",
	},

	dictionary_equipped = {
		en = ic.rank .. " Currently Equipped",
	},
	dictionary_search_button = {
		en = "Search",
	},
	buff_picker_title = {
		en = "Find a Buff",
	},
	buff_picker_empty = {
		en = "No buff matches",
	},

	buff_picker_category_recent = {
		en = "Recent",
	},
	buff_picker_recent_empty = {
		en = "Nothing yet: buffs show here once they land on you in a mission",
	},

	buff_picker_filter_all = {
		en = "All Buffs",
	},
	buff_picker_filter_recent = {
		en = "Recent",
	},
	buff_picker_filter_on_you = {
		en = "On You Now",
	},
	buff_picker_filter_section_classes = {
		en = "Classes",
	},
	buff_picker_filter_your_class = {
		en = "Your Class",
	},
	buff_picker_filter_talents = {
		en = "All Talents",
	},
	buff_picker_filter_section_gear = {
		en = "Weapons",
	},
	buff_picker_filter_gear = {
		en = "Your Gear",
	},
	buff_picker_filter_melee_blessing = {
		en = "Melee Blessings",
	},
	buff_picker_filter_ranged_blessing = {
		en = "Ranged Blessings",
	},
	buff_picker_filter_section_other = {
		en = "Other",
	},
	buff_picker_filter_stimms = {
		en = "Stimms",
	},
	buff_picker_filter_negative = {
		en = "Debuffs",
	},
	buff_picker_category_talents = {
		en = "Talents",
	},
	buff_picker_category_blessings = {
		en = "Weapon Blessings",
	},
	buff_picker_category_stimms = {
		en = "Stimms",
	},
	buff_picker_category_unlisted = {
		en = "Unlisted",
	},
	buff_picker_show_all = {
		en = "Show All",
	},
	buff_picker_show_all_description = {
		en = "Also list the buffs normally hidden: flat bonuses with nothing to read, buffs with no buff bar icon, and internal buffs. They show by Buff ID under Unlisted.",
	},

	buff_picker_kind_ability = {
		en = "Ability",
	},
	buff_picker_kind_keystone = {
		en = "Keystone",
	},
	buff_picker_kind_aura = {
		en = "Aura",
	},
	buff_picker_kind_blitz = {
		en = "Blitz",
	},
	buff_picker_kind_buff = {
		en = "Buff",
	},
	buff_picker_kind_melee = {
		en = "Melee",
	},
	buff_picker_kind_ranged = {
		en = "Ranged",
	},
	dictionary_group_other = {
		en = "Other",
	},
	dictionary_kind_archetype = {
		en = "Classes",
	},
	dictionary_kind_ability = {
		en = "Abilities",
	},
	dictionary_kind_ability_group = {
		en = "Ability Groups",
	},
	dictionary_kind_weapon_melee = {
		en = "Melee Weapons",
	},
	dictionary_kind_weapon_ranged = {
		en = "Ranged Weapons",
	},
	dictionary_kind_device = {
		en = "Devices",
	},
	dictionary_kind_pocketable = {
		en = "Pocketables",
	},
	dictionary_kind_stimm = {
		en = "Stimms",
	},

	lib_tag_filter_all = {
		en = "All tags",
	},
	lib_reads_nothing = {
		en = "Reads: nothing (no bindings)",
	},
	lib_requires_line = {
		en = "%s",
	},
	lib_requires_missing = {
		en = "[MISSING] %s ",
	},
	lib_reads_line = {
		en = "Reads: %s",
	},
	lib_saved_line = {
		en = "Saved %s",
	},
	lib_bind_you = {
		en = "You",
	},
	lib_bind_player = {
		en = "Player %s",
	},

	lib_bind_player_short = {
		en = "P%s",
	},
	lib_bind_spectated = {
		en = "SP",
	},

	lib_node_count_one = {
		en = "%d node",
	},
	lib_node_count_many = {
		en = "%d nodes",
	},
	lib_block_count_one = {
		en = "%d block",
	},
	lib_block_count_many = {
		en = "%d blocks",
	},

	lib_folder_count_line = {
		en = "%s, %s",
	},
	lib_status_could_not_load = {
		en = "could not load",
	},
	lib_status_add_failed = {
		en = "add failed",
	},
	lib_status_added = {
		en = "added",
	},
	lib_status_added_skipped = {
		en = "added (%d binding(s) not re-pointed)",
	},
	lib_status_added_folder = {
		en = "added %d block(s) to '%s'",
	},
	lib_status_updated = {
		en = "Updated %d block(s)",
	},
	lib_status_update_failed = {

		en = "Update failed - see the mod log",
	},
	lib_status_delete_failed = {
		en = "delete failed",
	},
	lib_status_reorder_failed = {
		en = "order not saved",
	},
	lib_status_deleted = {
		en = "deleted",
	},
	lib_status_deleted_still_listed = {
		en = "deleted, the mod's own list still names it",
	},
	lib_status_brought_in = {
		en = "brought in %d",
	},
	lib_status_brought_in_failed = {
		en = "brought in %d, %d failed",
	},

	cb_open_text_no_conditions = {
		en = "No Conditions",
	},
	cb_open_text_condition = {
		en = "1 condition",
	},
	cb_open_text_conditions = {
		en = "%d conditions",
	},
	cb_if = {
		en = "If",
	},

	cb_info_block_eye = {
		en = "This block is hidden by its eye toggle",
	},
	cb_info_block_folder = {
		en = "This block is hidden by its group",
	},
	cb_info_block_gamemodes = {
		en = "This block is hidden by its Gamemodes filter",
	},
	cb_info_block_classes = {
		en = "This block is hidden by its Classes filter",
	},
	cb_info_block_players = {
		en = "This block is hidden by a Quick Condition",
	},
	cb_info_block_requires = {
		en = "This block is off: a mod it requires is missing",
	},
	cb_info_block_forced = {
		en = "This block is forced shown: these rules are ignored",
	},
	cb_info_node_block = {
		en = "This node's block is hidden",
	},
	cb_info_node_eye = {
		en = "This node is hidden by its eye toggle",
	},
	cb_info_node_gamemodes = {
		en = "This node is hidden by its Gamemodes filter",
	},
	cb_info_node_classes = {
		en = "This node is hidden by its Classes filter",
	},
	cb_info_node_players = {
		en = "This node is hidden by a Quick Condition",
	},
	cb_info_node_forced = {
		en = "This node is forced shown: these rules are ignored",
	},
	cb_linger = {
		en = "[seconds] Linger for",
	},
	cb_delay = {
		en = "[seconds] Delay for",
	},
	cb_copy_code = {
		en = "Copy as Code",
	},
	cb_row_name = {
		en = "Condition",
	},
	cb_unless = {
		en = "Unless",
	},
	cb_join_and = {
		en = "and",
	},
	cb_join_or = {
		en = "or",
	},

	cb_is = {
		en = "Is",
	},
	cb_is_not = {
		en = "Is Not",
	},
	cb_remove_row = {
		en = "x",
	},
	cb_copy = {
		en = "Copy",
	},
	cb_paste = {
		en = "Paste",
	},
	cb_copied = {
		en = "Copied %s condition(s)",
	},

	cond_op_true = {
		en = "true",
	},
	cond_op_false = {
		en = "false",
	},
	cond_op_equal_to = {
		en = "equal to",
	},
	cond_op_matching = {
		en = "pattern",
	},
	cond_op_below = {
		en = "below",
	},
	cond_op_at_most = {
		en = "at most",
	},
	cond_op_above = {
		en = "above",
	},
	cond_op_at_least = {
		en = "at least",
	},
	cond_op_between = {
		en = "between",
	},
	cond_op_changed = {
		en = "changed",
	},
	cond_op_increased = {
		en = "increased",
	},
	cond_op_decreased = {
		en = "decreased",
	},

	cond_sentence_and = {
		en = "and",
	},
	cond_sentence_or = {
		en = "or",
	},
	cond_sentence_unless = {
		en = "unless",
	},
	cond_sentence_is = {
		en = "is",
	},
	cond_sentence_is_not = {
		en = "is not",
	},

	error_mod_is_not_installed = {
		en = "is not installed",
	},
	error_mod_api_has_changed = {
		en = "API has changed - inform HUD Studio author",
	},
	error_mod_is_not_enabled = {
		en = "is not enabled",
	},

	settings_group_canvas = {
		en = "Canvas",
	},
	canvas_z_lift = {
		en = "Canvas Z Lift",
	},
	canvas_z_lift_description = {
		en = "Base canvas Z layer. Default: 0\n\nRaise this if you find that on-screen elements, such as markers, are drawing over the HUD.\n\nAnything over 0 may cause the canvas to draw on top of the editor panels.",
	},

	toolbar_profile_label = {
		en = "Profile:",
	},
	profile_default_label = {
		en = "Default",
	},

	profile_copy_label = {
		en = "%s Copy",
	},
	profile_switch_failed = {
		en = "hud_studio: the profile could not be switched - see the mod log",
	},

	profile_switch_updated = {
		en = "hud_studio: %d block(s) updated from their mods",
	},
	field_label_profile_name = {
		en = "Name",
	},
	profile_form_name_placeholder = {
		en = "Profile name",
	},
	field_label_profile_class = {
		en = "Class",
	},
	profile_form_no_class = {
		en = "None",
	},

	profile_form_class_taken_option = {
		en = "%s  (used by '%s')",
	},

	profile_form_class_taken = {
		en = "'%s' already uses this class. A class can have one profile.",
	},
	profile_form_class_help = {
		en = "Playing this class switches to this profile. Classes with no profile use Default.",
	},
	field_label_profile_start = {
		en = "Start",
	},
	profile_form_start_empty = {
		en = "Empty",
	},
	profile_form_start_copy = {
		en = "Copy of the current profile",
	},
	field_label_profile_duplicate = {
		en = "Duplicate",
	},
	profile_form_duplicate = {
		en = "Duplicate Profile",
	},
	field_label_profile_remove = {
		en = "Remove",
	},
	profile_form_remove = {
		en = "Remove Profile",
	},

	profile_form_remove_confirm = {
		en = "Click again to remove (%d blocks)",
	},
	profile_form_remove_help = {
		en = "Removing a profile switches to Default. Its blocks stay on disk but the profile is no longer listed. Undo history is cleared on every profile switch.",
	},
	profile_form_needs_name = {
		en = "Name the profile",
	},
	profile_form_create = {
		en = "Create Profile",
	},
	profile_form_save = {
		en = "Save",
	},

	profile_form_failed = {
		en = "hud_studio: profile not saved - %s",
	},
}
