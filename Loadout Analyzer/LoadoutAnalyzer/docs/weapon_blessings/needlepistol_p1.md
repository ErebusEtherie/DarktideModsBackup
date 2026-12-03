# needlepistol_p1

Kind: ranged. Weapons in the game files: `needlepistol_p1_m1`, `needlepistol_p1_m2` (Branx MKIV Needle Pistol), `needlepistol_p1_m3`.

13 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## (no in-game name) allow_flanking_and_increased_damage_when_flanking

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_needlepistol_p1_allow_flanking_and_increased_damage_when_flanking`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +32.5% | +35% | +37.5% | +40% |

### Full buff templates

#### Buff `weapon_trait_bespoke_needlepistol_p1_allow_flanking_and_increased_damage_when_flanking`
No template found in the weapon trait buff files.

---

## (no in-game name) consecutive_hits_increases_close_damage

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_needlepistol_p1_consecutive_hits_increases_close_damage`
- Mechanism: `triggered by on_hit`, `weapon_trait_target_number_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +4.5% | +5% | +5.5% | +6% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_needlepistol_p1_consecutive_hits_increases_close_damage_parent`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_laspistol_p1_consecutive_hits_increases_close_damage_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 0
- `stat_buffs.damage_near`: 0.045 / 0.05 / 0.055 / 0.06  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_needlepistol_p1_consecutive_hits_increases_close_damage_parent`
Template as defined in the game files (before any tier override):

- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_laspistol_p1_consecutive_hits_increases_close_damage_child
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
| `stat_buffs.damage_near` | 0.045 | 0.05 | 0.055 | 0.06 |

---

## (no in-game name) toughness_on_crit_kills

- Item: none in the exported item list (a template with no in-game name)
- Trait template: `weapon_trait_bespoke_needlepistol_p1_toughness_on_crit_kills`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description: none exported.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| toughness | +10% | +12% | +14% | +16% |

### Full buff templates

#### Buff `weapon_trait_bespoke_needlepistol_p1_toughness_on_crit_kills`
No template found in the weapon trait buff files.

---

## Between the Eyes

- Item: `content/items/traits/bespoke_needlepistol_p1/suppression_negation_on_weakspot`
- Trait template: `weapon_trait_bespoke_needlepistol_p1_suppression_negation_on_weakspot`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Gain Suppression Immunity for 2.40s on Weak Spot Hit.
- Tier 2: Gain Suppression Immunity for 2.80s on Weak Spot Hit.
- Tier 3: Gain Suppression Immunity for 3.2s on Weak Spot Hit.
- Tier 4: Gain Suppression Immunity for 3.6s on Weak Spot Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| time | 2.40 | 2.80 | 3.2 | 3.6 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_needlepistol_p1_suppression_negation_on_weakspot`:

- `active_duration`: 2.4 / 2.8 / 3.2 / 3.6  (tier 1 / 2 / 3 / 4)
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_keywords[1]`: suppression_immune

### Full buff templates

#### Buff `weapon_trait_bespoke_needlepistol_p1_suppression_negation_on_weakspot`
Template as defined in the game files (before any tier override):

- `active_duration` = 1
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1822))
- `proc_keywords[1]` = suppression_immune

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `active_duration` | 2.4 | 2.8 | 3.2 | 3.6 |

---

## Concentrated Fire

- Item: `content/items/traits/bespoke_needlepistol_p1/crit_chance_on_chained_weakspot_hits`
- Trait template: `weapon_trait_bespoke_needlepistol_p1_chained_weakspot_hits_increases_crit_chance` (paired by a name alias, because the item list does not name its template: check the numbers in game)
- Mechanism: `adds a child stack on on_shoot`, `triggered by on_shoot`, `weapon_trait_activated_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Up to +2% Critical Chance on Chained Ranged Weak Spot Hit (Any Target).
- Tier 2: Up to +3% Critical Chance on Chained Ranged Weak Spot Hit (Any Target).
- Tier 3: Up to +4% Critical Chance on Chained Ranged Weak Spot Hit (Any Target).
- Tier 4: Up to +5% Critical Chance on Chained Ranged Weak Spot Hit (Any Target).

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +2% | +3% | +4% | +5% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_needlepistol_p1_chained_weakspot_hits_increases_crit_chance_parent`:

- `add_child_proc_events.on_shoot`: 1
- `child_buff_template`: weapon_trait_bespoke_needlepistol_p1_chained_weakspot_hits_increases_crit_chance_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_shoot`: 1
- `stat_buffs.critical_strike_chance`: 0.02 / 0.03 / 0.04 / 0.05  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_needlepistol_p1_chained_weakspot_hits_increases_crit_chance_parent`
Template as defined in the game files (before any tier override):

- `active_proc_func.on_shoot` = function ([source](functions.md#f-base_weapon_trait_buff_templates-201))
- `add_child_proc_events.on_shoot` = 1
- `child_buff_template` = weapon_trait_bespoke_needlepistol_p1_chained_weakspot_hits_increases_crit_chance_child
- `class_name` = weapon_trait_activated_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_shoot` = 1
- `reset_update_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-60))
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-52))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.critical_strike_chance` | 0.02 | 0.03 | 0.04 | 0.05 |

