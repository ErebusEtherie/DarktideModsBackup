---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_charge_level_fields then
	return mod.hud_studio_charge_level_fields
end

---@class ChargeLevelFields : FieldWriter
local ChargeLevelFields = {}

local math_min = math.min

---@param out table
local function write_defaults_local(out)
	out.charge_percent, out.charge_max_percent, out.charge_is_active, out.charge_is_full = 0, 100, false, false
end

ChargeLevelFields.write_defaults = write_defaults_local

---@param out table
---@param unit_data_system table | nil
function ChargeLevelFields.write(out, unit_data_system)
	if not unit_data_system then
		return write_defaults_local(out)
	end

	local charge_component = unit_data_system:read_component("action_module_charge")

	if not charge_component then
		return write_defaults_local(out)
	end

	local charge = (charge_component.charge_level or 0) * 100

	if charge == 0 then
		return write_defaults_local(out)
	end

	local max_charge = charge_component.max_charge
	max_charge = ((not max_charge or max_charge <= 0 and 1) or max_charge) * 100

	out.charge_max_percent = max_charge
	out.charge_percent = charge
	out.charge_is_active = true

	out.charge_is_full = charge >= math_min(max_charge, 100)
end

mod.hud_studio_charge_level_fields = ChargeLevelFields

return ChargeLevelFields
