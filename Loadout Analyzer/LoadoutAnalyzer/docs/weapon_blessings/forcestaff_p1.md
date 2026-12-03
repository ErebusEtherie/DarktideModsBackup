# forcestaff_p1

Kind: ranged. Weapons in the game files: `forcestaff_p1_m1` (Equinox Mk III Trauma Force Staff).

10 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Blazing Spirit

- Item: `content/items/traits/bespoke_forcestaff_p1/warpfire_burn_on_crit`
- Trait template: `weapon_trait_bespoke_forcestaff_p1_warp_burninating_on_crits` (paired by placeholders and 2 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Enemy gains 1 Stacks of Soulblaze on Critical Hit.
- Tier 2: Enemy gains 2 Stacks of Soulblaze on Critical Hit.
- Tier 3: Enemy gains 3 Stacks of Soulblaze on Critical Hit.
- Tier 4: Enemy gains 4 Stacks of Soulblaze on Critical Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| stacks | 1 | 2 | 3 | 4 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcestaff_p1_warp_burninating_on_crits`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_forcestaff_p1_warp_burninating_on_crits`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.internal_buff_name` = warp_fire
- `target_buff_data.max_stacks` = 6
- `target_buff_data.num_stacks_on_proc` = 2

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.num_stacks_on_proc` | 1 | 2 | 3 | 4 |

---

## Focused Channelling

- Item: `content/items/traits/bespoke_forcestaff_p1/uninterruptable_while_charging`
- Trait template: `weapon_trait_bespoke_forcestaff_p1_uninterruptable_while_charging`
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

Buff `weapon_trait_bespoke_forcestaff_p1_uninterruptable_while_charging`:

- `conditional_keywords[1]`: uninterruptible
- `conditional_keywords[2]`: stun_immune
- `conditional_stat_buffs.charge_movement_reduction_multiplier`: 0.8 / 0.7 / 0.6 / 0.5  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2383))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_forcestaff_p1_uninterruptable_while_charging`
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
- `uninterruptable_actions.action_charge` = true

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.charge_movement_reduction_multiplier` | 0.8 | 0.7 | 0.6 | 0.5 |

---

## Rending Shockwave

- Item: `content/items/traits/bespoke_forcestaff_p1/rend_armor_on_aoe_charge`
- Trait template: `weapon_trait_bespoke_forcestaff_p1_rend_armor_on_aoe_charge`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Target receives up to 2 Stacks of 2.5% Brittleness, scaling with charge time of Secondary Attack. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.
- Tier 2: Target receives up to 4 Stacks of 2.5% Brittleness, scaling with charge time of Secondary Attack. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.
- Tier 3: Target receives up to 6 Stacks of 2.5% Brittleness, scaling with charge time of Secondary Attack. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.
- Tier 4: Target receives up to 8 Stacks of 2.5% Brittleness, scaling with charge time of Secondary Attack. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| max_stacks | 16 | 16 | 16 | 16 |
| rending | 2.5% | 2.5% | 2.5% | 2.5% |
| stacks | 2 | 4 | 6 | 8 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcestaff_p1_rend_armor_on_aoe_charge`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_forcestaff_p1_rend_armor_on_aoe_charge`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_forcestaff_p1_buff_templates-62))
- `start_func` = function ([source](functions.md#f-weapon_traits_bespoke_forcestaff_p1_buff_templates-40))
- `target_buff_data.internal_buff_name` = rending_debuff
- `target_buff_data.max_stacks` = 31
- `target_buff_data.num_stacks_on_proc` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.num_stacks_on_proc` | 2 | 4 | 6 | 8 |

---

## Run 'n' Gun

- Item: `content/items/traits/bespoke_forcestaff_p1/allow_hipfire_while_sprinting`
- Trait template: `weapon_trait_bespoke_forcestaff_p1_hipfire_while_sprinting` (paired by placeholders and 15 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_forcestaff_p1_hipfire_while_sprinting`:

- `conditional_keyword_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.damage_near`: 0.06 / 0.09 / 0.12 / 0.15  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `keywords[1]`: allow_hipfire_during_sprint
- `stat_buffs.spread_modifier`: -0.3

### Full buff templates

#### Buff `weapon_trait_bespoke_forcestaff_p1_hipfire_while_sprinting`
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

## Surge

- Item: `content/items/traits/bespoke_forcestaff_p1/double_shot_on_crit`
- Trait template: `weapon_trait_bespoke_forcestaff_p1_double_shot_on_crit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: 2 Shots on Primary Critical Hit. +2% Ranged Crit Chance.
- Tier 2: 2 Shots on Primary Critical Hit. +3% Ranged Crit Chance.
- Tier 3: 2 Shots on Primary Critical Hit. +4% Ranged Crit Chance.
- Tier 4: 2 Shots on Primary Critical Hit. +5% Ranged Crit Chance.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +2% | +3% | +4% | +5% |
| value | 2 | 2 | 2 | 2 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcestaff_p1_double_shot_on_crit`:

- `conditional_keywords[1]`: critical_strike_second_projectile
- `conditional_stat_buffs.ranged_critical_strike_chance`: 0.02 / 0.03 / 0.04 / 0.05  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_forcestaff_p1_double_shot_on_crit`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_keywords[1]` = critical_strike_second_projectile
- `conditional_stat_buffs.ranged_critical_strike_chance` = 0.05
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `max_stacks` = 1
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.ranged_critical_strike_chance` | 0.02 | 0.03 | 0.04 | 0.05 |

---

## Sustained Fire

- Item: `content/items/traits/bespoke_forcestaff_p1/followup_shots_ranged_damage`
- Trait template: `weapon_trait_bespoke_forcestaff_p1_followup_shots_ranged_damage`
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

Buff `weapon_trait_bespoke_forcestaff_p1_followup_shots_ranged_damage`:

- `conditional_stat_buffs.charge_level_modifier`: 0.05
- `conditional_stat_buffs.ranged_damage`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1692))

### Full buff templates

#### Buff `weapon_trait_bespoke_forcestaff_p1_followup_shots_ranged_damage`
Template as defined in the game files (before any tier override):

- `always_show_in_hud` = true
- `class_name` = buff
- `conditional_stat_buffs.charge_level_modifier` = 0.05
- `conditional_stat_buffs_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1692))
- `predicted` = false
- `show_in_hud_if_slot_is_wielded` = true
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1684))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.ranged_damage` | 0.14 | 0.16 | 0.18 | 0.2 |

---

## Terrifying Barrage

- Item: `content/items/traits/bespoke_forcestaff_p1/suppression_on_close_kill`
- Trait template: `weapon_trait_bespoke_forcestaff_p1_suppression_on_close_kill`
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

Buff `weapon_trait_bespoke_forcestaff_p1_suppression_on_close_kill`:

- `active_duration`: 1.5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_forcestaff_p1_suppression_on_close_kill`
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

