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
local TextInputPassTemplates = require("scripts/ui/pass_templates/text_input_pass_templates")
local Promise = require("scripts/foundation/utilities/promise")
-- Multiplayer UI and room discovery are shelved; the implementation is archived outside the mod package.
local MULTIPLAYER_ENABLED = false
local SoloPlayDropdownBlueprints = SoloPlay and SoloPlay:io_dofile("SoloPlay/scripts/mods/SoloPlay/soloplay_mod_view/soloplay_mod_view_blueprints")

local VIEW_NAME = "solo_warrior_mission_menu"
local MP_ROOM_REFRESH_INTERVAL = 3
local View = class("SoloWarriorMissionMenuView", "BaseView")

local function multiplayer_text_input_definition(scenegraph_id, content, size)
	local passes = {}
	for index, pass in ipairs(TextInputPassTemplates.simple_input_field) do
		passes[index] = table.clone(pass)
	end
	for _, pass in ipairs(passes) do
		if pass.pass_type == "hotspot" and type(pass.change_function) == "function" then
			local stock_change = pass.change_function
			pass.change_function = function(hotspot_content, style)
				local input_content = hotspot_content and hotspot_content.parent
				local was_writing = input_content and input_content.is_writing
				if hotspot_content and hotspot_content.on_pressed and input_content and not was_writing then
					local previous = mod._multiplayer_menu_text_input_focus
					if previous and previous ~= input_content then
						previous.is_writing = false
						previous.selected_text = nil
						previous._selection_start = nil
						previous._selection_end = nil
						previous._is_selecting = nil
					end
					mod._multiplayer_menu_text_input_focus = input_content
				end
				stock_change(hotspot_content, style)
				if hotspot_content and hotspot_content.on_pressed and was_writing
					and input_content and not input_content.is_writing
					and mod._multiplayer_menu_text_input_focus == input_content then
					mod._multiplayer_menu_text_input_focus = nil
				end
			end
			break
		end
	end
	for _, pass in ipairs(passes) do
		if pass.pass_type == "logic" and type(pass.value) == "function" then
			local stock_logic = pass.value
			pass.value = function(current_pass, ui_renderer, ui_style, input_content, ...)
				local focused = mod._multiplayer_menu_text_input_focus
				if input_content.is_writing and focused and focused ~= input_content then
					input_content.is_writing = false
					input_content.selected_text = nil
					input_content._selection_start = nil
					input_content._selection_end = nil
					input_content._is_selecting = nil
					return
				end
				return stock_logic(current_pass, ui_renderer, ui_style, input_content, ...)
			end
			break
		end
	end
	return UIWidget.create_definition(passes, scenegraph_id, content, size)
end

local function multiplayer_session_busy(controller)
	if mod._multiplayer_host_launch_pending or mod._multiplayer_host_launch_active
		or mod._multiplayer_client_launch_pending or mod._multiplayer_client_launch_active
		or mod._multiplayer_guest_active or mod._multiplayer_host_active_session then
		return true
	end
	if type(controller) == "table" and type(controller.role) == "function" then
		local ok, role = pcall(controller.role)
		if ok and (role == "host" or role == "guest") then return true end
	end
	local registry = mod._multiplayer_registry
	if type(registry) == "table" and type(registry.status) == "function" then
		local ok, active = pcall(registry.status)
		if ok and active then return true end
	end
	local manager = Managers and Managers.multiplayer_session
	if manager then
		if type(manager.is_booting_session) == "function" then
			local ok, booting = pcall(manager.is_booting_session, manager)
			if ok and booting then return true end
		end
	end
	return false
end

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

-- Keep both actions closed until the controller explicitly declares the full
-- host/client path ready for multiplayer testing.
local function multiplayer_ready_for_test(controller)
	if type(controller) ~= "table" or type(controller.ready_for_multiplayer_test) ~= "function" then
		return false
	end
	local ok, ready = pcall(controller.ready_for_multiplayer_test)
	return ok and ready == true
end

