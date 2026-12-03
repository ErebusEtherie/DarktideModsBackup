
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_call_sites_component then
	return mod.hud_studio_ide_call_sites_component
end

local Session = mod:core(mod.hud_studio_session, "document/session")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")
local Store = mod:core(mod.hud_studio_store, "document/store")
local WorkspaceFunctions = mod:core(mod.hud_studio_workspace_functions, "document/workspace_functions")
local ScriptList = mod:core(mod.hud_studio_ide_script_list_component, "hud/editor/elements/ide/ide_script_list")
local NodeRow = mod:core(mod.hud_studio_node_row_component, "hud/editor/elements/row/node_row")

---@class CallSite
---@field group string?       the group's name, nil at root
---@field block string?       the block's label (else its name); nil for a function's row
---@field location string     where the block is, already localized; "" for a function's row
---@field fields string[]     the block's own fields that call it, by path
---@field nodes { label: string, fields: string[], location: string? }[]

local CallSites = {}

CallSites.COLUMNS = {
	{ label = mod:localize("call_sites_group"), weight = 2 },
	{ label = mod:localize("call_sites_block"), weight = 3 },
	{ label = mod:localize("call_sites_node"), weight = 3 },
	{ label = mod:localize("call_sites_field"), weight = 3 },
	{ label = mod:localize("call_sites_location"), weight = 1.5 },
}

local CANVAS = mod:localize("call_sites_canvas")
local TRASH = mod:localize("call_sites_trash")
local LIBRARY = mod:localize("call_sites_library")

local calls = WorkspaceFunctions.calls

local function calling_paths(script_rows, name)
	local paths = {}
	for i = 1, #script_rows do
		if calls(script_rows[i].rec, name) then
			paths[#paths + 1] = script_rows[i].label
		end
	end
	return paths
end

---@param data BlockData
---@param name string
---@param group string?
---@param location string
---@return CallSite
function CallSites.block_site(data, name, group, location)
	local own, node_groups = ScriptList.block_scripts(data, 0)
	local site = {
		group = group == Schema.TRASH_FOLDER and "Trash" or group,
		block = data.label or data.name,
		location = location,
		fields = calling_paths(own, name),
		nodes = {},
	}
	local function add_nodes(groups, node_location)
		for i = 1, #groups do
			local fields = calling_paths(groups[i].scripts, name)
			if #fields > 0 then
				site.nodes[#site.nodes + 1] =
					{ label = NodeRow.label(groups[i].node), fields = fields, location = node_location }
			end
		end
	end
	add_nodes(node_groups, nil)
	if data.deleted_nodes and #data.deleted_nodes > 0 then

		local _, deleted = ScriptList.block_scripts({ nodes = data.deleted_nodes }, 0)
		add_nodes(deleted, TRASH)
	end
	return site
end

---@param owner string
---@param name string
---@return CallSite[]
function CallSites.collect(owner, name)
	local sites = {}
	for i = 1, Session.count() do
		local data = Session.block_data(i)
		if data and select(2, WorkspaceFunctions.owner_of(data)) == owner and calls(data, name) then
			local trashed = Session.is_trashed(data)
			local group = trashed and data.trashed_from or Session.folder_of(data)
			sites[#sites + 1] = CallSites.block_site(data, name, group, trashed and TRASH or CANVAS)
		end
	end

	local workspace = owner ~= Store.MY_WORKSPACE and owner or nil
	local entries = Store.list_library(workspace)
	for i = 1, #entries do
		local entry = entries[i]
		if calls(Store.library_text(entry.name, workspace), name) then
			local record = Store.load_library(entry.name, workspace)
			local label = entry.label or entry.name
			if record and record.kind == "folder" then
				for b = 1, #record.blocks do
					if calls(record.blocks[b], name) then
						sites[#sites + 1] = CallSites.block_site(record.blocks[b], name, label, LIBRARY)
					end
				end
			elseif record then

				local site = CallSites.block_site(record, name, nil, LIBRARY)
				site.block = label
				sites[#sites + 1] = site
			else

				sites[#sites + 1] = { block = label, location = LIBRARY, fields = {}, nodes = {} }
			end
		end
	end

	local functions = Store.list_functions(workspace)
	for i = 1, #functions do
		local other = functions[i]
		if other.name ~= name and (calls(other.setup, name) or calls(other.body, name)) then
			sites[#sites + 1] = { location = "", fields = { "workspace." .. other.name }, nodes = {} }
		end
	end
	return sites
end

---@param sites CallSite[]
---@return TableRow[]
function CallSites.rows(sites)
	local units, by_group = {}, {}
	for i = 1, #sites do
		local group = sites[i].group
		if group then
			local unit = by_group[group]
			if not unit then
				unit = { group = group }
				by_group[group] = unit
				units[#units + 1] = unit
			end
			unit[#unit + 1] = sites[i]
		else
			units[#units + 1] = { sites[i] }
		end
	end

	local rows = {}

	local function name(text)
		return text and { text = text, fit = true } or ""
	end
	local function add(group, block, node, field, location)
		rows[#rows + 1] =
			{ key = tostring(#rows + 1), cells = { name(group), name(block), name(node), field or "", location or "" } }
	end
	for u = 1, #units do
		local unit = units[u]
		if unit.group then
			add(unit.group)
		end
		for s = 1, #unit do
			local site = unit[s]
			add(nil, site.block, nil, site.fields[1], site.location)
			for f = 2, #site.fields do
				add(nil, nil, nil, site.fields[f])
			end
			for n = 1, #site.nodes do
				local node = site.nodes[n]
				for f = 1, #node.fields do
					add(nil, nil, f == 1 and node.label or nil, node.fields[f], f == 1 and node.location or nil)
				end
			end
		end
	end
	return rows
end

mod.hud_studio_ide_call_sites_component = CallSites

return CallSites
