local mod = get_mod("strategium")

--[[
	Customise: the theme editor on character select ([V], or the right stick
	on a gamepad).

	It takes the operative list's place, in the people panel's own frame
	(wherever Spread and Height put it, whatever shape another mod gives the
	list), for as long as it is open, so everything else on the screen (the
	Strategium's layout, Start, the brass, the button hints) shows each
	change the moment it is made. From the top:
	  * CUSTOMISE, and Reset to theme
	  * the base theme
	  * three tabs (Tab, Z and C, the shoulder buttons, or a click):
	      Colours  interface, tiles, highlight, text, panels, metal
	      Style    frames, corners, lettering, particles, backdrop, scan line
	      Scene    the scene, Spread and Height
	      Operative  the operative's pose (theirs alone: the row is named
	               for them), where they stand, the camera's distance,
	               which way they face
	    a row each, stepped through its choices with arrows (Spread and
	    Height 10% a step, stopping at their ends). A module (the scene
	    is one: each theme has its room) following the theme shows the
	    theme's choice; one set apart from it is drawn in the accent with a
	    mark at its edge, and Reset to theme brings them all back
	  * what the row in focus does (on the theme row, what the theme is)
	  * three sample rooms, in the tiles' colours and the lettering
	  * Done, where the list has Create Operative
	The editor's own words stay in the game's typeface, so they always fit.

	Custom colours are picked in Mod Options (a colour picker per module);
	here "Custom" uses whatever was picked there.
--]]

local UIWidget = require("scripts/managers/ui/ui_widget")
local UISoundEvents = require("scripts/settings/ui/ui_sound_events")

local Editor = {}

local Deck, Theme, Backdrop, Layouts, Rooms, Poses

Editor.set_deps = function (deps)
	Deck, Theme, Backdrop, Layouts, Rooms, Poses = deps.deck, deps.theme, deps.backdrop, deps.layouts, deps.rooms, deps.poses
end

local P = "stratedit_"

Editor.PREFIX = P

-- In the operative list's frame (600x700): its brass top ends 134 down, its
-- bottom frame starts 690 down (strategium_layouts).
local G = {
	x = 24,
	w = 552,
	title_y = 140,
	title_h = 30,
	reset_w = 196,
	theme_y = 178,
	theme_h = 40,
	tabs_y = 224,
	tab_h = 32,
	tab_font = 15,
	rule_y = 258,
	rows_y = 266,
	row_h = 32,
	row_step = 36,
	label_font = 15,
	value_font = 15,
	theme_font = 20,
	arrow = 28,
	value_w = 156,
	swatch = 14,
	help_y = 490,
	help_h = 48,
	help_font = 15,
	preview_y = 566,
	preview_h = 74,
	preview_gap = 12,
}

Editor.G = G

-- The rows, a tab at a time.
Editor.TABS = {
	{
		id = "colours",
		rows = {
			"interface",
			"tiles",
			"highlight",
			"text",
			"panels",
			"metal",
		},
	},
	{
		id = "style",
		rows = {
			"frames",
			"corners",
			"lettering",
			"particles",
			"backdrop",
			"scan_line",
		},
	},
	{
		id = "scene",
		rows = {
			"scene",
			"spread",
			"height",
		},
	},
	{
		id = "operative",
		rows = {
			"pose",
			"operative_across",
			"operative_distance",
			"operative_facing",
		},
	},
}

