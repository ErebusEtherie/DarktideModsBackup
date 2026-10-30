local mod = get_mod("strikemap")

local SHARED_PATH = "strikemap/scripts/mods/strikemap/strikemap_shared"
local Shared = mod._strikemap_shared or mod:io_dofile(SHARED_PATH)

mod._strikemap_shared = Shared

local PALETTE = Shared.PALETTE

-- ---------------------------------------------------------------------------
-- DMF capability check. Colour pickers, buttons and localized info.json
-- metadata arrived together (DMF 26.08.19). Older frameworks reject unknown
-- widget types and drop the whole options menu, so on those the colour
-- pickers fall back to named-colour dropdowns and buttons are left out.
-- ---------------------------------------------------------------------------
local function dmf_has_modern_widgets()
	local dmf_class = rawget(_G, "DMFMod")

	if type(dmf_class) == "table" and type(dmf_class.get_metadata) == "function" then
		return true
	end

	local dmf = get_mod and get_mod("DMF")

	return type(dmf) == "table" and type(dmf.mod_settings_reset_event) == "function"
end

local MODERN = dmf_has_modern_widgets()

mod._dmf_modern_widgets = MODERN

-- ---------------------------------------------------------------------------
-- Saved-settings migration. DMF loads this file before the mod script and
-- initializes options from it, so stored values are converted here, before
-- any widget can read them in the wrong shape.
-- ---------------------------------------------------------------------------
local function nearest_palette_name(r, g, b, fallback)
	local best, best_d

	for name, rgb in pairs(PALETTE) do
		local dr, dg, db = rgb[1] - r, rgb[2] - g, rgb[3] - b
		local d = dr * dr + dg * dg + db * db

		if not best_d or d < best_d then
			best, best_d = name, d
		end
	end

	return best or fallback
end

local function migrate_colour(id, default_name)
	local value = mod:get(id)

	if value == nil then
		return
	end

	if MODERN then
		if type(value) == "string" then
			mod:set(id, PALETTE[value] and Shared.argb(value) or nil, false)
		elseif type(value) ~= "table" then
			mod:set(id, nil, false)
		end
	elseif type(value) == "table" then
		local r, g, b = Shared.rgb_of(value)

		mod:set(id, r and nearest_palette_name(r, g, b, default_name) or default_name, false)
	elseif type(value) ~= "string" or not PALETTE[value] then
		mod:set(id, nil, false)
	end
end

local function migrate_settings()
	-- v2 stored "by_type" or a colour name in one stimm dropdown; v3 splits it
	-- into a mode and a colour.
	local stimms = mod:get("stimms_color")

	if type(stimms) == "string" and mod:get("stimms_color_mode") == nil then
		if stimms == "by_type" then
			mod:set("stimms_color_mode", "by_type", false)
			mod:set("stimms_color", nil, false)
		else
			mod:set("stimms_color_mode", "custom", false)
		end
	end

	for id, default_name in pairs(Shared.COLOR_SETTINGS) do
		migrate_colour(id, default_name)
	end

	for i = 1, #Shared.ENEMY_TYPES do
		local entry = Shared.ENEMY_TYPES[i]
		local prefix = "enemy_type_" .. entry.key

		-- v2 had no per-enemy switch: any saved style meant "customised".
		-- Turn the new switch on for those so nobody loses their setup.
		if mod:get(prefix) == nil and mod:get("_settings_schema") == nil then
			local icon = mod:get(prefix .. "_icon")
			local colour = mod:get(prefix .. "_color")
			local scale = mod:get(prefix .. "_scale")
			local customised = (icon ~= nil and icon ~= Shared.legacy_icon(entry))
				or (colour ~= nil and colour ~= entry.color)
				or (scale ~= nil and tonumber(scale) ~= 100)

			if customised then
				mod:set(prefix, true, false)
			end
		end

		migrate_colour(prefix .. "_color", entry.color)
	end

	-- 3.0 draws vector symbols where 2.x drew game icons. Anyone still on an
	-- old default moves to the new one; a deliberate pick of another marker
	-- stays. The lighting/hatching/sweep switches are gone with the effects.
	if (tonumber(mod:get("_settings_schema")) or 0) < 4 then
		local moved = {
			monster_icon = { "enemy_priority", "boss" },
			special_icon = { "enemy_priority", "triangle" },
			elite_icon = { "enemy", "diamond" },
			objective_style = { "icon", "diamond" },
			medicae_style = { "icon", "cross" },
		}

		for id, pair in pairs(moved) do
			if mod:get(id) == pair[1] then
				mod:set(id, pair[2], false)
			end
		end

		for i = 1, #Shared.ENEMY_TYPES do
			local entry = Shared.ENEMY_TYPES[i]
			local id = "enemy_type_" .. entry.key .. "_icon"

			if mod:get(id) == Shared.legacy_icon(entry) then
				mod:set(id, entry.icon, false)
			end
		end

		mod:set("show_veil", nil, false)
		mod:set("show_hatchwork", nil, false)
		mod:set("show_scanner_sweep", nil, false)
	end

	-- 3.0's default sensing is Sensor; anyone still on the old default moves
	-- with it, a deliberate Your Sight / Everything stays.
	if (tonumber(mod:get("_settings_schema")) or 0) < 5 and mod:get("marker_visibility_mode") == "team_los" then
		mod:set("marker_visibility_mode", "sensor", false)
	end

	-- v2 ranges were narrower; anything saved still fits the new ones.
	mod:set("_settings_schema", 5, false)
