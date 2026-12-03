local mod = get_mod("what_loadout")

local ButtonPassTemplates = require("scripts/ui/pass_templates/button_pass_templates")
local UISoundEvents = require("scripts/settings/ui/ui_sound_events")
local UIWidget = require("scripts/managers/ui/ui_widget")
local UI = mod.what_loadout_load_module("what_common/ui")

local Browser = mod.what_loadout_load_module("ui/views/builds_view/browser")
local BuildFile = mod.what_loadout_load_module("managers/builds/file")
local Profile = mod.what_loadout_load_module("ui/view_elements/dossier/profile")
local Widgets = mod.what_loadout_load_module("ui/view_elements/dossier/widgets")
local EquipmentPreview = mod.what_loadout_load_module("ui/views/talent_builder_view/equipment_preview")
local Names = mod.what_loadout_load_module("what_common/names")
local Json = mod.what_loadout_load_module("what_common/json")
local Theme = mod.what_loadout_load_module("what_common/theme")

local TalentImportUI = {}

local function notify(key, ...)
	if type(mod.notify_user) == "function" then
		mod.notify_user(key, false, ...)
	else
		mod:notify("%s", mod:localize(key, ...))
	end
end

local ROWS = 5
local PANEL_WIDTH = 820
local PANEL_HEIGHT = 760
local ROW_WIDTH = 740
local ROW_HEIGHT = 72

local popup_names = {
	"wl_import_blocker",
	"wl_import_panel",
	"wl_import_title",
	"wl_import_status",
	"wl_import_detail",
	"wl_import_previous",
	"wl_import_next",
	"wl_import_apply",
	"wl_import_cancel",
	"wl_import_scope_talents",
	"wl_import_scope_equipment",
	"wl_import_scope_both",
}

