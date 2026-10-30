---@meta

---@class IdeDocGlobals
---@field math math  Lua standard math library
---@field string string  Lua standard string library
---@field table table  Lua standard table library
---@field str DL_Str  darklib string helpers: format_number, format_timer, rich_text, prettify, ...
---@field tostring fun(v) : string  Safely convert any value to a human-readable string
---@field tonumber fun(n) : number | nil  Safely attempt to convert any value to a number
---@field pairs fun(table) : iterator  Iterates over tables with any key:value pairs
---@field ipairs fun(array_table) : iterator  Iterates over _array_ tables with sequential, numeric key:value pairs
---@field select fun(index, ...) : mixed  Returns selected values or the number of arguments provided
---@field type fun(v) : type  Returns the Lua type of whatever is passed (number|string|...)
---@field anim Anim  HUD Studio animation helpers
---@field echo fun(fmt, ...)  Print to chat, tagged with the calling block/node/field. Accepts string.format arguments
---@field unit_from_player_slot fun(slot: number) : userdata  Gets player unit from slot (as defined by HUD Studio - may not match vanilla). 0 = Spectated
---@field simple_asset fun(path) : string  e.g. simple_asset("car.png"); `path` is relative to mods/hud_studio/assets/
---@field simple_asset_gif fun(folder, file_ext, start_frame, end_frame, speed) : string  e.g. simple_asset_gif("my_gif", "png", 1, 34, 10); speed default is 0, negative plays backwards
---@field setup fun(defaults: table?, options: table?) : table  Runs once. Pass defaults to seed `state`. Pass options to define how this script behaves: { reset_on_show = true|state keys, update_rate = data|animation|frame }
---@field count_players fun(path, operator, rhs, rhs2) : integer  Count players that pass a condition e.g. count_players("status.health", "<", 0.5)
---@field query_player fun(slot, path, operator, rhs, rhs2) : boolean  Test if player passes a condition e.g. query_player(0, "status.health", "<", 0.5)
---@field get_mod fun(name) : DMFMod|nil  Fetch another mod's handle for cross-mod reads
---@field Unit Unit  Read-only game Unit API
---@field ScriptUnit ScriptUnit  Read-only ScriptUnit API
---@field Managers Managers  Read-only game managers
---@field Color Color  Game color constructor, e.g. Color.white(255, true)

---@class IdeDocParams
---@field t number  game time now (seconds)
---@field dt number  time since this block's or node's last update (seconds)
---@field state table  per-node table that persists across updates
---@field block BlockView  this node's parent block (read-only view)
---@field became_visible boolean  true on the first run after this script stopped running (block off screen, node hidden, eye / filter / quick condition) and on its first run. Block script, rules, events, opacity and variables: one tick late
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
