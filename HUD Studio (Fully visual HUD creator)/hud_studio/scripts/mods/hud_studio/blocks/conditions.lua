---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_conditions then
	return mod.hud_studio_conditions
end

local tonumber = tonumber
local tostring = tostring
local pcall = pcall
local string_find = string.find

local Conditions = {}

Conditions.MAX_ROWS = 16

local function as_numbers(lhs, rhs)
	local a, b = tonumber(lhs), tonumber(rhs)
	if a and b then
		return a, b
	end
	return nil, nil
end

local function op_eq(lhs, rhs)
	local a, b = as_numbers(lhs, rhs)
	if a then
		return a == b
	end
	return tostring(lhs) == tostring(rhs)
end

local function op_lt(lhs, rhs)
	local a, b = as_numbers(lhs, rhs)
	return a ~= nil and a < b
end

local function op_le(lhs, rhs)
	local a, b = as_numbers(lhs, rhs)
	return a ~= nil and a <= b
end

local NUMERIC = { number = true, integer = true }
local ORDERED = { number = true, integer = true }

local EQUATABLE = { number = true, integer = true, string = true, material = true }

local DIRECTED = { number = true, integer = true, string = true }
local ANY = { number = true, integer = true, string = true, material = true, boolean = true }

local TEXT = { string = true, material = true }

local alternatives_cache = {}

