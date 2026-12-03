local mod = get_mod("Replays")
local C = mod.rec.const
local FS = mod.rec.fs
local S = mod.rec.serialize

local BR = {}

BR.CACHE_FILE = "browser_cache.lua"
BR.LAYOUT_FILE = "browser_layout.lua"
BR.CATALOG_FILE = "browser_catalog.lua"
BR.POLL_EVERY = 0.5

local HEADER = { 255, 216, 229, 207 }
local HEADER_SELECTED = { 255, 255, 242, 230 }
local BODY = { 255, 169, 191, 153 }

BR.LAYOUT_DEFAULTS = {
	backdrop = {
		x = 14,
		y = 58,
		w = 1304,
		h = 892,
		color = { 120, 0, 0, 0 },
	},
	title = {
		text = "REPLAYS",
		x = 80,
		y = 62,
		w = 1150,
		h = 60,
		font_size = 40,
		count_font_size = 18,
		color = HEADER,
		count_color = BODY,
	},
	list = {
		x = 80,
		y = 140,
		w = 1150,
		h = 800,
		spacing = 12,
	},
	filters = {
		x = 330,
		y = 76,
		w = 172,
		h = 34,
		gap = 8,
		menu_w = 320,
		row_h = 30,
		rows = 14,
		world_layer = 150,
		font_size = 16,
		background = { 255, 0, 10, 3 },
		frame = { 255, 40, 165, 75 },
		frame_hover = { 255, 90, 255, 140 },
		glow = { 130, 60, 235, 110 },
		glow_hover = { 255, 60, 235, 110 },
		glow_size = 16,
		gradient_alpha = 70,
		gradient_hover_alpha = 170,
		row_hover = { 255, 45, 90, 55 },
		row_selected = { 255, 30, 60, 37 },
		text_color = BODY,
		text_hover = HEADER,
	},
	card = {
		height = 116,
		background = { 170, 0, 0, 0 },
		frame = { 255, 60, 78, 57 },
		frame_hover = { 255, 113, 126, 103 },
		frame_selected = { 150, 167, 129, 64 },
		corner = { 255, 121, 136, 109 },
		corner_hover = { 255, 169, 191, 153 },
		corner_selected = { 255, 250, 189, 73 },
		map_x = 10,
		map_w = 136,
		map_h = 96,
		modifier_icon_x = 112,
		modifier_icon_y = 70,
		modifier_icon_size = 42,
		modifier_icon_gradient = "content/ui/textures/mission_board/gradient_digital_circumnstance_default",
		havoc_icon = "content/ui/materials/hud/interactions/icons/havoc",
		havoc_icon_color = { 255, 230, 190, 70 },
		type_icon_x = 14,
		type_icon_y = 14,
		type_icon_size = 34,
		type_icon_color = HEADER,
		text_x = 162,
		text_w = 574,
		title_y = 12,
		title_size = 26,
		title_color = HEADER,
		title_hover = HEADER_SELECTED,
		subtitle_y = 46,
		subtitle_size = 18,
		info_y = 76,
		info_size = 18,
		text_color = BODY,
		text_hover = HEADER,
		players_x = 760,
		players_w = 200,
		players_size = 17,
		class_icon_right = 66,
		class_icon_size = 110,
		class_icon_color = { 255, 60, 78, 57 },
		class_icon_hover = { 255, 113, 126, 103 },
		play_right = 12,
		play_size = 46,
		play_background = { 220, 22, 44, 27 },
		play_hover = { 255, 45, 90, 55 },
		play_icon = "content/ui/materials/buttons/triangle",
		play_icon_size = 22,
		play_icon_angle = 0,
		play_icon_color = HEADER,
	},
	sidebar = {
		right = 40,
		y = 60,
		w = 483,
		h = 720,
		background = { 200, 0, 0, 0 },
		map_h = 250,
		title_y = 272,
		title_size = 28,
		zone_y = 308,
		zone_size = 16,
		details_y = 356,
		details_size = 18,
		squad_y = 560,
		squad_size = 20,
		header_color = HEADER,
		text_color = BODY,
		play_w = 375,
		play_h = 110,
		play_y = 150,
	},
	modifiers = {
		separator = "  ·  ",
		havoc_full = "Havoc {rank}",
		havoc_short = "H{rank}",
		havoc_color = { 255, 230, 110, 90 },
		abbreviation_color = BODY,
	},
	results = {
		won = { 255, 120, 220, 120 },
		lost = { 255, 230, 90, 80 },
		unfinished = { 255, 180, 180, 180 },
	},
	abbreviations = {
		bolstering_minions_01 = {
			text = "RampagingR",
			color = { 255, 248, 199, 97 },
		},
		darkness_01 = {
			text = "PSI",
			color = { 255, 117, 117, 117 },
		},
		darkness_expedition_lightning_storm_01 = {
			text = "PSI",
			color = { 255, 117, 117, 117 },
		},
		dummy_more_resistance_01 = {
			text = "HEG",
			color = { 255, 255, 130, 47 },
		},
		ember_01 = {
			text = "Inferno",
			color = { 255, 238, 116, 34 },
		},
		ember_01_havoc = {
			text = "Inferno",
			color = { 255, 238, 116, 34 },
		},
		exp_hunting_grounds = {
			text = "Rot Armor",
			color = { 255, 117, 174, 40 },
		},
		exp_rotten_armor = {
			text = "Rot Armor",
			color = { 255, 117, 174, 40 },
		},
		lightning_storm = {
			text = "PSI",
			color = { 255, 117, 117, 117 },
		},
		min_challenge_max_resistance_01 = {
			text = "HEG",
			color = { 255, 255, 130, 47 },
		},
		min_resistance_max_challenge_01 = {
			text = "HEG",
			color = { 255, 255, 130, 47 },
		},
		monster_specials_01 = {
			text = "HSTG",
			color = { 255, 234, 6, 0 },
		},
		monster_specials_more_specials_more_resistance_01 = {
			text = "HSTG",
			color = { 255, 234, 6, 0 },
		},
		more_resistance_01 = {
			text = "HEG",
			color = { 255, 255, 130, 47 },
		},
		mutator_encroaching_garden = {
			text = "Encroaching Garden",
		},
		mutator_havoc_chaos_rituals = {
			text = "Rituals",
			color = { 255, 128, 255, 0 },
		},
		mutator_havoc_enemies_corrupted = {
			text = "Blight",
			color = { 255, 154, 198, 147 },
		},
		mutator_havoc_enemies_parasite_headshot = {
			text = "Cranial",
		},
		mutator_havoc_enraged = {
			text = "Final Toll",
			color = { 255, 183, 0, 0 },
		},
		mutator_havoc_rotten_armor = {
			text = "Rot Armor",
			color = { 255, 117, 174, 40 },
		},
		mutator_havoc_thorny_armor = {
			text = "Encroaching Garden",
		},
		mutator_havoc_tougher_skin = {
			text = "Pus",
			color = { 255, 241, 251, 68 },
		},
		mutator_stimmed_minions = {
			text = "Stimms",
			color = { 255, 89, 94, 255 },
		},
		rotten_armor = {
			text = "Rot Armor",
			color = { 255, 117, 174, 40 },
		},
		solo_mode_01 = {
			text = "HEG",
			color = { 255, 255, 130, 47 },
		},
		speedrun_challenge_01 = {
			text = "HEG",
			color = { 255, 255, 130, 47 },
		},
		toxic_gas_01 = {
			text = "Poxgas",
			color = { 255, 61, 239, 1 },
		},
		toxic_gas_cultist_grenadier = {
			text = "Poxgas",
			color = { 255, 134, 237, 41 },
		},
		ventilation_purge_01 = {
			text = "Vent Purge",
			color = { 255, 197, 197, 197 },
		},
		ventilation_purge_with_snipers_01 = {
			text = "Vent Purge",
			color = { 255, 172, 172, 172 },
		},
		waves_of_specials_01 = {
			text = "STG",
			color = { 255, 244, 89, 89 },
		},
		waves_of_specials_more_resistance_01 = {
			text = "HSTG",
			color = { 255, 234, 6, 0 },
		},
	},
}

