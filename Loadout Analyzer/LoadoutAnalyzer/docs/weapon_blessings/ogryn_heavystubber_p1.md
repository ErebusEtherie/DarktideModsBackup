# ogryn_heavystubber_p1

Kind: ranged. Weapons in the game files: `ogryn_heavystubber_p1_m1` (Krourk Mk V Twin-Linked Heavy Stubber), `ogryn_heavystubber_p1_m2`, `ogryn_heavystubber_p1_m3`.

11 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Alpha Strike

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p1/crit_chance_on_first_shot`
- Trait template: none. The exported item list has this blessing, but this checkout of the game source has no template for it (the source can lag the live game, or the item is retired). Its numbers cannot be listed; the description is shown as the game stores it.

> <crit_chance> Critical Chance on first Hit from a Salvo.

---

## Blaze Away

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p1/power_bonus_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p1_power_bonus_on_continuous_fire`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +5% Strength for every 10% of magazine spent during continuous fire. Stacks 5 times.
- Tier 2: +6% Strength for every 10% of magazine spent during continuous fire. Stacks 5 times.
- Tier 3: +7% Strength for every 10% of magazine spent during continuous fire. Stacks 5 times.
- Tier 4: +8% Strength for every 10% of magazine spent during continuous fire. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| ammo | 10% | 10% | 10% | 10% |
| power_level | +5% | +6% | +7% | +8% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p1_power_bonus_on_continuous_fire`:

- `conditional_stat_buffs.power_level_modifier`: 0.02
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.power_level_modifier`: 0.05 / 0.06 / 0.07 / 0.08  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p1_power_bonus_on_continuous_fire`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1907))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.power_level_modifier` = 0.02
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `continuous_fire_step_func` = `fire_step_functions.default_continuous_fire_step_func`
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1973))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1897))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.05 | 0.06 | 0.07 | 0.08 |

---

## Ceaseless Barrage

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p1/suppression_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p1_increased_suppression_on_continuous_fire` (paired by placeholders and 2 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +12.5% Suppression and +4% Damage against Suppressed Enemies for every 2.5% of magazine spent during continuous fire. Stacks 5 times.
- Tier 2: +15% Suppression and +5% Damage against Suppressed Enemies for every 2.5% of magazine spent during continuous fire. Stacks 5 times.
- Tier 3: +17.5% Suppression and +6% Damage against Suppressed Enemies for every 2.5% of magazine spent during continuous fire. Stacks 5 times.
- Tier 4: +20% Suppression and +7% Damage against Suppressed Enemies for every 2.5% of magazine spent during continuous fire. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| ammo | 2.5% | 2.5% | 2.5% | 2.5% |
| damage_vs_suppressed | +4% | +5% | +6% | +7% |
| stacks | 5 | 5 | 5 | 5 |
| suppression | +12.5% | +15% | +17.5% | +20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p1_increased_suppression_on_continuous_fire`:

- `conditional_stat_buffs.damage_vs_suppressed`: 0.06
- `conditional_stat_buffs.suppression_dealt`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.damage_vs_suppressed`: 0.04 / 0.05 / 0.06 / 0.07  (tier 1 / 2 / 3 / 4)
- `stat_buffs.suppression_dealt`: 0.125 / 0.15 / 0.175 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p1_increased_suppression_on_continuous_fire`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1907))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.damage_vs_suppressed` = 0.06
- `conditional_stat_buffs.suppression_dealt` = 0.5
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `continuous_fire_step_func` = `fire_step_functions.suppression_continuous_fire_step_func`
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1973))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1897))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.damage_vs_suppressed` | 0.04 | 0.05 | 0.06 | 0.07 |
| `stat_buffs.suppression_dealt` | 0.125 | 0.15 | 0.175 | 0.2 |

---

## Charmed Reload

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p1/ammo_refill_from_reserve_on_crit`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p1_ammo_from_reserve_on_crit` (paired by placeholders and 2 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_critical_strike`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: 2 bullets loaded from Reserve on Critical Hit.
- Tier 2: 3 bullets loaded from Reserve on Critical Hit.
- Tier 3: 4 bullets loaded from Reserve on Critical Hit.
- Tier 4: 5 bullets loaded from Reserve on Critical Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| bullet_amount | 2 | 3 | 4 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p1_ammo_from_reserve_on_crit`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_critical_strike`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p1_ammo_from_reserve_on_crit`
Template as defined in the game files (before any tier override):

- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `force_predicted_proc` = true
- `num_ammmo_to_move` = 5
- `predicted` = false
- `proc_events.on_critical_strike` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2985))
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2979))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `num_ammmo_to_move` | 2 | 3 | 4 | 5 |

---

