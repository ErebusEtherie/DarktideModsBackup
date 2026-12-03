# lasgun_p3

Kind: ranged. Weapons in the game files: `lasgun_p3_m1`, `lasgun_p3_m2`, `lasgun_p3_m3`.

9 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Deathspitter

- Item: `content/items/traits/bespoke_lasgun_p3/increase_power_on_close_kill`
- Trait template: `weapon_trait_bespoke_lasgun_p3_increase_power_on_close_kill`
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

Buff `weapon_trait_bespoke_lasgun_p3_increase_power_on_close_kill_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_lasgun_p3_increase_power_on_close_kill_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 5
- `stat_buffs.power_level_modifier`: 0.05 / 0.055 / 0.06 / 0.065  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p3_increase_power_on_close_kill_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_lasgun_p3_increase_power_on_close_kill_child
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

## Dumdum

- Item: `content/items/traits/bespoke_lasgun_p3/consecutive_hits_increases_close_damage`
- Trait template: `weapon_trait_bespoke_lasgun_p3_consecutive_hits_increases_close_damage`
- Mechanism: `triggered by on_hit`, `weapon_trait_target_number_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +4.5% Close Range damage on Repeated Hit. Stacks 5 times.
- Tier 2: +5% Close Range damage on Repeated Hit. Stacks 5 times.
- Tier 3: +5.5% Close Range damage on Repeated Hit. Stacks 5 times.
- Tier 4: +6% Close Range damage on Repeated Hit. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +4.5% | +5% | +5.5% | +6% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_lasgun_p3_consecutive_hits_increases_close_damage_parent`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_lasgun_p3_consecutive_hits_increases_close_damage_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 0
- `stat_buffs.damage_near`: 0.045 / 0.05 / 0.055 / 0.06  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p3_consecutive_hits_increases_close_damage_parent`
Template as defined in the game files (before any tier override):

- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_lasgun_p3_consecutive_hits_increases_close_damage_child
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
| `stat_buffs.damage_near` | 0.045 | 0.05 | 0.055 | 0.06 |

---

## Headhunter

- Item: `content/items/traits/bespoke_lasgun_p3/stacking_crit_chance_on_weakspot`
- Trait template: `weapon_trait_bespoke_lasgun_p3_stacking_crit_chance_on_weakspot`
- Mechanism: `adds a child stack on on_hit`, `triggered by on_critical_strike`, `triggered by on_hit`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +3.5% Critical Chance on Weak Spot Hit until your next Critical Hit. Stacks 5 times.
- Tier 2: +4% Critical Chance on Weak Spot Hit until your next Critical Hit. Stacks 5 times.
- Tier 3: +4.5% Critical Chance on Weak Spot Hit until your next Critical Hit. Stacks 5 times.
- Tier 4: +5% Critical Chance on Weak Spot Hit until your next Critical Hit. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +3.5% | +4% | +4.5% | +5% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_lasgun_p3_stacking_crit_chance_on_weakspot_parent`:

- `add_child_proc_events.on_hit`: 1
- `child_buff_template`: weapon_trait_bespoke_lasgun_p3_stacking_crit_chance_on_weakspot_child
- `clear_child_stacks_proc_events.on_critical_strike`: true
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_critical_strike`: 1
- `proc_events.on_hit`: 1
- `specific_check_proc_funcs.on_hit`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `stacks_to_remove`: 5
- `stat_buffs.critical_strike_chance`: 0.035 / 0.04 / 0.045 / 0.05  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p3_stacking_crit_chance_on_weakspot_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_hit` = 1
- `child_buff_template` = weapon_trait_bespoke_lasgun_p3_stacking_crit_chance_on_weakspot_child
- `class_name` = weapon_trait_parent_proc_buff
- `clear_child_stacks_proc_events.on_critical_strike` = true
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_critical_strike` = 1
- `proc_events.on_hit` = 1
- `specific_check_proc_funcs.on_hit` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `stacks_to_remove` = 5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.critical_strike_chance` | 0.035 | 0.04 | 0.045 | 0.05 |

Tier overrides that are the same on every tier:

- `max_stacks` = 5

---

## Hit & Run

- Item: `content/items/traits/bespoke_lasgun_p3/count_as_dodge_vs_ranged_on_close_kill`
- Trait template: `weapon_trait_bespoke_lasgun_p3_count_as_dodge_vs_ranged_on_close_kill`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Immune to Ranged Attacks for 0.7s on Close Range Kill.
- Tier 2: Immune to Ranged Attacks for 0.8s on Close Range Kill.
- Tier 3: Immune to Ranged Attacks for 0.9s on Close Range Kill.
- Tier 4: Immune to Ranged Attacks for 1s on Close Range Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| time | 0.7 | 0.8 | 0.9 | 1 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_lasgun_p3_count_as_dodge_vs_ranged_on_close_kill`:

- `active_duration`: 0.7 / 0.8 / 0.9 / 1  (tier 1 / 2 / 3 / 4)
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `proc_events.on_hit`: 1
- `proc_keywords[1]`: count_as_dodge_vs_ranged

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p3_count_as_dodge_vs_ranged_on_close_kill`
Template as defined in the game files (before any tier override):

- `active_duration` = 2
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_keywords[1]` = count_as_dodge_vs_ranged

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `active_duration` | 0.7 | 0.8 | 0.9 | 1 |

---

## Infernus

