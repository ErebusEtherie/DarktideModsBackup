# ogryn_powermaul_slabshield_p1

Kind: melee. Weapons in the game files: `ogryn_powermaul_slabshield_p1_m1`, `ogryn_powermaul_slabshield_p1_m2` (Gromm Mk I Battlemaul & Mk V Slab Shield).

8 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Brutal Momentum

- Item: `content/items/traits/bespoke_ogryn_slabshield_p1/infinite_melee_cleave_on_weakspot_kill`
- Trait template: `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_infinite_melee_cleave_on_weakspot_kill`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: +7.5% Weak Spot Damage. Weakspot Kills also ignore Enemy Hit Mass.
- Tier 2: +10% Weak Spot Damage. Weakspot Kills also ignore Enemy Hit Mass.
- Tier 3: +12.5% Weak Spot Damage. Weakspot Kills also ignore Enemy Hit Mass.
- Tier 4: +15% Weak Spot Damage. Weakspot Kills also ignore Enemy Hit Mass.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| weakspot_damage | +7.5% | +10% | +12.5% | +15% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_infinite_melee_cleave_on_weakspot_kill`:

- `conditional_keywords[1]`: melee_infinite_cleave_on_headshot
- `conditional_stat_buffs.melee_weakspot_damage`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.melee_weakspot_damage`: 0.075 / 0.1 / 0.125 / 0.15  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_infinite_melee_cleave_on_weakspot_kill`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_keywords[1]` = melee_infinite_cleave_on_headshot
- `conditional_stat_buffs.melee_weakspot_damage` = 0.5
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_weakspot_damage` | 0.075 | 0.1 | 0.125 | 0.15 |

---

## Confident Strike

- Item: `content/items/traits/bespoke_ogryn_slabshield_p1/toughness_recovery_on_chained_attacks`
- Trait template: `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_toughness_recovery_on_chained_attacks`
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

Buff `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_toughness_recovery_on_chained_attacks`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_sweep_finish`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_toughness_recovery_on_chained_attacks`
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

## Last Guard

- Item: `content/items/traits/bespoke_ogryn_slabshield_p1/block_break_pushes`
- Trait template: `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_block_break_pushes`
- Mechanism: `proc_buff`, `triggered by on_block`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Block Breaks push Enemies, 18s cooldown. -15% Block Cost.
- Tier 2: Block Breaks push Enemies, 15s cooldown. -20% Block Cost.
- Tier 3: Block Breaks push Enemies, 12s cooldown. -25% Block Cost.
- Tier 4: Block Breaks push Enemies, 9s cooldown. -30% Block Cost.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| block_cost | -15% | -20% | -25% | -30% |
| cooldown | 18 | 15 | 12 | 9 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_block_break_pushes`:

- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_ogryn_powermaul_slabshield_p1_buff_templates-109))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 18 / 15 / 12 / 9  (tier 1 / 2 / 3 / 4)
- `proc_events.on_block`: 1
- `stat_buffs.block_cost_multiplier`: 0.85 / 0.8 / 0.75 / 0.7  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_block_break_pushes`
Template as defined in the game files (before any tier override):

- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_powermaul_slabshield_p1_buff_templates-109))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration` = 18
- `predicted` = false
- `proc_events.on_block` = 1
- `proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_powermaul_slabshield_p1_buff_templates-112))
- `push_settings.power_level` = `power_level_settings.default_power_level`
- `push_settings.push_radius` = 5
- `start_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_powermaul_slabshield_p1_buff_templates-100))
- `stat_buffs.block_cost_multiplier` = 0.85
- `update_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_powermaul_slabshield_p1_buff_templates-115))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `cooldown_duration` | 18 | 15 | 12 | 9 |
| `stat_buffs.block_cost_multiplier` | 0.85 | 0.8 | 0.75 | 0.7 |

---

## Offensive Defence

- Item: `content/items/traits/bespoke_ogryn_slabshield_p1/block_grants_power_bonus`
- Trait template: `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_block_grants_power_bonus`
- Mechanism: `triggered by on_block`, `triggered by on_sweep_finish`, `weapon_trait_target_number_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Gain a stack for each stamina spent blocking. Your next melee attack gains +4% strength per stack and consumes one stack. Last 3.5s. Stacks 5 times.
- Tier 2: Gain a stack for each stamina spent blocking. Your next melee attack gains +6% strength per stack and consumes one stack. Last 3.5s. Stacks 5 times.
- Tier 3: Gain a stack for each stamina spent blocking. Your next melee attack gains +8% strength per stack and consumes one stack. Last 3.5s. Stacks 5 times.
- Tier 4: Gain a stack for each stamina spent blocking. Your next melee attack gains +10% strength per stack and consumes one stack. Last 3.5s. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| duration | 3.5 | 3.5 | 3.5 | 3.5 |
| power | +4% | +6% | +8% | +10% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_block_grants_power_bonus_parent`:

- `child_buff_template`: weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_block_grants_power_bonus_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_block`: 1
- `proc_events.on_sweep_finish`: 1
- `stacks_to_remove`: 0
- `stat_buffs.melee_power_level_modifier`: 0.04 / 0.06 / 0.08 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_block_grants_power_bonus_parent`
Template as defined in the game files (before any tier override):

- `allow_proc_while_active` = true
- `child_buff_template` = weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_block_grants_power_bonus_child
- `child_duration` = 3.5
- `class_name` = weapon_trait_target_number_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_block` = 1
- `proc_events.on_sweep_finish` = 1
- `specific_proc_func.on_block` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_powermaul_slabshield_p1_buff_templates-41))
- `specific_proc_func.on_sweep_finish` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_powermaul_slabshield_p1_buff_templates-55))
- `stacks_to_remove` = 0
- `start_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_powermaul_slabshield_p1_buff_templates-36))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_power_level_modifier` | 0.04 | 0.06 | 0.08 | 0.1 |

