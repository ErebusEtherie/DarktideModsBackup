---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_rebind then
	return mod.hud_studio_rebind
end

local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Migrate = mod:core(mod.hud_studio_migrate, "document/migrate")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local Variables = mod:core(mod.hud_studio_variables, "document/variables")

local GROUP_KEY = Variables.key({ variable = "", scope = "group" })

---@class Rebind
local Rebind = {}

Rebind.ANY_PLAYER = "*any_player"

local PAYLOAD_KEYS =
	{ "source", "field", "options", "body", "thresholds", "conditions", "variable", "cases", "screen", "parked_material" }

local LIVE_KEYS = {
	source = { source = true, field = true, options = true },
	code = { body = true },
	variable = { variable = true },

	cases = { cases = true },
	thresholds = { thresholds = true },
	conditions = { conditions = true },
	screen = { screen = true },

	sound = { conditions = true },
}
local NO_KEYS = {}

---@param binding Binding
---@param rules_by_default boolean|nil  the carrier reads any kind but code / source / variable as a rule list
---@return table<string, boolean>
local function live_keys(binding, rules_by_default)
	local kind = binding.kind
	if rules_by_default and kind ~= "code" and kind ~= "source" and kind ~= "variable" then
		return LIVE_KEYS.conditions
	end
	return LIVE_KEYS[kind] or NO_KEYS
end

---@param binding Binding|nil
---@param visit fun(binding: Binding, live: table<string, boolean>|nil)
---@param live_only boolean|nil
---@param rules_by_default boolean|nil
local function walk(binding, visit, live_only, rules_by_default)
	if type(binding) ~= "table" then
		return
	end
	local live = live_only and live_keys(binding, rules_by_default) or nil
	visit(binding, live)

	local thresholds = binding.thresholds
	if thresholds and (not live or live.thresholds) then
		walk(thresholds.current, visit, live_only)
		walk(thresholds.max, visit, live_only)
	end

	local function walk_rows(spec)
		local rows = spec and spec.rows
		for i = 1, #(rows or NO_KEYS) do
			walk(rows[i].lhs, visit, live_only)
			walk(rows[i].rhs, visit, live_only)
			walk(rows[i].rhs2, visit, live_only)
		end
	end

	if not live or live.conditions then
		walk_rows(binding.conditions)
	end

	walk(binding.read, visit, live_only)
	local cases = binding.cases
	if cases and (not live or live.cases) then
		for i = 1, #cases do
			walk_rows(cases[i].conditions)
			walk(cases[i].read, visit, live_only)
		end
	end
end

---@param block Block|BlockData
---@param visit fun(binding: Binding|nil, rules_by_default: boolean|nil)
local function each_carrier(block, visit)
	visit(block.visible, true)
	visit(block.opacity)
	visit(block.scale)
	visit(block.shift)

	local events = block.events or {}
	for i = 1, #events do
		visit(events[i].when, true)

		local actions = events[i].actions or {}
		for j = 1, #actions do
			visit(actions[j].volume_read)
		end
	end

	local variables = block.variables or {}
	for i = 1, #variables do
		visit(variables[i].binding)
	end

	local nodes = block.nodes or {}
	for i = 1, #nodes do
		local callbacks = nodes[i].callbacks
		if callbacks then
			visit(callbacks.style)
			for field, binding in pairs(callbacks.value or {}) do
				visit(binding, field == "visible")
			end
		end
	end
end

---@param block Block|BlockData
---@param visit fun(binding: Binding, live: table<string, boolean>|nil)
---@param live_only boolean|nil  leave out the payloads no field is running
local function each_binding(block, visit, live_only)
	each_carrier(block, function(binding, rules_by_default)
		walk(binding, visit, live_only, rules_by_default)
	end)
end

---@param block Block|BlockData
---@param visit fun(players: table<string, table<string, boolean>>)
local function each_players(block, visit)
	if type(block.players) == "table" then
		visit(block.players)
	end
	local nodes = block.nodes or {}
	for i = 1, #nodes do
		if type(nodes[i].players) == "table" then
			visit(nodes[i].players)
		end
	end
end

