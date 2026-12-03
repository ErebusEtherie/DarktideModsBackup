# powermaul_p1

Kind: melee. Weapons in the game files: `powermaul_p1_m1`, `powermaul_p1_m2`.

11 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## (no in-game name) consecutive_hits_increases_stagger

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_powermaul_p1_consecutive_hits_increases_stagger`
- Mechanism: `triggered by on_hit`, `weapon_trait_target_number_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| impact | +14% | +16% | +18% | +20% |
| stacks | 5 | 5 | 5 | 5 |
| time | 2 | 2 | 2 | 2 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_p1_consecutive_hits_increases_stagger_parent`:

- `check_proc_func`: `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template`: weapon_trait_bespoke_powermaul_p1_consecutive_hits_increases_stagger_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 0
- `stat_buffs.melee_impact_modifier`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p1_consecutive_hits_increases_stagger_parent`
Template as defined in the game files (before any tier override):

- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template` = weapon_trait_bespoke_powermaul_p1_consecutive_hits_increases_stagger_child
- `child_duration` = 2
- `class_name` = weapon_trait_target_number_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.consecutive_hits_proc_func` ([source](functions.md#h-buff_utils-consecutive_hits_proc_func))
- `stacks_to_remove` = 0

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_impact_modifier` | 0.14 | 0.16 | 0.18 | 0.2 |

---

## (no in-game name) hitting_electrocuted_spreads

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_powermaul_p1_hitting_electrocuted_spreads`
- Mechanism: `proc_buff`, `triggered by on_hit`, `triggered by on_sweep_start`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| heavy | 2 | 2 | 3 | 3 |
| light | 1 | 1 | 1 | 2 |
| special | 1 | 2 | 3 | 4 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_p1_hitting_electrocuted_spreads`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_events.on_sweep_start`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p1_hitting_electrocuted_spreads`
Template as defined in the game files (before any tier override):

- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `heavy_proc` = 2
- `hide_icon_in_hud` = true
- `light_proc` = 1
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_events.on_sweep_start` = 1
- `special_proc` = 3
- `specific_proc_func.on_hit` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p1_buff_templates-144))
- `specific_proc_func.on_sweep_start` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p1_buff_templates-141))
- `start_func` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p1_buff_templates-124))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `heavy_proc` | 2 | 2 | 3 | 3 |
| `light_proc` | 1 | 1 | 1 | 2 |
| `special_proc` | 1 | 2 | 3 | 4 |

---

## (no in-game name) staggered_targets_receive_increased_stagger_debuff

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_powermaul_p1_staggered_targets_receive_increased_stagger_debuff`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| impact | +10% | +10% | +10% | +10% |
| stacks | 1 | 2 | 3 | 4 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_p1_staggered_targets_receive_increased_stagger_debuff`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p1_staggered_targets_receive_increased_stagger_debuff`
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

## Falter

- Item: `content/items/traits/bespoke_powermaul_p1/negate_stagger_reduction_on_weakspot`
- Trait template: `weapon_trait_bespoke_powermaul_p1_negate_stagger_reduction_on_weakspot`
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

Buff `weapon_trait_bespoke_powermaul_p1_negate_stagger_reduction_on_weakspot`:

- `conditional_stat_buffs.ranged_impact_modifier`: 0.3
- `conditional_stat_buffs.stagger_weakspot_reduction_modifier`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.stagger_weakspot_reduction_modifier`: 0.4 / 0.3 / 0.2 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p1_negate_stagger_reduction_on_weakspot`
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

## Hammerblow

- Item: `content/items/traits/bespoke_powermaul_p1/stacking_increase_impact_on_hit`
- Trait template: `weapon_trait_bespoke_powermaul_p1_stacking_increase_impact_on_hit`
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

Buff `weapon_trait_bespoke_powermaul_p1_stacking_increase_impact_on_hit_parent`:

- `add_child_proc_events.on_hit`: 1
- `check_proc_func`: `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template`: weapon_trait_bespoke_powermaul_p1_stacking_increase_impact_on_hit_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 5
- `stat_buffs.melee_impact_modifier`: 0.19 / 0.21 / 0.23 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p1_stacking_increase_impact_on_hit_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_hit` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template` = weapon_trait_bespoke_powermaul_p1_stacking_increase_impact_on_hit_child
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

- Item: `content/items/traits/bespoke_powermaul_p1/damage_bonus_vs_electrocuded`
- Trait template: `weapon_trait_bespoke_powermaul_p1_damage_bonus_vs_electrocuted` (paired by placeholders and 5 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_powermaul_p1_damage_bonus_vs_electrocuted`:

- `conditional_stat_buffs.damage_vs_electrocuted`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.damage_vs_electrocuted`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p1_damage_bonus_vs_electrocuted`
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

## Lightning Reflexes

- Item: `content/items/traits/bespoke_powermaul_p1/block_has_chance_to_stun`
- Trait template: `weapon_trait_bespoke_powermaul_p1_block_has_chance_to_stun`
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