end

pcall(migrate_settings)

-- ---------------------------------------------------------------------------
-- Widget builders
-- ---------------------------------------------------------------------------
local function tip(setting_id)
	return setting_id .. "_tooltip"
end

local function group(setting_id, sub_widgets)
	return {
		setting_id = setting_id,
		type = "group",
		sub_widgets = sub_widgets,
	}
end

local function checkbox(setting_id, default_value, sub_widgets)
	return {
		setting_id = setting_id,
		type = "checkbox",
		default_value = default_value,
		tooltip = tip(setting_id),
		sub_widgets = sub_widgets,
	}
end

-- DMF localizes unit_text, so units are localization keys.
local UNIT_KEYS = {
	px = "unit_px",
	["%"] = "unit_percent",
	m = "unit_metres",
	s = "unit_seconds",
}

local function numeric(setting_id, default_value, min, max, step, unit, decimals)
	return {
		setting_id = setting_id,
		type = "numeric",
		default_value = default_value,
		range = { min, max },
		step_size_value = step,
		decimals_number = decimals or 0,
		unit_text = unit and UNIT_KEYS[unit] or unit,
		tooltip = tip(setting_id),
	}
end

local function dropdown(setting_id, default_value, options, sub_widgets)
	return {
		setting_id = setting_id,
		type = "dropdown",
		default_value = default_value,
		options = options,
		tooltip = tip(setting_id),
		sub_widgets = sub_widgets,
	}
end

local function option(text, value, show_widgets)
	return { text = text, value = value, show_widgets = show_widgets }
end

local function colour_name_options()
	local options = {}

	for i = 1, #Shared.COLOR_NAMES do
		local name = Shared.COLOR_NAMES[i]

		options[i] = option("color_" .. name, name)
	end

	return options
end

-- A colour picker on current DMF; a named-colour dropdown on older builds.
local function colour(setting_id, default_name, tooltip)
	if not MODERN then
		return {
			setting_id = setting_id,
			type = "dropdown",
			default_value = default_name,
			options = colour_name_options(),
			tooltip = tooltip or tip(setting_id),
		}
	end

	return {
		setting_id = setting_id,
		type = "color",
		default_value = Shared.argb(default_name),
		has_alpha = false,
		tooltip = tooltip or tip(setting_id),
	}
end

local function button(setting_id, function_name, button_text)
	if not MODERN then
		return nil
	end

	return {
		setting_id = setting_id,
		type = "button",
		function_name = function_name,
		button_text = button_text,
		tooltip = tip(setting_id),
	}
end

local function keybind(setting_id, function_name, trigger)
	return {
		setting_id = setting_id,
		type = "keybind",
		default_value = {},
		keybind_trigger = trigger or "pressed",
		keybind_type = "function_call",
		function_name = function_name,
		tooltip = tip(setting_id),
	}
end

-- Opens/closes a registered DMF view (handles the cursor and input blocking).
local function keybind_view(setting_id, view_name)
	return {
		setting_id = setting_id,
		type = "keybind",
		default_value = {},
		keybind_trigger = "pressed",
		keybind_type = "view_toggle",
		view_name = view_name,
		tooltip = tip(setting_id),
	}
end

