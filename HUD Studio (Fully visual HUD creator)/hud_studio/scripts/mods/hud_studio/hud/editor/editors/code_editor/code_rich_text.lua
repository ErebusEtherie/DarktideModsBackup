
local mod = get_mod("hud_studio")

if mod.ide_code_rich_text then
	return mod.ide_code_rich_text
end

local COLOR = {
	COMMENT = { 255, 119, 123, 128 },
	RESERVED = { 255, 189, 120, 199 },
	TYPE = { 255, 229, 192, 123 },
	TOKEN = { 255, 194, 108, 98 },
	FUNCTION = { 255, 86, 175, 221 },
	STRING = { 255, 126, 173, 101 },
	IDE_BG = { 255, 40, 44, 52 },
	PARENTHESES = { 255, 209, 141, 78 },
	SYMBOL = { 255, 171, 173, 155 },
	ENTRY = { 255, 168, 168, 168 },
	BRACKET = { 255, 199, 154, 87 },
	PRIMITIVE = { 255, 199, 154, 87 },
	CLASS = { 255, 245, 203, 133 },
	GLOBAL_FUNCTION = { 255, 82, 174, 190 },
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

local CodeRichText = {}

CodeRichText.colors = COLOR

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
local _format_cache_count = 0

local function reset_cache()
	_format_cache = {}
	_format_cache_count = 0
end

function CodeRichText.set_custom_classes(array)
	CUSTOM_CLASSES = set_of(array)
	reset_cache()
end

function CodeRichText.set_custom_global_functions(array)
	CUSTOM_GLOBAL_FUNCTIONS = set_of(array)
	reset_cache()
end

local function rich(text, color)
	return mod.dl.str.rich_text(text, { color = color })
end

local function scan(str)
	local result = {}

	local i = 1
	local length = #str

	local expecting_function_name = false

	local expecting_table_token = false

	local expecting_local_identifier = false

	local function_call_depth = 0

	while i <= length do
		local char = str:sub(i, i)

		if char == "-" and str:sub(i + 1, i + 1) == "-" then
			local start = i

			i = i + 2

			while i <= length do
				if str:sub(i, i) == "\n" then
					break
				end

				i = i + 1
			end

			table.insert(result, rich(str:sub(start, i - 1), COLOR.COMMENT))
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
			expecting_table_token = true

			table.insert(result, rich(char, COLOR.SYMBOL))

			i = i + 1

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

			elseif function_call_depth > 0 then
				table.insert(result, rich(word, COLOR.TOKEN))

			else

				local lookahead = i

				while lookahead <= length and str:sub(lookahead, lookahead):match("%s") do
					lookahead = lookahead + 1
				end

				if str:sub(lookahead, lookahead) == "(" then
					table.insert(result, rich(word, COLOR.FUNCTION))
				elseif IS_PRIMITIVE[word] then
					table.insert(result, rich(word, COLOR.PRIMITIVE))
				elseif IS_GLOBAL_FUNCTION[word] or CUSTOM_GLOBAL_FUNCTIONS[word] then
					table.insert(result, rich(word, COLOR.GLOBAL_FUNCTION))
				elseif IS_CLASS[word] or CUSTOM_CLASSES[word] then
					table.insert(result, rich(word, COLOR.CLASS))
				else
					if expecting_table_token then

						if str:sub(lookahead, lookahead) == "(" then
							table.insert(result, rich(word, COLOR.FUNCTION))
						else
							table.insert(result, rich(word, COLOR.ENTRY))
						end

						expecting_table_token = false
					else
						table.insert(result, rich(word, COLOR.TOKEN))
					end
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

			local previous = i - 1

			while previous > 0 and str:sub(previous, previous):match("%s") do
				previous = previous - 1
			end

			local previous_char = str:sub(previous, previous)

			if previous_char:match("[%w_]") then
				function_call_depth = function_call_depth + 1
			end

			expecting_local_identifier = false

			i = i + 1

		elseif char == ")" then
			table.insert(result, rich(char, COLOR.PARENTHESES))

			if function_call_depth > 0 then
				function_call_depth = function_call_depth - 1
			end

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

	return table.concat(result)
end

function CodeRichText.format_string(str)
	local cached = _format_cache[str]

	if cached then
		return cached
	end

	local formatted = scan(str)

	if _format_cache_count >= FORMAT_CACHE_MAX then
		reset_cache()
	end

	_format_cache[str] = formatted
	_format_cache_count = _format_cache_count + 1

	return formatted
end

mod.ide_code_rich_text = CodeRichText

return CodeRichText
