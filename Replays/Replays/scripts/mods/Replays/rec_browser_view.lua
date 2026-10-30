local mod = get_mod("Replays")

require("scripts/ui/views/base_view")

local UIWidget = require("scripts/managers/ui/ui_widget")
local UIWorldSpawner = require("scripts/managers/ui/ui_world_spawner")
local UIWorkspaceSettings = require("scripts/settings/ui/ui_workspace_settings")
local ViewElementGrid = require("scripts/ui/view_elements/view_element_grid/view_element_grid")
local ViewElementInputLegend = require("scripts/ui/view_elements/view_element_input_legend/view_element_input_legend")
local ColorUtilities = require("scripts/utilities/ui/colors")
local UIRenderer = require("scripts/managers/ui/ui_renderer")

local LEVEL = "content/levels/ui/mission_board_player_journey/mission_board_player_journey"
local SHADING = "content/shading_environments/ui/mission_board"
local MAP_MATERIAL = "content/ui/materials/mission_board/texture_with_grid_effect"

local function fitted_font_size(ui_renderer, text, font_type, font_size, width)
	if not ui_renderer or type(text) ~= "string" or text == "" then
		return font_size
	end

	local plain = string.gsub(text, "{#[^}]*}", "")

	return mod.rec.browser.fit_font_size(function(size)
		return UIRenderer.text_size(ui_renderer, plain, font_type, size)
	end, font_size, width)
end

local function copy(c)
	return { c[1], c[2], c[3], c[4] }
end

local function hotspot_progress(hotspot)
	return math.max(math.max(hotspot.anim_focus_progress or 0, hotspot.anim_select_progress or 0), math.max(hotspot.anim_hover_progress or 0, hotspot.anim_input_progress or 0))
end

local function color_change(content, style)
	local hotspot = content.hotspot
	local hover = hotspot_progress(hotspot)
	local select = hotspot.anim_select_progress or 0
	local target = style.color

	ColorUtilities.color_lerp(style.default_color, style.hover_color, hover, target)

	if select > 0 and style.selected_color then
		ColorUtilities.color_lerp(target, style.selected_color, select, target)
	end
end

local function text_change(content, style)
	ColorUtilities.color_lerp(style.default_color, style.hover_color, hotspot_progress(content.hotspot), style.text_color)
end

local function card_text(id, x, y, w, h, size, default_color, hover_color, extra)
	local style = {
		font_size = size,
		font_type = "proxima_nova_bold",
		horizontal_alignment = "left",
		vertical_alignment = "top",
		text_horizontal_alignment = "left",
		text_vertical_alignment = "top",
		text_color = copy(default_color),
		default_color = copy(default_color),
		hover_color = copy(hover_color),
		size = { w, h },
		offset = { x, y, 6 },
	}

	for k, v in pairs(extra or {}) do
		style[k] = v
	end

	return {
		pass_type = "text",
		style_id = id,
		value_id = id,
		value = "",
		style = style,
		change_function = text_change,
	}
end

