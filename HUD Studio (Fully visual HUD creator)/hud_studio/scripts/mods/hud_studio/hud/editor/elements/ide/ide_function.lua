
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_function_component then
	return mod.hud_studio_ide_function_component
end

local Session = mod:core(mod.hud_studio_session, "document/session")
local Store = mod:core(mod.hud_studio_store, "document/store")
local WorkspaceFunctions = mod:core(mod.hud_studio_workspace_functions, "document/workspace_functions")
local Sandbox = mod:core(mod.hud_studio_sandbox, "engine/sandbox")
local IdeTarget = mod:core(mod.hud_studio_ide_target_component, "hud/editor/elements/ide/ide_target")

local IdeFunction = {}

---@param text string?
---@return integer
local function line_count(text)
	return select(2, (text or ""):gsub("\n", "")) + 1
end
IdeFunction.line_count = line_count

---@param owner string
---@param name string
---@param current string?  the function being renamed: its own name is not taken
---@return string? loc_key
function IdeFunction.name_problem(owner, name, current)
	if name == "" then
		return "function_form_name_help"
	end
	if not WorkspaceFunctions.valid_name(name) then
		return "function_form_name_invalid"
	end
	if
		name ~= current
		and WorkspaceFunctions.find(
			Store.list_functions(IdeTarget.function_workspace({ function_owner = owner })),
			name
		)
	then
		return "function_form_name_taken"
	end
	return nil
end

---@param owner string
---@param name string
---@return boolean ok
---@return string? reason
function IdeFunction.create(owner, name)
	local problem = IdeFunction.name_problem(owner, name)
	if problem then
		return false, mod:localize(problem)
	end
	return Session.edit_function(owner, name, { name = name, params = {}, returns = {}, setup = "", body = "" })
end

---@param target IdeTarget  a function target
---@param fields table      any of name / params / returns / setup / body / shared / rate
---@param undo_step boolean?  record it as its own undo step; the boxes' text leaves this to FieldEdit
---@return boolean ok
---@return string? reason
function IdeFunction.write(target, fields, undo_step)
	local record = IdeTarget.record(target)
	if not record then
		return false, "no such workspace function"
	end
	local copy = {}
	for key, value in pairs(record) do
		copy[key] = value
	end
	for key, value in pairs(fields) do
		if value == false then
			value = nil
		end
		copy[key] = value
	end
	local write = undo_step and Session.edit_function or Session.replace_function
	return write(target.function_owner, record.name, copy)
end

---@param owner string
---@param name string
---@return string? reason
function IdeFunction.reader(owner, name)
	return Session.function_reader(owner, name)
end

---@param target IdeTarget  a function target
---@return boolean ok
---@return string? reason
function IdeFunction.delete(target)
	local owner, name = target.function_owner, target.workspace_function
	local reader = IdeFunction.reader(owner, name)
	if reader then
		return false, reader
	end
	return Session.edit_function(owner, name, nil)
end

local PER_BLOCK_LINE = "--- Runs on every call; each calling block has its own copy, locals and results"
local SHARED_TAIL = " per argument set; calls with the same arguments share its result"
local RATE_NAMES = { data = "Data Rate", animation = "Animation Rate" }

---@type table<string, string>
local _rate_lines = {}

---@param record WorkspaceFunctionRecord
---@return string
function IdeFunction.rate_line(record)
	if not record.shared then
		return PER_BLOCK_LINE
	end
	local rate, hz = record.rate, record.rate
	if type(rate) == "string" then
		local animation_hz, data_hz = mod:core(mod.hud_studio_pacing, "blocks/pacing").global_rates()
		hz = rate == "data" and data_hz or animation_hz
	end
	local period
	if hz == nil or hz == math.huge then
		period = "per frame"
	else
		local seconds = 1 / hz
		period = seconds >= 1 and string.format("every %gs", math.floor(seconds * 10 + 0.5) / 10)
			or string.format("every %dms", math.floor(seconds * 1000 + 0.5))
	end
	local key = period .. (RATE_NAMES[rate] or "")
	local line = _rate_lines[key]
	if not line then
		line = "--- Runs at most once "
			.. period
			.. (RATE_NAMES[rate] and (" (" .. RATE_NAMES[rate] .. ")") or "")
			.. SHARED_TAIL
		_rate_lines[key] = line
	end
	return line
