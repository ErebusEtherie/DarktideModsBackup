---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_blitz_wielded then
	return mod.hud_studio_player_blitz_wielded
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local player_ext, read, blitz_slot = mod.dl.player.extensions, WieldedSlot.read, WieldedSlot.BLITZ

---@type PlayerField
local Field = {
	fields = {
		blitz = {
			is_equipped = DataTypes.boolean({ short = "Currently in hand?" }),
		},
	},
	field_meta = {
		["blitz.is_equipped"] = { section = "state" },
	},
	write = function(values, player, unit, time_now)
		local blitz = values.blitz or {}
		values.blitz = blitz

		local unit_data = unit and player_ext(unit, "unit_data_system")
		blitz.is_equipped = unit_data ~= nil and read(unit_data) == blitz_slot
	end,
}

mod.hud_studio_player_blitz_wielded = Field
return Field
