---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_workspace_functions then
	return mod.hud_studio_workspace_functions
end

local Variables = mod:core(mod.hud_studio_variables, "document/variables")

local rich_text = mod.dl.str.rich_text
local underline = function(str)
	return rich_text(str, { underline = true })
end

---@class FunctionParam
---@field name string
---@field type string          free-text LuaLS type, never checked at runtime
---@field description string?

---@class FunctionReturn
---@field type string
---@field description string?

---@alias FunctionRate "data"|"animation"|number

---@class WorkspaceFunctionRecord
---@field name string          `workspace.<name>`: WorkspaceFunctions.valid_name
---@field params FunctionParam[]
---@field returns FunctionReturn[]
---@field setup string         runs once per block, when it compiles
---@field body string          the function's body
---@field exported boolean?    mod workspaces: written into a manifest at least once (Store's write_manifest). Never cleared
---@field shared boolean?      one instance per owner (engine/sandbox): setup runs once, its locals shared, returns kept per argument set per period
---@field rate FunctionRate?   how often a shared return is worked out again; nil: every frame. Only read when `shared`

---@class WorkspaceFunctions
local WorkspaceFunctions = {}

---@param name any
---@return boolean
function WorkspaceFunctions.valid_name(name)
	return type(name) == "string" and Variables.slug(name) == name
end

---@param name any
---@return boolean
function WorkspaceFunctions.valid_param(name)
	if name == "..." then
		return true
	end
	return type(name) == "string" and name:find("^[%a_][%w_]*$") ~= nil and not Variables.LUA_KEYWORDS[name]
end

---@param source string
---@return string?
function WorkspaceFunctions.source_problem(source)
	if source:find("%f[%w_.:]setup%s*%(") then
		return "a workspace function cannot call setup()"
	end
	return nil
end

---@param value any
---@return boolean
local function optional_string(value)
	return value == nil or type(value) == "string"
end

---@param list any
---@param fields string[]
---@return table[]?
local function field_list(list, fields)
	if list == nil then
		return {}
	end
	if type(list) ~= "table" then
		return nil
	end
	local out = {}
	for i = 1, #list do
		local item = list[i]
		if type(item) ~= "table" or not optional_string(item.description) then
			return nil
		end
		local copy = { description = item.description }
		for f = 1, #fields do
			if type(item[fields[f]]) ~= "string" then
				return nil
			end
			copy[fields[f]] = item[fields[f]]
		end
		out[#out + 1] = copy
	end
	return out
end

local PARAM_FIELDS = { "name", "type" }
local RETURN_FIELDS = { "type" }

---@param params FunctionParam[]
---@param rate any
---@return string?
function WorkspaceFunctions.shared_problem(params, rate)
	if rate ~= nil and rate ~= "data" and rate ~= "animation" and not (type(rate) == "number" and rate > 0) then
		return "rate must be data, animation or a positive number of Hz"
	end
	for i = 1, #params do
		local param = params[i]
		if param.name == "..." then
			return "cannot pass ... to shared functions"
		end
		local text = param.type
		if text:find("table", 1, true) or text:find("[]", 1, true) or text:find("^%s*{") then
			return "cannot pass new tables to shared functions"
		end
	end
	return nil
end

---@param record any
---@return string? problem
---@return FunctionParam[]? params
---@return FunctionReturn[]? returns
local function record_problem(record)
	if type(record) ~= "table" then
		return "not a table"
	end
	if not WorkspaceFunctions.valid_name(record.name) then
		return "invalid name '" .. tostring(record.name) .. "'"
	end
	if not optional_string(record.setup) or not optional_string(record.body) then
		return "setup / body must be text"
	end
	local params = field_list(record.params, PARAM_FIELDS)
	if not params then
		return "params must be a list of { name, type, description? }"
	end

	local seen = {}
	for i = 1, #params do
		local name = params[i].name
		if not WorkspaceFunctions.valid_param(name) or (name == "..." and i < #params) then
			return "invalid parameter name '" .. name .. "'"
		end
		if seen[name] then
			return "two parameters named '" .. name .. "'"
		end
		seen[name] = true
	end
	local returns = field_list(record.returns, RETURN_FIELDS)
	if not returns then
		return "returns must be a list of { type, description? }"
	end
	local problem = WorkspaceFunctions.source_problem((record.setup or "") .. "\n" .. (record.body or ""))
	if not problem and record.shared then
		problem = WorkspaceFunctions.shared_problem(params, record.rate)
	end
	if problem then
		return problem
	end
	return nil, params, returns
end

---@param list any
---@param report fun(fmt: string, ...)
---@param where string  names the file or mod in the report
---@return WorkspaceFunctionRecord[]
function WorkspaceFunctions.clean(list, report, where)
	local out = {}
	if list == nil then
		return out
	end
	if type(list) ~= "table" then
		report("%s: `functions` is not a list", where)
		return out
	end
	local seen = {}
	for i = 1, #list do
		local record = list[i]
		local problem, params, returns = record_problem(record)
		if not problem and seen[record.name] then
			problem = "a second function named '" .. record.name .. "'"
		end
		if problem then
			report("%s: function %d dropped: %s", where, i, problem)
		else
			seen[record.name] = true
			out[#out + 1] = {
				name = record.name,
				params = params,
				returns = returns,
				setup = record.setup or "",
				body = record.body or "",
				exported = record.exported == true or nil,
				shared = record.shared == true or nil,
				rate = record.shared == true and record.rate or nil,
			}
		end
	end
	return out
end

---@param functions WorkspaceFunctionRecord[]?
---@param name string
---@return WorkspaceFunctionRecord?
function WorkspaceFunctions.find(functions, name)
	for i = 1, functions and #functions or 0 do
		if functions[i].name == name then
			return functions[i]
		end
	end
	return nil
end

---@param value any
---@param names table<string, boolean>
---@return boolean
function WorkspaceFunctions.scan(value, names)
	if type(value) == "string" then
		if not value:find("workspace", 1, true) then
			return false
		end

		for name in value:gmatch("%f[%w_.]workspace%s*%.%s*([%a_][%w_]*)") do
			names[name] = true
		end
		return true
	elseif type(value) == "table" then
		local calls = false
		for _, item in pairs(value) do
			if WorkspaceFunctions.scan(item, names) then
				calls = true
			end
		end
		return calls
	end
	return false
end

---@param value any
---@param name string
---@return boolean
function WorkspaceFunctions.calls(value, name)
	local names = {}
	WorkspaceFunctions.scan(value, names)
	return names[name] == true
end

---@param source any
---@return boolean
function WorkspaceFunctions.dynamic_call(source)
	return type(source) == "string" and source:find("%f[%w_.]workspace%s*%[") ~= nil
end

local CALLER_ONLY = { "vars", "group_vars", "state", "block" }
WorkspaceFunctions.CALLER_ONLY = CALLER_ONLY

---@param source any
---@return string?
function WorkspaceFunctions.caller_only_read(source)
	if type(source) ~= "string" then
		return nil
	end
	for i = 1, #CALLER_ONLY do
		local name = CALLER_ONLY[i]
		if source:find("%f[%w_.:]" .. name .. "%f[^%w_]") then
			return name
		end
	end
	return nil
end

---@param functions WorkspaceFunctionRecord[]
---@param names table<string, boolean>
---@return string[]
function WorkspaceFunctions.reach(functions, names)
	local queue = {}
	for name in pairs(names) do
		queue[#queue + 1] = name
	end
	while #queue > 0 do
		local record = WorkspaceFunctions.find(functions, table.remove(queue))
		if record then
			local found = {}
			WorkspaceFunctions.scan(record.setup, found)
			WorkspaceFunctions.scan(record.body, found)
			for name in pairs(found) do
				if not names[name] then
					names[name] = true
					queue[#queue + 1] = name
				end
			end
		end
	end
	local out = {}
	for i = 1, #functions do
		if names[functions[i].name] then
			out[#out + 1] = functions[i].name
		end
	end
	return out
end

local NONE = {}

---@param block BlockData|Block
---@return WorkspaceFunctionRecord[] functions  do not mutate
---@return string owner  "mod:<id>" for a mod, else the workspace's stored id ("" is My workspace)
---@return string? reason  set when the owner is a mod that is not installed or is disabled
function WorkspaceFunctions.owner_of(block)
	local origin = block.origin
	if origin and type(origin.mod) == "string" then
		local owner = "mod:" .. origin.mod

		local missing = mod.missing_required_mods({ origin.mod })
		if missing and #missing > 0 then
			return NONE, owner, "workspace function owner '" .. origin.mod .. "' is not installed"
		end

		local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
		local registration = BlockLibrary.registration_of(origin.mod)
		return registration and registration.functions or NONE, owner
	end
	local Store = mod:core(mod.hud_studio_store, "document/store")
	local workspace = Store.workspace_id(block.export_mod)
	return Store.list_functions(workspace), workspace or Store.MY_WORKSPACE
end

---@class FunctionCarrySource
---@field code any                          what moves: scanned for `workspace.<name>`
---@field owner string?                     owner_of's key; a snapshot keeps the one it was taken under; nil: a file
---@field functions WorkspaceFunctionRecord[]  that owner's functions (a snapshot: only those `code` reaches)
---@field reason string?                    owner_of's not-installed reason

---@param record WorkspaceFunctionRecord
---@return WorkspaceFunctionRecord
local function copy_record(record)
	local copy = WorkspaceFunctions.clean({ record }, function() end, "")[1]
	copy.exported = nil
	return copy
end

---@param record WorkspaceFunctionRecord
---@return string
local function definition(record)
	local parts = { record.setup or "", record.body or "" }
	for i = 1, #record.params do
		parts[#parts + 1] = record.params[i].name .. " " .. record.params[i].type
	end
	parts[#parts + 1] = "->"
	for i = 1, #record.returns do
		parts[#parts + 1] = record.returns[i].type
	end

	parts[#parts + 1] = record.shared and ("shared " .. tostring(record.rate or "frame")) or "per-block"
	return table.concat(parts, "\n")
end

---@param block BlockData|Block
---@param code any?  default `block`
---@return FunctionCarrySource
function WorkspaceFunctions.source_of(block, code)
	local functions, owner, reason = WorkspaceFunctions.owner_of(block)
	return { code = code or block, owner = owner, functions = functions, reason = reason }
end

---@param block BlockData|Block
---@param code any?
---@return FunctionCarrySource
function WorkspaceFunctions.snapshot(block, code)
	local source = WorkspaceFunctions.source_of(block, code)
	local names, kept = {}, {}
	WorkspaceFunctions.scan(source.code, names)
	local reached = WorkspaceFunctions.reach(source.functions, names)
	for i = 1, #reached do
		kept[i] = copy_record(WorkspaceFunctions.find(source.functions, reached[i]))
	end
	source.functions, source.code = kept, nil
	return source
end

---@param sources FunctionCarrySource[]
---@param owner string?  the target's owner key; nil (a file) skips no source
---@param functions WorkspaceFunctionRecord[]
---@param where string  the target, named in a conflict's reason
---@return WorkspaceFunctionRecord[]? adds  fresh copies, in source order
---@return string? reason
function WorkspaceFunctions.carry(sources, owner, functions, where)
	local adds = {}
	for s = 1, #sources do
		local source = sources[s]
		local names = {}
		if (owner == nil or source.owner ~= owner) and WorkspaceFunctions.scan(source.code, names) and next(names) then
			if source.reason then
				return nil, source.reason
			end
			local reached = WorkspaceFunctions.reach(source.functions, names)
			for i = 1, #reached do
				local record = WorkspaceFunctions.find(source.functions, reached[i])
				local have = WorkspaceFunctions.find(functions, record.name)
					or WorkspaceFunctions.find(adds, record.name)
				if not have then
					adds[#adds + 1] = copy_record(record)
				elseif definition(have) ~= definition(record) then
					return nil, mod:localize("function_carry_conflict", record.name, where)
				end
			end
		end
	end
	return adds
end

---@param owner string
---@param name string
---@param datas BlockData[]
---@param functions WorkspaceFunctionRecord[]?  the owner's list to ask of, default its stored one
---@param texts table<string, string|false>?  saved entries' text by name, filled as read: one per caller asking several times (a move's undo), so each file is read once
---@return string? reason
function WorkspaceFunctions.reader(owner, name, datas, functions, texts)
	local Store = mod:core(mod.hud_studio_store, "document/store")
	local workspace = owner ~= Store.MY_WORKSPACE and owner or nil
	functions = functions or Store.list_functions(workspace)
	local record = WorkspaceFunctions.find(functions, name)
	if record and record.exported then
		return mod:localize("function_form_held_exported")
	end
	for i = 1, #datas do
		local data = datas[i]
		if select(2, WorkspaceFunctions.owner_of(data)) == owner and WorkspaceFunctions.calls(data, name) then
			return mod:localize("function_form_held_called")
		end
	end
	local entries = Store.list_library(workspace)
	for i = 1, #entries do
		local entry_name = entries[i].name
		local text = texts and texts[entry_name]
		if text == nil then
			text = Store.library_text(entry_name, workspace) or false
			if texts then
				texts[entry_name] = text
			end
		end
		if WorkspaceFunctions.calls(text, name) then
			return mod:localize("function_form_held_called")
		end
	end
	for i = 1, #functions do
		local other = functions[i]
		if
			other.name ~= name
			and (WorkspaceFunctions.calls(other.setup, name) or WorkspaceFunctions.calls(other.body, name))
		then
			return mod:localize("function_form_held_called")
		end
	end
	return nil
end

mod.hud_studio_workspace_functions = WorkspaceFunctions

return WorkspaceFunctions
