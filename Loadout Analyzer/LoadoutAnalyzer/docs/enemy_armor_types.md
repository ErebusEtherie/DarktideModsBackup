# Darktide Enemy Armor Types by Body Part

Source: `scripts/settings/breed/breeds/`. How armor changes damage is in `damage_and_armor.md`.

## Armor Type Legend

| Internal Name | Display Name | Description |
|---|---|---|
| `unarmored` | **Unarmored** | Bare flesh, no protection |
| `armored` | **Flak** | Standard flak armor plate |
| `berserker` | **Maniac** | Light/flak armor on fast aggressive enemies |
| `resistant` | **Unyielding** | Monster resilience (Daemonhost, Spawn, BoN, etc.) |
| `super_armor` | **Carapace** | Heavy carapace plating (Crushers, helmets, shoulder guards) |
| `disgustingly_resilient` | **Infested** | Nurgle corruption |
| `void_shield` | *(toughness only)* | Captain toughness layer, not a body armor type |
| `player` | *(players only)* | Used by player breeds, not enemies |

---

## Chaos Faction

### Poxwalker (`chaos_poxwalker`)
All body parts: `disgustingly_resilient`

### Newly Infected (`chaos_newly_infected`)
All body parts: `unarmored`

### Mutated Poxwalker (`chaos_mutated_poxwalker`)
All body parts: `disgustingly_resilient`

### Lesser Mutated Poxwalker (`chaos_lesser_mutated_poxwalker`)
All body parts: `disgustingly_resilient`

### Poxwalker Bomber (`chaos_poxwalker_bomber`)
All body parts: `disgustingly_resilient`

### Pox Hound (`chaos_hound`)
All body parts: `disgustingly_resilient`

### Pox Hound Mutator (`chaos_hound_mutator`)
All body parts: `disgustingly_resilient`

### Armored Pox Hound (`chaos_armored_hound`)
| Body Part | Armor Type |
|-----------|-----------|
| head | `super_armor` |
| lower_left_arm | `disgustingly_resilient` |
| lower_right_arm | `disgustingly_resilient` |
| lower_left_leg | `disgustingly_resilient` |
| lower_right_leg | `disgustingly_resilient` |
| hound_tail | `disgustingly_resilient` |
| *everything else* | `armored` |

### Armored Infected (`chaos_armored_infected`)
| Body Part | Armor Type |
|-----------|-----------|
| head | `unarmored` |
| upper_right_leg | `unarmored` |
| upper_left_leg | `unarmored` |
| lower_right_leg | `unarmored` |
| lower_left_leg | `unarmored` |
| lower_right_arm | `unarmored` |
| lower_left_arm | `unarmored` |
| *everything else* | `armored` |

### Daemonhost (`chaos_daemonhost`)
All body parts: `resistant`

### Daemonhost Mutator (`chaos_mutator_daemonhost`)
All body parts: `resistant`

### Chaos Spawn (`chaos_spawn`)
All body parts: `resistant`

### Beast of Nurgle (`chaos_beast_of_nurgle`)
All body parts: `resistant`

### Bulwark (`chaos_ogryn_bulwark`)
| Body Part | Armor Type |
|-----------|-----------|
| shield | `super_armor` |
| upper_left_arm | `super_armor` |
| upper_right_arm | `super_armor` |
| lower_left_arm | `super_armor` |
| lower_right_arm | `super_armor` |
| lower_left_leg | `super_armor` |
| lower_right_leg | `super_armor` |
| *everything else* | `resistant` |

### Crusher (`chaos_ogryn_executor`)
All body parts: `super_armor`

### Ogryn Gunner (`chaos_ogryn_gunner`)
| Body Part | Armor Type |
|-----------|-----------|
| right_shoulderguard | `super_armor` |
| lower_left_arm | `super_armor` |
| lower_right_arm | `super_armor` |
| torso | `armored` |
| *everything else* | `resistant` |

