---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_commands then
	return mod.hud_studio_commands
end

local Session = mod:core(mod.hud_studio_session, "document/session")
local Store = mod:core(mod.hud_studio_store, "document/store")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")
local History = mod:core(mod.hud_studio_history, "document/history")
local Variables = mod:core(mod.hud_studio_variables, "document/variables")
local Rebind = mod:core(mod.hud_studio_rebind, "document/rebind")
local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local NodeTypes = mod:core(mod.hud_studio_node_registry, "blocks/registry")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local SimpleAssets = mod:core(mod.hud_studio_simple_assets, "blocks/simple_assets")
local SimpleAudio = mod:core(mod.hud_studio_simple_audio, "blocks/simple_audio")
local NodeGroups = mod:core(mod.hud_studio_node_groups, "document/node_groups")
local ExportAssets = mod:core(mod.hud_studio_export_assets, "document/export_assets")
local LibraryInsert = mod:core(mod.hud_studio_library_insert, "document/library_insert")
local WorkspaceFunctions = mod:core(mod.hud_studio_workspace_functions, "document/workspace_functions")

---@class Commands
local Commands = {}

---@param bi integer|nil
---@param what string|nil
function Commands.save(bi, what)

	local ok, reason
	if bi then
		ok, reason = Session.save(bi)
	else
		reason = "not in the document"
	end
	if not ok then
		mod.dl.log.error("failed to save %s: %s", what or "block", tostring(reason))
	end
end

---@param what string|nil
function Commands.save_canvas(what)
	local ok, reason = Session.save_canvas()
	if not ok then
		mod.dl.log.error("failed to save %s: %s", what or "canvas", tostring(reason))
	end
end

---@param place_x number|nil
---@param place_y number|nil
---@param folder string|nil
---@return integer|nil index  where the new block ended up
function Commands.add_block(place_x, place_y, folder)
	local index, reason = Session.add_block()
	if not index then
		mod.dl.log.error("failed to add block: %s", tostring(reason))
		return nil
	end

	if
		folder
		and not Session.is_trash_folder(folder)
		and Session.folder_exists(folder)
		and not Session.is_mod_group(folder)
	then

		local moved, move_reason = Session.set_block_folder(index, folder)
		if moved then
			index = moved
		else
			mod.dl.log.error("failed to file new block into '%s': %s", tostring(folder), tostring(move_reason))
		end
	end
	if place_x and place_y then
		local block = Session.block_at(index)
		if block and block.offset then
			block.offset[1], block.offset[2] = place_x, place_y
			Commands.save(index)
		end
	end
	return index
end

