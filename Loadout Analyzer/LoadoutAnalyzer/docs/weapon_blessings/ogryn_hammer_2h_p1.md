# ogryn_hammer_2h_p1

Kind: melee. Weapons in the game files: `ogryn_hammer_2h_p1_m1` (Krourk Mk IIa Cruncher).

8 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## All or Nothing

- Item: `content/items/traits/bespoke_ogryn_hammer_2h_p1/power_bonus_scaled_on_stamina`
- Trait template: `weapon_trait_bespoke_ogryn_hammer_2h_p1_power_bonus_scaled_on_stamina`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Up to +15% Strength, as Stamina depletes.
- Tier 2: Up to +20% Strength, as Stamina depletes.
- Tier 3: Up to +25% Strength, as Stamina depletes.
- Tier 4: Up to +30% Strength, as Stamina depletes.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +15% | +20% | +25% | +30% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_hammer_2h_p1_power_bonus_scaled_on_stamina`:

- `conditional_stat_buffs.melee_power_level_modifier`: 0.03 / 0.04 / 0.05 / 0.06  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs.power_level_modifier`: 0.1
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_hammer_2h_p1_power_bonus_scaled_on_stamina`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_hammer_2h_p1_buff_templates-21))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.power_level_modifier` = 0.1
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-791))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-786))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.melee_power_level_modifier` | 0.03 | 0.04 | 0.05 | 0.06 |

---

## Execution

- Item: `content/items/traits/bespoke_ogryn_hammer_2h_p1/damage_vs_stagger`
- Trait template: `weapon_trait_bespoke_ogryn_hammer_2h_p1_stagger_bonus_damage` (paired by placeholders and 5 families, because the item list does not name its template: check the numbers in game)
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: +5% Damage Bonus vs Staggered enemies.
- Tier 2: +10% Damage Bonus vs Staggered enemies.
- Tier 3: +15% Damage Bonus vs Staggered enemies.
- Tier 4: +20% Damage Bonus vs Staggered enemies.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| vs_stagger | +5% | +10% | +15% | +20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_hammer_2h_p1_stagger_bonus_damage`:

- `conditional_stat_buffs.damage_vs_staggered`: 0.2
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.damage_vs_staggered`: 0.05 / 0.1 / 0.15 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_hammer_2h_p1_stagger_bonus_damage`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.damage_vs_staggered` = 0.2
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.damage_vs_staggered` | 0.05 | 0.1 | 0.15 | 0.2 |

---

## Hammerblow

- Item: `content/items/traits/bespoke_ogryn_hammer_2h_p1/stacking_increase_impact_on_hit`
- Trait template: `weapon_trait_bespoke_ogryn_hammer_2h_p1_stacking_increase_impact_on_hit`
- Mechanism: `adds a child stack on on_hit`, `triggered by on_hit`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +19% Impact for 3.5s on Hit. Stacks 5 times.
- Tier 2: +21% Impact for 3.5s on Hit. Stacks 5 times.
- Tier 3: +23% Impact for 3.5s on Hit. Stacks 5 times.
- Tier 4: +25% Impact for 3.5s on Hit. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| impact | +19% | +21% | +23% | +25% |
| stacks | 5 | 5 | 5 | 5 |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_hammer_2h_p1_stacking_increase_impact_on_hit_parent`:

- `add_child_proc_events.on_hit`: 1
- `check_proc_func`: `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template`: weapon_trait_bespoke_ogryn_hammer_2h_p1_stacking_increase_impact_on_hit_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 5
- `stat_buffs.melee_impact_modifier`: 0.19 / 0.21 / 0.23 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_hammer_2h_p1_stacking_increase_impact_on_hit_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_hit` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template` = weapon_trait_bespoke_ogryn_hammer_2h_p1_stacking_increase_impact_on_hit_child
- `child_duration` = 3.5
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `stacks_to_remove` = 5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_impact_modifier` | 0.19 | 0.21 | 0.23 | 0.25 |

Tier overrides that are the same on every tier:

- `child_duration` = 3.5

---

## Limbsplitter

