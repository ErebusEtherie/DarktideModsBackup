Sources: `player_1`, `player_2`, `player_3`, `player_4`, `player_spectated`

## Icon

### Color
`blitz.color` · rgba · **{ a, r, g, b }**

the vanilla team panel's blitz icon tint: by charges left, full for a blitz with no charges

### Icon
`blitz.icon` · material · **string | nil**

path of material to blitz icon

### Icon (Small)
`blitz.icon_small` · material · **string | nil**

path of material to blitz icon (small), as on the vanilla team panel

## Charges

### Count
`blitz.count` · integer · **0 .. n**

number of currently available blitz charges

### Count Max
`blitz.max_count` · integer · **0 .. n**

maximum number of blitz charges

### Count Percent [%%]
`blitz.count_percent` · number · **0 .. 100**

percentage of currently available blitz charges

### Is Ready?
`blitz.is_ready` · boolean · **true | false**

whether at least one blitz charge is ready

### Progress To Max Charges [%%]
`blitz.progress_percent_to_max_charges` · number · **0 .. 100**

% progress to all blitz charges

### Progress To Next Charge [%%]
`blitz.progress_percent_to_next_charge` · number · **0 .. 100**

% progress to next blitz charge

### Refills by itself?
`blitz.is_refilling` · boolean · **true | false**

whether the blitz refills by itself; a refill granted by a talent reads for the local player only

### Seconds To Next Charge
`blitz.cooldown_seconds_to_next_charge` · number · **0.0 .. n**

seconds left until the next blitz charge

### Uses Charges?
`blitz.uses_charges` · boolean · **true | false**

does the blitz use charges?

## ID

### ID
`blitz.id` · string · **string | nil** · id from `ability`

raw ability key, e.g. zealot_throwing_knives

## State

### Active Duration Left [%%]
`blitz.active_progress_percent` · number · **0 .. 100** · **local player only**

% of the running blitz's duration left; 0 unless the blitz names a tracking buff

### Active Seconds Left
`blitz.active_seconds` · number · **0.0 .. n** · **local player only**

seconds left on the running blitz; 0 unless the blitz names a tracking buff

### In Hand?
`blitz.is_equipped` · boolean · **true | false**

whether the blitz is currently in hand

### Is Active?
`blitz.is_active` · boolean · **true | false**

blitz is running and holding its cooldown back until it ends (e.g. the servo skull order)?
