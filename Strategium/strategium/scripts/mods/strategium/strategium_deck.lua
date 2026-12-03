local mod = get_mod("strategium")

--[[
	The deck plan, as game widgets, and the controller that drives them.

	One builder (Deck.build) makes the scenegraph nodes and widget definitions
	for a layout spec: the character select panel, or the full Strategium.
	One controller (Deck.new_controller) runs them every frame.

	How it behaves:
	  * hover a room: the info line shows what's there, and the room's screen
	    starts preloading so it opens at once
	  * click a room: it opens. One click, one screen.
	  * keyboard / gamepad (full view): move between rooms, confirm opens
	  * while a live event is on, the event strip shows its challenge and your
	    progress (on the panel: whenever no room is pointed at). Clicking it
	    opens the event at Melk's; Play Event queues an event mission when the
	    board has one.
	  * Quickplay, or with Maelstrom ticked, a random Maelstrom mission from the
	    board at the chosen difficulty
	  * the Meat Grinder beside it: the Psykhanium's waves at the chosen
	    difficulty, in one press

	How it looks: every tile is the terminal button's own art (default_square,
	gradient_vertical, frame_tile_2px, frame_corner_2px, dropshadow_medium) with
	an inner shadow, the service's own in-game icon (again, large and faint,
	bleeding off the right edge), its name fitted to the tile (measured, never
	cut off) and a status line. The deck is alive, quietly: a scan line sweeps
	down it now and then, a room where something waits has a slow gold edge,
	and the room you open flashes gold. The theme (strategium_theme) decides
	which parts of the frame show, the typeface, and whether a soft glow
	(the game's frame_glow_01) rings each room.
--]]

local UIWidget = require("scripts/managers/ui/ui_widget")
local UIRenderer = require("scripts/managers/ui/ui_renderer")
local ButtonPassTemplates = require("scripts/ui/pass_templates/button_pass_templates")
local CheckboxPassTemplates = require("scripts/ui/pass_templates/checkbox_pass_templates")
local UISoundEvents = require("scripts/settings/ui/ui_sound_events")
local Colors = require("scripts/utilities/ui/colors")
local DangerSettings = require("scripts/settings/difficulty/danger_settings")
local WalletSettings = require("scripts/settings/wallet_settings")

local Deck = {}

local Rooms, Services, Hints, Flow, Board, Look, Layouts, Theme

Deck.set_deps = function (deps)
	Rooms, Services, Hints, Flow, Board, Look, Layouts = deps.rooms, deps.services, deps.hints, deps.flow, deps.board, deps.look, deps.layouts
	Theme = deps.theme
end

local FONT = "proxima_nova_bold"
local color_copy = Colors.color_copy

local function C(name, alpha)
	return Color[name](alpha or 255, true)
end

local GOLD = { 255, 250, 189, 73 }
local GOLD_TEXT = { 255, 226, 199, 126 }
local LOCKED = { 255, 120, 124, 116 }
local LOCKED_ICON = { 150, 120, 124, 116 }
local WARNING = { 255, 255, 170, 30 }
local WALLET_KINDS = {
	"credits",
	"marks",
	"plasteel",
	"diamantine",
}

local GRADIENT = "content/ui/materials/gradients/gradient_vertical"
local SQUARE = "content/ui/materials/backgrounds/default_square"
local FRAME = "content/ui/materials/frames/frame_tile_2px"
local CORNER = "content/ui/materials/frames/frame_corner_2px"
local GLOW = "content/ui/materials/frames/frame_glow_01"

-- The living deck. A scan line takes SCAN_SWEEP seconds to cross the plan,
-- once every SCAN_PERIOD; the gold edge breathes over PULSE_PERIOD; an opened
-- room flashes for CLICK_FLASH. The scan is meant to be barely there (the
-- first version, at 34 / 70 alpha every 9 s, was too much).
local SCAN_SWEEP = 5
local SCAN_PERIOD = 16
local PULSE_PERIOD = 2.6
local CLICK_FLASH = 0.5
local EVENT_TICKS = 12

-- Melk's tile draws a contract as one mark per task (contracts have five;
-- room for a few more if that ever changes, else the text line is used).
local MAX_MARKS = 8

-- The Maelstrom pop-up draws modifier icons the way the mission board does:
-- the board's icon through the board's colour map, both in the Mission
-- Board's package (preloaded on character select), so only once that is in.
local BOARD_PACKAGE = "packages/ui/views/mission_board_view/mission_board_view"
local CIRCUMSTANCE_GRADIENT = "content/ui/textures/mission_board/gradient_digital_circumnstance_default"
local POP_REFRESH = 0.5

Deck.SCAN = {
	sweep = SCAN_SWEEP,
	period = SCAN_PERIOD,
}

-- Ticked Maelstrom stays ticked for the rest of the game session (not across
-- restarts, so nobody queues into one by surprise).
local D = mod:persistent_table("strategium_deck", {
	maelstrom = false,
})

Deck.state = D

local function upper(text)
	local ok, result = pcall(Utf8.upper, text)

	return ok and result or string.upper(text)
end

Deck.upper = upper

-- The Strategium's own text: strategium_theme sets its typeface (lettering).
local function text_style(size, color, h_align, v_align, offset, extra)
	local style = {
		font_type = FONT,
		strategium_lettering = true,
		font_size = size,
		text_color = table.clone(color),
		default_color = table.clone(color),
		text_horizontal_alignment = h_align or "left",
		text_vertical_alignment = v_align or "top",
		offset = offset or { 0, 0, 5 },
		drop_shadow = true,
	}

	if extra then
		for k, v in pairs(extra) do
			style[k] = v
		end
	end

	return style
end

-- Width of a line of text in UI units. The game's own measurement can come
-- back short of what is drawn (seen at 2560x1440, where "Hadron's Shrine"
-- measured as fitting and then wrapped, and "MAELSTROM" wrapped in a box it
-- measured as fitting), so it is never trusted below an estimate for the
-- bold font built from per-letter widths (in em): capitals run much wider
-- than lower case, so a flat average lets all-caps labels overflow.
local GLYPH_EM = {
	[" "] = 0.26,
	["'"] = 0.26,
	["."] = 0.28,
	[","] = 0.28,
	[":"] = 0.28,
	["!"] = 0.3,
	["|"] = 0.3,
	["-"] = 0.38,
	["/"] = 0.4,
	i = 0.27,
	j = 0.27,
	l = 0.27,
	f = 0.36,
	t = 0.38,
	r = 0.4,
	m = 0.88,
	w = 0.82,
	I = 0.3,
	J = 0.5,
	M = 0.9,
	W = 1,
	["<"] = 0.6,
	[">"] = 0.6,
}
-- Measured off 2560x1440 screenshots ("Mission Board" 6.5 em, "MAELSTROM"
-- 5.9 em), rounded up for a margin.
local LOWER_EM, UPPER_EM, OTHER_EM = 0.55, 0.68, 0.62

local function glyph_em(char)
	local em = GLYPH_EM[char]

	if em then
		return em
	elseif string.find(char, "^%l$") then
		return LOWER_EM
	elseif string.find(char, "^%u$") then
		return UPPER_EM
	end

	return OTHER_EM
end

local function char_count(text)
	local n = 0

	for _ in string.gmatch(text or "", "[^\128-\191][\128-\191]*") do
		n = n + 1
	end

	return n
end

local function estimate_width(text, font_size)
	local em = 0

	for char in string.gmatch(text or "", "[^\128-\191][\128-\191]*") do
		em = em + glyph_em(char)
	end

	return em * font_size
end

Deck.estimate_width = estimate_width

-- exact: the game's measurement as-is (for centring, where a too-wide guess
-- would push things off centre); otherwise the safe width (for fitting).
-- In the theme's lettering: measured in its font, estimated by how much
-- wider it runs than Proxima (and as capitals, for a capitals-only font).
local function text_width(ui_renderer, text, font_size, exact)
	local letters = Theme and Theme.lettering and Theme.lettering()
	local font = letters and letters.font or FONT
	local estimate = estimate_width(letters and letters.caps and upper(text or "") or text, font_size) * (letters and letters.width or 1)

	if ui_renderer then
		local ok, width = pcall(UIRenderer.text_size, ui_renderer, text, font, font_size)

		if ok and type(width) == "number" then
			return exact and width or math.max(width, estimate)
		end
	end

	return estimate
end

Deck.text_width = text_width

-- The text cut to max_w with an ellipsis, when it doesn't fit.
local function ellipsize(ui_renderer, text, font_size, max_w)
	if text_width(ui_renderer, text, font_size) <= max_w then
		return text
	end

	local cut = text

	while char_count(cut) > 2 and text_width(ui_renderer, cut .. "...", font_size) > max_w do
		cut = string.gsub(cut, "[^\128-\191][\128-\191]*$", "")
	end

	return (string.gsub(cut, "%s+$", "")) .. "..."
end

Deck.ellipsize = ellipsize

-- ------------------------------------------------------------------ tile passes

-- One state for every part of a tile: locked, focused (keyboard / gamepad
-- selection), hovered, or resting.
local function tile_state(content)
	local hotspot = content.hotspot

	if content.locked then
		return "locked"
	elseif hotspot and (hotspot.is_selected or hotspot.is_focused) then
		return "focused"
	elseif hotspot and hotspot.is_hover then
		return "hover"
	end

	return "rest"
end

local function state_color(content, style)
	local state = tile_state(content)
	local color = style[state .. "_color"] or style.rest_color

	color_copy(color, style.text_color or style.color)
end

-- The accent colour (strategium_look): "edge" for marks and highlights,
-- "text" for gold lines, "bar" for the event bar.
local function accent(kind)
	return Look.accent[kind]
end

-- A pass drawn in the accent, with an optional fixed alpha.
local function paint(kind, alpha)
	return function (content, style)
		local target = style.text_color or style.color

		color_copy(accent(kind), target)

		if alpha then
			target[1] = alpha
		end
	end
end

-- A tile part that takes the accent when the room is focused.
local function tile_color(kind, focused_alpha)
	return function (content, style)
		if tile_state(content) == "focused" then
			paint(kind, focused_alpha)(content, style)
		else
			state_color(content, style)
		end
	end
end

local function with_alpha(color, alpha)
	return {
		alpha,
		color[2],
		color[3],
		color[4],
	}
end

-- A band of light that can be clipped to any rect: the gradient (texture_uv,
-- so a clipped band keeps its shape instead of squashing) and its leading
-- edge. The controller places both every frame.
local function scan_passes(width, z)
	return {
		{
			pass_type = "texture_uv",
			style_id = "scan",
			value = GRADIENT,
			style = {
				size = {
					width,
					0,
				},
				uvs = {
					{
						0,
						0,
					},
					{
						1,
						1,
					},
				},
				offset = {
					0,
					0,
					z,
				},
				color = C("terminal_text_header", 0),
			},
			visibility_function = function (content)
				return content.scan_on == true
			end,
		},
		{
			pass_type = "rect",
			style_id = "scan_line",
			style = {
				size = {
					width,
					1,
				},
				offset = {
					0,
					0,
					z,
				},
				color = C("terminal_text_header", 0),
			},
			visibility_function = function (content)
				return content.scan_line_on == true
			end,
		},
	}
