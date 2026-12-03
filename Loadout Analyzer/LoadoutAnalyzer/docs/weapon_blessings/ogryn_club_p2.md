# ogryn_club_p2

Kind: melee. Weapons in the game files: `ogryn_club_p2_m1`, `ogryn_club_p2_m2`, `ogryn_club_p2_m3`.

10 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Batter

- Item: `content/items/traits/bespoke_ogryn_club_p2/ignore_stagger_reduction_on_punch_weakspot_hit`
- Trait template: none. The exported item list has this blessing, but this checkout of the game source has no template for it (the source can lag the live game, or the item is retired). Its numbers cannot be listed; the description is shown as the game stores it.

> <stagger_reduction> Target Stagger Resistance for <time>s on Weak Spot Special Action Hit.

---

## Confident Strike

- Item: `content/items/traits/bespoke_ogryn_club_p2/toughness_recovery_on_chained_attacks`
- Trait template: `weapon_trait_bespoke_ogryn_club_p2_toughness_recovery_on_chained_attacks`
- Mechanism: `proc_buff`, `triggered by on_sweep_finish`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +5% toughness on Chained Hit.
- Tier 2: +6% toughness on Chained Hit.
- Tier 3: +7% toughness on Chained Hit.
- Tier 4: +8% toughness on Chained Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| toughness | +5% | +6% | +7% | +8% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_club_p2_toughness_recovery_on_chained_attacks`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_sweep_finish`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_club_p2_toughness_recovery_on_chained_attacks`
Template as defined in the game files (before any tier override):

- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_sweep_finish` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-723))
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-720))
- `toughness_fixed_percentage` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `toughness_fixed_percentage` | 0.05 | 0.06 | 0.07 | 0.08 |

---

## Haymaker

