# combatsword_p1

Kind: melee. Weapons in the game files: `combatsword_p1_m1` (Catachan Mk I "Devil's Claw" Sword), `combatsword_p1_m2`, `combatsword_p1_m3`.

10 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Devastating Strike

- Item: `content/items/traits/bespoke_combatsword_p1/infinite_melee_cleave_on_crit`
- Trait template: `weapon_trait_bespoke_combatsword_p1_infinite_melee_cleave_on_crit`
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

Buff `weapon_trait_bespoke_combatsword_p1_infinite_melee_cleave_on_crit`:

- `active_duration`: 5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.max_hit_mass_attack_modifier`: 0.5
- `stat_buffs.max_hit_mass_attack_modifier`: 0.65 / 0.7 / 0.75 / 0.8  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_combatsword_p1_infinite_melee_cleave_on_crit`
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

## Hammerblow

- Item: `content/items/traits/bespoke_combatsword_p1/stacking_increase_impact_on_hit`
- Trait template: `weapon_trait_bespoke_combatsword_p1_stacking_increase_impact_on_hit`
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

Buff `weapon_trait_bespoke_combatsword_p1_stacking_increase_impact_on_hit_parent`:

- `add_child_proc_events.on_hit`: 1
- `check_proc_func`: `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template`: weapon_trait_bespoke_combatsword_p1_stacking_increase_impact_on_hit_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 5
- `stat_buffs.melee_impact_modifier`: 0.19 / 0.21 / 0.23 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_combatsword_p1_stacking_increase_impact_on_hit_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_hit` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template` = weapon_trait_bespoke_combatsword_p1_stacking_increase_impact_on_hit_child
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

## Rampage

- Item: `content/items/traits/bespoke_combatsword_p1/increased_melee_damage_on_multiple_hits`
- Trait template: `weapon_trait_bespoke_combatsword_p1_increased_melee_damage_on_multiple_hits`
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

Buff `weapon_trait_bespoke_combatsword_p1_increased_melee_damage_on_multiple_hits`:

- `active_duration`: 3.5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.melee_power_level_modifier`: 0.5
- `stat_buffs.melee_power_level_modifier`: 0.24 / 0.28 / 0.32 / 0.36  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_combatsword_p1_increased_melee_damage_on_multiple_hits`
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

## Savage Sweep

- Item: `content/items/traits/bespoke_combatsword_p1/increased_attack_cleave_on_multiple_hits`
- Trait template: `weapon_trait_bespoke_combatsword_p1_increased_attack_cleave_on_multiple_hits`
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

Buff `weapon_trait_bespoke_combatsword_p1_increased_attack_cleave_on_multiple_hits`:

- `active_duration`: 3
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_stat_buffs.max_hit_mass_attack_modifier`: 0.5
- `stat_buffs.max_hit_mass_attack_modifier`: 1.4 / 1.6 / 1.8 / 2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_combatsword_p1_increased_attack_cleave_on_multiple_hits`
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

- Item: `content/items/traits/bespoke_combatsword_p1/chained_hits_increases_crit_chance`
- Trait template: `weapon_trait_bespoke_combatsword_p1_chained_hits_increases_crit_chance`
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

Buff `weapon_trait_bespoke_combatsword_p1_chained_hits_increases_crit_chance_parent`:

- `add_child_proc_events.on_sweep_finish`: 1
- `child_buff_template`: weapon_trait_bespoke_combatsword_p1_chained_hits_increases_crit_chance_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_sweep_finish`: 1
- `stacks_to_remove`: 5
- `stat_buffs.critical_strike_chance`: 0.025 / 0.03 / 0.035 / 0.04  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_combatsword_p1_chained_hits_increases_crit_chance_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_sweep_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-113))
- `add_child_proc_events.on_sweep_finish` = 1
- `child_buff_template` = weapon_trait_bespoke_combatsword_p1_chained_hits_increases_crit_chance_child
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

## Skullcrusher

- Item: `content/items/traits/bespoke_combatsword_p1/staggered_targets_receive_increased_damage_debuff`
- Trait template: `weapon_trait_bespoke_combatsword_p1_staggered_targets_receive_increased_damage_debuff`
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

Buff `weapon_trait_bespoke_combatsword_p1_staggered_targets_receive_increased_damage_debuff`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_combatsword_p1_staggered_targets_receive_increased_damage_debuff`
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

## Thunderstrike

- Item: `content/items/traits/bespoke_combatsword_p1/staggered_targets_receive_increased_stagger_debuff`
- Trait template: `weapon_trait_bespoke_combatsword_p1_staggered_targets_receive_increased_stagger_debuff`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Target receives 1 Stack(s) of +10% Impact if already Staggered. Lasts 5s.
- Tier 2: Target receives 2 Stack(s) of +10% Impact if already Staggered. Lasts 5s.
- Tier 3: Target receives 3 Stack(s) of +10% Impact if already Staggered. Lasts 5s.
- Tier 4: Target receives 4 Stack(s) of +10% Impact if already Staggered. Lasts 5s.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| impact | +10% | +10% | +10% | +10% |
| stacks | 1 | 2 | 3 | 4 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_combatsword_p1_staggered_targets_receive_increased_stagger_debuff`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_combatsword_p1_staggered_targets_receive_increased_stagger_debuff`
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

