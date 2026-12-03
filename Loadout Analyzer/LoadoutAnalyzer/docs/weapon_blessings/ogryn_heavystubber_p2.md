# ogryn_heavystubber_p2

Kind: ranged. Weapons in the game files: `ogryn_heavystubber_p2_m1`, `ogryn_heavystubber_p2_m2` (Wide-Bore Branx Pattern Heavy Stubber), `ogryn_heavystubber_p2_m3`.

20 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## (no in-game name) ammo_from_reserve_on_crit

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_ammo_from_reserve_on_crit`
- Mechanism: `proc_buff`, `triggered by on_critical_strike`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| bullet_amount | 1 | 1 | 1 | 1 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_ammo_from_reserve_on_crit`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_critical_strike`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_ammo_from_reserve_on_crit`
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

## (no in-game name) increase_close_damage_on_close_kill

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_increase_close_damage_on_close_kill`
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| close_damage | +7% | +8% | +9% | +10% |
| stacks | 5 | 5 | 5 | 5 |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_increase_close_damage_on_close_kill_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_ogryn_heavystubber_p2_increase_close_damage_on_close_kill_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 5
- `stat_buffs.damage_near`: 0.07 / 0.08 / 0.09 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_increase_close_damage_on_close_kill_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_ogryn_heavystubber_p2_increase_close_damage_on_close_kill_child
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

## (no in-game name) increase_power_on_close_kill

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_increase_power_on_close_kill`
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +5% | +5.5% | +6% | +6.5% |
| stacks | 5 | 5 | 5 | 5 |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_increase_power_on_close_kill_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_ogryn_heavystubber_p2_increase_power_on_close_kill_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 5
- `stat_buffs.power_level_modifier`: 0.05 / 0.055 / 0.06 / 0.065  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_increase_power_on_close_kill_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_ogryn_heavystubber_p2_increase_power_on_close_kill_child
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

## (no in-game name) increased_suppression_on_continuous_fire

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_increased_suppression_on_continuous_fire`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| ammo | 2.5% | 2.5% | 2.5% | 2.5% |
| damage_vs_suppressed | +4% | +5% | +6% | +7% |
| stacks | 5 | 5 | 5 | 5 |
| suppression | +12.5% | +15% | +17.5% | +20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_increased_suppression_on_continuous_fire`:

- `conditional_stat_buffs.damage_vs_suppressed`: 0.06
- `conditional_stat_buffs.suppression_dealt`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.damage_vs_suppressed`: 0.04 / 0.05 / 0.06 / 0.07  (tier 1 / 2 / 3 / 4)
- `stat_buffs.suppression_dealt`: 0.125 / 0.15 / 0.175 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_increased_suppression_on_continuous_fire`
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

## (no in-game name) movement_speed_on_continous_fire

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_movement_speed_on_continous_fire`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| ammo | 5% | 5% | 5% | 5% |
| movement_speed | -7% | -8% | -9% | -10% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_movement_speed_on_continous_fire`:

- `conditional_stat_buffs.alternate_fire_movement_speed_reduction_modifier`: 0.5
- `conditional_stat_buffs.weapon_action_movespeed_reduction_multiplier`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.alternate_fire_movement_speed_reduction_modifier`: 0.93 / 0.92 / 0.91 / 0.9  (tier 1 / 2 / 3 / 4)
- `stat_buffs.weapon_action_movespeed_reduction_multiplier`: 0.93 / 0.92 / 0.91 / 0.9  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_movement_speed_on_continous_fire`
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

## (no in-game name) recoil_reduction_and_suppression_increase_on_close_kills

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_recoil_reduction_and_suppression_increase_on_close_kills`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +14% | +16% | +18% | +20% |
| recoil_reduction | -28.00% | -32% | -36% | -40% |
| suppression | +28% | +32% | +36% | +40% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_recoil_reduction_and_suppression_increase_on_close_kills`:

- `active_duration`: 2
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `proc_stat_buffs.damage_vs_suppressed`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)
- `proc_stat_buffs.recoil_modifier`: -0.28 / -0.32 / -0.36 / -0.4  (tier 1 / 2 / 3 / 4)
- `proc_stat_buffs.suppression_dealt`: 0.28 / 0.32 / 0.36 / 0.4  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_recoil_reduction_and_suppression_increase_on_close_kills`
Template as defined in the game files (before any tier override):

- `active_duration` = 2
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_stat_buffs.damage_vs_suppressed` = 0.2
- `proc_stat_buffs.recoil_modifier` = -0.5
- `proc_stat_buffs.suppression_dealt` = 0.5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.damage_vs_suppressed` | 0.14 | 0.16 | 0.18 | 0.2 |
| `proc_stat_buffs.recoil_modifier` | -0.28 | -0.32 | -0.36 | -0.4 |
| `proc_stat_buffs.suppression_dealt` | 0.28 | 0.32 | 0.36 | 0.4 |

---

## (no in-game name) suppression_on_close_kill

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_suppression_on_close_kill`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| range | 5m | 6m | 7m | 8m |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_suppression_on_close_kill`:

- `active_duration`: 1.5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_suppression_on_close_kill`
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

## Between the Eyes

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p2/suppression_negation_on_weakspot`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_suppression_negation_on_weakspot`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Gain Suppression Immunity for 2.40s on Weak Spot Hit.
- Tier 2: Gain Suppression Immunity for 2.80s on Weak Spot Hit.
- Tier 3: Gain Suppression Immunity for 3.2s on Weak Spot Hit.
- Tier 4: Gain Suppression Immunity for 3.6s on Weak Spot Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| time | 2.40 | 2.80 | 3.2 | 3.6 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_suppression_negation_on_weakspot`:

- `active_duration`: 2.4 / 2.8 / 3.2 / 3.6  (tier 1 / 2 / 3 / 4)
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_keywords[1]`: suppression_immune

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_suppression_negation_on_weakspot`
Template as defined in the game files (before any tier override):

- `active_duration` = 1
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1822))
- `proc_keywords[1]` = suppression_immune

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `active_duration` | 2.4 | 2.8 | 3.2 | 3.6 |

---

## Blaze Away

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p2/power_bonus_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_power_bonus_on_continuous_fire`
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

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_power_bonus_on_continuous_fire`:

- `conditional_stat_buffs.power_level_modifier`: 0.02
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.power_level_modifier`: 0.05 / 0.06 / 0.07 / 0.08  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_power_bonus_on_continuous_fire`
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

## Cavalcade

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p2/stacking_crit_bonus_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_stacking_crit_bonus_on_continuous_fire`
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

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_stacking_crit_bonus_on_continuous_fire`:

- `conditional_stat_buffs.critical_strike_chance`: 0.01
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.critical_strike_chance`: 0.035 / 0.04 / 0.045 / 0.05  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_stacking_crit_bonus_on_continuous_fire`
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

## Deadly Accurate

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p2/crit_weakspot_finesse`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_crit_weakspot_finesse`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: +70% Critical Weak Spot Damage.
- Tier 2: +80% Critical Weak Spot Damage.
- Tier 3: +90% Critical Weak Spot Damage.
- Tier 4: +100% Critical Weak Spot Damage.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_weakspot_damage | +70% | +80% | +90% | +100% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_crit_weakspot_finesse`:

- `conditional_stat_buffs.critical_strike_weakspot_damage`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.critical_strike_weakspot_damage`: 0.7 / 0.8 / 0.9 / 1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_crit_weakspot_finesse`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.critical_strike_weakspot_damage` = 0.5
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.critical_strike_weakspot_damage` | 0.7 | 0.8 | 0.9 | 1 |

---

