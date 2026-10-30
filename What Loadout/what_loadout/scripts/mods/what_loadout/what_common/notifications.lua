-- Shared What-mod notification routing.
--
-- This file is the development source of truth. The sync script bundles it
-- into each self-contained mod; it is deliberately independent of the game
-- loader so it can be tested outside the game.
local Notifications = {
	API_VERSION = 1,
}

local VALID_MODES = {
	popup = true,
	chat = true,
	both = true,
}

local function configured_mode(mod, setting_id)
	if not mod or type(mod.get) ~= "function" then
		return nil
	end

	local ok, value = pcall(mod.get, mod, setting_id)

	return ok and value or nil
end

function Notifications.mode(mod, setting_id, default_mode)
	local mode = configured_mode(mod, setting_id or "notification_mode")

	if VALID_MODES[mode] then
		return mode
	end

	return VALID_MODES[default_mode] and default_mode or "popup"
end

-- Send a ready-to-display string to the configured destinations.
-- popup_only is used for transient confirmations that must never be echoed
-- into chat, such as the first click of What Loadout's two-click save.
function Notifications.send(mod, text, options)
	options = options or {}
	text = tostring(text or "")

	local mode = Notifications.mode(mod, options.setting_id, options.default_mode)
	local popup_only = options.popup_only == true
	local popup_sent = false
	local chat_sent = false

	if popup_only or mode == "popup" or mode == "both" then
		if mod and type(mod.notify) == "function" then
			mod:notify("%s", text)
			popup_sent = true
		end
	end

	if not popup_only and (mode == "chat" or mode == "both") then
		if type(options.chat) == "function" then
			chat_sent = options.chat(text) ~= false
		elseif mod and type(mod.echo) == "function" then
			mod:echo("%s", text)
			chat_sent = true
		end
	end

	return mode, popup_sent, chat_sent
end

-- Build the same notifier shape in every mod entrypoint. The options table is
-- copied per call so callers cannot accidentally mutate shared configuration.
function Notifications.bind(mod, options)
	options = options or {}

	return function(text, popup_only)
		return Notifications.send(mod, text, {
			setting_id = options.setting_id,
			default_mode = options.default_mode,
			popup_only = popup_only == nil and options.popup_only or popup_only,
			chat = options.chat,
		})
	end
end

return Notifications