-- Drops nil entries (widgets an older DMF cannot show) from a list.
local function compact(list)
	local out = {}

	for i = 1, table.maxn(list) do
		if list[i] ~= nil then
			out[#out + 1] = list[i]
		end
	end

	return out
end

local function icon_options(include_ring)
	local options = {}

	for i = 1, #Shared.ENEMY_ICONS do
		local name = Shared.ENEMY_ICONS[i]

		if include_ring or name ~= "ring" then
			options[#options + 1] = option("style_" .. name, name)
		end
	end

	return options
end

-- ---------------------------------------------------------------------------
-- Enemy category controls (show + style + colour + size)
-- ---------------------------------------------------------------------------
local function enemy_category(prefix, show_id, icon_default, colour_default)
	return checkbox(show_id, true, {
		dropdown(prefix .. "_icon", icon_default, icon_options()),
		colour(prefix .. "_color", colour_default),
		numeric(prefix .. "_scale", 100, 50, 200, 10, "%"),
	})
end

-- One switch per enemy; its style controls only appear once it is on, so the
-- horde breeds stay lumped under the Horde style unless you split one out.
local function enemy_type_group(group_id, category)
	local widgets = {}

	for i = 1, #Shared.ENEMY_TYPES do
		local entry = Shared.ENEMY_TYPES[i]

		if entry.category == category then
			local prefix = "enemy_type_" .. entry.key

			widgets[#widgets + 1] = {
				setting_id = prefix,
				type = "checkbox",
				default_value = false,
				tooltip = "enemy_type_toggle_tooltip",
				sub_widgets = {
					dropdown(prefix .. "_icon", entry.icon, icon_options(true)),
					colour(prefix .. "_color", entry.color, "enemy_type_color_tooltip"),
					numeric(prefix .. "_scale", 100, 50, 250, 10, "%"),
				},
			}

			-- Shared tooltips for every per-enemy control.
			widgets[#widgets].sub_widgets[1].tooltip = "enemy_type_icon_tooltip"
			widgets[#widgets].sub_widgets[3].tooltip = "enemy_type_scale_tooltip"
		end
	end

	return group(group_id, widgets)
end

-- ---------------------------------------------------------------------------
-- Options. Every top-level group becomes a tab in DMF's options view.
-- ---------------------------------------------------------------------------
local widgets = {
	group("tab_map", {
		checkbox("enable_minimap", true),
		group("grp_map_layout", {
			dropdown("map_corner", "top_right", {
				option("corner_top_right", "top_right"),
				option("corner_top_left", "top_left"),
				option("corner_top_center", "top_center"),
				option("corner_bottom_right", "bottom_right"),
				option("corner_bottom_left", "bottom_left"),
				option("corner_bottom_center", "bottom_center"),
				option("corner_center", "center"),
			}),
			numeric("map_size", 280, 160, 480, 10, "px"),
			numeric("map_offset_x", 0, -800, 800, 5, "px"),
			numeric("map_offset_y", 0, -600, 600, 5, "px"),
		}),
		group("grp_map_look", {
			dropdown("map_theme", "terminal", {
				option("theme_terminal", "terminal"),
				option("theme_round", "round"),
				option("theme_clean", "clean"),
				option("theme_clean_circle", "clean_circle"),
				option("theme_ghost", "ghost"),
			}),
			dropdown("floor_style", "tactical", {
				option("floor_style_tactical", "tactical"),
				option("floor_style_classic", "classic"),
			}),
			dropdown("map_palette", "slate", {
				option("palette_slate", "slate"),
				option("palette_stone", "stone"),
				option("palette_green", "green"),
				option("palette_amber", "amber"),
				option("palette_mono", "mono"),
				option("palette_custom", "custom", { 1, 2, 3 }),
			}, {
				colour("palette_floor", "slate"),
				colour("palette_wall", "bone"),
				colour("palette_void", "void"),
			}),
			numeric("map_opacity", 60, 0, 100, 5, "%"),
			numeric("map_contents_opacity", 100, 10, 100, 5, "%"),
			checkbox("show_edge_fade", false),
			checkbox("show_scanner_sweep", false),
		}),
		group("grp_map_view", {
			checkbox("rotate_with_camera", true),
			numeric("map_zoom", 55, 20, 150, 5, "m"),
			dropdown("floor_below", "nearest", {
				option("floor_below_nearest", "nearest"),
				option("floor_below_all", "all", { 1 }),
				option("floor_below_off", "off"),
			}, {
				numeric("floors_below", 16, 8, 40, 1, "m"),
			}),
			checkbox("follow_spectated", true),
			checkbox("show_when_no_map", true),
		}),
		group("grp_map_objectives", {
			checkbox("integrate_objectives", true),
			checkbox("show_objectives", true, {
				dropdown("objective_style", "diamond", {
					option("style_diamond", "diamond"),
					option("style_icon", "icon"),
				}),
				colour("objective_color", "gold"),
			}),
			checkbox("show_live_gates", true),
			checkbox("show_tactical_updates", true),
		}),
		group("grp_fullmap", {
			dropdown("fullmap_view", "flat", {
				option("fullmap_view_flat", "flat"),
				option("fullmap_view_tilt", "tilt"),
				option("fullmap_view_low", "low"),
			}),
			checkbox("fullmap_rotate", false),
			dropdown("perf_fullmap_fidelity", "high", {
				option("perf_quality_high", "high"),
				option("perf_quality_low", "low"),
			}),
		}),
	}),

	group("tab_enemies", {
		dropdown("marker_visibility_mode", "sensor", {
			option("marker_visibility_sensor", "sensor"),
			option("marker_visibility_team_los", "team_los"),
			option("marker_visibility_self_los", "self_los"),
			option("marker_visibility_all", "all"),
		}),
		numeric("sight_memory", 2, 0, 10, 0.5, "s", 1),
		numeric("perf_enemy_scan_range", 90, 20, 150, 5, "m"),
		checkbox("show_sight_cones", true),
		checkbox("show_special_tags", true),
		checkbox("show_edge_alerts", true),
		checkbox("show_hazards", true, {
			numeric("hazard_radius", 10, 4, 25, 1, "m"),
		}),
		dropdown("horde_style", "blobs", {
			option("horde_style_blobs", "blobs"),
			option("horde_style_dots", "dots"),
		}),
		checkbox("show_offscreen_threats", true),
		checkbox("show_height_arrows", true),
		checkbox("pulse_new_threats", true),
		group("grp_enemy_categories", {
			enemy_category("monster", "show_monsters", "boss", "red"),
			enemy_category("special", "show_specials", "triangle", "yellow"),
			enemy_category("elite", "show_elites", "diamond", "orange"),
			enemy_category("horde", "show_horde", "dot", "red"),
		}),
	}),

	group("tab_enemy_types", {
		checkbox("enemy_type_overrides", false, {
			enemy_type_group("grp_types_monster", "monster"),
			enemy_type_group("grp_types_special", "special"),
			enemy_type_group("grp_types_elite", "elite"),
			enemy_type_group("grp_types_horde", "horde"),
		}),
	}),

	group("tab_allies", {
		checkbox("show_teammates", true, {
			dropdown("ally_style", "class_icon", {
				option("style_class_icon", "class_icon"),
				option("style_diamond", "diamond"),
				option("style_dot", "dot"),
				option("style_ring", "ring"),
			}),
			dropdown("ally_color_mode", "slot_colors", {
				option("ally_color_mode_slot", "slot_colors"),
				option("ally_color_mode_fixed", "fixed", { 1 }),
			}, {
				colour("ally_color", "cyan"),
			}),
			checkbox("show_ally_health", true),
			checkbox("show_ally_facing", true),
			checkbox("show_ally_distress", true),
			checkbox("show_rescue_tethers", true),
			checkbox("show_coherency", true, {
				numeric("coherency_radius", 10, 4, 20, 1, "m"),
			}),
			checkbox("show_ally_badges", true),
			checkbox("show_ally_names", false),
		}),
		checkbox("show_companions", true, {
			colour("companions_color", "silver"),
		}),
		checkbox("show_player_pings", true),
		group("grp_respawn", {
			checkbox("show_respawn", true, {
				colour("respawn_color", "mint"),
			}),
			checkbox("show_all_beacons", false),
		}),
	}),

	group("tab_items", {
		dropdown("pickup_style", "symbols", {
			option("pickup_style_symbols", "symbols"),
			option("pickup_style_icons", "icons"),
		}),
		group("grp_items_stations", {
			checkbox("show_medicae", true, {
				dropdown("medicae_style", "cross", {
					option("style_cross", "cross"),
					option("style_icon", "icon"),
				}),
				colour("medicae_color", "green"),
				checkbox("show_medicae_charges", true),
			}),
		}),
		group("grp_items_supplies", {
			checkbox("show_ammo_pickups", true, { colour("ammo_pickups_color", "amber") }),
			checkbox("show_grenades", true, { colour("grenades_color", "orange") }),
			checkbox("show_ammo_crates", true, { colour("ammo_crates_color", "amber") }),
			checkbox("show_med_crates", true, { colour("med_crates_color", "green") }),
			checkbox("show_stimms", true, {
				dropdown("stimms_color_mode", "by_type", {
					option("stimm_color_by_type", "by_type"),
					option("stimm_color_custom", "custom", { 1 }),
				}, {
					colour("stimms_color", "cyan"),
				}),
			}),
		}),
		group("grp_items_loot", {
			checkbox("show_supplies", true, { colour("supplies_color", "amber") }),
			checkbox("show_books", true, { colour("books_color", "violet") }),
			checkbox("show_idols", true, { colour("idols_color", "magenta") }),
			checkbox("show_materials", false, { colour("materials_color", "steel") }),
		}),
	}),

	group("tab_debrief", {
		checkbox("record_reports", true, {
			checkbox("record_psykhanium", false),
			checkbox("auto_open_report", true, {
				dropdown("auto_replay_speed", 8, {
					option("replay_speed_4", 4),
					option("replay_speed_8", 8),
					option("replay_speed_16", 16),
					option("replay_speed_32", 32),
					option("replay_speed_64", 64),
				}),
			}),
			checkbox("feed_stream_replay", true),
			checkbox("perf_combat_tracking", true),
			dropdown("perf_report_autosave", 60, {
				option("perf_autosave_30", 30),
				option("perf_autosave_60", 60),
				option("perf_autosave_end", 0),
			}),
		}),
		dropdown("perf_debrief_tri_budget", 12000, {
			option("perf_tris_3000", 3000),
			option("perf_tris_6000", 6000),
			option("perf_tris_12000", 12000),
		}),
		dropdown("perf_debrief_heat_cell", 4, {
			option("perf_heat_fine", 4),
			option("perf_heat_coarse", 8),
		}),
	}),

	group("tab_performance", compact({
		dropdown("perf_enemy_tick", 150, {
			option("perf_tick_fast", 150),
			option("perf_tick_balanced", 250),
			option("perf_tick_relaxed", 400),
		}),
		dropdown("perf_horde_los", "cone", {
			option("perf_los_cone", "cone"),
			option("perf_los_raycast", "raycast"),
		}),
		dropdown("perf_map_tri_budget", 1400, {
			option("perf_tris_400", 400),
			option("perf_tris_900", 900),
			option("perf_tris_1400", 1400),
			option("perf_tris_unlimited", 0),
		}),
		dropdown("perf_effects_quality", "high", {
			option("perf_quality_high", "high"),
			option("perf_quality_low", "low"),
			option("perf_quality_off", "off"),
		}),
		dropdown("perf_ally_status_rate", 100, {
			option("perf_status_every_frame", 0),
			option("perf_status_10hz", 100),
			option("perf_status_4hz", 250),
		}),
		button("performance_report", "write_performance_report", "performance_report_button"),
	})),

	group("tab_keybinds", {
		keybind("kb_toggle_strikemap", "toggle_strikemap"),
		keybind("kb_toggle_fullmap", "toggle_fullmap"),
		keybind("kb_peek_fullmap", "peek_fullmap", "held"),
		keybind("kb_zoom_in", "strikemap_zoom_in"),
		keybind("kb_zoom_out", "strikemap_zoom_out"),
		keybind("kb_cycle_visibility", "cycle_marker_visibility"),
		keybind("kb_fullmap_floor_up", "fullmap_floor_up"),
		keybind("kb_fullmap_floor_down", "fullmap_floor_down"),
		keybind_view("kb_toggle_reports", "strikemap_report_view"),
	}),

	group("tab_advanced", {
		checkbox("show_scan_status", false),
		checkbox("expedition_live_map", true),
		checkbox("compat_api_enabled", true, {
			checkbox("compat_auto_geometry_only", false),
		}),
		checkbox("compat_geometry_only", false),
		checkbox("record_geometry_dumps", false, {
		}),
	}),
}

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = widgets,
	},
}