### Houndmaster (`chaos_ogryn_houndmaster`)
| Body Part | Armor Type |
|-----------|-----------|
| head | `super_armor` |
| upper_left_arm | `super_armor` |
| lower_left_arm | `super_armor` |
| canister | `super_armor` |
| upper_right_leg | `armored` |
| lower_right_leg | `armored` |
| upper_left_leg | `armored` |
| lower_left_leg | `armored` |
| *everything else* | `resistant` |

### Plague Ogryn (`chaos_plague_ogryn`)
All body parts: `resistant`

### Ritualist Mutator (`chaos_mutator_ritualist`)
All body parts: `unarmored`

### Daemonhost, Torment variant (`chaos_daemonhost_torment`)
All body parts: `resistant`

---

## Cultist Faction

### Cultist Melee (`cultist_melee`)
| Body Part | Armor Type |
|-----------|-----------|
| head | `armored` |
| *everything else* | `unarmored` |

### Cultist Assault (`cultist_assault`)
All body parts: `unarmored`

### Cultist Berserker (`cultist_berzerker`)
All body parts: `berserker`

### Cultist Flamer (`cultist_flamer`)
All body parts: `berserker`

### Cultist Mutant (`cultist_mutant`)
All body parts: `berserker`

### Cultist Mutant Mutator (`cultist_mutant_mutator`)
All body parts: `berserker`

### Cultist Gunner (`cultist_gunner`)
| Body Part | Armor Type |
|-----------|-----------|
| head | `unarmored` |
| upper_right_arm | `unarmored` |
| upper_left_arm | `unarmored` |
| lower_right_arm | `unarmored` |
| lower_left_arm | `unarmored` |
| upper_right_leg | `unarmored` |
| lower_right_leg | `unarmored` |
| upper_left_leg | `unarmored` |
| *everything else* | `armored` |

### Cultist Grenadier (`cultist_grenadier`)
All body parts: `unarmored`

### Cultist Shocktrooper (`cultist_shocktrooper`)
| Body Part | Armor Type |
|-----------|-----------|
| head | `unarmored` |
| upper_right_arm | `unarmored` |
| lower_right_arm | `unarmored` |
| lower_left_arm | `unarmored` |
| upper_right_leg | `unarmored` |
| upper_left_leg | `unarmored` |
| *everything else* | `armored` |

### Cultist Captain (`cultist_captain`)
All body parts: `armored`
Toughness: `void_shield`

### Cultist Ritualist (`cultist_ritualist`)
All body parts: `unarmored`

### Dreg Vanguard (`cultist_vanguard`)
| Body Part | Armor Type |
|-----------|-----------|
| head | `armored` |
| shield | `super_armor` |
| *everything else* | `unarmored` |

---

## Renegade Faction

### Renegade Melee (`renegade_melee`)
| Body Part | Armor Type |
|-----------|-----------|
| head | `unarmored` |
| upper_right_leg | `unarmored` |
| upper_left_leg | `unarmored` |
| *everything else* | `armored` |

### Renegade Assault (`renegade_assault`)
| Body Part | Armor Type |
|-----------|-----------|
| upper_right_arm | `unarmored` |
| upper_left_arm | `unarmored` |
| lower_right_arm | `unarmored` |
| lower_left_arm | `unarmored` |
| upper_right_leg | `unarmored` |
| upper_left_leg | `unarmored` |
| lower_right_leg | `unarmored` |
| lower_left_leg | `unarmored` |
| *everything else* | `armored` |

### Scab Rager (`renegade_berzerker`)
| Body Part | Armor Type |
|-----------|-----------|
| torso | `super_armor` |
| center_mass | `super_armor` |
| *everything else* | `armored` |

### Renegade Gunner (`renegade_gunner`)
| Body Part | Armor Type |
|-----------|-----------|
| upper_right_leg | `unarmored` |
| upper_left_leg | `unarmored` |
| *everything else* | `armored` |

