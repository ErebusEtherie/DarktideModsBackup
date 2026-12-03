---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_migrate then
	return mod.hud_studio_migrate
end

---@class Migrate
local Migrate = {}

---@param body string
---@param from string
---@param to string
---@return string body, integer replacements
function Migrate.rewrite_body(body, from, to)
	local pattern = "%f[%w_]" .. string.gsub(from, "%p", "%%%0") .. "%f[^%w_]"
	return string.gsub(body, pattern, (string.gsub(to, "%%", "%%%%")))
end

---@class CodeSegment
---@field kind "code"|"string"|"comment"
---@field text string     the segment as written, delimiters included
---@field quote string?   a short string's quote character
---@field inner string?   a terminated short string's raw content

---@param body string
---@return CodeSegment[]
function Migrate.split_code(body)
	local segments = {}
	local length = #body
	local at, start = 1, 1

	local function flush(stop)
		if stop >= start then
			segments[#segments + 1] = { kind = "code", text = string.sub(body, start, stop) }
		end
	end
	local function long_close(level, from)
		local _, finish = string.find(body, "]" .. level .. "]", from, true)
		return finish or length
	end

	while at <= length do
		local char = string.sub(body, at, at)
		local close, segment = nil, nil
		if char == '"' or char == "'" then
			local i = at + 1
			while i <= length do
				local c = string.sub(body, i, i)
				if c == "\\" then
					i = i + 2
				elseif c == char or c == "\n" then
					break
				else
					i = i + 1
				end
			end
			local terminated = string.sub(body, i, i) == char
			close = terminated and i or math.min(i, length + 1) - 1
			segment = { kind = "string", quote = char }
			if terminated then
				segment.inner = string.sub(body, at + 1, close - 1)
			end
		elseif char == "-" and string.sub(body, at + 1, at + 1) == "-" then
			local level = string.match(body, "^%[(=*)%[", at + 2)
			if level then
				close = long_close(level, at + 4 + #level)
			else
				close = (string.find(body, "\n", at, true) or length + 1) - 1
			end
			segment = { kind = "comment" }
		elseif char == "[" then
			local level = string.match(body, "^%[(=*)%[", at)
			if level then
				close = long_close(level, at + 2 + #level)
				segment = { kind = "string" }
			end
		end

		if segment then
			flush(at - 1)
			segment.text = string.sub(body, at, close)
			segments[#segments + 1] = segment
			at = close + 1
			start = at
		else
			at = at + 1
		end
	end
	flush(length)
	return segments
end

---@param body string
---@param from string  an identifier
---@param to string    an identifier
---@return string body
function Migrate.rename_local(body, from, to)
	local segments = Migrate.split_code(body)
	local word = "()%f[%w_]" .. from .. "%f[^%w_]"
	local parts = {}
	for i = 1, #segments do
		local segment = segments[i]
		local text = segment.text
		if segment.kind == "code" then
			text = string.gsub(text, word, function(at)
				local before = string.match(string.sub(text, 1, at - 1), "([%.:]*)%s*$")
				if before ~= "." and before ~= ":" then
					return to
				end
			end)
		end
		parts[i] = text
	end
	return table.concat(parts)
end

---@param tree table
---@param renames table<string, string>  old field path -> new field path
function Migrate.rename_fields(tree, renames)
	for key, child in pairs(tree) do
		if type(child) == "table" then
			Migrate.rename_fields(child, renames)
		elseif key == "field" and renames[child] then
			tree.field = renames[child]
		elseif key == "body" and type(child) == "string" then
			for old, new in pairs(renames) do
				child = Migrate.rewrite_body(child, old, new)
			end
			tree.body = child
		end
	end
end

---@param tree table
---@param map table<string, LegacyLeaf>  old field path -> { field, options }
function Migrate.leaf_options(tree, map)
	local entry = type(tree.field) == "string" and map[tree.field]
	if entry then
		tree.field = entry.field
		local options = nil
		for id, choice in pairs(type(tree.options) == "table" and tree.options or {}) do
			options = options or {}
			options[id] = choice
		end
		for id, choice in pairs(entry.options or {}) do
			options = options or {}
			options[id] = choice
		end
		tree.options = options
	end
	for _, child in pairs(tree) do
		if type(child) == "table" then
			Migrate.leaf_options(child, map)
		end
	end
end

---@param body string
---@param from string
---@param to string
---@return string body, integer replacements
function Migrate.rewrite_source_reads(body, from, to)
	local segments = Migrate.split_code(body)
	local total = 0
	local word = "%f[%w_]" .. string.gsub(from, "%p", "%%%0") .. "%f[^%w_]"
	local declares = {
		"%f[%w_]local%s+[%w_,%s]-" .. word,
		"%f[%w_]function[^%(]*%([^%)]-" .. word,
		"%f[%w_]for%s+[%w_,%s]-" .. word,
		word .. "%s*=%f[^=]",
	}
	for i = 1, #segments do
		if segments[i].kind == "code" then
			for d = 1, #declares do
				if string.find(segments[i].text, declares[d]) then
					return body, 0
				end
			end
		end
	end
	for i = 1, #segments do
		local segment = segments[i]
		if segment.kind == "code" then
			local text = segment.text
			local parts, at, n = {}, 1, 0
			while true do
				local first, last = string.find(text, word, at)
				if not first then
					break
				end
				local before = string.sub(text, 1, first - 1)
				local after = string.sub(text, last + 1)
				local is_read = string.find(after, "^%s*[%.%[]") ~= nil
					and (string.find(before, "[%.:]%s*$") == nil or string.find(before, "%f[%w_]sources%s*%.%s*$") ~= nil)
				parts[#parts + 1] = string.sub(text, at, first - 1)
				parts[#parts + 1] = is_read and to or from
				if is_read then
					n = n + 1
				end
				at = last + 1
			end
			if n > 0 then
				parts[#parts + 1] = string.sub(text, at)
				segment.text = table.concat(parts)
				total = total + n
			end
		end
	end
	if total == 0 then
		return body, 0
	end
	local parts = {}
	for i = 1, #segments do
		parts[i] = segments[i].text
	end
	return table.concat(parts), total
end

---@param tree table
---@param from string
---@param to string
function Migrate.rename_source(tree, from, to)
	if tree.source == from then
		tree.source = to
	end
	if type(tree.body) == "string" then
		tree.body = Migrate.rewrite_source_reads(tree.body, from, to)
	end
	for _, child in pairs(tree) do
		if type(child) == "table" then
			Migrate.rename_source(child, from, to)
		end
	end
end

---@param tree table
---@param from string   the retired source id ("effects")
---@param to string     the source it moved under ("player_1")
---@param prefix string the group path, dot included ("effects.")
function Migrate.move_source(tree, from, to, prefix)
	if tree.source == from then
		tree.source = to
		if type(tree.field) == "string" then
			tree.field = prefix .. tree.field
		end
	end
	if type(tree.body) == "string" then
		tree.body = Migrate.rewrite_source_reads(tree.body, from, to .. "." .. string.sub(prefix, 1, -2))
	end
	for _, child in pairs(tree) do
		if type(child) == "table" then
			Migrate.move_source(child, from, to, prefix)
		end
	end
end

---@param block BlockData
---@param node_types table<string, true>  type id -> true
---@param from string
---@param to string
function Migrate.rename_value_field(block, node_types, from, to)
	local nodes = type(block.nodes) == "table" and block.nodes or {}
	for i = 1, #nodes do
		local node = nodes[i]
		local value = type(node) == "table" and node_types[node.type] and type(node.callbacks) == "table"
			and node.callbacks.value
		local record = type(value) == "table" and value[from]
		if record ~= nil and record ~= false then
			value[from] = nil
			if value[to] == nil then
				value[to] = record
				if type(record) == "table" then
					Migrate.rename_fields(record, { [from] = to })
				end
			end
		end
	end
end

mod.hud_studio_migrate = Migrate

return Migrate
