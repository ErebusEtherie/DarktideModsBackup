---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_profile_mod_names then
	return mod.hud_studio_player_profile_mod_names
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local ProfileModNamesFields =
	mod:core(mod.hud_studio_profile_mod_names_fields, "sources/player/fields/profile/mod_names")

local write = ProfileModNamesFields.write

---@type PlayerField
local Field = {
	fields = {
		profile = {
			syn_display_name = DataTypes.string({ short = "Character name with State Your Name's formatting" }),
			tl_display_name = DataTypes.string({ short = "Character name with True Level's level suffix" }),
		},
	},
	field_meta = {
		["profile.syn_display_name"] = { section = "mods" },
		["profile.tl_display_name"] = { section = "mods" },
	},
	write = function(values, player, unit, time_now)
		local profile = values.profile or {}
		values.profile = profile

		write(profile, player, time_now)
	end,
}

mod.hud_studio_player_profile_mod_names = Field
return Field
