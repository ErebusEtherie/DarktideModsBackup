---@class mod : DL_Mod
local mod = get_mod("hud_studio")

---@class DL_ModSettings
local DEFAULTS = {}

mod.dl.data.set_defaults(DEFAULTS)

local d = mod.dl.data

if mod:get("editor_side_toolbar_open") == nil then
	mod:set("editor_side_toolbar_open", true)
end

local function resize_mode_dropdown(key, default)
	return d.dropdown(key, {
		d.option("resize_mode_free", "free"),
		d.option("resize_mode_aspect", "aspect"),
		d.option("resize_mode_centre", "centre"),
		d.option("resize_mode_square", "square"),
	}, default)
end

mod.settings_widgets = {
	d.group("editor", {

		d.keybind("editor_toggle"):call("toggle_editor"),
		d.checkbox("editor_compact_properties_panel", false),

		d.checkbox("editor_compact_rows", true),
		d.checkbox("editor_duplicate_in_place", false),
		d.checkbox("editor_keep_panels_open", true),
		d.checkbox("editor_open_library_on_save", true),

		d.checkbox("editor_single_click_deselect", true),
		resize_mode_dropdown("editor_resize_default", "free"),
		resize_mode_dropdown("editor_resize_ctrl", "square"),
		resize_mode_dropdown("editor_resize_shift", "aspect"),
		resize_mode_dropdown("editor_resize_alt", "centre"),

		d.dropdown("editor_gizmo_opposite_key", {
			d.option("gizmo_opposite_key_auto", "auto"),
			d.option("gizmo_opposite_key_shift", "shift"),
			d.option("gizmo_opposite_key_ctrl", "ctrl"),
			d.option("gizmo_opposite_key_alt", "alt"),
		}, "auto"),
	}),
	d.group("library", {
		d.checkbox("show_hud_studio_library", true),
	}),
	d.group("performance", {

		d.dropdown("hud_animation_rate", {
			d.option("hud_rate_every_frame", 0),
			d.option("hud_rate_30", 30),
			d.option("hud_rate_45", 45),
			d.option("hud_rate_60", 60),
			d.option("hud_rate_75", 75),
		}, 60),

		d.dropdown("hud_data_rate", {
			d.option("hud_rate_every_frame", 0),
			d.option("hud_rate_15", 15),
			d.option("hud_rate_20", 20),
			d.option("hud_rate_30", 30),
			d.option("hud_rate_60", 60),
		}, 30),
	}),
	d.group("canvas", {
		d.numeric("canvas_z_lift"):range(0, 750):decimals(0):default(0),
	}),
	d.group("news", {

		d.keybind("news_toggle"):call("toggle_news"),
		d.checkbox("news_on_update", true),
	}),
}

if mod:get("debug") then
	mod.settings_widgets[#mod.settings_widgets + 1] = d.group("debug", {
		d.checkbox("debug_show_panel_z", false),
		d.checkbox("debug_auto_open_editor", false),
		d.checkbox("debug_auto_open_library", false),
		d.checkbox("debug_auto_open_help", false),
		d.checkbox("debug_auto_open_browser", false),
		d.checkbox("debug_auto_open_ide", false),
		d.checkbox("debug_auto_open_dt_canvas", false),
		d.checkbox("debug_auto_open_first_block", false),
		d.checkbox("debug_auto_open_first_node", false),
		d.checkbox("debug_auto_open_threshold", false),
		d.checkbox("debug_auto_open_conditions_block", false),
		d.checkbox("debug_auto_open_conditions_node", false),

		d.checkbox("debug_auto_open_tab_properties", false),
		d.checkbox("debug_auto_open_tab_details", false),
		d.checkbox("debug_auto_open_tab_variables", false),
		d.checkbox("debug_auto_open_tab_events", false),
		d.checkbox("debug_auto_open_tab_tools", false),
		d.keybind("debug_crash_game"):call("crash_the_game"),
		d.keybind("reset_read_news"):call("reset_read_news"),
	})
end

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = mod.settings_widgets,
	},
}
