local Compatibility = {}

-- Separate from the build JSON schema: this describes one class's main tree.
Compatibility.SCHEMA = 1

local function canonical(value)
	local kind = type(value)
	if kind == "nil" then return "n" end
	if kind == "boolean" then return value and "b1" or "b0" end
	if kind == "number" then return "d" .. string.format("%.17g", value) .. ";" end
	if kind == "string" then return "s" .. #value .. ":" .. value end
	if kind ~= "table" then error("unsupported talent layout value: " .. kind) end
	local entries = {}
	for key, child in pairs(value) do
		entries[#entries + 1] = canonical(key) .. canonical(child)
	end
	table.sort(entries)
	return "{" .. table.concat(entries) .. "}"
end

local function sorted_links(links)
	local result = {}
	for i = 1, #(links or {}) do result[i] = links[i] end
	table.sort(result)
	return result
end

function Compatibility.fingerprint(layout)
	if type(layout) ~= "table" or type(layout.nodes) ~= "table" then return nil end
	local nodes = {}
	for i = 1, #layout.nodes do
		local node = layout.nodes[i]
		if type(node) ~= "table" or type(node.widget_name) ~= "string"
			or nodes[node.widget_name] then return nil end
		nodes[node.widget_name] = {
			talent = node.talent, type = node.type,
			cost = node.cost, max_points = node.max_points,
			parents = sorted_links(node.parents), children = sorted_links(node.children),
			requirements = node.requirements or {},
		}
	end
	if next(nodes) == nil then return nil end
	local ok, text = pcall(canonical, {
		archetype = layout.archetype_name, version = layout.version,
		node_points = layout.node_points, talent_points = layout.talent_points, nodes = nodes,
	})
	if not ok then return nil end
	-- Two independent polynomial hashes; all intermediate integers remain exact
	-- in LuaJIT doubles. No bit library, table iteration order, or UI fields.
	local left, right = 5381, 52711
	for i = 1, #text do
		local byte = string.byte(text, i)
		left = (left * 31 + byte) % 2147483647
		right = (right * 131 + byte) % 2147483629
	end
	return string.format("%08x%08x", left, right)
end

function Compatibility.marker(archetype, layout)
	if type(archetype) ~= "table" or type(archetype.name) ~= "string"
		or type(archetype.talent_layout_file_path) ~= "string" then return nil end
	local fingerprint = Compatibility.fingerprint(layout)
	if not fingerprint then return nil end
	return {
		schema = Compatibility.SCHEMA,
		archetype = archetype.name,
		layout = archetype.talent_layout_file_path,
		version = layout.version,
		fingerprint = fingerprint,
	}
end

function Compatibility.capture(archetype, load_layout)
	local path = type(archetype) == "table" and archetype.talent_layout_file_path
	if type(path) ~= "string" then return nil end
	local ok, layout = pcall(load_layout or require, path)
	return ok and Compatibility.marker(archetype, layout) or nil
end

-- Builds saved before markers existed were all made on these trees (game 1.12.5).
local UNMARKED_LAYOUT = "scripts/ui/views/talent_builder_view/layouts/%s_tree"
Compatibility.UNMARKED = {
	adamant = {version = 19, fingerprint = "182d538f671a96e9"},
	broker = {version = 15, fingerprint = "1222bdc3403bc1e5"},
	cryptic = {version = 17, fingerprint = "7beffb716a73594b"},
	ogryn = {version = 23, fingerprint = "5ba1ca4f3f8f1978"},
	psyker = {version = 24, fingerprint = "4ee5d8ce3bb4242f"},
	veteran = {version = 29, fingerprint = "66a60ab67c4613fe"},
	zealot = {version = 24, fingerprint = "145e502322bbad27"},
}

local function unmarked_baseline(player)
	local baseline = Compatibility.UNMARKED[player.archetype]
	local layout = baseline and string.format(UNMARKED_LAYOUT, player.archetype)
	if not baseline or player.talent_layout ~= layout then return nil end
	return {
		schema = Compatibility.SCHEMA,
		archetype = player.archetype,
		layout = layout,
		version = baseline.version,
		fingerprint = baseline.fingerprint,
	}
end

function Compatibility.status(player, archetype, layout)
	local saved = type(player) == "table" and player.talent_tree
	if saved == nil and type(player) == "table" then saved = unmarked_baseline(player) end
	if type(saved) ~= "table" or saved.schema ~= Compatibility.SCHEMA
		or type(saved.fingerprint) ~= "string" then return "unknown" end
	local current = Compatibility.marker(archetype, layout)
	if not current then return "unavailable" end
	if saved.archetype ~= current.archetype or saved.layout ~= current.layout
		or saved.version ~= current.version or saved.fingerprint ~= current.fingerprint
		or player.archetype ~= current.archetype or player.talent_layout ~= current.layout then
		return "changed"
	end
	return "current"
end

return Compatibility
