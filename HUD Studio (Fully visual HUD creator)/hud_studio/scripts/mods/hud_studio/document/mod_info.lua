---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_mod_info then
	return mod.hud_studio_mod_info
end

local File = mod.dl.file

---@class ModInfoRecord
---@field name string?    the mod's readable name
---@field author string?  nil when the file is missing, unreadable or names nobody

---@class ModInfo
local ModInfo = {}

---@type table<string, ModInfoRecord>
local cache = {}

---@param text any
---@return string?
local function usable(text)
	if type(text) ~= "string" then
		return nil
	end
	text = text:match("^%s*(.-)%s*$")
	return text ~= "" and text or nil
end

---@param id string
---@return ModInfoRecord
function ModInfo.read(id)
	local key = string.lower(id)
	local cached = cache[key]
	if cached then
		return cached
	end
	local record = {}
	cache[key] = record
	local text = File.read(File.mods(id .. "/info.json"))
	local json = rawget(_G, "cjson")
	if type(text) ~= "string" or not json then
		return record
	end

	text = text:gsub("^\239\187\191", ""):gsub(",(%s*[}%]])", "%1")
	local ok, data = pcall(json.decode, text)
	if ok and type(data) == "table" then
		record.name = usable(data.name)
		record.author = usable(data.author)
	end
	return record
end

function ModInfo.drop_cache()
	cache = {}
end

---@param text string
---@return string
local function quoted(text)
	return '"' .. text:gsub('[%c"\\]', function(char)
		if char == '"' or char == "\\" then
			return "\\" .. char
		end
		return string.format("\\u%04x", char:byte())
	end) .. '"'
end

---@param name string
---@param description string
---@param author string  "" when nobody could be named: the author fills it in
---@return string
function ModInfo.source(name, description, author)
	return string.format(
		'{\n  "name": %s,\n  "description": %s,\n  "version": "1.0",\n  "author": %s\n}\n',
		quoted(name),
		quoted(description),
		quoted(author)
	)
end

mod.hud_studio_mod_info = ModInfo

return ModInfo
