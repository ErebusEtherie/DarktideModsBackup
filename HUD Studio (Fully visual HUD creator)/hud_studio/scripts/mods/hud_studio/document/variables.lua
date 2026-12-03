---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_variables then
	return mod.hud_studio_variables
end

---@class Variables
local Variables = {}

Variables.MAX = 20

---@type VariableType[]
Variables.TYPES = { "number", "text", "bool", "color", "material", "enum" }

---@type table<VariableType, string>
Variables.PRIMITIVE = {
	number = "number",
	text = "string",
	bool = "boolean",
	color = "argb",
	material = "material",
	enum = "string",
}

Variables.MODES = { "fixed", "code", "cases" }

Variables.MAX_CASES = 12

Variables.RESULT = "value"

local LUA_KEYWORDS = {
	["and"] = true,
	["break"] = true,
	["do"] = true,
	["else"] = true,
	["elseif"] = true,
	["end"] = true,
	["false"] = true,
	["for"] = true,
	["function"] = true,
	["goto"] = true,
	["if"] = true,
	["in"] = true,
	["local"] = true,
	["nil"] = true,
	["not"] = true,
	["or"] = true,
	["repeat"] = true,
	["return"] = true,
	["then"] = true,
	["true"] = true,
	["until"] = true,
	["while"] = true,
}
Variables.LUA_KEYWORDS = LUA_KEYWORDS

local FALLBACK_ID = "variable"

---@param variable_type VariableType
---@return any
function Variables.default_value(variable_type)
	if variable_type == "number" then
		return 0
	elseif variable_type == "bool" then
		return false
	elseif variable_type == "color" then
		return { 255, 255, 255, 255 }
	end
	return ""
end

---@param variable_type VariableType
---@param value any
---@return boolean
function Variables.fits(variable_type, value)
	local value_type = type(value)
	if variable_type == "number" then
		return value_type == "number"
	elseif variable_type == "bool" then
		return value_type == "boolean"
	elseif variable_type == "color" then
		return value_type == "table"
	elseif variable_type == "text" then
		return value_type == "string" or value_type == "number"
	elseif variable_type == "material" then

		return value_type == "string" or value_type == "table"
	end
	return value_type == "string"
end

---@param record VariableData
---@return boolean
function Variables.exposable(record)
	local kind = record.binding and record.binding.kind
	return kind == nil or kind == "fixed"
end

---@param record VariableData
---@return string[]
function Variables.options(record)
	return type(record.options) == "table" and record.options or {}
end

---@param record VariableData
---@param user_values table<string, any>?
---@return any
function Variables.user_value(record, user_values)
	if not (user_values and record.exposed and Variables.exposable(record)) then
		return nil
	end
	local value = user_values[record.id]
	if value == nil or not Variables.fits(record.type, value) then
		return nil
	end
	if record.type == "enum" then
		local options = Variables.options(record)
		for i = 1, #options do
			if options[i] == value then
				return value
			end
		end
		return nil
	end
	return value
end

---@param variables VariableData[]?
---@param user_values table<string, any>?
---@param copy fun(value: any): any  a deep copy (History.copy)
---@return VariableData[]?
function Variables.bake(variables, user_values, copy)
	if not variables then
		return nil
	end
	local baked = copy(variables)
	for i = 1, #baked do
		local value = Variables.user_value(baked[i], user_values)
		if value ~= nil then
			baked[i].binding.value = copy(value)
			baked[i].binding.read = nil
		end
	end
	return baked
end

local GROUP_PREFIX = "g:"

---@param read Binding
---@return string?
function Variables.key(read)
	local id = read.variable
	if id ~= nil and read.scope == "group" then
		return GROUP_PREFIX .. id
	end
	return id
end

---@param color any
---@param alpha number?
---@param lightness number?
---@param out number[]  the reader's own scratch
---@return any
function Variables.fade(color, alpha, lightness, out)
	if (alpha == nil or alpha == 100) and (lightness == nil or lightness == 100) or type(color) ~= "table" then
		return color
	end
	local scale = (lightness or 100) / 100
	local red, green, blue = (color[2] or 0) * scale, (color[3] or 0) * scale, (color[4] or 0) * scale
	out[1] = math.floor((tonumber(color[1]) or 255) * (alpha or 100) / 100 + 0.5)
	out[2] = red < 255 and math.floor(red + 0.5) or 255
	out[3] = green < 255 and math.floor(green + 0.5) or 255
	out[4] = blue < 255 and math.floor(blue + 0.5) or 255
	return out
end

---@param key string
---@return string id, boolean group
function Variables.unkey(key)
	local key_string = tostring(key)
	if key_string:sub(1, #GROUP_PREFIX) == GROUP_PREFIX then
		return key_string:sub(#GROUP_PREFIX + 1), true
	end
	return key_string, false
end

---@param folder FolderData?
---@param id string
---@return any
function Variables.group_value(folder, id)
	local record = folder and Variables.find(folder.variables, id)
	if not record then
		return nil
	end
	local own = Variables.user_value(record, folder.variable_values)
	if own ~= nil then
		return own
	end
	return record.binding.value
end

---@param name string?
---@return string
function Variables.slug(name)
	local slug = tostring(name or ""):lower()
	slug = slug:gsub("[^%w_]+", "_"):gsub("_+", "_"):gsub("^_", ""):gsub("_$", "")
	if slug == "" then
		return FALLBACK_ID
	end
	if slug:find("^%d") or LUA_KEYWORDS[slug] then
		slug = FALLBACK_ID .. "_" .. slug
	end
	return slug
end

---@param variables VariableData[]?
---@param id string?
---@return VariableData?, integer?
function Variables.find(variables, id)
	for index = 1, #(variables or {}) do
		if variables[index].id == id then
			return variables[index], index
		end
	end
	return nil, nil
end

---@param variables VariableData[]?
---@param wanted string
---@param skip_index integer?
---@return string
function Variables.unique_id(variables, wanted, skip_index)
	local function taken(id)
		local _, index = Variables.find(variables, id)
		return index ~= nil and index ~= skip_index
	end
	if not taken(wanted) then
		return wanted
	end
	local suffix = 2
	while taken(wanted .. "_" .. suffix) do
		suffix = suffix + 1
	end
	return wanted .. "_" .. suffix
end

---@param variables VariableData[]
---@param record VariableData
---@return string id
---@return string? label
function Variables.copy_name(variables, record)
	local id = Variables.unique_id(variables, record.id)
	return id, record.label and (record.label .. " " .. id:match("%d+$")) or nil
end

---@param variables VariableData[]?
---@param variable_type VariableType?
---@return VariableData
function Variables.new(variables, variable_type)
	variable_type = variable_type or Variables.TYPES[1]
	return {
		id = Variables.unique_id(variables, FALLBACK_ID .. "_" .. (#(variables or {}) + 1)),
		type = variable_type,
		binding = { kind = "fixed", value = Variables.default_value(variable_type) },
	}
end

---@param variable_type VariableType
---@return VariableCase
function Variables.new_case(variable_type)
	return { value = Variables.default_value(variable_type), conditions = { rows = {} } }
end

mod.hud_studio_variables = Variables

return Variables
