# Strategium

The whole Mourningstar on the character select screen. Open every hub
service, start Quickplay or the Psykhanium, and come back to character select
afterwards, without ever loading the hub. Your operatives as tiles, a list or
portraits, and your strike team with its chat. Lay the screen out five ways
and theme all of it.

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

**God roll curios:** when Brunt's or Melk's has a curio whose main stat is the
best the shops sell (+17% Toughness, +21% Max Health or +3 Stamina; its perks
don't matter), that room says which one ("+21% Health curio") in bright gold,
with the gold edge. Every operative's two shops are looked through, so an
operative with one says so on their tile ("+3 Stamina at Melk's") before you
pick them. A shop is asked again when its stock turns over, and after you've
been in it.

Under the rooms:

- **The live event:** its challenge, your progress, the time left and the next
  reward. Play Event queues an event mission when the board has one.
- **Quickplay** with a difficulty picker that only goes as high as the
  operative has unlocked. Tick **Maelstrom** to play a random Maelstrom
  mission from the board at that difficulty instead; point at the box to see
  which ones are up. While searching, the button cancels the search.
- **Meat Grinder** next to Quickplay: one click and you're in the Psykhanium's
  Meat Grinder at the difficulty picked above. It opens once you've done the
  Psykhanium's introduction and your operative is level 2, like the
  Psykhanium's own.
- **Havoc in the Meat Grinder:** one step past the highest difficulty you can
  pick (Auric, once it's unlocked) is Havoc, for the Meat Grinder only. Nothing queues for Havoc, so Quickplay greys out
  there. Its rank, 1 to 40, sits where the Maelstrom box is: click - or +, or
  hold them to run through the ranks. It starts at 40 and keeps what you set.
  The Meat Grinder then runs the game's own Havoc for that rank: enemy health,
  hit mass, attack speed and damage, and your health, toughness and venting
  debuffs, as a Havoc mission has them. A mission's random mutators aren't in
  it.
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

Two sliders move the panels, under Scene in the mod options and on
Customise's Scene tab:

- **Spread** (wide screens): 100% puts the sides at the screen's edges, 0%
  where a 16:9 screen has them, the whole layout together in the middle. The
  sides mirror each other, so the operative stays centred. A 16:9 screen has
  no room to spread into.
- **Height**: the side panels up or down together, as far as the layout has
  room (about 50 up and 30 down in the deck plan, ledger and one panel). The
  bars, the button hints and the name and Start stay put. The command dock and
  header move only the operative list, and the dock's list can only go up.

## Your operatives and strike team

The left side of the screen is the same in every layout: a panel with two
tabs where the game shows Friends Online and Strike Team, **Operatives** and
**Strike Team** (One panel has the Mourningstar between them). Click a tab, or
switch with Z and C or the shoulder buttons.

**Operatives** shows your operatives the way the Operative list option says.
All ten fit at once, no scroll bar:

- **Tiles** (the default): two columns drawn like the deck plan's rooms, each
  with the portrait, name, class and level, and title.
- **List:** one column of slim rows.
- **Portraits:** big portraits, four across.
- **The game's list**, scroll bar and all.

**Automatic** is Tiles, unless another mod makes its own list (CharacterGrid):
then it's that mod's list, and the option names it. Point at an operative to
get the arrows that move it up or down the order. Create Operative, Delete
Operative and the gamepad's walk through the list (the D-pad, a row or a
column at a time) work as before.

The line under the tabs shows who's in your strike team and where each of
them is, or, on your own, how many friends are online.

**Strike Team** lists you and your teammates: their operative, class and
level, and where they are (here on character select, the Mourningstar, the
Psykhanium, in a mission, loading). An open slot opens Social, to invite
someone. Social is in the bottom frame too.

While you have a strike team, the game's own chat sits in a box on this tab.
Its messages stay up while the tab is open. **Enter** opens the tab and the
chat, as Enter opens the chat in the Mourningstar; Start and the gamepad's A
still play. Messages that come in while you're on Operatives show as a count
on the tab. On your own, Enter plays as always. Strike team chat can be
turned off under Panel in the mod options.

## Themes

A theme is a whole look for character select: the room behind your
operative, and the game's own panels, operative list, buttons and brass as
well as the Strategium. There are eleven, each with its room (a room can
serve more than one):

| Theme | Room |
|---|---|
| Mourningstar (the game's own look) | the Mourningstar |
| Shadow (the game's look made dark and see-through: near-black panels you can see the room through, the frames' line without corner brackets, no scan line) | the Mourningstar |
| Inquisition | the creation chamber |
| Mechanicus | the Mechanicus chamber |
| Frost | the Veteran's room |
| Ecclesiarchy | the Zealot's room |
| Warp | the Psyker's room |
| Ash | the Ogryn's room |
| Arbites | the Arbitrator's room |
| Underhive (Heretic before 1.4.0) | the Hive Scum's room |
| Skitarii | the Skitarius' room |

The class rooms' themes wear that class's screen corners.

Each theme is a mix of thirteen parts, and any part can be set on its own:

- **Colours:** interface, tiles, highlight, text, panels, metal. The colours
  have a custom option with a colour picker in the mod options, and the
  highlight can follow the operative's class. Panels go from the game's glass
  to solid, dark, faint or smoked: near-black, with a light shade under each
  big panel so the room shows dimmed behind it, with any theme.
- **Style:** frames (terminal, corner brackets, outline, frameless, or a glow
  round the rooms), screen corners (the ship's brass, any class's set from
  class selection, the selected operative's class, or none), lettering (five
  of the game's own typefaces), particles (dust, embers, snow, ash or motes),
  backdrop light, and the scan line over the deck plan.
- **Scene:** the room (see Scene and operative).

**Customise** (V, or the right stick, on character select) changes all of it
on the screen itself. It has four tabs, Colours, Style, Scene (the room,
Spread and Height) and Operative (their pose, place, camera distance and
facing): switch with Tab, Z and C, or the shoulder buttons. Reset to theme (Q)
puts every part of the theme back to the theme's own. Done (V) or Esc closes
it.

## Scene and operative

- **Scene:** from the theme (each theme has its room), or one set on its
  own: the Mourningstar, or one of character creation's rooms: the Creation
  chamber, the Mechanicus chamber, or a class's room from the class pick
  (Veteran, Zealot, Psyker, Ogryn, Arbitrator, Hive Scum, Skitarius). The game
  keeps them all loaded on character select, so none of them adds loading.
  If a room can't be built, the Mourningstar is used. The class pick
  never stood anyone in its rooms, so in a class room its own figures are
  taken out, your operative faces you, and the camera is set up around them,
  head to toe (an Ogryn too).
- **Pose:** each operative's own, on Customise's Operative tab (the row is
  named for them: "Gozz's pose"). The game's stance; holding their melee or
  ranged weapon, as the mission lobby shows them; the end-of-round pose
  equipped in their Inventory; or any end-of-round pose they own, by its
  name, with its prop and its companion's pose (the poses they own are asked
  of the game's backend, as the Inventory asks, once a visit). It changes on
  the spot.
- **Operative:** centred in the space the layout leaves, or framed the game's
  way; the camera closer or further; the operative facing you or turned.
- **Spread and Height:** where the side panels sit (see Layouts).

## The full Strategium

Press **Tab** on character select (or set a keybind in the mod options, which
also works in the Mourningstar) for a full-screen deck plan with a card for
each room, Quickplay and your operatives (all of them, up to the game's ten,
in two rows of five), so you can switch character without closing it. Arrow keys or the d-pad move between rooms, confirm opens a room,
Z and C (the bumpers) switch operative, back or Tab closes.

On character select with a controller, press right to move into the rooms.

## Coming back

A mission or Psykhanium session you started from character select comes back
to character select instead of the Mourningstar. That includes a Psykhanium
session another mod starts from character select (Hub Shortcuts does). You
can turn this off.

With a strike team you come back to character select too, as Psych Ward did,
and your strike team stays together. A teammate without Strategium lands in
the Mourningstar, where the mission board won't start while you're on
character select: start the next mission from character select instead
(Quickplay or the Mission Board here), which works with them anywhere. Turn
off **Come back with a strike team too** to go to the Mourningstar with a
strike team.

## Options

- **Panel:** show the Strategium on character select; strike team chat; live
  status on rooms; remember the last room.
- **Look:** layout, operative list, theme, every theme part, breathing
  highlight.
- **Scene:** scene, the operative's place, camera distance, facing, Spread and
  Height.
- **Missions:** come back to character select, and with a strike team too;
  play the Mourningstar's first-visit videos for services opened from the
  Strategium.
- **Keybinds:** open the full Strategium.
- **Advanced:** debug log (for bug reports).

## Notes

- Don't use it together with Psych Ward. Both change the character select
  screen.
- Works with Enhanced Character Selection: every scene, the centring and the
  camera distance work with it. It poses the operatives itself, so Facing in
  Customise stays put while it's on; an operative you've given a pose
  stands in that pose in its row. In a class room the camera is
  Strategium's alone (its camera moves are made for the Mourningstar).
- Works with CharacterGrid and other mods that reshape the operative list:
  Automatic leaves the list to them, where they put it. Pick Tiles, List or
  Portraits to use Strategium's instead. In the command dock a longer list goes
  up as far as it needs to clear the dock.
- Queueing from character select in a strike team works. Teammates without
  this mod see a player on character select as "not available" when they try
  to start a mission, because that check runs on their side. So while one of
  you is on character select, start missions from there.
- The chat on character select is the game's own chat, moved into the tab, so
  mods that change the chat (Rich Chat) apply there too.
- Works with Controlled Chaos: its Havoc on the Psykhanium's own Meat Grinder
  screen (the Psykhanium room, then Meat Grinder) starts from character select
  with Havoc on, in any load order. While it's on, Strategium's Havoc rank and
  its Havoc Level are the same number, and its enemy buffs apply to
  Strategium's Havoc too.
- Masteries, talents and the stimm lab open through the inventory, as they do
  in the hub.
- Tiles and List hold ten operatives (the game's most) and Portraits twelve.
  With more than a style holds, the game's list shows instead, so no one is
  ever hidden.
- The Barber's Mindwipe and new looks work from character select.
- Nothing here changes rewards, progression or anything other players see.
- The mod's text is in English.

## Credits

Inspired by Psych Ward by Fracticality. Strategium is a new mod written for
the 1.13 game code; no Psych Ward code is used.
