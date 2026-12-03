# ogryn_gauntlet_p1

Kind: ranged. Weapons in the game files: `ogryn_gauntlet_p1_m1`.

11 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Blaze Away

- Item: `content/items/traits/bespoke_ogryn_gauntlet_p1/power_bonus_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_ogryn_gauntlet_p1_power_bonus_on_continuous_fire`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +5% Strength for every shot fired during continuous fire. Stacks 5 times.
- Tier 2: +6% Strength for every shot fired during continuous fire. Stacks 5 times.
- Tier 3: +7% Strength for every shot fired during continuous fire. Stacks 5 times.
- Tier 4: +8% Strength for every shot fired during continuous fire. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| ammo | 10% | 10% | 10% | 10% |
| power_level | +5% | +6% | +7% | +8% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_gauntlet_p1_power_bonus_on_continuous_fire`:

- `conditional_stat_buffs.power_level_modifier`: 0.02
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.power_level_modifier`: 0.05 / 0.06 / 0.07 / 0.08  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_gauntlet_p1_power_bonus_on_continuous_fire`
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

## Disruptive

- Item: `content/items/traits/bespoke_ogryn_gauntlet_p1/melee_power_after_ranged_explosion`
- Trait template: `weapon_trait_bespoke_ogryn_gauntlet_p1_melee_power_after_ranged_explosion`
- Mechanism: `proc_buff`, `triggered by on_explosion_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Hitting at least 3 enemies with your secondary attack grants +15% bonus to Strength on melee attacks for 3.5 seconds.
- Tier 2: Hitting at least 3 enemies with your secondary attack grants +20% bonus to Strength on melee attacks for 3.5 seconds.
- Tier 3: Hitting at least 3 enemies with your secondary attack grants +25% bonus to Strength on melee attacks for 3.5 seconds.
- Tier 4: Hitting at least 3 enemies with your secondary attack grants +30% bonus to Strength on melee attacks for 3.5 seconds.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| num_hits | 3 | 3 | 3 | 3 |
| power_level | +15% | +20% | +25% | +30% |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_gauntlet_p1_melee_power_after_ranged_explosion`:

- `active_duration`: 3.5
- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_ogryn_gauntlet_p1_buff_templates-111))
- `max_stacks`: 1
- `proc_events.on_explosion_hit`: 1
- `proc_stat_buffs.melee_power_level_modifier`: 0.15 / 0.2 / 0.25 / 0.3  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_gauntlet_p1_melee_power_after_ranged_explosion`
Template as defined in the game files (before any tier override):

- `active_duration` = 4
- `allow_proc_while_active` = true
- `buff_data.required_num_hits` = 3
- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_gauntlet_p1_buff_templates-111))
- `class_name` = proc_buff
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_explosion_hit` = 1
- `proc_stat_buffs.melee_power_level_modifier` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.melee_power_level_modifier` | 0.15 | 0.2 | 0.25 | 0.3 |

Tier overrides that are the same on every tier:

- `active_duration` = 3.5

---

## Explosive Offensive

- Item: `content/items/traits/bespoke_ogryn_gauntlet_p1/power_bonus_after_weapon_special_multiple`
- Trait template: `weapon_trait_bespoke_ogryn_gauntlet_p1_power_bonus_after_weapon_special_multiple`
- Mechanism: `proc_buff`, `triggered by on_explosion_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +6% Strength bonus for 6 seconds after hitting multiple enemies with your weapon special explosion.
- Tier 2: +9% Strength bonus for 6 seconds after hitting multiple enemies with your weapon special explosion.
- Tier 3: +12% Strength bonus for 6 seconds after hitting multiple enemies with your weapon special explosion.
- Tier 4: +15% Strength bonus for 6 seconds after hitting multiple enemies with your weapon special explosion.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| num_hits | 3 | 3 | 3 | 3 |
| power_level | +6% | +9% | +12% | +15% |
| time | 6 | 6 | 6 | 6 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_gauntlet_p1_power_bonus_after_weapon_special_multiple`:

- `active_duration`: 6
- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_ogryn_gauntlet_p1_buff_templates-142))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_explosion_hit`: 1
- `proc_stat_buffs.power_level_modifier`: 0.06 / 0.09 / 0.12 / 0.15  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_gauntlet_p1_power_bonus_after_weapon_special_multiple`
Template as defined in the game files (before any tier override):

- `active_duration` = 6
- `allow_proc_while_active` = true
- `buff_data.required_num_hits` = 3
- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_gauntlet_p1_buff_templates-142))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_explosion_hit` = 1
- `proc_stat_buffs.power_level_modifier` = 0.06

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.power_level_modifier` | 0.06 | 0.09 | 0.12 | 0.15 |

---

## Finisher

- Item: `content/items/traits/bespoke_ogryn_gauntlet_p1/increased_damage_on_staggered_enemies`
- Trait template: none. The exported item list has this blessing, but this checkout of the game source has no template for it (the source can lag the live game, or the item is retired). Its numbers cannot be listed; the description is shown as the game stores it.

> <damage> Damage (Staggered Enemies).

---

## Gauntlet Momentum

- Item: `content/items/traits/bespoke_ogryn_gauntlet_p1/chained_melee_hits_increases_power`
- Trait template: `weapon_trait_bespoke_ogryn_gauntlet_p1_chained_melee_hits_increases_power`
- Mechanism: `adds a child stack on on_hit`, `triggered by on_hit`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Each chained melee hit with the gauntlet adds a stack which increases Melee Strength by +2%. Stacks 10 times and each stack lasts for 1.5 seconds.
- Tier 2: Each chained melee hit with the gauntlet adds a stack which increases Melee Strength by +3%. Stacks 10 times and each stack lasts for 1.5 seconds.
- Tier 3: Each chained melee hit with the gauntlet adds a stack which increases Melee Strength by +4%. Stacks 10 times and each stack lasts for 1.5 seconds.
- Tier 4: Each chained melee hit with the gauntlet adds a stack which increases Melee Strength by +5%. Stacks 10 times and each stack lasts for 1.5 seconds.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power | +2% | +3% | +4% | +5% |
| stacks | 10 | 10 | 10 | 10 |
| time | 1.5 | 1.5 | 1.5 | 1.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_gauntlet_p1_chained_melee_hits_increases_power_parent`:

- `add_child_proc_events.on_hit`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_ogryn_gauntlet_p1_chained_melee_hits_increases_power_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 1
- `stat_buffs.power_level_modifier`: 0.02 / 0.03 / 0.04 / 0.05  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_gauntlet_p1_chained_melee_hits_increases_power_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_hit` = 1
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_ogryn_gauntlet_p1_chained_melee_hits_increases_power_child
- `child_duration` = 1.5
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 5
- `predicted` = false
- `proc_events.on_hit` = 1
- `stack_offset` = -1
- `stacks_to_remove` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.02 | 0.03 | 0.04 | 0.05 |

---

## Gloryhunter

- Item: `content/items/traits/bespoke_ogryn_gauntlet_p1/toughness_on_elite_kills`
- Trait template: `weapon_trait_bespoke_ogryn_gauntlet_p1_toughness_on_elite_kills`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +20% Toughness on Elite Kill.
- Tier 2: +25% Toughness on Elite Kill.
- Tier 3: +30% Toughness on Elite Kill.
- Tier 4: +35% Toughness on Elite Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| toughness | +20% | +25% | +30% | +35% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_gauntlet_p1_toughness_on_elite_kills`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_gauntlet_p1_toughness_on_elite_kills`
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
| `toughness_fixed_percentage` | 0.2 | 0.25 | 0.3 | 0.35 |

---

## Pinpointing target

