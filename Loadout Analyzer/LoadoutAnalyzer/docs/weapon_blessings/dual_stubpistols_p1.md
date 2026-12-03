# dual_stubpistols_p1

Kind: ranged. Weapons in the game files: `dual_stubpistols_p1_m1` (Branx MkVIII Dual Stub Pistols).

11 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Born in Blood

- Item: `content/items/traits/bespoke_dual_stubpistols_p1/toughness_on_close_range_kills`
- Trait template: `weapon_trait_bespoke_dual_stubpistols_p1_toughness_on_close_range_kills`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +4.5% Toughness on Close Range Kill.
- Tier 2: +5% Toughness on Close Range Kill.
- Tier 3: +5.5% Toughness on Close Range Kill.
- Tier 4: +6% Toughness on Close Range Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| toughness | +4.5% | +5% | +5.5% | +6% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_dual_stubpistols_p1_toughness_on_close_range_kills`:

- `active_duration`: 2
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_dual_stubpistols_p1_toughness_on_close_range_kills`
Template as defined in the game files (before any tier override):

- `active_duration` = 2
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_func` = `shared_buff_functions.regain_toughness_proc_func` ([source](functions.md#h-shared_buff_functions-regain_toughness_proc_func))
- `toughness_fixed_percentage` = 0.02

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `toughness_fixed_percentage` | 0.045 | 0.05 | 0.055 | 0.06 |

---

## Crucian Roulette

- Item: `content/items/traits/bespoke_dual_stubpistols_p1/crit_chance_based_on_ammo_left`
- Trait template: `weapon_trait_bespoke_dual_stubpistols_p1_crit_chance_based_on_ammo_left`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +1% Critical Chance for each expended round in your weapon (resets on reload).
- Tier 2: +1.25% Critical Chance for each expended round in your weapon (resets on reload).
- Tier 3: +1.5% Critical Chance for each expended round in your weapon (resets on reload).
- Tier 4: +2% Critical Chance for each expended round in your weapon (resets on reload).

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +1% | +1.25% | +1.5% | +2% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_dual_stubpistols_p1_crit_chance_based_on_ammo_left`:

- `conditional_stat_buffs.critical_strike_chance`: 0.01 / 0.0125 / 0.015 / 0.02  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs.ranged_critical_strike_chance`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))

### Full buff templates

#### Buff `weapon_trait_bespoke_dual_stubpistols_p1_crit_chance_based_on_ammo_left`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2834))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.ranged_critical_strike_chance` = 0.05
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hud_always_show_stacks` = true
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2831))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2824))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.critical_strike_chance` | 0.01 | 0.0125 | 0.015 | 0.02 |

---

## Desperado

- Item: `content/items/traits/bespoke_dual_stubpistols_p1/crit_chance_on_successful_dodge`
- Trait template: `weapon_trait_bespoke_dual_stubpistols_p1_dodge_grants_critical_strike_chance` (paired by placeholders and 3 families, because the item list does not name its template: check the numbers in game)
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

Buff `weapon_trait_bespoke_dual_stubpistols_p1_dodge_grants_critical_strike_chance`:

- `active_duration`: 6
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_successful_dodge`: 1
- `proc_stat_buffs.critical_strike_chance`: 0.125 / 0.15 / 0.175 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_dual_stubpistols_p1_dodge_grants_critical_strike_chance`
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

## Hit & Run

- Item: `content/items/traits/bespoke_dual_stubpistols_p1/count_as_dodge_vs_ranged_on_close_kill`
- Trait template: `weapon_trait_bespoke_dual_stubpistols_p1_count_as_dodge_vs_ranged_on_close_kill`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Immune to Ranged Attacks for 0.7s on Close Range Kill.
- Tier 2: Immune to Ranged Attacks for 0.8s on Close Range Kill.
- Tier 3: Immune to Ranged Attacks for 0.9s on Close Range Kill.
- Tier 4: Immune to Ranged Attacks for 1s on Close Range Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| time | 0.7 | 0.8 | 0.9 | 1 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_dual_stubpistols_p1_count_as_dodge_vs_ranged_on_close_kill`:

- `active_duration`: 0.7 / 0.8 / 0.9 / 1  (tier 1 / 2 / 3 / 4)
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `proc_events.on_hit`: 1
- `proc_keywords[1]`: count_as_dodge_vs_ranged

### Full buff templates

#### Buff `weapon_trait_bespoke_dual_stubpistols_p1_count_as_dodge_vs_ranged_on_close_kill`
Template as defined in the game files (before any tier override):

- `active_duration` = 2
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_keywords[1]` = count_as_dodge_vs_ranged

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `active_duration` | 0.7 | 0.8 | 0.9 | 1 |

---

## Pinning Fire

