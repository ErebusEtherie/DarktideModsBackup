# powersword_2h_p1

Kind: melee. Weapons in the game files: `powersword_2h_p1_m1` (Scarus Mk II Power Greatsword), `powersword_2h_p1_m2`.

14 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## (no in-game name) trade_overheat_lockout_for_damage

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_powersword_2h_p1_trade_overheat_lockout_for_damage`
- Mechanism: `proc_buff`, `triggered by on_overheat_soft_lockout`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_2h_p1_trade_overheat_lockout_for_damage`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `interval`: 0.2 / 0.225 / 0.25 / 0.275  (tier 1 / 2 / 3 / 4)
- `keywords[1]`: use_overheat_soft_lockout
- `proc_events.on_overheat_soft_lockout`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_2h_p1_trade_overheat_lockout_for_damage`
Template as defined in the game files (before any tier override):

- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `damage_template` = `damage_profile_templates.trait_powersword_2h_p1_trade_overheat_lockout_for_damage`
- `interval` = 0.25
- `keywords[1]` = use_overheat_soft_lockout
- `power_level` = `power_level_settings.default_power_level`
- `power_level_scale_per_tick[1]` = 1
- `power_level_scale_per_tick[2]` = 1
- `power_level_scale_per_tick[3]` = 1
- `power_level_scale_per_tick[4]` = 1
- `power_level_scale_per_tick[5]` = 1.25
- `power_level_scale_per_tick[6]` = 1.25
- `power_level_scale_per_tick[7]` = 1.25
- `power_level_scale_per_tick[8]` = 1.5
- `power_level_scale_per_tick[9]` = 1.5
- `power_level_scale_per_tick[10]` = 1.5
- `power_level_scale_per_tick[11]` = 1.75
- `power_level_scale_per_tick[12]` = 1.75
- `power_level_scale_per_tick[13]` = 2
- `power_level_scale_per_tick[14]` = 3
- `predicted` = false
- `proc_events.on_overheat_soft_lockout` = 1
- `specific_proc_func.on_overheat_soft_lockout` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-469))
- `start_func` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-453))
- `update_func` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-480))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `interval` | 0.2 | 0.225 | 0.25 | 0.275 |

---

## (no in-game name) weapon_trait_bespoke_bespoke_powersword_2h_p1_block_activate_weapon_special

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_powersword_2h_p1_weapon_trait_bespoke_bespoke_powersword_2h_p1_block_activate_weapon_special`
- Mechanism: `proc_buff`, `triggered by on_block`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| cooldown | 30 | 25 | 20 | 15 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_bespoke_powersword_2h_p1_block_activate_weapon_special`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 30 / 25 / 20 / 15  (tier 1 / 2 / 3 / 4)
- `proc_events.on_block`: 0.25

### Full buff templates

#### Buff `weapon_trait_bespoke_bespoke_powersword_2h_p1_block_activate_weapon_special`
Template as defined in the game files (before any tier override):

- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration` = 15
- `predicted` = false
- `proc_events.on_block` = 0.25
- `proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-214))
- `start_func` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-202))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `cooldown_duration` | 30 | 25 | 20 | 15 |

---

## (no in-game name) weapon_trait_bespoke_bespoke_powersword_2h_p1_regain_stamina_on_weapon_special_hit

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_powersword_2h_p1_weapon_trait_bespoke_bespoke_powersword_2h_p1_regain_stamina_on_weapon_special_hit`
- Mechanism: `proc_buff`, `triggered by on_hit`, `triggered by on_sweep_finish`, `triggered by on_sweep_start`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| stamina | +15% | +20% | +25% | +30% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_bespoke_powersword_2h_p1_regain_stamina_on_weapon_special_hit`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_events.on_sweep_finish`: 1
- `proc_events.on_sweep_start`: 1
- `proc_stat_buffs.melee_power_level_modifier`: 0.5
- `specific_check_proc_funcs.on_hit`: function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-334))
- `specific_check_proc_funcs.on_sweep_finish`: function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-353))
- `specific_check_proc_funcs.on_sweep_start`: function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-331))