local function build_card_passes(L)
	local C = L.card
	local h = C.height

	return {
		{
			content_id = "hotspot",
			pass_type = "hotspot",
			content = {},
		},
		{
			pass_type = "rect",
			style = {
				color = copy(C.background),
				offset = { 0, 0, 0 },
			},
		},
		{
			pass_type = "texture",
			value = "content/ui/materials/frames/frame_tile_2px",
			style = {
				scale_to_material = true,
				vertical_alignment = "center",
				offset = { 0, 0, 2 },
				color = copy(C.frame),
				default_color = copy(C.frame),
				hover_color = copy(C.frame_hover),
				selected_color = copy(C.frame_selected),
			},
			change_function = color_change,
		},
		{
			pass_type = "texture",
			value = "content/ui/materials/frames/frame_corner_2px",
			style = {
				scale_to_material = true,
				vertical_alignment = "center",
				offset = { 0, 0, 3 },
				color = copy(C.corner),
				default_color = copy(C.corner),
				hover_color = copy(C.corner_hover),
				selected_color = copy(C.corner_selected),
			},
			change_function = color_change,
		},
		{
			pass_type = "texture",
			value = "content/ui/materials/masks/gradient_horizontal_sides_dynamic_02",
			style = {
				scale_to_material = true,
				vertical_alignment = "center",
				offset = { 0, 0, 3 },
				color = copy(C.corner),
				default_color = copy(C.corner),
				hover_color = copy(C.corner_hover),
				selected_color = copy(C.corner_selected),
			},
			change_function = color_change,
		},
		{
			pass_type = "texture",
			style_id = "map",
			value = MAP_MATERIAL,
			style = {
				vertical_alignment = "center",
				size = { C.map_w, C.map_h },
				offset = { C.map_x, 0, 5 },
				material_values = {
					texture_map = "content/ui/textures/missions/quickplay",
				},
			},
			visibility_function = function(content)
				return content.has_map
			end,
		},
		{
			pass_type = "texture",
			style_id = "modifier_icon",
			value_id = "modifier_icon",
			value = "content/ui/materials/mission_board/circumstances/special_waves_02",
			style = {
				vertical_alignment = "top",
				size = { C.modifier_icon_size, C.modifier_icon_size },
				offset = { C.modifier_icon_x, C.modifier_icon_y, 8 },
				color = { 255, 255, 255, 255 },
				material_values = {
					gradient_map = C.modifier_icon_gradient,
				},
			},
			visibility_function = function(content)
				return content.has_modifier_icon
			end,
		},
		{
			pass_type = "texture",
			style_id = "havoc_icon",
			value = C.havoc_icon,
			style = {
				vertical_alignment = "top",
				size = { C.modifier_icon_size, C.modifier_icon_size },
				offset = { C.modifier_icon_x, C.modifier_icon_y, 8 },
				color = copy(C.havoc_icon_color),
			},
			visibility_function = function(content)
				return content.is_havoc
			end,
		},
		{
			pass_type = "texture",
			style_id = "type_icon",
			value_id = "type_icon",
			value = "content/ui/materials/icons/mission_types_pj/mission_type_undefined",
			style = {
				vertical_alignment = "top",
				size = { C.type_icon_size, C.type_icon_size },
				offset = { C.type_icon_x, C.type_icon_y, 7 },
				color = copy(C.type_icon_color),
			},
			visibility_function = function(content)
				return content.has_type_icon
			end,
		},
		card_text("title", C.text_x, C.title_y, C.text_w, C.title_size + 8, C.title_size, C.title_color, C.title_hover),
		card_text("subtitle", C.text_x, C.subtitle_y, C.text_w, C.subtitle_size + 8, C.subtitle_size, C.text_color, C.text_hover),
		card_text("info", C.text_x, C.info_y, C.text_w, C.info_size + 8, C.info_size, C.text_color, C.text_hover),
		card_text("players", C.players_x, 0, C.players_w, h, C.players_size, C.text_color, C.text_hover, {
			vertical_alignment = "center",
			text_vertical_alignment = "center",
			line_spacing = 1.05,
		}),
		{
			pass_type = "texture",
			style_id = "class_icon",
			value_id = "class_icon",
			value = "content/ui/materials/icons/classes/veteran",
			style = {
				horizontal_alignment = "right",
				vertical_alignment = "center",
				scale_to_material = true,
				size = { C.class_icon_size, C.class_icon_size },
				offset = { -C.class_icon_right, 0, 4 },
				color = copy(C.class_icon_color),
				default_color = copy(C.class_icon_color),
				hover_color = copy(C.class_icon_hover),
			},
			change_function = color_change,
			visibility_function = function(content)
				return content.has_class_icon
			end,
		},
		{
			content_id = "play_hotspot",
			pass_type = "hotspot",
			style = {
				horizontal_alignment = "right",
				vertical_alignment = "center",
				size = { C.play_size, C.play_size },
				offset = { -C.play_right, 0, 8 },
			},
			content = {},
		},
		{
			pass_type = "rect",
			style_id = "play_background",
			style = {
				horizontal_alignment = "right",
				vertical_alignment = "center",
				size = { C.play_size, C.play_size },
				offset = { -C.play_right, 0, 8 },
				color = copy(C.play_background),
				default_color = copy(C.play_background),
				hover_color = copy(C.play_hover),
			},
			change_function = function(content, style)
				ColorUtilities.color_lerp(style.default_color, style.hover_color, content.play_hotspot.anim_hover_progress or 0, style.color)
			end,
		},
		{
			pass_type = "texture",
			value = "content/ui/materials/frames/frame_tile_2px",
			style = {
				horizontal_alignment = "right",
				vertical_alignment = "center",
				size = { C.play_size, C.play_size },
				offset = { -C.play_right, 0, 9 },
				color = copy(C.frame),
			},
		},
		{
			pass_type = "rotated_texture",
			value = C.play_icon,
			style = {
				horizontal_alignment = "right",
				vertical_alignment = "center",
				size = { C.play_icon_size, C.play_icon_size },
				offset = { -C.play_right - (C.play_size - C.play_icon_size) / 2, 0, 10 },
				angle = math.rad(C.play_icon_angle),
				pivot = { C.play_icon_size / 2, C.play_icon_size / 2 },
				color = copy(C.play_icon_color),
			},
		},
	}
