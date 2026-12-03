---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_toughness then
	return mod.hud_studio_player_toughness
end

local Player = mod.dl.player
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local ToughnessFields = mod:core(mod.hud_studio_toughness_fields, "sources/player/fields/status/toughness")
local player_extensions, write, write_defaults =
	Player.extensions, ToughnessFields.write, ToughnessFields.write_defaults

---@type PlayerField
local Field = {
	fields = {
		status = {
			toughness_broken = DataTypes.boolean({ short = "Is toughness broken (at 0)?" }),
			toughness = DataTypes.number({ short = "Current toughness, gold and blue combined" }),
			toughness_regular = DataTypes.number({ short = "Current blue toughness" }),
			toughness_regular_max = DataTypes.number({ short = "Maximum blue toughness" }),
			toughness_regular_percent = DataTypes.percent({ short = "% of maximum blue toughness" }),
			toughness_gold = DataTypes.number({ short = "Current golden toughness" }),
			toughness_percent = DataTypes.percent({
				short = "Total toughness as % of maximum blue",
				range = "0..100 (+n at gold toughness)",
			}),
			has_golden_toughness = DataTypes.boolean({ short = "Is golden toughness active?" }),
			toughness_color = DataTypes.argb({
				short = "Vanilla toughness bar color",
				long = "Gold while golden toughness is active; otherwise blue",
			}),
		},
	},
	write = function(values, player, unit)
		local status = values.status or {}
		values.status = status

		local extension = player and unit and player_extensions(unit, "toughness_system")

		if extension then
			write(status, extension)
		else
			write_defaults(status)
		end
	end,
}

mod.hud_studio_player_toughness = Field
return Field
