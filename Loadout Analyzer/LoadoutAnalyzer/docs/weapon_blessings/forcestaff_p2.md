# forcestaff_p2

Kind: ranged. Weapons in the game files: `forcestaff_p2_m1` (Rifthaven Mk II Purgatus Force Staff).

8 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Blaze Away

- Item: `content/items/traits/bespoke_forcestaff_p2/power_bonus_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_forcestaff_p2_power_bonus_on_continuous_fire`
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

Buff `weapon_trait_bespoke_forcestaff_p2_power_bonus_on_continuous_fire`:

- `conditional_stat_buffs.power_level_modifier`: 0.02
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.power_level_modifier`: 0.05 / 0.06 / 0.07 / 0.08  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcestaff_p2_power_bonus_on_continuous_fire`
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

## Focused Channelling

- Item: `content/items/traits/bespoke_forcestaff_p2/uninterruptable_while_charging`
- Trait template: `weapon_trait_bespoke_forcestaff_p2_uninterruptable_while_charging`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Your Secondary Attack cannot be interrupted and loses 20% of Secondary Attack Movement Speed penalties.
- Tier 2: Your Secondary Attack cannot be interrupted and loses 30% of Secondary Attack Movement Speed penalties.
- Tier 3: Your Secondary Attack cannot be interrupted and loses 40% of Secondary Attack Movement Speed penalties.
- Tier 4: Your Secondary Attack cannot be interrupted and loses 50% of Secondary Attack Movement Speed penalties.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| reduction | 20% | 30% | 40% | 50% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcestaff_p2_uninterruptable_while_charging`:

- `conditional_keywords[1]`: uninterruptible
- `conditional_keywords[2]`: stun_immune
- `conditional_stat_buffs.charge_movement_reduction_multiplier`: 0.8 / 0.7 / 0.6 / 0.5  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2383))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_forcestaff_p2_uninterruptable_while_charging`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_keywords[1]` = uninterruptible
- `conditional_keywords[2]` = stun_immune
- `conditional_stat_buffs.charge_movement_reduction_multiplier` = 0.9
- `conditional_stat_buffs_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2383))
- `max_num_stacks` = 6
- `max_stacks` = 1
- `predicted` = false
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2376))
- `uninterruptable_actions.action_charge_flame` = true

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.charge_movement_reduction_multiplier` | 0.8 | 0.7 | 0.6 | 0.5 |

---

## Penetrating Flame

- Item: `content/items/traits/bespoke_forcestaff_p2/armor_rending_from_dot_burning`
- Trait template: `weapon_trait_bespoke_forcestaff_p2_burned_targets_receive_rending_debuff` (paired by placeholders and 2 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_direct_flamer_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Direct hits apply 1 Stacks of 1% Brittleness for 5s. Stacks 20 times
- Tier 2: Direct hits apply 2 Stacks of 1% Brittleness for 5s. Stacks 20 times
- Tier 3: Direct hits apply 3 Stacks of 1% Brittleness for 5s. Stacks 20 times
- Tier 4: Direct hits apply 4 Stacks of 1% Brittleness for 5s. Stacks 20 times

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| duration | 5 | 5 | 5 | 5 |
| max_stacks | 20 | 20 | 20 | 20 |
| num_stacks | 1 | 2 | 3 | 4 |
| rending_percentage | 1% | 1% | 1% | 1% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcestaff_p2_burned_targets_receive_rending_debuff`:

- `check_proc_func`: `check_proc_functions.attacked_unit_is_minion` ([source](functions.md#h-check_proc_functions-attacked_unit_is_minion))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_direct_flamer_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_forcestaff_p2_burned_targets_receive_rending_debuff`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.attacked_unit_is_minion` ([source](functions.md#h-check_proc_functions-attacked_unit_is_minion))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_direct_flamer_hit` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.internal_buff_name` = rending_burn_debuff
- `target_buff_data.max_stacks` = 31
- `target_buff_data.num_stacks_on_proc` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.num_stacks_on_proc` | 1 | 2 | 3 | 4 |

---

## Run 'n' Gun

- Item: `content/items/traits/bespoke_forcestaff_p2/allow_hipfire_while_sprinting`
- Trait template: `weapon_trait_bespoke_forcestaff_p2_hipfire_while_sprinting` (paired by placeholders and 15 families, because the item list does not name its template: check the numbers in game)
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: You can Hipfire with this weapon while Sprinting. +6% Close Damage while Sprinting. Also reduces weapon spread at all times by -30%.
- Tier 2: You can Hipfire with this weapon while Sprinting. +9% Close Damage while Sprinting. Also reduces weapon spread at all times by -30%.
- Tier 3: You can Hipfire with this weapon while Sprinting. +12% Close Damage while Sprinting. Also reduces weapon spread at all times by -30%.
- Tier 4: You can Hipfire with this weapon while Sprinting. +15% Close Damage while Sprinting. Also reduces weapon spread at all times by -30%.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage_near | +6% | +9% | +12% | +15% |
| weapon_spread | -30% | -30% | -30% | -30% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcestaff_p2_hipfire_while_sprinting`:

- `conditional_keyword_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.damage_near`: 0.06 / 0.09 / 0.12 / 0.15  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `keywords[1]`: allow_hipfire_during_sprint
- `stat_buffs.spread_modifier`: -0.3

### Full buff templates

#### Buff `weapon_trait_bespoke_forcestaff_p2_hipfire_while_sprinting`
Template as defined in the game files (before any tier override):

- `check_active_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `class_name` = buff
- `conditional_keyword_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.damage_near` = 0.1
- `conditional_stat_buffs_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `keywords[1]` = allow_hipfire_during_sprint
- `predicted` = false
- `stat_buffs.spread_modifier` = -0.3

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.damage_near` | 0.06 | 0.09 | 0.12 | 0.15 |

Tier overrides that are the same on every tier:

- `stat_buffs.spread_modifier` = -0.3

---

## Showstopper

- Item: `content/items/traits/bespoke_forcestaff_p2/chance_to_explode_elites_on_kill`
- Trait template: `weapon_trait_bespoke_forcestaff_p2_chance_to_explode_elites_on_kill`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: 14% chance Elite and Special enemies Explode on kill.
- Tier 2: 16% chance Elite and Special enemies Explode on kill.
- Tier 3: 18% chance Elite and Special enemies Explode on kill.
- Tier 4: 20% chance Elite and Special enemies Explode on kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| proc_chance | 14% | 16% | 18% | 20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcestaff_p2_chance_to_explode_elites_on_kill`:

- `check_proc_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2871))
- `proc_events.on_kill`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcestaff_p2_chance_to_explode_elites_on_kill`
Template as defined in the game files (before any tier override):

- `check_proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2871))
- `class_name` = proc_buff
- `predicted` = false
- `proc_data.explosion_template` = `explosion_templates.trait_buff_forcestaff_p2_minion_explosion`
- `proc_data.fire_buff_id` = warp_fire
- `proc_data.validation_keywords[1]` = warpfire_burning
- `proc_events.on_kill` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2908))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_events.on_kill` | 0.14 | 0.16 | 0.18 | 0.2 |

---

## Terrifying Barrage

- Item: `content/items/traits/bespoke_forcestaff_p2/suppression_on_close_kill`
- Trait template: `weapon_trait_bespoke_forcestaff_p2_suppression_on_close_kill`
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

Buff `weapon_trait_bespoke_forcestaff_p2_suppression_on_close_kill`:

- `active_duration`: 1.5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_forcestaff_p2_suppression_on_close_kill`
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

## Warp Flurry

- Item: `content/items/traits/bespoke_forcestaff_p2/faster_charge_on_chained_secondary_attacks`
- Trait template: `weapon_trait_bespoke_forcestaff_p2_faster_charge_on_chained_secondary_attacks`
- Mechanism: `adds a child stack on on_action_start`, `triggered by on_action_start`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: -5.5%  Charge Time on Chained Secondary Attack. Stacks 3 times.
- Tier 2: -6.5%  Charge Time on Chained Secondary Attack. Stacks 3 times.
- Tier 3: -7.5%  Charge Time on Chained Secondary Attack. Stacks 3 times.
- Tier 4: -8.5%  Charge Time on Chained Secondary Attack. Stacks 3 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| charge_time | -5.5% | -6.5% | -7.5% | -8.5% |
| stacks | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcestaff_p2_faster_charge_on_chained_secondary_attacks_parent`:

- `add_child_proc_events.on_action_start`: 1
- `child_buff_template`: weapon_trait_bespoke_forcestaff_p2_faster_charge_on_chained_secondary_attacks_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_action_start`: 1
- `specific_check_proc_funcs.on_action_start`: function ([source](functions.md#f-weapon_traits_bespoke_forcestaff_p2_buff_templates-36))
- `stacks_to_remove`: 3
- `stat_buffs.charge_up_time`: -0.055 / -0.065 / -0.075 / -0.085  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcestaff_p2_faster_charge_on_chained_secondary_attacks_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_action_start` = 1
- `base_child_buff_template` = faster_charge_on_chained_secondary_attacks_child
- `charge_actions.action_charge_explosion` = true
- `charge_actions.action_trigger_explosion` = true
- `child_buff_template` = weapon_trait_bespoke_forcestaff_p2_faster_charge_on_chained_secondary_attacks_child
- `child_duration` = 5
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_action_start` = 1
- `specific_check_proc_funcs.on_action_start` = function ([source](functions.md#f-weapon_traits_bespoke_forcestaff_p2_buff_templates-36))
- `stacks_to_remove` = 3
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2201))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.charge_up_time` | -0.055 | -0.065 | -0.075 | -0.085 |

---

## Warp Nexus

- Item: `content/items/traits/bespoke_forcestaff_p2/increased_crit_chance_scaled_on_peril`
- Trait template: `weapon_trait_bespoke_forcestaff_p2_warp_charge_critical_strike_chance_bonus` (paired by placeholders and 4 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Gain between 3.5% and 14% Critical Chance based on current level of peril.
- Tier 2: Gain between 4% and 16% Critical Chance based on current level of peril.
- Tier 3: Gain between 4.5% and 18% Critical Chance based on current level of peril.
- Tier 4: Gain between 5% and 20% Critical Chance based on current level of peril.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | 3.5% | 4% | 4.5% | 5% |
| crit_chance_max | 14% | 16% | 18% | 20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcestaff_p2_warp_charge_critical_strike_chance_bonus`:

- `conditional_stat_buffs.critical_strike_chance`: 0.02
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.critical_strike_chance`: 0.035 / 0.04 / 0.045 / 0.05  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcestaff_p2_warp_charge_critical_strike_chance_bonus`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2138))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.critical_strike_chance` = 0.02
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2135))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2128))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.critical_strike_chance` | 0.035 | 0.04 | 0.045 | 0.05 |

---
