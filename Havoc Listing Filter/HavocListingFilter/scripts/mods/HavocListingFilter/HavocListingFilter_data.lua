local mod = get_mod("HavocListingFilter")

-- Populated by HavocListingFilter_catalog.lua, which the localization file loads first.
local catalog = mod.catalog

local FILTER_OPTIONS = {
	{ text = "filter_any", value = "any" },
	{ text = "filter_hide", value = "hide" },
	{ text = "filter_require", value = "require" },
}

local function _dropdowns(entries)
	local widgets = {}

	for _, entry in ipairs(entries) do
		widgets[#widgets + 1] = {
			setting_id = entry.setting_id,
			type = "dropdown",
			default_value = "any",
			options = table.clone(FILTER_OPTIONS),
		}
	end

	return widgets
end

local function _checkboxes(entries)
	local widgets = {}

	for _, entry in ipairs(entries) do
		widgets[#widgets + 1] = {
			setting_id = entry.setting_id,
			type = "checkbox",
			default_value = false,
		}
	end

	return widgets
end

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			{
				setting_id = "enable_filter",
				type = "checkbox",
				default_value = true,
			},
			{
				setting_id = "notify_hidden_count",
				type = "checkbox",
				default_value = false,
			},
			{
				setting_id = "filter_quickplay",
				type = "checkbox",
				default_value = true,
			},
			{
				setting_id = "hide_blocked",
				type = "checkbox",
				default_value = true,
			},
			{
				setting_id = "apply_require",
				type = "checkbox",
				default_value = true,
			},
			{
				setting_id = "toggle_require_keybind",
				type = "keybind",
				default_value = {},
				keybind_trigger = "pressed",
				keybind_type = "function_call",
				function_name = "toggle_require",
			},
			{
				setting_id = "sort_listings",
				type = "dropdown",
				default_value = "rank_desc",
				options = {
					{ text = "sort_off", value = "off" },
					{ text = "sort_rank_desc", value = "rank_desc" },
					{ text = "sort_rank_asc", value = "rank_asc" },
				},
			},
			{
				setting_id = "sort_populated",
				type = "checkbox",
				default_value = true,
			},
			{
				setting_id = "min_rank",
				type = "numeric",
				default_value = 0,
				range = { 0, 40 },
			},
			{
				setting_id = "max_rank",
				type = "numeric",
				default_value = 0,
				range = { 0, 40 },
			},
			{
				setting_id = "group_missions",
				type = "group",
				sub_widgets = _checkboxes(catalog.missions),
			},
			{
				setting_id = "group_themes",
				type = "group",
				sub_widgets = _dropdowns(catalog.themes),
			},
			{
				setting_id = "group_modifiers",
				type = "group",
				sub_widgets = _dropdowns(catalog.modifiers),
			},
		},
	},
}
