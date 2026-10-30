Sources: `actions`

## Ability

### Held For (s)
`ability.held_seconds` · number · **0.0 .. n**

seconds held; 0 while up

### Held?
`ability.held` · boolean · **true | false**

down right now

### Keybind
`ability.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`ability.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`ability.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Blitz

### Held For (s)
`blitz.held_seconds` · number · **0.0 .. n**

seconds held; 0 while up

### Held?
`blitz.held` · boolean · **true | false**

down right now

### Keybind
`blitz.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`blitz.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`blitz.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Comms Wheel

### Held For (s)
`com_wheel.held_seconds` · number · **0.0 .. n**

seconds held; 0 while up

### Held?
`com_wheel.held` · boolean · **true | false**

down right now

### Keybind
`com_wheel.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`com_wheel.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`com_wheel.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Crouch

### Held For (s)
`crouch.held_seconds` · number · **0.0 .. n**

seconds held; 0 while up

### Held?
`crouch.held` · boolean · **true | false**

down right now

### Keybind
`crouch.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`crouch.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`crouch.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Dodge

### Keybind
`dodge.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`dodge.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`dodge.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Inspect Weapon

### Held For (s)
`inspect.held_seconds` · number · **0.0 .. n**

seconds held; 0 while up

### Held?
`inspect.held` · boolean · **true | false**

down right now

### Keybind
`inspect.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`inspect.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`inspect.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Interact

### Held For (s)
`interact.held_seconds` · number · **0.0 .. n**

seconds held; 0 while up

### Held?
`interact.held` · boolean · **true | false**

down right now

### Keybind
`interact.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`interact.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`interact.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Jump

### Held For (s)
`jump.held_seconds` · number · **0.0 .. n**

seconds held; 0 while up

### Held?
`jump.held` · boolean · **true | false**

down right now

### Keybind
`jump.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`jump.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`jump.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Ping

### Keybind
`ping.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`ping.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`ping.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Primary Attack

### Held For (s)
`primary.held_seconds` · number · **0.0 .. n**

seconds held; 0 while up

### Held?
`primary.held` · boolean · **true | false**

down right now

### Keybind
`primary.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`primary.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`primary.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Push To Talk

### Held For (s)
`push_to_talk.held_seconds` · number · **0.0 .. n**

seconds held; 0 while up

### Held?
`push_to_talk.held` · boolean · **true | false**

down right now

### Keybind
`push_to_talk.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`push_to_talk.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`push_to_talk.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Quick Wield

### Keybind
`quick_wield.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`quick_wield.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`quick_wield.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Reload

### Held For (s)
`reload.held_seconds` · number · **0.0 .. n**

seconds held; 0 while up

### Held?
`reload.held` · boolean · **true | false**

down right now

### Keybind
`reload.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`reload.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`reload.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Secondary Attack / Aim

### Held For (s)
`secondary.held_seconds` · number · **0.0 .. n**

seconds held; 0 while up

### Held?
`secondary.held` · boolean · **true | false**

down right now

### Keybind
`secondary.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`secondary.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`secondary.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Sprint

### Held For (s)
`sprint.held_seconds` · number · **0.0 .. n**

seconds held; 0 while up

### Held?
`sprint.held` · boolean · **true | false**

down right now

### Keybind
`sprint.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`sprint.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`sprint.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Tactical Overlay

### Held For (s)
`scoreboard.held_seconds` · number · **0.0 .. n**

seconds held; 0 while up

### Held?
`scoreboard.held` · boolean · **true | false**

down right now

### Keybind
`scoreboard.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`scoreboard.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`scoreboard.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Weapon Special

### Held For (s)
`special.held_seconds` · number · **0.0 .. n**

seconds held; 0 while up

### Held?
`special.held` · boolean · **true | false**

down right now

### Keybind
`special.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`special.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`special.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Wield Device

### Keybind
`wield_device.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`wield_device.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`wield_device.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Wield Melee

### Keybind
`wield_melee.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`wield_melee.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`wield_melee.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Wield Pocketable

### Keybind
`wield_pocketable.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`wield_pocketable.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`wield_pocketable.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Wield Ranged

### Keybind
`wield_ranged.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`wield_ranged.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`wield_ranged.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate

## Wield Stimm

### Keybind
`wield_stimm.keybind` · string · **string | nil**

the bound key: 1, SPACE, a mouse or gamepad glyph

The same text the vanilla weapon / ability slots draw beside themselves. Follows rebinds and swaps to gamepad glyphs while a pad is in use (refreshed about once a second).

```lua
return actions.ability.keybind
```

### Presses
`wield_stimm.presses` · integer · **0 .. n**

presses since load; diff against block.state for an exact edge

### Since Pressed (s)
`wield_stimm.since_pressed` · number · **0.0 .. n**

seconds since the last press; math.huge if never. `< 0.3` flashes on a tap at any update rate