BR.HIDDEN_MODIFIERS = {
	mutator_increased_difficulty = true,
	mutator_highest_difficulty = true,
}

BR.layout_state = {
	text = nil,
	layout = nil,
	wait = 0,
	version = 0,
}

function BR.is_color(v)
	return type(v) == "table" and #v == 4 and type(v[1]) == "number" and type(v[2]) == "number" and type(v[3]) == "number" and type(v[4]) == "number"
end

function BR.merge_layout(base, over)
	local out = {}

	for k, v in pairs(base) do
		local o = type(over) == "table" and over[k] or nil

		if BR.is_color(v) then
			local c = BR.is_color(o) and o or v

			out[k] = { c[1], c[2], c[3], c[4] }
		elseif k == "abbreviations" then
			local map = {}

			local source = type(o) == "table" and o or v

			if type(source) == "table" then
				for name, entry in pairs(source) do
					if type(name) == "string" and type(entry) == "table" then
						map[name] = {
							text = type(entry.text) == "string" and entry.text or nil,
							color = BR.is_color(entry.color) and { entry.color[1], entry.color[2], entry.color[3], entry.color[4] } or nil,
						}
					end
				end
			end

			out[k] = map
		elseif type(v) == "table" then
			out[k] = BR.merge_layout(v, o)
		elseif o ~= nil and type(o) == type(v) then
			out[k] = o
		else
			out[k] = v
		end
	end

	return out
