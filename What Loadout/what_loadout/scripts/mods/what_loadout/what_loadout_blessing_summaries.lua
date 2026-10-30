local Summaries = { deps = {} }
local function optional_require(path)
	local ok, value = pcall(require, path)
	return ok and value or nil
end
local mod = get_mod and get_mod("what_loadout")
Summaries.templates = mod and mod.what_loadout_load_module("what_loadout_blessing_summaries_data")
	or optional_require("what_loadout_blessing_summaries_data") or {}
local MasterItems = optional_require("scripts/backend/master_items")
Summaries.deps.get_item = MasterItems and MasterItems.get_item
Summaries.deps.traits = optional_require("scripts/settings/equipment/weapon_traits/weapon_trait_templates") or {}
Summaries.deps.buffs = optional_require("scripts/settings/buff/buff_templates") or {}

function Summaries.language()
	-- Enhanced Descriptions can select a different language from the game.
	local enhanced = get_mod and get_mod("Enhanced_descriptions")
	if enhanced and type(enhanced.get) == "function"
		and (type(enhanced.is_enabled) ~= "function" or enhanced:is_enabled()) then
		local override = enhanced:get("language_override")
		if type(override) == "string" and override ~= "auto" and override ~= "" then return override end
	end
	return Managers and Managers.localization and Managers.localization._language or "en"
end

local function from_path(value, path)
	if type(path) ~= "table" then return nil end
	for _, key in ipairs(path) do
		if type(value) ~= "table" then return nil end
		value = value[key]
	end
	return value
end

-- Read only the numeric format_values supported here. A new/changed game
-- schema omits the summary instead of guessing a value from its description.
local function format_value(definition, key, tier)
	local config = definition.format_values and definition.format_values[key]
	if type(config) == "number" then return tostring(config) end
	if type(config) ~= "table" then return nil end
	local value = config.value
	local find = config.find_value
	if find then
		local kind = find.find_value_type or "default"
		if kind == "buff_template" then
			value = from_path(Summaries.deps.buffs[find.buff_template_name], find.path)
		elseif kind == "trait_override" then
			local overrides = definition.buffs and definition.buffs[find.buff_template_name]
			value = from_path(overrides and overrides[tier], find.path)
		elseif kind == "rarity_value" then
			value = find.trait_value and find.trait_value[tier]
		elseif kind == "default" then
			value = find.value
		else
			return nil
		end
	end
	if type(value) ~= "number" then return nil end
	local kind = config.format_type or "number"
	if kind ~= "number" and kind ~= "percentage" then return nil end
	if config.value_manipulation then
		value = config.value_manipulation(value)
	elseif kind == "percentage" then
		value = value * 100
	end
	if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then return nil end
	local decimals = config.num_decimals
	local text
	if decimals ~= nil then
		if type(decimals) ~= "number" or decimals < 0 or decimals > 6 or decimals % 1 ~= 0 then return nil end
		text = string.format("%." .. decimals .. "f", value)
	else
		text = string.format("%.3f", value):gsub("0+$", ""):gsub("%.$", "")
	end
	return (config.prefix or "") .. text .. (kind == "percentage" and "%" or "") .. (config.suffix or "")
end

local function render(blessing, language)
	if type(blessing) ~= "table" then return "" end
	local trait = blessing.trait
	if type(blessing.id) == "string" and type(Summaries.deps.get_item) == "function" then
		local item = Summaries.deps.get_item(blessing.id)
		-- Prefer current game identity over an archived trait/name.
		trait = item and item.trait
	end
	local translations = Summaries.templates[trait]
	local template = translations and translations[language]
	local definition = Summaries.deps.traits[trait]
	if type(template) ~= "string" or template == "" or type(definition) ~= "table" then return "" end
	local tier = tonumber(blessing.rarity or blessing.tier)
	if not tier or tier < 1 or tier % 1 ~= 0 then return "" end
	local missing = false
	local summary = template:gsub("{([%w_]+)}", function(key)
		local value = format_value(definition, key, tier)
		if value == nil then missing = true end
		return value or ""
	end)
	if missing or summary:find("[{}\r\n]") then return "" end
	return summary
end

function Summaries.render(blessing, language)
	local ok, text = pcall(function() return render(blessing, language or Summaries.language()) end)
	return ok and text or ""
end

return Summaries
