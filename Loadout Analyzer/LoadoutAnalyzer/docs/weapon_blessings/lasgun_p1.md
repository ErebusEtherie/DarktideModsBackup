# lasgun_p1

Kind: ranged. Weapons in the game files: `lasgun_p1_m1` (Kantrael MG Ia Infantry Lasgun), `lasgun_p1_m2`, `lasgun_p1_m3` (Kantrael MG XII Infantry Lasgun).

10 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Between the Eyes

- Item: `content/items/traits/bespoke_lasgun_p1/suppression_negation_on_weakspot`
- Trait template: `weapon_trait_bespoke_lasgun_p1_suppression_negation_on_weakspot`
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

Buff `weapon_trait_bespoke_lasgun_p1_suppression_negation_on_weakspot`:

- `active_duration`: 2.4 / 2.8 / 3.2 / 3.6  (tier 1 / 2 / 3 / 4)
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_keywords[1]`: suppression_immune

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p1_suppression_negation_on_weakspot`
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

- Item: `content/items/traits/bespoke_lasgun_p1/crit_weakspot_finesse`
- Trait template: `weapon_trait_bespoke_lasgun_p1_crit_weakspot_finesse`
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

Buff `weapon_trait_bespoke_lasgun_p1_crit_weakspot_finesse`:

- `conditional_stat_buffs.critical_strike_weakspot_damage`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.critical_strike_weakspot_damage`: 0.7 / 0.8 / 0.9 / 1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p1_crit_weakspot_finesse`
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

## Efficiency

- Item: `content/items/traits/bespoke_lasgun_p1/first_shot_ammo_cost_reduction`
- Trait template: `weapon_trait_bespoke_lasgun_p1_first_shot_ammo_cost_reduction`
- Mechanism: `proc_buff`, `triggered by on_shoot`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: 66% Reduced Ammo use after not shooting for 1.25s.
- Tier 2: 66% Reduced Ammo use after not shooting for 1s.
- Tier 3: 66% Reduced Ammo use after not shooting for 0.75s.
- Tier 4: 66% Reduced Ammo use after not shooting for 0.5s.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| ammo | 66% | 66% | 66% | 66% |
| time | 1.25 | 1 | 0.75 | 0.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_lasgun_p1_first_shot_ammo_cost_reduction`:

- `cooldown_duration`: 1.25 / 1 / 0.75 / 0.5  (tier 1 / 2 / 3 / 4)
- `off_cooldown_keywords[1]`: reduced_ammo_consumption
- `proc_events.on_shoot`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p1_first_shot_ammo_cost_reduction`
Template as defined in the game files (before any tier override):

- `allow_proc_while_cooling_down` = true
- `always_show_in_hud` = true
- `class_name` = proc_buff
- `cooldown_duration` = 1
- `off_cooldown_keywords[1]` = reduced_ammo_consumption
- `predicted` = false
- `proc_events.on_shoot` = 1
- `show_in_hud_if_slot_is_wielded` = true

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `cooldown_duration` | 1.25 | 1 | 0.75 | 0.5 |

Tier overrides that are the same on every tier:

- `proc_events.on_shoot` = 1

---

## Falter

- Item: `content/items/traits/bespoke_lasgun_p1/negate_stagger_reduction_on_weakspot`
- Trait template: `weapon_trait_bespoke_lasgun_p1_negate_stagger_reduction_on_weakspot`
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

Buff `weapon_trait_bespoke_lasgun_p1_negate_stagger_reduction_on_weakspot`:

- `conditional_stat_buffs.ranged_impact_modifier`: 0.3
- `conditional_stat_buffs.stagger_weakspot_reduction_modifier`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.stagger_weakspot_reduction_modifier`: 0.4 / 0.3 / 0.2 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p1_negate_stagger_reduction_on_weakspot`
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

## Ghost

