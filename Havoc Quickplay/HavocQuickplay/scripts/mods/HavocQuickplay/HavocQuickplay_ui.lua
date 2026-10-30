local mod = get_mod("HavocQuickplay")
local UIWidget = require("scripts/managers/ui/ui_widget")
local UISoundEvents = require("scripts/settings/ui/ui_sound_events")

local C = mod.C
local S = mod.S

local DEFINITIONS_PATH = "scripts/ui/views/mission_board_view/mission_board_view_definitions"
local OPTIONS_PATH = "scripts/ui/view_elements/view_element_mission_board_options/view_element_mission_board_options"

local ROW_HEIGHT = 44
local STEPPER_WIDTH = 158
local STEPPER_GAP = 10
local BUTTON_WIDTH = 195
local BUTTON_SPLIT = 99
local GEAR_SIZE = 30
local GEAR_ICON_SIZE = 20
local GEAR_BORDER = 2
local GEAR_DROP = 60
local INJECTION = {}
local OPTIONS_LAYER = 200
local UNNAMED_ROW = "loc_settings_option_unavailable"
local GRID_PATH = "scripts/ui/widget_logic/ui_widget_grid"
local DROPDOWN_PATH = "scripts/ui/pass_templates/dropdown_pass_templates"
local CHECKBOX_PATH = "scripts/ui/pass_templates/checkbox_pass_templates"
local PANEL_GRID = "options_grid"
local PANEL_PIVOT = "options_grid_content_pivot"
local PANEL_INTERACTION = "options_grid_interaction"
local PANEL_MASK = "options_grid_mask"
local PANEL_SCROLLBAR = "options_grid_scrollbar"
local PANEL_ROW_WIDTH = 1200
local PANEL_CONTROL_WIDTH = 520
local PANEL_ROW_MAX = 56
local PANEL_ROW_MIN = 34
local PANEL_ROW_SPACING = 14
local PANEL_MASK_MARGIN = 20
local PANEL_GRID_SHIFT = -19
local PANEL_FONT_RATIO = 0.55
local PANEL_FONT_MIN = 20
local PANEL_FONT_MAX = 30
local PANEL_FOCUS_LAYER = 90

mod:add_global_localize_strings({
	loc_hq_difficulty_havoc = { en = "Havoc", ko = "하복", ["zh-cn"] = "浩劫", ["zh-tw"] = "浩劫" },
	loc_hq_button_host = { en = "HOST", ko = "호스팅", ["zh-cn"] = "开设", ["zh-tw"] = "開設" },
	loc_hq_button_queue = { en = "QUEUE", ko = "대기열", ["zh-cn"] = "排队", ["zh-tw"] = "排隊" },
	loc_hq_button_cancel = { en = "CANCEL", ko = "취소", ["zh-cn"] = "取消", ["zh-tw"] = "取消" },
	loc_hq_warn_title = { en = "WARNING", ko = "경고", ["zh-cn"] = "警告", ["zh-tw"] = "警告" },
	loc_hq_warn_body = {
		en = "WARNING! It appears that you have set your maximum acceptable havoc rank to a number "
			.. "below 40, even though you are simply hosting. This will auto-decline anyone whose "
			.. "current assignment rank is of that number or above, are you sure you would like to "
			.. "continue?"
			.. "\n\n"
			.. "Note: This mod is accounting for the players' TRUE Havoc Rank, and not the rank of "
			.. "their highest beaten Havoc mission (the number that's usually displayed next to "
			.. "their characters' name with a Havoc icon).",
		ko = "경고! 단순히 호스팅만 하는데도 수락 가능한 최대 하복 랭크가 40 미만으로 "
			.. "설정되어 있습니다. 이대로 진행하면 현재 임무 랭크가 그 수치 이상인 플레이어는 "
			.. "모두 자동으로 거절됩니다. 계속하시겠습니까?"
			.. "\n\n"
			.. "참고: 이 모드는 캐릭터 이름 옆에 하복 아이콘과 함께 표시되는 최고 클리어 랭크가 "
			.. "아니라, 플레이어의 실제 하복 랭크를 기준으로 판단합니다.",
		["zh-cn"] = "警告！你只是在开设队伍，但可接受的最高浩劫等级被设置为低于 40。"
			.. "这会自动拒绝所有当前任务等级达到或高于该数值的玩家，确定要继续吗？"
			.. "\n\n"
			.. "注意：本模组依据的是玩家真实的浩劫等级，而不是其通关过的最高浩劫任务等级"
			.. "（即通常显示在角色名称旁、带有浩劫图标的那个数字）。",
		["zh-tw"] = "警告！你只是在開設隊伍，但可接受的最高浩劫級別被設定為低於 40。"
			.. "這會自動拒絕所有目前任務級別達到或高於該數值的玩家，確定要繼續嗎？"
			.. "\n\n"
			.. "注意：本模組依據的是玩家真實的浩劫級別，而不是其通關過的最高浩劫任務級別"
			.. "（即通常顯示在角色名稱旁、帶有浩劫圖示的那個數字）。",
	},
	loc_hq_warn_confirm = { en = "I am sure", ko = "확실합니다", ["zh-cn"] = "我确定", ["zh-tw"] = "我確定" },
	loc_hq_warn_cancel = { en = "Cancel", ko = "취소", ["zh-cn"] = "取消", ["zh-tw"] = "取消" },
	loc_hqp_leave_blacklist = { en = "Leave and Blacklist Lobby", ko = "파티 떠나고 차단하기", ["zh-cn"] = "退出并屏蔽队伍", ["zh-tw"] = "離開並封鎖隊伍" },
	loc_hqp_bl_title = { en = "Leave and Blacklist Lobby", ko = "파티 떠나고 차단하기", ["zh-cn"] = "退出并屏蔽队伍", ["zh-tw"] = "離開並封鎖隊伍" },
	loc_hqp_bl_confirm = { en = "Leave and blacklist", ko = "떠나고 차단하기", ["zh-cn"] = "退出并屏蔽", ["zh-tw"] = "離開並封鎖" },
	loc_hqp_bl_cancel = { en = "Cancel", ko = "취소", ["zh-cn"] = "取消", ["zh-tw"] = "取消" },
	loc_hq_avoid_modifier = { en = "Avoid this modifier", ko = "이 조건 피하기", ["zh-cn"] = "避开此状况", ["zh-tw"] = "避開此情境" },
})