- Item: `content/items/traits/bespoke_ogryn_hammer_2h_p1/power_bonus_on_first_attack`
- Trait template: `weapon_trait_bespoke_ogryn_hammer_2h_p1_power_bonus_on_first_attack`
- Mechanism: `triggered by on_hit`, `weapon_trait_proc_conditional_switch_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +17.5% Strength on your First Attack every 2 seconds.
- Tier 2: +20% Strength on your First Attack every 2 seconds.
- Tier 3: +22.5% Strength on your First Attack every 2 seconds.
- Tier 4: +25% Strength on your First Attack every 2 seconds.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| cooldown | 2 | 2 | 2 | 2 |
| power_level | +17.5% | +20% | +22.5% | +25% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_hammer_2h_p1_power_bonus_on_first_attack`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_switch_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-965))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_hammer_2h_p1_power_bonus_on_first_attack`
Template as defined in the game files (before any tier override):

- `always_show_in_hud` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = weapon_trait_proc_conditional_switch_buff
- `conditional_hud_data[1].force_negative_frame` = false
- `conditional_hud_data[1].is_active` = true
- `conditional_hud_data[2].force_negative_frame` = false
- `conditional_hud_data[2].is_active` = false
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_switch_stat_buffs[1].melee_power_level_modifier` = 0.6
- `conditional_switch_stat_buffs_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-965))
- `duration_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-984))
- `force_predicted_proc` = true
- `no_power_duration` = 5
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-941))
- `show_in_hud_if_slot_is_wielded` = true
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-949))
- `update_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-956))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_switch_stat_buffs[1].melee_power_level_modifier` | 0.175 | 0.2 | 0.225 | 0.25 |

Tier overrides that are the same on every tier:

- `no_power_duration` = 2

---

## Shock & Awe

- Item: `content/items/traits/bespoke_ogryn_hammer_2h_p1/hit_mass_consumption_reduction_on_kill`
- Trait template: `weapon_trait_bespoke_ogryn_hammer_2h_p1_hit_mass_consumption_reduction_on_kill`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: -30% Enemy Hit Mass for 3s on Kill. 
- Tier 2: -40% Enemy Hit Mass for 3s on Kill. 
- Tier 3: -50% Enemy Hit Mass for 3s on Kill. 
- Tier 4: -60% Enemy Hit Mass for 3s on Kill. 

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| hit_mass | -30% | -40% | -50% | -60% |
| stacks | 5 | 5 | 5 | 5 |
| time | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_hammer_2h_p1_hit_mass_consumption_reduction_on_kill`:

- `active_duration`: 3
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.consumed_hit_mass_modifier`: 0.5
- `stat_buffs.consumed_hit_mass_modifier`: 0.7 / 0.6 / 0.5 / 0.4  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_hammer_2h_p1_hit_mass_consumption_reduction_on_kill`
Template as defined in the game files (before any tier override):

- `active_duration` = 3
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_stat_buffs.consumed_hit_mass_modifier` = 0.5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.consumed_hit_mass_modifier` | 0.7 | 0.6 | 0.5 | 0.4 |

---

## Slow and Steady

- Item: `content/items/traits/bespoke_ogryn_hammer_2h_p1/toughness_on_hit_based_on_charge_time`
- Trait template: `weapon_trait_bespoke_ogryn_hammer_2h_p1_toughness_on_hit_based_on_charge_time`
- Mechanism: `adds a child stack on on_windup_trigger`, `triggered by on_action_start`, `triggered by on_hit`, `triggered by on_sweep_finish`, `triggered by on_wield`, `triggered by on_windup_trigger`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Recover +5% toughness when hitting an enemy with a heavy attack, based on charge time.
- Tier 2: Recover +6% toughness when hitting an enemy with a heavy attack, based on charge time.
- Tier 3: Recover +7% toughness when hitting an enemy with a heavy attack, based on charge time.
- Tier 4: Recover +8% toughness when hitting an enemy with a heavy attack, based on charge time.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| toughness | +5% | +6% | +7% | +8% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_hammer_2h_p1_toughness_on_hit_based_on_charge_time`:

- `add_child_proc_events.on_windup_trigger`: 1
- `check_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `child_buff_template`: weapon_trait_bespoke_ogryn_hammer_2h_p1_toughness_on_hit_based_on_charge_time_visual_stack_count
- `clear_child_stacks_proc_events.on_hit`: true
- `clear_child_stacks_proc_events.on_sweep_finish`: true
- `clear_child_stacks_proc_events.on_wield`: true
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_action_start`: 1
- `proc_events.on_hit`: 1
- `proc_events.on_sweep_finish`: 1
- `proc_events.on_wield`: 1
- `proc_events.on_windup_trigger`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_hammer_2h_p1_toughness_on_hit_based_on_charge_time`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_windup_trigger` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `child_buff_template` = weapon_trait_bespoke_ogryn_hammer_2h_p1_toughness_on_hit_based_on_charge_time_visual_stack_count
- `class_name` = weapon_trait_parent_proc_buff
- `clear_child_stacks_proc_events.on_hit` = true
- `clear_child_stacks_proc_events.on_sweep_finish` = true
- `clear_child_stacks_proc_events.on_wield` = true
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_action_start` = 1
- `proc_events.on_hit` = 1
- `proc_events.on_sweep_finish` = 1
- `proc_events.on_wield` = 1
- `proc_events.on_windup_trigger` = 1
- `show_in_hud_if_slot_is_wielded` = true
- `specific_proc_func.on_hit` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_hammer_2h_p1_buff_templates-48))
- `specific_proc_func.on_sweep_finish` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_hammer_2h_p1_buff_templates-61))
- `specific_proc_func.on_wield` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_hammer_2h_p1_buff_templates-64))
- `specific_proc_func.on_windup_trigger` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_hammer_2h_p1_buff_templates-45))
- `toughness_fixed_percentage` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `toughness_fixed_percentage` | 0.05 | 0.06 | 0.07 | 0.08 |

---

## Take a Swing

- Item: `content/items/traits/bespoke_ogryn_hammer_2h_p1/increased_weakspot_damage_on_push`
- Trait template: `weapon_trait_bespoke_ogryn_hammer_2h_p1_increased_weakspot_damage_on_push`
- Mechanism: `proc_buff`, `triggered by on_push_finish`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +45% Weak Spot Damage for 6 seconds on Pushing Enemies.
- Tier 2: +50% Weak Spot Damage for 6 seconds on Pushing Enemies.
- Tier 3: +55% Weak Spot Damage for 6 seconds on Pushing Enemies.
- Tier 4: +60% Weak Spot Damage for 6 seconds on Pushing Enemies.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +45% | +50% | +55% | +60% |
| time | 6 | 6 | 6 | 6 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_hammer_2h_p1_increased_weakspot_damage_on_push`:

- `active_duration`: 6
- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_ogryn_hammer_2h_p1_buff_templates-147))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_push_finish`: 1
- `proc_stat_buffs.weakspot_damage`: 0.45 / 0.5 / 0.55 / 0.6  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_hammer_2h_p1_increased_weakspot_damage_on_push`
Template as defined in the game files (before any tier override):

- `active_duration` = 6
- `allow_proc_while_active` = true
- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_hammer_2h_p1_buff_templates-147))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_push_finish` = 1
- `proc_stat_buffs.weakspot_damage` = 0.01

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.weakspot_damage` | 0.45 | 0.5 | 0.55 | 0.6 |

---

## Unstoppable Force

- Item: `content/items/traits/bespoke_ogryn_hammer_2h_p1/pass_past_armor_on_heavy_attack`
- Trait template: `weapon_trait_bespoke_ogryn_hammer_2h_p1_pass_past_armor_on_heavy_attack`
- Mechanism: `proc_buff`, `triggered by on_sweep_finish`, `triggered by on_sweep_start`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Fully Charged Heavy Attacks ignore Enemy Hit Mass and have +2.5% Damage.
- Tier 2: Fully Charged Heavy Attacks ignore Enemy Hit Mass and have +5% Damage.
- Tier 3: Fully Charged Heavy Attacks ignore Enemy Hit Mass and have +7.5% Damage.
- Tier 4: Fully Charged Heavy Attacks ignore Enemy Hit Mass and have +10% Damage.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +2.5% | +5% | +7.5% | +10% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_hammer_2h_p1_pass_past_armor_on_heavy_attack`:

- `conditional_keywords[1]`: ignore_armor_aborts_attack
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: function ([source](functions.md#f-weapon_traits_bespoke_ogryn_hammer_2h_p1_buff_templates-117))
- `keywords[1]`: fully_charged_attacks_infinite_cleave
- `proc_events.on_sweep_finish`: 1
- `proc_events.on_sweep_start`: 1
- `stat_buffs.melee_fully_charged_damage`: 0.025 / 0.05 / 0.075 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_hammer_2h_p1_pass_past_armor_on_heavy_attack`
Template as defined in the game files (before any tier override):

- `check_active_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_hammer_2h_p1_buff_templates-131))
- `class_name` = proc_buff
- `conditional_keywords[1]` = ignore_armor_aborts_attack
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_hammer_2h_p1_buff_templates-117))
- `force_predicted_proc` = true
- `keywords[1]` = fully_charged_attacks_infinite_cleave
- `predicted` = false
- `proc_events.on_sweep_finish` = 1
- `proc_events.on_sweep_start` = 1
- `specific_proc_func.on_sweep_finish` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_hammer_2h_p1_buff_templates-127))
- `specific_proc_func.on_sweep_start` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_hammer_2h_p1_buff_templates-122))
- `stat_buffs.melee_fully_charged_damage` = 0.025

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_fully_charged_damage` | 0.025 | 0.05 | 0.075 | 0.1 |

---
