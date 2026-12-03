# forcesword_p1

Kind: melee. Weapons in the game files: `forcesword_p1_m1`, `forcesword_p1_m2`, `forcesword_p1_m3`.

12 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Blazing Spirit

- Item: `content/items/traits/bespoke_forcesword_p1/warp_burninating_on_crit`
- Trait template: `weapon_trait_bespoke_forcesword_p1_warp_burninating_on_crit`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Enemy gains 1 Stack(s) of Soulblaze on Critical Hit, to a maximum of 3 Stack(s). 
- Tier 2: Enemy gains 2 Stack(s) of Soulblaze on Critical Hit, to a maximum of 6 Stack(s). 
- Tier 3: Enemy gains 3 Stack(s) of Soulblaze on Critical Hit, to a maximum of 9 Stack(s). 
- Tier 4: Enemy gains 4 Stack(s) of Soulblaze on Critical Hit, to a maximum of 12 Stack(s). 

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| max_stacks | 3 | 6 | 9 | 12 |
| stacks | 1 | 2 | 3 | 4 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_p1_warp_burninating_on_crit`:

- `check_proc_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2273))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_p1_warp_burninating_on_crit`
Template as defined in the game files (before any tier override):

- `check_proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2273))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.allow_weapon_special` = true
- `target_buff_data.internal_buff_name` = warp_fire
- `target_buff_data.max_stacks` = 6
- `target_buff_data.num_stacks_on_proc` = 2

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.max_stacks` | 3 | 6 | 9 | 12 |
| `target_buff_data.num_stacks_on_proc` | 1 | 2 | 3 | 4 |

---

## Bloodthirsty

- Item: `content/items/traits/bespoke_forcesword_p1/guaranteed_melee_crit_on_activated_kill`
- Trait template: `weapon_trait_bespoke_forcesword_p1_guaranteed_melee_crit_on_activated_kill`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +40% Critical Chance on your next Melee Attack after Special Attack Kill.
- Tier 2: +60% Critical Chance on your next Melee Attack after Special Attack Kill.
- Tier 3: +80% Critical Chance on your next Melee Attack after Special Attack Kill.
- Tier 4: +100% Critical Chance on your next Melee Attack after Special Attack Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +40% | +60% | +80% | +100% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_p1_guaranteed_melee_crit_on_activated_kill`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_p1_guaranteed_melee_crit_on_activated_kill`
Template as defined in the game files (before any tier override):

- `buff_data.internal_buff_name` = weapon_trait_bespoke_forcesword_p1_guaranteed_melee_crit_on_activated_kill_effect
- `buff_data.num_stacks_on_proc` = 1
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1093))
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1087))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `buff_data.num_stacks_on_proc` | 4 | 6 | 8 | 10 |

---

## Deflector

