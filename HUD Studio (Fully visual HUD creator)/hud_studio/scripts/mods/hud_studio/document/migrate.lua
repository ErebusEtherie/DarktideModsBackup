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

mod.hud_studio_migrate = Migrate

return Migrate
