# arc_rifle_p1

Kind: ranged. Weapons in the game files: `arc_rifle_p1_m1` (Kobal Arc Rifle).

9 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Blaze Away

- Item: `content/items/traits/bespoke_arc_rifle_p1/power_bonus_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_arc_rifle_p1_power_bonus_on_continuous_fire`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +1% Strength for every 10% of magazine spent during continuous fire. Stacks 5 times.
- Tier 2: +1.5% Strength for every 10% of magazine spent during continuous fire. Stacks 5 times.
- Tier 3: +2% Strength for every 10% of magazine spent during continuous fire. Stacks 5 times.
- Tier 4: +3% Strength for every 10% of magazine spent during continuous fire. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| ammo | 10% | 10% | 10% | 10% |
| power_level | +1% | +1.5% | +2% | +3% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_arc_rifle_p1_power_bonus_on_continuous_fire`:

- `conditional_stat_buffs.power_level_modifier`: 0.02
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.power_level_modifier`: 0.01 / 0.015 / 0.02 / 0.03  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_arc_rifle_p1_power_bonus_on_continuous_fire`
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
| `stat_buffs.power_level_modifier` | 0.01 | 0.015 | 0.02 | 0.03 |

---

## Cavalcade

- Item: `content/items/traits/bespoke_arc_rifle_p1/stacking_crit_bonus_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_arc_rifle_p1_stacking_crit_bonus_on_continuous_fire`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +3.5% Critical Chance for every 10% of magazine spent during continuous fire. Stacks 5 times.
- Tier 2: +4% Critical Chance for every 10% of magazine spent during continuous fire. Stacks 5 times.
- Tier 3: +4.5% Critical Chance for every 10% of magazine spent during continuous fire. Stacks 5 times.
- Tier 4: +5% Critical Chance for every 10% of magazine spent during continuous fire. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| ammo | 10% | 10% | 10% | 10% |
| crit_chance | +3.5% | +4% | +4.5% | +5% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_arc_rifle_p1_stacking_crit_bonus_on_continuous_fire`:

- `conditional_stat_buffs.critical_strike_chance`: 0.01
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.critical_strike_chance`: 0.035 / 0.04 / 0.045 / 0.05  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_arc_rifle_p1_stacking_crit_bonus_on_continuous_fire`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1907))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.critical_strike_chance` = 0.01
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
| `stat_buffs.critical_strike_chance` | 0.035 | 0.04 | 0.045 | 0.05 |

---

## Charmed Reload

- Item: `content/items/traits/bespoke_arc_rifle_p1/ammo_refill_from_reserve_on_crit`
- Trait template: `weapon_trait_bespoke_arc_rifle_p1_ammo_from_reserve_on_crit` (paired by placeholders and 2 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_critical_strike`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: 1 bullets loaded from Reserve on Critical Hit.
- Tier 2: 1 bullets loaded from Reserve on Critical Hit.
- Tier 3: 1 bullets loaded from Reserve on Critical Hit.
- Tier 4: 1 bullets loaded from Reserve on Critical Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| bullet_amount | 1 | 1 | 1 | 1 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_arc_rifle_p1_ammo_from_reserve_on_crit`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_critical_strike`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_arc_rifle_p1_ammo_from_reserve_on_crit`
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
| `reload_speed` | 0.06 | 0.09 | 0.12 | 0.15 |

Tier overrides that are the same on every tier:

- `num_ammmo_to_move` = 1

---

## Dumdum

- Item: `content/items/traits/bespoke_arc_rifle_p1/consecutive_hits_increases_close_damage`
- Trait template: `weapon_trait_bespoke_arc_rifle_p1_consecutive_hits_increases_close_damage`
- Mechanism: `triggered by on_hit`, `weapon_trait_target_number_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +1% Close Range damage on Repeated Hit. Stacks 5 times.
- Tier 2: +2% Close Range damage on Repeated Hit. Stacks 5 times.
- Tier 3: +3% Close Range damage on Repeated Hit. Stacks 5 times.
- Tier 4: +4% Close Range damage on Repeated Hit. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +1% | +2% | +3% | +4% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_arc_rifle_p1_consecutive_hits_increases_close_damage_parent`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_arc_rifle_p1_consecutive_hits_increases_close_damage_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 0
- `stat_buffs.damage_near`: 0.01 / 0.02 / 0.03 / 0.04  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_arc_rifle_p1_consecutive_hits_increases_close_damage_parent`
Template as defined in the game files (before any tier override):

- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_arc_rifle_p1_consecutive_hits_increases_close_damage_child
- `child_duration` = 2
- `class_name` = weapon_trait_target_number_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.consecutive_hits_proc_func` ([source](functions.md#h-buff_utils-consecutive_hits_proc_func))
- `stacks_to_remove` = 0

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.damage_near` | 0.01 | 0.02 | 0.03 | 0.04 |

---

## Enhanced Voltaic Arcs

- Item: `content/items/traits/bespoke_arc_rifle_p1/enhanced_arc_jumps_angle`
- Trait template: `weapon_trait_bespoke_arc_rifle_p1_enhanced_arc_jumps_angle`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: Arc lightning gains +3 jump angle and +0.3 jump distance, and can jump 1 additional times.
- Tier 2: Arc lightning gains +5 jump angle and +0.5 jump distance, and can jump 1 additional times.
- Tier 3: Arc lightning gains +7 jump angle and +0.75 jump distance, and can jump 1 additional times.
- Tier 4: Arc lightning gains +10 jump angle and +1 jump distance, and can jump 1 additional times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| angle | +3 | +5 | +7 | +10 |
| jumps | 1 | 1 | 1 | 1 |
| radius | +0.3 | +0.5 | +0.75 | +1 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_arc_rifle_p1_enhanced_arc_jumps_angle`:

- `conditional_stat_buffs.chain_lightning_arc_rifle_max_angle`: 0.0523599 / 0.0872665 / 0.1309 / 0.174533  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs.chain_lightning_arc_rifle_max_jumps`: 1
- `conditional_stat_buffs.chain_lightning_arc_rifle_max_radius`: 0.3 / 0.5 / 0.75 / 1  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))

### Full buff templates

#### Buff `weapon_trait_bespoke_arc_rifle_p1_enhanced_arc_jumps_angle`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.chain_lightning_arc_rifle_max_angle` = 0.174533
- `conditional_stat_buffs.chain_lightning_arc_rifle_max_jumps` = 1
- `conditional_stat_buffs.chain_lightning_arc_rifle_max_radius` = 0.5
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.chain_lightning_arc_rifle_max_angle` | 0.0523599 | 0.0872665 | 0.1309 | 0.174533 |
| `conditional_stat_buffs.chain_lightning_arc_rifle_max_radius` | 0.3 | 0.5 | 0.75 | 1 |

Tier overrides that are the same on every tier:

- `conditional_stat_buffs.chain_lightning_arc_rifle_max_jumps` = 1

---

## Inspiring Barrage

- Item: `content/items/traits/bespoke_arc_rifle_p1/toughness_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_arc_rifle_p1_toughness_on_continuous_fire`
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

Buff `weapon_trait_bespoke_arc_rifle_p1_toughness_on_continuous_fire`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_ammo_consumed`: 1
- `proc_events.on_shoot_finish`: 1
- `specific_check_proc_funcs.on_ammo_consumed`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2004))
- `specific_check_proc_funcs.on_shoot_finish`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2015))

### Full buff templates

#### Buff `weapon_trait_bespoke_arc_rifle_p1_toughness_on_continuous_fire`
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

## No Respite