local SYSTEM_BLUEPRINTS_PATH = "scripts/ui/views/system_view/system_view_content_blueprints"
local SYSTEM_LIST_PATH = "scripts/ui/views/system_view/system_view_content_list"
local BLACKLIST_TYPE = "hqp_leave_blacklist_button"
local BLACKLIST_LABEL = "loc_hqp_leave_blacklist"
local LEAVE_PARTY_LABEL = "loc_leave_party_display_name"
local LEAVE_PARTY_ICON = "content/ui/materials/icons/system/escape/leave_party"
local BLACKLIST_COLOR = { 255, 206, 70, 56 }

local function paint(color)
	if type(color) ~= "table" then
		return
	end

	color[1] = BLACKLIST_COLOR[1]
	color[2] = BLACKLIST_COLOR[2]
	color[3] = BLACKLIST_COLOR[3]
	color[4] = BLACKLIST_COLOR[4]
end

local function inject_blueprint(blueprints)
	if not blueprints or blueprints[BLACKLIST_TYPE] then
		return
	end

	local base = blueprints.button

	if not base or not base.init then
		return
	end

	blueprints[BLACKLIST_TYPE] = {
		size = { base.size[1], base.size[2] },
		pass_template = base.pass_template,
		init = function(parent, widget, element, callback_name, disabled)
			base.init(parent, widget, element, callback_name, disabled)

			local style = widget and widget.style
			local text = style and style.text
			local icon = style and style.icon

			if text then
				paint(text.default_color)
				paint(text.hover_color)
				paint(text.selected_color)
				paint(text.text_color)
			end

			if icon then
				paint(icon.default_color)
				paint(icon.hover_color)
				paint(icon.color)
			end
		end,
	}
end

mod:hook_require(SYSTEM_BLUEPRINTS_PATH, inject_blueprint)

local blueprint_ready = false

local function ensure_blueprint()
	if blueprint_ready then
		return true
	end

	local ok, blueprints = pcall(require, SYSTEM_BLUEPRINTS_PATH)

	if not ok or type(blueprints) ~= "table" then
		return false
	end

	inject_blueprint(blueprints)

	blueprint_ready = blueprints[BLACKLIST_TYPE] ~= nil

	return blueprint_ready
end

local function show_blacklist_popup()
	Managers.event:trigger("event_show_ui_popup", {
		title_text = "loc_hqp_bl_title",
		description_text_unlocalized = mod.loc("hq_bl_popup_body", mod.blacklist_minutes()),
		options = {
			{
				close_on_pressed = true,
				text = "loc_hqp_bl_confirm",
				callback = function()
					mod.leave_and_blacklist()
				end,
			},
			{
				close_on_pressed = true,
				hotkey = "back",
				template_type = "terminal_button_small",
				text = "loc_hqp_bl_cancel",
			},
		},
	})
