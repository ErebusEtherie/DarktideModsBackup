---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_state_movement_fields then
	return mod.hud_studio_state_movement_fields
end

local player_extensions = mod.dl.player.extensions

---@class StateMovementFields : FieldWriter
local StateMovementFields = {}

---@param out table
local function write_defaults_local(out)
	out.sprinting, out.moving, out.sliding, out.crouching = false, false, false, false
	out.dodging, out.airborne, out.vaulting = false, false, false
end

StateMovementFields.write_defaults = write_defaults_local

---@param out table
---@param unit Unit | nil
function StateMovementFields.write(out, unit)
	local unit_data = unit and player_extensions(unit, "unit_data_system")
	local component = unit_data and unit_data:read_component("movement_state")
	if not component then
		return write_defaults_local(out)
	end

	local method = component.method
	out.moving = method == "move_fwd" or method == "move_bwd" or method == "sprint"
	out.sprinting = method == "sprint"
	out.sliding = method == "sliding"
	out.crouching = component.is_crouching == true

	out.dodging = component.is_dodging == true or method == "dodging"
	out.airborne = method == "jumping" or method == "falling"
	out.vaulting = method == "vaulting"
end

mod.hud_studio_state_movement_fields = StateMovementFields

return StateMovementFields
