
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_rich_text_component then
	return mod.hud_studio_ide_rich_text_component
end

local COLOR = {
	COMMENT = { 255, 119, 123, 128 },
	RESERVED = { 255, 189, 120, 199 },
	TYPE = { 255, 229, 192, 123 },
	TOKEN = { 255, 194, 108, 98 },
	FUNCTION = { 255, 86, 175, 221 },
	STRING = { 255, 126, 173, 101 },
	PARENTHESES = { 255, 209, 141, 78 },
	SYMBOL = { 255, 171, 173, 155 },
	ENTRY = { 255, 168, 168, 168 },
	BRACKET = { 255, 199, 154, 87 },
	PRIMITIVE = { 255, 199, 154, 87 },
	CLASS = { 255, 245, 203, 133 },
	GLOBAL_FUNCTION = { 255, 49, 174, 174 },
	NATIVE_TABLE = { 255, 245, 203, 133 },
}

local RESERVED_WORDS = {
	"function",
	"local",
	"if",
	"then",
	"return",
	"end",
	"for",
	"while",
	"do",
	"else",
	"elseif",
	"repeat",
	"until",
	"break",
	"in",
	"and",
	"or",
	"not",
}

local GLOBAL_FUNCTIONS = {
	"tostring",
	"tonumber",
	"pairs",
	"ipairs",
	"select",
	"type",
}

local CLASSES = {
	"math",
	"string",
	"table",
}

local PRIMITIVE = {
	"true",
	"false",
	"nil",
}

local SYMBOLS = {
	"+",
	"-",
	",",
	"=",
	".",
	"~",
	">",
	"<",
	":",
	"and",
	"not",
}

local BRACKETS = {
	"[",
	"]",
	"{",
	"}",
}

local IdeRichText = {}

IdeRichText.colors = COLOR

local function set_of(array)
	local set = {}
	for i = 1, #array do
		set[array[i]] = true
	end
	return set
end

local IS_RESERVED = set_of(RESERVED_WORDS)
local IS_GLOBAL_FUNCTION = set_of(GLOBAL_FUNCTIONS)
local IS_CLASS = set_of(CLASSES)
local IS_PRIMITIVE = set_of(PRIMITIVE)
local IS_SYMBOL = set_of(SYMBOLS)
local IS_BRACKET = set_of(BRACKETS)

local CUSTOM_CLASSES = {}
local CUSTOM_GLOBAL_FUNCTIONS = {}

local FORMAT_CACHE_MAX = 4096
local _format_cache = {}

local _closer_cache = {}
local _format_cache_count = 0

local function reset_cache()
	_format_cache = {}
	_closer_cache = {}
	_format_cache_count = 0
end

function IdeRichText.set_custom_classes(array)
	CUSTOM_CLASSES = set_of(array)
	reset_cache()
end

function IdeRichText.set_custom_global_functions(array)
	CUSTOM_GLOBAL_FUNCTIONS = set_of(array)
	reset_cache()
end

local function rich(text, color)
	return mod.dl.str.rich_text(text, { color = color })
end

local NAMED_TAGS = { param = true, field = true }