for i = 1, ROWS do
	popup_names[#popup_names + 1] = "wl_import_row_" .. i
end

local function visible(content)
	-- For hotspot passes this is the hotspot child, not the widget root.
	local owner = content and (content.parent or content)

	return owner and owner.visible == true
end

local function text_style(font_size, color, horizontal)
	return {
		font_type = "proxima_nova_bold",
		font_size = font_size,
		single_line = true,
		text_horizontal_alignment = horizontal or "left",
		text_vertical_alignment = "center",
		text_color = color,
		offset = { 0, 0, 2 },
	}
end

local row_title_style = text_style(20, Theme.ui_color("terminal_text"))
row_title_style.offset = { 16, 4, 5 }
row_title_style.text_vertical_alignment = "top"
row_title_style.size = { ROW_WIDTH - 272, 24 }

local row_date_style = text_style(16, Theme.ui_color("accent"), "right")
row_date_style.horizontal_alignment = "right"
row_date_style.offset = { -16, 4, 5 }
row_date_style.text_vertical_alignment = "top"
row_date_style.size = { 224, 24 }

local row_description_style = text_style(16, Theme.ui_color("terminal_text"))
row_description_style.offset = { 16, 27, 5 }
row_description_style.text_vertical_alignment = "top"
row_description_style.size = { ROW_WIDTH - 32, 20 }

local row_subtitle_style = text_style(14, Theme.ui_color("terminal_text"))
row_subtitle_style.offset = { 16, 49, 5 }
row_subtitle_style.text_vertical_alignment = "top"
row_subtitle_style.size = { ROW_WIDTH - 32, 19 }

local row_passes = {
	{
		pass_type = "hotspot",
		content_id = "hotspot",
		style_id = "hotspot",
		content = { use_is_focused = true },
		style = {
			on_hover_sound = UISoundEvents.default_mouse_hover,
			on_pressed_sound = UISoundEvents.default_click,
		},
		visibility_function = visible,
	},
	{
		pass_type = "rect",
		style_id = "background",
		style = { color = Theme.ui_color("import_option"), offset = { 0, 0, 0 } },
		visibility_function = visible,
	},
	{
		pass_type = "texture",
		style_id = "frame",
		value = "content/ui/materials/frames/frame_tile_2px",
		style = {
			color = Theme.ui_color("import_option_frame"),
			offset = { 0, 0, 1 },
			scale_to_material = true,
		},
		visibility_function = visible,
	},
	{
		pass_type = "texture",
		style_id = "selected",
		value = "content/ui/materials/buttons/background_selected",
		style = {
			color = Theme.ui_color("import_option_selected"),
			offset = { 0, 0, 2 },
			strict_lifetime = true,
		},
		visibility_function = function(content)
			return visible(content) and content.hotspot.is_selected
		end,
	},
	{
		pass_type = "texture",
		style_id = "selected_frame",
		value = "content/ui/materials/frames/frame_tile_2px",
		style = {
			color = Theme.ui_color("accent"),
			offset = { 0, 0, 4 },
			scale_to_material = true,
		},
		visibility_function = function(content)
			return visible(content) and content.hotspot.is_selected
		end,
	},
	{
		pass_type = "rect",
		style_id = "selected_rail",
		style = {
			horizontal_alignment = "left",
			vertical_alignment = "center",
			size = { 5, ROW_HEIGHT - 8 },
			color = Theme.ui_color("accent"),
			offset = { 3, 0, 5 },
		},
		visibility_function = function(content)
			return visible(content) and content.hotspot.is_selected
		end,
	},
	{
		pass_type = "texture",
		style_id = "highlight",
		value = "content/ui/materials/frames/hover",
		style = {
			color = Theme.ui_color("corner"),
			offset = { 0, 0, 3 },
			scale_to_material = true,
		},
		visibility_function = function(content)
			return visible(content) and (content.hotspot.is_hover or content.hotspot.is_focused)
		end,
	},
	{
		pass_type = "text",
		style_id = "text",
		value_id = "text",
		value = "",
		style = row_title_style,
		visibility_function = visible,
	},
	{
		pass_type = "text",
		style_id = "date",
		value_id = "date",
		value = "",
		style = row_date_style,
		visibility_function = visible,
	},
	{
		pass_type = "text",
		style_id = "description",
		value_id = "description",
		value = "",
		style = row_description_style,
		visibility_function = visible,
	},
	{
		pass_type = "text",
		style_id = "text2",
		value_id = "text2",
		value = "",
		style = row_subtitle_style,
		visibility_function = visible,
	},
}

local function add_scenegraph(definitions)
	local scenegraph = definitions.overlay_scenegraph_definition
	local widgets = definitions.widget_definitions

	if not scenegraph or not widgets then
		return
	end

	scenegraph.wl_import_button = {
		parent = "info_banner",
		horizontal_alignment = "center",
		vertical_alignment = "bottom",
		size = { 250, 40 },
		position = { 0, 38, 80 },
	}
	scenegraph.wl_import_blocker = {
		parent = "canvas",
		horizontal_alignment = "center",
		vertical_alignment = "center",
		size = { 1920, 1080 },
		position = { 0, 0, 600 },
	}
	scenegraph.wl_import_panel = {
		parent = "canvas",
		horizontal_alignment = "center",
		vertical_alignment = "center",
		size = { PANEL_WIDTH, PANEL_HEIGHT },
		position = { 0, 0, 610 },
	}
	scenegraph.wl_import_title = {
		parent = "wl_import_panel",
		horizontal_alignment = "center",
		vertical_alignment = "top",
		size = { PANEL_WIDTH - 80, 52 },
		position = { 0, 18, 5 },
	}
	scenegraph.wl_import_status = {
		parent = "wl_import_panel",
		horizontal_alignment = "center",
		vertical_alignment = "top",
		size = { PANEL_WIDTH - 80, 36 },
		position = { 0, 66, 5 },
	}

	for i = 1, ROWS do
		scenegraph["wl_import_row_" .. i] = {
			parent = "wl_import_panel",
			horizontal_alignment = "center",
			vertical_alignment = "top",
			size = { ROW_WIDTH, ROW_HEIGHT },
			position = { 0, 174 + (i - 1) * (ROW_HEIGHT + 6), 5 },
		}
	end

	scenegraph.wl_import_detail = {
		parent = "wl_import_panel",
		horizontal_alignment = "center",
		vertical_alignment = "top",
		size = { PANEL_WIDTH - 80, 95 },
		position = { 0, 574, 5 },
	}

	for i, scope in ipairs({"talents", "equipment", "both"}) do
		local name = "wl_import_scope_" .. scope
		scenegraph[name] = {
			parent = "wl_import_panel", horizontal_alignment = "center",
			vertical_alignment = "top", size = {230, 42},
			position = {(i - 2) * 250, 112, 5},
		}
		widgets[name] = UIWidget.create_definition(Widgets.terminal_button_passes(ButtonPassTemplates.terminal_button_small),
			name, {text = mod:localize("build_import_" .. scope), visible = false})
	end

	local footer_buttons = {
		{ name = "wl_import_previous", width = 160, x = -270 },
		{ name = "wl_import_next", width = 160, x = -90 },
		{ name = "wl_import_apply", width = 160, x = 90 },
		{ name = "wl_import_cancel", width = 160, x = 270 },
	}

	for i = 1, #footer_buttons do
		local button = footer_buttons[i]

		local name = button.name
		scenegraph[name] = {
			parent = "wl_import_panel",
			horizontal_alignment = "center",
			vertical_alignment = "bottom",
			size = { button.width, 42 },
			position = { button.x, -34, 5 },
		}
	end

	widgets.wl_import_button = UIWidget.create_definition(
		Widgets.terminal_button_passes(ButtonPassTemplates.terminal_button_small), "wl_import_button", {
			text = mod:localize("talent_import_button"),
			visible = false,
		})
	widgets.wl_import_blocker = UIWidget.create_definition({
		{
			pass_type = "hotspot",
			content_id = "hotspot",
			style_id = "hotspot",
			content = {},
			visibility_function = visible,
		},
		{
			pass_type = "rect",
			style = { color = Theme.ui_color("blocker"), offset = { 0, 0, 0 } },
			visibility_function = visible,
		},
	}, "wl_import_blocker", { visible = false })
	widgets.wl_import_panel = UIWidget.create_definition({
		{
			pass_type = "rect",
			style = { color = Theme.ui_color("import_ground"), offset = { 0, 0, 0 } },
			visibility_function = visible,
		},
		{
			pass_type = "texture",
			value = "content/ui/materials/backgrounds/terminal_basic",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				color = Theme.ui_color("panel_dark"),
				offset = { 0, 0, 1 },
				size_addition = { 24, 24 },
				scale_to_material = true,
			},
			visibility_function = visible,
		},
		{
			pass_type = "texture",
			style_id = "background_gradient",
			value = "content/ui/materials/gradients/gradient_vertical",
			style = {
				color = Theme.ui_color("gradient_shade"),
				offset = { 0, 0, 2 },
				strict_lifetime = true,
			},
			visibility_function = visible,
		},
		{
			pass_type = "texture",
			style_id = "outer_shadow",
			value = "content/ui/materials/frames/dropshadow_large",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				color = Theme.ui_color("drop_shadow"),
				offset = { 0, 0, 3 },
				size_addition = { 96, 96 },
				scale_to_material = true,
			},
			visibility_function = visible,
		},
		{
			pass_type = "texture",
			value = "content/ui/materials/frames/frame_tile_2px",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				color = Theme.ui_color("corner"),
				offset = { 0, 0, 4 },
				scale_to_material = true,
			},
			visibility_function = visible,
		},
		{
			pass_type = "texture",
			value = "content/ui/materials/frames/frame_corner_2px",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				color = Theme.ui_color("ornament"),
				offset = { 0, 0, 5 },
				scale_to_material = true,
			},
			visibility_function = visible,
		},
		{
			pass_type = "texture",
			value = "content/ui/materials/dividers/skull_center_02",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "top",
				size = { 468, 18 },
				color = Theme.ui_color("accent", 230),
				offset = { 0, 156, 7 },
				strict_lifetime = true,
			},
			visibility_function = visible,
		},
		{
			pass_type = "texture",
			value = "content/ui/materials/dividers/horizontal_dynamic_upper",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "top",
				size = { PANEL_WIDTH, 10 },
				size_addition = { 10, 0 },
				color = Theme.ui_color("accent"),
				offset = { 0, -4, 8 },
				strict_lifetime = true,
			},
			visibility_function = visible,
		},
		{
			pass_type = "texture",
			value = "content/ui/materials/dividers/horizontal_dynamic_lower",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "bottom",
				size = { PANEL_WIDTH, 10 },
				size_addition = { 10, 0 },
				color = Theme.ui_color("accent"),
				offset = { 0, 4, 8 },
				strict_lifetime = true,
			},
			visibility_function = visible,
		},
	}, "wl_import_panel", { visible = false })
	widgets.wl_import_title = UIWidget.create_definition({
		{
			pass_type = "text",
			style_id = "text",
			value_id = "text",
			value = mod:localize("talent_import_title"),
			style = text_style(30, Theme.ui_color("accent"), "center"),
			visibility_function = visible,
		},
	}, "wl_import_title", { visible = false })
	widgets.wl_import_status = UIWidget.create_definition({
		{
			pass_type = "text",
			style_id = "text",
			value_id = "text",
			value = "",
			style = text_style(18, Theme.ui_color("terminal_text"), "center"),
			visibility_function = visible,
		},
	}, "wl_import_status", { visible = false })
	local detail_style = text_style(17, Theme.ui_color("terminal_text"), "center")
	detail_style.single_line = false
	detail_style.text_vertical_alignment = "top"
	widgets.wl_import_detail = UIWidget.create_definition({
		{
			pass_type = "text",
			style_id = "text",
			value_id = "text",
			value = "",
			style = detail_style,
			visibility_function = visible,
		},
	}, "wl_import_detail", { visible = false })

	for i = 1, ROWS do
		widgets["wl_import_row_" .. i] = UIWidget.create_definition(
			row_passes, "wl_import_row_" .. i, {
				visible = false,
				text = "",
				date = "",
				description = "",
				text2 = "",
				index = nil,
			})
	end

	for name, localization_id in pairs({
		wl_import_previous = "talent_import_previous",
		wl_import_next = "talent_import_next",
		wl_import_apply = "talent_import_apply",
		wl_import_cancel = "build_import_close",
	}) do
		widgets[name] = UIWidget.create_definition(
			Widgets.terminal_button_passes(ButtonPassTemplates.terminal_button_small), name, {
				text = mod:localize(localization_id),
				visible = false,
			})
	end
