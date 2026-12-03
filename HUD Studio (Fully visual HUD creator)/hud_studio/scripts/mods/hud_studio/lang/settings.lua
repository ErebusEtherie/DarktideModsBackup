return {

	settings_group_library = {
		en = "Library",
	},
	show_hud_studio_library = {
		en = "Show HUD Studio Library",
	},
	show_hud_studio_library_description = {
		en = "ON: Show HUD Studio blocks in library\nOFF: Hide HUD Studio blocks",
	},

	settings_group_performance = {
		en = "Performance",
	},
	hud_animation_rate = {
		en = "HUD Animation Rate",
	},
	hud_animation_rate_description = {
		en = "How often nodes driven by code bindings update, and blocks with block-level code or a fade running (block scripts, visibility, opacity, offset, zoom, fades). Other blocks update at the data rate. The HUD still draws every frame, from the latest update.\nAt 60 fps, 30 Hz looks steadier than 45 Hz: 45 is for 90 fps and above.",
	},
	hud_data_rate = {
		en = "HUD Data Rate",
	},
	hud_data_rate_description = {
		en = "How often nodes that only read data (fixed values, data sources, thresholds, conditions) update, and blocks with no code between fades. Never faster than the animation rate.\n30 Hz is recommended unless you play above 60 fps.",
	},
	hud_rate_every_frame = {
		en = "Every Frame",
	},
	hud_rate_15 = {
		en = "15 Hz",
	},
	hud_rate_20 = {
		en = "20 Hz",
	},
	hud_rate_30 = {
		en = "30 Hz",
	},
	hud_rate_45 = {
		en = "45 Hz",
	},
	hud_rate_60 = {
		en = "60 Hz",
	},
	hud_rate_75 = {
		en = "75 Hz",
	},

	settings_group_editor = {
		en = "Editor",
	},
	settings_group_news = {
		en = "Mod News",
	},
	settings_group_debug = {
		en = "Debug",
	},

	news_section_features = {
		en = "Features",
	},
	news_section_breaking_changes = {
		en = "Breaking Changes",
	},
	news_section_bug_fixes = {
		en = "Bug Fixes",
	},
	news_section_hotfixes = {
		en = "Hotfixes",
	},
	news_close_hint = {
		en = "Click anywhere to close",
	},

	editor_toggle = {
		en = "Toggle Editor",
	},
	editor_toggle_description = {
		en = "Enter or leave the in-mission block editor (grabs the cursor; Escape also leaves). Check out mod page on nexusmods.com for how to use the mod.",
	},
	editor_duplicate_in_place = {
		en = "Duplicate In-Place",
	},
	editor_duplicate_in_place_description = {
		en = "When duplicating elements, do not offset the duplicated element down and to the right. (Default: On)",
	},
	editor_keep_panels_open = {
		en = "Keep Panels Open",
	},
	editor_keep_panels_open_description = {
		en = "Panels left open when the editor closes are open again when it returns. The Texture Browser always closes. (Default: On)",
	},
	editor_single_click_deselect = {
		en = "Single-Click Deselect",
	},
	editor_single_click_deselect_description = {
		en = "One click on empty canvas steps back a level: from a node to its block, then from the block to nothing. Off: each step takes two clicks. (Default: On)",
	},
	editor_open_library_on_save = {
		en = "Open Library On Save",
	},
	editor_open_library_on_save_description = {
		en = "Saving a block or group to the library opens the Block Library on it. (Default: On)",
	},
	editor_resize_default = {
		en = "Resize",
	},
	editor_resize_default_description = {
		en = "How a node's resize handle behaves with no modifier key held. It stays on under a held modifier, unless that modifier is set to Free Resize. (Default: Free Resize)",
	},
	editor_resize_ctrl = {
		en = "Resize + Ctrl",
	},
	editor_resize_ctrl_description = {
		en = "How a node's resize handle behaves while Ctrl is held. Holding several modifiers combines their behaviours; Maintain Aspect Ratio wins over Resize As Square. (Default: Resize As Square)",
	},
	editor_resize_shift = {
		en = "Resize + Shift",
	},
	editor_resize_shift_description = {
		en = "How a node's resize handle behaves while Shift is held. (Default: Maintain Aspect Ratio)",
	},
	editor_resize_alt = {
		en = "Resize + Alt",
	},
	editor_resize_alt_description = {
		en = "How a node's resize handle behaves while Alt is held. (Default: Grow From Centre)",
	},
	editor_gizmo_opposite_key = {
		en = "Gizmo Resize: Grow Opposite Key",
	},
	editor_gizmo_opposite_key_description = {
		en = "The key held while dragging a gizmo resize handle to grow the node from its opposite edge. Auto picks the first of Shift, Ctrl, Alt not set to Grow From Centre. (Default: Auto)",
	},
	gizmo_opposite_key_auto = {
		en = "Auto",
	},
	gizmo_opposite_key_shift = {
		en = "Shift",
	},
	gizmo_opposite_key_ctrl = {
		en = "Ctrl",
	},
	gizmo_opposite_key_alt = {
		en = "Alt",
	},
	resize_mode_free = {
		en = "Free Resize",
	},
	resize_mode_aspect = {
		en = "Maintain Aspect Ratio",
	},
	resize_mode_centre = {
		en = "Grow From Centre",
	},
	resize_mode_square = {
		en = "Resize As Square",
	},
	news_group = {
		en = "What's New",
	},
	news_toggle = {
		en = "Open Patch Notes",
	},
	news_toggle_description = {
		en = "Show the patch notes for this and every previous version. Only available on the Mourningstar and in the Psykhanium.",
	},
	news_on_update = {
		en = "Show Patch Notes After An Update",
	},
	debug = {
		en = "Debug",
	},
	reset_read_news = {
		en = "Reset Read Patch Notes",
	},
	reset_read_news_description = {
		en = "Forget which version's patch notes were last read, so the next Toggle Editor press shows them again.",
	},
	news_on_update_description = {
		en = "After the mod updates, the first press of Toggle Editor opens the patch notes instead; the editor opens once you dismiss them. Only outside a live mission. (Default: On)",
	},
}
