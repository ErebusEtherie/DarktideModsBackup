---@param mod mod
return function(mod, path_to_darklib)
	if mod.dl and mod.dl_hud then
		return mod.dl
	end

	path_to_darklib = (path_to_darklib .. "/"):gsub("/+", "/")

	---@class DL_Mod: DMFMod
	---@field dl DarkLib
	---@field dl_hud DarkLibHUD

	---@type table<string, string|boolean>
	local _libraries = {
		game_hooks = "darklib/game_hooks",
		fonts = "darklib/fonts",
		str = "darklib/str",
		utf8 = "darklib/utf8",
		fuzzy = "darklib/fuzzy",
		clipboard = "darklib/clipboard",
		uv = "darklib/uv",
		pixel = "darklib/pixel",
		data = "darklib/data",
		settings = "darklib/settings",
		loc_helpers = "darklib/loc_helpers",
		colors = "darklib/colors",
		breeds = "darklib/breeds",
		icons = "darklib/icons",
		player = "darklib/player",
		movement = "darklib/movement",
		gameplay = "darklib/gameplay",
		archetypes = "darklib/archetypes",
		on_hit = "darklib/on_hit",
		on_death = "darklib/on_death",
		on_horde_signal = "darklib/on_horde_signal",
		animation = "darklib/animation",
		dps = "darklib/dps",
		damage_poll = "darklib/damage_poll",
		debug = "darklib/debug",
		defs = "darklib/defs",
		file = "darklib/file",
		screenshot = "darklib/screenshot",
		log = "darklib/log",
		time = "darklib/time",
		md = "darklib/md",
		mods = "darklib/mods",
	}

	---@type table<string, string>
	local _plugin_libraries = {}

	---@alias DL_LocStrings table<string, table<string, string>>  key -> language -> text

	---@type table?
	local _loc_root = nil

	---@type DL_LocStrings[]
	local _loc_tables = {}

	---@param strings DL_LocStrings
	local function fill_loc(strings)
		local escape_percent = mod.dl.loc_helpers.escape_percent
		for key, translations in pairs(strings) do
			if _loc_root[key] == nil then
				local escaped = {}
				for language, str in pairs(translations) do
					escaped[language] = escape_percent(str)
				end
				_loc_root[key] = escaped
			end
		end
	end

	---@param strings DL_LocStrings
	local function merge_loc(strings)
		_loc_tables[#_loc_tables + 1] = strings
		if _loc_root then
			fill_loc(strings)
		end
	end

	---@class DarkLib
	local DarkLib = {

		---@param name string
		---@param full_path string io_dofile path, e.g. "my_mod/scripts/mods/my_mod/lib/foo"
		register = function(name, full_path)
			_plugin_libraries[name] = full_path
		end,

		---@param localization table  the table the mod's localization file is about to return
		---@return table localization
		localization = function(localization)
			_loc_root = localization
			for i = 1, #_loc_tables do
				fill_loc(_loc_tables[i])
			end
			return localization
		end,
		report = function(library_name, function_name, line_number, message)
			mod:error(
				"[DarkLib | "
					.. library_name
					.. "] Error in "
					.. function_name
					.. " at line "
					.. line_number
					.. ": "
					.. message
			)
		end,
	}

	---@class DarkLibHUD
	local DarkLibHUD = {

		__hud_modules = {},
		report = function(library_name, function_name, message)
			mod:error("[DarkLibHUD | " .. library_name .. "] Error in " .. function_name .. "() : " .. message)
		end,
	}

	---@type table<string, string|boolean>
	local _hud_libraries = {

	}

	local function report_load_error(lib_type, name)
		local inst = lib_type == "hud" and DarkLibHUD or DarkLib
		inst.report(
			"darklib.lua",
			"load_library",
			"Requested library " .. name .. " does not exist or is not registered. Maybe you wrote a typo?"
		)
	end

	local function load_library(lib_type, ref, name)

		local lib_table = lib_type == "hud" and _hud_libraries or _libraries
		local lib_path = lib_type == "lib" and _plugin_libraries[name]

		if not lib_path then
			local lib_relative_path = lib_table[name]
			if type(lib_relative_path) ~= "string" then
				report_load_error(lib_type, name)
				return nil
			end
			lib_path = path_to_darklib .. lib_relative_path
		end

		local library = mod:io_dofile(lib_path)
		if not library then
			report_load_error(lib_type, name)

			_plugin_libraries[name] = nil
			lib_table[name] = false
			return nil
		end

		local built, strings = library(mod, lib_path)

		if built == nil then
			local inst = lib_type == "hud" and DarkLibHUD or DarkLib
			inst.report("darklib.lua", "load_library", "Library " .. name .. " declined to build.")
			return nil
		end

		ref[name] = built
		if type(strings) == "table" then
			merge_loc(strings)
		end
		return built
	end

	setmetatable(DarkLib, {
		__index = function(self, name)
			return load_library("lib", self, name)
		end,
	})

	mod.dl = DarkLib

	setmetatable(DarkLibHUD, {
		__index = function(self, name)
			return load_library("hud", self, name)
		end,
	})

	mod.dl_hud = DarkLibHUD

	return {
		DarkLib,
		DarkLibHUD,
	}
end
