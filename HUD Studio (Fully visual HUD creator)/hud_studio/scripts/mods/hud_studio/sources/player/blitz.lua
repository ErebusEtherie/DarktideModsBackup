---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_blitz then
	return mod.hud_studio_player_blitz
end

local BlitzFields = mod:core(mod.hud_studio_blitz_fields, "sources/player/fields/blitz/blitz")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")

local write = BlitzFields.write

---@type PlayerField
local Field = {
	fields = {
		blitz = {
			id = DataTypes.id("ability", {
				short = "Internal Blitz ID",
				long = "e.g. ogryn_grenade_bomb",
			}),
			name = DataTypes.string({ short = "Localized blitz name", long = "e.g. Frag Bomb" }),
			icon = DataTypes.material({
				short = "Blitz icon",
				long = "Variant Simple is the vanilla team panel's icon",
				options = DataTypes.VARIANT_OPTIONS,
				resolve = DataTypes.resolve_icon_variant,
			}),
		},
	},
	sections = {
		{ id = "id", label = "ID" },
		{ id = "icon", label = "Icon" },
		{ id = "state", label = "State" },
		{ id = "charges", label = "Charges" },
	},
	field_meta = {
		["blitz.id"] = { section = "id" },
		["blitz.icon"] = { section = "icon" },
	},

	ingredients = { blitz = { "_icon_small" } },
	write = function(values, player, unit)
		local blitz = values.blitz or {}
		values.blitz = blitz

		write(blitz, player, unit)
	end,
}

mod.hud_studio_player_blitz = Field
return Field