## Deathspitter

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p1/increase_power_on_close_kill`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p1_increase_power_on_close_kill`
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +5% Strength for 3.5s on Close Range Kill.
- Tier 2: +5.5% Strength for 3.5s on Close Range Kill.
- Tier 3: +6% Strength for 3.5s on Close Range Kill.
- Tier 4: +6.5% Strength for 3.5s on Close Range Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +5% | +5.5% | +6% | +6.5% |
| stacks | 5 | 5 | 5 | 5 |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p1_increase_power_on_close_kill_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_ogryn_heavystubber_p1_increase_power_on_close_kill_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 5
- `stat_buffs.power_level_modifier`: 0.05 / 0.055 / 0.06 / 0.065  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p1_increase_power_on_close_kill_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_ogryn_heavystubber_p1_increase_power_on_close_kill_child
- `child_duration` = 1
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_kill` = 1
- `stacks_to_remove` = 5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.05 | 0.055 | 0.06 | 0.065 |

Tier overrides that are the same on every tier:

- `child_duration` = 3.5

---

## Fire Frenzy

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p1/increase_close_damage_on_close_kill`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p1_weapon_trait_bespoke_heavystubber_p1_increase_close_damage_on_close_kill` (paired by placeholders and 1 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Gain +7% Close Damage for 3.5 seconds after killing an enemy at close range, stacking 5 times.
- Tier 2: Gain +8% Close Damage for 3.5 seconds after killing an enemy at close range, stacking 5 times.
- Tier 3: Gain +9% Close Damage for 3.5 seconds after killing an enemy at close range, stacking 5 times.
- Tier 4: Gain +10% Close Damage for 3.5 seconds after killing an enemy at close range, stacking 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| close_damage | +7% | +8% | +9% | +10% |
| stacks | 5 | 5 | 5 | 5 |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_heavystubber_p1_increase_close_damage_on_close_kill_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_heavystubber_p1_increase_close_damage_on_close_kill_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 5
- `stat_buffs.damage_near`: 0.07 / 0.08 / 0.09 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_heavystubber_p1_increase_close_damage_on_close_kill_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_heavystubber_p1_increase_close_damage_on_close_kill_child
- `child_duration` = 1
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_kill` = 1
- `stacks_to_remove` = 5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.damage_near` | 0.07 | 0.08 | 0.09 | 0.1 |

Tier overrides that are the same on every tier:

- `child_duration` = 3.5

---

## Inspiring Barrage

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p1/toughness_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p1_toughness_on_continuous_fire`
- Mechanism: `proc_buff`, `triggered by on_ammo_consumed`, `triggered by on_shoot_finish`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +1% Toughness for every 10% of magazine spent during continuous fire. Stacks 5 times.
- Tier 2: +2% Toughness for every 10% of magazine spent during continuous fire. Stacks 5 times.
- Tier 3: +3% Toughness for every 10% of magazine spent during continuous fire. Stacks 5 times.
- Tier 4: +4% Toughness for every 10% of magazine spent during continuous fire. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| ammo | 10% | 10% | 10% | 10% |
| stacks | 5 | 5 | 5 | 5 |
| toughness | +1% | +2% | +3% | +4% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p1_toughness_on_continuous_fire`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_ammo_consumed`: 1
- `proc_events.on_shoot_finish`: 1
- `specific_check_proc_funcs.on_ammo_consumed`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2004))
- `specific_check_proc_funcs.on_shoot_finish`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2015))

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p1_toughness_on_continuous_fire`
Template as defined in the game files (before any tier override):

- `always_show_in_hud` = true
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `continuous_fire_step_func` = `fire_step_functions.toughness_regen_continuous_fire_step_func`
- `hud_always_show_stacks` = true
- `predicted` = false
- `proc_events.on_ammo_consumed` = 1
- `proc_events.on_shoot_finish` = 1
- `show_in_hud_if_slot_is_wielded` = true
- `specific_check_proc_funcs.on_ammo_consumed` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2004))
- `specific_check_proc_funcs.on_shoot_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2015))
- `specific_proc_func.on_ammo_consumed` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2020))
- `specific_proc_func.on_shoot_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2027))
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1897))
- `toughness_fixed_percentage` = 0.1
- `visual_stack_count` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2031))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `toughness_fixed_percentage` | 0.01 | 0.02 | 0.03 | 0.04 |

---

## Overwhelming Fire

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p1/power_bonus_on_chained_hits_on_single_target`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p1_consecutive_hits_increases_ranged_power` (paired by placeholders and 3 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `triggered by on_hit`, `weapon_trait_target_number_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +7% Strength for every 4 Single Target Hits. Lasts 2s and Stacks 5 times.
- Tier 2: +8% Strength for every 4 Single Target Hits. Lasts 2s and Stacks 5 times.
- Tier 3: +9% Strength for every 4 Single Target Hits. Lasts 2s and Stacks 5 times.
- Tier 4: +10% Strength for every 4 Single Target Hits. Lasts 2s and Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| hit | 4 | 4 | 4 | 4 |
| power | +7% | +8% | +9% | +10% |
| stacks | 5 | 5 | 5 | 5 |
| time | 2 | 2 | 2 | 2 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p1_consecutive_hits_increases_ranged_power_parent`:

- `check_proc_func`: `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template`: weapon_trait_bespoke_ogryn_heavystubber_p1_consecutive_hits_increases_ranged_power_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 0
- `stat_buffs.ranged_power_level_modifier`: 0.07 / 0.08 / 0.09 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p1_consecutive_hits_increases_ranged_power_parent`
Template as defined in the game files (before any tier override):

- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template` = weapon_trait_bespoke_ogryn_heavystubber_p1_consecutive_hits_increases_ranged_power_child
- `child_duration` = 2
- `class_name` = weapon_trait_target_number_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.consecutive_hits_same_target_proc_func` ([source](functions.md#h-buff_utils-consecutive_hits_same_target_proc_func))
- `stacks_to_remove` = 0

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.ranged_power_level_modifier` | 0.07 | 0.08 | 0.09 | 0.1 |

Tier overrides that are the same on every tier:

- `child_duration` = 2
- `child_max_stacks` = 5
- `number_of_hits_per_stack` = 4

---

## Perforate

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p1/armor_rend_on_chained_hits`
- Trait template: none. The exported item list has this blessing, but this checkout of the game source has no template for it (the source can lag the live game, or the item is retired). Its numbers cannot be listed; the description is shown as the game stores it.

> <rend> Rending (Armoured Enemies) on Repeated Hit.

---

## Roaring Advance

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p1/movement_speed_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p1_movement_speed_on_continous_fire` (paired by placeholders and 4 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: -7% Movement Speed Reduction for every 5% of magazine spent during continuous fire. Stacks 5 times.
- Tier 2: -8% Movement Speed Reduction for every 5% of magazine spent during continuous fire. Stacks 5 times.
- Tier 3: -9% Movement Speed Reduction for every 5% of magazine spent during continuous fire. Stacks 5 times.
- Tier 4: -10% Movement Speed Reduction for every 5% of magazine spent during continuous fire. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| ammo | 5% | 5% | 5% | 5% |
| movement_speed | -7% | -8% | -9% | -10% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p1_movement_speed_on_continous_fire`:

- `conditional_stat_buffs.alternate_fire_movement_speed_reduction_modifier`: 0.5
- `conditional_stat_buffs.weapon_action_movespeed_reduction_multiplier`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.alternate_fire_movement_speed_reduction_modifier`: 0.93 / 0.92 / 0.91 / 0.9  (tier 1 / 2 / 3 / 4)
- `stat_buffs.weapon_action_movespeed_reduction_multiplier`: 0.93 / 0.92 / 0.91 / 0.9  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p1_movement_speed_on_continous_fire`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1907))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.alternate_fire_movement_speed_reduction_modifier` = 0.5
- `conditional_stat_buffs.weapon_action_movespeed_reduction_multiplier` = 0.5
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `continuous_fire_step_func` = `fire_step_functions.movement_speed_continuous_fire_step_func`
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1973))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1897))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.alternate_fire_movement_speed_reduction_modifier` | 0.93 | 0.92 | 0.91 | 0.9 |
| `stat_buffs.weapon_action_movespeed_reduction_multiplier` | 0.93 | 0.92 | 0.91 | 0.9 |

---

## Terrifying Barrage

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p1/suppression_on_close_kill`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p1_weapon_trait_bespoke_heavystubber_p1_suppression_on_close_kill` (paired by placeholders and 1 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Suppress Enemies within 5m Radius on Close Range Kill.
- Tier 2: Suppress Enemies within 6m Radius on Close Range Kill.
- Tier 3: Suppress Enemies within 7m Radius on Close Range Kill.
- Tier 4: Suppress Enemies within 8m Radius on Close Range Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| range | 5m | 6m | 7m | 8m |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_heavystubber_p1_suppression_on_close_kill`:

- `active_duration`: 1.5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_heavystubber_p1_suppression_on_close_kill`
Template as defined in the game files (before any tier override):

- `active_duration` = 1.5
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration` = 0
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1451))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `suppression_settings.suppression_value` | 15 | 20 | 25 | 30 |

Tier overrides that are the same on every tier:

- `suppression_settings.distance` = 12
- `suppression_settings.instant_aggro` = true
- `suppression_settings.suppression_falloff` = false

---