end

local function blacklist_entry(leave_party_validation)
	return {
		icon = LEAVE_PARTY_ICON,
		text = BLACKLIST_LABEL,
		type = BLACKLIST_TYPE,
		validation_function = function()
			if not mod:is_enabled() or mod.setting("hq_disable_bl_button") then
				return false
			end

			if not ensure_blueprint() then
				return false
			end

			if not leave_party_validation then
				return true
			end

			return leave_party_validation()
		end,
		trigger_function = show_blacklist_popup,
	}
end

local function inject_entry(list)
	if type(list) ~= "table" then
		return
	end

	for i = 1, #list do
		if list[i].text == BLACKLIST_LABEL then
			return
		end
	end

	for i = 1, #list do
		if list[i].text == LEAVE_PARTY_LABEL then
			table.insert(list, i + 1, blacklist_entry(list[i].validation_function))

			return
		end
	end
end

mod.inject_system_entry = inject_entry

mod:hook_require(SYSTEM_LIST_PATH, function(content_list)
	if type(content_list) ~= "table" then
		return
	end

	inject_entry(content_list.StateMainMenu)
	inject_entry(content_list.default)
end)

local function wants_step(content, side, hotspot)
	local now = mod.now()
	local held_key = "hq_held_" .. side
	local next_key = "hq_next_" .. side

	if hotspot.on_released then
		content[held_key] = nil
		content[next_key] = nil

		return true
	end

	if not hotspot.is_held then
		content[held_key] = nil
		content[next_key] = nil

		return false
	end

	if not content[held_key] then
		content[held_key] = now
		content[next_key] = now + C.HOLD_REPEAT_DELAY

		return false
	end

	if now >= (content[next_key] or 0) then
		content[next_key] = now + C.HOLD_REPEAT_RATE

		return true
	end

	return false
end

local function stepper_logic(pass, ui_renderer, logic_style, content, position, size)
	if content.disabled then
		return
	end

	local is_max = content.hq_kind == "max"
	local minimum = is_max and mod.min_rank() or C.MIN_HAVOC_RANK
	local maximum = is_max and C.MAX_HAVOC_RANK or mod.max_rank()
	local level = is_max and mod.max_rank() or mod.min_rank()
	local wanted = level

	if wants_step(content, "left", content.hotspot_left) and minimum < level then
		wanted = level - 1
	elseif wants_step(content, "right", content.hotspot_right) and level < maximum then
		wanted = level + 1
	end

	if wanted ~= level or content.hq_last ~= level then
		if is_max then
			mod.set_max_rank(wanted)
			level = mod.max_rank()
		else
			mod.set_min_rank(wanted)
			level = mod.min_rank()
		end

		content.hq_last = level
	end

	content.value_text = tostring(level)
	content.stepper_left = minimum < level and "<" or " "
	content.stepper_right = level < maximum and ">" or " "
end

local function build_stepper_passes()
	local body_color = Color.terminal_text_body(255, true)
	local header_color = Color.terminal_text_header(255, true)
	local accent = { C.PAGE_COLOR[1], C.PAGE_COLOR[2], C.PAGE_COLOR[3], C.PAGE_COLOR[4] }

	local function arrow_style(x)
		return {
			font_size = 22,
			font_type = "proxima_nova_bold",
			horizontal_alignment = "center",
			text_horizontal_alignment = "center",
			text_vertical_alignment = "center",
			vertical_alignment = "center",
			text_color = header_color,
			size = { 30, 30 },
			offset = { x, 9, 3 },
		}
	end

	local function hotspot_style(x)
		return {
			horizontal_alignment = "center",
			vertical_alignment = "center",
			size = { 32, 32 },
			offset = { x, 9, 2 },
		}
	end

	return {
		{ pass_type = "logic", value = stepper_logic },
		{
			pass_type = "text",
			value = "RANK",
			value_id = "label",
			style = {
				font_size = 13,
				font_type = "proxima_nova_bold",
				text_horizontal_alignment = "center",
				text_vertical_alignment = "center",
				horizontal_alignment = "center",
				vertical_alignment = "top",
				text_color = body_color,
				size = { STEPPER_WIDTH, 16 },
				offset = { 0, 0, 3 },
			},
		},
		{
			pass_type = "text",
			value = "1",
			value_id = "value_text",
			style = {
				font_size = 24,
				font_type = "proxima_nova_bold",
				text_horizontal_alignment = "center",
				text_vertical_alignment = "center",
				horizontal_alignment = "center",
				vertical_alignment = "center",
				text_color = accent,
				size = { 56, 30 },
				offset = { 0, 9, 3 },
			},
		},
		{ pass_type = "text", value = "<", value_id = "stepper_left", style = arrow_style(-50) },
		{ pass_type = "text", value = ">", value_id = "stepper_right", style = arrow_style(50) },
		{ content_id = "hotspot_left", pass_type = "hotspot", style = hotspot_style(-50) },
		{ content_id = "hotspot_right", pass_type = "hotspot", style = hotspot_style(50) },
	}