end

function BR.layout()
	local st = BR.layout_state

	if not st.layout then
		st.layout = BR.merge_layout(BR.LAYOUT_DEFAULTS, nil)
	end

	return st.layout
end

function BR.appdata_file(name)
	local base = FS.appdata_dir and FS.appdata_dir()

	return base and (base .. "/replays/" .. name) or nil
end

function BR.read_layout_text(text)
	local st = BR.layout_state

	if text == st.text and st.layout then
		return false
	end

	st.text = text

	local over = text and S.decode(text) or nil

	st.layout = BR.merge_layout(BR.LAYOUT_DEFAULTS, type(over) == "table" and over or nil)
	st.version = st.version + 1

	return true
end

function BR.poll_layout(dt)
	local st = BR.layout_state

	st.wait = st.wait - (tonumber(dt) or 0)

	if st.wait > 0 and st.layout then
		return false
	end

	st.wait = BR.POLL_EVERY

	local path = BR.appdata_file(BR.LAYOUT_FILE)

	return BR.read_layout_text(path and FS.read_all(path) or nil)
end

function BR.colored(text, color)
	if not BR.is_color(color) then
		return text
	end

	return string.format("{#color(%d,%d,%d)}", color[2], color[3], color[4]) .. text .. "{#reset()}"
end

BR.CATALOG_VERSION = 2