## Transfer Peril

- Item: `content/items/traits/bespoke_forcestaff_p1/peril_vent_on_weakspot_hit`
- Trait template: `weapon_trait_bespoke_forcestaff_p1_vents_warpcharge_on_weakspot_hits` (paired by placeholders and 3 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Quell 7% of your Peril on Weak Spot Hit.
- Tier 2: Quell 8% of your Peril on Weak Spot Hit.
- Tier 3: Quell 9% of your Peril on Weak Spot Hit.
- Tier 4: Quell 10% of your Peril on Weak Spot Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| warp_charge | 7% | 8% | 9% | 10% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcestaff_p1_vents_warpcharge_on_weakspot_hits`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_forcestaff_p1_vents_warpcharge_on_weakspot_hits`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `shared_buff_functions.vent_warp_charge_proc_func` ([source](functions.md#h-shared_buff_functions-vent_warp_charge_proc_func))
- `start_func` = `shared_buff_functions.vent_warp_charge_start_func` ([source](functions.md#h-shared_buff_functions-vent_warp_charge_start_func))
- `update_func` = `shared_buff_functions.vent_warp_charge_update_func` ([source](functions.md#h-shared_buff_functions-vent_warp_charge_update_func))
- `vent_percentage` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `vent_percentage` | 0.07 | 0.08 | 0.09 | 0.1 |

---

## Warp Flurry

- Item: `content/items/traits/bespoke_forcestaff_p1/faster_charge_on_chained_secondary_attacks`
- Trait template: `weapon_trait_bespoke_forcestaff_p1_faster_charge_on_chained_secondary_attacks`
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

Buff `weapon_trait_bespoke_forcestaff_p1_faster_charge_on_chained_secondary_attacks_parent`:

- `add_child_proc_events.on_action_start`: 1
- `child_buff_template`: weapon_trait_bespoke_forcestaff_p1_faster_charge_on_chained_secondary_attacks_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_action_start`: 1
- `specific_check_proc_funcs.on_action_start`: function ([source](functions.md#f-weapon_traits_bespoke_forcestaff_p1_buff_templates-86))
- `stacks_to_remove`: 3
- `stat_buffs.charge_up_time`: -0.055 / -0.065 / -0.075 / -0.085  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcestaff_p1_faster_charge_on_chained_secondary_attacks_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_action_start` = 1
- `base_child_buff_template` = faster_charge_on_chained_secondary_attacks_child
- `charge_actions.action_charge_explosion` = true
- `charge_actions.action_trigger_explosion` = true
- `child_buff_template` = weapon_trait_bespoke_forcestaff_p1_faster_charge_on_chained_secondary_attacks_child
- `child_duration` = 5
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_action_start` = 1
- `specific_check_proc_funcs.on_action_start` = function ([source](functions.md#f-weapon_traits_bespoke_forcestaff_p1_buff_templates-86))
- `stacks_to_remove` = 3
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2201))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.charge_up_time` | -0.055 | -0.065 | -0.075 | -0.085 |

---

## Warp Nexus

- Item: `content/items/traits/bespoke_forcestaff_p1/increased_crit_chance_scaled_on_peril`
- Trait template: `weapon_trait_bespoke_forcestaff_p1_warp_charge_critical_strike_chance_bonus` (paired by placeholders and 4 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_forcestaff_p1_warp_charge_critical_strike_chance_bonus`:

- `conditional_stat_buffs.critical_strike_chance`: 0.02
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.critical_strike_chance`: 0.035 / 0.04 / 0.045 / 0.05  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcestaff_p1_warp_charge_critical_strike_chance_bonus`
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