Buff `weapon_trait_bespoke_powermaul_p1_block_has_chance_to_stun`:

- `add_child_proc_events.on_block`: 1
- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p1_buff_templates-53))
- `child_buff_template`: block_has_chance_to_stun_child
- `conditional_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p1_buff_templates-43))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_block`: 1
- `proc_events.on_perfect_block`: 1
- `stat_buffs.melee_power_level_modifier`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p1_block_has_chance_to_stun`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_block` = 1
- `allow_proc_while_active` = false
- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p1_buff_templates-53))
- `child_buff_template` = block_has_chance_to_stun_child
- `child_duration` = 3
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p1_buff_templates-43))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_block` = 1
- `proc_events.on_perfect_block` = 1
- `specific_proc_func.on_perfect_block` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p1_buff_templates-57))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_power_level_modifier` | 0.1 | 0.15 | 0.2 | 0.25 |

---

## Opportunist

- Item: `content/items/traits/bespoke_powermaul_p1/armor_penetration_against_staggered`
- Trait template: `weapon_trait_bespoke_powermaul_p1_rending_vs_staggered` (paired by placeholders and 9 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_powermaul_p1_rending_vs_staggered`:

- `conditional_stat_buffs.melee_rending_vs_staggered_multiplier`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p1_rending_vs_staggered`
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

## Overwhelming Force

- Item: `content/items/traits/bespoke_powermaul_p1/staggering_hits_has_chance_to_stun`
- Trait template: `weapon_trait_bespoke_powermaul_p1_staggering_hits_has_chance_to_stun`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Staggering an Enemy has a +10% Chance to Stun the enemy. Cooldown 5.
- Tier 2: Staggering an Enemy has a +15% Chance to Stun the enemy. Cooldown 4.5.
- Tier 3: Staggering an Enemy has a +20% Chance to Stun the enemy. Cooldown 4.
- Tier 4: Staggering an Enemy has a +25% Chance to Stun the enemy. Cooldown 3.5.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| chance | +10% | +15% | +20% | +25% |
| cooldown | 5 | 4.5 | 4 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_p1_staggering_hits_has_chance_to_stun`:

- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p1_buff_templates-86))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 5 / 4.5 / 4 / 3.5  (tier 1 / 2 / 3 / 4)
- `proc_events.on_hit`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p1_staggering_hits_has_chance_to_stun`
Template as defined in the game files (before any tier override):

- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p1_buff_templates-86))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration` = 5
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p1_buff_templates-92))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `cooldown_duration` | 5 | 4.5 | 4 | 3.5 |
| `proc_events.on_hit` | 0.1 | 0.15 | 0.2 | 0.25 |

---

## Skullcrusher

- Item: `content/items/traits/bespoke_powermaul_p1/staggered_targets_receive_increased_damage_debuff`
- Trait template: `weapon_trait_bespoke_powermaul_p1_staggered_targets_receive_increased_damage_debuff`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Target receives 1 Stack(s) of +10% Damage if already Staggered. Lasts 5s.
- Tier 2: Target receives 2 Stack(s) of +10% Damage if already Staggered. Lasts 5s.
- Tier 3: Target receives 3 Stack(s) of +10% Damage if already Staggered. Lasts 5s.
- Tier 4: Target receives 4 Stack(s) of +10% Damage if already Staggered. Lasts 5s.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +10% | +10% | +10% | +10% |
| stacks | 1 | 2 | 3 | 4 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_p1_staggered_targets_receive_increased_damage_debuff`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p1_staggered_targets_receive_increased_damage_debuff`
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

## Thrust

- Item: `content/items/traits/bespoke_powermaul_p1/power_bonus_based_on_charge_time`
- Trait template: `weapon_trait_bespoke_powermaul_p1_windup_increases_power` (paired by placeholders and 15 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `adds a child stack on on_windup_trigger`, `triggered by on_action_start`, `triggered by on_sweep_finish`, `triggered by on_wield`, `triggered by on_windup_trigger`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Up to +5% Strength based on the charge time of your heavy attacks. Stacks 3 times.
- Tier 2: Up to +10% Strength based on the charge time of your heavy attacks. Stacks 3 times.
- Tier 3: Up to +15% Strength based on the charge time of your heavy attacks. Stacks 3 times.
- Tier 4: Up to +20% Strength based on the charge time of your heavy attacks. Stacks 3 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +5% | +10% | +15% | +20% |
| stacks | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_p1_windup_increases_power_parent`:

- `add_child_proc_events.on_windup_trigger`: 1
- `child_buff_template`: weapon_trait_bespoke_powermaul_p1_windup_increases_power_child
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

#### Buff `weapon_trait_bespoke_powermaul_p1_windup_increases_power_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_windup_trigger` = 1
- `allow_proc_while_active` = true
- `child_buff_template` = weapon_trait_bespoke_powermaul_p1_windup_increases_power_child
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
