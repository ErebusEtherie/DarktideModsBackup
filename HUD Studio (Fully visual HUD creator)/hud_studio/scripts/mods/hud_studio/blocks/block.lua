---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block then
	return mod.hud_studio_block
end

local Compiler = mod:core(mod.hud_studio_compiler, "engine/compiler")
local Sandbox = mod:core(mod.hud_studio_sandbox, "engine/sandbox")
local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local NodeRegistry = mod:core(mod.hud_studio_node_registry, "blocks/registry")
local Thresholds = mod:core(mod.hud_studio_thresholds, "blocks/thresholds")
local Conditions = mod:core(mod.hud_studio_conditions, "blocks/conditions")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")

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
---@field shift Binding?                                block-level offset DELTA { kind = "fixed"|"code", body? }; nil == no delta
---@field _shift_fn function?                           compiled block-offset resolver (code kind only)
---@field _shift_error string?                          the offset code's compile error, if it failed
---@field _shift_state table                            block-offset code's persistent scratch
---@field opacity Binding?                                block-level opacity { kind = "fixed"|"code"|"thresholds", value?, body?, thresholds? }
---@field _opacity_fn function?                           compiled block-opacity resolver (code / thresholds mode)
---@field _opacity_error string?                          opacity code's compile error
---@field _opacity_state table                            block-opacity code's persistent scratch
---@field _scale_now number?                            the zoom this frame, as BlockView reads it back
---@field _shift_x_now number?                           this frame's offset delta x (BlockView)
---@field _shift_y_now number?                           this frame's offset delta y (BlockView)
---@field _visible_now boolean?                          whether the block drew this frame (BlockView)
---@field _opacity number?                                the eased opacity actually in force (nil == never stepped)
---@field transition { fade_in: number?, fade_out: number?, ease: string? }?  block-level fade in/out
---@field _block_fade number                             current block fade (0..1)
---@field _fade table<integer, number>                   per-node fade state (0..1)
---@field origin BlockOrigin?                            present == shipped by a mod; its content is that author's
---@field _missing_requires string[]?                     mod ids origin.requires named that are not loaded / enabled; present == the block is switched off (see requires_error)
---@field script { body: string? }?                      block script: code run once per frame, before everything else
---@field state table                                    the block script's scratch, readable from every binding as block.state
---@field _script_fn function?                            compiled block script
---@field _script_error string?                           the block script's compile error
local Block = {}
Block.__index = Block

local EMPTY = {}

Block.SCALE_MIN = SCALE_MIN
Block.SCALE_MAX = SCALE_MAX

Block.SCALE_DEFAULT = 1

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

Block.SCALE_ANCHOR_DEFAULT = Block.SCALE_ANCHORS[2] 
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

Block.content_box = content_box

---@param block Block
---@return number ax, number ay
function Block.scale_anchor_point(block)
	local anchor = block.scale_anchor
	if anchor == nil or anchor == "origin" then
		return 0, 0
	end
	local x0, y0, x1, y1 = content_box(block)
	local cx, cy = (x0 + x1) * 0.5, (y0 + y1) * 0.5
	if anchor == "center" then
		return cx, cy
	elseif anchor == "top" then
		return cx, y0
	elseif anchor == "bottom" then
		return cx, y1
	elseif anchor == "left" then
		return x0, cy
	elseif anchor == "right" then
		return x1, cy
	elseif anchor == "top_left" then
		return x0, y0
	elseif anchor == "top_right" then
		return x1, y0
	elseif anchor == "bottom_left" then
		return x0, y1
	elseif anchor == "bottom_right" then
		return x1, y1
	end

	return 0, 0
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

---@param data BlockData
---@return Block
function Block.new(data)
	local self = setmetatable({}, Block)
	self.name = data.name
	self.label = data.label
	self.offset = data.offset or { 0, 0 }
	self.nodes = data.nodes or {}

	self.visible = data.visible

	self.scale = data.scale

	self.scale_anchor = data.scale_anchor

	self.screen_anchor = data.screen_anchor

	self.shift = data.shift

	self.opacity = data.opacity

	self.transition = data.transition

	self.script = data.script

	self.gamemodes = data.gamemodes
	self.classes = data.classes

	self.players = data.players

	self.folder = data.folder

	self.deleted_nodes = Schema.sanitize_deleted_nodes(data.deleted_nodes)
	data.deleted_nodes = self.deleted_nodes

	self.trashed_from = data.trashed_from

	self.origin = data.origin

	self.grid_rows = data.grid_rows
	self.grid_cols = data.grid_cols

	self.requires = data.requires
	self.summary = data.summary
	self.mod_version = data.mod_version
	self.tags = data.tags
	self.export_mod = data.export_mod
	self._env = Sandbox.build()
	self._value_fns = {}
	self._style_fns = {}
	self._style_knob_set = {}
	self._fade = {}
	self._block_fade = 1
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

