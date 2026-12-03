# stubrevolver_p1

Kind: ranged. Weapons in the game files: `stubrevolver_p1_m1`, `stubrevolver_p1_m2`.

10 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Crucian Roulette

- Item: `content/items/traits/bespoke_stubrevolver_p1/crit_chance_based_on_ammo_left`
- Trait template: `weapon_trait_bespoke_stubrevolver_p1_crit_chance_based_on_ammo_left`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +4.5% Critical Chance for each expended round in your weapon (resets on reload).
- Tier 2: +5% Critical Chance for each expended round in your weapon (resets on reload).
- Tier 3: +5.5% Critical Chance for each expended round in your weapon (resets on reload).
- Tier 4: +6% Critical Chance for each expended round in your weapon (resets on reload).

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +4.5% | +5% | +5.5% | +6% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_stubrevolver_p1_crit_chance_based_on_ammo_left`:

- `conditional_stat_buffs.critical_strike_chance`: 0.045 / 0.05 / 0.055 / 0.06  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs.ranged_critical_strike_chance`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))

### Full buff templates

#### Buff `weapon_trait_bespoke_stubrevolver_p1_crit_chance_based_on_ammo_left`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2834))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.ranged_critical_strike_chance` = 0.05
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hud_always_show_stacks` = true
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2831))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2824))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.critical_strike_chance` | 0.045 | 0.05 | 0.055 | 0.06 |

---

## Gloryhunter

- Item: `content/items/traits/bespoke_stubrevolver_p1/toughness_on_elite_kills`
- Trait template: `weapon_trait_bespoke_stubrevolver_p1_toughness_on_elite_kills`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +18% Toughness on Elite Kill.
- Tier 2: +22% Toughness on Elite Kill.
- Tier 3: +26% Toughness on Elite Kill.
- Tier 4: +30% Toughness on Elite Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| toughness | +18% | +22% | +26% | +30% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_stubrevolver_p1_toughness_on_elite_kills`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_stubrevolver_p1_toughness_on_elite_kills`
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
| `toughness_fixed_percentage` | 0.18 | 0.22 | 0.26 | 0.3 |

---

## Hand-Cannon

- Item: `content/items/traits/bespoke_stubrevolver_p1/rending_on_crit`
- Trait template: `weapon_trait_bespoke_stubrevolver_p1_rending_on_crit`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: +30% Rending on Critical Hit.
- Tier 2: +40% Rending on Critical Hit.
- Tier 3: +50% Rending on Critical Hit.
- Tier 4: +60% Rending on Critical Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| rend | +30% | +40% | +50% | +60% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_stubrevolver_p1_rending_on_crit`:

- `conditional_stat_buffs.critical_strike_rending_multiplier`: 1
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.critical_strike_rending_multiplier`: 0.3 / 0.4 / 0.5 / 0.6  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_stubrevolver_p1_rending_on_crit`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.critical_strike_rending_multiplier` = 1
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.critical_strike_rending_multiplier` | 0.3 | 0.4 | 0.5 | 0.6 |

---

## Point Blank

- Item: `content/items/traits/bespoke_stubrevolver_p1/crit_chance_bonus_on_melee_kills`
- Trait template: `weapon_trait_bespoke_stubrevolver_p1_crit_chance_bonus_on_melee_kills`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +14% Ranged Critical Chance after Melee Kill for 2.5 seconds.
- Tier 2: +16% Ranged Critical Chance after Melee Kill for 2.5 seconds.
- Tier 3: +18% Ranged Critical Chance after Melee Kill for 2.5 seconds.
- Tier 4: +20% Ranged Critical Chance after Melee Kill for 2.5 seconds.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +14% | +16% | +18% | +20% |
| time | 2.5 | 2.5 | 2.5 | 2.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_stubrevolver_p1_crit_chance_bonus_on_melee_kills`:

- `active_duration`: 2.5
- `check_proc_func`: `check_proc_functions.on_melee_kill` ([source](functions.md#h-check_proc_functions-on_melee_kill))
- `proc_events.on_kill`: 1
- `proc_stat_buffs.ranged_critical_strike_chance`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_stubrevolver_p1_crit_chance_bonus_on_melee_kills`
Template as defined in the game files (before any tier override):

- `active_duration` = 2
- `check_proc_func` = `check_proc_functions.on_melee_kill` ([source](functions.md#h-check_proc_functions-on_melee_kill))
- `class_name` = proc_buff
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_stat_buffs.ranged_critical_strike_chance` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.ranged_critical_strike_chance` | 0.14 | 0.16 | 0.18 | 0.2 |

Tier overrides that are the same on every tier:

- `active_duration` = 2.5

---

## Run 'n' Gun

- Item: `content/items/traits/bespoke_stubrevolver_p1/allow_hipfire_while_sprinting`
- Trait template: `weapon_trait_bespoke_stubrevolver_p1_hipfire_while_sprinting` (paired by placeholders and 15 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_stubrevolver_p1_hipfire_while_sprinting`:

- `conditional_keyword_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.damage_near`: 0.06 / 0.09 / 0.12 / 0.15  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `keywords[1]`: allow_hipfire_during_sprint
- `stat_buffs.spread_modifier`: -0.3

### Full buff templates

#### Buff `weapon_trait_bespoke_stubrevolver_p1_hipfire_while_sprinting`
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

## Speedload

- Item: `content/items/traits/bespoke_stubrevolver_p1/reload_speed_on_slide`
- Trait template: `weapon_trait_bespoke_stubrevolver_p1_reload_speed_on_slide`
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +7% Reload Speed for 4 seconds after Close Kill. Stacks 5 times.
- Tier 2: +8% Reload Speed for 4 seconds after Close Kill. Stacks 5 times.
- Tier 3: +9% Reload Speed for 4 seconds after Close Kill. Stacks 5 times.
- Tier 4: +10% Reload Speed for 4 seconds after Close Kill. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| reload_speed | +7% | +8% | +9% | +10% |
| stacks | 5 | 5 | 5 | 5 |
| time | 4 | 4 | 4 | 4 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_stubrevolver_p1_reload_speed_on_slide_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_stubrevolver_p1_reload_speed_on_slide_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 5
- `stat_buffs.reload_speed`: 0.07 / 0.08 / 0.09 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_stubrevolver_p1_reload_speed_on_slide_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_stubrevolver_p1_reload_speed_on_slide_child
- `child_duration` = 1
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_kill` = 1
- `stacks_to_remove` = 5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.reload_speed` | 0.07 | 0.08 | 0.09 | 0.1 |

Tier overrides that are the same on every tier:

- `child_duration` = 4

---

## Surgical

- Item: `content/items/traits/bespoke_stubrevolver_p1/crit_chance_based_on_aim_time`
- Trait template: `weapon_trait_bespoke_stubrevolver_p1_crit_chance_based_on_aim_time`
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

Buff `weapon_trait_bespoke_stubrevolver_p1_crit_chance_based_on_aim_time`:

- `conditional_stat_buffs.critical_strike_chance`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.critical_strike_chance`: 0.1

### Full buff templates

#### Buff `weapon_trait_bespoke_stubrevolver_p1_crit_chance_based_on_aim_time`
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

- Item: `content/items/traits/bespoke_stubrevolver_p1/followup_shots_ranged_damage`
- Trait template: `weapon_trait_bespoke_stubrevolver_p1_followup_shots_ranged_damage`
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

Buff `weapon_trait_bespoke_stubrevolver_p1_followup_shots_ranged_damage`:

- `conditional_stat_buffs.ranged_damage`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1692))

### Full buff templates

#### Buff `weapon_trait_bespoke_stubrevolver_p1_followup_shots_ranged_damage`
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

## Terrifying Barrage

- Item: `content/items/traits/bespoke_stubrevolver_p1/suppression_on_close_kill`
- Trait template: `weapon_trait_bespoke_stubrevolver_p1_suppression_on_close_kill`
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

Buff `weapon_trait_bespoke_stubrevolver_p1_suppression_on_close_kill`:

- `active_duration`: 1.5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_stubrevolver_p1_suppression_on_close_kill`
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

## Trickshooter

- Item: `content/items/traits/bespoke_stubrevolver_p1/power_bonus_on_chained_weakspot_hits`
- Trait template: `weapon_trait_bespoke_stubrevolver_p1_chained_weakspot_hits_increases_power` (paired by a name alias, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_stubrevolver_p1_chained_weakspot_hits_increases_power_parent`:

- `add_child_proc_events.on_shoot`: 1
- `check_proc_func`: `check_proc_functions.on_weakspot_hit` ([source](functions.md#h-check_proc_functions-on_weakspot_hit))
- `child_buff_template`: weapon_trait_bespoke_stubrevolver_p1_chained_weakspot_hits_increases_power_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_shoot`: 1
- `stacks_to_remove`: 5
- `stat_buffs.ranged_power_level_modifier`: 0.045 / 0.05 / 0.055 / 0.06  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_stubrevolver_p1_chained_weakspot_hits_increases_power_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_shoot` = function ([source](functions.md#f-base_weapon_trait_buff_templates-181))
- `add_child_proc_events.on_shoot` = 1
- `check_proc_func` = `check_proc_functions.on_weakspot_hit` ([source](functions.md#h-check_proc_functions-on_weakspot_hit))
- `child_buff_template` = weapon_trait_bespoke_stubrevolver_p1_chained_weakspot_hits_increases_power_child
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