- Item: `content/items/traits/bespoke_ogryn_gauntlet_p1/power_bonus_based_on_charge_time`
- Trait template: `weapon_trait_bespoke_ogryn_gauntlet_p1_windup_increases_power` (paired by placeholders and 15 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +5% Strength every 0.4 seconds while aiming, stacking 5 times. Discharges all stacks upon firing.
- Tier 2: +6% Strength every 0.4 seconds while aiming, stacking 5 times. Discharges all stacks upon firing.
- Tier 3: +7% Strength every 0.4 seconds while aiming, stacking 5 times. Discharges all stacks upon firing.
- Tier 4: +8% Strength every 0.4 seconds while aiming, stacking 5 times. Discharges all stacks upon firing.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +5% | +6% | +7% | +8% |
| stacks | 5 | 5 | 5 | 5 |
| time | 0.4 | 0.4 | 0.4 | 0.4 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_gauntlet_p1_windup_increases_power`:

- `conditional_stat_buffs.power_level_modifier`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.power_level_modifier`: 0.05 / 0.06 / 0.07 / 0.08  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_gauntlet_p1_windup_increases_power`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_gauntlet_p1_buff_templates-32))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.power_level_modifier` = 0.05
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `duration_per_stack` = 1
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_gauntlet_p1_buff_templates-61))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2782))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.05 | 0.06 | 0.07 | 0.08 |

Tier overrides that are the same on every tier:

- `duration_per_stack` = 0.4

---

## Pulverise

- Item: `content/items/traits/bespoke_ogryn_gauntlet_p1/crit_chance_bonus_on_melee_kills`
- Trait template: `weapon_trait_bespoke_ogryn_gauntlet_p1_crit_chance_bonus_on_melee_kills`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +10% Critical Chance for 2s on Melee Kill.
- Tier 2: +15% Critical Chance for 2s on Melee Kill.
- Tier 3: +20% Critical Chance for 2s on Melee Kill.
- Tier 4: +25% Critical Chance for 2s on Melee Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +10% | +15% | +20% | +25% |
| time | 2 | 2 | 2 | 2 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_gauntlet_p1_crit_chance_bonus_on_melee_kills`:

- `active_duration`: 3
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `proc_stat_buffs.critical_strike_chance`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_gauntlet_p1_crit_chance_bonus_on_melee_kills`
Template as defined in the game files (before any tier override):

- `active_duration` = 2
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_stat_buffs.critical_strike_chance` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.critical_strike_chance` | 0.1 | 0.15 | 0.2 | 0.25 |

Tier overrides that are the same on every tier:

- `active_duration` = 3

---

## Reassuringly Accurate

- Item: `content/items/traits/bespoke_ogryn_gauntlet_p1/toughness_on_crit_kills`
- Trait template: `weapon_trait_bespoke_ogryn_gauntlet_p1_toughness_on_crit_kills`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +24% Toughness on Critical Hit Kill.
- Tier 2: +28% Toughness on Critical Hit Kill.
- Tier 3: +32% Toughness on Critical Hit Kill.
- Tier 4: +36% Toughness on Critical Hit Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| toughness | +24% | +28% | +32% | +36% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_gauntlet_p1_toughness_on_crit_kills`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_gauntlet_p1_toughness_on_crit_kills`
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
| `toughness_fixed_percentage` | 0.24 | 0.28 | 0.32 | 0.36 |

---

## Scattering Strike

- Item: `content/items/traits/bespoke_ogryn_gauntlet_p1/crit_chance_on_cleaving_melee`
- Trait template: none. The exported item list has this blessing, but this checkout of the game source has no template for it (the source can lag the live game, or the item is retired). Its numbers cannot be listed; the description is shown as the game stores it.

> Cleaving trough several enemies with gauntlet melee attack increases crit chance by <crit_chance> for <time> seconds.

---

## Shattering Impact

- Item: `content/items/traits/bespoke_ogryn_gauntlet_p1/armor_rend_on_projectile_hit`
- Trait template: `weapon_trait_bespoke_ogryn_gauntlet_p1_targets_receive_rending_debuff` (paired by placeholders and 4 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_ogryn_gauntlet_p1_targets_receive_rending_debuff`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_gauntlet_p1_targets_receive_rending_debuff`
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