### Renegade Rifleman (`renegade_rifleman`)
| Body Part | Armor Type |
|-----------|-----------|
| upper_right_arm | `unarmored` |
| upper_left_arm | `unarmored` |
| upper_right_leg | `unarmored` |
| upper_left_leg | `unarmored` |
| *everything else* | `armored` |

### Renegade Shocktrooper (`renegade_shocktrooper`)
| Body Part | Armor Type |
|-----------|-----------|
| upper_right_arm | `unarmored` |
| upper_left_arm | `unarmored` |
| lower_right_arm | `unarmored` |
| lower_left_arm | `unarmored` |
| upper_right_leg | `unarmored` |
| upper_left_leg | `unarmored` |
| *everything else* | `armored` |

### Renegade Grenadier (`renegade_grenadier`)
| Body Part | Armor Type |
|-----------|-----------|
| head | `unarmored` |
| lower_left_arm | `unarmored` |
| lower_right_arm | `unarmored` |
| *everything else* | `armored` |

### Renegade Flamer (`renegade_flamer`)
All body parts: `berserker`

### Renegade Flamer Mutator (`renegade_flamer_mutator`)
All body parts: `berserker`

### Net Gunner (`renegade_netgunner`)
All body parts: `berserker`

### Plasma Gunner (`renegade_plasma_gunner`)
| Body Part | Armor Type |
|-----------|-----------|
| head | `super_armor` |
| upper_right_arm | `unarmored` |
| upper_left_arm | `unarmored` |
| upper_right_leg | `unarmored` |
| upper_left_leg | `unarmored` |
| *everything else* | `armored` |

### Renegade Radio Operator (`renegade_radio_operator`)
| Body Part | Armor Type |
|-----------|-----------|
| head | `unarmored` |
| upper_right_leg | `unarmored` |
| upper_left_leg | `unarmored` |
| *everything else* | `armored` |

### Scab Mauler (`renegade_executor`)
| Body Part | Armor Type |
|-----------|-----------|
| head | `super_armor` |
| *everything else* | `armored` |

### Renegade Captain (`renegade_captain`)
All body parts: `armored`
Toughness: `void_shield`

### Renegade Sniper (`renegade_sniper`)
All body parts: `unarmored`

### Renegade Twin Captain A (`renegade_twin_captain`)
Toughness: `void_shield`
| Body Part | Armor Type |
|-----------|-----------|
| head | `super_armor` |
| upper_left_arm | `super_armor` |
| upper_right_arm | `unarmored` |
| upper_left_leg | `unarmored` |
| upper_right_leg | `unarmored` |
| lower_left_leg | `unarmored` |
| lower_right_leg | `unarmored` |
| center_mass | `unarmored` |
| *everything else* | `armored` |

### Renegade Twin Captain B (`renegade_twin_captain_two`)
Toughness: `void_shield`
| Body Part | Armor Type |
|-----------|-----------|
| head | `super_armor` |
| upper_right_arm | `super_armor` |
| upper_left_arm | `unarmored` |
| lower_left_arm | `unarmored` |
| upper_left_leg | `unarmored` |
| upper_right_leg | `unarmored` |
| lower_left_leg | `unarmored` |
| lower_right_leg | `unarmored` |
| center_mass | `unarmored` |
| *everything else* | `armored` |

### Scab Vanguard (`renegade_vanguard`)
| Body Part | Armor Type |
|-----------|-----------|
| shield | `super_armor` |
| upper_left_leg | `unarmored` |
| upper_right_leg | `unarmored` |
| *everything else* | `armored` |

### Renegade Wizard (`renegade_wizard`)
Toughness: `void_shield`
| Body Part | Armor Type |
|-----------|-----------|
| head | `disgustingly_resilient` |
| lower_left_arm | `disgustingly_resilient` |
| lower_right_arm | `disgustingly_resilient` |
| *everything else* | `armored` |

---

## Other / Non-Enemy

### Attack Valkyrie (`attack_valkyrie`)
All body parts: `armored`

### Player Human (`human_breed`)
All body parts: `player`

### Player Ogryn (`ogryn_breed`)
All body parts: `player`