---@param block Block|BlockData
---@param visit fun(id: string)
local function each_checked_slot(block, visit)
	each_players(block, function(players)
		for id, checks in pairs(players) do
			if type(checks) == "table" and next(checks) ~= nil then
				visit(id)
			end
		end
	end)
end

local SLOT_LOCKED = {}
for i = 1, #Visibility.PLAYER_CHECKS do
	local check = Visibility.PLAYER_CHECKS[i]
	if check.slot then
		SLOT_LOCKED[check.value] = true
	end
end

---@param checks table<string, boolean>
---@return boolean
local function has_movable_check(checks)
	for check_id in pairs(checks) do
		if not SLOT_LOCKED[check_id] then
			return true
		end
	end
	return false
end

local MY_SOURCE = "player_1"

---@param body string
---@param to string
---@return string body, integer replacements
local function rewrite_my(body, to)
	local replacement = "sources." .. to
	local n = 0
	local out = string.gsub(body, "()%f[%w_]my%f[^%w_]()", function(start, finish)
		local before = string.sub(body, 1, start - 1)
		if string.find(before, "[^%.]%.%s*$") or string.find(before, "^%.%s*$") or string.find(before, ":%s*$") then
			return nil
		end
		local after = string.sub(body, finish)
		if string.find(after, "^%s*=[^=]") or string.find(after, "^%s*=$") then
			return nil
		end
		n = n + 1
		return replacement
	end)
	return out, n
end

---@param segments CodeSegment[]
---@param i integer
---@return boolean
local function is_index_key(segments, i)
	local prev, next_segment = segments[i - 1], segments[i + 1]
	return segments[i].inner ~= nil
		and prev ~= nil
		and prev.kind == "code"
		and string.find(prev.text, "%[%s*$") ~= nil
		and next_segment ~= nil
		and next_segment.kind == "code"
		and string.find(next_segment.text, "^%s*%]") ~= nil
end

---@param body string
---@param from string
---@param to string
---@return string body, integer replacements
local function rewrite_code(body, from, to)
	local segments = Migrate.split_code(body)
	local n = 0
	for i = 1, #segments do
		local segment = segments[i]
		if segment.kind == "code" then
			local text, k = Migrate.rewrite_body(segment.text, from, to)
			n = n + k
			if from == MY_SOURCE then
				text, k = rewrite_my(text, to)
				n = n + k
			end
			segment.text = text
		elseif segment.inner == from and is_index_key(segments, i) then
			segment.text = segment.quote .. to .. segment.quote
			n = n + 1
		end
	end
	if n == 0 then
		return body, 0
	end
	local parts = {}
	for i = 1, #segments do
		parts[i] = segments[i].text
	end
	return table.concat(parts), n
end

---@param body string|nil
---@param id string
---@return boolean
local function body_reads(body, id)
	return type(body) == "string" and select(2, rewrite_code(body, id, id)) > 0
end

---@param source_id string
---@param field string|nil
---@return boolean
local function has_field(source_id, field)
	if not field then
		return true
	end
	local source = Registry.get(source_id)
	return source ~= nil and DataTypes.shape_at(source.fields, field) ~= nil
end

