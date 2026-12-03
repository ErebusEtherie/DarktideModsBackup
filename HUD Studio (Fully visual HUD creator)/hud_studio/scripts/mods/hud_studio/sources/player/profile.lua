---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_profile then
	return mod.hud_studio_player_profile
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local ProfileFields = mod:core(mod.hud_studio_profile_fields, "sources/player/fields/profile/profile")
local write = ProfileFields.write

---@type PlayerField
local Field = {
	fields = {
		profile = {
			name = DataTypes.string({ short = "Character name" }),
			account_name = DataTypes.string({
				short = "Platform account name",
				long = "e.g. Steam persona, Xbox gamertag; nil for a bot",
			}),
			platform_icon = DataTypes.string({
				short = "Platform icon glyph",
				long = "Steam, Xbox, PlayStation or the cross-network one; nil for a bot",
			}),
			level = DataTypes.integer({ short = "Character level, clamped at level cap", range = "0 .. 30 | nil" }),
			total_level = DataTypes.integer({ short = "Character level including levels past the cap" }),
			extra_levels = DataTypes.integer({ short = "Levels earned past the level cap" }),
			prestige = DataTypes.integer({ short = "Times total XP covers the entire level track" }),
			havoc_rank = DataTypes.integer({ short = "Highest Havoc rank in current cadence", range = "0 .. 40" }),
			title = DataTypes.string({ short = "Equipped character title", long = "nil when none" }),
			title_color = DataTypes.argb({
				short = "Title's rarity color",
				long = "The desaturated variant the game tints titles with; nil for no title or a title with no rarity",
			}),
			location = DataTypes.string({
				short = "Where the player is, as the game names it",
				long = "e.g. Mourningstar, mission, Psykhanium; a party member elsewhere reports their own",
			}),
		},
	},
	sections = {
		{ id = "name", label = "Name" },
		{ id = "levels", label = "Levels" },
		{ id = "title", label = "Title" },
		{ id = "location", label = "Location" },
		{ id = "mods", label = "Mods" },
	},
	field_meta = {
		["profile.name"] = { section = "name" },
		["profile.account_name"] = { section = "name" },
		["profile.platform_icon"] = { section = "name" },
		["profile.level"] = { section = "levels" },
		["profile.extra_levels"] = { section = "levels" },
		["profile.total_level"] = { section = "levels" },
		["profile.prestige"] = { section = "levels" },
		["profile.havoc_rank"] = { section = "levels" },
		["profile.title"] = { section = "title" },
		["profile.title_color"] = { section = "title" },
		["profile.location"] = { section = "location" },
	},
	write = function(values, player, unit, time_now)
		local profile = values.profile or {}
		values.profile = profile

		write(profile, player, time_now)
	end,
}

mod.hud_studio_player_profile = Field
return Field
