---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_dodges then
	return mod.hud_studio_player_dodges
end

local Player = mod.dl.player
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local DodgesFields = mod:core(mod.hud_studio_dodges_fields, "sources/player/fields/status/dodges")
local player_extensions, write, write_defaults = Player.extensions, DodgesFields.write, DodgesFields.write_defaults
local pcall = pcall

---@type PlayerField
local Field = {
	fields = {
		status = {
			dodges = DataTypes.integer({
				short = "Efficient dodges remaining",
				long = "Negative past the cap",
				range = "[-n..n]",
			}),
			dodges_clamped = DataTypes.integer({ short = "Efficient dodges remaining, clamped to 0" }),
			dodges_max = DataTypes.integer({ short = "Maximum efficient dodges" }),
			dodge_refresh_percent = DataTypes.percent({
				short = "% progress of consecutive-dodge reset timer",
				long = "0 while still dodging; 100 once dodges have refreshed",
			}),
			dodge_refresh_seconds = DataTypes.number({
				short = "Seconds until consecutive dodges reset",
				long = "0 while still dodging; 0 once refreshed",
			}),
		},
	},
	write = function(values, player, unit)
		local status = values.status or {}
		values.status = status

		local unit_data, weapon_extension, buff_extension

		if unit then
			unit_data, weapon_extension, buff_extension =
				player_extensions(unit, "unit_data_system", "weapon_system", "buff_system")
		end

		if
			not unit_data
			or not weapon_extension
			or not buff_extension
			or not pcall(write, status, unit_data, weapon_extension, buff_extension)
		then
			write_defaults(status)
		end
	end,
}

mod.hud_studio_player_dodges = Field
return Field
