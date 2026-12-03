# galvanic_rifle_p1

Kind: ranged. Weapons in the game files: `galvanic_rifle_p1_m1` (Echios Galvanic Rifle).

10 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Between the Eyes

- Item: `content/items/traits/bespoke_galvanic_rifle_p1/suppression_negation_on_weakspot`
- Trait template: `weapon_trait_bespoke_galvanic_rifle_p1_suppression_negation_on_weakspot`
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

Buff `weapon_trait_bespoke_galvanic_rifle_p1_suppression_negation_on_weakspot`:

- `active_duration`: 2.4 / 2.8 / 3.2 / 3.6  (tier 1 / 2 / 3 / 4)
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_keywords[1]`: suppression_immune

### Full buff templates

#### Buff `weapon_trait_bespoke_galvanic_rifle_p1_suppression_negation_on_weakspot`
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

## Deadly Accurate

- Item: `content/items/traits/bespoke_galvanic_rifle_p1/crit_weakspot_finesse`
- Trait template: `weapon_trait_bespoke_galvanic_rifle_p1_crit_weakspot_finesse`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: +30% Critical Weak Spot Damage.
- Tier 2: +40% Critical Weak Spot Damage.
- Tier 3: +50% Critical Weak Spot Damage.
- Tier 4: +60% Critical Weak Spot Damage.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_weakspot_damage | +30% | +40% | +50% | +60% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_galvanic_rifle_p1_crit_weakspot_finesse`:

- `conditional_stat_buffs.critical_strike_weakspot_damage`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.critical_strike_weakspot_damage`: 0.3 / 0.4 / 0.5 / 0.6  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_galvanic_rifle_p1_crit_weakspot_finesse`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.critical_strike_weakspot_damage` = 0.5
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.critical_strike_weakspot_damage` | 0.3 | 0.4 | 0.5 | 0.6 |

---

## Ghost

- Item: `content/items/traits/bespoke_galvanic_rifle_p1/count_as_dodge_vs_ranged_on_weakspot`
- Trait template: `weapon_trait_bespoke_galvanic_rifle_p1_count_as_dodge_vs_ranged_on_weakspot`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Immune to Ranged Attacks for 0.6s on Weak Spot Hit.
- Tier 2: Immune to Ranged Attacks for 0.8s on Weak Spot Hit.
- Tier 3: Immune to Ranged Attacks for 1s on Weak Spot Hit.
- Tier 4: Immune to Ranged Attacks for 1.20s on Weak Spot Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| time | 0.6 | 0.8 | 1 | 1.20 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_galvanic_rifle_p1_count_as_dodge_vs_ranged_on_weakspot`:

- `active_duration`: 0.6 / 0.8 / 1 / 1.2  (tier 1 / 2 / 3 / 4)
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_keywords[1]`: count_as_dodge_vs_ranged

### Full buff templates

#### Buff `weapon_trait_bespoke_galvanic_rifle_p1_count_as_dodge_vs_ranged_on_weakspot`
Template as defined in the game files (before any tier override):

- `active_duration` = 2
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_keywords[1]` = count_as_dodge_vs_ranged

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `active_duration` | 0.6 | 0.8 | 1 | 1.2 |

---

## Gloryhunter

- Item: `content/items/traits/bespoke_galvanic_rifle_p1/toughness_on_elite_kills`
- Trait template: `weapon_trait_bespoke_galvanic_rifle_p1_toughness_on_elite_kills`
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

Buff `weapon_trait_bespoke_galvanic_rifle_p1_toughness_on_elite_kills`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_galvanic_rifle_p1_toughness_on_elite_kills`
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

- Item: `content/items/traits/bespoke_galvanic_rifle_p1/stacking_crit_chance_on_weakspot`
- Trait template: `weapon_trait_bespoke_galvanic_rifle_p1_stacking_crit_chance_on_weakspot`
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

Buff `weapon_trait_bespoke_galvanic_rifle_p1_stacking_crit_chance_on_weakspot_parent`:

- `add_child_proc_events.on_hit`: 1
- `child_buff_template`: weapon_trait_bespoke_galvanic_rifle_p1_stacking_crit_chance_on_weakspot_child
- `clear_child_stacks_proc_events.on_critical_strike`: true
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_critical_strike`: 1
- `proc_events.on_hit`: 1
- `specific_check_proc_funcs.on_hit`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `stacks_to_remove`: 5
- `stat_buffs.critical_strike_chance`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_galvanic_rifle_p1_stacking_crit_chance_on_weakspot_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_hit` = 1
- `child_buff_template` = weapon_trait_bespoke_galvanic_rifle_p1_stacking_crit_chance_on_weakspot_child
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

## Hot-Shot

- Item: `content/items/traits/bespoke_galvanic_rifle_p1/cleave_on_weakspot_hits`
- Trait template: `weapon_trait_bespoke_galvanic_rifle_p1_target_hit_mass_reduction_on_weakspot_hits` (paired by placeholders and 3 families, because the item list does not name its template: check the numbers in game)
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: Weak Spot Hits gain 20% Cleave.
- Tier 2: Weak Spot Hits gain 25% Cleave.
- Tier 3: Weak Spot Hits gain 30% Cleave.
- Tier 4: Weak Spot Hits gain 35% Cleave.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| hit_mass_reduction | 20% | 25% | 30% | 35% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_galvanic_rifle_p1_target_hit_mass_reduction_on_weakspot_hits`:

- `conditional_stat_buffs.consumed_hit_mass_modifier_on_weakspot_hit`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.consumed_hit_mass_modifier_on_weakspot_hit`: 0.8 / 0.75 / 0.7 / 0.65  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_galvanic_rifle_p1_target_hit_mass_reduction_on_weakspot_hits`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.consumed_hit_mass_modifier_on_weakspot_hit` = 0.5
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.consumed_hit_mass_modifier_on_weakspot_hit` | 0.8 | 0.75 | 0.7 | 0.65 |

---

## Man-Stopper

- Item: `content/items/traits/bespoke_galvanic_rifle_p1/cleave_on_crit`
- Trait template: `weapon_trait_bespoke_galvanic_rifle_p1_cleave_on_crit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Increased Cleave on Critical Hit and gain +10% Ranged Attack Stagger.
- Tier 2: Increased Cleave on Critical Hit and gain +15% Ranged Attack Stagger.
- Tier 3: Increased Cleave on Critical Hit and gain +20% Ranged Attack Stagger.
- Tier 4: Increased Cleave on Critical Hit and gain +25% Ranged Attack Stagger.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| stagger | +10% | +15% | +20% | +25% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_galvanic_rifle_p1_cleave_on_crit`:

- `conditional_keywords[1]`: critical_hit_infinite_cleave
- `conditional_keywords_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.ranged_impact_modifier`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_galvanic_rifle_p1_cleave_on_crit`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_keywords[1]` = critical_hit_infinite_cleave
- `conditional_keywords_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.ranged_impact_modifier` = 0.05
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `max_stacks` = 1
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.ranged_impact_modifier` | 0.1 | 0.15 | 0.2 | 0.25 |

---

## Opening Salvo

- Item: `content/items/traits/bespoke_galvanic_rifle_p1/power_bonus_on_first_shot`
- Trait template: `weapon_trait_bespoke_galvanic_rifle_p1_power_bonus_on_first_shot`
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

Buff `weapon_trait_bespoke_galvanic_rifle_p1_power_bonus_on_first_shot`:

- `conditional_stat_buffs.ranged_power_level_modifier`: 0.02
- `conditional_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1669))
- `stat_buffs.ranged_power_level_modifier`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_galvanic_rifle_p1_power_bonus_on_first_shot`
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

## Pinpointing target

