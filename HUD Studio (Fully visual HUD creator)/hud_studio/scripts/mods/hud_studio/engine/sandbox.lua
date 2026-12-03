---@class mod : DMFMod
local mod = get_mod("hud_studio")

if mod.hud_studio_sandbox then
	return mod.hud_studio_sandbox
end

local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local NodeTypes = mod:core(mod.hud_studio_node_registry, "blocks/registry")
local Anim = mod:core(mod.hud_studio_anim, "blocks/anim")
local SimpleAssets = mod:core(mod.hud_studio_simple_assets, "blocks/simple_assets")
local Context = mod:core(mod.hud_studio_context, "engine/context")
local Conditions = mod:core(mod.hud_studio_conditions, "blocks/conditions")
local Pacing = mod:core(mod.hud_studio_pacing, "blocks/pacing")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local type = type
local pairs = pairs
local rawget = rawget
local select = select
local pcall = pcall
local tostring = tostring
local string_format = string.format
local math_floor = math.floor
local player_profile, player_account_id = mod.dl.player.profile, mod.dl.player.account_id

---@class Sandbox
local Sandbox = {}

local LOGGERS = {
	echo = true,
	notify = true,
	info = true,
	warning = true,
	error = true,
	debug = true,
}

local function hud_studio_log(method, prefix, fmt, ...)
	if not LOGGERS[method] then
		return
	end
	local msg
	if select("#", ...) > 0 then
		local ok, formatted = pcall(string_format, tostring(fmt), ...)
		msg = ok and formatted or tostring(fmt)
	else
		msg = tostring(fmt)
	end
	mod[method](mod, prefix .. " " .. msg)
end

local function echo(fmt, ...)
	hud_studio_log("echo", "[code]", fmt, ...)
end

---@param source string?
---@param prefix string
---@return string?
function Sandbox.inject_log_context(source, prefix)
	if not source or not source:find("echo", 1, true) then
		return source
	end
	source = "\n" .. source .. "\n"
	local plit = string.format("%q", prefix)
	source = source:gsub("([^%w_%.:])echo%s*%(%s*%)", function(before)
		return before .. '__hud_studio_log("echo", ' .. plit .. ")"
	end)
	source = source:gsub("([^%w_%.:])echo%s*%(", function(before)
		return before .. '__hud_studio_log("echo", ' .. plit .. ", "
	end)
	return source:sub(2, -2)
end

local function simple_asset_gif(folder, file_extension, start_frame, end_frame, speed)
	return SimpleAssets.sequence(folder, file_extension, start_frame, end_frame, speed, Context.current().t)
end

local PLAYER_IDS = { "player_1", "player_2", "player_3", "player_4" }

---@class CountPlayersMemo
---@field test fun(lhs: any, rhs: any, rhs2: any): boolean  the operator's pure test
---@field frame_id number?    the frame `count` was worked out for
---@field rhs any
---@field rhs2 any
---@field count integer

---@class CountPlayersPath
---@field segments string[]
---@field by_operator table<string, CountPlayersMemo>

---@type table<string, CountPlayersPath>
local count_paths = {}

---@param path string
---@param operator string
---@return string[] segments
---@return CountPlayersMemo memo
local function player_question(path, operator)
	local path_entry = count_paths[path]
	if path_entry == nil then
		local segments = Registry.compile_field(path)
		if type(segments) ~= "table" then
			error(('expected a "group.leaf" player field path, got %s'):format(tostring(path)), 3)
		end
		path_entry = { segments = segments, by_operator = {} }
		count_paths[path] = path_entry
	end

	local memo = path_entry.by_operator[operator]
	if memo == nil then

		local condition_op = Conditions.op(operator)
		if not (condition_op and condition_op.fn) then
			error(("unknown player test operator '%s'"):format(tostring(operator)), 3)
		end
		memo = { test = condition_op.fn, count = 0 }
		path_entry.by_operator[operator] = memo
	end
	return path_entry.segments, memo
end

