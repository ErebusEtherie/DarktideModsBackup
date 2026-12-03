# powermaul_p3

Kind: melee. Weapons in the game files: `powermaul_p3_m1` (Brutus Arc Maul).

9 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## All or Nothing

- Item: `content/items/traits/bespoke_powermaul_p3/power_bonus_scaled_on_stamina`
- Trait template: `weapon_trait_bespoke_powermaul_p3_power_bonus_scaled_on_stamina`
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

Buff `weapon_trait_bespoke_powermaul_p3_power_bonus_scaled_on_stamina`:

- `conditional_stat_buffs.melee_power_level_modifier`: 0.05 / 0.06 / 0.07 / 0.08  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs.power_level_modifier`: 0.1
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p3_power_bonus_scaled_on_stamina`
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

- Item: `content/items/traits/bespoke_powermaul_p3/toughness_recovery_on_chained_attacks`
- Trait template: `weapon_trait_bespoke_powermaul_p3_toughness_recovery_on_chained_attacks`
- Mechanism: `proc_buff`, `triggered by on_sweep_finish`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +4% toughness on Chained Hit.
- Tier 2: +5% toughness on Chained Hit.
- Tier 3: +6% toughness on Chained Hit.
- Tier 4: +7% toughness on Chained Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| toughness | +4% | +5% | +6% | +7% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_p3_toughness_recovery_on_chained_attacks`:

- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_sweep_finish`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p3_toughness_recovery_on_chained_attacks`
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
| `toughness_fixed_percentage` | 0.04 | 0.05 | 0.06 | 0.07 |

---

## Enhanced Voltaic Arcs

- Item: `content/items/traits/bespoke_powermaul_p3/enhanced_arc_jumps_angle`
- Trait template: `weapon_trait_bespoke_powermaul_p3_enhanced_arc_jumps_angle`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: Arc lightning gains +5 jump angle and +0.5 jump distance, and can jump 1 additional times.
- Tier 2: Arc lightning gains +7 jump angle and +1 jump distance, and can jump 1 additional times.
- Tier 3: Arc lightning gains +10 jump angle and +1.5 jump distance, and can jump 2 additional times.
- Tier 4: Arc lightning gains +12 jump angle and +2 jump distance, and can jump 2 additional times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| angle | +5 | +7 | +10 | +12 |
| jumps | 1 | 1 | 2 | 2 |
| radius | +0.5 | +1 | +1.5 | +2 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_p3_enhanced_arc_jumps_angle`:

- `conditional_stat_buffs.chain_lightning_powermaul_max_angle`: 0.0872665 / 0.1309 / 0.174533 / 0.218166  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs.chain_lightning_powermaul_max_jumps`: 1 / 1 / 2 / 2  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs.chain_lightning_powermaul_max_radius`: 0.5 / 1 / 1.5 / 2  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p3_enhanced_arc_jumps_angle`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.chain_lightning_powermaul_max_angle` = 0.174533
- `conditional_stat_buffs.chain_lightning_powermaul_max_jumps` = 1
- `conditional_stat_buffs.chain_lightning_powermaul_max_radius` = 0.5
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.chain_lightning_powermaul_max_angle` | 0.0872665 | 0.1309 | 0.174533 | 0.218166 |
| `conditional_stat_buffs.chain_lightning_powermaul_max_jumps` | 1 | 1 | 2 | 2 |
| `conditional_stat_buffs.chain_lightning_powermaul_max_radius` | 0.5 | 1 | 1.5 | 2 |

---

## Execution

- Item: `content/items/traits/bespoke_powermaul_p3/damage_vs_stagger`
- Trait template: `weapon_trait_bespoke_powermaul_p3_stagger_bonus_damage` (paired by placeholders and 5 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_powermaul_p3_stagger_bonus_damage`:

- `conditional_stat_buffs.damage_vs_staggered`: 0.2
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.damage_vs_staggered`: 0.05 / 0.1 / 0.15 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p3_stagger_bonus_damage`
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

- Item: `content/items/traits/bespoke_powermaul_p3/stacking_increase_impact_on_hit`
- Trait template: `weapon_trait_bespoke_powermaul_p3_stacking_increase_impact_on_hit`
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

Buff `weapon_trait_bespoke_powermaul_p3_stacking_increase_impact_on_hit_parent`:

- `add_child_proc_events.on_hit`: 1
- `check_proc_func`: `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template`: weapon_trait_bespoke_powermaul_p3_stacking_increase_impact_on_hit_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 5
- `stat_buffs.melee_impact_modifier`: 0.19 / 0.21 / 0.23 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p3_stacking_increase_impact_on_hit_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_hit` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template` = weapon_trait_bespoke_powermaul_p3_stacking_increase_impact_on_hit_child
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

## Lightning Reflexes