end

local function build_blueprints(L)
	local width = L.list.w

	return {
		spacing = {
			size = { width, 10 },
		},
		replay = {
			size = { width, L.card.height },
			pass_template = build_card_passes(L),
			init = function(parent, widget, element, callback_name, secondary_callback_name, ui_renderer, double_click_callback_name)
				local content = widget.content
				local style = widget.style
				local card = element.card

				content.element = element
				content.hotspot.pressed_callback = callback(parent, callback_name, widget, element)

				if double_click_callback_name then
					content.hotspot.double_click_callback = callback(parent, double_click_callback_name, widget, element)
				end

				content.play_hotspot.pressed_callback = element.play_callback
				content.title = card.title
				style.title.font_size = fitted_font_size(ui_renderer, card.title, style.title.font_type, L.card.title_size, L.card.text_w)
				style.subtitle.font_size = fitted_font_size(ui_renderer, card.subtitle, style.subtitle.font_type, L.card.subtitle_size, L.card.text_w)
				content.subtitle = card.subtitle
				content.info = card.info_line
				content.players = card.players_text
				content.has_map = card.map_small ~= nil
				content.has_type_icon = card.type_icon ~= nil
				content.has_class_icon = card.class_icon ~= nil
				content.is_havoc = card.is_havoc == true
				content.has_modifier_icon = card.modifier_icon ~= nil

				if card.modifier_icon then
					content.modifier_icon = card.modifier_icon
				end

				if card.map_small then
					style.map.material_values.texture_map = card.map_small
				end

				if card.type_icon then
					content.type_icon = card.type_icon
				end

				if card.class_icon then
					content.class_icon = card.class_icon
				end
			end,
		},
	}
end

local function sidebar_text(id, x, y, w, h, size, font, color, extra)
	local style = {
		font_size = size,
		font_type = font,
		text_horizontal_alignment = "left",
		text_vertical_alignment = "top",
		text_color = copy(color),
		size = { w, h },
		offset = { x, y, 5 },
	}

	for k, v in pairs(extra or {}) do
		style[k] = v
	end

	return {
		pass_type = "text",
		style_id = id,
		value_id = id,
		value = "",
		style = style,
	}
end

