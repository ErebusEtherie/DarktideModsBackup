Sources: `player_1`, `player_2`, `player_3`, `player_4`, `player_spectated`

### Class
`identity.archetype` · string · **string | nil**

localized character class name

### Class Icon (Text)
`identity.text_icon` · string · **string | nil**

the unicode glyph that represents this player's class

### ID
`identity.id` · string · **string | nil** · id from `archetype`

raw class name e.g. veteran/zealot/psyker/ogryn

### Player Slot
`identity.slot` · integer · **0 .. n**

the player's game party slot 1-4, which is NOT this source's slot number (player_1 is always you)

### Player Slot Color
`identity.slot_color` · rgba · **{ a, r, g, b }**

the game's colour for this player's party slot -- what the killfeed tints their name