end

local function build_settings_passes()
	local accent = { C.PAGE_COLOR[1], C.PAGE_COLOR[2], C.PAGE_COLOR[3], C.PAGE_COLOR[4] }

	local function edge(horizontal, vertical, width, height)
		return {
			pass_type = "rect",
			style = {
				horizontal_alignment = horizontal,
				vertical_alignment = vertical,
				size = { width, height },
				offset = { 0, 0, 3 },
				color = { accent[1], accent[2], accent[3], accent[4] },
			},
		}
	end

	return {
		{
			content_id = "hotspot",
			pass_type = "hotspot",
			style = {
				on_hover_sound = UISoundEvents.default_mouse_hover,
				on_pressed_sound = UISoundEvents.default_click,
			},
		},
		{
			pass_type = "rect",
			style_id = "background",
			style = {
				offset = { 0, 0, 1 },
				color = { 170, 0, 0, 0 },
			},
		},
		{
			pass_type = "rect",
			style_id = "highlight",
			style = {
				offset = { 0, 0, 2 },
				color = { 0, accent[2], accent[3], accent[4] },
			},
			change_function = function(content, style)
				style.color[1] = 110 * (content.hotspot.anim_hover_progress or 0)
			end,
		},
		edge("center", "top", GEAR_SIZE, GEAR_BORDER),
		edge("center", "bottom", GEAR_SIZE, GEAR_BORDER),
		edge("left", "center", GEAR_BORDER, GEAR_SIZE),
		edge("right", "center", GEAR_BORDER, GEAR_SIZE),
		{
			pass_type = "texture",
			style_id = "icon",
			value = C.GEAR_ICON,
			value_id = "icon",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				size = { GEAR_ICON_SIZE, GEAR_ICON_SIZE },
				offset = { 0, 0, 4 },
				color = { accent[1], accent[2], accent[3], accent[4] },
			},
			visibility_function = function()
				return S.gear_ready == true
			end,
		},
	}
end

local function deep_copy(value, seen)
	if type(value) ~= "table" then
		return value
	end

	seen = seen or {}

	if seen[value] then
		return seen[value]
	end

	local copy = {}

	seen[value] = copy

	for k, v in pairs(value) do
		copy[deep_copy(k, seen)] = deep_copy(v, seen)
	end

	return copy
end

local function clone_play_button(source, scenegraph_id, text_key)
	local def = deep_copy(source)

	def.scenegraph_id = scenegraph_id

	local style = def.style or {}

	for _, id in ipairs({ "hotspot", "disabled_text", "default_text", "selected_text" }) do
		local entry = style[id]

		if entry and entry.size then
			entry.size[1] = entry.size[1] * 0.5
		end
	end

	def.content = def.content or {}
	def.content.default_text_key = text_key

	return def
end

