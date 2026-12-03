# shotgun_p2

Kind: ranged. Weapons in the game files: `shotgun_p2_m1`, `shotgun_p2_m3`.

12 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## (no in-game name) crit_chance_on_reload

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_shotgun_p2_crit_chance_on_reload`
- Mechanism: `proc_buff`, `triggered by on_reload`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +7.5% | +10% | +12.5% | +15% |
| time | 500% | 500% | 500% | 500% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotgun_p2_crit_chance_on_reload`:

- `active_duration`: 5
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_reload`: 1
- `proc_stat_buffs.ranged_critical_strike_chance`: 0.075 / 0.1 / 0.125 / 0.15  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_shotgun_p2_crit_chance_on_reload`
Template as defined in the game files (before any tier override):

- `active_duration` = 5
- `allow_proc_while_active` = true
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_reload` = 1
- `proc_stat_buffs.ranged_critical_strike_chance` = 0.01

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.ranged_critical_strike_chance` | 0.075 | 0.1 | 0.125 | 0.15 |

---

## (no in-game name) increase_close_damage_on_close_kill

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_shotgun_p2_increase_close_damage_on_close_kill`
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| close_damage | +7% | +8% | +9% | +10% |
| stacks | 5 | 5 | 5 | 5 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotgun_p2_increase_close_damage_on_close_kill_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_shotgun_p2_increase_close_damage_on_close_kill_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 5
- `stat_buffs.damage_near`: 0.07 / 0.08 / 0.09 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_shotgun_p2_increase_close_damage_on_close_kill_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_shotgun_p2_increase_close_damage_on_close_kill_child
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

- `child_duration` = 5

---

## Both Barrels

- Item: `content/items/traits/bespoke_shotgun_p2/reload_speed_on_ranged_weapon_special_kill`
- Trait template: `weapon_trait_bespoke_shotgun_p2_reload_speed_on_ranged_weapon_special_kill`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Killing an enemy by firing both barrels makes your next Reload +40% faster.
- Tier 2: Killing an enemy by firing both barrels makes your next Reload +50% faster.
- Tier 3: Killing an enemy by firing both barrels makes your next Reload +60% faster.
- Tier 4: Killing an enemy by firing both barrels makes your next Reload +70% faster.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| reload_speed | +40% | +50% | +60% | +70% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotgun_p2_reload_speed_on_ranged_weapon_special_kill`:

- `check_proc_func`: `check_proc_functions.on_ranged_kill` ([source](functions.md#h-check_proc_functions-on_ranged_kill))
- `conditional_stat_buffs.reload_speed`: 0.4 / 0.5 / 0.6 / 0.7  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: function ([source](functions.md#f-weapon_traits_bespoke_shotgun_p2_buff_templates-77))
- `max_stacks`: 1
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_shotgun_p2_reload_speed_on_ranged_weapon_special_kill`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.on_ranged_kill` ([source](functions.md#h-check_proc_functions-on_ranged_kill))
- `class_name` = proc_buff
- `conditional_stat_buffs.reload_speed` = 0.5
- `conditional_stat_buffs_func` = function ([source](functions.md#f-weapon_traits_bespoke_shotgun_p2_buff_templates-77))
- `force_predicted_proc` = true
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_shotgun_p2_buff_templates-67))
- `start_func` = function ([source](functions.md#f-weapon_traits_bespoke_shotgun_p2_buff_templates-57))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.reload_speed` | 0.4 | 0.5 | 0.6 | 0.7 |

---

## Deathspitter

- Item: `content/items/traits/bespoke_shotgun_p2/increase_power_on_close_kill`
- Trait template: `weapon_trait_bespoke_shotgun_p2_increase_power_on_close_kill`
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +5% Strength for 5s on Close Range Kill.
- Tier 2: +5.5% Strength for 5s on Close Range Kill.
- Tier 3: +6% Strength for 5s on Close Range Kill.
- Tier 4: +6.5% Strength for 5s on Close Range Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +5% | +5.5% | +6% | +6.5% |
| stacks | 5 | 5 | 5 | 5 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotgun_p2_increase_power_on_close_kill_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_shotgun_p2_increase_power_on_close_kill_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 5
- `stat_buffs.power_level_modifier`: 0.05 / 0.055 / 0.06 / 0.065  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_shotgun_p2_increase_power_on_close_kill_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_shotgun_p2_increase_power_on_close_kill_child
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

- `child_duration` = 5

---

## Flechette

- Item: `content/items/traits/bespoke_shotgun_p2/bleed_on_crit`
- Trait template: `weapon_trait_bespoke_shotgun_p2_bleed_on_crit`
- Mechanism: `proc_buff`, `triggered by on_pellet_hits`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: 3 Bleed Stacks on Critical Hit.
- Tier 2: 4 Bleed Stacks on Critical Hit.
- Tier 3: 5 Bleed Stacks on Critical Hit.
- Tier 4: 6 Bleed Stacks on Critical Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| stacks | 3 | 4 | 5 | 6 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotgun_p2_bleed_on_crit`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_pellet_hits`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_shotgun_p2_bleed_on_crit`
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

## Full Bore

- Item: `content/items/traits/bespoke_shotgun_p2/power_bonus_on_hitting_single_enemy_with_all`
- Trait template: `weapon_trait_bespoke_shotgun_p2_power_bonus_on_hitting_single_enemy_with_all`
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

Buff `weapon_trait_bespoke_shotgun_p2_power_bonus_on_hitting_single_enemy_with_all`:

- `active_duration`: 5
- `check_proc_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_shoot`: 1
- `proc_stat_buffs.power_level_modifier`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_shotgun_p2_power_bonus_on_hitting_single_enemy_with_all`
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

## Hit & Run

- Item: `content/items/traits/bespoke_shotgun_p2/count_as_dodge_vs_ranged_on_close_kill`
- Trait template: `weapon_trait_bespoke_shotgun_p2_count_as_dodge_vs_ranged_on_close_kill`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Immune to Ranged Attacks for 0.7s on Close Range Kill.
- Tier 2: Immune to Ranged Attacks for 0.8s on Close Range Kill.
- Tier 3: Immune to Ranged Attacks for 0.9s on Close Range Kill.
- Tier 4: Immune to Ranged Attacks for 1s on Close Range Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| time | 0.7 | 0.8 | 0.9 | 1 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotgun_p2_count_as_dodge_vs_ranged_on_close_kill`:

- `active_duration`: 0.7 / 0.8 / 0.9 / 1  (tier 1 / 2 / 3 / 4)
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `proc_events.on_hit`: 1
- `proc_keywords[1]`: count_as_dodge_vs_ranged

### Full buff templates

#### Buff `weapon_trait_bespoke_shotgun_p2_count_as_dodge_vs_ranged_on_close_kill`
Template as defined in the game files (before any tier override):

- `active_duration` = 2
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_keywords[1]` = count_as_dodge_vs_ranged

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `active_duration` | 0.7 | 0.8 | 0.9 | 1 |

---

## Man-Stopper

- Item: `content/items/traits/bespoke_shotgun_p2/cleave_on_crit`
- Trait template: `weapon_trait_bespoke_shotgun_p2_cleave_on_crit`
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

Buff `weapon_trait_bespoke_shotgun_p2_cleave_on_crit`:

- `conditional_keywords[1]`: critical_hit_infinite_cleave
- `conditional_keywords_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.ranged_impact_modifier`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_shotgun_p2_cleave_on_crit`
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

## Run 'n' Gun

- Item: `content/items/traits/bespoke_shotgun_p2/allow_hipfire_while_sprinting`
- Trait template: `weapon_trait_bespoke_shotgun_p2_hipfire_while_sprinting` (paired by placeholders and 15 families, because the item list does not name its template: check the numbers in game)
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: You can Hipfire with this weapon while Sprinting. +6% Close Damage while Sprinting. Also reduces weapon spread at all times by -10%.
- Tier 2: You can Hipfire with this weapon while Sprinting. +9% Close Damage while Sprinting. Also reduces weapon spread at all times by -10%.
- Tier 3: You can Hipfire with this weapon while Sprinting. +12% Close Damage while Sprinting. Also reduces weapon spread at all times by -10%.
- Tier 4: You can Hipfire with this weapon while Sprinting. +15% Close Damage while Sprinting. Also reduces weapon spread at all times by -10%.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage_near | +6% | +9% | +12% | +15% |
| weapon_spread | -10% | -10% | -10% | -10% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotgun_p2_hipfire_while_sprinting`:

- `conditional_keyword_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.damage_near`: 0.06 / 0.09 / 0.12 / 0.15  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `keywords[1]`: allow_hipfire_during_sprint
- `stat_buffs.spread_modifier`: -0.1

### Full buff templates

#### Buff `weapon_trait_bespoke_shotgun_p2_hipfire_while_sprinting`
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

- `stat_buffs.spread_modifier` = -0.1

---

## Scattershot

- Item: `content/items/traits/bespoke_shotgun_p2/crit_chance_on_hitting_multiple_with_one_shot`
- Trait template: `weapon_trait_bespoke_shotgun_p2_crit_chance_on_hitting_multiple_with_one_shot`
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

Buff `weapon_trait_bespoke_shotgun_p2_crit_chance_on_hitting_multiple_with_one_shot_parent`:

- `add_child_proc_events.on_shoot`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1607))
- `child_buff_template`: weapon_trait_bespoke_shotgun_p2_crit_chance_on_hitting_multiple_with_one_shot_child
- `clear_child_stacks_proc_events.on_action_start`: true
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.ranged_critical_strike_chance`: 0.06 / 0.08 / 0.1 / 0.12  (tier 1 / 2 / 3 / 4)
- `max_stacks`: 1
- `proc_events.on_shoot`: 1
- `specific_check_proc_funcs.on_action_start`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1619))
- `stacks_to_remove`: 5

### Full buff templates

#### Buff `weapon_trait_bespoke_shotgun_p2_crit_chance_on_hitting_multiple_with_one_shot_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_shoot` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1602))
- `add_child_proc_events.on_shoot` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1607))
- `child_buff_template` = weapon_trait_bespoke_shotgun_p2_crit_chance_on_hitting_multiple_with_one_shot_child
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

- Item: `content/items/traits/bespoke_shotgun_p2/reload_speed_on_slide`
- Trait template: `weapon_trait_bespoke_shotgun_p2_reload_speed_on_slide`
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +7% Reload Speed for 3 seconds after Close Kill. Stacks 5 times.
- Tier 2: +8% Reload Speed for 3 seconds after Close Kill. Stacks 5 times.
- Tier 3: +9% Reload Speed for 3 seconds after Close Kill. Stacks 5 times.
- Tier 4: +10% Reload Speed for 3 seconds after Close Kill. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| reload_speed | +7% | +8% | +9% | +10% |
| stacks | 5 | 5 | 5 | 5 |
| time | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_shotgun_p2_reload_speed_on_slide_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_shotgun_p2_reload_speed_on_slide_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 5
- `stat_buffs.reload_speed`: 0.07 / 0.08 / 0.09 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_shotgun_p2_reload_speed_on_slide_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_shotgun_p2_reload_speed_on_slide_child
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

- `child_duration` = 3

---

## Terrifying Barrage

- Item: `content/items/traits/bespoke_shotgun_p2/suppression_on_close_kill`
- Trait template: `weapon_trait_bespoke_shotgun_p2_suppression_on_close_kill`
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

Buff `weapon_trait_bespoke_shotgun_p2_suppression_on_close_kill`:

- `active_duration`: 1.5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_shotgun_p2_suppression_on_close_kill`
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
