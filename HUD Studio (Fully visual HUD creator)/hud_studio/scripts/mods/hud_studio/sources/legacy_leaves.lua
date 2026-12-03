---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_legacy_leaves then
	return mod.hud_studio_legacy_leaves
end

---@class LegacyLeaf
---@field field string                          the leaf it became, same group
---@field options table<string, string>|nil     the choices it stood for; nil == every default

---@class LegacyLeaves
local LegacyLeaves = {}

local type = type
local next = next

---@type table<string, LegacyLeaf>
LegacyLeaves.MAP = {
	["ability.icon_hexagon"] = { field = "ability.icon", options = { mask = "hexagon" } },
	["ability.icon_gray_til_charge"] = { field = "ability.icon", options = { fill_behaviour = "ready_only" } },
	["ability.icon_hexagon_gray_til_charge"] = {
		field = "ability.icon",
		options = { mask = "hexagon", fill_behaviour = "ready_only" },
	},
	["ability.icon_frame_hexagon"] = { field = "ability.icon_frame", options = { shape = "hexagon" } },
	["ability.icon_frame_glow"] = { field = "ability.icon_glow" },
	["ability.icon_frame_glow_hexagon"] = { field = "ability.icon_glow", options = { shape = "hexagon" } },
	["profile.portrait_frame"] = { field = "profile.portrait", options = { part = "frame" } },
	["profile.portrait_unframed"] = { field = "profile.portrait", options = { part = "head" } },
	["stimms.icon_small"] = { field = "stimms.icon", options = { variant = "simple" } },
	["pocketables.icon_small"] = { field = "pocketables.icon", options = { variant = "simple" } },
	["blitz.icon_small"] = { field = "blitz.icon", options = { variant = "simple" } },
	["equipment.melee_icon"] = { field = "equipment.icon", options = { weapon = "melee" } },
	["equipment.ranged_icon"] = { field = "equipment.icon", options = { weapon = "ranged" } },
}

---@type table<string, true>
LegacyLeaves.ENABLED = {

	["stimms.icon_small"] = true,

	["pocketables.icon_small"] = true,

	["blitz.icon_small"] = true,

	["ability.icon_hexagon"] = true,
	["ability.icon_gray_til_charge"] = true,
	["ability.icon_hexagon_gray_til_charge"] = true,

	["ability.icon_frame_hexagon"] = true,

	["ability.icon_frame_glow"] = true,
	["ability.icon_frame_glow_hexagon"] = true,

	["profile.portrait_frame"] = true,
	["profile.portrait_unframed"] = true,

	["equipment.melee_icon"] = true,
	["equipment.ranged_icon"] = true,
}

---@return table<string, LegacyLeaf>
function LegacyLeaves.active()
	local out = {}
	for path in pairs(LegacyLeaves.ENABLED) do
		out[path] = LegacyLeaves.MAP[path]
	end
	return out
end

---@param path string
---@return string group, string leaf
local function split(path)
	return string.match(path, "^(.*)%.([^.]+)$")
end

---@class LegacyFallback
---@field resolve fun(group: table, options: table<string, string>): any
---@field options table<string, string>  interned (DataTypes.intern_options)

---@param fields FieldGroup
---@return table<string, table<string, LegacyFallback>>
function LegacyLeaves.group_fallbacks(fields)
	local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
	local out = {}
	for old, entry in pairs(LegacyLeaves.active()) do
		local group, old_leaf = split(old)
		local shape = DataTypes.shape_at(fields, entry.field)
		if group and DataTypes.is_leaf(shape) and shape.options and shape.resolve then
			out[group] = out[group] or {}
			out[group][old_leaf] = { resolve = shape.resolve, options = DataTypes.intern_options(shape, entry.options) }
		end
	end
	return out
end

---@param owner string
---@param entry LegacyLeaf
---@return string
function LegacyLeaves.suggestion(owner, entry)
	local group, leaf = split(entry.field)
	if not entry.options then
		return owner .. "." .. entry.field
	end

	local holder = group and owner .. "." .. group or owner
	leaf = leaf or entry.field
	local ids = {}
	for id in pairs(entry.options) do
		ids[#ids + 1] = id
	end
	table.sort(ids)
	local parts = {}
	for i = 1, #ids do
		parts[i] = ids[i] .. " = " .. string.format("%q", entry.options[ids[i]])
	end
	return "with_options(" .. holder .. ', "' .. leaf .. '", { ' .. table.concat(parts, ", ") .. " })"
end

local last_body, last_warning = nil, nil

---@param body any
---@return string|nil
function LegacyLeaves.warning(body)
	if type(body) ~= "string" or next(LegacyLeaves.ENABLED) == nil then
		return nil
	end
	if body == last_body then
		return last_warning
	end
	local warning = nil
	for old in pairs(LegacyLeaves.ENABLED) do
		local entry = LegacyLeaves.MAP[old]
		local owner = entry and string.match(body, "([%w_%.]-)%." .. string.gsub(old, "%p", "%%%0") .. "%f[^%w_]")
		if owner then
			owner = owner ~= "" and owner or "player_1"
			warning = "legacy leaf " .. old .. ", marginally slower. Use " .. LegacyLeaves.suggestion(owner, entry)
			break
		end
	end
	last_body, last_warning = body, warning
	return warning
end

mod.hud_studio_legacy_leaves = LegacyLeaves

return LegacyLeaves