### Full buff templates

#### Buff `weapon_trait_bespoke_bespoke_powersword_2h_p1_regain_stamina_on_weapon_special_hit`
Template as defined in the game files (before any tier override):

- `allow_proc_while_active` = true
- `buff_data.required_num_hits` = 1
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_events.on_sweep_finish` = 1
- `proc_events.on_sweep_start` = 1
- `proc_stat_buffs.melee_power_level_modifier` = 0.5
- `specific_check_proc_funcs.on_hit` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-334))
- `specific_check_proc_funcs.on_sweep_finish` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-353))
- `specific_check_proc_funcs.on_sweep_start` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-331))
- `specific_proc_func.on_hit` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-358))
- `stamina_fixed_percentage` = 0.15

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stamina_fixed_percentage` | 0.15 | 0.2 | 0.25 | 0.3 |

---

## (no in-game name) windup_increases_power

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_powersword_2h_p1_windup_increases_power`
- Mechanism: `adds a child stack on on_windup_trigger`, `triggered by on_action_start`, `triggered by on_sweep_finish`, `triggered by on_wield`, `triggered by on_windup_trigger`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +5% | +10% | +15% | +20% |
| stacks | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_2h_p1_windup_increases_power_parent`:

- `add_child_proc_events.on_windup_trigger`: 1
- `child_buff_template`: weapon_trait_bespoke_powersword_2h_p1_windup_increases_power_child
- `clear_child_stacks_proc_events.on_action_start`: true
- `clear_child_stacks_proc_events.on_sweep_finish`: true
- `clear_child_stacks_proc_events.on_wield`: true
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 3
- `proc_events.on_action_start`: 1
- `proc_events.on_sweep_finish`: 1
- `proc_events.on_wield`: 1
- `proc_events.on_windup_trigger`: 1
- `specific_check_proc_funcs.on_action_start`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1314))
- `specific_check_proc_funcs.on_windup_trigger`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1311))
- `stacks_to_remove`: 3
- `stat_buffs.melee_power_level_modifier`: 0.05 / 0.1 / 0.15 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_2h_p1_windup_increases_power_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_windup_trigger` = 1
- `allow_proc_while_active` = true
- `child_buff_template` = weapon_trait_bespoke_powersword_2h_p1_windup_increases_power_child
- `class_name` = weapon_trait_parent_proc_buff
- `clear_child_stacks_proc_events.on_action_start` = true
- `clear_child_stacks_proc_events.on_sweep_finish` = true
- `clear_child_stacks_proc_events.on_wield` = true
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 3
- `predicted` = false
- `proc_events.on_action_start` = 1
- `proc_events.on_sweep_finish` = 1
- `proc_events.on_wield` = 1
- `proc_events.on_windup_trigger` = 1
- `show_in_hud_if_slot_is_wielded` = true
- `specific_check_proc_funcs.on_action_start` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1314))
- `specific_check_proc_funcs.on_windup_trigger` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1311))
- `stack_offset` = -1
- `stacks_to_remove` = 3

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_power_level_modifier` | 0.05 | 0.1 | 0.15 | 0.2 |

---

## Counterattack

- Item: `content/items/traits/bespoke_powersword_2h_p1/attack_speed_on_perfect_block`
- Trait template: `weapon_trait_bespoke_powersword_2h_p1_attack_speed_on_perfect_block`
- Mechanism: `proc_buff`, `triggered by on_block`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Gains +6% Attack Speed for 6 seconds on Block.
- Tier 2: Gains +8% Attack Speed for 6 seconds on Block.
- Tier 3: Gains +10% Attack Speed for 6 seconds on Block.
- Tier 4: Gains +12% Attack Speed for 6 seconds on Block.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| attack_speed | +6% | +8% | +10% | +12% |
| duration | 6 | 6 | 6 | 6 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_2h_p1_attack_speed_on_perfect_block`:

- `active_duration`: 6
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0
- `proc_events.on_block`: 1
- `proc_stat_buffs.melee_attack_speed`: 0.06 / 0.08 / 0.1 / 0.12  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_2h_p1_attack_speed_on_perfect_block`
Template as defined in the game files (before any tier override):