local function can_launch_or_queue_realms_transition()
	if not SoloPlay then return false end
	if type(SoloPlay.can_start_game) == "function" and SoloPlay.can_start_game() then return true end
	local realms = mod._realms_integration
	return realms and type(realms.can_queue_mission_transition) == "function"
		and realms.can_queue_mission_transition() == true or false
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
	mode_campaign_button = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 480, 54 }, position = { 120, 132, 5 } },
	mode_custom_button = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 480, 54 }, position = { 660, 132, 5 } },
	discord_button = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 150, 42 }, position = { 1535, 52, 6 } },
	campaign_status = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 1150, 64 }, position = { 80, 192, 5 } },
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
	mp_list_panel = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 930, 680 }, position = { 50, 218, 2 } },
	mp_host_panel = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 750, 680 }, position = { 1000, 218, 2 } },
	mp_room_input = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 686, 54 }, position = { 1032, 356, 5 } },
	mp_private_button = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 686, 56 }, position = { 1032, 440, 5 } },
	mp_host_button = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 686, 62 }, position = { 1032, 526, 5 } },
	mp_filter_input = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 350, 48 }, position = { 160, 286, 5 } },
	mp_sort_button = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 190, 48 }, position = { 525, 286, 5 } },
	mp_page_prev = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 165, 48 }, position = { 80, 815, 5 } },
	mp_page_next = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 165, 48 }, position = { 465, 815, 5 } },
	mp_join_button = { parent = "panel", vertical_alignment = "top", horizontal_alignment = "left", size = { 290, 48 }, position = { 660, 815, 5 } },
}
for index = 1, 5 do
	scenegraph["mp_room_" .. index] = { parent = "panel", vertical_alignment = "top",
		horizontal_alignment = "left", size = { 890, 76 }, position = { 70, 370 + (index - 1) * 84, 5 } }
end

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
	mp_list_panel = UIWidget.create_definition({
		{ pass_type = "rect", style = { color = { 205, 16, 18, 19 } } },
		{ pass_type = "texture", value = "content/ui/materials/frames/frame_tile_2px",
			style = { scale_to_material = true, color = Color.terminal_text_header(145, true), offset = { 0, 0, 1 } } },
	}, "mp_list_panel"),
	mp_host_panel = UIWidget.create_definition({
		{ pass_type = "rect", style = { color = { 205, 16, 18, 19 } } },
		{ pass_type = "texture", value = "content/ui/materials/frames/frame_tile_2px",
			style = { scale_to_material = true, color = Color.terminal_text_header(145, true), offset = { 0, 0, 1 } } },
	}, "mp_host_panel"),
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
	difficulty_dropdown = UIWidget.create_definition(DropdownPassTemplates.settings_dropdown(550, 60, 550, 4, true), "difficulty_dropdown", nil, { 550, 60 }),
	expedition_dropdown = UIWidget.create_definition(DropdownPassTemplates.settings_dropdown(550, 60, 550, 4, true), "expedition_dropdown", nil, { 550, 60 }),
	start_button = UIWidget.create_definition(ButtonPassTemplates.default_button, "start_button", { original_text = mod:localize("menu_start") }),
	close_button = UIWidget.create_definition(ButtonPassTemplates.default_button, "close_button", { original_text = mod:localize("menu_close") }),
	mp_room_input = multiplayer_text_input_definition("mp_room_input",
		{ input_text = "", placeholder_text = mod:localize("mp_room_name"), max_length = 64 }, { 686, 54 }),
	mp_private_button = UIWidget.create_definition(ButtonPassTemplates.default_button, "mp_private_button", { original_text = mod:localize("mp_public") }),
	mp_host_button = UIWidget.create_definition(ButtonPassTemplates.default_button, "mp_host_button", { original_text = mod:localize("mp_host") }),
	mp_filter_input = multiplayer_text_input_definition("mp_filter_input",
		{ input_text = "", placeholder_text = mod:localize("mp_filter"), max_length = 64 }, { 350, 48 }),
	mp_sort_button = UIWidget.create_definition(ButtonPassTemplates.default_button, "mp_sort_button", { original_text = mod:localize("mp_sort") }),
	mp_page_prev = UIWidget.create_definition(ButtonPassTemplates.default_button, "mp_page_prev", { original_text = mod:localize("mp_prev") }),
	mp_page_next = UIWidget.create_definition(ButtonPassTemplates.default_button, "mp_page_next", { original_text = mod:localize("mp_next") }),
	mp_join_button = UIWidget.create_definition(ButtonPassTemplates.default_button, "mp_join_button", { original_text = mod:localize("mp_join") }),
}
for index = 1, 5 do
	local id = "mp_room_" .. index
	widgets[id] = UIWidget.create_definition({
		{ content_id = "hotspot", pass_type = "hotspot", style_id = "hotspot",
			style = { size = { 890, 76 }, offset = { 0, 0, 8 } } },
		{ pass_type = "rect", style_id = "room_background",
			style = { size = { 890, 76 }, color = { 205, 16, 18, 19 }, offset = { 0, 0, 0 } } },
		{ pass_type = "texture", value = "content/ui/materials/frames/frame_tile_2px", style_id = "room_frame",
			style = { size = { 890, 76 }, scale_to_material = true,
				color = Color.terminal_text_header(115, true), offset = { 0, 0, 1 } } },
		{ pass_type = "texture", value = "content/ui/materials/mission_board/mission_locked_icon", style_id = "room_lock",
			style = { size = { 26, 26 }, color = Color.terminal_text_header(255, true), offset = { 16, 9, 4 }, visible = false } },
		{ value_id = "room_title", style_id = "room_title", pass_type = "text", value = "",
			style = table.merge_recursive(table.clone(UIFontSettings.header_4), {
				size = { 720, 30 }, text_color = Color.terminal_text_header(255, true), text_vertical_alignment = "center",
				text_horizontal_alignment = "left", offset = { 20, 7, 3 },	}) },
		{ value_id = "room_details", style_id = "room_details", pass_type = "text", value = "",
			style = table.merge_recursive(table.clone(UIFontSettings.header_5), {
				size = { 720, 25 }, text_color = Color.terminal_text_body(230, true), text_vertical_alignment = "center",
				text_horizontal_alignment = "left", offset = { 20, 43, 3 },	}) },
		{ value_id = "room_players", style_id = "room_players", pass_type = "text", value = "",
			style = table.merge_recursive(table.clone(UIFontSettings.header_4), {
				size = { 110, 76 }, text_color = Color.terminal_text_header(255, true), text_vertical_alignment = "center",
				text_horizontal_alignment = "right", offset = { 760, 0, 3 },	}) },
	}, id)