local function build_definitions(L)
	local B, T, S = L.backdrop, L.title, L.sidebar
	local inner = S.w - 40

	local scenegraph_definition = {
		screen = UIWorkspaceSettings.screen,
		canvas = {
			horizontal_alignment = "center",
			parent = "screen",
			vertical_alignment = "center",
			size = { 1920, 1080 },
			position = { 0, 0, 0 },
		},
		title = {
			horizontal_alignment = "left",
			parent = "canvas",
			vertical_alignment = "top",
			size = { T.w, T.h },
			position = { T.x, T.y, 10 },
		},
		grid = {
			horizontal_alignment = "left",
			parent = "canvas",
			vertical_alignment = "top",
			size = { L.list.w, L.list.h },
			position = { L.list.x, L.list.y, 10 },
		},
		sidebar = {
			horizontal_alignment = "right",
			parent = "canvas",
			vertical_alignment = "top",
			size = { S.w, S.h },
			position = { -S.right, S.y, 10 },
		},
		play_button = {
			horizontal_alignment = "center",
			parent = "sidebar",
			vertical_alignment = "bottom",
			size = { S.play_w, S.play_h },
			position = { 0, S.play_y, 100 },
		},
	}

	local widget_definitions = {
		screen_frame = UIWidget.create_definition({
			{
				pass_type = "texture",
				value = "content/ui/materials/mission_board/mission_board_screen_frame",
				style = {
					color = { 255, 255, 255, 255 },
					offset = { 0, 0, -50 },
					scale_to_material = true,
				},
			},
			{
				pass_type = "rect",
				style = {
					color = { 145, 0, 0, 0 },
					horizontal_alignment = "right",
					offset = { 2500, 0, -1 },
					size = { 2500, 1080 },
					vertical_alignment = "center",
				},
			},
			{
				pass_type = "rect",
				style = {
					color = { 145, 0, 0, 0 },
					horizontal_alignment = "left",
					offset = { -2500, 0, -1 },
					size = { 2500, 1080 },
					vertical_alignment = "center",
				},
			},
			{
				pass_type = "texture",
				value = "content/ui/materials/mission_board/mission_board_screen_frame_top",
				style = {
					color = { 255, 255, 255, 255 },
					horizontal_alignment = "center",
					offset = { 0, -2500, -1 },
					size = { 1920, 2500 },
					vertical_alignment = "top",
				},
			},
			{
				pass_type = "texture",
				value = "content/ui/materials/mission_board/mission_board_screen_frame_bottom",
				style = {
					color = { 255, 255, 255, 255 },
					horizontal_alignment = "center",
					offset = { 0, 2500, -1 },
					size = { 1920, 2500 },
					vertical_alignment = "bottom",
				},
			},
			{
				pass_type = "rect",
				style = {
					color = copy(B.color),
					size = { B.w, B.h },
					offset = { B.x, B.y, -2 },
				},
			},
		}, "canvas"),
		title = UIWidget.create_definition({
			{
				pass_type = "text",
				value_id = "text",
				value = T.text,
				style = {
					font_size = T.font_size,
					font_type = "mono_tide_medium",
					text_horizontal_alignment = "left",
					text_vertical_alignment = "center",
					text_color = copy(T.color),
					offset = { 0, 0, 1 },
				},
			},
			{
				pass_type = "text",
				value_id = "count",
				value = "",
				style = {
					font_size = T.count_font_size,
					font_type = "mono_tide_medium",
					text_horizontal_alignment = "right",
					text_vertical_alignment = "center",
					text_color = copy(T.count_color),
					offset = { 0, 0, 1 },
				},
			},
		}, "title"),
		sidebar = UIWidget.create_definition({
			{
				pass_type = "rect",
				style = {
					color = copy(S.background),
					offset = { 0, 0, 0 },
				},
			},
			{
				pass_type = "texture",
				value = "content/ui/materials/frames/frame_tile_2px",
				style = {
					scale_to_material = true,
					offset = { 0, 0, 2 },
					color = copy(L.card.frame),
				},
			},
			{
				pass_type = "texture",
				value = "content/ui/materials/frames/frame_corner_2px",
				style = {
					scale_to_material = true,
					offset = { 0, 0, 3 },
					color = copy(L.card.corner),
				},
			},
			{
				pass_type = "texture",
				style_id = "map",
				value = MAP_MATERIAL,
				style = {
					horizontal_alignment = "center",
					size = { S.w - 20, S.map_h },
					offset = { 0, 10, 4 },
					material_values = {
						texture_map = "content/ui/textures/missions/quickplay",
					},
				},
				visibility_function = function(content)
					return content.has_map
				end,
			},
			sidebar_text("title", 20, S.title_y, inner, S.title_size + 8, S.title_size, "mono_tide_medium", S.header_color),
			sidebar_text("zone", 20, S.zone_y, inner, S.zone_size * 2 + 8, S.zone_size, "mono_tide_medium", S.text_color),
			sidebar_text("details", 20, S.details_y, inner, S.squad_y - S.details_y - 10, S.details_size, "proxima_nova_bold", S.text_color, {
				line_spacing = 1.15,
			}),
			sidebar_text("squad_header", 20, S.squad_y, inner, 24, 18, "mono_tide_medium", S.header_color),
			sidebar_text("squad", 20, S.squad_y + 28, inner, S.h - S.squad_y - 36, S.squad_size, "proxima_nova_bold", S.text_color, {
				line_spacing = 1.2,
			}),
		}, "sidebar"),
		play_button = UIWidget.create_definition({
			{
				pass_type = "hotspot",
				style_id = "hotspot",
				content_id = "hotspot",
				style = {
					horizontal_alignment = "center",
					vertical_alignment = "center",
					size = { 268, 40 },
					offset = { 0, 0, 2 },
					on_hover_sound = "wwise/events/ui/play_ui_mouseover",
					on_pressed_sound = "wwise/events/ui/play_ui_click",
				},
				content = {},
			},
			{
				pass_type = "texture",
				value = "content/ui/materials/buttons/mb_play_button",
				style = {
					scale_to_material = true,
					offset = { 0, 0, 3 },
					color = { 255, 255, 255, 255 },
				},
				visibility_function = function(content)
					return not content.hotspot.disabled
				end,
			},
			{
				pass_type = "texture",
				value = "content/ui/materials/buttons/mb_play_button_selected",
				style = {
					horizontal_alignment = "center",
					vertical_alignment = "center",
					scale_to_material = true,
					offset = { 0, 1, 4 },
					color = { 0, 255, 255, 255 },
				},
				change_function = function(content, style)
					style.color[1] = 255 * math.max(content.hotspot.anim_hover_progress or 0, content.hotspot.anim_focus_progress or 0)
				end,
				visibility_function = function(content)
					return not content.hotspot.disabled
				end,
			},
			{
				pass_type = "texture",
				value = "content/ui/materials/buttons/mb_play_button_disabled",
				style = {
					scale_to_material = true,
					offset = { 0, 0, 3 },
					color = { 255, 255, 255, 255 },
				},
				visibility_function = function(content)
					return content.hotspot.disabled
				end,
			},
			{
				pass_type = "text",
				value_id = "text",
				style_id = "text",
				value = "",
				style = {
					font_size = 28,
					font_type = "mono_tide_medium",
					horizontal_alignment = "center",
					vertical_alignment = "center",
					text_horizontal_alignment = "center",
					text_vertical_alignment = "center",
					drop_shadow = true,
					text_color = { 255, 144, 238, 144 },
					offset = { 0, 0, 5 },
				},
				change_function = function(content, style)
					local c = style.text_color

					if content.hotspot.disabled then
						c[2], c[3], c[4] = 60, 60, 60
					else
						c[2], c[3], c[4] = 144, 238, 144
					end
				end,
			},
		}, "play_button"),
	}

	return {
		scenegraph_definition = scenegraph_definition,
		widget_definitions = widget_definitions,
		blueprints = build_blueprints(L),
		legend_inputs = {
			{
				display_name = "loc_settings_menu_close_menu",
				input_action = "back",
				on_pressed_callback = "_on_back_pressed",
				alignment = "left_alignment",
			},
			{
				display_name = "replays_browser_delete",
				input_action = "hotkey_item_discard_pressed",
				on_pressed_callback = "_cb_delete_pressed",
				alignment = "right_alignment",
				visibility_function = function(parent)
					return parent:_can_delete()
				end,
			},
			{
				display_name = "replays_browser_pin",
				input_action = "hotkey_item_favorite",
				on_pressed_callback = "_cb_pin_pressed",
				alignment = "right_alignment",
				visibility_function = function(parent, id)
					if not parent:_can_pin() then
						return false
					end

					local name = parent:_selected_pinned() and "replays_browser_unpin" or "replays_browser_pin"

					parent._input_legend_element:set_display_name(id, name)

					return true
				end,
			},
		},
	}
