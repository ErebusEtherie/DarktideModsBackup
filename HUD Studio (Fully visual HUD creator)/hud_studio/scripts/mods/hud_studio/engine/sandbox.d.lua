---@meta

---@class IdeDocGlobals
---@field math math  Lua standard math library
---@field string string  Lua standard string library
---@field table table  Lua standard table library
---@field str DL_Str  darklib string helpers: format_number, format_timer, rich_text, prettify, ...
---@field uv DL_UV  darklib uv-rect helpers for a rect's `clip`: clip_left, clip_center, ...
---@field tostring fun(v) : string  Safely convert any value to a human-readable string
---@field tonumber fun(n) : number | nil  Safely attempt to convert any value to a number
---@field pairs fun(table) : iterator  Iterates over tables with any key:value pairs
---@field ipairs fun(array_table) : iterator  Iterates over array_table tables with sequential, numeric key:value pairs
---@field select fun(index, ...) : mixed  Returns selected values or the number of arguments provided
---@field type fun(v) : type  Returns the Lua type of whatever is passed (number|string|...)
---@field anim Anim  HUD Studio animation helpers
---@field echo fun(fmt, ...)  Print to chat, with string.format arguments, tagged with the calling element
---@field unit_from_player_slot fun(slot: number) : userdata  Gets player unit from HUD Studio player slot. 0 = Spectated
---@field char_id_from_player_slot fun(slot: number) : string|nil  Gets character id from HUD Studio player slot. 0 = Spectated
---@field account_id_from_player_slot fun(slot: number) : string|nil  Gets account id from HUD Studio player slot. 0 = Spectated
---@field simple_asset fun(path) : string  e.g. simple_asset("car.png"); `path` is relative to mods/hud_studio/assets/
---@field simple_asset_gif fun(folder, file_ext, start_frame, end_frame, speed) : string  e.g. simple_asset_gif("my_gif", "png", 1, 34, 10); speed default is 0, negative plays backwards
---@field setup fun(defaults: table?, options: SetupOptions?) : table  Runs once. Pass defaults to seed `state`. Pass options to define how this script behaves
---@field count_players fun(path, operator, rhs, rhs2) : integer  Count players that pass a condition e.g. count_players("status.health", "<", 0.5)
---@field query_player fun(slot, path, operator, rhs, rhs2) : boolean  Test if player passes a condition e.g. query_player(0, "status.health", "<", 0.5)
---@field with_options fun(group: table, leaf: string, options: table) : any  Read a leaf at chosen options e.g. with_options(sources.player_1.ability, "icon", { shape = "hexagon" }); build the table once in setup
---@field get_mod fun(name) : DMFMod|nil  Fetch another mod's handle for cross-mod reads
---@field Unit Unit  Read-only game Unit API
---@field ScriptUnit ScriptUnit  Read-only ScriptUnit API
---@field Managers Managers  Read-only game managers
---@field Color Color  Game color constructor, e.g. Color.white(255, true)

---@class SetupOptions
---@field reset_on_show boolean|string[]?  Pass state keys to reset when becoming visible again, or `true` to reset all. nil = no reset
---@field update_rate "data"|"animation"|"frame"?  Choose which rate should be used for "auto" rate in this element

---@class IdeDocParams
---@field t number  game time now (seconds)
---@field dt number  time since this block's or node's last update (seconds)
---@field state table  per-node table that persists across updates
---@field block BlockView  this node's parent block (read-only view)
---@field node NodeView  this node (read-only view): node.get_value("color") reads a sibling field. Its own field mid-run gives what has resolved so far
---@field became_visible boolean  true on the first run after this script stopped running
---@field gamemode string  "mission" | "mourningstar" | "meatgrinder"

---@class IdeDocRuntime
---@field sources sources  data source index
---@field my sources  alias for sources.player_1
---@field value any  this field's resolved value so far (style code runs after value code)
---@field style table  the style patch table; assign keys to override style (color, font_size, ...)

---@class ScriptUnit : EditorDoc
---@field this_is_a_stub any  Refer to source code for ScriptUnit usage

---@class Managers : EditorDoc
---@field this_is_a_stub any  Refer to source code for Managers usage

---@class Unit : EditorDoc
---@field this_is_a_stub any  Refer to source code for Unit usage