local function inject_definitions(definitions)
	local scenegraph = definitions.scenegraph_definition
	local widgets = definitions.widget_definitions

	if not scenegraph or not widgets or rawget(definitions, "hq_injection") == INJECTION then
		return
	end

	rawset(definitions, "hq_injection", INJECTION)

	local half = (STEPPER_WIDTH + STEPPER_GAP) * 0.5

	scenegraph.hq_rank_row = {
		horizontal_alignment = "center",
		parent = "difficulty_stepper",
		vertical_alignment = "top",
		size = { STEPPER_WIDTH * 2 + STEPPER_GAP, ROW_HEIGHT },
		position = { 0, 94, 10 },
	}
	scenegraph.hq_rank_min = {
		horizontal_alignment = "center",
		parent = "hq_rank_row",
		vertical_alignment = "top",
		size = { STEPPER_WIDTH, ROW_HEIGHT },
		position = { -half, 0, 1 },
	}
	scenegraph.hq_rank_max = {
		horizontal_alignment = "center",
		parent = "hq_rank_row",
		vertical_alignment = "top",
		size = { STEPPER_WIDTH, ROW_HEIGHT },
		position = { half, 0, 1 },
	}
	scenegraph.hq_host_button = {
		horizontal_alignment = "center",
		parent = "play_button",
		vertical_alignment = "center",
		size = { BUTTON_WIDTH, 110 },
		position = { -BUTTON_SPLIT, 0, 1 },
	}
	scenegraph.hq_queue_button = {
		horizontal_alignment = "center",
		parent = "play_button",
		vertical_alignment = "center",
		size = { BUTTON_WIDTH, 110 },
		position = { BUTTON_SPLIT, 0, 1 },
	}

	scenegraph.hq_settings_button = {
		horizontal_alignment = "center",
		parent = "play_button",
		vertical_alignment = "center",
		size = { GEAR_SIZE, GEAR_SIZE },
		position = { 0, GEAR_DROP, 1 },
	}

	widgets.hq_settings_button = UIWidget.create_definition(build_settings_passes(), "hq_settings_button")
	widgets.hq_rank_min = UIWidget.create_definition(build_stepper_passes(), "hq_rank_min", {
		hq_kind = "min",
		label = mod.loc("hq_stepper_min"),
	})
	widgets.hq_rank_max = UIWidget.create_definition(build_stepper_passes(), "hq_rank_max", {
		hq_kind = "max",
		label = mod.loc("hq_stepper_max"),
	})

	local play = widgets.play_button

	if play then
		widgets.hq_host_button = clone_play_button(play, "hq_host_button", "loc_hq_button_host")
		widgets.hq_queue_button = clone_play_button(play, "hq_queue_button", "loc_hq_button_queue")
	end
end

mod:hook_require(DEFINITIONS_PATH, inject_definitions)

local function havoc_page_index(page_settings)
	if not page_settings then
		return nil
	end

	for i = 1, #page_settings do
		if page_settings[i].name == C.PAGE_NAME then
			return i
		end
	end

	return nil
end

mod.havoc_page_index = havoc_page_index

local function check_unlocked()
	return mod.havoc_unlocked()
end

local function build_page()
	return {
		name = C.PAGE_NAME,
		loc_name = "loc_hq_difficulty_havoc",
		display_name = "loc_hq_difficulty_havoc",
		ui_theme = "default",
		icon = C.PAGE_ICON,
		digital_icon = C.PAGE_ICON,
		color = C.PAGE_COLOR,
		challenge = 5,
		resistance = 5,
		is_unlocked = false,
		check_unlocked = check_unlocked,
		filter = { category_whitelist = {} },
	}
end

