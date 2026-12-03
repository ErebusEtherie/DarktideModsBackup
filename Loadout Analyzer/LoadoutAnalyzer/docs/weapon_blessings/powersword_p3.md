# powersword_p3

Kind: melee. Weapons in the game files: `powersword_p3_m1`.

8 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Bloodthirsty

- Item: `content/items/traits/bespoke_powersword_p3/guaranteed_melee_crit_on_activated_kill`
- Trait template: `weapon_trait_bespoke_powersword_p3_guaranteed_melee_crit_on_activated_kill`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +10% Critical Chance on your next Melee Attack after Special Attack Kill.
- Tier 2: +20% Critical Chance on your next Melee Attack after Special Attack Kill.
- Tier 3: +30% Critical Chance on your next Melee Attack after Special Attack Kill.
- Tier 4: +40% Critical Chance on your next Melee Attack after Special Attack Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +10% | +20% | +30% | +40% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p3_guaranteed_melee_crit_on_activated_kill`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p3_guaranteed_melee_crit_on_activated_kill`
Template as defined in the game files (before any tier override):

- `buff_data.internal_buff_name` = weapon_trait_bespoke_powersword_p3_guaranteed_melee_crit_on_activated_kill_effect_percentage_capped
- `buff_data.num_stacks_on_proc` = 1
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1093))
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1087))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `buff_data.num_stacks_on_proc` | 2 | 4 | 6 | 8 |

---

## Chained Deathblow

- Item: `content/items/traits/bespoke_powersword_p3/increased_crit_chance_on_weakspot_kill`
- Trait template: `weapon_trait_bespoke_powersword_p3_increased_crit_chance_on_weakspot_kill`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +5% Critical Chance for 3s on Weak Spot Kill.
- Tier 2: +10% Critical Chance for 3s on Weak Spot Kill.
- Tier 3: +15% Critical Chance for 3s on Weak Spot Kill.
- Tier 4: +20% Critical Chance for 3s on Weak Spot Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +5% | +10% | +15% | +20% |
| time | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p3_increased_crit_chance_on_weakspot_kill`:

- `active_duration`: 3
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `proc_stat_buffs.melee_critical_strike_chance`: 0.05 / 0.1 / 0.15 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p3_increased_crit_chance_on_weakspot_kill`
Template as defined in the game files (before any tier override):

- `active_duration` = 3
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_stat_buffs.melee_critical_strike_chance` = 0.1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.melee_critical_strike_chance` | 0.05 | 0.1 | 0.15 | 0.2 |

---

## Decapitator

- Item: `content/items/traits/bespoke_powersword_p3/stacking_rending_on_one_hit_kills`
- Trait template: `weapon_trait_bespoke_powersword_p3_stacking_finesse_on_one_hit_kill` (paired by placeholders and 3 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_powersword_p3_stacking_finesse_on_one_hit_kill_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_powersword_p3_stacking_finesse_on_one_hit_kill_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 1
- `stat_buffs.melee_finesse_modifier_bonus`: 0.1 / 0.12 / 0.14 / 0.16  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p3_stacking_finesse_on_one_hit_kill_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_powersword_p3_stacking_finesse_on_one_hit_kill_child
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

## Devastating Strike

- Item: `content/items/traits/bespoke_powersword_p3/infinite_melee_cleave_on_crit`
- Trait template: `weapon_trait_bespoke_powersword_p3_infinite_melee_cleave_on_crit`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +65% Cleave for 5 seconds on Critical Hit.
- Tier 2: +70% Cleave for 5 seconds on Critical Hit.
- Tier 3: +75% Cleave for 5 seconds on Critical Hit.
- Tier 4: +80% Cleave for 5 seconds on Critical Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| hit_mass | +65% | +70% | +75% | +80% |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p3_infinite_melee_cleave_on_crit`:

- `active_duration`: 5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.max_hit_mass_attack_modifier`: 0.5
- `stat_buffs.max_hit_mass_attack_modifier`: 0.65 / 0.7 / 0.75 / 0.8  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p3_infinite_melee_cleave_on_crit`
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

## Machine Spirit Resurgent

- Item: `content/items/traits/bespoke_powersword_p3/refund_charge_on_weapon_special_weakspot_kill`
- Trait template: `weapon_trait_bespoke_powersword_p3_refund_charge_on_weapon_special_weakspot_kill`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Refund a Special charge on weapon Special weakspot kill. Can occur only every 5.5s.
- Tier 2: Refund a Special charge on weapon Special weakspot kill. Can occur only every 4.5s.
- Tier 3: Refund a Special charge on weapon Special weakspot kill. Can occur only every 3.5s.
- Tier 4: Refund a Special charge on weapon Special weakspot kill. Can occur only every 2.5s.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| time | 5.5 | 4.5 | 3.5 | 2.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p3_refund_charge_on_weapon_special_weakspot_kill`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 5.5 / 4.5 / 3.5 / 2.5  (tier 1 / 2 / 3 / 4)
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p3_refund_charge_on_weapon_special_weakspot_kill`
Template as defined in the game files (before any tier override):

- `allow_proc_while_active` = false
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration` = 5
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_p3_buff_templates-105))
- `start_func` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_p3_buff_templates-98))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `cooldown_duration` | 5.5 | 4.5 | 3.5 | 2.5 |