---@param block Block|BlockData
---@param live_only boolean|nil
---@return string[]
function Rebind.sources_used(block, live_only)
	local seen, ids = {}, {}
	local function add(id)
		if id and not seen[id] then
			seen[id] = true
			ids[#ids + 1] = id
		end
	end
	each_binding(block, function(binding, live)
		if not live or live.source then
			add(binding.source)
		end
	end, live_only)
	each_checked_slot(block, add)
	table.sort(ids)
	return ids
end

---@param block Block|BlockData
---@return string[]
function Rebind.rebind_candidates(block)
	local ids = Rebind.sources_used(block)
	local seen = {}
	for i = 1, #ids do
		seen[ids[i]] = true
	end
	local function scan(body)
		if type(body) ~= "string" then
			return
		end
		local segments = Migrate.split_code(body)
		for i = 1, #segments do
			local segment = segments[i]
			local text = segment.kind == "code" and segment.text
				or is_index_key(segments, i) and segment.inner
				or ""
			for id in string.gmatch(text, "%f[%w_](player_%d+)%f[^%w_]") do
				if not seen[id] then
					seen[id] = true
					ids[#ids + 1] = id
				end
			end
		end
		if not seen[MY_SOURCE] and body_reads(body, MY_SOURCE) then
			seen[MY_SOURCE] = true
			ids[#ids + 1] = MY_SOURCE
		end
	end
	each_binding(block, function(binding)
		scan(binding.body)
	end)
	scan(block.script and block.script.body)
	table.sort(ids)
	return ids
end

---@param block Block|BlockData
---@param ids string[]
---@param counts table<string, integer>
function Rebind.count_reads(block, ids, counts)
	for i = 1, #ids do
		counts[ids[i]] = counts[ids[i]] or 0
	end
	local function count_id(id)
		if counts[id] then
			counts[id] = counts[id] + 1
		end
	end
	local function count_body(body)
		for i = 1, #ids do
			if body_reads(body, ids[i]) then
				count_id(ids[i])
			end
		end
	end

	each_binding(block, function(binding, live)
		if live.source and binding.source then
			count_id(binding.source)
		end
		if live.body then
			count_body(binding.body)
		end
	end, true)
	count_body(block.script and block.script.body)
	each_checked_slot(block, count_id)
end

---@param block Block|BlockData
---@param from string|nil
---@param to string|nil
---@param include_code boolean|"bindings"|"script"|nil  also rewrite `from` inside code: true is

---@param dry_run boolean|nil
---@return integer changed              bindings and quick-condition rows repointed
---@return integer skipped              left alone (the new source lacks the field, or cannot take the row)
---@return integer code                 code bodies rewritten
function Rebind.run(block, from, to, include_code, dry_run)
	local changed, skipped, code = 0, 0, 0
	if not (block and from and to) or from == to then
		return changed, skipped, code
	end

	if from == Rebind.ANY_PLAYER then
		local used = include_code and Rebind.rebind_candidates(block) or Rebind.sources_used(block)
		for i = 1, #used do
			if string.match(used[i], "^player_%d+$") then
				local slot_changed, slot_skipped, slot_code = Rebind.run(block, used[i], to, include_code, dry_run)
				changed, skipped, code = changed + slot_changed, skipped + slot_skipped, code + slot_code
			end
		end
		return changed, skipped, code
	end

	local rewrite_bodies = include_code == true or include_code == "bindings"
	local rewrite_script = include_code == true or include_code == "script"

	each_binding(block, function(binding)
		if binding.source == from then
			if has_field(to, binding.field) then
				changed = changed + 1
				if not dry_run then
					binding.source = to

					if binding.options ~= nil then
						local source = Registry.get(to)
						binding.options =
							DataTypes.clean_options(DataTypes.shape_at(source and source.fields, binding.field), binding.options)
					end
				end
			else
				skipped = skipped + 1
			end
		end

		if rewrite_bodies and type(binding.body) == "string" then
			local body, n = rewrite_code(binding.body, from, to)
			if n > 0 then
				code = code + 1
				if not dry_run then
					binding.body = body
				end
			end
		end
	end)

	each_players(block, function(players)
		local checks = players[from]
		if type(checks) ~= "table" or not has_movable_check(checks) then
			return
		end
		local target = players[to]
		if type(target) == "table" and has_movable_check(target) or not string.match(to, "^player_%d+$") then
			skipped = skipped + 1
			return
		end
		changed = changed + 1
		if dry_run then
			return
		end
		if type(target) ~= "table" then
			target = {}
			players[to] = target
		end
		for check_id, ticked in pairs(checks) do
			if not SLOT_LOCKED[check_id] then
				target[check_id] = ticked
				checks[check_id] = nil
			end
		end
		if next(checks) == nil then
			players[from] = nil
		end
	end)

	local script = block.script
	if rewrite_script and script and type(script.body) == "string" then
		local body, n = rewrite_code(script.body, from, to)
		if n > 0 then
			code = code + 1
			if not dry_run then
				script.body = body
			end
		end
	end

	return changed, skipped, code
end

---@param block Block|BlockData
---@return table<string, integer>
function Rebind.variable_uses_by_id(block)
	local uses = {}

	local counted_in, body_index = {}, 0
	local function count_body(body)
		if type(body) ~= "string" then
			return
		end
		body_index = body_index + 1

		for prefix, id in body:gmatch("%f[%w_]([%w_]*vars)%s*%.%s*([%a_][%w_]*)") do
			local key = prefix == "vars" and id or prefix == "group_vars" and GROUP_KEY .. id or nil
			if key and counted_in[key] ~= body_index then
				counted_in[key] = body_index
				uses[key] = (uses[key] or 0) + 1
			end
		end
	end
	each_binding(block, function(binding, live)
		if live.variable and binding.variable ~= nil then
			local key = Variables.key(binding)
			uses[key] = (uses[key] or 0) + 1
		end
		if live.body then
			count_body(binding.body)
		end
	end, true)
	count_body(block.script and block.script.body)
	return uses
end

---@param block Block|BlockData
---@param folder FolderData?
---@return integer
function Rebind.missing_group_reads(block, folder)
	local missing = 0
	for key in pairs(Rebind.variable_uses_by_id(block)) do
		local id, is_group = Variables.unkey(key)
		if is_group and not Variables.find(folder and folder.variables, id) then
			missing = missing + 1
		end
	end
	return missing
end

---@param block Block|BlockData
---@param id string
---@return integer
function Rebind.variable_uses(block, id)
	return Rebind.variable_uses_by_id(block)[id] or 0
end

---@param variable VariableData
---@param id string
---@return boolean
function Rebind.reads_variable(variable, id)
	local reads = false
	walk(variable.binding, function(binding, live)
		if live.variable and Variables.key(binding) == id then
			reads = true
		end
	end, true)
	return reads
end

---@param block Block|BlockData
---@param nodes Node[]
---@param dest Block|BlockData|nil  nil = a block with no variables
---@return boolean
function Rebind.nodes_use_variables(block, nodes, dest)
	local uses = Rebind.variable_uses_by_id({ nodes = nodes })
	local dest_ids = {}
	local dest_variables = dest and dest.variables or {}
	for i = 1, #dest_variables do
		dest_ids[dest_variables[i].id] = true
	end
	local variables = block.variables or {}
	for i = 1, #variables do
		local id = variables[i].id
		if uses[id] and not dest_ids[id] then
			return true
		end
	end
	return false
end

---@param block Block|BlockData
---@param from string
---@param to string
function Rebind.rename_variable(block, from, to)
	each_binding(block, function(binding)

		if binding.variable == from and binding.scope == nil then
			binding.variable = to
		end
	end)
end

---@param binding Binding|nil
---@param rules_by_default boolean|nil  the carrier reads any kind but code / source / variable as a rule list
---@param dry_run boolean|nil
---@return integer cleaned  records that held a parked payload
local function strip(binding, rules_by_default, dry_run)
	if type(binding) ~= "table" then
		return 0
	end
	local live = live_keys(binding, rules_by_default)

	local cleaned = 0
	for i = 1, #PAYLOAD_KEYS do
		local key = PAYLOAD_KEYS[i]
		if binding[key] ~= nil and not live[key] then
			cleaned = 1
			if not dry_run then
				binding[key] = nil
			end
		end
	end

	local thresholds = live.thresholds and binding.thresholds
	if thresholds then
		cleaned = cleaned + strip(thresholds.current, nil, dry_run) + strip(thresholds.max, nil, dry_run)
	end
	local function strip_rows(spec)
		local rows = spec and spec.rows
		for i = 1, #(rows or NO_KEYS) do
			cleaned = cleaned
				+ strip(rows[i].lhs, nil, dry_run)
				+ strip(rows[i].rhs, nil, dry_run)
				+ strip(rows[i].rhs2, nil, dry_run)
		end
	end
	strip_rows(live.conditions and binding.conditions)
	local cases = live.cases and binding.cases
	for i = 1, #(cases or NO_KEYS) do
		strip_rows(cases[i].conditions)
	end
	return cleaned
end

---@param block Block|BlockData
---@param dry_run boolean|nil
---@return integer cleaned  records that held a parked payload
function Rebind.cleanup(block, dry_run)
	local cleaned = 0
	each_carrier(block, function(binding, rules_by_default)
		cleaned = cleaned + strip(binding, rules_by_default, dry_run)
	end)
	return cleaned
end

mod.hud_studio_rebind = Rebind

return Rebind
