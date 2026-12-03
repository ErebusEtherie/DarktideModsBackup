---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block then
	return mod.hud_studio_block
end

local Compiler = mod:core(mod.hud_studio_compiler, "engine/compiler")
local Sandbox = mod:core(mod.hud_studio_sandbox, "engine/sandbox")
local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local NodeRegistry = mod:core(mod.hud_studio_node_registry, "blocks/registry")
local Thresholds = mod:core(mod.hud_studio_thresholds, "blocks/thresholds")
local Conditions = mod:core(mod.hud_studio_conditions, "blocks/conditions")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")
local Pacing = mod:core(mod.hud_studio_pacing, "blocks/pacing")
local Events = mod:core(mod.hud_studio_events, "blocks/events")
local Variables = mod:core(mod.hud_studio_variables, "document/variables")
local WorkspaceFunctions = mod:core(mod.hud_studio_workspace_functions, "document/workspace_functions")
local pacing_due = Pacing.due
local pacing_reset = Pacing.reset
local EVERY_FRAME = Pacing.EVERY_FRAME
local math_min = math.min
local math_max = math.max
local pairs = pairs
local pcall = pcall
local type = type
local rawget = rawget
local tostring = tostring

local SCALE_MIN = 0.05
local SCALE_MAX = 20

---@class Block
---@field name string                                    block identity (== filename); derived slug of label
---@field label string?                                   human-readable display label (name is the slug of this)
---@field offset number[]                                { x, y } from screen center
---@field nodes Node[]
---@field _env table                                     shared sandbox env (built once)
---@field _state table<integer, table>                   per-node persistent scratch
---@field _value_fns table<integer, table<string, function>>  node -> field -> resolver
---@field _style_fns table<integer, function>            node -> style-patch resolver
---@field _style_knob_set table<integer, table<string, true>>  node -> knobs its patch may own
---@field visible Binding?                            block-level visibility { kind, on?, body? }
---@field folder string?                                 folder membership (nil == root); see schema
---@field trashed_from string?                            trashed blocks: the folder to restore into
---@field deleted_nodes Node[]?                           the block's deleted-node bin; never compiled
---@field gamemodes table<string, boolean>?             allowed gamemodes (nil == all); { mission?, mourningstar?, meatgrinder? }
---@field classes table<string, boolean>?               allowed archetype ids (nil == all)
---@field players table<string, table<string, boolean>>?  per-party-slot state filter (nil == none)
---@field _visible_fn function?                          compiled block-visibility predicate (source / code / conditions mode)
---@field _visible_row_errors table<string, string>?      conditions mode: operand compile errors, keyed "<row>.<slot>"
---@field _visible_state table                           block-visibility code's persistent scratch
---@field scale Binding?                               block-level zoom { kind = "fixed"|"code", value?, body? }
---@field scale_anchor string?                          which point the zoom grows from (nil == "origin"); see Block.SCALE_ANCHORS
---@field screen_anchor string?                         which screen REGION this was composed against, for placement on insert (nil == derive on save); see Block.SCREEN_ANCHORS
---@field _scale_fn function?                            compiled block-zoom resolver (code mode only)
---@field _scale_error string?                           the zoom code's compile error
---@field _scale_state table                             block-zoom code's persistent scratch
---@field follow BlockFollow?                           Follow Camera / Motion deltas added to `shift` (blocks/follow); nil == both off
---@field shift Binding?                                block-level offset DELTA { kind = "fixed"|"code", body? }; nil == no delta
---@field _shift_fn function?                           compiled block-offset resolver (code kind only)
---@field _shift_error string?                          the offset code's compile error, if it failed
---@field _shift_state table                            block-offset code's persistent scratch
---@field opacity Binding?                                block-level opacity { kind = "fixed"|"code"|"variable"|"thresholds", value?, body?, thresholds? }
---@field _opacity_fn function?                           compiled block-opacity resolver (code / thresholds mode)
---@field _opacity_error string?                          opacity code's compile error
---@field _opacity_state table                            block-opacity code's persistent scratch
---@field _scale_now number?                            the zoom this frame, as BlockView reads it back
---@field _follow_x number?                              this frame's whole follow delta x (blocks/follow); nil == at rest
---@field _follow_y number?                              this frame's whole follow delta y
---@field _camera_lag_x number?                          the Follow Camera lag's eased x, carried frame to frame
---@field _camera_lag_y number?                          the Follow Camera lag's eased y
---@field _shift_x_now number?                           this frame's offset delta x (BlockView)
---@field _shift_y_now number?                           this frame's offset delta y (BlockView)
---@field _hidden_by "eye"|"gamemodes"|"classes"|"players"|nil  the gate that hid the block on its last visibility check, nil when none did (see Block:hidden_by)
---@field _events_shown boolean?                         whether the block's conditions showed it on the last tick (the events' gate)
---@field _visible_now boolean?                          whether the block drew this frame (BlockView)
---@field _opacity number?                                the eased opacity actually in force (nil == never stepped)
---@field transition { fade_in: number?, fade_out: number?, ease: string?, linger: number?, delay: number? }?  block-level fade in/out, and the visibility predicate's linger / delay
---@field _block_fade number?                            current block fade (0..1), nil before the first visibility check
---@field _fade table<integer, number>                   per-node fade state (0..1)
---@field origin BlockOrigin?                            present == shipped by a mod; its content is that author's
---@field _missing_requires string[]?                     mod ids origin.requires named that are not loaded / enabled; present == the block is switched off (see requires_error)
---@field script { body: string? }?                      block script: code run once per frame, before everything else
---@field state table                                    the block script's scratch, readable from every binding as block.state
---@field _script_fn function?                            compiled block script
---@field _script_error string?                           the block script's compile error
---@field _node_tier table<integer, "data"|"animation"|"frame">  per-node resolved update tier (auto applied)
---@field _node_timers table<integer, PacingTimer>        per-node update timers
---@field _node_reads table<integer, NodeReads>           per-node static scan of what its code reads
---@field _force_nodes boolean?                           run every node on the next visit, whatever its timer
---@field rate_cap "data"|"animation"|nil                 placement cap on every node's rate (nil == as authored)
---@field locked boolean|nil                              editor-only: the canvas does not pick it (see BlockData.locked)
---@field _force_tick boolean?                            run block-level work on the next visit, whatever the canvas timer
---@field _tick_clock number?                             canvas clock at the block's last tick
---@field _has_frame_nodes boolean?                       any node resolved to the `frame` tier
---@field _has_animation_nodes boolean?                   any node resolved to the `animation` tier
---@field _between_index integer[]                       indices of `animation` and `frame` nodes, in node order (visits between block ticks)
---@field _node_clock table<integer, number>               canvas clock at each animation-rate node's last update
---@field _block_code boolean?                            a script or a code body in a block-level field
---@field _timed_events boolean?                          an event action waits or repeats (Events.timed)
---@field _fading boolean?                                a block or node fade, or the opacity ease, is still moving
---@field _present { data: integer, animation: integer, frame: integer }?  profiling: nodes per tier on the last tick
---@field _vis_target table<integer, boolean>             per-node visibility at its last update
---@field events BlockEvent[]?                            "when the trigger does this, run that action" rules (nil == none); see blocks/events
---@field _events CompiledEvent[]?                        the events that compiled, in order (nil == none)
---@field _event_fns table<integer, function>             event index -> its trigger's resolver
---@field _event_errors table<integer, { compile: string?, rows: table<string, string>? }>?  event index -> its trigger's compile errors
---@field variables VariableData[]?                       named values the block's bindings read (nil == none); see document/variables
---@field _variables CompiledVariable[]?                  the variables, in list order (nil == none)
---@field _variable_errors table<string, string>?         variable id -> its code's compile error
---@field _variable_case_errors table<string, table<integer, table<string, string>>>?  variable id -> case index -> its rule operands' compile errors
---@field _constant_variables table<string, VariableData>?  the constant variables, by id (see constant_variables)
---@field _baked table<integer, table<string, string>>   node index -> field -> id of the constant variable it reads
local Block = {}

---@class CompiledVariable
---@field id string
---@field record VariableData  read live: a fixed value is edited in place
---@field fn function?         a code variable's resolver
---@field cases (function|false)[]?  a cases variable's rule lists, by case index: false for one that never wins
---@field state table          its code's persistent scratch
---@field winner integer?      which branch gave its value last tick: 0 the default, 1 its code, or the case's index

---@class CompiledEvent
---@field fn function?       the trigger's resolver; for a sound trigger its rule list (the gate), nil when it has none
---@field on_sound (fun(now: number, heard: HeardSound))?  a sound trigger's: fires the event, cooldown allowing
---@field event BlockEvent
---@field state table        a code trigger's persistent scratch
---@field hold table         the Hold For / Linger timestamps (hold_truth)
---@field signal boolean?    the trigger is a signal leaf: it fires on every truthy look, not on an edge
---@field seeded boolean?    the trigger has been looked at once
---@field last any           the trigger's value (edge "changes") or held state at the last look
---@field fired_at number?   when it last fired, for the cooldown
---@field active boolean?    something of the event's is entered (`handles`)
---@field handles EventHandle[]?  what Events.enter returned: a "while" event's actions, or a one-shot's held ones and its sound trigger
---@field retry_at number?   an enter that entered nothing is tried again from here on
---@field pending PendingAction[]?  its fired actions that are waiting or repeating (Events.schedule)
---@field open boolean?      a "while" event's window is open: its fired actions have been scheduled
---@field now number?        a sound trigger's: the block clock at its last tick, which its hook schedules on
---@field on_stop (fun(now: number))?  a sound trigger's with a window (Events.sound_window): closes it

---@class NodeReads
---@field has_code boolean          any non-blank code body on the node
---@field reads_block_state boolean the node's code reads block.state or other block fields
---@field reads_nodes string[]?     node ids read through get_node_by_id / get_node_by_index, "?" if dynamic
---@field reads_code_variable boolean?  a binding of the node reads a block variable that is code
---@field script_rate "data"|"animation"|"frame"|nil  the fastest `update_rate` a `setup` on the node asks for

---@class RateMismatch
---@field node_rate number           effective Hz of this node (math.huge for `frame`)
---@field reads_block_state boolean  the node's code reads block.state
---@field block_rate number          rate the block-level work runs at between fades
---@field reads_nodes string[]?      node ids read via get_node_by_id / _by_index, "?" if dynamic
---@field slower_than_source boolean this node updates slower than something it reads
---@field faster_than_source boolean this node updates faster than something it reads (sees repeats)
Block.__index = Block

local EMPTY = {}

Block.SCALE_MIN = SCALE_MIN
Block.SCALE_MAX = SCALE_MAX

Block.SCALE_DEFAULT = 1

---@class BlockFollow
---@field camera true?            lag behind look turns; nil == off
---@field camera_strength number? multiplier on the lag; nil == FOLLOW_STRENGTH_DEFAULT
---@field camera_delay number?    seconds the lag takes to settle; nil == FOLLOW_DELAY_DEFAULT
---@field motion true?            ride the first-person camera bob, scaled by the Camera Sway setting; nil == off
---@field crosshair true?         move with the vanilla crosshair instead of the bob (wins over `motion`); nil == off
---@field crosshair_strength number? multiplier on the crosshair's offset; nil == FOLLOW_STRENGTH_DEFAULT

Block.FOLLOW_STRENGTH_DEFAULT = 1
Block.FOLLOW_CAMERA_STRENGTH_DEFAULT = 0.25
Block.FOLLOW_DELAY_DEFAULT = 0.15

---@param rec Binding?
---@return boolean
function Block.scale_is_default(rec)
	if not rec then
		return true
	end
	if rec.kind == "code" then
		return false
	end
	if rec.body and rec.body:find("%S") then
		return false
	end
	local value = rec.value
	return value == nil or value == Block.SCALE_DEFAULT
end

Block.SCALE_ANCHORS = {
	"origin",
	"center",
	"top_left",
	"top",
	"top_right",
	"left",
	"right",
	"bottom_left",
	"bottom",
	"bottom_right",
}
local SCALE_ANCHOR_SET = {}
for i = 1, #Block.SCALE_ANCHORS do
	SCALE_ANCHOR_SET[Block.SCALE_ANCHORS[i]] = true
end

Block.SCALE_ANCHOR_DEFAULT = Block.SCALE_ANCHORS[1] 
Block.SCALE_ANCHOR_ABSENT = Block.SCALE_ANCHORS[1]

Block.SCREEN_ANCHORS = {
	"center",
	"top_left",
	"top",
	"top_right",
	"left",
	"right",
	"bottom_left",
	"bottom",
	"bottom_right",
}

Block.SCREEN_ANCHOR_AUTO = "auto"

