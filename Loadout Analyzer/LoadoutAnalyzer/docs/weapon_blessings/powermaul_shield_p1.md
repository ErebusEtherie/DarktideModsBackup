# powermaul_shield_p1

Kind: melee. Weapons in the game files: `powermaul_shield_p1_m1` (Shock Maul and Suppression Shield), `powermaul_shield_p1_m2`.

11 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## (no in-game name) staggered_targets_receive_increased_damage_debuff

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_powermaul_shield_p1_staggered_targets_receive_increased_damage_debuff`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +10% | +10% | +10% | +10% |
| stacks | 1 | 2 | 3 | 4 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_shield_p1_staggered_targets_receive_increased_damage_debuff`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_shield_p1_staggered_targets_receive_increased_damage_debuff`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.internal_buff_name` = increase_damage_received_while_staggered
- `target_buff_data.max_stacks` = 31
- `target_buff_data.num_stacks_on_proc` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.num_stacks_on_proc` | 1 | 2 | 3 | 4 |

---

## (no in-game name) staggered_targets_receive_increased_stagger_debuff

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_powermaul_shield_p1_staggered_targets_receive_increased_stagger_debuff`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| impact | +10% | +10% | +10% | +10% |
| stacks | 1 | 2 | 3 | 4 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_shield_p1_staggered_targets_receive_increased_stagger_debuff`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_shield_p1_staggered_targets_receive_increased_stagger_debuff`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.internal_buff_name` = increase_impact_received_while_staggered
- `target_buff_data.max_stacks` = 31
- `target_buff_data.num_stacks_on_proc` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.num_stacks_on_proc` | 1 | 2 | 3 | 4 |

---

## All or Nothing

- Item: `content/items/traits/bespoke_powermaul_shield_p1/power_bonus_scaled_on_stamina`
- Trait template: `weapon_trait_bespoke_powermaul_shield_p1_power_bonus_scaled_on_stamina`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Up to +25% Strength, as Stamina depletes.
- Tier 2: Up to +30% Strength, as Stamina depletes.
- Tier 3: Up to +35% Strength, as Stamina depletes.
- Tier 4: Up to +40% Strength, as Stamina depletes.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +25% | +30% | +35% | +40% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_shield_p1_power_bonus_scaled_on_stamina`:

- `conditional_stat_buffs.melee_power_level_modifier`: 0.05 / 0.06 / 0.07 / 0.08  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs.power_level_modifier`: 0.1
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_shield_p1_power_bonus_scaled_on_stamina`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-794))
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
| `conditional_stat_buffs.melee_power_level_modifier` | 0.05 | 0.06 | 0.07 | 0.08 |

---

## Confident Strike

- Item: `content/items/traits/bespoke_powermaul_shield_p1/toughness_recovery_on_chained_attacks`
- Trait template: `weapon_trait_bespoke_powermaul_shield_p1_toughness_recovery_on_chained_attacks`
- Mechanism: `proc_buff`, `triggered by on_sweep_finish`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +5% toughness on Chained Hit.
- Tier 2: +6% toughness on Chained Hit.
- Tier 3: +7% toughness on Chained Hit.
- Tier 4: +8% toughness on Chained Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| toughness | +5% | +6% | +7% | +8% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_shield_p1_toughness_recovery_on_chained_attacks`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_sweep_finish`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_shield_p1_toughness_recovery_on_chained_attacks`
Template as defined in the game files (before any tier override):

- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_sweep_finish` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-723))
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-720))
- `toughness_fixed_percentage` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `toughness_fixed_percentage` | 0.05 | 0.06 | 0.07 | 0.08 |

---

## Counterattack

- Item: `content/items/traits/bespoke_powermaul_shield_p1/attack_speed_on_perfect_block`
- Trait template: `weapon_trait_bespoke_powermaul_shield_p1_attack_speed_on_perfect_block`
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

Buff `weapon_trait_bespoke_powermaul_shield_p1_attack_speed_on_perfect_block`:

- `active_duration`: 6
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0
- `proc_events.on_block`: 1
- `proc_stat_buffs.melee_attack_speed`: 0.06 / 0.08 / 0.1 / 0.12  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_shield_p1_attack_speed_on_perfect_block`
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

## Hammerblow

