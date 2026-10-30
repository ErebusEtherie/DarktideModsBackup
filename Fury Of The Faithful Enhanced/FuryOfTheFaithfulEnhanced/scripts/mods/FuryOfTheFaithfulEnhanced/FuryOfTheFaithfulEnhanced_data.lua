local mod = get_mod("FuryOfTheFaithfulEnhanced")

local TAB_MAIN = mod:localize("tab_main")

return {
	name = "Fury of the Faithful Enhanced",
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			{
				setting_id = "targeting_fx_settings",
				type = "group",
				tab = TAB_MAIN,
				title = "targeting_fx_settings_header",
				sub_widgets = {
					{
						setting_id = "targeting_fx_choice",
						type = "dropdown",
						default_value = "enrage_head_outline",
						title = "targeting_fx_choice_title",
						tooltip = "targeting_fx_choice_tooltip",
						-- NOTE: each "value" below must exactly match a key in the
						-- TARGETING_FX_DATA table in FuryOfTheFaithfulEnhanced.lua
						options = {
							{ value = "enrage_head_outline", text = "targeting_fx_option_enrage_head_outline" },
							{ value = "buff_taunted_1p", text = "targeting_fx_option_buff_taunted_1p" },
							{ value = "precision_stance_target_effect", text = "targeting_fx_option_precision_stance_target_effect" },
						},
					},
					{
						setting_id = "targeting_include_trashmobs",
						type = "checkbox",
						default_value = true,
						title = "targeting_include_trashmobs_title",
						tooltip = "targeting_include_trashmobs_tooltip",
					},
				},
			},
			{
				setting_id = "targeting_fx_color_settings",
				type = "group",
				tab = TAB_MAIN,
				title = "targeting_fx_color_header",
				sub_widgets = {
					{
						setting_id = "targeting_fx_color_r",
						type = "numeric",
						default_value = 100,
						range = { 0, 300 },
						decimals_number = 2,
						title = "targeting_fx_color_r_title",
						tooltip = "targeting_fx_color_tooltip",
					},
					{
						setting_id = "targeting_fx_color_g",
						type = "numeric",
						default_value = 1,
						range = { 0, 300 },
						decimals_number = 2,
						title = "targeting_fx_color_g_title",
						tooltip = "targeting_fx_color_tooltip",
					},
					{
						setting_id = "targeting_fx_color_b",
						type = "numeric",
						default_value = 100,
						range = { 0, 300 },
						decimals_number = 2,
						title = "targeting_fx_color_b_title",
						tooltip = "targeting_fx_color_tooltip",
					},
				},
			},
		},
	},
}
