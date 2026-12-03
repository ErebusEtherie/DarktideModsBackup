---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_health then
	return mod.hud_studio_player_health
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")

local player_health, player_max_health = mod.dl.player.health, mod.dl.player.max_health

---@type PlayerField
local Field = {
	fields = {
		status = {
			health = DataTypes.number({ short = "Current health" }),
			health_percent = DataTypes.percent({ short = "% of current health" }),
			health_max = DataTypes.number({ short = "Maximum health" }),
		},
	},
	write = function(values, player, unit, time_now)
		local status = values.status or {}
		values.status = status
		status.health = player and player_health(player) or 0
		status.health_max = player and player_max_health(player) or 0
		status.health_percent = status.health_max >= 1 and ((status.health or 0) / status.health_max * 100) or 0
	end,
}

mod.hud_studio_player_health = Field
return Field
