local mod = get_mod("strategium")

--[[
	The layouts of character select (the Look tab's "Layout").

	  deck      the deck plan: twelve tiles on a grid, right of the operative
	            (strategium_panel's SPEC; built by strategium_deck itself)
	  ledger    the Mourningstar as a list, mirroring the operative list:
	            Operations, Requisition and Personal, a row per room
	  dock      everything along the bottom: the event, the rooms as icons in
	            three groups, Quickplay; pointing at a room raises a card
	  header    grouped menus across the top: Operations, Requisition,
	            Personal and the Event drop down from it; Quickplay sits
	            bottom right
	  onepanel  the Strategium as a tab of the operative list (Operatives |
	            Mourningstar), the right half of the screen left to the
	            operative, who stands in it

	Every layout is built into character select at once, each under its own
	prefix; only the chosen one is shown, so changing it applies at once. They
	all run the same controller (strategium_deck): the rooms are widgets named
	room_<id> with the same content, whatever they look like. What differs is
	here: how the rooms are drawn, the decoration around them, where the
	screen's own pieces (the operative list, the name and Start) go, and the
	few things a layout does every frame (the header's menus, the dock's card,
	the panel's tabs).

	Coordinates are the game's 1920x1080 UI units: the canvas, where
	character select keeps the operative list. On a screen wider than 16:9
	the layouts spread (see "wide screens" below).
--]]

local UIWidget = require("scripts/managers/ui/ui_widget")
local UISoundEvents = require("scripts/settings/ui/ui_sound_events")

local Layouts = {}

local Rooms, Deck, Hints, Board, Flow, Panel, People, Editor

Layouts.set_deps = function (deps)
	Rooms, Deck, Hints, Board, Flow, Panel = deps.rooms, deps.deck, deps.hints, deps.board, deps.flow, deps.panel
	People, Editor = deps.people, deps.editor
end

Layouts.NAMES = {
	"deck",
	"ledger",
	"dock",
	"header",
	"onepanel",
}

-- The Maelstrom pop-up is the same size everywhere on character select.
local function pop()
	return {
		w = 420,
		gap = 8,
		pad = 12,
		title = 17,
		head = 15,
		small = 13,
		icon = 36,
		icon_gap = 10,
		header_h = 30,
		entry_h = 64,
		more_h = 22,
		max = 3,
		time_w = 64,
	}
end

-- The event card inside a panel: 72 tall, so the rooms keep their room.
local function event_card(x, y)
	return {
		x = x,
		y = y,
		w = 552,
		h = 72,
		pad = 10,
		title = 17,
		title_y = 6,
		small = 13,
		time_y = 9,
		objective_y = 29,
		bar_y = 54,
		bar_h = 7,
		reward_beside_bar = true,
		reward_font = 12,
		button = {
			x = 412,
			y = 18,
			w = 130,
			h = 36,
			font = 14,
		},
	}
end

local function wallet(x, y, w, size)
	size = size or {}

	return {
		x = x,
		y = y,
		w = w,
		h = size.h or 36,
		icon_w = size.icon_w or 32,
		icon_h = size.icon_h or 23,
		icon_gap = size.icon_gap or 6,
		gap = size.gap or 20,
		font = size.font or 18,
	}
end

local function bottom_node(parent, w, h, y, font)
	return {
		horizontal_alignment = "center",
		vertical_alignment = "bottom",
		parent = parent,
		size = {
			w,
			h,
		},
		position = {
			0,
			y,
			4,
		},
		font = font,
	}
end

local function root_node(parent, x, y, w, h, font)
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
			4,
		},
		font = font,
	}
end

-- Quickplay and the Meat Grinder side by side, sharing what was one button's
-- place: under a panel (centred in its bottom frame), or at x, y.
local PAIR_GAP = 8

local function bottom_pair(parent, w, h, y, font)
	local half = math.floor((w - PAIR_GAP) / 2)
	local shift = (half + PAIR_GAP) / 2
	local left, right = bottom_node(parent, half, h, y, font), bottom_node(parent, half, h, y, font)

	left.position[1] = -shift
	right.position[1] = shift

	return left, right
end

Layouts.bottom_pair = bottom_pair

local function root_pair(parent, x, y, w, h, font)
	local half = math.floor((w - PAIR_GAP) / 2)

	return root_node(parent, x, y, half, h, font), root_node(parent, x + w - half, y, half, h, font)
end

-- The row of difficulty, pips and the Maelstrom box at a given width.
local function qp_row(x, y, w, name_w, name_font, toggle_w, toggle_font, size)
	size = size or {}

	return {
		x = x,
		y = y,
		w = w,
		h = size.h or 40,
		arrow = size.arrow or 34,
		arrow_font = size.arrow_font or 20,
		gap = size.gap or 8,
		name_w = name_w,
		name_font = name_font,
		pip_w = size.pip_w or 11,
		pip_h = size.pip_h or 22,
		pip_gap = 3,
		toggle_w = toggle_w,
		toggle_font = toggle_font,
	}
end

--[[
	Where the game's own art leaves room. Measured from the game's
	definitions (main_menu_view_definitions, the input legend) and from
	screenshots at 2560x1440:
	  * a panel (the operative list's frame, and every panel here that copies
	    it) is 600x700; its brass top ends 134 down and its bottom frame
	    starts 690 down, so a panel's own rows live between those
	  * the bottom frame holds one 412x54 button 73 below the panel, and a
	    line of text 150 below it, as the game's Create Operative and slot
	    count
	  * the button hints run along the bottom 60 of the screen
	  * the brass screen corners reach 170 in along the top and bottom edges
	    and 120 in for the first 310 down (60 up from the bottom)
--]]
Layouts.PANEL_TOP = 134
Layouts.PANEL_BOTTOM = 690
Layouts.HINTS_TOP = 1020
Layouts.CORNERS = {
	{
		0,
		0,
		170,
		70,
	},
	{
		0,
		0,
		120,
		310,
	},
	{
		1750,
		0,
		170,
		70,
	},
	{
		1800,
		0,
		120,
		310,
	},
	{
		0,
		960,
		120,
		120,
	},
	{
		1800,
		960,
		120,
		120,
	},
}

--[[
	Wide screens. The game's "screen" node is the whole window (it is
	"fit"); its "canvas", where character select keeps the operative list,
	stays a 1920x1080 in the middle. On a screen wider than 16:9 the layouts
	spread: what sits on the left goes left by however far the window runs
	past 16:9 on that side, what sits on the right goes right, the middle
	stays. The brass corners and the button hints belong to the window, so
	every gap to them stays what it is on 16:9. Two wings carry the sides:
	1920x1080 frames over the canvas, slid out as the screen asks (and as
	far as the Spread option says; Height slides them up or down, see
	"Spread and Height" below).
--]]
Layouts.WING_PREFIX = "stratwide_"
Layouts.WING_LEFT = "stratwide_left"
Layouts.WING_RIGHT = "stratwide_right"

-- The window in the view's UI units (the view's render scale carries the
-- interface size option): 1920x1080 on 16:9 at 100%.
Layouts.screen_units = function (view)
	local w, h = RESOLUTION_LOOKUP.width or 1920, RESOLUTION_LOOKUP.height or 1080
	local scale = view and view._render_scale or RESOLUTION_LOOKUP.scale

	if not scale or scale <= 0 then
		scale = math.min(w / 1920, h / 1080)
	end

	return w / scale, h / scale
end

-- How far each side of the window runs past 16:9, in UI units: none on
-- 16:9 and narrower screens at any interface size, 330 at 3440x1440.
Layouts.wide_extra = function (view)
	local w, h = Layouts.screen_units(view)

	return math.max(0, math.floor((w - h * 16 / 9) / 2 + 0.5))
end

Layouts.add_wings = function (scenegraph)
	for _, id in ipairs({
		Layouts.WING_LEFT,
		Layouts.WING_RIGHT,
	}) do
		scenegraph[id] = {
			horizontal_alignment = "left",
			vertical_alignment = "top",
			parent = "canvas",
			size = {
				1920,
				1080,
			},
			position = {
				0,
				0,
				0,
			},
		}
	end