- Item: `content/items/traits/bespoke_arc_rifle_p1/stagger_count_bonus_damage`
- Trait template: `weapon_trait_bespoke_arc_rifle_p1_stagger_count_bonus_damage`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: Up to +14% Damage on Hit (Staggered Enemy), scaling with Stagger.
- Tier 2: Up to +16% Damage on Hit (Staggered Enemy), scaling with Stagger.
- Tier 3: Up to +18% Damage on Hit (Staggered Enemy), scaling with Stagger.
- Tier 4: Up to +20% Damage on Hit (Staggered Enemy), scaling with Stagger.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +14% | +16% | +18% | +20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_arc_rifle_p1_stagger_count_bonus_damage`:

- `conditional_stat_buffs.stagger_count_damage`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.stagger_count_damage`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_arc_rifle_p1_stagger_count_bonus_damage`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.stagger_count_damage` = 0.5
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.stagger_count_damage` | 0.14 | 0.16 | 0.18 | 0.2 |

---

## Overwhelming Fire

- Item: `content/items/traits/bespoke_arc_rifle_p1/power_bonus_on_chained_hits_on_single_target`
- Trait template: `weapon_trait_bespoke_arc_rifle_p1_consecutive_hits_increases_ranged_power` (paired by placeholders and 3 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `triggered by on_hit`, `weapon_trait_target_number_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +1.5% Strength for every 4 Single Target Hits. Lasts 2s and Stacks 5 times.
- Tier 2: +2.5% Strength for every 4 Single Target Hits. Lasts 2s and Stacks 5 times.
- Tier 3: +3% Strength for every 4 Single Target Hits. Lasts 2s and Stacks 5 times.
- Tier 4: +4% Strength for every 4 Single Target Hits. Lasts 2s and Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| hit | 4 | 4 | 4 | 4 |
| power | +1.5% | +2.5% | +3% | +4% |
| stacks | 5 | 5 | 5 | 5 |
| time | 2 | 2 | 2 | 2 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_arc_rifle_p1_consecutive_hits_increases_ranged_power_parent`:

- `check_proc_func`: `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template`: weapon_trait_bespoke_arc_rifle_p1_consecutive_hits_increases_ranged_power_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 0
- `stat_buffs.ranged_power_level_modifier`: 0.015 / 0.025 / 0.03 / 0.04  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_arc_rifle_p1_consecutive_hits_increases_ranged_power_parent`
Template as defined in the game files (before any tier override):

- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template` = weapon_trait_bespoke_arc_rifle_p1_consecutive_hits_increases_ranged_power_child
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
| `stat_buffs.ranged_power_level_modifier` | 0.015 | 0.025 | 0.03 | 0.04 |

Tier overrides that are the same on every tier:

- `child_duration` = 2
- `child_max_stacks` = 5
- `number_of_hits_per_stack` = 4

---

## Roaring Advance

- Item: `content/items/traits/bespoke_arc_rifle_p1/movement_speed_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_arc_rifle_p1_movement_speed_on_continous_fire` (paired by placeholders and 4 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: -10% Movement Speed Reduction for every 5% of magazine spent during continuous fire. Stacks 5 times.
- Tier 2: -15% Movement Speed Reduction for every 5% of magazine spent during continuous fire. Stacks 5 times.
- Tier 3: -20% Movement Speed Reduction for every 5% of magazine spent during continuous fire. Stacks 5 times.
- Tier 4: -25% Movement Speed Reduction for every 5% of magazine spent during continuous fire. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| ammo | 5% | 5% | 5% | 5% |
| movement_speed | -10% | -15% | -20% | -25% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_arc_rifle_p1_movement_speed_on_continous_fire`:

- `conditional_stat_buffs.alternate_fire_movement_speed_reduction_modifier`: 0.5
- `conditional_stat_buffs.weapon_action_movespeed_reduction_multiplier`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.alternate_fire_movement_speed_reduction_modifier`: 0.9 / 0.85 / 0.8 / 0.75  (tier 1 / 2 / 3 / 4)
- `stat_buffs.weapon_action_movespeed_reduction_multiplier`: 0.9 / 0.85 / 0.8 / 0.75  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_arc_rifle_p1_movement_speed_on_continous_fire`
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
| `stat_buffs.alternate_fire_movement_speed_reduction_modifier` | 0.9 | 0.85 | 0.8 | 0.75 |
| `stat_buffs.weapon_action_movespeed_reduction_multiplier` | 0.9 | 0.85 | 0.8 | 0.75 |

---
