local Preview = {}
local mod = get_mod and get_mod("what_loadout")
local Compatibility = mod and mod.what_loadout_load_module("what_loadout_talent_compatibility")
	or require("what_loadout_talent_compatibility")
local Names = mod and mod.what_loadout_load_module("what_common/names")
	or require("what_common/names")

local function entries_to_map(entries)
	local out = {}

	for i = 1, #(type(entries) == "table" and entries or {}) do
		local entry = entries[i]
		local key = type(entry) == "table" and entry.key
		local value = type(entry) == "table" and tonumber(entry.value)

		if type(key) == "string" and key ~= "" and value and value > 0 and value % 1 == 0 then
			out[key] = value
		end
	end

	return out
end

local function shallow_copy(source)
	local out = {}

	for key, value in pairs(type(source) == "table" and source or {}) do
		out[key] = value
	end

	return out
end

local function player_of(record)
	return type(record) == "table" and type(record.player) == "table" and record.player or nil
end

function Preview.context(record, local_player, deps)
	local player = player_of(record)

	if not player then
		return nil, "saved build has no player data"
	end

	if not local_player or type(local_player.peer_id) ~= "function"
		or type(local_player.local_player_id) ~= "function" then
		return nil, "local player is unavailable"
	end

	local archetypes = deps and deps.archetypes
	local archetype = type(archetypes) == "table" and archetypes[player.archetype] or nil

	if type(archetype) ~= "table" then
		return nil, "unknown archetype in saved build: " .. tostring(player.archetype)
	end

	local current_layout_path = archetype.talent_layout_file_path

	if type(current_layout_path) ~= "string" or current_layout_path == "" then
		return nil, "this archetype has no talent tree"
	end

	local load_layout = deps and deps.load_layout
	local ok_layout, layout = false, nil

	if type(load_layout) == "function" then
		ok_layout, layout = pcall(load_layout, current_layout_path)
	end

	if not ok_layout or type(layout) ~= "table" or type(layout.nodes) ~= "table" then
		return nil, "saved talent-tree layout is unavailable"
	end
	local compatibility = Compatibility.status(player, archetype, layout)

	local source_nodes = entries_to_map(player.selected_nodes)
	local selected_nodes = {}
	local points_spent = 0

	for i = 1, #layout.nodes do
		local node = layout.nodes[i]
		local widget_name = type(node) == "table" and node.widget_name
		local tier = widget_name and source_nodes[widget_name]

		if tier then
			selected_nodes[widget_name] = tier
			points_spent = points_spent + tier * (tonumber(node.cost) or 0)
		end
	end

	if next(selected_nodes) == nil then
		return nil, "saved build contains no nodes for the current talent tree"
	end

	local ok_peer, peer_id = pcall(local_player.peer_id, local_player)
	local ok_local, local_player_id = pcall(local_player.local_player_id, local_player)

	if not ok_peer or not ok_local then
		return nil, "local player identity is unavailable"
	end

	local preview_archetype = shallow_copy(archetype)
	local preview_profile = {
		name = tostring(Names.shown(mod, player.name, player.gender) or "Saved build"),
		current_level = tonumber(player.level) or 30,
		talent_points = math.max(points_spent, tonumber(player.level) or 30),
		archetype = preview_archetype,
		selected_nodes = selected_nodes,
		talents = entries_to_map(player.talents),
	}
	local proxy = {}

	function proxy:profile()
		return preview_profile
	end

	function proxy:peer_id()
		return peer_id
	end

	function proxy:local_player_id()
		return local_player_id
	end

	return {
		can_exit = true,
		is_readonly = true,
		player_mode = true,
		player = proxy,
		what_loadout_preview = true,
		what_loadout_tree_warning = compatibility ~= "current" and compatibility or nil,
	}, nil
end

function Preview.should_close(context, input_service, popup_open)
	if not (context and context.what_loadout_preview) or popup_open or not input_service
		or type(input_service.get) ~= "function" then
		return false
	end
	-- Do not issue a second close request after UIManager starts closing the view.
	local managers = rawget(_G, "Managers")
	local ui = managers and managers.ui
	if ui and type(ui.is_view_closing) == "function" and ui:is_view_closing("talent_builder_view") then
		return false
	end

	local ok, pressed = pcall(input_service.get, input_service, "back")

	return ok and pressed == true
end

return Preview