end

local PIN_GLYPH = "\238\129\134"
local PIN_COLOR = Color.terminal_text_header(255, true)

local ReplaysBrowserView = class("ReplaysBrowserView", "BaseView")

ReplaysBrowserView.init = function(self, settings, context)
	self._selected_file = nil
	self._grid = nil
	self._rebuild_wait = 0
	self._cards = {}

	local browser = mod.rec.browser

	browser.poll_layout(0)

	self._layout_version = browser.layout_state.version

	ReplaysBrowserView.super.init(self, build_definitions(browser.layout()), settings, context)

	self._pass_draw = false
end

ReplaysBrowserView.browser = function(self)
	return mod.rec.browser
end

ReplaysBrowserView.on_enter = function(self)
	ReplaysBrowserView.super.on_enter(self)

	self:_register_event("event_register_camera", "event_register_camera")

	self._world_spawner = UIWorldSpawner:new("replays_browser", 1, "ui", self.view_name)
	self._world_spawner:spawn_level(LEVEL)

	self:_setup_input_legend()
	self:_setup_widgets()

	local browser = self:browser()

	browser.refresh(mod.settings and mod.settings.dir)
	browser.write_catalog()

	self:_present()
end

ReplaysBrowserView.event_register_camera = function(self, camera_unit)
	self:_unregister_event("event_register_camera")

	if self._world_spawner then
		self._world_spawner:create_viewport(camera_unit, "replays_browser_viewport", "default", 1, SHADING)
		self._world_spawner:set_listener("replays_browser_viewport")
	end
