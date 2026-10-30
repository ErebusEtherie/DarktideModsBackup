local mod = get_mod("SoloWarrior")
local SoloPlay = get_mod("SoloPlay")
local MissionTemplates = require("scripts/settings/mission/mission_templates")
local Campaign = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/campaign")
local SoloPlaySettings
if SoloPlay then
	local ok, settings = pcall(function()
		return SoloPlay:io_dofile("SoloPlay/scripts/mods/SoloPlay/SoloPlaySettings")
	end)
	if ok then SoloPlaySettings = settings end
end
local UIWidget = require("scripts/managers/ui/ui_widget")
local UIFontSettings = require("scripts/managers/ui/ui_font_settings")
local ButtonPassTemplates = require("scripts/ui/pass_templates/button_pass_templates")
local DropdownPassTemplates = require("scripts/ui/pass_templates/dropdown_pass_templates")
local Promise = require("scripts/foundation/utilities/promise")
local SoloPlayDropdownBlueprints = SoloPlay and SoloPlay:io_dofile("SoloPlay/scripts/mods/SoloPlay/soloplay_mod_view/soloplay_mod_view_blueprints")

local VIEW_NAME = "solo_warrior_mission_menu"
local View = class("SoloWarriorMissionMenuView", "BaseView")

local function create_text(scenegraph, widgets, id, parent, value, font, size, position, color)
	scenegraph[id] = {
		parent = parent,
		vertical_alignment = "top",
		horizontal_alignment = "left",
		size = size,
		position = position,
	}
	widgets[id] = UIWidget.create_definition({
		{
			value_id = "text",
			style_id = "text",
			pass_type = "text",
			value = value,
			style = table.merge_recursive(table.clone(font), {
				text_color = color,
				text_vertical_alignment = "center",
				offset = { 0, 0, 0 },
			}),
		},
	}, id)
end

-- One continuous campaign route, laid out as a pannable canvas. Coordinates are
-- intentionally wider than the viewport; the controls below scroll the whole map.
local campaign_node_layout = {
	prologue = { 35, 205 },
	consignment = { 260, 30 }, power_matrix = { 470, 30 }, smelter_complex = { 680, 30 },
	enclavum = { 260, 205 }, comms_plex = { 470, 205 }, archivum_sycorax = { 680, 205 },
	chasm_logistratum = { 260, 380 }, ascension_riser = { 470, 380 }, hab_dreyko = { 680, 380 }, chasm_station = { 890, 380 },
	rolling_steel = { 1120, 205 }, clandestium = { 1340, 205 },
	silo_cluster = { 1560, 30 }, vigil_station = { 1770, 30 }, magistrati_oubliette = { 1980, 30 }, orthus_offensive = { 2190, 30 },
	refinery_delta = { 1560, 380 }, relay_station = { 1770, 380 }, excise_vault = { 1980, 380 }, no_mans_land = { 2190, 380 },
	mercantile = { 2430, 205 }, warren = { 2650, 205 }, dark_communion = { 2860, 205 }, spillway = { 3070, 205 },
	cwo_day = { 2430, 380 }, cwo_sunset = { 2650, 380 }, cwo_night = { 2860, 380 },
}

local scenegraph = {
	screen = { scale = "fit", size = { 1920, 1080 }, position = { 0, 0, 80 } },
	panel = {
		parent = "screen", vertical_alignment = "center", horizontal_alignment = "center",
		size = { 1800, 1020 }, position = { 0, 0, 1 },
	},
	separator = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 1560, 2 }, position = { 120, 190, 3 } },
	mode_custom_button = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 480, 54 }, position = { 380, 132, 5 } },
	mode_campaign_button = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 480, 54 }, position = { 940, 132, 5 } },
	discord_button = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 150, 42 }, position = { 1535, 52, 6 } },
	campaign_status = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 1150, 34 }, position = { 80, 198, 5 } },
	campaign_map = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 1180, 620 }, position = { 55, 270, 2 } },
	campaign_info = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 455, 620 }, position = { 1265, 270, 2 } },
	campaign_scroll_track = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 920, 6 }, position = { 185, 870, 9 } },
	campaign_scroll_thumb = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 338, 18 }, position = { 185, 864, 11 } },
	game_mode_dropdown = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 550, 60 }, position = { 625, 245, 5 } },
	operation_dropdown = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 550, 60 }, position = { 625, 345, 5 } },
	condition_dropdown = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 550, 60 }, position = { 625, 465, 5 } },
	difficulty_dropdown = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 550, 60 }, position = { 625, 575, 5 } },
	expedition_dropdown = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 550, 60 }, position = { 625, 685, 5 } },
	status = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 1560, 42 }, position = { 120, 195, 4 } },
	start_button = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 560, 52 }, position = { 360, 955, 5 } },
	close_button = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 560, 52 }, position = { 960, 955, 5 } },
}

local widgets = {
	background = UIWidget.create_definition({
		{
			value = "content/ui/materials/backgrounds/terminal_basic",
			pass_type = "texture",
			style = { scale_to_material = true, color = Color.terminal_grid_background_gradient(255, true) },
		},
		{ pass_type = "rect", style = { color = Color.black(242, true) } },
	}, "screen"),
	panel = UIWidget.create_definition({
		{ pass_type = "rect", style = { color = { 225, 10, 12, 15 } } },
		{
			pass_type = "texture", value = "content/ui/materials/frames/frame_tile_2px",
			style = { scale_to_material = true, color = Color.terminal_text_header(180, true), offset = { 0, 0, 1 } },
		},
	}, "panel"),
	separator = UIWidget.create_definition({
		{ pass_type = "rect", style = { color = Color.terminal_text_header(220, true) } },
	}, "separator"),
	mode_custom_button = UIWidget.create_definition(ButtonPassTemplates.default_button, "mode_custom_button", { original_text = mod:localize("menu_custom_mission") }),
	mode_campaign_button = UIWidget.create_definition(ButtonPassTemplates.default_button, "mode_campaign_button", { original_text = mod:localize("menu_campaign") }),
	discord_button = UIWidget.create_definition(ButtonPassTemplates.default_button, "discord_button", { original_text = mod:localize("menu_discord") }),
	campaign_status = UIWidget.create_definition({ { value_id = "text", style_id = "text", pass_type = "text", value = "", style = table.merge_recursive(table.clone(UIFontSettings.header_5), { text_color = Color.terminal_text_body(255, true), text_vertical_alignment = "center", offset = { 0, 0, 0 } }) } }, "campaign_status"),
	campaign_map = UIWidget.create_definition({
		{ pass_type = "rect", style = { color = { 205, 24, 20, 15 } } },
		{ pass_type = "texture", value = "content/ui/materials/frames/frame_tile_2px", style = { scale_to_material = true, color = Color.terminal_text_header(180, true), offset = { 0, 0, 1 } } },
	}, "campaign_map"),
	campaign_info = UIWidget.create_definition({
		{ pass_type = "rect", style = { color = { 230, 9, 12, 14 } } },
		{ pass_type = "texture", value = "content/ui/materials/frames/frame_tile_2px", style = { scale_to_material = true, color = Color.terminal_text_header(180, true), offset = { 0, 0, 1 } } },
	}, "campaign_info"),
	campaign_scroll_track = UIWidget.create_definition({
		{ content_id = "hotspot", pass_type = "hotspot", style_id = "hotspot", style = { size = { 920, 18 }, offset = { 0, -6, 2 } } },
		{ pass_type = "rect", style = { color = { 180, 62, 57, 45 } } },
		{ pass_type = "texture", value = "content/ui/materials/frames/frame_tile_2px", style = { scale_to_material = true, color = Color.terminal_text_header(130, true), offset = { 0, 0, 1 } } },
	}, "campaign_scroll_track"),
	campaign_scroll_thumb = UIWidget.create_definition({
		{ content_id = "hotspot", pass_type = "hotspot", style_id = "hotspot", style = { size = { 338, 18 }, offset = { 0, 0, 3 } } },
		{ pass_type = "rect", style = { size = { 338, 18 }, color = { 255, 39, 53, 37 } } },
		{ pass_type = "texture", value = "content/ui/materials/frames/frame_tile_2px", style = { size = { 338, 18 }, color = Color.terminal_text_header(220, true), offset = { 0, 0, 1 } } },
	}, "campaign_scroll_thumb"),
	game_mode_dropdown = UIWidget.create_definition(DropdownPassTemplates.settings_dropdown(550, 60, 550, 2, true), "game_mode_dropdown", nil, { 550, 60 }),
	operation_dropdown = UIWidget.create_definition(DropdownPassTemplates.settings_dropdown(550, 60, 550, 4, true), "operation_dropdown", nil, { 550, 60 }),
	condition_dropdown = UIWidget.create_definition(DropdownPassTemplates.settings_dropdown(550, 60, 550, 5, true), "condition_dropdown", nil, { 550, 60 }),
	difficulty_dropdown = UIWidget.create_definition(DropdownPassTemplates.settings_dropdown(550, 60, 550, 3, true), "difficulty_dropdown", nil, { 550, 60 }),
	expedition_dropdown = UIWidget.create_definition(DropdownPassTemplates.settings_dropdown(550, 60, 550, 4, true), "expedition_dropdown", nil, { 550, 60 }),
	start_button = UIWidget.create_definition(ButtonPassTemplates.default_button, "start_button", { original_text = mod:localize("menu_start") }),
	close_button = UIWidget.create_definition(ButtonPassTemplates.default_button, "close_button", { original_text = mod:localize("menu_close") }),
}