end

-- The wing a panel on that side of the canvas rides on.
Layouts.wing_for = function (alignment)
	return alignment == "right" and Layouts.WING_RIGHT or Layouts.WING_LEFT
end

-- A layout built on the whole canvas (the dock, the header) names the
-- pieces that belong to a side; they move onto that side's wing.
Layouts.attach_wings = function (scenegraph, spec)
	for side, names in pairs(spec.wings or {}) do
		for _, short in ipairs(names) do
			local node = scenegraph[spec.prefix .. short]

			if node and node.parent == spec.parent then
				node.parent = Layouts.wing_for(side)
			end
		end
	end
end

local SPECS

local function build_specs()
	local order = Rooms.GROUPED
	local ledger_qp, ledger_grinder = bottom_pair("stratledger_background", 412, 54, 73, 22)
	local dock_qp, dock_grinder = root_pair("stratdock_root", 1406, 961, 374, 42, 20)
	local head_qp, head_grinder = root_pair("strathead_root", 1254, 898, 460, 54, 22)
	local panel_qp, panel_grinder = bottom_pair("stratpanel_background", 412, 54, 73, 22)

	return {
		ledger = {
			kind = "list",
			prefix = "stratledger_",
			parent = "stratledger_background",
			panel = {
				horizontal_alignment = "right",
				x = -100,
			},
			idle_status = "status_idle",
			tile = {
				icon = 20,
				name = 16,
				name_min = 13,
				status = 14,
				status_min = 11,
				pad = 10,
				mark = 7,
				mark_gap = 6,
			},
			-- From the top of the panel: wallet 136-172, event 178-250, the
			-- three groups 258-618, difficulty 626-666; Quickplay in the
			-- bottom frame where the operative list has Create Operative.
			room = {
				x = 24,
				y = 258,
				w = 552,
				row_h = 25,
				head_h = 20,
				text_w = 300,
				status_w = 190,
			},
			wallet = wallet(20, 136, 560),
			event = event_card(24, 178),
			quickplay_row = qp_row(20, 626, 560, 130, 19, 160, 14),
			quickplay_button = ledger_qp,
			grinder_button = ledger_grinder,
			status = bottom_node("stratledger_background", 440, 30, 150, 15),
			maelstrom_pop = pop(),
			nav = {
				cols = 1,
				order = order,
			},
			vanilla = {
				selected = {
					"center",
					"bottom",
					0,
					-140,
				},
			},
		},
		-- The dock runs 128-1792 across, between the brass corners, and
		-- 912-1012 down, above the button hints: event 140-520, rooms
		-- 532-1392, Quickplay 1406-1780, each section 8-10 in from the
		-- dock's edges; each group of rooms has its name over it. One box:
		-- the event card draws none of its own. The operative list goes up 40
		-- to make room (its slot count, which would sit on the dock, goes);
		-- the name and Start sit right, above Quickplay. On a wide screen the
		-- bar stretches, the event and Quickplay ends riding out with it.
		dock = {
			kind = "dock",
			prefix = "stratdock_",
			parent = "stratdock_root",
			bar = {
				x = 128,
				y = 912,
				w = 1664,
				h = 100,
				splits = {
					398,
					1271,
				},
			},
			idle_status = "status_idle_dock",
			tile = {
				icon = 28,
				icon_y = 8,
				name = 12,
				name_min = 10,
				status = 11,
				status_min = 10,
				name_y = 42,
				pad = 3,
				mark = 5,
				mark_gap = 4,
			},
			room = {
				x = 532,
				y = 936,
				slot_w = 66,
				slot_h = 64,
				gap = 4,
				group_gap = 16,
				caption_y = 917,
				caption = 12,
				text_w = 60,
			},
			event = {
				bare = true,
				x = 140,
				y = 925,
				w = 380,
				h = 76,
				pad = 10,
				title = 16,
				title_y = 6,
				small = 13,
				time_y = 8,
				objective_y = 30,
				bar_y = 62,
				bar_h = 7,
				reward_beside_bar = true,
				reward_font = 11,
				reward_share = 0.55,
				button = {
					x = 262,
					y = 24,
					w = 108,
					h = 36,
					font = 13,
				},
			},
			-- The room card rises above the dock, in the open ground between
			-- the operative list and Start, as near its slot as that allows;
			-- above everything, the screen's brass included.
			info = {
				card = true,
				x = 716,
				y = 784,
				z = 100,
				w = 320,
				h = 122,
				pad = 14,
				title = 19,
				status = 14,
				status_below = true,
				status_y = 30,
				desc = 13,
				desc_y = 56,
			},
			card_zone = {
				716,
				1304,
			},
			wallet = wallet(1180, 28, 540),
			quickplay_row = qp_row(1406, 921, 374, 100, 15, 130, 12, {
				h = 34,
				arrow = 30,
				arrow_font = 18,
				gap = 5,
				pip_w = 8,
				pip_h = 20,
			}),
			quickplay_button = dock_qp,
			grinder_button = dock_grinder,
			status = root_node("stratdock_root", 1406, 878, 374, 26, 15),
			maelstrom_pop = pop(),
			wings = {
				left = {
					"event",
				},
				right = {
					"qp_row",
					"qp_button",
					"grinder_button",
					"status",
					"maelstrom_pop",
					"wallet",
				},
			},
			nav = {
				cols = 12,
				order = order,
			},
			vanilla = {
				list_y = -100,
				hide = {
					"slots_count",
				},
				selected = {
					"right",
					"bottom",
					-100,
					-270,
				},
			},
		},
		-- The bar runs 190-1730, between the brass corners: the Strategium's
		-- name over the wallet on the left, four menus across the rest. A
		-- menu drops under its tab, but never over the operative list (whose
		-- rows would take the click), so never left of 716.
		header = {
			kind = "header",
			prefix = "strathead_",
			parent = "strathead_root",
			bar = {
				x = 190,
				y = 22,
				w = 1540,
				h = 86,
			},
			title = {
				x = 200,
				y = 30,
				w = 430,
				h = 20,
				font = 13,
			},
			tabs = {
				x = 640,
				y = 22,
				w = 269,
				h = 86,
				font = 16,
				sub = 13,
				title_y = 18,
				sub_y = 46,
			},
			dropdown = {
				y = 116,
				w = 540,
				min_x = 716,
				max_x = 1190,
				pad = 10,
				row_h = 72,
			},
			idle_status = "status_idle",
			tile = {
				icon = 30,
				name = 19,
				name_min = 15,
				status = 15,
				status_min = 12,
				desc = 14,
				pad = 14,
				mark = 7,
				mark_gap = 6,
			},
			room = {
				text_w = 330,
				status_w = 190,
			},
			-- The Event menu: the event card, inside the dropdown.
			event = {
				parent = "strathead_dropdown",
				x = 10,
				y = 10,
				w = 520,
				h = 112,
				pad = 12,
				title = 19,
				title_y = 10,
				small = 15,
				time_y = 14,
				objective_y = 44,
				bar_y = 84,
				bar_h = 8,
				reward_beside_bar = true,
				reward_font = 13,
				button = {
					x = 358,
					y = 36,
					w = 150,
					h = 40,
					font = 15,
				},
			},
			wallet = wallet(200, 58, 430, {
				h = 34,
				icon_w = 28,
				icon_h = 20,
				icon_gap = 5,
				gap = 12,
				font = 16,
			}),
			-- Quickplay bottom right, clear of Start and of the button hints.
			qp_panel = {
				x = 1238,
				y = 836,
				w = 492,
				h = 176,
			},
			quickplay_row = qp_row(1254, 850, 460, 120, 18, 156, 13),
			quickplay_button = head_qp,
			grinder_button = head_grinder,
			status = root_node("strathead_root", 1238, 960, 492, 26, 15),
			maelstrom_pop = pop(),
			-- the bar stays centred on a wide screen; Quickplay keeps to
			-- the bottom right corner
			wings = {
				right = {
					"qp_panel",
					"qp_row",
					"qp_button",
					"grinder_button",
					"status",
					"maelstrom_pop",
				},
			},
			nav = {
				cols = 1,
				order = order,
			},
			vanilla = {
				selected = {
					"center",
					"bottom",
					0,
					-140,
				},
			},
		},
		onepanel = {
			kind = "cells",
			prefix = "stratpanel_",
			parent = "stratpanel_background",
			panel = {
				horizontal_alignment = "left",
				x = 100,
			},
			-- From the top of the panel: the tabs 138-176 (the people
			-- panel's, where the operative list shows Friends and Strike
			-- Team), wallet 182-214, rooms 220-540, event 548-620,
			-- difficulty 626-666.
			idle_status = "status_idle",
			tile = {
				icon = 24,
				name = 16,
				name_min = 12,
				status = 13,
				status_min = 11,
				pad = 10,
				mark = 6,
				mark_gap = 5,
			},
			room = {
				x = 20,
				y = 220,
				w = 560,
				cols = 2,
				cell_h = 50,
				gap = 4,
				text_w = 214,
				status_w = 214,
			},
			wallet = wallet(20, 182, 560, {
				h = 32,
				icon_w = 30,
				icon_h = 21,
				font = 17,
			}),
			event = event_card(24, 548),
			quickplay_row = qp_row(20, 626, 560, 130, 19, 160, 14),
			quickplay_button = panel_qp,
			grinder_button = panel_grinder,
			status = bottom_node("stratpanel_background", 440, 30, 150, 15),
			maelstrom_pop = pop(),
			nav = {
				cols = 2,
				order = order,
			},
			-- the operative stands in the open right half, its name under it
			operative_x = 1260,
			vanilla = {
				hide = {
					"counts_background",
					"friends_online",
					"strike_team",
				},
				selected = {
					"center",
					"bottom",
					300,
					-140,
				},
			},
		},
	}
