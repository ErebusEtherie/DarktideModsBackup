
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_autocomplete then
	return mod.hud_studio_ide_autocomplete
end

local DocsTree = mod:core(mod.hud_studio_ide_docs_tree_component, "hud/editor/elements/ide/ide_docs_tree")
local DocsData = mod:core(mod.hud_studio_ide_docs_data, "hud/editor/elements/ide/ide_docs_data")

local Utf8 = mod.dl.utf8
local Fuzzy = mod.dl.fuzzy

---@alias IdeSuggestionKind "variable" | "func" | "table" | "field" | "keyword" | "snippet"

---@class IdeSuggestion
---@field name string             what is typed to find it, and what Tab inserts
---@field kind IdeSuggestionKind
---@field type string             "" when unknown
---@field note string             "" when there is none
---@field insert string|nil       a snippet: what Tab inserts in the name's place
---@field caret integer|nil       ...and how many characters into it the caret lands

---@class IdeCallHint
---@field head string       "anim.approach("
---@field params string[]   "current: number", or the bare name when the type is unknown
---@field tail string       ") : number"
---@field active integer    the parameter the caret is on; may exceed #params

---@class IdeCompletePeer
---@field text string
---@field head string  "state" | "block.state"

---@class IdeCompleteModel
---@field scope string[]|nil       the open script's parameters
---@field rv string|nil            the local the scaffold declares above the body and returns
---@field node_type table|nil      the open node's type, for `value.` / `style.`
---@field functions WorkspaceFunctionRecord[]|nil  the workspace functions, for `workspace.` and their call hints
---@field vars { id: string, type: string, label: string? }[]|nil  the block's variables
---@field peers table<string, IdeCompletePeer[]>|nil  by the dotted head this script types
---@field prelude string|nil       code that runs before the buffer (a workspace function's setup box): its locals are in scope

---@class IdeSuggestions
---@field from integer  the caret index the typed word starts at: Tab replaces [from, caret)
---@field items IdeSuggestion[]

local Autocomplete = {}

local MAX_ITEMS = 40 
local MIN_PREFIX = 1 
local ALIAS_HOPS = 4

local NAME_SLOT = "<NAME>"

local LINE_ENDS_WITH_LOCAL = "%f[%w_]local%s+$" 
local LINE_IS_BLANK = "^%s*$" 
local LEADING_INDENT = "^[ \t]*"

local TYPE_IS_FUNCTION = "^fun"

local COMMA_SEPARATED_ITEM = "[^,]+"
local LONE_IDENTIFIER = "^%s*([%a_][%w_]*)%s*$"

local LOCAL_FUNCTION_NAME = "%f[%w_]local%s+function%s+([%a_][%w_]*)" 
local LOCAL_NAMES = "%f[%w_]local[ \t]+([%a_][%w_ \t,]-)[ \t]*[=\n]" 
local FUNCTION_PARAMETERS = "%f[%w_]function%s*[%w_.:]*%s*%(([^)]*)%)" 
local FOR_IN_NAMES = "%f[%w_]for%s+([%a_][%w_%s,]-)%s+in%f[^%w_]" 
local FOR_NUMERIC_NAME = "%f[%w_]for%s+([%a_][%w_]*)%s*="

local KEY_OF_NAMED_TABLE = "%f[%w_.]<NAME>%.([%a_][%w_]*)" 
local WRITE_OF_NAMED_TABLE_KEY = "%f[%w_.]<NAME>%.([%a_][%w_]*)[ \t]*=()" 
local REST_OF_LINE = "^[ \t]*([^\n]*)" 
local STARTS_WITH_NUMBER = "^%-?%.?%d" 
local STARTS_WITH_STRING = "^[\"'%[]%[?" 
local LEADING_WORD = "^(%a+)%f[^%w_]" 
local NAMED_TABLE_LITERAL_OPEN = "%f[%w_.]<NAME>[ \t]*=[ \t]*(){" 
local VALUE_IS_TABLE_LITERAL = "^%s*(){" 
local SETUP_CALL_OPEN = "%f[%w_.]setup%s*%(?%s*{()" 
local KEY_ASSIGNMENT_HERE = "^([%a_][%w_]*)%s*=()" 
local NAME_CHARACTER = "[%w_.]"

local ALIAS_OF_NAME = "%f[%w_.]()<NAME>[ \t]*=[ \t]*([%a_][%w_%.]*)[ \t]*\n"

local ALIAS_OF_CALL = "%f[%w_.]()<NAME>[ \t]*=[ \t]*([%a_][%w_%.:]*)[ \t]*%b()[ \t]*\n"

local PATH_VALUE_IN_LITERAL = "^[ \t]*([%a_][%w_%.]*)[ \t]*[,;}\n]"

local CALL_VALUE_IN_LITERAL = "^[ \t]*([%a_][%w_%.:]*)[ \t]*%b()[ \t]*[,;}\n]"

local STATE_KEY = "^state%.([%a_][%w_]*)$"

local PATH_SEGMENT = "[^.]+"
local DOT = "%."
local ESCAPED_DOT = "%%."

local CARET_MARKER = "%$"
local WHITESPACE_RUN = "%s+"

local LAST_LINE = "[^\n]*$" 
local TRAILING_WORD = "[%w_%.]*$" 
local UP_TO_LAST_CONCAT = "^.*%.%." 
local STARTS_WITH_DIGIT_OR_DOT = "^[%d%.]" 
local PATH_THEN_PREFIX = "^(.*)%.([%w_]*)$"

local TRAILING_CALLEE = "([%a_][%w_%.:]*)%s*$" 
local NAMED_FUNCTION_PARAMETERS = "%f[%w_]function%s+<NAME>%s*%(([^)]*)%)" 
local NAMED_FUNCTION_VALUE_PARAMETERS = "%f[%w_]<NAME>%s*=%s*function%s*%(([^)]*)%)" 
local PARAMETER_NAME = "[^,%s]+"

local function named(pattern, name)
	local escaped = name:gsub(DOT, ESCAPED_DOT)
	return (pattern:gsub(NAME_SLOT, function()
		return escaped
	end))
end

local KEYWORDS = {
	"and",
	"break",
	"do",
	"else",
	"elseif",
	"end",
	"false",
	"for",
	"function",
	"if",
	"in",
	"local",
	"nil",
	"not",
	"or",
	"repeat",
	"return",
	"then",
	"true",
	"until",
	"while",
}
local IS_KEYWORD = {}
for i = 1, #KEYWORDS do
	IS_KEYWORD[KEYWORDS[i]] = true
end

local INDENT = "    "

local function function_body(lead)
	if lead:find(LINE_ENDS_WITH_LOCAL) then
		return "function $()\n\t\nend"
	elseif lead:find(LINE_IS_BLANK) then
		return "local function $()\n\t\nend"
	end
	return "function($)\n\t\nend"
end

---@type { name: string, body: string | fun(lead: string): string }[]
local SNIPPETS = {
	{ name = "forpairs", body = "for key, value in pairs($) do\n\t\nend" },
	{ name = "foripairs", body = "for index, value in ipairs($) do\n\t\nend" },
	{ name = "fori", body = "for i = 1, $ do\n\t\nend" },
	{ name = "while", body = "while $ do\n\t\nend" },
	{ name = "if", body = "if $ then\n\t\nend" },
	{ name = "function", body = function_body },
	{ name = "elseif", body = "elseif $ then" },
	{ name = "then", body = "then\n\t$\nend" },
}

local function in_code(line)
	local quote = nil
	local at = 1
	while at <= #line do
		local char = line:sub(at, at)
		if quote then
			if char == "\\" then
				at = at + 1
			elseif char == quote then
				quote = nil
			end
		elseif char == '"' or char == "'" then
			quote = char
		elseif char == "-" and line:sub(at + 1, at + 1) == "-" then
			return false
		end
		at = at + 1
	end
	return quote == nil
end

local function add(list, name, kind, type_text, note)
	if list.seen[name] then
		return
	end
	local item = { name = name, kind = kind, type = type_text or "", note = note or "" }
	list.seen[name] = item
	list[#list + 1] = item
end

local function add_entries(list, entries)
	for i = 1, #entries do
		local entry = entries[i]
		local type_text = entry.type or ""
		local kind = (type_text:find(TYPE_IS_FUNCTION) and "func") or (entry.link and "table") or "field"
		add(list, entry.name, kind, type_text, entry.note)
	end
end

local function add_names(list, names, type_text)
	for name in names:gmatch(COMMA_SEPARATED_ITEM) do
		name = name:match(LONE_IDENTIFIER)
		if name and not IS_KEYWORD[name] then
			add(list, name, "variable", type_text)
		end
	end
end

local function add_locals(list, before)
	for name in before:gmatch(LOCAL_FUNCTION_NAME) do
		add(list, name, "func", "local")
	end
	for names in before:gmatch(LOCAL_NAMES) do
		add_names(list, names, "local")
	end
	for names in before:gmatch(FUNCTION_PARAMETERS) do
		add_names(list, names, "param")
	end
	for names in before:gmatch(FOR_IN_NAMES) do
		add_names(list, names, "local")
	end
	for name in before:gmatch(FOR_NUMERIC_NAME) do
		add(list, name, "variable", "local")
	end
end

local function add_keys(list, text, head)
	for key in text:gmatch(named(KEY_OF_NAMED_TABLE, head)) do
		add(list, key, "field")
	end
end

local function literal_type(value)
	local word = value:match(LEADING_WORD)
	if value:find(STARTS_WITH_NUMBER) then
		return "number"
	elseif value:find(STARTS_WITH_STRING) then
		return "string"
	elseif word == "true" or word == "false" then
		return "boolean"
	elseif value:sub(1, 1) == "{" then
		return "table"
	end
	return nil
end

local function add_written_keys(list, text, head)
	for key, after in text:gmatch(named(WRITE_OF_NAMED_TABLE_KEY, head)) do

		if text:sub(after, after) ~= "=" then
			local type_text = literal_type(text:match(REST_OF_LINE, after))
			local known = list.seen[key]
			if not known then
				add(list, key, "field", type_text)
			elseif known.type == "" and type_text then
				known.type = type_text
			end
		end
	end
end

local function each_key_of_literal(text, open, visit)
	local depth = 1
	local at = open + 1
	while depth > 0 and at <= #text do
		local char = text:sub(at, at)
		if char == "{" then
			depth = depth + 1
		elseif char == "}" then
			depth = depth - 1
		elseif depth == 1 and not text:sub(at - 1, at - 1):match(NAME_CHARACTER) then
			local key, after = text:match(KEY_ASSIGNMENT_HERE, at)

			if key and text:sub(after, after) ~= "=" then
				visit(key, after)
				at = after - 1
			end
		end
		at = at + 1
	end
end

local function add_keys_of_literal(list, text, open, typed)
	each_key_of_literal(text, open, function(key, after)
		add(list, key, "field", typed and literal_type(text:match(REST_OF_LINE, after)) or nil)
	end)
end

local function literal_opens(text, path, count)
	local name = table.concat(path, ".", 1, count)
	local opens = {}
	for open in text:gmatch(named(NAMED_TABLE_LITERAL_OPEN, name)) do
		opens[#opens + 1] = open
	end
	if name == "state" then
		for after in text:gmatch(SETUP_CALL_OPEN) do
			opens[#opens + 1] = after - 1
		end
	end
	if count > 1 then
		local parents = literal_opens(text, path, count - 1)
		for i = 1, #parents do
			each_key_of_literal(text, parents[i], function(key, after)
				local open = key == path[count] and text:match(VALUE_IS_TABLE_LITERAL, after)
				if open then
					opens[#opens + 1] = open
				end
			end)
		end
	end
	return opens
end

local function add_literal_keys(list, text, path)
	local opens = literal_opens(text, path, #path)
	for i = 1, #opens do
		add_keys_of_literal(list, text, opens[i], true)
	end
end

local function split_path(dotted)
	local path = {}
	for segment in dotted:gmatch(PATH_SEGMENT) do
		path[#path + 1] = segment
	end
	return path
end

local ALIAS_PATTERNS = { ALIAS_OF_NAME, ALIAS_OF_CALL }

local function assigned_path(text, name)
	local target, target_at
	for _, pattern in ipairs(ALIAS_PATTERNS) do
		for at, found in text:gmatch(named(pattern, name)) do
			if not target_at or at > target_at then
				target, target_at = found, at
			end
		end
	end
	local key = name:match(STATE_KEY)
	if key then
		for after in text:gmatch(SETUP_CALL_OPEN) do
			each_key_of_literal(text, after - 1, function(found, value_at)
				if found == key then
					target = text:match(PATH_VALUE_IN_LITERAL, value_at)
						or text:match(CALL_VALUE_IN_LITERAL, value_at)
						or target
				end
			end)
		end
	end
	return target and (target:gsub(":", "."))
end

local function alias_target(before, buffer, model, path, count)
	local target = assigned_path(count == 1 and before or buffer, table.concat(path, ".", 1, count))
	if target or count == 1 then
		return target
	end
	local peers = model.peers and model.peers[table.concat(path, ".", 1, count - 1)]
	for i = 1, #(peers or {}) do
		target = assigned_path(peers[i].text .. "\n", peers[i].head .. "." .. path[count]) or target
	end
	return target
end

---@param model IdeCompleteModel
---@param buffer string  the whole buffer, for table keys written below the caret too
local function resolve_alias(before, path, model, buffer)
	before = before .. "\n"
	buffer = buffer .. "\n"
	for _ = 1, ALIAS_HOPS do
		local count = #path
		local target = nil
		while count > 0 and not target do
			target = alias_target(before, buffer, model, path, count)
			if not target then
				count = count - 1
			end
		end
		if not target then
			break
		end
		local resolved = split_path(target)
		for i = count + 1, #path do
			resolved[#resolved + 1] = path[i]
		end
		path = resolved
	end
	return path
end

local function is_global(name)
	local globals = DocsData.globals
	for i = 1, #globals do
		if globals[i].name == name then
			return true
		end
	end
	return false
end

local function docs_entries(model, path)
	local head = path[1]
	local docs_path = path

	if not (DocsData.params[head] or DocsData.runtime[head]) and (is_global(head) or head == "workspace") then
		docs_path = { "globals" }
		for i = 1, #path do
			docs_path[#docs_path + 1] = path[i]
		end
	end
	return DocsTree.entries(model, docs_path)
end

---@param list table
---@param model IdeCompleteModel
---@param typed string[]  the path as typed
---@param before string  the buffer above the word being typed
---@param buffer string  the whole buffer, less that word
local function add_members(list, model, typed, before, buffer)
	local path = resolve_alias(before, typed, model, buffer)
	local head = path[1]

	if head == "vars" and #path == 1 then
		local vars = model.vars or {}
		for i = 1, #vars do
			add(list, vars[i].id, "variable", vars[i].type, vars[i].label)
		end
	end

	add_entries(list, docs_entries(model, path))

	local typed_head = table.concat(typed, ".")
	local resolved_head = table.concat(path, ".")
	add_literal_keys(list, buffer, path)
	add_written_keys(list, buffer, typed_head)
	if resolved_head ~= typed_head then
		add_literal_keys(list, buffer, typed)
		add_written_keys(list, buffer, resolved_head)
	end

	local base = #path
	while base > 0 and not (model.peers and model.peers[table.concat(path, ".", 1, base)]) do
		base = base - 1
	end
	local peers = base > 0 and model.peers[table.concat(path, ".", 1, base)] or {}
	for i = 1, #peers do
		local peer_path = split_path(peers[i].head)
		for k = base + 1, #path do
			peer_path[#peer_path + 1] = path[k]
		end
		add_literal_keys(list, peers[i].text, peer_path)
		add_written_keys(list, peers[i].text, table.concat(peer_path, "."))
	end
	add_keys(list, buffer, typed_head)
	if resolved_head ~= typed_head then
		add_keys(list, buffer, resolved_head)
	end
end

local function add_snippets(list, lead)
	local indent = lead:match(LEADING_INDENT)
	for i = 1, #SNIPPETS do
		local snippet = SNIPPETS[i]

		if not list.seen[snippet.name] then
			local body = type(snippet.body) == "function" and snippet.body(lead) or snippet.body
			add(list, snippet.name, "snippet", "snippet", (body:gsub(CARET_MARKER, ""):gsub(WHITESPACE_RUN, " ")))
			local item = list[#list]
			body = body:gsub("\n", "\n" .. indent):gsub("\t", INDENT)
			item.caret = body:find("$", 1, true) - 1
			item.insert = body:gsub(CARET_MARKER, "")
		end
	end
end

---@param list table
---@param model IdeCompleteModel
---@param before string  the buffer above the word
---@param lead string  the caret's line, up to the word
local function add_names_in_scope(list, model, before, lead)

	if model.rv then
		add(list, model.rv, "variable", "local", "returned")
	end
	add_locals(list, before)
	add_snippets(list, lead)
	local scope = model.scope or {}
	for i = 1, #scope do
		local doc = DocsData.params[scope[i]] or DocsData.runtime[scope[i]]
		add(list, scope[i], "variable", doc and doc.type, doc and doc.note)
	end
	if model.vars and #model.vars > 0 then
		add(list, "vars", "table", "table")
	end
	add_entries(list, DocsTree.entries(model, { "globals" }))
	for i = 1, #KEYWORDS do
		add(list, KEYWORDS[i], "keyword")
	end
end

local function name_of(item)
	return item.name
end

local function prelude_of(model)
	return model.prelude and (model.prelude .. "\n") or ""
end

---@return IdeSuggestion[]
local function rank(list, prefix)
	local items = {}
	if prefix == "" then
		for i = 1, math.min(#list, MAX_ITEMS) do
			items[i] = list[i]
		end
		return items
	end
	local lowered = prefix:lower()
	local others = {}
	for i = 1, #list do
		local item = list[i]
		if item.name == prefix then
			table.insert(items, 1, item)
		elseif item.name:sub(1, #prefix):lower() == lowered then
			items[#items + 1] = item
		else
			others[#others + 1] = item
		end
	end
	local hits = Fuzzy.rank(prefix, others, name_of, true)
	for i = 1, #hits do
		items[#items + 1] = hits[i]
	end
	for i = #items, MAX_ITEMS + 1, -1 do
		items[i] = nil
	end
	return items
end

---@param text string  the whole buffer
---@param caret integer  1-based character index, as TextEdit.caret()
---@param model IdeCompleteModel
---@param asked boolean|nil
---@return IdeSuggestions|nil
function Autocomplete.suggest(text, caret, model, asked)
	local before = caret > 1 and Utf8.sub(text, 1, caret - 1) or ""
	local line = before:match(LAST_LINE)
	if not in_code(line) then
		return nil
	end

	local token = (line:match(TRAILING_WORD):gsub(UP_TO_LAST_CONCAT, ""))

	if (token == "" and not asked) or token:find(STARTS_WITH_DIGIT_OR_DOT) then
		return nil
	end
	local head, prefix = token:match(PATH_THEN_PREFIX)
	if not head then
		prefix = token
		if #prefix < MIN_PREFIX and not asked then
			return nil
		end
	end

	local above = prelude_of(model) .. before:sub(1, #before - #token)
	local buffer = above .. " " .. text:sub(#before + 1)

	local list = { seen = {} }
	if head then
		add_members(list, model, split_path(head), above, buffer)
	else
		add_names_in_scope(list, model, above, line:sub(1, #line - #token))
	end

	local items = rank(list, prefix)
	if not items or #items == 0 then
		return nil
	end

	if text:sub(#before + 1, #before + 1) ~= "(" then
		for i = 1, #items do
			local item = items[i]
			if item.kind == "func" then
				item.insert = item.name .. "()"
				item.caret = #item.name + 1
			end
		end
	end

	return { from = caret - #prefix, items = items }
end

local CLOSER = { [")"] = "(", ["]"] = "[", ["}"] = "{" }

---@return string|nil bracket, integer|nil at, integer|nil commas
local function open_bracket(before)
	local stack = {}
	local at, length = 1, #before
	while at <= length do
		local char = before:sub(at, at)
		if char == '"' or char == "'" then
			at = at + 1
			while at <= length and before:sub(at, at) ~= char do
				at = at + (before:sub(at, at) == "\\" and 2 or 1)
			end
		elseif char == "-" and before:sub(at + 1, at + 1) == "-" then
			at = (before:find("\n", at, true) or length + 1) - 1
		elseif char == "(" or char == "[" or char == "{" then
			stack[#stack + 1] = { bracket = char, at = at, commas = 0 }
		elseif CLOSER[char] then

			if #stack == 0 or stack[#stack].bracket ~= CLOSER[char] then
				return nil
			end
			stack[#stack] = nil
		elseif char == "," and #stack > 0 then
			stack[#stack].commas = stack[#stack].commas + 1
		end
		at = at + 1
	end
	local top = stack[#stack]
	if top then
		return top.bracket, top.at, top.commas
	end
	return nil
end

local function buffer_params(before, name)
	local params = before:match(named(NAMED_FUNCTION_PARAMETERS, name))
		or before:match(named(NAMED_FUNCTION_VALUE_PARAMETERS, name))
	if not params then
		return nil
	end
	local out = {}
	for param in params:gmatch(PARAMETER_NAME) do
		out[#out + 1] = param
	end
	return out
end

---@param text string  the whole buffer
---@param caret integer  1-based character index, as TextEdit.caret()
---@param model IdeCompleteModel
---@return IdeCallHint|nil
function Autocomplete.call_hint(text, caret, model)
	local before = caret > 1 and Utf8.sub(text, 1, caret - 1) or ""
	local bracket, at, commas = open_bracket(before)
	if bracket ~= "(" then
		return nil
	end

	local callee = before:sub(1, at - 1):match(TRAILING_CALLEE)
	if not callee or IS_KEYWORD[callee] then
		return nil
	end
	local path = split_path((callee:gsub(":", ".")))
	local name = table.remove(path)

	local prelude = prelude_of(model)
	before, text = prelude .. before, prelude .. text

	local params, returns
	if #path == 0 then
		params = buffer_params(before, name)
	end
	if not params then

		local entries = #path == 0 and DocsTree.entries(model, { "globals" })
			or docs_entries(model, resolve_alias(before, path, model, text))
		for i = 1, #entries do
			if entries[i].name == name and entries[i].raw_type then
				params, returns = DocsTree.signature(entries[i].raw_type)
				break
			end
		end
	end
	if not params then
		return nil
	end
	return {
		head = callee .. "(",
		params = params,
		tail = returns and (") : " .. returns) or ")",
		active = commas + 1,
	}
end

mod.hud_studio_ide_autocomplete = Autocomplete

return Autocomplete
