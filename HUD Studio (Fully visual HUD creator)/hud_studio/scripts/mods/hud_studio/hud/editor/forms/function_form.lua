---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_function_form then
	return mod.hud_studio_function_form
end

local WorkspaceFunctions = mod:core(mod.hud_studio_workspace_functions, "document/workspace_functions")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")
local IdeFunction = mod:core(mod.hud_studio_ide_function_component, "hud/editor/elements/ide/ide_function")
local IdeTarget = mod:core(mod.hud_studio_ide_target_component, "hud/editor/elements/ide/ide_target")
local CallSites = mod:core(mod.hud_studio_ide_call_sites_component, "hud/editor/elements/ide/ide_call_sites")

local MAX_PARAMS = 8
local MAX_RETURNS = 4

---@type FormOption[]
local RATE_OPTIONS = { { value = "data" }, { value = "animation" }, { value = "frame" }, { value = "custom" } }
local DEFAULT_CUSTOM_HZ = 10
local CALL_SITES_W = 620
local CALL_SITES_TEXT = { 255, 225, 225, 225 }

---@class FunctionForm
local FunctionForm = {}

local trimmed = TextEdit.trim
local side_labelled = Rows.side_labelled
local help_row = Rows.help

---@param text string
---@return string type, string rest
local function take_type(text)
	local depth = 0
	for i = 1, #text do
		local c = text:sub(i, i)
		if c == "(" or c == "<" or c == "{" or c == "[" then
			depth = depth + 1
		elseif c == ")" or c == ">" or c == "}" or c == "]" then
			depth = depth - 1
		elseif c:find("%s") and depth <= 0 then

			if text:sub(i - 1, i - 1) ~= ":" then
				return text:sub(1, i - 1), trimmed(text:sub(i + 1))
			end
		end
	end
	return text, ""
end

---@param text string?
---@return FunctionParam|nil param
---@return string|nil problem
function FunctionForm.parse_param(text)
	text = trimmed(text)
	if text == "" then
		return nil
	end
	local name, rest = text:match("^(%S+)%s*(.*)$")
	if not WorkspaceFunctions.valid_param(name) then
		return nil, mod:localize("function_form_param_invalid", name)
	end
	local param_type, description = take_type(rest)
	return {
		name = name,
		type = param_type ~= "" and param_type or "any",
		description = description ~= "" and description or nil,
	}
end

---@param text string?
---@return FunctionReturn|nil
function FunctionForm.parse_return(text)
	text = trimmed(text)
	if text == "" then
		return nil
	end
	local return_type, description = take_type(text)
	return { type = return_type, description = description ~= "" and description or nil }
end

---@param item FunctionParam|FunctionReturn
---@return string
local function as_text(item)
	local head = item.name and (item.name .. " " .. item.type) or item.type
	return head .. (item.description and ("  " .. item.description) or "")
end

