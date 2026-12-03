---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_appearance then
	return mod.hud_studio_player_appearance
end

local AppearanceFields = mod:core(mod.hud_studio_appearance_fields, "sources/player/fields/profile/appearance")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")

local write = AppearanceFields.write

---@type PlayerField
local Field = {
	fields = {
		profile = {
			insignia = DataTypes.material({
				short = "Player insignia",
			}),
			portrait = DataTypes.material({
				short = "Player portrait; frame + head shot",
				long = [[Part(s):
- Frame + Head
- Frame Only
- Head Only

Tint When Dead (grey out while dead or disabled):
- Yes
- No				
]],
				options = {
					{ id = "part", choices = { "full", "head", "frame" }, default = "full" },
					{ id = "tint_when_dead", choices = { "yes", "no" }, default = "yes" },
				},
				resolve = AppearanceFields.resolve_portrait,
			}),
		},
	},

	ingredients = {
		profile = { "_portrait_unframed", "_portrait_frame", "_portrait_untinted", "_portrait_unframed_untinted" },
	},
	write = function(values, player, unit)
		local profile = values.profile or {}
		values.profile = profile

		write(profile, player, unit)
	end,
}

mod.hud_studio_player_appearance = Field

return Field
