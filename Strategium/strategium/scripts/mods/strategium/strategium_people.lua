local mod = get_mod("strategium")

--[[
	The people panel: the left side of character select, the same in every
	layout (the right side is the ship).

	  * tabs where the game shows Friends Online and Strike Team: Operatives
	    and Strike Team (One panel puts the Mourningstar between them)
	  * on Operatives, one line under the tabs: who's in your strike team and
	    where each of them is or, on your own, how many friends are online
	  * the operatives, in the Operative list option's style, every slot on
	    screen at once and no scroll bar:
	      tiles      two columns, drawn like the deck plan's rooms, on its grid
	      list       one column of slim rows
	      portraits  big portraits, four across
	    or the game's own list, scroll bar and all, which is also the list
	    another mod makes of it (CharacterGrid). Automatic, the default, is
	    that mod's list while one is on, and tiles otherwise.
	  * Create Operative and the slot count, in the bottom frame as before

	The tiles are drawn from the game's own operative entries, which the game
	goes on filling and loading portraits into: their name, class and level,
	title, class icon and portrait. Clicking one picks it the way the game's
	list does, and its arrows move it up or down the order the same way.
--]]

local UISoundEvents = require("scripts/settings/ui/ui_sound_events")
local ButtonPassTemplates = require("scripts/ui/pass_templates/button_pass_templates")

local People = {}

local Deck, Layouts, Flow, Chat, Hints, Look

People.set_deps = function (deps)
	Deck, Layouts, Flow, Chat = deps.deck, deps.layouts, deps.flow, deps.chat
	Hints, Look = deps.hints, deps.look
end

local P = "stratpeople_"
local PANEL = P .. "panel"
local ARROW = "content/ui/materials/hud/interactions/frames/arrow"
local PORTRAIT = "content/ui/materials/base/ui_portrait_frame_base"

People.PREFIX = P
People.PANEL = PANEL
People.TAB_Z = 30

-- The most cells a style has: Portraits' 4 x 3. Tiles and List hold the
-- game's ten (MainMenuViewSettings.max_num_characters).
local MAX = 12

People.MAX = MAX

-- Where the game keeps the operative list (main_menu_view_definitions):
-- left, centred, 100 in and 60 up.
local LIST_X, LIST_Y = 100, -60

