
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_target_component then
	return mod.hud_studio_ide_target_component
end

local Session = mod:core(mod.hud_studio_session, "document/session")
local Variables = mod:core(mod.hud_studio_variables, "document/variables")
local WorkspaceFunctions = mod:core(mod.hud_studio_workspace_functions, "document/workspace_functions")
local Store = mod:core(mod.hud_studio_store, "document/store")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")

local IdeTarget = {}

local CARRIER_LABEL = {
	visible = "Visible",
	script = mod:localize("ide_block_script"),
	scale = "Zoom",
	shift = "Offset",
	opacity = "Opacity",
	style = "Style",
}

local function pretty(name)
	return (tostring(name):gsub("_", " "):gsub("^%l", string.upper))
end

---@param target table   an IdeTarget, or a script-index row's target
---@return IdeTargetDesc
function IdeTarget.describe(target)
	if target.workspace_function then
		local path = "workspace." .. target.workspace_function
		return {
			block_level = false,
			workspace_function = target.workspace_function,
			carrier = "function",
			rv = target.workspace_function,
			fn = target.workspace_function,
			segments = { path },
			path = path,
		}
	end

	local carrier = (target.block_event and "event")
		or (target.block_variable and "variable")
		or (target.block_script and "script")
		or (target.block_scale and "scale")
		or (target.block_shift and "shift")
		or (target.block_opacity and "opacity")
		or ((target.block_visible or target.block_conditions) and "visible")
		or (target.style and "style")
		or tostring(target.field)
	local block_level = target.block_visible
		or target.block_conditions
		or target.block_script
		or target.block_scale
		or target.block_shift
		or target.block_opacity
		or target.block_event
		or target.block_variable
		or false
	block_level = block_level and true or false

	local error_key = (block_level and carrier == "visible") and nil or carrier

	local rv = carrier
	local callbacks = target.node and carrier == target.field and target.node.callbacks
	if callbacks and callbacks.value then
		rv = Schema.code_result(carrier, callbacks.value[carrier])
	end
	local segments = { CARRIER_LABEL[carrier] or pretty(carrier) }

	if target.block_event then
		rv = "when"
		error_key = "event/" .. target.block_event
		segments[1] = "Event " .. target.block_event
	end

	if target.block_variable then
		rv = "value"
		error_key = "variable/" .. target.block_variable
		segments[1] = "Variable " .. target.block_variable

		if target.variable_case then
			error_key = error_key .. "/case/" .. target.variable_case
			segments[2] = "Case " .. target.variable_case
		end
	end

	if target.threshold_slot then

		rv = target.threshold_slot
		error_key = (error_key and error_key .. "/" or "") .. target.threshold_slot
		segments[#segments + 1] = "Thresholds"
		segments[#segments + 1] = pretty(target.threshold_slot)
	end

	if target.condition_slot then

		rv = "value"
		error_key = (error_key and error_key .. "/" or "") .. target.condition_slot
		local row_index, slot = tostring(target.condition_slot):match("^(%d+)%.(%w+)$")
		segments[#segments + 1] = "Conditions"
		segments[#segments + 1] = "Row " .. (row_index or "?")
		segments[#segments + 1] = pretty(slot or "?")
	end

	return {
		block_level = block_level,
		carrier = carrier,
		field = (not block_level) and not target.style and target.field or nil,
		threshold_slot = target.threshold_slot,
		condition_slot = target.condition_slot,
		rv = rv,
		error_key = error_key,

		fn = (carrier == "script" and block_level) and "block_script" or (rv .. "_func"),
		segments = segments,
		path = table.concat(segments, " → "),
	}
end

---@param name string
---@return string
function IdeTarget.function_chunk(name)
	return "hud_studio:workspace." .. name
end

---@param error string
---@param line_offset integer  lines the compile wrapper puts above the body
---@param own_chunk string?    the chunk name a line of which is this body's (IdeTarget.function_chunk)
---@return integer|nil line  nil when the error carries no location in this body
---@return string message
function IdeTarget.split_error(error, line_offset, own_chunk)
	local chunk, line, message = error:match('^.-%[string "([^"]*)"%]:(%d+):%s*(.*)$')
	if not chunk then
		line, message = error:match("^.-%[[^%]]+%]:(%d+):%s*(.*)$")
	end
	if not line then
		return nil, error
	end
	local workspace_function = chunk and chunk:match("^hud_studio:(workspace%.[%w_]+)$")
	if workspace_function and chunk ~= own_chunk then
		return nil, workspace_function .. " line " .. line .. ": " .. message
	end
	return tonumber(line) - line_offset, message
end

---@param target table
---@return string?
function IdeTarget.function_workspace(target)
	local owner = target.function_owner
	return (owner ~= nil and owner ~= Store.MY_WORKSPACE) and owner or nil
end

---@param target table
---@return string
function IdeTarget.function_owner_label(target)
	local workspace = IdeTarget.function_workspace(target)
	if not workspace then
		return mod:localize("ide_workspace_mine")
	end
	local ModInfo = mod:core(mod.hud_studio_mod_info, "document/mod_info")
	return ModInfo.read(workspace).name or workspace
end

---@param target table?
---@return Node|nil node, Block|nil block
function IdeTarget.anchor(target)
	local block = target and target.block
	if block and not Session.index_of(block) then
		return nil, nil
	end
	local node = target and target.node
	if node and (not block or select(2, Session.node_index(block, node)) == nil) then
		return nil, nil
	end
	return node, block
end

---@param target table
---@return table|nil
local function carrier_record(target)
	local desc = IdeTarget.describe(target)
	local node, block = IdeTarget.anchor(target)
	if desc.block_level then

		if target.block_event then
			local event = block and block.events and block.events[target.block_event]
			return event and event.when
		end

		if target.block_variable then
			local variable = block and Variables.find(block.variables, target.block_variable)
			local binding = variable and variable.binding

			if binding and target.variable_case then
				return binding.cases and binding.cases[target.variable_case]
			end
			return binding
		end
		return block and block[desc.carrier]
	end
	if not node or not node.callbacks then
		return nil
	end
	if target.style then
		return node.callbacks.style
	end
	return node.callbacks.value and node.callbacks.value[target.field]
end

---@param target table?
---@return table|nil
function IdeTarget.record(target)
	if not target then
		return nil
	end
	if target.workspace_function then

		local workspace = IdeTarget.function_workspace(target)
		if workspace and not Store.workspace(workspace) then
			return nil
		end
		return WorkspaceFunctions.find(Store.list_functions(workspace), target.workspace_function)
	end
	local rec = carrier_record(target)
	if rec and target.threshold_slot then
		rec = rec.thresholds and rec.thresholds[target.threshold_slot]
	end
	if rec and target.condition_slot then

		local spec = rec.conditions
		local row_index, slot = tostring(target.condition_slot):match("^(%d+)%.(%w+)$")
		local row = spec and row_index and spec.rows[tonumber(row_index)]
		rec = row and row[slot] or nil
	end
	return rec
end

mod.hud_studio_ide_target_component = IdeTarget

return IdeTarget