- Item: `content/items/traits/bespoke_powermaul_p3/block_has_chance_to_stun`
- Trait template: `weapon_trait_bespoke_powermaul_p3_block_has_chance_to_stun`
- Mechanism: `adds a child stack on on_block`, `triggered by on_block`, `triggered by on_perfect_block`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Blocking an attack grants you +10% Melee Strength for 5 seconds. Additionally, on Perfect Block, this also Stuns the attacker. Cooldown 5 seconds.
- Tier 2: Blocking an attack grants you +15% Melee Strength for 5 seconds. Additionally, on Perfect Block, this also Stuns the attacker. Cooldown 5 seconds.
- Tier 3: Blocking an attack grants you +20% Melee Strength for 5 seconds. Additionally, on Perfect Block, this also Stuns the attacker. Cooldown 5 seconds.
- Tier 4: Blocking an attack grants you +25% Melee Strength for 5 seconds. Additionally, on Perfect Block, this also Stuns the attacker. Cooldown 5 seconds.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| cooldown_duration | 5 | 5 | 5 | 5 |
| duration | 5 | 5 | 5 | 5 |
| power_level | +10% | +15% | +20% | +25% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_p3_block_has_chance_to_stun`:

- `add_child_proc_events.on_block`: 1
- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p3_buff_templates-45))
- `child_buff_template`: powermaul_p3_block_has_chance_to_stun_child
- `conditional_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p3_buff_templates-35))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_block`: 1
- `proc_events.on_perfect_block`: 1
- `stat_buffs.melee_power_level_modifier`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p3_block_has_chance_to_stun`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_block` = 1
- `allow_proc_while_active` = false
- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p3_buff_templates-45))
- `child_buff_template` = powermaul_p3_block_has_chance_to_stun_child
- `child_duration` = 5
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p3_buff_templates-35))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_block` = 1
- `proc_events.on_perfect_block` = 1
- `specific_proc_func.on_perfect_block` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p3_buff_templates-49))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_power_level_modifier` | 0.1 | 0.15 | 0.2 | 0.25 |

---

## Overwhelming Force

- Item: `content/items/traits/bespoke_powermaul_p3/staggering_hits_has_chance_to_stun`
- Trait template: `weapon_trait_bespoke_powermaul_p3_staggering_hits_has_chance_to_stun`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Staggering an Elite or Specialist Enemy has a 10% Chance to Stun the Enemy. Cooldown 5s.
- Tier 2: Staggering an Elite or Specialist Enemy has a 15% Chance to Stun the Enemy. Cooldown 4.5s.
- Tier 3: Staggering an Elite or Specialist Enemy has a 20% Chance to Stun the Enemy. Cooldown 4s.
- Tier 4: Staggering an Elite or Specialist Enemy has a 25% Chance to Stun the Enemy. Cooldown 3.5s.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| chance | 10% | 15% | 20% | 25% |
| cooldown | 5 | 4.5 | 4 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_p3_staggering_hits_has_chance_to_stun`:

- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p3_buff_templates-83))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 5 / 4.5 / 4 / 3.5  (tier 1 / 2 / 3 / 4)
- `proc_events.on_hit`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p3_staggering_hits_has_chance_to_stun`
Template as defined in the game files (before any tier override):

- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p3_buff_templates-83))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration` = 5
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p3_buff_templates-90))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `cooldown_duration` | 5 | 4.5 | 4 | 3.5 |
| `proc_events.on_hit` | 0.1 | 0.15 | 0.2 | 0.25 |

---

## Thunderous

- Item: `content/items/traits/bespoke_powermaul_p3/targets_receive_rending_debuff`
- Trait template: `weapon_trait_bespoke_powermaul_p3_targets_receive_rending_debuff`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Hitting an enemy gives them 1 stacks of 2.5% Brittleness. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.
- Tier 2: Hitting an enemy gives them 2 stacks of 2.5% Brittleness. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.
- Tier 3: Hitting an enemy gives them 3 stacks of 2.5% Brittleness. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.
- Tier 4: Hitting an enemy gives them 4 stacks of 2.5% Brittleness. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| max_stacks | 16 | 16 | 16 | 16 |
| rending | 2.5% | 2.5% | 2.5% | 2.5% |
| stacks | 1 | 2 | 3 | 4 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_p3_targets_receive_rending_debuff`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p3_targets_receive_rending_debuff`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.internal_buff_name` = rending_debuff
- `target_buff_data.max_stacks` = 31
- `target_buff_data.num_stacks_on_proc` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.num_stacks_on_proc` | 1 | 2 | 3 | 4 |

---

## Voltagheist Overload

- Item: `content/items/traits/bespoke_powermaul_p3/arc_has_killing_blow_chance`
- Trait template: `weapon_trait_bespoke_powermaul_p3_arc_has_killing_blow_chance`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: 5% chance to Instakill Human-sized enemies hit by Arc lightning. Note that potential other triggers will not be activated on Instakill.
- Tier 2: 7.5% chance to Instakill Human-sized enemies hit by Arc lightning. Note that potential other triggers will not be activated on Instakill.
- Tier 3: 10% chance to Instakill Human-sized enemies hit by Arc lightning. Note that potential other triggers will not be activated on Instakill.
- Tier 4: 12.5% chance to Instakill Human-sized enemies hit by Arc lightning. Note that potential other triggers will not be activated on Instakill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| proc_chance | 5% | 7.5% | 10% | 12.5% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_powermaul_p3_arc_has_killing_blow_chance`:

- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p3_buff_templates-125))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_powermaul_p3_arc_has_killing_blow_chance`
Template as defined in the game files (before any tier override):

- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p3_buff_templates-125))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_powermaul_p3_buff_templates-161))
- `target_buff_data.killing_blow_chance` = 0.2

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.killing_blow_chance` | 0.05 | 0.075 | 0.1 | 0.125 |

---