---@param player_id string
---@param segments string[]
---@param test fun(lhs: any, rhs: any, rhs2: any): boolean
---@param rhs any
---@param rhs2 any
---@return boolean
local function player_passes(player_id, segments, test, rhs, rhs2)
	local player = Registry.resolve(player_id)
	local state = player and player.state
	if not (state and state.exists) then
		return false
	end
	local depth = #segments
	local leaf_table = player
	for i = 1, depth - 1 do
		leaf_table = leaf_table[segments[i]]
		if type(leaf_table) ~= "table" then
			return false
		end
	end
	return test(leaf_table[segments[depth]], rhs, rhs2)
end

---@param path string       "group.leaf", as read off a player: "state.alive"
---@param operator string?  a condition operator id; default "true"
---@param rhs any           the operator's operand, where it takes one
---@param rhs2 any          `between`'s upper operand
---@return integer
local function count_players(path, operator, rhs, rhs2)
	local segments, memo = player_question(path, operator or "true")

	local frame_id = Context.current().frame_id
	if frame_id ~= nil and memo.frame_id == frame_id and memo.rhs == rhs and memo.rhs2 == rhs2 then
		return memo.count
	end

	local test = memo.test
	local count = 0
	for slot = 1, #PLAYER_IDS do
		if player_passes(PLAYER_IDS[slot], segments, test, rhs, rhs2) then
			count = count + 1
		end
	end

	memo.frame_id, memo.rhs, memo.rhs2, memo.count = frame_id, rhs, rhs2, count
	return count
end

local QUERY_IDS = {
	[0] = "player_spectated",
	"player_1",
	"player_2",
	"player_3",
	"player_4",
}

---@param slot integer      1..4, or 0 for the spectated player
---@param path string
---@param operator string?
---@param rhs any
---@param rhs2 any
---@return boolean
local function query_player(slot, path, operator, rhs, rhs2)
	local player_id = QUERY_IDS[slot]
	if player_id == nil then
		error(("query_player: slot must be 0..4, got %s"):format(tostring(slot)), 2)
	end
	local segments, memo = player_question(path, operator or "true")
	return player_passes(player_id, segments, memo.test, rhs, rhs2)
end

---@param slot integer      1..4, or 0 for the spectated player
---@return Unit?
local function unit_from_player_slot(slot)
	local player_id = QUERY_IDS[slot]
	if player_id == nil then
		error(("unit_from_player_slot: slot must be 0..4, got %s"):format(tostring(slot)), 2)
	end
	if Registry.resolve(player_id) == nil then
		return nil
	end
	local units = mod.hud_studio_player_units
	return units and units[player_id]
end

---@param slot integer
---@param caller string  the global's name, for the bad-slot error
---@return DL_PlayerObject?
local function player_from_slot(slot, caller)
	local player_id = QUERY_IDS[slot]
	if player_id == nil then
		error(("%s: slot must be 0..4, got %s"):format(caller, tostring(slot)), 3)
	end
	if Registry.resolve(player_id) == nil then
		return nil
	end
	local players = mod.hud_studio_players
	return players and players[player_id]
end

---@param slot integer
---@return string?
local function char_id_from_player_slot(slot)
	local player = player_from_slot(slot, "char_id_from_player_slot")

	local profile = player and player_profile(player)
	return profile and profile.character_id
end

---@param slot integer
---@return string?
local function account_id_from_player_slot(slot)
	local player = player_from_slot(slot, "account_id_from_player_slot")
	if player == nil then
		return nil
	end
	local ok, account_id = pcall(player_account_id, player)
	return ok and account_id or nil
end

local MOD_HANDLE_ERROR =
	"`mod.%s`: the hud_studio mod handle is not available in code bindings -- use echo(...) for logging"

local mod_proxy = setmetatable({}, {
	__index = function(_, key)
		error(string.format(MOD_HANDLE_ERROR, tostring(key)), 2)
	end,
	__newindex = function(_, key)
		error(string.format(MOD_HANDLE_ERROR, tostring(key)), 2)
	end,
})

local function sandbox_get_mod(name)
	if name == "hud_studio" then
		return mod_proxy
	end
	return get_mod(name)
end