end

-- The glow round a room, for frames that glow: the game's frame_glow_01, as
-- the mission board rings its nodes with it. Hidden until strategium_theme
-- shows it; faint at rest, brighter pointed at, the accent in focus.
local function glow_pass(z)
	return {
		pass_type = "texture",
		style_id = "glow",
		value = GLOW,
		style = {
			horizontal_alignment = "center",
			vertical_alignment = "center",
			scale_to_material = true,
			visible = false,
			size_addition = {
				24,
				24,
			},
			color = C("terminal_text_header", 100),
			rest_color = C("terminal_text_header", 100),
			hover_color = C("terminal_text_header", 170),
			focused_color = C("terminal_text_header", 190),
			locked_color = {
				0,
				0,
				0,
				0,
			},
			offset = {
				0,
				0,
				z or 0,
			},
		},
		change_function = tile_color("edge", 200),
	}
end

-- How far a tile's icon and name move down when it has no status line, so
-- the block stays centred: half the space the status line would take.
local function lone_shift(t)
	return math.floor((t.status_y + t.status - (t.name_y + t.name)) / 2)
end

Deck.lone_shift = lone_shift

-- t: the tile spec; w, h: the tile's size (every tile is the same size).
local function tile_passes(t, w, h)
	local watermark = math.floor(math.min(w, h) * (t.watermark or 0.92))
	local shown = math.floor(watermark * (t.watermark_shown or 0.6))
	local icon_rest = C("terminal_icon", 16)
	local passes = {
		{
			content_id = "hotspot",
			pass_type = "hotspot",
			content = {
				on_hover_sound = UISoundEvents.mission_board_node_hover or UISoundEvents.default_mouse_hover,
				on_pressed_sound = UISoundEvents.mission_board_node_pressed or UISoundEvents.default_click,
			},
		},
		{
			pass_type = "texture",
			style_id = "outer_shadow",
			value = "content/ui/materials/frames/dropshadow_medium",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				scale_to_material = true,
				color = Color.black(170, true),
				size_addition = {
					16,
					16,
				},
				offset = {
					0,
					0,
					0,
				},
			},
		},
		glow_pass(0),
		{
			pass_type = "texture",
			style_id = "background",
			value = SQUARE,
			style = {
				color = C("terminal_background", 100),
				rest_color = C("terminal_background", 100),
				hover_color = C("terminal_background", 140),
				focused_color = C("terminal_background_selected", 110),
				locked_color = { 120, 30, 32, 30 },
				offset = {
					0,
					0,
					1,
				},
			},
			change_function = state_color,
		},
		{
			pass_type = "texture",
			style_id = "gradient",
			value = GRADIENT,
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				color = C("terminal_background_gradient", 90),
				rest_color = C("terminal_background_gradient", 90),
				hover_color = C("terminal_background_gradient", 170),
				focused_color = C("terminal_frame_selected", 150),
				locked_color = { 40, 90, 90, 90 },
				offset = {
					0,
					0,
					2,
				},
			},
			change_function = state_color,
		},
		-- The room's icon again, large and faint, cut off by the right edge.
		{
			pass_type = "texture_uv",
			style_id = "watermark",
			value_id = "icon",
			style = {
				horizontal_alignment = "right",
				vertical_alignment = "center",
				size = {
					shown,
					watermark,
				},
				uvs = {
					{
						0,
						0,
					},
					{
						shown / watermark,
						1,
					},
				},
				offset = {
					0,
					0,
					3,
				},
				color = table.clone(icon_rest),
				rest_color = icon_rest,
				hover_color = C("terminal_icon", 32),
				locked_color = with_alpha(LOCKED_ICON, 8),
			},
			visibility_function = function (content)
				return content.icon ~= nil
			end,
			change_function = tile_color("edge", 30),
		},
	}

	for _, pass in ipairs(scan_passes(w, 4)) do
		passes[#passes + 1] = pass
	end

	local rest = {
		{
			pass_type = "texture",
			style_id = "inner_shadow",
			value = "content/ui/materials/frames/inner_shadow_medium",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				scale_to_material = true,
				color = Color.black(150, true),
				offset = {
					0,
					0,
					5,
				},
			},
		},
		{
			pass_type = "texture",
			style_id = "frame",
			value = FRAME,
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				color = C("terminal_frame"),
				rest_color = C("terminal_frame"),
				hover_color = C("terminal_frame_hover"),
				focused_color = C("terminal_frame_selected", 220),
				locked_color = { 255, 52, 58, 50 },
				offset = {
					0,
					0,
					6,
				},
			},
			change_function = state_color,
		},
		-- Something is waiting here: a slow gold edge over the frame.
		{
			pass_type = "texture",
			style_id = "attention",
			value = FRAME,
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				color = table.clone(GOLD),
				offset = {
					0,
					0,
					7,
				},
			},
			visibility_function = function (content)
				return content.waiting == true and not content.locked
			end,
			change_function = function (content, style)
				paint("edge", math.floor(120 + 120 * (content.pulse or 1)))(content, style)
			end,
		},
		{
			pass_type = "texture",
			style_id = "corner",
			value = CORNER,
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				color = C("terminal_corner"),
				rest_color = C("terminal_corner"),
				hover_color = C("terminal_corner_hover"),
				focused_color = C("terminal_corner_selected"),
				locked_color = { 255, 70, 76, 66 },
				offset = {
					0,
					0,
					8,
				},
			},
			change_function = state_color,
		},
		{
			pass_type = "texture",
			style_id = "attention_corner",
			value = CORNER,
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				color = table.clone(GOLD),
				offset = {
					0,
					0,
					9,
				},
			},
			visibility_function = function (content)
				return content.waiting == true and not content.locked
			end,
			change_function = paint("edge"),
		},
		{
			pass_type = "texture",
			style_id = "icon",
			value_id = "icon",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "top",
				size = {
					t.icon,
					t.icon,
				},
				offset = {
					0,
					t.icon_y,
					10,
				},
				color = C("terminal_icon"),
				rest_color = C("terminal_icon", 225),
				hover_color = C("terminal_text_header_selected"),
				locked_color = table.clone(LOCKED_ICON),
			},
			visibility_function = function (content)
				return content.icon ~= nil
			end,
			change_function = tile_color("edge"),
		},
		{
			pass_type = "text",
			style_id = "name",
			value_id = "name",
			value = "",
			style = text_style(t.name, C("terminal_text_header"), "center", "top", { t.pad, t.name_y, 10 }, {
				size_addition = {
					-t.pad * 2,
					0,
				},
				rest_color = C("terminal_text_header"),
				hover_color = C("terminal_text_header_selected"),
				focused_color = C("terminal_text_header_selected"),
				locked_color = table.clone(LOCKED),
			}),
			change_function = state_color,
		},
		{
			pass_type = "text",
			style_id = "status",
			value_id = "status",
			value = "",
			style = text_style(t.status, C("terminal_text_body"), "center", "top", { t.pad, t.status_y, 10 }, {
				size_addition = {
					-t.pad * 2,
					0,
				},
				rest_color = C("terminal_text_body"),
				hover_color = C("terminal_text_body"),
				locked_color = table.clone(LOCKED),
			}),
			-- (a god roll in the bright accent)
			change_function = function (content, style)
				if content.waiting and not content.locked then
					paint(content.bright and "edge" or "text")(content, style)
				else
					tile_color("text")(content, style)
				end
			end,
		},
		-- The room you open flashes gold.
		{
			pass_type = "texture",
			style_id = "flash",
			value = SQUARE,
			style = {
				color = with_alpha(GOLD, 0),
				offset = {
					0,
					0,
					11,
				},
			},
			visibility_function = function (content)
				return (content.flash or 0) > 0
			end,
			change_function = function (content, style)
				paint("edge", math.floor(110 * (content.flash or 0)))(content, style)
			end,
		},
	}

	for _, pass in ipairs(rest) do
		passes[#passes + 1] = pass
	end

	-- A contract in progress: one small diamond per task, gold once done. They
	-- sit where the status line would be; the controller spaces them out.
	local mark = t.mark or 7
	local mark_y = t.status_y + math.floor((t.status - mark) / 2) + 1

	for i = 1, MAX_MARKS do
		passes[#passes + 1] = {
			pass_type = "rotated_rect",
			style_id = "mark_" .. i,
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "top",
				size = {
					mark,
					mark,
				},
				offset = {
					0,
					mark_y,
					10,
				},
				angle = math.pi / 4,
				pivot = {
					mark / 2,
					mark / 2,
				},
				color = table.clone(GOLD),
				open_color = C("terminal_text_body", 70),
			},
			visibility_function = function (content)
				return (content.marks_total or 0) >= i and not content.locked
			end,
			change_function = function (content, style)
				color_copy(i <= (content.marks_done or 0) and accent("edge") or style.open_color, style.color)
			end,
		}
	end

	return passes
end

Deck.MAX_MARKS = MAX_MARKS