## Gloryhunter

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p2/toughness_on_elite_kills`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_toughness_on_elite_kills`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +10% Toughness on Elite Kill.
- Tier 2: +12% Toughness on Elite Kill.
- Tier 3: +14% Toughness on Elite Kill.
- Tier 4: +16% Toughness on Elite Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| toughness | +10% | +12% | +14% | +16% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_toughness_on_elite_kills`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_toughness_on_elite_kills`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_func` = `shared_buff_functions.regain_toughness_proc_func` ([source](functions.md#h-shared_buff_functions-regain_toughness_proc_func))
- `toughness_fixed_percentage` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `toughness_fixed_percentage` | 0.1 | 0.12 | 0.14 | 0.16 |

---

## Headhunter

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p2/stacking_crit_chance_on_weakspot`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_stacking_crit_chance_on_weakspot`
- Mechanism: `adds a child stack on on_hit`, `triggered by on_critical_strike`, `triggered by on_hit`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +14% Critical Chance on Weak Spot Hit until your next Critical Hit. Stacks 5 times.
- Tier 2: +16% Critical Chance on Weak Spot Hit until your next Critical Hit. Stacks 5 times.
- Tier 3: +18% Critical Chance on Weak Spot Hit until your next Critical Hit. Stacks 5 times.
- Tier 4: +20% Critical Chance on Weak Spot Hit until your next Critical Hit. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +14% | +16% | +18% | +20% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_stacking_crit_chance_on_weakspot_parent`:

- `add_child_proc_events.on_hit`: 1
- `child_buff_template`: weapon_trait_bespoke_ogryn_heavystubber_p2_stacking_crit_chance_on_weakspot_child
- `clear_child_stacks_proc_events.on_critical_strike`: true
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_critical_strike`: 1
- `proc_events.on_hit`: 1
- `specific_check_proc_funcs.on_hit`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `stacks_to_remove`: 5
- `stat_buffs.critical_strike_chance`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_stacking_crit_chance_on_weakspot_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_hit` = 1
- `child_buff_template` = weapon_trait_bespoke_ogryn_heavystubber_p2_stacking_crit_chance_on_weakspot_child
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
| `stat_buffs.critical_strike_chance` | 0.14 | 0.16 | 0.18 | 0.2 |

Tier overrides that are the same on every tier:

- `max_stacks` = 5

---

## Infernus

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p2/burninating_on_crit`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_burninating_on_crit`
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

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_burninating_on_crit`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_burninating_on_crit`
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

## Inspiring Barrage

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p2/toughness_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_toughness_on_continuous_fire`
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

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_toughness_on_continuous_fire`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_ammo_consumed`: 1
- `proc_events.on_shoot_finish`: 1
- `specific_check_proc_funcs.on_ammo_consumed`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2004))
- `specific_check_proc_funcs.on_shoot_finish`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2015))

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_toughness_on_continuous_fire`
Template as defined in the game files (before any tier override):

- `always_show_in_hud` = true
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `continuous_fire_step_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_heavystubber_p2_buff_templates-24))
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

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p2/stagger_count_bonus_damage`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_stagger_count_bonus_damage`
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

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_stagger_count_bonus_damage`:

- `conditional_stat_buffs.stagger_count_damage`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.stagger_count_damage`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_stagger_count_bonus_damage`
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

## Opening Salvo

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p2/power_bonus_on_first_shot`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_power_bonus_on_first_shot`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +14% Strength on Salvo's First shot.
- Tier 2: +16% Strength on Salvo's First shot.
- Tier 3: +18% Strength on Salvo's First shot.
- Tier 4: +20% Strength on Salvo's First shot.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +14% | +16% | +18% | +20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_power_bonus_on_first_shot`:

- `conditional_stat_buffs.ranged_power_level_modifier`: 0.02
- `conditional_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1669))
- `stat_buffs.ranged_power_level_modifier`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_power_bonus_on_first_shot`
Template as defined in the game files (before any tier override):

- `always_show_in_hud` = true
- `class_name` = buff
- `conditional_stat_buffs.ranged_power_level_modifier` = 0.02
- `conditional_stat_buffs_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1669))
- `predicted` = false
- `show_in_hud_if_slot_is_wielded` = true
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1663))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.ranged_power_level_modifier` | 0.14 | 0.16 | 0.18 | 0.2 |

---

