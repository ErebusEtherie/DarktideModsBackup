Sources: `subtitles`

## Lines Playing
`count` · integer · **0 .. n**

audible subtitled lines playing; may exceed the 2 exposed

## Main Line

### Active?
`line_1.active` · boolean · **true | false**

a line is playing in this slot

### Speaker
`line_1.speaker` · string · **string | nil**

speaker display name (player name or character); "" if speakerless

### Speaker Is Player?
`line_1.speaker_is_player` · boolean · **true | false**

the speaker is a human player

### Speaker Player Slot
`line_1.speaker_slot` · integer · **0 .. n**

[1..4] the speaking player's slot (bots too); 0 for an NPC

### Text
`line_1.text` · string · **string | nil**

the localized line; "" while nothing plays

## Secondary Line

### Active?
`line_2.active` · boolean · **true | false**

a line is playing in this slot

### Speaker
`line_2.speaker` · string · **string | nil**

speaker display name (player name or character); "" if speakerless

### Speaker Is Player?
`line_2.speaker_is_player` · boolean · **true | false**

the speaker is a human player

### Speaker Player Slot
`line_2.speaker_slot` · integer · **0 .. n**

[1..4] the speaking player's slot (bots too); 0 for an NPC

### Text
`line_2.text` · string · **string | nil**

the localized line; "" while nothing plays