---@param block Block
---@return number x0, number y0, number x1, number y1
local function content_box(block)
	local nodes = block.nodes or EMPTY
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	for i = 1, #nodes do
		local node = nodes[i]
		local off = node.offset or EMPTY
		local nx, ny = off[1] or 0, off[2] or 0
		local size = node.style and node.style.size
		local nx1 = nx + ((size and size[1]) or 0)
		local ny1 = ny + ((size and size[2]) or 0)
		if nx < x0 then
			x0 = nx
		end
		if ny < y0 then
			y0 = ny
		end
		if nx1 > x1 then
			x1 = nx1
		end
		if ny1 > y1 then
			y1 = ny1
		end
	end
	if x0 == math.huge then

		return 0, 0, 0, 0
	end
	return x0, y0, x1, y1
end

---@param block Block
---@return number ax, number ay
function Block.scale_anchor_point(block)
	local anchor = block.scale_anchor
	if anchor == nil or anchor == "origin" then
		return 0, 0
	end

	if not SCALE_ANCHOR_SET[anchor] then
		return 0, 0
	end
	local x0, y0, x1, y1 = content_box(block)

	local px, py = HudScale.anchor_point(anchor, x1 - x0, y1 - y0)
	return x0 + px, y0 + py
end

---@param block Block
---@param scale number the block's zoom this frame
---@return number dx, number dy
function Block.scale_anchor_offset(block, scale)

	if scale == 1 or block.scale_anchor == nil or block.scale_anchor == "origin" then
		return 0, 0
	end
	local ax, ay = Block.scale_anchor_point(block)
	local k = 1 - scale
	return ax * k, ay * k
end

---@param anchor string?  one of Block.SCREEN_ANCHORS; nil / "center" means no translation
---@param from_w number  the design screen the offsets are currently measured against
---@param from_h number
---@param to_w number  the design screen they should be measured against
---@param to_h number
---@return number dx, number dy
function Block.screen_anchor_delta(anchor, from_w, from_h, to_w, to_h)
	if anchor == nil or anchor == "center" then
		return 0, 0
	end
	local from_x, from_y = HudScale.anchor_point(anchor, from_w, from_h)
	local to_x, to_y = HudScale.anchor_point(anchor, to_w, to_h)

	return (to_x - to_w * 0.5) - (from_x - from_w * 0.5), (to_y - to_h * 0.5) - (from_y - from_h * 0.5)
end

---@param block Block|BlockData
---@return number x0, number y0, number x1, number y1
function Block.screen_box(block)
	local offset = block.offset
	local scale = block.scale
	local zoom = (scale and scale.kind == "fixed" and type(scale.value) == "number" and scale.value) or 1
	local anchor_x, anchor_y = Block.scale_anchor_offset(block, zoom)
	local x0, y0, x1, y1 = content_box(block)
	local ox = ((offset and offset[1]) or 0) + anchor_x
	local oy = ((offset and offset[2]) or 0) + anchor_y
	return ox + x0 * zoom, oy + y0 * zoom, ox + x1 * zoom, oy + y1 * zoom
end

---@param block Block|BlockData
---@return string anchor  one of Block.SCREEN_ANCHORS
function Block.current_screen_anchor(block)
	local screen_w, screen_h = HudScale.screen()

	local x0, y0, x1, y1 = Block.screen_box(block)

	local pct = HudScale.pct()
	return Block.derive_screen_anchor(x0 * pct, y0 * pct, x1 * pct, y1 * pct, screen_w / screen_h)
end

Block.SCREEN_ANCHOR_EDGE_PX_X = 250
Block.SCREEN_ANCHOR_EDGE_PX_Y = 150

Block.SCREEN_ANCHOR_ATTACH_RATIO = 2

Block.DESIGN_ASPECT_DEFAULT = 16 / 9

---@param aspect number? width / height; defaults to DESIGN_ASPECT_DEFAULT
---@return number design_w, number design_h
function Block.design_screen(aspect)
	if type(aspect) ~= "number" or aspect ~= aspect or aspect <= 0 then
		aspect = Block.DESIGN_ASPECT_DEFAULT
	end
	if aspect >= 16 / 9 then
		return 1080 * aspect, 1080
	end
	return 1920, 1920 / aspect
end

---@return "low"|"high"|"center"
local function derive_axis(low, high, half, threshold)

	if high - low >= half * 2 then
		return "center"
	end
	local d_low = low - -half
	local d_high = half - high

	local ratio = Block.SCREEN_ANCHOR_ATTACH_RATIO
	if d_low <= threshold and d_high > threshold and d_high > d_low * ratio then
		return "low"
	elseif d_high <= threshold and d_low > threshold and d_low > d_high * ratio then
		return "high"
	end
	return "center"
end

local ANCHOR_BY_AXIS = {
	low = { low = "top_left", center = "top", high = "top_right" },
	center = { low = "left", center = "center", high = "right" },
	high = { low = "bottom_left", center = "bottom", high = "bottom_right" },
}

---@param aspect number? the aspect the block was authored on
---@return string anchor  one of Block.SCREEN_ANCHORS
function Block.derive_screen_anchor(x0, y0, x1, y1, aspect)
	local design_w, design_h = Block.design_screen(aspect)
	local ax = derive_axis(x0, x1, design_w * 0.5, Block.SCREEN_ANCHOR_EDGE_PX_X)
	local ay = derive_axis(y0, y1, design_h * 0.5, Block.SCREEN_ANCHOR_EDGE_PX_Y)
	return ANCHOR_BY_AXIS[ay][ax]
end

---@param block Block
---@param anchor string?  nil / "auto" clears the field back to derive-on-save
function Block.set_screen_anchor(block, anchor)
	block.screen_anchor = (anchor ~= nil and anchor ~= Block.SCREEN_ANCHOR_AUTO) and anchor or nil
end

---@param block Block
---@param anchor string?  nil / "origin" clears the field
---@param scale number the block's current zoom (what the correction is being cancelled at)
function Block.set_scale_anchor(block, anchor, scale)
	local before_x, before_y = Block.scale_anchor_offset(block, scale)

	block.scale_anchor = (anchor ~= nil and anchor ~= Block.SCALE_ANCHOR_ABSENT) and anchor or nil
	local after_x, after_y = Block.scale_anchor_offset(block, scale)
	local offset = block.offset
	if not offset then
		offset = { 0, 0 }
		block.offset = offset
	end
	offset[1] = (offset[1] or 0) + (before_x - after_x)
	offset[2] = (offset[2] or 0) + (before_y - after_y)
end

Block.DATA_KEYS = {
	"visible", 
	"scale", 
	"scale_anchor", 
	"screen_anchor", 
	"shift", 
	"follow", 
	"opacity", 
	"transition", 
	"script", 
	"gamemodes", 
	"classes", 
	"players", 
	"events", 
	"variables", 
	"variable_values", 
	"folder", 
	"trashed_from", 
	"deleted_nodes",

	"origin",

	"requires",
	"summary",
	"mod_version",
	"tags",
	"read_from", 
	"export_mod",
	"library_label",
	"save_name",
	"rate_cap", 
	"locked", 
	"row_color", 
	"row_tag", 
}

---@param data BlockData
---@return Block
function Block.new(data)
	local self = setmetatable({}, Block)
	self.name = data.name
	self.label = data.label
	self.offset = data.offset or { 0, 0 }
	self.nodes = data.nodes or {}
	local keys = Block.DATA_KEYS
	for k = 1, #keys do
		local key = keys[k]
		self[key] = data[key]
	end

	self.deleted_nodes = Schema.sanitize_deleted_nodes(data.deleted_nodes)
	data.deleted_nodes = self.deleted_nodes

	self.rate_cap = Block.RATE_CAPS[data.rate_cap] and data.rate_cap or nil
	self.locked = data.locked == true or nil
	self._env = Sandbox.build(function(id)
		return self:group_value(id)
	end)
	self._fade = {}

	self:recompile()
	return self
end

---@param body string?
---@param result_var string
---@param init string?
---@return string
local function wrap_code(body, result_var, init)
	local decl = init and ("local " .. result_var .. " = " .. init) or ("local " .. result_var)
	return decl .. "\n" .. (body or "") .. "\nreturn " .. result_var .. "\n"
end

local inject_log_context = Sandbox.inject_log_context

local function node_log_prefix(block_name, node, field)
	return "[" .. block_name .. ":" .. tostring(node.id or node.type or "?") .. ":" .. field .. "]"
end

---@param scratch table
---@param raw boolean
---@param now number
---@param delay number?
---@param linger number?
---@return boolean
local function hold_truth(scratch, raw, now, delay, linger)
	if raw then
		scratch.true_since = scratch.true_since or now
		if delay and (now - scratch.true_since) < delay then

			return false
		end
		scratch.last_true = now
		return true
	end
	scratch.true_since = nil
	if linger and scratch.last_true and (now - scratch.last_true) < linger then
		return true
	end
	scratch.last_true = nil
	return false
end

local compile_conditions

local safe_call

local node_update_serial = 0
local UPDATE_NOW, UPDATE_PREV = Sandbox.UPDATE_NOW, Sandbox.UPDATE_PREV

---@param binding Binding
---@param env table
---@param name string
---@param result_var string    code kind: the variable the wrapped body returns (field name, or "style")
---@param init string?         code kind: initial value literal for result_var ("{}" for a style patch)
---@param log_prefix string?   code kind: breadcrumb baked into this binding's log calls ([block:node:field])
---@return function?
---@return string?             the compile error, when the code failed to compile
local function compile_binding(binding, env, name, result_var, init, log_prefix)
	if binding.kind == "source" then
		local source = binding.source

		local leaf = Registry.leaf_options(source, binding.field)
		if leaf then
			local interned = DataTypes.intern_options(leaf.shape, binding.options)
			return function()
				return Registry.resolve_leaf(source, leaf, interned)
			end
		end

		local compiled = Registry.compile_field(binding.field)
		return function()
			return Registry.resolve_compiled(source, compiled)
		end
	elseif binding.kind == "code" then
		local source = wrap_code(binding.body, result_var, init)
		if log_prefix then
			source = inject_log_context(source, log_prefix)
		end

		source = source .. "-- " .. (log_prefix or "") .. " " .. name .. "\n"

		local fn, err = Compiler.compile(source, name, env)
		if fn then
			return Compiler.bind(fn, env)
		end
		mod.dl.log.error("binding compile failed (%s): %s", name, tostring(err))
		return nil, tostring(err)
	elseif binding.kind == "variable" then

		local faded = {}

		if binding.scope == "group" then
			local group_read, group_id = rawget(env, "__hud_studio_group"), binding.variable
			return group_read and function()
				return Variables.fade(group_read(group_id), binding.alpha, binding.lightness, faded)
			end
		end

		local values, id = rawget(env, "__hud_studio_variables"), binding.variable
		return function()
			return Variables.fade(values[id], binding.alpha, binding.lightness, faded)
		end
	end
	return nil
end

local RESOLVED_KINDS = Schema.RESOLVED_KINDS

---@param binding Binding|nil
---@param read_static fun(): any
---@param hold ConditionsHold  a rule-list input's own linger / delay, or false for none
---@return fun(raw: boolean?): any, string?, table<string, string>?
local function compile_threshold_input(binding, read_static, env, name, result_var, log_prefix, hold)
	if binding and binding.kind == "conditions" then
		local fn, row_errors = compile_conditions(binding, env, name, log_prefix, hold)
		return fn or read_static, nil, row_errors
	end
	if binding and RESOLVED_KINDS[binding.kind] then
		local fn, err = compile_binding(binding, env, name, result_var, nil, log_prefix)
		if fn then
			return function(raw)
				local v = fn()
				if v == nil and not raw then
					return read_static()
				end
				return v
			end,
				err
		end
		return read_static, err
	end
	return read_static, nil
end

---@param binding Binding
---@param node Node
---@param hold (fun(): table?)?  opacity's: the carrier's transition, read live. Holds the Boolean

