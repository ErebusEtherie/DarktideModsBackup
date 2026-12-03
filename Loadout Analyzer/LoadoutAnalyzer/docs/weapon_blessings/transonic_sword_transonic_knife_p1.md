# transonic_sword_transonic_knife_p1

Kind: melee. Weapons in the game files: `transonic_sword_transonic_knife_p1_m1` (Xiphor Transonic Blades).

9 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Bladed Momentum

- Item: `content/items/traits/bespoke_transonic_sword_transonic_knife_p1/stacking_rending_on_cleave`
- Trait template: `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_rending_on_multiple_hits` (paired by placeholders and 2 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `adds a child stack on on_hit`, `triggered by on_hit`, `triggered by on_sweep_finish`, `triggered by on_sweep_start`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Hitting multiple enemies in one sweep gives +4% Melee Rending for 2.5 seconds. Stacks 4 times.
- Tier 2: Hitting multiple enemies in one sweep gives +5% Melee Rending for 3 seconds. Stacks 4 times.
- Tier 3: Hitting multiple enemies in one sweep gives +6% Melee Rending for 3.5 seconds. Stacks 4 times.
- Tier 4: Hitting multiple enemies in one sweep gives +7% Melee Rending for 4 seconds. Stacks 4 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| rending | +4% | +5% | +6% | +7% |
| stacks | 4 | 4 | 4 | 4 |
| time | 2.5 | 3 | 3.5 | 4 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_rending_on_multiple_hits_parent`:

- `add_child_proc_events.on_hit`: 1
- `child_buff_template`: weapon_trait_bespoke_transonic_sword_transonic_knife_p1_rending_on_multiple_hits_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_events.on_sweep_finish`: 1
- `proc_events.on_sweep_start`: 1
- `specific_check_proc_funcs.on_hit`: function ([source](functions.md#f-base_weapon_trait_buff_templates-482))
- `specific_check_proc_funcs.on_sweep_finish`: function ([source](functions.md#f-base_weapon_trait_buff_templates-501))
- `specific_check_proc_funcs.on_sweep_start`: function ([source](functions.md#f-base_weapon_trait_buff_templates-479))
- `stacks_to_remove`: 5
- `stat_buffs.melee_rending_multiplier`: 0.04 / 0.05 / 0.06 / 0.07  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_rending_on_multiple_hits_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_hit` = 1
- `allow_proc_while_active` = true
- `buff_data.required_num_hits` = 2
- `child_buff_template` = weapon_trait_bespoke_transonic_sword_transonic_knife_p1_rending_on_multiple_hits_child
- `child_duration` = 2.5
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_events.on_sweep_finish` = 1
- `proc_events.on_sweep_start` = 1
- `specific_check_proc_funcs.on_hit` = function ([source](functions.md#f-base_weapon_trait_buff_templates-482))
- `specific_check_proc_funcs.on_sweep_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-501))
- `specific_check_proc_funcs.on_sweep_start` = function ([source](functions.md#f-base_weapon_trait_buff_templates-479))
- `stacks_to_remove` = 5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `child_duration` | 2.5 | 3 | 3.5 | 4 |
| `stat_buffs.melee_rending_multiplier` | 0.04 | 0.05 | 0.06 | 0.07 |

Tier overrides that are the same on every tier:

- `buff_data.required_num_hits` = 2

---

## Deadly Frequencies

- Item: `content/items/traits/bespoke_transonic_sword_transonic_knife_p1/increased_power_on_weapon_special_follow_up_hits`
- Trait template: `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_increased_power_on_weapon_special_follow_up_hits`
- Mechanism: `proc_buff`, `triggered by on_hit`, `triggered by on_sweep_finish`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: After hitting an enemy with your Weapon Special attack, your next melee attacks will have +15% increased Melee Strength.
- Tier 2: After hitting an enemy with your Weapon Special attack, your next melee attacks will have +20% increased Melee Strength.
- Tier 3: After hitting an enemy with your Weapon Special attack, your next melee attacks will have +25% increased Melee Strength.
- Tier 4: After hitting an enemy with your Weapon Special attack, your next melee attacks will have +30% increased Melee Strength.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power | +15% | +20% | +25% | +30% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_increased_power_on_weapon_special_follow_up_hits`:

- `conditional_stat_buffs.melee_power_level_modifier`: 0.1
- `conditional_stat_buffs_func`: function ([source](functions.md#f-weapon_traits_bespoke_transonic_sword_transonic_knife_p1_buff_templates-65))
- `proc_events.on_hit`: 1
- `proc_events.on_sweep_finish`: 1
- `stat_buffs.melee_power_level_modifier`: 0.15 / 0.2 / 0.25 / 0.3  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_increased_power_on_weapon_special_follow_up_hits`
Template as defined in the game files (before any tier override):

- `check_active_func` = function ([source](functions.md#f-weapon_traits_bespoke_transonic_sword_transonic_knife_p1_buff_templates-89))
- `class_name` = proc_buff
- `conditional_stat_buffs.melee_power_level_modifier` = 0.1
- `conditional_stat_buffs_func` = function ([source](functions.md#f-weapon_traits_bespoke_transonic_sword_transonic_knife_p1_buff_templates-65))
- `force_predicted_proc` = true
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_events.on_sweep_finish` = 1
- `specific_proc_func.on_hit` = function ([source](functions.md#f-weapon_traits_bespoke_transonic_sword_transonic_knife_p1_buff_templates-69))
- `specific_proc_func.on_sweep_finish` = function ([source](functions.md#f-weapon_traits_bespoke_transonic_sword_transonic_knife_p1_buff_templates-79))
- `visual_stack_count` = function ([source](functions.md#f-weapon_traits_bespoke_transonic_sword_transonic_knife_p1_buff_templates-92))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_power_level_modifier` | 0.15 | 0.2 | 0.25 | 0.3 |

---

## Perfect Strike

- Item: `content/items/traits/bespoke_transonic_sword_transonic_knife_p1/pass_past_armor_on_crit`
- Trait template: `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_pass_past_armor_on_crit`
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

Buff `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_pass_past_armor_on_crit`:

- `conditional_keywords[1]`: use_reduced_hit_mass
- `conditional_keywords[2]`: ignore_armor_aborts_attack
- `conditional_stat_buffs.melee_critical_strike_damage`: 0.025 / 0.05 / 0.075 / 0.1  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))

### Full buff templates

#### Buff `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_pass_past_armor_on_crit`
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

## Precognition

- Item: `content/items/traits/bespoke_transonic_sword_transonic_knife_p1/dodge_grants_finesse_damage`
- Trait template: `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_dodge_grants_finesse_bonus` (paired by placeholders and 6 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_successful_dodge`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +30% Finesse Damage for 2s on successful Dodge.
- Tier 2: +35% Finesse Damage for 2s on successful Dodge.
- Tier 3: +40% Finesse Damage for 2s on successful Dodge.
- Tier 4: +45% Finesse Damage for 2s on successful Dodge.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +30% | +35% | +40% | +45% |
| time | 2 | 2 | 2 | 2 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_dodge_grants_finesse_bonus`:

- `active_duration`: 2
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_successful_dodge`: 1
- `proc_stat_buffs.finesse_modifier_bonus`: 0.3 / 0.35 / 0.4 / 0.45  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_dodge_grants_finesse_bonus`
Template as defined in the game files (before any tier override):

- `active_duration` = 5
- `allow_proc_while_active` = true
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_successful_dodge` = 1
- `proc_stat_buffs.finesse_modifier_bonus` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.finesse_modifier_bonus` | 0.3 | 0.35 | 0.4 | 0.45 |

Tier overrides that are the same on every tier:

- `active_duration` = 2

---

## Rampage

- Item: `content/items/traits/bespoke_transonic_sword_transonic_knife_p1/increased_melee_damage_on_multiple_hits`
- Trait template: `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_increased_melee_damage_on_multiple_hits`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Hitting at least 3 enemies with an attack, increases your damage by 9% for 3.5 seconds.
- Tier 2: Hitting at least 3 enemies with an attack, increases your damage by 12% for 3.5 seconds.
- Tier 3: Hitting at least 3 enemies with an attack, increases your damage by 15% for 3.5 seconds.
- Tier 4: Hitting at least 3 enemies with an attack, increases your damage by 18% for 3.5 seconds.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | 9% | 12% | 15% | 18% |
| multiple_hit | 3 | 3 | 3 | 3 |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_increased_melee_damage_on_multiple_hits`:

- `active_duration`: 3.5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.melee_power_level_modifier`: 0.5
- `stat_buffs.melee_power_level_modifier`: 0.09 / 0.12 / 0.15 / 0.18  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_increased_melee_damage_on_multiple_hits`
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
| `stat_buffs.melee_power_level_modifier` | 0.09 | 0.12 | 0.15 | 0.18 |

Tier overrides that are the same on every tier:

- `active_duration` = 3.5

---

## Riposte

- Item: `content/items/traits/bespoke_transonic_sword_transonic_knife_p1/dodge_grants_crit_chance`
- Trait template: `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_dodge_grants_critical_strike_chance` (paired by placeholders and 6 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_successful_dodge`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +10% Critical Chance for 4s on successful Dodge.
- Tier 2: +12% Critical Chance for 4s on successful Dodge.
- Tier 3: +14% Critical Chance for 4s on successful Dodge.
- Tier 4: +16% Critical Chance for 4s on successful Dodge.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +10% | +12% | +14% | +16% |
| time | 4 | 4 | 4 | 4 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_dodge_grants_critical_strike_chance`:

- `active_duration`: 4
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_successful_dodge`: 1
- `proc_stat_buffs.critical_strike_chance`: 0.1 / 0.12 / 0.14 / 0.16  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_dodge_grants_critical_strike_chance`
Template as defined in the game files (before any tier override):

- `active_duration` = 4
- `allow_proc_while_active` = true
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_successful_dodge` = 1
- `proc_stat_buffs.critical_strike_chance` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.critical_strike_chance` | 0.1 | 0.12 | 0.14 | 0.16 |

---

## Savage Sweep

- Item: `content/items/traits/bespoke_transonic_sword_transonic_knife_p1/increased_attack_cleave_on_multiple_hits`
- Trait template: `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_increased_attack_cleave_on_multiple_hits`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Hitting at least 3 enemies with an attack, increases your cleave by +120% for 3 seconds.
- Tier 2: Hitting at least 3 enemies with an attack, increases your cleave by +130% for 3 seconds.
- Tier 3: Hitting at least 3 enemies with an attack, increases your cleave by +140% for 3 seconds.
- Tier 4: Hitting at least 3 enemies with an attack, increases your cleave by +150% for 3 seconds.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| cleave | +120% | +130% | +140% | +150% |
| multiple_hit | 3 | 3 | 3 | 3 |
| time | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_increased_attack_cleave_on_multiple_hits`:

- `active_duration`: 3
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.max_hit_mass_attack_modifier`: 0.5
- `stat_buffs.max_hit_mass_attack_modifier`: 1.2 / 1.3 / 1.4 / 1.5  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_increased_attack_cleave_on_multiple_hits`
Template as defined in the game files (before any tier override):

- `active_duration` = 3
- `allow_proc_while_active` = true
- `buff_data.required_num_hits` = 3
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_stat_buffs.max_hit_mass_attack_modifier` = 0.5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.max_hit_mass_attack_modifier` | 1.2 | 1.3 | 1.4 | 1.5 |

---

## Shred

- Item: `content/items/traits/bespoke_transonic_sword_transonic_knife_p1/chained_hits_increases_crit_chance`
- Trait template: `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_chained_hits_increases_crit_chance`
- Mechanism: `adds a child stack on on_sweep_finish`, `triggered by on_sweep_finish`, `weapon_trait_activated_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +2.5% Bonus Critical Chance on Chained Hit. Stacks 5 times.
- Tier 2: +3% Bonus Critical Chance on Chained Hit. Stacks 5 times.
- Tier 3: +3.5% Bonus Critical Chance on Chained Hit. Stacks 5 times.
- Tier 4: +4% Bonus Critical Chance on Chained Hit. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +2.5% | +3% | +3.5% | +4% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_chained_hits_increases_crit_chance_parent`:

- `add_child_proc_events.on_sweep_finish`: 1
- `child_buff_template`: weapon_trait_bespoke_transonic_sword_transonic_knife_p1_chained_hits_increases_crit_chance_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_sweep_finish`: 1
- `stacks_to_remove`: 5
- `stat_buffs.critical_strike_chance`: 0.025 / 0.03 / 0.035 / 0.04  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_chained_hits_increases_crit_chance_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_sweep_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-113))
- `add_child_proc_events.on_sweep_finish` = 1
- `child_buff_template` = weapon_trait_bespoke_transonic_sword_transonic_knife_p1_chained_hits_increases_crit_chance_child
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

## Superiority

- Item: `content/items/traits/bespoke_transonic_sword_transonic_knife_p1/elite_kills_grants_stackable_power`
- Trait template: `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_elite_kills_grants_stackable_melee_power` (paired by placeholders and 2 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +4% Melee Strength for 5s on Elite or Specialist Kill. Stacks 3 times, deteriorating one at a time.
- Tier 2: +6% Melee Strength for 5s on Elite or Specialist Kill. Stacks 3 times, deteriorating one at a time.
- Tier 3: +8% Melee Strength for 5s on Elite or Specialist Kill. Stacks 3 times, deteriorating one at a time.
- Tier 4: +10% Melee Strength for 5s on Elite or Specialist Kill. Stacks 3 times, deteriorating one at a time.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | 4% | 6% | 8% | 10% |
| stacks | 3 | 3 | 3 | 3 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_elite_kills_grants_stackable_melee_power_parent`:

- `add_child_proc_events.on_kill`: 1
- `child_buff_template`: weapon_trait_bespoke_transonic_sword_transonic_knife_p1_elite_kills_grants_stackable_melee_power_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `specific_check_proc_funcs.on_kill`: `check_proc_functions.on_elite_or_special_kill` ([source](functions.md#h-check_proc_functions-on_elite_or_special_kill))
- `stacks_to_remove`: 1
- `stat_buffs.melee_power_level_modifier`: 0.04 / 0.06 / 0.08 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_transonic_sword_transonic_knife_p1_elite_kills_grants_stackable_melee_power_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `child_buff_template` = weapon_trait_bespoke_transonic_sword_transonic_knife_p1_elite_kills_grants_stackable_melee_power_child
- `child_duration` = 5
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_kill` = 1
- `specific_check_proc_funcs.on_kill` = `check_proc_functions.on_elite_or_special_kill` ([source](functions.md#h-check_proc_functions-on_elite_or_special_kill))
- `stacks_to_remove` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_power_level_modifier` | 0.04 | 0.06 | 0.08 | 0.1 |

---
