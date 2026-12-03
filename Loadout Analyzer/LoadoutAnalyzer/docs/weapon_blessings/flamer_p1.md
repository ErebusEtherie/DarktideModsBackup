# flamer_p1

Kind: ranged. Weapons in the game files: `flamer_p1_m1`.

8 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Blaze Away

- Item: `content/items/traits/bespoke_flamer_p1/power_bonus_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_flamer_p1_power_bonus_on_continuous_fire`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +5% Strength for every 10% of magazine spent during continuous fire. Stacks 5 times.
- Tier 2: +6% Strength for every 10% of magazine spent during continuous fire. Stacks 5 times.
- Tier 3: +7% Strength for every 10% of magazine spent during continuous fire. Stacks 5 times.
- Tier 4: +8% Strength for every 10% of magazine spent during continuous fire. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| ammo | 10% | 10% | 10% | 10% |
| power_level | +5% | +6% | +7% | +8% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_flamer_p1_power_bonus_on_continuous_fire`:

- `conditional_stat_buffs.power_level_modifier`: 0.02
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.power_level_modifier`: 0.05 / 0.06 / 0.07 / 0.08  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_flamer_p1_power_bonus_on_continuous_fire`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1907))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.power_level_modifier` = 0.02
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `continuous_fire_step_func` = `fire_step_functions.default_continuous_fire_step_func`
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1973))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1897))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.05 | 0.06 | 0.07 | 0.08 |

---

## Everlasting Flame

- Item: `content/items/traits/bespoke_flamer_p1/ammo_spent_from_reserve_on_crit`
- Trait template: `weapon_trait_bespoke_flamer_p1_ammo_from_reserve_on_crit` (paired by a name alias, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_critical_strike`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Critical Hits spend Ammo from your Reserve instead of your current fuel tank.
- Tier 2: Critical Hits spend Ammo from your Reserve instead of your current fuel tank.
- Tier 3: Critical Hits spend Ammo from your Reserve instead of your current fuel tank.
- Tier 4: Critical Hits spend Ammo from your Reserve instead of your current fuel tank.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| ammo_amount | 2 | 3 | 4 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_flamer_p1_ammo_from_reserve_on_crit`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_critical_strike`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_flamer_p1_ammo_from_reserve_on_crit`
Template as defined in the game files (before any tier override):

- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `force_predicted_proc` = true
- `num_ammmo_to_move` = 5
- `predicted` = false
- `proc_events.on_critical_strike` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2985))
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2979))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `num_ammmo_to_move` | 2 | 3 | 4 | 5 |

---

## Fan the Flames