- `active_duration` = 3
- `allow_proc_while_active` = true
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration` = 5
- `predicted` = false
- `proc_events.on_block` = 1
- `proc_stat_buffs.melee_attack_speed` = 1.5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.melee_attack_speed` | 0.06 | 0.08 | 0.1 | 0.12 |

Tier overrides that are the same on every tier:

- `active_duration` = 6
- `cooldown_duration` = 0

---

## Cranial Grounding

- Item: `content/items/traits/bespoke_powersword_2h_p1/chained_weakspot_hits_increase_finesse_and_reduce_overheat`
- Trait template: `weapon_trait_bespoke_powersword_2h_p1_chained_weakspot_hits_increase_finesse_and_reduce_overheat`
- Mechanism: `adds a child stack on on_hit`, `triggered by on_hit`, `weapon_trait_activated_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Reduces Heat buildup by -3% and increases weakspot damage by +1% for 3s on chained weakspot hits. Stacks 5 times.
- Tier 2: Reduces Heat buildup by -4% and increases weakspot damage by +2% for 3s on chained weakspot hits. Stacks 5 times.
- Tier 3: Reduces Heat buildup by -5% and increases weakspot damage by +3% for 3s on chained weakspot hits. Stacks 5 times.
- Tier 4: Reduces Heat buildup by -6% and increases weakspot damage by +4% for 3s on chained weakspot hits. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| buildup_amount | -3% | -4% | -5% | -6% |
| damage | +1% | +2% | +3% | +4% |
| duration | 3 | 3 | 3 | 3 |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_2h_p1_chained_weakspot_hits_increase_finesse_and_reduce_overheat_parent`:

- `add_child_proc_events.on_hit`: 1
- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-167))
- `child_buff_template`: weapon_trait_bespoke_powersword_2h_p1_chained_weakspot_hits_increase_finesse_and_reduce_overheat_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 5
- `stat_buffs.finesse_modifier_bonus`: 0.01 / 0.02 / 0.03 / 0.04  (tier 1 / 2 / 3 / 4)
- `stat_buffs.overheat_amount`: 0.97 / 0.96 / 0.95 / 0.94  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_2h_p1_chained_weakspot_hits_increase_finesse_and_reduce_overheat_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_hit` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-163))
- `add_child_proc_events.on_hit` = 1
- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-167))
- `child_buff_template` = weapon_trait_bespoke_powersword_2h_p1_chained_weakspot_hits_increase_finesse_and_reduce_overheat_child
- `child_duration` = 3
- `class_name` = weapon_trait_activated_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_hit` = 1
- `stack_offset` = -1
- `stacks_to_remove` = 5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.finesse_modifier_bonus` | 0.01 | 0.02 | 0.03 | 0.04 |
| `stat_buffs.overheat_amount` | 0.97 | 0.96 | 0.95 | 0.94 |

---

## Devastating Strike

- Item: `content/items/traits/bespoke_powersword_2h_p1/infinite_melee_cleave_on_crit`
- Trait template: `weapon_trait_bespoke_powersword_2h_p1_infinite_melee_cleave_on_crit`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +65% Cleave for 5 seconds on Critical Hit.
- Tier 2: +70% Cleave for 5 seconds on Critical Hit.
- Tier 3: +75% Cleave for 5 seconds on Critical Hit.
- Tier 4: +80% Cleave for 5 seconds on Critical Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| hit_mass | +65% | +70% | +75% | +80% |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_2h_p1_infinite_melee_cleave_on_crit`:

- `active_duration`: 5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.max_hit_mass_attack_modifier`: 0.5
- `stat_buffs.max_hit_mass_attack_modifier`: 0.65 / 0.7 / 0.75 / 0.8  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_2h_p1_infinite_melee_cleave_on_crit`
Template as defined in the game files (before any tier override):