- Item: `content/items/traits/bespoke_ogryn_club_p2/heavy_chained_hits_increases_killing_blow_chance`
- Trait template: `weapon_trait_bespoke_ogryn_club_p2_heavy_chained_hits_increases_killing_blow_chance`
- Mechanism: `adds a child stack on on_hit`, `triggered by on_hit`, `weapon_trait_activated_parent_proc_buff`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +1% to Instakill human-sized enemies on Chained Heavy Hit. Stacks 5 times. Note that other potential triggers will not be activated on Instakill.
- Tier 2: +2% to Instakill human-sized enemies on Chained Heavy Hit. Stacks 5 times. Note that other potential triggers will not be activated on Instakill.
- Tier 3: +3% to Instakill human-sized enemies on Chained Heavy Hit. Stacks 5 times. Note that other potential triggers will not be activated on Instakill.
- Tier 4: +4% to Instakill human-sized enemies on Chained Heavy Hit. Stacks 5 times. Note that other potential triggers will not be activated on Instakill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| proc_chance | +1% | +2% | +3% | +4% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_club_p2_heavy_chained_hits_increases_killing_blow_chance_parent`:

- `add_child_proc_events.on_hit`: function ([source](functions.md#f-base_weapon_trait_buff_templates-285))
- `child_buff_template`: weapon_trait_bespoke_ogryn_club_p2_heavy_chained_hits_increases_killing_blow_chance_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_club_p2_heavy_chained_hits_increases_killing_blow_chance_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_hit` = function ([source](functions.md#f-base_weapon_trait_buff_templates-294))
- `add_child_proc_events.on_hit` = function ([source](functions.md#f-base_weapon_trait_buff_templates-285))
- `child_buff_template` = weapon_trait_bespoke_ogryn_club_p2_heavy_chained_hits_increases_killing_blow_chance_child
- `child_duration` = 5
- `class_name` = weapon_trait_activated_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 5
- `predicted` = false
- `proc_events.on_hit` = 1
- `stack_offset` = -1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.killing_blow_chance` | 0.01 | 0.02 | 0.03 | 0.04 |

---

## Momentum

- Item: `content/items/traits/bespoke_ogryn_club_p2/toughness_recovery_on_multiple_hits`
- Trait template: `weapon_trait_bespoke_ogryn_club_p2_toughness_recovery_on_multiple_hits`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Hitting at least 3 enemies with an attack, restores +12% toughness.
- Tier 2: Hitting at least 3 enemies with an attack, restores +13% toughness.
- Tier 3: Hitting at least 3 enemies with an attack, restores +14% toughness.
- Tier 4: Hitting at least 3 enemies with an attack, restores +15% toughness.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| multiple_hit | 3 | 3 | 3 | 3 |
| toughness | +12% | +13% | +14% | +15% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_club_p2_toughness_recovery_on_multiple_hits`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0.12
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_club_p2_toughness_recovery_on_multiple_hits`
Template as defined in the game files (before any tier override):

- `buff_data.replenish_percentage` = 0.5
- `buff_data.required_num_hits` = 3
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration` = 0.12
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-767))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `buff_data.replenish_percentage` | 0.12 | 0.13 | 0.14 | 0.15 |

Tier overrides that are the same on every tier:

- `buff_data.required_num_hits` = 3

---

## No Guts, No Glory

- Item: `content/items/traits/bespoke_ogryn_club_p2/toughness_regen_on_weapon_special_elites`
- Trait template: `weapon_trait_bespoke_ogryn_club_p2_toughness_regen_on_weapon_special_elites`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +50% Toughness Regeneration per second for 2s on Elite Special Action Hit.
- Tier 2: +50% Toughness Regeneration per second for 3s on Elite Special Action Hit.
- Tier 3: +50% Toughness Regeneration per second for 4s on Elite Special Action Hit.
- Tier 4: +50% Toughness Regeneration per second for 5s on Elite Special Action Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| time | 2 | 3 | 4 | 5 |
| toughness | +50% | +50% | +50% | +50% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_club_p2_toughness_regen_on_weapon_special_elites`:

- `active_duration`: 2 / 3 / 4 / 5  (tier 1 / 2 / 3 / 4)
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.toughness_extra_regen_rate`: 0.5

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_club_p2_toughness_regen_on_weapon_special_elites`
Template as defined in the game files (before any tier override):

- `active_duration` = 2
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1233))
- `proc_stat_buffs.toughness_extra_regen_rate` = 0.1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1228))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `active_duration` | 2 | 3 | 4 | 5 |

Tier overrides that are the same on every tier:

- `proc_stat_buffs.toughness_extra_regen_rate` = 0.5

---

## Perfect Strike

- Item: `content/items/traits/bespoke_ogryn_club_p2/pass_past_armor_on_crit`
- Trait template: `weapon_trait_bespoke_ogryn_club_p2_pass_past_armor_on_crit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Critical Hits ignore Hit Mass bonus from Armour. +2.5% Melee Critical Hit Damage.
- Tier 2: Critical Hits ignore Hit Mass bonus from Armour. +5% Melee Critical Hit Damage.
- Tier 3: Critical Hits ignore Hit Mass bonus from Armour. +7.5% Melee Critical Hit Damage.
- Tier 4: Critical Hits ignore Hit Mass bonus from Armour. +10% Melee Critical Hit Damage.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_damage | +2.5% | +5% | +7.5% | +10% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_club_p2_pass_past_armor_on_crit`:

- `conditional_keywords[1]`: use_reduced_hit_mass
- `conditional_keywords[2]`: ignore_armor_aborts_attack
- `conditional_stat_buffs.melee_critical_strike_damage`: 0.025 / 0.05 / 0.075 / 0.1  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_club_p2_pass_past_armor_on_crit`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_keywords[1]` = use_reduced_hit_mass
- `conditional_keywords[2]` = ignore_armor_aborts_attack
- `conditional_stat_buffs.melee_critical_strike_damage` = 0.025
- `conditional_stat_buffs_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `predicted` = false
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-450))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.melee_critical_strike_damage` | 0.025 | 0.05 | 0.075 | 0.1 |

---

## Skullcrusher

- Item: `content/items/traits/bespoke_ogryn_club_p2/staggered_targets_receive_increased_damage_debuff`
- Trait template: `weapon_trait_bespoke_ogryn_club_p2_staggered_targets_receive_increased_damage_debuff`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Target receives 1 Stack(s) of +10% Damage if already Staggered. Lasts 5s.
- Tier 2: Target receives 2 Stack(s) of +10% Damage if already Staggered. Lasts 5s.
- Tier 3: Target receives 3 Stack(s) of +10% Damage if already Staggered. Lasts 5s.
- Tier 4: Target receives 4 Stack(s) of +10% Damage if already Staggered. Lasts 5s.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +10% | +10% | +10% | +10% |
| stacks | 1 | 2 | 3 | 4 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_club_p2_staggered_targets_receive_increased_damage_debuff`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_club_p2_staggered_targets_receive_increased_damage_debuff`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.internal_buff_name` = increase_damage_received_while_staggered
- `target_buff_data.max_stacks` = 31
- `target_buff_data.num_stacks_on_proc` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.num_stacks_on_proc` | 1 | 2 | 3 | 4 |

---

## Smackdown

- Item: `content/items/traits/bespoke_ogryn_club_p2/increased_crit_chance_on_staggered_weapon_special_hit`
- Trait template: `weapon_trait_bespoke_ogryn_club_p2_increased_crit_chance_on_staggered_weapon_special_hit`
- Mechanism: `adds a child stack on on_hit`, `triggered by on_hit`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +12.5% Critical Chance for 4.5s on Special Action Hit (Staggered Enemy).
- Tier 2: +15% Critical Chance for 4.5s on Special Action Hit (Staggered Enemy).
- Tier 3: +17.5% Critical Chance for 4.5s on Special Action Hit (Staggered Enemy).
- Tier 4: +20% Critical Chance for 4.5s on Special Action Hit (Staggered Enemy).

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +12.5% | +15% | +17.5% | +20% |
| time | 4.5 | 4.5 | 4.5 | 4.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_club_p2_increased_crit_chance_on_staggered_weapon_special_hit_parent`:

- `add_child_proc_events.on_hit`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_ogryn_club_p2_increased_crit_chance_on_staggered_weapon_special_hit_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 2
- `stat_buffs.critical_strike_chance`: 0.125 / 0.15 / 0.175 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_club_p2_increased_crit_chance_on_staggered_weapon_special_hit_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_hit` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_ogryn_club_p2_increased_crit_chance_on_staggered_weapon_special_hit_child
- `child_duration` = 4.5
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `stacks_to_remove` = 2

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.critical_strike_chance` | 0.125 | 0.15 | 0.175 | 0.2 |

---

## Thrust

- Item: `content/items/traits/bespoke_ogryn_club_p2/power_bonus_based_on_charge_time`
- Trait template: `weapon_trait_bespoke_ogryn_club_p2_windup_increases_power` (paired by placeholders and 15 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `adds a child stack on on_windup_trigger`, `triggered by on_action_start`, `triggered by on_sweep_finish`, `triggered by on_wield`, `triggered by on_windup_trigger`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Up to +5% Strength based on the charge time of your heavy attacks. Stacks 3 times.
- Tier 2: Up to +10% Strength based on the charge time of your heavy attacks. Stacks 3 times.
- Tier 3: Up to +15% Strength based on the charge time of your heavy attacks. Stacks 3 times.
- Tier 4: Up to +20% Strength based on the charge time of your heavy attacks. Stacks 3 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +5% | +10% | +15% | +20% |
| stacks | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_club_p2_windup_increases_power_parent`:

- `add_child_proc_events.on_windup_trigger`: 1
- `child_buff_template`: weapon_trait_bespoke_ogryn_club_p2_windup_increases_power_child
- `clear_child_stacks_proc_events.on_action_start`: true
- `clear_child_stacks_proc_events.on_sweep_finish`: true
- `clear_child_stacks_proc_events.on_wield`: true
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 3
- `proc_events.on_action_start`: 1
- `proc_events.on_sweep_finish`: 1
- `proc_events.on_wield`: 1
- `proc_events.on_windup_trigger`: 1
- `specific_check_proc_funcs.on_action_start`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1314))
- `specific_check_proc_funcs.on_windup_trigger`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1311))
- `stacks_to_remove`: 3
- `stat_buffs.melee_power_level_modifier`: 0.05 / 0.1 / 0.15 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_club_p2_windup_increases_power_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_windup_trigger` = 1
- `allow_proc_while_active` = true
- `child_buff_template` = weapon_trait_bespoke_ogryn_club_p2_windup_increases_power_child
- `class_name` = weapon_trait_parent_proc_buff
- `clear_child_stacks_proc_events.on_action_start` = true
- `clear_child_stacks_proc_events.on_sweep_finish` = true
- `clear_child_stacks_proc_events.on_wield` = true
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 3
- `predicted` = false
- `proc_events.on_action_start` = 1
- `proc_events.on_sweep_finish` = 1
- `proc_events.on_wield` = 1
- `proc_events.on_windup_trigger` = 1
- `show_in_hud_if_slot_is_wielded` = true
- `specific_check_proc_funcs.on_action_start` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1314))
- `specific_check_proc_funcs.on_windup_trigger` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1311))
- `stack_offset` = -1
- `stacks_to_remove` = 3

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_power_level_modifier` | 0.05 | 0.1 | 0.15 | 0.2 |

---

## Thunderous

- Item: `content/items/traits/bespoke_ogryn_club_p2/targets_receive_rending_debuff`
- Trait template: `weapon_trait_bespoke_ogryn_club_p2_targets_receive_rending_debuff`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Hitting an enemy gives them 1 stacks of +2.5% Brittleness. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.
- Tier 2: Hitting an enemy gives them 2 stacks of +2.5% Brittleness. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.
- Tier 3: Hitting an enemy gives them 3 stacks of +2.5% Brittleness. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.
- Tier 4: Hitting an enemy gives them 4 stacks of +2.5% Brittleness. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| max_stacks | 16 | 16 | 16 | 16 |
| rending | +2.5% | +2.5% | +2.5% | +2.5% |
| stacks | 1 | 2 | 3 | 4 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_club_p2_targets_receive_rending_debuff`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_club_p2_targets_receive_rending_debuff`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.internal_buff_name` = rending_debuff
- `target_buff_data.max_stacks` = 31
- `target_buff_data.num_stacks_on_proc` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.num_stacks_on_proc` | 1 | 2 | 3 | 4 |

---