- Item: `content/items/traits/bespoke_dual_stubpistols_p1/stacking_power_bonus_on_staggering_enemies`
- Trait template: `weapon_trait_bespoke_dual_stubpistols_p1_stacking_power_bonus_on_staggering_enemies`
- Mechanism: `adds a child stack on on_hit`, `triggered by on_hit`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +4.25% Strength for every Enemy you Stagger. Stacks 5 times. 
- Tier 2: +4.5% Strength for every Enemy you Stagger. Stacks 5 times. 
- Tier 3: +4.75% Strength for every Enemy you Stagger. Stacks 5 times. 
- Tier 4: +5% Strength for every Enemy you Stagger. Stacks 5 times. 

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +4.25% | +4.5% | +4.75% | +5% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_dual_stubpistols_p1_stacking_power_bonus_on_staggering_enemies_parent`:

- `add_child_proc_events.on_hit`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_dual_stubpistols_p1_stacking_power_bonus_on_staggering_enemies_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 5
- `proc_events.on_hit`: 1
- `stacks_to_remove`: 5
- `stat_buffs.power_level_modifier`: 0.0425 / 0.045 / 0.0475 / 0.05  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_dual_stubpistols_p1_stacking_power_bonus_on_staggering_enemies_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_hit` = 1
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_dual_stubpistols_p1_stacking_power_bonus_on_staggering_enemies_child
- `child_duration` = 2.5
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `stacks_to_remove` = 5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.0425 | 0.045 | 0.0475 | 0.05 |

Tier overrides that are the same on every tier:

- `max_stacks` = 5

---

## Powderburn

- Item: `content/items/traits/bespoke_dual_stubpistols_p1/recoil_reduction_and_suppression_increase_on_close_kills`
- Trait template: `weapon_trait_bespoke_dual_stubpistols_p1_recoil_reduction_and_suppression_increase_on_close_kills`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +14% Damage against Suppressed Enemies, +28% Suppression and -28.00% Recoil on Close Range Kill.
- Tier 2: +16% Damage against Suppressed Enemies, +32% Suppression and -32% Recoil on Close Range Kill.
- Tier 3: +18% Damage against Suppressed Enemies, +36% Suppression and -36% Recoil on Close Range Kill.
- Tier 4: +20% Damage against Suppressed Enemies, +40% Suppression and -40% Recoil on Close Range Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +14% | +16% | +18% | +20% |
| recoil_reduction | -28.00% | -32% | -36% | -40% |
| suppression | +28% | +32% | +36% | +40% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_dual_stubpistols_p1_recoil_reduction_and_suppression_increase_on_close_kills`:

- `active_duration`: 2
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `proc_stat_buffs.damage_vs_suppressed`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)
- `proc_stat_buffs.recoil_modifier`: -0.28 / -0.32 / -0.36 / -0.4  (tier 1 / 2 / 3 / 4)
- `proc_stat_buffs.suppression_dealt`: 0.28 / 0.32 / 0.36 / 0.4  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_dual_stubpistols_p1_recoil_reduction_and_suppression_increase_on_close_kills`
Template as defined in the game files (before any tier override):

- `active_duration` = 2
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_stat_buffs.damage_vs_suppressed` = 0.2
- `proc_stat_buffs.recoil_modifier` = -0.5
- `proc_stat_buffs.suppression_dealt` = 0.5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.damage_vs_suppressed` | 0.14 | 0.16 | 0.18 | 0.2 |
| `proc_stat_buffs.recoil_modifier` | -0.28 | -0.32 | -0.36 | -0.4 |
| `proc_stat_buffs.suppression_dealt` | 0.28 | 0.32 | 0.36 | 0.4 |

---

## Raking Fire

- Item: `content/items/traits/bespoke_dual_stubpistols_p1/allow_flanking_and_increased_damage_when_flanking`
- Trait template: `weapon_trait_bespoke_dual_stubpistols_p1_allow_flanking_and_increased_damage_when_flanking`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: +32.5% Damage when shooting Enemies in the back.
- Tier 2: +35% Damage when shooting Enemies in the back.
- Tier 3: +37.5% Damage when shooting Enemies in the back.
- Tier 4: +40% Damage when shooting Enemies in the back.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +32.5% | +35% | +37.5% | +40% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_dual_stubpistols_p1_allow_flanking_and_increased_damage_when_flanking`:

- `conditional_keywords[1]`: allow_flanking
- `conditional_stat_buffs.flanking_damage`: 0.5
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.flanking_damage`: 0.325 / 0.35 / 0.375 / 0.4  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_dual_stubpistols_p1_allow_flanking_and_increased_damage_when_flanking`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_keywords[1]` = allow_flanking
- `conditional_stat_buffs.flanking_damage` = 0.5
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.flanking_damage` | 0.325 | 0.35 | 0.375 | 0.4 |

---

## Run 'n' Gun

- Item: `content/items/traits/bespoke_dual_stubpistols_p1/allow_hipfire_while_sprinting`
- Trait template: `weapon_trait_bespoke_dual_stubpistols_p1_hipfire_while_sprinting` (paired by placeholders and 15 families, because the item list does not name its template: check the numbers in game)
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: You can Hipfire with this weapon while Sprinting. +6% Close Damage while Sprinting. Also reduces weapon spread at all times by -30%.
- Tier 2: You can Hipfire with this weapon while Sprinting. +9% Close Damage while Sprinting. Also reduces weapon spread at all times by -30%.
- Tier 3: You can Hipfire with this weapon while Sprinting. +12% Close Damage while Sprinting. Also reduces weapon spread at all times by -30%.
- Tier 4: You can Hipfire with this weapon while Sprinting. +15% Close Damage while Sprinting. Also reduces weapon spread at all times by -30%.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage_near | +6% | +9% | +12% | +15% |
| weapon_spread | -30% | -30% | -30% | -30% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_dual_stubpistols_p1_hipfire_while_sprinting`:

- `conditional_keyword_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.damage_near`: 0.06 / 0.09 / 0.12 / 0.15  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.all()` ([source](functions.md#h-conditional_functions-all))
- `keywords[1]`: allow_hipfire_during_sprint
- `stat_buffs.spread_modifier`: -0.3

### Full buff templates

#### Buff `weapon_trait_bespoke_dual_stubpistols_p1_hipfire_while_sprinting`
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

- Item: `content/items/traits/bespoke_dual_stubpistols_p1/reload_speed_on_slide`
- Trait template: `weapon_trait_bespoke_dual_stubpistols_p1_reload_speed_on_slide`
- Mechanism: `adds a child stack on on_kill`, `triggered by on_kill`, `weapon_trait_parent_proc_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +7% Reload Speed for 2 seconds after Close Kill. Stacks 5 times.
- Tier 2: +8% Reload Speed for 2 seconds after Close Kill. Stacks 5 times.
- Tier 3: +9% Reload Speed for 2 seconds after Close Kill. Stacks 5 times.
- Tier 4: +10% Reload Speed for 2 seconds after Close Kill. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| reload_speed | +7% | +8% | +9% | +10% |
| stacks | 5 | 5 | 5 | 5 |
| time | 2 | 2 | 2 | 2 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_dual_stubpistols_p1_reload_speed_on_slide_parent`:

- `add_child_proc_events.on_kill`: 1
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template`: weapon_trait_bespoke_dual_stubpistols_p1_reload_speed_on_slide_child
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `stacks_to_remove`: 5
- `stat_buffs.reload_speed`: 0.07 / 0.08 / 0.09 / 0.1  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_dual_stubpistols_p1_reload_speed_on_slide_parent`
Template as defined in the game files (before any tier override):

- `add_child_proc_events.on_kill` = 1
- `allow_proc_while_active` = true
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `child_buff_template` = weapon_trait_bespoke_dual_stubpistols_p1_reload_speed_on_slide_child
- `child_duration` = 1
- `class_name` = weapon_trait_parent_proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_kill` = 1
- `stacks_to_remove` = 5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.reload_speed` | 0.07 | 0.08 | 0.09 | 0.1 |

Tier overrides that are the same on every tier:

- `child_duration` = 2

---

## Sustained Fire

- Item: `content/items/traits/bespoke_dual_stubpistols_p1/followup_shots_ranged_damage`
- Trait template: `weapon_trait_bespoke_dual_stubpistols_p1_followup_shots_ranged_damage`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +14% Damage on Second, Third and Fourth shots in a Salvo.
- Tier 2: +16% Damage on Second, Third and Fourth shots in a Salvo.
- Tier 3: +18% Damage on Second, Third and Fourth shots in a Salvo.
- Tier 4: +20% Damage on Second, Third and Fourth shots in a Salvo.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| damage | +14% | +16% | +18% | +20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_dual_stubpistols_p1_followup_shots_ranged_damage`:

- `conditional_stat_buffs.ranged_damage`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1692))

### Full buff templates

#### Buff `weapon_trait_bespoke_dual_stubpistols_p1_followup_shots_ranged_damage`
Template as defined in the game files (before any tier override):

- `always_show_in_hud` = true
- `class_name` = buff
- `conditional_stat_buffs.ranged_damage` = 0.2
- `conditional_stat_buffs_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1692))
- `predicted` = false
- `show_in_hud_if_slot_is_wielded` = true
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1684))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.ranged_damage` | 0.14 | 0.16 | 0.18 | 0.2 |

---

## Terrifying Barrage

- Item: `content/items/traits/bespoke_dual_stubpistols_p1/suppression_on_close_kill`
- Trait template: `weapon_trait_bespoke_dual_stubpistols_p1_suppression_on_close_kill`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Suppress Enemies within 5m Radius on Close Range Kill.
- Tier 2: Suppress Enemies within 6m Radius on Close Range Kill.
- Tier 3: Suppress Enemies within 7m Radius on Close Range Kill.
- Tier 4: Suppress Enemies within 8m Radius on Close Range Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| range | 5m | 6m | 7m | 8m |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_dual_stubpistols_p1_suppression_on_close_kill`:

- `active_duration`: 1.5
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration`: 0
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_dual_stubpistols_p1_suppression_on_close_kill`
Template as defined in the game files (before any tier override):

- `active_duration` = 1.5
- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `cooldown_duration` = 0
- `predicted` = false
- `proc_events.on_kill` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1451))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `suppression_settings.suppression_value` | 15 | 20 | 25 | 30 |

Tier overrides that are the same on every tier:

- `suppression_settings.distance` = 12
- `suppression_settings.instant_aggro` = true
- `suppression_settings.suppression_falloff` = false

---
