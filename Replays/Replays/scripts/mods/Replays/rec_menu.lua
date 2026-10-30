local mod = get_mod("Replays")
local FS = mod.rec.fs
local S = mod.rec.serialize

local M = {}

M.CLASS_NAME = "HudElementReplaysMenu"
M.FILENAME = "Replays/scripts/mods/Replays/rec_menu_element"
M.SPEED_MIN = 0.05
M.SPEED_MAX = 6
M.SPEED_STEP = 0.05
M.POLL_EVERY = 0.25
M.LAYOUT_FILE = "playback_menu_layout.lua"
M.HIDDEN_IN_GROUPS = {
	disabled = true,
	popup = true,
	prologue_cutscene = true,
	cutscene = true,
	in_hub_view = true,
	in_view = true,
	testify = true,
}

M.DEFAULTS = {
	width = 490,
	padding = 23,
	title_height = 34,
	row_height = 33,
	row_gap = 20,
	border = 2,
	layer = 909,
	font_type = "proxima_nova_bold",
	font_size = 16,
	title_font_size = 19,
	title_text = "Replay Menu",
	close_size = 22,
	speed_button_width = 22,
	speed_track_width = 160,
	speed_label_width = 46,
	speed_handle_width = 12,
	speed_track_height = 9,
	progress_height = 7,
	progress_segments = 1,
	progress_gap = 2,
	button_width = 70,
	pause_width = 106,
	button_gap = 9,
	fit_margin = 8,
	arrow_width = 56,
	idle_alpha = 0.3,
	idle_delay = 7.0909,
	fade_speed = 4,
	tooltip_width = 83,
	tooltip_height = 28,
	colors = {
		background = { 225, 10, 18, 12 },
		border = { 255, 58, 104, 64 },
		title_bar = { 240, 18, 36, 22 },
		title_text = { 255, 196, 236, 196 },
		text = { 255, 170, 220, 170 },
		button = { 255, 22, 44, 27 },
		button_hover = { 255, 40, 82, 50 },
		button_pressed = { 255, 70, 130, 80 },
		button_text = { 255, 190, 235, 190 },
		button_active = { 255, 55, 110, 62 },
		close_hover = { 255, 150, 40, 40 },
		track = { 255, 26, 48, 30 },
		handle = { 255, 120, 210, 130 },
		progress_empty = { 255, 28, 50, 32 },
		progress_fill = { 255, 110, 200, 120 },
		tooltip_background = { 235, 8, 16, 10 },
		tooltip_text = { 255, 200, 240, 200 },
	},
}

M.state = {
	open = false,
	dragging = nil,
	pressed = nil,
	hover = nil,
	over_window = false,
	alpha = 1,
	last_click = -math.huge,
	t = 0,
	x = nil,
	y = nil,
	drag_dx = 0,
	drag_dy = 0,
	seek_frac = nil,
	hover_frac = nil,
	cursor_pushed = false,
	poll_wait = 0,
	layout_text = nil,
	layout = nil,
	was_playing = false,
}

function M.play()
	return mod.rec.playback
end

function M.merge(base, over)
	local out = {}

	for k, v in pairs(base) do
		if type(v) == "table" then
			local copy = {}

			for i, c in pairs(v) do
				copy[i] = c
			end

			out[k] = copy
		else
			out[k] = v
		end
	end

	if type(over) ~= "table" then
		return out
	end

	for k, v in pairs(over) do
		local default = base[k]

		if k == "colors" and type(v) == "table" then
			for name, color in pairs(v) do
				if out.colors[name] and M.is_color(color) then
					out.colors[name] = { color[1], color[2], color[3], color[4] }
				end
			end
		elseif default ~= nil and type(v) == type(default) and type(v) ~= "table" and (k ~= "font_type" or Managers.font:data_by_type(v) ~= nil) then
			out[k] = v
		end
	end

	return out
end

function M.is_color(c)
	return type(c) == "table" and #c == 4 and type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number" and type(c[4]) == "number"
end

function M.layout()
	local layout = M.state.layout

	if not layout then
		layout = M.merge(M.DEFAULTS, nil)
		M.state.layout = layout
	end

	return layout
end

function M.layout_path()
	local base = FS and FS.appdata_dir and FS.appdata_dir()

	if not base then
		return nil
	end

	return base .. "/replays/" .. M.LAYOUT_FILE
end

function M.read_layout_file(text)
	if text == M.state.layout_text then
		return false
	end

	M.state.layout_text = text

	local over = text and S and S.decode(text) or nil

	M.state.layout = M.merge(M.DEFAULTS, type(over) == "table" and over or nil)

	return true
