# Strategium

The whole Mourningstar on the character select screen. Open every hub
service, start Quickplay or the Psykhanium, and come back to character select
afterwards, without ever loading the hub. Lay the screen out five ways and
theme all of it.

For Warhammer 40,000: Darktide 1.13.4. Needs the Darktide Mod Loader and the
Darktide Mod Framework.

## Install

1. Install the Darktide Mod Loader and the Darktide Mod Framework.
2. Put the `strategium` folder from the zip into the game's `mods` folder, so
   you have `mods/strategium/strategium.mod`.
3. Add a line `strategium` to `mods/mod_load_order.txt` (`dmf` and `base`
   don't go in that list).

A mod manager such as Vortex does steps 2 and 3 for you.

## The rooms

Twelve rooms, one hub screen each, opened the way walking up to them in the
Mourningstar opens them:

| Room | Opens |
|---|---|
| Mission Board | missions and campaigns, the Party Finder |
| Psykhanium | Meat Grinder and training (they start straight from character select), Mortis Trials |
| Havoc | your Havoc assignment and rank |
| Expeditions | the Valkyrie dock |
| Inventory | loadout, talents, masteries, cosmetics, and the stimm lab for Hive Scum |
| Brunt's Armoury | weapons for credits |
| Hadron's Shrine | crafting |
| Melk's Requisitorium | contracts, Melk's stock, live events |
| Penances | penances and their rewards |
| Commissary | cosmetics on rotation |
| Commodore's Vestures | the premium store |
| Barber-Chirurgeon | your look, name and backstory |

Social, News and Options are in the ESC menu on character select, as always.

Rooms show what is going on in them: Brunt's next stock, contract progress,
penance rewards to claim, your Havoc rank, new missions and event missions on
the board. A room you haven't unlocked yet says why, in the game's own words.

Under the rooms:

- **The live event:** its challenge, your progress, the time left and the next
  reward. Play Event queues an event mission when the board has one.
- **Quickplay** with a difficulty picker that only goes as high as the
  operative has unlocked. Tick **Maelstrom** to play a random Maelstrom
  mission from the board at that difficulty instead; point at the box to see
  which ones are up. While searching, the button cancels the search.
- **Meat Grinder** next to Quickplay: one click and you're in the Psykhanium's
  Meat Grinder at the difficulty picked above (any difficulty, as in the
  Psykhanium). It opens once you've done the Psykhanium's introduction and
  your operative is level 2, like the Psykhanium's own.
- **Your wallet.**

## Layouts

- **Deck plan:** the rooms as tiles in a panel on the right.
- **Ledger:** the rooms as a list, mirroring the operative list.
- **Command dock:** everything along the bottom of the screen.
- **Command header:** the rooms in grouped menus across the top.
- **One panel:** the Strategium as a tab of the operative list, with the
  operative in the open half of the screen.

The layout changes at once, from the mod options.

On an ultrawide screen the layouts use the whole width: the panels sit out at
the screen's edges, the dock stretches across, and the glow, vignette and
particles cover all of it. On 16:9 nothing moves.

## Themes

A theme recolours the whole character select screen, the game's own panels,
operative list, buttons and brass as well as the Strategium. There are eight:
Mourningstar (the game's own look), Inquisition, Mechanicus, Ecclesiarchy,
Warp, Frost, Ash and Heretic.

Each theme is a mix of twelve parts, and any part can be set on its own:

- **Colours:** interface, tiles, highlight, text, panels, metal. The colours
  have a custom option with a colour picker in the mod options, and the
  highlight can follow the operative's class.
- **Style:** frames (terminal, corner brackets, outline, frameless, or a glow
  round the rooms), screen corners (the ship's brass, any class's set from
  class selection, the selected operative's class, or none), lettering (five
  of the game's own typefaces), particles (dust, embers, snow, ash or motes),
  backdrop light, and the scan line over the deck plan.

**Customise** (V, or the right stick, on character select) changes all of it
on the screen itself. It has three tabs, Colours, Style and Scene: switch with
Tab, Z and C, or the shoulder buttons. Reset to theme (Q) puts every part back
to the theme's own. Done (V) or Esc closes it.

## Scene and operative

- **Scene:** the Mourningstar, or one of character creation's two rooms (the
  Creation chamber or the Mechanicus chamber). If a room can't be built, the
  Mourningstar is used.
- **Operative:** centred in the space the layout leaves, or framed the game's
  way; the camera closer or further; the operative facing you or turned.

## The full Strategium

Press **Tab** on character select (or set a keybind in the mod options, which
also works in the Mourningstar) for a full-screen deck plan with a card for
each room, Quickplay and your operatives, so you can switch character without
closing it. Arrow keys or the d-pad move between rooms, confirm opens a room,
Z and C (the bumpers) switch operative, back or Tab closes.

On character select with a controller, press right to move into the rooms.

## Coming back

A mission or Psykhanium session you started from character select comes back
to character select instead of the Mourningstar. That includes a Psykhanium
session another mod starts from character select (Hub Shortcuts does). With a
strike team you still go to the Mourningstar, so your friends can queue with
you. You can turn this off.

## Options

- **Panel:** show the Strategium on character select; live status on rooms;
  remember the last room.
- **Look:** layout, theme, every theme part, breathing highlight.
- **Scene:** scene, the operative's place, camera distance, facing.
- **Missions:** come back to character select; play the Mourningstar's
  first-visit videos for services opened from the Strategium.
- **Keybinds:** open the full Strategium.
- **Advanced:** debug log (for bug reports).

## Notes

- Don't use it together with Psych Ward. Both change the character select
  screen.
- Works with Enhanced Character Selection: every scene, the centring and the
  camera distance work with it. It poses the operatives itself, so Facing in
  Customise stays put while it's on.
- Works with CharacterGrid and other mods that reshape the operative list:
  the list stays where they put it.
- Queueing from character select in a strike team works. Teammates without
  this mod see a player on character select as "not available" when they try
  to start a mission, because that check runs on their side.
- Masteries, talents and the stimm lab open through the inventory, as they do
  in the hub.
- Nothing here changes rewards, progression or anything other players see.
- The mod's text is in English.

## Credits

Inspired by Psych Ward by Fracticality. Strategium is a new mod written for
the 1.13 game code; no Psych Ward code is used.