function BR.catalog_entries(templates, localize, seen)
	local by_display = {}
	local list = {}

	for name, template in pairs(templates) do
		local ui = type(template) == "table" and rawget(template, "ui")
		local key = type(ui) == "table" and rawget(ui, "display_name")
		local icon = type(ui) == "table" and rawget(ui, "icon")
		local placeholder = type(icon) == "string" and string.find(icon, "/placeholder$") ~= nil
		local shown = type(key) == "string" and not placeholder and not BR.HIDDEN_MODIFIERS[name] and localize(key) or nil

		if shown then
			local entry = by_display[shown]

			if not entry then
				entry = { display = shown, names = {}, seen = false }
				by_display[shown] = entry
				list[#list + 1] = entry
			end

			entry.names[#entry.names + 1] = name
			entry.seen = entry.seen or (seen and seen[name]) == true
		end
	end

	for i = 1, #list do
		table.sort(list[i].names)
	end

	table.sort(list, function(a, b)
		return a.display < b.display
	end)

	return list
end

function BR.seen_modifiers()
	local seen = {}
	local st = BR.state
	local cache = st.cache or (st.dir and BR.load_cache(st.dir))

	for _, row in pairs(cache and cache.files or {}) do
		local info = type(row) == "table" and row.info

		if type(info) == "table" then
			if type(info.circumstance_name) == "string" then
				seen[info.circumstance_name] = true
			end

			for _, name in ipairs(type(info.havoc_circumstances) == "table" and info.havoc_circumstances or {}) do
				seen[name] = true
			end
		end
	end

	return seen
end

function BR.write_catalog()
	local path = BR.appdata_file(BR.CATALOG_FILE)

	if not path then
		return false
	end

	local templates = require("scripts/settings/circumstance/circumstance_templates")
	local list = BR.catalog_entries(templates, BR.default_lookups().localize, BR.seen_modifiers())
	local f = FS.open_write(path)

	if not f then
		return false
	end

	f:write(S.encode({ version = BR.CATALOG_VERSION, modifiers = list }))
	f:close()

	return true
end
BR.CACHE_VERSION = 2
BR.STEP_BUDGET = 0.004

BR.state = {
	dir = nil,
	items = {},
	queue = {},
	cache = nil,
	cache_dirty = false,
	scanning = false,
	generation = 0,
}

local lua_os = Mods and Mods.lua and Mods.lua.os
local clock = lua_os and lua_os.clock or function() return 0 end

function BR.reader()
	return mod.rec.reader
end

function BR.cache_path(dir)
	return FS.join(dir, BR.CACHE_FILE)
end

function BR.load_cache(dir)
	local blob = FS.read_all(BR.cache_path(dir))
	local data = blob and S.decode(blob) or nil

	if type(data) ~= "table" or data.version ~= BR.CACHE_VERSION or type(data.files) ~= "table" then
		return { version = BR.CACHE_VERSION, files = {} }
	end

	return data
end

function BR.save_cache(dir, cache)
	local f = FS.open_write(BR.cache_path(dir))

	if not f then
		return false
	end

	f:write(S.encode(cache))
	f:close()

	return true
end

function BR.result_of(closing)
	local result = closing.mission_result

	if result == "won" or result == "lost" then
		return result
	end

	local stop = type(closing.stop_reason) == "string" and closing.stop_reason or ""

	if stop:find("won", 1, true) then
		return "won"
	elseif stop:find("lost", 1, true) or stop:find("fail", 1, true) then
		return "lost"
	end

	return nil
end

function BR.squad_from_roster(roster)
	local by_slot = {}
	local own = nil

	for i = 1, #roster do
		local entry = roster[i]

		if type(entry) == "table" then
			if entry.is_local then
				own = entry
			end

			if entry.slot then
				by_slot[entry.slot] = entry
			end
		end
	end

	if own and own.slot then
		by_slot[own.slot] = own
	end

	local out = {}
	local has_own = false

	for _, entry in pairs(by_slot) do
		out[#out + 1] = entry
		has_own = has_own or entry == own
	end

	if own and not has_own then
		out[#out + 1] = own
	end

	return out
end

function BR.squad_source(meta, closing)
	local function list(t)
		return type(t) == "table" and #t > 0 and t or nil
	end

	local squad = list(closing.squad)

	if squad then
		return squad
	end

	local players = list(closing.players)
	local ended = BR.result_of(closing) ~= nil

	if players and (ended or #players > 1) then
		return players
	end

	local roster = list(closing.roster)

	if roster then
		return BR.squad_from_roster(roster)
	end

	return players or list(meta.players) or {}
end

function BR.compact(summary, file, size)
	local meta = type(summary.meta) == "table" and summary.meta or {}
	local closing = type(summary.closing) == "table" and summary.closing or {}
	local mission = type(meta.mission) == "table" and meta.mission or {}
	local source = BR.squad_source(meta, closing)
	local players = {}

	for i = 1, #source do
		local p = source[i]

		if type(p) == "table" then
			players[#players + 1] = {
				name = p.name,
				slot = p.slot,
				archetype = p.archetype,
				is_local = p.is_local == true,
				is_human = p.is_human ~= false,
			}
		end
	end

	table.sort(players, function(a, b)
		return (a.slot or 99) < (b.slot or 99)
	end)

	local rate = tonumber(meta.sample_rate) or 30
	local duration = tonumber(closing.duration_s)

	if not duration and rate > 0 then
		duration = (tonumber(summary.tick_count) or 0) / rate
	end

	return {
		file = file,
		size = size,
		recorded_at = tonumber(meta.recorded_at),
		recorded_at_str = meta.recorded_at_str,
		mission_name = mission.mission_name,
		side_mission = mission.side_mission,
		circumstance_name = mission.circumstance_name,
		challenge = tonumber(mission.challenge),
		resistance = tonumber(mission.resistance),
		havoc_rank = tonumber(mission.havoc_rank),
		havoc_circumstances = type(mission.havoc_circumstances) == "table" and mission.havoc_circumstances or nil,
		duration_s = duration,
		result = BR.result_of(closing),
		finalized = summary.finalized == true,
		players = players,
	}
end

BR.PIN_FILE = "pinned.lua"
BR.pins = { dir = nil, files = {} }

function BR.pins_path(dir)
	return FS.join(dir, BR.PIN_FILE)
end

function BR.load_pins(dir, fresh)
	local pins = BR.pins

	if pins.dir == dir and not fresh then
		return pins.files
	end

	pins.dir = dir
	pins.files = {}

	local blob = dir and FS.read_all(BR.pins_path(dir))
	local data = blob and S.decode(blob) or nil

	if type(data) == "table" and type(data.files) == "table" then
		for name, on in pairs(data.files) do
			if type(name) == "string" and on == true then
				pins.files[name] = true
			end
		end
	end

	return pins.files
end

function BR.save_pins(dir)
	local pins = BR.pins

	if not dir or pins.dir ~= dir then
		return false
	end

	local f = FS.open_write(BR.pins_path(dir))

	if not f then
		return false
	end

	f:write(S.encode({ version = 1, files = pins.files }))
	f:close()

	return true
end

function BR.is_pinned(file)
	return BR.pins.files[file] == true
end

function BR.set_pinned(file, on)
	local st = BR.state

	if type(file) ~= "string" or file == "" or not st.dir then
		return false
	end

	local files = BR.load_pins(st.dir)

	files[file] = on and true or nil

	if not BR.save_pins(st.dir) then
		files[file] = (not on) and true or nil

		return false
	end

	BR.sort_items(st.items)

	return true
end

function BR.folder_cap_mb(value)
	local n = nil

	if type(value) == "string" then
		n = tonumber(string.match(value, "%d+"))
	elseif type(value) == "number" then
		n = value
	end

	if not n or n ~= n or n <= 0 then
		return 0
	end

	return math.floor(n)
end

function BR.folder_cap_text(value)
	local mb = BR.folder_cap_mb(value)

	if mb <= 0 then
		return "0"
	end

	return string.format("%dMB", mb)
end

function BR.forget(file)
	local st = BR.state

	for i = #st.items, 1, -1 do
		if st.items[i].file == file then
			table.remove(st.items, i)
		end
	end

	for i = #st.queue, 1, -1 do
		if st.queue[i].file == file then
			table.remove(st.queue, i)
		end
	end

	if st.cache and st.cache.files[file] then
		st.cache.files[file] = nil

		if st.dir then
			BR.save_cache(st.dir, st.cache)
		end
	end
end

function BR.enforce_folder_cap(dir, cap_mb, keep)
	local removed = {}

	if type(dir) ~= "string" or dir == "" or type(cap_mb) ~= "number" or cap_mb <= 0 then
		return removed, 0
	end

	local files = FS.list(dir, C.DEMO_EXT)
	local pinned = BR.load_pins(dir, true)
	local total = 0

	for i = 1, #files do
		local f = files[i]

		if (f.size or 0) <= 0 then
			f.size = FS.size(FS.join(dir, f.name)) or 0
		end

		total = total + f.size
	end

	table.sort(files, function(a, b)
		return string.lower(tostring(a.name)) < string.lower(tostring(b.name))
	end)

	local limit = cap_mb * 1048576

	for i = 1, #files do
		if total <= limit then
			break
		end

		local f = files[i]

		if not pinned[f.name] and not (keep and keep[f.name]) then
			local path = FS.join(dir, f.name)

			FS.remove(path)

			if not FS.exists(path) then
				total = total - f.size
				removed[#removed + 1] = f.name

				if BR.state.dir == dir then
					BR.forget(f.name)
				end
			end
		end
	end

	return removed, total
end

function BR.sort_items(items)
	local pinned = BR.pins.files

	table.sort(items, function(a, b)
		local a_pinned, b_pinned = pinned[a.file] == true, pinned[b.file] == true

		if a_pinned ~= b_pinned then
			return a_pinned
		end

		return string.lower(tostring(a.file)) > string.lower(tostring(b.file))
	end)
end

function BR.refresh(dir)
	local st = BR.state

	st.dir = dir
	st.items = {}
	st.queue = {}
	st.generation = st.generation + 1

	if not dir then
		return st.items
	end

	st.cache = BR.load_cache(dir)

	BR.load_pins(dir, true)

	local files = FS.list(dir, C.DEMO_EXT)
	local seen = {}

	for i = 1, #files do
		local f = files[i]
		local name = f.name

		if type(name) == "string" and not seen[name] then
			seen[name] = true

			local cached = st.cache.files[name]
			local item = { file = name, size = f.size or 0 }

			if cached and cached.size == item.size and type(cached.info) == "table" then
				item.info = cached.info
			else
				st.queue[#st.queue + 1] = item
			end

			st.items[#st.items + 1] = item
		end
	end

	for name in pairs(st.cache.files) do
		if not seen[name] then
			st.cache.files[name] = nil
			st.cache_dirty = true
		end
	end

	BR.sort_items(st.items)
	st.scanning = #st.queue > 0

	return st.items
end

function BR.delete(file)
	local st = BR.state

	if type(file) ~= "string" or file == "" or not st.dir then
		return false, "no_file"
	end

	local path = FS.join(st.dir, file)

	if FS.exists(path) then
		FS.remove(path)

		if FS.exists(path) then
			return false, "still_there"
		end
	end

	BR.forget(file)

	if BR.pins.dir == st.dir and BR.pins.files[file] then
		BR.pins.files[file] = nil

		BR.save_pins(st.dir)
	end

	return true
end

function BR.summarize(item)
	local st = BR.state
	local R = BR.reader()
	local summary = R.summary(FS.join(st.dir, item.file))

	if summary then
		item.info = BR.compact(summary, item.file, item.size)
	else
		item.info = { file = item.file, size = item.size, unreadable = true, players = {} }
	end

	st.cache.files[item.file] = { size = item.size, info = item.info }
	st.cache_dirty = true

	return item.info
end

function BR.step()
	local st = BR.state

	if #st.queue == 0 then
		if st.cache_dirty and st.dir then
			st.cache_dirty = false

			BR.save_cache(st.dir, st.cache)
		end

		if st.scanning then
			st.scanning = false

			BR.sort_items(st.items)

			return true
		end

		return false
	end

	local started = clock()

	repeat
		local item = table.remove(st.queue, 1)

		BR.summarize(item)
	until #st.queue == 0 or clock() - started > BR.STEP_BUDGET

	if #st.queue == 0 then
		BR.sort_items(st.items)
	end

	return true
end

function BR.format_duration(seconds)
	seconds = math.max(0, math.floor((tonumber(seconds) or 0) + 0.5))

	local h = math.floor(seconds / 3600)
	local m = math.floor((seconds % 3600) / 60)
	local s = seconds % 60

	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end

	return string.format("%d:%02d", m, s)
end

BR.FIT_SLACK = 0.5
BR.FIT_SMALLEST = 0.6

function BR.fit_font_size(measure, font_size, width)
	local size = font_size
	local smallest = math.max(10, math.floor(font_size * BR.FIT_SMALLEST))

	while size > smallest do
		if measure(size) + size * BR.FIT_SLACK <= width then
			break
		end

		size = size - 1
	end

	return size
end

BR.MONTHS = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }

function BR.format_date(str)
	local y, mo, d, h, mi = string.match(tostring(str or ""), "^(%d+)%-(%d+)%-(%d+) (%d+):(%d+)")

	if not y then
		return ""
	end

	return string.format("%d %s %s  %s:%s", tonumber(d), BR.MONTHS[tonumber(mo)] or mo, y, h, mi)
end

function BR.default_lookups()
	local L = {}

	L.localize = function(key)
		if type(key) ~= "string" or key == "" then
			return nil
		end

		local text = Localize(key)

		if text ~= "" and not text:find("^<unlocalized") then
			return text
		end

		return nil
	end

	L.mission_template = function(name)
		return name and rawget(require("scripts/settings/mission/mission_templates"), name) or nil
	end

	L.mission_type = function(name)
		return name and rawget(require("scripts/settings/mission/mission_types"), name) or nil
	end

	L.zone = function(name)
		return name and rawget(require("scripts/settings/zones/zones"), name) or nil
	end

	L.danger = function()
		local levels = rawget(require("scripts/settings/difficulty/danger_settings"), "danger_levels")

		return type(levels) == "table" and levels or {}
	end

	L.circumstance = function(name)
		return name and rawget(require("scripts/settings/circumstance/circumstance_templates"), name) or nil
	end

	L.side_mission_header = function(name)
		local side = rawget(require("scripts/settings/mission_objective/mission_objective_templates"), "side_mission")
		local objectives = side and rawget(side, "objectives")
		local objective = objectives and name and rawget(objectives, name)

		return objective and rawget(objective, "header") or nil
	end

	L.slot_color = function(slot)
		return require("scripts/settings/ui/ui_settings").player_slot_colors[slot]
	end

	L.archetype_icon = function(archetype)
		local a = archetype and rawget(require("scripts/settings/archetype/archetypes"), archetype)

		return a and rawget(a, "archetype_icon_selection_large_unselected") or nil
	end

	L.archetype_name = function(archetype)
		local a = archetype and rawget(require("scripts/settings/archetype/archetypes"), archetype)

		return a and L.localize(rawget(a, "archetype_name")) or nil
	end

	L.archetype_glyph = function(archetype)
		return archetype and require("scripts/settings/ui/ui_settings").archetype_font_icon[archetype] or ""
	end

	return L
end

function BR.difficulty(L, challenge, resistance)
	local danger = L.danger()
	local best = nil

	for i = 1, #danger do
		local d = danger[i]

		if d.challenge == challenge and d.resistance == resistance then
			return d
		end

		if d.challenge == challenge and not best then
			best = d
		end
	end

	return best
end

function BR.circumstance_name(L, name)
	if type(name) ~= "string" or name == "" or name == "default" then
		return nil
	end

	local template = L.circumstance(name)
	local ui = template and rawget(template, "ui")
	local key = ui and rawget(ui, "display_name")

	return key and L.localize(key) or nil
end

function BR.describe(info, L, layout)
	L = L or BR.default_lookups()
	layout = layout or BR.layout()

	local out = {}
	local template = L.mission_template(info.mission_name)

	out.title = template and L.localize(template.mission_name) or tostring(info.mission_name or info.file)

	local zone = template and L.zone(template.zone_id)

	out.zone = zone and L.localize(zone.name) or ""
	out.map_small = template and template.texture_small or nil
	out.map_medium = template and template.texture_medium or out.map_small

	local mission_type = template and L.mission_type(template.mission_type)

	out.type_icon = mission_type and (mission_type.mission_board_icon or mission_type.icon) or nil
	out.type_name = mission_type and L.localize(mission_type.name) or ""

	local danger = info.challenge and BR.difficulty(L, info.challenge, info.resistance)

	out.difficulty = danger and L.localize(danger.display_name) or ""
	out.difficulty_icon = danger and danger.icon or nil
	out.difficulty_color = danger and danger.color or nil
	local M = layout.modifiers
	local rank = info.havoc_rank and info.havoc_rank > 0 and tostring(info.havoc_rank) or nil

	out.havoc = rank and (string.gsub(M.havoc_full, "{rank}", rank)) or nil
	out.is_havoc = rank ~= nil
	out.difficulty_order = (info.challenge or 0) * 10 + (info.resistance or 0)

	if not out.is_havoc then
		local circumstance = type(info.circumstance_name) == "string" and info.circumstance_name ~= "default" and L.circumstance(info.circumstance_name)
		local ui = circumstance and rawget(circumstance, "ui")

		out.modifier_icon = ui and rawget(ui, "mission_board_icon") or nil
	end
	out.havoc_short = rank and (string.gsub(M.havoc_short, "{rank}", rank)) or nil

	local modifiers = {}
	local shown = {}
	local seen = {}
	local function add(name)
		if BR.HIDDEN_MODIFIERS[name] then
			return
		end

		local text = BR.circumstance_name(L, name)

		if text and not seen[text] then
			seen[text] = true
			modifiers[#modifiers + 1] = text

			local custom = layout.abbreviations[name]
			local abbreviation = custom and type(custom.text) == "string" and custom.text ~= "" and custom.text or nil

			shown[#shown + 1] = abbreviation and BR.colored(abbreviation, custom.color or M.abbreviation_color) or text
		end
	end

	add(info.circumstance_name)

	for i = 1, #(info.havoc_circumstances or {}) do
		add(info.havoc_circumstances[i])
	end

	out.modifiers = modifiers

	local side_key = L.side_mission_header(info.side_mission)

	out.side_mission = side_key and L.localize(side_key) or nil

	local parts = {}

	if out.difficulty ~= "" then
		parts[#parts + 1] = out.difficulty
	end

	if out.havoc_short then
		parts[#parts + 1] = BR.colored(out.havoc_short, M.havoc_color)
	end

	for i = 1, #shown do
		parts[#parts + 1] = shown[i]
	end

	out.subtitle = table.concat(parts, M.separator)

	local full = {}

	if out.difficulty ~= "" then
		full[#full + 1] = out.difficulty
	end

	if out.havoc then
		full[#full + 1] = BR.colored(out.havoc, M.havoc_color)
	end

	for i = 1, #modifiers do
		full[#full + 1] = modifiers[i]
	end

	out.full_subtitle = table.concat(full, M.separator)
	out.date = BR.format_date(info.recorded_at_str)
	out.duration = BR.format_duration(info.duration_s)
	out.result = info.result
	out.result_text = info.result == "won" and mod:localize("browser_won") or info.result == "lost" and mod:localize("browser_lost") or mod:localize("browser_unfinished")
	out.result_color = layout.results[info.result == "won" and "won" or info.result == "lost" and "lost" or "unfinished"]

	local players = {}

	for i = 1, #(info.players or {}) do
		local p = info.players[i]

		if p.is_human ~= false or p.is_local then
			players[#players + 1] = {
				name = tostring(p.name or "?"),
				slot = p.slot,
				color = L.slot_color(p.slot),
				glyph = L.archetype_glyph(p.archetype),
				is_local = p.is_local,
			}
		end

		if p.is_local then
			out.class_icon = L.archetype_icon and L.archetype_icon(p.archetype) or nil
			out.class_name = L.archetype_name and L.archetype_name(p.archetype) or nil
		end
	end

	out.players = players

	return out
end

BR.FILTER_KINDS = { "difficulty", "modifier", "result", "class" }
BR.RESULT_ORDER = { won = 1, lost = 2 }
BR.filters = {}

function BR.card_filter_values(card, labels)
	local values = { modifier = {} }

	if card.is_havoc then
		values.difficulty = labels.havoc
		values.difficulty_order = 1000
	elseif card.difficulty and card.difficulty ~= "" then
		values.difficulty = card.difficulty
		values.difficulty_order = card.difficulty_order or 0
	end

	local modifiers = card.modifiers or {}

	for i = 1, #modifiers do
		values.modifier[i] = modifiers[i]
	end

	if #modifiers == 0 and card.result_text then
		values.modifier[1] = labels.none
	end

	values.result = card.result_text
	values.result_order = BR.RESULT_ORDER[card.result] or 3
	values.class = card.class_name

	return values
end

function BR.filter_options(cards, labels)
	local options = { difficulty = {}, modifier = {}, result = {}, class = {} }
	local order = { difficulty = {}, modifier = {}, result = {}, class = {} }

	local function add(kind, text, rank)
		if type(text) ~= "string" or text == "" then
			return
		end

		local held = order[kind][text]

		if held == nil then
			options[kind][#options[kind] + 1] = text
		end

		if held == nil or rank < held then
			order[kind][text] = rank
		end
	end

	for i = 1, #cards do
		local values = BR.card_filter_values(cards[i], labels)

		add("difficulty", values.difficulty, values.difficulty_order or 0)
		add("result", values.result, values.result_order)
		add("class", values.class, 0)

		for j = 1, #values.modifier do
			add("modifier", values.modifier[j], values.modifier[j] == labels.none and -1 or 0)
		end
	end

	for kind, list in pairs(options) do
		local ranks = order[kind]

		table.sort(list, function(a, b)
			if ranks[a] ~= ranks[b] then
				return ranks[a] < ranks[b]
			end

			return a < b
		end)
	end

	return options
end

function BR.card_passes(card, filters, labels)
	if not filters.difficulty and not filters.modifier and not filters.result and not filters.class then
		return true
	end

	local values = BR.card_filter_values(card, labels)

	if filters.difficulty and values.difficulty ~= filters.difficulty then
		return false
	end

	if filters.result and values.result ~= filters.result then
		return false
	end

	if filters.class and values.class ~= filters.class then
		return false
	end

	if filters.modifier then
		local found = false

		for i = 1, #values.modifier do
			if values.modifier[i] == filters.modifier then
				found = true
			end
		end

		if not found then
			return false
		end
	end

	return true
end

function BR.drop_missing_filters(filters, options)
	for i = 1, #BR.FILTER_KINDS do
		local kind = BR.FILTER_KINDS[i]
		local wanted = filters[kind]

		if wanted then
			local found = false

			for j = 1, #options[kind] do
				if options[kind][j] == wanted then
					found = true
				end
			end

			if not found then
				filters[kind] = nil
			end
		end
	end
end

return BR
