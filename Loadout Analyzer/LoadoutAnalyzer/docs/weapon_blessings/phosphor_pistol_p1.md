# phosphor_pistol_p1

Kind: ranged. Weapons in the game files: `phosphor_pistol_p1_m1`.

10 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Crucian Roulette

- Item: `content/items/traits/bespoke_phosphor_pistol_p1/crit_chance_based_on_ammo_left`
- Trait template: `weapon_trait_bespoke_phosphor_pistol_p1_crit_chance_based_on_ammo_left`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +4.5% Critical Chance for each expended round in your weapon (resets on reload).
- Tier 2: +5% Critical Chance for each expended round in your weapon (resets on reload).
- Tier 3: +5.5% Critical Chance for each expended round in your weapon (resets on reload).
- Tier 4: +6% Critical Chance for each expended round in your weapon (resets on reload).

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +4.5% | +5% | +5.5% | +6% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_phosphor_pistol_p1_crit_chance_based_on_ammo_left`:

- `conditional_stat_buffs.critical_strike_chance`: 0.045 / 0.05 / 0.055 / 0.06  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs.ranged_critical_strike_chance`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))

### Full buff templates

#### Buff `weapon_trait_bespoke_phosphor_pistol_p1_crit_chance_based_on_ammo_left`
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
| `conditional_stat_buffs.critical_strike_chance` | 0.045 | 0.05 | 0.055 | 0.06 |

---

## Gloryhunter

- Item: `content/items/traits/bespoke_phosphor_pistol_p1/toughness_on_elite_kills`
- Trait template: `weapon_trait_bespoke_phosphor_pistol_p1_toughness_on_elite_kills`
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

Buff `weapon_trait_bespoke_phosphor_pistol_p1_toughness_on_elite_kills`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_phosphor_pistol_p1_toughness_on_elite_kills`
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

## Hand-Cannon

- Item: `content/items/traits/bespoke_phosphor_pistol_p1/rending_on_crit`
- Trait template: `weapon_trait_bespoke_phosphor_pistol_p1_rending_on_crit`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: +5% Rending on Critical Hit.
- Tier 2: +7.5% Rending on Critical Hit.
- Tier 3: +10% Rending on Critical Hit.
- Tier 4: +15% Rending on Critical Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| rend | +5% | +7.5% | +10% | +15% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_phosphor_pistol_p1_rending_on_crit`:

- `conditional_stat_buffs.critical_strike_rending_multiplier`: 1
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.critical_strike_rending_multiplier`: 0.05 / 0.075 / 0.1 / 0.15  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_phosphor_pistol_p1_rending_on_crit`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.critical_strike_rending_multiplier` = 1
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.critical_strike_rending_multiplier` | 0.05 | 0.075 | 0.1 | 0.15 |

---

## Infernus

- Item: `content/items/traits/bespoke_phosphor_pistol_p1/burninating_on_crit`
- Trait template: `weapon_trait_bespoke_phosphor_pistol_p1_burninating_on_crit`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: 2 Burn Stack(s) on Critical Hit to a maximum of 4 Stack(s).
- Tier 2: 3 Burn Stack(s) on Critical Hit to a maximum of 9 Stack(s).
- Tier 3: 4 Burn Stack(s) on Critical Hit to a maximum of 12 Stack(s).
- Tier 4: 5 Burn Stack(s) on Critical Hit to a maximum of 15 Stack(s).

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| max_stacks | 4 | 9 | 12 | 15 |
| stacks | 2 | 3 | 4 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_phosphor_pistol_p1_burninating_on_crit`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_phosphor_pistol_p1_burninating_on_crit`
Template as defined in the game files (before any tier override):

