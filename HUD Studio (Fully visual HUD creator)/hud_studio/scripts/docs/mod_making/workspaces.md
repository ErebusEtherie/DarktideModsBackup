A **mod workspace** holds the blocks of one mod you export to. **My workspace** holds the blocks you save for yourself.

## Making one

In the Block Library, under **Workspaces**, press **+ New** and fill in:

- **Mod ID**: the mod's folder name. Letters, digits, `_` and `-` only.
- **Mod Name** and **Author**: shown to users in the Block Library.

What happens next depends on the Mod ID:

- **No such mod**: HUD Studio creates the mod, registration included, and adds it to `mod_load_order.txt`. Restart the game to load it.
- **The mod exists**: the workspace is added and the mod's existing files are not touched. The mod still needs the registration code: see [API Registration](api_registration.md).

Blocks always export to the `hud_studio_blocks` folder inside the mod.

## Using one

Pick the workspace under **Save To** on a block or group, then export it: see [Exporting](exporting.md).

In the library, each entry of a mod workspace has a chip:

- `NOT EXPORTED`: saved to the workspace, not yet in the mod.
- `CHANGED`: edited since its last export.
- `IN SYNC`: the mod has the current version.

The workspace also has:

- **Export All**: exports every entry the mod does not have yet, raising each one's Version.
- **Switch to Mod** (the person icon): opens the mod's own category, its blocks as a user sees them. The mod's category has a **Workspace** button back.
- **Manage**:
  - **Copy Registration Snippet**: the code an existing mod needs.
  - **Copy Install Instructions**: text for the mod's Nexus description.
  - **Bring In Blocks**: copies blocks the mod registers but the workspace does not hold.
  - **Remove Workspace**: deletes nothing. Add the workspace again to keep using it.