- Item: `content/items/traits/bespoke_flamer_p1/ignore_stagger_reduction_with_primary_on_burning`
- Trait template: `weapon_trait_bespoke_flamer_p1_negate_stagger_reduction_with_primary_on_burning` (paired by placeholders and 1 families, because the item list does not name its template: check the numbers in game)
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Primary Attack ignores 40% Stagger Resistance on Burning Enemies, as well as dealing +30% Impact.
- Tier 2: Primary Attack ignores 50% Stagger Resistance on Burning Enemies, as well as dealing +35% Impact.
- Tier 3: Primary Attack ignores 60% Stagger Resistance on Burning Enemies, as well as dealing +40% Impact.
- Tier 4: Primary Attack ignores 70% Stagger Resistance on Burning Enemies, as well as dealing +45% Impact.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| impact_modifier | +30% | +35% | +40% | +45% |
| stagger_reduction | 40% | 50% | 60% | 70% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_flamer_p1_negate_stagger_reduction_with_primary_on_burning`:

- `conditional_stat_buffs.ranged_impact_modifier`: 0.3 / 0.35 / 0.4 / 0.45  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs.stagger_burning_reduction_modifier`: 0.6 / 0.5 / 0.4 / 0.3  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: function ([source](functions.md#f-weapon_traits_bespoke_flamer_p1_buff_templates-43))

### Full buff templates

#### Buff `weapon_trait_bespoke_flamer_p1_negate_stagger_reduction_with_primary_on_burning`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.ranged_impact_modifier` = 0.5
- `conditional_stat_buffs.stagger_burning_reduction_modifier` = 0.5
- `conditional_stat_buffs_func` = function ([source](functions.md#f-weapon_traits_bespoke_flamer_p1_buff_templates-43))
- `predicted` = false
- `start_func` = function ([source](functions.md#f-weapon_traits_bespoke_flamer_p1_buff_templates-36))
- `valid_actions.action_shoot` = true

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.ranged_impact_modifier` | 0.3 | 0.35 | 0.4 | 0.45 |
| `conditional_stat_buffs.stagger_burning_reduction_modifier` | 0.6 | 0.5 | 0.4 | 0.3 |

---

## Inspiring Barrage

- Item: `content/items/traits/bespoke_flamer_p1/toughness_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_flamer_p1_toughness_on_continuous_fire`
- Mechanism: `proc_buff`, `triggered by on_ammo_consumed`, `triggered by on_shoot_finish`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +1% Toughness for every 10% of magazine spent during continuous fire. Stacks 5 times.
- Tier 2: +2% Toughness for every 10% of magazine spent during continuous fire. Stacks 5 times.
- Tier 3: +3% Toughness for every 10% of magazine spent during continuous fire. Stacks 5 times.
- Tier 4: +4% Toughness for every 10% of magazine spent during continuous fire. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| ammo | 10% | 10% | 10% | 10% |
| stacks | 5 | 5 | 5 | 5 |
| toughness | +1% | +2% | +3% | +4% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_flamer_p1_toughness_on_continuous_fire`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_ammo_consumed`: 1
- `proc_events.on_shoot_finish`: 1
- `specific_check_proc_funcs.on_ammo_consumed`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2004))
- `specific_check_proc_funcs.on_shoot_finish`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2015))

### Full buff templates

#### Buff `weapon_trait_bespoke_flamer_p1_toughness_on_continuous_fire`
Template as defined in the game files (before any tier override):

- `always_show_in_hud` = true
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `continuous_fire_step_func` = `fire_step_functions.toughness_regen_continuous_fire_step_func`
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
- `visual_stack_count` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2031))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `toughness_fixed_percentage` | 0.01 | 0.02 | 0.03 | 0.04 |

---

## Overpressure

- Item: `content/items/traits/bespoke_flamer_p1/power_scales_with_clip_percentage`
- Trait template: `weapon_trait_bespoke_flamer_p1_power_scales_with_clip_percentage`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Up to +2% Strength, scaling with remaining Ammunition. Stacks 5 times. 
- Tier 2: Up to +3% Strength, scaling with remaining Ammunition. Stacks 5 times. 
- Tier 3: Up to +4% Strength, scaling with remaining Ammunition. Stacks 5 times. 
- Tier 4: Up to +5% Strength, scaling with remaining Ammunition. Stacks 5 times. 

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +2% | +3% | +4% | +5% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_flamer_p1_power_scales_with_clip_percentage`:

- `conditional_stat_buffs.power_level_modifier`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.power_level_modifier`: 0.02 / 0.03 / 0.04 / 0.05  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_flamer_p1_power_scales_with_clip_percentage`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2939))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.power_level_modifier` = 0.05
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2936))
- `predicted` = false
- `stack_offset` = -1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.02 | 0.03 | 0.04 | 0.05 |

---

## Penetrating Flame

- Item: `content/items/traits/bespoke_flamer_p1/armor_rending_from_dot_burning`
- Trait template: `weapon_trait_bespoke_flamer_p1_burned_targets_receive_rending_debuff` (paired by placeholders and 2 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_direct_flamer_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Direct hits apply 1 Stacks of 1% Brittleness for 5s. Stacks 20 times
- Tier 2: Direct hits apply 2 Stacks of 1% Brittleness for 5s. Stacks 20 times
- Tier 3: Direct hits apply 3 Stacks of 1% Brittleness for 5s. Stacks 20 times
- Tier 4: Direct hits apply 4 Stacks of 1% Brittleness for 5s. Stacks 20 times

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| duration | 5 | 5 | 5 | 5 |
| max_stacks | 20 | 20 | 20 | 20 |
| num_stacks | 1 | 2 | 3 | 4 |
| rending_percentage | 1% | 1% | 1% | 1% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_flamer_p1_burned_targets_receive_rending_debuff`:

- `check_proc_func`: `check_proc_functions.attacked_unit_is_minion` ([source](functions.md#h-check_proc_functions-attacked_unit_is_minion))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_direct_flamer_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_flamer_p1_burned_targets_receive_rending_debuff`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.attacked_unit_is_minion` ([source](functions.md#h-check_proc_functions-attacked_unit_is_minion))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_direct_flamer_hit` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.internal_buff_name` = rending_burn_debuff
- `target_buff_data.max_stacks` = 31
- `target_buff_data.num_stacks_on_proc` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.num_stacks_on_proc` | 1 | 2 | 3 | 4 |

---

## Quickflame

- Item: `content/items/traits/bespoke_flamer_p1/faster_reload_on_empty_clip`
- Trait template: `weapon_trait_bespoke_flamer_p1_faster_reload_on_empty_clip`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +24% Reload Speed if empty.
- Tier 2: +28% Reload Speed if empty.
- Tier 3: +32% Reload Speed if empty.
- Tier 4: +36% Reload Speed if empty.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| reload_speed | +24% | +28% | +32% | +36% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_flamer_p1_faster_reload_on_empty_clip`:

- `conditional_stat_buffs.reload_speed`: 1.5
- `conditional_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2922))
- `stat_buffs.reload_speed`: 0.24 / 0.28 / 0.32 / 0.36  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_flamer_p1_faster_reload_on_empty_clip`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.reload_speed` = 1.5
- `conditional_stat_buffs_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2922))
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.reload_speed` | 0.24 | 0.28 | 0.32 | 0.36 |

---

## Showstopper

- Item: `content/items/traits/bespoke_flamer_p1/chance_to_explode_elites_on_kill`
- Trait template: `weapon_trait_bespoke_flamer_p1_chance_to_explode_elites_on_kill`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: 14% chance Elite and Special enemies Explode on kill.
- Tier 2: 16% chance Elite and Special enemies Explode on kill.
- Tier 3: 18% chance Elite and Special enemies Explode on kill.
- Tier 4: 20% chance Elite and Special enemies Explode on kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| proc_chance | 14% | 16% | 18% | 20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_flamer_p1_chance_to_explode_elites_on_kill`:

- `check_proc_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2871))
- `proc_events.on_kill`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_flamer_p1_chance_to_explode_elites_on_kill`
Template as defined in the game files (before any tier override):

- `check_proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2871))
- `class_name` = proc_buff
- `predicted` = false
- `proc_data.explosion_template` = `explosion_templates.trait_buff_flamer_p1_minion_explosion`
- `proc_data.fire_buff_id` = flamer_assault
- `proc_data.validation_keywords[1]` = burning
- `proc_events.on_kill` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2908))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_events.on_kill` | 0.14 | 0.16 | 0.18 | 0.2 |

---