- `active_duration` = 5
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_stat_buffs.max_hit_mass_attack_modifier` = 0.5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.max_hit_mass_attack_modifier` | 0.65 | 0.7 | 0.75 | 0.8 |

---

## Energy Leakage

- Item: `content/items/traits/bespoke_powersword_2h_p1/power_bonus_scaled_on_heat`
- Trait template: `weapon_trait_bespoke_powersword_2h_p1_power_bonus_scaled_on_heat`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Increases Strength up to +7.5%, scaled on Heat.
- Tier 2: Increases Strength up to +10%, scaled on Heat.
- Tier 3: Increases Strength up to +15%, scaled on Heat.
- Tier 4: Increases Strength up to +20%, scaled on Heat.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| amount | +7.5% | +10% | +15% | +20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_2h_p1_power_bonus_scaled_on_heat`:

- `conditional_stat_buffs.power_level_modifier`: 0.01
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.power_level_modifier`: 0.015 / 0.02 / 0.03 / 0.04  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_2h_p1_power_bonus_scaled_on_heat`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-40))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.power_level_modifier` = 0.01
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-37))
- `predicted` = false
- `stack_offset` = -1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.015 | 0.02 | 0.03 | 0.04 |

---

## Energy Transfer

- Item: `content/items/traits/bespoke_powersword_2h_p1/slower_heat_buildup_on_perfect_block`
- Trait template: `weapon_trait_bespoke_powersword_2h_p1_slower_heat_buildup_on_perfect_block`
- Mechanism: `proc_buff`, `triggered by on_block`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Reduces Heat buildup by -16% and increases Heat dissipation by +3% for 5 seconds on Block.
- Tier 2: Reduces Heat buildup by -18% and increases Heat dissipation by +4% for 5 seconds on Block.
- Tier 3: Reduces Heat buildup by -20% and increases Heat dissipation by +5% for 5 seconds on Block.
- Tier 4: Reduces Heat buildup by -22% and increases Heat dissipation by +6% for 5 seconds on Block.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| heat_dissipation | +3% | +4% | +5% | +6% |
| heat_reduction | -16% | -18% | -20% | -22% |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_2h_p1_slower_heat_buildup_on_perfect_block`:

- `active_duration`: 5
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0
- `proc_events.on_block`: 1
- `proc_stat_buffs.overheat_dissipation_multiplier`: 1.03 / 1.04 / 1.05 / 1.06  (tier 1 / 2 / 3 / 4)
- `proc_stat_buffs.overheat_over_time_amount`: 0.84 / 0.82 / 0.8 / 0.78  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_2h_p1_slower_heat_buildup_on_perfect_block`
Template as defined in the game files (before any tier override):

- `active_duration` = 3
- `allow_proc_while_active` = true
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration` = 5
- `predicted` = false
- `proc_events.on_block` = 1
- `proc_stat_buffs.overheat_dissipation_multiplier` = 1.5
- `proc_stat_buffs.overheat_over_time_amount` = 0.8

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.overheat_dissipation_multiplier` | 1.03 | 1.04 | 1.05 | 1.06 |
| `proc_stat_buffs.overheat_over_time_amount` | 0.84 | 0.82 | 0.8 | 0.78 |

Tier overrides that are the same on every tier:

- `active_duration` = 5
- `cooldown_duration` = 0

---

## Heatsink