---@return function?, table<string, string>?
local function compile_thresholds(binding, node, env, name, log_prefix, hold)
	local spec = binding.thresholds
	if not spec then
		return nil, nil
	end
	local list = spec.list

	local mirror = spec.mirror
	if mirror == nil then
		local node_type = node and node.type and NodeRegistry.get(node.type)
		mirror = node_type and node_type.threshold_values
	elseif mirror == false then
		mirror = nil
	end

	local node_bindings = node and node.callbacks and node.callbacks.value

	local current_binding, read_current, max_binding, read_max
	if mirror then
		local current_field, max_field = mirror.current, mirror.max
		current_binding = node_bindings and node_bindings[current_field]
		max_binding = node_bindings and node_bindings[max_field]
		read_current = function()
			local values = node.values
			return values and values[current_field]
		end
		read_max = function()
			local values = node.values
			return values and values[max_field]
		end
	else
		current_binding = spec.current
		max_binding = spec.max
		read_current = function()
			local rec = spec.current
			return rec and rec.value
		end
		read_max = function()
			local rec = spec.max
			return rec and rec.value
		end
	end

	local errors = nil

	local function nest(slot, row_errors)
		if not row_errors then
			return
		end
		errors = errors or {}
		for key, err in pairs(row_errors) do
			errors[slot .. "/" .. key] = err
		end
	end

	local bool_hold = nil
	if hold then
		bool_hold = false
	end
	local input_hold = nil
	if not mirror then
		input_hold = bool_hold
	end
	local current_fn, current_err, current_rows =
		compile_threshold_input(
			current_binding,
			read_current,
			env,
			name .. ".current",
			"current",
			log_prefix,
			input_hold
		)
	local max_fn, max_err, max_rows =
		compile_threshold_input(max_binding, read_max, env, name .. ".max", "max", log_prefix)

	local bool_current_fn, bool_current_err = current_fn, nil
	local bool_current_rows = current_rows
	if mirror then
		bool_current_fn, bool_current_err, bool_current_rows = compile_threshold_input(spec.current, function()
			local rec = spec.current
			return rec and rec.value
		end, env, name .. ".boolean_current", "current", log_prefix, bool_hold)
	end

	if current_err or max_err or bool_current_err then
		errors = { current = current_err or bool_current_err, max = max_err }
	end

	nest("current", bool_current_rows or current_rows)
	nest("max", max_rows)

	local scratch = {}

	local smooth_state = {}

	local gradient_out = {}

	return function()
		local payload = Thresholds.payload(spec)
		local scale = spec.scale
		local behaviour = Thresholds.behaviour(spec)
		local entry
		if scale == "boolean" then

			local current = bool_current_fn(true)
			local tr = hold and hold()
			if tr and (tr.delay or tr.linger) then

				local raw = current ~= nil and current ~= false
				if hold_truth(scratch, raw, env.t or 0, tr.delay, tr.linger) ~= raw then
					current = not raw
				end
			end
			entry = Thresholds.bool_at(list, current)
		else
			local value
			if scale == "number" then
				value = Thresholds.value(current_fn())
			else
				value = Thresholds.pct(current_fn(), max_fn())
			end
			if behaviour == "gradient" then
				local next_entry, k
				entry, next_entry, k = Thresholds.pair_at(list, value)
				if next_entry then
					return Thresholds.blend(
						Thresholds.held(entry, payload),
						Thresholds.held(next_entry, payload),
						k,
						gradient_out
					)
				end
			else
				entry = Thresholds.at(list, value)
			end
		end
		local held = Thresholds.held(entry, payload)
		local t = env.t
		if behaviour == "smooth" and t then
			return Thresholds.smooth(smooth_state, entry, held, t)
		end
		return held
	end,
		errors
end

---@param row table          the spec row owning the slot
---@param slot "lhs"|"rhs"|"rhs2"
---@return function, string?
local function compile_operand(row, slot, env, name, log_prefix)
	local binding = row[slot]
	if binding and RESOLVED_KINDS[binding.kind] then
		local fn, err = compile_binding(binding, env, name, "value", nil, log_prefix)
		if fn then
			return fn, err
		end
		return function()
			return binding.value
		end, err
	end
	return function()
		local live = row[slot]
		return live and live.value
	end, nil
end

---@alias ConditionsHold false|nil

---@param binding Binding
---@param hold ConditionsHold
---@return function?, table<string, string>?
function compile_conditions(binding, env, name, log_prefix, hold)
	local spec = binding.conditions
	if not spec then
		return nil, nil
	end
	Conditions.normalize(spec)

	local errors = nil
	local function note(key, err)
		if err then
			errors = errors or {}
			errors[key] = err
		end
	end

	local rows = {}
	for i = 1, #spec.rows do
		local row = spec.rows[i]
		local op = Conditions.op(row.op) or Conditions.op(Conditions.DEFAULT_OP)
		local slot_name = name .. ".row" .. i
		local lhs_fn, lhs_err = compile_operand(row, "lhs", env, slot_name .. ".lhs", log_prefix)
		note(i .. ".lhs", lhs_err)

		local compiled = { join = row.join, negate = row.negate, op = op, stateful = op.stateful or nil, lhs = lhs_fn }
		if op.arity >= 1 then
			local rhs_fn, rhs_err = compile_operand(row, "rhs", env, slot_name .. ".rhs", log_prefix)
			note(i .. ".rhs", rhs_err)
			compiled.rhs = rhs_fn
		end
		if op.arity >= 2 then
			local rhs2_fn, rhs2_err = compile_operand(row, "rhs2", env, slot_name .. ".rhs2", log_prefix)
			note(i .. ".rhs2", rhs2_err)
			compiled.rhs2 = rhs2_fn
		end
		rows[i] = compiled
	end
	rows.unless_at = Conditions.unless_index(rows)

	local scratch = {}
	local stateful = false
	for i = 1, #rows do
		stateful = stateful or rows[i].stateful == true
	end
	local row_count = #rows

	return function()

		if stateful then
			local state = rawget(env, "state")
			local now = state and state[UPDATE_NOW]
			if now ~= nil then
				local seen = scratch.seen
				if seen ~= nil and seen ~= now and seen ~= state[UPDATE_PREV] then
					for i = 1, row_count do
						scratch[i] = nil
					end
				end
				scratch.seen = now
			end
		end

		local raw = Conditions.evaluate(rows, env, scratch, Conditions.truth_table(spec, env.t))
		local delay, linger
		if hold == nil then
			delay, linger = spec.delay, spec.linger
		end
		if not delay and not linger then
			return raw
		end

		return hold_truth(scratch, raw, env.t or 0, delay, linger)
	end,
		errors
end

