local ui_owner = get_mod("realms_loadout")
if ui_owner._ui_class_RealmsInventoryWeaponsView then
    return ui_owner._ui_class_RealmsInventoryWeaponsView
end

-- chunkname: @scripts/ui/views/inventory_weapons_view/inventory_weapons_view.lua

require("scripts/ui/views/item_grid_view_base/item_grid_view_base")

local Definitions = table.clone_instance(require("scripts/ui/views/inventory_weapons_view/inventory_weapons_view_definitions"))
local ButtonPassTemplates = require("scripts/ui/pass_templates/button_pass_templates")
local InventoryWeaponsViewSettings = require("scripts/ui/views/inventory_weapons_view/inventory_weapons_view_settings")
local Items = require("scripts/utilities/items")
local ItemSlotSettings = require("scripts/settings/item/item_slot_settings")
local ProfileUtils = require("scripts/utilities/profile_utils")
local Promise = require("scripts/foundation/utilities/promise")
local Text = require("scripts/utilities/ui/text")
local UISettings = require("scripts/settings/ui/ui_settings")
local WeaponCatalog = require("realms_loadout/scripts/mods/realms_loadout/weapon_catalog")
local AttachmentCatalog = require("realms_loadout/scripts/mods/realms_loadout/attachment_catalog")
local mod = get_mod("realms_loadout")
local UISoundEvents = require("scripts/settings/ui/ui_sound_events")
local UIWorldSpawner = require("scripts/managers/ui/ui_world_spawner")
local ViewElementDiscardItems = require("scripts/ui/view_elements/view_element_discard_items/view_element_discard_items")
local ViewElementGrid = require("scripts/ui/view_elements/view_element_grid/view_element_grid")
local ViewElementInputLegend = require("scripts/ui/view_elements/view_element_input_legend/view_element_input_legend")
local ViewElementWeaponActions = require("scripts/ui/view_elements/view_element_weapon_actions/view_element_weapon_actions")
local InventoryWeaponStatsViewElement = require("realms_loadout/scripts/mods/realms_loadout/official_ui/inventory_weapons_view/inventory_weapon_stats_view_element")
local RealmsInventoryWeaponsView = class("RealmsInventoryWeaponsView", "ItemGridViewBase")

Definitions.scenegraph_definition.grid_tab_panel = {
	parent = "item_grid_pivot",
	horizontal_alignment = "left",
	vertical_alignment = "top",
	size = { 0, 0 },
	position = { 320, 126, 1 },
}
Definitions.tab_menu_settings = {
	layer = 30,
	button_spacing = 10,
	fixed_button_size = true,
	horizontal_alignment = "center",
	button_size = { 132, 38 },
	input_label_offset = { 10, 5 },
	button_template = table.clone_instance(ButtonPassTemplates.item_category_tab_menu_button),
}

local WEAPON_CATEGORY_TABS = {
	{ icon = "content/ui/materials/icons/categories/melee", item_types = { "WEAPON_MELEE" }, hide_display_name = true },
	{ icon = "content/ui/materials/icons/categories/ranged", item_types = { "WEAPON_RANGED" }, hide_display_name = true },
}

local ATTACHMENT_SLOTS = {
	slot_attachment_1 = true,
	slot_attachment_2 = true,
	slot_attachment_3 = true,
}

local function is_local_weapon_slot(slot_name)
	return slot_name == "slot_primary" or slot_name == "slot_secondary"
end

local function is_attachment_slot(slot_name)
	return slot_name and ATTACHMENT_SLOTS[slot_name] == true
end

local function item_source_gear_id(item)
	if type(item) ~= "table" then
		return item
	end

	local catalog_entry = item.__weapon_catalog_entry or item.__attachment_catalog_entry

	return catalog_entry and catalog_entry.source_gear_id
		or item.source_gear_id
		or item.gear_id
		or item.__gear_id
end

function RealmsInventoryWeaponsView:_uses_local_weapon_catalog()
	local selected_slot = self._selected_slot
	local slot_name = selected_slot and selected_slot.name

	if is_local_weapon_slot(slot_name) then
		return WeaponCatalog.local_mode_enabled()
	end

	if is_attachment_slot(slot_name) then
		return AttachmentCatalog.local_mode_enabled()
	end

	return false
end

function RealmsInventoryWeaponsView:init(settings, context)
	self._selected_slot = context.selected_slot
	self._preview_player = context.player or Managers.player:local_player(1)
	self._preview_profile_equipped_items = context.preview_profile_equipped_items
	self._is_own_player = self._preview_player == Managers.player:local_player(1)
	self.item_type = context.item_type

	RealmsInventoryWeaponsView.super.init(self, Definitions, settings, context)

	self._parent = context.parent
	self._pass_input = false
	self._pass_draw = false
end

function RealmsInventoryWeaponsView:_setup_item_grid(optional_grid_settings)
	RealmsInventoryWeaponsView.super._setup_item_grid(self, optional_grid_settings)

	if is_local_weapon_slot(self._selected_slot.name) and self:_uses_local_weapon_catalog() and mod:get("allow_same_type_weapons") then
		-- Move the common parent: entries, mask, input, scrollbar and footer move together.
		self._item_grid:_set_scenegraph_position("grid_background_pivot", nil, 85)
	end
end

function RealmsInventoryWeaponsView:on_enter()
	RealmsInventoryWeaponsView.super.on_enter(self)

	local selected_slot = self._selected_slot

	if selected_slot and is_local_weapon_slot(selected_slot.name) and self:_uses_local_weapon_catalog() and mod:get("allow_same_type_weapons") then
		self:_setup_menu_tabs(WEAPON_CATEGORY_TABS)
		self._tab_menu_element:set_selected_index(selected_slot.name == "slot_secondary" and 2 or 1)
	end

	if selected_slot then
		self:_fetch_inventory_items(selected_slot)
	end

	self:_register_event("event_replace_list_item", "event_replace_list_item")
	self:_register_event("event_switch_mark_complete", "event_switch_mark_complete")
	self:_register_event("event_discard_items", "event_discard_items")
	self:_register_button_callbacks()
	self:_setup_input_legend()
	self:_setup_background_world()
	self:_setup_item_grid_materials()
	self:_setup_weapon_options()

	local profile = self._preview_player:profile()

	self:_setup_background_frames_by_archetype(profile)
end

function RealmsInventoryWeaponsView:_setup_menu_tabs(content)
	RealmsInventoryWeaponsView.super._setup_menu_tabs(self, content)

	-- The list frame owns a separate renderer; draw its tabs in the same GUI.
	local tab_menu = self._tab_menu_element
	local draw = tab_menu.draw

	tab_menu.draw = function(element, dt, t, ui_renderer, render_settings, input_service)
		return draw(element, dt, t, self._item_grid._ui_grid_renderer, render_settings, input_service)
	end
end