create_text(scenegraph, widgets, "campaign_info_title", "campaign_info", "", UIFontSettings.header_2, { 405, 92 }, { 26, 24, 6 }, Color.terminal_text_header(255, true))
create_text(scenegraph, widgets, "campaign_info_details", "campaign_info", "", UIFontSettings.header_4, { 405, 255 }, { 26, 130, 6 }, Color.terminal_text_body(255, true))
create_text(scenegraph, widgets, "campaign_info_branches", "campaign_info", "", UIFontSettings.header_5, { 405, 160 }, { 26, 405, 6 }, Color.terminal_text_body(255, true))

local function add_map_rect(id, position, size, color, layer)
	scenegraph[id] = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = size, position = { position[1], position[2], layer or 4 } }
	widgets[id] = UIWidget.create_definition({ { pass_type = "rect", style = { color = color } } }, id)
end

local campaign_edge_index = 0
local campaign_edges = {}
local campaign_node_ids = {}
local campaign_node_previews = {}
local campaign_wastes_colors = {
	cwo_day = { 255, 108, 76, 38 },
	cwo_sunset = { 255, 36, 43, 58 },
	cwo_night = { 255, 83, 97, 82 },
}
local campaign_wastes_numbers = { cwo_day = "I", cwo_sunset = "II", cwo_night = "III" }
local campaign_node_size = { 120, 150 }
local campaign_tile_template = {
	{ content_id = "hotspot", pass_type = "hotspot", style_id = "hotspot", style = { size = campaign_node_size, offset = { 0, 0, 8 } } },
	{ pass_type = "rect", style_id = "tile_background", style = { size = campaign_node_size, color = { 230, 7, 8, 8 }, offset = { 0, 0, 0 } } },
	{ pass_type = "texture", value = "content/ui/materials/mission_board/texture_with_grid_effect", style_id = "mission_preview", style = { size = { 100, 128 }, offset = { 10, 11, 2 }, material_values = { texture_map = "content/ui/textures/missions/quickplay", show_static = 0 } } },
	{ pass_type = "texture", value = "content/ui/materials/frames/frame_tile_2px", style_id = "preview_frame", style = { size = { 100, 128 }, offset = { 10, 11, 3 }, color = Color.terminal_text_header(255, true) } },
	{ pass_type = "texture", value = "content/ui/materials/mission_board/mission_locked_icon", style_id = "lock_icon", style = { size = { 40, 40 }, offset = { 40, 55, 5 }, visible = false } },
	{ pass_type = "texture", value = "content/ui/materials/frames/frame_tile_2px", style_id = "tile_frame", style = { size = campaign_node_size, offset = { 0, 0, 9 }, color = Color.terminal_text_header(210, true) } },
	{ pass_type = "rect", style_id = "focus_tl_h", style = { visible = false, size = { 24, 3 }, offset = { 0, 0, 12 }, color = Color.terminal_text_header(255, true) } },
	{ pass_type = "rect", style_id = "focus_tl_v", style = { visible = false, size = { 3, 24 }, offset = { 0, 0, 12 }, color = Color.terminal_text_header(255, true) } },
	{ pass_type = "rect", style_id = "focus_tr_h", style = { visible = false, size = { 24, 3 }, offset = { 96, 0, 12 }, color = Color.terminal_text_header(255, true) } },
	{ pass_type = "rect", style_id = "focus_tr_v", style = { visible = false, size = { 3, 24 }, offset = { 117, 0, 12 }, color = Color.terminal_text_header(255, true) } },
	{ pass_type = "rect", style_id = "focus_bl_h", style = { visible = false, size = { 24, 3 }, offset = { 0, 147, 12 }, color = Color.terminal_text_header(255, true) } },
	{ pass_type = "rect", style_id = "focus_bl_v", style = { visible = false, size = { 3, 24 }, offset = { 0, 126, 12 }, color = Color.terminal_text_header(255, true) } },
	{ pass_type = "rect", style_id = "focus_br_h", style = { visible = false, size = { 24, 3 }, offset = { 96, 147, 12 }, color = Color.terminal_text_header(255, true) } },
	{ pass_type = "rect", style_id = "focus_br_v", style = { visible = false, size = { 3, 24 }, offset = { 117, 126, 12 }, color = Color.terminal_text_header(255, true) } },
}
local campaign_wastes_tile_template = table.clone(campaign_tile_template)
for index, pass in ipairs(campaign_wastes_tile_template) do
	if pass.style_id == "mission_preview" then
		campaign_wastes_tile_template[index] = {
			pass_type = "rect", style_id = "mission_preview",
			style = { size = { 100, 128 }, offset = { 10, 11, 2 }, color = { 255, 108, 76, 38 } },
		}
		break
	end
