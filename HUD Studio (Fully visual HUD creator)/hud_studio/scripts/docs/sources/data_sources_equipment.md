Sources: `player_1`, `player_2`, `player_3`, `player_4`, `player_spectated`

## ID

### Melee ID
`equipment.melee_id` · string · **string | nil** · id from `weapon_melee`

id of the melee weapon

### Melee Weapon Name
`equipment.melee_name` · string · **string | nil**

display name of the melee weapon

### Ranged ID
`equipment.ranged_id` · string · **string | nil** · id from `weapon_ranged`

id of the ranged weapon

### Ranged Weapon Name
`equipment.ranged_name` · string · **string | nil**

display name of the ranged weapon

## Currently Equipped

### Melee In Hand?
`equipment.melee_is_equipped` · boolean · **true | false**

whether the melee weapon is currently in hand

### Ranged In Hand?
`equipment.ranged_is_equipped` · boolean · **true | false**

whether the ranged weapon is currently in hand

## Charge

### Charge-Up Full At [%%]
`equipment.charge_max_percent` · number · **0.0 .. n**

% charge that counts as fully charged

### Charge-Up [%%]
`equipment.charge_percent` · number · **0 .. 100**

% charge of the action being held

### Charging Up?
`equipment.charge_is_active` · boolean · **true | false**

whether an action is charging up right now

### Fully Charged?
`equipment.charge_is_full` · boolean · **true | false**

whether the charge-up has reached full

## Special Charges / Alt Mode

### Melee Has Special/Alt Mode?
`equipment.melee_has_alternate_or_special_mode` · boolean · **true | false**

whether melee weapon has an alternate mode toggle or special

### Melee Special → Charges
`equipment.melee_special_charges` · integer · **0 .. n**

number of currently available melee special charges

### Melee Special → Charges Max
`equipment.melee_special_charges_max` · integer · **0 .. n**

maximum number of melee special charges

### Melee Special → Full Recharge Progress [%%]
`equipment.progress_percent_to_melee_special_charges` · number · **0 .. 100**

% to melee weapon's max special charges

### Melee Special → Has Thresholds?
`equipment.melee_special_has_thresholds` · boolean · **true | false**

whether the melee weapon special can cross any thresholds

### Melee Special → Next Charge Progress [%%]
`equipment.progress_percent_to_melee_special_charge` · number · **0 .. 100**

% to melee weapon's next special charge

### Melee Special → Seconds til Charge
`equipment.melee_special_charge_time_remaining_seconds` · number · **0.0 .. n**

seconds until the melee weapon regains its next special charge

### Melee Special → Thresholds Current
`equipment.melee_special_thresholds_current` · integer · **0 .. n**

the currently crossed melee special threshold

### Melee Special → Thresholds Max
`equipment.melee_special_thresholds_max` · integer · **0 .. n**

the number of thresholds the melee special can cross

### Melee Special → Uses Charges?
`equipment.melee_uses_special_charges` · boolean · **true | false**

does the melee weapon have special charges?

### Melee Special/Alt Mode Active?
`equipment.melee_special_active` · boolean · **true | false**

whether melee weapon special is currently active

### Ranged Has Special/Alt Mode?
`equipment.ranged_has_alternate_or_special_mode` · boolean · **true | false**

whether ranged weapon has an alternate mode toggle

### Ranged Special → Charges
`equipment.ranged_special_charges` · integer · **0 .. n**

number of currently available ranged special charges

### Ranged Special → Charges Max
`equipment.ranged_special_charges_max` · integer · **0 .. n**

maximum number of ranged special charges

### Ranged Special → Full Recharge Progress [%%]
`equipment.progress_percent_to_ranged_special_charges` · number · **0 .. 100**

% to the ranged weapon's max special charges

### Ranged Special → Has Thresholds?
`equipment.ranged_special_has_thresholds` · boolean · **true | false**

whether the ranged weapon special can cross any thresholds

### Ranged Special → Next Charge Progress [%%]
`equipment.progress_percent_to_ranged_special_charge` · number · **0 .. 100**

% to the ranged weapon's next special charge

### Ranged Special → Seconds til Charge
`equipment.ranged_special_charge_time_remaining_seconds` · number · **0.0 .. n**

seconds until the ranged weapon regains its next special charge

### Ranged Special → Thresholds Current
`equipment.ranged_special_thresholds_current` · integer · **0 .. n**

the currently crossed ranged special threshold

### Ranged Special → Thresholds Max
`equipment.ranged_special_thresholds_max` · integer · **0 .. n**

the number of thresholds the ranged special can cross

### Ranged Special → Uses Charges?
`equipment.ranged_uses_special_charges` · boolean · **true | false**

ranged weapon use special charges?

### Ranged Special/Alt Mode Active?
`equipment.ranged_special_active` · boolean · **true | false**

whether ranged weapon special is currently active

## Overheat

### Melee In Overheat Lockout?
`equipment.melee_overheat_lockout` · boolean · **true | false**

