---@class DarkLib
---@field utf8 DL_Utf8

local EngineUtf8 = rawget(_G, "Utf8") or {}

---@param mod mod
return function(mod)
	---@class DL_Utf8
	local Utf8 = {}

	---@type fun(text: string): integer
	Utf8.length = EngineUtf8.string_length or function(text)
		return #text
	end

	---@type fun(text: string, first: integer, last: integer?): string
	Utf8.sub = EngineUtf8.sub_string or string.sub

	---@type fun(text: string, at: integer, chunk: string): string
	Utf8.insert = EngineUtf8.string_insert or function(text, at, chunk)
		return string.sub(text, 1, at - 1) .. chunk .. string.sub(text, at)
	end

	---@type fun(text: string, at: integer, count: integer): string
	Utf8.remove = EngineUtf8.string_remove or function(text, at, count)
		return string.sub(text, 1, at - 1) .. string.sub(text, at + count)
	end

	---@param text string
	---@param max integer|nil
	---@return string
	function Utf8.clip(text, max)
		if max and Utf8.length(text) > max then
			return Utf8.sub(text, 1, max)
		end
		return text
	end

	---@param text string
	---@return integer?
	function Utf8.codepoint(text)
		local lead, second, third, fourth = string.byte(text, 1, 4)
		if not lead then
			return nil
		elseif lead < 0x80 then
			return lead
		elseif lead < 0xE0 then
			return (lead - 0xC0) * 0x40 + (second - 0x80)
		elseif lead < 0xF0 then
			return (lead - 0xE0) * 0x1000 + (second - 0x80) * 0x40 + (third - 0x80)
		end
		return (lead - 0xF0) * 0x40000 + (second - 0x80) * 0x1000 + (third - 0x80) * 0x40 + (fourth - 0x80)
	end

	return Utf8
end