end

ReplaysBrowserView._setup_input_legend = function(self)
	mod:add_global_localize_strings({
		replays_browser_delete = {
			en = mod:localize("browser_delete"),
		},
		replays_browser_pin = {
			en = mod:localize("browser_pin"),
		},
		replays_browser_unpin = {
			en = mod:localize("browser_unpin"),
		},
	})

	self._input_legend_element = self:_add_element(ViewElementInputLegend, "input_legend", 100)

	local legend_inputs = self._definitions.legend_inputs

	for i = 1, #legend_inputs do
		local legend_input = legend_inputs[i]
		local on_pressed_callback = legend_input.on_pressed_callback and callback(self, legend_input.on_pressed_callback)

		self._input_legend_element:add_entry(legend_input.display_name, legend_input.input_action, legend_input.visibility_function, on_pressed_callback, legend_input.alignment)
	end
end

ReplaysBrowserView._setup_widgets = function(self)
	local widgets = self._widgets_by_name

	widgets.sidebar.content.squad_header = mod:localize("browser_squad")
	widgets.play_button.content.text = mod:localize("browser_play")
	widgets.play_button.content.hotspot.pressed_callback = callback(self, "_cb_play_pressed")

	self:_setup_grid()
end

ReplaysBrowserView._setup_grid = function(self)
	local L = self:browser().layout()
	local size = { L.list.w, L.list.h }

	if self._grid then
		self:_remove_element("grid")

		self._grid = nil
	end

	self._grid = self:_add_element(ViewElementGrid, "grid", 20, {
		scrollbar_width = 7,
		scrollbar_horizontal_offset = 14,
		hide_background = true,
		hide_dividers = true,
		title_height = 0,
		top_padding = 0,
		use_select_on_focused = true,
		enable_gamepad_scrolling = true,
		widget_icon_load_margin = 0,
		grid_size = size,
		mask_size = { size[1] + 40, size[2] },
		grid_spacing = { 0, L.list.spacing },
	}, "grid")

	self:_update_element_position("grid", self._grid)
	self._grid:set_empty_message(mod:localize("browser_empty"))
end

ReplaysBrowserView._rebuild = function(self)
	local L = self:browser().layout()
	local definitions = build_definitions(L)

	self._definitions = definitions
	self._ui_scenegraph = self:_create_scenegraph(definitions)
	self._widgets = {}
	self._widgets_by_name = {}

	self:_create_widgets(definitions, self._widgets, self._widgets_by_name)
	self:_setup_widgets()
	self:_present()
end