function RealmsInventoryWeaponsView:_present_layout_by_slot_filter(slot_filter, item_type_filter, optional_display_name)
	if self._tab_menu_element then
		local category = WEAPON_CATEGORY_TABS[self._tab_menu_element:selected_index()]

		slot_filter = nil
		item_type_filter = category.item_types
		optional_display_name = self._selected_slot.display_name
	end

	return RealmsInventoryWeaponsView.super._present_layout_by_slot_filter(self, slot_filter, item_type_filter, optional_display_name)
end

function RealmsInventoryWeaponsView:present_grid_layout(layout, on_present_callback)
	if self._tab_menu_element then
		local category_type = WEAPON_CATEGORY_TABS[self._tab_menu_element:selected_index()].item_types[1]
		local filtered_layout = {}

		-- Discard and item-refresh callbacks can present the full catalog directly.
		for i = 1, #layout do
			local entry = layout[i]

			if not entry.item or entry.item.item_type == category_type then
				filtered_layout[#filtered_layout + 1] = entry
			end
		end

		layout = filtered_layout
		self._grid_display_name = self._selected_slot.display_name
	end

	return RealmsInventoryWeaponsView.super.present_grid_layout(self, layout, on_present_callback)
end

function RealmsInventoryWeaponsView:event_switch_mark_complete(item)
	local selected_slot = self._selected_slot
	local gear_id = item.gear_id

	if item.slots[1] == selected_slot.name then
		for i = 1, #self._inventory_items do
			local inventory_item = self._inventory_items[i]

			if inventory_item.gear_id == gear_id then
				self._inventory_items[i] = item

				break
			end
		end

		local layout, index = self:_get_offer_item_layout_by_gear_id(gear_id)

		if layout then
			layout.item = item
		end

		self:event_replace_list_item(item)
	end
end

function RealmsInventoryWeaponsView:_setup_background_frames_by_archetype(profile)
	local archetype = profile.archetype
	local inventory_frames_by_archetype = UISettings.inventory_frames_by_archetype
	local frame_textures = inventory_frames_by_archetype[archetype.name]

	if frame_textures.by_home_planet then
		local planet = profile.lore.backstory.planet

		frame_textures = frame_textures.by_home_planet[planet] or frame_textures
	end

	local widgets_by_name = self._widgets_by_name

	widgets_by_name.corner_bottom_left.content.texture = frame_textures.left_lower
	widgets_by_name.corner_bottom_right.content.texture = frame_textures.right_lower
end

function RealmsInventoryWeaponsView:_setup_item_grid_materials()
	local grid_divider_top = self:_grid_widget_by_name("grid_divider_top")

	grid_divider_top.content.texture = "content/ui/materials/frames/item_list_top"
	grid_divider_top.style.texture.size = {
		652,
		118
	}

	local grid_divider_bottom = self:_grid_widget_by_name("grid_divider_bottom")

	grid_divider_bottom.content.texture = "content/ui/materials/frames/item_list_lower"
	grid_divider_bottom.style.texture.size = {
		640,
		36
	}

	local grid_divider_title = self:_grid_widget_by_name("grid_divider_title")

	grid_divider_title.style.texture.color[1] = 0

	local grid_title_background = self:_grid_widget_by_name("grid_title_background")

	grid_title_background.alpha_multiplier = 0

	if self._tab_menu_element then
		local background = self:_grid_widget_by_name("grid_background")
		local style = background.style[background.passes[1].style_id]

		-- Keep the original upper edge while the scroll region is 72 units lower.
		style.size_addition[2] = style.size_addition[2] + 72
		style.offset[2] = style.offset[2] - 36
	end

	local title_text = self:_grid_widget_by_name("title_text")

	title_text.style.text.offset[2] = 4
end

function RealmsInventoryWeaponsView:_setup_weapon_actions()
	if not self._weapon_actions then
		local reference_name = "weapon_actions"
		local layer = 11
		local title_height = 70
		local edge_padding = 4
		local grid_width = 420
		local grid_height = 840
		local grid_size = {
			grid_width - edge_padding,
			grid_height
		}
		local grid_spacing = {
			0,
			0
		}
		local mask_size = {
			grid_width + 40,
			grid_height
		}
		local context = {
			ignore_blur = true,
			scrollbar_width = 7,
			grid_spacing = grid_spacing,
			grid_size = grid_size,
			mask_size = mask_size,
			title_height = title_height,
			edge_padding = edge_padding
		}

		self._weapon_actions = self:_add_element(ViewElementWeaponActions, reference_name, layer, context)

		self:_update_weapon_actions_position()
	end
end

function RealmsInventoryWeaponsView:on_resolution_modified(scale)
	RealmsInventoryWeaponsView.super.on_resolution_modified(self, scale)
	self:_update_weapon_actions_position()

	if self._discard_items_element then
		local discard_items_position = self:_scenegraph_world_position("weapon_discard_pivot")

		self._discard_items_element:set_pivot_offset(discard_items_position[1], discard_items_position[2])
	end
end

function RealmsInventoryWeaponsView:_update_weapon_actions_position()
	if not self._weapon_actions then
		return
	end

	local position = self:_scenegraph_world_position("weapon_actions_pivot")

	self._weapon_actions:set_pivot_offset(position[1], position[2])
end

function RealmsInventoryWeaponsView:_setup_input_legend()
	self._input_legend_element = self:_add_element(ViewElementInputLegend, "input_legend", 10)

	local legend_inputs = self._definitions.legend_inputs

	for i = 1, #legend_inputs do
		local legend_input = legend_inputs[i]
		local on_pressed_callback = legend_input.on_pressed_callback and callback(self, legend_input.on_pressed_callback)

		self._input_legend_element:add_entry(legend_input.display_name, legend_input.input_action, legend_input.visibility_function, on_pressed_callback, legend_input.alignment, nil, legend_input.use_mouse_hold)
	end
end

function RealmsInventoryWeaponsView:_register_button_callbacks()
	local widgets_by_name = self._widgets_by_name
	local equip_button = widgets_by_name.equip_button

	equip_button.content.hotspot.pressed_callback = callback(self, "cb_on_equip_pressed")
	self._widgets_by_name.discard_button.content.hotspot.pressed_callback = callback(self, "cb_on_discard_button_pressed")
end

function RealmsInventoryWeaponsView:cb_switch_tab(index)
	if index == self._tab_menu_element:selected_index() then
		return
	end

	self._update_callback_on_grid_entry_left_pressed = nil
	self._update_callback_on_grid_entry_left_double_click = nil
	self:_stop_previewing()
	self._equip_button_disabled = true
	self._widgets_by_name.equip_button.content.hotspot.disabled = true
	RealmsInventoryWeaponsView.super.cb_switch_tab(self, index)
end

function RealmsInventoryWeaponsView:cb_on_discard_pressed()
	self._selected_items = {}

	if self._item_compare_toggled then
		self:cb_on_toggle_item_compare()
	end

	if self._weapon_options_element then
		self._weapon_options_element:set_visibility(false)
	end

	if self._discard_items_element then
		self:_remove_element("discard_items")

		self._discard_items_element = nil
		self._widgets_by_name.discard_button.content.visible = false
		self._widgets_by_name.equip_button.content.visible = true

		local sort_options = self._sort_options
		local new_layout = self._offer_items_layout

		if sort_options then
			local sort_index = self._selected_sort_option_index or 1
			local selected_sort_option = sort_options[sort_index]
			local selected_sort_function = selected_sort_option.sort_function

			table.sort(new_layout, selected_sort_function)
		end

		self:present_grid_layout(new_layout, function()
			local widgets = self._item_grid:widgets()

			for i = 1, #widgets do
				local widget = widgets[i]

				widget.content.multi_selected = false
			end

			local index

			if self._preselected_item then
				index = self:item_grid_index(self._preselected_item)
				self._preselected_item = nil
			end

			index = index or self._item_grid:first_interactable_grid_index()

			local widget = index and self:widget_by_index(index)

			if widget then
				local element = widget.content.element

				self._item_grid:select_grid_index(index)

				local scrollbar_animation_progress = self._item_grid:get_scrollbar_percentage_by_index(index) or 0

				self._item_grid:set_scrollbar_progress(scrollbar_animation_progress, true)
				self._item_grid:disable_input(false)

				local item = element and element.item

				if item then
					self:_preview_item(item)
				end
			end
		end)

		local widget_index = self:selected_grid_index()
		local widget = self:selected_grid_widget()

		self:_play_sound(UISoundEvents.weapons_discard_exit)
	else
		local new_layout = {}
		local items = {}

		for index, layout in ipairs(self._offer_items_layout) do
			local item = layout.item

			if item then
				local slots = item.slots
				local item_equipped = self:is_item_equipped_in_any_slot(item, slots)

				if not item_equipped then
					new_layout[#new_layout + 1] = layout
					items[#items + 1] = layout.item
				end
			end
		end

		self._discard_items_element = self:_add_element(ViewElementDiscardItems, "discard_items", 1, {
			items = items,
			selection_callback = callback(self, "_mark_items_to_sell"),
			unselection_callback = callback(self, "_unmark_items_to_sell")
		})

		local discard_items_position = self:_scenegraph_world_position("weapon_discard_pivot")

		self._discard_items_element:set_pivot_offset(discard_items_position[1], discard_items_position[2])

		local sort_options = self._sort_options

		if sort_options then
			local sort_index = self._selected_sort_option_index or 1
			local selected_sort_option = sort_options[sort_index]
			local selected_sort_function = selected_sort_option.sort_function

			table.sort(new_layout, selected_sort_function)
		end

		self._preselected_item = self._previewed_item

		self:present_grid_layout(new_layout, function()
			self:_stop_previewing()
		end)

		self._widgets_by_name.discard_button.content.visible = true
		self._widgets_by_name.equip_button.content.visible = false

		self._item_grid:select_grid_widget()

		if self._selected_options then
			self:cb_on_options_pressed()
		end

		if not self._using_cursor_navigation then
			self._discard_items_element:disable_input(true)
		else
			self._discard_items_element:disable_input(false)
		end

		self:_play_sound(UISoundEvents.weapons_discard_enter)
	end
end

function RealmsInventoryWeaponsView:cb_on_discard_button_pressed()
	if not self._selected_items or table.is_empty(self._selected_items) then
		return
	end

	if self._discard_items_element:visible() then
		local new_layout = {}

		for gear_id, _ in pairs(self._selected_items) do
			local layout = self:_get_offer_item_layout_by_gear_id(gear_id)

			if layout then
				new_layout[#new_layout + 1] = layout
			end
		end

		local sort_options = self._sort_options

		if sort_options then
			local sort_index = self._selected_sort_option_index or 1
			local selected_sort_option = sort_options[sort_index]
			local selected_sort_function = selected_sort_option.sort_function

			table.sort(new_layout, selected_sort_function)
		end

		self:present_grid_layout(new_layout, function()
			self._item_grid:disable_input(false)
			self._item_grid:select_first_index()

			local widgets = self._item_grid:widgets()

			for i = 1, #widgets do
				local widget = widgets[i]

				widget.content.multi_selected = false
			end
		end)

		self._widgets_by_name.discard_button.content.original_text = Utf8.upper(Localize("loc_confirm"))

		if not self._using_cursor_navigation then
			self._discard_items_element:disable_input(true)
		else
			self._discard_items_element:disable_input(false)
		end

		self._discard_items_element:set_visibility(false)
		self:_play_sound(UISoundEvents.weapons_discard_continue)
	else
		local gear_ids = {}

		for gear_id, item in pairs(self._selected_items) do
			gear_ids[#gear_ids + 1] = gear_id
		end

		if self:_uses_local_weapon_catalog() then
			local profile = self._preview_player and self._preview_player:profile()
			local source_gear_ids = {}

			for i = 1, #gear_ids do
				local item = self._inventory_items and self._inventory_items[gear_ids[i]]
				local catalog_entry = item and item.__weapon_catalog_entry
				local source_gear_id = catalog_entry and catalog_entry.source_gear_id or item and item.source_gear_id

				if source_gear_id then
					source_gear_ids[#source_gear_ids + 1] = source_gear_id
				end
			end

			if profile then
				WeaponCatalog.mark_local_weapons_removed(profile, source_gear_ids)
			end

			self._selected_items = {}
			self:cb_on_discard_pressed()
			self:_fetch_local_weapon_items(self._selected_slot)
		else
			Managers.event:trigger("event_discard_items", gear_ids)
		end

		self._selected_items = {}

		local widgets = self._item_grid:widgets()

		for i = 1, #widgets do
			local widget = widgets[i]

			widget.content.multi_selected = false
		end

		self:_play_sound(UISoundEvents.weapons_discard_complete)
	end
end

function RealmsInventoryWeaponsView:_mark_items_to_sell(items)
	if items and #items > 0 then
		local widgets = self._item_grid:widgets()

		for i = 1, #items do
			local item = items[i]
			local gear_id = item.gear_id

			for ii = 1, #widgets do
				local widget = widgets[ii]
				local element = widget.content.element

				if element and element.item and element.item.gear_id == gear_id and not widget.content.multi_selected then
					self:cb_on_grid_entry_left_pressed(widget, element)

					break
				end
			end
		end
	end
end

function RealmsInventoryWeaponsView:_unmark_items_to_sell(items)
	if items and #items > 0 then
		local widgets = self._item_grid:widgets()

		for i = 1, #items do
			local item = items[i]
			local gear_id = item.gear_id

			for ii = 1, #widgets do
				local widget = widgets[ii]
				local element = widget.content.element

				if element and element.item and element.item.gear_id == gear_id and widget.content.multi_selected then
					self:cb_on_grid_entry_left_pressed(widget, element)

					break
				end
			end
		end
	end
end

function RealmsInventoryWeaponsView:_item_hover_update()
	local widget = self._item_grid:hovered_widget()
	local item = widget and widget.content.element and widget.content.element.item

	if self._currently_hovered_item ~= item then
		if self._weapon_stats then
			self._weapon_stats:stop_presenting()
		end

		self._currently_hovered_item = item

		if self._weapon_stats and item then
			self._weapon_stats:present_item(item)
		end
	end
end

function RealmsInventoryWeaponsView:cb_on_favorite_pressed()
	local widget

	if self._discard_items_element and self._using_cursor_navigation then
		widget = self._item_grid and self._item_grid:hovered_widget()
	else
		widget = self._item_grid and self._item_grid:selected_grid_widget()
	end

	local gear_id = widget and widget.content.element and widget.content.element.item and widget.content.element.item.gear_id
	local is_favorite = Items.is_item_id_favorited(gear_id)

	if self._discard_items_element and not is_favorite and widget.content.multi_selected then
		local element = widget.content.element

		self:cb_on_grid_entry_left_pressed(widget, element)
	end

	Items.set_item_id_as_favorite(gear_id, not is_favorite)

	if self._discard_items_element then
		self._discard_items_element:refresh()
	end
end

function RealmsInventoryWeaponsView:cb_on_grid_entry_left_pressed(widget, element)
	if self._discard_items_element then
		if self._destroyed or not self._discard_items_element:visible() then
			return
		end

		local item = element.item
		local is_favorite = Items.is_item_id_favorited(element.item.gear_id)

		if is_favorite then
			return
		end

		if not self._selected_items[item.gear_id] then
			self._selected_items[item.gear_id] = true
			widget.content.multi_selected = true

			self:_play_sound(UISoundEvents.mastery_select_weapon)
		else
			self._selected_items[item.gear_id] = nil
			widget.content.multi_selected = false

			self:_play_sound(UISoundEvents.weapons_select_weapon)
		end
	else
		local function cb_func()
			if self._destroyed then
				return
			end

			local item = element.item

			if Managers.ui:using_cursor_navigation() then
				if item and item ~= self._previewed_item then
					local widget_index = self._item_grid:widget_index(widget) or 1

					self._item_grid:focus_grid_index(widget_index)
				end
			else
				self:cb_on_equip_pressed()
			end
		end

		self._update_callback_on_grid_entry_left_pressed = callback(cb_func)
	end
end

function RealmsInventoryWeaponsView:is_selected_item_equipped()
	local selected_grid_widget = self:selected_grid_widget()

	if selected_grid_widget and selected_grid_widget.content.equipped then
		return true
	end
end

function RealmsInventoryWeaponsView:is_selected_item_favorited()
	local selected_grid_widget = self:selected_grid_widget()

	if selected_grid_widget then
		local content = selected_grid_widget.content
		local element = content.element
		local item = element and element.item
		local gear_id = item and item.gear_id

		return gear_id and Items.is_item_id_favorited(gear_id)
	end
end

function RealmsInventoryWeaponsView:cb_on_close_pressed()
	self:_handle_back_pressed()
end

function RealmsInventoryWeaponsView:_preview_element(element)
	RealmsInventoryWeaponsView.super._preview_element(self, element)
end

function RealmsInventoryWeaponsView:sort_items()
	local sort_options = self._sort_options

	if sort_options then
		local num_options = #sort_options
		local current_index = self._selected_sort_option_index
		local next_index = math.index_wrapper(current_index + 1, num_options)

		self:trigger_sort_index(next_index)
	end
end

function RealmsInventoryWeaponsView:update(dt, t, input_service)
	if self._on_discard_anim_complete_cb then
		input_service = input_service:null_service()
	end

	self:_update_equip_button_status(dt)
	self:_update_discard_button_status(dt)

	local world_spawner = self._world_spawner

	if world_spawner then
		world_spawner:update(dt, t)
	end

	if self._item_grid and self._discard_items_element then
		self:_item_hover_update()
	end

	return RealmsInventoryWeaponsView.super.update(self, dt, t, input_service)
end

function RealmsInventoryWeaponsView:_handle_input(input_service)
	if not self._using_cursor_navigation then
		if self._weapon_options_element and self._weapon_options_element:visible() then
			if input_service:get("navigate_left_continuous") and not self._weapon_options_element:input_disabled() then
				self:cb_on_options_pressed()
			elseif input_service:get("navigate_right_continuous") and self._weapon_options_element:input_disabled() then
				self:cb_on_options_pressed()
			end
		elseif self._discard_items_element and self._discard_items_element:visible() then
			if input_service:get("navigate_left_continuous") and not self._discard_items_element:input_disabled() then
				self._discard_items_element:disable_input(true)
				self._item_grid:disable_input(false)

				if self._selected_item_index then
					self._item_grid:select_grid_index(self._selected_item_index)
				else
					self._item_grid:select_first_index()
				end

				self._selected_item_index = nil

				local selected_widget = self:selected_grid_widget()
				local item = selected_widget and selected_widget.content.element and selected_widget.content.element.item

				if item then
					self:_preview_item(item)
				end
			elseif input_service:get("navigate_right_continuous") and self._discard_items_element:input_disabled() then
				local item = self:previewed_item()

				self._discard_items_element:disable_input(false)
				self._discard_items_element:select_first_index()
				self._item_grid:disable_input(true)

				self._selected_item_index = self._item_grid:selected_grid_index()

				self._item_grid:select_grid_index()
				self:_stop_previewing()
			elseif input_service:get("gamepad_secondary_action_pressed") then
				self:cb_on_discard_button_pressed()
			end
		elseif self._discard_items_element and input_service:get("gamepad_secondary_action_pressed") then
			self:cb_on_discard_button_pressed()
		end
	end
end

function RealmsInventoryWeaponsView:_handle_back_pressed()
	if not self._discard_items_element then
		local view_name = "realms_inventory_weapons_view"

		Managers.ui:close_view(view_name)
	elseif self._discard_items_element:visible() then
		self:cb_on_discard_pressed()
	else
		local new_layout = {}
		local new_items = {}
		local selected_slot = self._selected_slot
		local selected_slot_name = selected_slot.name
		local equipped_item = self:equipped_item_in_slot(selected_slot_name)

		for index, layout in ipairs(self._offer_items_layout) do
			local item = layout.item

			if not equipped_item or equipped_item and item and item.gear_id ~= equipped_item.gear_id then
				new_layout[#new_layout + 1] = layout
				new_items[#new_items + 1] = item
			end
		end

		local sort_options = self._sort_options

		if sort_options then
			local sort_index = self._selected_sort_option_index or 1
			local selected_sort_option = sort_options[sort_index]
			local selected_sort_function = selected_sort_option.sort_function

			table.sort(new_layout, selected_sort_function)
		end

		self:present_grid_layout(new_layout, function()
			local widgets = self._item_grid:widgets()

			for i = 1, #widgets do
				local widget = widgets[i]
				local gear_id = widget.content.element.item.gear_id

				if self._selected_items[gear_id] then
					widget.content.multi_selected = true
				end
			end
		end)

		self._widgets_by_name.discard_button.content.original_text = Utf8.upper(Localize("loc_alias_view_hotkey_item_discard"))

		self._discard_items_element:refresh(new_items)
		self._discard_items_element:set_visibility(true)
		self:_play_sound(UISoundEvents.weapons_discard_back)
	end
end

function RealmsInventoryWeaponsView:cb_on_customize_pressed()
	if not Managers.ui:view_active("inventory_weapon_cosmetics_view") then
		self._customize_view_opened = true

		Managers.ui:open_view("inventory_weapon_cosmetics_view", nil, nil, nil, nil, {
			player = self._preview_player,
			preview_item = self._previewed_item,
			selected_slot = self._selected_slot,
			parent = self._parent,
			new_items_gear_ids = self._parent and self._parent._new_items_gear_ids
		})
	end
end

function RealmsInventoryWeaponsView:cb_on_options_pressed()
	self._selected_options = not self._selected_options

	self._weapon_options_element:disable_input(not self._selected_options)
	self._item_grid:disable_input(self._selected_options)

	if self._selected_options then
		self._weapon_options_element:select_first_index()
	else
		self._weapon_options_element:select_grid_index()
	end
end

function RealmsInventoryWeaponsView:cb_on_sync_official_weapon_pressed()
	if not self._is_own_player then
		return
	end

	if not self:_uses_local_weapon_catalog() then
		return
	end

	if self._sync_official_weapon_pending then
		return
	end

	local previewed_item = self._previewed_item

	if not previewed_item then
		return
	end

	local catalog_entry = previewed_item.__weapon_catalog_entry

	if not catalog_entry or catalog_entry.origin ~= "official" then
		mod:notify(mod:localize("sync_official_weapon_unsupported"))

		return
	end

	local source_gear_id = catalog_entry.source_gear_id
	local selected_slot = self._selected_slot

	if not source_gear_id or not selected_slot then
		mod:notify(mod:localize("sync_official_weapon_error"))

		return
	end

	local player = self._preview_player
	local profile = player and player:profile()
	local slot_name = selected_slot.name
	local gear_service = Managers.data_service and Managers.data_service.gear

	if not profile or not gear_service or type(gear_service.fetch_inventory) ~= "function" then
		mod:notify(mod:localize("sync_official_weapon_error"))

		return
	end

	self._sync_official_weapon_pending = true

	local ok, promise = pcall(function ()
		return gear_service:fetch_inventory(player:character_id(), catalog_entry.slots)
	end)

	if not ok or not promise or type(promise.next) ~= "function" then
		self._sync_official_weapon_pending = false
		mod:notify(mod:localize("sync_official_weapon_error"))

		return
	end

	promise:next(function (items)
		if self._destroyed then
			self._sync_official_weapon_pending = false

			return
		end

		local official_item

		for _, item in pairs(items or {}) do
			if type(item) == "table" and item.gear_id == source_gear_id then
				official_item = item

				break
			end
		end

		if not official_item then
			self._sync_official_weapon_pending = false
			mod:notify(mod:localize("sync_official_weapon_missing"))

			return
		end

		local new_entry = WeaponCatalog.sync_weapon_from_official(profile, source_gear_id, official_item)

		if not new_entry then
			self._sync_official_weapon_pending = false
			mod:notify(mod:localize("sync_official_weapon_error"))

			return
		end

		local new_item = WeaponCatalog.make_local_weapon_instance(new_entry, slot_name)

		if not new_item then
			self._sync_official_weapon_pending = false
			mod:notify(mod:localize("sync_official_weapon_error"))

			return
		end

		self._sync_official_weapon_pending = false

		-- Refresh the currently previewed item immediately. Replacing only the
		-- grid entry left the old preview/stats on screen until the view was
		-- reopened and the list was rebuilt from disk.
		self._previewed_item = new_item
		self:event_replace_list_item(new_item)

		local equipped_item = self:equipped_item_in_slot(slot_name)

		if equipped_item and equipped_item.gear_id == new_item.gear_id then
			Managers.event:trigger("event_inventory_view_equip_item", slot_name, new_item, true)
		end

		mod:notify(mod:localize("sync_official_weapon_success"))
	end):catch(function ()
		self._sync_official_weapon_pending = false
	end)
end

function RealmsInventoryWeaponsView:_on_navigation_input_changed()
	if self._using_cursor_navigation then
		if self._weapon_options_element then
			self._weapon_options_element:disable_input(false)
			self._weapon_options_element:select_grid_index()
		end

		if self._discard_items_element then
			self._discard_items_element:disable_input(false)

			self._selected_item_index = nil

			self._item_grid:select_grid_index()
			self:_stop_previewing()
		end

		self._item_grid:disable_input(false)
	elseif self._weapon_options_element and self._weapon_options_element:visible() then
		local selected_options = self._selected_options

		self._weapon_options_element:disable_input(not selected_options)
		self._item_grid:disable_input(selected_options)

		if selected_options then
			self._weapon_options_element:select_first_index()
		end
	elseif self._discard_items_element then
		if self._discard_items_element:visible() and self._item_grid:input_disabled() then
			if self._selected_item_index then
				self._item_grid:select_grid_index(self._selected_item_index)

				self._selected_item_index = nil
			else
				self._item_grid:select_first_index()
			end
		end

		self._discard_items_element:disable_input(true)
		self._item_grid:disable_input(false)
	end
end

function RealmsInventoryWeaponsView:cb_on_inspect_pressed()
	if not Managers.ui:view_active("realms_inventory_weapon_details_view") then
		self._inpect_view_opened = true

		Managers.ui:open_view("realms_inventory_weapon_details_view", nil, nil, nil, nil, {
			player = self._preview_player,
			preview_item = self._previewed_item
		})
	end
end

function RealmsInventoryWeaponsView:cb_on_marks_pressed()
	if not Managers.ui:view_active("realms_inventory_weapon_marks_view") then
		self._marks_view_opened = true

		Managers.ui:open_view("realms_inventory_weapon_marks_view", nil, nil, nil, nil, {
			player = self._preview_player,
			preview_item = self._previewed_item
		})
	end
end

function RealmsInventoryWeaponsView:cb_on_equip_pressed()
	local selected_slot = self._selected_slot

	if not selected_slot then
		return
	end

	local previewed_item = self._previewed_item

	if not previewed_item then
		return
	end

	local selected_slot_name = selected_slot.name

	self:_equip_item(selected_slot_name, previewed_item)
end

function RealmsInventoryWeaponsView:_setup_background_world()
	local default_camera_event_id = "event_register_inventory_weapon_preview_camera"

	self[default_camera_event_id] = function(instance, camera_unit)
		if instance._context then
			instance._context.camera_unit = camera_unit
		end

		instance._default_camera_unit = camera_unit

		local viewport_name = InventoryWeaponsViewSettings.viewport_name
		local viewport_type = InventoryWeaponsViewSettings.viewport_type
		local viewport_layer = InventoryWeaponsViewSettings.viewport_layer
		local shading_environment = InventoryWeaponsViewSettings.shading_environment

		instance._world_spawner:create_viewport(camera_unit, viewport_name, viewport_type, viewport_layer, shading_environment)
		instance:_unregister_event(default_camera_event_id)
	end

	self:_register_event(default_camera_event_id)

	local world_name = InventoryWeaponsViewSettings.world_name
	local world_layer = InventoryWeaponsViewSettings.world_layer
	local world_timer_name = InventoryWeaponsViewSettings.timer_name

	self._world_spawner = UIWorldSpawner:new(world_name, world_layer, world_timer_name, self.view_name)

	local level_name = InventoryWeaponsViewSettings.level_name

	self._world_spawner:spawn_level(level_name)
end

function RealmsInventoryWeaponsView:world_spawner()
	return self._world_spawner
end

function RealmsInventoryWeaponsView:on_exit()
	if self._store_promise then
		self._store_promise:cancel()

		self._store_promise = nil
	end

	if self._world_spawner then
		self._world_spawner:destroy()

		self._world_spawner = nil
	end

	if self._inpect_view_opened then
		self._inpect_view_opened = nil

		if Managers.ui:view_active("realms_inventory_weapon_details_view") then
			Managers.ui:close_view("realms_inventory_weapon_details_view")
		end
	end

	if self._customize_view_opened then
		self._customize_view_opened = nil

		if Managers.ui:view_active("inventory_weapon_cosmetics_view") then
			Managers.ui:close_view("inventory_weapon_cosmetics_view")
		end
	end

	if self._is_equipped_weapon_changed then
		local selected_slot = self._selected_slot

		if selected_slot then
			local selected_slot_name = selected_slot.name
			local item_slot_settings = ItemSlotSettings[selected_slot_name]

			if item_slot_settings.slot_type == "weapon" then
				Managers.event:trigger("event_change_wield_slot", selected_slot_name)
			end
		end
	end

	self:_play_sound(UISoundEvents.default_menu_exit)
	RealmsInventoryWeaponsView.super.on_exit(self)
end

function RealmsInventoryWeaponsView:_fetch_inventory_items(selected_slot)
	if self:_uses_local_weapon_catalog() then
		return Promise.resolved():next(function ()
			self:_fetch_local_weapon_items(selected_slot)
		end)
	end
	local local_player_id = 1
	local player = Managers.player:local_player(local_player_id)
	local character_id = player:character_id()
	local slot_name = selected_slot.name
	local slot_filter = {
		slot_name
	}

	Managers.data_service.gear:fetch_inventory(character_id, slot_filter):next(function(items)
		if self._destroyed then
			return
		end

		self._inventory_items = items

		local layout = {}

		for gear_id, item in pairs(items) do
			if self:_item_valid_by_current_profile(item) then
				local slots = item.slots
				local item_gear_id = item.gear_id
				local is_new = self._context and self._context.new_items_gear_ids and self._context.new_items_gear_ids[item_gear_id]
				local remove_new_marker_callback

				if is_new then
					remove_new_marker_callback = self._parent and callback(self._parent, "remove_new_item_mark")
				end

				local widget_type = "item"
				local valid_item = not not slots

				if valid_item then
					for ii = 1, #slots do
						if slots[ii] == slot_name then
							layout[#layout + 1] = {
								item = item,
								slot = selected_slot,
								widget_type = widget_type,
								new_item_marker = is_new,
								remove_new_marker_callback = remove_new_marker_callback
							}
						end
					end
				end
			end
		end

		self._offer_items_layout = layout

		local slot_display_name = selected_slot and selected_slot.display_name
		local start_index = #layout > 0 and 1
		local equipped_item = start_index and self:equipped_item_in_slot(slot_name)

		if equipped_item then
			start_index = self:item_grid_index(equipped_item) or start_index

			if start_index then
				self._selected_gear_id = equipped_item and equipped_item.gear_id
			end
		else
			local first_item = self:first_grid_item()

			if first_item then
				self._selected_gear_id = first_item and first_item.gear_id
			end
		end

		self:_present_layout_by_slot_filter(nil, nil, slot_display_name)
	end)
end

function RealmsInventoryWeaponsView:_fetch_local_weapon_items(selected_slot)
	local player = self._preview_player or Managers.player:local_player(1)
	local profile = player and player:profile()
	local slot_name = selected_slot.name
	local local_items = {}
	local selected_slot_empty = true

	if profile and is_local_weapon_slot(slot_name) then
		local_items = WeaponCatalog.local_instances(profile, slot_name)
		selected_slot_empty = #local_items == 0

		if self._tab_menu_element then
			local other_slot = slot_name == "slot_primary" and "slot_secondary" or "slot_primary"
			local other_items = WeaponCatalog.local_instances(profile, other_slot)

			for i = 1, #other_items do
				local_items[#local_items + 1] = WeaponCatalog.make_local_weapon_instance(other_items[i].__weapon_catalog_entry, slot_name)
			end
		end
	elseif profile and is_attachment_slot(slot_name) then
		local_items = AttachmentCatalog.local_instances(profile, slot_name)
	end

	if (is_attachment_slot(slot_name) or selected_slot_empty and is_local_weapon_slot(slot_name)) and not self._local_weapon_catalog_refresh_pending and player then
		local gear_service = Managers.data_service and Managers.data_service.gear

		if gear_service and type(gear_service.fetch_inventory) == "function" then
			self._local_weapon_catalog_refresh_pending = true

			local ok, promise = pcall(function ()
				return gear_service:fetch_inventory(player:character_id())
			end)

			if ok and promise and type(promise.next) == "function" then
				promise:next(function (official_items)
					if self._destroyed then
						return
					end

					if is_attachment_slot(slot_name) then
						AttachmentCatalog.sync_from_official(profile, official_items)
					else
						WeaponCatalog.sync_from_official(profile, official_items)
					end

					self:_fetch_local_weapon_items(selected_slot)
				end):catch(function ()
					if not self._destroyed then self:_fetch_local_weapon_items(selected_slot) end
				end)

				return
			end

			self._local_weapon_catalog_refresh_pending = false
		end
	end
	local items = {}

	for i = 1, #local_items do
		local item = local_items[i]

		items[item.gear_id] = item
	end

	self._inventory_items = items

	local layout = {}

	for gear_id, item in pairs(items) do
		if self:_item_valid_by_current_profile(item) then
			local slots = item.slots
			local widget_type = "item"
			local valid_item = not not slots

			if valid_item then
				for ii = 1, #slots do
					if slots[ii] == slot_name then
						layout[#layout + 1] = {
							item = item,
							slot = selected_slot,
							widget_type = widget_type
						}

						break
					end
				end
			end
		end
	end

	self._offer_items_layout = layout

	local slot_display_name = selected_slot and selected_slot.display_name
	local equipped_item = #layout > 0 and self:equipped_item_in_slot(slot_name)
	local selected_layout_item

	if equipped_item then
		local equipped_source_gear_id = item_source_gear_id(equipped_item)

		for i = 1, #layout do
			local layout_item = layout[i].item

			if item_source_gear_id(layout_item) == equipped_source_gear_id then
				selected_layout_item = layout_item

				break
			end
		end
	end

	if selected_layout_item then
		self._selected_gear_id = selected_layout_item.gear_id
	elseif equipped_item then
		self._selected_gear_id = equipped_item.gear_id
	else
		local first_item = self:first_grid_item()

		if first_item then
			self._selected_gear_id = first_item.gear_id
		end
	end

	self:_present_layout_by_slot_filter(nil, nil, slot_display_name)
end

function RealmsInventoryWeaponsView:_setup_weapon_options()
	if Items.is_weapon(self.item_type) then
		local button_size = self._definitions.blueprints.button.size
		local top_padding = 30

		local layout = {
			{
				display_icon = "",
				widget_type = "button",
				display_name = Localize("loc_inventory_weapon_button_marks"),
				callback = callback(self, "cb_on_marks_pressed")
			},
			{
				display_icon = "",
				widget_type = "button",
				display_name = Localize("loc_inventory_weapon_button_cosmetics"),
				callback = callback(self, "cb_on_customize_pressed")
			},
			{
				display_icon = "",
				widget_type = "button",
				display_name = Localize("loc_inventory_weapon_button_inspect"),
				callback = callback(self, "cb_on_inspect_pressed")
			}
		}

		if self:_uses_local_weapon_catalog() then
			local sync_button = {
				widget_type = "button",
				display_name = mod:localize("sync_official_weapon"),
				callback = callback(self, "cb_on_sync_official_weapon_pressed"),
				mod_source = "realms_loadout_sync_official_weapon"
			}
			local exists = false

			for i = 1, #layout do
				if layout[i].mod_source == sync_button.mod_source then
					exists = true

					break
				end
			end

			if not exists then
				table.insert(layout, 1, sync_button)
			end
		end

		local button_count = #layout
		local grid_size = {
			button_size[1],
			(button_size[2] + 20) * button_count + top_padding
		}
		local grid_options = {
			edge_padding = 40,
			scrollbar_width = 7,
			title_height = 0,
			use_is_focused_for_navigation = false,
			use_select_on_focused = true,
			use_terminal_background = true,
			grid_spacing = {
				10,
				10
			},
			grid_size = grid_size,
			mask_size = {
				grid_size[1] + 40,
				grid_size[2] + 40
			},
			top_padding = top_padding
		}

		self._weapon_options_element = self:_add_element(ViewElementGrid, "weapon_options", 10, grid_options)

		self._weapon_options_element:update_dividers("content/ui/materials/frames/marks_top", {
			413.28,
			58.8
		}, {
			0,
			-20,
			20
		})
		self._weapon_options_element:present_grid_layout(layout, self._definitions.blueprints)
		self._weapon_options_element:disable_input(true)
		self._weapon_options_element:set_visibility(false)
	end
end

function RealmsInventoryWeaponsView:_calc_text_size(widget, text_and_style_id)
	local text = widget.content[text_and_style_id]
	local text_style = widget.style[text_and_style_id]
	local size = text_style.size or widget.content.size or {
		self:_scenegraph_size(widget.scenegraph_id)
	}

	return Text.text_size(self._ui_renderer, text, text_style, size)
end

function RealmsInventoryWeaponsView:event_replace_list_item(item)
	self:replace_item_instance(item)

	if self._previewed_item and item and self._previewed_item.gear_id == item.gear_id then
		self:_preview_item(item)
	end
end

function RealmsInventoryWeaponsView:_get_offer_item_layout_by_gear_id(gear_id)
	local offer_items_layout = self._offer_items_layout

	if offer_items_layout then
		for i = 1, #offer_items_layout do
			local offer = offer_items_layout[i]

			if offer.item and offer.item.gear_id and offer.item.gear_id == gear_id then
				return offer, i
			end
		end
	end
end

function RealmsInventoryWeaponsView:replace_item_instance(item)
	local gear_id = item.gear_id
	local inventory_items = self._inventory_items

	if inventory_items and inventory_items[gear_id] then
		inventory_items[gear_id] = item
	end

	local _, index = self:_get_offer_item_layout_by_gear_id(item.gear_id)

	if index then
		self._offer_items_layout[index].item = item
	end

	local widgets = self:grid_widgets()

	if widgets then
		for i = 1, #widgets do
			local widget = widgets[i]
			local widget_item = widget.content.element.item

			if widget_item and widget_item.gear_id == gear_id then
				widget.content.element.item = item

				self:force_update_grid_widget(i)

				break
			end
		end
	end
end

function RealmsInventoryWeaponsView:_get_item_from_inventory(wanted_item)
	local inventory_items = self._inventory_items

	if not inventory_items then
		return wanted_item
	end

	if self:_uses_local_weapon_catalog() then
		local wanted_source_gear_id = item_source_gear_id(wanted_item)

		if wanted_source_gear_id then
			for _, item in pairs(inventory_items) do
				if item_source_gear_id(item) == wanted_source_gear_id then
					return item
				end
			end
		end

		local wanted_gear_id = type(wanted_item) == "table" and wanted_item.gear_id or wanted_item

		if wanted_gear_id and inventory_items[wanted_gear_id] then
			return inventory_items[wanted_gear_id]
		end

		return wanted_item
	end

	local wanted_item_gear_id = wanted_item and wanted_item.gear_id

	for gear_id, item in ipairs(inventory_items) do
		if gear_id == wanted_item_gear_id then
			return item
		end
	end

	return wanted_item
end

function RealmsInventoryWeaponsView:_item_valid_by_current_profile(item)
	local player = self._preview_player
	local profile = player:profile()
	local archetype = profile.archetype
	local archetype_name = archetype.name
	local breed_name = archetype.breed
	local allow_all_archetype_weapons = WeaponCatalog.allow_all_archetype_weapons_enabled()

	local breed_valid
	local archetype_valid

	if allow_all_archetype_weapons and WeaponCatalog.is_human_profile(profile) then
		archetype_valid = true
		breed_valid = WeaponCatalog.is_human_like_weapon(item)
	else
		archetype_valid = not item.archetypes or table.contains(item.archetypes, archetype_name)
		breed_valid = not item.breeds or table.contains(item.breeds, breed_name)
	end

	if archetype_valid and breed_valid then
		return true
	end

	return false
end

function RealmsInventoryWeaponsView:_on_double_click(widget, element)
	local selected_slot = self._selected_slot

	if not selected_slot then
		return
	end

	local previewed_item = self._previewed_item

	if not previewed_item then
		return
	end

	if widget.content.discarded then
		return
	end

	local selected_slot_name = selected_slot.name

	self:_equip_item(selected_slot_name, previewed_item)
end

function RealmsInventoryWeaponsView:_fetch_item_compare_slot_name(item)
	local selected_slot = self._selected_slot

	if selected_slot then
		local selected_slot_name = selected_slot.name

		if selected_slot_name then
			return selected_slot_name
		end
	end

	local slots = item and item.slots
	local slot_name = slots and slots[1]

	return slot_name
end

function RealmsInventoryWeaponsView:_equip_item(slot_name, item)
	if self._equip_button_disabled then
		return
	end

	local ITEM_TYPES = UISettings.ITEM_TYPES
	local item_type = item.item_type
	local add_item = false

	if item_type == ITEM_TYPES.GADGET then
		local slots = item.slots

		if not self:is_item_equipped_in_any_slot(item, slots) then
			add_item = true
		end
	else
		local equipped_slot_item = self:equipped_item_in_slot(slot_name)

		if not equipped_slot_item or equipped_slot_item.gear_id ~= item.gear_id then
			add_item = true
		end
	end

	if add_item then
		if item_type == ITEM_TYPES.WEAPON_RANGED or item_type == ITEM_TYPES.WEAPON_MELEE then
			self:_play_sound(UISoundEvents.weapons_equip_weapon)
		elseif item_type == ITEM_TYPES.GADGET then
			self:_play_sound(UISoundEvents.weapons_equip_gadget)
		elseif item_type == ITEM_TYPES.EMOTE or item_type == ITEM_TYPES.END_OF_ROUND then
			self:_play_sound(UISoundEvents.apparel_equip_small)
		elseif item_type == ITEM_TYPES.PORTRAIT_FRAME or item_type == ITEM_TYPES.CHARACTER_INSIGNIA then
			self:_play_sound(UISoundEvents.apparel_equip_frame)
		else
			self:_play_sound(UISoundEvents.apparel_equip)
		end

		Managers.event:trigger("event_inventory_view_equip_item", slot_name, item)

		self._is_equipped_weapon_changed = true
	end
end

function RealmsInventoryWeaponsView:has_equipped_item_in_any_slot(slots)
	for i = 1, #slots do
		local slot_name = slots[i]

		if self:equipped_item_in_slot(slot_name) then
			return true
		end
	end

	return false
end

function RealmsInventoryWeaponsView:is_item_equipped_in_any_slot(item, slots)
	for i = 1, #slots do
		local slot_name = slots[i]
		local equipped_item = self:equipped_item_in_slot(slot_name)

		if equipped_item and equipped_item.gear_id == item.gear_id then
			return true
		end
	end

	return false
end

function RealmsInventoryWeaponsView:equipped_item_in_slot(slot_name)
	local slot_item = self._preview_profile_equipped_items[slot_name]
	local item = slot_item and self:_get_item_from_inventory(slot_item)

	return item
end

function RealmsInventoryWeaponsView:event_discard_items(gear_ids)
	local inventory_items = self._inventory_items

	for ii = 1, #gear_ids do
		local gear_id = gear_ids[ii]

		if inventory_items[gear_id] then
			inventory_items[gear_id] = nil
		end

		local _, index = self:_get_offer_item_layout_by_gear_id(gear_id)

		if index then
			table.remove(self._offer_items_layout, index)
		end
	end

	self:cb_on_close_pressed()
end

function RealmsInventoryWeaponsView:_stop_previewing()
	RealmsInventoryWeaponsView.super._stop_previewing(self)

	if self._weapon_actions then
		self._weapon_actions:stop_presenting()
	end

	if self._weapon_options_element then
		self._weapon_options_element:set_visibility(false)
	end
end

function RealmsInventoryWeaponsView:_preview_item(item)
	RealmsInventoryWeaponsView.super._preview_item(self, item)

	if self._tab_menu_element and item then
		self._equip_button_disabled = nil
		self:_update_equip_button_status()
	end

	local slots = item and item.slots

	if slots and (table.find(slots, "slot_primary") or table.find(slots, "slot_secondary")) then
		if self._weapon_actions then
			self._weapon_actions:present_item(item)
		end

		if self._weapon_options_element and not self._discard_items_element and not self._item_compare_toggled then
			self._weapon_options_element:set_visibility(true)
		end
	end
end

function RealmsInventoryWeaponsView:_update_equip_button_status()
	local previewed_item = self._previewed_item

	if not previewed_item then
		return
	end

	local disable_button = not previewed_item
	local discard_item = self._update_item_discard

	if discard_item then
		disable_button = true
	end

	if not disable_button then
		local grid_index = self:selected_grid_index()
		local grid_widgets = self:grid_widgets()
		local widget = grid_widgets[grid_index]

		if widget then
			local content = widget.content

			if content.discarded then
				disable_button = true
				discard_item = true
			end
		end
	end

	local level_requirement_met = true

	if not disable_button then
		local selected_slot = self._selected_slot
		local selected_slot_name = selected_slot.name

		if previewed_item.item_type == UISettings.ITEM_TYPES.GADGET then
			local slots = previewed_item.slots

			if self:is_item_equipped_in_any_slot(previewed_item, slots) then
				disable_button = true
			end
		else
			local equipped_item = self:equipped_item_in_slot(selected_slot_name)

			disable_button = equipped_item and equipped_item.gear_id == previewed_item.gear_id
		end

		if not disable_button then
			local required_level = Items.character_level(previewed_item)
			local character_level = self:character_level()

			level_requirement_met = required_level and required_level <= character_level

			if not level_requirement_met then
				disable_button = true
			end
		end
	end

	if self._equip_button_disabled ~= disable_button then
		self._equip_button_disabled = disable_button

		local button = self._widgets_by_name.equip_button
		local button_content = button.content

		button_content.hotspot.disabled = disable_button

		if level_requirement_met and not discard_item then
			button_content.text = Utf8.upper(disable_button and Localize("loc_weapon_inventory_equipped_button") or Localize("loc_weapon_inventory_equip_button"))
		else
			button_content.text = Utf8.upper(Localize("loc_weapon_inventory_equip_button"))
		end
	end
end

function RealmsInventoryWeaponsView:_update_discard_button_status(dt)
	self._widgets_by_name.discard_button.content.hotspot.disabled = not self._selected_items or table.is_empty(self._selected_items)
end

function RealmsInventoryWeaponsView:_cb_on_present()
	RealmsInventoryWeaponsView.super._cb_on_present(self)

	if self._selected_items and not table.is_empty(self._selected_items) and self._discard_items_element and self._discard_items_element:visible() then
		local widgets = self._item_grid:widgets()

		for i = 1, #widgets do
			local widget = widgets[i]
			local gear_id = widget.content.element.item.gear_id

			if self._selected_items[gear_id] then
				widget.content.multi_selected = true
			end
		end
	end
end

function RealmsInventoryWeaponsView:cb_on_toggle_item_compare()
	RealmsInventoryWeaponsView.super.cb_on_toggle_item_compare(self)

	if self._weapon_options_element then
		self._weapon_options_element:set_visibility(not self._item_compare_toggled)
	end
end

function RealmsInventoryWeaponsView:_setup_weapon_stats(reference_name, scenegraph_id)
	local layer = 1
	local context = self._definitions.weapon_stats_grid_settings
	local weapon_stats = self:_add_element(InventoryWeaponStatsViewElement, reference_name, layer, context)

	self:_update_weapon_stats_position(scenegraph_id, weapon_stats)

	return weapon_stats
end

function RealmsInventoryWeaponsView:_update_weapon_stats_position(scenegraph_id, weapon_stats)
	RealmsInventoryWeaponsView.super._update_weapon_stats_position(self, scenegraph_id, weapon_stats)

	if self._weapon_options_element then
		local position = self:_scenegraph_world_position(scenegraph_id)

		self._weapon_options_element:set_pivot_offset(position[1] + 20, position[2])
	end
end

ui_owner._ui_class_RealmsInventoryWeaponsView = RealmsInventoryWeaponsView
return RealmsInventoryWeaponsView
