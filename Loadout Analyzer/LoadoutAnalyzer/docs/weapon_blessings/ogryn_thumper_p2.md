# ogryn_thumper_p2

Kind: unknown. Weapons in the game files: none (this source checkout has no weapon template for the family).

13 blessings. Tier 1 is the base value and tier 4 the maximum. Weapon names are only known for weapons in `loadouts.json`.

## Adhesive Charge

- Item: `content/items/traits/bespoke_thumper_p2/grenades_stick_to_monsters`
- Trait template: `weapon_trait_bespoke_ogryn_thumper_p2_grenades_stick_to_monsters`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: Your Grenades stick to Ogryns and Monstrosities. +6% Damage vs Ogryns and Monstrosities
- Tier 2: Your Grenades stick to Ogryns and Monstrosities. +9% Damage vs Ogryns and Monstrosities
- Tier 3: Your Grenades stick to Ogryns and Monstrosities. +12% Damage vs Ogryns and Monstrosities
- Tier 4: Your Grenades stick to Ogryns and Monstrosities. +15% Damage vs Ogryns and Monstrosities

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| dmg_vs_ogryn_monster | +6% | +9% | +12% | +15% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_thumper_p2_grenades_stick_to_monsters`:

- `conditional_stat_buffs.damage_vs_ogryn_and_monsters`: 1.5
- `conditional_stat_buffs_func`: function ([source](functions.md#f-base_weapon_trait_buff_templates-2861))
- `keywords[1]`: sticky_projectiles
- `stat_buffs.damage_vs_ogryn_and_monsters`: 0.06 / 0.09 / 0.12 / 0.15  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_thumper_p2_grenades_stick_to_monsters`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_stat_buffs.damage_vs_ogryn_and_monsters` = 1.5
- `conditional_stat_buffs_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-2861))
- `hide_icon_in_hud` = true
- `keywords[1]` = sticky_projectiles
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.damage_vs_ogryn_and_monsters` | 0.06 | 0.09 | 0.12 | 0.15 |

---

## Blast Zone

- Item: `content/items/traits/bespoke_thumper_p2/explosion_radius_bonus_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_ogryn_thumper_p2_explosion_radius_bonus_on_continuous_fire`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +3% Explosion Radius for every shot fired during continuous fire. Stacks 5 times.
- Tier 2: +4% Explosion Radius for every shot fired during continuous fire. Stacks 5 times.
- Tier 3: +5% Explosion Radius for every shot fired during continuous fire. Stacks 5 times.
- Tier 4: +6% Explosion Radius for every shot fired during continuous fire. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| radius | +3% | +4% | +5% | +6% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_thumper_p2_explosion_radius_bonus_on_continuous_fire`:

- `conditional_stat_buffs.explosion_radius_modifier`: 0.03
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.explosion_radius_modifier`: 0.03 / 0.04 / 0.05 / 0.06  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_thumper_p2_explosion_radius_bonus_on_continuous_fire`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1907))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.explosion_radius_modifier` = 0.03
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1973))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1897))
- `use_combo` = true

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.explosion_radius_modifier` | 0.03 | 0.04 | 0.05 | 0.06 |

---

## Blaze Away

- Item: `content/items/traits/bespoke_thumper_p2/power_bonus_on_continuous_fire`
- Trait template: `weapon_trait_bespoke_ogryn_thumper_p2_power_bonus_on_continuous_fire`
- Mechanism: `stepped_stat_buff`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +6% Strength for every shot fired during continuous fire. Stacks 5 times.
- Tier 2: +7% Strength for every shot fired during continuous fire. Stacks 5 times.
- Tier 3: +8% Strength for every shot fired during continuous fire. Stacks 5 times.
- Tier 4: +9% Strength for every shot fired during continuous fire. Stacks 5 times.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| ammo | 10% | 10% | 10% | 10% |
| power_level | +6% | +7% | +8% | +9% |
| stacks | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_thumper_p2_power_bonus_on_continuous_fire`:

- `conditional_stat_buffs.power_level_modifier`: 0.02
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `stat_buffs.power_level_modifier`: 0.06 / 0.07 / 0.08 / 0.09  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_thumper_p2_power_bonus_on_continuous_fire`
Template as defined in the game files (before any tier override):