local function map_passes(w, h, step)
	local passes = {
		{
			pass_type = "rect",
			style = {
				color = {
					110,
					6,
					9,
					7,
				},
				offset = {
					0,
					0,
					0,
				},
			},
		},
	}

	for x = step, w - 1, step do
		passes[#passes + 1] = {
			pass_type = "rect",
			style = {
				-- (the grid's lines: a fill under Panels: Smoked)
				strategium_grid = true,
				color = {
					16,
					121,
					136,
					109,
				},
				size = {
					1,
					h,
				},
				offset = {
					x,
					0,
					1,
				},
			},
		}
	end

	for y = step, h - 1, step do
		passes[#passes + 1] = {
			pass_type = "rect",
			style = {
				-- (the grid's lines: a fill under Panels: Smoked)
				strategium_grid = true,
				color = {
					16,
					121,
					136,
					109,
				},
				size = {
					w,
					1,
				},
				offset = {
					0,
					y,
					1,
				},
			},
		}
	end

	for _, pass in ipairs(scan_passes(w, 1)) do
		passes[#passes + 1] = pass
	end

	return passes
end

local function info_passes(i)
	return {
		{
			pass_type = "text",
			style_id = "title",
			value_id = "title",
			value = "",
			style = text_style(i.title, C("terminal_text_header_selected"), "left", "top", { 0, 0, 5 }),
		},
		{
			pass_type = "text",
			style_id = "status",
			value_id = "status",
			value = "",
			style = text_style(i.status, GOLD_TEXT, i.status_below and "left" or "right", "top", { 0, i.status_y or 3, 5 }),
			change_function = paint("text"),
		},
		{
			pass_type = "text",
			style_id = "desc",
			value_id = "desc",
			value = "",
			style = text_style(i.desc, C("terminal_text_body"), "left", "top", { 0, i.desc_y, 5 }, {
				warning_color = table.clone(WARNING),
			}),
			change_function = function (content, style)
				color_copy(content.locked and style.warning_color or style.default_color, style.text_color)
			end,
		},
	}
end

-- The event strip: a tile-like box with the event's name and time left, the
-- challenge in the game's own words, and a progress bar marked at each reward
-- tier. The controller sizes the text boxes and the bar.
local function event_passes(e)
	local function hovered(content)
		return content.hotspot and content.hotspot.is_hover
	end

	local passes = {
		{
			content_id = "hotspot",
			pass_type = "hotspot",
			content = {
				on_hover_sound = UISoundEvents.default_mouse_hover,
				on_pressed_sound = UISoundEvents.default_click,
			},
		},
		{
			pass_type = "texture",
			style_id = "background",
			value = SQUARE,
			style = {
				color = C("terminal_background", 70),
				rest_color = C("terminal_background", 70),
				hover_color = C("terminal_background", 130),
				offset = {
					0,
					0,
					0,
				},
			},
			change_function = function (content, style)
				color_copy(hovered(content) and style.hover_color or style.rest_color, style.color)
			end,
		},
		{
			pass_type = "texture",
			style_id = "frame",
			value = FRAME,
			style = {
				color = C("terminal_frame"),
				rest_color = C("terminal_frame"),
				hover_color = C("terminal_frame_hover"),
				offset = {
					0,
					0,
					1,
				},
			},
			change_function = function (content, style)
				color_copy(hovered(content) and style.hover_color or style.rest_color, style.color)
			end,
		},
		{
			pass_type = "texture",
			style_id = "corner",
			value = CORNER,
			style = {
				color = C("terminal_corner"),
				rest_color = C("terminal_corner"),
				hover_color = C("terminal_corner_hover"),
				offset = {
					0,
					0,
					2,
				},
			},
			change_function = function (content, style)
				color_copy(hovered(content) and style.hover_color or style.rest_color, style.color)
			end,
		},
		{
			pass_type = "text",
			style_id = "title",
			value_id = "title",
			value = "",
			style = text_style(e.title, C("terminal_text_header"), "left", "top", { e.pad, e.title_y, 3 }, {
				size = {
					e.w,
					e.title + 8,
				},
				rest_color = C("terminal_text_header"),
				hover_color = C("terminal_text_header_selected"),
			}),
			change_function = function (content, style)
				color_copy(hovered(content) and style.hover_color or style.rest_color, style.text_color)
			end,
		},
		{
			pass_type = "text",
			style_id = "time",
			value_id = "time",
			value = "",
			style = text_style(e.small, C("terminal_text_body"), "right", "top", { 0, e.time_y, 3 }, {
				size = {
					e.w - e.pad,
					e.small + 8,
				},
			}),
		},
		{
			pass_type = "text",
			style_id = "objective",
			value_id = "objective",
			value = "",
			style = text_style(e.small, C("terminal_text_body"), "left", "top", { e.pad, e.objective_y, 3 }, {
				size = {
					e.w,
					(e.small + 6) * (e.objective_lines or 1),
				},
			}),
		},
		{
			pass_type = "text",
			style_id = "numbers",
			value_id = "numbers",
			value = "",
			style = text_style(e.small, GOLD_TEXT, "right", "top", { 0, e.numbers_y or e.objective_y, 3 }, {
				size = {
					e.w - e.pad,
					e.small + 8,
				},
			}),
			change_function = paint("text"),
		},
		-- The next reward: beside the bar on the panel, on the numbers' row in
		-- the full view.
		{
			pass_type = "text",
			style_id = "reward",
			value_id = "reward",
			value = "",
			style = text_style(e.reward_font or e.small, GOLD_TEXT, e.reward_beside_bar and "right" or "left", e.reward_beside_bar and "center" or "top", {
				e.reward_beside_bar and 0 or e.pad,
				e.reward_beside_bar and e.bar_y + e.bar_h / 2 - ((e.reward_font or e.small) + 12) / 2 or e.reward_y or e.numbers_y or e.objective_y,
				3,
			}, {
				size = {
					e.w,
					(e.reward_font or e.small) + 12,
				},
			}),
			change_function = paint("text"),
		},
		{
			pass_type = "rect",
			style_id = "bar_background",
			style = {
				size = {
					e.w,
					e.bar_h,
				},
				offset = {
					e.pad,
					e.bar_y,
					3,
				},
				color = {
					255,
					22,
					26,
					22,
				},
			},
		},
		{
			pass_type = "rect",
			style_id = "bar_fill",
			style = {
				size = {
					0,
					e.bar_h,
				},
				offset = {
					e.pad,
					e.bar_y,
					4,
				},
				color = C("golden_rod"),
			},
			visibility_function = function (content)
				return (content.fraction or 0) > 0
			end,
			change_function = paint("bar"),
		},
	}

	-- In the dock the card sits in the dock's own box: no box of its own
	-- (two frames one inside the other read as a mistake).
	if e.bare then
		local kept = {}

		for _, pass in ipairs(passes) do
			local id = pass.style_id

			if id ~= "background" and id ~= "frame" and id ~= "corner" then
				kept[#kept + 1] = pass
			end
		end

		passes = kept
	end

	for i = 1, EVENT_TICKS do
		passes[#passes + 1] = {
			pass_type = "rect",
			style_id = "tick_" .. i,
			style = {
				size = {
					1,
					e.bar_h,
				},
				offset = {
					e.pad,
					e.bar_y,
					5,
				},
				color = C("terminal_text_header", 150),
			},
			visibility_function = function (content)
				return content["tick_" .. i] ~= nil
			end,
		}
	end

	return passes
end

-- The Maelstrom pop-up: what is up, one entry per mission (icon, level and
-- map, time left, and its modifiers), above the MAELSTROM box while it is
-- pointed at.
local function maelstrom_pop_height(m, entries, more)
	return m.pad + m.header_h + entries * m.entry_h + (more and m.more_h or 0) + math.floor(m.pad / 2)
end

Deck.maelstrom_pop_height = maelstrom_pop_height

local function maelstrom_pop_passes(m)
	local text_x = m.pad + m.icon + m.icon_gap
	local text_w = m.w - text_x - m.pad
	local passes = {
		{
			pass_type = "texture",
			style_id = "shadow",
			value = "content/ui/materials/frames/dropshadow_medium",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				scale_to_material = true,
				color = Color.black(210, true),
				size_addition = {
					24,
					24,
				},
				offset = {
					0,
					0,
					0,
				},
			},
		},
		{
			pass_type = "texture",
			style_id = "background",
			value = SQUARE,
			style = {
				color = C("terminal_background", 250),
				offset = {
					0,
					0,
					1,
				},
			},
		},
		{
			pass_type = "texture",
			style_id = "gradient",
			value = GRADIENT,
			style = {
				color = C("terminal_background_gradient", 80),
				offset = {
					0,
					0,
					2,
				},
			},
		},
		{
			pass_type = "texture",
			style_id = "frame",
			value = FRAME,
			style = {
				color = C("terminal_frame"),
				offset = {
					0,
					0,
					3,
				},
			},
		},
		{
			pass_type = "texture",
			style_id = "corner",
			value = CORNER,
			style = {
				color = C("terminal_corner"),
				offset = {
					0,
					0,
					4,
				},
			},
		},
		{
			pass_type = "text",
			style_id = "title",
			value_id = "title",
			value = "",
			style = text_style(m.title, C("terminal_text_header_selected"), "left", "top", { m.pad, m.pad, 5 }, {
				size = {
					m.w - m.pad * 2,
					m.title + 8,
				},
			}),
		},
		{
			pass_type = "text",
			style_id = "count",
			value_id = "count",
			value = "",
			style = text_style(m.small, GOLD_TEXT, "right", "top", { 0, m.pad + 2, 5 }, {
				size = {
					m.w - m.pad,
					m.small + 8,
				},
			}),
			change_function = paint("text"),
		},
		{
			pass_type = "text",
			style_id = "more",
			value_id = "more",
			value = "",
			style = text_style(m.small, C("terminal_text_body"), "left", "top", { m.pad, 0, 5 }, {
				size = {
					m.w - m.pad * 2,
					m.small + 8,
				},
			}),
		},
	}

	for i = 1, m.max do
		local top = m.pad + m.header_h + (i - 1) * m.entry_h
		local function shown(content)
			return (content["head_" .. i] or "") ~= ""
		end

		passes[#passes + 1] = {
			pass_type = "texture",
			style_id = "icon_" .. i,
			value_id = "icon_" .. i,
			style = {
				size = {
					m.icon,
					m.icon,
				},
				offset = {
					m.pad,
					top + 2,
					5,
				},
				color = {
					255,
					255,
					255,
					255,
				},
				material_values = {
					gradient_map = CIRCUMSTANCE_GRADIENT,
				},
			},
			visibility_function = function (content)
				return shown(content) and content["icon_" .. i] ~= nil
			end,
		}
		passes[#passes + 1] = {
			pass_type = "text",
			style_id = "head_" .. i,
			value_id = "head_" .. i,
			value = "",
			style = text_style(m.head, C("terminal_text_header"), "left", "top", { text_x, top, 5 }, {
				size = {
					text_w - m.time_w,
					m.head + 8,
				},
			}),
			visibility_function = shown,
		}
		passes[#passes + 1] = {
			pass_type = "text",
			style_id = "time_" .. i,
			value_id = "time_" .. i,
			value = "",
			style = text_style(m.small, C("terminal_text_body"), "right", "top", { 0, top + 2, 5 }, {
				size = {
					m.w - m.pad,
					m.small + 8,
				},
			}),
			visibility_function = shown,
		}
		passes[#passes + 1] = {
			pass_type = "text",
			style_id = "modifiers_" .. i,
			value_id = "modifiers_" .. i,
			value = "",
			style = text_style(m.small, GOLD_TEXT, "left", "top", { text_x, top + m.head + 6, 5 }, {
				size = {
					text_w,
					(m.small + 5) * 2,
				},
			}),
			visibility_function = shown,
			change_function = paint("text"),
		}
	end

	return passes
end

-- Havoc on the difficulty row (the Meat Grinder's only): all five pips in
-- one colour past Auric's.
local HAVOC_COLOR = {
	255,
	205,
	32,
	48,
}

Deck.HAVOC_COLOR = HAVOC_COLOR

local function pips_passes(size, gap)
	local passes = {}
	local levels = DangerSettings.danger_levels

	for i = 1, Flow.danger_count() do
		local level_color = levels[i].color or {
			255,
			217,
			83,
			44,
		}

		passes[#passes + 1] = {
			pass_type = "rect",
			style_id = "pip_" .. i,
			style = {
				vertical_alignment = "center",
				-- danger colours mean danger, whatever the theme
				theme_exempt = true,
				color = table.clone(level_color),
				on_color = table.clone(level_color),
				off_color = {
					60,
					level_color[2],
					level_color[3],
					level_color[4],
				},
				locked_color = {
					50,
					90,
					90,
					90,
				},
				havoc_color = table.clone(HAVOC_COLOR),
				size = {
					size[1],
					size[2],
				},
				offset = {
					(i - 1) * (size[1] + gap),
					0,
					2,
				},
			},
			change_function = function (content, style)
				local color

				if content.havoc then
					color = style.havoc_color
				elseif content.max_danger and i > content.max_danger then
					color = style.locked_color
				elseif i <= (content.danger or 0) then
					color = style.on_color
				else
					color = style.off_color
				end

				color_copy(color, style.color)
			end,
		}
	end

	return passes
end

local function wallet_passes(w)
	local passes = {}

	for i, kind in ipairs(WALLET_KINDS) do
		local settings = WalletSettings[kind]

		passes[#passes + 1] = {
			pass_type = "texture",
			style_id = "icon_" .. i,
			value = settings and (settings.icon_texture_small or settings.icon_texture_big) or SQUARE,
			style = {
				vertical_alignment = "center",
				size = {
					w.icon_w,
					w.icon_h,
				},
				offset = {
					0,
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
		}
		passes[#passes + 1] = {
			pass_type = "text",
			style_id = "amount_" .. i,
			value_id = "amount_" .. i,
			value = "",
			style = text_style(w.font, C("terminal_text_header"), "left", "center", { 0, 0, 3 }),
		}
	end

	return passes
end

local function button_definition(node, font_size)
	return UIWidget.create_definition(ButtonPassTemplates.terminal_button, node, {
		original_text = "",
	}, nil, font_size and {
		text = {
			font_size = font_size,
		},
	} or nil)
end

-- The game's own tick box button (the one the inventory's discard filters
-- use), with its box made square at the row's height (the template's is a
-- fixed 50 wide) and its label centred in the space beside the box.
local CHECKBOX_TEXT_GAP = 10

local function checkbox_label_x(height)
	return height + CHECKBOX_TEXT_GAP
end

Deck.checkbox_label_x = checkbox_label_x

local function checkbox_definition(node, height, font_size)
	local label_x = checkbox_label_x(height)
	local glyph = math.floor(height * 0.6)

	return UIWidget.create_definition(CheckboxPassTemplates.terminal_checkbox_button, node, {
		original_text = "",
		checked = false,
	}, nil, {
		checkbox_background = {
			size = {
				height,
			},
		},
		checkbox_text_default = {
			font_size = glyph,
			size = {
				height,
			},
		},
		checkbox_text_checked = {
			font_size = glyph,
			size = {
				height,
			},
		},
		background_gradient = {
			size_addition = {
				-height,
				0,
			},
		},
		text = {
			font_size = font_size,
			text_horizontal_alignment = "center",
			offset = {
				label_x,
				0,
				6,
			},
			size_addition = {
				-label_x - CHECKBOX_TEXT_GAP,
				0,
			},
		},
	})
end

local function node(parent, x, y, w, h, h_align, v_align, z)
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

-- Spec entries carry a font size next to the node fields; the scenegraph only
-- gets the node fields.
local function node_without_font(entry)
	local copy = table.clone(entry)

	copy.font = nil

	return copy
end

-- ------------------------------------------------------------------ layout

local function room_rects(map)
	local cols, rows = Rooms.COLUMNS, Rooms.ROWS
	local gap = map.gap
	local cell_w = math.floor((map.w - (cols - 1) * gap) / cols)
	local cell_h = math.floor((map.h - (rows - 1) * gap) / rows)
	local rects = {}

	for i, room in ipairs(Rooms.list) do
		rects[i] = {
			x = (room.col - 1) * (cell_w + gap),
			y = (room.row - 1) * (cell_h + gap),
			w = cell_w,
			h = cell_h,
		}
	end

	return rects
end

Deck.room_rects = room_rects

-- The difficulty row's pieces, centred as one group in the row:
-- [<] NAME [>]  pips  [x] MAELSTROM
local function quickplay_layout(q)
	local pips_w = 5 * q.pip_w + 4 * q.pip_gap
	local toggle_w = q.toggle_w or 0
	local toggle_gap = toggle_w > 0 and q.gap * 2 or 0
	local total = q.arrow + q.gap + q.name_w + q.gap + q.arrow + q.gap * 2 + pips_w + toggle_gap + toggle_w
	local x = math.floor((q.w - total) / 2)
	local pips = x + q.arrow + q.gap + q.name_w + q.gap + q.arrow + q.gap * 2

	return {
		left = x,
		name = x + q.arrow + q.gap,
		right = x + q.arrow + q.gap + q.name_w + q.gap,
		pips = pips,
		pips_w = pips_w,
		toggle = pips + pips_w + toggle_gap,
		toggle_w = toggle_w,
		total = total,
	}
end

Deck.quickplay_layout = quickplay_layout

-- At Havoc the Maelstrom box's place holds the rank: [-] RANK 40 [+], the
-- buttons the row's arrows' size, the rank between them.
local function rank_layout(q, l)
	return {
		down = l.toggle,
		text = l.toggle + q.arrow,
		text_w = l.toggle_w - 2 * q.arrow,
		up = l.toggle + l.toggle_w - q.arrow,
	}
end

Deck.rank_layout = rank_layout

-- The deck's drawing parts, for the other layouts (strategium_layouts), so
-- every layout is drawn with the same art, colours and accent.
Deck.H = {
	FONT = FONT,
	C = C,
	GOLD = GOLD,
	GOLD_TEXT = GOLD_TEXT,
	LOCKED = LOCKED,
	LOCKED_ICON = LOCKED_ICON,
	SQUARE = SQUARE,
	GRADIENT = GRADIENT,
	FRAME = FRAME,
	CORNER = CORNER,
	GLOW = GLOW,
	MAX_MARKS = MAX_MARKS,
	color_copy = color_copy,
	text_style = text_style,
	tile_state = tile_state,
	state_color = state_color,
	tile_color = tile_color,
	glow_pass = glow_pass,
	paint = paint,
	accent = accent,
	with_alpha = with_alpha,
	node = node,
	button_definition = button_definition,
	checkbox_definition = checkbox_definition,
	info_passes = info_passes,
	map_passes = map_passes,
}

-- Adds the deck's nodes and widgets to a definitions table. The rooms are
-- drawn by kind: the deck plan's grid here, the other layouts' lists, dock,
-- header menus and cells in strategium_layouts; everything else (info, event,
-- Quickplay, status, wallet) is the same for every layout.
Deck.build = function (scenegraph, widgets, spec)
	local p = spec.prefix
	local kind = spec.kind or "grid"

	if kind == "grid" then
		local map = spec.map
		local rects = room_rects(map)

		scenegraph[p .. "map"] = node(spec.parent, map.x, map.y, map.w, map.h)
		widgets[p .. "map"] = UIWidget.create_definition(map_passes(map.w, map.h, map.grid_step), p .. "map")

		local passes = tile_passes(spec.tile, rects[1].w, rects[1].h)

		for i, r in ipairs(rects) do
			local id = p .. "room_" .. Rooms.list[i].id

			scenegraph[id] = node(p .. "map", r.x, r.y, r.w, r.h, nil, nil, 2)
			widgets[id] = UIWidget.create_definition(passes, id)
		end
	else
		Layouts.build_rooms(scenegraph, widgets, spec)
	end

	local info = spec.info

	if info then
		scenegraph[p .. "info"] = node(spec.parent, info.x, info.y, info.w, info.h, nil, nil, info.z)
		widgets[p .. "info"] = UIWidget.create_definition(Layouts.info_passes(spec, info_passes(info)), p .. "info")
	end

	local e = spec.event

	if e then
		scenegraph[p .. "event"] = node(e.parent or spec.parent, e.x, e.y, e.w, e.h, nil, nil, 4)
		widgets[p .. "event"] = UIWidget.create_definition(event_passes(e), p .. "event")

		local b = e.button

		scenegraph[p .. "event_play"] = node(p .. "event", b.x, b.y, b.w, b.h, "left", "top", 6)
		widgets[p .. "event_play"] = button_definition(p .. "event_play", b.font)
	end

	local q = spec.quickplay_row

	if q then
		local l = quickplay_layout(q)

		scenegraph[p .. "qp_row"] = node(spec.parent, q.x, q.y, q.w, q.h)
		scenegraph[p .. "qp_left"] = node(p .. "qp_row", l.left, 0, q.arrow, q.arrow, "left", "center", 1)
		scenegraph[p .. "qp_name"] = node(p .. "qp_row", l.name, 0, q.name_w, q.h, "left", "center", 1)
		scenegraph[p .. "qp_right"] = node(p .. "qp_row", l.right, 0, q.arrow, q.arrow, "left", "center", 1)
		scenegraph[p .. "qp_pips"] = node(p .. "qp_row", l.pips, 0, l.pips_w, q.pip_h, "left", "center", 1)
		widgets[p .. "qp_left"] = button_definition(p .. "qp_left", q.arrow_font)
		widgets[p .. "qp_right"] = button_definition(p .. "qp_right", q.arrow_font)
		widgets[p .. "qp_name"] = UIWidget.create_definition({
			{
				pass_type = "text",
				value_id = "text",
				value = "",
				style = text_style(q.name_font, C("terminal_text_header"), "center", "center", { 0, 0, 3 }),
			},
		}, p .. "qp_name")
		widgets[p .. "qp_pips"] = UIWidget.create_definition(pips_passes({
			q.pip_w,
			q.pip_h,
		}, q.pip_gap), p .. "qp_pips")

		if l.toggle_w > 0 then
			scenegraph[p .. "qp_maelstrom"] = node(p .. "qp_row", l.toggle, 0, l.toggle_w, q.arrow, "left", "center", 1)
			widgets[p .. "qp_maelstrom"] = checkbox_definition(p .. "qp_maelstrom", q.arrow, q.toggle_font)

			local r = rank_layout(q, l)

			scenegraph[p .. "qp_rank_down"] = node(p .. "qp_row", r.down, 0, q.arrow, q.arrow, "left", "center", 1)
			scenegraph[p .. "qp_rank"] = node(p .. "qp_row", r.text, 0, r.text_w, q.arrow, "left", "center", 1)
			scenegraph[p .. "qp_rank_up"] = node(p .. "qp_row", r.up, 0, q.arrow, q.arrow, "left", "center", 1)
			widgets[p .. "qp_rank_down"] = button_definition(p .. "qp_rank_down", q.arrow_font)
			widgets[p .. "qp_rank_up"] = button_definition(p .. "qp_rank_up", q.arrow_font)
			widgets[p .. "qp_rank"] = UIWidget.create_definition({
				{
					pass_type = "text",
					value_id = "text",
					value = "",
					style = text_style(q.toggle_font, C("terminal_text_header"), "center", "center", { 0, 0, 3 }),
				},
			}, p .. "qp_rank")

			-- shown at Havoc only, in the box's place
			for _, name in ipairs({
				"qp_rank_down",
				"qp_rank",
				"qp_rank_up",
			}) do
				widgets[p .. name].content.visible = false
			end

			local m = spec.maelstrom_pop

			if m then
				local h = maelstrom_pop_height(m, m.max, true)

				-- A pop-up: above everything on the screen, the brass included.
				scenegraph[p .. "maelstrom_pop"] = node(spec.parent, q.x + l.toggle + l.toggle_w - m.w, q.y - m.gap - h, m.w, h, "left", "top", 100)
				widgets[p .. "maelstrom_pop"] = UIWidget.create_definition(maelstrom_pop_passes(m), p .. "maelstrom_pop")
			end
		end
	end

	local qb = spec.quickplay_button

	if qb then
		scenegraph[p .. "qp_button"] = node_without_font(qb)
		widgets[p .. "qp_button"] = button_definition(p .. "qp_button", qb.font)
	end

	local gb = spec.grinder_button

	if gb then
		scenegraph[p .. "grinder_button"] = node_without_font(gb)
		widgets[p .. "grinder_button"] = button_definition(p .. "grinder_button", gb.font)
	end

	local ob = spec.open_button

	if ob then
		scenegraph[p .. "open_button"] = node_without_font(ob)
		widgets[p .. "open_button"] = button_definition(p .. "open_button", ob.font)
	end

	local st = spec.status

	if st then
		scenegraph[p .. "status"] = node_without_font(st)
		widgets[p .. "status"] = UIWidget.create_definition({
			{
				pass_type = "text",
				value_id = "text",
				value = "",
				style = text_style(st.font or 18, C("terminal_text_body"), "center", "center", { 0, 0, 3 }),
			},
		}, p .. "status")
	end

	local wl = spec.wallet

	if wl then
		scenegraph[p .. "wallet"] = node(spec.parent, wl.x, wl.y, wl.w, wl.h)
		widgets[p .. "wallet"] = UIWidget.create_definition(wallet_passes(wl), p .. "wallet")
	end
end

-- ------------------------------------------------------------------ controller

local Controller = {}

Controller.__index = Controller

local LOCK_REFRESH = 0.5
local FLASH_TIME = 3.5
local EVENT_REFRESH = 0.5

local function saved_danger()
	local d = tonumber(mod:get("saved_danger"))

	if not d or d < 1 or d > Flow.HAVOC then
		return 4
	end

	return d
end

-- Holding [-] or [+] runs through the ranks: after a moment, then steadily.
local RANK_HOLD_DELAY = 0.4
local RANK_HOLD_STEP = 0.08

--[[
	view:   the BaseView that owns the widgets (MainMenuView or StrategiumView)
	spec:   the spec Deck.build used
	host:   {
		visible = function () -> bool,      -- default: always
		keyboard_focus = bool,              -- draw the focused room (full view)
	}
--]]
Deck.new_controller = function (view, spec, host)
	local self = setmetatable({}, Controller)

	self._view = view
	self._spec = spec
	self._prefix = spec.prefix
	self._host = host or {}
	self._focused = 1
	self._hovered = nil
	self._danger = saved_danger()
	self._locks = {}
	self._lock_t = 0
	self._flash = nil
	self._flash_t = 0
	self._fit = {}
	self._wallet_key = nil
	self._clock = 0
	self._opened = nil
	self._opened_t = 0
	self._event = nil
	self._event_t = 0
	self._event_missions = 0
	self._event_layout_key = nil
	self._pad_focus = false
	self._maelstrom_hover = false
	self._rects = spec.map and room_rects(spec.map) or nil

	local remembered = mod:get("remember_room") and Rooms.by_id[mod:get("saved_room") or ""]

	if remembered then
		self._focused = remembered.index
	end

	self:_wire()

	return self
end

Controller._w = function (self, name)
	return self._view._widgets_by_name[self._prefix .. name]
end

Controller._renderer = function (self)
	return self._view._ui_renderer
end

Controller._wire = function (self)
	for i, room in ipairs(Rooms.list) do
		local widget = self:_w("room_" .. room.id)

		if widget then
			widget.content.hotspot.pressed_callback = function ()
				self._focused = i
				self:open(i)
			end
		end
	end

	local left, right, button, open = self:_w("qp_left"), self:_w("qp_right"), self:_w("qp_button"), self:_w("open_button")

	if left then
		left.content.original_text = "<"
		left.content.hotspot.pressed_callback = function ()
			self:step_danger(-1)
		end
	end

	if right then
		right.content.original_text = ">"
		right.content.hotspot.pressed_callback = function ()
			self:step_danger(1)
		end
	end

	-- (a quick second click is a double click to the game's buttons: it
	-- steps too, or fast clicking would only count every other one)
	for name, step in pairs({
		qp_rank_down = -1,
		qp_rank_up = 1,
	}) do
		local widget = self:_w(name)

		if widget then
			local function press()
				self:step_havoc_rank(step)

				self._rank_hold = {
					widget = widget,
					step = step,
					t = RANK_HOLD_DELAY,
				}
			end

			widget.content.original_text = step < 0 and "-" or "+"
			widget.content.hotspot.pressed_callback = press
			widget.content.hotspot.double_click_callback = press
		end
	end

	if button then
		button.content.hotspot.pressed_callback = function ()
			self:on_quickplay_pressed()
		end
	end

	local grinder = self:_w("grinder_button")

	if grinder then
		grinder.content.hotspot.pressed_callback = function ()
			self:on_grinder_pressed()
		end
	end

	if open then
		open.content.hotspot.pressed_callback = function ()
			self:open(self._hovered or self._focused)
		end
	end

	local maelstrom = self:_w("qp_maelstrom")

	if maelstrom then
		maelstrom.content.original_text = upper(mod:localize("maelstrom"))
		maelstrom.content.hotspot.pressed_callback = function ()
			self:toggle_maelstrom()
		end
	end

	local strip, play = self:_w("event"), self:_w("event_play")

	if strip then
		strip.content.hotspot.pressed_callback = function ()
			-- Play Event sits on top of the strip, and a click reaches every
			-- hotspot under the mouse: a click on the button is the button's
			-- alone (it once opened Melk's and queued the mission at once).
			if play and play.content.visible and play.content.hotspot.is_hover then
				return
			end

			self:open_event()
		end
	end

	if play then
		play.content.original_text = upper(mod:localize("event_play"))
		play.content.hotspot.pressed_callback = function ()
			self:on_play_event()
		end
	end

	Layouts.wire(self)
end

Controller.focused_room = function (self)
	return Rooms.list[self._focused]
end

-- Is the keyboard / gamepad driving the deck plan? Always in the full view;
-- on the panel once the D-pad has moved into it.
Controller._driving = function (self)
	return self._host.keyboard_focus or self._pad_focus
end

-- The room the info line is about: the one under the mouse, else the focused
-- one when the keyboard or gamepad is driving, else none.
Controller.shown_room = function (self)
	if self._hovered then
		return Rooms.list[self._hovered]
	elseif self:_driving() then
		return Rooms.list[self._focused]
	end

	return nil
end

-- ------------------------------------------------------------------ gamepad on the panel

-- Character select uses the D-pad's up and down for the operative list and A
-- for Play. Right moves into the deck plan; there the D-pad moves between
-- rooms and A opens one, and B (or left from the first column) goes back.
Controller.pad_focus = function (self)
	return self._pad_focus
end

Controller.set_pad_focus = function (self, on)
	on = not not on

	if on ~= self._pad_focus then
		self._pad_focus = on

		if on then
			Services.preload(self:focused_room())
		end
	end
end

Controller.handle_pad = function (self, input_service)
	if input_service:get("back") then
		self:set_pad_focus(false)
	elseif input_service:get("navigate_left_pressed") then
		if not self:move(-1, 0) then
			self:set_pad_focus(false)
		end
	elseif input_service:get("navigate_right_pressed") then
		self:move(1, 0)
	elseif input_service:get("navigate_up_pressed") then
		self:move(0, -1)
	elseif input_service:get("navigate_down_pressed") then
		self:move(0, 1)
	elseif input_service:get("confirm_pressed") then
		self:open_focused()
	end
end

Controller.focus = function (self, index)
	if Rooms.list[index] then
		self._focused = index

		Services.preload(Rooms.list[index])
	end
end

Controller.move = function (self, dx, dy)
	local room = self:focused_room()
	local nav = self._spec.nav

	-- Layouts other than the grid list their rooms in reading order, nav.cols
	-- to a row.
	if nav then
		local at

		for i, id in ipairs(nav.order) do
			if id == room.id then
				at = i
			end
		end

		local target = at and nav.order[at + dx + dy * nav.cols]
		local same_row = at and math.floor((at - 1) / nav.cols) == math.floor((at - 1 + dx) / nav.cols)

		if target and (dx == 0 or same_row) then
			self:focus(Rooms.by_id[target].index)

			return true
		end

		return false
	end

	local col, row = room.col + dx, room.row + dy

	for i, other in ipairs(Rooms.list) do
		if other.col == col and other.row == row then
			self:focus(i)

			return true
		end
	end

	return false
end

Controller.flash = function (self, text)
	self._flash = text
	self._flash_t = FLASH_TIME
end

Controller.open = function (self, index)
	local room = Rooms.list[index or self._focused]

	if not room then
		return false
	end

	local ok, reason = Services.open(room)

	if not ok and reason then
		self:flash(reason)
	elseif ok then
		self._flash = nil
		self._opened = room.index
		self._opened_t = CLICK_FLASH

		if mod:get("remember_room") then
			mod:set("saved_room", room.id)
		end
	end

	return ok
end

Controller.open_focused = function (self)
	return self:open(self._focused)
end

-- The live event, at Melk's.
Controller.open_event = function (self)
	local ok, reason = Services.open_event()

	if not ok and reason then
		self:flash(reason)
	end

	return ok
end

Controller._max_danger = function (self)
	local p = Services.profile()

	return p and Flow.highest_unlocked(p.character_id) or nil
end

-- ------------------------------------------------------------------ difficulty

-- With Maelstrom ticked the arrows step between the levels that have a
-- Maelstrom mission up; otherwise between every unlocked level, and one
-- step past the last: Havoc, for the Meat Grinder (nothing queues for it).
Controller.step_danger = function (self, step)
	local count = Flow.danger_count()
	local max = math.max(1, math.min(count, self:_max_danger() or count))
	local d

	if self._danger == Flow.HAVOC then
		d = step < 0 and max or nil
	elseif step > 0 and self._danger >= max and not D.maelstrom then
		d = Flow.HAVOC
	elseif D.maelstrom then
		local _, list = Board.maelstrom_dangers()

		if step > 0 then
			for i = 1, #list do
				if list[i] > self._danger then
					d = list[i]

					break
				end
			end
		else
			for i = #list, 1, -1 do
				if list[i] < self._danger then
					d = list[i]

					break
				end
			end
		end
	else
		d = math.clamp(self._danger + step, 1, max)
	end

	if d and d ~= self._danger then
		self._danger = d

		mod:set("saved_danger", d)
	end
end

Controller.step_havoc_rank = function (self, step)
	if Flow.is_busy() or Flow.launching() then
		return
	end

	Flow.set_havoc_rank(Flow.havoc_rank() + step)
end

-- Holding a rank button: one more step every RANK_HOLD_STEP once it's been
-- held RANK_HOLD_DELAY. Let go (or the button goes away) and it stops. The
-- game's button only reports a hold from the frame after the press, so a
-- press that never shows one within RANK_HOLD_GRACE was a click.
local RANK_HOLD_GRACE = 0.2

Controller._update_rank_hold = function (self, dt)
	local hold = self._rank_hold

	if not hold then
		return
	end

	local content = hold.widget.content
	local held = content.hotspot.is_held == true

	hold.age = (hold.age or 0) + dt
	hold.seen = hold.seen or held

	if content.visible == false or content.hotspot.disabled or not held and (hold.seen or hold.age > RANK_HOLD_GRACE) then
		self._rank_hold = nil

		return
	elseif not held then
		return
	end

	hold.t = hold.t - dt

	while hold.t <= 0 do
		hold.t = hold.t + RANK_HOLD_STEP

		self:step_havoc_rank(hold.step)
	end
end

-- The Maelstrom level nearest to `danger` (the lower one on a tie).
local function nearest(list, danger)
	local best

	for _, d in ipairs(list) do
		if not best or math.abs(d - danger) < math.abs(best - danger) then
			best = d
		end
	end

	return best
end

Controller.toggle_maelstrom = function (self)
	if D.maelstrom then
		D.maelstrom = false

		return
	end

	local set, list = Board.maelstrom_dangers()

	if #list == 0 then
		self:flash(mod:localize("status_no_maelstrom"))

		return
	end

	D.maelstrom = true

	if not set[self._danger] then
		self._danger = nearest(list, self._danger)

		mod:set("saved_danger", self._danger)
	end
end

-- Keeps a ticked Maelstrom honest as missions leave the board (once the
-- board and the operative's unlocks are in: before that the list is empty
-- for no reason).
Controller._update_maelstrom = function (self)
	local set, list = Board.maelstrom_dangers()
	local widget = self:_w("qp_maelstrom")

	if D.maelstrom and Board.ready() then
		if #list == 0 then
			D.maelstrom = false

			self:flash(mod:localize("status_maelstrom_gone"))
		elseif not set[self._danger] then
			self._danger = nearest(list, self._danger)
		end
	end

	if widget then
		widget.content.checked = D.maelstrom
		widget.content.hotspot.disabled = Flow.is_busy()
	end

	return set, list
end

Controller.on_quickplay_pressed = function (self)
	local state = Flow.party_state()

	if state == "matchmaking" then
		Flow.cancel_matchmaking()

		return
	elseif Flow.is_busy() then
		return
	elseif self._danger == Flow.HAVOC then
		self:flash(mod:localize("status_havoc"))

		return
	end

	local max = self:_max_danger()

	if max and self._danger > max then
		self:flash(mod:localize("status_difficulty_locked"))

		return
	end

	local ok, why

	if D.maelstrom then
		local mission = Board.pick_maelstrom(self._danger)

		if not mission then
			self:flash(mod:localize("status_no_maelstrom"))

			return
		end

		ok, why = Flow.start_mission(mission.id)

		if ok then
			self._queued_label = mod:localize("queued_maelstrom", self:_level_name(self._danger), Board.describe(mission).name)
		end
	else
		ok, why = Flow.start_quickplay(self._danger)

		if ok then
			self._queued_label = mod:localize("queued_quickplay", self:_level_name(self._danger))
		end
	end

	if not ok then
		self:flash(mod:localize(why or "status_unavailable"))
	end
end

-- Havoc's name, the game's own (in the game's language).
local function havoc_name()
	local ok, text = pcall(Localize, "loc_havoc_name")

	if ok and type(text) == "string" and text ~= "" and not string.find(text, "^<") then
		return text
	end

	return mod:localize("danger_havoc")
end

Deck.havoc_name = havoc_name

Controller._level_name = function (self, danger)
	if danger == Flow.HAVOC then
		return mod:localize("havoc_level", havoc_name(), Flow.havoc_rank())
	end

	local level = DangerSettings.danger_levels[danger]

	return level and mod:localize("danger_" .. level.name) or ""
end

-- The Meat Grinder, in one press, at the difficulty in the row above. The
-- Psykhanium offers every difficulty there, unlocked or not.
Controller.on_grinder_pressed = function (self)
	if Flow.is_busy() or Flow.launching() then
		return
	end

	local lock, arg = Flow.grinder_lock(Services.profile())

	if lock then
		self:flash(mod:localize(lock, arg))

		return
	end

	local ok, why = Flow.start_grinder(self._danger)

	if not ok then
		self:flash(mod:localize(why or "status_unavailable"))
	end
end

-- The Meat Grinder's name, the game's own (in the game's language).
local function grinder_name()
	local ok, text = pcall(Localize, "loc_training_grounds_view_shooting_range_text")

	if ok and type(text) == "string" and text ~= "" and not string.find(text, "^<") then
		return text
	end

	return mod:localize("grinder")
end

Deck.grinder_name = grinder_name

Controller.on_play_event = function (self)
	if Flow.is_busy() then
		return
	end

	-- (at Havoc: the event mission nearest Auric)
	local wanted = math.min(self._danger, Flow.danger_count())
	local mission = Board.pick_event(wanted)

	if not mission then
		self:flash(mod:localize("status_unavailable"))

		return
	end

	local ok, why = Flow.start_mission(mission.id)

	if ok then
		local _, danger = Board.pick_event(wanted)

		self._queued_label = mod:localize("queued_event", self:_level_name(danger), Board.describe(mission).name)
	else
		self:flash(mod:localize(why or "status_unavailable"))
	end
end

Controller._refresh_locks = function (self, dt)
	self._lock_t = self._lock_t - dt

	if self._lock_t > 0 then
		return
	end

	self._lock_t = LOCK_REFRESH

	for i, room in ipairs(Rooms.list) do
		local locked, reason = Services.room_lock(room)

		self._locks[i] = locked and (reason or mod:localize("lock_generic")) or false
	end
end

Controller.set_visible = function (self, visible)
	local p = self._prefix

	for name, widget in pairs(self._view._widgets_by_name) do
		if string.sub(name, 1, #p) == p then
			widget.content.visible = visible
		end
	end
end

-- Every tile's name at ONE size, so the grid reads evenly: the largest size
-- at which each room's full name, or else its short name, fits its tile.
-- Rooms whose full name fits at that size show it; the rest show the short
-- name.
Controller._fit_names = function (self)
	local tile = self._spec.tile
	local renderer = self:_renderer()
	local rects = self._rects
	local names = {}

	for i, room in ipairs(Rooms.list) do
		names[i] = {
			full = mod:localize(room.name),
			short = mod:localize(room.short),
			max_w = rects and rects[i].w - tile.pad * 2 or self._spec.room.text_w,
		}
	end

	local key = ""

	for i = 1, #names do
		key = key .. names[i].full .. "|"
	end

	if self._fit.key == key then
		return self._fit
	end

	-- Among the sizes where every room has a name that fits, prefer the one
	-- that shows the most full names, giving up at most two points of size
	-- for it ("Mission Board" at 17 beats "Missions" at 18).
	local size, best_score

	for s = tile.name, tile.name_min, -1 do
		local all, full = true, 0

		for i = 1, #names do
			local n = names[i]

			if text_width(renderer, n.full, s) <= n.max_w then
				full = full + 1
			elseif text_width(renderer, n.short, s) > n.max_w then
				all = false

				break
			end
		end

		if all then
			local score = full * 10 + s

			if not best_score or score > best_score then
				size, best_score = s, score
			end

			if s <= tile.name - 2 then
				break
			end
		end
	end

	size = size or tile.name_min

	local fit = {
		key = key,
		size = size,
		text = {},
	}

	for i = 1, #names do
		local n = names[i]

		fit.text[i] = text_width(renderer, n.full, size) <= n.max_w and n.full or n.short
	end

	self._fit = fit

	return fit
end

Controller._fit_name = function (self, room)
	local fit = self:_fit_names()

	return fit.text[room.index], fit.size
end

-- A tile's status line at the largest size that fits; cut with an ellipsis as
-- a last resort, so it never wraps out of the tile.
Controller._fit_status = function (self, room, text)
	if text == "" then
		return text, self._spec.tile.status
	end

	local cache = self._fit_status_cache or {}

	self._fit_status_cache = cache

	local cached = cache[room.id]

	if cached and cached.key == text then
		return cached.text, cached.size
	end

	local tile = self._spec.tile
	local max_w = self._rects and self._rects[room.index].w - tile.pad * 2 or self._spec.room.status_w or self._spec.room.text_w
	local renderer = self:_renderer()
	local chosen, size = nil, tile.status_min or tile.status

	for s = tile.status, tile.status_min or tile.status, -1 do
		if text_width(renderer, text, s) <= max_w then
			chosen, size = text, s

			break
		end
	end

	chosen = chosen or ellipsize(renderer, text, size, max_w)
	cache[room.id] = {
		key = text,
		text = chosen,
		size = size,
	}

	return chosen, size
end

-- Spaces a tile's contract marks evenly around its centre.
Controller._place_marks = function (self, widget, total)
	total = total or 0

	if widget.content.marks_placed == total then
		return
	end

	widget.content.marks_placed = total

	local t = self._spec.tile
	local step = (t.mark or 7) + (t.mark_gap or 6)

	for i = 1, MAX_MARKS do
		local style = widget.style["mark_" .. i]

		if style then
			if style.horizontal_alignment == "right" then
				style.offset[1] = style.right_x - (total - i) * step
			elseif style.horizontal_alignment == "left" then
				style.offset[1] = style.left_x + (i - 1) * step
			else
				style.offset[1] = (i - (total + 1) / 2) * step
			end
		end
	end
end

-- ------------------------------------------------------------------ look

-- The Look tab, applied whenever it (or, for the class accent, the operative)
-- changes: the accent, the tiles' colours, the scan line's strength.
Controller._apply_look = function (self)
	local version = Theme and Theme.state.version or 0

	if version == self._look_version then
		return
	end

	self._look_version = version

	-- The accent, from the theme's highlight; the tiles' own colours come
	-- from the theme too (strategium_theme themes every widget on screen).
	Look.apply()

	-- The lettering may have changed: every fitted text is fitted again.
	self._fit = {}
	self._fit_status_cache = nil
	self._event_layout_key = nil
	self._wallet_key = nil

	local scan, scan_line = Look.scan()
	local scanned = {
		self:_w("map"),
	}

	for _, room in ipairs(Rooms.list) do
		scanned[#scanned + 1] = self:_w("room_" .. room.id)
	end

	for _, widget in ipairs(scanned) do
		if widget and widget.style.scan then
			widget.style.scan.color[1] = scan or 0
			widget.style.scan_line.color[1] = scan_line or 0
		end
	end
end

-- ------------------------------------------------------------------ living deck

local function living()
	return mod:get("living_deck") ~= false
end

-- Where the scan band is, in map units: its top and its height, or nil
-- between sweeps.
Controller._scan_band = function (self)
	local map = self._spec.map

	-- Only the deck plan has a plan to sweep.
	if not map or not Look.scan() then
		return nil
	end

	local band = map.scan_h or 56
	local t = self._clock % SCAN_PERIOD

	if t > SCAN_SWEEP then
		return nil
	end

	return -band + (map.h + band) * (t / SCAN_SWEEP), band
end

-- Clips the band to a rect (in map units) and places it in the widget's scan
-- passes. The gradient's bright end is its bottom, the leading edge.
local function place_scan(widget, top, band, rect_y, rect_h)
	local content, style = widget.content, widget.style
	local scan, line = style.scan, style.scan_line

	content.scan_on = false
	content.scan_line_on = false

	if not top or not scan then
		return
	end

	local from = math.max(top, rect_y)
	local to = math.min(top + band, rect_y + rect_h)

	if to <= from then
		return
	end

	content.scan_on = true
	scan.offset[2] = from - rect_y
	scan.size[2] = to - from
	scan.uvs[1][2] = (from - top) / band
	scan.uvs[2][2] = (to - top) / band

	local edge = top + band - 1

	if line and edge >= rect_y and edge < rect_y + rect_h then
		content.scan_line_on = true
		line.offset[2] = edge - rect_y
	end
end

Deck.place_scan = place_scan

Controller._update_living = function (self, dt)
	self._clock = self._clock + dt

	if self._opened then
		self._opened_t = self._opened_t - dt

		if self._opened_t <= 0 then
			self._opened = nil
		end
	end

	local top, band = self:_scan_band()
	local map = self:_w("map")

	if map then
		place_scan(map, top, band, 0, self._spec.map.h)
	end

	local pulse = living() and 0.5 + 0.5 * math.sin(self._clock * 2 * math.pi / PULSE_PERIOD) or 1

	for i, room in ipairs(Rooms.list) do
		local widget = self:_w("room_" .. room.id)

		if widget then
			local r = self._rects and self._rects[i]

			if r then
				place_scan(widget, top, band, r.y, r.h)
			end

			widget.content.pulse = pulse
			widget.content.flash = self._opened == i and math.max(0, self._opened_t / CLICK_FLASH) or 0
		end
	end
end

-- ------------------------------------------------------------------ update

Controller.update = function (self, dt, t)
	local visible = not self._host.visible or self._host.visible()

	self:set_visible(visible)

	if not visible then
		self._hovered = nil

		return
	end

	dt = dt or 0

	self:_apply_look()
	Services.load_icons()
	Hints.update(dt, Services.character_id(), function ()
		Services.refresh_journey(false)
	end)
	self:_refresh_locks(dt)

	if self._flash then
		self._flash_t = self._flash_t - dt

		if self._flash_t <= 0 then
			self._flash = nil
		end
	end

	local hovered

	for i, room in ipairs(Rooms.list) do
		local widget = self:_w("room_" .. room.id)

		if widget and widget.content.hotspot.is_hover and not widget.content.layout_hidden then
			hovered = i
		end
	end

	if hovered ~= self._hovered then
		self._hovered = hovered

		if hovered then
			Services.preload(Rooms.list[hovered])
		end
	end

	-- In the full view the mouse leads: whatever it points at becomes the
	-- keyboard focus too, so only one room is ever highlighted.
	if hovered and self._host.keyboard_focus then
		self._focused = hovered
	end

	local icons_ready = Services.icons_ready()

	for i, room in ipairs(Rooms.list) do
		local widget = self:_w("room_" .. room.id)

		if widget then
			local content = widget.content
			local lock = self._locks[i]
			local line, waiting, bright = Hints.get(room.hint, true)
			local marks_done, marks_total = Hints.marks(room.hint)

			if lock or not marks_total or marks_total > MAX_MARKS then
				marks_done, marks_total = nil, nil
			else
				line = nil
			end

			self:_place_marks(widget, marks_total)
			content.marks_done = marks_done
			content.marks_total = marks_total or 0

			local name, size = self:_fit_name(room, widget)
			local status, status_size = self:_fit_status(room, lock and mod:localize("status_locked") or line or "")

			content.name = name
			widget.style.name.font_size = size
			content.locked = not not lock
			content.status = status

			-- (The dock's slots have no status line: their card shows it.)
			if widget.style.status then
				widget.style.status.font_size = status_size
			end

			content.waiting = waiting
			content.bright = bright
			content.icon = (icons_ready or room.icon_from_menu) and room.icon or nil

			-- Without a status line (or marks) the icon and name centre on
			-- their own.
			if self._rects then
				local lone = content.status == "" and content.marks_total == 0
				local shift = lone and lone_shift(self._spec.tile) or 0

				widget.style.icon.offset[2] = self._spec.tile.icon_y + shift
				widget.style.name.offset[2] = self._spec.tile.name_y + shift
			end

			content.hotspot.is_selected = self:_driving() and i == self._focused or false
		end
	end

	-- What was queued is named while it searches; forgotten once it's over.
	if not Flow.is_busy() then
		self._queued_label = nil
	end

	local maelstrom_box = self:_w("qp_maelstrom")

	self._maelstrom_hover = maelstrom_box ~= nil and maelstrom_box.content.visible ~= false and maelstrom_box.content.hotspot.is_hover == true

	self:_update_rank_hold(dt)
	self:_update_living(dt)
	self:_update_maelstrom_pop(dt)
	self:_update_event(dt)
	self:_update_info()
	self:_update_quickplay()
	self:_update_wallet()
	Layouts.update(self, dt)
end

Controller._update_info = function (self)
	local info = self:_w("info")

	if not info then
		return
	end

	local room = self:shown_room()
	local content = info.content
	local strip = self:_w("event")

	-- On the panel the event strip takes the info line's place while no room
	-- is pointed at.
	if self._spec.event and self._spec.event.instead_of_info then
		info.content.visible = not (strip and strip.content.visible)
	end

	if room then
		local lock = self._locks[room.index]
		local line = Hints.get(room.hint)
		local detail = not lock and Hints.detail(room.hint)
		local desc = mod:localize(room.description)

		content.title = mod:localize(room.name)
		content.status = lock and "" or line or ""
		content.desc = lock or detail and desc .. " " .. detail or desc
		content.locked = not not lock
	else
		content.title = mod:localize("info_idle_title")
		content.status = ""
		content.desc = mod:localize("info_idle_desc")
		content.locked = false
	end

	local open = self:_w("open_button")

	if open then
		local target = room or self:focused_room()

		open.content.original_text = upper(mod:localize("button_open", mod:localize(target.name)))
		open.content.hotspot.disabled = not not self._locks[target.index]
	end
end

-- The colour a level is drawn in on the board, as text markup.
local function level_markup(level, text)
	local color = level and level.color

	if not color then
		return text
	end

	return string.format("{#color(%d,%d,%d)}%s{#reset()}", color[2], color[3], color[4], text)
end

-- Fits text to two lines of a box, cutting the end with an ellipsis.
local function two_lines(renderer, text, font_size, width)
	local room = width * 2 * 0.92

	if text_width(renderer, text, font_size) <= room then
		return text
	end

	return ellipsize(renderer, text, font_size, room)
end

-- Pointing at the MAELSTROM box opens the pop-up. Ticked, it lists the
-- missions at the chosen level (one of them will be picked); unticked, every
-- level's.
Controller._update_maelstrom_pop = function (self, dt)
	local pop = self:_w("maelstrom_pop")
	local m = self._spec.maelstrom_pop

	if not pop or not m then
		return
	end

	pop.content.visible = self._maelstrom_hover

	if not self._maelstrom_hover then
		self._pop_t = 0

		return
	end

	self._pop_t = (self._pop_t or 0) - (dt or 0)

	if self._pop_t > 0 then
		return
	end

	self._pop_t = POP_REFRESH

	local levels = DangerSettings.danger_levels
	local ticked = D.maelstrom and levels[self._danger]
	local missions, title

	if ticked then
		missions = Board.maelstrom_missions(self._danger)
		title = mod:localize("maelstrom_title", mod:localize("danger_" .. ticked.name))
	else
		missions = Board.maelstrom_missions()
		title = mod:localize("maelstrom_title_all")

		table.sort(missions, function (a, b)
			local da, db = Board.danger_of(a) or 0, Board.danger_of(b) or 0

			if da ~= db then
				return da < db
			end

			return (tonumber(a.expiry) or 0) < (tonumber(b.expiry) or 0)
		end)
	end

	local renderer = self:_renderer()
	local content, style = pop.content, pop.style
	local shown = math.min(#missions, m.max)
	local more = #missions > m.max or #missions == 0
	local packages = Managers.package
	local ok_icons, icons = pcall(function ()
		return packages and packages:has_loaded(BOARD_PACKAGE)
	end)
	local text_w = m.w - m.pad * 2 - m.icon - m.icon_gap

	content.title = title
	content.count = #missions > 0 and mod:localize("maelstrom_count", #missions) or ""

	for i = 1, m.max do
		local mission = i <= shown and missions[i]

		if mission then
			local about = Board.describe(mission)
			local head = about.name

			if not ticked then
				local level = levels[Board.danger_of(mission)]

				head = mod:localize("maelstrom_line", level_markup(level, mod:localize("danger_" .. level.name)), about.name)
			end

			content["head_" .. i] = head
			content["time_" .. i] = about.left and mod:localize("event_time_left", Hints.duration(about.left)) or ""
			content["modifiers_" .. i] = two_lines(renderer, about.modifiers or about.title or "", m.small, text_w)
			content["icon_" .. i] = ok_icons and icons and about.icon or nil
		else
			content["head_" .. i] = ""
			content["time_" .. i] = ""
			content["modifiers_" .. i] = ""
			content["icon_" .. i] = nil
		end
	end

	if #missions == 0 then
		content.more = mod:localize("status_no_maelstrom")
	elseif more then
		content.more = mod:localize("maelstrom_more", #missions - m.max)
	else
		content.more = ""
	end

	style.more.offset[2] = m.pad + m.header_h + shown * m.entry_h

	-- The box fits what it lists and grows upward from the MAELSTROM box.
	local h = maelstrom_pop_height(m, shown, more)

	if h ~= self._pop_h then
		self._pop_h = h

		local q = self._spec.quickplay_row
		local l = quickplay_layout(q)
		local id = self._prefix .. "maelstrom_pop"

		self._view:_set_scenegraph_size(id, m.w, h)
		self._view:_set_scenegraph_position(id, q.x + l.toggle + l.toggle_w - m.w, q.y - m.gap - h)
	end
end

-- ------------------------------------------------------------------ event strip

-- Lays the strip out for its two shapes (with or without Play Event): text
-- boxes, bar width and tick positions. Only when something changed.
-- Two columns when Play Event sits beside the text: name and time left, the
-- challenge and its numbers, and the bar all end at the button's left edge,
-- and the button is centred down the strip.
Controller._layout_event = function (self, widget, event, with_button)
	local e = self._spec.event
	local renderer = self:_renderer()
	local beside = with_button and not e.button_below
	local right = beside and e.button.x - e.pad or e.w - e.pad
	local content_w = right - e.pad
	local key = table.concat({
		event.name,
		event.objective,
		event.numbers,
		event.time,
		tostring(event.next_reward),
		tostring(with_button),
	}, "|")

	if key == self._event_layout_key then
		return
	end

	self._event_layout_key = key

	local style, content = widget.style, widget.content
	local time_w = text_width(renderer, content.time or "", e.small)
	local numbers_w = text_width(renderer, event.numbers, e.small)
	local title_w = content_w - time_w - e.pad

	content.title = ellipsize(renderer, event.name, e.title, title_w)
	style.title.size[1] = title_w
	style.time.size[1] = right
	style.numbers.size[1] = right

	if (e.objective_lines or 1) > 1 then
		content.objective = event.objective
		style.objective.size[1] = content_w
	else
		local objective_w = content_w - numbers_w - e.pad

		content.objective = ellipsize(renderer, event.objective, e.small, objective_w)
		style.objective.size[1] = objective_w
	end

	-- The next reward: on the panel it shares the bar's row (the bar gives up
	-- the room, never below 55% of the column); in the full view it shares
	-- the numbers' row.
	local reward_font = e.reward_font or e.small
	local bar_w = content_w

	if event.next_reward then
		if e.reward_beside_bar then
			content.reward = ellipsize(renderer, event.next_reward, reward_font, math.floor(content_w * (e.reward_share or 0.45)) - e.pad)
			style.reward.size[1] = right
			bar_w = content_w - text_width(renderer, content.reward, reward_font) - e.pad
		else
			local reward_w = content_w - numbers_w - e.pad

			content.reward = ellipsize(renderer, event.next_reward, reward_font, reward_w)
			style.reward.size[1] = reward_w
		end
	else
		content.reward = ""
	end

	bar_w = math.floor(bar_w)
	style.bar_background.size[1] = bar_w
	style.bar_fill.size[1] = math.floor(bar_w * (event.fraction or 0))
	content.fraction = event.fraction

	for i = 1, EVENT_TICKS do
		local tick = event.ticks[i]

		content["tick_" .. i] = tick
		style["tick_" .. i].offset[1] = e.pad + math.floor(bar_w * (tick or 0))
	end
end

Controller._update_event = function (self, dt)
	local widget = self:_w("event")
	local e = self._spec.event

	if not widget or not e then
		return
	end

	self._event_t = self._event_t - dt

	if self._event_t <= 0 then
		self._event_t = EVENT_REFRESH
		self._event = Hints.event()
		self._event_missions = self._event and #Board.event_missions() or 0
	end

	local event = self._event
	-- The strip stays put while an event is on: pointing at rooms doesn't
	-- swap it out for the info line (that swapping felt jumpy).
	local show = event ~= nil
	local play = self:_w("event_play")

	widget.content.visible = show

	if play then
		play.content.visible = show and self._event_missions > 0
	end

	if not show then
		return
	end

	local with_button = play and play.content.visible or false
	local content = widget.content

	content.time = event.time
	content.numbers = event.numbers

	if play then
		play.content.hotspot.disabled = Flow.is_busy()
	end

	self:_layout_event(widget, event, with_button)
end

-- ------------------------------------------------------------------ quickplay

-- A button's label at its own size, or a little smaller until it fits:
-- Quickplay and the Meat Grinder share one button's place, and "PLAY
-- MAELSTROM" runs wider than half of it. Buttons draw in the game's font,
-- whatever the theme's lettering.
local BUTTON_PAD = 24
local BUTTON_SHRINK = 6

Deck.BUTTON_PAD = BUTTON_PAD
Deck.BUTTON_SHRINK = BUTTON_SHRINK

local function plain_width(ui_renderer, text, font_size)
	local estimate = estimate_width(text, font_size)

	if ui_renderer then
		local ok, width = pcall(UIRenderer.text_size, ui_renderer, text, FONT, font_size)

		if ok and type(width) == "number" then
			return math.max(width, estimate)
		end
	end

	return estimate
end

Controller._fit_button = function (self, widget, text, entry)
	local content = widget.content

	content.original_text = text

	if content.strategium_fitted == text or not entry then
		return
	end

	content.strategium_fitted = text

	local base = entry.font or 22
	local room = entry.size[1] - BUTTON_PAD
	local size = base

	while size > base - BUTTON_SHRINK and plain_width(self:_renderer(), text, size) > room do
		size = size - 1
	end

	widget.style.text.font_size = size
end

-- At Havoc the Maelstrom box steps aside for the rank: [-] RANK 40 [+].
Controller._update_rank = function (self, havoc, locked)
	local box = self:_w("qp_maelstrom")
	local down, text, up = self:_w("qp_rank_down"), self:_w("qp_rank"), self:_w("qp_rank_up")

	if box then
		box.content.visible = not havoc
	end

	if not (down and text and up) then
		return
	end

	local rank = Flow.havoc_rank()

	text.content.text = upper(mod:localize("havoc_rank", rank))
	text.content.visible = havoc
	down.content.visible = havoc
	up.content.visible = havoc
	down.content.hotspot.disabled = locked or rank <= 1
	up.content.hotspot.disabled = locked or rank >= Flow.havoc_max()
end

Controller._update_quickplay = function (self)
	local levels = DangerSettings.danger_levels
	local max = self:_max_danger()
	local set, list = self:_update_maelstrom()
	local level = levels[self._danger]
	local name = self:_w("qp_name")
	local pips = self:_w("qp_pips")
	local button = self:_w("qp_button")
	local grinder = self:_w("grinder_button")
	local status = self:_w("status")
	local state = Flow.party_state()
	local busy = Flow.is_busy()
	local launching = Flow.launching()
	local maelstrom = D.maelstrom
	local havoc = self._danger == Flow.HAVOC

	if name and havoc then
		name.content.text = upper(havoc_name())
	elseif name and level then
		name.content.text = upper(mod:localize("danger_" .. level.name))
	end

	if pips then
		pips.content.danger = self._danger
		pips.content.max_danger = max
		pips.content.havoc = havoc
	end

	self:_update_rank(havoc, busy or launching)

	local left, right = self:_w("qp_left"), self:_w("qp_right")
	local lowest, highest = 1, Flow.HAVOC

	if maelstrom and #list > 0 then
		lowest, highest = list[1], list[#list]
	end

	if left then
		left.content.hotspot.disabled = busy or launching or self._danger <= lowest
	end

	if right then
		right.content.hotspot.disabled = busy or launching or self._danger >= highest
	end

	if button then
		local text

		if state == "matchmaking" then
			text = mod:localize("button_cancel_search")
		elseif busy then
			text = mod:localize("button_joining")
		elseif maelstrom then
			text = mod:localize("button_play_maelstrom")
		else
			text = mod:localize("quickplay")
		end

		self:_fit_button(button, upper(text), self._spec.quickplay_button)
		-- (nothing queues for Havoc; a search already running can still be
		-- cancelled)
		button.content.hotspot.disabled = state ~= "matchmaking" and (busy or havoc) or launching
	end

	local grinder_lock, grinder_arg
	local grinder_hover = false

	if grinder then
		self:_fit_button(grinder, upper(launching and mod:localize("button_starting") or grinder_name()), self._spec.grinder_button)
		grinder.content.hotspot.disabled = busy or launching
		grinder_hover = grinder.content.hotspot.is_hover == true

		if grinder_hover then
			grinder_lock, grinder_arg = Flow.grinder_lock(Services.profile())
		end
	end

	if status then
		local text = self._flash

		if not text then
			if state == "matchmaking" then
				text = self._queued_label and mod:localize("status_searching_for", self._queued_label) or mod:localize("status_searching")
			elseif state == "matchmaking_acceptance_vote" then
				text = mod:localize("status_vote")
			elseif busy then
				text = mod:localize("status_joining")
			elseif launching then
				text = mod:localize("status_starting")
			elseif grinder_hover and grinder_lock then
				text = mod:localize(grinder_lock, grinder_arg)
			elseif grinder_hover and (level or havoc) then
				text = mod:localize("status_grinder", grinder_name(), self:_level_name(self._danger))
			elseif havoc then
				text = mod:localize("status_havoc")
			elseif max and self._danger > max then
				text = mod:localize("status_difficulty_locked")
			elseif maelstrom and set[self._danger] and level then
				local count = #Board.maelstrom_missions(self._danger)
				local danger_name = mod:localize("danger_" .. level.name)

				text = count == 1 and mod:localize("status_maelstrom_one", danger_name) or mod:localize("status_maelstrom_many", danger_name, count)
			else
				text = self._spec.idle_status and mod:localize(self._spec.idle_status) or ""
			end
		end

		status.content.text = text
	end
end

-- Four currencies, each icon + amount, centred as one group.
Controller._update_wallet = function (self)
	local wallet = self:_w("wallet")
	local spec = self._spec.wallet

	if not wallet or not spec then
		return
	end

	local cache = Hints.cache.wallet
	local texts = {}

	for i, kind in ipairs(WALLET_KINDS) do
		texts[i] = cache[kind] and Hints.group_digits(cache[kind]) or "-"
	end

	local key = table.concat(texts, "|")

	if key == self._wallet_key then
		return
	end

	self._wallet_key = key

	local renderer = self:_renderer()
	local widths, total = {}, 0

	for i = 1, #texts do
		widths[i] = text_width(renderer, texts[i], spec.font, true)
		total = total + spec.icon_w + spec.icon_gap + widths[i]
	end

	total = total + spec.gap * (#texts - 1)

	local x = (spec.w - total) / 2

	for i = 1, #texts do
		wallet.content["amount_" .. i] = texts[i]
		wallet.style["icon_" .. i].offset[1] = x
		wallet.style["amount_" .. i].offset[1] = x + spec.icon_w + spec.icon_gap
		x = x + spec.icon_w + spec.icon_gap + widths[i] + spec.gap
	end
end

Deck.Controller = Controller

return Deck
