---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_stamina then
	return mod.hud_studio_player_stamina
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local StaminaFields = mod:core(mod.hud_studio_stamina_fields, "sources/player/fields/status/stamina")
local write, write_defaults = StaminaFields.write, StaminaFields.write_defaults

---@type PlayerField
local Field = {
	fields = {
		status = {
			stamina = DataTypes.number({ short = "Current stamina" }),
			stamina_max = DataTypes.number({ short = "Maximum stamina" }),
			stamina_percent = DataTypes.percent({ short = "% of maximum stamina" }),
		},
	},
	write = function(values, player, unit)
		local status = values.status or {}
		values.status = status

		if unit then
			write(status, unit)
		else
			write_defaults(status)
		end
	end,
}

mod.hud_studio_player_stamina = Field
return Field