- `check_proc_func` = `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.internal_buff_name` = flamer_assault
- `target_buff_data.max_stacks` = 10
- `target_buff_data.num_stacks_on_proc` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.max_stacks` | 4 | 9 | 12 | 15 |
| `target_buff_data.num_stacks_on_proc` | 2 | 3 | 4 | 5 |

---

## Man-Stopper

- Item: `content/items/traits/bespoke_phosphor_pistol_p1/cleave_on_crit`
- Trait template: `weapon_trait_bespoke_phosphor_pistol_p1_cleave_on_crit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Increased Cleave on Critical Hit and gain +10% Ranged Attack Stagger.
- Tier 2: Increased Cleave on Critical Hit and gain +15% Ranged Attack Stagger.
- Tier 3: Increased Cleave on Critical Hit and gain +20% Ranged Attack Stagger.
- Tier 4: Increased Cleave on Critical Hit and gain +25% Ranged Attack Stagger.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| stagger | +10% | +15% | +20% | +25% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_phosphor_pistol_p1_cleave_on_crit`:

- `conditional_keywords[1]`: critical_hit_infinite_cleave
- `conditional_keywords_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.ranged_impact_modifier`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_phosphor_pistol_p1_cleave_on_crit`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_keywords[1]` = critical_hit_infinite_cleave
- `conditional_keywords_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs.ranged_impact_modifier` = 0.05
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `max_stacks` = 1
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `conditional_stat_buffs.ranged_impact_modifier` | 0.1 | 0.15 | 0.2 | 0.25 |

---

## Opening Salvo

- Item: `content/items/traits/bespoke_phosphor_pistol_p1/power_bonus_on_first_shot`
- Trait template: `weapon_trait_bespoke_phosphor_pistol_p1_power_bonus_on_first_shot`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +14% Strength on Salvo's First shot.
- Tier 2: +16% Strength on Salvo's First shot.
- Tier 3: +18% Strength on Salvo's First shot.
- Tier 4: +20% Strength on Salvo's First shot.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +14% | +16% | +18% | +20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_phosphor_pistol_p1_power_bonus_on_first_shot`:

- `conditional_stat_buffs.ranged_power_level_modifier`: 0.02
- `conditional_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-1669))
- `stat_buffs.ranged_power_level_modifier`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_phosphor_pistol_p1_power_bonus_on_first_shot`
Template as defined in the game files (before any tier override):

- `always_show_in_hud` = true
- `class_name` = buff
- `conditional_stat_buffs.ranged_power_level_modifier` = 0.02
- `conditional_stat_buffs_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1669))
- `predicted` = false
- `show_in_hud_if_slot_is_wielded` = true
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1663))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.ranged_power_level_modifier` | 0.14 | 0.16 | 0.18 | 0.2 |

---

## Pinpointing target

- Item: `content/items/traits/bespoke_phosphor_pistol_p1/power_bonus_based_on_charge_time_ranged`
- Trait template: `weapon_trait_bespoke_phosphor_pistol_p1_increases_power_while_aiming` (paired by placeholders and 2 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_shoot`, `triggered by on_shoot_start`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +1% Strength every 0.4 seconds while aiming, stacking 5 times. Discharges all stacks upon firing.
- Tier 2: +2% Strength every 0.4 seconds while aiming, stacking 5 times. Discharges all stacks upon firing.
- Tier 3: +3% Strength every 0.4 seconds while aiming, stacking 5 times. Discharges all stacks upon firing.
- Tier 4: +4% Strength every 0.4 seconds while aiming, stacking 5 times. Discharges all stacks upon firing.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| power_level | +1% | +2% | +3% | +4% |
| stacks | 5 | 5 | 5 | 5 |
| time | 0.4 | 0.4 | 0.4 | 0.4 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_phosphor_pistol_p1_increases_power_while_aiming`:

- `lerped_stat_buffs.power_level_modifier.max`: 0.05 / 0.1 / 0.15 / 0.2  (tier 1 / 2 / 3 / 4)
- `lerped_stat_buffs.power_level_modifier.min`: 0
- `max_stacks`: 1
- `proc_events.on_shoot`: 1
- `proc_events.on_shoot_start`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_phosphor_pistol_p1_increases_power_while_aiming`
Template as defined in the game files (before any tier override):

- `check_active_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2721))
- `class_name` = proc_buff
- `duration_per_step` = 1
- `lerp_t_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2704))
- `lerped_stat_buffs.power_level_modifier.max` = 1
- `lerped_stat_buffs.power_level_modifier.min` = 0
- `max_stacks` = 1
- `max_stacks_cap` = 1
- `num_steps_for_max_stat` = 10
- `predicted` = false
- `proc_events.on_shoot` = 1
- `proc_events.on_shoot_start` = 1
- `specific_proc_func.on_shoot` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2716))
- `specific_proc_func.on_shoot_start` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2712))
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2688))
- `update_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2727))
- `visual_stack_count` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2724))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `lerped_stat_buffs.power_level_modifier.max` | 0.05 | 0.1 | 0.15 | 0.2 |