- `bonus_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1907))
- `class_name` = stepped_stat_buff
- `conditional_stat_buffs.power_level_modifier` = 0.02
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `conditional_stepped_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks` = 1
- `min_max_step_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1973))
- `predicted` = false
- `stack_offset` = -1
- `start_func` = function ([source](functions.md#f-base_weapon_trait_buff_templates-1897))
- `use_combo` = true

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.power_level_modifier` | 0.06 | 0.07 | 0.08 | 0.09 |

---

## Ceaseless Barrage

- Item: `content/items/traits/bespoke_thumper_p2/suppression_on_continuous_fire`
- Trait template: none. The exported item list has this blessing, but this checkout of the game source has no template for it (the source can lag the live game, or the item is retired). Its numbers cannot be listed; the description is shown as the game stores it.

> <suppression> Suppression and <damage_vs_suppressed> Damage against Suppressed Enemies for every <ammo> of magazine spent during continuous fire. Stacks <stacks> times.

---

## Finisher

- Item: `content/items/traits/bespoke_thumper_p2/increased_damage_on_staggered_enemies`
- Trait template: none. The exported item list has this blessing, but this checkout of the game source has no template for it (the source can lag the live game, or the item is retired). Its numbers cannot be listed; the description is shown as the game stores it.

> <damage> Damage (Staggered Enemies).

---

## Gloryhunter

- Item: `content/items/traits/bespoke_thumper_p2/toughness_on_elite_kills`
- Trait template: `weapon_trait_bespoke_ogryn_thumper_p2_toughness_on_elite_kills`
- Mechanism: `proc_buff`, `triggered by on_kill`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: +20% Toughness on Elite Kill.
- Tier 2: +25% Toughness on Elite Kill.
- Tier 3: +30% Toughness on Elite Kill.
- Tier 4: +35% Toughness on Elite Kill.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| toughness | +20% | +25% | +30% | +35% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_thumper_p2_toughness_on_elite_kills`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `max_stacks`: 1
- `proc_events.on_kill`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_thumper_p2_toughness_on_elite_kills`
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
| `toughness_fixed_percentage` | 0.2 | 0.25 | 0.3 | 0.35 |

---

## Marksman's Reflex

- Item: `content/items/traits/bespoke_thumper_p2/weakspot_projectile_hit_increases_reload_speed`
- Trait template: `weapon_trait_bespoke_ogryn_thumper_p2_weakspot_projectile_hit_increases_reload_speed`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Stateful: it grants stats or keywords that switch on and off, so the report shows when it was on and what it added.

In-game description, with each tier filled in:

- Tier 1: +15% Reload Speed for 3 on Projectile Weakspot Hit.
- Tier 2: +20% Reload Speed for 3 on Projectile Weakspot Hit.
- Tier 3: +25% Reload Speed for 3 on Projectile Weakspot Hit.
- Tier 4: +30% Reload Speed for 3 on Projectile Weakspot Hit.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| duration | 3 | 3 | 3 | 3 |
| reload_speed | +15% | +20% | +25% | +30% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_thumper_p2_weakspot_projectile_hit_increases_reload_speed`:

- `active_duration`: 3
- `check_proc_func`: `check_proc_functions.on_weakspot_hit` ([source](functions.md#h-check_proc_functions-on_weakspot_hit))
- `max_stacks`: 1
- `proc_events.on_hit`: 1
- `proc_stat_buffs.reload_speed`: 0.15 / 0.2 / 0.25 / 0.3  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_thumper_p2_weakspot_projectile_hit_increases_reload_speed`
Template as defined in the game files (before any tier override):

- `active_duration` = 3
- `check_proc_func` = `check_proc_functions.on_weakspot_hit` ([source](functions.md#h-check_proc_functions-on_weakspot_hit))
- `class_name` = proc_buff
- `max_stacks` = 1
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_stat_buffs.reload_speed` = 0.5

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `proc_stat_buffs.reload_speed` | 0.15 | 0.2 | 0.25 | 0.3 |

---

## Pierce

- Item: `content/items/traits/bespoke_thumper_p2/pass_past_armor_on_weapon_special`
- Trait template: `weapon_trait_bespoke_ogryn_thumper_p2_pass_past_armor_on_weapon_special`
- Loadout Analyzer: Passive: nothing switches it on or off while the weapon is wielded, so the report shows only what it added.

In-game description, with each tier filled in:

- Tier 1: Special Attacks gain +10% Stagger and ignore Hit Mass Bonus from Armour.
- Tier 2: Special Attacks gain +15% Stagger and ignore Hit Mass Bonus from Armour.
- Tier 3: Special Attacks gain +20% Stagger and ignore Hit Mass Bonus from Armour.
- Tier 4: Special Attacks gain +25% Stagger and ignore Hit Mass Bonus from Armour.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| stagger | +10% | +15% | +20% | +25% |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_thumper_p2_pass_past_armor_on_weapon_special`:

- `conditional_keywords[1]`: use_reduced_hit_mass
- `conditional_keywords[2]`: ignore_armor_aborts_attack
- `conditional_stat_buffs.melee_impact_modifier`: 0.05
- `conditional_stat_buffs_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `stat_buffs.melee_impact_modifier`: 0.1 / 0.15 / 0.2 / 0.25  (tier 1 / 2 / 3 / 4)

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_thumper_p2_pass_past_armor_on_weapon_special`
Template as defined in the game files (before any tier override):

- `class_name` = buff
- `conditional_keywords[1]` = use_reduced_hit_mass
- `conditional_keywords[2]` = ignore_armor_aborts_attack
- `conditional_stat_buffs.melee_impact_modifier` = 0.05
- `conditional_stat_buffs_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `hide_icon_in_hud` = true
- `predicted` = false

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `stat_buffs.melee_impact_modifier` | 0.1 | 0.15 | 0.2 | 0.25 |

---

## Quake Shot

- Item: `content/items/traits/bespoke_thumper_p2/crit_chance_on_projectile_impact`
- Trait template: none. The exported item list has this blessing, but this checkout of the game source has no template for it (the source can lag the live game, or the item is retired). Its numbers cannot be listed; the description is shown as the game stores it.

> <crit_chance> for <time>s on hitting Armour.

---

## Shattering Detonation

- Item: `content/items/traits/bespoke_thumper_p2/armor_rend_on_aoe_crit`
- Trait template: none. The exported item list has this blessing, but this checkout of the game source has no template for it (the source can lag the live game, or the item is retired). Its numbers cannot be listed; the description is shown as the game stores it.

> <rend> Rending on Critical Hit (explosion only)

---

## Shattering Impact

- Item: `content/items/traits/bespoke_thumper_p2/armor_rend_on_projectile_hit`
- Trait template: `weapon_trait_bespoke_ogryn_thumper_p2_targets_receive_rending_debuff` (paired by placeholders and 4 families, because the item list does not name its template: check the numbers in game)
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: Target receives 1 Stacks of 2.5% Brittleness on direct projectile hit. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.
- Tier 2: Target receives 2 Stacks of 2.5% Brittleness on direct projectile hit. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.
- Tier 3: Target receives 3 Stacks of 2.5% Brittleness on direct projectile hit. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.
- Tier 4: Target receives 4 Stacks of 2.5% Brittleness on direct projectile hit. Debuff lasts for 5 seconds and can have a maximum of 16 stacks.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| max_stacks | 16 | 16 | 16 | 16 |
| rending | 2.5% | 2.5% | 2.5% | 2.5% |
| stacks | 1 | 2 | 3 | 4 |
| time | 5 | 5 | 5 | 5 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_thumper_p2_targets_receive_rending_debuff`:

- `check_proc_func`: `check_proc_functions.all()` ([source](functions.md#h-check_proc_functions-all))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_thumper_p2_targets_receive_rending_debuff`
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

## Shrapnel

- Item: `content/items/traits/bespoke_thumper_p2/close_explosion_applies_bleed`
- Trait template: `weapon_trait_bespoke_ogryn_thumper_p2_close_explosion_applies_bleed`
- Mechanism: `proc_buff`, `triggered by on_hit`
- Loadout Analyzer: Proc effect: it grants no stat or keyword, so the report counts how often it fired plus whatever it moved (toughness, ammo, heat, peril).

In-game description, with each tier filled in:

- Tier 1: 1 Bleed Stacks from close range explosions.
- Tier 2: 2 Bleed Stacks from close range explosions.
- Tier 3: 3 Bleed Stacks from close range explosions.
- Tier 4: 4 Bleed Stacks from close range explosions.

| Value | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| stacks | 1 | 2 | 3 | 4 |

### At a glance (effective value on each tier)

Buff `weapon_trait_bespoke_ogryn_thumper_p2_close_explosion_applies_bleed`:

- `check_proc_func`: function ([source](functions.md#f-weapon_traits_bespoke_ogryn_thumper_p2_buff_templates-39))
- `conditional_proc_func`: `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `proc_events.on_hit`: 1

### Full buff templates

#### Buff `weapon_trait_bespoke_ogryn_thumper_p2_close_explosion_applies_bleed`
Template as defined in the game files (before any tier override):

- `check_proc_func` = function ([source](functions.md#f-weapon_traits_bespoke_ogryn_thumper_p2_buff_templates-39))
- `class_name` = proc_buff
- `conditional_proc_func` = `conditional_functions.is_item_slot_wielded` ([source](functions.md#h-conditional_functions-is_item_slot_wielded))
- `predicted` = false
- `proc_events.on_hit` = 1
- `proc_func` = `buff_utils.add_debuff_on_hit_proc` ([source](functions.md#h-buff_utils-add_debuff_on_hit_proc))
- `start_func` = `buff_utils.add_debuff_on_hit_start` ([source](functions.md#h-buff_utils-add_debuff_on_hit_start))
- `target_buff_data.internal_buff_name` = bleed
- `target_buff_data.max_stacks` = 31
- `target_buff_data.num_stacks_on_proc` = 1

Tier overrides that change (tier 1 = base, tier 4 = max):

| Field | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| `target_buff_data.num_stacks_on_proc` | 1 | 2 | 3 | 4 |

---

## Shrapnel

- Item: `content/items/traits/bespoke_thumper_p2/crit_chance_on_aoe_hits`
- Trait template: none. The exported item list has this blessing, but this checkout of the game source has no template for it (the source can lag the live game, or the item is retired). Its numbers cannot be listed; the description is shown as the game stores it.

> <crit_chance> Critical Chance for each Enemy Hit by the Blast.

---