local LOG_METHODS = { "echo", "notify", "info", "warning", "error", "debug" }

local function inject_log_context(source, prefix)
	if not source or not source:find("mod%s*:%s*%a") then
		return source
	end
	local plit = string.format("%q", prefix)
	for _, m in ipairs(LOG_METHODS) do
		local mlit = string.format("%q", m)
		source = source:gsub("%f[%w_]mod%s*:%s*" .. m .. "%s*%(%s*%)", function()
			return "__hud_studio_log(" .. mlit .. ", " .. plit .. ")"
		end)
		source = source:gsub("%f[%w_]mod%s*:%s*" .. m .. "%s*%(", function()
			return "__hud_studio_log(" .. mlit .. ", " .. plit .. ", "
		end)
	end
	return source
end

local function node_log_prefix(block_name, node, field)
	return "[" .. block_name .. ":" .. tostring(node.id or node.type or "?") .. ":" .. field .. "]"
end

local compile_conditions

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

		local source, compiled = binding.source, Registry.compile_field(binding.field)
		return function()
			return Registry.resolve_compiled(source, compiled)
		end
	elseif binding.kind == "code" then
		local source = wrap_code(binding.body, result_var, init)
		if log_prefix then
			source = inject_log_context(source, log_prefix)
		end

		local fn, err = Compiler.compile(source, name, env)
		if fn then
			return Compiler.bind(fn, env)
		end
		mod.dl.log.error("binding compile failed (%s): %s", name, tostring(err))
		return nil, tostring(err)
	end
	return nil
end

---@param binding Binding|nil
---@param read_static fun(): any
---@return fun(raw: boolean?): any, string?, table<string, string>?
local function compile_threshold_input(binding, read_static, env, name, result_var, log_prefix)
	if binding and binding.kind == "conditions" then
		local fn, row_errors = compile_conditions(binding, env, name, log_prefix)
		return fn or read_static, nil, row_errors
	end
	if binding and (binding.kind == "source" or binding.kind == "code") then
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
---@return function?, table<string, string>?
local function compile_thresholds(binding, node, env, name, log_prefix)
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

	local current_fn, current_err, current_rows =
		compile_threshold_input(current_binding, read_current, env, name .. ".current", "current", log_prefix)
	local max_fn, max_err, max_rows =
		compile_threshold_input(max_binding, read_max, env, name .. ".max", "max", log_prefix)

	local bool_current_fn, bool_current_err = current_fn, nil
	local bool_current_rows = current_rows
	if mirror then
		bool_current_fn, bool_current_err, bool_current_rows = compile_threshold_input(spec.current, function()
			local rec = spec.current
			return rec and rec.value
		end, env, name .. ".boolean_current", "current", log_prefix)
	end

	if current_err or max_err or bool_current_err then
		errors = { current = current_err or bool_current_err, max = max_err }
	end

	nest("current", bool_current_rows or current_rows)
	nest("max", max_rows)

	return function()
		local payload = Thresholds.payload(spec)
		local key, default = payload.key, payload.default
		local scale = spec.scale
		if scale == "boolean" then

			return Thresholds.bool_value_at(list, bool_current_fn(true), key, default)
		elseif scale == "number" then
			return Thresholds.value_at(list, Thresholds.value(current_fn()), key, default)
		end
		return Thresholds.value_at(list, Thresholds.pct(current_fn(), max_fn()), key, default)
	end,
		errors
end

---@param row table          the spec row owning the slot
---@param slot "lhs"|"rhs"|"rhs2"
---@return function, string?
local function compile_operand(row, slot, env, name, log_prefix)
	local binding = row[slot]
	if binding and (binding.kind == "source" or binding.kind == "code") then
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