local function alternatives(pattern)
	local list = alternatives_cache[pattern]
	if not list then
		list = {}
		for piece in pattern:gmatch("[^|]+") do
			list[#list + 1] = piece
		end
		alternatives_cache[pattern] = list
	end
	return list
end

local function op_match(lhs, rhs)
	local text = tostring(lhs)
	local list = alternatives(tostring(rhs))
	for i = 1, #list do
		local ok, start = pcall(string_find, text, list[i])
		if ok and start then
			return true
		end
	end
	return false
end

Conditions.OPS = {
	{
		id = "true",
		loc = "cond_op_true",
		arity = 0,
		types = ANY,
		fn = function(lhs)

			return lhs and lhs ~= 0 and true or false
		end,
	},
	{
		id = "false",
		loc = "cond_op_false",
		arity = 0,
		types = ANY,
		fn = function(lhs)
			return not (lhs and lhs ~= 0)
		end,
	},
	{ id = "==", loc = "cond_op_equal_to", arity = 1, types = EQUATABLE, fn = op_eq },

	{ id = "match", loc = "cond_op_matching", arity = 1, types = TEXT, fn = op_match },
	{ id = "<", loc = "cond_op_below", arity = 1, types = ORDERED, fn = op_lt },
	{ id = "<=", loc = "cond_op_at_most", arity = 1, types = ORDERED, fn = op_le },
	{
		id = ">",
		loc = "cond_op_above",
		arity = 1,
		types = ORDERED,
		fn = function(lhs, rhs)
			return op_lt(rhs, lhs)
		end,
	},
	{
		id = ">=",
		loc = "cond_op_at_least",
		arity = 1,
		types = ORDERED,
		fn = function(lhs, rhs)
			return op_le(rhs, lhs)
		end,
	},
	{
		id = "between",
		loc = "cond_op_between",
		arity = 2,
		types = NUMERIC,

		fn = function(lhs, rhs, rhs2)
			local value = tonumber(lhs)
			local lo, hi = tonumber(rhs), tonumber(rhs2)
			if not value or not lo or not hi then
				return false
			end
			if lo > hi then
				lo, hi = hi, lo
			end
			return value >= lo and value <= hi
		end,
	},

	{ id = "changed", loc = "cond_op_changed", arity = 0, types = ANY, fn = nil, stateful = true },

	{
		id = "increased",
		loc = "cond_op_increased",
		arity = 0,
		types = DIRECTED,
		fn = nil,
		stateful = true,
		compare = function(previous, current)
			return current > previous
		end,
	},
	{
		id = "decreased",
		loc = "cond_op_decreased",
		arity = 0,
		types = DIRECTED,
		fn = nil,
		stateful = true,
		compare = function(previous, current)
			return current < previous
		end,
	},
}

Conditions.OP_BY_ID = {}
for i = 1, #Conditions.OPS do
	local op = Conditions.OPS[i]
	Conditions.OP_BY_ID[op.id] = op
end

Conditions.DEFAULT_OP = "=="

Conditions.UNLESS = "unless"

function Conditions.unless_index(rows)
	for i = 1, rows and #rows or 0 do
		if rows[i].join == Conditions.UNLESS then
			return i
		end
	end
	return nil
end

function Conditions.op(id)
	return id and Conditions.OP_BY_ID[id] or nil
end

function Conditions.ops_for(data_type, current)
	if not data_type then
		return Conditions.OPS
	end
	local out = {}
	local offered = false
	for i = 1, #Conditions.OPS do
		local op = Conditions.OPS[i]
		if op.types[data_type] then
			out[#out + 1] = op
			offered = true
		elseif op.id == current then
			out[#out + 1] = op
		end
	end
	if not offered then
		return Conditions.OPS
	end
	return out
end

function Conditions.coerce_op(data_type, wanted)
	local op = Conditions.op(wanted)
	if op and (not data_type or op.types[data_type]) then
		return op.id
	end
	local offered = Conditions.ops_for(data_type)
	for i = 1, #offered do
		if offered[i].id == Conditions.DEFAULT_OP then
			return Conditions.DEFAULT_OP
		end
	end
	return offered[1] and offered[1].id or Conditions.DEFAULT_OP
end

function Conditions.default_row()
	return { join = "and", op = Conditions.DEFAULT_OP, lhs = { kind = "fixed" } }
end

function Conditions.default_spec()
	return { rows = {} }
end

function Conditions.normalize(spec)
	if type(spec) ~= "table" then
		spec = Conditions.default_spec()
	end
	local rows = spec.rows
	if type(rows) ~= "table" then
		rows = {}
		spec.rows = rows
	end

	local write = 0
	local has_unless = false
	for i = 1, #rows do
		local row = rows[i]
		if type(row) == "table" and write < Conditions.MAX_ROWS then
			if row.join == Conditions.UNLESS and not has_unless then
				has_unless = true
			else

				row.join = (row.join == "or" or row.join == Conditions.UNLESS) and "or" or "and"
			end
			row.negate = row.negate and true or nil
			row.op = Conditions.OP_BY_ID[row.op] and row.op or Conditions.DEFAULT_OP
			if type(row.lhs) ~= "table" then
				row.lhs = { kind = "fixed" }
			end
			write = write + 1
			rows[write] = row
		end
	end
	for i = #rows, write + 1, -1 do
		rows[i] = nil
	end
	spec.linger = tonumber(spec.linger)
	spec.delay = tonumber(spec.delay)
	if spec.linger and spec.linger <= 0 then
		spec.linger = nil
	end
	if spec.delay and spec.delay <= 0 then
		spec.delay = nil
	end
	return spec
end

local function eval_row(row, ctx, scratch, index)
	local lhs = row.lhs and row.lhs(ctx)
	local result
	if row.stateful then

		if scratch then

			local current = lhs
			if current == nil then
				current = false
			end
			local previous = scratch[index]
			local compare = row.op.compare
			if compare then

				local previous_number, current_number = tonumber(previous), tonumber(current)
				result = previous_number ~= nil and current_number ~= nil and compare(previous_number, current_number)
			else
				result = previous ~= nil and previous ~= current
			end
			scratch[index] = current
		else
			result = false
		end
	else
		result = row.op.fn(lhs, row.rhs and row.rhs(ctx), row.rhs2 and row.rhs2(ctx)) and true or false
	end
	if row.negate then
		return not result
	end
	return result
end

local function eval_range(rows, first, last, ctx, scratch, truth, live)
	local result, term = false, true
	for i = first, last do
		local row = rows[i]
		if i > first and row.join == "or" then
			result = result or term
			term = true
		end

		if truth or (live and term and not result) or row.stateful then
			local row_truth = eval_row(row, ctx, scratch, i)
			if truth then
				truth[i] = row_truth
			end
			if term then
				term = row_truth
			end
		end
	end
	return result or term
end

function Conditions.evaluate(rows, ctx, scratch, truth)
	local count = rows and #rows or 0
	if count == 0 then
		return true
	end
	local unless_at = rows.unless_at
	if not unless_at then
		return eval_range(rows, 1, count, ctx, scratch, truth, true)
	end
	local main = eval_range(rows, 1, unless_at - 1, ctx, scratch, truth, true)

	local exception = eval_range(rows, unless_at, count, ctx, scratch, truth, main)
	return main and not exception
end

local watched = setmetatable({}, { __mode = "k" })

local TRUTH_TTL = 0.5

function Conditions.watch(spec)
	if spec and not watched[spec] then
		watched[spec] = {}
	end
end

function Conditions.unwatch(spec)
	if spec then
		watched[spec] = nil
	end
end

---@param spec table|nil
---@return boolean
function Conditions.is_watched(spec)
	return spec ~= nil and watched[spec] ~= nil
end

---@return table|nil
function Conditions.truth_table(spec, now)
	local truth = spec and watched[spec]
	if truth then
		truth.t = now
	end
	return truth
end

---@return boolean|nil
function Conditions.row_truth(spec, i, now)
	local truth = spec and watched[spec]
	if not truth or not truth.t or (now and (now - truth.t) > TRUTH_TTL) then
		return nil
	end
	return truth[i]
end

function Conditions.sentence(spec, label_of)
	local rows = spec and spec.rows
	if type(rows) ~= "table" or #rows == 0 then
		return nil
	end
	local parts = {}
	for i = 1, #rows do
		local row = rows[i]
		local op = Conditions.op(row.op) or Conditions.OP_BY_ID[Conditions.DEFAULT_OP]
		if row.join == Conditions.UNLESS then

			parts[#parts + 1] = mod:localize("cond_sentence_unless")
		elseif i > 1 then
			parts[#parts + 1] = (row.join == "or") and mod:localize("cond_sentence_or")
				or mod:localize("cond_sentence_and")
		end
		parts[#parts + 1] = label_of(row.lhs, row, "lhs")
		parts[#parts + 1] = row.negate and mod:localize("cond_sentence_is_not") or mod:localize("cond_sentence_is")
		parts[#parts + 1] = mod:localize(op.loc)
		if op.arity >= 1 then
			parts[#parts + 1] = label_of(row.rhs, row, "rhs")
		end
		if op.arity >= 2 then
			parts[#parts + 1] = mod:localize("cond_sentence_and")
			parts[#parts + 1] = label_of(row.rhs2, row, "rhs2")
		end
	end
	return table.concat(parts, " ")
end

local IDENTIFIER = "^[%a_][%w_]*$"
local RESERVED = {}
for word in
	("and break do else elseif end false for function goto if in local nil not or repeat return then true until while"):gmatch(
		"%a+"
	)
do
	RESERVED[word] = true
end

local function literal(value)
	if type(value) == "string" then
		return string.format("%q", value)
	end
	return tostring(value)
end

local function index_code(base, key)
	if key:match(IDENTIFIER) and not RESERVED[key] then
		return base .. "." .. key
	end
	return base .. "[" .. literal(key) .. "]"
end

local function local_name(used, stem, row_index)
	local name = tostring(stem):gsub("[^%w_]", "_")
	if not name:match("^[%a_]") then
		name = "_" .. name
	end
	name = name .. "_" .. row_index
	while used[name] do
		name = name .. "_"
	end
	used[name] = true
	return name
end

local function operand_code(out, used, binding, row_index, slot)
	local kind = binding and binding.kind
	if kind == "source" and type(binding.source) == "string" and type(binding.field) == "string" then

		local path = index_code("sources", binding.source)
		local guards, leaf, depth = {}, binding.source, 0
		for segment in binding.field:gmatch("[^.]+") do
			depth = depth + 1
			if depth >= 3 then
				guards[#guards + 1] = path
			end
			path = index_code(path, segment)
			leaf = segment
		end
		guards[#guards + 1] = path
		local name = local_name(used, leaf, row_index)
		out[#out + 1] = "local " .. name .. " = " .. table.concat(guards, " and ")
		return { code = name, literal = false }
	elseif kind == "code" then

		local name = local_name(used, slot, row_index)
		out[#out + 1] = "local " .. name
		out[#out + 1] = "do"
		out[#out + 1] = "\tlocal value"
		for line in (tostring(binding.body or "") .. "\n"):gmatch("(.-)\r?\n") do
			out[#out + 1] = "\t" .. line
		end
		out[#out + 1] = "\t" .. name .. " = value"
		out[#out + 1] = "end"
		return { code = name, literal = false }
	elseif kind == "variable" and type(binding.variable) == "string" then

		local name = local_name(used, binding.variable, row_index)
		out[#out + 1] = "local " .. name .. " = " .. index_code("vars", binding.variable)
		return { code = name, literal = false }
	end
	local value = nil
	if kind ~= "source" and binding then
		value = binding.value
	end
	return { code = literal(value), literal = true, value = value }
end

local function number_code(operand)
	if operand.literal then
		local number = tonumber(operand.value)
		return number and literal(number) or nil, nil
	end
	local cast = "tonumber(" .. operand.code .. ")"
	return cast, cast .. " ~= nil"
end

local function ordered_code(a, comparison, b)
	local a_code, a_guard = number_code(a)
	local b_code, b_guard = number_code(b)
	if not a_code or not b_code then
		return "false"
	end
	local parts = {}
	parts[#parts + 1] = a_guard
	parts[#parts + 1] = b_guard
	parts[#parts + 1] = a_code .. " " .. comparison .. " " .. b_code
	return table.concat(parts, " and ")
end

local function truthy_code(lhs)
	return lhs.code .. " and " .. lhs.code .. " ~= 0"
end

local OP_CODE = {
	["true"] = truthy_code,
	["false"] = function(lhs)
		return "not (" .. truthy_code(lhs) .. ")"
	end,
	["=="] = function(lhs, rhs)

		if lhs.literal and not rhs.literal then
			lhs, rhs = rhs, lhs
		end
		if rhs.literal then
			local number = tonumber(rhs.value)
			if number then
				return "tonumber(" .. lhs.code .. ") == " .. literal(number)
			end
			return "tostring(" .. lhs.code .. ") == " .. literal(tostring(rhs.value))
		end
		local a, b = lhs.code, rhs.code
		return "tonumber("
			.. a
			.. ") ~= nil and tonumber("
			.. a
			.. ") == tonumber("
			.. b
			.. ") or tostring("
			.. a
			.. ") == tostring("
			.. b
			.. ")"
	end,

	match = function(lhs, rhs)
		local text = "tostring(" .. lhs.code .. ")"
		if rhs.literal then
			local list = alternatives(tostring(rhs.value))
			if #list == 0 then
				return "false"
			end
			local parts = {}
			for i = 1, #list do
				parts[i] = "string.find(" .. text .. ", " .. literal(list[i]) .. ") ~= nil"
			end
			return table.concat(parts, " or ")
		end
		return "(function(text, pattern)"
			.. " for piece in string.gmatch(pattern, \"[^|]+\") do"
			.. " if string.find(text, piece) then return true end"
			.. " end return false end)("
			.. text
			.. ", tostring("
			.. rhs.code
			.. "))"
	end,
	["<"] = function(lhs, rhs)
		return ordered_code(lhs, "<", rhs)
	end,
	["<="] = function(lhs, rhs)
		return ordered_code(lhs, "<=", rhs)
	end,
	[">"] = function(lhs, rhs)
		return ordered_code(lhs, ">", rhs)
	end,
	[">="] = function(lhs, rhs)
		return ordered_code(lhs, ">=", rhs)
	end,
	between = function(lhs, rhs, rhs2)
		local value, value_guard = number_code(lhs)
		local lo, lo_guard = number_code(rhs)
		local hi, hi_guard = number_code(rhs2)
		if not value or not lo or not hi then
			return "false"
		end
		if rhs.literal and rhs2.literal then

			if tonumber(rhs.value) > tonumber(rhs2.value) then
				lo, hi = hi, lo
			end
		else
			lo, hi = "math.min(" .. lo .. ", " .. hi .. ")", "math.max(" .. lo .. ", " .. hi .. ")"
		end
		local parts = {}
		parts[#parts + 1] = value_guard
		parts[#parts + 1] = lo_guard
		parts[#parts + 1] = hi_guard
		parts[#parts + 1] = lo .. " <= " .. value
		parts[#parts + 1] = value .. " <= " .. hi
		return table.concat(parts, " and ")
	end,
}

local function group_code(out, rows, row_codes, first, last)
	for i = first, last do
		local join = ""
		if i > first then
			join = (rows[i].join == "or") and "or " or "and "
		end
		out[#out + 1] = "\t" .. join .. row_codes[i]
	end
end

function Conditions.to_code(spec, result_var, key)
	local rows = spec and spec.rows
	local count = type(rows) == "table" and #rows or 0
	local out = { "-- Generated from the Condition Builder." }

	if spec and (spec.linger or spec.delay) then
		out[#out + 1] = "-- Linger / Delay are not part of this code."
	end
	if count == 0 then
		out[#out + 1] = result_var .. " = true"
		return table.concat(out, "\n")
	end

	local used = { [result_var] = true, main = true, exception = true }
	local row_codes = {}
	for i = 1, count do
		local row = rows[i]
		local op = Conditions.op(row.op) or Conditions.OP_BY_ID[Conditions.DEFAULT_OP]
		local lhs = operand_code(out, used, row.lhs, i, "lhs")
		local code
		if op.stateful then

			code = local_name(used, op.id, i)
			out[#out + 1] = "local "
				.. code
				.. " = anim."
				.. op.id
				.. "(state, "
				.. literal(key .. "_" .. i)
				.. ", "
				.. lhs.code
				.. ")"
		else
			local rhs = op.arity >= 1 and operand_code(out, used, row.rhs, i, "rhs") or nil
			local rhs2 = op.arity >= 2 and operand_code(out, used, row.rhs2, i, "rhs2") or nil
			code = OP_CODE[op.id](lhs, rhs, rhs2)
		end
		if not code:match(IDENTIFIER) then
			code = "(" .. code .. ")"
		end
		row_codes[i] = row.negate and ("not " .. code) or code
	end

	local boundary = Conditions.unless_index(rows)
	if not boundary then
		out[#out + 1] = result_var .. " = ("
		group_code(out, rows, row_codes, 1, count)
		out[#out + 1] = ") and true or false"
	elseif boundary == 1 then
		out[#out + 1] = result_var .. " = not ("
		group_code(out, rows, row_codes, 1, count)
		out[#out + 1] = ")"
	else
		out[#out + 1] = "local main = ("
		group_code(out, rows, row_codes, 1, boundary - 1)
		out[#out + 1] = ")"
		out[#out + 1] = "local exception = ("
		group_code(out, rows, row_codes, boundary, count)
		out[#out + 1] = ")"
		out[#out + 1] = result_var .. " = main and not exception and true or false"
	end
	return table.concat(out, "\n")
end

mod.hud_studio_conditions = Conditions

return Conditions