ReplaysBrowserView._present = function(self)
	local browser = self:browser()
	local items = browser.state.items
	local layout = {}

	self._cards = {}
	layout[#layout + 1] = { widget_type = "spacing" }

	for i = 1, #items do
		local item = items[i]
		local card = self:_card(item)
		local file = item.file

		self._cards[file] = card
		layout[#layout + 1] = {
			widget_type = "replay",
			file = file,
			card = card,
			play_callback = callback(self, "_cb_play_file", file),
		}
	end

	layout[#layout + 1] = { widget_type = "spacing" }

	if not self._selected_file or not self._cards[self._selected_file] then
		self._selected_file = items[1] and items[1].file or nil
	end

	self._grid:present_grid_layout(layout, self._definitions.blueprints, callback(self, "_cb_entry_pressed"), nil, nil, nil, nil, callback(self, "_cb_entry_double_pressed"))

	local count = #items
	local title = self._widgets_by_name.title

	title.content.text = browser.layout().title.text
	title.content.count = tostring(count) .. " " .. mod:localize(count == 1 and "browser_count_one" or "browser_count")

	self:_update_sidebar()
end

ReplaysBrowserView._card = function(self, item)
	local browser = self:browser()
	local info = item.info
	local blank = {
		title = item.file,
		subtitle = "",
		info_line = "",
		players_text = "",
		players = {},
	}

	local pinned = browser.is_pinned(item.file)
	local pin_label = pinned and browser.colored(PIN_GLYPH .. " " .. mod:localize("browser_pinned"), PIN_COLOR) or nil

	blank.pinned = pinned
	blank.info_line = pin_label or ""

	if not info then
		blank.subtitle = mod:localize("browser_loading")

		return blank
	end

	local card = browser.describe(info)

	card.pinned = pinned
	card.info_line = table.concat({ card.date, card.duration, browser.colored(card.result_text, card.result_color) }, "   ·   ")

	if pin_label then
		card.info_line = pin_label .. "   ·   " .. card.info_line
	end

	local lines = {}

	for i = 1, #card.players do
		local p = card.players[i]

		lines[#lines + 1] = browser.colored((p.glyph or "") .. " " .. p.name, p.color)
	end

	card.players_text = table.concat(lines, "\n")

	return card
end

ReplaysBrowserView._update_sidebar = function(self)
	local widget = self._widgets_by_name.sidebar
	local content = widget.content
	local card = self._selected_file and self._cards[self._selected_file]
	local play = self._widgets_by_name.play_button

	if not card then
		content.title = ""
		content.zone = ""
		content.details = ""
		content.squad = ""
		content.has_map = false
		play.content.hotspot.disabled = true

		return
	end

	content.title = card.title or ""
	content.zone = card.zone or ""

	local S = self:browser().layout().sidebar

	widget.style.title.font_size = fitted_font_size(self._ui_renderer, content.title, widget.style.title.font_type, S.title_size, S.w - 40)

	local details = {}
	local kind = {}

	if card.type_name and card.type_name ~= "" then
		kind[#kind + 1] = card.type_name
	end

	if card.side_mission then
		kind[#kind + 1] = card.side_mission
	end

	if #kind > 0 then
		details[#details + 1] = table.concat(kind, "  ·  ")
	end

	if card.full_subtitle and card.full_subtitle ~= "" then
		details[#details + 1] = card.full_subtitle
	end

	details[#details + 1] = card.info_line or ""

	content.details = table.concat(details, "\n")
	content.squad = card.players_text or ""
	content.has_map = card.map_medium ~= nil

	if card.map_medium then
		widget.style.map.material_values.texture_map = card.map_medium
	end

	play.content.hotspot.disabled = not self:_can_play()
end

ReplaysBrowserView._can_play = function(self)
	local play = mod.rec.playback

	return self._selected_file ~= nil and play ~= nil and play.state == "idle"
end

ReplaysBrowserView._can_delete = function(self)
	return self._selected_file ~= nil and self._delete_popup_id == nil and self:_can_play()
end

ReplaysBrowserView._can_pin = function(self)
	return self._selected_file ~= nil and self._delete_popup_id == nil
end

ReplaysBrowserView._selected_pinned = function(self)
	return self._selected_file ~= nil and self:browser().is_pinned(self._selected_file)
end

ReplaysBrowserView._cb_pin_pressed = function(self)
	if not self:_can_pin() then
		return
	end

	local browser = self:browser()
	local file = self._selected_file

	if not browser.set_pinned(file, not browser.is_pinned(file)) then
		Managers.event:trigger("event_add_notification_message", "alert", {
			text = mod:localize("browser_pin_failed"),
		})

		return
	end

	self:_present()
end

ReplaysBrowserView._cb_delete_pressed = function(self)
	if not self:_can_delete() then
		return
	end

	local file = self._selected_file
	local card = self._cards[file]
	local lines = {}

	if card and card.title and card.title ~= "" then
		lines[#lines + 1] = card.title
	end

	if card and card.info_line and card.info_line ~= "" then
		lines[#lines + 1] = card.info_line
	end

	lines[#lines + 1] = file
	lines[#lines + 1] = ""
	lines[#lines + 1] = mod:localize("browser_delete_warning")

	local popup_params = {
		title_text_unlocalized = mod:localize("browser_delete_title"),
		description_text_unlocalized = table.concat(lines, "\n"),
		type = "warning",
		options = {
			{
				close_on_pressed = true,
				no_localization = true,
				template_type = "terminal_button_small",
				text = mod:localize("browser_delete_confirm"),
				callback = callback(self, "_cb_delete_confirmed", file),
			},
			{
				close_on_pressed = true,
				no_localization = true,
				hotkey = "back",
				template_type = "terminal_button_small",
				text = mod:localize("browser_delete_cancel"),
				callback = callback(self, "_cb_delete_closed"),
			},
		},
	}

	self._delete_popup_id = false

	Managers.event:trigger("event_show_ui_popup", popup_params, function(id)
		self._delete_popup_id = id
	end)
end

ReplaysBrowserView._cb_delete_closed = function(self)
	self._delete_popup_id = nil
end

ReplaysBrowserView._cb_delete_confirmed = function(self, file)
	self._delete_popup_id = nil

	local browser = self:browser()
	local items = browser.state.items
	local next_file = nil

	for i = 1, #items do
		if items[i].file == file then
			next_file = (items[i + 1] and items[i + 1].file) or (items[i - 1] and items[i - 1].file)

			break
		end
	end

	local ok = browser.delete(file)

	if not ok then
		Managers.event:trigger("event_add_notification_message", "alert", {
			text = mod:localize("browser_delete_failed"),
		})

		return
	end

	self._selected_file = next_file
	self:_present()
end

ReplaysBrowserView._cb_entry_pressed = function(self, widget, element)
	if element and element.file then
		self._selected_file = element.file

		self:_update_sidebar()
	end
end

ReplaysBrowserView._cb_entry_double_pressed = function(self, widget, element)
	if element and element.file then
		self:_cb_play_file(element.file)
	end
end

ReplaysBrowserView._cb_play_file = function(self, file)
	self._selected_file = file

	self:_cb_play_pressed()
end

ReplaysBrowserView._cb_play_pressed = function(self)
	if not self:_can_play() then
		return
	end

	local file = self._selected_file
	local dir = mod.settings and mod.settings.dir

	local fs = mod.rec.fs

	if mod.rec.playback and fs and dir then
		mod.pending_play = { path = fs.join(dir, file), file = file, frames = 0 }
	end

	Managers.ui:close_view(self.view_name)
end

ReplaysBrowserView._on_back_pressed = function(self)
	Managers.ui:close_view(self.view_name)
end

ReplaysBrowserView._update_selection = function(self)
	local grid = self._grid
	local widgets = grid and grid:widgets()

	if not widgets then
		return
	end

	for i = 1, #widgets do
		local widget = widgets[i]
		local element = widget.content.element

		if element and element.file then
			widget.content.hotspot.is_selected = element.file == self._selected_file
		end
	end
end

ReplaysBrowserView.update = function(self, dt, t, input_service)
	if self._world_spawner then
		self._world_spawner:update(dt, t)
	end

	local browser = self:browser()

	browser.poll_layout(dt)

	if browser.layout_state.version ~= self._layout_version then
		self._layout_version = browser.layout_state.version

		self:_rebuild()
	elseif browser.step() then
		self._rebuild_wait = self._rebuild_wait - dt

		if #browser.state.queue == 0 or self._rebuild_wait <= 0 then
			self._rebuild_wait = 1

			self:_present()
		end

		if #browser.state.queue == 0 then
			browser.write_catalog()
		end
	end

	self:_update_selection()

	return ReplaysBrowserView.super.update(self, dt, t, input_service)
end

ReplaysBrowserView.on_exit = function(self)
	if self._delete_popup_id then
		Managers.event:trigger("event_remove_ui_popup", self._delete_popup_id)

		self._delete_popup_id = nil
	end

	if self._world_spawner then
		self._world_spawner:release_listener()
		self._world_spawner:destroy()

		self._world_spawner = nil
	end

	ReplaysBrowserView.super.on_exit(self)
end

return ReplaysBrowserView