end

function M.poll_layout(dt)
	local st = M.state

	st.poll_wait = st.poll_wait - (tonumber(dt) or 0)

	if st.poll_wait > 0 then
		return false
	end

	st.poll_wait = M.POLL_EVERY

	local path = M.layout_path()

	if not path then
		return false
	end

	return M.read_layout_file(FS.read_all(path))
end

function M.round_speed(v)
	v = math.floor(v / M.SPEED_STEP + 0.5) * M.SPEED_STEP

	return math.max(M.SPEED_MIN, math.min(M.SPEED_MAX, v))
end

function M.speed_from_frac(frac)
	frac = math.max(0, math.min(1, frac))

	return M.round_speed(M.SPEED_MIN + frac * (M.SPEED_MAX - M.SPEED_MIN))
end

function M.frac_from_speed(speed)
	return (speed - M.SPEED_MIN) / (M.SPEED_MAX - M.SPEED_MIN)
end

function M.format_time(seconds)
	seconds = math.max(0, math.floor((tonumber(seconds) or 0) + 0.5))

	local h = math.floor(seconds / 3600)
	local m = math.floor((seconds % 3600) / 60)
	local s = seconds % 60

	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end

	return string.format("%02d:%02d", m, s)
end

function M.format_speed(speed)
	return tostring(math.floor(speed * 100 + 0.5)) .. " %"
end

function M.height(L)
	return L.title_height + L.padding * 2 + L.row_height * 5 + L.row_gap * 4
end

function M.default_position(L, screen_w, screen_h)
	return math.floor((screen_w - L.width) / 2), 80
end

function M.clamp_position(L, x, y, screen_w, screen_h)
	local h = M.height(L)

	x = math.max(0, math.min(x, screen_w - L.width))
	y = math.max(0, math.min(y, screen_h - h))

	return x, y
end

function M.geometry(L, x, y)
	local g = {}
	local w = L.width
	local pad = L.padding
	local rh = L.row_height
	local inner = w - pad * 2

	g.window = { x, y, w, M.height(L) }
	g.title = { x, y, w, L.title_height }
	g.close = { x + w - pad - L.close_size, y + (L.title_height - L.close_size) / 2, L.close_size, L.close_size }

	local row = y + L.title_height + pad
	local speed_block = L.speed_button_width * 2 + L.speed_track_width + L.speed_label_width + L.button_gap * 3
	local right = x + w - pad

	g.time_text = { x + pad, row, inner - speed_block - L.button_gap, rh }
	g.speed_label = { right - L.speed_label_width, row, L.speed_label_width, rh }
	g.speed_plus = { g.speed_label[1] - L.button_gap - L.speed_button_width, row, L.speed_button_width, rh }
	g.speed_track = { g.speed_plus[1] - L.button_gap - L.speed_track_width, row, L.speed_track_width, rh }
	g.speed_minus = { g.speed_track[1] - L.button_gap - L.speed_button_width, row, L.speed_button_width, rh }

	row = row + rh + L.row_gap
	g.progress = { x + pad, row + (rh - L.progress_height) / 2, inner, L.progress_height }
	g.progress_hit = { x + pad, row, inner, rh }

	row = row + rh + L.row_gap

	local transport = L.button_width * 4 + L.pause_width + L.button_gap * 4
	local tx = x + (w - transport) / 2

	g.back60 = { tx, row, L.button_width, rh }
	g.back10 = { tx + L.button_width + L.button_gap, row, L.button_width, rh }
	g.pause = { g.back10[1] + L.button_width + L.button_gap, row, L.pause_width, rh }
	g.fwd10 = { g.pause[1] + L.pause_width + L.button_gap, row, L.button_width, rh }
	g.fwd60 = { g.fwd10[1] + L.button_width + L.button_gap, row, L.button_width, rh }

	row = row + rh + L.row_gap
	g.prev = { x + pad, row, L.arrow_width, rh }
	g.next = { right - L.arrow_width, row, L.arrow_width, rh }
	g.name = { g.prev[1] + L.arrow_width + L.button_gap, row, g.next[1] - L.button_gap - (g.prev[1] + L.arrow_width + L.button_gap), rh }

	row = row + rh + L.row_gap

	local toggles = #M.TOGGLES
	local toggle_w = (inner - L.button_gap * (toggles - 1)) / toggles

	for i = 1, toggles do
		g[M.TOGGLES[i]] = { x + pad + (i - 1) * (toggle_w + L.button_gap), row, toggle_w, rh }
	end

	return g
