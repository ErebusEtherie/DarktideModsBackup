# powersword_p2

Kind: melee. Weapons in the game files: `powersword_p2_m1` (Aridin Mk I Power Falchion), `powersword_p2_m2`.

12 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## (no in-game name) chained_hits_increases_crit_chance

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_powersword_p2_chained_hits_increases_crit_chance`
- Mechanism: `adds a child stack on on_sweep_finish`, `triggered by on_sweep_finish`, `weapon_trait_activated_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +2.5% | +3% | +3.5% | +4% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p2_chained_hits_increases_crit_chance_parent`:

- `add_child_proc_events.on_sweep_finish`: 1
- `child_buff_template`: weapon_trait_bespoke_powersword_p2_chained_hits_increases_crit_chance_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_sweep_finish`: 1
- `stacks_to_remove`: 5
- `stat_buffs.critical_strike_chance`: 0.025 / 0.03 / 0.035 / 0.04  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p2_chained_hits_increases_crit_chance_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_sweep_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-113))
- `add_child_proc_events.on_sweep_finish` = 1
- `child_buff_template` = weapon_trait_bespoke_powersword_p2_chained_hits_increases_crit_chance_child
- `child_duration` = 3.5
- `class_name` = weapon_trait_activated_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 5
- `predicted` = false
- `proc_events.on_sweep_finish` = 1
- `reset_update_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-60))
- `stack_offset` = -1
- `stacks_to_remove` = 5
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-52))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.critical_strike_chance` | 0.025 | 0.03 | 0.035 | 0.04 |

---

## (no in-game name) increased_melee_damage_on_multiple_hits

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_powersword_p2_increased_melee_damage_on_multiple_hits`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | 24% | 28% | 32% | 36% |
| multiple_hit | 3 | 3 | 3 | 3 |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p2_increased_melee_damage_on_multiple_hits`:

- `active_duration`: 3.5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.melee_power_level_modifier`: 0.5
- `stat_buffs.melee_power_level_modifier`: 0.24 / 0.28 / 0.32 / 0.36  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p2_increased_melee_damage_on_multiple_hits`
Template as defined in the game files (before any tier override):

- `active_duration` = 3
- `allow_proc_while_active` = true
- `buff_data.required_num_hits` = 3
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_stat_buffs.melee_power_level_modifier` = 0.5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_power_level_modifier` | 0.24 | 0.28 | 0.32 | 0.36 |

Tier overrides that are the same on every tier:

- `active_duration` = 3.5

---

## (no in-game name) infinite_melee_cleave_on_crit

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_powersword_p2_infinite_melee_cleave_on_crit`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| hit_mass | 65% | 70% | 75% | 80% |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p2_infinite_melee_cleave_on_crit`:

- `active_duration`: 5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.max_hit_mass_attack_modifier`: 0.5
- `stat_buffs.max_hit_mass_attack_modifier`: 0.65 / 0.7 / 0.75 / 0.8  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p2_infinite_melee_cleave_on_crit`
Template as defined in the game files (before any tier override):

- `active_duration` = 5
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_stat_buffs.max_hit_mass_attack_modifier` = 0.5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.max_hit_mass_attack_modifier` | 0.65 | 0.7 | 0.75 | 0.8 |

---

## (no in-game name) weapon_trait_bespoke_bespoke_powersword_p2_regain_toughness_on_multiple_hits_by_weapon_special

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_powersword_p2_weapon_trait_bespoke_bespoke_powersword_p2_regain_toughness_on_multiple_hits_by_weapon_special`
- Mechanism: `proc_buff`, `triggered by on_hit`, `triggered by on_sweep_finish`, `triggered by on_sweep_start`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| toughness | 10% | 12% | 14% | 16% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_bespoke_powersword_p2_regain_toughness_on_multiple_hits_by_weapon_special`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_events.on_sweep_finish`: 1
- `proc_events.on_sweep_start`: 1
- `specific_check_proc_funcs.on_hit`: function ([source](functions.md#f-weapon_traits_bespoke_powersword_p2_buff_templates-210))
- `specific_check_proc_funcs.on_sweep_finish`: function ([source](functions.md#f-weapon_traits_bespoke_powersword_p2_buff_templates-229))
- `specific_check_proc_funcs.on_sweep_start`: function ([source](functions.md#f-weapon_traits_bespoke_powersword_p2_buff_templates-207))

### Full buff templates

#### Buff `weapon_trait_bespoke_bespoke_powersword_p2_regain_toughness_on_multiple_hits_by_weapon_special`
Template as defined in the game files (before any tier override):

- `allow_proc_while_active` = true
- `buff_data.required_num_hits` = 3
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_events.on_sweep_finish` = 1
- `proc_events.on_sweep_start` = 1
- `specific_check_proc_funcs.on_hit` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_p2_buff_templates-210))
- `specific_check_proc_funcs.on_sweep_finish` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_p2_buff_templates-229))
- `specific_check_proc_funcs.on_sweep_start` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_p2_buff_templates-207))
- `specific_proc_func.on_hit` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_p2_buff_templates-234))
- `toughness_fixed_percentage` = 0.15

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `toughness_fixed_percentage` | 0.1 | 0.12 | 0.14 | 0.16 |

