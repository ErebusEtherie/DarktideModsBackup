---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_crit_fields then
	return mod.hud_studio_crit_fields
end

local CritRead = mod:core(mod.hud_studio_player_crit_read, "sources/player/reads/crit_read")

local read_chance = CritRead.chance

---@class CritFields : FieldWriter
local CritFields = {}

---@param out table
function CritFields.write_defaults(out)
	out.crit_chance_percent = 0
end

---@param out table
---@param player DL_PlayerObject
---@param unit Unit
function CritFields.write(out, player, unit)
	local chance = read_chance(player, unit)

	out.crit_chance_percent = chance and chance * 100 or 0
end

mod.hud_studio_crit_fields = CritFields

return CritFields