---

## Desperado

- Item: `content/items/traits/bespoke_needlepistol_p1/crit_chance_on_successful_dodge`
- Trait template: `weapon_trait_bespoke_needlepistol_p1_dodge_grants_critical_strike_chance` (paired by placeholders and 3 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_needlepistol_p1_dodge_grants_critical_strike_chance`:

- `active_duration`: 6
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_successful_dodge`: 1
- `proc_stat_buffs.critical_strike_chance`: 0.125 / 0.15 / 0.175 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_needlepistol_p1_dodge_grants_critical_strike_chance`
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

## Ghost

- Item: `content/items/traits/bespoke_needlepistol_p1/count_as_dodge_vs_ranged_on_weakspot`
- Trait template: `weapon_trait_bespoke_needlepistol_p1_count_as_dodge_vs_ranged_on_weakspot`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Immune to Ranged Attacks for 0.6s on Weak Spot Hit.
- Tier 2: Immune to Ranged Attacks for 0.8s on Weak Spot Hit.
- Tier 3: Immune to Ranged Attacks for 1s on Weak Spot Hit.
- Tier 4: Immune to Ranged Attacks for 1.20s on Weak Spot Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| time | 0.6 | 0.8 | 1 | 1.20 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_needlepistol_p1_count_as_dodge_vs_ranged_on_weakspot`:

- `active_duration`: 0.6 / 0.8 / 1 / 1.2  (tier 1 / 2 / 3 / 4)
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_keywords[1]`: count_as_dodge_vs_ranged

### Full buff templates

#### Buff `weapon_trait_bespoke_needlepistol_p1_count_as_dodge_vs_ranged_on_weakspot`
Template as defined in the game files (before any tier override):

- `active_duration` = 2
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_keywords[1]` = count_as_dodge_vs_ranged

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `active_duration` | 0.6 | 0.8 | 1 | 1.2 |

---

## Gloryhunter

- Item: `content/items/traits/bespoke_needlepistol_p1/toughness_on_elite_kills`
- Trait template: `weapon_trait_bespoke_needlepistol_p1_toughness_on_elite_kills`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +17.5% Toughness on Elite Kill.
- Tier 2: +20% Toughness on Elite Kill.
- Tier 3: +22.5% Toughness on Elite Kill.
- Tier 4: +25% Toughness on Elite Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| toughness | +17.5% | +20% | +22.5% | +25% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_needlepistol_p1_toughness_on_elite_kills`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_needlepistol_p1_toughness_on_elite_kills`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_func` = `shared_buff_functions.regain_toughness_proc_func` ([source](functions.md#h-shared_buff_functions-regain_toughness_proc_func))
- `toughness_fixed_percentage` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `toughness_fixed_percentage` | 0.175 | 0.2 | 0.225 | 0.25 |

---

## Hot-Shot

- Item: `content/items/traits/bespoke_needlepistol_p1/cleave_on_weakspot_hits`
- Trait template: `weapon_trait_bespoke_needlepistol_p1_target_hit_mass_reduction_on_weakspot_hits` (paired by placeholders and 3 families, because the item list does not name its template: check the numbers in game)
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: Weak Spot Hits gain 20% Cleave.
- Tier 2: Weak Spot Hits gain 30% Cleave.
- Tier 3: Weak Spot Hits gain 40% Cleave.
- Tier 4: Weak Spot Hits gain 50% Cleave.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| hit_mass_reduction | 20% | 30% | 40% | 50% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_needlepistol_p1_target_hit_mass_reduction_on_weakspot_hits`:

- `conditional_stat_buffs.consumed_hit_mass_modifier_on_weakspot_hit`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.consumed_hit_mass_modifier_on_weakspot_hit`: 0.8 / 0.7 / 0.6 / 0.5  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_needlepistol_p1_target_hit_mass_reduction_on_weakspot_hits`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.consumed_hit_mass_modifier_on_weakspot_hit` = 0.5
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.consumed_hit_mass_modifier_on_weakspot_hit` | 0.8 | 0.7 | 0.6 | 0.5 |

---

## Point Blank

- Item: `content/items/traits/bespoke_needlepistol_p1/crit_chance_bonus_on_melee_kills`
- Trait template: `weapon_trait_bespoke_needlepistol_p1_crit_chance_bonus_on_melee_kills`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +14% Ranged Critical Chance after Melee Kill for 3.5 seconds.
- Tier 2: +16% Ranged Critical Chance after Melee Kill for 3.5 seconds.
- Tier 3: +18% Ranged Critical Chance after Melee Kill for 3.5 seconds.
- Tier 4: +20% Ranged Critical Chance after Melee Kill for 3.5 seconds.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +14% | +16% | +18% | +20% |
| time | 3.5 | 3.5 | 3.5 | 3.5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_needlepistol_p1_crit_chance_bonus_on_melee_kills`:

- `active_duration`: 3.5
- `check_proc_func`: `check_proc_functions.on_melee_kill` ([source](functions.md#h-check_proc_functions-on_melee_kill))
- `proc_events.on_kill`: 1
- `proc_stat_buffs.ranged_critical_strike_chance`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_needlepistol_p1_crit_chance_bonus_on_melee_kills`
Template as defined in the game files (before any tier override):

- `active_duration` = 2
- `check_proc_func` = `check_proc_functions.on_melee_kill` ([source](functions.md#h-check_proc_functions-on_melee_kill))
- `class_name` = proc_buff
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_stat_buffs.ranged_critical_strike_chance` = 0.05

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.ranged_critical_strike_chance` | 0.14 | 0.16 | 0.18 | 0.2 |

Tier overrides that are the same on every tier:

- `active_duration` = 3.5

---

## Run 'n' Gun

- Item: `content/items/traits/bespoke_needlepistol_p1/allow_hipfire_while_sprinting`
- Trait template: `weapon_trait_bespoke_needlepistol_p1_hipfire_while_sprinting` (paired by placeholders and 15 families, because the item list does not name its template: check the numbers in game)
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: You can Hipfire with this weapon while Sprinting. 6% Close Damage while Sprinting. Also reduces weapon spread at all times by -30%.
- Tier 2: You can Hipfire with this weapon while Sprinting. 9% Close Damage while Sprinting. Also reduces weapon spread at all times by -30%.
- Tier 3: You can Hipfire with this weapon while Sprinting. 12% Close Damage while Sprinting. Also reduces weapon spread at all times by -30%.
- Tier 4: You can Hipfire with this weapon while Sprinting. 15% Close Damage while Sprinting. Also reduces weapon spread at all times by -30%.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage_near | 6% | 9% | 12% | 15% |
| weapon_spread | -30% | -30% | -30% | -30% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_needlepistol_p1_hipfire_while_sprinting`:

- `conditional_keyword_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.damage_near`: 0.06 / 0.09 / 0.12 / 0.15  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `keywords[1]`: allow_hipfire_during_sprint
- `stat_buffs.spread_modifier`: -0.3

### Full buff templates

#### Buff `weapon_trait_bespoke_needlepistol_p1_hipfire_while_sprinting`
Template as defined in the game files (before any tier override):

- `check_active_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `class_name` = buff
- `conditional_keyword_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.damage_near` = 0.1
- `conditional_stat_buffs_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `keywords[1]` = allow_hipfire_during_sprint
- `predicted` = false
- `stat_buffs.spread_modifier` = -0.3

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.damage_near` | 0.06 | 0.09 | 0.12 | 0.15 |

Tier overrides that are the same on every tier:

- `stat_buffs.spread_modifier` = -0.3

---

## Speedload

- Item: `content/items/traits/bespoke_needlepistol_p1/reload_speed_on_slide`
- Trait template: `weapon_trait_bespoke_needlepistol_p1_reload_speed_on_slide`
- Mechanism: `adds a child stack on on_kill`, `adds a child stack on on_minion_death`, `triggered by on_hit`, `triggered by on_kill`, `triggered by on_minion_death`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +7% Reload Speed for 3 seconds after Close Kill. Stacks 5 times.
- Tier 2: +8% Reload Speed for 3 seconds after Close Kill. Stacks 5 times.
- Tier 3: +9% Reload Speed for 3 seconds after Close Kill. Stacks 5 times.
- Tier 4: +10% Reload Speed for 3 seconds after Close Kill. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| reload_speed | +7% | +8% | +9% | +10% |
| stacks | 5 | 5 | 5 | 5 |
| time | 3 | 3 | 3 | 3 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_needlepistol_p1_reload_speed_on_slide_parent`:

- `add_child_proc_events.on_kill`: 1
- `add_child_proc_events.on_minion_death`: 1
- `child_buff_template`: weapon_trait_bespoke_needlepistol_p1_reload_speed_on_slide_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1
- `proc_events.on_kill`: 1
- `proc_events.on_minion_death`: 1
- `specific_check_proc_funcs.on_hit`: `broker_buff_utils.bespoke_needlepistol_close_range_kill_check_proc_hit`
- `specific_check_proc_funcs.on_kill`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `specific_check_proc_funcs.on_minion_death`: `broker_buff_utils.bespoke_needle_pistol_close_range_kill_check_proc_minion_death`
- `stacks_to_remove`: 5
- `stat_buffs.reload_speed`: 0.07 / 0.08 / 0.09 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_needlepistol_p1_reload_speed_on_slide_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `add_child_proc_events.on_minion_death` = 1
- `allow_proc_while_active` = true
- `child_buff_template` = weapon_trait_bespoke_needlepistol_p1_reload_speed_on_slide_child
- `child_duration` = 1
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_events.on_kill` = 1
- `proc_events.on_minion_death` = 1
- `specific_check_proc_funcs.on_hit` = `broker_buff_utils.bespoke_needlepistol_close_range_kill_check_proc_hit`
- `specific_check_proc_funcs.on_kill` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `specific_check_proc_funcs.on_minion_death` = `broker_buff_utils.bespoke_needle_pistol_close_range_kill_check_proc_minion_death`
- `specific_proc_func.on_hit` = `broker_buff_utils.bespoke_needle_pistol_close_range_kill_proc_hit`
- `specific_proc_func.on_minion_death` = `broker_buff_utils.bespoke_needle_pistol_close_range_kill_proc_on_minion_death`
- `stacks_to_remove` = 5
- `start_func` = `broker_buff_utils.bespoke_needlepistol_close_range_kill_start`
- `update_func` = `broker_buff_utils.bespoke_needlepistol_close_range_kill_update`

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.reload_speed` | 0.07 | 0.08 | 0.09 | 0.1 |

Tier overrides that are the same on every tier:

- `child_duration` = 3

---

## Stripped Down

- Item: `content/items/traits/bespoke_needlepistol_p1/increased_sprint_speed`
- Trait template: `weapon_trait_bespoke_needlepistol_p1_increased_sprint_speed`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Gain Ranged Attack Immunity while sprinting with over 80% Stamina.
- Tier 2: Gain Ranged Attack Immunity while sprinting with over 70% Stamina.
- Tier 3: Gain Ranged Attack Immunity while sprinting with over 60% Stamina.
- Tier 4: Gain Ranged Attack Immunity while sprinting with over 50% Stamina.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| stamina | 80% | 70% | 60% | 50% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_needlepistol_p1_increased_sprint_speed`:

- `conditional_keywords[1]`: count_as_dodge_vs_ranged
- `conditional_keywords_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `conditional_stat_buffs_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))

### Full buff templates

#### Buff `weapon_trait_bespoke_needlepistol_p1_increased_sprint_speed`
Template as defined in the game files (before any tier override):

- `check_active_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `class_name` = buff
- `conditional_keywords[1]` = count_as_dodge_vs_ranged
- `conditional_keywords_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `conditional_stat_buffs_func` = `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_threshold` | 0.8 | 0.7 | 0.6 | 0.5 |

---