---

## Counterattack

- Item: `content/items/traits/bespoke_powersword_p2/attack_speed_on_perfect_block`
- Trait template: `weapon_trait_bespoke_powersword_p2_attack_speed_on_perfect_block`
- Mechanism: `proc_buff`, `triggered by on_block`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Gains +6% Attack Speed for 6 seconds on Block.
- Tier 2: Gains +8% Attack Speed for 6 seconds on Block.
- Tier 3: Gains +10% Attack Speed for 6 seconds on Block.
- Tier 4: Gains +12% Attack Speed for 6 seconds on Block.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| attack_speed | +6% | +8% | +10% | +12% |
| duration | 6 | 6 | 6 | 6 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p2_attack_speed_on_perfect_block`:

- `active_duration`: 6
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0
- `proc_events.on_block`: 1
- `proc_stat_buffs.melee_attack_speed`: 0.06 / 0.08 / 0.1 / 0.12  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p2_attack_speed_on_perfect_block`
Template as defined in the game files (before any tier override):

- `active_duration` = 5
- `allow_proc_while_active` = true
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration` = 1
- `predicted` = false
- `proc_events.on_block` = 1
- `proc_stat_buffs.melee_attack_speed` = 1.5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.melee_attack_speed` | 0.06 | 0.08 | 0.1 | 0.12 |

Tier overrides that are the same on every tier:

- `active_duration` = 6
- `cooldown_duration` = 0

---

## Cranial Grounding

- Item: `content/items/traits/bespoke_powersword_p2/chained_weakspot_hits_increase_finesse_and_reduce_overheat`
- Trait template: `weapon_trait_bespoke_powersword_p2_chained_weakspot_hits_increase_finesse_and_reduce_overheat`
- Mechanism: `adds a child stack on on_hit`, `triggered by on_hit`, `weapon_trait_activated_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Reduces Heat buildup by -3% and increases weakspot damage by +1% for 3s on chained weakspot hits. Stacks 5 times.
- Tier 2: Reduces Heat buildup by -4% and increases weakspot damage by +2% for 3s on chained weakspot hits. Stacks 5 times.
- Tier 3: Reduces Heat buildup by -5% and increases weakspot damage by +3% for 3s on chained weakspot hits. Stacks 5 times.
- Tier 4: Reduces Heat buildup by -6% and increases weakspot damage by +4% for 3s on chained weakspot hits. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| buildup_amount | -3% | -4% | -5% | -6% |
| damage | +1% | +2% | +3% | +4% |
| duration | 3 | 3 | 3 | 3 |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p2_chained_weakspot_hits_increase_finesse_and_reduce_overheat_parent`:

