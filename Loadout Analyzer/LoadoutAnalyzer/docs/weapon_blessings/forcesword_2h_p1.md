# forcesword_2h_p1

Kind: melee. Weapons in the game files: `forcesword_2h_p1_m1` (Covenant Mk VI Blaze Force Greatsword), `forcesword_2h_p1_m2`.

12 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## (no in-game name) guaranteed_melee_crit_on_activated_kill

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_forcesword_2h_p1_guaranteed_melee_crit_on_activated_kill`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +40% | +60% | +80% | +100% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_2h_p1_guaranteed_melee_crit_on_activated_kill`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_2h_p1_guaranteed_melee_crit_on_activated_kill`
Template as defined in the game files (before any tier override):

- `buff_data.internal_buff_name` = weapon_trait_bespoke_forcesword_2h_p1_guaranteed_melee_crit_on_activated_kill_effect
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

## (no in-game name) increased_attack_cleave_on_multiple_hits

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_forcesword_2h_p1_increased_attack_cleave_on_multiple_hits`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| cleave | +140% | +160% | +180% | +200% |
| multiple_hit | 3 | 3 | 3 | 3 |
| time | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_2h_p1_increased_attack_cleave_on_multiple_hits`:

- `active_duration`: 3
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.max_hit_mass_attack_modifier`: 0.5
- `stat_buffs.max_hit_mass_attack_modifier`: 1.4 / 1.6 / 1.8 / 2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_2h_p1_increased_attack_cleave_on_multiple_hits`
Template as defined in the game files (before any tier override):

- `active_duration` = 3
- `allow_proc_while_active` = true
- `buff_data.required_num_hits` = 3
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_stat_buffs.max_hit_mass_attack_modifier` = 0.5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.max_hit_mass_attack_modifier` | 1.4 | 1.6 | 1.8 | 2 |

---

## Blazing Spirit

- Item: `content/items/traits/bespoke_forcesword_2h_p1/warp_burninating_on_crit`
- Trait template: `weapon_trait_bespoke_forcesword_2h_p1_warp_burninating_on_crit`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Enemy gains 1 Stacks of Soulblaze on Critical Hit. Limited to 1 Stacks on Warpshock Slash Critical Hit.
- Tier 2: Enemy gains 2 Stacks of Soulblaze on Critical Hit. Limited to 1 Stacks on Warpshock Slash Critical Hit.
- Tier 3: Enemy gains 3 Stacks of Soulblaze on Critical Hit. Limited to 2 Stacks on Warpshock Slash Critical Hit.
- Tier 4: Enemy gains 4 Stacks of Soulblaze on Critical Hit. Limited to 3 Stacks on Warpshock Slash Critical Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| limit_stacks | 1 | 1 | 2 | 3 |
| max_stacks | 3 | 6 | 9 | 12 |
| stacks | 1 | 2 | 3 | 4 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_2h_p1_warp_burninating_on_crit`:

- `check_proc_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2306))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_2h_p1_warp_burninating_on_crit`
Template as defined in the game files (before any tier override):

- `check_proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2306))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `num_stacks_on_proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2323))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.allow_weapon_special` = true
- `target_buff_data.internal_buff_name` = warp_fire
- `target_buff_data.max_stacks` = 6
- `target_buff_data.num_stacks_on_proc` = 2
- `target_buff_data.num_stacks_on_proc_special` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.max_stacks` | 3 | 6 | 9 | 12 |
| `target_buff_data.num_stacks_on_proc` | 1 | 2 | 3 | 4 |
| `target_buff_data.num_stacks_on_proc_special` | 1 | 1 | 2 | 3 |

---

## Deflector

- Item: `content/items/traits/bespoke_forcesword_2h_p1/can_block_ranged`
- Trait template: `weapon_trait_bespoke_forcesword_2h_p1_can_block_ranged`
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

Buff `weapon_trait_bespoke_forcesword_2h_p1_can_block_ranged`:

- `conditional_keywords[1]`: can_block_ranged
- `conditional_stat_buffs.block_cost_multiplier`: 1
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.block_cost_multiplier`: 0.775 / 0.75 / 0.725 / 0.7  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_2h_p1_can_block_ranged`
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

## Momentum