end

M.TOGGLES = { "freecam", "thirdperson", "hud", "outlines" }
M.TOGGLE_SET = { freecam = true, thirdperson = true, hud = true, outlines = true }

M.HIT_ORDER = {
	"close",
	"speed_minus", "speed_track", "speed_plus",
	"progress_hit",
	"back60", "back10", "pause", "fwd10", "fwd60",
	"prev", "next",
	"freecam", "thirdperson", "hud", "outlines",
	"title",
}

M.BUTTONS = {
	close = true,
	speed_minus = true,
	speed_plus = true,
	back60 = true,
	back10 = true,
	pause = true,
	fwd10 = true,
	fwd60 = true,
	freecam = true,
	prev = true,
	next = true,
	thirdperson = true,
	hud = true,
	outlines = true,
}

function M.inside(rect, cx, cy)
	return rect ~= nil and cx >= rect[1] and cx <= rect[1] + rect[3] and cy >= rect[2] and cy <= rect[2] + rect[4]
end

function M.hit(g, cx, cy)
	for i = 1, #M.HIT_ORDER do
		local id = M.HIT_ORDER[i]

		if M.inside(g[id], cx, cy) then
			return id
		end
	end

	return nil
end

function M.duration()
	local play = M.play()
	local reader = play and play.reader
	local ticks = reader and reader.tick_count or 0

	return ticks * (play and play.tick_period or 0)
end

function M.current_time()
	local play = M.play()

	return play and play.time or 0
end

function M.view_name()
	local play = M.play()

	if not play then
		return ""
	end

	if play.pov_mode == "free" then
		return "Free Camera"
	end

	if play.pov_mode == "follow" and play.follow_eid and play.follow_name then
		return tostring(play.follow_name(play.follow_eid))
	end

	if play.viewer_name then
		local name = play.viewer_name()

		if name then
			return tostring(name)
		end
	end

	return ""
end

function M.act(id)
	local X = mod.rec.compat

	if X and X.as_game then
		return X.as_game(M.act_now, id)
	end

	return M.act_now(id)
end

function M.act_now(id)
	local play = M.play()

	if not play then
		return false
	end

	if id == "close" then
		M.close_with_notice()
	elseif id == "speed_minus" then
		play.set_speed(play.speed() - M.SPEED_STEP)
	elseif id == "speed_plus" then
		play.set_speed(play.speed() + M.SPEED_STEP)
	elseif id == "back60" then
		play.skip(-60)
	elseif id == "back10" then
		play.skip(-10)
	elseif id == "fwd10" then
		play.skip(10)
	elseif id == "fwd60" then
		play.skip(60)
	elseif id == "pause" then
		play.toggle_pause()
	elseif id == "freecam" then
		if play.pov_mode ~= "free" then
			M.close_with_notice()
		end

		play.toggle_free_cam()
	elseif id == "thirdperson" then
		play.cycle_view_style()
	elseif id == "hud" then
		local ui = mod.rec.ui

		if ui then
			ui.toggle_hud()
		end
	elseif id == "outlines" then
		mod.flip_outlines()
	elseif id == "prev" then
		play.cycle_pov(-1)
	elseif id == "next" then
		play.cycle_pov(1)
	else
		return false
	end

	return true
end

function M.set_open(open)
	local st = M.state

	open = open and true or false

	if st.open == open then
		return false
	end

	st.open = open
	st.dragging = nil
	st.pressed = nil
	st.seek_frac = nil
	st.hover_frac = nil
	st.alpha = 1
	st.last_click = st.t
	st.poll_wait = 0

	return true
end

function M.toggle()
	local play = M.play()

	if not play or play.state ~= "playing" then
		return false
	end

	local settings = mod.settings

	if settings and settings.playback_menu == false then
		return false
	end

	return M.set_open(not M.state.open)
end

function M.menu_key_bound()
	local keys = mod.get and mod:get("playback_menu_keybind")

	return type(keys) == "table" and keys[1] ~= nil
end

function M.close_with_notice()
	local was_open = M.state.open

	M.set_open(false)

	if was_open and not M.menu_key_bound() then
		mod:notify(mod:localize("menu_key_unbound"))
	end
end