end

---@param record WorkspaceFunctionRecord
---@return string[]
function IdeFunction.annotations(record)
	local out = { IdeFunction.rate_line(record) }
	for i = 1, #record.params do
		local param = record.params[i]
		out[#out + 1] = "---@param "
			.. param.name
			.. " "
			.. param.type
			.. (param.description and param.description ~= "" and ("  " .. param.description) or "")
	end
	for i = 1, #record.returns do
		local ret = record.returns[i]
		out[#out + 1] = "---@return "
			.. ret.type
			.. (ret.description and ret.description ~= "" and ("  " .. ret.description) or "")
	end
	return out
end

---@param record WorkspaceFunctionRecord
---@return string
function IdeFunction.declaration(record)
	return "local function " .. record.name .. "(" .. table.concat(IdeFunction.scope(record), ", ") .. ")"
end

---@param record WorkspaceFunctionRecord
---@return string[]
function IdeFunction.scope(record)
	local names = {}
	for i = 1, #record.params do
		names[i] = record.params[i].name
	end
	return names
end

local SHARED_HEAD = "-- Shared: setup runs once, locals shared by every caller"

---@type table<integer, string>
local _shared_heads = {}

---@param owner string
---@param record WorkspaceFunctionRecord
---@return string
function IdeFunction.shared_head(owner, record)
	local runs = Sandbox.shared_runs(owner, record.name)
	local head = _shared_heads[runs]
	if not head then
		head = runs > 0 and (SHARED_HEAD .. " (ran " .. runs .. "x in its last frame)") or SHARED_HEAD
		_shared_heads[runs] = head
	end
	return head
end

---@param target IdeTarget  a function target
---@param record WorkspaceFunctionRecord
---@return string?
function IdeFunction.thrash_warning(target, record)
	if record.shared and Sandbox.shared_thrashed(target.function_owner, record.name) then
		return Sandbox.SHARED_THRASH_MESSAGE
	end
	return nil
end

---@alias IdeFunctionRegion "setup"|"body"

---@param setup string
---@param body string
---@param line integer
---@return IdeFunctionRegion|nil region
---@return integer|nil line
local function region_of(setup, body, line)
	local setup_lines = line_count(setup)
	if line <= setup_lines then
		return "setup", line
	end
	local body_line = line - setup_lines - 1
	if body_line >= 1 and body_line <= line_count(body) then
		return "body", body_line
	end
	return nil, nil
end

---@type table<WorkspaceFunctionRecord, string|false>
local _checked = setmetatable({}, { __mode = "k" })

---@param record WorkspaceFunctionRecord
---@return string?
local function syntax_error(record)
	local err = _checked[record]
	if err == nil then
		local _
		_, err = Mods.lua.loadstring(Sandbox.function_source(record), IdeTarget.function_chunk(record.name))
		err = err or false
		_checked[record] = err
	end
	return err or nil
end

---@param target IdeTarget  a function target
---@param record WorkspaceFunctionRecord  as stored
---@return string|nil message
---@return IdeFunctionRegion|nil region  the box the line is in, nil for none
---@return integer|nil line            in that box
function IdeFunction.problem(target, record)
	local chunk = IdeTarget.function_chunk(record.name)
	local err = syntax_error(record)

	if not err and record.shared then
		err = Sandbox.shared_failure(target.function_owner, record.name)
	elseif not err then
		local blocks = Session.blocks()
		for i = 1, #blocks do
			local block = blocks[i]
			if block.function_error and block:function_owner() == target.function_owner then
				err = block:function_error(record.name)
				if err then
					break
				end
			end
		end
	end
	if not err then
		return nil, nil, nil
	end
	local line, message = IdeTarget.split_error(err, 0, chunk)
	if not line then
		return message, nil, nil
	end
	local region, region_line = region_of(record.setup, record.body, line)
	if not region then
		return message, nil, nil
	end
	return message, region, region_line
end

mod.hud_studio_ide_function_component = IdeFunction

return IdeFunction
