---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_wounds then
	return mod.hud_studio_player_wounds
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")

local player_wounds, player_max_wounds = mod.dl.player.wounds, mod.dl.player.max_wounds

---@type PlayerField
local Field = {
	fields = {
		status = {
			wounds = DataTypes.integer({ short = "Current health segments" }),
			wounds_max = DataTypes.integer({ short = "Maximum health segments" }),
		},
	},
	write = function(values, player, unit, time_now)
		local status = values.status or {}
		values.status = status
		status.wounds = player and player_wounds(player) or 0
		status.wounds_max = player and player_max_wounds(player) or 0
	end,
}

mod.hud_studio_player_wounds = Field
return Field
