local mod = get_mod("AutoDodge")
 
return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			{
				setting_id = "behaviour_group",
				type = "group",
				sub_widgets = {
					{
						setting_id = "toggle_keybind",
						type = "keybind",
						default_value = {},
						keybind_global = false,
						keybind_trigger = "pressed",
						keybind_type = "function_call",
						function_name = "toggle_enabled",
					},
					{ setting_id = "only_when_targeted", type = "checkbox", default_value = true},
					{setting_id = "dodge_direction", type = "dropdown", default_value = "movement", options = {
							{ text = "dodge_direction_movement", value = "movement" },
							{ text = "dodge_direction_backward", value = "backward" },
						},
					},
					{ setting_id = "no_walk_back", type = "checkbox", default_value = true },
					{ setting_id = "ledge_check", type = "checkbox", default_value = true },
					{ setting_id = "ledge_max_drop", type = "numeric", default_value = 4, range = { 2, 25 } },
					{ setting_id = "unseen_angle", type = "numeric", default_value = 0, range = { 0, 180 } },
					{ setting_id = "save_dodges", type = "numeric", default_value = 0, range = { 0, 5 } },
				},
			},

			{
				setting_id = "attacks_group",
				type = "group",
				sub_widgets = {
					{ setting_id = "dodge_trapper", type = "checkbox", default_value = true },
					{ setting_id = "dodge_mutant", type = "checkbox", default_value = true },
					{ setting_id = "dodge_hound", type = "checkbox", default_value = true },
					{ setting_id = "dodge_beast_of_nurgle", type = "checkbox", default_value = true },
					{ setting_id = "dodge_beast_vomit", type = "checkbox", default_value = false },
					{ setting_id = "dodge_chaos_spawn", type = "checkbox", default_value = true },
					{ setting_id = "dodge_chaos_spawn_leap", type = "checkbox", default_value = true },
					{ setting_id = "dodge_crusher_overhead", type = "checkbox", default_value = true },
					{ setting_id = "dodge_mauler", type = "checkbox", default_value = true },
					{ setting_id = "dodge_bulwark", type = "checkbox", default_value = false },
					{ setting_id = "dodge_pack_master", type = "checkbox", default_value = true },
					{ setting_id = "dodge_daemonhost", type = "checkbox", default_value = true },
					{ setting_id = "dodge_plague_ogryn", type = "checkbox", default_value = true },
					{ setting_id = "dodge_charges", type = "checkbox", default_value = true },
					{ setting_id = "dodge_sniper", type = "checkbox", default_value = true },
					{ setting_id = "dodge_captain_plasma", type = "checkbox", default_value = true },
					{ setting_id = "dodge_karnak_dash", type = "checkbox", default_value = true },
					{ setting_id = "dodge_poxburster", type = "checkbox", default_value = true },
					-- Was "heavy_min_windup" (default 1 s) for one test. Renamed so the new default reaches
					-- settings DMF already saved.
					{
						setting_id = "min_windup",
						type = "numeric",
						default_value = 0,
						range = { 0, 2 },
						decimals_number = 1,
					},

										
				},
			},
			
			-- mogistink add
			--[
			{
				setting_id = "mundane_dodge_group",
				type = "group",
				sub_widgets = {
					{ setting_id = "dodge_mundane", type = "checkbox", default_value = true },
					{ setting_id = "mundane_dodge_min_time", type = "numeric", default_value = 0, range = { 0, 3000 } },
					{ setting_id = "save_mundane_dodges", type = "numeric", default_value = 1, range = { 0, 5 } },
					{ setting_id = "mundane_active_Veteran", type = "checkbox", default_value = true },
					{ setting_id = "mundane_active_Zealot", type = "checkbox", default_value = true },
					{ setting_id = "mundane_active_Ogryn", type = "checkbox", default_value = true },
					{ setting_id = "mundane_active_Psyker", type = "checkbox", default_value = true },
					{ setting_id = "mundane_active_HiveScum", type = "checkbox", default_value = true },
					{ setting_id = "mundane_active_Arbiter", type = "checkbox", default_value = true },
					{ setting_id = "mundane_active_Skitarius", type = "checkbox", default_value = true },
				},
			},
			--]]
			
			{
				setting_id = "timing_group",
				type = "group",
				sub_widgets = {
					{
						setting_id = "timing_offset_ms",
						type = "numeric",
						default_value = 0,
						range = { -200, 200 },
					},
					
					-- mogistink add
					{ setting_id = "timing_mundane", type = "numeric", default_value = 0, range = { -200, 200 } },
					
					{ setting_id = "timing_nets", type = "numeric", default_value = 0, range = { -200, 200 } },
					{ setting_id = "timing_mutant", type = "numeric", default_value = 0, range = { -200, 200 } },
					{ setting_id = "timing_hounds", type = "numeric", default_value = 0, range = { -200, 200 } },
					{ setting_id = "timing_beast", type = "numeric", default_value = 0, range = { -200, 200 } },
					{ setting_id = "timing_chaos_spawn", type = "numeric", default_value = 0, range = { -200, 200 } },
					{ setting_id = "timing_heavy_melee", type = "numeric", default_value = 0, range = { -200, 200 } },
					{ setting_id = "timing_shots", type = "numeric", default_value = 0, range = { -200, 200 } },
					{ setting_id = "timing_karnak_dash", type = "numeric", default_value = 0, range = { -200, 200 } },
					{ setting_id = "timing_poxburster", type = "numeric", default_value = 0, range = { -200, 200 } },
									
				},
			},
			
			{
				setting_id = "debug_group",
				type = "group",
				sub_widgets = {
					{ setting_id = "debug_log", type = "checkbox", default_value = false}
				}
			},
		},
	},
}