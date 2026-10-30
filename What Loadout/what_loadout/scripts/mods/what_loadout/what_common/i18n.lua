-- Shared What-mod localization adapter.
--
-- The mod-specific localization tables stay separate, but lookup, fallback,
-- placeholder rejection, and safe formatting are one contract for every mod.
local I18n = {
	API_VERSION = 1,
}

local function resolve_mod(mod)
	if type(mod) == "function" then
		local ok, resolved = pcall(mod)

		return ok and resolved or nil
	end

	return mod
end

local function localized(mod, key, ...)
	mod = resolve_mod(mod)

	if not mod or type(mod.localize) ~= "function" then
		return nil
	end

	local ok, value = pcall(mod.localize, mod, key, ...)

	if not ok or type(value) ~= "string" or value == "" or value == key
			or value == "<" .. key .. ">" then
		return nil
	end

	return value
end

local function english(localization, key)
	local entry = type(localization) == "table" and localization[key]
	local value = type(entry) == "table" and entry.en

	return type(value) == "string" and value ~= "" and value or nil
end

-- `mod` may be the engine mod object or a zero-argument resolver. The latter
-- keeps offline callers compatible with tests that install their fake mod
-- after requiring a module.
function I18n.new(mod, localization)
	local instance = {}

	function instance.text(key)
		if type(key) ~= "string" or key == "" then
			return ""
		end

		return localized(mod, key) or english(localization, key) or key
	end

	function instance.format(key, ...)
		if type(key) ~= "string" or key == "" then
			return ""
		end

		local translated = localized(mod, key, ...)
		if translated then
			return translated
		end

		local template = english(localization, key) or key
		local ok, formatted = pcall(string.format, template, ...)

		return ok and formatted or template
	end

	return instance
end

return I18n
