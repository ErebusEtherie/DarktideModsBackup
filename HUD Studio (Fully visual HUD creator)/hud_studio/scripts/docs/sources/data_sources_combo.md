Sources: `player_1`, `player_2`, `player_3`, `player_4`, `player_spectated`

## Heavy Charge

### Charging Heavy?
`combo.heavy_is_charging` · boolean · **true | false**

whether a heavy attack is being charged up right now

### Charging Special Heavy?
`combo.heavy_is_special` · boolean · **true | false**

whether the charge-up is a weapon-special one, or started with the special active

### Heavy Progress [%%] (To Hold Limit)
`combo.progress_percent_to_heavy_max` · number · **0 .. 100**

[0..100] % of the way to the charge-up's hold limit; 0 when not charging

### Heavy Progress [%%] (To Swing-Ready)
`combo.progress_percent_to_heavy_ready` · number · **0 .. 100**

[0..100] % of the way to the heavy being releasable; 0 when not charging

### Heavy Ready?
`combo.heavy_is_ready` · boolean · **true | false**

whether releasing now gives the heavy attack

### Heavy Secs. Remaining (To Hold Limit)
`combo.heavy_max_time_remaining_seconds` · number · **0.0 .. n**

seconds until the charge-up can be held no longer; 0 when not charging

### Heavy Secs. Remaining (To Swing-Ready)
`combo.heavy_ready_time_remaining_seconds` · number · **0.0 .. n**

seconds until the heavy can be released; 0 when not charging

### Heavy Total Seconds (To Hold Limit)
`combo.heavy_max_total_time` · number · **0.0 .. n**

seconds from the start of the charge-up until it can be held no longer (forced swing, or the heavy is lost); 0 when not charging or when there is no limit

### Heavy Total Seconds (To Swing-Ready)
`combo.heavy_ready_total_time` · number · **0.0 .. n**

seconds from the start of the charge-up until the heavy can be released; 0 when not charging, or when it is releasable from the start

## Heavy Charge Stages

### Heavy Charge Stage
`combo.heavy_stage` · integer · **0 .. n**

how many charge ticks have fired this charge-up

### Heavy Charge Stages [Max]
`combo.heavy_stage_max` · integer · **0 .. n**

how many charge ticks fit before the hold limit; 0 when not charging or when there is no limit

### Heavy Progress [%%] (To Next Stage)
`combo.progress_percent_to_next_heavy_stage` · number · **0 .. 100**

[0..100] % of the way to the next charge tick; 100 at the last one, 0 when not charging

### Heavy Secs. Remaining (To Next Stage)
`combo.heavy_stage_time_remaining_seconds` · number · **0.0 .. n**

seconds until the next charge tick; 0 when not charging or at the last one

## Swing

### Swing Progress [%%] (To Next Attack)
`combo.progress_percent_to_swing_finish` · number · **0 .. 100**

[0..100] % of the way to the next attack being available; 0 when not swinging

### Swing Secs. Remaining (To Next Attack)
`combo.swing_time_remaining_seconds` · number · **0.0 .. n**

seconds until the next attack can start; 0 when not swinging

### Swing Total Seconds (To Next Attack)
`combo.swing_total_time` · number · **0.0 .. n**

seconds from the start of the swing until the next attack can start (well before its animation ends); 0 when not swinging

### Swinging?
`combo.is_swinging` · boolean · **true | false**

whether a melee swing (light or heavy) is in progress