---@param binding Binding
---@return function?, table<string, string>?

function compile_conditions(binding, env, name, log_prefix)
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

	local scratch = {}

	return function()

		local raw = Conditions.evaluate(rows, env, scratch, Conditions.truth_table(spec, env.t))
		local delay, linger = spec.delay, spec.linger
		if not delay and not linger then
			return raw
		end

		local now = env.t or 0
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
	end,
		errors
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

function Block:recompile()

	Block.arm_budget()
	self._value_fns = {}
	self._style_fns = {}
	self._style_knob_set = {}

	self._value_keys = {}
	self._value_key_set = {}

	self._out = {}
	self._scratch_out = {}
	self._scratch_values = {}

	self.state = {}
	self._visible_state = {}
	self._scale_state = {}
	self._shift_state = {}
	self._opacity_state = {}
	self._state = {}

	self._static = {}
	self._settled = {}

	self._runaway_reported = {}

	self._visible_error = nil
	self._scale_error = nil
	self._shift_error = nil
	self._opacity_error = nil
	self._script_error = nil
	self._compile_errors = {} 
	self._runtime_errors = {} 
	self._node_index = {}

	if self.folder == Schema.TRASH_FOLDER then
		return
	end

	local missing = mod.missing_required_mods(self:required_mods())
	self._missing_requires = (missing and #missing > 0) and missing or nil

	self._script_fn = nil
	local script_body = self.script and self.script.body
	if script_body and script_body:find("%S") then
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

	self._visible_fn = nil

	self._visible_row_errors = nil
	local rec = self.visible
	local kind = rec and rec.kind
	if kind == "code" or kind == "source" then
		self._visible_fn, self._visible_error = compile_binding(
			rec,
			self._env,
			"hud_studio:" .. self.name .. ".visible",
			"visible",
			nil,
			"[" .. self.name .. ":visible]"
		)
	elseif kind == "conditions" then
		self._visible_fn, self._visible_row_errors = compile_conditions(
			rec,
			self._env,
			"hud_studio:" .. self.name .. ".visible",
			"[" .. self.name .. ":visible]"
		)
	end

	self._scale_fn = nil
	local scale_rec = self.scale
	if scale_rec and scale_rec.kind == "code" then
		self._scale_fn, self._scale_error = compile_binding(
			scale_rec,
			self._env,
			"hud_studio:" .. self.name .. ".scale",
			"scale",
			nil,
			"[" .. self.name .. ":scale]"
		)
	end

	self._shift_fn = nil
	local shift_rec = self.shift
	if shift_rec and shift_rec.kind == "code" then
		self._shift_fn, self._shift_error = compile_binding(
			shift_rec,
			self._env,
			"hud_studio:" .. self.name .. ".shift",
			"shift",
			nil,
			"[" .. self.name .. ":shift]"
		)
	end

	self._opacity_fn = nil
	self._opacity_error = nil
	local opacity_rec = self.opacity
	local opacity_kind = opacity_rec and opacity_rec.kind
	if opacity_kind == "code" then
		self._opacity_fn, self._opacity_error = compile_binding(
			opacity_rec,
			self._env,
			"hud_studio:" .. self.name .. ".opacity",
			"opacity",
			nil,
			"[" .. self.name .. ":opacity]"
		)
	elseif opacity_kind == "thresholds" then
		local errors
		self._opacity_fn, errors = compile_thresholds(
			opacity_rec,
			nil,
			self._env,
			"hud_studio:" .. self.name .. ".opacity",
			"[" .. self.name .. ":opacity]"
		)

		self._opacity_error = nil
		if errors then
			for _, err in pairs(errors) do
				self._opacity_error = err
				break
			end
		end
	end

	for i = 1, #self.nodes do
		local node = self.nodes[i]
		self._state[i] = {}
		self._node_index[node] = i

		local callbacks = node.callbacks
		if callbacks then
			if callbacks.value then
				local fns = {}
				for field, binding in pairs(callbacks.value) do

					if field ~= "offset" then
						local name = "hud_studio:" .. node.type .. ".value." .. field
						local log_prefix = node_log_prefix(self.name, node, field)
						if binding.kind == "thresholds" then

							local fn, errors = compile_thresholds(binding, node, self._env, name, log_prefix)
							fns[field] = fn
							if errors then

								for slot, err in pairs(errors) do
									self:_note_compile_error(node, field .. "/" .. slot, err)
								end
							end
						elseif binding.kind == "conditions" then

							local fn, errors = compile_conditions(binding, self._env, name, log_prefix)
							fns[field] = fn
							if errors then
								for slot, err in pairs(errors) do
									self:_note_compile_error(node, field .. "/" .. slot, err)
								end
							end
						else

							local fn, err = compile_binding(binding, self._env, name, field, nil, log_prefix)
							fns[field] = fn
							self:_note_compile_error(node, field, err)
						end
					end
				end
				self._value_fns[i] = fns
			end
			if callbacks.style then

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

				local node_type = NodeRegistry.get(node.type)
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
		for knob in pairs(self._style_knob_set[i] or EMPTY) do
			add_key(knob)
		end
		self._value_keys[i] = keys
		self._value_key_set[i] = key_set
		self._scratch_out[i] = {}
		self._scratch_values[i] = {}

		self._static[i] = self._value_fns[i] == nil and self._style_fns[i] == nil
	end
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
	audit_reported = setmetatable({}, { __mode = "k" })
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

local function safe_call(fn)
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

local function step_fade(fade, target, dt, duration)
	if not duration or duration <= 0 then
		return target and 1 or 0
	end
	if fade == (target and 1 or 0) then
		return fade
	end
	local step = dt / duration
	if target then
		return math.min(fade + step, 1)
	else
		return math.max(fade - step, 0)
	end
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
		return math.min(current + step, target)
	end
	return math.max(current - step, target)
end

---@param ctx Context
---@return boolean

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
					if Registry.resolve_field(player_id, check.field) then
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

function Block:_get_block_fade_in_duration()
	local tr = self.transition
	if tr and tr.fade_in then
		return tr.fade_in
	end
	return nil
end

function Block:_get_block_fade_out_duration()
	local tr = self.transition
	if tr and tr.fade_out then
		return tr.fade_out
	end
	return nil
end

function Block:_get_block_ease()
	local tr = self.transition
	if tr and tr.ease then
		return tr.ease
	end
	return "linear"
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
		local env = self._env
		env.t, env.dt = ctx.t, ctx.dt
		env.block = Sandbox.block_view(self)
		env.state = self._opacity_state
		local result, runaway, err = safe_call(self._opacity_fn)
		env.state, env.block, env.t, env.dt = nil, nil, nil, nil
		self:_note_runtime_error(self._opacity_fn, err)
		if runaway and self:_report_runaway(self._opacity_fn) then
			mod.dl.log.error("[%s:opacity] aborted: runaway loop / unbounded recursion -- block left opaque", self.name)
		end
		if type(result) == "number" then
			static = result
		end
	end

	if static ~= static then
		return 1
	end
	if static < 0 then
		return 0
	end
	if static > 1 then
		return 1
	end
	return static
end

---@param ctx Context
function Block:_step_opacity(ctx)
	local target = self:get_opacity(ctx)
	local current = self._opacity
	if current == nil then
		self._opacity = target
		return
	end

	local duration = (target > current) and self:_get_block_fade_in_duration() or self:_get_block_fade_out_duration()
	self._opacity = step_toward(current, target, ctx.dt, duration)
end

function Block:get_fade_state()
	local eased = ease_value(self._block_fade, self:_get_block_ease())
	local opacity = self._opacity
	if opacity == nil then
		return eased
	end
	return eased * opacity
end

function Block:_passes_filters(ctx)
	local gm = self.gamemodes
	if gm and not gm[ctx.gamemode] then
		return false
	end
	local cl = self.classes
	if cl and not cl[ctx.archetype or ""] then
		return false
	end
	if not passes_players(self.players) then
		return false
	end
	return true
end

---@param ctx Context
function Block:run_script(ctx)
	local fn = self._script_fn
	if not fn then
		return
	end
	local env = self._env
	env.t, env.dt = ctx.t, ctx.dt
	env.block = Sandbox.block_view(self)
	env.state = self.state
	local _, runaway, err = safe_call(fn)
	env.state, env.block, env.t, env.dt = nil, nil, nil, nil
	self:_note_runtime_error(fn, err)
	if runaway and self:_report_runaway(fn) then
		mod.dl.log.error("[%s:script] aborted: runaway loop / unbounded recursion -- block script skipped", self.name)
	end
end

---@param ctx Context
---@return boolean
function Block:_compute_visible(ctx)
	if self._missing_requires then
		self._block_fade = 0
		return false
	end

	if self.opacity then
		self:_step_opacity(ctx)
	end
	local on = self.visible and self.visible.on
	if on == false then
		return self:_step_block_fade(ctx, false)
	end
	if not self:_passes_filters(ctx) then
		return self:_step_block_fade(ctx, false)
	end

	self:run_script(ctx)
	if on == true then
		self:_step_block_fade(ctx, true)
		return true
	end
	local visible = true
	if self._visible_fn then
		local env = self._env
		env.t, env.dt = ctx.t, ctx.dt
		env.block = Sandbox.block_view(self)
		env.state = self._visible_state
		local result, runaway, err = safe_call(self._visible_fn)
		env.state, env.block, env.t, env.dt = nil, nil, nil, nil
		self:_note_runtime_error(self._visible_fn, err)
		if runaway and self:_report_runaway(self._visible_fn) then
			mod.dl.log.error(
				"[%s:visible] aborted: runaway loop / unbounded recursion -- block treated visible",
				self.name
			)
		end
		if result ~= nil then
			visible = result and true or false
		end
	end
	return self:_step_block_fade(ctx, visible)
end

---@param ctx Context
---@return number dx, number dy
function Block:_compute_shift(ctx)
	if not self._shift_fn then
		return 0, 0
	end

	local env = self._env
	env.t, env.dt = ctx.t, ctx.dt
	env.block = Sandbox.block_view(self)
	env.state = self._shift_state
	local result, runaway, err = safe_call(self._shift_fn)
	env.state, env.block, env.t, env.dt = nil, nil, nil, nil
	self:_note_runtime_error(self._shift_fn, err)
	if runaway and self:_report_runaway(self._shift_fn) then
		mod.dl.log.error("[%s:shift] aborted: runaway loop / unbounded recursion -- block left at origin", self.name)
	end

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
		local env = self._env
		env.t, env.dt = ctx.t, ctx.dt
		env.block = Sandbox.block_view(self)
		env.state = self._scale_state
		local result, runaway, err = safe_call(self._scale_fn)
		env.state, env.block, env.t, env.dt = nil, nil, nil, nil
		self:_note_runtime_error(self._scale_fn, err)
		if runaway and self:_report_runaway(self._scale_fn) then
			mod.dl.log.error("[%s:scale] aborted: runaway loop / unbounded recursion -- block left unzoomed", self.name)
		end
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
	local duration = target and self:_get_block_fade_in_duration() or self:_get_block_fade_out_duration()
	self._block_fade = step_fade(self._block_fade, target, ctx.dt, duration)
	return self._block_fade > 0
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

---@type table<Node, table>
local last_eval = setmetatable({}, { __mode = "k" })

---@param node Node
---@return { values: table?, style: table?, hidden: boolean? }|nil
function Block.last_eval(node)
	return last_eval[node]
end

---@param node Node
---@param visible_fn function?
---@return boolean visible
---@return boolean runaway   the visibility predicate was aborted as a runaway (caller logs it)
---@return string? err       the predicate's runtime error, if it raised (caller records it)
local function node_is_visible(node, visible_fn)
	local on = node.style and node.style.visible
	if on == false then
		return false, false, nil
	end

	if not passes_players(node.players) then
		return false, false, nil
	end
	if on == true then
		return true, false, nil
	end
	local runaway, err = false, nil
	if visible_fn then
		local result, ra, e = safe_call(visible_fn)
		runaway, err = ra or false, e
		if result ~= nil then
			return (result and true or false), runaway, err
		end
	end
	return true, runaway, err
end

---@param ctx Context
---@return table<integer, { values: table?, style: table?, hidden: boolean? }>

function Block:evaluate(ctx)
	local out = self._out
	local env = self._env

	env.t = ctx.t
	env.dt = ctx.dt
	env.block = Sandbox.block_view(self)

	local editor_active = mod.hud_studio_editor_active == true

	for i = 1, #self.nodes do
		local node = self.nodes[i]

		if self._static[i] and self._settled[i] and not editor_active then
			out[i] = self._scratch_out[i]

			goto continue
		end

		env.state = self._state[i]

		local value_fns = self._value_fns[i]

		local visible, vis_runaway, vis_err = node_is_visible(node, value_fns and value_fns.visible)
		if value_fns and value_fns.visible then
			self:_note_runtime_error(value_fns.visible, vis_err)
		end
		if vis_runaway and self:_report_runaway(value_fns.visible) then
			mod.dl.log.error(
				"%s aborted: runaway loop / unbounded recursion -- node treated visible",
				node_log_prefix(self.name, node, "visible")
			)
		end
		local forced = ctx.force_nodes ~= nil and ctx.force_nodes[node] == true
		if not visible and forced then
			visible = true

			self._fade[i] = 1
		end

		self._fade[i] = self._fade[i] or 0
		local tr = node.style and node.style.transition
		local fade_in_dur = tr and tr.fade_in
		local fade_out_dur = tr and tr.fade_out
		local ease = tr and tr.ease or "linear"
		self._fade[i] = step_fade(self._fade[i], visible, ctx.dt, visible and fade_in_dur or fade_out_dur)

		if not visible and self._fade[i] <= 0 then

			local result = self._scratch_out[i]
			result.hidden = true
			result.values = nil
			result.style = nil
			result.node_fade = nil
			out[i] = result
			last_eval[node] = result

			if self._static[i] then
				self._settled[i] = true
			end
		else

			local values = self._scratch_values[i]
			local keys = self._value_keys[i]
			local key_set = self._value_key_set[i]
			for ki = 1, #keys do
				values[keys[ki]] = nil
			end

			for k, v in pairs(node.values or EMPTY) do
				if not key_set[k] then
					key_set[k] = true
					keys[#keys + 1] = k
				end
				values[k] = v
			end
			if value_fns then
				for field, fn in pairs(value_fns) do

					if field ~= "visible" then
						local computed, runaway, err = safe_call(fn)
						self:_note_runtime_error(fn, err)
						if runaway and self:_report_runaway(fn) then
							mod.dl.log.error(
								"%s aborted: runaway loop / unbounded recursion -- using fallback",
								node_log_prefix(self.name, node, field)
							)
						end
						if computed ~= nil then
							values[field] = computed
						end
					end
				end
			end

			local style_patch = nil
			local style_fn = self._style_fns[i]
			if style_fn then
				env.values = values
				env.value = values.value
				local runaway, err
				style_patch, runaway, err = safe_call(style_fn)
				self:_note_runtime_error(style_fn, err)
				if runaway and self:_report_runaway(style_fn) then
					mod.dl.log.error(
						"%s aborted: runaway loop / unbounded recursion -- style patch dropped",
						node_log_prefix(self.name, node, "style")
					)
				end

				if style_patch then
					local knob_set = self._style_knob_set[i]
					if knob_set then
						for k in pairs(style_patch) do
							if knob_set[k] then
								values[k] = nil
							end
						end
					end
				end
			end

			if auditing then
				audit_scratch_keys(self.name, node, values, self._value_key_set[i])
			end

			local result = self._scratch_out[i]
			result.hidden = nil
			result.values = values
			result.style = style_patch
			result.node_fade = ease_value(self._fade[i], ease)
			out[i] = result
			last_eval[node] = result

			if self._static[i] and self._fade[i] >= 1 and not (ctx.force_nodes and ctx.force_nodes[node]) then
				self._settled[i] = true
			end
		end

		::continue::
	end

	env.state, env.values, env.value = nil, nil, nil
	env.t, env.dt = nil, nil
	env.block = nil
	return out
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

		if field and self._visible_row_errors then
			return self._visible_row_errors[field]
		end
		return self._visible_error or (self._visible_fn and self._runtime_errors[self._visible_fn]) or nil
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
	return self._script_error or (self._script_fn and self._runtime_errors[self._script_fn]) or nil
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
	return self._scale_error or (self._scale_fn and self._runtime_errors[self._scale_fn]) or nil
end

---@return string?
function Block:shift_error()
	return self._shift_error or (self._shift_fn and self._runtime_errors[self._shift_fn]) or nil
end

---@return string?
function Block:opacity_error()
	return self._opacity_error or (self._opacity_fn and self._runtime_errors[self._opacity_fn]) or nil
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