---

## Opportunist

- Item: `content/items/traits/bespoke_ogryn_slabshield_p1/armor_penetration_against_staggered`
- Trait template: `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_rending_vs_staggered` (paired by placeholders and 9 families, because the item list does not name its template: check the numbers in game)
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +10% Melee Rending vs Staggered Enemies.
- Tier 2: +15% Melee Rending vs Staggered Enemies.
- Tier 3: +20% Melee Rending vs Staggered Enemies.
- Tier 4: +25% Melee Rending vs Staggered Enemies.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| rending | +10% | +15% | +20% | +25% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_rending_vs_staggered`:

- `conditional_stat_buffs.melee_rending_vs_staggered_multiplier`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_rending_vs_staggered`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.melee_rending_vs_staggered_multiplier` = 0.1
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `max_stacks` = 1
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.melee_rending_vs_staggered_multiplier` | 0.1 | 0.15 | 0.2 | 0.25 |

---

## Perfect Strike

- Item: `content/items/traits/bespoke_ogryn_slabshield_p1/pass_past_armor_on_crit`
- Trait template: `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_pass_past_armor_on_crit`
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

Buff `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_pass_past_armor_on_crit`:

- `conditional_keywords[1]`: use_reduced_hit_mass
- `conditional_keywords[2]`: ignore_armor_aborts_attack
- `conditional_stat_buffs.melee_critical_strike_damage`: 0.025 / 0.05 / 0.075 / 0.1  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_pass_past_armor_on_crit`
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

- Item: `content/items/traits/bespoke_ogryn_slabshield_p1/staggered_targets_receive_increased_damage_debuff`
- Trait template: `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_staggered_targets_receive_increased_damage_debuff`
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

Buff `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_staggered_targets_receive_increased_damage_debuff`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_staggered_targets_receive_increased_damage_debuff`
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

## Thunderstrike

- Item: `content/items/traits/bespoke_ogryn_slabshield_p1/staggered_targets_receive_increased_stagger_debuff`
- Trait template: `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_staggered_targets_receive_increased_stagger_debuff`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Target receives 1 Stack(s) of +10% Impact if already Staggered. Lasts 5s.
- Tier 2: Target receives 2 Stack(s) of +10% Impact if already Staggered. Lasts 5s.
- Tier 3: Target receives 3 Stack(s) of +10% Impact if already Staggered. Lasts 5s.
- Tier 4: Target receives 4 Stack(s) of +10% Impact if already Staggered. Lasts 5s.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| impact | +10% | +10% | +10% | +10% |
| stacks | 1 | 2 | 3 | 4 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_staggered_targets_receive_increased_stagger_debuff`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_powermaul_slabshield_p1_staggered_targets_receive_increased_stagger_debuff`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.internal_buff_name` = increase_impact_received_while_staggered
- `target_buff_data.max_stacks` = 31
- `target_buff_data.num_stacks_on_proc` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.num_stacks_on_proc` | 1 | 2 | 3 | 4 |

---
