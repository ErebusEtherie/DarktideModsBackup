---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_archetype then
	return mod.hud_studio_player_archetype
end

local ArchetypeFields = mod:core(mod.hud_studio_archetype_fields, "sources/player/fields/identity/archetype")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")

local write = ArchetypeFields.write

---@type PlayerField
local Field = {
	fields = {
		identity = {
			id = DataTypes.id("archetype", {
				short = "Character class ID",
				long = "e.g. veteran|cryptic|adamant|broker",
			}),
			archetype = DataTypes.string({
				short = "Localized character class",
				long = "e.g. Veteran|Skitarii|Arbites|Hives Cum",
			}),
			text_icon = DataTypes.string({
				short = "Character class unicode glyph (text icon)",
			}),
			slot = DataTypes.integer({
				short = "Party slot in a match (_not_ HUD Studio's player number)",
			}),
			slot_color = DataTypes.argb({
				short = "Party slot color in a match",
				long = "This is what's used to tint killfeed entries, overhead markers, etc.",
			}),
		},
	},
	write = function(values, player)
		local identity = values.identity or {}
		values.identity = identity

		write(identity, player)
	end,
}

mod.hud_studio_player_archetype = Field
return Field
