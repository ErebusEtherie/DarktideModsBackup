Welcome!

**There is a FAQ listed which clarifies what this mod does or doesn't do, and answers all common questions.**

**If you have installed a mod that uses HUD Studio for its HUD elements, read that first!**

The tutorials are also a good starting point, if you can intuit how to use the mod and just want general pointers.

## Articles

The documentation explains concepts from easy (and important) to more advanced. These are vital:

- _Concepts:_ how this mod does anything, and how to do anything with it
- _Nodes:_ purpose and a how-to for each core node type

## Tutorials

A few tutorials on how to make common use-case HUD elements:

- _Stamina Bar_: a progress bar that follows a value
- _Player Name_: a text node
- _Melee Weapon Icon_: an icon on a rectangle
- _Custom Images_: your own image files on a rectangle
- _Weapon Sound Replacer_: an event that plays audio

## How fields get data

_Sources_ introduces the three types of field _Source_. Each type then has a brief explanation (_Intro_) and a complete list of its fields (_Reference_):

- _Data Sources_: The typical use-case data
  - `Player Vitals`, `Ammo`, `Stamina`, `Melee Weapon Icon`, `Player Slot Color`
- _Signals_: Event-based fields that flip for one frame
  - `Attack`, `Hit`, `Kill`, `Damage Taken`, `Died`, `Rescued`
- _Controls_: Fields related to keypresses
  - `F -> Pressed`, `Jump -> Pressed`

## Field & UI Reference

These fill in any remaining gaps in information and act as a general reference for using the mod:

- _Fields_: each kind of field in depth: field types, visibility, opacity, position, size and scale
- _UI:_ how to use and navigate the mod's panels

## For Modders & Coders

The rest is for **modders** and anyone familiar with (or interested in) tinkering with the script editor.

_Script & Animate_ has guides on animating elements with the script editor, and documentation for the mod's `anim` animation library:

- _Block Scripts_: how block-level scripts work, and their purpose
- _Node Scripts_: how per-field scripts work and their relationship to block scripts
- _Linger & Delay_, _Fade in-out_: holding and fading an element as it shows or hides
- _anim_: a complete reference for HUD Studio's `anim` animation library
- _Animate Position_, _Animate Scale_: moving and scaling elements over time

_Workspaces & Modding_ documents managing workspaces for new or existing mods: details and tags, dependencies, versioning, exporting, and API registration.
