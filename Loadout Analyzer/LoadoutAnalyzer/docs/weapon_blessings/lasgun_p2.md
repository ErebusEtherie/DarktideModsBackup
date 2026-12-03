# lasgun_p2

Kind: ranged. Weapons in the game files: `lasgun_p2_m1`, `lasgun_p2_m2`, `lasgun_p2_m3`.

8 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Armourbane

- Item: `content/items/traits/bespoke_lasgun_p2/rend_armor_on_charged_shots`
- Trait template: `weapon_trait_bespoke_lasgun_p2_targets_receive_rending_debuff_on_charged_shots` (paired by a name alias, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Adds 2-6 stacks of 2.5% Brittleness to hit enemies, based on charge level.
- Tier 2: Adds 4-8 stacks of 2.5% Brittleness to hit enemies, based on charge level.
- Tier 3: Adds 6-10 stacks of 2.5% Brittleness to hit enemies, based on charge level.
- Tier 4: Adds 8-12 stacks of 2.5% Brittleness to hit enemies, based on charge level.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| max_stack_count | 6 | 8 | 10 | 12 |
| max_stacks | 16 | 16 | 16 | 16 |
| min_stack_count | 2 | 4 | 6 | 8 |
| rending | 2.5% | 2.5% | 2.5% | 2.5% |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_lasgun_p2_targets_receive_rending_debuff_on_charged_shots`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p2_targets_receive_rending_debuff_on_charged_shots`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `num_stacks_on_proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-611))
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
| `target_buff_data.threshold_num_stacks_on_proc[1].num_stacks` | 2 | 4 | 6 | 8 |
| `target_buff_data.threshold_num_stacks_on_proc[2].num_stacks` | 6 | 8 | 10 | 12 |

Tier overrides that are the same on every tier:

- `target_buff_data.threshold_num_stacks_on_proc[1].threshold` = 0.25
- `target_buff_data.threshold_num_stacks_on_proc[2].threshold` = 0.75

---

## Falter

- Item: `content/items/traits/bespoke_lasgun_p2/negate_stagger_reduction_on_weakspot`
- Trait template: `weapon_trait_bespoke_lasgun_p2_negate_stagger_reduction_on_weakspot`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: Increased stagger on enemies by +60%, on Weakspot hit. Additionally, increases ranged stagger strength by +30%.
- Tier 2: Increased stagger on enemies by +70%, on Weakspot hit. Additionally, increases ranged stagger strength by +30%.
- Tier 3: Increased stagger on enemies by +80%, on Weakspot hit. Additionally, increases ranged stagger strength by +30%.
- Tier 4: Increased stagger on enemies by +90%, on Weakspot hit. Additionally, increases ranged stagger strength by +30%.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| ranged_stagger | +30% | +30% | +30% | +30% |
| stagger | +60% | +70% | +80% | +90% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_lasgun_p2_negate_stagger_reduction_on_weakspot`:

- `conditional_stat_buffs.ranged_impact_modifier`: 0.3
- `conditional_stat_buffs.stagger_weakspot_reduction_modifier`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.stagger_weakspot_reduction_modifier`: 0.4 / 0.3 / 0.2 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p2_negate_stagger_reduction_on_weakspot`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.ranged_impact_modifier` = 0.3
- `conditional_stat_buffs.stagger_weakspot_reduction_modifier` = 0.5
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.stagger_weakspot_reduction_modifier` | 0.4 | 0.3 | 0.2 | 0.1 |

---

## Hot-Shot

- Item: `content/items/traits/bespoke_lasgun_p2/cleave_on_weakspot_hits`
- Trait template: `weapon_trait_bespoke_lasgun_p2_target_hit_mass_reduction_on_weakspot_hits` (paired by placeholders and 3 families, because the item list does not name its template: check the numbers in game)
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: Weak Spot Hits gain 20% Cleave.
- Tier 2: Weak Spot Hits gain 30% Cleave.
- Tier 3: Weak Spot Hits gain 40% Cleave.
- Tier 4: Weak Spot Hits gain 50% Cleave.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| hit_mass_reduction | 20% | 30% | 40% | 50% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_lasgun_p2_target_hit_mass_reduction_on_weakspot_hits`:

- `conditional_stat_buffs.consumed_hit_mass_modifier_on_weakspot_hit`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.consumed_hit_mass_modifier_on_weakspot_hit`: 0.8 / 0.7 / 0.6 / 0.5  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p2_target_hit_mass_reduction_on_weakspot_hits`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.consumed_hit_mass_modifier_on_weakspot_hit` = 0.5
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.consumed_hit_mass_modifier_on_weakspot_hit` | 0.8 | 0.7 | 0.6 | 0.5 |

---

## Infernus

- Item: `content/items/traits/bespoke_lasgun_p2/burninating_on_crit`
- Trait template: `weapon_trait_bespoke_lasgun_p2_burninating_on_crit`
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

Buff `weapon_trait_bespoke_lasgun_p2_burninating_on_crit`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p2_burninating_on_crit`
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

## No Respite

- Item: `content/items/traits/bespoke_lasgun_p2/stagger_count_bonus_damage`
- Trait template: `weapon_trait_bespoke_lasgun_p2_stagger_count_bonus_damage`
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

Buff `weapon_trait_bespoke_lasgun_p2_stagger_count_bonus_damage`:

- `conditional_stat_buffs.stagger_count_damage`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.stagger_count_damage`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p2_stagger_count_bonus_damage`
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

## Surgical

- Item: `content/items/traits/bespoke_lasgun_p2/crit_chance_based_on_aim_time`
- Trait template: `weapon_trait_bespoke_lasgun_p2_crit_chance_based_on_aim_time`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +10% Critical Chance for every 0.45 second while aiming. Stacks 10 times. Discharges all stacks upon firing.
- Tier 2: +10% Critical Chance for every 0.4 second while aiming. Stacks 10 times. Discharges all stacks upon firing.
- Tier 3: +10% Critical Chance for every 0.35 second while aiming. Stacks 10 times. Discharges all stacks upon firing.
- Tier 4: +10% Critical Chance for every 0.3 second while aiming. Stacks 10 times. Discharges all stacks upon firing.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +10% | +10% | +10% | +10% |
| stacks | 10 | 10 | 10 | 10 |
| time | 0.45 | 0.4 | 0.35 | 0.3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_lasgun_p2_crit_chance_based_on_aim_time`:

- `conditional_stat_buffs.critical_strike_chance`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.critical_strike_chance`: 0.1

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p2_crit_chance_based_on_aim_time`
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
| `duration_per_stack` | 0.45 | 0.4 | 0.35 | 0.3 |

Tier overrides that are the same on every tier:

- `stat_buffs.critical_strike_chance` = 0.1

---

## Sustained Fire

- Item: `content/items/traits/bespoke_lasgun_p2/followup_shots_ranged_damage`
- Trait template: `weapon_trait_bespoke_lasgun_p2_followup_shots_ranged_damage`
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

Buff `weapon_trait_bespoke_lasgun_p2_followup_shots_ranged_damage`:

- `conditional_stat_buffs.ranged_damage`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1692))

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p2_followup_shots_ranged_damage`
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

## Weight of Fire

- Item: `content/items/traits/bespoke_lasgun_p2/faster_charge_on_chained_attacks`
- Trait template: `weapon_trait_bespoke_lasgun_p2_faster_charge_on_chained_secondary_attacks` (paired by placeholders and 1 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Chaining Charged Attacks reduces their Charge Time by -6%. Stacks 5 times.
- Tier 2: Chaining Charged Attacks reduces their Charge Time by -8%. Stacks 5 times.
- Tier 3: Chaining Charged Attacks reduces their Charge Time by -10%. Stacks 5 times.
- Tier 4: Chaining Charged Attacks reduces their Charge Time by -12%. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| charge_time | -6% | -8% | -10% | -12% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_lasgun_p2_faster_charge_on_chained_secondary_attacks`:

- `conditional_stat_buffs.charge_up_time`: -0.04
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.charge_up_time`: -0.06 / -0.08 / -0.1 / -0.12  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p2_faster_charge_on_chained_secondary_attacks`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-weapon_traits_bespoke_lasgun_p2_buff_templates-45))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.charge_up_time` = -0.04
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-weapon_traits_bespoke_lasgun_p2_buff_templates-42))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-weapon_traits_bespoke_lasgun_p2_buff_templates-36))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.charge_up_time` | -0.06 | -0.08 | -0.1 | -0.12 |

---