local function annotation(comment)
	local prefix, tag, rest = comment:match("^(%-%-%-%s*)(@%a+)(.*)$")
	if not tag then
		return nil
	end

	local name_part = ""
	if NAMED_TAGS[tag:sub(2)] then
		name_part, rest = rest:match("^(%s*%S*)(.*)$")
	end

	local type_part, desc = rest:match("^(%s*%S*)(.*)$")
	while true do
		local union = desc:match("^%s*|%s*%S+")
		if not union then
			break
		end
		type_part, desc = type_part .. union, desc:sub(#union + 1)
	end

	return rich(prefix, COLOR.COMMENT)
		.. rich(tag, COLOR.RESERVED)
		.. (name_part ~= "" and rich(name_part, COLOR.TOKEN) or "")
		.. (type_part ~= "" and rich(type_part, COLOR.CLASS) or "")
		.. (desc ~= "" and rich(desc, COLOR.COMMENT) or "")
end

local function scan(str, closer)
	local result = {}

	local i = 1
	local length = #str

	if closer then
		local _, close_end = str:find(closer, 1, true)
		table.insert(result, rich(str:sub(1, close_end or length), COLOR.COMMENT))
		if not close_end then
			return table.concat(result), closer
		end
		i = close_end + 1
		closer = nil
	end

	local expecting_function_name = false

	local expecting_table_token = false

	local expecting_local_identifier = false

	while i <= length do
		local char = str:sub(i, i)

		if char == "-" and str:sub(i + 1, i + 1) == "-" then
			local start = i

			i = i + 2

			local level = str:match("^%[(=*)%[", i)
			if level then
				local block_closer = "]" .. level .. "]"
				local _, close_end = str:find(block_closer, i + #level + 2, true)
				if not close_end then
					table.insert(result, rich(str:sub(start), COLOR.COMMENT))
					return table.concat(result), block_closer
				end
				i = close_end + 1
			else
				while i <= length do
					if str:sub(i, i) == "\n" then
						break
					end

					i = i + 1
				end
			end

			local comment = str:sub(start, i - 1)
			table.insert(result, annotation(comment) or rich(comment, COLOR.COMMENT))
		elseif IS_BRACKET[char] then
			table.insert(result, rich(char, COLOR.BRACKET))

			i = i + 1

		elseif char == "'" or char == '"' then
			local quote = char
			local start = i

			i = i + 1

			while i <= length do
				local current = str:sub(i, i)

				if current == "\\" then
					i = i + 2

				elseif current == quote then
					i = i + 1
					break
				else
					i = i + 1
				end
			end

			table.insert(result, rich(str:sub(start, i - 1), COLOR.STRING))

		elseif char == ":" then
			expecting_function_name = true

			table.insert(result, rich(char, COLOR.SYMBOL))

			i = i + 1

		elseif char == "." then

			local dots = str:match("^%.+", i)

			expecting_table_token = #dots == 1

			table.insert(result, rich(dots, COLOR.SYMBOL))

			i = i + #dots

		elseif char:match("[%a_]") then
			local start = i

			i = i + 1

			while i <= length do
				local current = str:sub(i, i)

				if current:match("[%w_]") then
					i = i + 1
				else
					break
				end
			end

			local word = str:sub(start, i - 1)

			local is_table_member = expecting_table_token
			expecting_table_token = false

			if expecting_function_name then
				table.insert(result, rich(word, COLOR.FUNCTION))

				expecting_function_name = false

			elseif IS_RESERVED[word] then
				table.insert(result, rich(word, COLOR.RESERVED))

				if word == "function" then
					expecting_function_name = true

				elseif word == "local" then
					expecting_local_identifier = true
				end

			else

				local lookahead = i

				while lookahead <= length and str:sub(lookahead, lookahead):match("%s") do
					lookahead = lookahead + 1
				end

				if str:sub(lookahead, lookahead) == "(" then
					table.insert(
						result,
						rich(
							word,
							((IS_GLOBAL_FUNCTION[word] or CUSTOM_GLOBAL_FUNCTIONS[word]) and COLOR.GLOBAL_FUNCTION)
								or COLOR.FUNCTION
						)
					)
				elseif IS_PRIMITIVE[word] then
					table.insert(result, rich(word, COLOR.PRIMITIVE))
				elseif IS_GLOBAL_FUNCTION[word] or CUSTOM_GLOBAL_FUNCTIONS[word] then
					table.insert(result, rich(word, COLOR.GLOBAL_FUNCTION))
				elseif IS_CLASS[word] or CUSTOM_CLASSES[word] then
					table.insert(result, rich(word, COLOR.CLASS))
				elseif is_table_member then

					table.insert(result, rich(word, COLOR.ENTRY))
				else
					table.insert(result, rich(word, COLOR.TOKEN))
				end
			end

		elseif char:match("%d") then
			local start = i

			while i <= length and str:sub(i, i):match("%d") do
				i = i + 1
			end

			if str:sub(i, i) == "." and str:sub(i + 1, i + 1):match("%d") then
				i = i + 1

				while i <= length and str:sub(i, i):match("%d") do
					i = i + 1
				end
			end

			table.insert(result, rich(str:sub(start, i - 1), COLOR.PRIMITIVE))

		elseif char == "(" then
			table.insert(result, rich(char, COLOR.PARENTHESES))

			if expecting_function_name then
				expecting_function_name = false
			end

			expecting_local_identifier = false

			i = i + 1

		elseif char == ")" then
			table.insert(result, rich(char, COLOR.PARENTHESES))

			expecting_local_identifier = false

			i = i + 1

		elseif IS_SYMBOL[char] then
			table.insert(result, rich(char, COLOR.SYMBOL))

			i = i + 1

		else
			table.insert(result, char)

			if expecting_local_identifier then
				if not char:match("%s") and char ~= "," then
					expecting_local_identifier = false
				end
			end

			i = i + 1
		end
	end

	return table.concat(result), nil
end

---@param str string
---@param closer string|nil
---@return string formatted
---@return string|nil closer
function IdeRichText.format_string(str, closer)

	local key = closer and (closer .. "\0" .. str) or str
	local cached = _format_cache[key]

	if cached then
		return cached, _closer_cache[key] or nil
	end

	local formatted, open = scan(str, closer)

	if _format_cache_count >= FORMAT_CACHE_MAX then
		reset_cache()
	end

	_format_cache[key] = formatted
	_closer_cache[key] = open or false
	_format_cache_count = _format_cache_count + 1

	return formatted, open
end

mod.hud_studio_ide_rich_text_component = IdeRichText

return IdeRichText