end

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
create_text(scenegraph, widgets, "mp_list_title", "panel", mod:localize("mp_rooms_title"), UIFontSettings.header_2, { 880, 44 }, { 80, 232, 5 }, Color.terminal_text_header(255, true))
create_text(scenegraph, widgets, "mp_host_title", "panel", mod:localize("mp_host_panel_title"), UIFontSettings.header_2, { 686, 44 }, { 1032, 240, 5 }, Color.terminal_text_header(255, true))
create_text(scenegraph, widgets, "mp_room_label", "panel", mod:localize("mp_room_name"), UIFontSettings.header_3, { 686, 38 }, { 1032, 310, 5 }, Color.terminal_text_header(255, true))
create_text(scenegraph, widgets, "mp_filter_label", "panel", mod:localize("mp_filter"), UIFontSettings.header_3, { 80, 48 }, { 80, 286, 5 }, Color.terminal_text_header(255, true))
create_text(scenegraph, widgets, "mp_auto_refresh", "panel", mod:localize("mp_auto_refresh"), UIFontSettings.header_5, { 220, 48 }, { 735, 286, 5 }, Color.terminal_text_body(255, true))
create_text(scenegraph, widgets, "mp_status", "panel", "", UIFontSettings.header_5, { 890, 34 }, { 80, 330, 5 }, Color.terminal_text_body(255, true))
create_text(scenegraph, widgets, "mp_host_status", "panel", "", UIFontSettings.header_5, { 686, 150 }, { 1032, 610, 5 }, Color.terminal_text_body(255, true))
create_text(scenegraph, widgets, "mp_page_label", "panel", "", UIFontSettings.header_5, { 200, 48 }, { 265, 815, 5 }, Color.terminal_text_body(255, true))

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
	self.tier = math.max(0, math.min(3, math.floor(tonumber(mod:get("difficulty_tier")) or 1)))
	local director = mod._director
	local multiplayer_mission = false
	self.mode = mod._menu_mode == "campaign" and "campaign" or "custom"
	self.mp_private = mod._menu_mp_private == true
	self.mp_rooms = {}
	self.mp_list_status = "loading"
	self.mp_filter = ""
	self.mp_sort_by = "name"
	self.mp_page = 1
	self.custom_game_mode = (mod._menu_custom_game_mode == "chaos_wastes_outside"
		or mod._menu_mode == "chaos_wastes_outside") and "chaos_wastes_outside" or "mission"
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
	if by_name and by_name.mp_room_input then by_name.mp_room_input.content.input_text = mod._menu_mp_room_name or "" end
	if by_name and by_name.mp_private_button then by_name.mp_private_button.content.hotspot.pressed_callback = callback(self, "cb_mp_private") end
	if by_name and by_name.mp_host_button then by_name.mp_host_button.content.hotspot.pressed_callback = callback(self, "cb_mp_host") end
	if by_name and by_name.mp_sort_button then by_name.mp_sort_button.content.hotspot.pressed_callback = callback(self, "cb_mp_sort") end
	if by_name and by_name.mp_page_prev then by_name.mp_page_prev.content.hotspot.pressed_callback = callback(self, "cb_mp_page", -1) end
	if by_name and by_name.mp_page_next then by_name.mp_page_next.content.hotspot.pressed_callback = callback(self, "cb_mp_page", 1) end
	if by_name and by_name.mp_join_button then by_name.mp_join_button.content.hotspot.pressed_callback = callback(self, "cb_mp_join") end
	for index = 1, 5 do
		local widget = by_name and by_name["mp_room_" .. index]
		if widget then widget.content.hotspot.pressed_callback = callback(self, "cb_mp_select_room", index) end
	end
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
	mod._multiplayer_menu_text_input_focus = nil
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
	local network_role = nil
	local realms = mod._realms_integration
	if realms then network_role = realms.role() end
	if network_role == "client" then network_role = "guest" end
	local campaign_mode = self.mode == "campaign"
	local custom_mode = self.mode == "custom"
	local multiplayer_mode = false
	local director = mod._director
	local multiplayer_mission = director and type(director.is_mission_active) == "function"
		and director.is_mission_active()
		and type(mod._is_multiplayer_session_active) == "function"
		and mod._is_multiplayer_session_active()
	local cwo_mode = custom_mode and self.custom_game_mode == "chaos_wastes_outside"
	local selected_campaign_node = Campaign.node(self.campaign_node_id)
	local selected_operation = self.operations[self.operation_index]
	local title = widgets_by_name.title
	if title then title.content.text = mod:localize(campaign_mode and "menu_campaign_title"
		or multiplayer_mode and "menu_multiplayer" or "menu_title") end
	if widgets_by_name.status_text then widgets_by_name.status_text.content.text = custom_mode
		and (network_role == "guest" and mod:localize("mp_host_only_start") or self.status_text) or "" end
	local progress = Campaign.progress()
	local completed = Campaign.completed_count(progress)
	if widgets_by_name.campaign_status then
		local campaign_status = mod:localize("campaign_progress_label") .. " " .. tostring(completed) .. " / " .. tostring(#Campaign.nodes())
		campaign_status = campaign_status .. "\n" .. mod:localize("campaign_multiplayer_no_progress")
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
	local disabled = multiplayer_mode or multiplayer_mission or network_role == "guest"
		or cwo_mode and (type(mode_launcher) ~= "function" or not self.cwo_time_of_day)
		or campaign_mode and (not node_mission and type(external_launcher) ~= "function" or not unlocked
		or (selected_campaign_node.special_condition or selected_campaign_node.special_condition_label) and not campaign_condition_id)
		or custom_mode and not cwo_mode and not selected_operation
	if widgets_by_name.start_button then widgets_by_name.start_button.content.hotspot.disabled = disabled end
	local function visible(id, value)
		local widget = widgets_by_name[id]
		if widget then widget.visible = value end
	end
	for _, id in ipairs({ "game_mode_dropdown", "game_mode_label", "condition_dropdown", "condition_label", "difficulty_dropdown", "difficulty_label", "expedition_dropdown", "expedition_label" }) do
		visible(id, custom_mode)
	end
	visible("condition_dropdown", custom_mode and not cwo_mode)
	visible("condition_label", custom_mode and not cwo_mode)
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
	visible("operation_dropdown", custom_mode)
	visible("operation_label", custom_mode)
	visible("status_text", custom_mode)
	visible("start_button", not multiplayer_mode)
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
		widgets_by_name.mode_custom_button.content.hotspot.is_selected = custom_mode
	end
	if widgets_by_name.mode_campaign_button then
		widgets_by_name.mode_campaign_button.content.original_text = mod:localize("menu_campaign")
		widgets_by_name.mode_campaign_button.content.hotspot.is_selected = campaign_mode
	end
	if widgets_by_name.mode_multiplayer_button then widgets_by_name.mode_multiplayer_button.visible = false end
	for _, id in ipairs({ "mode_custom_button", "mode_campaign_button" }) do
		local widget = widgets_by_name[id]
		if widget and widget.content.hotspot then widget.content.hotspot.disabled = multiplayer_mission end
	end
	for _, id in ipairs({ "mp_list_panel", "mp_host_panel", "mp_list_title", "mp_host_title",
		"mp_room_input", "mp_private_button", "mp_host_button",
		"mp_filter_input", "mp_sort_button", "mp_auto_refresh",
		"mp_page_prev", "mp_page_next", "mp_join_button",
		"mp_room_label", "mp_filter_label",
		"mp_status", "mp_host_status", "mp_page_label" }) do
		visible(id, false)
	end
	if multiplayer_mode then self:_refresh_mp_view() else
		for index = 1, 5 do visible("mp_room_" .. index, false) end
	end
end

function View:_refresh_mp_view()
	if not MULTIPLAYER_ENABLED then return end
	local by_name = self._widgets_by_name
	if not by_name or self.mode ~= "multiplayer" then return end
	local query = by_name.mp_filter_input and by_name.mp_filter_input.content.input_text or ""
	local rooms = MultiplayerRooms.select_all(self.mp_rooms, { query = query }, self.mp_sort_by)
	local page_count = math.max(1, math.ceil(#rooms / 5))
	self.mp_page = math.max(1, math.min(page_count, self.mp_page or 1))
	self.mp_visible_rooms = {}
	for index = 1, 5 do
		local room = rooms[(self.mp_page - 1) * 5 + index]
		local widget = by_name["mp_room_" .. index]
		self.mp_visible_rooms[index] = room
		if widget then
			widget.visible = room ~= nil
			if room then
				local can_join, reason = MultiplayerRooms.join_allowed(room, MultiplayerRooms.local_versions(mod), false)
				local room_title = tostring(room.name or "?")
				local room_status
				if room.phase == "lobby" then
					room_status = mod:localize("mp_waiting")
				else
					local chaos_wastes = room.mode == "chaos_wastes_outside" or room.mission_id == "exp_wastes"
					local mode = chaos_wastes and mod:localize("mp_mode_chaos_wastes")
						or mod:localize("mp_mode_solo_warrior")
					local mission = room.mission_id == "exp_wastes" and mod:localize("mp_expedition") or nil
					if not mission then
						for _, operation in ipairs(self.operations or {}) do
							if operation.id == room.mission_id then mission = operation.label; break end
						end
					end
					mission = mission or tostring(room.mission_id or "?"):gsub("_", " ")
					local tier = tonumber(room.difficulty)
					local tier_text = ({ [0] = "Baby", [1] = "I", [2] = "II", [3] = "III" })[tier] or "?"
					local difficulty = mod:localize("mp_difficulty", tier_text)
					room_status = chaos_wastes and string.format("%s · %s", mode, difficulty)
						or string.format("%s · %s · %s", mode, mission, difficulty)
				end
				local player_count = string.format("%s/4", tostring(room.players or "?"))
				if not can_join then room_status = room_status .. " · " .. mod:localize(reason) end
				widget.content.room_title = room_title
				widget.content.room_details = room_status
				widget.content.room_players = player_count
				widget.style.room_lock.visible = room.private == true
				widget.style.room_title.offset[1] = room.private == true and 52 or 20
				widget.style.room_title.size[1] = room.private == true and 670 or 720
				local selected = room.id == self.mp_selected_id
				widget.content.hotspot.is_selected = selected
				widget.style.room_background.color = selected and { 230, 42, 48, 37 } or { 205, 16, 18, 19 }
				widget.style.room_frame.color = selected and Color.terminal_text_header(255, true)
					or Color.terminal_text_header(115, true)
			end
		end
	end
	local selected
	for _, room in ipairs(rooms) do
		if room.id == self.mp_selected_id then selected = room; break end
	end
	local can_join, reason = MultiplayerRooms.join_allowed(selected, MultiplayerRooms.local_versions(mod), false)
	local controller = mod._multiplayer_session_controller
	local paths_ready = multiplayer_ready_for_test(controller)
	local session_busy = multiplayer_session_busy(controller)
	self._mp_controls_busy = session_busy
	local transport_ready = paths_ready and type(controller.join_room) == "function"
	local host_ready = paths_ready and type(controller.start_host) == "function"
	if by_name.mp_join_button then
		by_name.mp_join_button.content.hotspot.disabled = session_busy or not selected or not can_join or not transport_ready
	end
	if by_name.mp_host_button then
		by_name.mp_host_button.content.hotspot.disabled = session_busy or not host_ready
	end
	if by_name.mp_room_input and by_name.mp_room_input.content.hotspot then
		by_name.mp_room_input.content.hotspot.disabled = session_busy
	end
	if by_name.mp_private_button then by_name.mp_private_button.content.hotspot.disabled = session_busy end
	if by_name.mp_private_button then
		by_name.mp_private_button.content.original_text = mod:localize(self.mp_private and "mp_private" or "mp_public")
	end
	if by_name.mp_sort_button then
		by_name.mp_sort_button.content.original_text = mod:localize("mp_sort_" .. (self.mp_sort_by or "name"))
	end
	if by_name.mp_page_prev then by_name.mp_page_prev.content.hotspot.disabled = self.mp_page <= 1 end
	if by_name.mp_page_next then by_name.mp_page_next.content.hotspot.disabled = self.mp_page >= page_count end
	if by_name.mp_page_label then
		by_name.mp_page_label.content.text = mod:localize("mp_page", tostring(self.mp_page), tostring(page_count))
	end
	local list_status = self.mp_list_status == "loading" and mod:localize("mp_loading")
		or self.mp_list_status == "unavailable" and mod:localize("mp_directory_unavailable")
		or self.mp_list_status == "empty" and mod:localize("mp_no_servers") or ""
	if by_name.mp_status then by_name.mp_status.content.text = list_status end
	local action_status = self.mp_action_status
		or session_busy and mod:localize("mp_session_active")
		or not transport_ready and mod:localize("mp_transport_unavailable") or ""
	if by_name.mp_host_status then by_name.mp_host_status.content.text = action_status end
end


function View:_mp_fetch_rooms(automatic)
	if not MULTIPLAYER_ENABLED then return false end
	if self.mp_list_request_pending then return false end
	self.mp_list_request = (self.mp_list_request or 0) + 1
	local request = self.mp_list_request
	self.mp_list_request_pending = true
	self.mp_list_refresh_elapsed = 0
	if not automatic then self.mp_action_status = nil end
	if not self.mp_rooms then self.mp_list_status = "loading" end
	self:_refresh_mp_view()
	local registry = mod._multiplayer_registry
	if not registry or type(registry.list) ~= "function" then
		mod:warning("Multiplayer room list unavailable: registry is not initialized")
		self.mp_list_request_pending = false
		self.mp_list_status = "unavailable"
		self:_refresh_mp_view()
		return false
	end
	local started = registry.list(function(status, rooms, directory_error)
		if self.mp_list_request ~= request then return end
		self.mp_list_request_pending = false
		if status == "unavailable" then
			mod:warning("Multiplayer room list unavailable: " .. tostring(directory_error or "directory request failed"))
		end
		self.mp_list_status = status
		self.mp_rooms = rooms or {}
		self:_refresh_mp_view()
	end)
	if not started then
		mod:warning("Multiplayer room list request could not start")
		self.mp_list_request_pending = false
		self.mp_list_status = "unavailable"
		self:_refresh_mp_view()
	end
	return started == true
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
	for tier = 0, 3 do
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
		or widget_name == "condition_dropdown" and 5 or widget_name == "expedition_dropdown" and 4
		or widget_name == "difficulty_dropdown" and 4 or 3)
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
				mod._menu_custom_game_mode = value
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
	for _, id in ipairs({ "mode_custom_button", "mode_campaign_button", "mode_multiplayer_button", "discord_button", "campaign_scroll_track", "campaign_scroll_thumb", "start_button", "close_button" }) do
		local widget = self._widgets_by_name and self._widgets_by_name[id]
		if widget and widget.content.hotspot then
			widget.content.hotspot.disabled = selected_widget ~= nil or id == "start_button" and #self.operations == 0
		end
	end
end

function View:_set_mode(mode)
	if mode == "multiplayer" or not MULTIPLAYER_ENABLED and mode ~= "campaign" and mode ~= "custom" then return end
	if self._selected_setting then self:_set_dropdown_focus(nil) end
	self.mode = mode
	mod._menu_mode = mode
	self.status_text = ""
	if mode == "campaign" then
		self.campaign_scroll_x = math.max(0, math.min(CAMPAIGN_SCROLL_MAX, self.campaign_scroll_x or 0))
	elseif mode == "custom" then
		self.custom_game_mode = self.custom_game_mode or "mission"
		self:_setup_dropdown("game_mode_dropdown", self:_game_mode_dropdown_options())
		self:_setup_dropdown("operation_dropdown", self:_operation_dropdown_options())
	elseif mode == "multiplayer" then
		self.mp_page = 1
		self:_mp_fetch_rooms()
	end
	self:_refresh_selection()
end

function View:cb_custom_mode()
	if self._ui_time and self._ui_time < (self._suppress_button_actions_until or 0) then return end
	local director = mod._director
	if director and type(director.is_mission_active) == "function" and director.is_mission_active()
		and mod._is_multiplayer_session_active() then return end
	self:_set_mode("custom")
end

function View:cb_campaign_mode()
	if self._ui_time and self._ui_time < (self._suppress_button_actions_until or 0) then return end
	local director = mod._director
	if director and type(director.is_mission_active) == "function" and director.is_mission_active()
		and mod._is_multiplayer_session_active() then return end
	self:_set_mode("campaign")
end

function View:cb_multiplayer_mode()
	return
end

function View:cb_mp_private()
	if not MULTIPLAYER_ENABLED then return end
	self.mp_private = not self.mp_private
	mod._menu_mp_private = self.mp_private
	self:_refresh_mp_view()
end

function View:cb_mp_sort()
	if not MULTIPLAYER_ENABLED then return end
	local order = { "name", "players", "phase", "difficulty" }
	local index = 1
	for i, key in ipairs(order) do if key == self.mp_sort_by then index = i; break end end
	self.mp_sort_by = order[index % #order + 1]
	self.mp_page = 1
	self:_refresh_mp_view()
end

function View:cb_mp_page(delta)
	if not MULTIPLAYER_ENABLED then return end
	self.mp_page = (self.mp_page or 1) + delta
	self:_refresh_mp_view()
end

function View:cb_mp_select_room(index)
	if not MULTIPLAYER_ENABLED then return end
	local room = self.mp_visible_rooms and self.mp_visible_rooms[index]
	if not room then return end
	self.mp_selected_id = room.id
	self.mp_action_status = nil
	self:_refresh_mp_view()
end

function View:cb_mp_host()
	if not MULTIPLAYER_ENABLED then return end
	local controller = mod._multiplayer_session_controller
	if multiplayer_session_busy(controller) then
		self.mp_action_status = mod:localize("mp_session_active")
		self:_refresh_mp_view()
		return
	end
	if not multiplayer_ready_for_test(controller) or type(controller.start_host) ~= "function" then
		self.mp_action_status = mod:localize("mp_host_boot_not_ready")
		self:_refresh_mp_view()
		return
	end
	local by_name = self._widgets_by_name
	local name = by_name.mp_room_input.content.input_text or ""
	name = name:match("^%s*(.-)%s*$")
	if name == "" then name = "Solo Warrior" end
	mod._menu_mp_room_name = name
	local operation = self.operations[self.operation_index]
	mod._menu_mission_id = operation and operation.id
	mod._menu_cwo_time_of_day = self.cwo_time_of_day
	mod._menu_custom_game_mode = self.custom_game_mode
	local room_mode = self.custom_game_mode == "chaos_wastes_outside"
		and "chaos_wastes_outside" or "solo_warrior"
	local ok, reason = controller.start_host({ name = name,
		private = self.mp_private, mode = room_mode,
		mission_id = operation and operation.id, difficulty = self.tier })
	if not ok then
		self.mp_action_status = tostring(reason or mod:localize("mp_transport_unavailable"))
		self:_refresh_mp_view()
	end
end

function View:cb_mp_join()
	if not MULTIPLAYER_ENABLED then return end
	local controller = mod._multiplayer_session_controller
	if multiplayer_session_busy(controller) then
		self.mp_action_status = mod:localize("mp_session_active")
		self:_refresh_mp_view()
		return
	end
	if not multiplayer_ready_for_test(controller) or type(controller.join_room) ~= "function" then
		self.mp_action_status = mod:localize("mp_transport_unavailable")
		self:_refresh_mp_view()
		return
	end
	for _, room in ipairs(self.mp_rooms or {}) do
		if room.id == self.mp_selected_id then
			local allowed, reason = MultiplayerRooms.join_allowed(room, MultiplayerRooms.local_versions(mod), false)
			if not allowed then
				self.mp_action_status = mod:localize(reason)
				self:_refresh_mp_view()
				return
			end
			local ok, error_message = controller.join_room(room)
			if not ok then
				self.mp_action_status = tostring(error_message or mod:localize("mp_transport_unavailable"))
				self:_refresh_mp_view()
			end
			return
		end
	end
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
	if self.mode == "multiplayer" and self._widgets_by_name then
		if not self.mp_list_request_pending then
			self.mp_list_refresh_elapsed = (self.mp_list_refresh_elapsed or 0) + math.max(0, tonumber(dt) or 0)
			if self.mp_list_refresh_elapsed >= MP_ROOM_REFRESH_INTERVAL then
				self:_mp_fetch_rooms(true)
			end
		end
		local session_busy = multiplayer_session_busy(mod._multiplayer_session_controller)
		if self._mp_controls_busy ~= session_busy then
			self.mp_action_status = nil
			self:_refresh_mp_view()
		end
		local filter = self._widgets_by_name.mp_filter_input
		local query = filter and filter.content.input_text or ""
		if query ~= self.mp_filter then
			self.mp_filter = query
			self.mp_page = 1
			self:_refresh_mp_view()
		end
	end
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
					or (id == "operation_dropdown" or id == "expedition_dropdown" or id == "difficulty_dropdown") and 4 or 3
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
	local director = mod._director
	if director and type(director.is_mission_active) == "function" and director.is_mission_active()
		and type(mod._is_multiplayer_session_active) == "function" and mod._is_multiplayer_session_active() then
		mod:echo(mod:localize("menu_cannot_start"))
		return
	end
	local controller = mod._multiplayer_session_controller
	local network_role = controller and type(controller.role) == "function" and controller.role() or nil
	if network_role then
		if network_role ~= "host" then
			self.status_text = mod:localize("mp_host_only_start")
			self:_refresh_selection()
			return
		end
		if self.mode ~= "custom" then
			self.status_text = mod:localize("mp_custom_only")
			self:_refresh_selection()
			return
		end
		if type(controller.launch_custom_mission) ~= "function" then
			self.status_text = mod:localize("mp_transport_unavailable")
			self:_refresh_selection()
			return
		end
		local operation = self.operations[self.operation_index]
		local ok, reason = controller.launch_custom_mission({
			mode = self.custom_game_mode == "chaos_wastes_outside"
				and "chaos_wastes_outside" or "solo_warrior",
			mission_id = self.custom_game_mode == "chaos_wastes_outside" and "exp_wastes"
				or operation and operation.id,
			difficulty = self.tier,
			condition_id = self.condition_id,
			expedition_event_id = self.expedition_event_id,
			time_of_day = self.cwo_time_of_day,
		})
		if ok then Managers.ui:close_view(VIEW_NAME)
		else
			self.status_text = tostring(reason or mod:localize("mp_transport_unavailable"))
			self:_refresh_selection()
		end
		return
	end
	local realms = mod._realms_integration
	if realms then
		local realms_role = realms.role()
		if realms_role == "client" then
			self.status_text = mod:localize("mp_host_only_start")
			self:_refresh_selection()
			return
		end
	end
	if not can_launch_or_queue_realms_transition() then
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
			if can_launch_or_queue_realms_transition() then launcher(self.cwo_time_of_day, self.expedition_event_id) end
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
				if can_launch_or_queue_realms_transition() then external_launcher(node, self) end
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
		if can_launch_or_queue_realms_transition() then
			mod._solo_warrior_launch_pending = true
			local realms = mod._realms_integration
			if realms and type(realms.can_queue_mission_transition) == "function"
				and realms.can_queue_mission_transition() then
				local ok_context, mission_context = pcall(SoloPlay.gen_normal_mission_context)
				if not ok_context or type(mission_context) ~= "table" then
					mod._solo_warrior_launch_pending = nil
					mod._solo_warrior_campaign_launch_pending = nil
					mod._solo_warrior_campaign_launch_node_id = nil
					mod:echo("Could not prepare this mission for the active Realms session")
					return
				end
				local queued, reason = realms.queue_mission_transition(mission_context, {
					mode = "solo_warrior",
					mission_id = mission_id,
					difficulty = tier,
					condition_id = selected_circumstance,
					expedition_event_id = expedition_event_id or "none",
					campaign_node_id = self.mode == "campaign" and self.campaign_node_id or nil,
				})
				if not queued then mod:echo(tostring(reason or mod:localize("menu_cannot_start"))) end
				return
			end
			if realms and type(realms.set_host_run_context) == "function" then
				realms.set_host_run_context({
					mode = "solo_warrior",
					mission_id = mission_id,
					difficulty = tier,
					condition_id = selected_circumstance,
					expedition_event_id = expedition_event_id or "none",
				})
			end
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