-- The rows under the theme: the theme's modules (the scene among them),
-- then the operative. Each names its setting and its choices.
local function rows()
	local list = {}

	for _, module in ipairs(Theme.MODULES) do
		local values = {
			"theme",
		}

		for _, choice in ipairs(module.choices) do
			values[#values + 1] = choice
		end

		if module.custom then
			values[#values + 1] = "custom"
		end

		list[#list + 1] = {
			id = module.id,
			setting = module.setting,
			values = values,
			module = module,
			label = "editor_" .. module.id,
			value_prefix = module.prefix,
		}
	end

	-- the operative picked in the list: its own pose (strategium_poses),
	-- its choices theirs (their weapons, their equipped pose, the poses
	-- they own)
	list[#list + 1] = {
		id = "pose",
		label = "editor_pose",
		pose = true,
	}
	list[#list + 1] = {
		id = "operative_across",
		setting = "operative_across",
		values = {
			"layout",
			"game",
		},
		label = "editor_operative_across",
		value_prefix = "across_",
	}
	list[#list + 1] = {
		id = "operative_distance",
		setting = "operative_distance",
		values = {
			"game",
			"closer",
			"further",
		},
		label = "editor_operative_distance",
		value_prefix = "distance_",
	}
	list[#list + 1] = {
		id = "operative_facing",
		setting = "operative_facing",
		values = {
			"game",
			"left",
			"right",
		},
		label = "editor_operative_facing",
		value_prefix = "facing_",
		-- (left alone while another mod poses the operatives)
		posed = true,
	}
	-- the sides: sliders in percent, which stop at their ends
	list[#list + 1] = {
		id = "spread",
		setting = "spread",
		numeric = {
			min = 0,
			max = 100,
			step = 10,
			default = 100,
		},
		label = "editor_spread",
		-- (a 16:9 screen has no room to spread into)
		wide = true,
	}
	list[#list + 1] = {
		id = "height",
		setting = "height",
		numeric = {
			min = -100,
			max = 100,
			step = 10,
			default = 0,
		},
		label = "editor_height",
	}

	return list
end

Editor.rows = rows

local ROWS

local function row_list()
	ROWS = ROWS or rows()

	return ROWS
end

-- The sample rooms (what the deck plan shows most often: an event waiting,
-- a contract half done, a rank).
local SAMPLES = {
	"mission_board",
	"melk",
	"havoc",
}

-- ------------------------------------------------------------------ definitions

local function node(parent, x, y, w, h, z)
	return {
		horizontal_alignment = "left",
		vertical_alignment = "top",
		parent = parent,
		size = {
			w,
			h,
		},
		position = {
			x,
			y,
			z or 1,
		},
	}
end

local function row_passes(H, label_size, value_size, row_h)
	row_h = row_h or G.row_h

	local value_x = G.w - G.arrow - G.value_w
	local swatch_x = value_x - G.arrow - 8 - G.swatch

	return {
		{
			content_id = "hotspot",
			pass_type = "hotspot",
			content = {
				on_hover_sound = UISoundEvents.default_mouse_hover,
			},
		},
		{
			pass_type = "texture",
			style_id = "background",
			value = H.SQUARE,
			style = {
				color = H.C("terminal_background", 0),
				rest_color = H.C("terminal_background", 0),
				hover_color = H.C("terminal_background", 150),
				focused_color = H.C("terminal_background_selected", 90),
				offset = {
					0,
					0,
					0,
				},
			},
			change_function = H.state_color,
		},
		{
			pass_type = "texture",
			style_id = "frame",
			value = H.FRAME,
			style = {
				color = H.C("terminal_frame", 0),
				rest_color = H.C("terminal_frame", 0),
				hover_color = H.C("terminal_frame_hover", 200),
				offset = {
					0,
					0,
					1,
				},
			},
			change_function = H.tile_color("edge", 220),
		},
		{
			pass_type = "text",
			style_id = "label",
			value_id = "label",
			value = "",
			style = H.text_style(label_size or G.label_font, H.C("terminal_text_body"), "left", "center", {
				12,
				0,
				3,
			}, {
				strategium_lettering = false,
				size = {
					swatch_x - 20,
					row_h,
				},
				rest_color = H.C("terminal_text_body"),
				hover_color = H.C("terminal_text_header"),
				focused_color = H.C("terminal_text_header"),
			}),
			change_function = H.state_color,
		},
		-- set apart from the theme: a mark at the row's edge, in the accent
		{
			pass_type = "rotated_rect",
			style_id = "changed",
			style = {
				vertical_alignment = "center",
				size = {
					6,
					6,
				},
				offset = {
					3,
					0,
					4,
				},
				angle = math.pi / 4,
				pivot = {
					3,
					3,
				},
				color = table.clone(H.GOLD),
			},
			visibility_function = function (content)
				return content.changed == true
			end,
			change_function = H.paint("edge"),
		},
		-- the colour a colour module is set to, as it is (not themed)
		{
			pass_type = "rect",
			style_id = "swatch",
			style = {
				vertical_alignment = "center",
				theme_exempt = true,
				size = {
					G.swatch,
					G.swatch,
				},
				offset = {
					swatch_x,
					0,
					3,
				},
				color = {
					255,
					255,
					255,
					255,
				},
			},
			visibility_function = function (content)
				return content.swatch ~= nil
			end,
			change_function = function (content, style)
				local swatch = content.swatch

				if swatch then
					style.color[2], style.color[3], style.color[4] = swatch[1], swatch[2], swatch[3]
				end
			end,
		},
		{
			pass_type = "rect",
			style_id = "swatch_edge",
			style = {
				vertical_alignment = "center",
				size = {
					G.swatch + 2,
					G.swatch + 2,
				},
				offset = {
					swatch_x - 1,
					0,
					2,
				},
				color = H.C("terminal_frame_hover"),
			},
			visibility_function = function (content)
				return content.swatch ~= nil
			end,
		},
		{
			pass_type = "text",
			style_id = "value",
			value_id = "value",
			value = "",
			style = H.text_style(value_size or G.value_font, H.C("terminal_text_header"), "center", "center", {
				value_x,
				0,
				3,
			}, {
				strategium_lettering = false,
				size = {
					G.value_w,
					row_h,
				},
				rest_color = H.C("terminal_text_header"),
			}),
			change_function = function (content, style)
				if content.changed then
					H.paint("text")(content, style)
				else
					H.state_color(content, style)
				end
			end,
		},
	}
end

local function panel_passes(H)
	local background = {
		horizontal_alignment = "center",
		scale_to_material = true,
		vertical_alignment = "top",
		size_addition = {
			10,
			30,
		},
		offset = {
			0,
			112,
			0,
		},
		size = {
			600,
			580,
		},
		color = Color.terminal_grid_background(nil, true),
	}

	-- (on the big panels' shade, Panels: Smoked)
	return {
		Layouts.shade_pass(background),
		{
			pass_type = "texture",
			style_id = "background",
			value = "content/ui/materials/backgrounds/terminal_basic",
			style = background,
		},
		{
			pass_type = "texture",
			style_id = "frame_top",
			value = "content/ui/materials/frames/character_selection_top",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "top",
				size = {
					600,
					156,
				},
				offset = {
					0,
					0,
					6,
				},
			},
		},
		{
			pass_type = "texture",
			style_id = "frame_bottom",
			value = "content/ui/materials/frames/character_selection_bottom",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "bottom",
				size = {
					600,
					134,
				},
				offset = {
					0,
					114,
					50,
				},
			},
		},
		{
			pass_type = "rect",
			style_id = "rule",
			style = {
				size = {
					G.w,
					1,
				},
				offset = {
					G.x,
					G.rule_y,
					2,
				},
				color = H.C("terminal_frame_hover", 160),
			},
		},
	}
end

-- A tab: its name, lit while pointed at and while open, the accent under it
-- while open.
local function tab_passes(H, w, h)
	return {
		{
			content_id = "hotspot",
			pass_type = "hotspot",
			content = {
				on_hover_sound = UISoundEvents.default_mouse_hover,
				on_pressed_sound = UISoundEvents.default_click,
			},
		},
		{
			pass_type = "rect",
			style_id = "lit",
			style = {
				color = H.C("terminal_background_selected", 0),
				rest_color = H.C("terminal_background_selected", 0),
				hover_color = H.C("terminal_background_selected", 60),
				open_color = H.C("terminal_background_selected", 100),
				offset = {
					0,
					0,
					0,
				},
			},
			change_function = function (content, style)
				local source = content.open and style.open_color or content.hotspot.is_hover and style.hover_color or style.rest_color

				H.color_copy(source, style.color)
			end,
		},
		{
			pass_type = "rect",
			style_id = "underline",
			style = {
				vertical_alignment = "bottom",
				size = {
					w,
					3,
				},
				color = table.clone(H.GOLD),
				offset = {
					0,
					0,
					2,
				},
			},
			visibility_function = function (content)
				return content.open == true
			end,
			change_function = H.paint("edge"),
		},
		{
			pass_type = "text",
			style_id = "title",
			value_id = "title",
			value = "",
			style = H.text_style(G.tab_font, H.C("terminal_text_body"), "center", "center", {
				0,
				0,
				3,
			}, {
				strategium_lettering = false,
				size = {
					w,
					h,
				},
				rest_color = H.C("terminal_text_body"),
				open_color = H.C("terminal_text_header_selected"),
			}),
			change_function = function (content, style)
				H.color_copy((content.open or content.hotspot.is_hover) and style.open_color or style.rest_color, style.text_color)
			end,
		},
	}
end

-- Where each row sits: its tab and its place in it.
local PLACES

local function row_places()
	if not PLACES then
		PLACES = {}

		for t, tab in ipairs(Editor.TABS) do
			for i, row_id in ipairs(tab.rows) do
				PLACES[row_id] = {
					tab = t,
					index = i,
				}
			end
		end
	end

	return PLACES
end

Editor.row_places = row_places

Editor.PANEL = P .. "panel"

Editor.add_definitions = function (scenegraph, widgets)
	local H = Deck.H
	local root = Editor.PANEL

	-- (where the game's list stands, and above it; placed with the sides)
	scenegraph[root] = {
		horizontal_alignment = "left",
		vertical_alignment = "center",
		parent = "canvas",
		size = {
			600,
			700,
		},
		position = {
			100,
			-60,
			11,
		},
	}
	widgets[root] = UIWidget.create_definition(panel_passes(H), root)

	scenegraph[P .. "title"] = node(root, G.x, G.title_y, G.w - G.reset_w - 12, G.title_h, 3)
	widgets[P .. "title"] = UIWidget.create_definition({
		{
			pass_type = "text",
			value_id = "text",
			value = "",
			style = H.text_style(20, H.C("terminal_text_header"), "left", "center", {
				2,
				0,
				3,
			}, {
				strategium_lettering = false,
			}),
		},
	}, P .. "title")

	scenegraph[P .. "reset"] = node(root, G.x + G.w - G.reset_w, G.title_y, G.reset_w, G.title_h, 3)
	widgets[P .. "reset"] = H.button_definition(P .. "reset", 14)

	scenegraph[P .. "row_theme"] = node(root, G.x, G.theme_y, G.w, G.theme_h, 3)
	widgets[P .. "row_theme"] = UIWidget.create_definition(row_passes(H, 17, G.theme_font, G.theme_h), P .. "row_theme")

	local value_x = G.w - G.arrow - G.value_w

	-- the tabs, side by side under the theme
	local tab_w = math.floor(G.w / #Editor.TABS)

	for t, tab in ipairs(Editor.TABS) do
		local id = P .. "tab_" .. tab.id

		scenegraph[id] = node(root, G.x + (t - 1) * tab_w, G.tabs_y, tab_w, G.tab_h, 3)
		widgets[id] = UIWidget.create_definition(tab_passes(H, tab_w, G.tab_h), id)
	end

	-- every tab's rows; only the open tab's are shown
	local places = row_places()

	for _, row in ipairs(row_list()) do
		local id = P .. "row_" .. row.id
		local place = places[row.id] or {
			index = 1,
		}

		scenegraph[id] = node(root, G.x, G.rows_y + (place.index - 1) * G.row_step, G.w, G.row_h, 3)
		widgets[id] = UIWidget.create_definition(row_passes(H), id)
	end

	-- the arrows: the game's terminal buttons, either side of the value
	for _, row_id in ipairs(Editor.row_ids()) do
		local row_node = P .. "row_" .. row_id
		local h = row_id == "theme" and G.theme_h or G.row_h
		local arrow = row_id == "theme" and G.arrow + 6 or G.arrow

		for _, side in ipairs({
			"left",
			"right",
		}) do
			local id = P .. side .. "_" .. row_id
			local x = side == "left" and value_x - arrow or G.w - arrow

			scenegraph[id] = node(row_node, x, math.floor((h - arrow) / 2), arrow, arrow, 4)
			widgets[id] = H.button_definition(id, row_id == "theme" and 20 or 18)
		end
	end

	-- what the row in focus does
	scenegraph[P .. "help"] = node(root, G.x + 12, G.help_y, G.w - 24, G.help_h, 3)
	widgets[P .. "help"] = UIWidget.create_definition({
		{
			pass_type = "text",
			value_id = "text",
			value = "",
			style = H.text_style(G.help_font, H.C("terminal_text_body"), "left", "top", {
				0,
				0,
				3,
			}, {
				strategium_lettering = false,
			}),
		},
	}, P .. "help")

	-- the sample rooms
	local tile_w = math.floor((G.w - 2 * G.preview_gap) / 3)
	local passes = Layouts.cell_passes(H, Layouts.PREVIEW_TILE, tile_w, G.preview_h)

	for i = 1, #SAMPLES do
		local id = P .. "room_" .. i

		scenegraph[id] = node(root, G.x + (i - 1) * (tile_w + G.preview_gap), G.preview_y, tile_w, G.preview_h, 3)
		widgets[id] = UIWidget.create_definition(passes, id)
	end

	-- Done where the list has Create Operative: under the bottom frame's
	-- brass, as that is
	scenegraph[P .. "done"] = {
		horizontal_alignment = "center",
		vertical_alignment = "bottom",
		parent = root,
		size = {
			412,
			54,
		},
		position = {
			0,
			73,
			2,
		},
	}
	widgets[P .. "done"] = H.button_definition(P .. "done", 22)
end

-- In the people panel's own frame, wherever the layout, Spread and Height
-- put it (another mod's list, of whatever shape, is put away while the
-- editor is open).
Editor.place = function (view, name)
	if view._ui_scenegraph and view._ui_scenegraph[Editor.PANEL] then
		local x, y = Layouts.frame_place(view, name)

		view:_set_scenegraph_position(Editor.PANEL, x, y)
	end
end

-- Every row id, the theme's first.
local ALL_IDS

Editor.row_ids = function ()
	if not ALL_IDS then
		ALL_IDS = {
			"theme",
		}

		for _, row in ipairs(row_list()) do
			ALL_IDS[#ALL_IDS + 1] = row.id
		end
	end

	return ALL_IDS
end

-- A tab's row ids, the theme's first (it stays above every tab).
Editor.tab_ids = function (t)
	local ids = {
		"theme",
	}

	for _, row_id in ipairs((Editor.TABS[t] or Editor.TABS[1]).rows) do
		ids[#ids + 1] = row_id
	end

	return ids
end

-- ------------------------------------------------------------------ values

local function value_name(row, value)
	if row and row.value_prefix then
		return mod:localize("value_" .. row.value_prefix .. value)
	end

	return mod:localize("value_" .. value)
end

Editor.value_name = value_name

-- What a row shows: the choice's name (a module following the theme shows
-- the theme's choice), whether it is set apart from the theme, and the
-- colour it stands for, if a colour.
local function swatch_of(module_id, value)
	local tables = {
		interface = Theme.SWATCHES,
		tiles = Theme.SWATCHES,
		highlight = Theme.HIGHLIGHTS,
		text = Theme.TEXTS,
		metal = Theme.METALS,
	}
	local source = tables[module_id]

	if not source then
		return nil
	end

	if value == "custom" then
		local module = Theme.MODULES_BY_ID[module_id]
		local picked = mod:get(module.custom)

		if type(picked) == "table" and #picked >= 4 then
			return {
				picked[2],
				picked[3],
				picked[4],
			}
		end

		local default = Theme.CUSTOM_DEFAULTS[module.custom]

		return {
			default[2],
			default[3],
			default[4],
		}
	end

	if module_id == "tiles" then
		if value == "interface" then
			return swatch_of("interface", Theme.choice("interface"))
		end

		local style = Theme.TILE_STYLES[value]

		if style then
			return style.key
		end
	end

	if module_id == "text" and value == "interface" then
		return swatch_of("interface", Theme.choice("interface"))
	end

	if module_id == "highlight" and value == "class" then
		return Theme.highlight_key(Theme.archetype)
	end

	return source[value]
end

Editor.swatch_of = swatch_of

local function offered(row, value)
	for _, v in ipairs(row.values) do
		if v == value then
			return true
		end
	end

	return false
end

-- A slider's value: the setting, inside its ends.
local function number(row)
	local n = row.numeric

	return math.clamp(tonumber(mod:get(row.setting)) or n.default, n.min, n.max)
end

Editor.number = number

-- Why a row can't be changed right now, if it can't: Facing while another
-- mod poses the operatives, Spread with no room past 16:9.
local function locked(row, view)
	if row.posed and Backdrop.scene_taken() then
		return "editor_pose_taken"
	elseif row.wide and Layouts.wide_extra(view) == 0 then
		return "editor_spread_narrow"
	end

	return nil
end

Editor.locked = locked

-- A value cut to the row's value column (a pose's name is the game's, and
-- can run long), in the editor's own typeface.
local function fit_value(text)
	local max_w = G.value_w - 8

	if Deck.estimate_width(text, G.value_font) <= max_w then
		return text
	end

	local cut = text

	while #cut > 2 and Deck.estimate_width(cut .. "...", G.value_font) > max_w do
		cut = string.gsub(cut, "[^\128-\191][\128-\191]*$", "")
	end

	return (string.gsub(cut, "%s+$", "")) .. "..."
end

Editor.fit_value = fit_value

-- The pose row: the operative picked in the list, and their pose.
local function pose_of()
	local profile = Poses.selected_profile()
	local pose = profile and Poses.get(profile.character_id) or "game"

	return profile, pose
end

-- "Gozz's pose" (whose it is: each operative keeps their own).
local function pose_label()
	local profile = Poses.selected_profile()
	local name = profile and profile.name

	if type(name) == "string" and name ~= "" then
		return mod:localize("editor_pose_of", name)
	end

	return mod:localize("editor_pose")
end

Editor.pose_label = pose_label

-- What the pose in the row is, and that it's this operative's alone.
local function pose_help()
	local profile, pose = pose_of()
	local text

	if pose == "game" then
		text = mod:localize("editor_help_pose_game")
	elseif Poses.WEAPONS[pose] then
		text = mod:localize("editor_help_pose_weapon")
	elseif pose == "equipped" then
		local item = profile and profile.loadout and profile.loadout.slot_animation_end_of_round

		text = mod:localize("editor_help_pose_equipped", item and Poses.name_of(item) or Poses.choice_name("equipped"))
	else
		text = mod:localize("editor_help_pose_owned")
	end

	if profile and Poses.owned(profile) == nil then
		text = text .. " " .. mod:localize("editor_pose_fetching")
	end

	return text
end

Editor.pose_help = pose_help

Editor.describe = function (row)
	if row.pose then
		local _, pose = pose_of()

		return fit_value(Poses.choice_name(pose)), false, nil
	end

	-- another mod poses the operatives: what the screen really shows
	if row.posed and Backdrop.scene_taken() then
		return value_name(row, offered(row, "game") and "game" or row.values[1]), false, nil
	end

	if row.numeric then
		return string.format("%d%%", number(row)), false, nil
	end

	local value = mod:get(row.setting)

	-- a value saved by an older version, no longer offered: shown as the
	-- first choice (what the screen falls back to as well)
	if value ~= nil and not offered(row, value) then
		value = nil
	end

	if row.module then
		local own = value ~= nil and value ~= "theme"
		local shown = own and value or Theme.choice(row.id)

		return value_name(row, shown), own, swatch_of(row.id, shown)
	end

	return value_name(row, value or row.values[1]), false, nil
end

local function step(list, value, delta)
	local at = 1

	for i, v in ipairs(list) do
		if v == value then
			at = i
		end
	end

	return list[(at - 1 + delta) % #list + 1]
end

Editor.step = step

-- ------------------------------------------------------------------ the editor

local Controller = {}

Controller.__index = Controller

Editor.new = function (view)
	local self = setmetatable({}, Controller)

	self._view = view
	self._open = false
	self._focus = 1
	self._tab = 1
	self._ids = Editor.tab_ids(1)
	self._wired = false

	return self
end

Controller._w = function (self, name)
	return self._view._widgets_by_name[P .. name]
end

Controller.is_open = function (self)
	return self._open
end

Controller._row = function (self, row_id)
	if row_id == "theme" then
		return nil
	end

	for _, row in ipairs(row_list()) do
		if row.id == row_id then
			return row
		end
	end
end

-- Steps a row's value; the screen follows the setting at once. A slider
-- stops at its ends.
Controller.change = function (self, row_id, delta)
	local setting, value

	if row_id == "theme" then
		setting, value = "theme", step(Theme.PRESET_ORDER, Theme.preset_name(), delta)
	else
		local row = self:_row(row_id)

		if not row or locked(row, self._view) then
			return
		end

		-- (the operative's own: saved for them, shown at once)
		if row.pose then
			local profile, pose = pose_of()

			if not profile or not profile.character_id then
				return
			end

			local value = step(Poses.choices(profile), pose, delta)

			if value ~= pose then
				Poses.set(profile.character_id, value)
				self:_play(UISoundEvents.default_click)
			end

			return
		end

		setting = row.setting

		if row.numeric then
			local n = row.numeric

			value = math.clamp(number(row) + delta * n.step, n.min, n.max)

			if value == number(row) then
				return
			end
		else
			value = step(row.values, mod:get(setting) or row.values[1], delta)
		end
	end

	mod:set(setting, value, true)
	Theme.mark_dirty()
	self:_play(UISoundEvents.default_click)
end

-- Every module back to following the theme.
Controller.reset = function (self)
	for _, module in ipairs(Theme.MODULES) do
		mod:set(module.setting, "theme", true)
	end

	Theme.mark_dirty()
	self:_play(UISoundEvents.default_click)
end

-- Opens a tab; the row in focus keeps its place (or the tab's last row).
Controller.set_tab = function (self, t)
	if t == self._tab or not Editor.TABS[t] then
		return
	end

	self._tab = t
	self._ids = Editor.tab_ids(t)
	self._focus = math.min(self._focus, #self._ids)
	self:_play(UISoundEvents.default_click)
end

Controller.next_tab = function (self, delta)
	self:set_tab((self._tab - 1 + (delta or 1)) % #Editor.TABS + 1)
end

Controller.tab = function (self)
	return Editor.TABS[self._tab].id
end

-- Focus on a row of the open tab.
Controller._focus_row = function (self, row_id)
	for i, id in ipairs(self._ids) do
		if id == row_id then
			self._focus = i
		end
	end
end

Controller._play = function (self, sound)
	local view = self._view

	if sound and view._play_sound then
		pcall(view._play_sound, view, sound)
	end
end

Controller._wire = function (self)
	if self._wired then
		return
	end

	self._wired = true

	local title = self:_w("title")

	if title then
		title.content.text = Deck.upper(mod:localize("editor_title"))
	end

	local reset = self:_w("reset")

	if reset then
		reset.content.original_text = Deck.upper(mod:localize("editor_reset"))
		reset.content.hotspot.pressed_callback = function ()
			self:reset()
		end
	end

	local done = self:_w("done")

	if done then
		done.content.original_text = Deck.upper(mod:localize("editor_done"))
		done.content.hotspot.pressed_callback = function ()
			self:close()
		end
	end

	for t, tab in ipairs(Editor.TABS) do
		local tab_widget = self:_w("tab_" .. tab.id)

		if tab_widget then
			tab_widget.content.title = Deck.upper(mod:localize("editor_tab_" .. tab.id))
			tab_widget.content.hotspot.pressed_callback = function ()
				self:set_tab(t)
			end
		end
	end

	for _, row_id in ipairs(Editor.row_ids()) do
		local row_widget = self:_w("row_" .. row_id)

		if row_widget then
			row_widget.content.label = mod:localize(row_id == "theme" and "editor_theme" or self:_row(row_id).label)
			row_widget.content.hotspot.pressed_callback = function ()
				self:_focus_row(row_id)
			end
		end

		for _, side in ipairs({
			"left",
			"right",
		}) do
			local arrow = self:_w(side .. "_" .. row_id)

			if arrow then
				arrow.content.original_text = side == "left" and "<" or ">"
				arrow.content.hotspot.pressed_callback = function ()
					self:_focus_row(row_id)
					self:change(row_id, side == "left" and -1 or 1)
				end
			end
		end
	end

	for i, room_id in ipairs(SAMPLES) do
		local tile = self:_w("room_" .. i)
		local room = Rooms.by_id[room_id]

		if tile and room then
			tile.content.name = mod:localize(room.short)
			tile.content.icon = room.icon
		end
	end
end

Controller.open = function (self)
	if self._open then
		return
	end

	self._open = true
	self._focus = 1
	self:_wire()

	local view = self._view

	view._strategium_editing = true

	Layouts.show_vanilla_list(view, false)
	self:_play(UISoundEvents.default_menu_enter or UISoundEvents.default_click)
end

Controller.close = function (self)
	if not self._open then
		return
	end

	self._open = false

	local view = self._view

	view._strategium_editing = nil

	-- the list back as the layout has it
	Layouts.place(view, view._strategium_layout)
	self:_play(UISoundEvents.default_menu_exit or UISoundEvents.default_click)
end

Controller.toggle = function (self)
	if self._open then
		self:close()
	else
		self:open()
	end
end

-- Every widget of the editor shown or hidden; of the rows, only the open
-- tab's (and the theme's).
Controller._set_visible = function (self, visible)
	for name, widget in pairs(self._view._widgets_by_name) do
		if string.sub(name, 1, #P) == P then
			widget.content.visible = visible
		end
	end

	if not visible then
		return
	end

	local places = row_places()

	for row_id, place in pairs(places) do
		if place.tab ~= self._tab then
			for _, part in ipairs({
				"row_",
				"left_",
				"right_",
			}) do
				local widget = self:_w(part .. row_id)

				if widget then
					widget.content.visible = false
				end
			end
		end
	end
end

-- What the focused row does.
Controller._status = function (self)
	local row_id = self._ids[self._focus]

	if not row_id then
		return ""
	end

	if row_id == "theme" then
		return mod:localize("theme_about_" .. Theme.preset_name()) .. " " .. mod:localize("editor_help_theme")
	end

	local row = self:_row(row_id)

	if row and row.pose then
		return pose_help()
	end

	local text = mod:localize("editor_help_" .. row_id)

	local why = row and locked(row, self._view)

	if why then
		return mod:localize(why)
	end

	if row and row.module then
		local value = mod:get(row.setting)

		if value == "custom" then
			text = mod:localize("editor_help_custom")
		elseif value == nil or value == "theme" then
			text = text .. " " .. mod:localize("editor_following_theme")
		end
	end

	return text
end

Controller.update = function (self, dt)
	local view = self._view
	local visible = self._open and not view._is_main_menu_open

	self:_set_visible(visible)

	if not visible then
		return
	end

	-- The mouse leads: the row under it takes the focus.
	for i, row_id in ipairs(self._ids) do
		local row_widget = self:_w("row_" .. row_id)

		if row_widget and row_widget.content.hotspot.is_hover then
			self._focus = i
		end
	end

	for t, tab in ipairs(Editor.TABS) do
		local tab_widget = self:_w("tab_" .. tab.id)

		if tab_widget then
			tab_widget.content.open = t == self._tab
		end
	end

	-- Every tab's rows are kept up to date (a tab opens ready); the focus
	-- is on the open tab.
	local focused = self._ids[self._focus]

	for _, row_id in ipairs(Editor.row_ids()) do
		local row_widget = self:_w("row_" .. row_id)

		if row_widget then
			local content = row_widget.content

			if row_id == "theme" then
				content.value = mod:localize("preset_" .. Theme.preset_name())
				content.changed = false
				content.swatch = nil
			else
				local row = self:_row(row_id)
				local name, own, swatch = Editor.describe(row)

				content.value = name
				content.changed = own
				content.swatch = swatch

				if row.pose then
					content.label = pose_label()
				end
			end

			content.hotspot.is_selected = row_id == focused
		end
	end

	-- The sample rooms: one waits (the accent's edge), one has a contract
	-- half done, one shows a rank.
	local samples = {
		{
			status = mod:localize("editor_sample_missions"),
			waiting = true,
		},
		{
			status = "",
			marks_total = 5,
			marks_done = 2,
		},
		{
			status = mod:localize("editor_sample_havoc"),
		},
	}

	for i, sample in ipairs(samples) do
		local tile = self:_w("room_" .. i)

		if tile then
			local content = tile.content

			content.status = sample.status
			content.waiting = sample.waiting
			content.marks_total = sample.marks_total or 0
			content.marks_done = sample.marks_done or 0
			content.pulse = 1
		end
	end

	-- The marks of the half-done contract, laid out from the left.
	local melk = self:_w("room_2")

	if melk then
		for m = 1, Deck.H.MAX_MARKS do
			local style = melk.style["mark_" .. m]

			if style and style.left_x then
				style.offset[1] = style.left_x + (m - 1) * ((Layouts.PREVIEW_TILE.mark or 6) + (Layouts.PREVIEW_TILE.mark_gap or 5))
			end
		end
	end

	local help = self:_w("help")

	if help then
		help.content.text = self:_status()
	end
end

-- Keyboard and gamepad while the editor is open: up and down pick a row,
-- left and right step it, Z and C (the shoulder buttons) change tab (Tab
-- does too, from its hint). Returns true when it used the input.
Controller.handle_input = function (self, input_service)
	if not self._open or not input_service then
		return false
	end

	local count = #self._ids

	if input_service:get("navigate_primary_left_pressed") then
		self:next_tab(-1)

		return true
	elseif input_service:get("navigate_primary_right_pressed") then
		self:next_tab(1)

		return true
	elseif input_service:get("navigate_up_continuous") then
		self._focus = (self._focus - 2) % count + 1

		return true
	elseif input_service:get("navigate_down_continuous") then
		self._focus = self._focus % count + 1

		return true
	elseif input_service:get("navigate_left_continuous") then
		self:change(self._ids[self._focus], -1)

		return true
	elseif input_service:get("navigate_right_continuous") then
		self:change(self._ids[self._focus], 1)

		return true
	end

	return false
end

Editor.Controller = Controller

return Editor
