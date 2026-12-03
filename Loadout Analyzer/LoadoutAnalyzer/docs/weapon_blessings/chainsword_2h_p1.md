# chainsword_2h_p1

Kind: melee. Weapons in the game files: `chainsword_2h_p1_m1` (Tigrus Mk II Heavy Eviscerator), `chainsword_2h_p1_m2`.

10 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Bloodletter

- Item: `content/items/traits/bespoke_chainsword_2h_p1/bleed_on_activated_hit`
- Trait template: `weapon_trait_bespoke_chainsword_2h_p1_bleed_on_activated_hit`
- Mechanism: `proc_buff`, `triggered by on_bleed_on_activated_hit_trait_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: 3 Bleed Stacks from Special Attacks.
- Tier 2: 4 Bleed Stacks from Special Attacks.
- Tier 3: 5 Bleed Stacks from Special Attacks.
- Tier 4: 6 Bleed Stacks from Special Attacks.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| stacks | 3 | 4 | 5 | 6 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_chainsword_2h_p1_bleed_on_activated_hit`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_bleed_on_activated_hit_trait_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_chainsword_2h_p1_bleed_on_activated_hit`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_bleed_on_activated_hit_trait_hit` = 1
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

## Bloodthirsty

- Item: `content/items/traits/bespoke_chainsword_2h_p1/guaranteed_melee_crit_on_activated_kill`
- Trait template: `weapon_trait_bespoke_chainsword_2h_p1_guaranteed_melee_crit_on_activated_kill`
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

Buff `weapon_trait_bespoke_chainsword_2h_p1_guaranteed_melee_crit_on_activated_kill`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_chainsword_2h_p1_guaranteed_melee_crit_on_activated_kill`
Template as defined in the game files (before any tier override):

- `buff_data.internal_buff_name` = weapon_trait_bespoke_chainsword_2h_p1_guaranteed_melee_crit_on_activated_kill_effect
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

## Momentum

- Item: `content/items/traits/bespoke_chainsword_2h_p1/toughness_recovery_on_multiple_hits`
- Trait template: `weapon_trait_bespoke_chainsword_2h_p1_toughness_recovery_on_multiple_hits`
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

Buff `weapon_trait_bespoke_chainsword_2h_p1_toughness_recovery_on_multiple_hits`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0.12
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_chainsword_2h_p1_toughness_recovery_on_multiple_hits`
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

## Opportunist

- Item: `content/items/traits/bespoke_chainsword_2h_p1/armor_penetration_against_staggered`
- Trait template: `weapon_trait_bespoke_chainsword_2h_p1_rending_vs_staggered` (paired by placeholders and 9 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_chainsword_2h_p1_rending_vs_staggered`:

- `conditional_stat_buffs.melee_rending_vs_staggered_multiplier`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_chainsword_2h_p1_rending_vs_staggered`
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

## Perfect Strike

- Item: `content/items/traits/bespoke_chainsword_2h_p1/pass_past_armor_on_crit`
- Trait template: `weapon_trait_bespoke_chainsword_2h_p1_pass_past_armor_on_crit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Critical Hits ignore Hit Mass bonus from Armour. +2.5% Melee Critical Hit Damage.
- Tier 2: Critical Hits ignore Hit Mass bonus from Armour. +5% Melee Critical Hit Damage.
- Tier 3: Critical Hits ignore Hit Mass bonus from Armour. +7.5% Melee Critical Hit Damage.
- Tier 4: Critical Hits ignore Hit Mass bonus from Armour. +10% Melee Critical Hit Damage.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_damage | +2.5% | +5% | +7.5% | +10% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_chainsword_2h_p1_pass_past_armor_on_crit`:

- `conditional_keywords[1]`: use_reduced_hit_mass
- `conditional_keywords[2]`: ignore_armor_aborts_attack
- `conditional_stat_buffs.melee_critical_strike_damage`: 0.025 / 0.05 / 0.075 / 0.1  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))

### Full buff templates

#### Buff `weapon_trait_bespoke_chainsword_2h_p1_pass_past_armor_on_crit`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_keywords[1]` = use_reduced_hit_mass
- `conditional_keywords[2]` = ignore_armor_aborts_attack
- `conditional_stat_buffs.melee_critical_strike_damage` = 0.025
- `conditional_stat_buffs_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `predicted` = false
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-450))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.melee_critical_strike_damage` | 0.025 | 0.05 | 0.075 | 0.1 |

---

## Rampage

- Item: `content/items/traits/bespoke_chainsword_2h_p1/increased_melee_damage_on_multiple_hits`
- Trait template: `weapon_trait_bespoke_chainsword_2h_p1_increased_melee_damage_on_multiple_hits`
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

Buff `weapon_trait_bespoke_chainsword_2h_p1_increased_melee_damage_on_multiple_hits`:

- `active_duration`: 3.5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.melee_power_level_modifier`: 0.5
- `stat_buffs.melee_power_level_modifier`: 0.24 / 0.28 / 0.32 / 0.36  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_chainsword_2h_p1_increased_melee_damage_on_multiple_hits`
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

## Rev it Up

- Item: `content/items/traits/bespoke_chainsword_2h_p1/movement_speed_on_activation`
- Trait template: `weapon_trait_bespoke_chainsword_2h_p1_movement_speed_on_activation`
- Mechanism: `proc_buff`, `triggered by on_weapon_special_activate`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +17% Movement Speed for 2s on Weapon Special Activation.
- Tier 2: +18% Movement Speed for 2s on Weapon Special Activation.
- Tier 3: +19% Movement Speed for 2s on Weapon Special Activation.
- Tier 4: +20% Movement Speed for 2s on Weapon Special Activation.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| movement_speed | +17% | +18% | +19% | +20% |
| time | 2 | 2 | 2 | 2 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_chainsword_2h_p1_movement_speed_on_activation`:

- `active_duration`: 2
- `check_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_weapon_special_activate`: 1
- `proc_stat_buffs.movement_speed`: 0.5
- `stat_buffs.movement_speed`: 0.17 / 0.18 / 0.19 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_chainsword_2h_p1_movement_speed_on_activation`
Template as defined in the game files (before any tier override):

- `active_duration` = 2
- `check_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `force_predicted_proc` = true
- `predicted` = false
- `proc_events.on_weapon_special_activate` = 1
- `proc_stat_buffs.movement_speed` = 0.5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.movement_speed` | 0.17 | 0.18 | 0.19 | 0.2 |

Tier overrides that are the same on every tier:

- `active_duration` = 2

---

## Savage Sweep

- Item: `content/items/traits/bespoke_chainsword_2h_p1/increased_attack_cleave_on_multiple_hits`
- Trait template: `weapon_trait_bespoke_chainsword_2h_p1_increased_attack_cleave_on_multiple_hits`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Hitting at least 3 enemies with an attack, increases your cleave by +140% for 3 seconds.
- Tier 2: Hitting at least 3 enemies with an attack, increases your cleave by +160% for 3 seconds.
- Tier 3: Hitting at least 3 enemies with an attack, increases your cleave by +180% for 3 seconds.
- Tier 4: Hitting at least 3 enemies with an attack, increases your cleave by +200% for 3 seconds.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| cleave | +140% | +160% | +180% | +200% |
| multiple_hit | 3 | 3 | 3 | 3 |
| time | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_chainsword_2h_p1_increased_attack_cleave_on_multiple_hits`:

- `active_duration`: 3
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.max_hit_mass_attack_modifier`: 0.5
- `stat_buffs.max_hit_mass_attack_modifier`: 1.4 / 1.6 / 1.8 / 2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_chainsword_2h_p1_increased_attack_cleave_on_multiple_hits`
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

## Shred

- Item: `content/items/traits/bespoke_chainsword_2h_p1/chained_hits_increases_crit_chance`
- Trait template: `weapon_trait_bespoke_chainsword_2h_p1_chained_hits_increases_crit_chance`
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

Buff `weapon_trait_bespoke_chainsword_2h_p1_chained_hits_increases_crit_chance_parent`:

- `add_child_proc_events.on_sweep_finish`: 1
- `child_buff_template`: weapon_trait_bespoke_chainsword_2h_p1_chained_hits_increases_crit_chance_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_sweep_finish`: 1
- `stacks_to_remove`: 5
- `stat_buffs.critical_strike_chance`: 0.025 / 0.03 / 0.035 / 0.04  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_chainsword_2h_p1_chained_hits_increases_crit_chance_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_sweep_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-113))
- `add_child_proc_events.on_sweep_finish` = 1
- `child_buff_template` = weapon_trait_bespoke_chainsword_2h_p1_chained_hits_increases_crit_chance_child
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

## Wrath

- Item: `content/items/traits/bespoke_chainsword_2h_p1/chained_hits_increases_cleave`
- Trait template: `weapon_trait_bespoke_chainsword_2h_p1_chained_hits_increases_melee_cleave` (paired by placeholders and 10 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_chainsword_2h_p1_chained_hits_increases_melee_cleave_parent`:

- `add_child_proc_events.on_sweep_finish`: 1
- `child_buff_template`: weapon_trait_bespoke_chainsword_2h_p1_chained_hits_increases_melee_cleave_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_sweep_finish`: 1
- `stacks_to_remove`: 5
- `stat_buffs.max_hit_mass_attack_modifier`: 0.25 / 0.3 / 0.35 / 0.4  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_chainsword_2h_p1_chained_hits_increases_melee_cleave_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_sweep_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-79))
- `add_child_proc_events.on_sweep_finish` = 1
- `child_buff_template` = weapon_trait_bespoke_chainsword_2h_p1_chained_hits_increases_melee_cleave_child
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