---@param params FunctionParam[]
---@param returns FunctionReturn[]
---@return string
local function signature_text(params, returns)
	local parts = {}
	for i = 1, #params do
		parts[#parts + 1] = as_text(params[i])
	end
	parts[#parts + 1] = "->"
	for i = 1, #returns do
		parts[#parts + 1] = as_text(returns[i])
	end
	return table.concat(parts, "\n")
end

---@param owner string  an owner key: "" My workspace, else the workspace's id
---@param on_done fun(name: string)
---@return ModalSpec
function FunctionForm.create_modal(owner, on_done)
	local token = "function_form/name"
	local draft = { name = "", failure = nil }
	local function typed()
		return trimmed(TextEdit.is_focused(token) and TextEdit.text() or draft.name)
	end
	local function problem()
		return IdeFunction.name_problem(owner, typed())
	end
	local name_input = Control.text({
		label = mod:localize("field_label_function_name"),
		token = token,
		plain = true,
		input_opts = { placeholder = "format_time" },
		get = function()
			return draft.name
		end,
		set = function(text)
			draft.name, draft.failure = trimmed(text), nil
		end,
	})
	return {
		focus = name_input,
		rows = {
			side_labelled(name_input),
			help_row(function()
				if draft.failure then
					return draft.failure, true
				end
				local key = problem()
				if key then

					return mod:localize(key), key ~= "function_form_name_help"
				end
				return mod:localize(
					"function_form_name_ok",
					typed(),
					IdeTarget.function_owner_label({ function_owner = owner })
				)
			end),
		},
		commit_text = mod:localize("function_form_create_button"),
		can_commit = function()
			return problem() == nil
		end,
		on_commit = function()
			local name = typed()
			local ok, reason = IdeFunction.create(owner, name)
			if not ok then
				draft.failure = reason
				return false
			end
			on_done(name)
			return true
		end,
	}
end

---@param target IdeTarget  a function target
---@param on_done fun(ok: boolean, reason: string?, name: string)
---@param on_delete fun()
---@return ModalSpec?  nil when the function is gone
function FunctionForm.signature_modal(target, on_done, on_delete)
	local record = IdeTarget.record(target)
	if not record then
		return nil
	end
	local reader = IdeFunction.reader(target.function_owner, record.name)
	local name_token = "function_form/rename"

	local stored_rate = record.shared and record.rate or nil
	local draft = {
		name = record.name,
		params = {},
		returns = {},
		shared = record.shared == true,
		rate_mode = not record.shared and "data"
			or type(stored_rate) == "number" and "custom"
			or stored_rate
			or "frame",
		hz = type(stored_rate) == "number" and stored_rate or DEFAULT_CUSTOM_HZ,
	}
	for i = 1, #record.params do
		draft.params[i] = as_text(record.params[i])
	end
	for i = 1, #record.returns do
		draft.returns[i] = as_text(record.returns[i])
	end

	local function typed(token, stored)
		return TextEdit.is_focused(token) and TextEdit.text() or stored or ""
	end
	local function param_token(i)
		return "function_form/param/" .. i
	end
	local function return_token(i)
		return "function_form/return/" .. i
	end

	local function typed_name()
		return trimmed(typed(name_token, draft.name))
	end
	local function name_problem()
		return IdeFunction.name_problem(target.function_owner, typed_name(), record.name)
	end

	---@return FunctionParam[]|nil, FunctionReturn[]|nil, string|nil
	local function read()
		local params, returns, seen = {}, {}, {}
		for i = 1, MAX_PARAMS do
			local param, problem = FunctionForm.parse_param(typed(param_token(i), draft.params[i]))
			if problem then
				return nil, nil, problem
			end
			if param then
				if seen[param.name] then
					return nil, nil, mod:localize("function_form_param_twice", param.name)
				end
				if seen["..."] then
					return nil, nil, mod:localize("function_form_vararg_last")
				end
				seen[param.name] = true
				params[#params + 1] = param
			end
		end
		for i = 1, MAX_RETURNS do
			returns[#returns + 1] = FunctionForm.parse_return(typed(return_token(i), draft.returns[i]))
		end
		local shared_problem = draft.shared and WorkspaceFunctions.shared_problem(params, nil)
		if shared_problem then
			return nil, nil, shared_problem
		end
		return params, returns, nil
	end

	---@return FunctionRate?
	local function rate()
		local rate_mode = draft.shared and draft.rate_mode
		if rate_mode == "custom" then
			return draft.hz
		end
		return (rate_mode == "data" or rate_mode == "animation") and rate_mode or nil
	end

	local function box(list, i, token, label_key, placeholder)
		local split = side_labelled(Control.text({
			label = mod:localize(label_key, i),
			token = token,
			plain = true,
			input_opts = { placeholder = i == 1 and placeholder or nil },
			get = function()
				return list[i] or ""
			end,
			set = function(text)
				list[i] = trimmed(text)
			end,
		}))
		split.hidden = function()
			return i > 1 and trimmed(list[i - 1]) == "" and trimmed(list[i]) == ""
		end
		return split
	end

	local rows = {
		side_labelled(Control.text({
			label = mod:localize("field_label_function_name"),
			token = name_token,
			plain = true,
			disabled = reader ~= nil,
			get = function()
				return draft.name
			end,
			set = function(text)
				draft.name = trimmed(text)
			end,
		})),
		help_row(function()
			if reader then
				return mod:localize("function_form_name_fixed", reader)
			end
			local key = name_problem()
			if key then
				return mod:localize(key), key ~= "function_form_name_help"
			end
			return mod:localize("function_form_name_free")
		end),
		Control.rule(),
	}
	for i = 1, MAX_PARAMS do
		rows[#rows + 1] =
			box(draft.params, i, param_token(i), "field_label_function_param", "unit Unit?  the player's unit")
	end
	rows[#rows + 1] = help_row(function()
		local _, _, problem = read()
		if problem then
			return problem, true
		end
		return mod:localize("function_form_param_help")
	end)
	rows[#rows + 1] = Control.rule()
	for i = 1, MAX_RETURNS do
		rows[#rows + 1] = box(draft.returns, i, return_token(i), "field_label_function_return", "string  the color")
	end
	rows[#rows + 1] = help_row(function()
		return mod:localize("function_form_return_help")
	end)
	rows[#rows + 1] = Control.rule()
	rows[#rows + 1] = side_labelled(Control.checkbox({
		label = mod:localize("field_label_function_shared"),
		plain = true,
		no_undo = true,
		get = function()
			return draft.shared
		end,
		set = function(on)
			draft.shared = on and true or false
		end,
	}))

	local function not_shared()
		return not draft.shared
	end
	local function not_custom()
		return not draft.shared or draft.rate_mode ~= "custom"
	end

	local rate_dropdown = Control.dropdown({
		label = mod:localize("field_label_function_rate"),
		token = "function_form/rate",
		plain = true,
		no_undo = true,
		absorb_hidden_next = true,
		tooltip = { id = "function_form_rate_tooltip" },

		options = function()
			for i = 1, #RATE_OPTIONS do
				local option = RATE_OPTIONS[i]
				local band = option.value ~= "custom" and option.value
				option.text = band
						and band ~= "frame"
						and mod:localize("function_form_rate_" .. band, Rows.rate_hz_text(band))
					or mod:localize("function_form_rate_" .. option.value)
			end
			return RATE_OPTIONS
		end,
		get = function()
			return draft.rate_mode
		end,
		set = function(value)
			draft.rate_mode = value
		end,
	})
	local hz_numeric = Control.numeric({
		label = mod:localize("field_label_function_rate_hz"),
		token = "function_form/rate_hz",
		plain = true,
		no_undo = true,
		hidden = not_custom,
		min = 0.1,
		max = 240,
		step = 1,
		decimals = 1,
		suffix = "hz",
		get = function()
			return draft.hz
		end,
		set = function(value)
			draft.hz = math.max(0.1, tonumber(value) or DEFAULT_CUSTOM_HZ)
		end,
	})
	rows[#rows + 1] = { rate_dropdown, hz_numeric, side_label = true, hidden = not_shared }
	rows[#rows + 1] = help_row(function()
		return mod:localize(draft.shared and "function_form_shared_on" or "function_form_shared_help")
	end)
	rows[#rows + 1] = Control.rule()
	rows[#rows + 1] = side_labelled(Control.button({
		label = mod:localize("field_label_function_delete"),
		field = "function_form/delete",
		text = mod:localize("function_form_delete"),
		disabled = function()
			return reader ~= nil
		end,
		on_click = on_delete,
	}))
	rows[#rows + 1] = help_row(function()
		return reader and mod:localize("function_form_delete_refused", reader)
			or mod:localize("function_form_delete_help")
	end)

	return {
		rows = rows,
		side = {
			label = mod:localize("function_form_call_sites"),
			width = CALL_SITES_W,
			model = {
				id = "function_form/call_sites",
				columns = CallSites.COLUMNS,
				rows = CallSites.rows(CallSites.collect(target.function_owner, record.name)),
				always_open = true,
				row_borders = true,
				text_color = CALL_SITES_TEXT,
				empty_text = mod:localize("function_form_call_sites_none"),
				view = { scroll = 0, accum = 0, open = {} },
			},
		},

		commit_on_close = true,
		can_commit = function()
			local _, _, problem = read()
			return problem == nil and (reader ~= nil or name_problem() == nil)
		end,
		on_commit = function()
			local params, returns = read()
			if not params then
				return false
			end
			local name = reader and record.name or typed_name()

			local shared, every = draft.shared, rate()
			if
				name == record.name
				and signature_text(params, returns) == signature_text(record.params, record.returns)
				and shared == (record.shared == true)
				and every == stored_rate
			then
				on_done(true, nil, name)
				return true
			end

			local fields = { name = name, params = params, returns = returns, shared = shared, rate = every or false }
			local ok, reason = IdeFunction.write(target, fields, true)
			on_done(ok, reason, ok and name or record.name)
			return ok
		end,
	}
end

mod.hud_studio_function_form = FunctionForm

return FunctionForm