- Item: `content/items/traits/bespoke_powermaul_shield_p1/stacking_increase_impact_on_hit`
- Trait template: `weapon_trait_bespoke_powermaul_shield_p1_stacking_increase_impact_on_hit`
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

Buff `weapon_trait_bespoke_powermaul_shield_p1_stacking_increase_impact_on_hit_parent`:

- `add_child_proc_events.on_hit`: 1
- `check_proc_func`: `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template`: weapon_trait_bespoke_powermaul_shield_p1_stacking_increase_impact_on_hit_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 5
- `stat_buffs.melee_impact_modifier`: 0.19 / 0.21 / 0.23 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_shield_p1_stacking_increase_impact_on_hit_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_hit` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template` = weapon_trait_bespoke_powermaul_shield_p1_stacking_increase_impact_on_hit_child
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

## High Voltage

- Item: `content/items/traits/bespoke_powermaul_shield_p1/damage_bonus_vs_electrocuded`
- Trait template: `weapon_trait_bespoke_powermaul_shield_p1_damage_bonus_vs_electrocuted` (paired by placeholders and 5 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_powermaul_shield_p1_damage_bonus_vs_electrocuted`:

- `conditional_stat_buffs.damage_vs_electrocuted`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.damage_vs_electrocuted`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_shield_p1_damage_bonus_vs_electrocuted`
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

## Last Guard

- Item: `content/items/traits/bespoke_powermaul_shield_p1/block_break_pushes`
- Trait template: `weapon_trait_bespoke_powermaul_shield_p1_block_break_pushes`
- Mechanism: `proc_buff`, `triggered by on_block`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Block Breaks push Enemies, 18s cooldown. -15% Block Cost.
- Tier 2: Block Breaks push Enemies, 15s cooldown. -20% Block Cost.
- Tier 3: Block Breaks push Enemies, 12s cooldown. -25% Block Cost.
- Tier 4: Block Breaks push Enemies, 9s cooldown. -30% Block Cost.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| block_cost | -15% | -20% | -25% | -30% |
| cooldown | 18 | 15 | 12 | 9 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_shield_p1_block_break_pushes`:

- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_powermaul_shield_p1_buff_templates-109))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 18 / 15 / 12 / 9  (tier 1 / 2 / 3 / 4)
- `proc_events.on_block`: 1
- `stat_buffs.block_cost_multiplier`: 0.85 / 0.8 / 0.75 / 0.7  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_shield_p1_block_break_pushes`
Template as defined in the game files (before any tier override):

- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_shield_p1_buff_templates-109))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration` = 18
- `predicted` = false
- `proc_events.on_block` = 1
- `proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_shield_p1_buff_templates-112))
- `push_settings.power_level` = `power_level_settings.default_power_level`
- `push_settings.push_radius` = 5
- `start_func` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_shield_p1_buff_templates-100))
- `stat_buffs.block_cost_multiplier` = 0.85
- `update_func` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_shield_p1_buff_templates-115))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `cooldown_duration` | 18 | 15 | 12 | 9 |
| `stat_buffs.block_cost_multiplier` | 0.85 | 0.8 | 0.75 | 0.7 |

---

## Lightning Reflexes

- Item: `content/items/traits/bespoke_powermaul_shield_p1/block_has_chance_to_stun`
- Trait template: `weapon_trait_bespoke_powermaul_shield_p1_block_has_chance_to_stun`
- Mechanism: `adds a child stack on on_block`, `triggered by on_block`, `triggered by on_perfect_block`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Blocking an attack grants you +10% Melee Strength for 3 seconds. Additionally, on Perfect Block, this also Stuns the attacker. Cooldown 3 seconds.
- Tier 2: Blocking an attack grants you +15% Melee Strength for 3 seconds. Additionally, on Perfect Block, this also Stuns the attacker. Cooldown 3 seconds.
- Tier 3: Blocking an attack grants you +20% Melee Strength for 3 seconds. Additionally, on Perfect Block, this also Stuns the attacker. Cooldown 3 seconds.
- Tier 4: Blocking an attack grants you +25% Melee Strength for 3 seconds. Additionally, on Perfect Block, this also Stuns the attacker. Cooldown 3 seconds.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| cooldown_duration | 3 | 3 | 3 | 3 |
| duration | 3 | 3 | 3 | 3 |
| power_level | +10% | +15% | +20% | +25% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_shield_p1_block_has_chance_to_stun`:

- `add_child_proc_events.on_block`: 1
- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_powermaul_shield_p1_buff_templates-178))
- `child_buff_template`: block_has_chance_to_stun_child
- `conditional_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_powermaul_shield_p1_buff_templates-168))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_block`: 1
- `proc_events.on_perfect_block`: 1
- `stat_buffs.melee_power_level_modifier`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_shield_p1_block_has_chance_to_stun`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_block` = 1
- `allow_proc_while_active` = false
- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_shield_p1_buff_templates-178))
- `child_buff_template` = block_has_chance_to_stun_child
- `child_duration` = 3
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_shield_p1_buff_templates-168))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_block` = 1
- `proc_events.on_perfect_block` = 1
- `specific_proc_func.on_perfect_block` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_shield_p1_buff_templates-182))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_power_level_modifier` | 0.1 | 0.15 | 0.2 | 0.25 |

---

## Offensive Defence

- Item: `content/items/traits/bespoke_powermaul_shield_p1/block_grants_power_bonus`
- Trait template: `weapon_trait_bespoke_powermaul_shield_p1_block_grants_power_bonus`
- Mechanism: `triggered by on_block`, `triggered by on_sweep_finish`, `weapon_trait_target_number_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Gain a stack for each stamina spent blocking. Your next melee attack gains +4% strength per stack and consumes one stack. Last 3.5s. Stacks 5 times.
- Tier 2: Gain a stack for each stamina spent blocking. Your next melee attack gains +6% strength per stack and consumes one stack. Last 3.5s. Stacks 5 times.
- Tier 3: Gain a stack for each stamina spent blocking. Your next melee attack gains +8% strength per stack and consumes one stack. Last 3.5s. Stacks 5 times.
- Tier 4: Gain a stack for each stamina spent blocking. Your next melee attack gains +10% strength per stack and consumes one stack. Last 3.5s. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| duration | 3.5 | 3.5 | 3.5 | 3.5 |
| power | +4% | +6% | +8% | +10% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_shield_p1_block_grants_power_bonus_parent`:

- `child_buff_template`: weapon_trait_bespoke_powermaul_shield_p1_block_grants_power_bonus_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_block`: 1
- `proc_events.on_sweep_finish`: 1
- `stacks_to_remove`: 0
- `stat_buffs.melee_power_level_modifier`: 0.04 / 0.06 / 0.08 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_shield_p1_block_grants_power_bonus_parent`
Template as defined in the game files (before any tier override):

- `allow_proc_while_active` = true
- `child_buff_template` = weapon_trait_bespoke_powermaul_shield_p1_block_grants_power_bonus_child
- `child_duration` = 3.5
- `class_name` = weapon_trait_target_number_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_block` = 1
- `proc_events.on_sweep_finish` = 1
- `specific_proc_func.on_block` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_shield_p1_buff_templates-41))
- `specific_proc_func.on_sweep_finish` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_shield_p1_buff_templates-55))
- `stacks_to_remove` = 0
- `start_func` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_shield_p1_buff_templates-36))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_power_level_modifier` | 0.04 | 0.06 | 0.08 | 0.1 |

---

## Opportunist

- Item: `content/items/traits/bespoke_powermaul_shield_p1/armor_penetration_against_staggered`
- Trait template: `weapon_trait_bespoke_powermaul_shield_p1_rending_vs_staggered` (paired by placeholders and 9 families, because the item list does not name its template: check the numbers in game)
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +10% Melee Rending vs Staggered Enemies.
- Tier 2: +15% Melee Rending vs Staggered Enemies.
- Tier 3: +20% Melee Rending vs Staggered Enemies.
- Tier 4: +25% Melee Rending vs Staggered Enemies.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| rending | +10% | +15% | +20% | +25% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_shield_p1_rending_vs_staggered`:

- `conditional_stat_buffs.melee_rending_vs_staggered_multiplier`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_shield_p1_rending_vs_staggered`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.melee_rending_vs_staggered_multiplier` = 0.1
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `max_stacks` = 1
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.melee_rending_vs_staggered_multiplier` | 0.1 | 0.15 | 0.2 | 0.25 |

---