---

## Sunder

- Item: `content/items/traits/bespoke_powersword_p3/infinite_armor_cleave_on_activated_attacks`
- Trait template: `weapon_trait_bespoke_powersword_p3_pass_past_armor_on_weapon_special` (paired by placeholders and 2 families, because the item list does not name its template: check the numbers in game)
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Increased Cleave and +4% Heavy Melee Attack Damage on Energised Attacks.
- Tier 2: Increased Cleave and +6% Heavy Melee Attack Damage on Energised Attacks.
- Tier 3: Increased Cleave and +8% Heavy Melee Attack Damage on Energised Attacks.
- Tier 4: Increased Cleave and +10% Heavy Melee Attack Damage on Energised Attacks.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| heavy_damage | +4% | +6% | +8% | +10% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p3_pass_past_armor_on_weapon_special`:

- `conditional_keywords[1]`: use_reduced_hit_mass
- `conditional_keywords[2]`: ignore_armor_aborts_attack
- `conditional_stat_buffs.melee_heavy_damage`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `stat_buffs.melee_heavy_damage`: 0.04 / 0.06 / 0.08 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p3_pass_past_armor_on_weapon_special`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_keywords[1]` = use_reduced_hit_mass
- `conditional_keywords[2]` = ignore_armor_aborts_attack
- `conditional_stat_buffs.melee_heavy_damage` = 0.05
- `conditional_stat_buffs_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_heavy_damage` | 0.04 | 0.06 | 0.08 | 0.1 |

---

## Supercharge

- Item: `content/items/traits/bespoke_powersword_p3/armor_rend_on_activated_attacks`
- Trait template: `weapon_trait_bespoke_powersword_p3_targets_receive_rending_debuff_on_weapon_special_attacks` (paired by a name alias, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: 1 stacks of Brittleness on Energised Hit.
- Tier 2: 2 stacks of Brittleness on Energised Hit.
- Tier 3: 3 stacks of Brittleness on Energised Hit.
- Tier 4: 4 stacks of Brittleness on Energised Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| max_stacks | 16 | 16 | 16 | 16 |
| rend | 1 | 2 | 3 | 4 |
| rending | +2.5% | +2.5% | +2.5% | +2.5% |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_p3_targets_receive_rending_debuff_on_weapon_special_attacks`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p3_targets_receive_rending_debuff_on_weapon_special_attacks`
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

## Superiority

- Item: `content/items/traits/bespoke_powersword_p3/elite_kills_grants_stackable_power`
- Trait template: `weapon_trait_bespoke_powersword_p3_elite_kills_grants_stackable_melee_power` (paired by placeholders and 2 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_powersword_p3_elite_kills_grants_stackable_melee_power_parent`:

- `add_child_proc_events.on_kill`: 1
- `child_buff_template`: weapon_trait_bespoke_powersword_p3_elite_kills_grants_stackable_melee_power_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `specific_check_proc_funcs.on_kill`: `check_proc_functions.on_elite_or_special_kill` ([source](functions.md#h-check_proc_functions-on_elite_or_special_kill))
- `stacks_to_remove`: 1
- `stat_buffs.melee_power_level_modifier`: 0.04 / 0.06 / 0.08 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_p3_elite_kills_grants_stackable_melee_power_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `child_buff_template` = weapon_trait_bespoke_powersword_p3_elite_kills_grants_stackable_melee_power_child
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
