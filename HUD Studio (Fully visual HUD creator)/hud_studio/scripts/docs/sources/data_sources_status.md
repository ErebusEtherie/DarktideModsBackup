Sources: `player_1`, `player_2`, `player_3`, `player_4`, `player_spectated`

## Vitals

### Corruption
`status.corruption` · number · **0.0 .. n**

actual amount of current corruption damage

### Corruption [%%]
`status.corruption_percent` · number · **0 .. 100**

% amount of current corruption damage relative to max health

### Has Golden Toughness?
`status.has_golden_toughness` · boolean · **true | false**

whether golden toughness is active

### Health
`status.health` · number · **0.0 .. n**

current health

### Health Max
`status.health_max` · number · **0.0 .. n**

maximum health

### Health [%%]
`status.health_percent` · number · **0 .. 100**

% current health

### Stamina
`status.stamina` · number · **0.0 .. n**

current stamina

### Stamina Max
`status.stamina_max` · number · **0.0 .. n**

maximum stamina

### Stamina [%%]
`status.stamina_percent` · number · **0 .. 100**

% current stamina

### Toughness
`status.toughness` · number · **0.0 .. n**

current toughness, combined gold and blue

### Toughness (Blue)
`status.toughness_regular` · number · **0.0 .. n**

current regular (blue) toughness

### Toughness (Golden)
`status.toughness_gold` · number · **0.0 .. n**

current golden toughness

### Toughness Broken?
`status.toughness_broken` · boolean · **true | false**

whether toughness is currently broken (0)

### Toughness Color
`status.toughness_color` · rgba · **{ a, r, g, b }**

the vanilla toughness bar colour: gold while golden toughness is active, otherwise blue

### Toughness Max (Blue)
`status.toughness_regular_max` · number · **0.0 .. n**

maximum regular (blue) toughness

### Toughness [%%]
`status.toughness_percent` · number · **0..100+n**

% current toughness relative to maximum regular (blue) toughness

### Toughness [%%] (Blue)
`status.toughness_regular_percent` · number · **0 .. 100**

% current regular (blue) toughness

### Wounds
`status.wounds` · integer · **0 .. n**

current health segments

### Wounds Max
`status.wounds_max` · integer · **0 .. n**

maximum health segments

## Combat

### Crit Chance [%%]
`status.crit_chance_percent` · number · **0 .. 100** · **local player only**

% critical strike chance with the wielded weapon

## Movement

### Dodge Refresh [%%]
`status.dodge_refresh_percent` · number · **0 .. 100**

% progress of the consecutive-dodge reset timer; 0 while still dodging, 100 once dodges have refreshed

### Dodge Refresh [s]
`status.dodge_refresh_seconds` · number · **0.0 .. n**

seconds left until consecutive dodges reset; 0 while still dodging and once refreshed

### Dodges
`status.dodges` · integer · **-n..n**

efficient dodges remaining; negative past the cap

### Dodges (Clamped to 0)
`status.dodges_clamped` · integer · **0 .. n**

efficient dodges remaining; clamped to 0

### Dodges Max
`status.dodges_max` · integer · **0 .. n**

maximum number of efficient dodges

## Psyker

### Peril Lockout?
`status.peril_quell_lockout` · boolean · **true | false** · **local player only**

whether peril is locked out from being quelled

### Peril [%%]
`status.peril_percent` · number · **0 .. 100**

% of current peril amount