- Item: `content/items/traits/bespoke_powersword_2h_p1/reduce_fixed_overheat_amount`
- Trait template: `weapon_trait_bespoke_powersword_2h_p1_reduce_fixed_overheat_amount_parent` (paired by placeholders and 2 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Weakspot Kills and Critical Strike Kills reduces Heat by +4% over 3s.
- Tier 2: Weakspot Kills and Critical Strike Kills reduces Heat by +6% over 3s.
- Tier 3: Weakspot Kills and Critical Strike Kills reduces Heat by +8% over 3s.
- Tier 4: Weakspot Kills and Critical Strike Kills reduces Heat by +10% over 3s.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| amount | +4% | +6% | +8% | +10% |
| time | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_2h_p1_reduce_fixed_overheat_amount_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-103))
- `child_buff_template`: weapon_trait_bespoke_powersword_2h_p1_reduce_fixed_overheat_amount_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `duration`: 3
- `max_stacks`: 1
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_2h_p1_reduce_fixed_overheat_amount_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-103))
- `child_buff_template` = weapon_trait_bespoke_powersword_2h_p1_reduce_fixed_overheat_amount_child
- `child_duration` = 3
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hud_never_show_stacks` = true
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_kill` = 1
- `stack_offset` = -1
- `stacks_to_remove` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `overheat_reduction` | 0.04 | 0.06 | 0.08 | 0.1 |

Tier overrides that are the same on every tier:

- `duration` = 3

---

## Overload

- Item: `content/items/traits/bespoke_powersword_2h_p1/explosion_on_overheat_lockout`
- Trait template: `weapon_trait_bespoke_powersword_2h_p1_explosion_on_overheat_lockout`
- Mechanism: `proc_buff`, `triggered by on_overheat_lockout`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Upon reaching the Lockout state, you cause an Explosion around you and immediately reduce Heat by +10%.
- Tier 2: Upon reaching the Lockout state, you cause an Explosion around you and immediately reduce Heat by +15%.
- Tier 3: Upon reaching the Lockout state, you cause an Explosion around you and immediately reduce Heat by +20%.
- Tier 4: Upon reaching the Lockout state, you cause an Explosion around you and immediately reduce Heat by +25%.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| overheat_reduction | +10% | +15% | +20% | +25% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_2h_p1_explosion_on_overheat_lockout`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_overheat_lockout`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_2h_p1_explosion_on_overheat_lockout`
Template as defined in the game files (before any tier override):

- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_data.explosion_template` = `explosion_templates.trait_buff_powersword_2h_lockout_proc_explosion_4`
- `proc_events.on_overheat_lockout` = 1
- `proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-407))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `overheat_reduction` | 0.1 | 0.15 | 0.2 | 0.25 |
| `proc_data.explosion_template` | `explosion_templates.trait_buff_powersword_2h_lockout_proc_explosion_1` | `explosion_templates.trait_buff_powersword_2h_lockout_proc_explosion_2` | `explosion_templates.trait_buff_powersword_2h_lockout_proc_explosion_3` | `explosion_templates.trait_buff_powersword_2h_lockout_proc_explosion_4` |

---

## Rampage

- Item: `content/items/traits/bespoke_powersword_2h_p1/increased_melee_damage_on_multiple_hits`
- Trait template: `weapon_trait_bespoke_powersword_2h_p1_increased_melee_damage_on_multiple_hits`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Hitting at least 3 enemies with an attack, increases your damage by +24% for 3.5 seconds.
- Tier 2: Hitting at least 3 enemies with an attack, increases your damage by +28% for 3.5 seconds.
- Tier 3: Hitting at least 3 enemies with an attack, increases your damage by +32% for 3.5 seconds.
- Tier 4: Hitting at least 3 enemies with an attack, increases your damage by +36% for 3.5 seconds.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +24% | +28% | +32% | +36% |
| multiple_hit | 3 | 3 | 3 | 3 |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_2h_p1_increased_melee_damage_on_multiple_hits`:

- `active_duration`: 3.5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.melee_power_level_modifier`: 0.5
- `stat_buffs.melee_power_level_modifier`: 0.24 / 0.28 / 0.32 / 0.36  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_2h_p1_increased_melee_damage_on_multiple_hits`
Template as defined in the game files (before any tier override):

- `active_duration` = 3
- `allow_proc_while_active` = true
- `buff_data.required_num_hits` = 3
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_stat_buffs.melee_power_level_modifier` = 0.5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_power_level_modifier` | 0.24 | 0.28 | 0.32 | 0.36 |

Tier overrides that are the same on every tier:

- `active_duration` = 3.5

---

## Syphon

