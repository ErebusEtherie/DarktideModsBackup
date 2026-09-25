---@class mod : DL_Mod
local mod = get_mod("hud_studio")

local Page = mod:core(mod.hud_studio_news_page_data, "hud/news/pages/page_data")
return {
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
					"**MULTI-SELECT**: Holding `CTRL` + left click will select multiple nodes/blocks, which you can move in unison",
					"      L  If you are inside a block, you can only multi-select nodes.",
					"Left/right clicks won't cycle players while dead (while the editor is open)",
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
