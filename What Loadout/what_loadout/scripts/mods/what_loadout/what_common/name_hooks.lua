-- Generated player names everywhere: wraps the game's name getters so its UI and
-- other mods show the names the What mods generate. Every What mod installs a
-- copy; one global registry stops a copy generating from a generated name.
local NameHooks = {}

local REGISTRY = "WHAT_PLAYER_NAMES"
local ACCOUNT_MANAGERS = {"AccountManagerSteam", "AccountManagerWinGDK", "AccountManagerXboxLive", "AccountManagerPSN"}

local function shared()
	local registry = rawget(_G, REGISTRY)
	if type(registry) ~= "table" then
		registry = {}
		rawset(_G, REGISTRY, registry)
	end
	return registry
end

function NameHooks.attach(mod, Names)
	Names.use_registry(shared())
	Names.migrate(mod)
	Names.publish(mod)
end

-- Nameplates rebuild on the game's own event; who_are_you refetches through our getters.
local function refresh()
	local managers = rawget(_G, "Managers")
	local events = type(managers) == "table" and managers.event
	if events then events:trigger("event_update_player_name") end
	local who_are_you = type(get_mod) == "function" and get_mod("who_are_you")
	if type(who_are_you) == "table" and type(who_are_you.clear_account_names) == "function" then
		pcall(who_are_you.clear_account_names)
	end
end

function NameHooks.setting_changed(mod, Names, setting_id)
	if setting_id ~= nil and setting_id ~= Names.SETTING then return end
	local before = Names.everywhere()
	Names.publish(mod)
	if Names.everywhere() ~= before then refresh() end
end

-- The character's gender picks the first name; accounts have none.
local function gender_of(self, getter)
	local get = getter and self[getter]
	if type(get) ~= "function" then return nil end
	local ok, profile = pcall(get, self)
	return ok and type(profile) == "table" and profile.gender or nil
end

-- Install once every mod has loaded, so ours runs outermost and has the last word.
function NameHooks.install(mod, Names)
	local function replaced(getter)
		return function(func, self, ...)
			return Names.everywhere_name(func(self, ...), gender_of(self, getter))
		end
	end
	local function humans(func, self, ...)
		if not self:is_human_controlled() then return func(self, ...) end
		return Names.everywhere_name(func(self, ...), gender_of(self, "profile"))
	end
	mod:hook("HumanPlayer", "name", replaced("profile"))
	mod:hook("RemotePlayer", "name", humans)
	mod:hook("RemotePlayer", "character_name", humans)
	mod:hook("PresenceEntryImmaterium", "character_name", replaced("character_profile"))
	mod:hook("PresenceEntryMyself", "character_name", replaced("character_profile"))
	mod:hook("PlayerInfo", "character_name", function(func, self, ...)
		if self:is_blocked() then return func(self, ...) end
		return Names.everywhere_name(func(self, ...), gender_of(self, "profile"))
	end)
	mod:hook("PlayerInfo", "user_display_name", function(func, self, use_stale, no_platform_icon, ...)
		local name, colour = func(self, use_stale, no_platform_icon, ...)
		if type(name) ~= "string" then return name, colour end
		local icon = not no_platform_icon and self:platform_icon()
		local prefix = type(icon) == "string" and icon .. " "
		if prefix and name:sub(1, #prefix) == prefix then
			return prefix .. Names.everywhere_name(name:sub(#prefix + 1)), colour
		end
		return Names.everywhere_name(name), colour
	end)
	-- Only the platform's own manager is loaded.
	local classes = rawget(_G, "CLASS")
	for _, class_name in ipairs(ACCOUNT_MANAGERS) do
		if type(classes) == "table" and rawget(classes, class_name) then
			mod:hook(class_name, "user_display_name", replaced(nil))
		end
	end

	-- Cutscene subtitles read the speaker's profile, which also drives the cutscene,
	-- so only a subtitle being built gets a copy with the generated name.
	local in_subtitle = false
	local function leave_subtitle(ok, ...)
		in_subtitle = false
		if not ok then error((...), 0) end
		return ...
	end
	mod:hook("ConstantElementSubtitles", "_add_subtitle", function(func, ...)
		in_subtitle = true
		return leave_subtitle(pcall(func, ...))
	end)
	mod:hook("CutsceneCharacterExtension", "player_profile", function(func, self, ...)
		local profile = func(self, ...)
		if not in_subtitle or type(profile) ~= "table" then return profile end
		local name = Names.everywhere_name(profile.name, profile.gender)
		if name == profile.name then return profile end
		local copy = {}
		for key, value in pairs(profile) do copy[key] = value end
		copy.name = name
		return copy
	end)
end

return NameHooks