- Item: `content/items/traits/bespoke_powersword_2h_p1/regain_toughness_on_multiple_hits_by_weapon_special`
- Trait template: `weapon_trait_bespoke_powersword_2h_p1_weapon_trait_bespoke_bespoke_powersword_2h_p1_regain_toughness_on_multiple_hits_by_weapon_special` (paired by a name alias, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_hit`, `triggered by on_sweep_finish`, `triggered by on_sweep_start`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Hitting at least 3 enemies with an attack while weapon Special is active, regains +10% Toughness.
- Tier 2: Hitting at least 3 enemies with an attack while weapon Special is active, regains +12% Toughness.
- Tier 3: Hitting at least 3 enemies with an attack while weapon Special is active, regains +14% Toughness.
- Tier 4: Hitting at least 3 enemies with an attack while weapon Special is active, regains +16% Toughness.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| num_hits | 3 | 3 | 3 | 3 |
| toughness | +10% | +12% | +14% | +16% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_bespoke_powersword_2h_p1_regain_toughness_on_multiple_hits_by_weapon_special`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_events.on_sweep_finish`: 1
- `proc_events.on_sweep_start`: 1
- `specific_check_proc_funcs.on_hit`: function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-270))
- `specific_check_proc_funcs.on_sweep_finish`: function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-289))
- `specific_check_proc_funcs.on_sweep_start`: function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-267))

### Full buff templates

#### Buff `weapon_trait_bespoke_bespoke_powersword_2h_p1_regain_toughness_on_multiple_hits_by_weapon_special`
Template as defined in the game files (before any tier override):

- `allow_proc_while_active` = true
- `buff_data.required_num_hits` = 3
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_events.on_sweep_finish` = 1
- `proc_events.on_sweep_start` = 1
- `specific_check_proc_funcs.on_hit` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-270))
- `specific_check_proc_funcs.on_sweep_finish` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-289))
- `specific_check_proc_funcs.on_sweep_start` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-267))
- `specific_proc_func.on_hit` = function ([source](functions.md#f-weapon_traits_bespoke_powersword_2h_p1_buff_templates-294))
- `toughness_fixed_percentage` = 0.15

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `toughness_fixed_percentage` | 0.1 | 0.12 | 0.14 | 0.16 |

---

## Wrath

- Item: `content/items/traits/bespoke_powersword_2h_p1/chained_hits_increases_cleave`
- Trait template: `weapon_trait_bespoke_powersword_2h_p1_chained_hits_increases_melee_cleave` (paired by placeholders and 10 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `adds a child stack on on_sweep_finish`, `triggered by on_sweep_finish`, `weapon_trait_activated_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +25% Cleave on Hit. Stacks 5 times.
- Tier 2: +30% Cleave on Hit. Stacks 5 times.
- Tier 3: +35% Cleave on Hit. Stacks 5 times.
- Tier 4: +40% Cleave on Hit. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| cleave | +25% | +30% | +35% | +40% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powersword_2h_p1_chained_hits_increases_melee_cleave_parent`:

- `add_child_proc_events.on_sweep_finish`: 1
- `child_buff_template`: weapon_trait_bespoke_powersword_2h_p1_chained_hits_increases_melee_cleave_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_sweep_finish`: 1
- `stacks_to_remove`: 5
- `stat_buffs.max_hit_mass_attack_modifier`: 0.25 / 0.3 / 0.35 / 0.4  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powersword_2h_p1_chained_hits_increases_melee_cleave_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_sweep_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-79))
- `add_child_proc_events.on_sweep_finish` = 1
- `child_buff_template` = weapon_trait_bespoke_powersword_2h_p1_chained_hits_increases_melee_cleave_child
- `child_duration` = 3.5
- `class_name` = weapon_trait_activated_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 5
- `predicted` = false
- `proc_events.on_sweep_finish` = 1
- `reset_update_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-60))
- `stack_offset` = -1
- `stacks_to_remove` = 5
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-52))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.max_hit_mass_attack_modifier` | 0.25 | 0.3 | 0.35 | 0.4 |

---