- Item: `content/items/traits/bespoke_lasgun_p1/count_as_dodge_vs_ranged_on_weakspot`
- Trait template: `weapon_trait_bespoke_lasgun_p1_count_as_dodge_vs_ranged_on_weakspot`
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

Buff `weapon_trait_bespoke_lasgun_p1_count_as_dodge_vs_ranged_on_weakspot`:

- `active_duration`: 0.6 / 0.8 / 1 / 1.2  (tier 1 / 2 / 3 / 4)
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_keywords[1]`: count_as_dodge_vs_ranged

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p1_count_as_dodge_vs_ranged_on_weakspot`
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

## Headhunter

- Item: `content/items/traits/bespoke_lasgun_p1/stacking_crit_chance_on_weakspot`
- Trait template: `weapon_trait_bespoke_lasgun_p1_stacking_crit_chance_on_weakspot`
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

Buff `weapon_trait_bespoke_lasgun_p1_stacking_crit_chance_on_weakspot_parent`:

- `add_child_proc_events.on_hit`: 1
- `child_buff_template`: weapon_trait_bespoke_lasgun_p1_stacking_crit_chance_on_weakspot_child
- `clear_child_stacks_proc_events.on_critical_strike`: true
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_critical_strike`: 1
- `proc_events.on_hit`: 1
- `specific_check_proc_funcs.on_hit`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `stacks_to_remove`: 5
- `stat_buffs.critical_strike_chance`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p1_stacking_crit_chance_on_weakspot_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_hit` = 1
- `child_buff_template` = weapon_trait_bespoke_lasgun_p1_stacking_crit_chance_on_weakspot_child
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

- Item: `content/items/traits/bespoke_lasgun_p1/burninating_on_crit`
- Trait template: `weapon_trait_bespoke_lasgun_p1_burninating_on_crit`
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

Buff `weapon_trait_bespoke_lasgun_p1_burninating_on_crit`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p1_burninating_on_crit`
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

- Item: `content/items/traits/bespoke_lasgun_p1/stagger_count_bonus_damage`
- Trait template: `weapon_trait_bespoke_lasgun_p1_stagger_count_bonus_damage`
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

Buff `weapon_trait_bespoke_lasgun_p1_stagger_count_bonus_damage`:

- `conditional_stat_buffs.stagger_count_damage`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.stagger_count_damage`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p1_stagger_count_bonus_damage`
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

- Item: `content/items/traits/bespoke_lasgun_p1/power_bonus_on_first_shot`
- Trait template: `weapon_trait_bespoke_lasgun_p1_power_bonus_on_first_shot`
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

Buff `weapon_trait_bespoke_autogun_p3_power_bonus_on_first_shot`:

- `conditional_stat_buffs.ranged_power_level_modifier`: 0.02
- `conditional_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1669))
- `stat_buffs.ranged_power_level_modifier`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_autogun_p3_power_bonus_on_first_shot`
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

## Telescopic Sight

- Item: `content/items/traits/bespoke_lasgun_p1/increased_zoom`
- Trait template: `weapon_trait_bespoke_lasgun_p1_increased_zoom`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Increased Scope Zoom
- Tier 2: Increased Scope Zoom
- Tier 3: Increased Scope Zoom
- Tier 4: Increased Scope Zoom

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| fov_multiplier | 85% | 85% | 85% | 85% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_lasgun_p1_increased_zoom`:

- `conditional_stat_buffs.fov_multiplier`: 0.95
- `conditional_stat_buffs_func`: function ([source](functions.md#f-weapon_traits_bespoke_lasgun_p1_buff_templates-19))
- `stat_buffs.fov_multiplier`: 0.85

### Full buff templates

#### Buff `weapon_trait_bespoke_lasgun_p1_increased_zoom`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.fov_multiplier` = 0.95
- `conditional_stat_buffs_func` = function ([source](functions.md#f-weapon_traits_bespoke_lasgun_p1_buff_templates-19))
- `predicted` = false

Tier overrides that are the same on every tier:

- `stat_buffs.fov_multiplier` = 0.85

---
