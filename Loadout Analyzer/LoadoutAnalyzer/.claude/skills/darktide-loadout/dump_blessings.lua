-- Dumps every weapon blessing (trait template) and its buff templates from the game source to JSON.
-- usage: luajit dump_blessings.lua <source scripts folder> <output json>
-- Run through generate_blessing_doc.py, which adds the in-game names from loc_names.json.
--
-- The game's own files are executed, so clones, rarity overrides and BuffSettings keys come out as
-- the game sees them. Everything else they require (utilities, damage tables, helper functions) is
-- replaced by a stand-in that remembers its path, so a field like ConditionalFunctions.is_item_slot_wielded
-- is written out by name. Inline functions are written as "fn:<file>:<first line>-<last line>".
local ROOT, OUT = arg[1], arg[2]
if not ROOT or not OUT then
	io.stderr:write("usage: luajit dump_blessings.lua <source scripts folder> <output json>\n")
	os.exit(1)
end
ROOT = ROOT:gsub("\\", "/"):gsub("/$", "")

-- Stand-ins -------------------------------------------------------------------------------------
local PROXY = {}
local proxy_meta = {}
local function proxy(name)
	return setmetatable({ [PROXY] = name }, proxy_meta)
end
proxy_meta.__index = function(self, key)
	local child = proxy(rawget(self, PROXY) .. "." .. tostring(key))
	rawset(self, key, child)
	return child
end
proxy_meta.__call = function(self, ...) return proxy(rawget(self, PROXY) .. "()") end
for _, op in ipairs({ "add", "sub", "mul", "div", "mod", "pow", "concat", "unm" }) do
	proxy_meta["__" .. op] = function(a, b)
		local name = type(a) == "table" and rawget(a, PROXY) or tostring(a)
		return proxy(name)
	end
end
proxy_meta.__lt = function() return false end
proxy_meta.__le = function() return false end

local function clone(v)
	if type(v) ~= "table" or getmetatable(v) == proxy_meta then return v end
	local out = {}
	for k, x in pairs(v) do out[k] = clone(x) end
	return out
end
table.clone = clone
table.make_unique = function() end
table.merge = function(a, b)
	for k, v in pairs(b or {}) do a[k] = v end
	return a
end
table.add_missing = function(a, b)
	for k, v in pairs(b or {}) do
		if a[k] == nil then a[k] = v end
	end
	return a
