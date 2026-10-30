Sources: `player_1`, `player_2`, `player_3`, `player_4`, `player_spectated`

## Icon

### Icon
`stimms.icon` · material · **string | nil**

path of material to held stimm icon

### Icon (Small)
`stimms.icon_small` · material · **string | nil**

path of material to held stimm icon (small)

## Status

### Active %% Remaining
`stimms.active_percent_remaining` · number · **0.0 .. n** · **local player only**

% stim duration remaining; 100 = full duration

### Active Secs. Remaining
`stimms.active_seconds_remaining` · number · **0.0 .. n** · **local player only**

stim duration remaining

### Active?
`stimms.active` · boolean · **true | false** · **local player only**

whether an injected stim is currently active

### Held?
`stimms.held` · boolean · **true | false**

whether a stim is currently carried

### Stimm In Hand?
`stimms.stimm_is_equipped` · boolean · **true | false**

whether the carried stim is currently in hand

## ID

### Active ID
`stimms.active_id` · string · **string | nil** · id from `stimm` · **local player only**

id of the injected stim currently active, in the same ids as the held stimm's

### ID
`stimms.id` · string · **string | nil** · id from `stimm`

id of the held stimm

## Hive Scum

### Held Color
`stimms.held_color` · rgba · **{ a, r, g, b }**

the color tint for the current stimm

### [Hive Scum] Charges
`stimms.hive_scum_charges` · integer · **0 .. n**

number of Hive Scum syringe charges currently available

### [Hive Scum] Charges Max
`stimms.hive_scum_max_charges` · integer · **0 .. n**

maximum number of Hive Scum syringe charges

### [Hive Scum] Cooldown Progress [%%] 
`stimms.hive_scum_progress_percent_to_next_charge` · number · **0.0 .. n**

% progress to next Hive Scum syringe charge being ready

### [Hive Scum] Cooldown Seconds
`stimms.hive_scum_cooldown_seconds_to_next_charge` · number · **0.0 .. n**

seconds left until next Hive Scum syringe charge is ready