mod:hook_safe(CLASS.MissionBoardViewLogic, "_on_missions_data_fetch_success", function(self)
	local page_settings = self._page_settings

	if not page_settings or havoc_page_index(page_settings) then
		return
	end

	page_settings[#page_settings + 1] = build_page()

	self:_annotate_pages()

	local index = #page_settings
	local save_data = self._save_data

	if save_data and save_data.page_index == index and self:page_is_unlocked(index) then
		self._page_index = index
	end
end)

local function on_havoc_page(view)
	local logic = view and view._mission_board_logic

	if not logic then
		return false
	end

	local page = logic:get_current_page()

	return page ~= nil and page.name == C.PAGE_NAME
end

mod.on_havoc_page = on_havoc_page

local HAVOC_ONLY = { "hq_rank_min", "hq_rank_max", "hq_host_button", "hq_queue_button", "hq_settings_button" }
local VANILLA_ONLY = { "play_button", "play_button_legend" }

local function set_page_widgets(view, is_havoc, blocked_text)
	local widgets_by_name = view._widgets_by_name

	if not widgets_by_name then
		return
	end

	local show_havoc = is_havoc and not blocked_text
	local show_vanilla = not show_havoc

	for i = 1, #HAVOC_ONLY do
		local widget = widgets_by_name[HAVOC_ONLY[i]]

		if widget then
			widget.visible = show_havoc
		end
	end

	for i = 1, #VANILLA_ONLY do
		local widget = widgets_by_name[VANILLA_ONLY[i]]

		if widget then
			widget.visible = show_vanilla

			if widget.content.visible ~= nil or show_vanilla then
				widget.content.visible = show_vanilla
			end
		end
	end

	if not blocked_text then
		return
	end

	local play = widgets_by_name.play_button

	if play then
		play.content.disabled_text = blocked_text
		play.content.hotspot.disabled = true
	end
end

local function reset_stepper_values(view)
	local widgets_by_name = view._widgets_by_name

	if not widgets_by_name then
		return
	end

	for _, name in ipairs({ "hq_rank_min", "hq_rank_max" }) do
		local widget = widgets_by_name[name]

		if widget then
			widget.content.hq_last = nil
		end
	end
end

local function bind_buttons(view)
	local widgets_by_name = view._widgets_by_name
	local host = widgets_by_name and widgets_by_name.hq_host_button
	local queue = widgets_by_name and widgets_by_name.hq_queue_button

	if host then
		host.content.hotspot.pressed_callback = function()
			mod.on_host_pressed(view)
		end
	end

	if queue then
		queue.content.hotspot.pressed_callback = function()
			mod.on_queue_pressed(view)
		end
	end

	local settings = widgets_by_name and widgets_by_name.hq_settings_button

	if settings then
		settings.content.hotspot.pressed_callback = function()
			mod.open_settings(view)
		end
	end
end

local function hold_gear_package()
	if S.gear_package_id then
		return
	end

	local package_manager = Managers.package

	if not package_manager or not package_manager.load then
		return
	end

	local ok, id = pcall(package_manager.load, package_manager, C.GEAR_PACKAGE, "HavocQuickplay", function()
		S.gear_ready = true
	end)

	S.gear_package_id = ok and id or nil
end

mod.release_gear_package = function()
	local id = S.gear_package_id
	local package_manager = Managers.package

	S.gear_package_id = nil
	S.gear_ready = false

	if id and package_manager and package_manager.release then
		pcall(package_manager.release, package_manager, id)
	end
end

mod:hook_safe(CLASS.MissionBoardView, "on_enter", function(self)
	bind_buttons(self)
	set_page_widgets(self, false)
	mod.refresh_order(false)
	mod.refresh_regions()
	hold_gear_package()
end)

mod:hook_safe(CLASS.MissionBoardView, "on_exit", function(self)
	mod.release_gear_package()
end)

local function page_block_text(is_havoc)
	if not is_havoc then
		return nil
	end

	return mod.havoc_block_reason()
end

mod:hook_safe(CLASS.MissionBoardView, "_open_current_page", function(self)
	local is_havoc = on_havoc_page(self)

	local blocked_text = page_block_text(is_havoc)

	set_page_widgets(self, is_havoc, blocked_text)
	reset_stepper_values(self)
	mod.refresh_order(false)

	if is_havoc and not blocked_text then
		mod.start_scan()
	end
end)

local function refresh_host_button(view)
	local widgets_by_name = view._widgets_by_name
	local host = widgets_by_name and widgets_by_name.hq_host_button

	if not host then
		return
	end

	local key = S.hosting and "loc_hq_button_cancel" or "loc_hq_button_host"

	if host.content.default_text_key ~= key then
		host.content.default_text_key = key
	end
end

mod:hook_safe(CLASS.MissionBoardView, "update", function(self)
	local is_havoc = on_havoc_page(self)
	local blocked_text = page_block_text(is_havoc)

	set_page_widgets(self, is_havoc, blocked_text)

	if is_havoc and not blocked_text then
		refresh_host_button(self)
	end

	mod.lock_hidden_rows(self._mission_board_options)
end)

mod:hook(CLASS.MissionBoardView, "_callback_start_selected_mission", function(func, self, ...)
	if mod:is_enabled() and on_havoc_page(self) then
		return
	end

	return func(self, ...)
end)

mod.settings_presentation = function()
	local data = {
		{
			id = "hq_avoid_modifier",
			widget_type = "dropdown",
			display_name = "loc_hq_avoid_modifier",
			options = mod.modifier_options(),
			get_function = function()
				return mod.avoided_modifier() or C.MODIFIER_NONE
			end,
			on_activated = function(value)
				mod.set_avoided_modifier(value)
			end,
			on_changed = function()
				return
			end,
		},
	}
	local rows = mod.region_rows()

	for i = 1, #rows do
		local row = rows[i]

		data[#data + 1] = {
			id = "hq_region_" .. row.id,
			widget_type = "checkbox",
			display_name = UNNAMED_ROW,
			hq_text = row.text,
			start_value = mod.region_selected(row.id),
			get_function = function()
				return mod.region_selected(row.id)
			end,
			on_activated = function(value)
				mod.set_region_selected(row.id, value == true)
			end,
			on_changed = function()
				return
			end,
		}
	end

	return data
end

local function localized(key)
	local localize = rawget(_G, "Localize")

	if type(key) ~= "string" or not localize then
		return tostring(key)
	end

	local ok, text = pcall(localize, key)

	return ok and type(text) == "string" and text or key
end

local function set_font_size(style, size)
	if type(style) == "table" then
		style.font_size = size
	end
end

local function dropdown_fix(pass, ui_renderer, logic_style, content)
	local styles = logic_style and (logic_style.parent or logic_style)
	local height = content.hq_row_height
	local width = content.hq_control_width

	if not styles or not height or not width then
		return
	end

	for i = 1, content.num_visible_options or 0 do
		local hotspot = styles["option_hotspot_" .. i]
		local text = styles["option_text_" .. i]
		local outline = styles["outline_" .. i]

		if hotspot and hotspot.offset then
			hotspot.offset[2] = height * i
		end

		if text then
			if text.offset then
				text.offset[2] = height * i
			end

			if text.size then
				text.size[1] = width
			end
		end

		if outline and outline.size then
			outline.size[1] = width
		end
	end
end

mod.panel_layout = function(grid_height, num_options)
	local height = math.floor(grid_height / (num_options + 1))

	height = math.max(PANEL_ROW_MIN, math.min(PANEL_ROW_MAX, height))

	local visible = math.max(1, math.min(num_options, math.floor(grid_height / height) - 1))
	local font_size = math.max(PANEL_FONT_MIN, math.min(PANEL_FONT_MAX, math.floor(height * PANEL_FONT_RATIO)))

	return height, visible, font_size
end

local function build_dropdown_row(element, templates, row, size, visible, font_size)
	local options = row.options
	local passes = templates.settings_dropdown(size[1], size[2], PANEL_CONTROL_WIDTH, visible, true)

	table.insert(passes, 1, {
		pass_type = "logic",
		style_id = "hq_fix",
		style = {},
		value = dropdown_fix,
	})

	local widget = element:_create_widget(row.id, UIWidget.create_definition(passes, PANEL_PIVOT, nil, size))
	local content = widget.content
	local style = widget.style
	local options_by_id = {}

	for i = 1, #options do
		options_by_id[options[i].id] = options[i]
	end

	content.text = localized(row.display_name)
	content.entry = row
	content.options = options
	content.options_by_id = options_by_id
	content.num_visible_options = visible
	content.number_format = "%.0f"
	content.area_length = size[2] * visible
	content.scroll_length = math.max(size[2] * #options - content.area_length, 0)
	content.scroll_amount = content.scroll_length > 0 and size[2] / content.scroll_length or 0
	content.hq_row_height = size[2]
	content.hq_control_width = PANEL_CONTROL_WIDTH

	content.hotspot.pressed_callback = function()
		content.exclusive_focus = true
		content.hotspot.is_selected = true

		local selected = element:_set_exclusive_focus_on_grid_widget(widget.name)

		if selected and selected.offset then
			selected.offset[3] = PANEL_FOCUS_LAYER
		end
	end

	set_font_size(style.list_header, font_size)
	set_font_size(style.text, font_size)

	for i = 1, visible do
		set_font_size(style["option_text_" .. i], font_size)
	end

	return widget
end

local function build_checkbox_row(element, templates, row, size, font_size)
	local passes = templates.settings_checkbox(size[1], size[2], PANEL_CONTROL_WIDTH, 2, true)
	local widget = element:_create_widget(row.id, UIWidget.create_definition(passes, PANEL_PIVOT, nil, size))
	local content = widget.content
	local style = widget.style

	content.text = row.hq_text or localized(row.display_name)
	content.entry = row
	content.option_1 = localized("loc_setting_checkbox_on")
	content.option_2 = localized("loc_setting_checkbox_off")

	set_font_size(style.list_header, font_size)
	set_font_size(style.option_1, font_size)
	set_font_size(style.option_2, font_size)

	return widget
end

mod.present_settings = function(element, data)
	local Grid = require(GRID_PATH)
	local Dropdowns = require(DROPDOWN_PATH)
	local Checkboxes = require(CHECKBOX_PATH)
	local scenegraph = element._ui_scenegraph
	local grid_height = scenegraph[PANEL_GRID].size[2]
	local num_options = 1

	for i = 1, #data do
		if data[i].widget_type == "dropdown" and #data[i].options > num_options then
			num_options = #data[i].options
		end
	end

	local height, visible, font_size = mod.panel_layout(grid_height, num_options)
	local size = { PANEL_ROW_WIDTH, height }

	element:_set_scenegraph_size(PANEL_GRID, PANEL_ROW_WIDTH)
	element:_set_scenegraph_size(PANEL_INTERACTION, PANEL_ROW_WIDTH)
	element:_set_scenegraph_size(PANEL_MASK, PANEL_ROW_WIDTH + PANEL_MASK_MARGIN)
	element:_set_scenegraph_position(PANEL_GRID, PANEL_GRID_SHIFT, nil, nil, "center")
	element:_force_update_scenegraph()

	local widgets = {}

	for i = 1, #data do
		local row = data[i]

		if row.widget_type == "dropdown" then
			widgets[#widgets + 1] = build_dropdown_row(element, Dropdowns, row, size, math.min(visible, #row.options), font_size)
		elseif row.widget_type == "checkbox" then
			widgets[#widgets + 1] = build_checkbox_row(element, Checkboxes, row, size, font_size)
		end
	end

	local grid = Grid:new(widgets, widgets, scenegraph, PANEL_GRID, "down", { 0, PANEL_ROW_SPACING })

	grid:assign_scrollbar(element._widgets_by_name[PANEL_SCROLLBAR], PANEL_PIVOT, PANEL_INTERACTION)
	grid:set_scrollbar_progress(0)

	element._grid_widgets = widgets
	element._grid = grid

	element:_setup_presentation()
	element:_on_navigation_input_changed()
end

local function present_plain(element, data)
	element:present(data)

	local widgets = element._grid_widgets

	if type(widgets) == "table" then
		for i = 1, #widgets do
			local content = widgets[i].content
			local entry = content and content.entry

			if entry and entry.hq_text then
				content.text = entry.hq_text
			end
		end
	end
end

mod.lock_hidden_rows = function(element)
	local grid = type(element) == "table" and rawget(element, "_grid")
	local widgets = grid and rawget(element, "_grid_widgets")

	if type(widgets) ~= "table" or type(grid.is_widget_visible) ~= "function" then
		return
	end

	for i = 1, #widgets do
		local widget = widgets[i]
		local hotspot = widget.content and widget.content.hotspot

		if hotspot and not grid:is_widget_visible(widget) then
			hotspot.force_disabled = true
		end
	end
end

local function close_settings(view)
	if view._destroy_options_element then
		pcall(view._destroy_options_element, view)
	end
end

mod.open_settings = function(view)
	if not view or view._mission_board_options or not view._add_element then
		return false
	end

	local required, element_class = pcall(require, OPTIONS_PATH)

	if not required or type(element_class) ~= "table" then
		mod.debug("settings panel unavailable")

		return false
	end

	mod.refresh_regions()

	local data = mod.settings_presentation()
	local added, element = pcall(view._add_element, view, element_class, "options", OPTIONS_LAYER, {
		on_destroy_callback = function()
			close_settings(view)
		end,
	})

	if not added or not element then
		mod.debug("settings panel failed to open: %s", tostring(element))

		return false
	end

	view._mission_board_options = element

	local presented, err = pcall(mod.present_settings, element, data)

	if not presented then
		mod.debug("settings panel fell back to the plain layout: %s", tostring(err))

		presented, err = pcall(present_plain, element, data)
	end

	if not presented then
		mod.debug("settings panel failed to fill: %s", tostring(err))
		close_settings(view)

		return false
	end

	pcall(mod.lock_hidden_rows, element)

	return true
end

mod.on_queue_pressed = function(view)
	if mod.is_queued() then
		mod.cancel_queue(mod.loc("hq_notify_cancelled"))

		return
	end

	if mod.start_queue() then
		Managers.ui:close_view(view.view_name)
	end
end

local function do_host(view)
	if mod.start_host() then
		Managers.ui:close_view(view.view_name)
	end
end

local function show_max_rank_warning(view)
	local context = {
		title_text = "loc_hq_warn_title",
		description_text = "loc_hq_warn_body",
		options = {
			{
				close_on_pressed = true,
				template_type = "terminal_button_hold_small",
				text = "loc_hq_warn_confirm",
				text_color = C.WARN_COLOR,
				callback = function()
					mod:set("hq_max_warning_seen", true)
					do_host(view)
				end,
			},
			{
				close_on_pressed = true,
				hotkey = "back",
				text = "loc_hq_warn_cancel",
				callback = function()
					return
				end,
			},
		},
	}

	Managers.event:trigger("event_show_ui_popup", context)
end

mod.on_host_pressed = function(view)
	if S.hosting then
		mod.stop_host()
		mod.say(mod.loc("hq_notify_host_stopped"))

		return
	end

	if mod.max_rank() < C.MAX_HAVOC_RANK and not mod.setting("hq_max_warning_seen") then
		show_max_rank_warning(view)

		return
	end

	do_host(view)
end