end
table.clear = function(t) for k in pairs(t) do t[k] = nil end end
table.crawl = function() end
table.is_empty = function(t) return next(t) == nil end
table.append = function(a, b) for _, v in ipairs(b or {}) do a[#a + 1] = v end return a end
table.array_to_set = function() return {} end
table.mirror_array_inplace = function(t) return t end
table.set = function() return {} end
table.keys = function(t) local o = {} for k in pairs(t) do o[#o + 1] = k end return o end
table.enum = function(...)
	local out = {}
	for _, name in ipairs({ ... }) do out[name] = name end
	return out
end
upairs = pairs
function math.degrees_to_radians(d) return d * math.pi / 180 end
function math.radians_to_degrees(r) return r * 180 / math.pi end
Script = proxy("Script")
Managers = proxy("Managers")
Unit = proxy("Unit")
Vector3 = proxy("Vector3")
Quaternion = proxy("Quaternion")
Application = proxy("Application")
World = proxy("World")
Localize = function(s) return s end
function math.clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
function math.lerp(a, b, t) return a + (b - a) * t end
function math.round(v) return math.floor(v + 0.5) end
function math.ilerp(a, b, v) return (v - a) / (b - a) end
function math.clamp01(v) return math.max(0, math.min(1, v)) end
math.radians = math.rad
math.degrees = math.deg
function math.remap(a, b, c, d, v) return c + (v - a) / (b - a) * (d - c) end
function math.easeOutCubic(t) return t end
function math.round_with_precision(v, p) local m = 10 ^ (p or 0) return math.floor(v * m + 0.5) / m end
math.pi2 = math.pi * 2
function string.split(s, sep)
	local out = {}
	for part in (s .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do out[#out + 1] = part end
	return out
end
function string.starts_with(s, p) return s:sub(1, #p) == p end
function string.ends_with(s, p) return p == "" or s:sub(-#p) == p end
function string.contains(s, p) return s:find(p, 1, true) ~= nil end

local function read(path)
	local f = io.open(path, "rb")
	if not f then return nil end
	local text = f:read("*a")
	f:close()
	return (text:gsub("^\239\187\191", ""))
end

local REAL = {
	["scripts/settings/buff/buff_settings"] = true,
	["scripts/settings/buff/weapon_buff_templates"] = true,
}
local REAL_PREFIX = {
	"scripts/settings/buff/weapon_traits_buff_templates/",
	"scripts/settings/equipment/weapon_traits/",
}
local function is_real(path)
	if REAL[path] then return true end
	for _, prefix in ipairs(REAL_PREFIX) do
		if path:sub(1, #prefix) == prefix then return true end
	end
	return false
end

local loaded, load_errors = {}, {}
loaded["scripts/utilities/breed_queries"] = { minion_breeds_by_name = function() return {} end }
local function game_require(path)
	if loaded[path] ~= nil then return loaded[path] end
	if not is_real(path) then
		loaded[path] = proxy(path:match("([^/]+)$"))
		return loaded[path]
	end
	local file = ROOT .. "/" .. path .. ".lua"
	local text = read(file)
	if not text then
		load_errors[#load_errors + 1] = "missing " .. file
		loaded[path] = proxy(path)
		return loaded[path]
	end
	local chunk, err = loadstring(text, "@" .. path .. ".lua")
	if not chunk then
		load_errors[#load_errors + 1] = err
		loaded[path] = proxy(path)
		return loaded[path]
	end
	setfenv(chunk, setmetatable({ require = game_require }, { __index = _G }))
	local ok, result = pcall(chunk)
	if not ok then
		load_errors[#load_errors + 1] = path .. ": " .. tostring(result)
		loaded[path] = proxy(path)
	else
		loaded[path] = result
	end
	return loaded[path]
end

-- Load everything ---------------------------------------------------------------------------------
local trait_templates = {}
local trait_files = {}
local list = io.popen('dir /b "' .. (ROOT .. "/scripts/settings/equipment/weapon_traits"):gsub("/", "\\") .. '"')
for name in list:lines() do
	local stem = name:match("^(weapon_traits_bespoke_.+)%.lua$")
	if stem then trait_files[#trait_files + 1] = stem end
end
list:close()
table.sort(trait_files)

local buff_templates = {}
local buff_files = {}
for _, stem in ipairs(trait_files) do
	local family = stem:gsub("^weapon_traits_bespoke_", "")
	local buff_path = "scripts/settings/buff/weapon_traits_buff_templates/" .. stem .. "_buff_templates"
	local templates = game_require(buff_path)
	if type(templates) == "table" and getmetatable(templates) ~= proxy_meta then
		for name, template in pairs(templates) do
			buff_templates[name] = template
			buff_files[name] = family
		end
	end
	local traits = game_require("scripts/settings/equipment/weapon_traits/" .. stem)
	if type(traits) == "table" and getmetatable(traits) ~= proxy_meta then
		for name, template in pairs(traits) do
			template.__family = family
			trait_templates[name] = template
		end
	end
end
-- Debuffs the blessings read values from (rending_debuff and friends).
local shared = game_require("scripts/settings/buff/weapon_buff_templates")
if type(shared) == "table" and getmetatable(shared) ~= proxy_meta then
	for name, template in pairs(shared) do
		if not buff_templates[name] then
			buff_templates[name] = template
			buff_files[name] = "weapon_buff_templates"
		end
	end
end
local base = game_require("scripts/settings/buff/weapon_traits_buff_templates/base_weapon_trait_buff_templates")

-- JSON ----------------------------------------------------------------------------------------------
local function esc(s)
	return '"' .. s:gsub('[%c\\"]', function(c)
		if c == "\\" or c == '"' then return "\\" .. c end
		return string.format("\\u%04x", c:byte())
	end) .. '"'
end

local function describe_function(f)
	local info = debug.getinfo(f, "S")
	return string.format("fn:%s:%d-%d", (info.source or "?"):gsub("^@", ""), info.linedefined, info.lastlinedefined)
end

local function encode(v, depth)
	depth = depth or 0
	local t = type(v)
	if t == "nil" then return "null" end
	if t == "boolean" then return tostring(v) end
	if t == "number" then
		if v ~= v or v == math.huge or v == -math.huge then return "null" end
		if v == math.floor(v) and math.abs(v) < 1e15 then return string.format("%d", v) end
		return string.format("%.6g", v)
	end
	if t == "string" then return esc(v) end
	if t == "function" then return esc(describe_function(v)) end
	if t == "table" then
		if getmetatable(v) == proxy_meta then return esc("ref:" .. rawget(v, PROXY)) end
		if depth > 8 then return esc("...") end
		local n, count = #v, 0
		for _ in pairs(v) do count = count + 1 end
		if count == 0 then return "[]" end
		local parts = {}
		if n == count then
			for i = 1, n do parts[i] = encode(v[i], depth + 1) end
			return "[" .. table.concat(parts, ",") .. "]"
		end
		local keys = {}
		for k in pairs(v) do keys[#keys + 1] = k end
		table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
		for _, k in ipairs(keys) do
			if k ~= "__family" then
				parts[#parts + 1] = esc(tostring(k)) .. ":" .. encode(v[k], depth + 1)
			end
		end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return esc(tostring(v))
end

-- Description values, copied from scripts/utilities/trait_value_parser.lua -----------------------
local function num_decimals(value)
	local only = value - math.floor(value)
	local d10 = only * 10
	local has10 = d10 > 1
	local d100 = (d10 - math.floor(d10)) * 10
	local has100 = d100 > 1
	return has100 and 2 or has10 and 1 or 0
end
local function number_string(value, config)
	local decimals = config.num_decimals or num_decimals(value)
	if decimals > 0 then return string.format("%." .. decimals .. "f", value) end
	return string.format("%d", value)
end
local function value_from_path(base_table, path)
	local t = base_table
	for i = 1, #path - 1 do
		if type(t) ~= "table" then return nil end
		t = t[path[i]]
	end
	if type(t) ~= "table" then return nil end
	return t[path[#path]]
end

local function format_values(trait, level)
	local out = {}
	for key, config in pairs(trait.format_values or {}) do
		if type(config) ~= "table" then
			out[key] = tostring(config)
		else
			local value
			local find = config.find_value
			if find then
				local kind = find.find_value_type or "default"
				if kind == "buff_template" then
					value = value_from_path(buff_templates[find.buff_template_name], find.path)
				elseif kind == "trait_override" then
					local per_level = trait.buffs and trait.buffs[find.buff_template_name]
					value = per_level and value_from_path(per_level[level], find.path)
				elseif kind == "rarity_value" then
					value = find.trait_value[level]
				else
					value = find.value
				end
			else
				value = config.value
			end
			local text
			if type(value) ~= "number" then
				text = value ~= nil and tostring(value) or "?"
			elseif config.format_type == "percentage" then
				local scaled = config.value_manipulation and config.value_manipulation(value) or value * 100
				text = number_string(scaled, config) .. "%"
			elseif config.format_type == "number" then
				if config.value_manipulation then value = config.value_manipulation(value) end
				text = number_string(value, config)
			else
				text = tostring(value)
			end
			if config.prefix then text = config.prefix .. text end
			if config.suffix then text = text .. config.suffix end
			out[key] = text
		end
	end
	return out
end

-- Output ----------------------------------------------------------------------------------------------
local names = {}
for name in pairs(trait_templates) do names[#names + 1] = name end
table.sort(names)

local parts = {}
for _, name in ipairs(names) do
	local trait = trait_templates[name]
	local levels = {}
	for level = 1, 4 do levels[level] = format_values(trait, level) end
	local buffs = {}
	for buff_name, per_level in pairs(trait.buffs or {}) do
		buffs[buff_name] = { base = buff_templates[buff_name], overrides = per_level, file = buff_files[buff_name] }
	end
	parts[#parts + 1] = esc(name) .. ":" .. encode({
		family = trait.__family,
		format_values = trait.format_values,
		values = levels,
		buffs = buffs,
	})
end

local out = io.open(OUT, "wb")
-- Every buff template the trait files define, so children and the buffs a proc adds can be looked up.
local buff_names, buff_parts = {}, {}
for name in pairs(buff_templates) do buff_names[#buff_names + 1] = name end
table.sort(buff_names)
for _, name in ipairs(buff_names) do buff_parts[#buff_parts + 1] = esc(name) .. ":" .. encode(buff_templates[name]) end
out:write('{"errors":', encode(load_errors), ',"traits":{', table.concat(parts, ","), '},"buff_templates":{', table.concat(buff_parts, ","), "}}")
out:close()
io.stderr:write(string.format("%d trait templates, %d load errors\n", #names, #load_errors))
for _, e in ipairs(load_errors) do io.stderr:write("  " .. e .. "\n") end