- Item: `content/items/traits/bespoke_lasgun_p3/burninating_on_crit`
- Trait template: `weapon_trait_bespoke_lasgun_p3_burninating_on_crit`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: 1 Burn Stack(s) on Critical Hit to a maximum of 3 Stack(s).
- Tier 2: 2 Burn Stack(s) on Critical Hit to a maximum of 6 Stack(s).
- Tier 3: 3 Burn Stack(s) on Critical Hit to a maximum of 9 Stack(s).
- Tier 4: 4 Burn Stack(s) on Critical Hit to a maximum of 12 Stack(s).

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| max_stacks | 3 | 6 | 9 | 12 |
| stacks | 1 | 2 | 3 | 4 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_lasgun_p3_burninating_on_crit`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p3_burninating_on_crit`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.internal_buff_name` = flamer_assault
- `target_buff_data.max_stacks` = 10
- `target_buff_data.num_stacks_on_proc` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.max_stacks` | 3 | 6 | 9 | 12 |
| `target_buff_data.num_stacks_on_proc` | 1 | 2 | 3 | 4 |

---

## Punishing Salvo

- Item: `content/items/traits/bespoke_lasgun_p3/followup_shots_ranged_weakspot_damage`
- Trait template: `weapon_trait_bespoke_lasgun_p3_followup_shots_ranged_weakspot_damage`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +35% Weakspot Damage on Second, Third and Fourth shots in a Salvo.
- Tier 2: +40% Weakspot Damage on Second, Third and Fourth shots in a Salvo.
- Tier 3: +45% Weakspot Damage on Second, Third and Fourth shots in a Salvo.
- Tier 4: +50% Weakspot Damage on Second, Third and Fourth shots in a Salvo.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +35% | +40% | +45% | +50% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_lasgun_p3_followup_shots_ranged_weakspot_damage`:

- `conditional_stat_buffs.ranged_weakspot_damage`: 0.35 / 0.4 / 0.45 / 0.5  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1692))

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p3_followup_shots_ranged_weakspot_damage`
Template as defined in the game files (before any tier override):

- `always_show_in_hud` = true
- `class_name` = buff
- `conditional_stat_buffs.ranged_weakspot_damage` = 0.2
- `conditional_stat_buffs_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1692))
- `predicted` = false
- `show_in_hud_if_slot_is_wielded` = true
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1684))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.ranged_weakspot_damage` | 0.35 | 0.4 | 0.45 | 0.5 |

---

## Speedload

- Item: `content/items/traits/bespoke_lasgun_p3/reload_speed_on_slide`
- Trait template: `weapon_trait_bespoke_lasgun_p3_reload_speed_on_slide`
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +7% Reload Speed for 3 seconds after Close Kill. Stacks 5 times.
- Tier 2: +8% Reload Speed for 3 seconds after Close Kill. Stacks 5 times.
- Tier 3: +9% Reload Speed for 3 seconds after Close Kill. Stacks 5 times.
- Tier 4: +10% Reload Speed for 3 seconds after Close Kill. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| reload_speed | +7% | +8% | +9% | +10% |
| stacks | 5 | 5 | 5 | 5 |
| time | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_lasgun_p3_reload_speed_on_slide_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_lasgun_p3_reload_speed_on_slide_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 5
- `stat_buffs.reload_speed`: 0.07 / 0.08 / 0.09 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p3_reload_speed_on_slide_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_lasgun_p3_reload_speed_on_slide_child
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
| `stat_buffs.reload_speed` | 0.07 | 0.08 | 0.09 | 0.1 |

Tier overrides that are the same on every tier:

- `child_duration` = 3

---

## Stripped Down

- Item: `content/items/traits/bespoke_lasgun_p3/increased_sprint_speed`
- Trait template: `weapon_trait_bespoke_lasgun_p3_increased_sprint_speed`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Gain Ranged Attack Immunity while sprinting with over 80% Stamina.
- Tier 2: Gain Ranged Attack Immunity while sprinting with over 70% Stamina.
- Tier 3: Gain Ranged Attack Immunity while sprinting with over 60% Stamina.
- Tier 4: Gain Ranged Attack Immunity while sprinting with over 50% Stamina.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| stamina | 80% | 70% | 60% | 50% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_lasgun_p3_increased_sprint_speed`:

- `conditional_keywords[1]`: count_as_dodge_vs_ranged
- `conditional_keywords_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `conditional_stat_buffs_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p3_increased_sprint_speed`
Template as defined in the game files (before any tier override):

- `check_active_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `class_name` = buff
- `conditional_keywords[1]` = count_as_dodge_vs_ranged
- `conditional_keywords_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `conditional_stat_buffs_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_threshold` | 0.8 | 0.7 | 0.6 | 0.5 |

---

## Sustained Fire

- Item: `content/items/traits/bespoke_lasgun_p3/followup_shots_ranged_damage`
- Trait template: `weapon_trait_bespoke_lasgun_p3_followup_shots_ranged_damage`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +14% Damage on Second, Third and Fourth shots in a Salvo.
- Tier 2: +16% Damage on Second, Third and Fourth shots in a Salvo.
- Tier 3: +18% Damage on Second, Third and Fourth shots in a Salvo.
- Tier 4: +20% Damage on Second, Third and Fourth shots in a Salvo.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +14% | +16% | +18% | +20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_lasgun_p3_followup_shots_ranged_damage`:

- `conditional_stat_buffs.ranged_damage`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1692))

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p3_followup_shots_ranged_damage`
Template as defined in the game files (before any tier override):

- `always_show_in_hud` = true
- `class_name` = buff
- `conditional_stat_buffs.ranged_damage` = 0.2
- `conditional_stat_buffs_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1692))
- `predicted` = false
- `show_in_hud_if_slot_is_wielded` = true
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1684))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.ranged_damage` | 0.14 | 0.16 | 0.18 | 0.2 |

---