local SAFE_GLOBALS = {
	math = math,
	string = string,
	table = table,

	str = mod.dl.str,

	uv = mod.dl.uv,
	tostring = tostring,
	tonumber = tonumber,
	pairs = pairs,
	ipairs = ipairs,
	select = select,
	type = type,

	anim = Anim,

	echo = echo,

	simple_asset = SimpleAssets.ref,

	simple_asset_gif = simple_asset_gif,

	setup = false,

	count_players = count_players,

	query_player = query_player,

	with_options = Registry.with_options,

	unit_from_player_slot = unit_from_player_slot,

	char_id_from_player_slot = char_id_from_player_slot,
	account_id_from_player_slot = account_id_from_player_slot,

	get_mod = sandbox_get_mod,

	Unit = rawget(_G, "Unit"),
	ScriptUnit = rawget(_G, "ScriptUnit"),
	Managers = rawget(_G, "Managers"),
	Color = rawget(_G, "Color"),
}

local RESERVED = {
	value = true,
	values = true,
	style = true,
	block = true,
	node = true,
	state = true,
	t = true,
	dt = true,
	sources = true,
	my = true,
	vars = true,
	group_vars = true,
	workspace = true,
	setup = true,
	became_visible = true,
	gamemode = true,
}

Sandbox.RESERVED = RESERVED

local function deny_source_write(_, key)
	error(("`sources` and `my` are read-only (tried to set '%s')"):format(tostring(key)), 2)
end

local sources_proxy = setmetatable({}, {
	__index = function(_, id)
		return Registry.resolve(id)
	end,
	__newindex = deny_source_write,
})

local my_proxy = setmetatable({}, {
	__index = function(_, key)
		local player = Registry.resolve("player_1")
		return player and player[key]
	end,
	__newindex = deny_source_write,
})

---@class NodeView : EditorDoc
---@field get_type fun(): string                   type id "text", "rect", "progress_bar"
---@field get_value fun(field: ProgressBarFields | TextFields | RectFields): any        Get an evaluated node value (See: Types tab)

---@class BlockView : EditorDoc
---@field get_id fun(): string                     block identity (== filename)
---@field get_group fun(): string|nil              the group the block sits in; nil outside one
---@field get_node_by_index fun(i: integer): NodeView|nil    retrieve a NodeView by its index within this block
---@field get_value fun(field: BlockFields): any     	Get an evaluated block value
---@field get_node_by_id fun(id: string): NodeView|nil       retrieve a NodeView by its id
---@field state table                              the block script's scratch; the one writable slot

---@class BlockFields
---@field visible boolean | nil
---@field opacity number | nil
---@field scale number | nil
---@field offset table[] | nil { x, y }
---@field shift table[] | nil  { x, y }
---@field screen_dir number, number  Returns xy screen space (-1..1), (-1..1) position, from center

local function deny_write(_, key)
	error(("block/node views are read-only (tried to set '%s')"):format(tostring(key)), 2)
end

local block_views = setmetatable({}, { __mode = "k" })
local node_views = setmetatable({}, { __mode = "k" })

local function node_view(block, node)
	local view = node_views[node]
	if view then
		return view
	end
	local getters = {
		get_type = function()
			return node.type
		end,

		get_value = function(field)

			if field == "offset" then
				local offset = node.offset
				return offset and offset[1] or 0, offset and offset[2] or 0
			end
			local eval = block.last_eval(node)
			if eval ~= nil then
				local values = eval.values
				if values ~= nil and values[field] ~= nil then
					return values[field]
				end
				local patch = eval.style
				if patch ~= nil and patch[field] ~= nil then
					return patch[field]
				end
			end
			local authored = node.values and node.values[field]
			if authored ~= nil then
				return authored
			end
			local styled = node.style and node.style[field]
			if styled ~= nil then
				return styled
			end

			local node_type = NodeTypes.get(node.type)
			local derive = node_type and node_type.derived and node_type.derived[field]
			if derive then
				return derive(view, node)
			end
			return nil
		end,
	}
	view = setmetatable({}, {
		__index = getters,
		__newindex = deny_write,
	})
	node_views[node] = view
	return view
end

Sandbox.node_view = node_view