function M.tick(dt)
	local st = M.state
	local play = M.play()
	local playing = play ~= nil and play.state == "playing"

	st.t = st.t + (tonumber(dt) or 0)

	if playing and not st.was_playing then
		local settings = mod.settings

		M.set_open(not settings or settings.playback_menu ~= false)
	elseif not playing and st.was_playing then
		M.set_open(false)
	end

	if playing then
		local settings = mod.settings

		if settings and settings.playback_menu == false and st.open then
			M.set_open(false)
		end
	end

	if not (st.open and playing) then
		M.pop_cursor()
	end

	st.was_playing = playing
end

function M.saved_position()
	local saved = mod.get and mod:get("playback_menu_position")

	if type(saved) == "table" and type(saved[1]) == "number" and type(saved[2]) == "number" then
		return saved[1], saved[2]
	end

	return nil, nil
end

function M.save_position(x, y)
	if mod.set then
		mod:set("playback_menu_position", { math.floor(x), math.floor(y) })
	end
end

function M.position(L, screen_w, screen_h)
	local st = M.state

	if not st.x then
		local x, y = M.saved_position()

		if not x then
			x, y = M.default_position(L, screen_w, screen_h)
		end

		st.x, st.y = x, y
	end

	st.x, st.y = M.clamp_position(L, st.x, st.y, screen_w, screen_h)

	return st.x, st.y
end

function M.handle_input(dt, cx, cy, pressed, held, released, screen_w, screen_h)
	local st = M.state
	local L = M.layout()
	local x, y = M.position(L, screen_w, screen_h)
	local g = M.geometry(L, x, y)
	local play = M.play()

	st.hover = cx and M.hit(g, cx, cy) or nil
	st.over_window = cx ~= nil and M.inside(g.window, cx, cy)
	st.hover_frac = nil

	if cx and (st.hover == "progress_hit" or st.dragging == "seek") then
		st.hover_frac = math.max(0, math.min(1, (cx - g.progress[1]) / g.progress[3]))
	end

	if pressed and cx then
		if st.over_window then
			st.last_click = st.t
		end

		local id = st.hover

		st.pressed = id

		if id == "title" then
			st.dragging = "window"
			st.drag_dx = cx - x
			st.drag_dy = cy - y
		elseif id == "speed_track" then
			st.dragging = "speed"
		elseif id == "progress_hit" then
			st.dragging = "seek"
			st.seek_frac = st.hover_frac
		elseif not id and not st.over_window and play and play.view_style == "maya" then
			st.dragging = "orbit"
		end
	end

	if st.dragging and cx then
		if st.dragging == "window" then
			st.x, st.y = M.clamp_position(L, cx - st.drag_dx, cy - st.drag_dy, screen_w, screen_h)
		elseif st.dragging == "speed" and play then
			local frac = (cx - g.speed_track[1]) / g.speed_track[3]
			local wanted = M.speed_from_frac(frac)

			if wanted ~= play.speed() then
				play.set_speed(wanted)
			end
		elseif st.dragging == "seek" then
			st.seek_frac = st.hover_frac
		end
	end

	if released or (st.dragging and not held) then
		local dragging = st.dragging
		local pressed_id = st.pressed

		st.dragging = nil
		st.pressed = nil

		if dragging == "window" then
			M.save_position(st.x, st.y)
		elseif dragging == "seek" then
			local frac = st.seek_frac

			st.seek_frac = nil

			if frac and play then
				local target = frac * M.duration()

				play.skip(target - M.current_time())
			end
		elseif pressed_id and M.BUTTONS[pressed_id] and st.hover == pressed_id then
			M.act(pressed_id)
		end
	end

	local want = 1

	if not st.over_window and not st.dragging and st.t - st.last_click >= L.idle_delay then
		want = L.idle_alpha
	end

	local step = L.fade_speed * (tonumber(dt) or 0)

	if st.alpha < want then
		st.alpha = math.min(want, st.alpha + step)
	else
		st.alpha = math.max(want, st.alpha - step)
	end

	return g
end

function M.button_color(L, id)
	local st = M.state
	local c = L.colors

	if st.pressed == id and st.hover == id then
		return c.button_pressed
	elseif st.hover == id then
		return id == "close" and c.close_hover or c.button_hover
	end

	return c.button
end