- Item: `content/items/traits/bespoke_forcesword_2h_p1/toughness_recovery_on_multiple_hits`
- Trait template: `weapon_trait_bespoke_forcesword_2h_p1_toughness_recovery_on_multiple_hits`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Hitting at least 3 enemies with an attack, restores +12% toughness.
- Tier 2: Hitting at least 3 enemies with an attack, restores +13% toughness.
- Tier 3: Hitting at least 3 enemies with an attack, restores +14% toughness.
- Tier 4: Hitting at least 3 enemies with an attack, restores +15% toughness.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| multiple_hit | 3 | 3 | 3 | 3 |
| toughness | +12% | +13% | +14% | +15% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_2h_p1_toughness_recovery_on_multiple_hits`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0.12
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_2h_p1_toughness_recovery_on_multiple_hits`
Template as defined in the game files (before any tier override):

- `buff_data.replenish_percentage` = 0.5
- `buff_data.required_num_hits` = 3
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration` = 0.12
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-767))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `buff_data.replenish_percentage` | 0.12 | 0.13 | 0.14 | 0.15 |

Tier overrides that are the same on every tier:

- `buff_data.required_num_hits` = 3

---

## Murderous Tranquility

- Item: `content/items/traits/bespoke_forcesword_2h_p1/vent_warp_charge_on_multiple_hits`
- Trait template: `weapon_trait_bespoke_forcesword_2h_p1_vent_warp_charge_on_multiple_hits`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Hitting at least 3 enemies with an attack, quells +2% Peril.
- Tier 2: Hitting at least 3 enemies with an attack, quells +3% Peril.
- Tier 3: Hitting at least 3 enemies with an attack, quells +4% Peril.
- Tier 4: Hitting at least 3 enemies with an attack, quells +5% Peril.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| multiple_hit | 3 | 3 | 3 | 3 |
| warp_charge | +2% | +3% | +4% | +5% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_2h_p1_vent_warp_charge_on_multiple_hits`:

- `check_proc_func`: `check_proc_functions.on_multiple_melee_hit` ([source](functions.md#h-check_proc_functions-on_multiple_melee_hit))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_2h_p1_vent_warp_charge_on_multiple_hits`
Template as defined in the game files (before any tier override):

- `buff_data.required_num_hits` = 3
- `check_proc_func` = `check_proc_functions.on_multiple_melee_hit` ([source](functions.md#h-check_proc_functions-on_multiple_melee_hit))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `shared_buff_functions.vent_warp_charge_proc_func` ([source](functions.md#h-shared_buff_functions-vent_warp_charge_proc_func))
- `show_in_hud_if_slot_is_wielded` = true
- `start_func` = `shared_buff_functions.vent_warp_charge_start_func` ([source](functions.md#h-shared_buff_functions-vent_warp_charge_start_func))
- `update_func` = `shared_buff_functions.vent_warp_charge_update_func` ([source](functions.md#h-shared_buff_functions-vent_warp_charge_update_func))
- `vent_percentage` = 0.01

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `vent_percentage` | 0.02 | 0.03 | 0.04 | 0.05 |

---

## Precognition

- Item: `content/items/traits/bespoke_forcesword_2h_p1/dodge_grants_finesse_damage`
- Trait template: `weapon_trait_bespoke_forcesword_2h_p1_dodge_grants_finesse_bonus` (paired by placeholders and 6 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_forcesword_2h_p1_dodge_grants_finesse_bonus`:

- `active_duration`: 2
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_successful_dodge`: 1
- `proc_stat_buffs.finesse_modifier_bonus`: 0.45 / 0.5 / 0.55 / 0.6  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_2h_p1_dodge_grants_finesse_bonus`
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

- Item: `content/items/traits/bespoke_forcesword_2h_p1/dodge_grants_crit_chance`
- Trait template: `weapon_trait_bespoke_forcesword_2h_p1_dodge_grants_critical_strike_chance` (paired by placeholders and 6 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_forcesword_2h_p1_dodge_grants_critical_strike_chance`:

- `active_duration`: 6
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_successful_dodge`: 1
- `proc_stat_buffs.critical_strike_chance`: 0.125 / 0.15 / 0.175 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_2h_p1_dodge_grants_critical_strike_chance`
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

- Item: `content/items/traits/bespoke_forcesword_2h_p1/chained_hits_increases_crit_chance`
- Trait template: `weapon_trait_bespoke_forcesword_2h_p1_chained_hits_increases_crit_chance`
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

Buff `weapon_trait_bespoke_forcesword_2h_p1_chained_hits_increases_crit_chance_parent`:

- `add_child_proc_events.on_sweep_finish`: 1
- `child_buff_template`: weapon_trait_bespoke_forcesword_2h_p1_chained_hits_increases_crit_chance_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_sweep_finish`: 1
- `stacks_to_remove`: 5
- `stat_buffs.critical_strike_chance`: 0.025 / 0.03 / 0.035 / 0.04  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_2h_p1_chained_hits_increases_crit_chance_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_sweep_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-113))
- `add_child_proc_events.on_sweep_finish` = 1
- `child_buff_template` = weapon_trait_bespoke_forcesword_2h_p1_chained_hits_increases_crit_chance_child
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

## Unstable Power

- Item: `content/items/traits/bespoke_forcesword_2h_p1/warp_charge_power_bonus`
- Trait template: `weapon_trait_bespoke_forcesword_2h_p1_warp_charge_power_bonus`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Up to +3.5% Strength, scaling with Peril.
- Tier 2: Up to +4% Strength, scaling with Peril.
- Tier 3: Up to +4.5% Strength, scaling with Peril.
- Tier 4: Up to +5% Strength, scaling with Peril.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +3.5% | +4% | +4.5% | +5% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_2h_p1_warp_charge_power_bonus`:

- `conditional_stat_buffs.power_level_modifier`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.power_level_modifier`: 0.035 / 0.04 / 0.045 / 0.05  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_2h_p1_warp_charge_power_bonus`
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

## Warp Slice

- Item: `content/items/traits/bespoke_forcesword_2h_p1/wind_slash_periodically_crits`
- Trait template: `weapon_trait_bespoke_forcesword_2h_p1_wind_slash_crits` (paired by placeholders and 1 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_sweep_start`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Guaranteed Activated Critical Strike. 30s Cooldown.
- Tier 2: Guaranteed Activated Critical Strike. 25s Cooldown.
- Tier 3: Guaranteed Activated Critical Strike. 20s Cooldown.
- Tier 4: Guaranteed Activated Critical Strike. 15s Cooldown.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| cooldown | 30 | 25 | 20 | 15 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_forcesword_2h_p1_wind_slash_crits`:

- `check_proc_func`: `check_proc_functions.is_weapon_special_active` ([source](functions.md#h-check_proc_functions-is_weapon_special_active))
- `conditional_keywords[1]`: guaranteed_wind_slash_critical_strike
- `conditional_keywords_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2343))
- `cooldown_duration`: 30 / 25 / 20 / 15  (tier 1 / 2 / 3 / 4)
- `max_stacks`: 1
- `proc_events.on_sweep_start`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_2h_p1_wind_slash_crits`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.is_weapon_special_active` ([source](functions.md#h-check_proc_functions-is_weapon_special_active))
- `class_name` = proc_buff
- `conditional_keywords[1]` = guaranteed_wind_slash_critical_strike
- `conditional_keywords_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2343))
- `cooldown_duration` = 50
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_sweep_start` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2347))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `cooldown_duration` | 30 | 25 | 20 | 15 |

---

## Wrath

- Item: `content/items/traits/bespoke_forcesword_2h_p1/chained_hits_increases_cleave`
- Trait template: `weapon_trait_bespoke_forcesword_2h_p1_chained_hits_increases_melee_cleave` (paired by placeholders and 10 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_forcesword_2h_p1_chained_hits_increases_melee_cleave_parent`:

- `add_child_proc_events.on_sweep_finish`: 1
- `child_buff_template`: weapon_trait_bespoke_forcesword_2h_p1_chained_hits_increases_melee_cleave_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_sweep_finish`: 1
- `stacks_to_remove`: 5
- `stat_buffs.max_hit_mass_attack_modifier`: 0.25 / 0.3 / 0.35 / 0.4  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_forcesword_2h_p1_chained_hits_increases_melee_cleave_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_sweep_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-79))
- `add_child_proc_events.on_sweep_finish` = 1
- `child_buff_template` = weapon_trait_bespoke_forcesword_2h_p1_chained_hits_increases_melee_cleave_child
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
