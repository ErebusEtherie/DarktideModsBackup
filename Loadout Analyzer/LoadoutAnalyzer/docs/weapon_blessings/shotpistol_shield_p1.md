# shotpistol_shield_p1

Kind: ranged. Weapons in the game files: `shotpistol_shield_p1_m1`.

19 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## (no in-game name) bleed_on_crit

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_bleed_on_crit`
- Mechanism: `proc_buff`, `triggered by on_pellet_hits`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| stacks | 3 | 4 | 5 | 6 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotpistol_shield_p1_bleed_on_crit`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_pellet_hits`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_bleed_on_crit`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_pellet_hits` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.internal_buff_name` = bleed
- `target_buff_data.max_stacks` = 31
- `target_buff_data.num_stacks_on_proc` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.num_stacks_on_proc` | 3 | 4 | 5 | 6 |

---

## (no in-game name) chained_weakspot_hits_increases_power

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_chained_weakspot_hits_increases_power`
- Mechanism: `adds a child stack on on_shoot`, `triggered by on_shoot`, `weapon_trait_activated_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +4.5% | +5% | +5.5% | +6% |
| stacks | 5 | 5 | 5 | 5 |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotpistol_shield_p1_chained_weakspot_hits_increases_power_parent`:

- `add_child_proc_events.on_shoot`: 1
- `check_proc_func`: `check_proc_functions.on_weakspot_hit` ([source](functions.md#h-check_proc_functions-on_weakspot_hit))
- `child_buff_template`: weapon_trait_bespoke_shotpistol_shield_p1_chained_weakspot_hits_increases_power_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_shoot`: 1
- `stacks_to_remove`: 5
- `stat_buffs.ranged_power_level_modifier`: 0.045 / 0.05 / 0.055 / 0.06  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_chained_weakspot_hits_increases_power_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_shoot` = function ([source](functions.md#f-base_weapon_trait_buff_templates-181))
- `add_child_proc_events.on_shoot` = 1
- `check_proc_func` = `check_proc_functions.on_weakspot_hit` ([source](functions.md#h-check_proc_functions-on_weakspot_hit))
- `child_buff_template` = weapon_trait_bespoke_shotpistol_shield_p1_chained_weakspot_hits_increases_power_child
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

## (no in-game name) crit_chance_based_on_aim_time

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_crit_chance_based_on_aim_time`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +10% | +10% | +10% | +10% |
| stacks | 10 | 10 | 10 | 10 |
| time | 0.45 | 0.4 | 0.35 | 0.3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotpistol_shield_p1_crit_chance_based_on_aim_time`:

- `conditional_stat_buffs.critical_strike_chance`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.critical_strike_chance`: 0.1

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_crit_chance_based_on_aim_time`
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

## (no in-game name) crit_chance_based_on_ammo_left

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_crit_chance_based_on_ammo_left`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +4.5% | +5% | +5.5% | +6% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotpistol_shield_p1_crit_chance_based_on_ammo_left`:

- `conditional_stat_buffs.critical_strike_chance`: 0.045 / 0.05 / 0.055 / 0.06  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs.ranged_critical_strike_chance`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_crit_chance_based_on_ammo_left`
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

## (no in-game name) crit_chance_bonus_on_melee_kills

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_crit_chance_bonus_on_melee_kills`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +14% | +16% | +18% | +20% |
| time | 2.5 | 2.5 | 2.5 | 2.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotpistol_shield_p1_crit_chance_bonus_on_melee_kills`:

- `active_duration`: 2.5
- `check_proc_func`: `check_proc_functions.on_melee_kill` ([source](functions.md#h-check_proc_functions-on_melee_kill))
- `proc_events.on_kill`: 1
- `proc_stat_buffs.ranged_critical_strike_chance`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_crit_chance_bonus_on_melee_kills`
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

## (no in-game name) followup_shots_ranged_damage

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_followup_shots_ranged_damage`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +14% | +16% | +18% | +20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotpistol_shield_p1_followup_shots_ranged_damage`:

- `conditional_stat_buffs.ranged_damage`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1692))

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_followup_shots_ranged_damage`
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

## (no in-game name) rending_on_crit

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_rending_on_crit`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| rend | +30% | +40% | +50% | +60% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotpistol_shield_p1_rending_on_crit`:

- `conditional_stat_buffs.critical_strike_rending_multiplier`: 1
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.critical_strike_rending_multiplier`: 0.3 / 0.4 / 0.5 / 0.6  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_rending_on_crit`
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

## (no in-game name) suppression_on_close_kill

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_suppression_on_close_kill`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| range | 5m | 6m | 7m | 8m |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotpistol_shield_p1_suppression_on_close_kill`:

- `active_duration`: 1.5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_suppression_on_close_kill`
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

## (no in-game name) toughness_on_elite_kills

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_toughness_on_elite_kills`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| toughness | +18% | +22% | +26% | +30% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotpistol_shield_p1_toughness_on_elite_kills`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_toughness_on_elite_kills`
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

## Deathspitter

- Item: `content/items/traits/bespoke_shotpistol_shield_p1/increase_power_on_close_kill`
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_increase_power_on_close_kill`
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +5% Strength for 3.5s on Close Range Kill.
- Tier 2: +5.5% Strength for 3.5s on Close Range Kill.
- Tier 3: +6% Strength for 3.5s on Close Range Kill.
- Tier 4: +6.5% Strength for 3.5s on Close Range Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +5% | +5.5% | +6% | +6.5% |
| stacks | 5 | 5 | 5 | 5 |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotpistol_shield_p1_increase_power_on_close_kill_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_shotpistol_shield_p1_increase_power_on_close_kill_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 5
- `stat_buffs.power_level_modifier`: 0.05 / 0.055 / 0.06 / 0.065  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_increase_power_on_close_kill_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_shotpistol_shield_p1_increase_power_on_close_kill_child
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
| `stat_buffs.power_level_modifier` | 0.05 | 0.055 | 0.06 | 0.065 |

Tier overrides that are the same on every tier:

- `child_duration` = 3.5

---

## Fire Frenzy

- Item: `content/items/traits/bespoke_shotpistol_shield_p1/increase_close_damage_on_close_kill`
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_increase_close_damage_on_close_kill`
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Gain +7% Close Damage for 3.5 seconds after killing an enemy at close range, stacking 5 times.
- Tier 2: Gain +8% Close Damage for 3.5 seconds after killing an enemy at close range, stacking 5 times.
- Tier 3: Gain +9% Close Damage for 3.5 seconds after killing an enemy at close range, stacking 5 times.
- Tier 4: Gain +10% Close Damage for 3.5 seconds after killing an enemy at close range, stacking 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| close_damage | +7% | +8% | +9% | +10% |
| stacks | 5 | 5 | 5 | 5 |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotpistol_shield_p1_increase_close_damage_on_close_kill_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_shotpistol_shield_p1_increase_close_damage_on_close_kill_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 5
- `stat_buffs.damage_near`: 0.07 / 0.08 / 0.09 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_increase_close_damage_on_close_kill_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_shotpistol_shield_p1_increase_close_damage_on_close_kill_child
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
| `stat_buffs.damage_near` | 0.07 | 0.08 | 0.09 | 0.1 |

Tier overrides that are the same on every tier:

- `child_duration` = 3.5

---

## Full Bore

- Item: `content/items/traits/bespoke_shotpistol_shield_p1/power_bonus_on_hitting_single_enemy_with_all`
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_power_bonus_on_hitting_single_enemy_with_all`
- Mechanism: `proc_buff`, `triggered by on_shoot`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +14% Strength for 5s when every pellet in a shot hits the same enemy.
- Tier 2: +16% Strength for 5s when every pellet in a shot hits the same enemy.
- Tier 3: +18% Strength for 5s when every pellet in a shot hits the same enemy.
- Tier 4: +20% Strength for 5s when every pellet in a shot hits the same enemy.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +14% | +16% | +18% | +20% |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotpistol_shield_p1_power_bonus_on_hitting_single_enemy_with_all`:

- `active_duration`: 5
- `check_proc_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_shoot`: 1
- `proc_stat_buffs.power_level_modifier`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_power_bonus_on_hitting_single_enemy_with_all`
Template as defined in the game files (before any tier override):

- `active_duration` = 5
- `allow_proc_while_active` = true
- `check_proc_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_shoot` = 1
- `proc_stat_buffs.power_level_modifier` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.power_level_modifier` | 0.14 | 0.16 | 0.18 | 0.2 |

---

## High Voltage

- Item: `content/items/traits/bespoke_shotpistol_shield_p1/damage_bonus_vs_electrocuded`
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_damage_bonus_vs_electrocuted` (paired by placeholders and 5 families, because the item list does not name its template: check the numbers in game)
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: +10% Damage vs Electrocuted enemies.
- Tier 2: +15% Damage vs Electrocuted enemies.
- Tier 3: +20% Damage vs Electrocuted enemies.
- Tier 4: +25% Damage vs Electrocuted enemies.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +10% | +15% | +20% | +25% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotpistol_shield_p1_damage_bonus_vs_electrocuted`:

- `conditional_stat_buffs.damage_vs_electrocuted`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.damage_vs_electrocuted`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_damage_bonus_vs_electrocuted`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.damage_vs_electrocuted` = 0.5
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.damage_vs_electrocuted` | 0.1 | 0.15 | 0.2 | 0.25 |

---

## Man-Stopper

- Item: `content/items/traits/bespoke_shotpistol_shield_p1/cleave_on_crit`
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_cleave_on_crit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Increased Cleave on Critical Hit and gain +10% Ranged Attack Stagger.
- Tier 2: Increased Cleave on Critical Hit and gain +15% Ranged Attack Stagger.
- Tier 3: Increased Cleave on Critical Hit and gain +20% Ranged Attack Stagger.
- Tier 4: Increased Cleave on Critical Hit and gain +25% Ranged Attack Stagger.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| stagger | +10% | +15% | +20% | +25% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotpistol_shield_p1_cleave_on_crit`:

- `conditional_keywords[1]`: critical_hit_infinite_cleave
- `conditional_keywords_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.ranged_impact_modifier`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_cleave_on_crit`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_keywords[1]` = critical_hit_infinite_cleave
- `conditional_keywords_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.ranged_impact_modifier` = 0.05
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `max_stacks` = 1
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.ranged_impact_modifier` | 0.1 | 0.15 | 0.2 | 0.25 |

---

## No Respite

- Item: `content/items/traits/bespoke_shotpistol_shield_p1/damage_bonus_on_stagger_count`
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_stagger_count_bonus_damage` (paired by placeholders and 4 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_shotpistol_shield_p1_stagger_count_bonus_damage`:

- `conditional_stat_buffs.stagger_count_damage`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.stagger_count_damage`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_stagger_count_bonus_damage`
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

## Pinpointing target

- Item: `content/items/traits/bespoke_shotpistol_shield_p1/power_bonus_based_on_charge_time`
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_windup_increases_power` (paired by placeholders and 15 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_shoot`, `triggered by on_shoot_start`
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

Buff `weapon_trait_bespoke_shotpistol_shield_p1_increases_power_while_aiming`:

- `lerped_stat_buffs.power_level_modifier.max`: 0.25 / 0.3 / 0.35 / 0.4  (tier 1 / 2 / 3 / 4)
- `lerped_stat_buffs.power_level_modifier.min`: 0
- `max_stacks`: 1
- `proc_events.on_shoot`: 1
- `proc_events.on_shoot_start`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_increases_power_while_aiming`
Template as defined in the game files (before any tier override):

- `check_active_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2721))
- `class_name` = proc_buff
- `duration_per_step` = 1
- `lerp_t_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2704))
- `lerped_stat_buffs.power_level_modifier.max` = 1
- `lerped_stat_buffs.power_level_modifier.min` = 0
- `max_stacks` = 1
- `max_stacks_cap` = 1
- `num_steps_for_max_stat` = 10
- `predicted` = false
- `proc_events.on_shoot` = 1
- `proc_events.on_shoot_start` = 1
- `specific_proc_func.on_shoot` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2716))
- `specific_proc_func.on_shoot_start` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2712))
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2688))
- `update_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2727))
- `visual_stack_count` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2724))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `lerped_stat_buffs.power_level_modifier.max` | 0.25 | 0.3 | 0.35 | 0.4 |

Tier overrides that are the same on every tier:

- `duration_per_step` = 0.4
- `lerped_stat_buffs.power_level_modifier.min` = 0
- `num_steps_for_max_stat` = 5

---

## Run 'n' Gun

- Item: `content/items/traits/bespoke_shotpistol_shield_p1/allow_hipfire_while_sprinting`
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_hipfire_while_sprinting` (paired by placeholders and 15 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_shotpistol_shield_p1_hipfire_while_sprinting`:

- `conditional_keyword_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.damage_near`: 0.06 / 0.09 / 0.12 / 0.15  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `keywords[1]`: allow_hipfire_during_sprint
- `stat_buffs.spread_modifier`: -0.3

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_hipfire_while_sprinting`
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

## Scattershot

- Item: `content/items/traits/bespoke_shotpistol_shield_p1/crit_chance_on_hitting_multiple_with_one_shot`
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_crit_chance_on_hitting_multiple_with_one_shot`
- Mechanism: `adds a child stack on on_shoot`, `triggered by on_shoot`, `weapon_trait_activated_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +6% Critical Chance for each Enemy Hit by your previous attack. Stacks 5 times.
- Tier 2: +8% Critical Chance for each Enemy Hit by your previous attack. Stacks 5 times.
- Tier 3: +10% Critical Chance for each Enemy Hit by your previous attack. Stacks 5 times.
- Tier 4: +12% Critical Chance for each Enemy Hit by your previous attack. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +6% | +8% | +10% | +12% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotpistol_shield_p1_crit_chance_on_hitting_multiple_with_one_shot_parent`:

- `add_child_proc_events.on_shoot`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1607))
- `child_buff_template`: weapon_trait_bespoke_shotpistol_shield_p1_crit_chance_on_hitting_multiple_with_one_shot_child
- `clear_child_stacks_proc_events.on_action_start`: true
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.ranged_critical_strike_chance`: 0.06 / 0.08 / 0.1 / 0.12  (tier 1 / 2 / 3 / 4)
- `max_stacks`: 1
- `proc_events.on_shoot`: 1
- `specific_check_proc_funcs.on_action_start`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1619))
- `stacks_to_remove`: 5

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_crit_chance_on_hitting_multiple_with_one_shot_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_shoot` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1602))
- `add_child_proc_events.on_shoot` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1607))
- `child_buff_template` = weapon_trait_bespoke_shotpistol_shield_p1_crit_chance_on_hitting_multiple_with_one_shot_child
- `class_name` = weapon_trait_activated_parent_proc_buff
- `clear_child_stacks_proc_events.on_action_start` = true
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_shoot` = 1
- `specific_check_proc_funcs.on_action_start` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1619))
- `stack_offset` = -1
- `stacks_to_remove` = 5
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1594))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.ranged_critical_strike_chance` | 0.06 | 0.08 | 0.1 | 0.12 |

---

## Speedload

- Item: `content/items/traits/bespoke_shotpistol_shield_p1/reload_speed_on_slide`
- Trait template: `weapon_trait_bespoke_shotpistol_shield_p1_reload_speed_on_slide`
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

Buff `weapon_trait_bespoke_shotpistol_shield_p1_reload_speed_on_slide_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_shotpistol_shield_p1_reload_speed_on_slide_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 5
- `stat_buffs.reload_speed`: 0.07 / 0.08 / 0.09 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_shotpistol_shield_p1_reload_speed_on_slide_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_shotpistol_shield_p1_reload_speed_on_slide_child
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