- Item: `content/items/traits/bespoke_forcesword_p1/can_block_ranged`
- Trait template: `weapon_trait_bespoke_forcesword_p1_can_block_ranged`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: This weapon Blocks both Melee and Ranged attacks. Additionally, Block Cost is reduced by -22.5%.
- Tier 2: This weapon Blocks both Melee and Ranged attacks. Additionally, Block Cost is reduced by -25%.
- Tier 3: This weapon Blocks both Melee and Ranged attacks. Additionally, Block Cost is reduced by -27.5%.
- Tier 4: This weapon Blocks both Melee and Ranged attacks. Additionally, Block Cost is reduced by -30%.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| block_cost | -22.5% | -25% | -27.5% | -30% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_p1_can_block_ranged`:

- `conditional_keywords[1]`: can_block_ranged
- `conditional_stat_buffs.block_cost_multiplier`: 1
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.block_cost_multiplier`: 0.775 / 0.75 / 0.725 / 0.7  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_p1_can_block_ranged`
Template as defined in the game files (before any tier override):

- `check_active_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `class_name` = buff
- `conditional_keywords[1]` = can_block_ranged
- `conditional_stat_buffs.block_cost_multiplier` = 1
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.block_cost_multiplier` | 0.775 | 0.75 | 0.725 | 0.7 |

---

## Executor

- Item: `content/items/traits/bespoke_forcesword_p1/chained_weakspot_hits_increases_power`
- Trait template: `weapon_trait_bespoke_forcesword_p1_chained_weakspot_hits_increases_power`
- Mechanism: `adds a child stack on on_hit`, `triggered by on_hit`, `weapon_trait_activated_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +4.5% Strength on Repeated Weak Spot Hit. Stacks 5 times.
- Tier 2: +5% Strength on Repeated Weak Spot Hit. Stacks 5 times.
- Tier 3: +5.5% Strength on Repeated Weak Spot Hit. Stacks 5 times.
- Tier 4: +6% Strength on Repeated Weak Spot Hit. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +4.5% | +5% | +5.5% | +6% |
| stacks | 5 | 5 | 5 | 5 |
| time | 2.5 | 2.5 | 2.5 | 2.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_p1_chained_weakspot_hits_increases_power_parent`:

- `add_child_proc_events.on_hit`: function ([source](functions.md#f-base_weapon_trait_buff_templates-232))
- `child_buff_template`: weapon_trait_bespoke_forcesword_p1_chained_weakspot_hits_increases_power_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 5
- `stat_buffs.power_level_modifier`: 0.045 / 0.05 / 0.055 / 0.06  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_p1_chained_weakspot_hits_increases_power_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_hit` = function ([source](functions.md#f-base_weapon_trait_buff_templates-241))
- `add_child_proc_events.on_hit` = function ([source](functions.md#f-base_weapon_trait_buff_templates-232))
- `child_buff_template` = weapon_trait_bespoke_forcesword_p1_chained_weakspot_hits_increases_power_child
- `child_duration` = 2.5
- `class_name` = weapon_trait_activated_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_hit` = 1
- `reset_update_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-60))
- `stack_offset` = -1
- `stacks_to_remove` = 5
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-52))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.045 | 0.05 | 0.055 | 0.06 |

---

## Exorcist

