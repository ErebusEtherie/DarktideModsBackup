# plasmagun_p1

Kind: ranged. Weapons in the game files: `plasmagun_p1_m1`, `plasmagun_p1_m2`.

10 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Blaze Away

- Item: `content/items/traits/bespoke_plasmagun_p1/power_bonus_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_plasmagun_p1_power_bonus_on_continuous_fire`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +5% Strength for every shot fired during continuous fire. Stacks 5 times.
- Tier 2: +6% Strength for every shot fired during continuous fire. Stacks 5 times.
- Tier 3: +7% Strength for every shot fired during continuous fire. Stacks 5 times.
- Tier 4: +8% Strength for every shot fired during continuous fire. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +5% | +6% | +7% | +8% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_plasmagun_p1_power_bonus_on_continuous_fire`:

- `conditional_stat_buffs.power_level_modifier`: 0.02
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.power_level_modifier`: 0.05 / 0.06 / 0.07 / 0.08  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_plasmagun_p1_power_bonus_on_continuous_fire`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1907))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.power_level_modifier` = 0.02
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1973))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1897))
- `use_combo` = true

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.05 | 0.06 | 0.07 | 0.08 |

---

## Focused Cooling

- Item: `content/items/traits/bespoke_plasmagun_p1/reduced_overheat_on_critical_strike`
- Trait template: `weapon_trait_bespoke_plasmagun_p1_reduced_overheat_on_critical_strike`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: -30% Heat generation on Critical Hit.
- Tier 2: -40% Heat generation on Critical Hit.
- Tier 3: -50% Heat generation on Critical Hit.
- Tier 4: -60% Heat generation on Critical Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| heat_percentage | -30% | -40% | -50% | -60% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_plasmagun_p1_reduced_overheat_on_critical_strike`:

- `conditional_stat_buffs.overheat_immediate_amount_critical_strike`: 0.7 / 0.6 / 0.5 / 0.4  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))

### Full buff templates

#### Buff `weapon_trait_bespoke_plasmagun_p1_reduced_overheat_on_critical_strike`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.overheat_immediate_amount_critical_strike` = 0.5
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.overheat_immediate_amount_critical_strike` | 0.7 | 0.6 | 0.5 | 0.4 |

---

## Gets Hot!

- Item: `content/items/traits/bespoke_plasmagun_p1/crit_chance_scaled_on_heat`
- Trait template: `weapon_trait_bespoke_plasmagun_p1_crit_chance_scaled_on_heat`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Critical hit chance scales by your current heat level up to +5.5%. Also increases critical ranged attacks damage by +4%.
- Tier 2: Critical hit chance scales by your current heat level up to +7%. Also increases critical ranged attacks damage by +6%.
- Tier 3: Critical hit chance scales by your current heat level up to +8.5%. Also increases critical ranged attacks damage by +8%.
- Tier 4: Critical hit chance scales by your current heat level up to +10%. Also increases critical ranged attacks damage by +10%.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +5.5% | +7% | +8.5% | +10% |
| ranged_crit_damage | +4% | +6% | +8% | +10% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_plasmagun_p1_crit_chance_scaled_on_heat`:

- `conditional_stat_buffs.critical_strike_chance`: 0.01
- `conditional_stat_buffs.ranged_critical_strike_damage`: 0.01
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.critical_strike_chance`: 0.055 / 0.07 / 0.085 / 0.1  (tier 1 / 2 / 3 / 4)
- `stat_buffs.ranged_critical_strike_damage`: 0.04 / 0.06 / 0.08 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_plasmagun_p1_crit_chance_scaled_on_heat`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-weapon_traits_bespoke_plasmagun_p1_buff_templates-77))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.critical_strike_chance` = 0.01
- `conditional_stat_buffs.ranged_critical_strike_damage` = 0.01
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-weapon_traits_bespoke_plasmagun_p1_buff_templates-74))
- `predicted` = false
- `stack_offset` = -1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.critical_strike_chance` | 0.055 | 0.07 | 0.085 | 0.1 |
| `stat_buffs.ranged_critical_strike_damage` | 0.04 | 0.06 | 0.08 | 0.1 |

---

## Gloryhunter

- Item: `content/items/traits/bespoke_plasmagun_p1/toughness_on_elite_kills`
- Trait template: `weapon_trait_bespoke_plasmagun_p1_toughness_on_elite_kills`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +17.5% Toughness on Elite Kill.
- Tier 2: +20% Toughness on Elite Kill.
- Tier 3: +22.5% Toughness on Elite Kill.
- Tier 4: +25% Toughness on Elite Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| toughness | +17.5% | +20% | +22.5% | +25% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_plasmagun_p1_toughness_on_elite_kills`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_plasmagun_p1_toughness_on_elite_kills`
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
| `toughness_fixed_percentage` | 0.175 | 0.2 | 0.225 | 0.25 |

---

## Optimised Cooling