end
campaign_wastes_tile_template[#campaign_wastes_tile_template + 1] = {
	pass_type = "text", value_id = "wastes_title", style_id = "wastes_title", value = "CHAOS\nWASTES",
	style = table.merge_recursive(table.clone(UIFontSettings.header_5), {
		size = { 96, 38 }, offset = { 12, 19, 4 }, text_color = Color.terminal_text_header(255, true),
		text_horizontal_alignment = "center", text_vertical_alignment = "center",
	}),
}
campaign_wastes_tile_template[#campaign_wastes_tile_template + 1] = {
	pass_type = "text", value_id = "wastes_number", style_id = "wastes_number", value = "I",
	style = table.merge_recursive(table.clone(UIFontSettings.header_1), {
		size = { 96, 60 }, offset = { 12, 59, 4 }, text_color = Color.terminal_text_header(255, true),
		text_horizontal_alignment = "center", text_vertical_alignment = "center",
	}),
}
local function create_campaign_tile(node)
	local pos = campaign_node_layout[node.id]
	local node_widget_id = "campaign_node_" .. node.id
	local mission = Campaign.mission_id(node.id)
	local wastes = node.launch_handler == "chaos_wastes_outside"
	local template = not wastes and mission and MissionTemplates[mission]
	local preview = template and (template.texture_small or template.texture_medium) or "content/ui/textures/missions/quickplay"
	if not wastes then campaign_node_previews[node.id] = preview end
	local content = wastes and { wastes_number = campaign_wastes_numbers[node.id] or "I" }
		or { mission_preview = { material_values = { texture_map = preview, show_static = 0 } } }
	local definition = UIWidget.create_definition(wastes and campaign_wastes_tile_template or campaign_tile_template,
		node_widget_id, content, campaign_node_size)
	if wastes then definition.style.mission_preview.color = campaign_wastes_colors[node.id] end
	scenegraph[node_widget_id] = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = campaign_node_size, position = { 55 + pos[1], 270 + pos[2], 8 } }
	widgets[node_widget_id] = definition
	campaign_node_ids[#campaign_node_ids + 1] = node.id
end
for _, node in ipairs(Campaign.nodes()) do
	if node.map_position then campaign_node_layout[node.id] = node.map_position end
	create_campaign_tile(node)
end

local function map_edge(from_id, to_id)
	local from, to = campaign_node_layout[from_id], campaign_node_layout[to_id]
	if not from or not to then return end
	local from_x, from_y = 55 + from[1] + campaign_node_size[1], 270 + from[2] + campaign_node_size[2] / 2
	local to_x, to_y = 55 + to[1], 270 + to[2] + campaign_node_size[2] / 2
	local color = { 190, 194, 81, 41 }
	local segments = {}
	if math.abs(to_y - from_y) < 1 then
		segments[1] = { { from_x, from_y }, { math.max(2, to_x - from_x), 3 } }
	else
		local mid_x = math.floor((from_x + to_x) / 2)
		segments[1] = { { from_x, from_y }, { math.max(2, mid_x - from_x), 3 } }
		segments[2] = { { mid_x, math.min(from_y, to_y) }, { 3, math.max(2, math.abs(to_y - from_y)) } }
		segments[3] = { { mid_x, to_y }, { math.max(2, to_x - mid_x), 3 } }
	end
	for _, segment in ipairs(segments) do
		campaign_edge_index = campaign_edge_index + 1
		local edge_id = "campaign_edge_" .. campaign_edge_index
		add_map_rect(edge_id, segment[1], segment[2], color, 6)
		campaign_edges[#campaign_edges + 1] = { id = edge_id, x = segment[1][1], y = segment[1][2], w = segment[2][1], h = segment[2][2] }
	end
end
for _, node in ipairs(Campaign.nodes()) do
	for _, prerequisite_id in ipairs(node.requires) do map_edge(prerequisite_id, node.id) end
end
create_text(scenegraph, widgets, "title", "panel", mod:localize("menu_title"), UIFontSettings.header_1, { 1560, 64 }, { 120, 52, 4 }, Color.terminal_text_header(255, true))
create_text(scenegraph, widgets, "game_mode_label", "panel", mod:localize("menu_game_mode"), UIFontSettings.header_3, { 420, 60 }, { 120, 245, 4 }, Color.terminal_text_header(255, true))
create_text(scenegraph, widgets, "operation_label", "panel", mod:localize("menu_mission"), UIFontSettings.header_3, { 350, 60 }, { 120, 345, 4 }, Color.terminal_text_header(255, true))
create_text(scenegraph, widgets, "condition_label", "panel", mod:localize("menu_condition"), UIFontSettings.header_3, { 1560, 52 }, { 120, 465, 4 }, Color.terminal_text_header(255, true))
create_text(scenegraph, widgets, "difficulty_label", "panel", mod:localize("menu_difficulty"), UIFontSettings.header_3, { 420, 60 }, { 120, 575, 4 }, Color.terminal_text_header(255, true))
create_text(scenegraph, widgets, "expedition_label", "panel", mod:localize("menu_expedition"), UIFontSettings.header_3, { 420, 60 }, { 120, 685, 4 }, Color.terminal_text_header(255, true))
create_text(scenegraph, widgets, "status_text", "status", "", UIFontSettings.header_5, { 1560, 42 }, { 0, 0, 0 }, Color.terminal_text_body(255, true))

local Definitions = {
	scenegraph_definition = scenegraph,
	widget_definitions = widgets,
	legend_inputs = {},
}

local function operation_list()
	local operations = {}
	for id, mission in pairs(MissionTemplates) do
		local is_operation = id == "prologue"
			or mission.mission_type == "operations"
			or (mission.mechanism_name == "adventure"
				and mission.game_mode_name == "coop_complete_objective"
				and mission.mission_type ~= "operations")
		if is_operation then
			local label = mission.mission_name and Localize(mission.mission_name)
			if not label or label == "" or string.starts_with(label, "<") then label = id end
			operations[#operations + 1] = { id = id, label = label }
		end
	end
	table.sort(operations, function(a, b)
		if string.lower(a.label) == string.lower(b.label) then return a.id < b.id end
		return string.lower(a.label) < string.lower(b.label)
	end)
	return operations
end

local function condition_list(operation_id)
	local conditions = { { id = "default", label = mod:localize("menu_no_condition") } }
	if not SoloPlaySettings then return conditions end
	local allowed = SoloPlaySettings.lookup.circumstances_of_missions[operation_id]
	for _, id in ipairs(SoloPlaySettings.order.circumstances or {}) do
		if (not allowed or allowed[id]) and not (SoloPlaySettings.lookup.havoc_circumstances or {})[id] then
			local label = SoloPlaySettings.loc.circumstances[id] or id
			conditions[#conditions + 1] = { id = id, label = label }
		end
	end
	return conditions
end

local function normalize_condition_name(value)
	return string.lower(tostring(value or "")):gsub("[^%w]", "")
end

local function campaign_condition(node)
	if not node then return "default", mod:localize("menu_no_condition") end
	local condition_id = node.special_condition
	local requested_label = node.special_condition_label
	if requested_label and SoloPlaySettings then
		local wanted = normalize_condition_name(requested_label)
		local wanted_bubonic_bursters = wanted == "bubonicbursters"
		local wanted_hunting_grounds = wanted == "huntinggrounds"
		local fuzzy_match
		for _, candidate in ipairs(SoloPlaySettings.order.circumstances or {}) do
			local label = SoloPlaySettings.loc.circumstances[candidate] or candidate
			local normalized_id = normalize_condition_name(candidate)
			local normalized_label = normalize_condition_name(label)
			if normalized_label == wanted or normalized_id == wanted then
				condition_id = candidate
				break
			end
			local is_alias = string.find(normalized_label, wanted, 1, true)
				or string.find(normalized_id, wanted, 1, true)
				or wanted_bubonic_bursters and (string.find(normalized_id, "bubonic", 1, true)
					or string.find(normalized_id, "poxburster", 1, true))
				or wanted_hunting_grounds and (string.find(normalized_id, "hunt", 1, true)
					or string.find(normalized_id, "hound", 1, true))
			if is_alias and not fuzzy_match then fuzzy_match = candidate end
		end
		condition_id = condition_id or fuzzy_match
	end
	if condition_id and SoloPlaySettings then
		local label = SoloPlaySettings.loc.circumstances[condition_id]
		if label then return condition_id, node.special_condition_display or requested_label or label end
	end
	if requested_label then return nil, requested_label .. " (" .. mod:localize("campaign_condition_unavailable") .. ")" end
	if condition_id then return nil, tostring(condition_id) .. " (" .. mod:localize("campaign_condition_unavailable") .. ")" end
	return "default", mod:localize("menu_no_condition")
end

View.init = function(self, settings)
	View.super.init(self, Definitions, settings)
	self._pass_input, self._pass_draw = false, false
	self.operations = operation_list()
	local selection = mod._menu_mission_id or (SoloPlay and SoloPlay:get("choose_mission"))
	if type(selection) == "string" then selection = selection:match("^[^|]+") end
	self.operation_index = 1
	for index, operation in ipairs(self.operations) do
		if operation.id == selection then self.operation_index = index; break end
	end
	self.tier = math.max(1, math.min(3, math.floor(tonumber(mod:get("difficulty_tier")) or 1)))
	self.mode = mod._menu_mode == "campaign" and "campaign" or "custom"
	self.custom_game_mode = mod._menu_mode == "chaos_wastes_outside" and "chaos_wastes_outside" or "mission"
	self.campaign_progress = Campaign.progress()
	self.campaign_node_id = mod._menu_campaign_node_id or "prologue"
	if not Campaign.node(self.campaign_node_id) then self.campaign_node_id = "prologue" end
	self.campaign_scroll_x = math.max(0, math.min(2030, tonumber(mod._menu_campaign_scroll_x) or 0))
	self.expedition_event_id = self.custom_game_mode == "chaos_wastes_outside"
		and (mod._menu_cwo_expedition_event_id or "none") or mod._menu_expedition_event_id or "none"
	local previous_time_selection = {
		spawn_sand_vortex = "day", spawn_nurgle_flies = "dawn", lightning_strikes_naive = "darkness",
	}
	self.cwo_time_of_day = previous_time_selection[mod._menu_cwo_time_of_day]
		or mod._menu_cwo_time_of_day or "day"
	self.condition_id = mod._menu_circumstance_id or "default"
	mod._campaign_circumstances = mod._campaign_circumstances or {}
	self.campaign_condition_by_node = mod._campaign_circumstances
	self.status_text = ""
	self._selected_setting = nil
	self._close_selected_setting = nil
	self:_refresh_conditions()
end

function View:_initialize_menu_widgets()
	if self._menu_widgets_initialized then return true end
	local by_name = self._widgets_by_name
	if not by_name or not by_name.game_mode_dropdown or not by_name.operation_dropdown or not by_name.condition_dropdown
			or not by_name.difficulty_dropdown or not by_name.expedition_dropdown then
		return false
	end
	self:_setup_dropdown("game_mode_dropdown", self:_game_mode_dropdown_options())
	self:_setup_dropdown("operation_dropdown", self:_operation_dropdown_options())
	self:_setup_dropdown("difficulty_dropdown", self:_difficulty_dropdown_options())
	self:_setup_dropdown("condition_dropdown", self:_condition_dropdown_options())
	self:_setup_dropdown("expedition_dropdown", self:_expedition_options())
	if by_name and by_name.mode_custom_button then by_name.mode_custom_button.content.hotspot.pressed_callback = callback(self, "cb_custom_mode") end
	if by_name and by_name.mode_campaign_button then by_name.mode_campaign_button.content.hotspot.pressed_callback = callback(self, "cb_campaign_mode") end
	if by_name and by_name.discord_button then by_name.discord_button.content.hotspot.pressed_callback = callback(self, "cb_discord") end
	if by_name and by_name.campaign_scroll_thumb then by_name.campaign_scroll_thumb.content.hotspot.pressed_callback = callback(self, "cb_campaign_scroll_thumb_pressed") end
	if by_name and by_name.campaign_scroll_track then by_name.campaign_scroll_track.content.hotspot.pressed_callback = callback(self, "cb_campaign_scroll_track_pressed") end
	for _, node in ipairs(Campaign.nodes()) do
		local node_widget = by_name["campaign_node_" .. node.id]
		if node_widget then
			node_widget.content.hotspot.pressed_callback = callback(self, "cb_campaign_node", node.id)
			local preview = node_widget.style.mission_preview
			if preview and preview.material_values then preview.material_values.texture_map = campaign_node_previews[node.id] end
		end
	end
	if by_name and by_name.start_button then by_name.start_button.content.hotspot.pressed_callback = callback(self, "cb_start") end
	if by_name and by_name.close_button then by_name.close_button.content.hotspot.pressed_callback = callback(self, "cb_close") end
	self._menu_widgets_initialized = true
	self:_refresh_dropdown()
	self:_refresh_selection()
	return true
end

View.on_enter = function(self)
	View.super.on_enter(self)
	self._menu_widgets_initialized = nil
	self:_initialize_menu_widgets()
end

local CAMPAIGN_SCROLL_MAX = 2030
local CAMPAIGN_SCROLL_TRACK_X = 185
local CAMPAIGN_SCROLL_TRACK_WIDTH = 920
local CAMPAIGN_SCROLL_THUMB_WIDTH = 338
local function campaign_cursor_x(input_service)
	local cursor = input_service and input_service:get("cursor")
	local screen_width = RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.width or 1920
	if not cursor or not screen_width or screen_width <= 0 then return nil end
	return cursor[1] * 1920 / screen_width - 60
end
local function debug_campaign_unlock_enabled()
	return mod:get("show_progress_debug") == true
end

function View:_refresh_campaign_map()
	local by_name = self._widgets_by_name
	if not by_name then return end
	local scroll_x = math.max(0, math.min(CAMPAIGN_SCROLL_MAX, self.campaign_scroll_x or 0))
	self.campaign_scroll_x = scroll_x
	for _, id in ipairs(campaign_node_ids) do
		local pos = campaign_node_layout[id]
		local widget = by_name["campaign_node_" .. id]
		if widget then
			widget.offset = { -scroll_x, 0, 0 }
			local x, y = 55 + pos[1] - scroll_x, 270 + pos[2]
			widget.visible = self.mode == "campaign" and x >= 55 and x + campaign_node_size[1] <= 1235 and y >= 270 and y + campaign_node_size[2] <= 890
		end
	end
	for _, edge in ipairs(campaign_edges) do
		local widget = by_name[edge.id]
		if widget then
			widget.offset = { -scroll_x, 0, 0 }
			local x = edge.x - scroll_x
			widget.visible = self.mode == "campaign" and x >= 55 and x + edge.w <= 1235 and edge.y >= 270 and edge.y + edge.h <= 890
		end
	end
	local thumb = by_name.campaign_scroll_thumb
	if thumb then
		local travel = CAMPAIGN_SCROLL_TRACK_WIDTH - CAMPAIGN_SCROLL_THUMB_WIDTH
		local thumb_offset = CAMPAIGN_SCROLL_MAX > 0 and (scroll_x / CAMPAIGN_SCROLL_MAX) * travel or 0
		thumb.offset = { thumb_offset, 0, 0 }
		thumb.content.hotspot.disabled = self.mode ~= "campaign" or CAMPAIGN_SCROLL_MAX <= 0
	end
	local track = by_name.campaign_scroll_track
	if track then track.content.hotspot.disabled = self.mode ~= "campaign" end
end

function View:_update_campaign_node_effects(dt)
	local by_name = self._widgets_by_name
	if not by_name then return end
	local corner_names = { "tl_h", "tl_v", "tr_h", "tr_v", "bl_h", "bl_v", "br_h", "br_v" }
	for _, id in ipairs(campaign_node_ids) do
		local widget = by_name["campaign_node_" .. id]
		if widget then
			local hotspot = widget.content.hotspot
			local hovered = self.mode == "campaign" and hotspot and hotspot.is_hover == true
			local selected = self.mode == "campaign" and id == self.campaign_node_id
			local target_scale = hovered and 1.045 or 1
			local scale = widget._solo_warrior_hover_scale or 1
			local blend = math.min(1, (tonumber(dt) or 0) * 12)
			scale = scale + (target_scale - scale) * blend
			widget._solo_warrior_hover_scale = scale

			local width, height = campaign_node_size[1] * scale, campaign_node_size[2] * scale
			local grow_x, grow_y = (width - campaign_node_size[1]) / 2, (height - campaign_node_size[2]) / 2
			local background = widget.style.tile_background
			if background then
				background.size = { width, height }
				background.offset = { -grow_x, -grow_y, 0 }
			end
			local preview = widget.style.mission_preview
			local preview_frame = widget.style.preview_frame
			local preview_width, preview_height = 100 * scale, 128 * scale
			local preview_x, preview_y = (width - preview_width) / 2, (height - preview_height) / 2
			if preview then
				preview.size = { preview_width, preview_height }
				preview.offset = { preview_x - grow_x, preview_y - grow_y, 2 }
			end
			if preview_frame then
				preview_frame.size = { preview_width, preview_height }
				preview_frame.offset = { preview_x - grow_x, preview_y - grow_y, 3 }
			end
			local frame = widget.style.tile_frame
			if frame then
				frame.size = { width, height }
				frame.offset = { -grow_x, -grow_y, 9 }
			end
			local lock = widget.style.lock_icon
			if lock then
				lock.size = { 40 * scale, 40 * scale }
				lock.offset = { (width - 40 * scale) / 2 - grow_x, (height - 40 * scale) / 2 - grow_y, 5 }
			end
			for _, corner in ipairs(corner_names) do
				local corner_style = widget.style["focus_" .. corner]
				if corner_style then
					local horizontal = string.sub(corner, -1) == "h"
					local right = string.sub(corner, 1, 2) == "tr" or string.sub(corner, 1, 2) == "br"
					local bottom = string.sub(corner, 1, 2) == "bl" or string.sub(corner, 1, 2) == "br"
					local length, thickness = 24 * scale, 3 * scale
					corner_style.visible = selected or hovered
					corner_style.color = selected and Color.terminal_text_header(255, true) or { 210, 166, 176, 140 }
					corner_style.size = horizontal and { length, thickness } or { thickness, length }
					corner_style.offset = {
						right and width - length - grow_x or -grow_x,
						bottom and height - thickness - grow_y or -grow_y,
						12,
					}
					if not horizontal then
						corner_style.offset = {
							right and width - thickness - grow_x or -grow_x,
							bottom and height - length - grow_y or -grow_y,
							12,
						}
					end
				end
			end
		end
	end
end

function View:_refresh_selection()
	local widgets_by_name = self._widgets_by_name
	if not widgets_by_name or not widgets_by_name.operation_dropdown then return end
	local campaign_mode = self.mode == "campaign"
	local cwo_mode = not campaign_mode and self.custom_game_mode == "chaos_wastes_outside"
	local selected_campaign_node = Campaign.node(self.campaign_node_id)
	local selected_operation = self.operations[self.operation_index]
	local title = widgets_by_name.title
	if title then title.content.text = mod:localize(campaign_mode and "menu_campaign_title" or "menu_title") end
	if widgets_by_name.status_text then widgets_by_name.status_text.content.text = campaign_mode and "" or self.status_text end
	local progress = Campaign.progress()
	local completed = Campaign.completed_count(progress)
	if widgets_by_name.campaign_status then
		local campaign_status = mod:localize("campaign_progress_label") .. " " .. tostring(completed) .. " / " .. tostring(#Campaign.nodes())
		if self.status_text ~= "" then campaign_status = campaign_status .. "  •  " .. self.status_text end
		widgets_by_name.campaign_status.content.text = campaign_status
	end
	local node_mission = selected_campaign_node and Campaign.mission_id(selected_campaign_node.id)
	local node_title = selected_campaign_node and Campaign.mission_label(selected_campaign_node.id) or mod:localize("campaign_unavailable")
	local expedition_key = selected_campaign_node and selected_campaign_node.expedition == "lightning" and "expedition_lightning"
		or selected_campaign_node and selected_campaign_node.expedition == "sand_vortex" and "expedition_sand_vortex"
		or selected_campaign_node and selected_campaign_node.expedition == "nurgle_flies" and "expedition_nurgle_flies"
		or "menu_no_expedition"
	local tier_key = selected_campaign_node and string.format("tier_%02d", selected_campaign_node.tier) or "tier_01"
	local _, campaign_condition_label = campaign_condition(selected_campaign_node)
	if widgets_by_name.campaign_info_title then widgets_by_name.campaign_info_title.content.text = node_title end
	if widgets_by_name.campaign_info_details then
		widgets_by_name.campaign_info_details.content.text = mod:localize("campaign_difficulty_label") .. "\n" .. mod:localize(tier_key)
			.. "\n\n" .. mod:localize("campaign_event_label") .. "\n" .. mod:localize(expedition_key)
			.. "\n\n" .. mod:localize("menu_condition") .. "\n" .. campaign_condition_label
	end
	if widgets_by_name.campaign_info_branches then
		local branch_text = selected_campaign_node and #selected_campaign_node.requires > 0 and mod:localize("campaign_requires_label") or mod:localize("campaign_start_node")
		if selected_campaign_node then
			for _, required_id in ipairs(selected_campaign_node.requires) do
				branch_text = branch_text .. "\n• " .. Campaign.mission_label(required_id)
			end
			local node_state = progress[selected_campaign_node.id] == true and "campaign_completed"
				or (Campaign.is_unlocked(selected_campaign_node.id) or debug_campaign_unlock_enabled()) and "campaign_unlocked"
				or "campaign_locked"
			branch_text = branch_text .. "\n\n" .. mod:localize(node_state)
		end
		widgets_by_name.campaign_info_branches.content.text = branch_text
	end
	local unlocked = selected_campaign_node and (Campaign.is_unlocked(selected_campaign_node.id) or debug_campaign_unlock_enabled())
	local campaign_condition_id = campaign_condition(selected_campaign_node)
	local external_launcher = selected_campaign_node and selected_campaign_node.launch_handler and mod._campaign_launch_handlers
		and mod._campaign_launch_handlers[selected_campaign_node.launch_handler]
	local mode_launcher = mod._menu_mode_launch_handlers and mod._menu_mode_launch_handlers.chaos_wastes_outside
	local disabled = cwo_mode and (type(mode_launcher) ~= "function" or not self.cwo_time_of_day)
		or campaign_mode and (not node_mission and type(external_launcher) ~= "function" or not unlocked
		or (selected_campaign_node.special_condition or selected_campaign_node.special_condition_label) and not campaign_condition_id)
		or not campaign_mode and not cwo_mode and not selected_operation
	if widgets_by_name.start_button then widgets_by_name.start_button.content.hotspot.disabled = disabled end
	local function visible(id, value)
		local widget = widgets_by_name[id]
		if widget then widget.visible = value end
	end
	for _, id in ipairs({ "game_mode_dropdown", "game_mode_label", "condition_dropdown", "condition_label", "difficulty_dropdown", "difficulty_label", "expedition_dropdown", "expedition_label" }) do
		visible(id, not campaign_mode)
	end
	visible("condition_dropdown", not campaign_mode and not cwo_mode)
	visible("condition_label", not campaign_mode and not cwo_mode)
	local condition_widget = widgets_by_name.condition_dropdown
	if condition_widget and condition_widget.content.hotspot then
		condition_widget.content.hotspot.disabled = cwo_mode
	end
	visible("campaign_status", campaign_mode)
	visible("campaign_map", campaign_mode)
	visible("campaign_info", campaign_mode)
	visible("campaign_info_title", campaign_mode)
	visible("campaign_info_details", campaign_mode)
	visible("campaign_info_branches", campaign_mode)
	visible("operation_dropdown", not campaign_mode)
	visible("operation_label", not campaign_mode)
	if widgets_by_name.operation_label then
		widgets_by_name.operation_label.content.text = mod:localize(cwo_mode and "cwo_time_of_day_label" or "menu_mission")
	end
	for index, id in ipairs(campaign_node_ids) do
		local node_widget = widgets_by_name["campaign_node_" .. id]
		if node_widget then
			local is_complete = progress[id] == true
			local is_accessible = Campaign.is_unlocked(id) or debug_campaign_unlock_enabled()
			node_widget.content.hotspot.is_selected = id == self.campaign_node_id
			node_widget.content.is_locked = not is_accessible
			node_widget.content.is_completed = is_complete
			local lock = node_widget.style.lock_icon
			if lock then lock.visible = not is_accessible end
			local preview = node_widget.style.mission_preview
			if preview then
				local wastes_color = campaign_wastes_colors[id]
				preview.color = wastes_color and (is_accessible and wastes_color
					or { 255, 34, 36, 37 })
					or (is_accessible and { 255, 255, 255, 255 } or { 145, 145, 145, 145 })
				if preview.material_values then preview.material_values.show_static = is_accessible and 0 or 1 end
			end
			if campaign_wastes_colors[id] then
				local text_color = is_accessible and Color.terminal_text_header(255, true) or { 160, 120, 120, 120 }
				if node_widget.style.wastes_title then node_widget.style.wastes_title.text_color = text_color end
				if node_widget.style.wastes_number then node_widget.style.wastes_number.text_color = text_color end
			end
		end
	end
	visible("campaign_scroll_track", campaign_mode)
	visible("campaign_scroll_thumb", campaign_mode)
	self:_refresh_campaign_map()
	if widgets_by_name.mode_custom_button then
		widgets_by_name.mode_custom_button.content.original_text = mod:localize("menu_custom_mission")
		widgets_by_name.mode_custom_button.content.hotspot.is_selected = not campaign_mode
	end
	if widgets_by_name.mode_campaign_button then
		widgets_by_name.mode_campaign_button.content.original_text = mod:localize("menu_campaign")
		widgets_by_name.mode_campaign_button.content.hotspot.is_selected = campaign_mode
	end
end

function View:_operation_dropdown_options()
	local options = {}
	if self.custom_game_mode == "chaos_wastes_outside" then
		return {
			{ id = "day", display_name = mod:localize("cwo_time_day"), ignore_localization = true },
			{ id = "dawn", display_name = mod:localize("cwo_time_dawn"), ignore_localization = true },
			{ id = "darkness", display_name = mod:localize("cwo_time_darkness"), ignore_localization = true },
		}
	end
	for _, operation in ipairs(self.operations) do
		options[#options + 1] = { id = operation.id, display_name = operation.label, ignore_localization = true }
	end
	if #options == 0 then
		options[1] = { id = "none", display_name = mod:localize("menu_no_operations"), ignore_localization = true }
	end
	return options
end

function View:_game_mode_dropdown_options()
	return {
		{ id = "mission", display_name = mod:localize("menu_mission_mode"), ignore_localization = true },
		{ id = "chaos_wastes_outside", display_name = mod:localize("menu_chaos_wastes_outside"), ignore_localization = true },
	}
end

function View:_campaign_dropdown_options()
	return self:_operation_dropdown_options()
end

function View:_refresh_dropdown()
	self:_setup_dropdown("game_mode_dropdown", self:_game_mode_dropdown_options())
	self:_setup_dropdown("operation_dropdown", self:_operation_dropdown_options())
	self:_setup_dropdown("condition_dropdown", self:_condition_dropdown_options())
	self:_setup_dropdown("expedition_dropdown", self:_expedition_options())
end

function View:_condition_dropdown_options()
	local options = {}
	for _, condition in ipairs(self.conditions or {}) do
		options[#options + 1] = { id = condition.id, display_name = condition.label, ignore_localization = true }
	end
	if #options == 0 then
		options[1] = { id = "default", display_name = mod:localize("menu_no_condition"), ignore_localization = true }
	end
	return options
end

function View:_difficulty_dropdown_options()
	local options = {}
	for tier = 1, 3 do
		options[#options + 1] = { id = tier, display_name = mod:localize(string.format("tier_%02d", tier)), ignore_localization = true }
	end
	return options
end

function View:_expedition_options()
	if self.custom_game_mode ~= "chaos_wastes_outside" then
		return {
			{ id = "none", display_name = mod:localize("menu_no_expedition"), ignore_localization = true },
			{ id = "sand_vortex", display_name = mod:localize("expedition_sand_vortex"), ignore_localization = true },
			{ id = "nurgle_flies", display_name = mod:localize("expedition_nurgle_flies"), ignore_localization = true },
			{ id = "lightning", display_name = mod:localize("expedition_lightning"), ignore_localization = true },
		}
	end
	return {
		{ id = "none", display_name = mod:localize("menu_no_expedition"), ignore_localization = true },
		{ id = "spawn_sand_vortex", display_name = mod:localize("expedition_sand_vortex"), ignore_localization = true },
		{ id = "spawn_nurgle_flies", display_name = mod:localize("expedition_nurgle_flies"), ignore_localization = true },
		{ id = "lightning_strikes_targeted_random_player_looping", display_name = mod:localize("expedition_lightning"), ignore_localization = true },
	}
end

function View:_setup_dropdown(widget_name, options)
	local widget = self._widgets_by_name and self._widgets_by_name[widget_name]
	if not widget then return end
	local content = widget.content
	local visible_options = math.min(#options, widget_name == "game_mode_dropdown" and 2 or widget_name == "operation_dropdown" and 4
		or widget_name == "condition_dropdown" and 5 or widget_name == "expedition_dropdown" and 4 or 3)
	local entry = {
		id = widget_name,
		display_name = "",
		options = options,
		get_function = function()
			if widget_name == "game_mode_dropdown" then return self.custom_game_mode end
			if widget_name == "operation_dropdown" then
				if self.mode == "campaign" then return self.campaign_node_id or "none" end
				if self.custom_game_mode == "chaos_wastes_outside" then return self.cwo_time_of_day or "day" end
				local operation = self.operations[self.operation_index]
				return operation and operation.id or "none"
			end
			if widget_name == "difficulty_dropdown" then return self.tier end
			if widget_name == "condition_dropdown" then return self.condition_id end
			if widget_name == "expedition_dropdown" then return self.expedition_event_id end
			return self.expedition_event_id
		end,
		on_activated = function(value)
			self._suppress_button_actions_until = (self._ui_time or 0) + 0.25
			if widget_name == "game_mode_dropdown" then
				self.custom_game_mode = value
				mod._menu_mode = value == "chaos_wastes_outside" and value or "custom"
				self.expedition_event_id = value == "chaos_wastes_outside"
					and (mod._menu_cwo_expedition_event_id or "none") or mod._menu_expedition_event_id or "none"
				self:_setup_dropdown("operation_dropdown", self:_operation_dropdown_options())
				self:_setup_dropdown("expedition_dropdown", self:_expedition_options())
				self:_refresh_conditions()
			elseif widget_name == "operation_dropdown" then
				if self.mode == "campaign" then
					self.campaign_node_id = value
				elseif self.custom_game_mode == "chaos_wastes_outside" then
					self.cwo_time_of_day = value
				else
					for index, operation in ipairs(self.operations) do
						if operation.id == value then self.operation_index = index; break end
					end
					self:_refresh_conditions()
				end
			elseif widget_name == "difficulty_dropdown" then
				self.tier = value
			elseif widget_name == "condition_dropdown" then
				self.condition_id = value
				for index, condition in ipairs(self.conditions or {}) do
					if condition.id == value then self.condition_index = index; break end
				end
			elseif widget_name == "expedition_dropdown" then
				self.expedition_event_id = value
			else
				self.expedition_event_id = value
			end
			self:_refresh_selection()
			self:_set_dropdown_focus(nil)
		end,
	}
	content.text = ""
	content.entry = entry
	content.options = options
	content.options_by_id = {}
	for _, option in ipairs(options) do content.options_by_id[option.id] = option end
	content.num_visible_options = visible_options
	content.area_length = 60 * content.num_visible_options
	content.scroll_length = math.max(60 * #options - content.area_length, 0)
	content.scroll_amount = content.scroll_length > 0 and 60 / content.scroll_length or 0
	content.scroll_percentage = 0
	content.start_index = 1
	content.selected_index = nil -- Let Solo Play's dropdown blueprint resolve and scroll to the selected value.
	if content.hotspot then content.hotspot.pressed_callback = callback(self, "cb_on_dropdown_pressed", widget) end
end

function View:_set_dropdown_focus(selected_widget)
	self._selected_setting = selected_widget
	for _, id in ipairs({ "game_mode_dropdown", "operation_dropdown", "difficulty_dropdown", "condition_dropdown", "expedition_dropdown" }) do
		local widget = self._widgets_by_name and self._widgets_by_name[id]
		if widget then
			local selected = widget == selected_widget
			widget.content.exclusive_focus = selected
			if widget.content.hotspot then
				widget.content.hotspot.is_selected = selected
				widget.content.hotspot.disabled = selected_widget ~= nil and not selected
			end
		end
	end
	for _, id in ipairs({ "mode_custom_button", "mode_campaign_button", "discord_button", "campaign_scroll_track", "campaign_scroll_thumb", "start_button", "close_button" }) do
		local widget = self._widgets_by_name and self._widgets_by_name[id]
		if widget and widget.content.hotspot then
			widget.content.hotspot.disabled = selected_widget ~= nil or id == "start_button" and #self.operations == 0
		end
	end
end

function View:_set_mode(mode)
	self.mode = mode
	mod._menu_mode = mode
	self.status_text = ""
	if mode == "campaign" then
		self.campaign_scroll_x = math.max(0, math.min(CAMPAIGN_SCROLL_MAX, self.campaign_scroll_x or 0))
	else
		self.custom_game_mode = self.custom_game_mode or "mission"
		self:_setup_dropdown("game_mode_dropdown", self:_game_mode_dropdown_options())
		self:_setup_dropdown("operation_dropdown", self:_operation_dropdown_options())
	end
	self:_refresh_selection()
end

function View:cb_custom_mode()
	if self._ui_time and self._ui_time < (self._suppress_button_actions_until or 0) then return end
	self:_set_mode("custom")
end

function View:cb_campaign_mode()
	if self._ui_time and self._ui_time < (self._suppress_button_actions_until or 0) then return end
	self:_set_mode("campaign")
end

function View:cb_discord()
	local url = "https://discord.gg/bcYvndmmq8"
	local ok = false
	if Application and Application.open_url_in_browser then
		ok = pcall(Application.open_url_in_browser, url)
	end
	if not ok and Steam and Steam.open_url then
		ok = pcall(Steam.open_url, url)
	end
	if not ok then mod:echo(mod:localize("menu_discord_open_failed")) end
end

function View:_set_campaign_scroll_from_cursor(input_service, grab_offset)
	local cursor_x = campaign_cursor_x(input_service)
	if not cursor_x then return end
	local travel = CAMPAIGN_SCROLL_TRACK_WIDTH - CAMPAIGN_SCROLL_THUMB_WIDTH
	local thumb_left = math.max(0, math.min(travel, cursor_x - CAMPAIGN_SCROLL_TRACK_X - (grab_offset or CAMPAIGN_SCROLL_THUMB_WIDTH / 2)))
	self.campaign_scroll_x = math.floor((thumb_left / travel) * CAMPAIGN_SCROLL_MAX + 0.5)
	mod._menu_campaign_scroll_x = self.campaign_scroll_x
	self:_refresh_campaign_map()
end

function View:cb_campaign_scroll_thumb_pressed()
	if self.mode ~= "campaign" then return end
	local cursor_x = campaign_cursor_x(self._input_service)
	local travel = CAMPAIGN_SCROLL_TRACK_WIDTH - CAMPAIGN_SCROLL_THUMB_WIDTH
	local thumb_left = self.campaign_scroll_x / CAMPAIGN_SCROLL_MAX * travel
	self._campaign_scroll_drag_offset = cursor_x and math.max(0, math.min(CAMPAIGN_SCROLL_THUMB_WIDTH, cursor_x - CAMPAIGN_SCROLL_TRACK_X - thumb_left)) or CAMPAIGN_SCROLL_THUMB_WIDTH / 2
	self._campaign_scroll_dragging = true
end

function View:cb_campaign_scroll_track_pressed()
	if self.mode ~= "campaign" then return end
	self._campaign_scroll_drag_offset = CAMPAIGN_SCROLL_THUMB_WIDTH / 2
	self:_set_campaign_scroll_from_cursor(self._input_service, self._campaign_scroll_drag_offset)
	self._campaign_scroll_dragging = true
end

function View:cb_campaign_node(node_id)
	if self._ui_time and self._ui_time < (self._suppress_button_actions_until or 0) then return end
	if not Campaign.node(node_id) then return end
	self.campaign_node_id = node_id
	local pos = campaign_node_layout[node_id]
	local screen_x = 55 + pos[1] - (self.campaign_scroll_x or 0)
	if screen_x < 55 then self.campaign_scroll_x = math.max(0, 55 + pos[1] - 75)
	elseif screen_x + campaign_node_size[1] > 1235 then self.campaign_scroll_x = math.min(CAMPAIGN_SCROLL_MAX, 55 + pos[1] + campaign_node_size[1] - 1160) end
	mod._menu_campaign_scroll_x = self.campaign_scroll_x
	self:_refresh_selection()
end

function View:cb_on_dropdown_pressed(widget)
	self._suppress_button_actions_until = (self._ui_time or 0) + 0.25
	if self._selected_setting == widget then
		self:_set_dropdown_focus(nil)
	else
		self:_set_dropdown_focus(widget)
	end
end

function View:_refresh_conditions()
	local operation = self.operations[self.operation_index]
	self.conditions = condition_list(operation and operation.id)
	if operation and operation.id == "prologue" then self.expedition_event_id = "none" end
	self.condition_index = 1
	for index, condition in ipairs(self.conditions) do
		if condition.id == self.condition_id then self.condition_index = index; break end
	end
	self.condition_id = self.conditions[self.condition_index].id
	self:_setup_dropdown("condition_dropdown", self:_condition_dropdown_options())
	self:_setup_dropdown("expedition_dropdown", self:_expedition_options())
end

function View:update(dt, t, input_service)
	self._ui_time = t
	self._input_service = input_service
	if not self._menu_widgets_initialized then self:_initialize_menu_widgets() end
	if self._campaign_scroll_dragging then
		if input_service:get("left_hold") then
			self:_set_campaign_scroll_from_cursor(input_service, self._campaign_scroll_drag_offset)
		else
			self._campaign_scroll_dragging = nil
		end
	end
	if self.mode == "campaign" and not self._selected_setting and input_service.get then
		local scroll = input_service:get("scroll_axis")
		local vertical = 0
		if scroll then
			local ok, axis = pcall(function() return scroll[2] end)
			if ok then vertical = tonumber(axis) or 0 end
		end
		if vertical and vertical ~= 0 then
			self.campaign_scroll_x = math.max(0, math.min(CAMPAIGN_SCROLL_MAX, self.campaign_scroll_x - vertical * 120))
			self.campaign_scroll_x = math.floor(self.campaign_scroll_x + 0.5)
			mod._menu_campaign_scroll_x = self.campaign_scroll_x
			self:_refresh_campaign_map()
		end
	end
	local condition_scroll_delta = 0
	local condition_widget = self._widgets_by_name and self._widgets_by_name.condition_dropdown
	if condition_widget and self._selected_setting == condition_widget and input_service.get then
		local scroll = input_service:get("scroll_axis")
		local vertical = 0
		if scroll then
			local ok, axis = pcall(function() return scroll[2] end)
			if ok then vertical = tonumber(axis) or 0 end
		end
		if vertical ~= 0 then condition_scroll_delta = vertical > 0 and -1 or 1 end
	end
	local dropdown_update = SoloPlayDropdownBlueprints and SoloPlayDropdownBlueprints.settings_dropdown
		and SoloPlayDropdownBlueprints.settings_dropdown.update
	if dropdown_update then
		for _, id in ipairs({ "game_mode_dropdown", "operation_dropdown", "difficulty_dropdown", "condition_dropdown", "expedition_dropdown" }) do
			local widget = self._widgets_by_name and self._widgets_by_name[id]
			if widget then
				-- Solo Play's dropdown blueprint can replace the content table while
				-- rebuilding its visible rows. Reassert the current option source after
				-- each rebuild so the menu never displays stale template placeholders.
				local entry = widget.content.entry
				if entry and entry.options then
					widget.content.options = entry.options
					widget.content.options_by_id = widget.content.options_by_id or {}
					for _, option in ipairs(entry.options) do widget.content.options_by_id[option.id] = option end
				end
				dropdown_update(self, widget, input_service, dt, t)
				-- DropdownPassTemplates creates fixed rows. Hide only unused template
				-- labels; actual choices remain sourced from content.options above.
				local max_rows = id == "game_mode_dropdown" and 2 or id == "condition_dropdown" and 5
					or (id == "operation_dropdown" or id == "expedition_dropdown") and 4 or 3
				local active_rows = math.min(widget.content.num_visible_options or 0, #(widget.content.options or {}))
				for row = active_rows + 1, max_rows do
					widget.content["option_text_" .. row] = ""
				end
			end
		end
	end
	-- Apply wheel input after Solo Play's dropdown update: its initial focus setup
	-- can otherwise reset start_index/scroll_percentage to the selected A-entry.
	if condition_scroll_delta ~= 0 and condition_widget and self._selected_setting == condition_widget then
		local content = condition_widget.content
		local option_count = #(content.options or {})
		local visible_count = tonumber(content.num_visible_options) or 0
		local max_start = math.max(1, option_count - visible_count + 1)
		if max_start > 1 then
			local start_index = tonumber(content.start_index) or 1
			start_index = math.max(1, math.min(max_start, start_index + condition_scroll_delta))
			content.start_index = start_index
			-- settings_dropdown converts scroll_percentage using 1 / max_start.
			content.scroll_percentage = start_index / max_start
			content.scroll_add = nil
		end
	end
	if self._close_selected_setting then
		self:_set_dropdown_focus(nil)
		self._close_selected_setting = nil
	end
	if self._selected_setting then
		local content = self._selected_setting.content
		local scrollbar = content.scrollbar_hotspot
		local scrollbar_active = content.drag_active or scrollbar and scrollbar.is_hover
		if input_service:get("left_pressed") and not scrollbar_active
			or input_service:get("confirm_pressed") or input_service:get("back") then
			self._close_selected_setting = true
		end
	end
	self:_update_campaign_node_effects(dt)
	return View.super.update(self, dt, t, input_service)
end

function View:cb_start()
	if self._ui_time and self._ui_time < (self._suppress_button_actions_until or 0) then return end
	if not SoloPlay or not SoloPlay.can_start_game() then
		self.status_text = mod:localize("menu_cannot_start")
		self:_refresh_selection()
		return
	end
	if self.mode == "custom" and self.custom_game_mode == "chaos_wastes_outside" then
		local launcher = mod._menu_mode_launch_handlers and mod._menu_mode_launch_handlers.chaos_wastes_outside
		if type(launcher) ~= "function" then return end
		mod:set("difficulty_tier", self.tier)
		mod._active_difficulty_tier = self.tier
		mod._menu_cwo_time_of_day = self.cwo_time_of_day
		mod._menu_cwo_expedition_event_id = self.expedition_event_id
		local ui = Managers.ui
		ui:close_view(VIEW_NAME)
		Promise.until_true(function() return not ui:view_active(VIEW_NAME) end):next(function()
			if SoloPlay.can_start_game() then launcher(self.cwo_time_of_day, self.expedition_event_id) end
		end)
		return
	end
	local operation = self.operations[self.operation_index]
	local mission_id, tier, expedition_event_id
	local campaign_condition_id
	if self.mode == "campaign" then
		local node = Campaign.node(self.campaign_node_id)
		mission_id = node and Campaign.mission_id(node.id)
		local external_launcher = node and node.launch_handler and mod._campaign_launch_handlers
			and mod._campaign_launch_handlers[node.launch_handler]
		if not node or not mission_id and type(external_launcher) ~= "function"
			or not Campaign.is_unlocked(node.id) and not debug_campaign_unlock_enabled() then
			self.status_text = mod:localize("campaign_locked")
			self:_refresh_selection()
			return
		end
		if type(external_launcher) == "function" then
			mod:set("difficulty_tier", node.tier)
			mod._active_difficulty_tier = node.tier
			local ui = Managers.ui
			ui:close_view(VIEW_NAME)
			Promise.until_true(function() return not ui:view_active(VIEW_NAME) end):next(function()
				if SoloPlay.can_start_game() then external_launcher(node, self) end
			end)
			return
		end
		tier, expedition_event_id = node.tier, node.expedition
		campaign_condition_id = campaign_condition(node)
		if (node.special_condition or node.special_condition_label) and not campaign_condition_id then
			self.status_text = mod:localize("campaign_condition_unavailable")
			self:_refresh_selection()
			return
		end
	else
		mission_id = operation and operation.id
		tier, expedition_event_id = self.tier, self.expedition_event_id
	end
	if not mission_id then return end
	local ui = Managers.ui
	mod._menu_mission_id = mission_id
	mod._menu_mode = self.mode
	mod._menu_campaign_node_id = self.mode == "campaign" and self.campaign_node_id or nil
	local selected_circumstance = self.mode == "campaign" and (campaign_condition_id or "default") or self.condition_id
	mod._menu_circumstance_id = selected_circumstance
	mod._menu_expedition_event_id = expedition_event_id
	mod:set("difficulty_tier", tier)
	SoloPlay:set("choose_circumstance", selected_circumstance)
	mod._solo_warrior_campaign_launch_pending = self.mode == "campaign"
	mod._solo_warrior_campaign_launch_node_id = self.mode == "campaign" and self.campaign_node_id or nil
	mod._solo_warrior_campaign_debug_launch = self.mode == "campaign" and mod:get("show_progress_debug") == true
	SoloPlay:set("choose_mission", mission_id)
	ui:close_view(VIEW_NAME)
	Promise.until_true(function() return not ui:view_active(VIEW_NAME) end):next(function()
		if SoloPlay.can_start_game() then
			mod._solo_warrior_launch_pending = true
			SoloPlay.start_game("normal")
		end
	end)
end

function View:cb_close()
	if self._ui_time and self._ui_time < (self._suppress_button_actions_until or 0) then return end
	Managers.ui:close_view(VIEW_NAME)
end

View.on_back_pressed = function(self)
	self:cb_close()
end

return View
