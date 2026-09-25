---@class mod : DMFMod
local mod = get_mod("hud_studio")

if mod.hud_studio_sandbox then
	return mod.hud_studio_sandbox
end

local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local Anim = mod:core(mod.hud_studio_anim, "blocks/anim")

---@class Sandbox
local Sandbox = {}

local SAFE_GLOBALS = {
	math = math,
	string = string,
	table = table,
	tostring = tostring,
	tonumber = tonumber,
	pairs = pairs,
	ipairs = ipairs,
	select = select,
	type = type,

	anim = Anim,

	mod = mod,

	get_mod = get_mod,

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
	state = true,
	t = true,
	dt = true,
	sources = true,
	my = true,
}

Sandbox.RESERVED = RESERVED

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
		local ok, formatted = pcall(string.format, tostring(fmt), ...)
		msg = ok and formatted or tostring(fmt)
	else
		msg = tostring(fmt)
	end
	mod[method](mod, prefix .. " " .. msg)
end

local sources_proxy = setmetatable({}, {
	__index = function(_, id)
		return Registry.resolve(id)
	end,
})

local my_proxy = setmetatable({}, {
	__index = function(_, key)
		local player = Registry.resolve("player_1")
		return player and player[key]
	end,
})

---@class NodeView : EditorDoc
---@field get_id fun(): string                     block-local stable id
---@field get_label fun(): string                  the node's display label
---@field get_type fun(): string                   node-type id ("text", "rect", ...)
---@field get_value fun(field: string): any        Get value for fields (Varies by type - see ProgressBarFields, RectFields, TextFields)
---@field get_block fun(): BlockView               the block this node belongs to
---@field ProgressBarFields ProgressBarFields  	   NOT A REAL KEY | reference shape for ProgressBarFields
---@field RectFields RectFields  	   			   NOT A REAL KEY | reference shape for RectFields
---@field TextFields TextFields  	   			   NOT A REAL KEY | reference shape for TextFields

---@class BlockView : EditorDoc
---@field get_name fun(): string                   block identity (== filename)
---@field get_label fun(): string                  display label (falls back to the name)
---@field get_folder fun(): string|nil             folder membership; nil == root
---@field get_node_count fun(): integer            how many nodes the block has
---@field get_node_by_index fun(i: integer): NodeView|nil    retrieve a NodeView by its index within this block
---@field get_value fun(field: string): any     	Get value for: "visible", "opacity", "scale", "offset", "shift", "name", "label", "folder", "node_count"
---@field get_node_by_id fun(id: string): NodeView|nil       retrieve a NodeView by its id
---@field NodeView NodeView  					   NOT A REAL KEY | reference shape for NodeView
---@field state table                              the block script's scratch; the one writable slot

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
		get_id = function()
			return node.id
		end,
		get_label = function()
			return node.label or node.id
		end,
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
			return node.style and node.style[field]
		end,
		get_block = function()
			return Sandbox.block_view(block)
		end,
	}
	view = setmetatable({}, {
		__index = getters,
		__newindex = deny_write,
	})
	node_views[node] = view
	return view
end

---@param block Block
---@return BlockView
function Sandbox.block_view(block)
	local view = block_views[block]
	if view then
		return view
	end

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

		name = function()
			return block.name
		end,
		label = function()
			return block.label or block.name
		end,
		folder = function()
			return block.folder
		end,
		node_count = function()
			return #block.nodes
		end,
	}

	local getters = {
		get_name = readers.name,
		get_label = readers.label,
		get_folder = readers.folder,
		get_node_count = readers.node_count,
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

---@return table env
function Sandbox.build()
	local env = {}
	for k, v in pairs(SAFE_GLOBALS) do
		env[k] = v
	end

	env.__hud_studio_log = hud_studio_log

	env.sources = sources_proxy

	env.my = my_proxy

	setmetatable(env, {
		__index = function(_, key)
			return Registry.resolve(key)
		end,
	})

	return env
end

mod.hud_studio_sandbox = Sandbox

return Sandbox