end

Layouts.specs = function ()
	SPECS = SPECS or build_specs()

	return SPECS
end

Layouts.spec = function (name)
	if name == "deck" then
		return Panel.SPEC
	end

	return Layouts.specs()[name]
end

Layouts.active = function ()
	local name = mod:get("layout")

	if name ~= "deck" and not Layouts.specs()[name or ""] then
		return "deck"
	end

	return name
end

Layouts.kind = function (spec)
	return spec.kind or "grid"
end

-- ------------------------------------------------------------------ drawing

-- The shade under a big panel (Panels: Smoked): a flat black over exactly
-- what the panel's material covers (geometry: that pass's style), first, so
-- the material sits on it. Hidden until the theme's panels are smoked
-- (strategium_theme shows it in their black); a box inside a panel has none.
Layouts.shade_pass = function (geometry)
	local style = {
		strategium_smoke = true,
		visible = false,
		horizontal_alignment = geometry.horizontal_alignment,
		vertical_alignment = geometry.vertical_alignment,
		color = {
			0,
			0,
			0,
			0,
		},
		offset = {
			geometry.offset and geometry.offset[1] or 0,
			geometry.offset and geometry.offset[2] or 0,
			geometry.offset and geometry.offset[3] or 0,
		},
	}

	if geometry.size then
		style.size = {
			geometry.size[1],
			geometry.size[2],
		}
	end

	if geometry.size_addition then
		style.size_addition = {
			geometry.size_addition[1],
			geometry.size_addition[2],
		}
	end

	return {
		pass_type = "rect",
		style_id = "smoke",
		style = style,
	}
end

-- The operative list's own background: terminal_basic and its brass frames
-- (main_menu_view_definitions' character_list_background), on its shade.
local function panel_background_passes(H)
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

	return {
		Layouts.shade_pass(background),
		{
			pass_type = "texture",
			value = "content/ui/materials/backgrounds/terminal_basic",
			style = background,
		},
		{
			pass_type = "texture",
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
	}
end

Layouts.panel_background_passes = panel_background_passes

-- A terminal box: the screen's terminal background with the frame and
-- corner art; shaded: a box straight over the room (a bar, a menu, a card),
-- with the big panels' shade under it.
local function box_passes(H, alpha, shaded)
	local background = {
		horizontal_alignment = "center",
		vertical_alignment = "center",
		scale_to_material = true,
		color = Color.terminal_grid_background(alpha or 255, true),
		offset = {
			0,
			0,
			0,
		},
	}
	local passes = {
		{
			pass_type = "texture",
			style_id = "background",
			value = "content/ui/materials/backgrounds/terminal_basic",
			style = background,
		},
		{
			pass_type = "texture",
			style_id = "frame",
			value = H.FRAME,
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				color = H.C("terminal_frame"),
				offset = {
					0,
					0,
					1,
				},
			},
		},
		{
			pass_type = "texture",
			style_id = "corner",
			value = H.CORNER,
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				color = H.C("terminal_corner"),
				offset = {
					0,
					0,
					2,
				},
			},
		},
	}

	if shaded then
		table.insert(passes, 1, Layouts.shade_pass(background))
	end

	return passes
end

Layouts.box_passes = box_passes

local function hotspot_pass(content)
	return {
		content_id = "hotspot",
		pass_type = "hotspot",
		content = content or {
			on_hover_sound = UISoundEvents.mission_board_node_hover or UISoundEvents.default_mouse_hover,
			on_pressed_sound = UISoundEvents.mission_board_node_pressed or UISoundEvents.default_click,
		},
	}
end

local function flash_pass(H, z)
	return {
		pass_type = "texture",
		style_id = "flash",
		value = H.SQUARE,
		style = {
			color = H.with_alpha(H.GOLD, 0),
			offset = {
				0,
				0,
				z,
			},
		},
		visibility_function = function (content)
			return (content.flash or 0) > 0
		end,
		change_function = function (content, style)
			H.paint("edge", math.floor(110 * (content.flash or 0)))(content, style)
		end,
	}
end

-- Contract marks, laid out by the controller from left_x / right_x.
local function mark_passes(H, t, align, x, y, v_align)
	local passes = {}
	local mark = t.mark or 7

	for i = 1, H.MAX_MARKS do
		passes[#passes + 1] = {
			pass_type = "rotated_rect",
			style_id = "mark_" .. i,
			style = {
				horizontal_alignment = align,
				vertical_alignment = v_align or "center",
				left_x = x,
				right_x = x,
				size = {
					mark,
					mark,
				},
				offset = {
					x,
					y,
					6,
				},
				angle = math.pi / 4,
				pivot = {
					mark / 2,
					mark / 2,
				},
				color = table.clone(H.GOLD),
				open_color = H.C("terminal_text_body", 70),
			},
			visibility_function = function (content)
				return (content.marks_total or 0) >= i and not content.locked
			end,
			change_function = function (content, style)
				H.color_copy(i <= (content.marks_done or 0) and H.accent("edge") or style.open_color, style.color)
			end,
		}
	end

	return passes
end

local function icon_pass(H, t, x, y, h_align, v_align)
	return {
		pass_type = "texture",
		style_id = "icon",
		value_id = "icon",
		style = {
			horizontal_alignment = h_align or "left",
			vertical_alignment = v_align or "center",
			size = {
				t.icon,
				t.icon,
			},
			offset = {
				x,
				y,
				5,
			},
			color = H.C("terminal_icon"),
			rest_color = H.C("terminal_icon", 225),
			hover_color = H.C("terminal_text_header_selected"),
			locked_color = table.clone(H.LOCKED_ICON),
		},
		visibility_function = function (content)
			return content.icon ~= nil
		end,
		change_function = H.tile_color("edge"),
	}
end