end

local function editable(view)
	return view and view._is_own_player == true and view._is_readonly ~= true
		and not (view._context and view._context.what_loadout_preview)
end

local function set_popup_visible(view, show)
	local widgets = view and view._widgets_by_name

	for i = 1, #popup_names do
		local widget = widgets and widgets[popup_names[i]]

		if widget then
			widget.content.visible = show
		end
	end

	view._wl_import_open = show and true or false
end

local function release_view_widgets(view)
	if not view then
		return
	end

	local widgets = view._widgets_by_name or {}
	local renderer = view._ui_renderer
	local owned_widgets = {}

	for i = 1, #popup_names do
		local widget = widgets[popup_names[i]]
		if widget then owned_widgets[#owned_widgets + 1] = widget end
	end

	local button = widgets.wl_import_button
	if button then owned_widgets[#owned_widgets + 1] = button end
	UI.destroy_widgets(UIWidget, renderer, owned_widgets)

	local tooltips = view._wl_import_tooltips
	if type(tooltips) == "table" then
		local owned = {}
		for _, tooltip in ipairs(tooltips) do
			if tooltip then
				owned[tooltip] = true
			end
		end
		UI.destroy_widgets(UIWidget, renderer, tooltips)

		for i = #(view._widgets or {}), 1, -1 do
			if owned[view._widgets[i]] then table.remove(view._widgets, i) end
		end
	end

	view._wl_import_tooltips = nil
end

local function player_of(record)
	return type(record) == "table" and type(record.player) == "table" and record.player or {}
end

local function item_name(player, slot)
	local weapons = type(player.weapons) == "table" and player.weapons or {}
	local item = type(weapons[slot]) == "table" and weapons[slot] or {}

	return tostring(item.display_name or "-")
end

local function signature_text(player)
	local talents = type(player.signature_talents) == "table" and player.signature_talents or {}
	local parts = {}

	for _, key in ipairs({ "blitz", "aura", "ability", "keystone" }) do
		if type(talents[key]) == "string" and talents[key] ~= "" then
			parts[#parts + 1] = talents[key]
		end
	end

	return table.concat(parts, " / ")
end

local function fit(view, widget, style_id, value, width, font_size)
	local style = widget and widget.style and widget.style[style_id]

	if type(style) ~= "table" then
		return tostring(value or "")
	end

	style.font_size = font_size

	return Widgets.fit_text(view._ui_renderer, value, style, width, {
		auto_fit = true,
		truncate = true,
		single_line = true,
		safety_margin = 8,
	})
end

local function filter_builds(view)
	local browser = view._wl_import_browser
	if not browser or view._wl_import_single_record then return end
	local selected = browser:current()
	browser.records = view._wl_import_all_records or {}
	if view._wl_import_scope ~= "equipment" then
		browser:retain_archetype(view._wl_import_archetype)
	end
	browser.selected_index, browser.list_page = 1, 1
	for index, record in ipairs(browser.records) do
		if record == selected then
			browser.selected_index = index
			browser.list_page = math.floor((index - 1) / ROWS) + 1
			break
		end
	end
end

local function preview_entry(view, index, entry, disabled, selected)
	local widget = view._widgets_by_name["wl_import_row_" .. index]
	local content = widget.content
	content.visible = view._wl_import_open and entry ~= nil
	content.index = nil
	content.hotspot.disabled = disabled or entry == nil
	content.hotspot.is_selected = selected == true
	content.text = entry and fit(view, widget, "text", entry.title, ROW_WIDTH - 272, 20) or ""
	content.date = entry and fit(view, widget, "date", entry.date, 224, 16) or ""
	content.description = entry and fit(view, widget, "description", entry.description, ROW_WIDTH - 32, 16) or ""
	content.text2 = entry and fit(view, widget, "text2", entry.text2, ROW_WIDTH - 32, 14) or ""
	local tooltip = view._wl_import_tooltips and view._wl_import_tooltips[index]
	if entry and tooltip then
		tooltip.wl_tooltip_state.entries = {equipment = {
			key = "equipment", hotspot_id = "hotspot", type_title = "",
			title = entry.title, description = entry.tooltip,
			summary = entry.summary and function() return entry.summary end,
		}}
	end
end

local function refresh(view)
	local browser = view._wl_import_browser
	if browser then browser:use_generated_names(Names.on(mod)) end
	local widgets = view._widgets_by_name
	local scope = view._wl_import_scope or "talents"
	local plan = view._wl_import_preview
	local chooser = view._wl_import_weapon_chooser
	local busy = view._wl_import_busy == true
	for _, value in ipairs({"talents", "equipment", "both"}) do
		local button = widgets["wl_import_scope_" .. value]
		local label = mod:localize("build_import_" .. value)
		button.content.text = value == scope and ("[ " .. label .. " ]") or label
		button.content.hotspot.disabled = busy or chooser ~= nil
	end
	for _, tooltip in ipairs(view._wl_import_tooltips or {}) do
		tooltip.content.visible = false
		tooltip.wl_tooltip_state.active_key = nil
		tooltip.wl_tooltip_state.entries = {}
	end
	if chooser then
		local pages = math.max(1, math.ceil(#chooser.choices / ROWS))
		widgets.wl_import_status.content.text = mod:localize("build_import_choose_weapon",
			EquipmentPreview.slot_name(chooser.index), chooser.page, pages)
		for index = 1, ROWS do
			local choice_index = (chooser.page - 1) * ROWS + index
			local choice = chooser.choices[choice_index]
			local entry
			if choice and choice.match then
				entry = EquipmentPreview.choice(plan.equipment.rows[chooser.index],
					choice.match, chooser.index, plan.equipment.options)
			elseif choice then
				local title = mod:localize("build_import_" .. choice.kind .. "_weapon")
				local help = mod:localize("build_import_" .. choice.kind .. "_help")
				entry = {title = title, date = "", description = help, text2 = "", tooltip = help}
			end
			preview_entry(view, index, entry, busy, choice_index == chooser.selected)
		end
		widgets.wl_import_detail.content.text = mod:localize("build_import_choose_help")
		widgets.wl_import_previous.content.text = mod:localize("talent_import_previous")
		widgets.wl_import_next.content.text = mod:localize("talent_import_next")
		widgets.wl_import_previous.content.hotspot.disabled = busy or chooser.page <= 1
		widgets.wl_import_next.content.hotspot.disabled = busy or chooser.page >= pages
		widgets.wl_import_apply.content.text = mod:localize("build_import_use_weapon")
		widgets.wl_import_apply.content.hotspot.disabled = busy or chooser.selected == nil
		widgets.wl_import_cancel.content.text = mod:localize("build_import_back")
		widgets.wl_import_cancel.content.hotspot.disabled = busy
		return
	end
	widgets.wl_import_cancel.content.text = mod:localize("build_import_close")
	widgets.wl_import_next.content.text = mod:localize("talent_import_next")
	if plan then
		widgets.wl_import_status.content.text = fit(view, widgets.wl_import_status, "text",
			mod:localize("build_import_preview_title",
				tostring(browser and browser:shown_name(player_of(plan.record).name) or ""),
				mod:localize("build_import_" .. plan.scope)), PANEL_WIDTH - 80, 18)
		for index = 1, ROWS do
			local row = plan.equipment and plan.equipment.rows[index]
			local entry = row and EquipmentPreview.row(row, index, plan.equipment.options)
			if not plan.equipment and index == 1 then
				entry = {title = mod:localize("build_import_talents"), date = "",
					description = plan.force and mod:localize("build_import_talents_force",
						plan.talents.applied, plan.talents.skipped, plan.talents.adjusted)
						or mod:localize("build_import_talents_ready"),
					text2 = signature_text(player_of(plan.record))}
				entry.tooltip = entry.description .. "\n" .. entry.text2
			end
			preview_entry(view, index, entry, busy or view._wl_import_done == true, false)
		end
		local detail = {}
		if plan.talents then
			detail[#detail + 1] = plan.force and mod:localize("build_import_talents_force",
				plan.talents.applied, plan.talents.skipped, plan.talents.adjusted)
				or mod:localize("build_import_talents_ready")
		end
		if plan.equipment then
			detail[#detail + 1] = mod:localize("build_import_equipment_ready",
				plan.equipment.matched, plan.equipment.skipped)
		end
		widgets.wl_import_detail.content.text = view._wl_import_result
			or (busy and mod:localize("build_import_busy") or table.concat(detail, "\n"))
		widgets.wl_import_previous.content.text = mod:localize("build_import_back")
		widgets.wl_import_previous.content.hotspot.disabled = busy
		widgets.wl_import_next.content.hotspot.disabled = true
		widgets.wl_import_apply.content.text = mod:localize(plan.force and "build_import_force" or "build_import_apply")
		widgets.wl_import_apply.content.hotspot.disabled = busy or view._wl_import_done == true
		widgets.wl_import_cancel.content.hotspot.disabled = busy
		return
	end
	widgets.wl_import_previous.content.text = mod:localize("talent_import_previous")
	widgets.wl_import_apply.content.text = mod:localize("build_import_preview")
	widgets.wl_import_cancel.content.hotspot.disabled = false
	local rows = browser and browser:list_rows() or {}
	local count = browser and #browser.records or 0
	local archetype = Profile.archetype_label(view._wl_import_archetype)
	if scope == "equipment" and not view._wl_import_single_record then
		archetype = mod:localize("build_import_all_classes")
	end

	widgets.wl_import_status.content.text = mod:localize(
		"talent_import_status", archetype,
		browser and browser.list_page or 1,
		browser and browser:page_count() or 1, count)

	for slot = 1, ROWS do
		local row = rows[slot]
		local widget = widgets["wl_import_row_" .. slot]
		local content = widget.content
		local record = row and row.index and browser.records[row.index]
		local player = player_of(record)
		local exists = record ~= nil
		local title = exists and tostring(browser:shown_name(player.name)
			or mod:localize("wl_library_unknown")) or ""
		local date = exists and tostring(record.saved_at or "") or ""

		local subtitle = exists and (item_name(player, "melee") .. " / "
			.. item_name(player, "ranged")) or ""
		local comment = exists and tostring(record.comment or "") or ""
		local description = exists and mod:localize(
			"talent_import_description", comment ~= "" and comment or "-") or ""
		local signatures = exists and signature_text(player) or ""

		if signatures ~= "" then
			subtitle = subtitle .. "  -  " .. signatures
		end

		content.visible = view._wl_import_open and exists
		content.index = exists and row.index or nil
		content.text = exists and fit(view, widget, "text", title,
			ROW_WIDTH - 272, 20) or ""
		content.date = exists and fit(view, widget, "date", date, 224, 16) or ""
		content.description = exists and fit(view, widget, "description", description,
			ROW_WIDTH - 32, 16) or ""
		content.text2 = exists and fit(view, widget, "text2", subtitle,
			ROW_WIDTH - 32, 14) or ""
		content.hotspot.disabled = not exists
		content.hotspot.is_selected = exists
			and row.index == browser.selected_index or false
	end

	local current = browser and browser:current()
	local detail

	if current then
		detail = mod:localize("build_import_ready")
	elseif browser and browser.error then
		detail = mod:localize("talent_import_read_failed", tostring(browser.error))
	else
		detail = mod:localize("talent_import_empty", archetype)
	end

	widgets.wl_import_detail.content.text = fit(view, widgets.wl_import_detail,
		"text", detail, PANEL_WIDTH - 80, 17)
	widgets.wl_import_apply.content.text = mod:localize("build_import_preview")

	local multiple_pages = browser and browser:page_count() > 1

	widgets.wl_import_previous.content.hotspot.disabled = not multiple_pages
	widgets.wl_import_next.content.hotspot.disabled = not multiple_pages
	widgets.wl_import_apply.content.hotspot.disabled = current == nil
end

local function close(view)
	if not view or not view._wl_import_open then
		return
	end
	if view._wl_import_busy then return end
	if view._wl_import_weapon_chooser then
		view._wl_import_weapon_chooser = nil
		refresh(view)
		return
	end

	set_popup_visible(view, false)
	view._wl_import_preview = nil
	for _, tooltip in ipairs(view._wl_import_tooltips or {}) do tooltip.content.visible = false end
end

local dependencies

local function choose_weapon(view, index)
	local plan = view._wl_import_preview
	local row = plan and plan.equipment and plan.equipment.rows[index]
	if not row or not row.saved or index > 2 or view._wl_import_done then return end
	local choices = {{kind = "automatic"}, {kind = "keep"}}
	local selected = plan.equipment.selections[row.slot]
	local selected_index = selected == false and 2 or 1
	for _, candidate in ipairs(row.candidates) do
		choices[#choices + 1] = {match = candidate}
		if candidate.gear_id == selected then selected_index = #choices end
	end
	view._wl_import_weapon_chooser = {index = index, choices = choices,
		selected = selected_index, page = math.floor((selected_index - 1) / ROWS) + 1}
	refresh(view)
end

local function use_weapon(view)
	local chooser, plan = view._wl_import_weapon_chooser, view._wl_import_preview
	local choice = chooser and chooser.choices[chooser.selected]
	if not choice then return end
	local selections = {}
	for slot, id in pairs(plan.equipment.selections) do selections[slot] = id end
	local slot = plan.equipment.rows[chooser.index].slot
	if choice.match then selections[slot] = choice.match.gear_id
	elseif choice.kind == "keep" then selections[slot] = false
	else selections[slot] = nil end
	local result, err = dependencies.plan(view, plan.record, plan.scope, selections)
	if not result then
		mod:error("build import weapon choice failed (slot=%s, choice=%s): %s",
			slot, tostring(selections[slot]), tostring(err))
		notify("build_import_failed", tostring(err)) return
	end
	view._wl_import_weapon_chooser = nil
	view._wl_import_preview = result
	view._wl_import_result = nil
	refresh(view)
end

local function apply_current(view)
	if view._wl_import_busy or view._wl_import_done then return end
	if view._wl_import_weapon_chooser then use_weapon(view) return end
	local browser = view._wl_import_browser
	local record = browser and browser:current()

	if not record or not dependencies or type(dependencies.plan) ~= "function" then
		return
	end
	local plan = view._wl_import_preview
	if not plan then
		local result, err = dependencies.plan(view, record, view._wl_import_scope or "talents")
		if not result then notify("build_import_failed", tostring(err)) return end
		view._wl_import_preview = result
		refresh(view)
		return
	end
	view._wl_import_busy = true
	view._wl_import_result = nil
	refresh(view)
	local token = view._wl_import_token
	dependencies.apply_plan(view, plan, function(ok, reason, report)
		if view._destroyed or token ~= view._wl_import_token then return end
		view._wl_import_busy = false
		if ok then
			if report then
				view._wl_import_preview = dependencies.plan(view, record, plan.scope, plan.equipment.selections) or plan
				for _, row in ipairs(view._wl_import_preview.equipment.rows) do
					if row.match and row.match.mark_status == "change" then
						row.match.mark_status = "needed"
					end
				end
				view._wl_import_done = true
				view._wl_import_result = mod:localize("build_import_done", report.applied,
					report.skipped, report.marks_changed, report.marks_pending, report.marks_failed)
				notify("build_import_done", report.applied, report.skipped,
					report.marks_changed, report.marks_pending, report.marks_failed)
				refresh(view)
			else
				close(view)
			end
		else
			-- An asynchronous inventory/preset/mastery refresh can invalidate the
			-- recheck. Rebuild for review with the same explicit choices; if a
			-- selected item disappeared, keep the preview so it can be replaced.
			local selections = plan.equipment and plan.equipment.selections
			view._wl_import_preview = dependencies.plan(view, plan.record, plan.scope, selections) or plan
			view._wl_import_done = nil
			view._wl_import_result = mod:localize("build_import_failed", tostring(reason))
			mod:error("build import failed (scope=%s): %s", tostring(plan.scope), tostring(reason))
			refresh(view)
			notify("build_import_failed", tostring(reason))
			if report and report.marks_changed > 0 then
				notify("build_import_done", report.applied, report.skipped,
					report.marks_changed, report.marks_pending, report.marks_failed)
			end
		end
	end)
end

local function open(view)
	if not editable(view) then
		return
	end

	local player = view._preview_player
	local ok, profile = false, nil

	if player and type(player.profile) == "function" then
		ok, profile = pcall(player.profile, player)
	end

	local archetype = ok and type(profile) == "table"
		and type(profile.archetype) == "table" and profile.archetype.name or nil

	if type(archetype) ~= "string" or archetype == "" then
		notify("talent_import_no_class")
		return
	end

	local browser = Browser.new(BuildFile, Profile.archetype_label, ROWS,
		function(key, ...) return mod:localize(key, ...) end)
	local _, _, code, err = browser:load(Json.decode)

	if code and code ~= "missing" then
		browser.error = err or code
	end

	view._wl_import_browser = browser
	view._wl_import_all_records = browser.records
	view._wl_import_single_record = nil
	view._wl_import_archetype = archetype
	view._wl_import_preview = nil
	view._wl_import_weapon_chooser = nil
	view._wl_import_done = nil
	view._wl_import_result = nil
	view._wl_import_busy = false
	view._wl_import_token = (view._wl_import_token or 0) + 1
	view._wl_import_scope = view._wl_import_scope or "talents"
	filter_builds(view)
	set_popup_visible(view, true)
	refresh(view)
end

function TalentImportUI.open_record(view, record)
	open(view)
	if not view._wl_import_open then return false end
	local browser = view._wl_import_browser
	browser.records = {record}
	view._wl_import_single_record = true
	view._wl_import_all_records = browser.records
	browser.selected_index, browser.list_page = 1, 1
	view._wl_import_scope = player_of(record).archetype == view._wl_import_archetype
		and "both" or "equipment"
	refresh(view)
	return true
end

function TalentImportUI.init(deps)
	dependencies = deps or {}
	local path = "scripts/ui/views/talent_builder_view/talent_builder_view_definitions"
	local ok, definitions = pcall(require, path)

	-- hook_require remembers that it already touched a required table across a
	-- hot reload. Apply directly as well so our own definitions are replaced
	-- instead of leaving stale widget passes in the shared table.
	if ok and type(definitions) == "table" then
		add_scenegraph(definitions)
	end

	mod:hook_require(path, add_scenegraph)
end

function TalentImportUI.on_enter(view)
	local widgets = view and view._widgets_by_name
	local button = widgets and widgets.wl_import_button

	if not button then
		return
	end

	button.content.visible = editable(view)
	if not editable(view) then
		set_popup_visible(view, false)
		return
	end
	button.content.hotspot.pressed_callback = function()
		open(view)
	end

	for slot = 1, ROWS do
		local row_slot = slot
		local row = widgets["wl_import_row_" .. slot]

		row.content.hotspot.pressed_callback = function()
			if view._wl_import_busy then return end
			local chooser = view._wl_import_weapon_chooser
			if chooser then
				local index = (chooser.page - 1) * ROWS + row_slot
				if chooser.choices[index] then chooser.selected = index refresh(view) end
				return
			end
			if view._wl_import_preview then choose_weapon(view, row_slot) return end
			local browser = view._wl_import_browser

			if browser then
				local _, changed = browser:select_slot(row_slot)

				if changed then refresh(view) end
			end
		end
		local tooltip = Widgets.create_talent_tooltip("wl_import_tooltip_" .. slot, row, {{
			key = "equipment", hotspot_id = "hotspot", title = "", description = "", type_title = "",
		}})
		view._wl_import_tooltips = view._wl_import_tooltips or {}
		view._wl_import_tooltips[slot] = tooltip
		if tooltip then view._widgets[#view._widgets + 1] = tooltip end
	end
	for _, scope in ipairs({"talents", "equipment", "both"}) do
		local value = scope
		widgets["wl_import_scope_" .. value].content.hotspot.pressed_callback = function()
			if view._wl_import_busy or view._wl_import_weapon_chooser then return end
			view._wl_import_scope = value
			view._wl_import_preview, view._wl_import_done, view._wl_import_result = nil, nil, nil
			filter_builds(view)
			refresh(view)
		end
	end

	widgets.wl_import_previous.content.hotspot.pressed_callback = function()
		if view._wl_import_busy then return end
		local chooser = view._wl_import_weapon_chooser
		if chooser then
			chooser.page = math.max(1, chooser.page - 1)
			refresh(view)
			return
		end
		if view._wl_import_preview then
			view._wl_import_preview, view._wl_import_done, view._wl_import_result = nil, nil, nil
			refresh(view)
			return
		end
		local browser = view._wl_import_browser
		if browser then browser:move(-1) refresh(view) end
	end
	widgets.wl_import_next.content.hotspot.pressed_callback = function()
		if view._wl_import_busy then return end
		local chooser = view._wl_import_weapon_chooser
		if chooser then
			chooser.page = math.min(math.ceil(#chooser.choices / ROWS), chooser.page + 1)
			refresh(view)
			return
		end
		if view._wl_import_preview then return end
		local browser = view._wl_import_browser
		if browser then browser:move(1) refresh(view) end
	end
	widgets.wl_import_apply.content.hotspot.pressed_callback = function()
		apply_current(view)
	end
	widgets.wl_import_cancel.content.hotspot.pressed_callback = function()
		close(view)
	end

	set_popup_visible(view, false)

	-- ShareTalents uses the first two slots under the info banner. If its
	-- definitions are present, put this button beneath them instead of overlap.
	local y = widgets.__share_talents_copy and 126 or 38

	pcall(view._set_scenegraph_position, view, "wl_import_button", nil, y,
		nil, nil, nil, view._ui_overlay_scenegraph)
end

function TalentImportUI.prepare_draw(view)
	Theme.apply_widgets(view._widgets)
	for index, tooltip in ipairs(view._wl_import_tooltips or {}) do
		if view._wl_import_open and view._wl_import_preview and not view._wl_import_busy then
			local row = view._widgets_by_name["wl_import_row_" .. index]
			if row.content.visible then
				Widgets.position_talent_tooltip(view, row, tooltip, view._ui_overlay_scenegraph)
				tooltip.offset[3] = 800
			else
				tooltip.content.visible = false
			end
		else
			tooltip.content.visible = false
		end
	end
end

function TalentImportUI.update(view, input_service)
	if not (view and view._wl_import_open) then
		return false
	end

	local back = input_service and type(input_service.get) == "function"
		and input_service:get("back")

	if back then
		close(view)
		return true
	end

	return false
end

function TalentImportUI.is_open(view)
	return view and view._wl_import_open == true
end

function TalentImportUI.blocks_node_input(view)
	if TalentImportUI.is_open(view) then
		return true
	end

	local button = view and view._widgets_by_name
		and view._widgets_by_name.wl_import_button

	return button and button.content.visible
		and (button.content.hotspot.is_hover or button.content.hotspot.is_focused)
		or false
end

function TalentImportUI.update_button_status(view)
	local widgets = view and view._widgets_by_name
	local button = widgets and widgets.wl_import_button

	if not button then
		return
	end

	local vanilla_popup = view._summary_grid or view._tutorial_grid

	button.content.visible = editable(view)
	button.content.hotspot.disabled = not editable(view) or TalentImportUI.is_open(view)
		or vanilla_popup ~= nil or view._input_blocked == true
end

function TalentImportUI.on_exit(view)
	if view then
		view._wl_import_token = (view._wl_import_token or 0) + 1
		view._wl_import_open = false
		view._wl_import_weapon_chooser = nil
		view._wl_import_browser = nil
		view._wl_import_all_records = nil
		set_popup_visible(view, false)
		release_view_widgets(view)
	end
end

function TalentImportUI.on_unload(exit_game)
	if exit_game then
		return
	end

	local ui = rawget(_G, "Managers") and Managers.ui
	local ok, view = false, nil

	if ui and type(ui.view_instance) == "function" then
		ok, view = pcall(ui.view_instance, ui, "talent_builder_view")
	end

	if ok and view then
		-- Make the existing instance harmless immediately; closing a view can be
		-- deferred until the end of the frame during a mod reload.
		set_popup_visible(view, false)
		local button = view._widgets_by_name
			and view._widgets_by_name.wl_import_button

		if button then
			button.content.visible = false
			button.content.hotspot.disabled = true
		end
		release_view_widgets(view)

		if type(ui.close_view) == "function" then
			pcall(ui.close_view, ui, "talent_builder_view")
		end
	end
end

return TalentImportUI
