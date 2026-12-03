---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_crit then
	return mod.hud_studio_player_crit
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local CritFields = mod:core(mod.hud_studio_crit_fields, "sources/player/fields/status/crit")
local write, write_defaults = CritFields.write, CritFields.write_defaults
local pcall = pcall

---@type PlayerField
local Field = {
	fields = {
		status = {
			crit_chance_percent = DataTypes.percent({
				short = "% critical strike chance of wielded weapon",
				local_only = true,
			}),
		},
	},
	sections = {
		{ id = "combat", label = "Combat", group = true },
	},
	field_meta = {
		["status.crit_chance_percent"] = { section = "combat" },
	},
	write = function(values, player, unit)
		local status = values.status or {}
		values.status = status

		if not unit or not player or not pcall(write, status, player, unit) then
			write_defaults(status)
		end
	end,
}

mod.hud_studio_player_crit = Field
return Field