Tier overrides that are the same on every tier:

- `duration_per_step` = 0.4
- `lerped_stat_buffs.power_level_modifier.min` = 0
- `num_steps_for_max_stat` = 5

---

## Powderburn

- Item: `content/items/traits/bespoke_phosphor_pistol_p1/recoil_reduction_and_suppression_increase_on_close_kills`
- Trait template: `weapon_trait_bespoke_phosphor_pistol_p1_recoil_reduction_and_suppression_increase_on_close_kills`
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

Buff `weapon_trait_bespoke_phosphor_pistol_p1_recoil_reduction_and_suppression_increase_on_close_kills`:

- `active_duration`: 2
- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_kill`: 1
- `proc_stat_buffs.damage_vs_suppressed`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)
- `proc_stat_buffs.recoil_modifier`: -0.28 / -0.32 / -0.36 / -0.4  (tier 1 / 2 / 3 / 4)
- `proc_stat_buffs.suppression_dealt`: 0.28 / 0.32 / 0.36 / 0.4  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_phosphor_pistol_p1_recoil_reduction_and_suppression_increase_on_close_kills`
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

## Showstopper

- Item: `content/items/traits/bespoke_phosphor_pistol_p1/chance_to_explode_elites_on_kill`
- Trait template: `weapon_trait_bespoke_phosphor_pistol_p1_chance_to_explode_elites_on_kill`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: 14% chance Elite and Special enemies Explode on kill.
- Tier 2: 16% chance Elite and Special enemies Explode on kill.
- Tier 3: 18% chance Elite and Special enemies Explode on kill.
- Tier 4: 20% chance Elite and Special enemies Explode on kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| proc_chance | 14% | 16% | 18% | 20% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_phosphor_pistol_p1_chance_to_explode_elites_on_kill`:

- `check_proc_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2871))
- `proc_events.on_kill`: 0.14 / 0.16 / 0.18 / 0.2  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_phosphor_pistol_p1_chance_to_explode_elites_on_kill`
Template as defined in the game files (before any tier override):

- `check_proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2871))
- `class_name` = proc_buff
- `predicted` = false
- `proc_data.explosion_template` = `explosion_templates.trait_buff_phosphor_pistol_p1_minion_explosion`
- `proc_data.fire_buff_id` = phosphor_burn
- `proc_data.validation_keywords[1]` = burning
- `proc_events.on_kill` = 1
- `proc_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2908))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_events.on_kill` | 0.14 | 0.16 | 0.18 | 0.2 |

---

## Surgical

- Item: `content/items/traits/bespoke_phosphor_pistol_p1/crit_chance_based_on_aim_time`
- Trait template: `weapon_trait_bespoke_phosphor_pistol_p1_crit_chance_based_on_aim_time`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +10% Critical Chance for every 0.45 second while aiming. Stacks 10 times. Discharges all stacks upon firing.
- Tier 2: +10% Critical Chance for every 0.4 second while aiming. Stacks 10 times. Discharges all stacks upon firing.
- Tier 3: +10% Critical Chance for every 0.35 second while aiming. Stacks 10 times. Discharges all stacks upon firing.
- Tier 4: +10% Critical Chance for every 0.33 second while aiming. Stacks 10 times. Discharges all stacks upon firing.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| crit_chance | +10% | +10% | +10% | +10% |
| stacks | 10 | 10 | 10 | 10 |
| time | 0.45 | 0.4 | 0.35 | 0.33 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_phosphor_pistol_p1_crit_chance_based_on_aim_time`:

- `conditional_stat_buffs.critical_strike_chance`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.critical_strike_chance`: 0.1

### Full buff templates

#### Buff `weapon_trait_bespoke_phosphor_pistol_p1_crit_chance_based_on_aim_time`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2792))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.critical_strike_chance` = 0.05
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `duration_per_stack` = 1
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2789))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2782))

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `duration_per_stack` | 0.45 | 0.4 | 0.35 | 0.325 |

Tier overrides that are the same on every tier:

- `stat_buffs.critical_strike_chance` = 0.1

---