## Trauma

- Item: `content/items/traits/bespoke_combatsword_p1/consecutive_hits_increases_stagger`
- Trait template: `weapon_trait_bespoke_combatsword_p1_consecutive_hits_increases_stagger`
- Mechanism: `triggered by on_hit`, `weapon_trait_target_number_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +14% Impact for 2 seconds on Repeated Hit. Stacks 5 times.
- Tier 2: +16% Impact for 2 seconds on Repeated Hit. Stacks 5 times.
- Tier 3: +18% Impact for 2 seconds on Repeated Hit. Stacks 5 times.
- Tier 4: +20% Impact for 2 seconds on Repeated Hit. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| impact | +14% | +16% | +18% | +20% |
| stacks | 5 | 5 | 5 | 5 |
| time | 2 | 2 | 2 | 2 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_combatsword_p1_consecutive_hits_increases_stagger_parent`:

- `check_proc_func`: `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template`: weapon_trait_bespoke_combatsword_p1_consecutive_hits_increases_stagger_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 0
- `stat_buffs.melee_impact_modifier`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_combatsword_p1_consecutive_hits_increases_stagger_parent`
Template as defined in the game files (before any tier override):

- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.on_item_match` ([source](functions.md#h-check_proc_functions-on_item_match))
- `child_buff_template` = weapon_trait_bespoke_combatsword_p1_consecutive_hits_increases_stagger_child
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

## Vicious Slice

- Item: `content/items/traits/bespoke_combatsword_p1/increase_stagger_per_hit_in_sweep`
- Trait template: `weapon_trait_bespoke_combatsword_p1_increase_stagger_per_hit_in_sweep`
- Mechanism: `adds a child stack on on_hit`, `triggered by on_hit`, `triggered by on_sweep_finish`, `triggered by on_sweep_start`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +14% Impact to Target for each Enemy already Hit by the same Attack
- Tier 2: +16% Impact to Target for each Enemy already Hit by the same Attack
- Tier 3: +18% Impact to Target for each Enemy already Hit by the same Attack
- Tier 4: +20% Impact to Target for each Enemy already Hit by the same Attack

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| impact | +14% | +16% | +18% | +20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_combatsword_p1_increase_stagger_per_hit_in_sweep_parent`:

- `add_child_proc_events.on_hit`: 1
- `child_buff_template`: weapon_trait_bespoke_combatsword_p1_increase_stagger_per_hit_in_sweep_child
- `clear_child_stacks_proc_events.on_sweep_finish`: true
- `clear_child_stacks_proc_events.on_sweep_start`: true
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_events.on_sweep_finish`: 1
- `proc_events.on_sweep_start`: 1
- `stacks_to_remove`: 5
- `stat_buffs.melee_impact_modifier`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_combatsword_p1_increase_stagger_per_hit_in_sweep_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_hit` = 1
- `child_buff_template` = weapon_trait_bespoke_combatsword_p1_increase_stagger_per_hit_in_sweep_child
- `class_name` = weapon_trait_parent_proc_buff
- `clear_child_stacks_proc_events.on_sweep_finish` = true
- `clear_child_stacks_proc_events.on_sweep_start` = true
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_events.on_sweep_finish` = 1
- `proc_events.on_sweep_start` = 1
- `specific_check_proc_func.on_hit` = function ([source](functions.md#f-weapon_traits_bespoke_combatsword_p1_buff_templates-49))
- `specific_check_proc_func.on_sweep_finish` = function ([source](functions.md#f-weapon_traits_bespoke_combatsword_p1_buff_templates-52))
- `specific_check_proc_func.on_sweep_start` = function ([source](functions.md#f-weapon_traits_bespoke_combatsword_p1_buff_templates-46))
- `specific_proc_func.on_sweep_finish` = function ([source](functions.md#f-weapon_traits_bespoke_combatsword_p1_buff_templates-60))
- `specific_proc_func.on_sweep_start` = function ([source](functions.md#f-weapon_traits_bespoke_combatsword_p1_buff_templates-57))
- `stacks_to_remove` = 5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_impact_modifier` | 0.14 | 0.16 | 0.18 | 0.2 |

---

## Wrath

- Item: `content/items/traits/bespoke_combatsword_p1/chained_hits_increases_cleave`
- Trait template: `weapon_trait_bespoke_combatsword_p1_chained_hits_increases_melee_cleave` (paired by placeholders and 10 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_combatsword_p1_chained_hits_increases_melee_cleave_parent`:

- `add_child_proc_events.on_sweep_finish`: 1
- `child_buff_template`: weapon_trait_bespoke_combatsword_p1_chained_hits_increases_melee_cleave_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_sweep_finish`: 1
- `stacks_to_remove`: 5
- `stat_buffs.max_hit_mass_attack_modifier`: 0.25 / 0.3 / 0.35 / 0.4  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_combatsword_p1_chained_hits_increases_melee_cleave_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_sweep_finish` = function ([source](functions.md#f-base_weapon_trait_buff_templates-79))
- `add_child_proc_events.on_sweep_finish` = 1
- `child_buff_template` = weapon_trait_bespoke_combatsword_p1_chained_hits_increases_melee_cleave_child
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