function M.draw_model(L, g)
	local play = M.play()
	local st = M.state
	local items = {}
	local c = L.colors

	local function rect(r, color, layer)
		items[#items + 1] = { "rect", r[1], r[2], r[3], r[4], color, layer or 0 }
	end

	local function text(r, s, color, size, layer, fit)
		items[#items + 1] = { "text", r[1], r[2], r[3], r[4], color, layer or 2, s, size or L.font_size, fit }
	end

	local win = g.window
	local b = L.border

	rect({ win[1] - b, win[2] - b, win[3] + b * 2, win[4] + b * 2 }, c.border, 0)
	rect(win, c.background, 1)
	rect(g.title, c.title_bar, 2)
	text({ g.title[1] + L.padding, g.title[2], g.title[3] - L.padding * 2 - L.close_size, g.title[4] }, L.title_text, c.title_text, L.title_font_size, 3)
	rect(g.close, M.button_color(L, "close"), 3)
	text(g.close, "x", c.button_text, L.font_size, 4)

	local now = st.seek_frac and st.seek_frac * M.duration() or M.current_time()

	text(g.time_text, "Time: " .. M.format_time(now) .. " / " .. M.format_time(M.duration()), c.text, L.font_size, 3)

	local speed = play and play.speed() or 1

	rect(g.speed_minus, M.button_color(L, "speed_minus"), 2)
	text(g.speed_minus, "<", c.button_text, L.font_size, 3)
	rect(g.speed_plus, M.button_color(L, "speed_plus"), 2)
	text(g.speed_plus, ">", c.button_text, L.font_size, 3)

	local track = g.speed_track
	local ty = track[2] + (track[4] - L.speed_track_height) / 2

	rect({ track[1], ty, track[3], L.speed_track_height }, c.track, 2)

	local hx = track[1] + M.frac_from_speed(speed) * (track[3] - L.speed_handle_width)

	rect({ hx, track[2] + 3, L.speed_handle_width, track[4] - 6 }, st.dragging == "speed" and c.button_pressed or c.handle, 3)
	text(g.speed_label, M.format_speed(speed), c.text, L.font_size, 3)

	local p = g.progress
	local segments = math.max(1, math.floor(L.progress_segments))
	local gap = L.progress_gap
	local seg_w = (p[3] - gap * (segments - 1)) / segments
	local duration = M.duration()
	local frac = duration > 0 and math.max(0, math.min(1, M.current_time() / duration)) or 0
	local filled = frac * segments

	for i = 0, segments - 1 do
		local sx = p[1] + i * (seg_w + gap)

		rect({ sx, p[2], seg_w, p[4] }, c.progress_empty, 2)

		local part = math.max(0, math.min(1, filled - i))

		if part > 0 then
			rect({ sx, p[2], seg_w * part, p[4] }, c.progress_fill, 3)
		end
	end

	local tip = st.seek_frac or st.hover_frac

	if tip and duration > 0 then
		local tx = p[1] + tip * p[3] - L.tooltip_width / 2
		local tr = { math.max(win[1], math.min(tx, win[1] + win[3] - L.tooltip_width)), p[2] - L.tooltip_height - 4, L.tooltip_width, L.tooltip_height }

		rect(tr, c.tooltip_background, 6)
		text(tr, M.format_time(tip * duration), c.tooltip_text, L.font_size, 7)
	end

	local labels = {
		back60 = "<<",
		back10 = "<",
		pause = play and play.paused and "Resume" or "Pause",
		fwd10 = ">",
		fwd60 = ">>",
		prev = "<",
		next = ">",
		freecam = "Freecam",
		thirdperson = M.third_person_label(play),
		hud = "HUD",
		outlines = "Outlines",
	}

	for _, id in ipairs({ "back60", "back10", "pause", "fwd10", "fwd60", "prev", "next", "freecam", "thirdperson", "hud", "outlines" }) do
		local color = M.button_color(L, id)

		if st.hover ~= id and M.button_lit(play, id) then
			color = c.button_active
		end

		rect(g[id], color, 2)
		text(g[id], labels[id], c.button_text, L.font_size, 3, M.TOGGLE_SET[id] == true)
	end

	rect(g.name, c.track, 2)
	text(g.name, M.view_name(), c.text, L.font_size, 3)

	return items
end

M.THIRD_PERSON_LABELS = {
	third = "Thirdperson",
	maya = "Thirdperson Mayamode",
}

function M.third_person_label(play)
	return play and M.THIRD_PERSON_LABELS[play.view_style] or M.THIRD_PERSON_LABELS.third
end

function M.button_lit(play, id)
	if not play then
		return false
	end

	if id == "freecam" then
		return play.pov_mode == "free"
	elseif id == "thirdperson" then
		return play.view_style ~= nil and play.pov_mode ~= "free"
	elseif id == "hud" then
		local ui = mod.rec.ui

		return ui ~= nil and ui.hud_hidden ~= true
	elseif id == "outlines" then
		local settings = mod.settings

		return settings ~= nil and settings.player_outlines == true
	end

	return false
end

M.fit_sizes = {}

function M.fitted_size(ui_renderer, UIRenderer, text, size, width)
	local L = M.layout()
	local key = table.concat({ tostring(text), tostring(size), tostring(width), tostring(ui_renderer.scale) }, "|")
	local fitted = M.fit_sizes[key]

	if not fitted then
		fitted = UIRenderer.scaled_font_size_by_width(ui_renderer, text, L.font_type, size, math.max(1, width - L.fit_margin))
		M.fit_sizes[key] = fitted
	end

	return fitted
end

function M.render(ui_renderer, render_settings, items, layer)
	local Vector3, Vector2 = Vector3, Vector2
	local UIRenderer = require("scripts/managers/ui/ui_renderer")
	local UIFonts = require("scripts/managers/ui/ui_fonts")
	local L = M.layout()
	local style = {
		text_horizontal_alignment = "center",
		text_vertical_alignment = "center",
	}
	local options = UIFonts.get_font_options_by_style(style)
	local previous_alpha = render_settings.alpha_multiplier
	local previous_flags = render_settings.material_flags

	render_settings.alpha_multiplier = (previous_alpha or 1) * M.state.alpha
	render_settings.material_flags = previous_flags or 0

	for i = 1, #items do
		local it = items[i]
		local z = layer + it[7]

		if it[1] == "rect" then
			UIRenderer.draw_rect(ui_renderer, Vector3(it[2], it[3], z), Vector2(it[4], it[5]), it[6])
		else
			local size = it[10] and M.fitted_size(ui_renderer, UIRenderer, it[8], it[9], it[4]) or it[9]

			UIRenderer.draw_text(ui_renderer, it[8], size, L.font_type, Vector3(it[2], it[3], z), Vector2(it[4], it[5]), it[6], options)
		end
	end

	render_settings.alpha_multiplier = previous_alpha
	render_settings.material_flags = previous_flags
end

function M.cursor_ui(input_service, inverse_scale)
	local cursor = input_service:get("cursor")

	if not cursor then
		return nil, nil
	end

	return cursor.x * inverse_scale, cursor.y * inverse_scale
end

function M.push_cursor()
	local st = M.state

	if st.cursor_pushed then
		return
	end

	local input = Managers.input

	if input then
		input:push_cursor(M.CLASS_NAME)

		st.cursor_pushed = true
	end
end

function M.pop_cursor()
	local st = M.state

	if not st.cursor_pushed then
		return
	end

	st.cursor_pushed = false

	local input = Managers.input

	if input then
		input:pop_cursor(M.CLASS_NAME)
	end
end

function M.element_update(element, dt, t, ui_renderer, render_settings, input_service)
	local st = M.state
	local play = M.play()
	local active = st.open and play ~= nil and play.state == "playing"

	if not active then
		M.pop_cursor()
		element._menu_items = nil

		return
	end

	M.push_cursor()
	M.poll_layout(dt)

	local inverse_scale = render_settings.inverse_scale or 1
	local screen_w = RESOLUTION_LOOKUP.width * inverse_scale
	local screen_h = RESOLUTION_LOOKUP.height * inverse_scale
	local cx, cy = M.cursor_ui(input_service, inverse_scale)
	local pressed = input_service:get("left_pressed")
	local held = input_service:get("left_hold")
	local released = input_service:get("left_released")
	local g = M.handle_input(dt, cx, cy, pressed, held, released, screen_w, screen_h)

	element._menu_items = M.draw_model(M.layout(), g)
end

function M.element_draw(element, ui_renderer, render_settings)
	local items = element._menu_items

	if not items then
		return
	end

	M.render(ui_renderer, render_settings, items, M.layout().layer)
end

function M.element_definition(visibility_groups)
	local names = {}

	for i = 1, #visibility_groups do
		local name = visibility_groups[i].name

		if name and not M.HIDDEN_IN_GROUPS[name] then
			names[#names + 1] = name
		end
	end

	return {
		class_name = M.CLASS_NAME,
		filename = M.FILENAME,
		use_hud_scale = false,
		visibility_groups = names,
	}
end

function M.add_element(elements, visibility_groups)
	for i = 1, #elements do
		if elements[i].class_name == M.CLASS_NAME then
			return false
		end
	end

	elements[#elements + 1] = M.element_definition(visibility_groups)

	return true
end

return M
