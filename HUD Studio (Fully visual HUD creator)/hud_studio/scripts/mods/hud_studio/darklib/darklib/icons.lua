---@class DarkLib
---@field icons DL_Icons

---@param mod mod
return function(mod)
	---@class DL_Icons
	local Icons = {
		icons = {
			emblem_veteran_alt = "",
			emblem_zealot = "",
			emblem_zealot_alt = "",
			emblem_psyker_alt = "",
			emblem_ogryn_alt = "",
			arbitrator_dog = "",
			emblem_veteran = "",
			emblem_psyker = "",
			emblem_ogryn = "",
			emblem_arbitrator = "",
			emblem_hive_scum = "",
			emblem_skitarii = "",
			check = "",
			padlock_closed = "",
			padlock_open = "",
			skull_emblem = "",
			person = "",
			in_party = "",
			stopwatch = "",
			caret_up = "",
			caret_right = "",
			caret_down = "",
			caret_left = "",
			number_0 = "",
			number_1 = "",
			number_2 = "",
			number_3 = "",
			number_4 = "",
			number_5 = "",
			number_6 = "",
			number_7 = "",
			number_8 = "",
			number_9 = "",
			skull_simple = "",
			rank = "",
			flame = "",
			peril_skull = "",
			sword_down = "",
			bolt = "",
			check_badge = "",
			settings_wrench = "",
			star = "",

			ribbon = "",
			pin_badge = "",
			tickets = "",
			aquila_bars = "",
			laurel = "",
			profile_circle = "",
			skull = "",
			voice_bars_circle = "",
			aquila_badge = "",
			swords_diamond = "",
			magnifying_glass = "",
			soldier_silhouette = "",
			crown = "",
			darktide_d = "",
			vertical_bar = "",
			havoc_rank = "",
			engine_cog = "",
			usb = "",
			internet_globe = "",
			copy = "",
			happy_face = "",
			sad_face = "",
			envelope = "",
			plasteel = "",
			diamantine = "",
			aquila = "",
			melk_bucks = "",
			dockets = "",
			steam_icon = "",
			xbox_icon = "",
			playstation_icon = "",
			keyboard = "",
			gamepad = "",
			mouse_left = "",
			mouse_right = "",
			mouse_middle = "",
			mouse_scroll = "",
			mouse_4 = "",
			mouse_5 = "",
			scroll_down = "",
			scroll_up = "",

			xbox_a_button = "",
			xbox_b_button = "",
			xbox_x_button = "",
			xbox_y_button = "",
			xbox_left_stick_side_view = "",
			xbox_left_stick_side_view_pressed = "",
			xbox_right_stick_side_view = "",
			xbox_right_stick_side_view_pressed = "",
			xbox_left_bumper = "",
			xbox_left_trigger = "",
			xbox_right_bumper = "",
			xbox_right_trigger = "",
			xbox_menu_button = "",
			xbox_share_button = "",

			xbox_dpad = "",
			xbox_dpad_up = "",
			xbox_dpad_right = "",
			xbox_dpad_down = "",
			xbox_dpad_left = "",
			xbox_dpad_up_and_down = "",
			xbox_dpad_left_and_right = "",

			xbox_right_stick = "",
			xbox_right_stick_press = "",
			xbox_right_stick_down = "",
			xbox_right_stick_left = "",
			xbox_right_stick_right = "",
			xbox_right_stick_up = "",
			xbox_right_stick_up_down = "",
			xbox_right_stick_left_right = "",

			xbox_left_stick = "",
			xbox_left_stick_press = "",
			xbox_left_stick_down = "",
			xbox_left_stick_left = "",
			xbox_left_stick_right = "",
			xbox_left_stick_up = "",
			xbox_left_stick_up_down = "",
			xbox_left_stick_left_right = "",

			playstation_square_button = "",
			playstation_circle_button = "",
			playstation_triangle_button = "",
			playstation_cross_button = "",

			playstation_left_bumper = "",
			playstation_left_trigger = "",
			playstation_right_bumper = "",
			playstation_right_trigger = "",
			playstation_menu_button = "",
			playstation_share_button = "",
			playstation_dpad = "",
			playstation_dpad_up = "",
			playstation_dpad_right = "",
			playstation_dpad_down = "",
			playstation_dpad_left = "",
			playstation_dpad_up_and_down = "",
			playstation_dpad_left_and_right = "",
			playstation_right_stick = "",
			playstation_right_stick_press = "",
			playstation_right_stick_down = "",
			playstation_right_stick_left = "",
			playstation_right_stick_right = "",
			playstation_right_stick_up = "",
			playstation_right_stick_up_down = "",
			playstation_right_stick_left_right = "",
			playstation_left_stick = "",
			playstation_left_stick_press = "",
			playstation_left_stick_down = "",
			playstation_left_stick_left = "",
			playstation_left_stick_right = "",
			playstation_left_stick_up = "",
			playstation_left_stick_up_down = "",
			playstation_left_stick_left_right = "",
		},

		category_order = {
			"icons",
			"ui",
			"classes",
			"currencies_and_materials",
			"peripherals",
		},

		categories = {

			classes = {
				"emblem_veteran_alt",
				"emblem_zealot",
				"emblem_zealot_alt",
				"emblem_psyker_alt",
				"emblem_ogryn_alt",
				"arbitrator_dog",
				"emblem_veteran",
				"emblem_psyker",
				"emblem_ogryn",
				"emblem_arbitrator",
				"emblem_hive_scum",
				"emblem_skitarii",
			},

			icons = {
				"padlock_open",
				"padlock_closed",
				"skull_emblem",
				"person",
				"stopwatch",
				"skull_simple",
				"rank",
				"flame",
				"peril_skull",
				"sword_down",
				"bolt",
				"check_badge",
				"settings_wrench",
				"star",
				"ribbon",
				"pin_badge",
				"tickets",
				"laurel",
				"profile_circle",
				"skull",
				"voice_bars_circle",
				"crown",
				"darktide_d",
				"soldier_silhouette",
				"aquila_badge",
				"swords_diamond",
				"havoc_rank",
				"engine_cog",
				"usb",
				"internet_globe",
				"happy_face",
				"sad_face",
				"envelope",
				"in_party",
			},

			ui = {
				"magnifying_glass",
				"check",
				"caret_up",
				"caret_right",
				"caret_down",
				"caret_left",
				"number_0",
				"number_1",
				"number_2",
				"number_3",
				"number_4",
				"number_5",
				"number_6",
				"number_7",
				"number_8",
				"number_9",
				"vertical_bar",
				"copy",
				"steam_icon",
				"xbox_icon",
				"playstation_icon",
			},

			currencies_and_materials = {
				"aquila_bars",
				"plasteel",
				"diamantine",
				"aquila",
				"melk_bucks",
				"dockets",
			},

			peripherals = {
				"gamepad",
				"keyboard",
				"mouse_left",
				"mouse_right",
				"mouse_middle",
				"mouse_scroll",
				"mouse_4",
				"mouse_5",
				"scroll_down",
				"scroll_up",

				"xbox_a_button",
				"xbox_b_button",
				"xbox_x_button",
				"xbox_y_button",
				"xbox_left_stick_side_view",
				"xbox_left_stick_side_view_pressed",
				"xbox_right_stick_side_view",
				"xbox_right_stick_side_view_pressed",
				"xbox_left_bumper",
				"xbox_left_trigger",
				"xbox_right_bumper",
				"xbox_right_trigger",
				"xbox_menu_button",
				"xbox_share_button",

				"xbox_dpad",
				"xbox_dpad_up",
				"xbox_dpad_right",
				"xbox_dpad_down",
				"xbox_dpad_left",
				"xbox_dpad_up_and_down",
				"xbox_dpad_left_and_right",

				"xbox_right_stick",
				"xbox_right_stick_press",
				"xbox_right_stick_down",
				"xbox_right_stick_left",
				"xbox_right_stick_right",
				"xbox_right_stick_up",
				"xbox_right_stick_up_down",
				"xbox_right_stick_left_right",

				"xbox_left_stick",
				"xbox_left_stick_press",
				"xbox_left_stick_down",
				"xbox_left_stick_left",
				"xbox_left_stick_right",
				"xbox_left_stick_up",
				"xbox_left_stick_up_down",
				"xbox_left_stick_left_right",

				"playstation_square_button",
				"playstation_circle_button",
				"playstation_triangle_button",
				"playstation_cross_button",

				"playstation_left_bumper",
				"playstation_left_trigger",
				"playstation_right_bumper",
				"playstation_right_trigger",
				"playstation_menu_button",
				"playstation_share_button",
				"playstation_dpad",
				"playstation_dpad_up",
				"playstation_dpad_right",
				"playstation_dpad_down",
				"playstation_dpad_left",
				"playstation_dpad_up_and_down",
				"playstation_dpad_left_and_right",
				"playstation_right_stick",
				"playstation_right_stick_press",
				"playstation_right_stick_down",
				"playstation_right_stick_left",
				"playstation_right_stick_right",
				"playstation_right_stick_up",
				"playstation_right_stick_up_down",
				"playstation_right_stick_left_right",
				"playstation_left_stick",
				"playstation_left_stick_press",
				"playstation_left_stick_down",
				"playstation_left_stick_left",
				"playstation_left_stick_right",
				"playstation_left_stick_up",
				"playstation_left_stick_up_down",
				"playstation_left_stick_left_right",
			},
		},
	}

	---@class DL_IconEntry
	---@field text string  the glyph, UTF-8
	---@field name string  its `icons` key
	---@field title string  the key, prettified
	---@field codepoint string  "U+E001"

	---@class DL_IconCategory
	---@field id string  "all", or a `categories` key
	---@field title string  the id, prettified
	---@field entries DL_IconEntry[]

	---@type DL_IconCategory[]?
	local _catalogue = nil

	---@param name string
	---@return DL_IconEntry
	local function entry(name)
		local text = Icons.icons[name]
		return {
			text = text,
			name = name,
			title = (mod.dl.str.prettify(name)),
			codepoint = string.format("U+%04X", mod.dl.utf8.codepoint(text)),
		}
	end

	---@param a DL_IconEntry
	---@param b DL_IconEntry
	local function by_codepoint(a, b)
		return a.text < b.text
	end

	---@return DL_IconCategory[]
	function Icons.catalogue()
		if _catalogue then
			return _catalogue
		end
		local prettify = mod.dl.str.prettify

		local all = {}
		for name in pairs(Icons.icons) do
			all[#all + 1] = entry(name)
		end
		table.sort(all, by_codepoint)
		local catalogue = { { id = "all", title = (prettify("all")), entries = all } }

		for i = 1, #Icons.category_order do
			local id = Icons.category_order[i]
			local names = Icons.categories[id]
			local entries = {}
			for k = 1, #names do
				if Icons.icons[names[k]] then
					entries[#entries + 1] = entry(names[k])
				end
			end
			if entries[1] then
				catalogue[#catalogue + 1] = { id = id, title = (prettify(id)), entries = entries }
			end
		end

		_catalogue = catalogue
		return catalogue
	end

	return Icons
end
