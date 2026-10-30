-- Shared What-mod console guard.
--
-- DMF's developer console prints every echo, notification, and log line
-- without escaping it, and a raw % there crashes the game. The guard formats
-- each message itself and spells the sign out before DMF sees the text.
local Console = {
	API_VERSION = 1,
}

local METHODS = { "echo", "notify", "info", "warning", "error", "debug" }

-- Formats like DMF does; a message that is not a valid template stays as written.
function Console.text(message, ...)
	local text = tostring(message)
	local ok, formatted = pcall(string.format, text, ...)

	if ok then
		text = formatted
	end

	return (string.gsub(text, " ?%%", " percent"))
end

-- Wrappers call the method first seen on the mod, so the entrypoint rerunning
-- on a mod reload never stacks them.
function Console.guard(mod)
	if type(mod) ~= "table" then
		return mod
	end

	local originals = mod._what_console_originals or {}
	mod._what_console_originals = originals

	for _, method in ipairs(METHODS) do
		local original = originals[method] or mod[method]

		if type(original) == "function" then
			originals[method] = original
			mod[method] = function(self, message, ...)
				return original(self, "%s", Console.text(message, ...))
			end
		end
	end

	-- DMF's echo_localized logs directly instead of calling echo.
	if type(mod.echo_localized) == "function" then
		mod.echo_localized = function(self, localization_id, ...)
			return self:echo("%s", self:localize(localization_id, ...))
		end
	end

	return mod
end

return Console
