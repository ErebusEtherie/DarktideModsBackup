---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_stamina_fields then
	return mod.hud_studio_stamina_fields
end

local Stamina = mod:core(mod.hud_studio_player_stamina_read, "sources/player/reads/stamina_read")

local read = Stamina.read

---@class StaminaFields : FieldWriter
local StaminaFields = {}

---@param out table
function StaminaFields.write_defaults(out)
	out.stamina, out.stamina_max, out.stamina_percent = 0, 0, 0
end

---@param out table
---@param unit Unit
function StaminaFields.write(out, unit)
	local current, max = read(unit)
	out.stamina = current
	out.stamina_max = max

	out.stamina_percent = max >= 1 and ((current or 0) / max * 100) or 0
end

mod.hud_studio_stamina_fields = StaminaFields

return StaminaFields