whether melee weapon is currently in lockout state

### Melee Overheat [%%]
`equipment.melee_overheat_percent` · number · **0 .. 100**

% melee weapon overheat

### Melee Overheats?
`equipment.melee_overheats` · boolean · **true | false**

whether melee weapon can overheat

### Ranged In Overheat Lockout?
`equipment.ranged_overheat_lockout` · boolean · **true | false**

whether ranged weapon is currently in lockout state

### Ranged Overheat [%%]
`equipment.ranged_overheat_percent` · number · **0 .. 100**

% ranged weapon overheat

### Ranged Overheat?
`equipment.ranged_overheats` · boolean · **true | false**

whether ranged weapon can overheat

## Icons

### Ammo Icon (Shiv Ammo)
`equipment.ammo_icon` · material · **string | nil**

path of material to the weapon's ammo counter icon

### Melee Icon Texture
`equipment.melee_icon` · material · **string | nil**

 path of material to melee weapon icon

### Ranged Icon Texture
`equipment.ranged_icon` · material · **string | nil**

path of material to ranged weapon icon

## Reserve Ammo

### Ammo Color
`equipment.ammo_color` · rgba · **{ a, r, g, b }**

the vanilla team panel's ammo icon tint: by total rounds left, grey for a weapon that uses no ammo

### Ammo Reserve
`equipment.ammo_reserve` · integer · **0 .. n**

number of rounds remaining in reserve

### Ammo Reserve Max
`equipment.ammo_reserve_max` · integer · **0 .. n**

maximum number of rounds held in reserve

### Ammo Reserve [%%]
`equipment.ammo_reserve_percent` · number · **0 .. 100**

% of reserve rounds remaining

### Ranged Uses Ammo?
`equipment.ranged_uses_ammo` · boolean · **true | false**

does the ranged weapon use ammo?

### Reserve Magazines
`equipment.ammo_reserve_mags` · number · **0.0 .. n**

number of reserve magazines remaining as a fraction

### Total Rounds Remaining
`equipment.ammo_rounds_remaining` · integer · **0 .. n**

number of rounds left in total

### Total Rounds Remaining [%%]
`equipment.ammo_rounds_remaining_percent` · number · **0 .. 100**

% of total rounds remaining

## Magazine

### Magazine Max
`equipment.ammo_mag_max` · integer · **0 .. n**

maximum number of rounds in magazine

### Magazine Remaining
`equipment.ammo_mag_remaining` · integer · **0 .. n**

number of rounds remaining in magazine

### Magazine Remaining [%%]
`equipment.ammo_mag_remaining_percent` · number · **0 .. 100**

% of magazine rounds remaining

### Magazines Capacity
`equipment.ammo_mags_capacity` · integer · **0 .. n**

maximum number of full magazines you can carry

### Magazines Remaining
`equipment.ammo_mags_remaining` · number · **0.0 .. n**

magazines worth of ammo left in total, current magazine included, as a fraction

### Magazines Remaining [%%]
`equipment.ammo_mags_remaining_percent` · number · **0 .. 100**

% of the total magazine capacity still held

### Partial + Reserve Magazines
`equipment.ammo_reserve_mag_remaining` · number · **0.0 .. n**

as ammo_mags_remaining, but only stepping on a reload rather than with every shot

### Partial + Reserve Magazines [%%]
`equipment.ammo_reserve_mag_remaining_percent` · number · **0 .. 100**

as ammo_mags_remaining_percent, but only stepping on a reload rather than with every shot

## Reload

### Reload Progress [%%] (Animation)
`equipment.progress_percent_to_reload_animation_finish` · number · **0 .. 100**

% of the reload animation in progress completed; 0 when not reloading

### Reload Progress [%%] (Mag Fill)
`equipment.progress_percent_to_reload_finish` · number · **0 .. 100**

% of the way to the ammo being in the magazine; 0 when not reloading

### Reload Secs. Remaining (Animation)
`equipment.reload_animation_time_remaining_seconds` · number · **0.0 .. n**

seconds left on the reload animation in progress; 0 when not reloading

### Reload Secs. Remaining (Mag Fill)
`equipment.reload_time_remaining_seconds` · number · **0.0 .. n**

seconds until the ammo is in the magazine; 0 when not reloading

### Reload Total Seconds (Animation)
`equipment.reload_animation_total_time` · number · **0.0 .. n**

seconds the whole reload animation will take; 0 when the weapon cannot reload

### Reload Total Seconds (Mag Fill)
`equipment.reload_total_time` · number · **0.0 .. n**

seconds from the start of a reload until the ammo is in the magazine; 0 when not reloading

### Reloading?
`equipment.is_reloading` · boolean · **true | false**

whether the wielded weapon is reloading right now

## Misc.

### Reload Progress [%%] (Full Mag - for shotguns etc)
`equipment.progress_percent_to_full_reload` · number · **0 .. 100**

% of the way to a full magazine across a whole reload, shotgun shells included; 0 when not reloading
