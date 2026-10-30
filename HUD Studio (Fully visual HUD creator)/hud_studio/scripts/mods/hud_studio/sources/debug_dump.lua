---@class mod : DL_Mod
local mod = get_mod("hud_studio")

local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")

local ZERO_VALUE = { number = 0, integer = 0, string = "", boolean = false }

local function show(value)
	if type(value) ~= "table" then
		return tostring(value)
	end
	if #value == 4 then
		return "{" .. table.concat(value, ",") .. "}"
	end
	return "<table>" 
end

local function sorted_keys(group)
	local keys = {}
	for key in pairs(group) do
		keys[#keys + 1] = key
	end
	table.sort(keys)
	return keys
end

local function dump_group(log, group, values, path)
	for _, key in ipairs(sorted_keys(group)) do
		local shape = group[key]
		local value = type(values) == "table" and values[key] or nil
		if DataTypes.is_leaf(shape) then
			local flag = value == nil and "!!" or (value == ZERO_VALUE[shape.type] and "? " or "  ")
			log.write("%s %s%s = %s", flag, path, key, show(value))
		else
			log.write("   [%s%s]", path, key)
			dump_group(log, shape, value, path .. key .. ".")
		end
	end
end

