---@class mod : DL_Mod
local mod = get_mod("hud_studio")

local Page = mod:core(mod.hud_studio_news_page_data, "hud/news/pages/page_data")
local icons = mod.dl.icons.icons

local bullet = function(str)
	return "      L  " .. str
end

local nbullet = function(str)
	return "              L  " .. str
end

return {
	Page.new({
		version = "1.9.9.8",
		date = "2026-11-14",
		title = "Profiles",
		features = {
			{
				name = "New: Profiles",
				lines = {
					"**Swap entire HUD setups in one click, or automatically per-class**",
					bullet("`All work is saved per-profile`. Nothing is shared between them"),
					bullet("A profile can only have 1 class assigned at a time (currently)"),
					nbullet("When you load a game as that class, that profile is loaded for you"),
					bullet("Create a profile at the top of the Blocks Panel"),
				},
			},
			{
				name = "Buff Picker: Show All",
				lines = {
					"The buff picker only shows important buffs by default",
					"There is now a 'Show All' checkbox which bypasses these filters",
					bullet("Useful if the filters exclude a buff you are interested in reading"),
				},
			},
			{
				name = "Talents: Time to Zero Stacks [%]",
				lines = {
					"Time left until every stack has dropped, 100 (full cap) to 0",
				},
			},
		},
		bug_fixes = {},
	}),
	Page.new({
		version = "1.9.9.7",
		date = "2026-11-13",
		title = "Blocks Tree Row Tagging",
		features = {
			{
				name = "Row Tagging",
				lines = {
					"Rows in the `Blocks Panel` can be **color** and **glyph** tagged",
					bullet("Access both by right-clicking a row - at the bottom, two new menus are available"),
					nbullet("**Color Tag**: Shows a `strip of color` (choose from 9) on the left"),
					nbullet("**Glyph Tag**: Choose a `single in-game icon`, shown before the row name"),
					"**Note:** Multiple rows can be tagged at once",
					"**Note 2:** The tags are only visible to you - they are `excluded from exports` to mods",
				},
			},
		},
		bug_fixes = {},
	}),
	Page.new({
		version = "1.9.9.6",
		date = "2026-11-12",
		title = "Any Buff as a Field, Size Delta, QoL",
		features = {
			{
				name = "Use any Buff (any named or recent talent, ability, weapon blessing)",
				lines = {
					"**New**: The `Buffs` data source group, offering the same fields as the `Talents`",
					"The Buff Picker groups all the game's non-passive buffs:",
					bullet("**Recent Buffs > **"),
					nbullet("`20 most recent` buffs, grouped by `on you now` and `class`"),
					bullet("**Talents > Class > **"),
					nbullet("`Ability`, `Keystone`, `Aura`, `Blitz`, and the rest"),
					bullet("**Weapon Blessings**"),
					nbullet("`Melee`, `Ranged`"),
					bullet("**Stimms**"),
				},
			},
			{
				name = "Keystones",
				lines = {
					"**New:** Keystones can use `Effect Stacks` to see how many stacks were consumed for the active buff",
					"**Updated:** `Adaptive %` fills with the number of stacks for Keystones which build up passive stacks with no timer and apply an active buff on consumption",
					bullet("e.g. `Inexorable Judgement`, `Weapons Specialist`, `Terminus Warrant`"),
					bullet(
						"Useful in visualising how 'charged' your active buff will be if you were to consume it now"
					),
				},
			},

			{
				name = "Code Mode, `Size` Delta",
				lines = {
					"In `Code` mode, the Size field for `Rect` and `Progress Bar` nodes has a **Delta** checkbox",
					bullet(
						"When ticked, the { w, h } set in the script will **add** to the `Static` size, **rather than replace it**"
					),
				},
			},
			{
				name = "Copy & Paste QoL",
				lines = {
					"**General:** Fields with options copy the equivalent `with_options(leaf, name, options)` code to clipboard",
					"**Variables:** Improved copy+paste handling in the forms",
					bullet("Copy a `whole case row`, the `mode`, the `value alone`, or the `whole variable`"),
					nbullet("Offered targer depends on where mouse is hovered/clicked"),
					bullet("You can also paste a whole case row into the 'Add Case' button"),
				},
			},
		},
		lines = {
			"1.9.9.6 Hotfix: Include talents like Disrupt Destiny in the buff picker",
			"Cleaned up a few scrollbar visibility issues",
			"Updated documentation",
		},
	}),
	Page.new({
		version = "1.9.9.4",
		date = "2026-11-10",
		title = "Equipment Icons, Variable Color Lightness, Text Chain Variable",
		features = {
			{
				name = "Scroll Wheel steps Numeric Fields",
				lines = {
					"With a numeric input focused and hovered over, scroll up/down to step the value",
					bullet("May be useful in making small adjustments to element size, or position"),
				},
			},
			{
				name = "Equipment Icon",
				lines = {
					"The two `Melee Icon` and `Ranged Icon` fields are replaced with one `Icon` with options",
					bullet("**Options**: `Melee Icon`, `Ranged Icon`, `Most Recently Equipped`"),
					bullet(
						"`Most Recently Equipped` will read the current weapon and stick if switched to blitz/pocketables"
					),
				},
			},
			{
				name = "Variable Color Lightness",
				lines = {
					"**New:** Wherever Variable Color is offered, a `Lightness` numeric appears",
					bullet("Use it to make a variable color lighter/darker without making new variables"),
				},
			},
			{
				name = "Text Chain Variable Color",
				lines = {
					"Text chains can now use Variable mode for each segment's color",
				},
			},
			{
				name = "Texture Browser",
				lines = {
					"~80 new materials available in the texture browser",
					"All found on the `Uncategorised` category",
				},
			},
		},
		bug_fixes = {
			"Fixed a crash related to not waiting for editor icons to load",
		},
		lines = {},
	}),
	Page.new({
		version = "1.9.9.2",
		date = "2026-11-09",
		title = "Auras, Material Options",
		major = true,
		features = {
			{
				name = "Aura Talents",
				lines = {
					"Every player's `talents` data source now includes auras",
					bullet("`talents.aura_1` to `aura_4`: the auras on you right now; `aura_1` is always your own"),
					nbullet("A teammate's aura fills the next slot while you are in coherency with them"),
					nbullet("On teammates, `aura_1` is their build's aura (id, name, icon)"),
					bullet("Every aura by name, e.g. `talents.veteran_increased_damage_coherency`"),
					nbullet("`is_active` = on you now; Survivalist also reads its ammo proc cooldown"),
					"Field dropdown: `Keystone`, `2nd Keystone`, `Aura` and `Coherency Aura 1-3`",
					bullet("Talents by name are grouped into **All Keystones** and **All Auras** below them"),
				},
			},
			{
				name = "Material Options",
				lines = {
					"Data source materials can now be customised from one field, instead of behaviours split across many",
					"**Choose a custom shape and color** for your `ability` and `talent` icons without any code",
					"Currently used by:",
					bullet("`Ability Icon`, `Keystone Icon`, `Aura Icon`"),
					nbullet("Options: Fill Behaviour, Shape (New), Color (New)"),
					bullet("`Blitz Icon`, `Stimm Icon`, `Pocketable Icon`"),
					nbullet("Options: Variant (Small HUD icon, or Detailed version)"),
					bullet("`Portrait`"),
					nbullet("Options: Part (Head, Frame, Head + Frame)"),
				},
			},
			{
				name = "Progress Bar Any Material Fill",
				lines = {
					"When using `Straight` progress bar `Fill Material`, the dropdown grid shows a `...` button",
					"This will open the Texture Browser, letting you pick any game material or texture for the fill",
					bullet("Also applies to `Background Material`"),
				},
			},
		},
		bug_fixes = {
			"Veteran Power Sword's `Special Charges` and `.. Max` fields now read the number of powered swings you can make until alt mode re-activation",
		},
		lines = {
			"Added a 'Clear History' button to the Events wwise logger while it is open",
			"Condition Builder: the left operand no longer offers `Static`; new rows start on `Source`",
			bullet("Existing rules with a Static left side keep working and keep the option until switched"),
		},
	}),

	Page.new({
		version = "1.9.9",
		date = "2026-11-06",
		title = "Guides, Variables Refresh, Value Previews",
		major = true,
		features = {
			{
				name = "Guides",
				lines = {
					"Block and canvas grids are gone, superseded by **Guides**",
					"**Hold Shift while dragging to snap blocks and nodes to nearby Guide(s)**",
					"In the `Blocks Panel side toolbar`, the grid icon now opens the Guides properties panel",
					bullet("Replace your current guides with a generated grid using the `Rows` and `Cols` section"),
					bullet("`Each guide on the canvas is draggable`. Click on a guide to open the Guide properties"),
				},
			},
			{
				name = "Variables Form",
				lines = {
					"**New Features**:",
					bullet("`SimpleAssets images` can be used as a variable value (cycle the ⌘ button)"),
					bullet("Copy + Paste works on `single variable rows` (Right click, or hover and CTRL+C or CTRL+V)"),
					bullet(
						"You can `copy multiple variables` at once using the dropdown picker, then `choose which to paste`"
					),
					bullet("Increased max number of variables per form to 20, and max cases per variable to 12"),
					"**UI Refresh**:",
					bullet("Similar to the condition builder, available variable slots are rendered as blank plates"),
					nbullet("Select a Type from the dropdown to add a new variable"),
					bullet("Various small UI tweaks and alignment fixes"),
				},
			},
			{
				name = "Data Value Previews",
				lines = {
					"**Code Mode**:",
					bullet("Similar to the variables form, Code mode fields show the evaluated value preview"),
					nbullet("The preview follows the field type, e.g. Color shows a disabled ARGB set"),
					"**Data Sources**:",
					bullet("Hover over a data source field, and the current value will appear in the tooltip"),
				},
			},
			{
				name = "Condition Builder",
				lines = {
					"Removed redundant source field guards when copying conditions as code",
					bullet("e.g. no more: `sources and sources.player_1 and sources.player_1.equipment`"),
					"**New:** Copy single condition as code with right-click context menu",
				},
			},
			{
				name = "Help Panel",
				lines = {
					"All help articles are complete and updated to contain latest information",
					"**New:** Links to other articles inside an article are clickable",
				},
			},
		},
		bug_fixes = {
			"Fixed `Use Compact Layout` controls wrapping values and various alignment issues",
		},
		lines = {
			"Minor performance improvements across the board",
		},
	}),
	Page.new({
		version = "1.9.8.9",
		date = "2026-11-04",
		title = "Talents + Effects Under Players",
		features = {
			{
				name = "Data Sources & Code migration",
				lines = {
					"`Effects` and `Talents` moved under the players: **Player 1** > **Effects** / **Talents**",
					bullet(
						"Teammates get **Talents** > **Keystone** / **Second Keystone** too: **Equipped?** **ID**, **Name**, **Icon**"
					),
					bullet(
						"Stacks, timers and cooldowns stay yours only: a teammate's buffs are not sent to your game"
					),
					bullet("Saved blocks are converted on load, and `effects.` / `talents.` in code keep working"),
					"`signals_player_1` is now just `signals`, old code is automatically migrated",
					bullet("`signals_player_1` keeps working, but is undocumented"),
					"The Field dropdown nests a level deeper, and a group's header sticks to the top while you scroll it",
					"**Code and blocks should automatically migrate to these changes**",
					bullet("If you experience issues, downgrade to 1.9.8.8 and report issues"),
					bullet("Backups located at: `%appdata%\\Fatshark\\Darktide\\hud_studio\\blocks\\backups`"),
					"Nested a few other data source groups that had a lot of rows for QoL:",
					bullet("Equipment, Status, State"),
				},
			},
			{
				name = "Code Editor: uv helpers",
				lines = {
					"**New**: `uv` global containing UV helpers matching the `clip` and `flip` field options",
					bullet("e.g. `clip = uv.clip_right(0.25)` or `flip = uv.flip_y()`"),
					bullet("`flip` still stacks on top of `clip`"),
				},
			},
		},
		lines = {},
	}),
	Page.new({
		version = "1.9.8.8",
		date = "2026-11-03",
		title = "Code Editor Search Panel",
		features = {
			{
				name = "Code Editor",
				lines = {
					"**New**: Search for scripts by name or contents",
					bullet("`CTRL+SHIFT+F` or click the search icon in the new sidebar to open search"),
					bullet("Search query matches contents and script names loosely, tolerating typos/approximations"),
					bullet(
						"Matched contents are highlighted, grouped if more than 1 result is found in a single script"
					),
					"Also tidied up the script list:",
					bullet("Smaller icons"),
					bullet("Each script is collapsible for easier management"),
					bullet("Added icons for workspace functions"),
					bullet("Scripts are listed in block tree order (previously reversed)"),
					"**Types** tab:",
					bullet("Types and field lists now have a home in the Types tab"),
					bullet("`BlockView` and `NodeView` show their available functions"),
					bullet("`BlockFields` lists block-level fields, for `BlockView.get_value(...)`"),
					bullet(
						"`ProgressBarFields`, `TextFields`, `RectFields` list their respective fields, for `NodeView.get_value(...)`"
					),
				},
			},
		},
		breaking_changes = {
			"BlockView: `get_folder` is now `get_group`",
			"BlockView: `get_name` is now `get_id`",
			"BlockView: Removed `get_node_count`, `get_label`",
			"NodeView: Removed `get_block`, `get_id`, `get_label`",
		},
	}),
	Page.new({
		version = "1.9.8.7",
		date = "2026-11-02",
		major = true,
		title = "Keystone Tracking",
		features = {
			{
				name = "Keystones (Thanks, LucLeto!)",
				lines = {
					"**LucLeto**'s `Perfect Keystones` sped up development MASSIVELY (parts used with permission). Thanks!",
					"New `Talents` data source: stacks, timers, cooldowns and more for all 25 keystones",
					bullet("`Keystone` reads your keystone on any class"),
					bullet("Available fields:"),
					nbullet("1st Keystone: **Equipped?** **ID**, **Name**, **Icon**"),
					nbullet("2nd Keystone: **Equipped?** **ID**, **Name**, **Icon**"),
					nbullet("Active Status: **Is Active?** **Active Seconds**, **Active Progress %**"),
					nbullet("Cooldown Status: **On Cooldown?** **Cooldown Seconds**, **Cooldown Progress %**"),
					nbullet("Stack Info: **At Max Stacks?** **Stack Count**, **Max Stacks**, **Stack Count %**"),
				},
			},
		},
		lines = {
			"Shortened field labels in code for readability, and improved keyword matching for searches",
			"Minor performance improvements across the board",
		},
		bug_fixes = {
			"Attempt to fix some rare crashes related to retained text IDs",
			"Extended z range of canvas to avoid things falling apart when you have hundreds of blocks & nodes in your canvas",
		},
	}),
	Page.new({
		version = "1.9.8.6",
		title = "Update 1.9.8.6",
		date = "2026-11-01",
		bug_fixes = {
			"Attempt to fix crashes related to UI teardown and retained text ids (e.g. Curve Your HUD)",
		},
		lines = {
			"Minor UI adjustments",
		},
	}),
	Page.new({
		version = "1.9.8.5",
		date = "2026-10-30",
		major = true,
		title = "Profiler Panel, Text Shadows, Scrolling",
		features = {
			{
				name = "Profiler",
				lines = {
					"**New**: Measure what your HUD costs in FPS, and find which `Blocks` cost the most",
					"Press `Run` in the `Profiler` panel. The editor closes for about 30 seconds while it tests",
					bullet("Your HUD turns off and on several times, so the result is a real on vs off comparison"),
					bullet("Open the editor again when notified to browse the results"),
					bullet("Results can be saved, copied, and re-opened later"),
					"Pick a category from the dropdown:",
					bullet(
						"`Overview`: the totals, such as frame cost, nodes updated, text drawn and memory allocation"
					),
					bullet("`Blocks`: cost per block, split into visibility, scripts, node bindings and draw"),
					bullet("`Bindings`: cost of every individual field that reads a source or runs code"),
					bullet("`Draw by node type`: drawing cost of rects, text and progress bars"),
					bullet("`Text`: cost per text node, and how often its text changed"),
					bullet("`Providers`: cost of reading game data, per source"),
					bullet("`Update tiers`: how many nodes update each frame, per update rate"),
					bullet("`Visit drivers`: which blocks make the HUD update, and how often"),
				},
			},
			{
				name = "Text Improvements",
				lines = {
					"Text that isn't changing is now almost free to draw",
					bullet("1000 text nodes with shadows went from 3.4 ms to 0.18 ms per frame in testing"),
					bullet("The more static text in your HUD (labels, names), the bigger the gain"),
					"**New**: `Shadow color` on Text nodes:",
					bullet("`Engine`: the game's own dark shadow, as before"),
					bullet("`Text color`: follows the text's color, with `Lightness` and `Opacity` options"),
					bullet("`Static`: one color of your choice"),
				},
			},
			{
				name = "Scrolling",
				lines = {
					"`Events` and `Variables` cards in the Properties panel now scroll line by line",
					bullet("Previously, a whole card vanished as soon as it touched the edge of the panel"),
				},
			},
			{
				name = "Documentation",
				lines = {
					"New articles:",
					bullet("FAQ - For Mod Users, FAQ - General (Both will be extended)"),
					bullet("Concepts: Blocks, Nodes, Groups, Blocks Tree, Variables"),
					bullet("Sources: Intro, Data Sources > Intro, Signals > Intro, Controls > Intro"),
					bullet("Nodes: Progress Bars, Rectangles, Text"),
					bullet("Tutorials: Stamina Bar, Player name, Melee Icon, Custom Images, Sound Replacer"),
				},
			},
		},
		lines = {
			"Added a `Single-Click Deselect` mod setting (on by default)",
			bullet("One click on empty canvas goes from a node to its block, and another clears the selection"),
			"Added a `Canvas Z Lift` mod setting (0 by default)",
			bullet("This is useful if you find that the canvas is drawing behind markers, healthbars, etc."),
			bullet("Raise this in small amounts - you want to find the smallest working number"),
			bullet("**Raising this too high will cause the canvas to draw on top of editor panels**"),
			bullet("`Requires hot-reload, or for you to re-enter a gamemode to apply`"),
		},
		bug_fixes = {
			"Added a small Z lift to canvas elements, which should make them draw over markers",
			"Fixed the `Health Damage Taken` signal only firing at 0 toughness",
			bullet("It now fires on any hit that reaches your health, including hits that spill through toughness"),
			bullet("`Corruption Taken` had the same issue, and is fixed too"),
			"An unblockable attack that goes through your block now also counts as damage taken",
		},
	}),
	Page.new({
		version = "1.9.8.4",
		date = "2026-10-29",
		features = {
			{
				name = "Textures in Material Browser",
				lines = {
					"The browser now lists all UI textures as well as materials",
					"This includes:",
					bullet("All **ability** icons"),
					bullet("All **talent** icons"),
					bullet("All **buff** icons"),
					bullet("All **emotes**"),
					bullet("All **insignias**"),
					bullet("All **portrait** frames"),
					bullet("All **achievements**"),
					bullet("... and more (less useful, but interesting) textures"),
				},
			},
			{
				name = "Rect `Code` mode takes bare texture paths",
				lines = {
					"In `Code` mode, you can assign **any valid UI texture path**, instead of only materials",
					'Example: `material = "content/ui/textures/icons/npc_portraits/mission_givers/hestia_a"`',
				},
			},
		},
		bug_fixes = {
			"Added back the Curve Your HUD compatibility patch, which was mistakenly removed",
		},
	}),
	Page.new({
		version = "1.9.8.3",
		date = "2026-10-28",
		lines = {
			"Changed the drag-clone hotkey to from `Shift + Left-click` to `CTRL + Shift + Left-click`",
			bullet(
				"This is to not clash with the existing `Shift + Left-click` hotkey which is used to drag a single grouped node"
			),
		},
		bug_fixes = {
			"Fixed SimpleAssets not being added as a dependency to exported blocks when using Export All",
		},
	}),
	Page.new({
		version = "1.9.8.2",
		title = "Material Tracking, Copy+Paste multiple Nodes",
		date = "2026-10-27",
		features = {
			{
				name = "New Data: Player > Materials",
				lines = {
					"**New**: Track the amount of `scrap`, `loot`, `diamantine` and `plasteel` collected per player in a mission",
					bullet("Amounts reset every mission start"),
				},
			},
			{
				name = "Copy, Paste & Duplicate Nodes",
				lines = {
					"`Ctrl+C` / `Ctrl+V` now copy and paste every selected Node, not just one",
					bullet("Copied groups paste as a new group"),
					"Right-click Context Menu on a multi-selection offers `Duplicate Nodes`",
				},
			},
			{
				name = "Group Actions",
				lines = {
					"`Ctrl+A` now has multiple behaviours:",
					bullet("1st press inside a Node group: Select all in group"),
					bullet("2nd press inside a Node group: Select all Nodes in Block"),
					bullet("3rd press inside a Node group: Select all Nodes in Block + all `locked` Nodes"),
					"Node Context Menu open with a new `Grouped Nodes` heading",
					bullet("`Duplicate Group` clones a whole group (every member must be selected)"),
					bullet("`Ungroup Nodes` only shows with the whole group selected"),
					bullet(
						"`Remove From Group` takes a group's first or last Node out, keeping the rest grouped (Blocks tree)"
					),
				},
			},
			{
				name = "Size Anchor",
				lines = {
					"In `Code` mode, the `Size` field can use a Size anchor to grow or shrink a node from a set corner",
				},
			},
			{
				name = "Code Editor: `node` available in Node scripts",
				lines = {
					"Node field scripts can inspect their own properties by accessing the `node` global",
					"This is equivalent to calling `local node = block.get_node_by_id(<this node's id>)`",
				},
			},
		},
		lines = {
			"Various other minor QoL fixes",
		},
		bug_fixes = {
			"Fixed `Ctrl+C` copying the selected Block / node while the cursor was over another panel",
			"Fixed `Ctrl+V` pasting into the Blocks tree from its toolbar once the tree was scrolled",
		},
	}),
	Page.new({
		version = "1.9.8.1",
		title = "Update 1.9.8.1",
		date = "2026-10-26",
		lines = {
			"Compatibility patch for Curve Your HUD",
		},
	}),
	Page.new({
		version = "1.9.8",
		title = "Update 1.9.8",
		date = "2026-10-26",
		features = {
			{
				name = "Workspace Functions",
				lines = {
					"**New**: write a function once, call it from every Block in the workspace as `workspace.<name>(...)`",
					bullet("Add one with the `+` on a workspace's heading in the Code Editor's Explorer"),
					"Turn on `Shared` and every caller gets the same result, worked out once per update instead of per Block",
					bullet("Good for a shared random pick, a cycling index, or expensive work many Blocks repeat"),
					"Duplicating, pasting, saving or exporting a Block brings the functions it calls along",
					"Full guide: **Script & Animate > Workspace Functions** in the help",
				},
			},
			{
				name = "Text Rotation",
				lines = {
					"**New:** Text nodes can be freely rotated and flipped",
					bullet("Note: Text alignment is disabled while either setting is enabled."),
				},
			},
			{
				name = "Maximum Edging",
				lines = {
					'**New** in code: a progress bar answers `get_value("fill_edge")` and `get_value("ghost_edge")`',
					bullet(
						"Two numbers: where the fill (or ghost trail) stops this update, in the same space as node offsets"
					),
					bullet("Pin a node to the edge with a `shift` of the edge minus its own offset"),
					bullet("Keep the follower **above** the bar in the Blocks tree, or it trails by an update"),
					bullet("Straight bars only for now: curved and ring answer `nil`"),
					"Straight bars: a `Ghost trail` in the **same colour** as the fill now gets the `Fill shadow` too",
					bullet("So a bar that eases empty glows along its whole length"),
				},
			},
			{
				name = "Screen Direction",
				lines = {
					'**New** in code: `block.get_value("screen_dir")` says where the Block sits on screen',
					bullet("Two numbers from `-1` to `1`: `0, 0` is the screen centre, `1, 1` the bottom-right corner"),
					bullet("Return them from a `shift` to cast a ghost or shadow away from the centre"),
					nbullet('`local x, y = block.get_value("screen_dir") return x * 12, y * 12`'),
				},
			},
		},
		bug_fixes = {
			"Fixed a crash related to insignias unloading",
			"Fixed multi-line --[[]]-- comments not having comment style in the editor",
			"Fixed a `Shift`-clicked node's corner handle selecting another node in its group when their corners line up",
			"Fixed `Thresholds` `Current` and `Max` not offering `Variable` mode",
		},
	}),
	Page.new({
		version = "1.9.7.1",
		title = "Update 1.9.7.1",
		date = "2026-10-24",
		features = {
			{
				name = "Custom Fonts",
				lines = {
					"**New**: Text `Font` has a `Custom` mode that draws your own fonts (requires **SimpleAssets**)",
					bullet("Put `.slug` font files in `mods/hud_studio/assets/fonts/` and pick one"),
					bullet("Make a `.slug` from a `.ttf` / `.otf` with the free Slug demo's `slugfont` tool"),
					nbullet("Steps are in `mods/hud_studio/assets/README.txt`"),
					bullet("Exporting a Block to a mod brings its font file along"),
				},
			},
			{
				name = "Firecode in IDE",
				lines = {
					"The IDE will use mono-spaced Firacode if SimpleAssets **2.0** is installed",
					"**Highly recommended** - this generally improves the look and feel of the editor",
				},
			},
		},
	}),
	Page.new({
		version = "1.9.7",
		title = "Update 1.9.7",
		date = "2026-10-23",
		features = {

			{
				name = "QoL",
				lines = {
					"General:",
					bullet("Press **CTRL+S** to save the currently selected `Block` or `Group`"),
					"Canvas:",
					bullet("Hold **Alt** `while dragging` a Block or node on the canvas to `move it along one axis`"),
					bullet("Hold **Ctrl** `while dragging` a Block or node on the canvas to `move it slower (3:1)`"),
					bullet("Hold **Ctrl+Shift**, `then` drag a Block or node on the canvas to `drag off a duplicate`"),
					bullet("Clicking a row in the Blocks panel now moves the Property panel off it if they overlap"),
					bullet("Clicking a Block or node on the canvas now moves the Property panel off it"),
					"Blocks Tree:",
					bullet("New **Compact Rows**: shorter rows in the Blocks panel, to fit more of the tree on screen"),
					bullet(
						"`Scroll-to-selected-row` feature now aims to keep the row in the middle of the scroll area"
					),
					"Events:",
					bullet("Opening the editor now reloads any audio file you changed under the same name"),
					bullet("Improved `Random from Folder` logic: play the same file twice, but never thrice in a row"),
					"Code Editor:",
					bullet("The Code Editor's script list now orders nodes like the Blocks tree"),
					"Blocks Library:",
					bullet(
						"Metadata and exposed variables edited in the library sync with the block/group on your canvas"
					),
					bullet("Editing a group in the Library now shows a **Requires** row for each of its blocks"),
				},
			},

			{
				name = "Follow Crosshair",
				lines = {
					"**New**: Block `Follow Motion` is now a dropdown: `Off`, `Camera Sway` or `Crosshair`",
					bullet("`Crosshair`: the Block moves with the vanilla crosshair (recoil and sway included)"),
					bullet("`Camera Sway` is the old `Follow Motion`, and Blocks that had it ticked keep it"),
				},
			},
			{
				name = "Animation Sequencing, `became_visible`, and `gamemode`",
				lines = {
					"**New** in code: `anim.play`, `anim.steps`, `anim.window` and `anim.stop` for timed sequences",
					bullet(
						"`anim.play(state, key, trigger)`: seconds since `trigger` turned on (-1 before it ever has)"
					),
					nbullet(
						"Pass a 4th argument (seconds, or a step list) to ignore re-triggers until it has finished"
					),
					bullet(
						'`anim.steps(seconds, { "pop", 0.3, "wait", 3, "fade", 0.5 })`: which step is running, and progress (0..1)'
					),
					nbullet("Steps run back to back; pass `true` as a 3rd argument to loop"),
					bullet(
						"`anim.window(seconds, start, duration, ease)`: progress (0..1) through one slice of time, for staggers"
					),
					bullet("`anim.stop(state, key)`: stops a sequence until its trigger turns on again"),
					"**New** `became_visible` global in code: true on the first run after something starts drawing",
					'**New** `gamemode` global in code: `"mission"`, `"mourningstar"` or `"meatgrinder"`',
					bullet("Represents the current gamemode"),
				},
			},
			{
				name = "Help Panel",
				lines = {
					"Code blocks in the Help panel can be clicked to copy them",
					"Full set of articles for scripting now written, with code examples:",
					bullet("Intro for scripting"),
					bullet("Block & Node Scripts"),
					bullet("Linger & Delay"),
					bullet("Fade in-out (Timing card)"),
					bullet("`anim` library intro & reference"),
					bullet("Animate Position & Scale"),
				},
			},
		},
		lines = {
			"Text chain segment colours now support **alpha (opacity)**",
		},
		bug_fixes = {
			"Signals > `ranged_attack` now fires for staff attacks & chained shots",
			"Fixed the UI flashing when a row is dragged in the Blocks Panel",
			"Fixed the `unsaved changes` indicator keeping stale state after a save",
			"Event sounds should now load packages correctly",
			"Fixed Event sounds playing at a fixed position in the world",
		},
	}),
	Page.new({
		version = "1.9.6.2",
		title = "Update 1.9.6.2",
		date = "2026-10-22",
		lines = {
			"**New:** Data Sources > Equipment > Ammo Icon (Shivs)",
			bullet("Adds icon for hud_ammo_icon, currently only used by the shivs"),
			"Copying a field bound to a Data Source also copies its code path",
			bullet("e.g. `Player 1 > equipment.ammo_icon` copies `sources.player_1.equipment.ammo_icon`"),
		},
	}),
	Page.new({
		version = "1.9.6.1",
		title = "Update 1.9.6.1",
		date = "2026-10-22",
		features = {
			{
				name = "IDE Improvements",
				lines = {
					"Autocomplete follows paths stored on `state`, not just locals",
					bullet("`state.ab = sources.player_1.ability` makes `state.ab.` suggest the ability's keys"),
					bullet("Same for `setup({ ab = sources.player_1.ability })`, in this script or a sibling's"),
					"Autocomplete suggests the keys of tables set in `setup` or on `state`",
					bullet("`setup({ a = { foo = 1 } })` makes `state.a.` suggest `foo`; nested tables too"),
					"New `str` global in code: string helpers like `str.rich_text`, `str.format_number`, `str.format_timer`",
					bullet('e.g. `str.rich_text("0", { color = { 255, 35, 151, 159 } })` for a coloured zero'),
				},
			},
			{
				name = "Action Keybinds",
				lines = {
					"New `Keybind` field on every Controls > Action (e.g. `actions.ability.keybind`)",
					bullet(
						"Shows the bound key like the vanilla equipment slots: `1`, `SPACE`, or a mouse / gamepad glyph"
					),
					bullet("Follows your rebinds and switches to gamepad glyphs while a pad is in use"),
				},
			},
			{
				name = "Copy / Paste Blocks and Nodes",
				lines = {
					"**New**: `Ctrl+C` copies the selected Node, or the selected Block; `Ctrl+V` pastes it at the cursor",
					bullet("`Canvas`: Pastes centred on the cursor; a Node goes into the selected Block"),
					nbullet("With no Block selected, a new Block is made around the Node (one undo step)"),
					bullet("`Blocks panel`: Pastes between the rows under the cursor"),
					nbullet("A Node over a Block row goes to its top; over `Deleted Nodes`, to its bottom"),
					nbullet("A Block over another Block's Nodes goes above that Block"),
					nbullet(
						"Over a Group goes into it; over the blank row at the bottom goes to the bottom; the Trash takes it at its bottom"
					),
					bullet("Over a property field, `Ctrl+C` / `Ctrl+V` still copy and paste that field"),
				},
			},
			{
				name = "Group Variables",
				lines = {
					"**New**: Groups have Variables, shared by every Block in the Group (Group `Properties` tab)",
					bullet("Fixed values only for now"),
					bullet("Pick them as `[G]` in Variable dropdowns, or read `group_vars.<id>` in code"),
					bullet("`Modders`: exposed Group variables can be set by users on your mod's Group"),
					"A Block moved out of its Group falls back to its own values for those fields",
				},
			},
			{
				name = "Rect Size: Screen",
				lines = {
					"**New**: A Rect's `Size` has a `Screen` mode: it fills the whole screen",
					bullet("It ignores Position, Block and HUD scale; it can't be picked or dragged on the canvas"),
				},
			},
		},
		lines = {
			"`Tab` in the editor swaps between the selected Node and its Block",
			bullet("From the Block, `Tab` goes back to the Node you last selected in it"),
			"The Tactical Overlay no longer opens while the editor is open",
			"Right-click menu has a Z-order strip: `Send to Back`, `Send Backward`, `Bring Forward`, `Bring to Front`",
			"`Edit Block Script` on a Node's right-click menu in the Blocks panel",
			"Block `Opacity` can read a number Variable",
			"A Block whose Nodes are all locked is treated as locked on the canvas",
		},
		bug_fixes = {
			"Fixed `Ctrl+V` on a colour field ignoring text copied from outside the game, e.g. `{ 255, 158, 43, 245 }`",
			bullet("Once a field had been copied in game, it kept pasting that field instead"),
			"Fixed Material variables showing nothing when reading `Portrait`, `Portrait (No Frame)`, `Insignia` or `Portrait Frame`",
			"Fixed blocks named `index` or `canvas` overwriting HUD Studio's own save files (your block list / canvas settings)",
			bullet(
				"Such blocks are now saved as `index_2`, `canvas_2`; library saves and mod exports with those names are refused"
			),
			"Fixed Code text segments with rich text (colours, sizes) breaking once their tags ran past 50 characters",
			bullet("The 50 character cap now counts only the characters you see, not the tags"),
			"Fixed an image file overwritten under the same name still showing its old contents",
			bullet("Changed files are picked up when the editor opens"),
			"Fixed short straight progress bar fills drawing a broken glow (it now fades in)",
			"Fix attempted for typing slowing down in long text and code fields",
			"Fixed looping sounds that end on a `finish_` event not being marked as loops or stopped by Test",
		},
	}),
	Page.new({
		version = "1.9.6",
		title = "HUD Motion (Follow Camera, Follow Motion)",
		date = "2026-10-19",
		features = {
			{
				name = "Block Position Motion",
				lines = {
					"**New**: In the `Block properties`, you can make Blocks follow **camera movements** and **motion**",
					bullet("`Motion`: Recoil, melee swings, reloading, sprinting, jumping ..."),
					nbullet("**NOTE: This scales off your vanilla `Camera Sway Intensity` setting**"),
					nbullet("If Camera Sway Intensity is at 0, this effect does nothing"),
					bullet("`Camera`: The Block trails behind your camera movements"),
					nbullet("This can be configured with `delay` speed and `strength`"),
					bullet(
						"`Modders`: These settings are `always` configurable on mod Blocks by users - you supply defaults."
					),
				},
			},
		},
	}),
	Page.new({
		version = "1.9.5.5",
		title = "Ghost Bars, Default Workspaces, Help Docs, QoL",
		date = "2026-10-18",
		features = {
			{
				name = "Progress Bar Ghost Bars",
				lines = {
					"**New**: Progress bars can have a delayed `ghost` bar that follows its fill as it decreases",
					bullet("`Ghost Trail (Color)`: The color of the ghost trail"),
					bullet("`Ghost Speed`: How quickly the ghost trail drains"),
					bullet("`Ghost Delay`: How long the ghost trail will wait until draining"),
					"Supports `all 3` progress bar shapes",
				},
			},
			{
				name = "Progress Bar Background Material/Image",
				lines = {
					"**New**: Set a `background material/SimpleAssets image`; same as the fill",
				},
			},
			{
				name = "Block Library Default Workspace",
				lines = {
					"**New**: Workspaces have a **"
						.. icons.star
						.. "** icon; clicking it sets it as your `default Workspace`",
					"Any `new` blocks you create will be `assigned that Workspace by default`",
				},
			},
			{
				name = "IDE Improvements",
				lines = {
					"Autocomplete knows the name of the `return value` (current, max, color, etc.) and suggests it in scripts",
					"Autocomplete no longer disappears when a complete match is written",
				},
			},
			{
				name = "Help Panel: Sources Reference",
				lines = {
					"Help panel lists source (Data Source, Signal, Control) articles",
					bullet("Work in progress: examples, long descriptions"),
				},
			},
		},
		lines = {
			"Cleaned up straight progress bar fill fields by collapsing two rows into an Image and Static mode",
			"Removed 'External HUDs run unverified code...' disclaimer from mods in Block Library",
			"Duplicating a mod block `replaces` it with your editable copy (the original goes to the trash, one undo step)",
			"Groups can be `duplicated` (right-click or Ctrl+D); duplicating a mod's group (or any block in it) replaces the whole group with an editable copy",
		},
		bug_fixes = {},
	}),
	Page.new({
		version = "1.9.5.4",
		title = "Block Library Re-ordering, Dropdown fuzzy searching",
		date = "2026-10-17",
		features = {
			{
				name = "Block Library Re-ordering",
				lines = {
					"New: `Organise` button toggles drag-to-reorder for blocks in workspaces",
				},
			},
			{
				name = "Dropdown fuzzy search",
				lines = {
					"New: Better search result grouping & fuzzy search",
					"      L  e.g. typing `eqipmint` will show results for `Equipment` (Ogryn fingers friendly)",
				},
			},
			{
				name = "Equipment > Reload Progress % (Full Mag)",
				lines = {
					"Percentage progress % to total reload completion for single-round loading weapons like shotguns",
				},
			},
			{
				name = "Variables can use Data Sources",
				lines = {
					"The small icon next to the value in Variables are now a 3-way toggle between Variable Above, Data Source, and Value",
				},
			},
		},
		lines = {
			"New: `unit_from_player_slot(0..4)` global function for grabbing the unit of player by HUD Studio player slot",
		},
		bug_fixes = {
			"Fixed issue where a node using variables couldn't be dragged into a block which already contained the correct variables (e.g. by copying and pasting)",
		},
	}),
	Page.new({
		version = "1.9.5.2",
		title = "Event Action Looping & Delays",
		date = "2026-10-17",
		features = {
			{
				name = "Event Action Looping & Delays",
				lines = {
					"New: Event actions can be configured to loop in `Gapless`, `Retrigger` and `Custom` modes",
					"      L  `Gapless`: Re-fires the audio in its full **as fast as possible**",
					"                  L  **Drawback**: can clip the start or ends of sounds, as timings are an estimation",
					"                  L  `Good for`: smoother sounds with conditions that don't refire the event very often",
					"      L  `Retrigger`: Re-fires the audio in its full, **waiting for the previous turn to finish** before refiring",
					"                  L  **Drawback**: can leave a tiny, but audible gap between re-fires, as timings are an estimation",
					"                  L  `Good for`: sharper sounds with conditions that can fire frequently, like gunshots",
					"      L  `Custom`: Define a `Delay`, `Repeat Every` (how fast to refire) and `Fade Out`",
					"                  L  Good for: custom timing chains, and adding smooth fade-outs",
				},
			},
			{
				name = "Block Library",
				lines = {
					"The `Preview As User` mode is gone; instead you can switch between your workspace and its mod using a new button",
					"Your workspace's mod is now always visible in the sidebar",
				},
			},
		},
	}),
	Page.new({
		version = "1.9.5.1",
		title = "Block Library Previews + Keep Mods Updated",
		date = "2026-10-16",
		features = {
			{
				name = "Library Previews [Requires SimpleAssets 2.0]",
				lines = {
					"New: **Create preview images** for your (or your mod's) HUD elements",
					"The library now has a `Grid` view, making it easy to see what each element looks like in mods or your own workspace",
					"To `create a preview`, head to the `Library` and click the `Edit` button - **the control is in the form**",
					"      L  Requires SimpleAssets 2.0 or greater. Files are stored as `.dds`",
				},
			},

			{
				name = "Keep Mods Updated",
				lines = {
					"New: On by default, mods in the Library now have a `Keep Updated` checkbox",
					"When you launch the game, all blocks will be updated, retaining your placement/scale",
				},
			},
			{
				name = "For Modders: Versions are Automated",
				lines = {
					"When you export blocks that have had content changes, the Version field is bumped for you",
					"This means you don't need to do this manual step anymore to offer updates to users",
				},
			},
		},
		lines = {
			"Added `Matches` to Condition Builder for Lua Pattern matching support",
			"      L  Lua Patterns have no OR natively, so the CB will split patterns by `|`",
		},
	}),
	Page.new({
		version = "1.9.4.1",
		title = "Update 1.9.4.1",
		date = "2026-10-15",
		bug_fixes = {
			"Opened dropdowns with search fields no longer softlock you if a mission prompt appears while they are open",
			"Fixed issue with blocks becoming briefly visible when fade is defined & the block should be hidden, causing node scripts to evaluate when they shouldn't",
		},
		features = {
			{
				name = "User-editable Variables",
				lines = {
					"The variable form now has a dropdown for selecting user-editable variables",
					"These are Static only, and allow users to tweak your block without having to duplicate it",
					"Events can now use Variable mode for their Volume field",
				},
			},
			{
				name = "X-ray mode",
				lines = {
					"Hold `X` to dim all the panels without needing to close the editor",
					"The panels become click-through, meaning you can edit the canvas freely while `holding X`",
				},
			},
			{
				name = "Code Editor",
				lines = {
					"`CTRL+/` will comment/uncomment a selection range",
				},
			},
		},
	}),
	Page.new({
		version = "1.9.4",
		title = "Block Sharing, \nIDE Upgrade, Multi-Select Actions",
		date = "2026-10-14",
		major = true,
		bug_fixes = {
			"Fixed a crash related to deleting variables",
		},
		lines = {
			"Added indicator to Blocks panel & Save icon when a Block/Group is in your workspace, but contain unsaved changes",
			"      L Also added as a chip for rows inside the Block Library",
		},
		features = {
			{
				name = " Block Sharing",
				lines = {
					"**Share your HUD as a single file** using the `Import/Export` feature",
					"In the Blocks panel side-toolbar, there is a new `` button which opens the form",
					"**Exporting**:",
					"      L  Select your blocks/groups, then press `Export`",
					"      L  Everything, including audio or images, will export as a single `.hsx` file",
					"**Importing**:",
					"      L  Click the `Open Import Folder` button, then drop the `.hsx` file inside",
					"      L  Click the `Import` button",
					"      L  Successfully imported hsx files are deleted from the import folder",
					"Note: Opening the folders from in-game may not work 100% on Proton",
				},
			},
			{
				name = "IDE Upgrade",
				lines = {
					"**Auto-completion** for all types, snippets, local variables, sources, and even block state keys inside nodes",
					"**Parameter Hints** for functions, showing what types each parameter should be and their names",
					"Editable area is now scrollable",
					"Fully annotated standard libraries `string`, `table`, and `math`",
					"`setup` is a new global function that will run once per script, initialising `state`",
					"Visual refresh, and a huge amount of feel improvements while typing",
				},
			},
			{
				name = "Multi-Select Actions",
				lines = {
					"With multiple blocks/nodes/groups selected:",
					"      L  pressing `DEL` will delete all of them",
					"      L  the context menu will list actions that affect the selection range, e.g. visibility, restore, trash/delete",
				},
			},
		},
	}),
	Page.new({
		version = "1.9.3",
		title = "Variables!",
		date = "2026-10-12",
		major = true,
		features = {
			{
				name = "Block Variables",
				lines = {
					"New: a block's `Variables` tab holds named values its fields read in `Variable` mode, and code as `vars.[id]`",
					"      L  Use for: one accent colour across many nodes, named conditions, a state colour picked by `Cases`",
					"      L  `Fixed`, `Code` or `Cases` (the first true case wins); Number, Text, Boolean, Colour, Material",
					"      L  Up to 12 per block and 8 cases each; a variable reads only those above it, and stays in its block",
					"**IMPORTANT**: Nodes reading a block's variables cannot leave that block until the variable fields are reset",
				},
			},
			{
				name = "Code Editor QoL changes",
				lines = {
					"New: `CTRL+S` compiles the script and keeps the caret where it was",
					"New: suggestions while typing: `Up` / `Down` pick one, `TAB` fills it in, `ESC` closes the list",
					"      L  Snippets: `forpairs`, `foripairs`, `fori`, `while`, `if`, `function`, `elseif`, `then`",
					"New: tabs along the bottom: `Problems` lists every broken script, with `Documentation`, `Hotkeys` and `Reset Changes` beside it",
					"      L  The documentation stays where you drilled to, between scripts and sessions",
					"New: inside a function call, a hint shows its parameters and which one the caret is on",
					"`Triple-clicking` a line will select that entire line",
					"`CTRL+X` on a line with no selection will cut that line",
					"`CTRL+C` on a line with no selection will select and copy that line",
					"`CTRL+G` on a selection will duplicate it",
					"`Auto-completion`: Pressing `enter` after typing **'then'** will auto-complete with a matching newline and `end`",
					"When an entire single line is selected, TAB will indent that line instead of replacing it with an indent",
					"`TAB` while next to a closing brace `)` or `}` or string quote `'` or `\"` will walk the caret past it instead of indenting",
					"Fixed issue with pasting in code from outside the IDE flattening the indent level",
				},
			},
			{
				name = "Events",
				lines = {
					"New: `Delay` on each action, counted from the trigger",
					"New: `Repeat Every` on each action, for the `Is True` edge and for a `Game Sound` that has a stop sound",
					"      L  Mute a looping gun sound and repeat your own shot at its rate, until the loop's stop sound plays",
					"New: `...until` on a `Game Sound` trigger names its stop sound, when the name cannot be worked out",
					"Changed: with the `Is True` edge, a `Game Sound` or random-file action now runs once as the trigger turns true",
				},
			},
			{
				name = "Text Chain Editor",
				lines = {
					"New: `Thresholds` as a segment's `Color` mode, so one segment can change colour by a value",
					"      L  Alpha (opacity) is not and cannot be supported",
				},
			},
			{
				name = "Events",
				lines = {
					"The `wwise logger` now attempts to prevent infinite loop sounds from playing indefinitely",
					"      L  All wwise events with a matching `stop` event are fired to stop sounds after playing for 1 sec",
					"Potentially looping sounds are grouped together, and labelled with a `[LOOP?]` and `[LOOP END?]` chip",
				},
			},
		},
		bug_fixes = {
			"Arrow key nudges are now undo-able with CTRL+Z",
			"Progress bars have a defined size on creation",
		},
	}),

	Page.new({
		version = "1.9.2.1",
		title = "Vanilla Team Panels, Mini Icons, More Materials",
		date = "2026-10-11",
		features = {
			{
				name = "HUD Studio Blocks",
				lines = {
					"New: `Vanilla Player 2..4 Panel`, a 1:1 copy of the vanilla teammate panel",
					"New: `Vanilla Player 1 Panel`, a 1:1 copy of your own vanilla panel",
					"Both are in the Block Library under `HUD Studio`",
				},
			},
			{
				name = "Data Sources: Small Icons and Colors",
				lines = {
					"New: `Blitz` > `Icon (Small)`, the mini blitz icon (dynamic) of the vanilla team panels",
					"New: `Blitz` > `Color` and `Equipment` > `Ammo Color`, the tints vanilla gives its mini icons",
					"      L  By charges / total rounds left; grey for a weapon that uses no ammo",
					"New: `Status` > `Toughness Color`, vanilla blue or gold while golden toughness is active",
				},
			},
			{
				name = "Material Browser",
				lines = {
					"New materials added: team panel frames and fills, icons, backgrounds and more",
					"The character screen frames are sorted into their class frame categories",
					"The rest sit in the new `Uncategorised` category",
				},
			},
			{
				name = "Progress Bar Fill Materials (Straight)",
				lines = {
					"5 new fill materials for Straight orientation bars",
				},
			},
		},
	}),

	Page.new({
		version = "1.9.2",
		title = "Node & Block Locking, Range Selection, Player Queries",
		date = "2026-10-11",
		features = {
			{
				name = "Locking Nodes and Blocks",
				lines = {
					"New: lock a node or a block so the canvas no longer picks it",
					"      L  Clicks, box select and `Ctrl+A` pass over it",
					"      L  It still moves with its group and its block",
					"Select it from its row in the Blocks panel to edit or move it",
					"`Ctrl+L` or right-click > `Lock` locks the selection, and unlocks it once all of it is locked",
					"A locked row shows a padlock: click it to unlock",
					"`Ctrl+G` groups the selected nodes, and ungroups a group",
					"An exported block ships unlocked; its nodes keep their locks",
				},
			},
			{
				name = "Range Select",
				lines = {
					"`Shift+click` a row in the Blocks panel to select everything from the selection to it",
					"      L  Node to node inside a block, block to block inside a group, or group to group",
				},
			},
			{
				name = "Editor Hotkeys",
				lines = {
					"Other mods' keybinds no longer fire while the editor is open",
					"      L  The editor's own open / close keybind still works",
					"An editor shortcut now wins over the open / close keybind",
					"      L  With the editor on `G`, `Ctrl+G` groups and no longer closes it",
				},
			},
			{
				name = "Player Queries (Code)",
				lines = {
					"New global `count_players(path, operator, value)`: how many players pass a test on one field",
					'      L  `count_players("state.alive")`',
					'      L  `count_players("status.health", "<", 0.5)`',
					"New global `query_player(slot, path, operator, value)`: whether one player passes it",
					'      L  `query_player(2, "state.alive")`',
					"      L  `slot` is 1 to 4, or 0 for the player you are spectating",
					"`operator` is one of `true` `false` `==` `<` `<=` `>` `>=` `between`, as in the Condition Builder",
					"      L  Leave it out to test that the field is true",
					'      L  `between` takes two values: `count_players("status.health", "between", 0.2, 0.5)`',
					"An empty player slot is never counted",
				},
			},
		},
	}),

	Page.new({
		version = "1.9.1",
		title = "Update 1.9.1",
		date = "2026-10-10",
		bug_fixes = {
			"Color Picker now flips to sit on top of a control if there's no space below it",
			"`Profile > Account Name` now removes the account number for console players",
			"A copied Data Source now pastes onto a field of another type that can read it (a Progress Bar's Current onto a Text)",
			"Thresholds copied between a Progress Bar and another node now keep their Current / Max",
		},
		features = {
			{
				name = "Progress Bar Segment Colors (Code)",
				lines = {
					"A progress bar's `Color` in `Code` mode can return a list of colors: `return { red, red, green }`",
					"      L  Each segment takes its own, in the order the bar fills",
					"      L  A `Center` bar counts both halves outward from the middle",
					"      L  A segment the list has no color for keeps the bar's fixed color",
					"Returning one color works as before",
				},
			},
			{
				name = "Progress Bar Fill Shadow (Straight)",
				lines = {
					"New: Straight orientation bars can apply a fill shadow",
					"This creates a nice drop-shadow effect around the filled portion of the bar",
				},
			},
			{
				name = "Data Sources [Profile]:",
				lines = {
					"New: `Platform Icon` returns a glyph for the player's platform (Steam, Xbox)",
				},
			},

			{
				name = "Help Panel Scaffolding + Search",
				lines = {
					"The Help panel has a search box above its article list",
					"      L  Titles and headings match loosely: `thrdes` finds `Threshold Designer`",
					"      L  Article text matches on whole words typed, three letters or more",
					"Pick a result to open its article at the part that matched",
				},
			},
			{
				name = "Panels Stay Open",
				lines = {
					"Panels left open when the editor closes are open again when it returns",
					"      L  The Texture Browser still closes",
					"Turn it off with `Keep Panels Open` in the mod's settings",
				},
			},
			{
				name = "Block Library: Edit More",
				lines = {
					"A mod workspace's entry can be edited in full from the library's `Edit` form",
					"      L  `Version`, `Dependencies` and `Screen Anchor`, as on the Export tab",
					"      L  `Read from`, `Offer` and `Code`: which player the block reads, who it can be re-pointed at, and which code follows",
					"`Edit` and `Delete` sit on the title's row",
					"New Property panel side toolbar button: opens the block's library entry on its edit form",
				},
			},
			{
				name = "Quiet Saves",
				lines = {
					"Untick `Open Library On Save` in the mod's settings to save without the Block Library opening",
				},
			},
		},
	}),
	Page.new({
		version = "1.9",
		title = "HUGE Update (Read Details)",
		date = "2026-10-08",
		major = true,
		features = {
			{
				name = "Node Grouping",
				lines = {
					"Nodes can be grouped to lock them, allowing you to resize and move them together",
					"      L  NOTE: Nodes can only be grouped if they are next to each other in the blocks tree",
					"To group, select multiple nodes, right click, and press `Group Nodes`",
					"Hold `Shift` to move a single node on the canvas, or hold + left-click to select and alter a single node in a group",
					"Nodes can be dragged into a group in the blocks tree. To drag a node out of a group, hold `Shift` and drag it out of the group",
				},
			},
			{
				name = "Folders Are Now Groups",
				lines = {
					"Folders in the Blocks panel are now called **Groups**, with a new icon",
					"      L  Nothing else changed: your folders, their blocks and their eyes carry over as they were",
					"A group's row shows a `collapse` arrow before its icon",
					'In code, `get_folder()` and `get_value("folder")` keep their names',
				},
			},
			{
				name = "Mods Can Ship Groups",
				lines = {
					"A mod can now share a whole **group** as one Block Library entry",
					"      L  Adding it makes one group on your canvas, with every block in it",
					"The blocks of a mod's group stay in it: they can't be dragged out, restacked or deleted one by one",
					"      L  Hide the ones you don't want with the `eye`; deleting the group deletes all of it",
					"      L  Each block's position, zoom and eye are still yours",
					"`Update` brings the whole group to the author's version, and `Undo` takes it back in one step",
					"Authors: a group's form has `Save To`, `Summary`, `Tags`, `Version` and `Export`",
				},
			},
			{
				name = "Workspaces",
				lines = {
					"The Block Library's `Saved` category is now **My workspace**",
					"A **mod workspace** holds the blocks of one mod you export to",
					"      L  `+ New` makes one: a new mod, or one for a mod you already have",
					"      L  A new mod is written for you, registration included",
					"`Save To` on a block or group picks its workspace; `Export` pushes it into the mod",
					"      L  The mod's registration list is generated: no paths to type",
					"A workspace's card shows what is still to export, and what was edited since its last save",
					"      L  `Export All`, `Manage` (registration snippet, Nexus instructions, bring in, remove), preview as a user",
				},
			},
			{
				name = "Data Sources: Profile",
				lines = {
					"`Profile` > `Title`: the character title a player has equipped",
					"`Profile` > `Title Color`: the title's rarity color",
					"`Profile` > `Location (Gamemode)`: where a player is, as the game names it",
					"      L  A party member who is elsewhere reports their own location",
					"`Profile` > `Account Name`: a player's account name on their device",
				},
			},
			{
				name = "Data Sources: Effects",
				lines = {
					"What is temporarily true of you, whichever talent, blessing or hazard caused it (reads from you, only)",
					"      L  `Survival`: Unkillable, Invulnerable, Death Save Ready",
					"      L  `Immunity`: Stun, Slowdown, Suppression, Uninterruptible",
					"      L  `Stealth`: Invisible",
					"      L  `Affliction`: Burning, In Toxic Gas, Puked On, Toughness Regen Blocked",
					"      L  `Offence`: Guaranteed Crit (any / melee / ranged), Free Ammo",
				},
			},
			{
				name = "Blocks Panel Side Toolbar",
				lines = {
					"A pull-tab beside the Blocks panel's top toolbar unfolds a **side toolbar**",
					"      L  `Code Editor`, `Toggle Vanilla Elements`, `Canvas Grid` and `Show IDs` moved onto it",
					"The Property panel has one off its title bar, holding what used to sit on the bar",
					"      L  `Grid`, `Save to Library` and `Edit Script`",
					"      L  Groups only have `Save to Library`",
					"Both hang off the right edge, and switch to the left when the right would leave the screen",
					"Each remembers being open; the Blocks panel's unfolds by itself when a script is broken",
				},
			},
			{
				name = "Clean Up Inactive Bindings",
				lines = {
					"Block > `Tools` > `Mass Update` has a **Clean Up** button: wipes every binding kept behind a field's current mode",
					"Block > `Export` has a `Wipe Inactive Bindings` checkbox: the mod's file ships without them, your block keeps them",
				},
			},
			{
				name = "Help Panel",
				lines = {
					"Tutorials on how to use the mod will go into a `Help Panel`, accessed from the blocks toolbar",
					"Currently a stub - will flesh it out with content in future updates",
				},
			},
			{
				name = "Orphans in your trash",
				lines = {
					"Clearing your trash & renaming now deletes files instead of making them orphans",
				},
			},
			{
				name = "Details QoL",
				lines = {
					"Blocks now have a `Library Name` which is separate from the name in your blocks tree",
					"Added a multiline prose editor for block details, with a glyph picker for adding cool skull icons to your descriptions",
				},
			},
		},
	}),
	Page.new({
		version = "1.8.9",
		title = "Stimm + Pocketable IDs",
		date = "2026-10-07",
		features = {
			{
				name = "New Data Source Fields",
				lines = {
					"`Stimms` > `ID`: which stimm is carried (e.g. `syringe_power_boost_pocketable`)",
					"`Stimms` > `Active ID`: which stimm is currently injected (local player only)",
					"`Pocketables` > `ID`: which crate, stimm, Scripture or Grimoire is carried (e.g. `ammo_cache_pocketable`)",
					"All three have their own list in the `Condition Builder Dictionary`: `Stimms` and `Pocketables`",
					"`State` > `Invisible?`: whether a player is in stealth (works for teammates)",
				},
			},
		},
	}),
	Page.new({
		version = "1.8.8",
		title = "Text Chain Editor + Glyph Picker",
		date = "2026-10-07",
		features = {
			{
				name = "Text Chain Editor",
				lines = {
					"Text chains are now edited in their own panel: the `Text Chain Editor`",
					"      L  Open it from a `Chain` text node's `Value` rows in the Property panel",
					"A **live preview** shows every segment. Click one to edit it, `+` to add another",
					"      L  A segment's number chip turns orange while it is hidden",
					"New options, **per segment**:",
					"      L  `Prefix`, `Suffix` and `Separator`",
					"      L  `Color`: the node's color, or a custom one",
					"      L  `Size %`: relative to the node's text size",
					"      L  `Visible if`: always, or bound to a source, condition or code",
					"      L  `Hide when zero`",
					"Segments can be re-ordered with the `<` and `>` buttons",
				},
			},
			{
				name = "Glyph Picker",
				lines = {
					"A **skull button** appears on a text field while it is focused. It opens the glyph picker",
					"      L  Browse the game's icon glyphs by category, or search by name",
					"      L  Left-click a glyph to insert it, right-click to copy it to the clipboard",
				},
			},
			{
				name = "Gizmos",
				lines = {
					"Hold `SHIFT` while dragging a **resize handle** to grow the node from its **opposite edge**",
					"      L  The key is set by the new mod option `Gizmo Resize: Grow Opposite Key`",
					"      L  On `Auto` it is the first of `SHIFT`, `CTRL`, `ALT` not set to `Grow From Centre`",
					"      L  That key no longer slows a resize handle",
					"A resize handle's slow-down is now a single stage (**6x**) (previously 3x per key held)",
				},
			},
			{
				name = "Condition Builder Dictionary",
				lines = {
					"A **Search button** appears on `Static` value text fields. It opens a searchable list of the game's internal IDs",
					"      L  Classes, abilities, blitzes, ability groups, weapons and carried devices",
					"      L  Search by the readable name or by the ID itself. Click a row to fill in its ID",
					"The list is filtered to what is being compared e.g. a condition checking `melee IDs` will **only** list melee IDs in the dictionary",
					"      L  A row that names no ID field lists everything, grouped by type",
					"`Currently Equipped` at the top lists the IDs that player holds right now",
					"Also increased the max number of conditions to 16",
				},
			},
			{
				name = "Condition Builder",
				lines = {
					"Open condition rows take up less vertical space",
					"      L  The trigger button is replaced by the mode dropdown and a **check button**",
					"      L  Click the check to collapse the row again",
				},
			},
			{
				name = "Text Fields",
				lines = {
					"Length-limited fields show their limit beside the label, e.g. `[Max 48]`",
					"      L  A full field takes no more typing, and a paste is cut to fit",
					"A placeholder too long for its field is cut short with `...`",
				},
			},
		},
	}),
	Page.new({
		version = "1.8.7",
		title = "Threshold Designer + Player 2-4 Fields",
		date = "2026-10-07",
		features = {
			{
				name = "Threshold Designer",
				lines = {
					"Reworked into three sections: `Threshold Mode`, `Values` and `Designer`",
					"New **Behaviour** setting for color thresholds [Default: `Step`]",
					"      L  `Step` snaps, `Gradient` blends between bands by value, `Smooth` snaps with a short fade",
					"      L  Opacity thresholds have no Behaviour: their fades are set by `Timing`, as before",
					"      L  **Note:** `Smooth` mode will set the node's rate to `Animation` (The higher tier)",
					"One color row and an always-open color picker",
					"      L  Click a band's swatch, or its segment on the bands bar, to edit it",
					"      L  The trash icon deletes the selected band. Clearing a band's number removes only that band",
					"**Preview** sweeps a value through your bands, so you can see the result without waiting for it in game",
					"The bands bar gives every band the same width and prints its number",
					"      L  Opacity thresholds get a bar and per-band swatches too",
					"Progress Bars: `Values` has a `Node` / `Custom` dropdown in the `Values` heading, replacing the old switch",
				},
			},
			{
				name = "Color Picker / ARGB",
				lines = {
					"Increased fidelity of the color picker (more cells, smoother color banding)",
					"Slightly tweaked ARGB input color swatches",
				},
			},
			{
				name = "Player 2-4 Data Sources",
				lines = {
					"Fields the game only reports for the **local player** are no longer listed under `Player 2`, `Player 3` and `Player 4`",
					"      L  E.g. Ability / Blitz active time, Crit Chance, Peril Quell Lockout, Reviving, Crouching, Spectating",
					"      L  They never updated for teammates. HUDs which already use them keep working as before",
				},
			},
		},
	}),
	Page.new({
		version = "1.8.6.1",
		title = "Blitz Talents + Color Control + UX Improvements",
		date = "2026-10-06",
		features = {
			{
				name = "Blitz Refill Talents",
				lines = {
					"Talents which **refill blitzes** now interact with `Seconds until Blitz` and `Progress % to Blitz Charge` fields",
					"      L  E.g. Demolition Stockpile for Veteran",
				},
			},
			{
				name = "CTRL+C and CTRL+V to copy/paste",
				lines = {
					"When **hovering** over controls you can CTRL+C to copy, and CTRL+V to paste",
					"      L  Only compatible rows can be copied; you can't paste `Size` into `Position`",
				},
			},
			{
				name = "Scroll to navigate layers on canvas",
				lines = {
					"When **hovering** over overlapping `Blocks` or `Nodes` on the canvas, scroll to change the target",
					"      L  E.g. 3 overlapping Rects. Hover targets the top one. Scroll `up` to target the 2nd Rect",
				},
			},
			{
				name = "Color Control",
				lines = {
					"Now a 4 channel input",
					"      L  The **Copy and Paste** prompt is gone, but you can CTRL+C and CTRL+V to copy/paste on hovering",
				},
			},
		},
	}),
	Page.new({
		version = "1.8.6",
		title = "Gizmos + Progress Bar Images",
		date = "2026-10-06",
		features = {
			{
				name = "Gizmos",
				lines = {
					"The selected block or node now grows **axis handles**: red for `X`, green for `Y`",
					"      L  **Move arrows** (top-left): drag one to move along that axis only",
					"      L  **Resize handles** (bottom-right, nodes only): drag one to resize that axis only",
					"Hold `CTRL`, `SHIFT` or `ALT` while dragging a handle to **slow it down**, for pixel-precise changes",
					"      L  Each key held slows it further",
					"      L  On a resize handle, the key set to `Grow From Centre` grows from the centre instead",
				},
			},
			{
				name = "Progress Bar Images",
				lines = {
					"A `straight` progress bar's fill can now be one of your own **image files**, via SimpleAssets",
					"      L  Pick it in the row under the `Fill Material` grid",
					"      L  `Fit`, `Flip` and the fill colour all apply to it",
					"`Fill Material` can also be set from code, e.g. `simple_asset(...)` or `simple_asset_gif(...)`",
				},
			},
			{
				name = "Keybinds",
				lines = {
					"`CTRL`+`D` duplicates the selected block or node",
				},
			},
		},
	}),
	Page.new({
		version = "1.8.5",
		title = "More Signals",
		date = "2026-10-06",
		features = {
			{
				name = "Signals",
				lines = {
					"Number of available `Signals` up to **45**. A signal is true **once**, each time the thing happens",
					"      L  Use them in the `Condition Builder`, in `Events`, or anywhere a field binds",
					"      L  Add `Linger` to keep whatever a signal shows on screen for longer",
					"      L  `Player 1` (you) only, for now",
					"**Attack**: what you did, hit or miss",
					"      L  `Ranged Attack`, `Melee Attack`, `Heavy Attack`, `Push`, `Weapon Special`",
					"      L  `Reload Started`, `Reload Finished`, `Single Round Loaded`",
					"      L  `Peril Vented`, `Overheat Vented`",
					"**Hit**: what your attacks did",
					"      L  `Damaged Enemy`, `Melee Hit`, `Ranged Hit`, `Weakspot Hit`, `Critical Hit`",
					"      L  `Armour Blocked Hit`, `Special Hit`, `DoT Hit`, `Explosion Hit`, `Companion Hit`",
					"**Kill**",
					"      L  `Kill` (by any means), `Melee Kill`, `Ranged Kill`, `Weakspot Kill`",
					"      L  `Elite Kill`, `Special Kill`, `Monster Kill`",
					"**Damage Taken**: by what it hit, and by what caused it",
					"      L  `Damage Taken`, `Health Damage Taken`, `Toughness Damage Taken`",
					"      L  `Toughness Broken`, `Corruption Taken`",
					"      L  `Melee`, `Ranged`, `DoT` and `Explosion Damage Taken`",
					"**Defence**",
					"      L  `Blocked Hit`, `Dodged Melee Attack`",
					"**Ability**",
					"      L  `Ability Used`, `Blitz Used`",
					"**Status**",
					"      L  `Downed`, `Died`, `Disabled`, `Revived`, `Rescued`, `Freed`",
				},
			},
			{
				name = "Good to Know",
				lines = {
					"Two signals in one condition mean **both in the same update**, not the same hit",
					"      L  e.g. `Melee Damage Taken` and `Health Damage Taken` can come from two different hits",
					"`Reload Started` and `Reload Finished` fire **once per reload**, shotguns included",
					"      L  A reload cancelled before any ammo goes in is **not** a `Reload Finished`",
					"      L  `Single Round Loaded` fires for each shell on a weapon that loads one at a time",
					"`DoT`, `Explosion` and `Companion` hits are **not** counted as `Damaged Enemy`",
					"`Toughness Broken` is the moment it breaks. For whether it is broken right now, use `Data Source` > `Status`",
				},
			},
		},
	}),
	Page.new({
		version = "1.8.4",
		title = "Events System Improvements + Copy and Paste",
		date = "2026-10-05",
		features = {
			{
				name = "Events",
				lines = {
					"Each event can now run up to **4 actions** off one trigger",
					"      L  `Play Audio File`: a single file, or a **random** one out of a folder",
					"      L  `Game Sound`: play one of the game's own sounds",
					"      L  `Silence Game Sound`: silences the selected game sound events",
					"New `Game Sound` trigger: fire an event when the game plays a sound",
					"      L  Match its name by `Is`, `Starts With`, `Ends With`, `Contains` or `Pattern`",
					"      L  `Mute` drops the game sound, so your actions **replace** it",
					"      L  `...and...` adds conditions, e.g. only replace a sound while holding a certain weapon",
					"New `Signals` trigger: fire on things that happen in an instant, like a `Critical Hit`",
					"New `Wwise Logger`: lists the last 20 game sounds that played. Click one to copy its name",
					"`Delay` is now `Held For`: the trigger has to hold that long before the event fires",
					"New `Cooldown`, and `Run While Hidden` to keep an event running while its block is hidden",
					"Events are now foldable cards, named after what they do. Each action has a `play` button to test it",
				},
			},
			{
				name = "Copy and Paste",
				lines = {
					"`Right-click` a field to `Copy` or `Paste` its value",
					"      L  Works on text, numbers, colours and whole condition lists",
					"`Right-click` a row in the Condition Builder to copy it, or paste another over it",
				},
			},
			{
				name = "Blocks Panel Navigation",
				lines = {
					"**Removed** arrow key navigation in the blocks panel. Use `W` `A` `S` `D` instead",
					"      L  Arrow keys now always nudge the selection",
				},
			},
		},
	}),
	Page.new({
		version = "1.8.3",
		title = "SimpleAudio Support + WASD Blocks Navigation",
		date = "2026-10-05",
		features = {
			{
				name = "SimpleAudio",
				lines = {
					"New **Events** system allows for firing audio files via SimpleAudio",
					"      L  Define `condition`, the `edge` (when changed/true/if true), and what `file` to play",
					"      L  Define `volume`, `fade-out`, `looping`, `delay` and `linger` for audio events",
				},
			},
			{
				name = "WASD Blocks Panel `Navigation`",
				lines = {
					"Press `A` to `collapse` a block/folder, or `D` to `unfold` it",
					"Press `W` or `S` to move `up` or `down` the blocks panel one row at at time",
					"Press `CTRL` + `W` or `S` to skip over blocks and folders",
				},
			},
		},
		bug_fixes = {
			"Fixed `toughness %` reporting values over 100 despite not having any golden toughness",
		},
	}),
	Page.new({
		version = "1.8.2",
		title = "SimpleAssets Support",
		date = "2026-10-04",
		features = {
			{
				name = "SimpleAssets",
				lines = {
					"Rectangles can now draw **your own image files**: `PNG`, `JPEG` and `DDS`",
					"      L  Requires the `SimpleAssets` mod. Without it, images draw nothing",
					"Material fields have a new `Image` mode",
					"      L  First box: which mod's `assets` folder to look in (searchable)",
					"      L  Second box: a **thumbnail grid** of the images in that folder, subfolders included",
					"Put your own images in `mods/hud_studio/assets/`",
					"      L  `%appdata%/Fatshark/Darktide/mods/hud_studio/assets/` works too, and survives mod updates",
					"      L  See `README.txt` in that folder for the full layout",
				},
			},
			{
				name = "Animated Images",
				lines = {
					"A folder of numbered frames (`1.png`, `2.png`, ...) is treated as **one animation**",
					"      L  It shows as a single entry in the image picker; picking it plays the frames in a loop",
					"      L  Plays at 10 frames per second. Use `Code` mode for a different speed (see below)",
					"`.gif` files can't be loaded by the game, so split them into frames first",
					"      L  An optional **GIF splitter** script is available as a separate download on Nexus",
					"      L  It turns every `.gif` in the folder into a folder of frames. Instructions are in `README.txt`",
					"Each frame is a separate image in memory, so keep animations short and small (max 600 frames)",
				},
			},
			{
				name = "Image Backups",
				lines = {
					"Updating HUD Studio **may** replace images in `mods/hud_studio/assets`",
					"So, every image you use is copied to `%appdata%/Fatshark/Darktide/mods/hud_studio/assets_backup/`",
					"      L  The copy is made the first time the image is drawn in a session",
					"      L  If the original is gone, the backup is drawn instead, and the picker shows `(missing)`",
					"      L  To restore, copy the contents of `assets_backup` back into `mods/hud_studio/assets/`",
					"Only your own images are backed up. Another mod's images come back when you reinstall it",
				},
			},
			{
				name = "Code Editor",
				lines = {
					"New global `simple_asset(path)`: an image as a material value",
					'      L  `material = simple_asset("icons/skull.png")`',
					"New global `simple_asset_gif(folder, file_extension, start_frame, end_frame, speed)`",
					'      L  `material = simple_asset_gif("spinning-cat", "png", 1, 54, 10)`',
					"      L  `speed` is frames per second. Negative plays backwards",
				},
			},
			{
				name = "Export to Mod",
				lines = {
					"Exporting a block that uses images now adds `SimpleAssets` to its `Dependencies` automatically",
					"      L  Also adds any other mod whose `assets` folder the block's images point at",
					"Shipping images with your mod: put them in your mod's `assets` folder and pick your mod in the `Image` row",
				},
			},
		},
		bug_fixes = {
			"Fixed `fallback` logic for Rect material fields",
			"Fixed Skitarii blitz icons",
		},
	}),
	Page.new({
		version = "1.8.1",
		title = "Combo Fields + Darktide Canvas Map",
		date = "2026-10-03",
		features = {
			{
				name = "Darktide Canvas",
				lines = {
					"You can now turn off `Subtitles` (new data source available, see below)",
					"      L  Note that turning off subtitles can (and should) be done through the game's interface settings",
					"Toggling vanilla HUD elements now has a **visual interface**: a floating map of the vanilla HUD",
					"Click a zone on the map to hide/show that element",
					"      L  The crosshair area unfolds into its parts (charge-up, heat, special charges, greatsword charge)",
					"      L  The buff row unfolds into `X` / `Y` offsets",
				},
			},
			{
				name = "New Data Fields: Combo",
				lines = {
					"A new `Combo` group for melee timing. Works for teammates too",
					"**Heavy Charge** (starts once releasing would give a heavy, not a light)",
					"      L  `Charging Heavy?`, `Heavy Ready?`, `Special Heavy?`",
					"      L  `Heavy Total Seconds`, `Heavy Seconds Remaining`, `Heavy Progress [%]` **(To Swing-Ready)**",
					"      L  `Heavy Total Seconds`, `Heavy Seconds Remaining`, `Heavy Progress [%]` **(To Hold Limit)**",
					"**Heavy Charge Stages** (e.g. Thrust ticks)",
					"      L  `Heavy Charge Stage`, `Heavy Charge Stages [Max]`",
					"      L  `Heavy Seconds Remaining`, `Heavy Progress [%]` **(To Next Stage)**",
					"**Swing** (timed to when your next attack can start, not the animation end)",
					"      L  `Swinging?`, `Swing Total Seconds`, `Swing Seconds Remaining`, `Swing Progress [%]`",
					"Mid-combo, a teammate's heavy charge can read slightly late; yours is exact",
				},
			},
			{
				name = "New Data Fields: Subtitles",
				lines = {
					"A new `Subtitles` data source: the voice lines the game would subtitle right now",
					"`Lines Playing`: how many subtitled lines are audible (can be more than the two below)",
					"`Main Line` and `Secondary Line`, each with:",
					"      L  `Active?`, `Text`, `Speaker`, `Speaker Player Slot`, `Speaker Is Player?`",
					"      L  `Speaker Player Slot` is 1-4 (bots too), or 0 for an NPC",
					"Text and speaker are separate fields, so you can style them independently",
					"Secondary Line is always available, regardless of the game's secondary-subtitle setting",
				},
			},
			{
				name = "New Text Field: Backing Color",
				lines = {
					"Draws a `colored` backing plate behind text, exactly like the game's subtitles",
					"      L  Off by default, set to 0 opacity in `color` to disable",
				},
			},
		},
		bug_fixes = {
			"**Blitz/Ability Icons**: Icons no longer become stale after changing loadouts in Meatgrinder/Hub",
			"**IDE**: Typing `(` or `{` no longer inserts a closing brace unless the space in front is empty",
			"`Escape` now closes an open dropdown list or colour picker",
			"Text selection works properly inside dropdown search bar",
		},
	}),
	Page.new({
		version = "1.8",
		title = "Major UI/UX Improvements + Curved Bar Fields",
		date = "2026-10-02",
		features = {
			{
				name = "Property Panel",
				lines = {
					"The properties panel now **supports scroll**!",
					"`Linger` and `Delay` Visibility settings moved out of Condition Builder into general settings",
					"**Class** and **Gamemode** moved into top of `Block` properties as toggle-buttons",
					"Various other UI and UX improvements",
				},
			},
			{
				name = "Condition Builder",
				lines = {
					"Supports `drag-to-reorder`",
					"Now has an `Unless` list at the end, allowing for easily negating/flipping condition chains",
					"Per-row `CPY` / `PST` buttons copy a single condition onto another row",
					"New `Copy as Code` button: paste the conditions into the Code Editor with the field in `Code` mode",
					"An `INFO` line explains when the rules are being ignored (hidden by eye/folder/filter, forced shown)",
					"General UI improvements",
				},
			},

			{
				name = "Blocks Panel",
				lines = {
					"Dragging a node from one block to another maintains that node's on-screen position by auto-adjusting offsets",
					"Bottom toolbar always stays in view - scrollable area adjusts on the fly",
				},
			},
			{
				name = "New Data Fields",
				lines = {
					"`Crit Chance [%]` (status, local player only): crit chance with the wielded weapon",
					"`Ability` and `Blitz`: `Is Active?`, `Active Duration Left [%]`, `Active Seconds Left`",
					"      L  Duration fields are local player only, and currently only Rampage and Desperado report them",
					"`Device ID`: raw item key of the carried objective item (e.g. `auspex_scanner`)",
				},
			},
			{
				name = "Scripting",
				lines = {
					"New `anim.increased(state, key, value)` and `anim.decreased(...)`: true only on the update a number went up/down",
				},
			},
			{
				name = "Tooltips",
				lines = {
					"Many tooltips now **expand into a longer description** when you rest the cursor on them",
					"`DISABLED` / `ERROR` / `ON` / `OFF` states show as coloured chips",
				},
			},

			{
				name = "Curved Progress Bars",
				lines = {
					"New: Outline Thickness & Thickness fields",
				},
			},
			{
				name = "Canvas Resize",
				lines = {
					"New: `Shift + left-click` maintains aspect ratio at time of click",
					"New: `Alt + left-click` grows from center",
					"New: `Ctrl + left-click` resizes as a square",
					"      L  All four (no modifier, Ctrl, Shift, Alt) are configurable in the settings, and modifiers combine",
				},
			},
		},
		bug_fixes = {
			"Comms wheel and DMF keybinds are properly prevented while editor is open",
		},
		lines = {
			"Threshold bands will sort themselves on panel open",
		},
	}),
	Page.new({
		version = "1.7.2",
		title = "QoL 1.7.2",
		date = "2026-10-01",
		lines = {
			"Improved feel of marquee select & general multi-select behaviour",
		},
	}),
	Page.new({
		version = "1.7.1",
		title = "Hotfix 1.7.1",
		date = "2026-09-30",
		lines = {
			"Fixed issue with false warnings/errors for scripts containing `mod` in the contents",
			"**New**: `Melee/Ranged ID` and `Blitz ID` fields",
		},
	}),
	Page.new({
		version = "1.7",
		date = "2026-09-30",
		title = "Update Rates, Ring Bars, Controls Source, UI",
		major = true,
		breaking_changes = {
			"`mod` is **no longer available** in script globals, as letting scripts reach into mod internals is a bad idea",
			"      L  The only `mod` function with valid uses is `mod:echo`, so a plain `echo` function is now available",
		},
		features = {
			{
				name = "Update Rates",
				lines = {
					"Previously, all blocks and nodes (and all their fields/bindings) evaluated **once every frame**",
					"Two new dropdowns in the settings: `Animation rate` and `Data rate`",
					"      L  `Animation` has a higher cap, intended for blocks with coded `shift` or `scale` transitions",
					"      L  `Data` has a lower cap (never higher than Animation), intended for retrieving data from the game",
					"Rates are chosen **per-block** and **per-node**. `Auto` is on by default, but can be overridden manually",
					"`Nodes` have an extra `Frame` rate (manual only), which evaluates everything in it per-frame",
					"      L  You shouldn't need this unless you're doing per-frame work (other mods, polling the game, etc)",
					"**Recommended: keep everything on `Auto`** so the mod picks the best rate for what's happening",
					"**Exceptions** to `Auto`:",
					"      L  Blocks with any `Code` bindings or a `Block Script` resolve `Auto` to `Animation`",
					"      L  Same for nodes. If your code bindings don't need the higher rate, manually set them to `Data`",
				},
			},
			{
				name = "Quality of Life",
				lines = {
					"Canvas has `left-click + drag` support, with any blocks/nodes intersecting the selection box armed",
					"      L  If inside a block, only `nodes` will be selected",
					"`CTRL`+`A` arms multi-select for: all nodes (in a block), all blocks (in a folder), all blocks (on canvas)",
					"      L  The same actions are available from the context menu",
					"Multi-deletes **undo in one action**, and deleted rows return to their previous layer positions",
					"Corner handles sit **outside** block/node bounds when the bounds get too small for them to fit",
				},
			},
			{
				name = "Performance",
				lines = {
					"Optimised draws for **all** draw types",
					"`/hud_studio_profile` is a **LOT** more extensive",
					"      L  Recommend reading the log at `%appdata%\\Fatshark\\Darktide\\hud_studio\\logs` rather than chat",
				},
			},
			{
				name = "Progress Bars",
				lines = {
					"`Straight` and `Curved` bars support **fill textures/materials**",
					"      L  New `Fill Fit` option: choose whether the material `stretches` or `reveals` as it goes 0..100",
					"New `Shape`: **Ring** (thanks to @tdopz for a really good start on this)",
					"      L  This is the `Charge-up` bar used by Helbore, Psyker staffs, etc.",
					"      L  **Significantly cheaper** to draw and **supports full colors** with no overdraw",
					"      L  Downsides: segments can look worse, and outlines don't wrap segments",
					"New **Dropdown Grid** component: like a dropdown, but options are a grid of preview buttons",
					"      L  Currently used for the progress bar `fill` texture; will expand to other fields in future",
				},
			},
			{
				name = "Keypress & Action Data Source",
				lines = {
					"Read from `keypresses` and `actions`, with these fields:",
					"      - `Held` (is this key/action held right now?)",
					"      - `Held (s)` (how many seconds has it been held for?)",
					"      - `Since Pressed (s)` (how many seconds since it was last pressed?)",
					"      - `Presses` (how many times has it been pressed this session?)",
					"If shipping a HUD to nexus, prefer `actions`, as your `ability` key may not match everyone else's",
				},
			},
			{
				name = "Properties Panel",
				lines = {
					"Now has **tabs** (varies between blocks, nodes, and mod blocks):",
					"      - Block `Tools`: `Rebind` form and `Performance Info` (a count of nodes for each rate)",
					"      - Block `Save / Export`: general block info (tags, description), and the `Export to Mod` form",
					"      - Block `Rate` (button): cycles the rates between `Animation`, `Data`, `Auto` (and `Frame` for nodes)",
					"Grid configuration moved from `Tools` into the header bar, next to `Save Block`",
					"`Save Block` now **quick-saves** on click, with the current label (or lack thereof) and no metadata",
				},
			},
			{
				name = "Look and Feel",
				lines = {
					"Panels and icons look a bit nicer",
					"**Blocks Panel**:",
					"      - Rows tint if they are `Force-hidden` or `Force-shown`",
					"      - Rows become transparent if they are `Trashed` or `Hidden (manually)`",
					"      - The `Dynamic Visibility` eye is easier to see",
					"**Context Menu**:",
					"      - All items have icons, and are grouped",
					"      - Sub-menus open on hover",
					"**Material Browser**:",
					"      - Categories are sorted (thanks @Snuttegullhest!) and grouped, and some new materials added",
					"      - Supports **searching** (by path)",
					"      - Tooltip shows the material `name` (last part of the path, prettified)",
					"      - Right-click **copies the path** to your clipboard",
				},
			},
		},

		lines = {
			"The `Deleted Nodes` row (inside blocks) has an `Empty` context menu action",
		},
		bug_fixes = {
			"`CTRL+left-click` on corner handles (resize/rotate) no longer arms multi-selection",
			"Added the missing `Spectated Player` read-from button (labelled `SP`) to the Block Library's `Add To Canvas` section",
		},
	}),
	Page.new({
		version = "1.6",
		date = "2026-09-23",
		title = "Screen Anchors + UI",
		major = true,
		features = {
			{
				name = "Screen Anchors (For modding/sharing elements)",
				lines = {
					"When **exporting to a mod**, there is now a `Screen Anchor` field, with 9 edge options and `Automatic`",
					"This is an approximate guess of which `edge` your block belongs to. A player panel might be `bottom-left`",
					"**!! It's important to re-export your mod blocks so they can be compatible with all monitor resolutions**",
					"HUD Studio guesses at the correct edge (`Automatic` mode) but **you can override this manually**",
					"This field only helps `placement` from the library. Once on your canvas, it works the same as before.",
				},
			},
			{
				name = "UI changes",
				lines = {
					"When an `empty canvas space` is clicked `twice`, the `Properties panel` now **disappears**",
					"      L  If the panel would overlap your click target, it will shift to the side to make room",
					"Darktide Canvas **moved** to `Blocks panel toolbar` (  icon button)",
					"Mod Canvas **reduced** to just screen grid; button is in the `Blocks panel toolbar`",
					"**Condition Builder** has nicer sentence summaries & `and`/`or` toggles as a button rather than dropdown",
				},
			},
		},
	}),
	Page.new({
		version = "1.5",
		date = "2026-09-21",
		title = "Library, Scale Anchor, Progress Bar Rotation",
		major = true,
		features = {
			{
				name = "Performance Improvements",
				lines = {
					"Cut out **any** remaining editor-related work by deferring & toggling hooks until needed",
					"Reported **frametime is now solely this mod's active work**, thus representative of actual performance",
				},
			},
			{
				name = "Library Redesign + fixed placement issues",
				lines = {
					"The library has been redesigned for better look and feel, and now has:",
					"      - Functioning mod tags",
					"      - Search bar",
					"      - Tags filter",
					"      - Saved blocks are editable in your library",
					"Issues can arise when placing blocks made by an author whose `aspect ratio` differs to yours.\n  This is now 'fixed' by **clamping placed blocks to your screen space**",
					"       L  Note that this **isn't a perfect solution**, some manual adjustments may be needed",
					"Planned for future: `Auto Update Mod`, `Place All Mod Blocks On Canvas` and `Update All Blocks`",
				},
			},
			{
				name = "Progress Bar Rotation",
				lines = {
					"Progress bars (both straight and curved) can be **rotated freely**",
					"      L  NOTE: Outlines will not match the visual placement if rotation is applied",
					"      L  `Straight` bars (rotated) will have **jagged edges**. This cannot be fixed",
					"      L  Using no rotation + orientations will still have slightly `better performance`",
				},
			},
			{
				name = "Block Scaling Anchor",
				lines = {
					"With this field you can choose **which direction the block will grow in** when increasing scale",
					"      L  This is primarily `targeted for animation`, as it allows blocks to grow/shrink reliably",
					"      L  Any option other than `Origin` with scale above/below 1 **will cause issues with dragging nodes**",
				},
			},
			{
				name = "Text Vertical Alignment",
				lines = {
					"Text can **now be aligned in all 9 configurations**",
					"      L  Previous values are still respected, but the dropdown label won't match the options",
				},
			},
		},
		bug_fixes = {
			"IDE docs no longer show duplicate, blank entries",
			"**Mod Blocks** editing:",
			"      L `Scale` and `Position` are now `Static` only",
			"      L Scripts no longer appear in the IDE list, and are non-editable",
			"      L Arrow keys can no longer move nodes",
			"      L All these changes are to fix intended 'no editing blocks unless duplicated' behaviour",
		},
		lines = {
			"The texture browser now **retains its scroll position and selected category**",
			"Tooltips have a slightly nicer look",
		},
	}),
	Page.new({
		version = "1.4.3",
		date = "2026-09-19",
		title = "Shrink-to-width Text",
		lines = {
			"New: **Shrink to Fit** checkbox for `Text` nodes, which scales font sizes down to fit box width",
			"Newly added text nodes always have a preset width, meaning they will wrap/shrink by default",
		},
	}),
	Page.new({
		version = "1.4.2",
		date = "2026-09-19",
		title = "Performance Patch & CB Tweaks",
		lines = {
			"**Condition Builder**:",
			"    Layout no longer shifts if operand requires no right-hand value (Is True/False, etc.)",
			"**Vanilla HUD** performance:",
			"    Disabling vanilla HUD has an unavoidable overhead, accounting for 50% of **this mod's** frametime",
			"    This overhead is now removed for elements `you do not want disabled`",
			"          L  `Stamina` + `Dodge`:          30% of overhead share",
			"          L  Moving `Buffs`:                 30% of overhead share",
			"          L  `Ability` Container:           10% of overhead share",
			"          L  `Equipment` Container:   10% of overhead share",
			"          L  `Remaining` elements:     variable, or negligible",
			"    **NOTE:** Once something is toggled, this overhead will not go away until you restart the game",
			"Few minor **editor** performance fixes. No impact otherwise.",
		},
	}),
	Page.new({
		version = "1.4.1",
		date = "2026-09-19",
		title = "Hotfix 1.4.1",
		lines = {
			"Increased scroll strength:",
			"    - Blocks panel, texture browser, code editor script list scrolls 3 rows per-scroll",
			"    - Dropdowns and block library scroll 2 rows per-scroll",
			"Fixed performance issues with having lots of active scripts while the code editor is open",
			"Improved code editor performance by caching formatted text",
		},
	}),
	Page.new({
		version = "1.4",
		date = "2026-09-19",
		major = true,
		title = "Layout, Library, Scripting, QoL",
		features = {
			{
				name = "General QoL",
				lines = {
					"**MULTI-SELECT**: Holding `CTRL` + left-click will select multiple nodes/blocks, which you can move in unison",
					"      L  If you are inside a block, you can only multi-select nodes.",
					"left-click/right-click won't cycle players while dead (while the editor is open)",
					"Block > Tools > Rebind now has a **Any Player** option to rebind all player bindings in one go",
				},
			},
			{
				name = "Layout",
				lines = {
					"Multiple controls are moved into the title bar & section headings:",
					"    - `Save Block To Library` now unfolds from a button in the properties panel header",
					"    - `Block Script` also sits in the properties panel header",
					"    - `Visibility checklists` are hidden in a **Add Quick Conditions** button, in the section heading",
					"              L  Checklists which do not have a value present are hidden by default",
					"    - `Style Patch` script is now opened with a button in the **Style** section heading",
					"    - `Text Value Mode` is now chosen with a dropdown button in the **Value** section heading",
					"Block and Node forms are unified with the same layout",
					"Font dropdown now renders fonts",
					"Blocks Panel toolbar has two new buttons:",
					"    - `Open Code Editor` for opening the code editor, if any scripts are active",
					"    - `Toggle row IDs` for viewing the raw node or block IDs",
				},
			},
			{
				name = "Library",
				lines = {
					"Library is now filterable:",
					"    - `Tags` are filterable with a dropdown",
					"    - `Names` are searchable",
					"          L  Note: You will need to edit your saved blocks in the library to add tags first",
					"Personal blocks are editable:",
					"    - When viewing a personal saved block, you'll see `Edit` above its name",
					"    - In this form, you can add tags (comma separated), change the name & add a description",
				},
			},
			{
				name = "Code Editor Feature & QoL",
				lines = {
					"**Active Script List**:",
					"    - New: The left side of the IDE will show all the actively running scripts",
					"**Documentation Window**:",
					"    - New: Window is scrollable",
					"    - New: Search Box (searches within current leaf)",
					"    - Documentation is collapsed by default, to make space for code vertically",
					"    - All provided parameter types documented (e.g. all `math`, `table` functions)",
					"    - Cleaned up type comments",
					"**Typing Improvements**:",
					"    - Typing `(` or `{` will auto-insert the matching closing brace",
					"    - Pressing `ENTER` when inside a brace will enter the brace and auto-indent",
					"    - Selecting text in one or more lines and pressing `TAB` will normalise & indent each line",
					"    - `CTRL`+`TAB` will un-indent the selected/active line",
					"    - `CTRL`+`SHIFT`+`LEFT`|`RIGHT` is now . aware, meaning it won't select entire table key chains",
					"    - `CTRL`+`DEL` is now . aware, meaning it won't delete entire table key chains",
					"    - `UP` and `DOWN` at the first/last line will move caret to first/last position respectively",
					"**Look and feel**:",
					"    - The IDE won't close itself when changing node/block selection",
					"    - Global functions (pairs, ipairs, select...) have a unique color",
					"    - Global classes (math, table, string ...) have a unique color",
					"    - Table keys (foo.`bar.baz`) use base white color",
					"**Animation Utilities**:",
					"    - Blocks and nodes have a `shift` field which is used to position elements **relative** to the `offset`",
					"    - New `anim` global available to the code editor sandbox",
					"            - Contains multiple useful functions for smooth animations, transitions & timing calls",
				},
			},
		},
		bug_fixes = {
			"Fixed player portraits tinting gray when they are not in your instance",
			"Attempt to fix stale player levels showing post-game",
		},
	}),
	Page.new({
		version = "1.3.2",
		date = "2026-09-15",
		features = {
			{
				name = "Curved Progress Bar Color + Segments",
				lines = {
					"New **Full Color Range** checkbox, which stops blues/greens turning transparent",
					"    L  This can TANK your performance if you have more than 20-30 segments",
					"Segment gaps will become smaller regardless of 'gap' setting at higher segment counts",
				},
			},
			{
				name = "QoL Improvements",
				lines = {
					"Pressing `DEL` on your keyboard will delete the selected block/node **on the canvas**",
					"Numeric click & hold on + - buttons is more responsive and increases value faster",
					"Moving elements on the canvas with arrow keys is more responsive and faster",
				},
			},
		},
		lines = {
			"Progress bar segments cap increased to 200 for those who hate high having high FPS",
			"Added **Ability > Ability Icon Frame - Hexagon**",
			"Added **Ability > Ability Icon Shine - Hexagon**",
			"    L  These look the same but exclude class-specific shapes/masks, like for Skitarii",
			"Added **State > Is Reviving?**",
			"Added **State > Being Revived?**",
		},
	}),
	Page.new({
		version = "1.3.1.1",
		date = "2026-09-15",
		lines = {
			"New: Ability > **Icon (Consistent Shape)**",
			"New: Ability > **Icon (Consistent Shape) (Gray until Charge)**",
			"     L These remove the 'battery' mask from the skitarii ability icon (matching other hexagonal icons)",
		},
	}),
	Page.new({
		version = "1.3.1",
		date = "2026-09-14",
		major = true,
		title = "Feature Update 1.3.1",
		breaking_changes = {
			"**Code Editor**: exposes parameter named '`my`'. This is a shorthand for `sources.player_1` (for convenience)",
			"         L As `my` is now a reserved word, scripts will error if they contain `local my = ...`",
		},
		features = {
			{
				name = "Opacity",
				lines = {
					"In the **Visibility** section, you can set the opacity of blocks",
					"Opacity respects the `Transitions` settings - use that for fade-in-out",
					"`Thresholds` can be used for setting opacity. **Useful for conditional opacity**",
				},
			},
			{
				name = "Condition Builder Copy & Paste",
				lines = {
					"The condition builder has `Copy` and `Paste` buttons next to the opening button and in the open form",
					"    L  This works in-game only (it does not copy anything to clipboard)",
					"With this you can easily copy over conditions set up in one field/node/block to another",
				},
			},
			{
				name = "Spectated Player",
				lines = {
					"The currently spectated player is now a separate dropdown in the sources",
					"In the Visibility section, `Player 1` has a `Is Spectating` checkbox",
					"    L  Useful for setting up UI that you can only see while dead/awaiting rescue",
					"**State** now has `Spectating?` and `Spectated?` fields",
				},
			},
			{
				name = "Downed Indicators",
				lines = {
					"Player portraits now desaturate when conditions are met (downed, in danger, etc)",
					"**State > Status Icon** added - you need to overlay this over portraits manually",
					"**State > Status Color** added - apply to Status Icon to match vanilla behaviour",
					"The Block Library `Player Portrait` block (under HUD Studio) now contains the downed indicator",
				},
			},
		},
		lines = {
			"New **Equipment** Data Sources:",
			"  - `Melee/Ranged Special → Thresholds Current`",
			"  - `Melee/Ranged Special → Thresholds Max`",
			"        L  Useful for e.g. FGS which has 2 power levels depending on which 'threshold' you're at",
			"  - `Melee/Ranged Has Thresholds?`",
			"        L  Note that many weapons report as having thresholds, even if they don't change damage",
			"  - `Melee/Ranged Overheats`",
			"  - `Melee Has Special/Alt Mode?` and `Ranged Has Special/Alt Mode?`",
			"        L  Will report true for weapons with special charges or a toggleable special e.g. chainsword",
			"New **State** Data Sources:",
			"  - `Status Icon` and `Status Color`",
			"        L  Both combined will match vanilla status indicators (overlayed on player portraits)",
			"  - `Spectating?`",
			"  - `Spectated?`",
			"  - `Carrying Luggable?`",
			"  - `Grabbed (Vortex)?`",
			"  - `Consumed (Beast of Nurgle)?`",
			"  - `Charged (Mutant)?`",
			"  - `Grabbed (Daemonhost)?`",
			"  - `Grabbed (Chaos Spawn)?` - previously just `Grabbed?`",
			"Folder icons are now yellow :)",
			"The **code editor** exposes a convenient `my` field. This is a short-hand for `sources.player_1`",
			"   Example: `my.equipment.ammo_reserve_max` = `sources.player_1.equipment.ammo_reserve_max`",
			"Re-labelled a number of data sources to correctly convey what they represent",
			"Minor UI changes & localization fixes",
		},
		bug_fixes = {
			"Undo/Redo history doesn't reset when re-opening the editor",
			"`Melee/Ranged Special/Alt Mode Active?` now reads from **all** weapons (previously only overheat weapons).",
			"Added search to Block > Visibility > Data Source",
			"Code Editor: `state` resets when a code change is committed",
			"The editor/news page will no longer open while chat is open",
		},
	}),
	Page.new({
		version = 1.3,
		major = true,
		date = "2026-09-12",
		title = "Undo and Redo Update",
		lines = {
			"New: `Portrait (No Frame)` icon field",
		},
		features = {
			{
				name = "Undo and Redo",
				lines = {
					"Press `CTRL + Z` to **undo**",
					"Press `CTRL + SHIFT + Z` to **redo**",
					"You'll be notified when you undo/redo",
				},
			},
			{
				name = "News Page",
				lines = {
					"This page will open **once**, when you attempt to open the editor after an update",
					"Go to the **settings to disable these entirely**, or assign a **bind to open the view on demand**.",
				},
			},
		},
		bug_fixes = {
			"Fixed `Skitarii Servo Skull` Blitz icons not displaying",
		},
	}),
	Page.new({
		version = "1.2.8.1",
		date = "2026-09-12",
		lines = {
			"New: `Progress to Max Charges %`",
		},
	}),

	Page.new({
		version = "1.2.8.1",
		date = "2026-09-12",
		bug_fixes = {
			"Fixed icons and levels not working for players 2..4",
		},
		lines = {
			"New: `Special Charge Seconds Remaining` and `Special Charge Progress [%]`",
		},
	}),

	Page.new({
		version = "0-0-0-0",
		date = "....-..-..",
		title = "- Version History Starts Here -",
	}),
}