---@param block Block
---@return BlockView
function Sandbox.block_view(block)
	local view = block_views[block]
	if view then
		return view
	end

	local screen_dir_frame, screen_dir_x, screen_dir_y = nil, 0, 0

	local readers = {

		visible = function()
			if block._visible_now ~= nil then
				return block._visible_now
			end
			local static = block.visible and block.visible.value
			return static ~= false
		end,
		opacity = function()
			if block._opacity ~= nil then
				return block._opacity
			end
			local static = block.opacity and block.opacity.value
			return type(static) == "number" and static or 1
		end,
		scale = function()
			if block._scale_now ~= nil then
				return block._scale_now
			end
			local static = block.scale and block.scale.value
			return type(static) == "number" and static or 1
		end,
		offset = function()
			local offset = block.offset
			return offset and offset[1] or 0, offset and offset[2] or 0
		end,
		shift = function()
			return block._shift_x_now or 0, block._shift_y_now or 0
		end,

		screen_dir = function()
			local frame_id = Context.current().frame_id
			if frame_id == nil or frame_id ~= screen_dir_frame then
				screen_dir_frame = frame_id
				local x0, y0, x1, y1 = block.screen_box(block)
				local screen_w, screen_h = HudScale.screen()

				local pct = HudScale.pct()
				screen_dir_x = (x0 + x1) * pct / screen_w
				screen_dir_y = (y0 + y1) * pct / screen_h
			end
			return screen_dir_x, screen_dir_y
		end,
	}

	local getters = {
		get_id = function()
			return block.name
		end,
		get_group = function()
			return block.folder
		end,
		get_node_by_index = function(i)
			local node = type(i) == "number" and block.nodes[i]
			return node and node_view(block, node) or nil
		end,

		get_value = function(field)
			local reader = readers[field]
			if reader == nil then
				return nil
			end
			return reader()
		end,
		get_node_by_id = function(id)
			local nodes = block.nodes
			for i = 1, #nodes do
				if nodes[i].id == id then
					return node_view(block, nodes[i])
				end
			end
			return nil
		end,
	}
	view = setmetatable({}, {

		__index = function(_, key)
			if key == "state" then
				return block.state
			end
			return getters[key]
		end,
		__newindex = deny_write,
	})
	block_views[block] = view
	return view
end

local STDLIB_NAMES = { "math", "string", "table", "str", "uv" }

---@type table<table, { values: table, proxy: table, group_read: (fun(id: string): any)?, group_proxy: table }>
local env_variables = setmetatable({}, { __mode = "k" })

---@type table<table, table<any, boolean>>
local seeded_keys = setmetatable({}, { __mode = "k" })

---@type table<table, fun(defaults: table?, config: SetupConfig?): table>
local env_setup = setmetatable({}, { __mode = "k" })

local current_gamemode = "mourningstar"

---@param gamemode string
function Sandbox.set_gamemode(gamemode)
	current_gamemode = gamemode
	for env in pairs(env_variables) do
		env.gamemode = gamemode
	end
end

Sandbox.UPDATE_NOW = "__hud:now"
Sandbox.UPDATE_PREV = "__hud:prev"
local UPDATE_NOW, UPDATE_PREV = Sandbox.UPDATE_NOW, Sandbox.UPDATE_PREV

local SETUP_SEEN = "__hud:setup_seen"

local EMPTY_DEFAULTS = {}