---@param bi integer
---@param node_type_name string
---@param place_x number|nil
---@param place_y number|nil
---@return integer|nil ni  the new node's index in its block
function Commands.add_node(bi, node_type_name, place_x, place_y)
	local block = Session.block_at(bi)
	if not block then
		return nil
	end

	if Session.is_mod_block(block) then
		return nil
	end

	block.nodes = block.nodes or {}

	local n = 1
	local id
	repeat
		id = node_type_name .. "_" .. n
		n = n + 1
		local dup = false
		for i = 1, #block.nodes do
			if block.nodes[i].id == id then
				dup = true
				break
			end
		end
	until not dup

	local target_x = place_x or 0
	local target_y = place_y or 0
	local block_scale = Session.scale_of(block)

	local shift_x, shift_y = Session.shift_of(block)
	local x0 = (target_x - block.offset[1] - shift_x) / block_scale
	local y0 = (target_y - block.offset[2] - shift_y) / block_scale

	local node = {
		id = id,
		type = node_type_name,
		offset = { x0, y0 },
		style = {},
		values = {},
	}
	local node_type = NodeTypes.get(node_type_name)
	if node_type and node_type.seed then
		node_type.seed(node)
	end

	block.nodes[#block.nodes + 1] = node
	block:recompile()

	local ni = #block.nodes
	History.record(History.call("remove_node", block, node), History.call("insert_node", block, node, ni))
	Commands.save(bi)
	return ni
end

---@param functions FunctionCarrySource
---@param code any
---@return FunctionCarrySource
local function pasted_source(functions, code)
	return { owner = functions.owner, functions = functions.functions, reason = functions.reason, code = code }
end

---@param data BlockData
---@param folder string|nil
---@param at integer|nil
---@param functions FunctionCarrySource?
---@return integer|nil index
function Commands.paste_block(data, folder, at, functions)
	if folder and (Session.is_mod_group(folder) or not Session.folder_exists(folder)) then
		folder = nil
	end
	if functions and not Session.carry_functions({ pasted_source(functions, data) }, select(2, WorkspaceFunctions.owner_of(data))) then
		return nil
	end
	data.folder = folder
	data.trashed_from = nil
	local index, reason = Session.insert_block(data, at)
	if not index then
		mod.dl.log.error("failed to paste block: %s", tostring(reason))
	end
	return index
end

---@param bi integer
---@param nodes Node[]
---@param at integer|nil
---@param variables table[]|nil
---@param functions FunctionCarrySource?  the clipboard's snapshot, carried into the block's workspace
---@return integer|nil first, integer|nil last
function Commands.paste_nodes(bi, nodes, at, variables, functions)
	local block = Session.block_at(bi)
	if not block or #nodes == 0 then
		return nil
	end
	if Rebind.nodes_use_variables({ variables = variables }, nodes, block) then
		mod:error(mod:localize("node_drag_uses_variables"))
		return nil
	end
	if functions and not Session.carry_functions({ pasted_source(functions, nodes) }, select(2, WorkspaceFunctions.owner_of(block))) then
		return nil
	end

	local copied_groups = {}
	for i = 1, #nodes do
		copied_groups[i] = nodes[i].group
	end
	local first, last
	for i = 1, #nodes do
		local ni, reason = Session.paste_node(bi, nodes[i], at and at + i - 1)
		if not ni then
			mod.dl.log.error("failed to paste node: %s", tostring(reason))
			break
		end
		first, last = first or ni, ni
	end
	if first and block.nodes[first].group == nil then
		local run_start = 1
		for i = 2, last - first + 2 do
			if i > last - first + 1 or copied_groups[i] ~= copied_groups[run_start] then
				if copied_groups[run_start] and i - run_start > 1 then
					Commands.group_nodes(bi, first + run_start - 1, first + i - 2)
				end
				run_start = i
			end
		end
	end
	return first, last
end

---@param nodes Node[]
---@param variables table[]|nil
---@param folder string|nil
---@param at integer|nil
---@param functions FunctionCarrySource?
---@return integer|nil index
function Commands.paste_nodes_as_block(nodes, variables, folder, at, functions)
	local data = Session.new_block_data()
	local origin = nodes[1].offset or { 0, 0 }
	local origin_x, origin_y = origin[1] or 0, origin[2] or 0
	for i = 1, #nodes do
		local node = nodes[i]
		node.locked = nil
		local offset = node.offset or { 0, 0 }
		node.offset = { (offset[1] or 0) - origin_x, (offset[2] or 0) - origin_y }
	end
	data.nodes = nodes
	if Rebind.nodes_use_variables({ variables = variables }, nodes, nil) then
		data.variables = variables
	end
	return Commands.paste_block(data, folder, at, functions)
end

---@param bi integer
function Commands.delete_block(bi)
	local ok, reason
	local block = Session.block_at(bi)
	if Session.is_group_member(block) and not Session.is_trashed(block) then
		mod:notify("hud_studio: a mod's group is deleted as a whole -- hide the block instead")
		return
	end
	if Session.is_trashed(block) then
		ok, reason = Session.remove_block(bi)
	else
		ok, reason = Session.trash_block(bi)
	end
	if not ok then
		mod.dl.log.error("failed to delete block: %s", tostring(reason))
	end
end

---@param bi integer
---@param ni integer
---@return boolean deleted
function Commands.delete_node(bi, ni)
	local ok, reason = Session.delete_node(bi, ni)
	if not ok then
		mod.dl.log.error("failed to delete node: %s", tostring(reason))
		return false
	end
	return true
end

---@param members table[]
function Commands.delete_nodes(members)
	table.sort(members, function(a, b)
		return a.ni > b.ni
	end)
	for i = 1, #members do
		Commands.delete_node(members[i].bi, members[i].ni)
	end
end

---@param members table[]
function Commands.delete_blocks(members)
	for i = 1, #members do
		local bi = Session.index_of(members[i].block)
		if bi then
			Commands.delete_block(bi)
		end
	end
end

---@param bi integer
---@param ni integer|nil
---@return Block|nil block, Node|nil node
local function eye_target(bi, ni)
	local block = Session.block_at(bi)
	if not block then
		return nil, nil
	end
	local node = ni and block.nodes[ni] or nil

	if ni and (not node or Session.is_mod_block(block)) then
		return nil, nil
	end
	return block, node
end

---@param bi integer
---@param ni integer|nil
---@param next_on boolean
function Commands.set_shown(bi, ni, next_on)
	local block, node = eye_target(bi, ni)
	if not block then
		return
	end
	local was
	if node then
		was = Visibility.node_shown(node)
	else
		was = Visibility.block_shown(block)
	end
	History.record(
		History.call("set_shown", block, node, was and true or false),
		History.call("set_shown", block, node, next_on and true or false)
	)
	if node then
		Visibility.set_node_shown(node, next_on and true or false)
	else
		Visibility.set_block_shown(block, next_on and true or false)
	end
	Commands.save(bi)
end

---@param bi integer
---@param ni integer|nil
---@param state "auto"|"on"|"off"
function Commands.set_eye_state(bi, ni, state)
	local block, node = eye_target(bi, ni)
	if not block then
		return
	end
	local was
	if node then
		was = Visibility.node_eye_state(node)
	else
		was = Visibility.block_eye_state(block)
	end
	History.record(History.call("set_eye", block, node, was), History.call("set_eye", block, node, state))
	if node then
		Visibility.set_node_eye_state(node, state)
	else
		Visibility.set_block_eye_state(block, state)
	end
	Commands.save(bi)
end

---@param bi integer
---@param first integer
---@param last integer
---@param id integer|nil
local function set_group(bi, first, last, id)
	local block = Session.block_at(bi)
	if not block then
		return
	end
	History.begin()
	for ni = first, last do
		local node = block.nodes[ni]
		History.record(
			History.call("set_key", block, node, "group", node.group),
			History.call("set_key", block, node, "group", id)
		)
		node.group = id
	end
	History.commit()
	Commands.save(bi)
end

---@param bi integer
---@param first integer
---@param last integer
function Commands.group_nodes(bi, first, last)
	local block = Session.block_at(bi)
	if block then
		set_group(bi, first, last, NodeGroups.next_id(block.nodes))
	end
end

---@param bi integer
---@param ni integer
function Commands.ungroup_nodes(bi, ni)
	local block = Session.block_at(bi)
	local first, last = NodeGroups.run(block and block.nodes or {}, ni)
	if first then
		set_group(bi, first, last, nil)
	end
end

---@param bi integer
---@param ni integer
function Commands.leave_group(bi, ni)
	local block = Session.block_at(bi)
	local first, last = NodeGroups.run(block and block.nodes or {}, ni)
	if first and (ni == first or ni == last) then
		set_group(bi, ni, ni, nil)
	end
end

---@param bi integer
---@param indices integer[]
---@param locked boolean
function Commands.set_nodes_locked(bi, indices, locked)
	local block = Session.block_at(bi)
	if not block or Session.is_mod_block(block) then
		return
	end
	local value = locked or nil
	History.begin()
	for i = 1, #indices do
		local node = block.nodes[indices[i]]
		if node then
			History.record(
				History.call("set_key", block, node, "locked", node.locked),
				History.call("set_key", block, node, "locked", value)
			)
			node.locked = value
		end
	end
	History.commit()
	Commands.save(bi)
end

---@param indices integer[]
---@param locked boolean
function Commands.set_blocks_locked(indices, locked)
	local value = locked or nil
	History.begin()
	for i = 1, #indices do
		local block = Session.block_at(indices[i])
		if block and not Session.is_trashed(block) then
			History.record(
				History.call("set_key", block, block, "locked", block.locked),
				History.call("set_key", block, block, "locked", value)
			)
			block.locked = value
			Commands.save(indices[i])
		end
	end
	History.commit()
end

---@param targets { bi: integer, ni: integer? }[]
---@param key "row_color"|"row_tag"
---@param value string|nil
function Commands.set_row_mark(targets, key, value)

	local touched, saves = {}, {}
	History.begin()
	for i = 1, #targets do
		local bi, ni = targets[i].bi, targets[i].ni
		local block = Session.block_at(bi)
		local target = block and (ni and block.nodes[ni] or not ni and block)
		if target then
			History.record(
				History.call("set_key", block, target, key, target[key]),
				History.call("set_key", block, target, key, value)
			)
			target[key] = value
			if not touched[bi] then
				touched[bi] = true
				saves[#saves + 1] = bi
			end
		end
	end
	History.commit()
	for i = 1, #saves do
		Commands.save(saves[i])
	end
end

---@param where "front"|"back"|"forward"|"backward"
---@param index integer
---@param count integer
---@return integer
local function z_target(where, index, count)
	if where == "front" then
		return count
	elseif where == "back" then
		return 1
	elseif where == "forward" then
		return math.min(count, index + 1)
	end
	return math.max(1, index - 1)
end

---@param bi integer
---@param ni integer
---@param where "front"|"back"|"forward"|"backward"
---@return integer|nil new_ni  nil when nothing moved
function Commands.move_node(bi, ni, where)
	local block = Session.block_at(bi)
	if not block or not block.nodes or not block.nodes[ni] then
		return nil
	end
	local nodes = block.nodes
	local target = z_target(where, ni, #nodes)
	if target == ni then
		return nil
	end
	local node = nodes[ni]
	table.remove(nodes, ni)
	table.insert(nodes, target, node)
	block:recompile()
	Commands.save(bi)
	return target
end

---@param bi integer
---@param where "front"|"back"|"forward"|"backward"
---@return integer|nil new_bi  nil when the move failed
function Commands.move_block(bi, where)

	if Session.is_group_member(Session.block_at(bi)) then
		return nil
	end
	local new_bi, reason = Session.move_block(bi, z_target(where, bi, Session.count()))
	if not new_bi then
		mod.dl.log.error("failed to move block: %s", tostring(reason))
		return nil
	end
	return new_bi
end

---@param block Block
---@param from string
---@param to string
---@param code boolean|nil  also rewrite code bodies
---@return boolean changed
function Commands.rebind(block, from, to, code)

	local reversible = from ~= Rebind.ANY_PLAYER
	local used = code and Rebind.rebind_candidates(block) or Rebind.sources_used(block)
	for i = 1, #used do
		reversible = reversible and used[i] ~= to
	end

	local changed, skipped, bodies = Rebind.run(block, from, to, code)
	if changed == 0 and bodies == 0 then
		return false
	end
	if reversible then
		History.record(History.call("rebind", block, to, from, code), History.call("rebind", block, from, to, code))
	end

	block:recompile()
	Commands.save(Session.index_of(block))

	mod:notify(
		string.format(
			"hud_studio: %s -> %s: %d binding(s), %d code body(s) rebound, %d skipped",
			tostring(from),
			tostring(to),
			changed,
			bodies,
			skipped
		)
	)
	return true
end

---@class BindingsSnapshot
---@field visible Binding?
---@field opacity Binding?
---@field scale Binding?
---@field shift Binding?
---@field triggers table<integer, Binding>         each event's `when`, by event index
---@field variables table<integer, Binding>        each variable's own binding, by variable index
---@field callbacks table<integer, NodeCallbacks>  each node's bindings, by node index

---@param block Block
---@return boolean changed
function Commands.cleanup_bindings(block)
	if Rebind.cleanup(block, true) == 0 then
		return false
	end

	---@type BindingsSnapshot
	local before = {
		visible = History.copy(block.visible),
		opacity = History.copy(block.opacity),
		scale = History.copy(block.scale),
		shift = History.copy(block.shift),
		triggers = {},
		variables = {},
		callbacks = {},
	}
	local events = block.events or {}
	for i = 1, #events do
		before.triggers[i] = History.copy(events[i].when)
	end
	local variables = block.variables or {}
	for i = 1, #variables do
		before.variables[i] = History.copy(variables[i].binding)
	end
	local nodes = block.nodes or {}
	for i = 1, #nodes do
		before.callbacks[i] = History.copy(nodes[i].callbacks)
	end

	local cleaned = Rebind.cleanup(block)
	History.record(History.call("set_bindings", block, before), History.call("cleanup_bindings", block))

	block:recompile()
	Commands.save(Session.index_of(block))

	mod:notify(string.format("hud_studio: wiped %d inactive binding(s)", cleaned))
	return true
end

---@param what string  the block or group being saved
---@param workspace string
---@param foreign string?  the other mod's block a group holds; nil when `what` is that block
local function notify_foreign(what, workspace, foreign)
	if not foreign then
		mod:notify("hud_studio: '%s' is a block another mod shipped, so it cannot go into '%s'", what, workspace)
		return
	end
	mod:notify(
		"hud_studio: '%s' holds a block another mod shipped ('%s'), so it cannot go into '%s'",
		what,
		foreign,
		workspace
	)
end

---@param indices integer[]
---@return Block?
local function foreign_block(indices)
	for k = 1, #indices do
		local block = Session.block_at(indices[k])
		if Session.is_mod_block(block) then
			return block
		end
	end
	return nil
end

---@param bi integer
---@param name string
---@return BlockData? data  the block as saved; nil on failure
---@return string name_or_reason
---@return string? entry_id
local function save_block(bi, name)

	local saving = Session.block_data(bi)
	local into = saving and (BlockLibrary.workspace_of(saving) or Store.MY_WORKSPACE)
	if saving and not Session.carry_functions({ WorkspaceFunctions.source_of(saving) }, into, true) then
		return nil, "its workspace functions could not come too"
	end
	local block = Session.block_at(bi)
	if block then
		block.save_name = name

		block.library_label = block.library_label or block.label
		Session.save(bi)
	end
	local data = Session.block_data(bi)
	if not data then
		return nil, "no block at index " .. tostring(bi)
	end
	local ok, result, entry_id = BlockLibrary.save(data, name)
	if not ok then
		return nil, result
	end
	Session.mark_saved(bi)

	Session.warn_group_reads(data, nil)
	return data, result, entry_id
end

---@param bi integer
---@param name string?
---@return string|nil saved_name
---@return string|nil entry_id  the catalogue id of the entry written
function Commands.save_block_to_library(bi, name)
	local data = Session.block_data(bi)
	if not data then
		return nil
	end

	local workspace = BlockLibrary.workspace_of(data)
	if workspace and Session.is_mod_block(Session.block_at(bi)) then
		notify_foreign(tostring(data.label or data.name), workspace)
		return nil
	end

	local saved, result, entry_id = save_block(bi, name or BlockLibrary.default_save_name(data))
	if not saved then
		mod.dl.log.error("hud_studio: could not save to the library: %s", tostring(result))
		return nil
	end

	mod:notify("hud_studio: saved '%s' to the block library", tostring(result))
	return result, entry_id
end

---@param folder string
---@return integer[]
local function folder_indices(folder)
	local indices = {}
	local first, last = Session.folder_bounds(folder)
	for i = first or 1, last or 0 do
		if Session.block_data(i) and Session.folder_of(Session.block_at(i)) == folder then
			indices[#indices + 1] = i
		end
	end
	return indices
end

---@param indices integer[]
local function pin_member_ids(indices)
	local taken, unpinned = {}, {}
	for k = 1, #indices do
		local data = Session.block_data(indices[k])
		if data.member_id and not taken[data.member_id] then
			taken[data.member_id] = true
		else
			unpinned[#unpinned + 1] = indices[k]
		end
	end
	for k = 1, #unpinned do
		local data = Session.block_data(unpinned[k])
		local id, suffix = data.name, 2
		while taken[id] do
			id = data.name .. "_" .. suffix
			suffix = suffix + 1
		end
		taken[id] = true
		data.member_id = id
		Commands.save(unpinned[k])
	end
end

---@param folder string
---@param name string?   on-disk name (default: the one it last saved under, else the folder's own)
---@param quiet boolean? no notice of its own: an export reports the whole of it
---@return string|nil saved_name
---@return string|nil entry_id  the catalogue id of the entry written
function Commands.save_folder_to_library(folder, name, quiet)
	local indices = folder_indices(folder)
	if #indices == 0 then
		mod:notify("hud_studio: '%s' has no blocks to save", tostring(folder))
		return nil
	end
	local settings = Session.folder_record(folder)
	local workspace = BlockLibrary.workspace_of(settings)
	local foreign = workspace and foreign_block(indices)
	if foreign then
		notify_foreign(tostring(folder), workspace, tostring(foreign.label or foreign.name))
		return nil
	end

	local blocks, sources = {}, {}
	for k = 1, #indices do
		blocks[k] = Session.block_data(indices[k])
		sources[k] = WorkspaceFunctions.source_of(blocks[k])
	end

	if not Session.carry_functions(sources, workspace or Store.MY_WORKSPACE, true) then
		mod:notify("hud_studio: set the group's Save to again to bring its blocks together")
		return nil
	end
	pin_member_ids(indices)

	local ok, result, entry_id =

		BlockLibrary.save_folder(blocks, name or (settings and settings.save_name) or Schema.slugify(folder), folder, settings)
	if not ok then
		mod.dl.log.error("hud_studio: could not save group '%s': %s", tostring(folder), tostring(result))
		return nil
	end
	for k = 1, #indices do
		Session.mark_saved(indices[k])
	end
	local cleared = Session.mark_folder_saved(folder)

	if settings and (settings.save_name ~= result or cleared) then
		settings.save_name = result
		Commands.save_canvas()
	end

	if not quiet then
		mod:notify("hud_studio: saved group '%s' (%d block(s)) to the library", tostring(result), #blocks)
	end
	return result, entry_id
end

---@param before BlockData|table
---@param after BlockData|table
---@param name string
---@param workspace string?
function Commands.write_back_library_edit(before, after, name, workspace)
	local blocks, datas = Session.blocks(), {}
	for i = 1, #blocks do
		datas[i] = Session.block_data(i)
	end
	local changed, folder = BlockLibrary.write_back(before, after, name, workspace, datas, blocks, Session.canvas().folders)
	for k = 1, #changed do
		local i = changed[k]
		local was_edited = datas[i].edited

		blocks[i]:refresh_requires()
		Commands.save(i)
		if not was_edited then
			Session.mark_saved(i)
		end
	end
	if folder then
		Commands.save_canvas()
	end
end

local declare_asset_mods = BlockLibrary.declare_asset_mods

---@param name string
---@param mod_name string
---@param relpath string
---@param state RegistrationState?
local function report_export(name, mod_name, relpath, state)
	local exported = string.format("hud_studio: exported '%s' to %s", tostring(name), tostring(mod_name))
	local hint = BlockLibrary.registration_hint(state, relpath)
	mod:notify("%s", hint and (exported .. " -- " .. hint) or exported)
end

---@param folder string
---@param name string
function Commands.export_folder_to_mod(folder, name)
	local settings = Session.folder_record(folder)
	local mod_name = BlockLibrary.workspace_of(settings)
	if not mod_name then
		return
	end
	local indices = folder_indices(folder)
	local foreign = foreign_block(indices)
	if foreign then
		notify_foreign(tostring(folder), mod_name, tostring(foreign.label or foreign.name))
		return
	end
	for k = 1, #indices do
		declare_asset_mods(Session.block_at(indices[k]), mod_name)
		Commands.save(indices[k])
	end

	local saved = Commands.save_folder_to_library(folder, name, true)
	if not saved then
		return
	end
	local ok, result, state = BlockLibrary.export_entry(saved, mod_name)
	if not ok then
		mod.dl.log.error("hud_studio: could not export to '%s': %s", tostring(mod_name), tostring(result))
		return
	end
	report_export(saved, mod_name, result, state)
end

---@param bi integer
---@param mod_name string
---@param name string
function Commands.export_to_mod(bi, mod_name, name)
	local block = Session.blocks()[bi]
	if Session.is_mod_block(block) then
		notify_foreign(tostring(block.label or block.name), mod_name)
		return
	end
	if block then
		declare_asset_mods(block, mod_name)
	end

	local data, why = save_block(bi, name)
	if not data then
		mod.dl.log.error("hud_studio: could not save to the workspace, so nothing was exported: %s", tostring(why))
		return
	end

	local ok, result, state = BlockLibrary.export_to_mod(data, name, mod_name)
	if not ok then
		mod.dl.log.error("hud_studio: could not export to '%s': %s", tostring(mod_name), tostring(result))
		return
	end

	report_export(name, mod_name, result, state)
end

---@return integer imported  files read in
---@return integer failed    files that did not read
---@return integer? last_index  where the last block landed, for the caller to reveal
---@return integer kept      image / sound files left alone, another of that name being there
function Commands.import_files()
	local names = BlockLibrary.pending_imports()
	local imported, failed, last_index, kept = 0, 0, nil, 0
	History.begin()
	for n = 1, #names do

		local units, reason, functions = BlockLibrary.import_file(names[n])

		if units then
			local code = {}
			for u = 1, #units do
				code[u] = units[u].blocks
			end

			if not Session.carry_functions({ { functions = functions or {}, code = code } }, Store.MY_WORKSPACE) then
				units, reason = nil, "its workspace functions conflict with My Workspace's"
			end
		end
		if units then
			kept = kept + reason
			for u = 1, #units do
				local unit = units[u]
				local folder = nil
				if unit.folder then
					local why
					folder, why = LibraryInsert.create_group(unit.folder, unit.variables)
					if not folder then
						mod.dl.log.error("import: could not create group '%s', its blocks land at root: %s", unit.folder, tostring(why))
					end
				end
				local _, index = LibraryInsert.insert_blocks(unit.blocks, folder, names[n])
				last_index = index or last_index
			end
			imported = imported + 1
			BlockLibrary.discard_import(names[n])
		else
			failed = failed + 1
			mod.dl.log.error("import: '%s' was not imported: %s", names[n], tostring(reason))
		end
	end
	History.commit()

	if imported > 0 then
		SimpleAssets.refresh_listings()
		SimpleAudio.refresh_listings()
	end
	return imported, failed, last_index, kept
end

---@class ExportChoice
---@field label string         the block's label, or the group's name
---@field folder string?       a group: its name
---@field block_count integer? a group: how many blocks it holds
---@field data BlockData?      a single block

---@return ExportChoice[]
function Commands.export_choices()
	local choices = {}
	local folders = Session.folder_order()
	for f = 1, #folders do
		local members = #folder_indices(folders[f])
		if members > 0 then
			choices[#choices + 1] = { label = folders[f], folder = folders[f], block_count = members }
		end
	end
	for bi = Session.count(), 1, -1 do
		local data = Session.block_data(bi)
		if data and not Session.folder_of(data) then
			choices[#choices + 1] = { label = data.label or data.name, data = data }
		end
	end
	return choices
end

---@param choices ExportChoice[]
---@param pause (fun(done: integer, total: integer))?
---@return boolean ok
---@return string file_name_or_reason
---@return integer? missing  files the blocks name that are not on disk, and were left out
function Commands.export_files(choices, pause)
	local units, all_blocks = {}, {}
	for c = 1, #choices do
		local choice = choices[c]
		if choice.folder then
			local indices = folder_indices(choice.folder)
			local blocks = {}
			for k = 1, #indices do
				blocks[k] = Session.block_data(indices[k])
				all_blocks[#all_blocks + 1] = blocks[k]
			end
			local record = Session.folder_record(choice.folder) or {}
			units[#units + 1] = {
				folder = choice.folder,
				blocks = blocks,
				variables = Variables.bake(record.variables, record.variable_values, History.copy),
			}
		else
			units[#units + 1] = { block = choice.data }
			all_blocks[#all_blocks + 1] = choice.data
		end
	end

	local sources = {}
	for b = 1, #all_blocks do
		sources[b] = WorkspaceFunctions.source_of(all_blocks[b])
	end
	local functions, why = WorkspaceFunctions.carry(sources, nil, {}, mod:localize("function_carry_export_file"))
	if not functions then
		mod:notify("hud_studio: %s", tostring(why))
		return false, tostring(why)
	end
	local ok, result, missing = BlockLibrary.export_file(units, ExportAssets.paths(all_blocks), pause, functions)
	if not ok then
		mod.dl.log.error("export: nothing was written: %s", tostring(result))
	end
	return ok, result, missing
end

mod.hud_studio_commands = Commands

return Commands