- Item: `content/items/traits/bespoke_galvanic_rifle_p1/power_bonus_based_on_charge_time_ranged`
- Trait template: `weapon_trait_bespoke_galvanic_rifle_p1_increases_power_while_aiming` (paired by placeholders and 2 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_shoot`, `triggered by on_shoot_start`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +1% Strength every 0.4 seconds while aiming, stacking 5 times. Discharges all stacks upon firing.
- Tier 2: +1.5% Strength every 0.4 seconds while aiming, stacking 5 times. Discharges all stacks upon firing.
- Tier 3: +2% Strength every 0.4 seconds while aiming, stacking 5 times. Discharges all stacks upon firing.
- Tier 4: +2.5% Strength every 0.4 seconds while aiming, stacking 5 times. Discharges all stacks upon firing.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +1% | +1.5% | +2% | +2.5% |
| stacks | 5 | 5 | 5 | 5 |
| time | 0.4 | 0.4 | 0.4 | 0.4 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_galvanic_rifle_p1_increases_power_while_aiming`:

- `lerped_stat_buffs.power_level_modifier.max`: 0.05 / 0.075 / 0.1 / 0.125  (tier 1 / 2 / 3 / 4)
- `lerped_stat_buffs.power_level_modifier.min`: 0
- `max_stacks`: 1
- `proc_events.on_shoot`: 1
- `proc_events.on_shoot_start`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_galvanic_rifle_p1_increases_power_while_aiming`
Template as defined in the game files (before any tier override):

- `check_active_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2721))
- `class_name` = proc_buff
- `duration_per_step` = 1
- `lerp_t_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2704))
- `lerped_stat_buffs.power_level_modifier.max` = 1
- `lerped_stat_buffs.power_level_modifier.min` = 0
- `max_stacks` = 1
- `max_stacks_cap` = 1
- `num_steps_for_max_stat` = 10
- `predicted` = false
- `proc_events.on_shoot` = 1
- `proc_events.on_shoot_start` = 1
- `specific_proc_func.on_shoot` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2716))
- `specific_proc_func.on_shoot_start` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2712))
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2688))
- `update_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2727))
- `visual_stack_count` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2724))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `lerped_stat_buffs.power_level_modifier.max` | 0.05 | 0.075 | 0.1 | 0.125 |

Tier overrides that are the same on every tier:

- `duration_per_step` = 0.4
- `lerped_stat_buffs.power_level_modifier.min` = 0
- `num_steps_for_max_stat` = 5

---

## Trickshooter

- Item: `content/items/traits/bespoke_galvanic_rifle_p1/power_bonus_on_chained_weakspot_hits`
- Trait template: `weapon_trait_bespoke_galvanic_rifle_p1_chained_weakspot_hits_increases_power` (paired by a name alias, because the item list does not name its template: check the numbers in game)
- Mechanism: `adds a child stack on on_shoot`, `triggered by on_shoot`, `weapon_trait_activated_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +4.5% Strength on Chained Weak Spot Hit (Any Target). Stacks 5 times. 
- Tier 2: +5% Strength on Chained Weak Spot Hit (Any Target). Stacks 5 times. 
- Tier 3: +5.5% Strength on Chained Weak Spot Hit (Any Target). Stacks 5 times. 
- Tier 4: +6% Strength on Chained Weak Spot Hit (Any Target). Stacks 5 times. 

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +4.5% | +5% | +5.5% | +6% |
| stacks | 5 | 5 | 5 | 5 |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_galvanic_rifle_p1_chained_weakspot_hits_increases_power_parent`:

- `add_child_proc_events.on_shoot`: 1
- `check_proc_func`: `check_proc_functions.on_weakspot_hit` ([source](functions.md#h-check_proc_functions-on_weakspot_hit))
- `child_buff_template`: weapon_trait_bespoke_galvanic_rifle_p1_chained_weakspot_hits_increases_power_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_shoot`: 1
- `stacks_to_remove`: 5
- `stat_buffs.ranged_power_level_modifier`: 0.045 / 0.05 / 0.055 / 0.06  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_galvanic_rifle_p1_chained_weakspot_hits_increases_power_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_shoot` = function ([source](functions.md#f-base_weapon_trait_buff_templates-181))
- `add_child_proc_events.on_shoot` = 1
- `check_proc_func` = `check_proc_functions.on_weakspot_hit` ([source](functions.md#h-check_proc_functions-on_weakspot_hit))
- `child_buff_template` = weapon_trait_bespoke_galvanic_rifle_p1_chained_weakspot_hits_increases_power_child
- `child_duration` = 1
- `class_name` = weapon_trait_activated_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_shoot` = 1
- `stack_offset` = -1
- `stacks_to_remove` = 5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.ranged_power_level_modifier` | 0.045 | 0.05 | 0.055 | 0.06 |

Tier overrides that are the same on every tier:

- `child_duration` = 3.5
- `max_stacks` = 5

---