local function name_pass(H, t, x, y, w, h, h_align, v_align)
	return {
		pass_type = "text",
		style_id = "name",
		value_id = "name",
		value = "",
		style = H.text_style(t.name, H.C("terminal_text_header"), h_align or "left", v_align or "center", { x, y, 5 }, {
			size = {
				w,
				h,
			},
			rest_color = H.C("terminal_text_header"),
			hover_color = H.C("terminal_text_header_selected"),
			focused_color = H.C("terminal_text_header_selected"),
			locked_color = table.clone(H.LOCKED),
		}),
		change_function = H.state_color,
	}
end

local function status_pass(H, t, x, y, w, h, h_align, v_align)
	return {
		pass_type = "text",
		style_id = "status",
		value_id = "status",
		value = "",
		style = H.text_style(t.status, H.C("terminal_text_body"), h_align or "right", v_align or "center", { x, y, 5 }, {
			size = {
				w,
				h,
			},
			rest_color = H.C("terminal_text_body"),
			hover_color = H.C("terminal_text_body"),
			locked_color = table.clone(H.LOCKED),
		}),
		change_function = function (content, style)
			if content.waiting and not content.locked then
				H.paint(content.bright and "edge" or "text")(content, style)
			else
				H.tile_color("text")(content, style)
			end
		end,
	}
end

