Sources: `player_1`, `player_2`, `player_3`, `player_4`, `player_spectated`

### Insignia
`profile.insignia` · material · **string | nil**

[string|table|nil] the player's equipped insignia (nameplate badge). nil while the slot is empty

### Portrait & Frame
`profile.portrait` · material · **string | nil**

[table|nil] the player's rendered character portrait, inside their equipped frame. nil while the slot is empty

### Portrait (No Frame)
`profile.portrait_unframed` · material · **string | nil**

[table|nil] the player's rendered character portrait with NO frame around it. nil while the slot is empty

### Portrait Frame
`profile.portrait_frame` · material · **string | nil**

[string|table|nil] the player's equipped portrait frame, empty in the middle. nil while the slot is empty

## Name

### Account Name
`profile.account_name` · string · **string | nil**

platform account name of the player in this slot (Steam persona, Xbox gamertag); nil for a bot

### Name
`profile.name` · string · **string | nil**

character name of player in this slot

### Platform Icon
`profile.platform_icon` · string · **string | nil**

icon glyph of the platform the player in this slot plays on (Steam, Xbox, PlayStation, or the cross-network one); nil for a bot

## Levels

### Havoc Rank
`profile.havoc_rank` · integer · **0 .. n**

[0..40] highest Havoc rank reached in the current cadence

### Level
`profile.level` · integer · **0 .. n**

[0..30|nil] character level, clamped at the level cap

### Levels Past Cap
`profile.extra_levels` · integer · **0 .. n**

levels earned past the level cap

### Prestige
`profile.prestige` · integer · **0 .. n**

number of times total XP covers the entire level track

### Total Level
`profile.total_level` · integer · **0 .. n**

character level including levels earned past the cap

## Title

### Title
`profile.title` · string · **string | nil**

the character title this player has equipped, nil when none

### Title Color
`profile.title_color` · rgba · **{ a, r, g, b }**

the title's rarity colour (the desaturated variant the game tints titles with); nil for no title or a title with no rarity

## Location

### Location (Gamemode)
`profile.location` · string · **string | nil**

where the player is, as the game names it: Mourningstar, mission, Psykhanium... (a party member elsewhere reports their own)

## Mods

### [Mod] 'State Your Name' Name
`profile.syn_display_name` · string · **string | nil**

character name with State Your Name's formatting

### [Mod] 'True Level' Name
`profile.tl_display_name` · string · **string | nil**

character name with True Level's level suffix