---@class SetupConfig
---@field reset_on_show (boolean|string[])?  node scripts: back to the defaults (true: the whole state, `anim` history included; a list: just those keys) on the first run after the script stopped running for a while
---@field update_rate NodeRateTier?           node scripts: the rate Auto picks for this node; read off the code as a literal when it compiles (Block's scan), checked here

local UPDATE_RATES = { auto = true, data = true, animation = true, frame = true }

---@param config table
local function check_setup_config(config)
	for key, value in pairs(config) do
		if key == "reset_on_show" then
			if type(value) ~= "boolean" and type(value) ~= "table" then
				error(("setup: reset_on_show takes true or a list of state keys, got %s"):format(type(value)), 3)
			end
		elseif key == "update_rate" then
			if not UPDATE_RATES[value] then
				error(
					('setup: update_rate takes "auto", "data", "animation" or "frame", got %s'):format(tostring(value)),
					3
				)
			end
		else
			error(("setup: unknown option '%s'"):format(tostring(key)), 3)
		end
	end
end

---@param state table
---@param seeded table<any, boolean>
---@param reset true|string[]
local function reset_if_returning(state, seeded, reset)
	local now = state[UPDATE_NOW]
	if now == nil then
		return
	end
	local seen = state[SETUP_SEEN]
	state[SETUP_SEEN] = now
	if seen == nil or seen == now or seen == state[UPDATE_PREV] then
		return
	end
	if reset == true then
		for key in pairs(state) do
			if key ~= UPDATE_NOW and key ~= UPDATE_PREV and key ~= SETUP_SEEN then
				state[key] = nil
			end
		end
		for key in pairs(seeded) do
			seeded[key] = nil
		end
	else
		for i = 1, #reset do
			state[reset[i]] = nil
			seeded[reset[i]] = nil
		end
	end
end

---@param env table
---@return fun(defaults: table?, config: SetupConfig?): table
local function make_setup(env)
	return function(defaults, config)
		if defaults == nil then
			defaults = EMPTY_DEFAULTS
		elseif type(defaults) ~= "table" then
			error(("setup: expected a table of defaults, got %s"):format(type(defaults)), 2)
		end
		if config ~= nil and type(config) ~= "table" then
			error(("setup: expected a table of options, got %s"):format(type(config)), 2)
		end
		local state = rawget(env, "state")
		if type(state) ~= "table" then
			error("setup: this script has no `state` to seed", 2)
		end
		local seeded = seeded_keys[state]
		if seeded == nil then
			seeded = {}
			seeded_keys[state] = seeded
		end
		if config then
			check_setup_config(config)
			local reset = config.reset_on_show
			if reset then
				reset_if_returning(state, seeded, reset)
			end
		end
		for key, value in pairs(defaults) do
			if not seeded[key] then
				seeded[key] = true
				if state[key] == nil then
					state[key] = value
				end
			end
		end
		return state
	end
end

---@class FunctionLoad
---@field status "initialising"|"ready"|"failed"
---@field err string?

---@class FunctionSlot
---@field functions WorkspaceFunctionRecord[]          the owner's
---@field reason string?                  why there are none: the owner mod is not installed
---@field scanned table<string, boolean>  the names the block's code was scanned to call (WorkspaceFunctions.reach)
---@field proxy table                     the env's `workspace`
---@field loads table<string, FunctionLoad>
---@field stack string[]                  the names whose one-time section is running, outermost first
---@field owner string?                   WorkspaceFunctions.owner_of's key: whose shared instances a shared function loads
---@field home string?                    in a shared instance's env: its own function, compiled here rather than shared again

---@type table<table, FunctionSlot>
local env_functions = setmetatable({}, { __mode = "k" })

local function deny_state()
	error("`state` isn't available in a workspace function's per-block setup", 2)
end

local NO_STATE = setmetatable({}, { __index = deny_state, __newindex = deny_state })

local function deny_function_write(_, key)
	error(("`workspace` is read-only (tried to set '%s')"):format(tostring(key)), 2)
end

---@param record WorkspaceFunctionRecord
---@return string
local function function_source(record)
	local params = {}
	for i = 1, #record.params do
		params[i] = record.params[i].name
	end
	return table.concat({
		record.setup,
		"local function " .. record.name .. "(" .. table.concat(params, ", ") .. ")",
		record.body,
		"end",
		"return " .. record.name,

		"-- workspace." .. record.name,
	}, "\n")
end

Sandbox.function_source = function_source

---@type table<string, string>
local compile_logged = {}

---@param slot FunctionSlot
---@param env table
---@param name string
---@return function
local function load_function(slot, env, name)
	local load = slot.loads[name]
	if load then
		if load.status == "initialising" then
			error(
				"workspace functions load each other in a loop: " .. table.concat(slot.stack, " -> ") .. " -> " .. name,
				0
			)
		end
		error(load.err, 0)
	end
	local record
	for i = 1, #slot.functions do
		if slot.functions[i].name == name then
			record = slot.functions[i]
			break
		end
	end
	if not record then

		error(slot.reason or ("there is no workspace." .. name .. " in this workspace"), 3)
	end
	if not slot.scanned[name] then
		mod:info("workspace.%s loaded on first call: the code names it in a way the scan cannot see", name)
	end
	if record.shared and slot.home ~= name then

		local wrapper = Sandbox.shared_wrapper(slot, record)
		rawset(slot.proxy, name, wrapper)
		return wrapper
	end

	load = { status = "initialising" }
	slot.loads[name] = load
	local Compiler = mod:core(mod.hud_studio_compiler, "engine/compiler")
	local chunk_name = "hud_studio:workspace." .. name
	local source = Sandbox.inject_log_context(function_source(record), "[workspace." .. name .. "]")
	local chunk, err = Compiler.compile(source, chunk_name, env)
	local fn
	if chunk then
		Compiler.bind(chunk, env)

		local state, block, t, dt = rawget(env, "state"), rawget(env, "block"), rawget(env, "t"), rawget(env, "dt")
		env.state, env.block, env.t, env.dt = NO_STATE, nil, nil, nil
		local stack = slot.stack
		stack[#stack + 1] = name
		local ok, result = pcall(chunk)
		stack[#stack] = nil
		env.state, env.block, env.t, env.dt = state, block, t, dt
		if not ok then
			if type(result) ~= "string" then

				load.status, load.err =
					"failed",
					chunk_name
						.. ": runaway loop in its "
						.. (slot.home == name and "shared" or "per-block")
						.. " setup"
				error(result, 0)
			end
			err = result
		elseif type(result) ~= "function" then
			err = chunk_name .. ": did not return its function (a `do return end` in its per-block setup?)"
		else
			fn = result
		end
	elseif compile_logged[chunk_name] ~= source then

		compile_logged[chunk_name] = source
		mod.dl.log.error("workspace function compile failed (%s): %s", chunk_name, tostring(err))
	end
	if not fn then
		load.status, load.err = "failed", tostring(err)
		error(load.err, 0)
	end
	load.status = "ready"
	rawset(slot.proxy, name, fn)
	return fn
end

---@param env table
---@param functions WorkspaceFunctionRecord[]
---@param reason string?                  why `functions` is empty: every touch raises it
---@param scanned table<string, boolean>? the names the code was scanned to call
---@param owner string?                   the owner key (WorkspaceFunctions.owner_of): where its shared functions live
---@return FunctionSlot
function Sandbox.bind_functions(env, functions, reason, scanned, owner)
	local slot =
		{ functions = functions, reason = reason, scanned = scanned or {}, loads = {}, stack = {}, owner = owner }
	slot.proxy = setmetatable({}, {
		__index = function(_, name)
			if type(name) ~= "string" then
				error("workspace function names are strings", 2)
			end
			local fn = load_function(slot, env, name)
			return fn
		end,
		__newindex = deny_function_write,
	})
	env_functions[env] = slot
	env.workspace = slot.proxy
	return slot
end

---@param env table
---@param name string
---@return function
function Sandbox.load_function(env, name)
	local slot = env_functions[env]
	return rawget(slot.proxy, name) or load_function(slot, env, name)
end

---@param env table
---@param name string
---@return string?
function Sandbox.function_failure(env, name)
	local slot = env_functions[env]
	local load = slot and slot.loads[name]
	return load and load.status == "failed" and load.err or nil
end

---@class SharedInstance
---@field status "initialising"|"ready"|"failed"
---@field err string?
---@field env table
---@field fn function?        the compiled function (its body)
---@field wrapper function?   what callers' proxies hold
---@field arity integer       the declared parameter count: the cache's depth
---@field rate FunctionRate?
---@field cache table        by argument, `arity` levels deep, down to a leaf { stamp, err, n, [1..n] }
---@field count integer       leaves in `cache`
---@field runs integer        body runs in frame `runs_frame`
---@field runs_frame number?
---@field name string
---@field body_err string?    the last error its body raised, kept until the next reset
---@field cache_t number      game time the current cache was started (thrash detection)
---@field thrashed boolean?   the cache filled to the cap within SHARED_THRASH_SECONDS: nothing is being shared (clears after as long without a wipe)

---@type table<string, table<string, SharedInstance>>
local shared_instances = {}

local shared_stack = {}

local NIL_KEY, NAN_KEY = {}, {}

local SHARED_CACHE_CAP = 256

local SHARED_THRASH_SECONDS = 10
Sandbox.SHARED_THRASH_MESSAGE =
	"arguments differ on nearly every call, so nothing is shared (a new table, or a value that changes each frame?)"
local unpack = unpack or table.unpack

local rates_frame, animation_hz, data_hz = nil, 0, 0

---@param ctx Context
---@param rate FunctionRate?
---@return number?
local function shared_stamp(ctx, rate)
	if rate == nil then
		return ctx.frame_id
	end
	local hz = rate
	if type(rate) == "string" then
		if rates_frame ~= ctx.frame_id or rates_frame == nil then
			animation_hz, data_hz = Pacing.global_rates()
			rates_frame = ctx.frame_id
		end
		hz = rate == "data" and data_hz or animation_hz
	end
	if hz == Pacing.EVERY_FRAME then
		return ctx.frame_id
	end
	return math_floor(ctx.t * hz)
end

local function deny_slot(name)
	local function deny()
		error("`" .. name .. "` isn't available in a shared workspace function", 2)
	end
	return setmetatable({}, { __index = deny, __newindex = deny })
end
local NO_SHARED = {
	vars = deny_slot("vars"),
	group_vars = deny_slot("group_vars"),
	state = deny_slot("state"),
	block = deny_slot("block"),
}

---@param instance SharedInstance
---@return table
local function shared_leaf(instance, ...)
	local node = instance.cache
	local arity = instance.arity
	for i = 1, arity do
		local key = select(i, ...)
		if key == nil then
			key = NIL_KEY
		elseif key ~= key then
			key = NAN_KEY
		end
		local child = node[key]
		if not child then
			if i == arity then
				if instance.count >= SHARED_CACHE_CAP then

					local now = Context.current().t
					if not instance.thrashed and now - instance.cache_t < SHARED_THRASH_SECONDS then
						instance.thrashed = true
						mod.dl.log.error("shared workspace.%s: %s", instance.name, Sandbox.SHARED_THRASH_MESSAGE)
					end
					instance.cache, instance.count, instance.cache_t = {}, 0, now
					return shared_leaf(instance, ...)
				end
				instance.count = instance.count + 1
			end
			child = {}
			node[key] = child
		end
		node = child
	end
	return node
end

---@param instance SharedInstance
local function shared_settle(instance, leaf, stamp, caller_dt, ok, ...)
	Context.current().dt = caller_dt
	local old_n = leaf.n or 0
	if not ok then
		local err = ...
		if type(err) ~= "string" then
			error(err, 0)
		end
		if instance.body_err ~= err then
			instance.body_err = err
			mod.dl.log.error("shared workspace.%s failed (every caller gets this error): %s", instance.name, err)
		end
		for i = 1, old_n do
			leaf[i] = nil
		end
		leaf.stamp, leaf.err, leaf.n = stamp, err, 0
		error(err, 0)
	end
	local n = select("#", ...)
	for i = 1, n do
		leaf[i] = (select(i, ...))
	end
	for i = n + 1, old_n do
		leaf[i] = nil
	end
	leaf.stamp, leaf.err, leaf.n = stamp, nil, n
	return ...
end

---@param instance SharedInstance
local function shared_call(instance, ...)
	local ctx = Context.current()
	local stamp = shared_stamp(ctx, instance.rate)
	local leaf = shared_leaf(instance, ...)
	if stamp ~= nil and leaf.stamp == stamp then
		if leaf.err then
			error(leaf.err, 0)
		end
		return unpack(leaf, 1, leaf.n)
	end
	if instance.runs_frame ~= ctx.frame_id then
		instance.runs_frame, instance.runs = ctx.frame_id, 0
	end
	instance.runs = instance.runs + 1

	local env, caller_dt = instance.env, ctx.dt
	env.t, env.dt = ctx.t, ctx.frame_dt
	ctx.dt = ctx.frame_dt

	return shared_settle(instance, leaf, stamp, caller_dt, pcall(instance.fn, ...))
end

---@param slot FunctionSlot  the touching env's
---@param record WorkspaceFunctionRecord
---@return function
function Sandbox.shared_wrapper(slot, record)
	local owner, name = slot.owner or "", record.name
	local by_name = shared_instances[owner]
	if not by_name then
		by_name = {}
		shared_instances[owner] = by_name
	end
	local instance = by_name[name]
	if instance then
		if instance.status == "initialising" then
			error(
				"workspace functions load each other in a loop: "
					.. table.concat(shared_stack, " -> ")
					.. " -> "
					.. name,
				0
			)
		end
		if instance.status == "failed" then
			error(instance.err, 0)
		end
		return instance.wrapper
	end

	local env = Sandbox.build(nil)
	for key, deny in pairs(NO_SHARED) do
		env[key] = deny
	end
	local home = Sandbox.bind_functions(env, slot.functions, slot.reason, slot.scanned, owner)
	home.home = name
	instance = {
		status = "initialising",
		env = env,
		name = name,
		arity = #record.params,
		rate = record.rate,
		cache = {},
		count = 0,
		runs = 0,
		cache_t = Context.current().t,
	}
	by_name[name] = instance
	shared_stack[#shared_stack + 1] = name
	local ok, fn = pcall(load_function, home, env, name)
	shared_stack[#shared_stack] = nil
	if not ok then
		local load = home.loads[name]
		instance.status, instance.err = "failed", load and load.err or tostring(fn)

		error(fn, 0)
	end
	instance.fn, instance.status = fn, "ready"
	instance.wrapper = function(...)
		return shared_call(instance, ...)
	end
	return instance.wrapper
end

---@param owner string?
function Sandbox.reset_shared(owner)
	if owner == nil then
		for each in pairs(shared_instances) do
			Sandbox.reset_shared(each)
		end
		return
	end
	local by_name = shared_instances[owner]
	if not by_name then
		return
	end
	shared_instances[owner] = nil

	local Compiler = mod:core(mod.hud_studio_compiler, "engine/compiler")
	for _, instance in pairs(by_name) do
		Compiler.begin(instance.env)
		Compiler.sweep(instance.env)
	end
end

---@param owner string
---@param name string
---@return string?
function Sandbox.shared_failure(owner, name)
	local instance = shared_instances[owner] and shared_instances[owner][name]
	if not instance then
		return nil
	end
	return instance.status == "failed" and instance.err or instance.body_err
end

---@param owner string
---@param name string
---@return integer
function Sandbox.shared_runs(owner, name)
	local instance = shared_instances[owner] and shared_instances[owner][name]
	return instance and instance.runs or 0
end

---@param owner string
---@param name string
---@return boolean
function Sandbox.shared_thrashed(owner, name)
	local instance = shared_instances[owner] and shared_instances[owner][name]
	if not (instance and instance.thrashed) then
		return false
	end
	local now = Context.current().t
	if now - instance.cache_t >= SHARED_THRASH_SECONDS then
		instance.thrashed = false
		instance.cache, instance.count, instance.cache_t = {}, 0, now
		return false
	end
	return true
end

---@param env table
function Sandbox.restore(env)
	for k, v in pairs(SAFE_GLOBALS) do
		env[k] = v
	end
	for i = 1, #STDLIB_NAMES do
		local name = STDLIB_NAMES[i]
		local copy = {}
		for k, v in pairs(SAFE_GLOBALS[name]) do
			copy[k] = v
		end
		env[name] = copy
	end

	env.__hud_studio_log = hud_studio_log

	env.mod = mod_proxy

	env.sources = sources_proxy

	env.my = my_proxy
	local variables = env_variables[env]
	env.__hud_studio_variables = variables.values
	env.vars = variables.proxy
	env.__hud_studio_group = variables.group_read
	env.group_vars = variables.group_proxy
	env.setup = env_setup[env]
	env.workspace = env_functions[env].proxy

	env.became_visible = false

	env.gamemode = current_gamemode

	for key in pairs(env) do
		if SAFE_GLOBALS[key] == nil and Registry.get(key) ~= nil then
			env[key] = nil
		end
	end
end

---@param group_read (fun(id: string): any)?  the owner's group variable by id (Block:group_value)
---@return table env
function Sandbox.build(group_read)
	local env = {}

	local variable_values = {}
	env_variables[env] = {
		values = variable_values,
		proxy = setmetatable({}, { __index = variable_values, __newindex = deny_write }),
		group_read = group_read,
		group_proxy = setmetatable({}, {
			__index = function(_, id)
				return group_read and group_read(id)
			end,
			__newindex = deny_write,
		}),
	}
	env_setup[env] = make_setup(env)
	Sandbox.bind_functions(env, {})
	Sandbox.restore(env)

	setmetatable(env, {
		__index = function(_, key)
			return Registry.resolve(key)
		end,
	})

	return env
end

mod.hud_studio_sandbox = Sandbox

return Sandbox
