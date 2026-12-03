# ogryn_thumper_p1

Kind: ranged. Weapons in the game files: `ogryn_thumper_p1_m1`, `ogryn_thumper_p1_m2` (Lorenz Mk VI Rumbler), `ogryn_thumper_p1_m3`.

9 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Blaze Away

- Item: `content/items/traits/bespoke_thumper_p1/power_bonus_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_ogryn_thumper_p1_power_bonus_on_continuous_fire`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +6% Strength for every shot fired during continuous fire. Stacks 5 times.
- Tier 2: +7% Strength for every shot fired during continuous fire. Stacks 5 times.
- Tier 3: +8% Strength for every shot fired during continuous fire. Stacks 5 times.
- Tier 4: +9% Strength for every shot fired during continuous fire. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| ammo | 10% | 10% | 10% | 10% |
| power_level | +6% | +7% | +8% | +9% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_thumper_p1_power_bonus_on_continuous_fire`:

- `conditional_stat_buffs.power_level_modifier`: 0.02
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.power_level_modifier`: 0.06 / 0.07 / 0.08 / 0.09  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_thumper_p1_power_bonus_on_continuous_fire`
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
| `stat_buffs.power_level_modifier` | 0.06 | 0.07 | 0.08 | 0.09 |

---

## Expansive

- Item: `content/items/traits/bespoke_thumper_p1/weapon_special_power_bonus_after_one_shots`
- Trait template: `weapon_trait_bespoke_ogryn_thumper_p1_weapon_special_power_bonus_after_one_shots`
- Mechanism: `proc_buff`, `triggered by on_shoot`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +30%Melee Strength for  3.5s on Hitting 3+ Enemies with a Ranged Attack.
- Tier 2: +34%Melee Strength for  3.5s on Hitting 3+ Enemies with a Ranged Attack.
- Tier 3: +38%Melee Strength for  3.5s on Hitting 3+ Enemies with a Ranged Attack.
- Tier 4: +42%Melee Strength for  3.5s on Hitting 3+ Enemies with a Ranged Attack.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| num_hits | 3 | 3 | 3 | 3 |
| power_level | +30% | +34% | +38% | +42% |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_thumper_p1_weapon_special_power_bonus_after_one_shots`:

- `active_duration`: 3.5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `max_stacks`: 1
- `proc_events.on_shoot`: 1
- `proc_stat_buffs.melee_power_level_modifier`: 0.3 / 0.34 / 0.38 / 0.42  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_thumper_p1_weapon_special_power_bonus_after_one_shots`
Template as defined in the game files (before any tier override):

- `active_duration` = 4
- `allow_proc_while_active` = true
- `buff_data.required_num_hits` = 3
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_shoot` = 1
- `proc_stat_buffs.melee_power_level_modifier` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.melee_power_level_modifier` | 0.3 | 0.34 | 0.38 | 0.42 |

Tier overrides that are the same on every tier:

- `active_duration` = 3.5

---

## Full Bore

- Item: `content/items/traits/bespoke_thumper_p1/power_bonus_on_hitting_single_enemy_with_all`
- Trait template: `weapon_trait_bespoke_ogryn_thumper_p1_power_bonus_on_hitting_single_enemy_with_all`
- Mechanism: `proc_buff`, `triggered by on_shoot`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +18% Strength for 5s when every pellet in a shot hits the same enemy.
- Tier 2: +22% Strength for 5s when every pellet in a shot hits the same enemy.
- Tier 3: +26% Strength for 5s when every pellet in a shot hits the same enemy.
- Tier 4: +30% Strength for 5s when every pellet in a shot hits the same enemy.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +18% | +22% | +26% | +30% |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_thumper_p1_power_bonus_on_hitting_single_enemy_with_all`:

- `active_duration`: 5
- `check_proc_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_shoot`: 1
- `proc_stat_buffs.power_level_modifier`: 0.18 / 0.22 / 0.26 / 0.3  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_thumper_p1_power_bonus_on_hitting_single_enemy_with_all`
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
| `proc_stat_buffs.power_level_modifier` | 0.18 | 0.22 | 0.26 | 0.3 |

---

## Inspiring Barrage

- Item: `content/items/traits/bespoke_thumper_p1/toughness_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_ogryn_thumper_p1_toughness_on_continuous_fire`
- Mechanism: `proc_buff`, `triggered by on_ammo_consumed`, `triggered by on_shoot_finish`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +1% Toughness for every shot fired during continuous fire. Stacks 5 times.
- Tier 2: +2% Toughness for every shot fired during continuous fire. Stacks 5 times.
- Tier 3: +3% Toughness for every shot fired during continuous fire. Stacks 5 times.
- Tier 4: +4% Toughness for every shot fired during continuous fire. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| ammo | 10% | 10% | 10% | 10% |
| stacks | 5 | 5 | 5 | 5 |
| toughness | +1% | +2% | +3% | +4% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_thumper_p1_toughness_on_continuous_fire`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_ammo_consumed`: 1
- `proc_events.on_shoot_finish`: 1
- `specific_check_proc_funcs.on_ammo_consumed`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2004))
- `specific_check_proc_funcs.on_shoot_finish`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2015))

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_thumper_p1_toughness_on_continuous_fire`
Template as defined in the game files (before any tier override):