- `add_child_proc_events.on_hit`: 1
- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_powersword_p2_buff_templates-167))
- `child_buff_template`: weapon_trait_bespoke_powersword_p2_chained_weakspot_hits_increase_finesse_and_reduce_overheat_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 5
- `stat_buffs.finesse_modifier_bonus`: 0.01 / 0.02 / 0.03 / 0.04  (tier 1 / 2 / 3 / 4)
- `stat_buffs.overheat_amount`: 0.97 / 0.96 / 0.95 / 0.94  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p2_chained_weakspot_hits_increase_finesse_and_reduce_overheat_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_hit` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_p2_buff_templates-163))
- `add_child_proc_events.on_hit` = 1
- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_p2_buff_templates-167))
- `child_buff_template` = weapon_trait_bespoke_powersword_p2_chained_weakspot_hits_increase_finesse_and_reduce_overheat_child
- `child_duration` = 3
- `class_name` = weapon_trait_activated_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_hit` = 1
- `stack_offset` = -1
- `stacks_to_remove` = 5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.finesse_modifier_bonus` | 0.01 | 0.02 | 0.03 | 0.04 |
| `stat_buffs.overheat_amount` | 0.97 | 0.96 | 0.95 | 0.94 |

---

## Decapitator

- Item: `content/items/traits/bespoke_powersword_p2/stacking_rending_on_one_hit_kills`
- Trait template: `weapon_trait_bespoke_powersword_p2_stacking_finesse_on_one_hit_kill` (paired by placeholders and 3 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +10% Finesse for 5s on Enemy One-Shot. Stacks 5 times.
- Tier 2: +12% Finesse for 5s on Enemy One-Shot. Stacks 5 times.
- Tier 3: +14% Finesse for 5s on Enemy One-Shot. Stacks 5 times.
- Tier 4: +16% Finesse for 5s on Enemy One-Shot. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| finesse | +10% | +12% | +14% | +16% |
| stacks | 5 | 5 | 5 | 5 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p2_stacking_finesse_on_one_hit_kill_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_powersword_p2_stacking_finesse_on_one_hit_kill_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 1
- `stat_buffs.melee_finesse_modifier_bonus`: 0.1 / 0.12 / 0.14 / 0.16  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p2_stacking_finesse_on_one_hit_kill_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_powersword_p2_stacking_finesse_on_one_hit_kill_child
- `child_duration` = 5
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_kill` = 1
- `stacks_to_remove` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_finesse_modifier_bonus` | 0.1 | 0.12 | 0.14 | 0.16 |

Tier overrides that are the same on every tier:

- `max_stacks` = 5

---

## Energy Leakage

- Item: `content/items/traits/bespoke_powersword_p2/power_bonus_scaled_on_heat`
- Trait template: `weapon_trait_bespoke_powersword_p2_power_bonus_scaled_on_heat`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Increases Strength up to +7.5%, scaled on Heat.
- Tier 2: Increases Strength up to +10%, scaled on Heat.
- Tier 3: Increases Strength up to +15%, scaled on Heat.
- Tier 4: Increases Strength up to +20%, scaled on Heat.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| amount | +7.5% | +10% | +15% | +20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p2_power_bonus_scaled_on_heat`:

- `conditional_stat_buffs.power_level_modifier`: 0.01
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.power_level_modifier`: 0.015 / 0.02 / 0.03 / 0.04  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p2_power_bonus_scaled_on_heat`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_p2_buff_templates-40))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.power_level_modifier` = 0.01
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_p2_buff_templates-37))
- `predicted` = false
- `stack_offset` = -1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.015 | 0.02 | 0.03 | 0.04 |

---

## Energy Transfer

- Item: `content/items/traits/bespoke_powersword_p2/slower_heat_buildup_on_perfect_block`
- Trait template: `weapon_trait_bespoke_powersword_p2_slower_heat_buildup_on_perfect_block`
- Mechanism: `proc_buff`, `triggered by on_block`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Reduces Heat buildup by -16% and increases Heat dissipation by +3% for 5 seconds on Block.
- Tier 2: Reduces Heat buildup by -18% and increases Heat dissipation by +4% for 5 seconds on Block.
- Tier 3: Reduces Heat buildup by -20% and increases Heat dissipation by +5% for 5 seconds on Block.
- Tier 4: Reduces Heat buildup by -22% and increases Heat dissipation by +6% for 5 seconds on Block.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| heat_dissipation | +3% | +4% | +5% | +6% |
| heat_reduction | -16% | -18% | -20% | -22% |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p2_slower_heat_buildup_on_perfect_block`:

- `active_duration`: 5
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0
- `proc_events.on_block`: 1
- `proc_stat_buffs.overheat_dissipation_multiplier`: 1.03 / 1.04 / 1.05 / 1.06  (tier 1 / 2 / 3 / 4)
- `proc_stat_buffs.overheat_over_time_amount`: 0.84 / 0.82 / 0.8 / 0.78  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p2_slower_heat_buildup_on_perfect_block`
Template as defined in the game files (before any tier override):

- `active_duration` = 5
- `allow_proc_while_active` = true
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration` = 0
- `predicted` = false
- `proc_events.on_block` = 1
- `proc_stat_buffs.overheat_dissipation_multiplier` = 1.5
- `proc_stat_buffs.overheat_over_time_amount` = 0.8

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.overheat_dissipation_multiplier` | 1.03 | 1.04 | 1.05 | 1.06 |
| `proc_stat_buffs.overheat_over_time_amount` | 0.84 | 0.82 | 0.8 | 0.78 |

Tier overrides that are the same on every tier:

- `active_duration` = 5
- `cooldown_duration` = 0

---

## Heatsink

- Item: `content/items/traits/bespoke_powersword_p2/reduce_fixed_overheat_amount`
- Trait template: `weapon_trait_bespoke_powersword_p2_reduce_fixed_overheat_amount_parent` (paired by placeholders and 2 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Weakspot Kills and Critical Strike Kills reduces Heat by +4% over 3s.
- Tier 2: Weakspot Kills and Critical Strike Kills reduces Heat by +6% over 3s.
- Tier 3: Weakspot Kills and Critical Strike Kills reduces Heat by +8% over 3s.
- Tier 4: Weakspot Kills and Critical Strike Kills reduces Heat by +10% over 3s.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| amount | +4% | +6% | +8% | +10% |
| time | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p2_reduce_fixed_overheat_amount_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_powersword_p2_buff_templates-103))
- `child_buff_template`: weapon_trait_bespoke_powersword_p2_reduce_fixed_overheat_amount_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `duration`: 3
- `max_stacks`: 1
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p2_reduce_fixed_overheat_amount_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_p2_buff_templates-103))
- `child_buff_template` = weapon_trait_bespoke_powersword_p2_reduce_fixed_overheat_amount_child
- `child_duration` = 3
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hud_never_show_stacks` = true
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_kill` = 1
- `stack_offset` = -1
- `stacks_to_remove` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `overheat_reduction` | 0.04 | 0.06 | 0.08 | 0.1 |

Tier overrides that are the same on every tier:

- `duration` = 3

---

## Overload

- Item: `content/items/traits/bespoke_powersword_p2/explosion_on_overheat_lockout`
- Trait template: `weapon_trait_bespoke_powersword_p2_explosion_on_overheat_lockout`
- Mechanism: `proc_buff`, `triggered by on_overheat_lockout`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Upon reaching the Lockout state, you cause an Explosion around you and immediately reduce Heat by +10%.
- Tier 2: Upon reaching the Lockout state, you cause an Explosion around you and immediately reduce Heat by +15%.
- Tier 3: Upon reaching the Lockout state, you cause an Explosion around you and immediately reduce Heat by +20%.
- Tier 4: Upon reaching the Lockout state, you cause an Explosion around you and immediately reduce Heat by +25%.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| overheat_reduction | +10% | +15% | +20% | +25% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p2_explosion_on_overheat_lockout`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_overheat_lockout`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p2_explosion_on_overheat_lockout`
Template as defined in the game files (before any tier override):

- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_data.explosion_template` = `explosion_templates.trait_buff_powersword_2h_lockout_proc_explosion_4`
- `proc_events.on_overheat_lockout` = 1
- `proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_p2_buff_templates-292))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `overheat_reduction` | 0.1 | 0.15 | 0.2 | 0.25 |
| `proc_data.explosion_template` | `explosion_templates.trait_buff_powersword_2h_lockout_proc_explosion_1` | `explosion_templates.trait_buff_powersword_2h_lockout_proc_explosion_2` | `explosion_templates.trait_buff_powersword_2h_lockout_proc_explosion_3` | `explosion_templates.trait_buff_powersword_2h_lockout_proc_explosion_4` |

---

## Wrath

- Item: `content/items/traits/bespoke_powersword_p2/chained_hits_increases_cleave`
- Trait template: `weapon_trait_bespoke_powersword_p2_chained_hits_increases_melee_cleave` (paired by placeholders and 10 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `adds a child stack on on_sweep_finish`, `triggered by on_sweep_finish`, `weapon_trait_activated_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: 25% Cleave on Hit. Stacks 5 times.
- Tier 2: 30% Cleave on Hit. Stacks 5 times.
- Tier 3: 35% Cleave on Hit. Stacks 5 times.
- Tier 4: 40% Cleave on Hit. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| cleave | 25% | 30% | 35% | 40% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p2_chained_hits_increases_melee_cleave_parent`:

- `add_child_proc_events.on_sweep_finish`: 1
- `child_buff_template`: weapon_trait_bespoke_powersword_p2_chained_hits_increases_melee_cleave_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_sweep_finish`: 1
- `stacks_to_remove`: 5
- `stat_buffs.max_hit_mass_attack_modifier`: 0.25 / 0.3 / 0.35 / 0.4  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p2_chained_hits_increases_melee_cleave_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_sweep_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-79))
- `add_child_proc_events.on_sweep_finish` = 1
- `child_buff_template` = weapon_trait_bespoke_powersword_p2_chained_hits_increases_melee_cleave_child
- `child_duration` = 3.5
- `class_name` = weapon_trait_activated_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 5
- `predicted` = false
- `proc_events.on_sweep_finish` = 1
- `reset_update_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-60))
- `stack_offset` = -1
- `stacks_to_remove` = 5
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-52))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.max_hit_mass_attack_modifier` | 0.25 | 0.3 | 0.35 | 0.4 |

---