-- A list row (the ledger, the header's menus): clear at rest, lit when
-- pointed at or focused. Its own style ids, so tile styles leave it clear.
local function row_passes(H, t, w, h, desc)
	local text_x = t.pad + t.icon + 12
	local name_h = desc and t.name + 8 or h
	local name_y = desc and 8 or 0
	local passes = {
		hotspot_pass(),
		{
			pass_type = "texture",
			style_id = "row_bg",
			value = H.SQUARE,
			style = {
				color = {
					0,
					0,
					0,
					0,
				},
				rest_color = {
					0,
					0,
					0,
					0,
				},
				hover_color = H.C("terminal_background", 150),
				focused_color = H.C("terminal_background_selected", 120),
				locked_color = {
					0,
					0,
					0,
					0,
				},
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
			style_id = "row_frame",
			value = H.FRAME,
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				color = {
					0,
					0,
					0,
					0,
				},
				rest_color = {
					0,
					0,
					0,
					0,
				},
				hover_color = H.C("terminal_frame_hover"),
				locked_color = {
					0,
					0,
					0,
					0,
				},
				offset = {
					0,
					0,
					1,
				},
			},
			change_function = H.tile_color("edge", 220),
		},
		icon_pass(H, t, t.pad, desc and 8 or 0, "left", desc and "top" or "center"),
		name_pass(H, t, text_x, name_y, w - text_x - t.pad, name_h, "left", desc and "top" or "center"),
		status_pass(H, t, 0, desc and 10 or 0, w - t.pad, desc and t.status + 8 or h, "right", desc and "top" or "center"),
		flash_pass(H, 7),
	}

	if desc then
		passes[#passes + 1] = {
			pass_type = "text",
			style_id = "desc",
			value_id = "desc",
			value = "",
			style = H.text_style(t.desc, H.C("terminal_text_body"), "left", "top", { text_x, 8 + t.name + 10, 5 }, {
				size = {
					w - text_x - t.pad,
					t.desc + 8,
				},
			}),
		}
	end

	for _, pass in ipairs(mark_passes(H, t, "right", -t.pad, desc and 8 + math.floor(t.name / 2) - math.floor(t.mark / 2) or 0, desc and "top" or "center")) do
		passes[#passes + 1] = pass
	end

	return passes
end

-- The tile art (glow, background, gradient, frame, corner, all following
-- the tile style) for the dock's slots and the panel's cells.
local function tile_art_passes(H)
	local C = H.C

	return {
		H.glow_pass(0),
		{
			pass_type = "texture",
			style_id = "background",
			value = H.SQUARE,
			style = {
				color = C("terminal_background", 100),
				rest_color = C("terminal_background", 100),
				hover_color = C("terminal_background", 140),
				focused_color = C("terminal_background_selected", 110),
				locked_color = {
					120,
					30,
					32,
					30,
				},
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
			style_id = "gradient",
			value = H.GRADIENT,
			style = {
				color = C("terminal_background_gradient", 90),
				rest_color = C("terminal_background_gradient", 90),
				hover_color = C("terminal_background_gradient", 170),
				focused_color = C("terminal_frame_selected", 150),
				locked_color = {
					40,
					90,
					90,
					90,
				},
				offset = {
					0,
					0,
					1,
				},
			},
			change_function = H.state_color,
		},
		{
			pass_type = "texture",
			style_id = "frame",
			value = H.FRAME,
			style = {
				color = C("terminal_frame"),
				rest_color = C("terminal_frame"),
				hover_color = C("terminal_frame_hover"),
				focused_color = C("terminal_frame_selected", 220),
				locked_color = {
					255,
					52,
					58,
					50,
				},
				offset = {
					0,
					0,
					2,
				},
			},
			change_function = H.state_color,
		},
		{
			pass_type = "texture",
			style_id = "attention",
			value = H.FRAME,
			style = {
				color = table.clone(H.GOLD),
				offset = {
					0,
					0,
					3,
				},
			},
			visibility_function = function (content)
				return content.waiting == true and not content.locked
			end,
			change_function = function (content, style)
				H.paint("edge", math.floor(120 + 120 * (content.pulse or 1)))(content, style)
			end,
		},
		{
			pass_type = "texture",
			style_id = "corner",
			value = H.CORNER,
			style = {
				color = C("terminal_corner"),
				rest_color = C("terminal_corner"),
				hover_color = C("terminal_corner_hover"),
				focused_color = C("terminal_corner_selected"),
				locked_color = {
					255,
					70,
					76,
					66,
				},
				offset = {
					0,
					0,
					4,
				},
			},
			change_function = H.state_color,
		},
	}
end

-- (the people panel's operatives are drawn with it too)
Layouts.tile_art_passes = tile_art_passes

local function slot_passes(H, t, w, h)
	local passes = {
		hotspot_pass(),
	}

	for _, pass in ipairs(tile_art_passes(H)) do
		passes[#passes + 1] = pass
	end

	passes[#passes + 1] = icon_pass(H, t, 0, t.icon_y, "center", "top")
	passes[#passes + 1] = name_pass(H, t, t.pad, t.name_y, w - t.pad * 2, t.name + 6, "center", "top")
	passes[#passes + 1] = flash_pass(H, 7)

	return passes
end

local function cell_passes(H, t, w, h)
	local text_x = t.pad + t.icon + 10
	local passes = {
		hotspot_pass(),
	}

	for _, pass in ipairs(tile_art_passes(H)) do
		passes[#passes + 1] = pass
	end

	passes[#passes + 1] = icon_pass(H, t, t.pad, 0, "left", "center")
	passes[#passes + 1] = name_pass(H, t, text_x, 6, w - text_x - t.pad, t.name + 6, "left", "top")
	passes[#passes + 1] = status_pass(H, t, text_x, 28, w - text_x - t.pad, t.status + 6, "left", "top")
	passes[#passes + 1] = flash_pass(H, 7)

	for _, pass in ipairs(mark_passes(H, t, "left", text_x + 2, 30, "top")) do
		passes[#passes + 1] = pass
	end

	return passes
end

Layouts.cell_passes = cell_passes

-- The cell the editor's sample rooms are drawn as (strategium_editor).
Layouts.PREVIEW_TILE = {
	icon = 24,
	name = 15,
	name_min = 12,
	status = 13,
	status_min = 11,
	pad = 10,
	mark = 6,
	mark_gap = 5,
}

local function text_definition(H, scenegraph_id, size, color, h_align, v_align, value)
	return UIWidget.create_definition({
		{
			pass_type = "text",
			style_id = "text",
			value_id = "text",
			value = value or "",
			style = H.text_style(size, color, h_align or "left", v_align or "center", { 0, 0, 3 }),
		},
	}, scenegraph_id)
end

-- A header tab: a group's name, a line under it, lit while its menu is open.
local function tab_passes(H, tb)
	return {
		hotspot_pass({
			on_hover_sound = UISoundEvents.default_mouse_hover,
			on_pressed_sound = UISoundEvents.default_click,
		}),
		{
			pass_type = "rect",
			style_id = "lit",
			style = {
				color = H.C("terminal_background_selected", 90),
				offset = {
					0,
					0,
					1,
				},
			},
			visibility_function = function (content)
				return content.open or content.hotspot.is_hover
			end,
		},
		{
			pass_type = "rect",
			style_id = "underline",
			style = {
				vertical_alignment = "bottom",
				size = {
					tb.w,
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
				return content.open
			end,
			change_function = H.paint("edge"),
		},
		{
			pass_type = "rect",
			style_id = "split",
			style = {
				size = {
					1,
					tb.h - 24,
				},
				color = {
					90,
					121,
					136,
					109,
				},
				offset = {
					0,
					12,
					2,
				},
			},
		},
		{
			pass_type = "text",
			style_id = "title",
			value_id = "title",
			value = "",
			style = H.text_style(tb.font, H.C("terminal_text_header"), "center", "top", { 0, tb.title_y or 22, 3 }, {
				size = {
					tb.w,
					tb.font + 8,
				},
				rest_color = H.C("terminal_text_header"),
				open_color = H.C("terminal_text_header_selected"),
			}),
			change_function = function (content, style)
				H.color_copy((content.open or content.hotspot.is_hover) and style.open_color or style.rest_color, style.text_color)
			end,
		},
		{
			pass_type = "text",
			style_id = "sub",
			value_id = "sub",
			value = "",
			style = H.text_style(tb.sub, H.C("terminal_text_body"), "center", "top", { 0, tb.sub_y or 50, 3 }, {
				size = {
					tb.w,
					tb.sub + 8,
				},
			}),
			change_function = function (content, style)
				if content.waiting then
					H.paint(content.bright and "edge" or "text")(content, style)
				else
					H.color_copy(style.default_color, style.text_color)
				end
			end,
		},
	}
end

-- ------------------------------------------------------------------ building

local BUILD = {}

BUILD.list = function (scenegraph, widgets, spec, H)
	local p = spec.prefix
	local r = spec.room
	local t = spec.tile
	local y = r.y
	local passes = row_passes(H, t, r.w, r.row_h - 2)

	scenegraph[spec.parent] = {
		horizontal_alignment = spec.panel.horizontal_alignment,
		vertical_alignment = "center",
		parent = Layouts.wing_for(spec.panel.horizontal_alignment),
		size = {
			600,
			700,
		},
		position = {
			spec.panel.x,
			-60,
			1,
		},
	}
	widgets[p .. "background"] = UIWidget.create_definition(panel_background_passes(H), spec.parent)

	for _, group in ipairs(Rooms.GROUPS) do
		local head = p .. "head_" .. group.id

		scenegraph[head] = H.node(spec.parent, r.x, y, r.w, r.head_h)
		widgets[head] = UIWidget.create_definition({
			{
				pass_type = "text",
				style_id = "text",
				value = mod:localize(group.name),
				style = H.text_style(12, H.C("terminal_text_body"), "left", "center", { 2, 0, 3 }),
			},
			{
				pass_type = "rect",
				style = {
					vertical_alignment = "center",
					size = {
						r.w - 130,
						1,
					},
					color = {
						90,
						121,
						136,
						109,
					},
					offset = {
						124,
						0,
						3,
					},
				},
			},
		}, head)
		y = y + r.head_h

		for _, id in ipairs(group.rooms) do
			local room_node = p .. "room_" .. id

			scenegraph[room_node] = H.node(spec.parent, r.x, y, r.w, r.row_h - 2, nil, nil, 4)
			widgets[room_node] = UIWidget.create_definition(passes, room_node)
			y = y + r.row_h
		end
	end
end

BUILD.dock = function (scenegraph, widgets, spec, H)
	local p = spec.prefix
	local r = spec.room
	local t = spec.tile
	local bar = spec.bar

	scenegraph[spec.parent] = {
		horizontal_alignment = "left",
		vertical_alignment = "top",
		parent = "canvas",
		size = {
			1920,
			1080,
		},
		position = {
			0,
			0,
			1,
		},
	}
	scenegraph[p .. "bar"] = H.node(spec.parent, bar.x, bar.y, bar.w, bar.h, nil, nil, 1)

	local bar_passes = box_passes(H, 235, true)

	-- (named: on a wide screen the last one moves out with Quickplay)
	for i, x in ipairs(bar.splits) do
		bar_passes[#bar_passes + 1] = {
			pass_type = "rect",
			style_id = "split_" .. i,
			style = {
				size = {
					1,
					bar.h - 20,
				},
				color = {
					110,
					121,
					136,
					109,
				},
				offset = {
					x,
					10,
					3,
				},
			},
		}
	end

	widgets[p .. "bar"] = UIWidget.create_definition(bar_passes, p .. "bar")

	local passes = slot_passes(H, t, r.slot_w, r.slot_h)
	local x = r.x

	spec.slot_centers = {}

	for g, group in ipairs(Rooms.GROUPS) do
		local first = x

		for _, id in ipairs(group.rooms) do
			local room_node = p .. "room_" .. id

			scenegraph[room_node] = H.node(spec.parent, x, r.y, r.slot_w, r.slot_h, nil, nil, 4)
			widgets[room_node] = UIWidget.create_definition(passes, room_node)
			spec.slot_centers[id] = x + r.slot_w / 2
			x = x + r.slot_w + r.gap
		end

		local caption = p .. "caption_" .. group.id

		scenegraph[caption] = H.node(spec.parent, first, r.caption_y, x - r.gap - first, r.caption + 6, nil, nil, 4)
		widgets[caption] = UIWidget.create_definition({
			{
				pass_type = "text",
				style_id = "text",
				value = mod:localize(group.name),
				style = H.text_style(r.caption, H.C("terminal_text_body", 200), "center", "center", { 0, 0, 3 }),
			},
		}, caption)
		x = x - r.gap + r.group_gap
	end
end

BUILD.header = function (scenegraph, widgets, spec, H)
	local p = spec.prefix
	local bar, tb, dd, tl = spec.bar, spec.tabs, spec.dropdown, spec.title
	local t = spec.tile

	scenegraph[spec.parent] = {
		horizontal_alignment = "left",
		vertical_alignment = "top",
		parent = "canvas",
		size = {
			1920,
			1080,
		},
		position = {
			0,
			0,
			1,
		},
	}
	scenegraph[p .. "bar"] = H.node(spec.parent, bar.x, bar.y, bar.w, bar.h, nil, nil, 1)
	widgets[p .. "bar"] = UIWidget.create_definition(box_passes(H, 240, true), p .. "bar")
	scenegraph[p .. "title"] = H.node(spec.parent, tl.x, tl.y, tl.w, tl.h, nil, nil, 3)
	widgets[p .. "title"] = UIWidget.create_definition({
		{
			pass_type = "text",
			style_id = "title",
			value = Deck.upper(mod:localize("full_title")),
			style = H.text_style(tl.font, H.GOLD_TEXT, "center", "center", { 0, 0, 3 }),
			change_function = H.paint("text"),
		},
	}, p .. "title")

	local tabs = {}

	for _, group in ipairs(Rooms.GROUPS) do
		tabs[#tabs + 1] = group.id
	end

	tabs[#tabs + 1] = "event"
	spec.tab_ids = tabs

	for i, id in ipairs(tabs) do
		local tab = p .. "tab_" .. id

		scenegraph[tab] = H.node(spec.parent, tb.x + (i - 1) * tb.w, tb.y, tb.w, tb.h, nil, nil, 4)
		widgets[tab] = UIWidget.create_definition(tab_passes(H, tb), tab)
	end

	-- The menu, with its rows (and the event card) inside it, moved under
	-- whichever tab is open; above everything else on the screen.
	scenegraph[p .. "dropdown"] = H.node(spec.parent, dd.min_x, dd.y, dd.w, dd.pad * 2 + dd.row_h, nil, nil, 100)

	local dropdown_passes = box_passes(H, 250, true)

	table.insert(dropdown_passes, 1, hotspot_pass({}))
	widgets[p .. "dropdown"] = UIWidget.create_definition(dropdown_passes, p .. "dropdown")

	local passes = row_passes(H, t, dd.w - dd.pad * 2, dd.row_h - 6, true)

	for _, group in ipairs(Rooms.GROUPS) do
		for position, id in ipairs(group.rooms) do
			local room_node = p .. "room_" .. id

			scenegraph[room_node] = H.node(p .. "dropdown", dd.pad, dd.pad + (position - 1) * dd.row_h, dd.w - dd.pad * 2, dd.row_h - 6, nil, nil, 2)
			widgets[room_node] = UIWidget.create_definition(passes, room_node)
		end
	end

	local qp = spec.qp_panel

	scenegraph[p .. "qp_panel"] = H.node(spec.parent, qp.x, qp.y, qp.w, qp.h, nil, nil, 1)
	widgets[p .. "qp_panel"] = UIWidget.create_definition(box_passes(H, 235, true), p .. "qp_panel")
end

BUILD.cells = function (scenegraph, widgets, spec, H)
	local p = spec.prefix
	local r = spec.room
	local t = spec.tile
	local cell_w = math.floor((r.w - (r.cols - 1) * r.gap) / r.cols)

	scenegraph[spec.parent] = {
		horizontal_alignment = spec.panel.horizontal_alignment,
		vertical_alignment = "center",
		parent = Layouts.wing_for(spec.panel.horizontal_alignment),
		size = {
			600,
			700,
		},
		position = {
			spec.panel.x,
			-60,
			2,
		},
	}
	widgets[p .. "background"] = UIWidget.create_definition(panel_background_passes(H), spec.parent)

	-- (its tabs are the people panel's: Operatives, Mourningstar, Strike Team)
	local passes = cell_passes(H, t, cell_w, r.cell_h)

	for i, id in ipairs(Rooms.GROUPED) do
		local col = (i - 1) % r.cols
		local row = math.floor((i - 1) / r.cols)
		local room_node = p .. "room_" .. id

		scenegraph[room_node] = H.node(spec.parent, r.x + col * (cell_w + r.gap), r.y + row * (r.cell_h + r.gap), cell_w, r.cell_h, nil, nil, 4)
		widgets[room_node] = UIWidget.create_definition(passes, room_node)
	end
end

Layouts.build_rooms = function (scenegraph, widgets, spec)
	BUILD[spec.kind](scenegraph, widgets, spec, Deck.H)
end

-- The dock's room card sits on a box of its own; elsewhere the info texts
-- stand alone.
Layouts.info_passes = function (spec, passes)
	if not (spec.info and spec.info.card) then
		return passes
	end

	local H = Deck.H
	local card = box_passes(H, 250, true)
	local pad = spec.info.pad or 0

	for _, pass in ipairs(passes) do
		local style = pass.style and table.clone(pass.style)

		if style and style.offset then
			style.offset = {
				style.offset[1] + pad,
				style.offset[2] + pad,
				(style.offset[3] or 0) + 5,
			}
			style.size = {
				spec.info.w - pad * 2,
				(style.font_size or 14) * 3,
			}
		end

		local copy = {}

		for k, v in pairs(pass) do
			copy[k] = v
		end

		copy.style = style
		card[#card + 1] = copy
	end

	return card
end

-- ------------------------------------------------------------------ wiring

local TAB_NAMES = {
	operations = "group_operations",
	requisition = "group_requisition",
	personal = "group_personal",
	event = "group_event",
}

local function open_header(ctrl, id, pinned)
	ctrl._header_open = id
	ctrl._header_pinned = pinned and id or nil
	ctrl._header_grace = 0.3
end

Layouts.wire = function (ctrl)
	local spec = ctrl._spec

	if spec.kind == "header" then
		for _, id in ipairs(spec.tab_ids or {}) do
			local tab = ctrl:_w("tab_" .. id)

			if tab then
				tab.content.title = Deck.upper(mod:localize(TAB_NAMES[id]))
				tab.content.hotspot.pressed_callback = function ()
					if ctrl._header_pinned == id then
						open_header(ctrl, nil, false)
					else
						open_header(ctrl, id, true)
					end
				end
			end
		end
	end
end

-- ------------------------------------------------------------------ every frame

-- The screen's own operative list, for the panel layout to stand in for.
local LIST_WIDGETS = {
	"character_list_background",
	"counts_background",
	"friends_online",
	"strike_team",
	"character_grid_scrollbar",
	"character_grid_interaction",
	"create_button",
	"slots_count",
}

Layouts.LIST_WIDGETS = LIST_WIDGETS

-- Shows or hides the operative list, less whatever the current layout puts
-- away for good (its vanilla.hide: the dock's slot count), and its Friends /
-- Strike Team row while the people panel's tabs stand in its place.
Layouts.show_vanilla_list = function (view, shown)
	local spec = view._strategium_layout and Layouts.spec(view._strategium_layout)
	local put_away = {}

	for _, name in ipairs(spec and spec.vanilla and spec.vanilla.hide or {}) do
		put_away[name] = true
	end

	if People and People.active(view) then
		put_away.counts_background = true
		put_away.friends_online = true
		put_away.strike_team = true
	end

	view._strategium_hide_list = not shown

	for _, name in ipairs(LIST_WIDGETS) do
		local widget = view._widgets_by_name and view._widgets_by_name[name]

		if widget then
			local visible = shown and not put_away[name]

			widget.content.visible = visible

			if not visible and widget.content.hotspot then
				widget.content.hotspot.is_hover = false
			end
		end
	end
end

local function hide(widget)
	if widget then
		widget.content.visible = false
		widget.content.layout_hidden = true

		if widget.content.hotspot then
			widget.content.hotspot.is_hover = false
		end
	end
end

-- line, waiting, bright: the first waiting line in the group (a god roll's
-- before any other), else its first line.
local function first_status(group)
	local fallback, waiting_line

	for _, id in ipairs(group.rooms) do
		local line, waiting, bright = Hints.get(Rooms.by_id[id].hint, true)

		if line and bright then
			return line, true, true
		elseif line and waiting then
			waiting_line = waiting_line or line
		end

		fallback = fallback or line
	end

	if waiting_line then
		return waiting_line, true, false
	end

	return fallback or "", false, false
end

-- A group with nothing to report says what is in it: its rooms' short
-- names, or how many there are where the names don't fit the tab.
local function group_contents(group, tb)
	local names = {}

	for _, id in ipairs(group.rooms) do
		names[#names + 1] = mod:localize(Rooms.by_id[id].short)
	end

	local text = table.concat(names, " · ")

	if Deck.text_width(nil, text, tb.sub) <= tb.w - 16 then
		return text
	end

	return mod:localize("header_rooms", #names)
end

local UPDATE = {}

UPDATE.header = function (ctrl, dt)
	local spec = ctrl._spec
	local dd = spec.dropdown
	local drop = ctrl:_w("dropdown")
	local open

	for _, id in ipairs(spec.tab_ids) do
		local tab = ctrl:_w("tab_" .. id)

		if tab and tab.content.hotspot.is_hover then
			open = id
		end
	end

	-- Pointing into the open menu keeps it open; so does the keyboard.
	local inside = drop and drop.content.hotspot.is_hover or ctrl._hovered ~= nil

	for _, name in ipairs({ "event", "event_play" }) do
		local widget = ctrl:_w(name)

		inside = inside or widget and widget.content.visible and widget.content.hotspot.is_hover
	end

	if not open and ctrl:_driving() then
		open = Rooms.list[ctrl._focused].group
	end

	if not open and inside then
		open = ctrl._header_open
	end

	if not open and ctrl._header_pinned then
		open = ctrl._header_pinned
	end

	-- (a menu is above everything on character select, the brass included,
	-- so above a view opened on top of it too: shut while one is)
	local ui = Managers.ui
	local top = ui and ui:active_top_view()

	if top and top ~= "main_menu_view" then
		open = nil
		ctrl._header_pinned = nil
		ctrl._header_grace = 0
	end

	if not open and ctrl._header_open then
		ctrl._header_grace = (ctrl._header_grace or 0) - dt

		if ctrl._header_grace > 0 then
			open = ctrl._header_open
		end
	elseif open then
		ctrl._header_grace = 0.3
	end

	ctrl._header_open = open

	-- The tabs: each group's most telling status under its name.
	local event = ctrl._event

	for _, group in ipairs(Rooms.GROUPS) do
		local tab = ctrl:_w("tab_" .. group.id)

		if tab then
			local line, waiting, bright = first_status(group)

			if line == "" then
				line = group_contents(group, spec.tabs)
			end

			tab.content.sub = line
			tab.content.waiting = waiting
			tab.content.bright = bright
			tab.content.open = open == group.id
		end
	end

	local event_tab = ctrl:_w("tab_event")

	if event_tab then
		event_tab.content.sub = event and mod:localize("header_event_sub", event.name, event.numbers) or mod:localize("header_no_event")
		event_tab.content.waiting = event ~= nil
		event_tab.content.open = open == "event"
	end

	-- The menu: the open group's rooms, or the event.
	local rows = 0

	for _, room in ipairs(Rooms.list) do
		local widget = ctrl:_w("room_" .. room.id)

		if widget then
			if room.group == open then
				rows = rows + 1
				widget.content.layout_hidden = false
				widget.content.desc = mod:localize(room.description)
			else
				hide(widget)
			end
		end
	end

	local strip, play = ctrl:_w("event"), ctrl:_w("event_play")

	if open ~= "event" then
		hide(strip)
		hide(play)
	else
		for _, widget in ipairs({ strip, play }) do
			widget.content.layout_hidden = false
		end
	end

	if not open then
		hide(drop)
	end

	local h = open == "event" and spec.event.h + dd.pad * 2 or dd.pad * 2 + rows * dd.row_h - 6

	if open and h ~= ctrl._header_h then
		ctrl._header_h = h
		ctrl._view:_set_scenegraph_size(ctrl._prefix .. "dropdown", dd.w, h)
	end

	if open and open ~= ctrl._header_at then
		ctrl._header_at = open
		ctrl._view:_set_scenegraph_position(ctrl._prefix .. "dropdown", Layouts.dropdown_x(spec, open), dd.y)
	end
end

-- The menu under its tab, kept off the operative list and on screen.
Layouts.dropdown_x = function (spec, tab_id)
	local tb, dd = spec.tabs, spec.dropdown
	local x = tb.x

	for i, id in ipairs(spec.tab_ids or {}) do
		if id == tab_id then
			x = tb.x + (i - 1) * tb.w
		end
	end

	return math.clamp(x, dd.min_x, dd.max_x)
end

UPDATE.dock = function (ctrl, dt)
	local spec = ctrl._spec
	local info = ctrl:_w("info")
	local room = ctrl:shown_room()

	if not info then
		return
	end

	if not room then
		hide(info)

		return
	end

	info.content.layout_hidden = false

	local x = Layouts.card_x(spec, room.id, ctrl._view._strategium_wide)

	if x ~= ctrl._card_x then
		ctrl._card_x = x
		ctrl._view:_set_scenegraph_position(ctrl._prefix .. "info", x, spec.info.y)
	end
end

-- The dock's card: centred over its slot where it can be, slid along the
-- open ground between the operative list and Start where it can't (wider
-- on a wide screen, where both have gone out to the sides).
Layouts.card_x = function (spec, room_id, extra)
	local card, zone = spec.info, spec.card_zone
	local e = extra or 0
	local center = spec.slot_centers[room_id] or (zone[1] + zone[2]) / 2

	return math.clamp(math.floor(center - card.w / 2), zone[1] - e, zone[2] + e - card.w)
end

-- One panel: the Strategium on the people panel's Mourningstar tab; on its
-- other tabs, nothing of it shows (the people panel has the frame).
UPDATE.cells = function (ctrl, dt)
	local view = ctrl._view
	local mine = People.tab(view) == "mourningstar"

	if not mine then
		for name, widget in pairs(view._widgets_by_name) do
			if string.sub(name, 1, #ctrl._prefix) == ctrl._prefix then
				hide(widget)
			end
		end
	else
		for _, room in ipairs(Rooms.list) do
			local widget = ctrl:_w("room_" .. room.id)

			if widget then
				widget.content.layout_hidden = false
			end
		end
	end
end

Layouts.update = function (ctrl, dt)
	local fn = UPDATE[ctrl._spec.kind]

	if fn then
		fn(ctrl, dt or 0)
	end
end

-- ------------------------------------------------------------------ the screen's own pieces

-- The game's own places for the operative list and the name and Start
-- (main_menu_view_definitions); a layout's numbers are written against them.
local LIST_DEFAULT = {
	"left",
	"center",
	100,
	-60,
}
local SELECTED_DEFAULT = {
	"right",
	"bottom",
	-100,
	-160,
}

--[[
	Spread and Height (Mod Options > Scene, and Customise's Scene tab) move
	the screen's two sides, each as one piece: on the left the people panel,
	the game's list (or another mod's) under it, and Customise; on the right
	the layout's panel, or what it keeps at the right edge (the dock's
	Quickplay end with the name and Start over it, the header's Quickplay
	box). The edges stay: the bars, the brass corners, the button hints, the
	name and Start under the operative.
	  Spread  how far out the sides go on a screen wider than 16:9: 100 at
	          the window's edges, 0 where 16:9 has them (the layout together
	          in the middle), in a straight line between. The sides mirror
	          each other. A 16:9 screen has no room to give.
	  Height  the side panels up (below 0) or down (above 0) together, as far
	          as the layout has room at -100 and 100. A layout with a bar
	          keeps its ends on it: there Height moves the list alone.
--]]
local CLEAR = 8

Layouts.spread = function ()
	return math.clamp(tonumber(mod:get("spread")) or 100, 0, 100)
end

-- How far each side goes out: the window's run past 16:9, as far as Spread
-- takes it.
Layouts.side_extra = function (view)
	return math.floor(Layouts.wide_extra(view) * Layouts.spread() / 100 + 0.5)
end

Layouts.height = function ()
	return math.clamp(tonumber(mod:get("height")) or 0, -100, 100)
end

-- Whether a layout puts one of the screen's own pieces away for good.
local function hides(spec, piece)
	for _, name in ipairs(spec and spec.vanilla and spec.vanilla.hide or {}) do
		if name == piece then
			return true
		end
	end

	return false
end

-- How far the operative list reaches from a place of it (h, v, x, y), in
-- canvas units: its top, and its lowest piece (the node, the game's bottom
-- frame hanging 114 under it, and the Create Operative and slot count the
-- layout keeps, wherever another mod has put them: CharacterGrid's Create
-- Operative ends 400 under its list).
local function list_reach(view, spec, place)
	local sg = view._ui_scenegraph
	local node = sg and sg.character_list_background
	local h = node and node.size and node.size[2] or 700
	local top = place[4] + (place[2] == "top" and 0 or place[2] == "bottom" and 1080 - h or 540 - h / 2)
	local lowest = top + h + 114

	for _, id in ipairs({
		"create_button",
		"slots_count",
	}) do
		local piece = sg and sg[id]

		if piece and piece.parent == "character_list_background" and not hides(spec, id) then
			local ph, py = piece.size and piece.size[2] or 0, piece.position and piece.position[2] or 0
			local v = piece.vertical_alignment
			local at = v == "bottom" and top + h - ph + py or v == "center" and top + (h - ph) / 2 + py or top + py

			lowest = math.max(lowest, at + ph)
		end
	end

	return top, lowest
end

-- How far a layout lifts the operative list: by its own amount (the dock's
-- 40, which takes the game's list CLEAR of its bar), and over a bar below,
-- further if another mod's list reaches lower.
local function list_lift(view, spec, place)
	local vanilla = spec and spec.vanilla or {}
	local lift = vanilla.list_y and vanilla.list_y - LIST_DEFAULT[4] or 0
	local bar = spec and spec.bar

	if bar and bar.y >= 540 and place then
		local _, lowest = list_reach(view, spec, place)

		lift = math.min(lift, bar.y - CLEAR - lowest)
	end

	return lift
end

-- The room a layout's sides have, up and down, in UI units: from the
-- tallest thing that ever stands on a side (a 700 frame, its brass hanging
-- 114 below it, the line under it, the slot count or the status, ending
-- 150 below; another mod's list of its own shape, as the layout lifts it)
-- to the brass corners' top (or a bar above) and the button hints (or a bar
-- below), CLEAR from each. The same on every screen: the interface is
-- always 1080 tall.
Layouts.room = function (name, view)
	local spec = Layouts.spec(name)
	local vanilla = spec and spec.vanilla or {}
	local top = 540 + (vanilla.list_y or LIST_DEFAULT[4]) - 350
	local bottom = top + 700 + (hides(spec, "slots_count") and 114 or 150)
	local place = view and view._strategium_home and view._strategium_home.character_list_background

	if place then
		local list_top, lowest = list_reach(view, spec, place)
		local lift = list_lift(view, spec, place)

		top, bottom = math.min(top, list_top + lift), math.max(bottom, lowest + lift)
	end

	local ceiling, floor = Layouts.CORNERS[1][4], Layouts.HINTS_TOP
	local bar = spec and spec.bar

	if bar and bar.y < 540 then
		ceiling = math.max(ceiling, bar.y + bar.h)
	elseif bar then
		floor = math.min(floor, bar.y)
	end

	return math.max(0, top - ceiling - CLEAR), math.max(0, floor - CLEAR - bottom)
end

-- How far Height moves a layout's sides, in UI units down (up below 0).
Layouts.height_y = function (name, view)
	local up, down = Layouts.room(name, view)
	local height = Layouts.height()

	if height < 0 then
		return -math.floor(up * -height / 100 + 0.5)
	end

	return math.floor(down * height / 100 + 0.5)
end

-- Where the left side's own frame stands (the people panel, Customise):
-- the game's list's place as the game defines it, raised as the layout
-- raises the list, out by Spread, up or down by Height.
Layouts.frame_place = function (view, name)
	local spec = name and Layouts.spec(name)
	local y = spec and spec.vanilla and spec.vanilla.list_y or LIST_DEFAULT[4]

	if not name then
		return LIST_DEFAULT[3], y
	end

	return LIST_DEFAULT[3] - Layouts.side_extra(view), y + Layouts.height_y(name, view)
end

-- Where the screen has them this visit, read before anything of ours moves
-- them: the game's definition, or another mod's reshaping of it
-- (CharacterGrid gives the list its own size and anchor; forcing the game's
-- numbers back on it dropped the list 166 down, Create Operative off the
-- screen). Read again whenever it isn't where we last put it: something
-- else has moved it since. A layout moves the list by its own amount from
-- there, and with the panel off both go back exactly there.
local function home(view, id, default)
	view._strategium_home = view._strategium_home or {}
	view._strategium_set = view._strategium_set or {}

	local node = view._ui_scenegraph[id]
	local position = node and node.position
	local now = {
		node and node.horizontal_alignment or default[1],
		node and node.vertical_alignment or default[2],
		position and position[1] or default[3],
		position and position[2] or default[4],
	}
	local place, set = view._strategium_home[id], view._strategium_set[id]

	if not place or set and (set[1] ~= now[1] or set[2] ~= now[2] or set[3] ~= now[3] or set[4] ~= now[4]) then
		place = now
		view._strategium_home[id] = place
	end

	return place
end

Layouts.home = home

local function put(view, id, h_align, v_align, x, y)
	view:_set_scenegraph_position(id, x, y, nil, h_align, v_align)

	view._strategium_set[id] = {
		h_align,
		v_align,
		x,
		y,
	}
end

-- Whether the layout puts one of the screen's own pieces away for good.
Layouts.puts_away = function (view, piece)
	return hides(view and view._strategium_layout and Layouts.spec(view._strategium_layout), piece)
end

-- The dock's bar spans the corners' gap on any screen: wider by both sides'
-- extra, its last divider (before Quickplay) going out with Quickplay.
Layouts.stretch = function (view, spec, extra)
	if not spec or spec.kind ~= "dock" or not view._ui_scenegraph[spec.prefix .. "bar"] then
		return
	end

	local bar, p = spec.bar, spec.prefix
	local splits = bar.splits

	view:_set_scenegraph_position(p .. "bar", bar.x - extra, bar.y)
	view:_set_scenegraph_size(p .. "bar", bar.w + 2 * extra, bar.h)

	local widget = view._widgets_by_name[p .. "bar"]
	local last = widget and widget.style["split_" .. #splits]

	if last then
		last.offset[1] = splits[#splits] + 2 * extra
	end
end

-- Where the operative list and the name and Start go for a layout, or back
-- where the screen had them (layout nil: the panel is off). Name and Start
-- under the operative (centre bottom) go wherever the operative stands. The
-- list stays where the screen has it, but for the dock's lift (more for a
-- longer list), Height and, on a wide screen, going out by Spread (the
-- game's own screen, with the panel off, keeps its pieces where they were).
Layouts.place = function (view, name)
	local spec = name and Layouts.spec(name)
	local vanilla = spec and spec.vanilla or {}
	local list = home(view, "character_list_background", LIST_DEFAULT)
	local extra = name and Layouts.side_extra(view) or 0
	local height = name and Layouts.height_y(name, view) or 0
	local selected_home = home(view, "character_selected_background", SELECTED_DEFAULT)
	local selected = vanilla.selected or (name and {
		"center",
		"bottom",
		0,
		-140,
	} or selected_home)
	local lift = name and list_lift(view, spec, list) or 0
	local list_x = list[3]

	if list[1] == "left" then
		list_x = list_x - extra
	elseif list[1] == "right" then
		list_x = list_x + extra
	end

	if name then
		local x = selected[3]

		if selected[1] == "center" then
			x = math.floor(Layouts.operative_offset(name) + 0.5)
		elseif selected[1] == "right" then
			x = x + extra
		else
			x = x - extra
		end

		selected = {
			selected[1],
			selected[2],
			x,
			selected[4],
		}
	end

	view._strategium_wide = extra

	put(view, "character_selected_background", selected[1], selected[2], selected[3], selected[4])
	put(view, "character_list_background", list[1], list[2], list_x, list[4] + lift + height)

	if view._ui_scenegraph[Layouts.WING_LEFT] then
		-- (a layout with a bar keeps its sides' ends on it: Height moves its
		-- list alone)
		local wing_y = spec and spec.bar and 0 or height

		view:_set_scenegraph_position(Layouts.WING_LEFT, -extra, wing_y)
		view:_set_scenegraph_position(Layouts.WING_RIGHT, extra, wing_y)
	end

	Layouts.stretch(view, spec, extra)

	-- The people panel decides the game's list: its style and tab, and the
	-- editor, which has the list's place while it's open.
	Layouts.show_vanilla_list(view, People.wants_vanilla_list(view))
	People.place(view)
	Editor.place(view, name)
end

-- Where the layout has the operative stand, in UI units right of the
-- screen's centre. The one panel layout leaves the right half open (its
-- middle stays put on a wide screen: the panel goes left as far as the
-- window's edge goes right); the rest keep them in the middle.
Layouts.operative_offset = function (name)
	local spec = Layouts.spec(name or Layouts.active())
	local x = spec and spec.operative_x

	return x and x - 960 or 0
end

-- The same as a share of half the window's width, for the camera (which
-- measures the view across the whole window).
Layouts.operative_across = function (name, view)
	local w = Layouts.screen_units(view)

	return Layouts.operative_offset(name) / (w / 2)
end

return Layouts
