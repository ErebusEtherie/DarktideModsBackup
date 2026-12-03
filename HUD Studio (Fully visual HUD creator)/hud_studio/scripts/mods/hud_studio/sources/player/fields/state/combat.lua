---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_state_combat_fields then
	return mod.hud_studio_state_combat_fields
end

local StateCombatRead = mod:core(mod.hud_studio_player_state_combat_read, "sources/player/reads/state_combat_read")

local read = StateCombatRead.read

---@class StateCombatFields : FieldWriter
local StateCombatFields = {}

---@param out table
function StateCombatFields.write_defaults(out)
	out.attacking, out.blocking, out.aiming, out.invisible = false, false, false, false
end

---@param out table
---@param unit Unit
function StateCombatFields.write(out, unit)
	out.attacking, out.blocking, out.aiming, out.invisible = read(unit)
end

mod.hud_studio_state_combat_fields = StateCombatFields

return StateCombatFields