- Item: `content/items/traits/bespoke_plasmagun_p1/reduced_overheat_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_plasmagun_p1_reduced_overheat_on_continuous_fire`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Maintaining continuous fire reduces overheat generation by -4%. Stacks up to 5 times.
- Tier 2: Maintaining continuous fire reduces overheat generation by -6%. Stacks up to 5 times.
- Tier 3: Maintaining continuous fire reduces overheat generation by -8%. Stacks up to 5 times.
- Tier 4: Maintaining continuous fire reduces overheat generation by -10%. Stacks up to 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| overheat_reduction | -4% | -6% | -8% | -10% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_plasmagun_p1_reduced_overheat_on_continuous_fire`:

- `conditional_stat_buffs.overheat_amount`: 0.9
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.overheat_amount`: 0.96 / 0.94 / 0.92 / 0.9  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_plasmagun_p1_reduced_overheat_on_continuous_fire`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1907))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.overheat_amount` = 0.9
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1973))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1897))
- `use_combo` = true

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.overheat_amount` | 0.96 | 0.94 | 0.92 | 0.9 |

---

## Power Blast

- Item: `content/items/traits/bespoke_plasmagun_p1/crit_chance_bonus_based_on_charge_time`
- Trait template: `weapon_trait_bespoke_plasmagun_p1_charge_level_increases_critical_strike_chance` (paired by placeholders and 1 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Gain between 2% and 10% Crit Chance based on charge level when firing.
- Tier 2: Gain between 3% and 15% Crit Chance based on charge level when firing.
- Tier 3: Gain between 4% and 20% Crit Chance based on charge level when firing.
- Tier 4: Gain between 5% and 25% Crit Chance based on charge level when firing.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance_max | 10% | 15% | 20% | 25% |
| crit_chance_min | 2% | 3% | 4% | 5% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_plasmagun_p1_charge_level_increases_critical_strike_chance`:

- `conditional_stat_buffs.critical_strike_chance`: 0.02 / 0.03 / 0.04 / 0.05  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_plasmagun_p1_charge_level_increases_critical_strike_chance`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2408))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2405))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2398))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.critical_strike_chance` | 0.02 | 0.03 | 0.04 | 0.05 |

---

## Rising Heat

- Item: `content/items/traits/bespoke_plasmagun_p1/power_bonus_scaled_on_heat`
- Trait template: `weapon_trait_bespoke_plasmagun_p1_power_bonus_scaled_on_heat`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Up to +7.5% Strength scaling with Heat Level.
- Tier 2: Up to +10% Strength scaling with Heat Level.
- Tier 3: Up to +15% Strength scaling with Heat Level.
- Tier 4: Up to +20% Strength scaling with Heat Level.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +7.5% | +10% | +15% | +20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_plasmagun_p1_power_bonus_scaled_on_heat`:

- `conditional_stat_buffs.power_level_modifier`: 0.01
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.power_level_modifier`: 0.015 / 0.02 / 0.03 / 0.04  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_plasmagun_p1_power_bonus_scaled_on_heat`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-weapon_traits_bespoke_plasmagun_p1_buff_templates-117))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.power_level_modifier` = 0.01
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-weapon_traits_bespoke_plasmagun_p1_buff_templates-114))
- `predicted` = false
- `stack_offset` = -1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.015 | 0.02 | 0.03 | 0.04 |

---

## Shattering Impact

- Item: `content/items/traits/bespoke_plasmagun_p1/armor_rend_on_projectile_hit`
- Trait template: `weapon_trait_bespoke_plasmagun_p1_targets_receive_rending_debuff` (paired by placeholders and 4 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Target receives 1 Stacks of 2.5% Brittleness on direct projectile hit. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.
- Tier 2: Target receives 2 Stacks of 2.5% Brittleness on direct projectile hit. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.
- Tier 3: Target receives 3 Stacks of 2.5% Brittleness on direct projectile hit. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.
- Tier 4: Target receives 4 Stacks of 2.5% Brittleness on direct projectile hit. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| max_stacks | 16 | 16 | 16 | 16 |
| rending | 2.5% | 2.5% | 2.5% | 2.5% |
| stacks | 1 | 2 | 3 | 4 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_plasmagun_p1_targets_receive_rending_debuff`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_plasmagun_p1_targets_receive_rending_debuff`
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

## Stable Cooling

- Item: `content/items/traits/bespoke_plasmagun_p1/no_vent_damage_but_slower`
- Trait template: none. The exported item list has this blessing, but this checkout of the game source has no template for it (the source can lag the live game, or the item is retired). Its numbers cannot be listed; the description is shown as the game stores it.

> Active Ventilation is slower but you don't take damage.

---

## Volatile

- Item: `content/items/traits/bespoke_plasmagun_p1/lower_overheat_gives_faster_charge`
- Trait template: `weapon_trait_bespoke_plasmagun_p1_lower_overheat_gives_faster_charge`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: 2.5%Charge Speed on low Overheat. Stacks up to 5 times. 
- Tier 2: 3%Charge Speed on low Overheat. Stacks up to 5 times. 
- Tier 3: 3.5%Charge Speed on low Overheat. Stacks up to 5 times. 
- Tier 4: 4%Charge Speed on low Overheat. Stacks up to 5 times. 

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| charge_speed | 2.5% | 3% | 3.5% | 4% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_plasmagun_p1_lower_overheat_gives_faster_charge`:

- `conditional_stat_buffs.charge_up_time`: -0.01
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.charge_up_time`: -0.025 / -0.03 / -0.035 / -0.04  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_plasmagun_p1_lower_overheat_gives_faster_charge`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-weapon_traits_bespoke_plasmagun_p1_buff_templates-36))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.charge_up_time` = -0.01
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-weapon_traits_bespoke_plasmagun_p1_buff_templates-33))
- `predicted` = false
- `stack_offset` = -1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.charge_up_time` | -0.025 | -0.03 | -0.035 | -0.04 |

---
