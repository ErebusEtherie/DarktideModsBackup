local mod = get_mod("what_loadout")
local ThemeDefaults = mod:io_dofile("what_loadout/scripts/mods/what_loadout/what_common/theme")
local ThemeSettings = mod:io_dofile("what_loadout/scripts/mods/what_loadout/what_common/theme_settings")

return {
	name = mod:localize("mod_title"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			ThemeSettings.widgets(ThemeDefaults, "what_loadout", mod),
			{
				setting_id = "group_general",
				type = "group",
				sub_widgets = {
					{
						setting_id = "notification_mode",
						type = "dropdown",
						default_value = "popup",
						options = {
							{ text = "notification_mode_popup", value = "popup" },
							{ text = "notification_mode_chat", value = "chat" },
							{ text = "notification_mode_both", value = "both" },
						},
					},
					{
						setting_id = "player_names",
						tooltip = "player_names_tooltip",
						type = "dropdown",
						default_value = "real",
						options = {
							{ text = "player_names_real", value = "real" },
							{ text = "player_names_mod", value = "mod" },
							{ text = "player_names_everywhere", value = "everywhere" },
						},
					},
				},
			},
			{
				setting_id = "group_library",
				type = "group",
				sub_widgets = {
					{
						setting_id = "open_saved_builds",
						tooltip = "open_saved_builds_tooltip",
						type = "keybind",
						default_value = {"f8"},
						keybind_trigger = "pressed",
						keybind_type = "function_call",
						function_name = "open_saved_builds",
					},
					{
						setting_id = "equipment_import_matching",
						tooltip = "equipment_import_matching_tooltip",
						type = "dropdown",
						default_value = "exact",
						options = {
							{text = "equipment_import_similar", value = "similar"},
							{text = "equipment_import_exact", value = "exact"},
							{text = "equipment_import_minimum", value = "minimum"},
							{text = "equipment_import_tolerant", value = "tolerant", show_widgets = {1, 2}},
						},
						sub_widgets = {
							{
								setting_id = "equipment_import_stat_tolerance",
								tooltip = "equipment_import_stat_tolerance_tooltip",
								type = "numeric", default_value = 5, range = {0, 20},
								decimals_number = 0, step_size_value = 1,
							},
							{
								setting_id = "equipment_import_rank_tolerance",
								tooltip = "equipment_import_rank_tolerance_tooltip",
								type = "numeric", default_value = 0, range = {0, 3},
								decimals_number = 0, step_size_value = 1,
							},
						},
					},
					{
						setting_id = "equipment_import_auto_marks",
						tooltip = "equipment_import_auto_marks_tooltip",
						type = "checkbox", default_value = false,
					},
				},
			},
			{
				setting_id = "group_cards",
				type = "group",
				sub_widgets = {
					{
						setting_id = "show_talent_card",
						tooltip = "show_talent_card_tooltip",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "curio_band_visibility",
						tooltip = "curio_band_visibility_tooltip",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "show_curio_total",
						tooltip = "show_curio_total_tooltip",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "weapon_stencil_alpha",
						tooltip = "weapon_stencil_alpha_tooltip",
						type = "numeric",
						default_value = 45,
						range = { 0, 100 },
						decimals_number = 0,
						step_size_value = 5,
					},
					{
						setting_id = "group_blessings",
						type = "group",
						sub_widgets = {
							{
								setting_id = "show_blessing_summaries",
								tooltip = "show_blessing_summaries_tooltip",
								type = "checkbox",
								default_value = true,
							},
							{
								setting_id = "auto_fit_long_blessing_names",
								type = "checkbox",
								default_value = true,
							},
							{
								setting_id = "truncate_long_blessing_names",
								type = "checkbox",
								default_value = false,
							},
						},
					},
					{
						setting_id = "group_true_level",
						type = "group",
						sub_widgets = {
							{
								setting_id = "dossier_level_style",
								tooltip = "dossier_level_style_tooltip",
								type = "dropdown",
								default_value = "prestige",
								options = {
									{ text = "dossier_level_style_prestige", value = "prestige" },
									{ text = "dossier_level_style_level", value = "level" },
								},
							},
							{
								setting_id = "show_havoc_rank_badge",
								tooltip = "show_havoc_rank_badge_tooltip",
								type = "checkbox",
								default_value = true,
							},
						},
					},
				},
			},
			{
				setting_id = "group_screens",
				type = "group",
				sub_widgets = {
					{
						setting_id = "mourningstar_loadout_toggle",
						tooltip = "mourningstar_loadout_toggle_tooltip",
						type = "keybind",
						default_value = {"f9"},
						keybind_trigger = "pressed",
						keybind_type = "function_call",
						function_name = "toggle_mourningstar_loadout",
					},
					{
						setting_id = "auto_show_loadout",
						tooltip = "auto_show_loadout_tooltip",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "lobby_nudge_y",
						tooltip = "lobby_nudge_y_tooltip",
						type = "numeric",
						default_value = 0,
						range = { -200, 200 },
						decimals_number = 0,
						step_size_value = 4,
					},
					{
						setting_id = "in_game_cards",
						tooltip = "in_game_cards_tooltip",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "end_screen_cards",
						tooltip = "end_screen_cards_tooltip",
						type = "checkbox",
						default_value = true,
						sub_widgets = {
							{
								setting_id = "end_nudge_y",
								tooltip = "end_nudge_y_tooltip",
								type = "numeric",
								default_value = 0,
								range = { -200, 200 },
								decimals_number = 0,
								step_size_value = 4,
							},
							{
								setting_id = "end_screen_toggle",
								tooltip = "end_screen_toggle_tooltip",
								type = "keybind",
								default_value = { "tab" },
								keybind_trigger = "pressed",
								keybind_type = "function_call",
								function_name = "cycle_end_screen",
							},
						},
					},
				},
			},
			{
				setting_id = "group_diagnostics",
				type = "group",
				sub_widgets = {
					{
						setting_id = "log_lua_heap",
						tooltip = "log_lua_heap_tooltip",
						type = "checkbox",
						default_value = false,
					},
				},
			},
		},
	},
}