-- In the panel (600x700, the operative list's own frame): its brass top
-- ends 134 down and its bottom frame starts 690 down (strategium_layouts).
local G = {
	tabs = {
		x = 24,
		y = 138,
		w = 552,
		h = 38,
		gap = 6,
		font = 15,
	},
	strip = {
		x = 24,
		y = 182,
		w = 552,
		h = 22,
		font = 14,
		slots = 3,
	},
	area = {
		x = 20,
		y = 210,
		w = 560,
		h = 476,
	},
	create = {
		w = 412,
		h = 54,
		y = 73,
		font = 22,
	},
	-- (the game's slot count line is 600 wide; its text never is, and the
	-- whole width would reach the bottom brass corner)
	slots = {
		w = 440,
		h = 30,
		y = 150,
		font = 18,
	},
	-- The Strike Team tab: four rows (you, then the others, then open
	-- slots), and under them the chat's box, the game's chat inside it
	-- (its window is the game's 500 wide, so it sits 30 in; its input field
	-- goes under the window, 45 more).
	team = {
		x = 20,
		y = 184,
		w = 560,
		row_h = 52,
		gap = 4,
		icon = 36,
		name = 16,
		sub = 13,
		where = 14,
		chat_y = 412,
		chat_h = 274,
		chat_x = 30,
		chat_top = 8,
		note = 15,
	},
}

People.G = G

-- Each style fits all ten operatives in the area. A cell's text sits right
-- of its portrait (tiles, list) or under it (portraits); the order arrows
-- show at its right edge while it's pointed at.
local STYLES = {
	tiles = {
		cols = 2,
		rows = 5,
		gap_x = 8,
		gap_y = 6,
		portrait = {
			72,
			80,
		},
		portrait_x = 8,
		text_x = 90,
		name = 18,
		name_min = 14,
		name_y = 9,
		sub = 14,
		sub_y = 35,
		title = 13,
		title_y = 57,
		watermark = 0.92,
		arrows = {
			size = 28,
			icon = 18,
			x = 2,
			y = 4,
		},
	},
	list = {
		cols = 1,
		rows = 10,
		gap_x = 0,
		gap_y = 3,
		portrait = {
			36,
			40,
		},
		portrait_x = 6,
		text_x = 52,
		name = 16,
		name_min = 13,
		name_y = 3,
		sub = 13,
		sub_y = 23,
		title_in_sub = true,
		watermark = 0.9,
		arrows = {
			size = 22,
			icon = 16,
			x = 2,
			y = 0,
		},
	},
	portraits = {
		cols = 4,
		rows = 3,
		gap_x = 8,
		gap_y = 8,
		portrait = {
			90,
			100,
		},
		portrait_y = 8,
		centred = true,
		name = 15,
		name_min = 12,
		name_y = 112,
		sub = 12,
		sub_y = 132,
		arrows = {
			size = 26,
			icon = 16,
			x = 0,
			y = 6,
			stacked = true,
		},
	},
}

for _, s in pairs(STYLES) do
	s.cap = s.cols * s.rows
end

People.STYLES = STYLES
People.STYLE_ORDER = {
	"tiles",
	"list",
	"portraits",
}

-- A style's cell size, from the area and its grid.
local function cell_size(s)
	local a = G.area

	return math.floor((a.w - (s.cols - 1) * s.gap_x) / s.cols), math.floor((a.h - (s.rows - 1) * s.gap_y) / s.rows)
end

People.cell_size = cell_size

-- The tabs, in order, for a layout: One panel has the Mourningstar too.
local TAB_ORDER = {
	"operatives",
	"mourningstar",
	"team",
}

-- ------------------------------------------------------------------ other mods

-- Mods that make their own operative list. While one is on, Automatic leaves
-- the list to it.
local LIST_MODS = {
	"CharacterGrid",
}

People.LIST_MODS = LIST_MODS

People.other_list_mod = function ()
	for _, name in ipairs(LIST_MODS) do
		local other = get_mod(name)

		if other and (type(other.is_enabled) ~= "function" or other:is_enabled()) then
			return name
		end
	end

	return nil
end

-- The option's choices name that mod while it's on ("CharacterGrid's
-- list"). DMF localizes the choices in place once, at load, in the table
-- strategium_data hands it; this runs after every mod has loaded.
People.name_options = function ()
	local options = mod.strategium_operative_options
	local other = People.other_list_mod()

	if type(options) ~= "table" or not other then
		return false
	end

	for _, option in ipairs(options) do
		if option.value == "auto" then
			option.text = mod:localize("operatives_auto_other", other)
		elseif option.value == "game" then
			option.text = mod:localize("operatives_game_other", other)
		end
	end

	return true
end

-- The style on screen: the option's, or for Automatic, the other mod's list
-- (the game's list as it reshapes it) while one is on, tiles otherwise. With
-- more operatives than the style has room for (should the game ever allow
-- more than ten), the game's list, so no one is ever hidden.
People.style = function (view)
	local chosen = mod:get("operative_list")

	if not (STYLES[chosen] or chosen == "game") then
		chosen = People.other_list_mod() and "game" or "tiles"
	end

	local s = STYLES[chosen]
	local count = view and #(view._character_list_widgets or {}) or 0

	if s and count > s.cap then
		return "game"
	end

	return chosen
end

-- ------------------------------------------------------------------ definitions

local function node(parent, x, y, w, h, z, h_align, v_align)
	return {
		horizontal_alignment = h_align or "left",
		vertical_alignment = v_align or "top",
		parent = parent,
		size = {
			w,
			h,
		},
		position = {
			x,
			y,
			z or 3,
		},
	}
end

-- The class icon again, large and faint, cut off by the cell's right edge
-- (as the deck plan's rooms show theirs).
local function watermark_pass(H, s, h)
	local size = math.floor(h * s.watermark)
	local shown = math.floor(size * 0.6)
	local rest = H.C("terminal_icon", 16)

	return {
		pass_type = "texture_uv",
		style_id = "watermark",
		value_id = "icon",
		style = {
			horizontal_alignment = "right",
			vertical_alignment = "center",
			size = {
				shown,
				size,
			},
			uvs = {
				{
					0,
					0,
				},
				{
					shown / size,
					1,
				},
			},
			offset = {
				0,
				0,
				3,
			},
			color = table.clone(rest),
			rest_color = rest,
			hover_color = H.C("terminal_icon", 32),
		},
		visibility_function = function (content)
			return content.icon ~= nil
		end,
		change_function = H.tile_color("edge", 30),
	}
end

-- The order arrows: the game's own arrow, up (earlier) and down (later),
-- shown while the cell is pointed at with the mouse, as the game's list
-- shows them.
local function arrow_passes(H, s)
	local a = s.arrows
	local passes = {}

	for _, dir in ipairs({
		"up",
		"down",
	}) do
		local bottom = dir == "down" and not a.stacked
		local y = dir == "up" and a.y or a.stacked and a.y + a.size or -a.y
		local inset = (a.size - a.icon) / 2

		passes[#passes + 1] = {
			content_id = "hotspot_" .. dir,
			pass_type = "hotspot",
			style_id = "hotspot_" .. dir,
			content = {
				on_hover_sound = UISoundEvents.default_mouse_hover,
			},
			style = {
				horizontal_alignment = "right",
				vertical_alignment = bottom and "bottom" or "top",
				size = {
					a.size,
					a.size,
				},
				offset = {
					-a.x,
					y,
					12,
				},
			},
		}
		passes[#passes + 1] = {
			pass_type = "rotated_texture",
			style_id = "arrow_" .. dir,
			value = ARROW,
			style = {
				horizontal_alignment = "right",
				vertical_alignment = bottom and "bottom" or "top",
				size = {
					a.icon,
					a.icon,
				},
				pivot = {
					a.icon / 2,
					a.icon / 2,
				},
				angle = dir == "up" and -math.pi or 0,
				offset = {
					-a.x - inset,
					y + (bottom and -inset or inset),
					13,
				},
				color = H.C("terminal_corner_hover"),
				default_color = H.C("terminal_corner_hover"),
				hover_color = H.C("terminal_text_header_selected"),
			},
			visibility_function = function (content)
				return content.arrows_on == true and content["can_" .. dir] == true
			end,
			change_function = function (content, style)
				local hotspot = content["hotspot_" .. dir]

				H.color_copy(hotspot and hotspot.is_hover and style.hover_color or style.default_color, style.color)
			end,
		}
	end

	return passes
end

-- One operative: the deck plan's tile art, the class watermark, the
-- portrait (its material and values are the game's entry's own, handed
-- over every frame), the name, class and level, and title.
local function cell_passes(H, s, w, h)
	local C = H.C
	local passes = {
		{
			content_id = "hotspot",
			pass_type = "hotspot",
			content = {
				on_hover_sound = UISoundEvents.default_mouse_hover,
			},
		},
	}

	for _, pass in ipairs(Layouts.tile_art_passes(H)) do
		passes[#passes + 1] = pass
	end

	-- (a portrait card is all portrait: no watermark behind it)
	if s.watermark then
		passes[#passes + 1] = watermark_pass(H, s, h)
	end

	local pw, ph = s.portrait[1], s.portrait[2]
	local px = s.centred and math.floor((w - pw) / 2) or s.portrait_x
	local py = s.centred and s.portrait_y or math.floor((h - ph) / 2)

	passes[#passes + 1] = {
		pass_type = "texture",
		style_id = "portrait",
		value_id = "portrait",
		value = PORTRAIT,
		style = {
			theme_exempt = true,
			size = {
				pw,
				ph,
			},
			offset = {
				px,
				py,
				6,
			},
			material_values = {},
		},
		visibility_function = function (content)
			return content.portrait ~= nil
		end,
	}

	local text_x = s.centred and 6 or s.text_x
	local text_w = s.centred and w - 12 or w - s.text_x - s.arrows.size - s.arrows.x
	local align = s.centred and "center" or "left"

	passes[#passes + 1] = {
		pass_type = "text",
		style_id = "name",
		value_id = "name",
		value = "",
		style = H.text_style(s.name, C("terminal_text_header"), align, "top", {
			text_x,
			s.name_y,
			7,
		}, {
			size = {
				text_w,
				s.name + 8,
			},
			rest_color = C("terminal_text_header"),
			hover_color = C("terminal_text_header_selected"),
			focused_color = C("terminal_text_header_selected"),
		}),
		change_function = H.state_color,
	}
	passes[#passes + 1] = {
		pass_type = "text",
		style_id = "sub",
		value_id = "sub",
		value = "",
		style = H.text_style(s.sub, C("terminal_text_body"), align, "top", {
			text_x,
			s.sub_y,
			7,
		}, {
			size = {
				text_w,
				s.sub + 8,
			},
		}),
	}

	if s.title then
		passes[#passes + 1] = {
			pass_type = "text",
			style_id = "title",
			value_id = "title",
			value = "",
			style = H.text_style(s.title, H.GOLD_TEXT, align, "top", {
				text_x,
				s.title_y,
				7,
			}, {
				size = {
					text_w,
					s.title + 8,
				},
			}),
			change_function = H.paint("text"),
		}
	end

	for _, pass in ipairs(arrow_passes(H, s)) do
		passes[#passes + 1] = pass
	end

	return passes, text_w
end

-- The line under the tabs: up to three people, a name and where they are.
local function strip_passes(H)
	local st = G.strip
	local passes = {}

	for i = 1, st.slots do
		passes[#passes + 1] = {
			pass_type = "text",
			style_id = "name_" .. i,
			value_id = "name_" .. i,
			value = "",
			style = H.text_style(st.font, H.C("terminal_text_header"), "left", "center", {
				0,
				0,
				3,
			}, {
				size = {
					0,
					st.h,
				},
			}),
		}
		passes[#passes + 1] = {
			pass_type = "text",
			style_id = "where_" .. i,
			value_id = "where_" .. i,
			value = "",
			style = H.text_style(st.font, H.C("terminal_text_body"), "left", "center", {
				0,
				0,
				3,
			}, {
				size = {
					0,
					st.h,
				},
			}),
			-- here with you on character select: in the accent
			change_function = function (content, style)
				if content["here_" .. i] then
					H.paint("text")(content, style)
				else
					H.color_copy(style.default_color, style.text_color)
				end
			end,
		}
	end

	return passes
end

-- A tab: the game's terminal button, and a count of new messages at its
-- right end (the Strike Team tab, while it's shut).
local function tab_definition(H, node, font)
	local UIWidget = require("scripts/managers/ui/ui_widget")
	local passes = table.clone(ButtonPassTemplates.terminal_button)

	passes[#passes + 1] = {
		pass_type = "text",
		style_id = "badge",
		value_id = "badge",
		value = "",
		style = H.text_style(font, H.GOLD_TEXT, "right", "center", {
			-10,
			0,
			10,
		}),
		visibility_function = function (content)
			return (content.badge or "") ~= ""
		end,
		change_function = H.paint("text"),
	}

	return UIWidget.create_definition(passes, node, {
		original_text = "",
	}, nil, {
		text = {
			font_size = font,
		},
	})
end

-- A row of the strike team: the deck plan's tile art, the class icon (a
-- plus on an open slot), the player's name, their operative, and where
-- they are at the right.
local function member_passes(H)
	local t = G.team
	local C = H.C
	local icon_x = 10
	local text_x = icon_x + t.icon + 12
	local where_w = 140
	local passes = {
		{
			content_id = "hotspot",
			pass_type = "hotspot",
			content = {
				on_hover_sound = UISoundEvents.default_mouse_hover,
				on_pressed_sound = UISoundEvents.default_click,
			},
		},
	}

	for _, pass in ipairs(Layouts.tile_art_passes(H)) do
		passes[#passes + 1] = pass
	end

	passes[#passes + 1] = {
		pass_type = "texture",
		style_id = "icon",
		value_id = "icon",
		style = {
			vertical_alignment = "center",
			size = {
				t.icon,
				t.icon,
			},
			offset = {
				icon_x,
				0,
				6,
			},
			color = C("terminal_icon"),
			rest_color = C("terminal_icon", 225),
			hover_color = C("terminal_text_header_selected"),
		},
		visibility_function = function (content)
			return content.icon ~= nil and not content.open
		end,
		change_function = H.tile_color("edge"),
	}
	passes[#passes + 1] = {
		pass_type = "text",
		style_id = "plus",
		value = "+",
		style = H.text_style(30, C("terminal_text_body", 170), "center", "center", {
			icon_x,
			0,
			6,
		}, {
			size = {
				t.icon,
				t.row_h,
			},
		}),
		visibility_function = function (content)
			return content.open == true
		end,
	}
	passes[#passes + 1] = {
		pass_type = "text",
		style_id = "name",
		value_id = "name",
		value = "",
		style = H.text_style(t.name, C("terminal_text_header"), "left", "top", {
			text_x,
			7,
			7,
		}, {
			size = {
				t.w - text_x - where_w - 14,
				t.name + 8,
			},
			rest_color = C("terminal_text_header"),
			hover_color = C("terminal_text_header_selected"),
			open_color = C("terminal_text_body"),
		}),
		change_function = function (content, style)
			if content.open then
				H.color_copy(style.open_color, style.text_color)
			else
				H.state_color(content, style)
			end
		end,
	}
	passes[#passes + 1] = {
		pass_type = "text",
		style_id = "sub",
		value_id = "sub",
		value = "",
		style = H.text_style(t.sub, C("terminal_text_body"), "left", "top", {
			text_x,
			28,
			7,
		}, {
			size = {
				t.w - text_x - where_w - 14,
				t.sub + 8,
			},
		}),
	}
	passes[#passes + 1] = {
		pass_type = "text",
		style_id = "where",
		value_id = "where",
		value = "",
		style = H.text_style(t.where, C("terminal_text_body"), "right", "center", {
			-14,
			0,
			7,
		}, {
			horizontal_alignment = "right",
			size = {
				where_w,
				t.row_h,
			},
		}),
		change_function = function (content, style)
			if content.here then
				H.paint("text")(content, style)
			else
				H.color_copy(style.default_color, style.text_color)
			end
		end,
	}

	return passes, t.w - text_x - where_w - 14
end

-- The chat's box: a terminal box, and a line for when there's no chat in it.
local function chatbox_passes(H)
	local t = G.team
	local passes = Layouts.box_passes(H, 235)

	passes[#passes + 1] = {
		pass_type = "text",
		style_id = "note",
		value_id = "note",
		value = "",
		style = H.text_style(t.note, H.C("terminal_text_body"), "center", "center", {
			30,
			0,
			4,
		}, {
			size = {
				t.w - 60,
				t.chat_h,
			},
		}),
	}

	return passes
end

People.add_definitions = function (scenegraph, widgets)
	local H = Deck.H
	local UIWidget = require("scripts/managers/ui/ui_widget")

	-- On the canvas, as the game's list is: where the list goes, the panel
	-- goes (placed every frame, People.place).
	scenegraph[PANEL] = node("canvas", LIST_X, LIST_Y, 600, 700, 1, "left", "center")
	widgets[P .. "background"] = UIWidget.create_definition(Layouts.panel_background_passes(H), PANEL)

	-- The big panels' shade (Panels: Smoked) under the game's list, or another
	-- mod's: on the list's own node, over its material (People.update keeps
	-- it on the list's background, which another mod may resize).
	scenegraph[P .. "list_smoke"] = node("character_list_background", 0, 0, 600, 700, 0)
	widgets[P .. "list_smoke"] = UIWidget.create_definition({
		Layouts.shade_pass({
			horizontal_alignment = "center",
			vertical_alignment = "top",
			size = {
				600,
				580,
			},
			size_addition = {
				10,
				30,
			},
			offset = {
				0,
				112,
				0,
			},
		}),
	}, P .. "list_smoke")

	local tb = G.tabs
	local tab_w = math.floor((tb.w - tb.gap) / 2)

	-- The tabs: over the list's brass top (6 up) and the list, and under a
	-- view opened on top of character select (the full Strategium lets it
	-- show through): each view draws 50 layers above the one under it
	-- (UIViewHandler.LAYERS_PER_VIEW), so anything here 50 or more up
	-- draws over it.
	for i, id in ipairs(TAB_ORDER) do
		local tab = P .. "tab_" .. id

		scenegraph[tab] = node(PANEL, tb.x + (math.min(i, 2) - 1) * (tab_w + tb.gap), tb.y, tab_w, tb.h, People.TAB_Z)
		widgets[tab] = tab_definition(H, tab, tb.font)
	end

	local st = G.strip

	scenegraph[P .. "strip"] = node(PANEL, st.x, st.y, st.w, st.h, 4)
	widgets[P .. "strip"] = UIWidget.create_definition(strip_passes(H), P .. "strip")

	local a = G.area

	scenegraph[P .. "area"] = node(PANEL, a.x, a.y, a.w, a.h, 2)
	widgets[P .. "area"] = UIWidget.create_definition(H.map_passes(a.w, a.h, 28), P .. "area")

	for _, id in ipairs(People.STYLE_ORDER) do
		local s = STYLES[id]
		local w, h = cell_size(s)
		local passes, text_w = cell_passes(H, s, w, h)

		s.text_w = text_w

		for i = 1, s.cap do
			local col = (i - 1) % s.cols
			local row = math.floor((i - 1) / s.cols)
			local cell = P .. id .. "_" .. i

			scenegraph[cell] = node(P .. "area", col * (w + s.gap_x), row * (h + s.gap_y), w, h, 2)
			widgets[cell] = UIWidget.create_definition(passes, cell)
		end
	end

	-- the Strike Team tab: its rows, the chat's box
	local t = G.team
	local member, name_w = member_passes(H)

	t.name_w = name_w

	for i = 1, 4 do
		local row = P .. "member_" .. i

		scenegraph[row] = node(PANEL, t.x, t.y + (i - 1) * (t.row_h + t.gap), t.w, t.row_h, 2)
		widgets[row] = UIWidget.create_definition(member, row)
	end

	scenegraph[P .. "chatbox"] = node(PANEL, t.x, t.chat_y, t.w, t.chat_h, 2)
	widgets[P .. "chatbox"] = UIWidget.create_definition(chatbox_passes(H), P .. "chatbox")

	-- the bottom frame: Create Operative and the slot count (Operatives),
	-- Social and the friends online (Strike Team)
	local cr, sl = G.create, G.slots

	for _, id in ipairs({
		"create",
		"social",
	}) do
		scenegraph[P .. id] = node(PANEL, 0, cr.y, cr.w, cr.h, 2, "center", "bottom")
		widgets[P .. id] = H.button_definition(P .. id, cr.font)
	end

	for _, id in ipairs({
		"slots",
		"friends",
	}) do
		scenegraph[P .. id] = node(PANEL, 0, sl.y, sl.w, sl.h, 2, "center", "bottom")
		widgets[P .. id] = UIWidget.create_definition({
			{
				pass_type = "text",
				style_id = "text",
				value_id = "text",
				value = "",
				style = H.text_style(sl.font, H.C("terminal_text_body"), "center", "center", {
					0,
					0,
					3,
				}),
			},
		}, P .. id)
	end
end

-- ------------------------------------------------------------------ state

local function enabled()
	return mod:is_enabled() and mod:get("show_panel")
end

local function state(view)
	local s = view._strategium_people

	if not s then
		s = {
			tab = nil,
			fit = {},
		}
		view._strategium_people = s
	end

	return s
end

People.on_enter = function (view)
	view._strategium_people = nil

	state(view)
end

-- Leaving character select: the chat goes back to the game.
People.on_exit = function (view)
	view._strategium_people = nil

	Chat.hand_back()
	Chat.set_counting(false)
end

-- Is the panel ours this visit: the Strategium on, a layout up.
People.active = function (view)
	return enabled() and view._strategium_layout ~= nil
end

-- On screen right now: not under the ESC menu, not while Customise has the
-- list's place.
People.shown = function (view)
	return People.active(view) and not view._is_main_menu_open and not view._strategium_editing
end

People.tabs = function (view)
	local tabs = {}
	local one_panel = view._strategium_layout == "onepanel"

	for _, id in ipairs(TAB_ORDER) do
		if id ~= "mourningstar" or one_panel then
			tabs[#tabs + 1] = id
		end
	end

	return tabs
end

-- The open tab. One panel opens on the tab it was left on; the rest open on
-- the operatives.
People.tab = function (view)
	local s = state(view)
	local tabs = People.tabs(view)
	local wanted = s.tab

	if not wanted then
		wanted = view._strategium_layout == "onepanel" and (mod:get("panel_tab") == "operatives" and "operatives" or "mourningstar") or "operatives"
	end

	for _, id in ipairs(tabs) do
		if id == wanted then
			return id
		end
	end

	return "operatives"
end

People.set_tab = function (view, id)
	for _, other in ipairs(People.tabs(view)) do
		if other == id then
			state(view).tab = id

			if view._strategium_layout == "onepanel" and id ~= "team" then
				mod:set("panel_tab", id)
			end

			return true
		end
	end

	return false
end

-- The next tab along (dir 1) or back (dir -1), wrapping.
People.step_tab = function (view, dir)
	local tabs = People.tabs(view)
	local at = 1

	for i, id in ipairs(tabs) do
		if id == People.tab(view) then
			at = i
		end
	end

	return People.set_tab(view, tabs[(at - 1 + dir) % #tabs + 1])
end

-- Whether the game's own list is on screen: only on Operatives with the
-- game's list (or another mod's) chosen, or with the Strategium off.
People.wants_vanilla_list = function (view)
	if not People.active(view) then
		return true
	elseif view._strategium_editing then
		return false
	end

	return People.tab(view) == "operatives" and People.style(view) == "game"
end

-- ------------------------------------------------------------------ the strike team

-- Where a teammate is, from their presence (PresenceSettings' activities).
local WHERE = {
	main_menu = "where_here",
	hub = "where_hub",
	training_grounds = "where_psykhanium",
	mission = "where_mission",
	end_of_round = "where_mission_over",
	matchmaking = "where_searching",
	loading = "where_loading",
	cinematic = "where_cutscene",
	onboarding = "where_prologue",
	splash_screen = "where_title",
	title_screen = "where_title",
}

People.WHERE = WHERE

-- The others in your strike team: { name, where } each, in party order.
People.teammates = function ()
	local party = Managers.party_immaterium
	local list = {}

	if not party then
		return list
	end

	local ok, members = pcall(party.other_members, party)

	if not ok or type(members) ~= "table" then
		return list
	end

	for _, member in ipairs(members) do
		local presence_ok, presence = pcall(member.presence, member)
		local name

		if presence_ok and presence then
			local name_ok, value = pcall(presence.platform_persona_name_or_account_name, presence)

			name = name_ok and value or nil
		end

		if not name or name == "" then
			local character_ok, value = pcall(member.name, member)

			name = character_ok and value or nil
		end

		local where_ok, activity = pcall(member.presence_name, member)
		local key = where_ok and WHERE[activity]
		local profile_ok, profile = pcall(member.profile, member)

		list[#list + 1] = {
			name = name and name ~= "" and name or mod:localize("people_someone"),
			where = key and mod:localize(key) or "",
			here = where_ok and activity == "main_menu",
			profile = profile_ok and type(profile) == "table" and profile or nil,
		}
	end

	return list
end

-- An operative, as the strike team shows them: name, class and level.
People.operative_line = function (profile)
	if type(profile) ~= "table" then
		return ""
	end

	local archetype = profile.archetype
	local class_ok, class = pcall(Localize, archetype and archetype.archetype_name or "")

	if not class_ok or type(class) ~= "string" then
		class = ""
	end

	return mod:localize("people_operative", profile.name or "", class, tostring(profile.current_level or ""))
end

local function class_icon(profile)
	local archetype = type(profile) == "table" and profile.archetype

	return archetype and archetype.archetype_icon_large or nil
end

-- Whether Enter is the chat's on character select: a strike team, the chat
-- on, and the screen yours (no menu over it).
People.chat_takes_enter = function (view)
	return People.shown(view) and view._is_main_menu_on_top ~= false and Chat.enabled() and #People.teammates() > 0
end

-- How many are in your strike team, you included.
People.team_size = function ()
	return 1 + #People.teammates()
end

-- ------------------------------------------------------------------ placing

-- Where the panel goes: the game's list's own place (raised as the layout
-- raises the list, out by Spread on a wide screen, up or down by Height);
-- with the game's list (or another mod's) on Operatives, exactly over that
-- list, whatever size and place it has, so the tabs sit on its counts row.
People.place = function (view)
	local sg = view._ui_scenegraph
	local name = view._strategium_layout
	local spec = name and Layouts.spec(name)
	local x, y = Layouts.frame_place(view, name)
	local h_align, v_align, w, h = "left", "center", 600, 700
	local list = sg and sg.character_list_background

	if list and People.style(view) == "game" and People.tab(view) == "operatives" and spec and spec.kind ~= "cells" then
		h_align, v_align = list.horizontal_alignment or h_align, list.vertical_alignment or v_align
		x, y = list.position and list.position[1] or x, list.position and list.position[2] or y
		w, h = list.size and list.size[1] or w, list.size and list.size[2] or h
	end

	local key = table.concat({
		h_align,
		v_align,
		x,
		y,
		w,
		h,
	}, "|")
	local s = state(view)

	if key ~= s.place_key and sg and sg[PANEL] then
		s.place_key = key

		view:_set_scenegraph_position(PANEL, x, y, nil, h_align, v_align)
		view:_set_scenegraph_size(PANEL, w, h)
	end
end

-- The tabs share the row evenly: two, or three on One panel.
local function place_tabs(view, tabs)
	local s = state(view)

	if s.tab_count == #tabs then
		return
	end

	s.tab_count = #tabs

	local tb = G.tabs
	local tab_w = math.floor((tb.w - (#tabs - 1) * tb.gap) / #tabs)

	for i, id in ipairs(tabs) do
		local tab = P .. "tab_" .. id

		view:_set_scenegraph_position(tab, tb.x + (i - 1) * (tab_w + tb.gap), tb.y)
		view:_set_scenegraph_size(tab, tab_w, tb.h)
	end
end

-- ------------------------------------------------------------------ every frame

local function hide(widget)
	if widget then
		local content = widget.content

		content.visible = false

		for _, id in ipairs({
			"hotspot",
			"hotspot_up",
			"hotspot_down",
		}) do
			if content[id] then
				content[id].is_hover = false
			end
		end
	end
end

-- Text without the game's {#...} markup (another mod may colour the class
-- line), to measure, and to cut when it has to be cut.
local function plain(text)
	return (string.gsub(text or "", "{#[^}]*}", ""))
end

-- The largest size from max down to min at which the text fits; failing
-- that, the text cut short at min.
local function fit(view, text, max_size, min_size, max_w)
	local s = state(view)
	local key = text .. "|" .. max_size .. "|" .. min_size .. "|" .. max_w
	local hit = s.fit[key]

	if hit then
		return hit[1], hit[2]
	end

	local renderer = view._ui_renderer
	local bare = plain(text)
	local result

	for size = max_size, min_size, -1 do
		if Deck.text_width(renderer, bare, size) <= max_w then
			result = {
				text,
				size,
			}

			break
		end
	end

	result = result or {
		Deck.ellipsize(renderer, bare, min_size, max_w),
		min_size,
	}
	s.fit[key] = result

	return result[1], result[2]
end

local function trim(text)
	return (string.gsub(text or "", "^%s+", ""):gsub("%s+$", ""))
end

-- ------------------------------------------------------------------ god rolls

-- How small an operative's god roll line may get before it says less.
local GOD_MIN = 10

-- An operative's god roll curios (strategium_hints) as their line: "+3
-- Stamina at Melk's", or each stat for more than one ("+21% Health · +17%
-- Toughness"); then what it says where that won't fit ("+3 Stamina curio",
-- "2 god roll curios").
local function god_texts(rolls)
	if #rolls == 1 then
		local stat = Hints.stat_text(rolls[1], true)
		local at = rolls[1].shop == "armoury" and "people_god_roll_armoury" or "people_god_roll_melk"

		return {
			mod:localize(at, stat),
			mod:localize("hint_god_roll_short", stat),
		}
	end

	local stats = {}

	for i, roll in ipairs(rolls) do
		stats[i] = Hints.stat_text(roll, true)
	end

	return {
		table.concat(stats, " · "),
		mod:localize("hint_god_rolls_short", #rolls),
	}
end

-- In the bright accent (the deck's god roll lines are too).
local function accented(text)
	local c = Look.accent.edge

	return string.format("{#color(%d,%d,%d)}%s{#reset()}", c[2], c[3], c[4], text)
end

-- The first of the texts (as make puts it) that fits, from max down to min;
-- the last one cut short if none does.
local function fit_first(view, texts, make, max_size, min_size, max_w)
	local fitted, size

	for _, text in ipairs(texts) do
		local full = make(text)

		fitted, size = fit(view, full, max_size, min_size, max_w)

		if fitted == full then
			break
		end
	end

	return fitted, size
end

People.move = function (view, index, dir)
	local count = #(view._character_list_widgets or {})

	if Flow.is_busy() or not index then
		return false
	end

	if dir < 0 and index > 1 and type(view._move_character_up_on_list) == "function" then
		view:_move_character_up_on_list(index)

		return true
	elseif dir > 0 and index < count and type(view._move_character_down_on_list) == "function" then
		view:_move_character_down_on_list(index)

		return true
	end

	return false
end

People.select = function (view, index)
	if Flow.is_busy() or not index or index == view._selected_character_list_index then
		return false
	end

	local entry = (view._character_list_widgets or {})[index]

	if not (entry and entry.content and entry.content.profile) then
		return false
	end

	view:on_character_widget_selected(index)

	return true
end

local function wire(view, widget)
	local content = widget.content

	if content.people_wired then
		return
	end

	content.people_wired = true
	content.hotspot.pressed_callback = function ()
		-- an arrow's click is the arrow's alone (both are under the mouse)
		if content.hotspot_up.is_hover or content.hotspot_down.is_hover then
			return
		end

		People.select(view, content.index)
	end
	content.hotspot_up.pressed_callback = function ()
		People.move(view, content.index, -1)
	end
	content.hotspot_down.pressed_callback = function ()
		People.move(view, content.index, 1)
	end
end

local EMPTY_VALUES = {}

--[[
	A tile shows the game's own portrait: it shares the material values of
	that operative's entry in the game's list, render target and all. A GUI
	material keeps the last render target set on it until it's made again,
	though. When the game rebuilds its list (after the Inventory or the
	Barber, or an operative made or deleted), its new entries wait for new
	portraits and the old portraits' atlas is freed a second later; the
	game's new entries come with new materials, but a tile's would still
	hold the freed atlas, and drawing that crashes the game ("invalid index
	4294967295"). So when the values or their render target change, the
	tile's portrait gets a new material too.
--]]
local function share_portrait(widget, values)
	local content = widget.content

	if content.portrait_values ~= values or content.portrait_target ~= values.texture_icon then
		content.portrait_values = values
		content.portrait_target = values.texture_icon

		-- (made again on its next draw, as for a new material name:
		-- UIPasses' get_pass_material)
		for _, pass in ipairs(widget.passes or {}) do
			if pass.style_id == "portrait" and pass.data then
				pass.data.material_value = nil
			end
		end
	end

	widget.style.portrait.material_values = values
end

-- The chosen style's cells, from the game's entries; the other styles' hidden.
local function update_cells(view, shown_style)
	local entries = view._character_list_widgets or {}
	local count = #entries
	local selected = view._selected_character_list_index
	local cursor = view._using_cursor_navigation ~= false
	local busy = Flow.is_busy()

	for _, id in ipairs(People.STYLE_ORDER) do
		local s = STYLES[id]

		for i = 1, s.cap do
			local widget = view._widgets_by_name[P .. id .. "_" .. i]
			local entry = entries[i]
			local game = entry and entry.content

			if widget then
				if id ~= shown_style or not (game and game.profile) then
					hide(widget)
				else
					local content = widget.content
					local hotspot = content.hotspot

					wire(view, widget)

					content.visible = true
					content.index = i
					content.portrait = game.character_portrait

					local portrait_style = entry.style and entry.style.character_portrait

					share_portrait(widget, portrait_style and portrait_style.material_values or EMPTY_VALUES)
					content.icon = game.archetype_icon

					local name, name_size = fit(view, game.character_name or "", s.name, s.name_min, s.text_w)

					content.name = name
					widget.style.name.font_size = name_size

					local class = trim(game.character_archetype_title)
					local title = trim(game.character_title)
					local rolls = Hints.god_rolls(game.profile.character_id)
					local sub_size, title_size = s.sub, s.title

					-- A god roll curio in their shops says so where their
					-- title goes (it steps aside), or instead of their class
					-- under a portrait (the one line there).
					if #rolls > 0 then
						local texts = god_texts(rolls)

						if s.title then
							content.title, title_size = fit_first(view, texts, accented, s.title, GOD_MIN, s.text_w)
							content.sub = (fit(view, class, s.sub, s.sub, s.text_w))
						elseif s.title_in_sub then
							content.sub = (fit_first(view, texts, function (text)
								return mod:localize("people_class_title", class, accented(text))
							end, s.sub, s.sub, s.text_w))
						else
							content.sub, sub_size = fit_first(view, texts, accented, s.sub, GOD_MIN, s.text_w)
						end
					else
						if s.title_in_sub and title ~= "" then
							class = mod:localize("people_class_title", class, title)
						end

						content.sub = (fit(view, class, s.sub, s.sub, s.text_w))

						if s.title then
							content.title = title ~= "" and (fit(view, title, s.title, s.title, s.text_w)) or ""
						end
					end

					widget.style.sub.font_size = sub_size

					if s.title then
						widget.style.title.font_size = title_size
					end

					hotspot.is_selected = i == selected
					hotspot.disabled = busy

					local pointed = hotspot.is_hover or content.hotspot_up.is_hover or content.hotspot_down.is_hover

					content.can_up = i > 1
					content.can_down = i < count
					content.arrows_on = cursor and pointed and not busy
					content.hotspot_up.disabled = busy or not cursor or i <= 1
					content.hotspot_down.disabled = busy or not cursor or i >= count
				end
			end
		end
	end
end

local STRIP_GAP, STRIP_SEP = 8, 28

-- How wide each name may be on the line: every place whole, the names share
-- what's left, the short ones whole and the rest evenly.
local function name_budgets(renderer, slots, font, width)
	local n = #slots
	local name_w, budget, settled = {}, {}, {}
	local room = width

	for i, slot in ipairs(slots) do
		name_w[i] = math.ceil(Deck.text_width(renderer, slot[1], font))
		room = room - (slot[2] ~= "" and math.ceil(Deck.text_width(renderer, slot[2], font)) + STRIP_GAP or 0) - (i > 1 and STRIP_SEP or 0)
	end

	local open = n
	local changed = true

	while changed and open > 0 do
		changed = false

		local share = math.floor(room / open)

		for i = 1, n do
			if not settled[i] and name_w[i] <= share then
				settled[i] = true
				budget[i] = name_w[i]
				room = room - name_w[i]
				open = open - 1
				changed = true
			end
		end
	end

	for i = 1, n do
		budget[i] = budget[i] or math.max(math.floor(room / math.max(open, 1)), 0)
	end

	return budget
end

People.name_budgets = name_budgets

-- The line under the tabs: your strike team and where each is, or, on your
-- own, how many friends are online (the count the game keeps fetching).
local function update_strip(view, widget)
	local st = G.strip
	local mates = People.teammates()
	local slots = {}

	if #mates > 0 then
		for i = 1, math.min(#mates, st.slots) do
			slots[i] = {
				mates[i].name,
				mates[i].where,
				mates[i].here,
			}
		end
	else
		local friends = view._widgets_by_name.friends_online
		local count = friends and friends.content.count

		slots[1] = {
			mod:localize("people_friends_online"),
			count and tostring(count) or "",
		}
	end

	local renderer = view._ui_renderer
	local content, style = widget.content, widget.style
	local budget = name_budgets(renderer, slots, st.font, st.w)
	local x = 0

	for i = 1, st.slots do
		local slot = slots[i]
		local name_style, where_style = style["name_" .. i], style["where_" .. i]

		if slot then
			local where = slot[2]
			local where_w = where ~= "" and math.ceil(Deck.text_width(renderer, where, st.font)) or 0
			local gap = where ~= "" and STRIP_GAP or 0
			local name = Deck.ellipsize(renderer, slot[1], st.font, budget[i])
			local name_w = math.ceil(Deck.text_width(renderer, name, st.font))

			content["name_" .. i] = name
			content["where_" .. i] = where
			content["here_" .. i] = slot[3] == true
			name_style.offset[1] = x
			name_style.size[1] = name_w + 2
			where_style.offset[1] = x + name_w + gap
			where_style.size[1] = where_w + 2
			x = x + name_w + gap + where_w + STRIP_SEP
		else
			content["name_" .. i] = ""
			content["where_" .. i] = ""
			content["here_" .. i] = false
		end
	end
end

-- The Strike Team tab: you, the others, open slots (a click on any row
-- opens Social, where invites are), and the chat's box: the game's chat in
-- it while you have a strike team, else a line saying why it's empty.
local function update_team(view, on, mates)
	local by_name = view._widgets_by_name
	local t = G.team
	local rows = {}

	if on then
		local you = view._selected_profile

		rows[1] = {
			name = mod:localize("people_you"),
			sub = People.operative_line(you),
			icon = class_icon(you),
			where = mod:localize("where_here"),
			here = true,
		}

		for _, mate in ipairs(mates) do
			rows[#rows + 1] = {
				name = mate.name,
				sub = People.operative_line(mate.profile),
				icon = class_icon(mate.profile),
				where = mate.where,
				here = mate.here,
			}
		end
	end

	for i = 1, 4 do
		local widget = by_name[P .. "member_" .. i]

		if widget then
			if not on then
				hide(widget)
			else
				local content = widget.content
				local row = rows[i]

				content.visible = true

				if not content.people_wired then
					content.people_wired = true
					content.hotspot.pressed_callback = function ()
						People.open_social()
					end
				end

				content.open = row == nil
				content.name = row and (fit(view, row.name, t.name, t.name - 3, t.name_w)) or mod:localize("people_open_slot")
				content.sub = row and (fit(view, row.sub, t.sub, t.sub, t.name_w)) or mod:localize("people_invite")
				content.icon = row and row.icon or nil
				content.where = row and row.where or ""
				content.here = row and row.here or false
			end
		end
	end

	local box = by_name[P .. "chatbox"]

	if not on then
		hide(box)
	else
		box.content.visible = true

		if not Chat.enabled() then
			box.content.note = mod:localize("people_chat_off")
		elseif #mates == 0 then
			box.content.note = mod:localize("people_chat_solo")
		else
			box.content.note = ""
		end
	end
end

-- The game's chat: in the box while it's wanted there, else given back.
local function place_chat(view, wanted)
	if not wanted then
		Chat.hand_back()

		return
	end

	local t = G.team
	local sg = view._ui_scenegraph
	local box = sg and sg[P .. "chatbox"]
	local at = box and box.world_position
	local screen = sg and sg.screen and sg.screen.world_position

	if not at then
		Chat.hand_back()

		return
	end

	local ox, oy = screen and screen[1] or 0, screen and screen[2] or 0

	Chat.show_at(at[1] - ox + t.chat_x, at[2] - oy + t.chat_top, t.chat_h - t.chat_top * 2)
end

People.open_social = function ()
	local ui = Managers.ui

	if ui and not ui:view_active("social_menu_view") then
		ui:open_view("social_menu_view")

		return true
	end

	return false
end

local function update_tabs(view, tabs, open, mates, unread)
	local by_name = view._widgets_by_name

	place_tabs(view, tabs)

	for _, id in ipairs(TAB_ORDER) do
		local tab = by_name[P .. "tab_" .. id]

		if tab then
			local listed = false

			for _, other in ipairs(tabs) do
				listed = listed or other == id
			end

			if not listed then
				hide(tab)
			else
				local content = tab.content

				content.visible = true
				content.hotspot.is_selected = id == open

				if not content.people_wired then
					content.people_wired = true
					content.hotspot.pressed_callback = function ()
						People.set_tab(view, id)
					end
				end

				if id == "team" then
					content.original_text = Deck.upper(mod:localize("tab_team", 1 + #mates, 4))
					content.badge = open ~= "team" and unread > 0 and tostring(math.min(unread, 99)) or ""
				else
					content.original_text = Deck.upper(mod:localize("tab_" .. id))
					content.badge = ""
				end
			end
		end
	end
end

-- The bottom frame. On Operatives: Create Operative and the slot count,
-- standing in for the game's own (which the game keeps up to date: whether
-- there's a free slot, how many). On Strike Team: Social, and how many
-- friends are online (the count the game keeps fetching).
local function update_bottom(view, operatives, team, show_slots)
	local by_name = view._widgets_by_name
	local create, slots = by_name[P .. "create"], by_name[P .. "slots"]
	local social, friends = by_name[P .. "social"], by_name[P .. "friends"]
	local game_create, game_slots = by_name.create_button, by_name.slots_count

	if create then
		if not operatives then
			hide(create)
		else
			local content = create.content
			local game = game_create and game_create.content

			content.visible = true
			content.original_text = game and game.original_text or Deck.upper(mod:localize("people_create"))
			content.gamepad_action = "hotkey_menu_special_1"
			content.hotspot.disabled = not game or game.hotspot.disabled == true

			if not content.people_wired then
				content.people_wired = true
				content.hotspot.pressed_callback = function ()
					local now = by_name.create_button
					local callback = now and now.content.hotspot.pressed_callback

					if callback and not now.content.hotspot.disabled then
						callback()
					end
				end
			end
		end
	end

	if slots then
		if not (operatives and show_slots) then
			hide(slots)
		else
			slots.content.visible = true
			slots.content.text = game_slots and game_slots.content.text or ""
		end
	end

	if social then
		if not team then
			hide(social)
		else
			local content = social.content

			content.visible = true
			content.original_text = Deck.upper(mod:localize("people_social"))

			if not content.people_wired then
				content.people_wired = true
				content.hotspot.pressed_callback = function ()
					People.open_social()
				end
			end
		end
	end

	if friends then
		if not (team and show_slots) then
			hide(friends)
		else
			local count = by_name.friends_online and by_name.friends_online.content.count

			friends.content.visible = true
			friends.content.text = count and mod:localize("people_friends_count", count) or ""
		end
	end
end

-- The game's list's shade, shown with the list, over exactly its material:
-- the list's node size and its background's place and size (CharacterGrid
-- changes both).
local function follow_list(view, smoke, list)
	local sg = view._ui_scenegraph
	local list_node = sg and sg.character_list_background
	local own = sg and sg[P .. "list_smoke"]
	local style = smoke.style and smoke.style.smoke
	local background = list and type(list.style) == "table" and list.style.background

	smoke.content.visible = list ~= nil and list.content.visible ~= false

	if own and list_node and list_node.size and (own.size[1] ~= list_node.size[1] or own.size[2] ~= list_node.size[2]) then
		view:_set_scenegraph_size(P .. "list_smoke", list_node.size[1], list_node.size[2])
	end

	if style and type(background) == "table" then
		for _, key in ipairs({
			"size",
			"size_addition",
			"offset",
		}) do
			local from = background[key]

			if type(from) == "table" then
				style[key] = style[key] or {
					0,
					0,
					0,
				}
				style[key][1], style[key][2] = from[1], from[2]
			end
		end

		style.horizontal_alignment = background.horizontal_alignment or style.horizontal_alignment
		style.vertical_alignment = background.vertical_alignment or style.vertical_alignment
	end
end

People.update = function (view, dt)
	local by_name = view._widgets_by_name

	if not by_name or not by_name[P .. "background"] then
		return
	end

	if by_name[P .. "list_smoke"] then
		follow_list(view, by_name[P .. "list_smoke"], by_name.character_list_background)
	end

	local active = People.active(view)
	local s = state(view)

	-- a new layout opens on its own first tab (One panel: the one it was left on)
	if s.layout ~= view._strategium_layout then
		s.layout = view._strategium_layout
		s.tab = nil
	end

	if active then
		People.place(view)
	end

	-- the game's list, or not (and never its Friends / Strike Team row while
	-- the tabs stand in its place)
	local wanted = People.wants_vanilla_list(view)
	local hidden = view._strategium_hide_list == true

	if hidden == wanted or s.counts_put_away ~= active then
		s.counts_put_away = active

		Layouts.show_vanilla_list(view, wanted)
	end

	local shown = People.shown(view)
	local open = People.tab(view)
	local style = People.style(view)
	local ours = STYLES[style] ~= nil
	local spec = active and Layouts.spec(view._strategium_layout)
	local mourningstar = open == "mourningstar"
	local listing = shown and open == "operatives"
	local team = shown and open == "team"
	local mates = active and People.teammates() or {}

	-- the frame: ours, unless the game's list (another mod's) or One panel's
	-- Mourningstar has the place
	if shown and not mourningstar and (ours or open ~= "operatives") then
		by_name[P .. "background"].content.visible = true
	else
		hide(by_name[P .. "background"])
	end

	-- the chat: in its box while the Strike Team tab is open on a screen
	-- that's yours (no menu over it), with a strike team to talk to; counted
	-- for the tab otherwise
	local chatting = team and view._is_main_menu_on_top ~= false and Chat.enabled() and #mates > 0

	place_chat(view, chatting)
	Chat.set_counting(active and Chat.enabled() and #mates > 0 and not Chat.placed())

	if shown then
		update_tabs(view, People.tabs(view), open, mates, Chat.unread())
	else
		for _, id in ipairs(TAB_ORDER) do
			hide(by_name[P .. "tab_" .. id])
		end
	end

	local strip = by_name[P .. "strip"]

	if listing and ours then
		strip.content.visible = true

		update_strip(view, strip)
	else
		hide(strip)
	end

	if listing and ours then
		by_name[P .. "area"].content.visible = true
	else
		hide(by_name[P .. "area"])
	end

	update_cells(view, listing and ours and style or nil)
	update_team(view, team, mates)

	local show_slots = true

	for _, piece in ipairs(spec and spec.vanilla and spec.vanilla.hide or {}) do
		if piece == "slots_count" then
			show_slots = false
		end
	end

	update_bottom(view, listing and ours, team, show_slots)
end

-- ------------------------------------------------------------------ keys and the gamepad

-- The shoulder buttons (Z / C) step through the tabs; on the chosen style's
-- grid, the D-pad walks the operatives (up and down by a row, left and right
-- along it), and right from the last column goes on into the Strategium as
-- before. Returns true when it used the input.
People.handle_input = function (view, input_service, controller)
	if not People.shown(view) or not input_service then
		return false
	end

	local step = input_service:get("navigate_primary_left_pressed") and -1 or input_service:get("navigate_primary_right_pressed") and 1

	if step then
		People.step_tab(view, step)

		-- (the gamepad comes back to the panel from the deck plan)
		if controller then
			controller:set_pad_focus(false)
		end

		return true
	end

	local open = People.tab(view)

	if controller and controller:pad_focus() then
		return false
	end

	-- One panel's Mourningstar: the D-pad drives its rooms
	if open == "mourningstar" then
		for _, action in ipairs({
			"navigate_up_pressed",
			"navigate_down_pressed",
			"navigate_left_pressed",
			"navigate_right_pressed",
		}) do
			if controller and input_service:get(action) then
				controller:set_pad_focus(true)

				return true
			end
		end

		return false
	end

	local s = open == "operatives" and STYLES[People.style(view)]
	local count = #(view._character_list_widgets or {})
	local at = view._selected_character_list_index
	local target

	if s and count > 0 and at then
		local cols = s.cols
		local col = (at - 1) % cols + 1

		if input_service:get("navigate_up_continuous") then
			target = at - cols
		elseif input_service:get("navigate_down_continuous") then
			target = at + cols
		elseif input_service:get("navigate_left_continuous") and col > 1 then
			target = at - 1
		elseif input_service:get("navigate_right_continuous") and col < cols and at < count then
			target = at + 1
		end
	end

	if not target then
		-- One panel's rooms are behind its Mourningstar tab: right goes
		-- nowhere from the others
		return view._strategium_layout == "onepanel" and input_service:get("navigate_right_pressed") or false
	end

	if target >= 1 and target <= count then
		People.select(view, target)
	end

	return true
end

-- Whether right on the D-pad goes into the Strategium from here: not while
-- the operatives' grid has a column to its right, nor on One panel's other
-- tabs (its rooms are behind the Mourningstar tab).
People.right_enters_deck = function (view)
	if not People.shown(view) then
		return true
	end

	local open = People.tab(view)

	if view._strategium_layout == "onepanel" then
		return open == "mourningstar"
	elseif open ~= "operatives" then
		return true
	end

	local s = STYLES[People.style(view)]
	local at = view._selected_character_list_index
	local count = #(view._character_list_widgets or {})

	if not s or not at then
		return true
	end

	return (at - 1) % s.cols + 1 >= s.cols or at >= count
end

return People