- `always_show_in_hud` = true
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hud_always_show_stacks` = true
- `predicted` = false
- `proc_events.on_ammo_consumed` = 1
- `proc_events.on_shoot_finish` = 1
- `show_in_hud_if_slot_is_wielded` = true
- `specific_check_proc_funcs.on_ammo_consumed` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2004))
- `specific_check_proc_funcs.on_shoot_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2015))
- `specific_proc_func.on_ammo_consumed` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2020))
- `specific_proc_func.on_shoot_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2027))
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1897))
- `toughness_fixed_percentage` = 0.1
- `use_combo` = true
- `visual_stack_count` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2031))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `toughness_fixed_percentage` | 0.01 | 0.02 | 0.03 | 0.04 |

---

## Pierce

- Item: `content/items/traits/bespoke_thumper_p1/pass_past_armor_on_weapon_special`
- Trait template: `weapon_trait_bespoke_ogryn_thumper_p1_pass_past_armor_on_weapon_special`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: Special Attacks gain +10% Stagger and ignore Hit Mass Bonus from Armour.
- Tier 2: Special Attacks gain +15% Stagger and ignore Hit Mass Bonus from Armour.
- Tier 3: Special Attacks gain +20% Stagger and ignore Hit Mass Bonus from Armour.
- Tier 4: Special Attacks gain +25% Stagger and ignore Hit Mass Bonus from Armour.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| stagger | +10% | +15% | +20% | +25% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_thumper_p1_pass_past_armor_on_weapon_special`:

- `conditional_keywords[1]`: use_reduced_hit_mass
- `conditional_keywords[2]`: ignore_armor_aborts_attack
- `conditional_stat_buffs.melee_impact_modifier`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.melee_impact_modifier`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_thumper_p1_pass_past_armor_on_weapon_special`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_keywords[1]` = use_reduced_hit_mass
- `conditional_keywords[2]` = ignore_armor_aborts_attack
- `conditional_stat_buffs.melee_impact_modifier` = 0.05
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_impact_modifier` | 0.1 | 0.15 | 0.2 | 0.25 |

---

## Punishing Fire

- Item: `content/items/traits/bespoke_thumper_p1/shot_power_bonus_after_weapon_special_cleave`
- Trait template: `weapon_trait_bespoke_ogryn_thumper_p1_shot_power_bonus_after_weapon_special_cleave`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +6% Strength bonus on your ranged attack for 3 seconds after cleaving through several enemies with your weapon's special attack.
- Tier 2: +9% Strength bonus on your ranged attack for 3 seconds after cleaving through several enemies with your weapon's special attack.
- Tier 3: +12% Strength bonus on your ranged attack for 3 seconds after cleaving through several enemies with your weapon's special attack.
- Tier 4: +15% Strength bonus on your ranged attack for 3 seconds after cleaving through several enemies with your weapon's special attack.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +6% | +9% | +12% | +15% |
| time | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_thumper_p1_shot_power_bonus_after_weapon_special_cleave`:

- `active_duration`: 3
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.ranged_power_level_modifier`: 0.06 / 0.09 / 0.12 / 0.15  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_thumper_p1_shot_power_bonus_after_weapon_special_cleave`
Template as defined in the game files (before any tier override):

- `active_duration` = 3
- `allow_proc_while_active` = true
- `buff_data.required_num_hits` = 3
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_stat_buffs.ranged_power_level_modifier` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.ranged_power_level_modifier` | 0.06 | 0.09 | 0.12 | 0.15 |

Tier overrides that are the same on every tier:

- `buff_data.required_num_hits` = 3

---

## Run 'n' Gun

- Item: `content/items/traits/bespoke_thumper_p1/allow_hipfire_while_sprinting`
- Trait template: `weapon_trait_bespoke_ogryn_thumper_p1_hipfire_while_sprinting` (paired by placeholders and 15 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_ogryn_thumper_p1_hipfire_while_sprinting`:

- `conditional_keyword_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.damage_near`: 0.06 / 0.09 / 0.12 / 0.15  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `keywords[1]`: allow_hipfire_during_sprint
- `stat_buffs.spread_modifier`: -0.3

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_thumper_p1_hipfire_while_sprinting`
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

## Surgical

- Item: `content/items/traits/bespoke_thumper_p1/crit_chance_based_on_aim_time`
- Trait template: `weapon_trait_bespoke_ogryn_thumper_p1_crit_chance_based_on_aim_time`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +10% Critical Chance for every 0.35 second while aiming. Stacks 10 times. Discharges all stacks upon firing.
- Tier 2: +10% Critical Chance for every 0.3 second while aiming. Stacks 10 times. Discharges all stacks upon firing.
- Tier 3: +10% Critical Chance for every 0.25 second while aiming. Stacks 10 times. Discharges all stacks upon firing.
- Tier 4: +10% Critical Chance for every 0.2 second while aiming. Stacks 10 times. Discharges all stacks upon firing.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +10% | +10% | +10% | +10% |
| stacks | 10 | 10 | 10 | 10 |
| time | 0.35 | 0.3 | 0.25 | 0.2 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_thumper_p1_crit_chance_based_on_aim_time`:

- `conditional_stat_buffs.critical_strike_chance`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.critical_strike_chance`: 0.1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_thumper_p1_crit_chance_based_on_aim_time`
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
| `duration_per_stack` | 0.35 | 0.3 | 0.25 | 0.2 |

Tier overrides that are the same on every tier:

- `stat_buffs.critical_strike_chance` = 0.1

---

## Terrifying Barrage

- Item: `content/items/traits/bespoke_thumper_p1/suppression_on_close_kill`
- Trait template: `weapon_trait_bespoke_ogryn_thumper_p1_suppression_on_close_kill`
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

Buff `weapon_trait_bespoke_ogryn_thumper_p1_suppression_on_close_kill`:

- `active_duration`: 1.5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_thumper_p1_suppression_on_close_kill`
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