---@param binding Binding?
---@param out string[]
local function collect_code(binding, out)
	if type(binding) ~= "table" then
		return
	end
	local kind = binding.kind
	if kind == "code" then
		local body = binding.body
		if type(body) == "string" and body:find("%S") then
			out[#out + 1] = body
		end
	elseif kind == "thresholds" then
		local spec = binding.thresholds
		if spec then
			collect_code(spec.current, out)
			collect_code(spec.max, out)
		end
	elseif kind == "conditions" or kind == "sound" then

		local spec = binding.conditions
		local rows = spec and spec.rows
		if rows then
			for r = 1, #rows do
				local row = rows[r]
				collect_code(row.lhs, out)
				collect_code(row.rhs, out)
				collect_code(row.rhs2, out)
			end
		end
	elseif kind == "cases" then

		local cases = binding.cases
		for c = 1, #(cases or EMPTY) do
			local rows = cases[c].conditions and cases[c].conditions.rows
			for r = 1, #(rows or EMPTY) do
				local row = rows[r]
				collect_code(row.lhs, out)
				collect_code(row.rhs, out)
				collect_code(row.rhs2, out)
			end
		end
	end
end

---@param node Node
---@return string[]
local function node_code_bodies(node)
	local out = {}
	local callbacks = node.callbacks
	if callbacks then
		for field, binding in pairs(callbacks.value or EMPTY) do
			if field ~= "offset" then
				collect_code(binding, out)
			end
		end
		collect_code(callbacks.style, out)
	end
	return out
end

local binding_reads_variable

---@param spec ConditionSpec?
---@param ids table<string, boolean>
---@return boolean
local function rows_read_variable(spec, ids)
	local rows = spec and spec.rows
	for r = 1, #(rows or EMPTY) do
		local row = rows[r]
		if
			binding_reads_variable(row.lhs, ids)
			or binding_reads_variable(row.rhs, ids)
			or binding_reads_variable(row.rhs2, ids)
		then
			return true
		end
	end
	return false
end

---@param binding Binding?
---@param ids table<string, boolean>
---@return boolean
function binding_reads_variable(binding, ids)
	if type(binding) ~= "table" then
		return false
	end
	local kind = binding.kind
	if kind == "variable" then
		return ids[Variables.key(binding)] == true
	elseif kind == "thresholds" then
		local spec = binding.thresholds
		return spec ~= nil
			and (binding_reads_variable(spec.current, ids) or binding_reads_variable(spec.max, ids))
	elseif kind == "conditions" then
		return rows_read_variable(binding.conditions, ids)
	end
	return false
end

---@param binding Binding
---@param ids table<string, boolean>
---@return boolean
local function variable_reads(binding, ids)
	if binding.read and ids[Variables.key(binding.read)] then
		return true
	end
	local cases = binding.kind == "cases" and binding.cases
	for i = 1, #(cases or EMPTY) do
		local case = cases[i]
		if (case.read and ids[Variables.key(case.read)]) or rows_read_variable(case.conditions, ids) then
			return true
		end
	end
	return false
end

---@type table<string, string|string[]>
local compiled_fields = {}

---@type table<Binding, number[]>
local faded_reads = setmetatable({}, { __mode = "k" })

---@param value any
---@param read Binding
---@return any
local function fade_read(value, read)
	local alpha, lightness = read.alpha, read.lightness
	if (alpha == nil or alpha == 100) and (lightness == nil or lightness == 100) then
		return value
	end
	local faded = faded_reads[read]
	if faded == nil then
		faded = {}
		faded_reads[read] = faded
	end
	return Variables.fade(value, alpha, lightness, faded)
end

---@param slot Binding|VariableCase
---@param values table<string, any>  every variable's value so far this tick
---@param record VariableData        the variable the slot belongs to
---@param owner Block                whose folder a group-scope read names
---@return any
local function slot_value(slot, values, record, owner)
	local read = slot.read
	if read then
		local value = nil
		if read.kind == "source" then
			local field = read.field
			local leaf = type(field) == "string" and Registry.leaf_options(read.source, field)
			if leaf then
				value = Registry.resolve_leaf(read.source, leaf, DataTypes.intern_options(leaf.shape, read.options))
			elseif type(field) == "string" then
				local compiled = compiled_fields[field]
				if compiled == nil then
					compiled = Registry.compile_field(field)
					compiled_fields[field] = compiled
				end
				value = Registry.resolve_compiled(read.source, compiled)
			end
		elseif read.scope == "group" then
			value = owner:group_value(read.variable)
		elseif read.variable ~= record.id then
			value = values[read.variable]
		end
		if value ~= nil and Variables.fits(record.type, value) then
			return fade_read(value, read)
		end
	end
	return slot.value
end

---@param variables VariableData[]
---@param compiled CompiledVariable[]  the same list, compiled
---@return table<string, VariableData>?
local function constant_variables(variables, compiled)
	local ids = {}
	for i = 1, #variables do
		ids[variables[i].id] = true
	end
	local constants = nil
	local grew = true
	while grew do
		grew = false
		for i = 1, #variables do
			local record = variables[i]
			local entry = compiled[i]
			if not (constants and constants[record.id]) and entry.fn == nil and entry.cases == nil then
				local read = record.binding.read
				local target = read and read.variable

				local live = read ~= nil and (read.kind == "source" or read.scope == "group")
				if
					not live
					and (
						target == nil
						or target == record.id
						or not ids[target]
						or (constants ~= nil and constants[target] ~= nil)
					)
				then
					constants = constants or {}
					constants[record.id] = record
					grew = true
				end
			end
		end
	end
	return constants
end

---@param id string
---@param constants table<string, VariableData>
---@param user_values table<string, any>?  BlockData.variable_values
---@return any
local function constant_value(id, constants, user_values)
	local record = constants[id]
	local own = Variables.user_value(record, user_values)
	if own ~= nil then
		return own
	end
	local read = record.binding.read
	local target = read and read.variable
	if target and target ~= id and constants[target] then
		local value = constant_value(target, constants, user_values)
		if value ~= nil and Variables.fits(record.type, value) then
			return fade_read(value, read)
		end
	end
	return record.binding.value
end

---@param node Node
---@param ids table<string, boolean>
---@return boolean
local function node_reads_variable(node, ids)
	local callbacks = node.callbacks
	for field, binding in pairs(callbacks and callbacks.value or EMPTY) do
		if field ~= "offset" and binding_reads_variable(binding, ids) then
			return true
		end
	end
	return false
end

local SCRIPT_RATE_RANK = { data = 1, animation = 2, frame = 3 }

---@param bodies string[]
---@return NodeReads
local function scan_node_reads(bodies)
	local reads = { has_code = #bodies > 0, reads_block_state = false, reads_nodes = nil }
	local ids, seen = {}, {}
	local function add(id)
		if not seen[id] then
			seen[id] = true
			ids[#ids + 1] = id
		end
	end
	for b = 1, #bodies do
		local body = bodies[b]
		if body:find("block%s*%.%s*state") or body:find("block%s*%[") or body:find("block%s*%.%s*get_value") then
			reads.reads_block_state = true
		end
		local literal = 0
		for id in body:gmatch("get_node_by_id%s*%(%s*[\"']([^\"']+)[\"']%s*%)") do
			add(id)
			literal = literal + 1
		end
		for index in body:gmatch("get_node_by_index%s*%(%s*(%d+)%s*%)") do
			add("#" .. index)
			literal = literal + 1
		end
		local calls = 0
		for _ in body:gmatch("get_node_by_id%s*%(") do
			calls = calls + 1
		end
		for _ in body:gmatch("get_node_by_index%s*%(") do
			calls = calls + 1
		end
		if calls > literal then
			add("?")
		end

		local setup_at = body:find("setup%s*%(")
		if setup_at then
			for rate in body:sub(setup_at):gmatch("update_rate%s*=%s*[\"'](%a+)[\"']") do
				if (SCRIPT_RATE_RANK[rate] or 0) > (SCRIPT_RATE_RANK[reads.script_rate] or 0) then
					reads.script_rate = rate
				end
			end
		end
	end
	if #ids > 0 then
		reads.reads_nodes = ids
	end
	return reads
end

---@param node Node
---@param reads NodeReads
---@param ignore_authored boolean?  answer what auto would pick, whatever the node is set to
---@return "data"|"animation"|"frame"
local function resolve_tier(node, reads, ignore_authored)
	local tier = ignore_authored and "auto" or Pacing.node_tier(node)
	if tier == "auto" then
		if reads.script_rate then
			return reads.script_rate
		end

		if reads.has_code or reads.reads_code_variable then
			return "animation"
		end

		local bindings = node.callbacks and node.callbacks.value
		for _, binding in pairs(bindings or EMPTY) do
			local spec = binding.kind == "thresholds" and binding.thresholds
			if spec and Thresholds.behaviour(spec) == "smooth" then
				return "animation"
			end
		end
		return "data"
	end
	return tier
end

Block.RATE_CAPS = { data = true, animation = true }

---@param nodes Node[]
---@return { data: integer, animation: integer, frame: integer }
function Block.count_tiers(nodes)
	local counts = { data = 0, animation = 0, frame = 0 }
	for i = 1, #nodes do
		local tier = resolve_tier(nodes[i], scan_node_reads(node_code_bodies(nodes[i])))
		counts[tier] = counts[tier] + 1
	end
	return counts
end

---@param node Node
---@param field string
---@param err string?
function Block:_note_compile_error(node, field, err)
	if err == nil then
		return
	end
	local per_node = self._compile_errors[node]
	if not per_node then
		per_node = {}
		self._compile_errors[node] = per_node
	end
	per_node[field] = err
end

---@param compiled CompiledEvent
---@param closing boolean|nil
local function drop_pending(compiled, closing)
	local pending = compiled.pending
	if pending then
		if closing then
			Events.stop(pending)
		end
		for i = #pending, 1, -1 do
			pending[i] = nil
		end
	end
end

---@type table<Node, table>
local last_eval = setmetatable({}, { __mode = "k" })

---@param node Node
---@return { values: table?, style: table?, hidden: boolean? }|nil
function Block.last_eval(node)
	return last_eval[node]
end

---@param self Block
local function reset_compiled(self)

	self._prev_out, self._prev_node_index = self._out, self._node_index
	self._value_fns = {}

	self._value_list = {}
	self._baked_list = {}
	self._style_fns = {}
	self._style_knob_set = {}

	self._value_keys = {}
	self._value_key_set = {}

	self._out = {}
	self._scratch_out = {}
	self._scratch_values = {}

	self._compose = {}

	self.state = {}
	self._visible_state = {}

	self._visible_hold = {}
	self._hold = {}
	self._scale_state = {}
	self._shift_state = {}
	self._opacity_state = {}
	self._state = {}

	self._visible_ran = {}
	self._node_drawn = {}
	self._drawn = nil
	self._became_visible = nil

	self._static = {}
	self._settled = {}
	self._baked = {}

	self._node_tier = {}
	self._node_timers = {}
	self._node_reads = {}
	self._force_nodes = true
	self._force_tick = true
	self._vis_target = {}

	self._node_opacity = {}
	self._opacity_target = {}
	self._has_frame_nodes = false
	self._has_animation_nodes = false
	self._between_index = {}
	self._node_clock = {}
	self._fading = false

	self._runaway_reported = {}

	self._script_fn = nil
	self._visible_fn = nil
	self._scale_fn = nil
	self._shift_fn = nil
	self._opacity_fn = nil
	self._variables = nil
	self._constant_variables = nil
	self._missing_requires = nil

	self._visible_error = nil

	self._visible_row_errors = nil
	self._scale_error = nil
	self._shift_error = nil
	self._opacity_error = nil
	self._script_error = nil
	self._variable_errors = nil
	self._variable_case_errors = nil

	self:_release_events()
	self._events = nil
	self._event_fns = {}
	self._event_errors = nil
	self._timed_events = nil
	self._compile_errors = {} 
	self._runtime_errors = {} 
	self._node_index = {}

	self._function_owner = nil
end

---@param self Block
---@param rec Binding
---@param what string
---@return function?, string?
local function compile_block_field(self, rec, what)
	return compile_binding(
		rec,
		self._env,
		"hud_studio:" .. self.name .. "." .. what,
		what,
		nil,
		"[" .. self.name .. ":" .. what .. "]"
	)
end

---@param self Block
local function compile_script(self)
	local script_body = self.script and self.script.body
	if not (script_body and script_body:find("%S")) then
		return
	end
	local name = "hud_studio:" .. self.name .. ".script"
	local source = inject_log_context(script_body, "[" .. self.name .. ":script]")
	local fn, err = Compiler.compile(source, name, self._env)
	if fn then
		self._script_fn = Compiler.bind(fn, self._env)
	else
		mod.dl.log.error("block script compile failed (%s): %s", name, tostring(err))
		self._script_error = tostring(err)
	end
end

---@param self Block
---@return table<string, boolean>? code_variables  the ids of the variables that are code: a node reading one updates at the animation rate
---@return table<string, VariableData>? constants  see constant_variables
local function compile_variables(self)
	local variable_values = rawget(self._env, "__hud_studio_variables")
	for id in pairs(variable_values) do
		variable_values[id] = nil
	end
	local code_variables = nil
	local variables = self.variables
	for i = 1, #(variables or EMPTY) do
		local record = variables[i]
		local binding = record.binding
		local compiled = { id = record.id, record = record, state = {} }
		if binding.kind == "code" and binding.body and binding.body:find("%S") then
			local fn, err = compile_binding(
				binding,
				self._env,
				"hud_studio:" .. self.name .. ".variable." .. record.id,
				Variables.RESULT,
				nil,
				"[" .. self.name .. ":variable:" .. record.id .. "]"
			)
			compiled.fn = fn
			if err then
				self._variable_errors = self._variable_errors or {}
				self._variable_errors[record.id] = err
			end
			code_variables = code_variables or {}
			code_variables[record.id] = true
		elseif binding.kind == "cases" then
			local log_prefix = "[" .. self.name .. ":variable:" .. record.id .. "]"
			compiled.cases = {}
			for c = 1, #(binding.cases or EMPTY) do
				local case = binding.cases[c]
				local rows = case.conditions and case.conditions.rows

				local fn, row_errors = nil, nil
				if rows and #rows > 0 then
					local name = "hud_studio:" .. self.name .. ".variable." .. record.id .. ".case" .. c

					fn, row_errors = compile_conditions(case, self._env, name, log_prefix, nil)
				end
				compiled.cases[c] = fn or false
				if row_errors then
					self._variable_case_errors = self._variable_case_errors or {}
					local by_case = self._variable_case_errors[record.id] or {}
					self._variable_case_errors[record.id] = by_case
					by_case[c] = row_errors
				end
			end

			local bodies = {}
			collect_code(binding, bodies)
			if #bodies > 0 then
				code_variables = code_variables or {}
				code_variables[record.id] = true
			end
		end
		local own = Variables.user_value(record, self.variable_values)
		if own ~= nil then
			variable_values[record.id] = own
		else
			variable_values[record.id] = binding.value
		end
		self._variables = self._variables or {}
		self._variables[#self._variables + 1] = compiled
	end

	local spread = code_variables ~= nil
	while spread do
		spread = false
		for i = 1, #variables do
			local record = variables[i]
			if not code_variables[record.id] and variable_reads(record.binding, code_variables) then
				code_variables[record.id] = true
				spread = true
			end
		end
	end

	local constants = self._variables and constant_variables(variables, self._variables) or nil
	self._constant_variables = constants
	return code_variables, constants
end

---@param self Block
---@return string[] block_bodies  every code body in them and in the variables (see Block:tick_due)
local function compile_block_fields(self)

	local rec = self.visible
	local kind = rec and rec.kind
	if kind == "code" or kind == "source" or kind == "variable" then
		self._visible_fn, self._visible_error = compile_block_field(self, rec, "visible")
	elseif kind == "conditions" then
		self._visible_fn, self._visible_row_errors = compile_conditions(
			rec,
			self._env,
			"hud_studio:" .. self.name .. ".visible",
			"[" .. self.name .. ":visible]",
			false
		)
	end

	local scale_rec = self.scale
	if scale_rec and scale_rec.kind == "code" then
		self._scale_fn, self._scale_error = compile_block_field(self, scale_rec, "scale")
	end

	local shift_rec = self.shift
	if shift_rec and shift_rec.kind == "code" then
		self._shift_fn, self._shift_error = compile_block_field(self, shift_rec, "shift")
	end

	local opacity_rec = self.opacity
	local opacity_kind = opacity_rec and opacity_rec.kind
	if opacity_kind == "code" or opacity_kind == "variable" then
		self._opacity_fn, self._opacity_error = compile_block_field(self, opacity_rec, "opacity")
	elseif opacity_kind == "thresholds" then
		local errors
		self._opacity_fn, errors = compile_thresholds(
			opacity_rec,
			nil,
			self._env,
			"hud_studio:" .. self.name .. ".opacity",
			"[" .. self.name .. ":opacity]",
			function()
				return self.transition
			end
		)

		for _, err in pairs(errors or EMPTY) do
			self._opacity_error = err
			break
		end
	end

	local block_bodies = {}
	collect_code(rec, block_bodies)
	collect_code(scale_rec, block_bodies)
	collect_code(shift_rec, block_bodies)
	collect_code(opacity_rec, block_bodies)
	local variables = self.variables
	for i = 1, #(variables or EMPTY) do
		collect_code(variables[i].binding, block_bodies)
	end
	return block_bodies
end

---@param self Block
---@param event BlockEvent
---@param gate function?
---@return CompiledEvent
local function compile_sound_event(self, event, gate)
	local compiled = { event = event, state = {}, hold = {}, fn = gate }

	local windowed = Events.sound_window(event)
	compiled.on_sound = function(now, heard)
		local cooldown = event.cooldown
		if cooldown and compiled.fired_at and (now - compiled.fired_at) < cooldown then
			return
		end
		compiled.fired_at = now
		if windowed then

			drop_pending(compiled)
		end

		local values = rawget(self._env, "__hud_studio_variables")
		compiled.pending = Events.schedule(event, compiled.now or 0, compiled.pending, windowed, nil, values, heard)
	end
	if windowed then
		compiled.on_stop = function()
			drop_pending(compiled, true)
		end
	end
	return compiled
end

---@param self Block
---@param block_bodies string[]  appended to: the code in the triggers
local function compile_events(self, block_bodies)
	local events = self.events
	for i = 1, #(events or EMPTY) do
		local event = events[i]
		local when = event.when
		local when_kind = not event.off and when and when.kind
		local name = "hud_studio:" .. self.name .. ".event" .. i
		local log_prefix = "[" .. self.name .. ":event" .. i .. "]"
		local fn, err, row_errors
		if when_kind == "code" or when_kind == "source" then
			fn, err = compile_binding(when, self._env, name, "when", nil, log_prefix)
		elseif
			(when_kind == "conditions" or when_kind == "sound")
			and when.conditions
			and #(when.conditions.rows or EMPTY) > 0
		then

			fn, row_errors = compile_conditions(when, self._env, name, log_prefix, false)
		end
		if err or row_errors then
			self._event_errors = self._event_errors or {}
			self._event_errors[i] = { compile = err, rows = row_errors }
		end

		local compiled = nil
		if when_kind == "sound" then
			compiled = compile_sound_event(self, event, fn)
		elseif fn then
			compiled = {
				fn = fn,
				event = event,
				state = {},
				hold = {},

				signal = when_kind == "source" and (Registry.get(when.source) or EMPTY).category == "signals",
			}
		end
		if compiled then
			if fn then
				self._event_fns[i] = fn

				collect_code(when, block_bodies)
			end
			self._events = self._events or {}
			self._events[#self._events + 1] = compiled

			self._timed_events = self._timed_events or Events.timed(event)
		end
	end
end

---@param self Block
---@param node Node
---@param node_type table?  NodeRegistry.get(node.type)
---@param field string
---@param binding Binding
---@return function?
local function compile_value_field(self, node, node_type, field, binding)
	local name = "hud_studio:" .. node.type .. ".value." .. field
	local log_prefix = node_log_prefix(self.name, node, field)
	if binding.kind == "thresholds" then

		local fn, errors = compile_thresholds(
			binding,
			node,
			self._env,
			name,
			log_prefix,
			field == "opacity" and function()
				local style = node.style
				return style and style.transition
			end or nil
		)
		for slot, err in pairs(errors or EMPTY) do
			self:_note_compile_error(node, field .. "/" .. slot, err)
		end
		return fn
	elseif binding.kind == "conditions" then

		local hold = nil
		if field == "visible" then
			hold = false
		end
		local fn, errors = compile_conditions(binding, self._env, name, log_prefix, hold)
		for slot, err in pairs(errors or EMPTY) do
			self:_note_compile_error(node, field .. "/" .. slot, err)
		end
		return fn
	end

	local fn, err = compile_binding(binding, self._env, name, Schema.code_result(field, binding), nil, log_prefix)
	self:_note_compile_error(node, field, err)

	if fn and binding.kind == "code" and binding.delta then
		local read, sum = fn, { 0, 0 }
		fn = function()
			local delta = read()
			local style = node.style
			local static = style and style[field]
			if type(delta) ~= "table" or not static then
				return nil
			end
			sum[1] = (static[1] or 0) + (delta[1] or 0)
			sum[2] = (static[2] or 0) + (delta[2] or 0)
			return sum
		end
	end

	local filters = binding.kind == "source" and node_type and node_type.source_filters
	local filter = filters and filters[field]
	if fn and filter then
		local read = fn
		fn = function()
			return filter(read())
		end
	end
	return fn
end

---@param map table<string, any>
---@param skip string?
---@return any[]?
local function flat_pairs(map, skip)
	local keys = {}
	for key in pairs(map) do
		if key ~= skip then
			keys[#keys + 1] = key
		end
	end
	if #keys == 0 then
		return nil
	end
	table.sort(keys)
	local flat = {}
	for k = 1, #keys do
		flat[2 * k - 1] = keys[k]
		flat[2 * k] = map[keys[k]]
	end
	return flat
end

---@param self Block
---@param i integer
---@param node Node
---@param constants table<string, VariableData>?
---@param code_variables table<string, boolean>?
local function compile_node(self, i, node, constants, code_variables)
	self._state[i] = {}
	self._hold[i] = {}
	self._node_index[node] = i
	local node_type = NodeRegistry.get(node.type)

	local callbacks = node.callbacks
	if callbacks then
		if callbacks.value then
			local fns = {}

			local baked, baked_reads = nil, nil
			for field, binding in pairs(callbacks.value) do

				if field == "offset" then

				elseif
					field ~= "visible"
					and binding.kind == "variable"
					and binding.scope == nil
					and constants ~= nil
					and constants[binding.variable] ~= nil
				then
					baked = baked or {}
					baked[field] = binding.variable
					baked_reads = baked_reads or {}
					baked_reads[field] = binding
				else
					fns[field] = compile_value_field(self, node, node_type, field, binding)
				end
			end

			if next(fns) ~= nil or baked == nil then
				self._value_fns[i] = fns
			end
			self._baked[i] = baked

			self._value_list[i] = flat_pairs(fns, "visible")
			self._baked_list[i] = baked_reads and flat_pairs(baked_reads)
		end

		local style_body = callbacks.style and callbacks.style.body
		if style_body and style_body:find("%S") then

			local fn, err = compile_binding(
				callbacks.style,
				self._env,
				"hud_studio:" .. node.type .. ".style",
				"style",
				"{}",
				node_log_prefix(self.name, node, "style")
			)
			self._style_fns[i] = fn
			self:_note_compile_error(node, "style", err)

			local knobs = node_type and node_type.style_knobs
			if knobs then
				local knob_set = {}
				for k = 1, #knobs do
					knob_set[knobs[k]] = true
				end
				self._style_knob_set[i] = knob_set
			end
		end
	end

	local keys, key_set = {}, {}
	local function add_key(k)
		if not key_set[k] then
			key_set[k] = true
			keys[#keys + 1] = k
		end
	end
	for k in pairs(node.values or EMPTY) do
		add_key(k)
	end
	for field in pairs(self._value_fns[i] or EMPTY) do
		add_key(field)
	end
	for field in pairs(self._baked[i] or EMPTY) do
		add_key(field)
	end
	for knob in pairs(self._style_knob_set[i] or EMPTY) do
		add_key(knob)
	end
	self._value_keys[i] = keys
	self._value_key_set[i] = key_set
	local result = {}
	self._scratch_out[i] = result
	last_eval[node] = result
	self._scratch_values[i] = {}

	self._compose[i] = node_type and node_type.compose or nil

	self._static[i] = self._value_fns[i] == nil
		and self._style_fns[i] == nil
		and node.players == nil
		and node.gamemodes == nil
		and node.classes == nil

	local reads = scan_node_reads(node_code_bodies(node))
	reads.reads_code_variable = code_variables ~= nil and node_reads_variable(node, code_variables) or nil
	local tier = resolve_tier(node, reads)
	self._node_tier[i] = tier
	if tier == "frame" then
		self._has_frame_nodes = true
	elseif tier == "animation" then
		self._has_animation_nodes = true
	end
	if tier ~= "data" then
		self._between_index[#self._between_index + 1] = i
	end
	self._node_timers[i] = Pacing.new()
	self._node_reads[i] = reads
end

local FUNCTION_SCAN_KEYS = { "script", "visible", "scale", "shift", "opacity", "events", "variables", "nodes" }

---@param self Block
local function bind_functions(self)
	local names, calls = {}, false
	for k = 1, #FUNCTION_SCAN_KEYS do
		if WorkspaceFunctions.scan(self[FUNCTION_SCAN_KEYS[k]], names) then
			calls = true
		end
	end
	local env = self._env
	if not calls then
		Sandbox.bind_functions(env, EMPTY)
		return
	end
	local functions, owner, reason = WorkspaceFunctions.owner_of(self)
	self._function_owner = owner
	local list = WorkspaceFunctions.reach(functions, names)
	Sandbox.bind_functions(env, functions, reason, names, owner)
	for i = 1, #list do
		local name = list[i]
		local _, runaway = safe_call(function()
			return Sandbox.load_function(env, name)
		end)
		if runaway then
			local record = WorkspaceFunctions.find(functions, name)
			local where = record and record.shared and "shared setup" or "per-block setup"
			mod.dl.log.error("[%s:workspace.%s] aborted: runaway loop in its %s -- the workspace function fails", self.name, name, where)
		end
	end
end

---@return string?
function Block:function_owner()
	return self._function_owner
end

---@param name string
---@return string?
function Block:function_error(name)
	return self._env and Sandbox.function_failure(self._env, name)
end

function Block:recompile()

	Block.arm_budget()
	reset_compiled(self)

	local prev_index = self._prev_node_index
	if prev_index and next(prev_index) then
		local old_fade, fade, nodes = self._fade, {}, self.nodes
		for i = 1, #nodes do
			local was = prev_index[nodes[i]]
			fade[i] = was and old_fade[was]
		end
		self._fade = fade
	end

	if self.folder == Schema.TRASH_FOLDER then
		return
	end

	local missing = mod.missing_required_mods(self:required_mods())
	self._missing_requires = (missing and #missing > 0) and missing or nil

	Sandbox.restore(self._env)

	Compiler.begin(self._env)
	bind_functions(self)

	compile_script(self)
	local code_variables, constants = compile_variables(self)
	local block_bodies = compile_block_fields(self)
	compile_events(self, block_bodies)
	self._block_code = self._script_fn ~= nil or #block_bodies > 0

	local nodes = self.nodes
	for i = 1, #nodes do
		compile_node(self, i, nodes[i], constants, code_variables)
	end
	Compiler.sweep(self._env)
end

---@param i integer
---@return "data"|"animation"|"frame"
function Block:node_tier(i)
	return self._node_tier[i] or "animation"
end

---@param node Node
---@return "data"|"animation"|"frame"|nil
function Block:tier_of(node)
	local i = self._node_index and self._node_index[node]
	return i and self._node_tier[i]
end

---@param node Node
---@return "data"|"animation"|"frame"|nil
function Block:auto_tier_of(node)
	local i = self._node_index and self._node_index[node]
	local reads = i and self._node_reads[i]
	return reads and resolve_tier(node, reads, true)
end

---@param i integer
---@param animation_hz number
---@param data_hz number
---@return number
function Block:node_hz(i, animation_hz, data_hz)
	local tier = self._node_tier[i]
	local hz
	if tier == "data" then
		hz = data_hz
	elseif tier == "frame" then
		hz = Pacing.EVERY_FRAME
	else
		hz = animation_hz
	end
	local cap = self.rate_cap
	if cap == "data" and hz > data_hz then
		hz = data_hz
	elseif cap == "animation" and hz > animation_hz then
		hz = animation_hz
	end
	return hz
end

---@param node Node?
---@return "data"|"animation"|"frame"|nil tier
---@return number|nil hz  Pacing.EVERY_FRAME for an uncapped `frame`
---@return boolean pinned
function Block:rate_of(node)
	local animation_hz, data_hz = Pacing.global_rates()
	if not node then
		local fast = self:ticks_fast(true)
		return fast and "animation" or "data", fast and animation_hz or data_hz, self.rate_cap ~= nil
	end
	local i = self._node_index and self._node_index[node]
	local tier = i and self._node_tier[i]
	if not tier then
		return nil, nil, false
	end
	return tier, self:node_hz(i, animation_hz, data_hz), Pacing.node_tier(node) ~= "auto"
end

---@return { data: integer, animation: integer, frame: integer }
function Block:tier_counts()
	local counts = { data = 0, animation = 0, frame = 0 }
	for i = 1, #self.nodes do
		local tier = self._node_tier[i]
		if tier then
			counts[tier] = counts[tier] + 1
		end
	end
	return counts
end

---@param node Node
---@return RateMismatch?
function Block:rate_mismatch(node)
	local i = self._node_index and self._node_index[node]
	local reads = i and self._node_reads[i]
	if not reads or not reads.has_code then
		return nil
	end
	local animation_hz, data_hz = Pacing.global_rates()
	local node_rate = self:node_hz(i, animation_hz, data_hz)
	local slower, faster = false, false
	local function compare(source_rate)
		if node_rate < source_rate then
			slower = true
		elseif node_rate > source_rate then
			faster = true
		end
	end
	local block_rate = self:ticks_fast(true) and animation_hz or data_hz

	if reads.reads_block_state and self._block_code then
		compare(block_rate)
	end
	local ids = reads.reads_nodes
	if ids then
		local nodes = self.nodes
		for k = 1, #ids do
			local id = ids[k]
			if id == "?" then
				for j = 1, #nodes do
					if j ~= i then
						compare(self:node_hz(j, animation_hz, data_hz))
					end
				end
			else
				local index = id:match("^#(%d+)$")
				index = index and tonumber(index)
				if not index then
					for j = 1, #nodes do
						if nodes[j].id == id then
							index = j
							break
						end
					end
				end
				if index and nodes[index] and index ~= i then
					compare(self:node_hz(index, animation_hz, data_hz))
				end
			end
		end
	end
	if not slower and not faster then
		return nil
	end
	return {
		node_rate = node_rate,
		reads_block_state = reads.reads_block_state,
		block_rate = block_rate,
		reads_nodes = ids,
		slower_than_source = slower,
		faster_than_source = faster,
	}
end

local sethook = debug and debug.sethook

local INSTRUCTION_BUDGET = 2e6

local RUNAWAY = {}

local RUNAWAY_MESSAGE = "runaway loop / unbounded recursion"

local function on_instruction_budget()
	error(RUNAWAY)
end

local WARMUP_FRAMES = 300
local budget_frames = 0
local budget_forced = false

function Block.arm_budget()
	budget_frames = WARMUP_FRAMES
end

local function budget_is_armed()
	return budget_forced or budget_frames > 0
end

---@return boolean
function Block.budget_armed()
	return budget_is_armed()
end

---@param force boolean?
function Block.tick_budget(force)
	budget_forced = force and true or false
	if budget_frames > 0 then
		budget_frames = budget_frames - 1
	end
end

local auditing = false
local audit_reported = setmetatable({}, { __mode = "k" })

---@param enabled boolean
function Block.audit_scratch(enabled)
	auditing = enabled and true or false
end

---@param block_name string
---@param node Node
---@param values table
---@param key_set table<string, true>?
local function audit_scratch_keys(block_name, node, values, key_set)
	for k in pairs(values) do
		if not (key_set and key_set[k]) then
			local seen = audit_reported[node]
			if seen == nil then
				seen = {}
				audit_reported[node] = seen
			end
			if not seen[k] then
				seen[k] = true
				mod.dl.log.error(
					"[scratch audit] %s produced key %q that its manifest does not cover -- reusing the values table would leak it",
					node_log_prefix(block_name, node, tostring(k)),
					tostring(k)
				)
			end
		end
	end
end

function safe_call(fn)
	if sethook and budget_is_armed() then
		sethook(on_instruction_budget, "", INSTRUCTION_BUDGET)
		local ok, result = pcall(fn)
		sethook()
		if ok then
			return result
		end
		if result == RUNAWAY then
			return nil, true, RUNAWAY_MESSAGE
		end
		return nil, false, tostring(result)
	end

	local ok, result = pcall(fn)
	if ok then
		return result
	end
	return nil, false, tostring(result)
end

---@class EvalBindingStats
---@field block Block      what the profiler labels the row from; it clears these after a run, so

---@field node Node
---@field field string
---@field seconds number
---@field calls integer

---@class EvalBlockStats
---@field visible number   seconds: block visibility (visibility / opacity bindings, events), the script included (see EvalStats.scripts)
---@field nodes number     seconds: Block:evaluate (every node binding)
---@field transform number seconds: zoom, offset and node shift publication
---@field updates integer?  node updates this window
---@field total number?    seconds: sum of the three, filled by the profiler at report time

---@class EvalStats
---@field timing boolean   set by the profiler; everything below is idle while false
---@field calls integer    node binding calls this window
---@field bindings table<function, EvalBindingStats>
---@field blocks table<table, EvalBlockStats>
---@field scripts table<table, number>  seconds per block: its script + variables this window. Its own table: Block:run_script can run before the canvas has made the block's entry
---@field ticks integer    canvas animation ticks that visited blocks this window
---@field updates table<string, integer>  node updates per effective tier this window
---@field present table<string, integer>  nodes per effective tier on screen, summed per canvas tick
---@field block_ticks table<string, integer>  block ticks by block rate ("animation" / "data") this window
---@field between integer  animation-tick visits to blocks between their own ticks this window

---@type EvalStats
local eval_stats = mod.hud_studio_eval_stats
	or {
		timing = false,
		calls = 0,
		bindings = setmetatable({}, { __mode = "k" }),
		blocks = setmetatable({}, { __mode = "k" }),
	}
eval_stats.scripts = eval_stats.scripts or setmetatable({}, { __mode = "k" })
eval_stats.ticks = eval_stats.ticks or 0
eval_stats.updates = eval_stats.updates or { data = 0, animation = 0, frame = 0 }
eval_stats.present = eval_stats.present or { data = 0, animation = 0, frame = 0 }
eval_stats.block_ticks = eval_stats.block_ticks or { animation = 0, data = 0 }
eval_stats.between = eval_stats.between or 0

eval_stats.drivers = eval_stats.drivers or setmetatable({}, { __mode = "k" })

eval_stats.clock = eval_stats.clock or os.clock
mod.hud_studio_eval_stats = eval_stats

---@param fn function
---@param block Block
---@param node Node
---@param field string
---@param seconds number
local function record_binding(fn, block, node, field, seconds)
	local entry = eval_stats.bindings[fn]
	if not entry then
		entry = { block = block, node = node, field = field, seconds = 0, calls = 0 }
		eval_stats.bindings[fn] = entry
	end
	entry.seconds = entry.seconds + seconds
	entry.calls = entry.calls + 1
	eval_stats.calls = eval_stats.calls + 1
end

---@param fn function
---@param err string?
function Block:_note_runtime_error(fn, err)
	if err ~= nil or self._runtime_errors[fn] ~= nil then
		self._runtime_errors[fn] = err
	end
end

function Block:_report_runaway(fn)
	if self._runaway_reported[fn] then
		return false
	end
	self._runaway_reported[fn] = true
	return true
end

---@param fn function
---@param ctx Context
---@param state table
---@param what string      the breadcrumb's field
---@param fallback string  what the block does instead of a runaway's result
---@param id string?       the breadcrumb's sub-field (a variable's id)
---@return any result  nil on any failure
---@return string? err
function Block:_call(fn, ctx, state, what, fallback, id)
	local env = self._env
	env.t, env.dt = ctx.t, ctx.dt
	env.block = Sandbox.block_view(self)
	env.state = state
	local result, runaway, err = safe_call(fn)
	env.state, env.block, env.t, env.dt = nil, nil, nil, nil
	self:_note_runtime_error(fn, err)
	if runaway and self:_report_runaway(fn) then
		mod.dl.log.error(
			"[%s:%s%s] aborted: runaway loop / unbounded recursion -- %s",
			self.name,
			what,
			id and (":" .. id) or "",
			fallback
		)
	end
	return result, err
end

local function ease_value(progress, ease)
	if ease == "in_out" then
		if progress < 0.5 then
			return 2 * progress * progress
		else
			return 1 - 2 * (1 - progress) * (1 - progress)
		end
	end
	return progress
end

---@param tr table?   a transition record
---@param rising boolean
---@return number?
local function fade_duration(tr, rising)
	if not tr then
		return nil
	end
	if rising then
		return tr.fade_in
	end
	return tr.fade_out
end

---@param current number
---@param target number
---@param dt number
---@param duration number?
---@return number
local function step_toward(current, target, dt, duration)
	if not duration or duration <= 0 or current == target then
		return target
	end
	local step = dt / duration
	if target > current then
		return math_min(current + step, target)
	end
	return math_max(current - step, target)
end

---@param spec table<string, table<string, boolean>>|nil
---@return boolean
local function passes_players(spec)
	if not spec then
		return true
	end
	local checks = Visibility.PLAYER_CHECKS
	for slot = 1, Visibility.PLAYER_COUNT do
		local player_id = Visibility.player_id(slot)
		local wanted = spec[player_id]
		if wanted then
			local any_set, satisfied = false, false
			for c = 1, #checks do
				local check = checks[c]
				if wanted[check.value] then
					any_set = true

					local field = check.field
					local compiled = compiled_fields[field]
					if compiled == nil then
						compiled = Registry.compile_field(field)
						compiled_fields[field] = compiled
					end
					if Registry.resolve_compiled(player_id, compiled) then
						satisfied = true
						break
					end
				end
			end
			if any_set and not satisfied then
				return false
			end
		end
	end
	return true
end

Block.passes_players = passes_players

---@param carrier Block|Node
---@param ctx Context
---@return "gamemodes"|"classes"|nil
local function failed_filter(carrier, ctx)
	local gamemodes = carrier.gamemodes
	if gamemodes and not gamemodes[ctx.gamemode] then
		return "gamemodes"
	end
	local classes = carrier.classes
	if classes and not classes[ctx.archetype or ""] then
		return "classes"
	end
	return nil
end

Block.failed_filter = failed_filter

---@param value any
---@return number
local function unit_opacity(value)
	if type(value) ~= "number" or value ~= value then
		return 1
	end
	if value < 0 then
		return 0
	end
	if value > 1 then
		return 1
	end
	return value
end

---@param ctx Context
---@return number  0..1
function Block:get_opacity(ctx)
	local rec = self.opacity
	if not rec then
		return 1
	end

	local static = rec.value
	if type(static) ~= "number" then
		static = 1
	end

	if self._opacity_fn then
		local result = self:_call(self._opacity_fn, ctx, self._opacity_state, "opacity", "block left opaque")
		if type(result) == "number" then
			static = result
		end
	end
	return unit_opacity(static)
end

---@param i integer
---@param dt number
---@param tr table?  the node's transition record
---@param marks_fading boolean
---@return number
function Block:_step_node_opacity(i, dt, tr, marks_fading)
	local target = self._opacity_target[i]
	local current = self._node_opacity[i]
	if current == nil then
		self._node_opacity[i] = target
		return target
	end
	local opacity = step_toward(current, target, dt, fade_duration(tr, target > current))
	self._node_opacity[i] = opacity
	if marks_fading and opacity ~= target then
		self._fading = true
	end
	return opacity
end

---@param ctx Context
function Block:_step_opacity(ctx)
	local target = self:get_opacity(ctx)
	local current = self._opacity
	if current == nil then
		self._opacity = target
		return
	end
	local opacity = step_toward(current, target, ctx.dt, fade_duration(self.transition, target > current))
	self._opacity = opacity
	if opacity ~= target then
		self._fading = true
	end
end

function Block:get_fade_state()
	local tr = self.transition
	local eased = ease_value(self._block_fade or 1, tr and tr.ease)
	local opacity = self._opacity
	if opacity == nil then
		return eased
	end
	return eased * opacity
end

---@param ctx Context
function Block:_run_variables(ctx)
	local compiled = self._variables
	if not compiled then
		return
	end
	local values = rawget(self._env, "__hud_studio_variables")
	for i = 1, #compiled do
		local entry = compiled[i]
		local record = entry.record
		local value = nil
		local fn = entry.fn
		if fn then
			local result, err = self:_call(fn, ctx, entry.state, "variable", "default used", entry.id)
			if err == nil and result ~= nil and not Variables.fits(record.type, result) then
				self:_note_runtime_error(fn, "returned a " .. type(result) .. ", not a " .. tostring(record.type))
				result = nil
			end
			value = result
		end

		local winner = value ~= nil and 1 or 0
		local cases = entry.cases
		if cases then
			local won = 0

			for c = 1, #cases do
				local case_fn = cases[c]
				if case_fn then
					local truth = self:_call(case_fn, ctx, entry.state, "variable", "case read false", entry.id)
					if truth and won == 0 then
						won = c
					end
				end
			end

			local case = won > 0 and record.binding.cases and record.binding.cases[won]
			local case_value = nil
			if case then
				case_value = slot_value(case, values, record, self)
			end
			if case_value ~= nil then
				value, winner = case_value, won
			end
		end
		entry.winner = winner
		if value == nil then
			value = Variables.user_value(record, self.variable_values)
		end
		if value == nil then
			value = slot_value(record.binding, values, record, self)
		end
		values[entry.id] = value
	end
end

---@param ctx Context
function Block:run_script(ctx)
	local timing = eval_stats.timing
	local started = timing and eval_stats.clock()
	local fn = self._script_fn
	if fn then
		self:_call(fn, ctx, self.state, "script", "block script skipped")
	end
	self:_run_variables(ctx)
	if timing then
		local scripts = eval_stats.scripts
		scripts[self] = (scripts[self] or 0) + (eval_stats.clock() - started)
	end
end

---@param compiled CompiledEvent
---@param value any
---@param now number
---@return boolean
local function event_fires(compiled, value, now)
	local event = compiled.event
	local fired
	if compiled.signal and event.edge ~= "false" then

		fired = compiled.seeded and value ~= nil and value ~= false and value ~= 0
		compiled.last = value
	elseif event.edge == "changes" then
		fired = compiled.seeded and value ~= compiled.last
		compiled.last = value
	else
		local wanted = (value and true or false) == (event.edge ~= "false")
		local hold = event.delay
		local held = wanted
		if hold then
			local scratch = compiled.hold
			if not compiled.seeded and wanted then

				scratch.true_since = now - hold
			end
			held = hold_truth(scratch, wanted, now, hold, nil)
		end
		fired = compiled.seeded and held and not compiled.last
		compiled.last = held
	end
	compiled.seeded = true
	if not fired then
		return false
	end
	local cooldown = event.cooldown
	if cooldown and compiled.fired_at and (now - compiled.fired_at) < cooldown then
		return false
	end
	compiled.fired_at = now
	return true
end

local ENTER_RETRY_SECONDS = 1

---@param compiled CompiledEvent
---@param hold_only boolean
---@param now number
---@param values table<string, any>  the block's variable values
local function enter_event(compiled, hold_only, now, values)
	if compiled.active or (compiled.retry_at and now < compiled.retry_at) then
		return
	end
	compiled.handles = Events.enter(compiled.event, hold_only, compiled.on_sound, compiled.on_stop, values)
	compiled.active = compiled.handles ~= nil
	compiled.retry_at = not compiled.active and (now + ENTER_RETRY_SECONDS) or nil
end

---@param compiled CompiledEvent
local function leave_event(compiled)
	if compiled.active then
		compiled.active = false
		Events.exit(compiled.handles)
		compiled.handles = nil
	end
	compiled.retry_at = nil
	compiled.open = nil
	drop_pending(compiled, true)
end

---@param compiled CompiledEvent
---@param now number
---@param values table<string, any>  the block's variable values
local function drain_event(compiled, now, values)
	local pending = compiled.pending
	if pending and pending[1] then
		Events.drain(pending, now, values)
	end
end

---@param compiled CompiledEvent
---@param muted boolean
---@param now number
---@param values table<string, any>  the block's variable values
local function keep_entered(compiled, muted, now, values)
	if muted then
		leave_event(compiled)
		return
	end
	enter_event(compiled, true, now, values)
	Events.vouch(compiled.handles)
	drain_event(compiled, now, values)
end

function Block:_release_events()
	local events = self._events
	if not events then
		return
	end
	for i = 1, #events do
		leave_event(events[i])
	end
	self._events_shown = nil
end

---@param ctx Context
---@param hidden boolean|nil  the block's conditions are hiding it
function Block:_run_events(ctx, hidden)
	local events = self._events
	if not events then
		return
	end
	local values = rawget(self._env, "__hud_studio_variables")
	local now = ctx.t or 0
	local editor_muted = mod.hud_studio_editor_active == true
	for i = 1, #events do
		local compiled = events[i]
		local event = compiled.event
		local fn = compiled.fn
		local value = nil
		if fn then
			value = self:_call(fn, ctx, compiled.state, "event", "event skipped")
		end
		local muted = editor_muted or (hidden == true and not event.run_hidden)
		if compiled.on_sound then

			compiled.now = now
			keep_entered(compiled, muted or (fn ~= nil and not value), now, values)
		elseif event.edge == Events.EDGE_HELD then
			local held = value and true or false
			if event.delay or event.linger then
				held = hold_truth(compiled.hold, held, now, event.delay, event.linger)
			end
			if held and not muted then
				if not compiled.open then
					compiled.open = true
					compiled.pending = Events.schedule(event, now, compiled.pending, true, true, values)
				end
				enter_event(compiled, false, now, values)

				Events.vouch(compiled.handles)
				drain_event(compiled, now, values)
			else
				leave_event(compiled)
			end
		else
			keep_entered(compiled, muted, now, values)
			if event_fires(compiled, value, now) and not muted then
				compiled.pending = Events.schedule(event, now, compiled.pending, nil, nil, values)
			end
		end
	end
end

---@param ctx Context
---@return boolean|nil
function Block:_run_visible_fn(ctx)
	local fn = self._visible_fn
	if not fn then
		return nil
	end
	local result = self:_call(fn, ctx, self._visible_state, "visible", "block treated visible")
	if result == nil then
		return nil
	end
	return result and true or false
end

---@param ctx Context
function Block:_feed_watched_rules(ctx)
	if self._visible_fn and Conditions.is_watched(Visibility.block_conditions(self)) then
		self:_run_visible_fn(ctx)
	end
end

---@return "eye"|"gamemodes"|"classes"|"players"|nil
function Block:hidden_by()
	return self._hidden_by
end

---@param ctx Context
---@return boolean
function Block:_compute_visible(ctx)
	if self._missing_requires then
		self._block_fade = 0
		self:_release_events()
		return false
	end

	self._env.became_visible = self._became_visible == true

	if self.opacity then
		self:_step_opacity(ctx)
	end
	local on = self.visible and self.visible.on
	if on == false then
		self._hidden_by = "eye"
		self:_release_events()
		self:_feed_watched_rules(ctx)
		return self:_step_block_fade(ctx, false)
	end
	if on == true then
		self._hidden_by = nil
		self:run_script(ctx)
		self:_run_events(ctx)
		self:_feed_watched_rules(ctx)
		self:_step_block_fade(ctx, true)
		return true
	end
	local failed = failed_filter(self, ctx)
	if failed then
		self._hidden_by = failed
		self:_release_events()
		self:_feed_watched_rules(ctx)
		return self:_step_block_fade(ctx, false)
	end

	self:run_script(ctx)

	local visible = passes_players(self.players)
	if visible then
		self._hidden_by = nil
		local result = self:_run_visible_fn(ctx)
		if result ~= nil then
			visible = result
		end
	else
		self._hidden_by = "players"
		self:_feed_watched_rules(ctx)
	end

	local tr = self.transition
	if tr and (tr.delay or tr.linger) and (self._visible_fn or self.players) then
		visible = hold_truth(self._visible_hold, visible, ctx.t or 0, tr.delay, tr.linger)
	end

	local was_shown = self._events_shown
	self._events_shown = visible
	self:_run_events(ctx, not (visible or was_shown))
	return self:_step_block_fade(ctx, visible)
end

---@param ctx Context
---@return number dx, number dy
function Block:_compute_shift(ctx)
	if not self._shift_fn then
		return 0, 0
	end

	self._env.became_visible = self._became_visible == true
	local result = self:_call(self._shift_fn, ctx, self._shift_state, "shift", "block left at origin")

	if type(result) ~= "table" then
		return 0, 0
	end
	local dx, dy = result[1], result[2]
	if type(dx) ~= "number" or dx ~= dx then
		dx = 0
	end
	if type(dy) ~= "number" or dy ~= dy then
		dy = 0
	end
	return dx, dy
end

---@param ctx Context
---@return number
function Block:_compute_scale(ctx)
	local rec = self.scale
	if not rec then
		return 1
	end

	local static = rec.value
	if type(static) ~= "number" then
		static = 1
	end

	if self._scale_fn then
		self._env.became_visible = self._became_visible == true
		local result = self:_call(self._scale_fn, ctx, self._scale_state, "scale", "block left unzoomed")
		if type(result) == "number" then
			static = result
		end
	end

	if static ~= static then

		return 1
	end
	if static < SCALE_MIN then
		return SCALE_MIN
	end
	if static > SCALE_MAX then
		return SCALE_MAX
	end
	return static
end

---@param ctx Context
---@return number
function Block:get_scale(ctx)
	local scale = self:_compute_scale(ctx)
	self._scale_now = scale
	return scale
end

---@param ctx Context
---@return number dx, number dy
function Block:get_shift(ctx)
	local dx, dy = self:_compute_shift(ctx)
	self._shift_x_now, self._shift_y_now = dx, dy
	return dx, dy
end

---@param ctx Context
---@param target boolean
---@return boolean
function Block:_step_block_fade(ctx, target)
	if ctx.force_shown then
		self._block_fade = 1
		return target
	end

	local fade = self._block_fade
	if fade == nil then
		fade = target and 1 or 0
	end
	fade = step_toward(fade, target and 1 or 0, ctx.dt, fade_duration(self.transition, target))
	self._block_fade = fade
	if fade ~= (target and 1 or 0) then
		self._fading = true
	end
	return fade > 0
end

function Block:hold_shown()
	self._block_fade = 1
end

---@param ctx Context
---@return boolean
function Block:is_visible(ctx)
	local visible = self:_compute_visible(ctx)
	self._visible_now = visible
	return visible
end

---@param node Node
---@param visible_fn function?
local function feed_watched_rules(node, visible_fn)
	if visible_fn and Conditions.is_watched(Visibility.node_conditions(node)) then
		safe_call(visible_fn)
	end
end

---@param node Node
---@param visible_fn function?
---@param ctx Context
---@return boolean visible
---@return boolean runaway   the visibility predicate was aborted as a runaway (caller logs it)
---@return string? err       the predicate's runtime error, if it raised (caller records it)
---@return boolean ran       the predicate ran (live, not just fed to the Condition Builder)
local function node_is_visible(node, visible_fn, hold, now, ctx)
	local style = node.style
	local on = style and style.visible
	if on == false then
		feed_watched_rules(node, visible_fn)
		return false, false, nil
	end
	if on ~= true and failed_filter(node, ctx) then
		feed_watched_rules(node, visible_fn)
		return false, false, nil
	end
	local players = node.players
	if on == true or not (visible_fn or players) then
		feed_watched_rules(node, visible_fn)
		return true, false, nil
	end

	local visible = passes_players(players)
	local runaway, err, ran = false, nil, false
	if not visible then
		feed_watched_rules(node, visible_fn)
	elseif visible_fn then
		local result
		result, runaway, err = safe_call(visible_fn)
		ran = true

		visible = result == nil or (result and true or false)
	end

	local tr = style and style.transition
	if tr and (tr.delay or tr.linger) then
		visible = hold_truth(hold, visible, now, tr.delay, tr.linger)
	end
	return visible, runaway or false, err, ran
end

---@param on_screen boolean  the block's last tick left it drawn
---@param anim_tick boolean?  this frame is a canvas animation tick
---@return boolean
function Block:needs_frame(on_screen, anim_tick)
	if self._force_tick == true then
		return true
	end
	if not on_screen then
		return false
	end
	local cap = self.rate_cap
	if cap == "data" then
		return false
	end
	if cap == "animation" then
		return anim_tick == true and (self._has_frame_nodes == true or self._has_animation_nodes == true)
	end
	return self._has_frame_nodes == true or (anim_tick == true and self._has_animation_nodes == true)
end

---@param on_screen boolean
---@param anim_tick boolean
---@param data_tick boolean
---@return string?
function Block:visit_reason(on_screen, anim_tick, data_tick)
	if self._force_tick == true then
		return "forced"
	end
	if anim_tick and self:ticks_fast() then
		if self._block_code == true then
			return "block code"
		end
		return self._timed_events == true and "timed events" or "fading"
	end
	if self:needs_frame(on_screen, anim_tick) then
		return self._has_frame_nodes == true and "frame nodes" or "animation nodes"
	end
	if data_tick then
		return "data tick"
	end
	return nil
end

---@param settled boolean?  ignore fades (the rate between fades)
---@return boolean
function Block:ticks_fast(settled)
	if self.rate_cap == "data" then
		return false
	end
	return self._block_code == true or self._timed_events == true or (not settled and self._fading == true)
end

---@param canvas_tick boolean
---@param data_tick boolean
---@return boolean due
---@return boolean fast
function Block:tick_due(canvas_tick, data_tick)
	local fast = self:ticks_fast()
	if self._force_tick == true then
		return true, fast
	end
	return canvas_tick and (fast or data_tick), fast
end

---@return { data: integer, animation: integer, frame: integer }?
function Block:present_counts()
	return self._present
end

---@param clock number
---@param fallback number
---@return number
function Block:begin_tick(clock, fallback)
	local last = self._tick_clock
	self._tick_clock = clock
	self._force_tick = false
	self._fading = false
	if last == nil then
		return fallback
	end
	return clock - last
end

function Block:force_visit()
	self._force_tick = true
	self._force_nodes = true
end

---@param node table
---@return boolean
function Block:has_node(node)
	return self._node_index ~= nil and self._node_index[node] ~= nil
end

function Block:suspend_nodes()
	if not self._nodes_suspended then
		self._nodes_suspended = true
		local states = self._state
		for i = 1, states and #states or 0 do
			states[i][UPDATE_NOW] = nil
		end
		local drawn = self._node_drawn
		for i = 1, drawn and #self.nodes or 0 do
			drawn[i] = false
		end
		self._drawn = false
		self._became_visible = false
	end
	self._force_nodes = true
	local clocks = self._node_clock
	if clocks then
		for i in pairs(clocks) do
			clocks[i] = nil
		end
	end
end

---@class EvalPace
---@field block_tick boolean   block-level work ran this frame
---@field block_dt number      time since the block's previous tick (block_tick only)
---@field anim_tick boolean?   this frame is a canvas animation tick
---@field clock number?        canvas clock, for animation-rate node dt
---@field frame_dt number      this frame's dt
---@field animation_hz number
---@field data_hz number
---@field force boolean        run every node regardless of its timer

---@param i integer
---@param node Node
---@param dt number
---@return boolean
function Block:_step_idle_node(i, node, dt)
	local result = self._scratch_out[i]
	local target = self._vis_target[i]
	if result.hidden then
		return target == false
	end
	if result.values == nil then
		return false
	end
	local tr = node.style and node.style.transition
	local fade = step_toward(self._fade[i] or 0, target and 1 or 0, dt, fade_duration(tr, target))
	self._fade[i] = fade
	if fade ~= (target and 1 or 0) then
		self._fading = true
	end
	if not target and fade <= 0 then

		self._node_drawn[i] = false
		result.hidden = true
		result.values = nil
		result.style = nil
		result.node_fade = nil
	else
		local node_fade = ease_value(fade, tr and tr.ease)
		if self._opacity_target[i] ~= nil then
			node_fade = node_fade * self:_step_node_opacity(i, dt, tr, true)
		end
		result.node_fade = node_fade
	end
	return true
end

---@param self Block
---@param fn function
---@param node Node
---@param field string
---@param timing boolean
---@param fallback string  what the node does instead of a runaway's result
---@return any result  nil on any failure
local function run_field(self, fn, node, field, timing, fallback)
	local result, runaway, err
	if timing then
		local clock = eval_stats.clock
		local started = clock()
		result, runaway, err = safe_call(fn)
		record_binding(fn, self, node, field, clock() - started)
	else
		result, runaway, err = safe_call(fn)
	end

	local errors = self._runtime_errors
	if err ~= nil or errors[fn] ~= nil then
		errors[fn] = err
	end
	if runaway and self:_report_runaway(fn) then
		mod.dl.log.error(
			"%s aborted: runaway loop / unbounded recursion -- %s",
			node_log_prefix(self.name, node, field),
			fallback
		)
	end
	return result
end

---@param ctx Context
---@param pace EvalPace?
---@return table<integer, { values: table?, style: table?, hidden: boolean? }>
function Block:evaluate(ctx, pace)
	local out = self._out
	local env = self._env

	env.t = ctx.t
	env.block = Sandbox.block_view(self)
	local ctx_dt = ctx.dt
	local ctx_t = ctx.t or 0
	local force_nodes = ctx.force_nodes
	local force = self._force_nodes == true or (pace ~= nil and pace.force == true)
	self._force_nodes = false
	self._nodes_suspended = false
	local block_tick = pace == nil or pace.block_tick

	if block_tick then
		self._became_visible = self._drawn ~= true
		self._drawn = true
	end

	local nodes = self.nodes
	local visible_ran = self._visible_ran
	local node_drawn = self._node_drawn
	local timers = self._node_timers
	local tiers = self._node_tier
	local static, settled = self._static, self._settled
	local scratch_out, scratch_values = self._scratch_out, self._scratch_values
	local value_keys, value_key_sets = self._value_keys, self._value_key_set
	local value_fns_by_node, value_lists = self._value_fns, self._value_list
	local baked_lists = self._baked_list
	local style_fns, knob_sets = self._style_fns, self._style_knob_set
	local compose_fns = self._compose
	local states, holds = self._state, self._hold
	local fades, vis_target, opacity_target = self._fade, self._vis_target, self._opacity_target
	local cap = self.rate_cap

	local fade_dt = pace and (pace.block_tick and pace.block_dt or 0) or ctx_dt
	local anim_tick = pace ~= nil and (pace.anim_tick == true or pace.block_tick)
	local now = pace and pace.clock
	local node_clock = self._node_clock

	local order = (not block_tick and not force) and self._between_index or nil
	local count = order and #order or #nodes

	local editor_active = mod.hud_studio_editor_active == true
	local timing = eval_stats.timing
	local updated = 0

	local present = self._present
	if timing and block_tick then
		if not present then
			present = { data = 0, animation = 0, frame = 0 }
			self._present = present
		end
		present.data, present.animation, present.frame = 0, 0, 0
	end

	for k = 1, count do
		local i = order and order[k] or k
		local node = nodes[i]

		local node_fade_dt = nil

		if static[i] and settled[i] and not editor_active then
			out[i] = scratch_out[i]
			goto continue
		end

		if pace then

			local tier = tiers[i]
			local hz
			if tier == "data" then
				hz = pace.data_hz
			elseif tier == "frame" then
				hz = EVERY_FRAME
			else
				hz = pace.animation_hz
			end
			if cap == "data" and hz > pace.data_hz then
				hz = pace.data_hz
				tier = "data"
			elseif cap == "animation" and hz > pace.animation_hz then
				hz = pace.animation_hz
				tier = "animation"
			end
			if timing and block_tick then
				present[tier] = present[tier] + 1
			end
			local due, node_dt
			if hz == EVERY_FRAME then
				due, node_dt = pacing_due(timers[i], pace.frame_dt, hz, force)
			elseif hz >= pace.animation_hz then

				due = anim_tick or force
				if due then
					local last = now and node_clock[i]
					node_dt = last and (now - last) or (block_tick and pace.block_dt or pace.frame_dt)
					node_clock[i] = now
					node_fade_dt = node_dt
					pacing_reset(timers[i])
				end
			elseif block_tick or force then

				due, node_dt = pacing_due(timers[i], block_tick and pace.block_dt or 0, hz, force)
			else
				due = false
			end
			if not due then
				if not block_tick or self:_step_idle_node(i, node, fade_dt) then
					out[i] = scratch_out[i]
					goto continue
				end
				node_dt = timers[i].elapsed
				pacing_reset(timers[i])
			end

			env.dt = node_dt
			ctx.dt = node_dt
			if timing then
				eval_stats.updates[tier] = eval_stats.updates[tier] + 1
				updated = updated + 1
			end
		else
			env.dt = ctx_dt
		end

		local state = states[i]
		node_update_serial = node_update_serial + 1
		state[UPDATE_PREV] = state[UPDATE_NOW]
		state[UPDATE_NOW] = node_update_serial
		env.state = state
		env.node = Sandbox.node_view(self, node)

		local value_fns = value_fns_by_node[i]
		local visible_fn = value_fns and value_fns.visible

		local ran_on = visible_ran[i]
		env.became_visible = ran_on == nil or (ran_on ~= state[UPDATE_PREV] and ran_on ~= state[UPDATE_NOW])

		local visible, vis_runaway, vis_err, vis_ran
		if timing and visible_fn then
			local clock = eval_stats.clock
			local started = clock()
			visible, vis_runaway, vis_err, vis_ran = node_is_visible(node, visible_fn, holds[i], ctx_t, ctx)
			record_binding(visible_fn, self, node, "visible", clock() - started)
		else
			visible, vis_runaway, vis_err, vis_ran = node_is_visible(node, visible_fn, holds[i], ctx_t, ctx)
		end
		if vis_ran then
			visible_ran[i] = state[UPDATE_NOW]
		end
		if visible_fn then
			self:_note_runtime_error(visible_fn, vis_err)
			if vis_runaway and self:_report_runaway(visible_fn) then
				mod.dl.log.error(
					"%s aborted: runaway loop / unbounded recursion -- node treated visible",
					node_log_prefix(self.name, node, "visible")
				)
			end
		end
		local fade = fades[i] or 0
		local forced = force_nodes ~= nil and force_nodes[node] == true
		if not visible and forced then
			visible = true

			fade = 1
		end

		local tr = node.style and node.style.transition
		fade = step_toward(fade, visible and 1 or 0, node_fade_dt or fade_dt, fade_duration(tr, visible))
		fades[i] = fade
		vis_target[i] = visible
		if not node_fade_dt and fade ~= (visible and 1 or 0) then
			self._fading = true
		end

		local result = scratch_out[i]

		if not visible and fade <= 0 then
			node_drawn[i] = false

			result.hidden = true
			result.values = nil
			result.style = nil
			result.node_fade = nil
			out[i] = result

			if static[i] then
				settled[i] = true
			end
		else

			env.became_visible = node_drawn[i] ~= true
			node_drawn[i] = true

			local values = scratch_values[i]
			local keys = value_keys[i]
			local key_set = value_key_sets[i]
			for ki = 1, #keys do
				values[keys[ki]] = nil
			end

			for key, v in pairs(node.values or EMPTY) do
				if not key_set[key] then
					key_set[key] = true
					keys[#keys + 1] = key
				end
				values[key] = v
			end
			local baked = baked_lists[i]
			if baked then
				local constants, user_values = self._constant_variables, self.variable_values
				for b = 1, #baked, 2 do
					local binding = baked[b + 1]
					local value = constant_value(binding.variable, constants, user_values)
					if value ~= nil then
						values[baked[b]] = fade_read(value, binding)
					end
				end
			end
			local list = value_lists[i]
			if list then
				for f = 1, #list, 2 do
					local computed = run_field(self, list[f + 1], node, list[f], timing, "using fallback")
					if computed ~= nil then
						values[list[f]] = computed
					end
				end
			end

			local style_patch = nil
			local style_fn = style_fns[i]
			if style_fn then
				env.values = values
				env.value = values.value
				style_patch = run_field(self, style_fn, node, "style", timing, "style patch dropped")

				env.values, env.value = nil, nil

				local knob_set = style_patch and knob_sets[i]
				if knob_set then
					for key in pairs(style_patch) do
						if knob_set[key] then
							values[key] = nil
						end
					end
				end
			end

			if auditing then
				audit_scratch_keys(self.name, node, values, key_set)
			end

			local compose = compose_fns[i]
			if compose then
				compose(node, values, style_patch)
			end

			result.hidden = nil
			result.values = values
			result.style = style_patch

			local node_fade = ease_value(fade, tr and tr.ease)
			local opacity = values.opacity
			if opacity ~= nil then
				opacity_target[i] = unit_opacity(opacity)
				node_fade = node_fade * self:_step_node_opacity(i, node_fade_dt or fade_dt, tr, node_fade_dt == nil)
			elseif opacity_target[i] ~= nil then
				opacity_target[i], self._node_opacity[i] = nil, nil
			end
			result.node_fade = node_fade
			out[i] = result

			if static[i] and fade >= 1 and not forced then
				settled[i] = true
			end
		end

		::continue::
	end

	ctx.dt = ctx_dt
	if timing and pace then
		local entry = eval_stats.blocks[self]
		if entry then
			entry.updates = (entry.updates or 0) + updated
		end
	end
	env.state, env.values, env.value = nil, nil, nil
	env.t, env.dt = nil, nil
	env.block, env.node = nil, nil

	env.became_visible = false
	return out
end

---@param self Block
---@param compile_error string?
---@param fn function?
---@return string?
local function fn_error(self, compile_error, fn)
	return compile_error or (fn and self._runtime_errors[fn]) or nil
end

---@param node Node|nil
---@param field string|nil   node bindings: the value field name, "<field>/current|max", or "style"
---@return string?
function Block:binding_error(node, field)
	if node == nil then

		if field == "script" then
			return self:script_error()
		end
		if field == "scale" then
			return self:scale_error()
		end
		if field == "shift" then
			return self:shift_error()
		end

		if field == "opacity" or (field and field:sub(1, 8) == "opacity/") then
			return self:opacity_error()
		end

		if field and field:sub(1, 6) == "event/" then
			local index, operand = field:match("^event/(%d+)/?(.*)$")
			index = tonumber(index)
			local errors = self._event_errors and self._event_errors[index]
			if operand ~= "" then
				return errors and errors.rows and errors.rows[operand] or nil
			end
			return fn_error(self, errors and errors.compile, self._event_fns[index])
		end

		if field and field:sub(1, 9) == "variable/" then
			local id, case, operand = field:match("^variable/([^/]+)/case/(%d+)/(.+)$")
			if id then
				local by_case = self._variable_case_errors and self._variable_case_errors[id]
				local errors = by_case and by_case[tonumber(case)]
				return errors and errors[operand] or nil
			end
			return self:variable_error(field:sub(10))
		end

		if field and self._visible_row_errors then
			return self._visible_row_errors[field]
		end
		return fn_error(self, self._visible_error, self._visible_fn)
	end

	local per_node = self._compile_errors[node]
	if per_node and per_node[field] then
		return per_node[field]
	end

	local i = self._node_index[node]
	if not i then
		return nil
	end
	local fn
	if field == "style" then
		fn = self._style_fns[i]
	else
		local fns = self._value_fns[i]
		fn = fns and fns[field]
	end
	return fn and self._runtime_errors[fn] or nil
end

---@return string?
function Block:script_error()
	return fn_error(self, self._script_error, self._script_fn)
end

---@param id string
---@return string?
function Block:variable_error(id)
	local compile_error = self._variable_errors and self._variable_errors[id]
	if compile_error then
		return compile_error
	end
	local compiled = self._variables
	for i = 1, #(compiled or EMPTY) do
		if compiled[i].id == id then
			local fn = compiled[i].fn
			return fn and self._runtime_errors[fn] or nil
		end
	end
	return nil
end

---@return string?
function Block:variables_error()
	local compiled = self._variables
	for i = 1, #(compiled or EMPTY) do
		local err = self:variable_error(compiled[i].id)
		if err then
			return err
		end
	end
	return nil
end

---@param id string
---@return any
function Block:variable_value(id)
	return rawget(self._env, "__hud_studio_variables")[id]
end

---@param id string
---@return any
function Block:group_value(id)
	local Session = mod.hud_studio_session
	local folder = self.folder
	if not (Session and folder) then
		return nil
	end
	return Variables.group_value(Session.folder_record(folder), id)
end

---@param id string
---@return integer
function Block:variable_winner(id)
	local compiled = self._variables
	for i = 1, #(compiled or EMPTY) do
		if compiled[i].id == id then
			return compiled[i].winner or 0
		end
	end
	return 0
end

---@return string[]?
function Block:required_mods()
	return self.requires or (self.origin and self.origin.requires) or nil
end

---@return string[]?
function Block:missing_requires()
	return self._missing_requires
end

---@return boolean changed
function Block:refresh_requires()
	local missing = mod.missing_required_mods(self:required_mods())
	missing = (missing and #missing > 0) and missing or nil
	local was = self._missing_requires
	self._missing_requires = missing
	return (was ~= nil) ~= (missing ~= nil)
end

---@return string?
function Block:requires_error()
	local missing = self._missing_requires
	if not missing then
		return nil
	end
	return "requires a mod that is not installed or is switched off: " .. table.concat(missing, ", ")
end

---@return string?
function Block:scale_error()
	return fn_error(self, self._scale_error, self._scale_fn)
end

---@return string?
function Block:shift_error()
	return fn_error(self, self._shift_error, self._shift_fn)
end

---@return string?
function Block:opacity_error()
	return fn_error(self, self._opacity_error, self._opacity_fn)
end

---@return string?
function Block:events_error()
	for _, errors in pairs(self._event_errors or EMPTY) do
		if errors.compile then
			return errors.compile
		end
		for _, err in pairs(errors.rows or EMPTY) do
			return err
		end
	end
	for _, fn in pairs(self._event_fns) do
		if self._runtime_errors[fn] then
			return self._runtime_errors[fn]
		end
	end
	return nil
end

---@param node Node|nil
---@return string?
function Block:row_error(node)
	if node == nil then

		return self:requires_error()
			or self:binding_error(nil)
			or self:script_error()
			or self:scale_error()
			or self:shift_error()
			or self:opacity_error()
			or self:events_error()
			or self:variables_error()
	end

	local per_node = self._compile_errors[node]
	if per_node then

		for _, err in pairs(per_node) do
			return err
		end
	end

	local i = self._node_index[node]
	if not i then
		return nil
	end
	local fns = self._value_fns[i]
	if fns then
		for _, fn in pairs(fns) do
			local err = self._runtime_errors[fn]
			if err then
				return err
			end
		end
	end
	local style_fn = self._style_fns[i]
	return style_fn and self._runtime_errors[style_fn] or nil
end

mod.hud_studio_block = Block

return Block
