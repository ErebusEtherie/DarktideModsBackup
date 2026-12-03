---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_stamina_read then
	return mod.hud_studio_player_stamina_read
end

local StaminaUtility = mod:original_require("scripts/utilities/attack/stamina")

local current_and_max_value, has_extension = StaminaUtility.current_and_max_value, ScriptUnit.has_extension
local pcall = pcall

---@param unit Unit
---@return table? stamina_component, table? stamina_template
local function stamina_utility(unit)
	local unit_data = has_extension(unit, "unit_data_system")
	if not unit_data then
		return
	end

	local archetype = unit_data:archetype()
	local stamina_template = archetype and archetype.stamina
	if not stamina_template then
		return
	end

	return unit_data:read_component("stamina"), stamina_template
end

---@class StaminaRead
local Stamina = {}

---@param unit Unit
---@return number current, number max
function Stamina.read(unit)
	local stamina_component, stamina_template = stamina_utility(unit)
	if not stamina_template then
		return 0, 0
	end

	local ok, current, max = pcall(current_and_max_value, unit, stamina_component, stamina_template)
	if not ok then
		return 0, 0
	end
	return current, max
end

mod.hud_studio_player_stamina_read = Stamina
return Stamina