## Overwhelming Fire

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p2/power_bonus_on_chained_hits_on_single_target`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_consecutive_hits_increases_ranged_power` (paired by placeholders and 3 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `triggered by on_hit`, `weapon_trait_target_number_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +7% Strength for every 1 Single Target Hits. Lasts 2s and Stacks 5 times.
- Tier 2: +8% Strength for every 1 Single Target Hits. Lasts 2s and Stacks 5 times.
- Tier 3: +9% Strength for every 1 Single Target Hits. Lasts 2s and Stacks 5 times.
- Tier 4: +10% Strength for every 1 Single Target Hits. Lasts 2s and Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| hit | 1 | 1 | 1 | 1 |
| power | +7% | +8% | +9% | +10% |
| stacks | 5 | 5 | 5 | 5 |
| time | 2 | 2 | 2 | 2 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_consecutive_hits_increases_ranged_power_parent`:

- `check_proc_func`: `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template`: weapon_trait_bespoke_ogryn_heavystubber_p2_consecutive_hits_increases_ranged_power_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 0
- `stat_buffs.ranged_power_level_modifier`: 0.07 / 0.08 / 0.09 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_consecutive_hits_increases_ranged_power_parent`
Template as defined in the game files (before any tier override):

- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template` = weapon_trait_bespoke_ogryn_heavystubber_p2_consecutive_hits_increases_ranged_power_child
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
- `number_of_hits_per_stack` = 1

---

## Pinning Fire

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p2/stacking_power_bonus_on_staggering_enemies`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_stacking_power_bonus_on_staggering_enemies`
- Mechanism: `adds a child stack on on_hit`, `triggered by on_hit`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +4.25% Strength for every Enemy you Stagger. Stacks 5 times. 
- Tier 2: +4.5% Strength for every Enemy you Stagger. Stacks 5 times. 
- Tier 3: +4.75% Strength for every Enemy you Stagger. Stacks 5 times. 
- Tier 4: +5% Strength for every Enemy you Stagger. Stacks 5 times. 

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +4.25% | +4.5% | +4.75% | +5% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_stacking_power_bonus_on_staggering_enemies_parent`:

- `add_child_proc_events.on_hit`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_ogryn_heavystubber_p2_stacking_power_bonus_on_staggering_enemies_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 5
- `stat_buffs.power_level_modifier`: 0.0425 / 0.045 / 0.0475 / 0.05  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_stacking_power_bonus_on_staggering_enemies_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_hit` = 1
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_ogryn_heavystubber_p2_stacking_power_bonus_on_staggering_enemies_child
- `child_duration` = 2.5
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `stacks_to_remove` = 5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.0425 | 0.045 | 0.0475 | 0.05 |

Tier overrides that are the same on every tier:

- `max_stacks` = 5

---

## Surgical

- Item: `content/items/traits/bespoke_ogryn_heavystubber_p2/crit_chance_based_on_aim_time`
- Trait template: `weapon_trait_bespoke_ogryn_heavystubber_p2_crit_chance_based_on_aim_time`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +10% Critical Chance for every 0.35 second while aiming. Stacks 10 times. Discharges all stacks upon firing.
- Tier 2: +10% Critical Chance for every 0.3 second while aiming. Stacks 10 times. Discharges all stacks upon firing.
- Tier 3: +10% Critical Chance for every 0.25 second while aiming. Stacks 10 times. Discharges all stacks upon firing.
- Tier 4: +10% Critical Chance for every 0.2 second while aiming. Stacks 10 times. Discharges all stacks upon firing.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +10% | +10% | +10% | +10% |
| stacks | 10 | 10 | 10 | 10 |
| time | 0.35 | 0.3 | 0.25 | 0.2 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_crit_chance_based_on_aim_time`:

- `conditional_stat_buffs.critical_strike_chance`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.critical_strike_chance`: 0.1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_heavystubber_p2_crit_chance_based_on_aim_time`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2792))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.critical_strike_chance` = 0.05
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `duration_per_stack` = 1
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2789))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2782))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `duration_per_stack` | 0.35 | 0.3 | 0.25 | 0.2 |

Tier overrides that are the same on every tier:

- `stat_buffs.critical_strike_chance` = 0.1

---