- Item: `content/items/traits/bespoke_forcesword_p1/chained_weakspot_hits_vents_warpcharge`
- Trait template: `weapon_trait_bespoke_forcesword_p1_chained_hits_vents_warpcharge` (paired by placeholders and 1 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_sweep_finish`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Quell +2% of Peril on Repeated Weak Spot Hit.
- Tier 2: Quell +3% of Peril on Repeated Weak Spot Hit.
- Tier 3: Quell +4% of Peril on Repeated Weak Spot Hit.
- Tier 4: Quell +5% of Peril on Repeated Weak Spot Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| warp_charge | +2% | +3% | +4% | +5% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_p1_chained_hits_vents_warpcharge`:

- `check_proc_func`: `check_proc_functions.on_weakspot_hit` ([source](functions.md#h-check_proc_functions-on_weakspot_hit))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_sweep_finish`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_p1_chained_hits_vents_warpcharge`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.on_weakspot_hit` ([source](functions.md#h-check_proc_functions-on_weakspot_hit))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_sweep_finish` = 1
- `proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_forcesword_p1_buff_templates-84))
- `start_func` = function ([source](functions.md#f-weapon_traits_bespoke_forcesword_p1_buff_templates-76))
- `vent_percentage` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `vent_percentage` | 0.02 | 0.03 | 0.04 | 0.05 |

---

## Precognition

- Item: `content/items/traits/bespoke_forcesword_p1/dodge_grants_finesse_damage`
- Trait template: `weapon_trait_bespoke_forcesword_p1_dodge_grants_finesse_bonus` (paired by placeholders and 6 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_successful_dodge`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +45% Finesse Damage for 2s on successful Dodge.
- Tier 2: +50% Finesse Damage for 2s on successful Dodge.
- Tier 3: +55% Finesse Damage for 2s on successful Dodge.
- Tier 4: +60% Finesse Damage for 2s on successful Dodge.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +45% | +50% | +55% | +60% |
| time | 2 | 2 | 2 | 2 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_p1_dodge_grants_finesse_bonus`:

- `active_duration`: 2
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_successful_dodge`: 1
- `proc_stat_buffs.finesse_modifier_bonus`: 0.45 / 0.5 / 0.55 / 0.6  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_p1_dodge_grants_finesse_bonus`
Template as defined in the game files (before any tier override):

- `active_duration` = 5
- `allow_proc_while_active` = true
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_successful_dodge` = 1
- `proc_stat_buffs.finesse_modifier_bonus` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.finesse_modifier_bonus` | 0.45 | 0.5 | 0.55 | 0.6 |

Tier overrides that are the same on every tier:

- `active_duration` = 2

---

## Riposte

- Item: `content/items/traits/bespoke_forcesword_p1/dodge_grants_crit_chance`
- Trait template: `weapon_trait_bespoke_forcesword_p1_dodge_grants_critical_strike_chance` (paired by placeholders and 6 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_successful_dodge`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +12.5% Critical Chance for 6s on successful Dodge.
- Tier 2: +15% Critical Chance for 6s on successful Dodge.
- Tier 3: +17.5% Critical Chance for 6s on successful Dodge.
- Tier 4: +20% Critical Chance for 6s on successful Dodge.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +12.5% | +15% | +17.5% | +20% |
| time | 6 | 6 | 6 | 6 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_p1_dodge_grants_critical_strike_chance`:

- `active_duration`: 6
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_successful_dodge`: 1
- `proc_stat_buffs.critical_strike_chance`: 0.125 / 0.15 / 0.175 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_p1_dodge_grants_critical_strike_chance`
Template as defined in the game files (before any tier override):

- `active_duration` = 6
- `allow_proc_while_active` = true
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_successful_dodge` = 1
- `proc_stat_buffs.critical_strike_chance` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.critical_strike_chance` | 0.125 | 0.15 | 0.175 | 0.2 |

---

## Shred

- Item: `content/items/traits/bespoke_forcesword_p1/chained_hits_increases_crit_chance`
- Trait template: `weapon_trait_bespoke_forcesword_p1_chained_hits_increases_crit_chance`
- Mechanism: `adds a child stack on on_sweep_finish`, `triggered by on_sweep_finish`, `weapon_trait_activated_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +2.5% Bonus Critical Chance on Chained Hit. Stacks 5 times.
- Tier 2: +3% Bonus Critical Chance on Chained Hit. Stacks 5 times.
- Tier 3: +3.5% Bonus Critical Chance on Chained Hit. Stacks 5 times.
- Tier 4: +4% Bonus Critical Chance on Chained Hit. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +2.5% | +3% | +3.5% | +4% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_p1_chained_hits_increases_crit_chance_parent`:

- `add_child_proc_events.on_sweep_finish`: 1
- `child_buff_template`: weapon_trait_bespoke_forcesword_p1_chained_hits_increases_crit_chance_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_sweep_finish`: 1
- `stacks_to_remove`: 5
- `stat_buffs.critical_strike_chance`: 0.025 / 0.03 / 0.035 / 0.04  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_p1_chained_hits_increases_crit_chance_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_sweep_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-113))
- `add_child_proc_events.on_sweep_finish` = 1
- `child_buff_template` = weapon_trait_bespoke_forcesword_p1_chained_hits_increases_crit_chance_child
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
| `stat_buffs.critical_strike_chance` | 0.025 | 0.03 | 0.035 | 0.04 |

---

## Slaughterer

- Item: `content/items/traits/bespoke_forcesword_p1/increase_power_on_kill`
- Trait template: `weapon_trait_bespoke_forcesword_p1_increase_power_on_kill`
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +5% Strength for 4.5s on Kill. Stacks 5 times.
- Tier 2: +6% Strength for 4.5s on Kill. Stacks 5 times.
- Tier 3: +7% Strength for 4.5s on Kill. Stacks 5 times.
- Tier 4: +8% Strength for 4.5s on Kill. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +5% | +6% | +7% | +8% |
| stacks | 5 | 5 | 5 | 5 |
| time | 4.5 | 4.5 | 4.5 | 4.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_p1_increase_power_on_kill_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_forcesword_p1_increase_power_on_kill_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 5
- `stat_buffs.power_level_modifier`: 0.05 / 0.06 / 0.07 / 0.08  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_p1_increase_power_on_kill_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_forcesword_p1_increase_power_on_kill_child
- `child_duration` = 4.5
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_kill` = 1
- `stacks_to_remove` = 5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.05 | 0.06 | 0.07 | 0.08 |

---

## Superiority

- Item: `content/items/traits/bespoke_forcesword_p1/elite_kills_grants_stackable_power`
- Trait template: `weapon_trait_bespoke_forcesword_p1_elite_kills_grants_stackable_power`
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +5% Strength for 7 s on Elite and Specialist Kill. Stacks 3 times, deteriorating one at a time.
- Tier 2: +7.5% Strength for 7 s on Elite and Specialist Kill. Stacks 3 times, deteriorating one at a time.
- Tier 3: +10% Strength for 7 s on Elite and Specialist Kill. Stacks 3 times, deteriorating one at a time.
- Tier 4: +12.5% Strength for 7 s on Elite and Specialist Kill. Stacks 3 times, deteriorating one at a time.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +5% | +7.5% | +10% | +12.5% |
| stacks | 3 | 3 | 3 | 3 |
| time | 7 | 7 | 7 | 7 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_p1_elite_kills_grants_stackable_power_parent`:

- `add_child_proc_events.on_kill`: 1
- `child_buff_template`: weapon_trait_bespoke_forcesword_p1_elite_kills_grants_stackable_power_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `specific_check_proc_funcs.on_kill`: `check_proc_functions.on_elite_or_special_kill` ([source](functions.md#h-check_proc_functions-on_elite_or_special_kill))
- `stacks_to_remove`: 1
- `stat_buffs.power_level_modifier`: 0.05 / 0.075 / 0.1 / 0.125  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_p1_elite_kills_grants_stackable_power_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `child_buff_template` = weapon_trait_bespoke_forcesword_p1_elite_kills_grants_stackable_power_child
- `child_duration` = 7
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_kill` = 1
- `specific_check_proc_funcs.on_kill` = `check_proc_functions.on_elite_or_special_kill` ([source](functions.md#h-check_proc_functions-on_elite_or_special_kill))
- `stacks_to_remove` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.05 | 0.075 | 0.1 | 0.125 |

---

## Uncanny Strike

- Item: `content/items/traits/bespoke_forcesword_p1/stacking_rending_on_weakspot`
- Trait template: `weapon_trait_bespoke_forcesword_p1_stacking_rending_on_weakspot`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Hitting an enemy's weakspot applies 2 stacks of 2.5% Brittleness. Duration 5 seconds. 16 max stacks. 
- Tier 2: Hitting an enemy's weakspot applies 4 stacks of 2.5% Brittleness. Duration 5 seconds. 16 max stacks. 
- Tier 3: Hitting an enemy's weakspot applies 6 stacks of 2.5% Brittleness. Duration 5 seconds. 16 max stacks. 
- Tier 4: Hitting an enemy's weakspot applies 8 stacks of 2.5% Brittleness. Duration 5 seconds. 16 max stacks. 

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| max_stacks | 16 | 16 | 16 | 16 |
| rending | 2.5% | 2.5% | 2.5% | 2.5% |
| stacks | 2 | 4 | 6 | 8 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_p1_stacking_rending_on_weakspot_parent`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_p1_stacking_rending_on_weakspot_parent`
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
| `target_buff_data.num_stacks_on_proc` | 2 | 4 | 6 | 8 |

---

## Unstable Power

- Item: `content/items/traits/bespoke_forcesword_p1/warp_charge_power_bonus`
- Trait template: `weapon_trait_bespoke_forcesword_p1_warp_charge_power_bonus`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Up to +14% Strength, scaling with Peril.
- Tier 2: Up to +16% Strength, scaling with Peril.
- Tier 3: Up to +18% Strength, scaling with Peril.
- Tier 4: Up to +20% Strength, scaling with Peril.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +14% | +16% | +18% | +20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_p1_warp_charge_power_bonus`:

- `conditional_stat_buffs.power_level_modifier`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.power_level_modifier`: 0.035 / 0.04 / 0.045 / 0.05  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_p1_warp_charge_power_bonus`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2138))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.power_level_modifier` = 0.05
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2135))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2128))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.035 | 0.04 | 0.045 | 0.05 |

---
