local ui_owner = get_mod("realms_loadout")
if ui_owner._ui_class_RealmsInventoryBackgroundView then
    ui_owner._ensure_background_compat()
    return ui_owner._ui_class_RealmsInventoryBackgroundView
end

-- chunkname: @scripts/ui/views/inventory_background_view/inventory_background_view.lua

require("scripts/ui/views/base_view")

local Storage = require("realms_loadout/scripts/mods/realms_loadout/storage")
local WeaponCatalog = require("realms_loadout/scripts/mods/realms_loadout/weapon_catalog")
local CosmeticCatalog = require("realms_loadout/scripts/mods/realms_loadout/cosmetic_catalog")
local mod = get_mod("realms_loadout")

local InventoryBackgroundViewDefinitions = require("scripts/ui/views/inventory_background_view/inventory_background_view_definitions")
local InventoryBackgroundViewSettings = require("scripts/ui/views/inventory_background_view/inventory_background_view_settings")
local Breeds = require("scripts/settings/breed/breeds")
local Items = require("scripts/utilities/items")
local ItemSlotSettings = require("scripts/settings/item/item_slot_settings")
local MasterItems = require("scripts/backend/master_items")
local PlayerProgressionUnlocks = require("scripts/settings/player/player_progression_unlocks")
local ProfileUtils = require("scripts/utilities/profile_utils")
local Promise = require("scripts/foundation/utilities/promise")
local ScriptCamera = require("scripts/foundation/utilities/script_camera")
local UiCharacterProfilePackageLoader = require("scripts/managers/ui/ui_character_profile_package_loader")
local UiProfileSpawner = require("scripts/managers/ui/ui_profile_spawner")
local UiScenegraph = require("scripts/managers/ui/ui_scenegraph")
local UiSettings = require("scripts/settings/ui/ui_settings")
local UiSoundEvents = require("scripts/settings/ui/ui_sound_events")
local UiWeaponSpawner = require("scripts/managers/ui/ui_weapon_spawner")
local UiWidget = require("scripts/managers/ui/ui_widget")
local UiWorldSpawner = require("scripts/managers/ui/ui_world_spawner")
local ViewElementInputLegend = require("scripts/ui/view_elements/view_element_input_legend/view_element_input_legend")
local ViewElementMenuPanel = require("scripts/ui/view_elements/view_element_menu_panel/view_element_menu_panel")
local RealmsViewElementProfilePresets = require("realms_loadout/scripts/mods/realms_loadout/official_ui/view_element_profile_presets/view_element_profile_presets")
local Views = require("scripts/ui/views/views")
local ITEM_TYPES = UiSettings.ITEM_TYPES
local ALLOWED_DUPLICATE_SLOTS = InventoryBackgroundViewSettings.allowed_duplicate_slots
local ALLOWED_EMPTY_SLOTS = InventoryBackgroundViewSettings.allowed_empty_slots
local IGNORED_SLOTS = InventoryBackgroundViewSettings.ignored_validation_slots
local RealmsInventoryBackgroundView = class("RealmsInventoryBackgroundView", "BaseView")

local BACKGROUND_INVENTORY = "inventory"
local BACKGROUND_BRUNT = "brunt"
local BACKGROUND_SHRINE = "shrine"
local WORKSPACE_PANEL_INDEX = { equipment = 1, cosmetics = 2, forge = 3, shrine = 4 }

local BRUNT_BACKGROUND_WORLD_PARAMS = {
	level_name = "content/levels/ui/credits_vendor/credits_vendor",
	register_camera_event = "event_register_credits_vendor_camera",
	shading_environment = "content/shading_environments/ui/credits_vendor",
	timer_name = "ui",
	viewport_layer = 1,
	viewport_name = "ui_credits_vendor_world_viewport",
	viewport_type = "default",
	world_layer = 1,
	world_name = "ui_credits_vendor_world"
}

local SHRINE_BACKGROUND_WORLD_PARAMS = {
	level_name = "content/levels/ui/crafting_view_itemization/crafting_view_itemization",
	register_camera_event = "event_register_crafting_view_camera",
	shading_environment = "content/shading_environments/ui/crafting_view",
	timer_name = "ui",
	viewport_layer = 1,
	viewport_name = "ui_crafting_world_viewport",
	viewport_type = "default",
	world_layer = 1,
	world_name = "ui_crafting_world",
}

local function _is_valid_item_change(new_item, previous_item)
	local item_gear_id = new_item and new_item.gear_id
	local previous_item_gear_id = previous_item and previous_item.gear_id

	return item_gear_id and previous_item_gear_id and item_gear_id ~= previous_item_gear_id or item_gear_id and previous_item_gear_id and item_gear_id == previous_item_gear_id and previous_item and new_item and previous_item.name ~= new_item.name or new_item and (new_item.always_owned or item_gear_id) and (not previous_item or previous_item and new_item.name ~= previous_item.name) or not not previous_item and not not not new_item
end

local function load_talent_icons_for_view(view)
	if view._talent_icons_package_ids then
		return true
	end

	if view._destroyed or not view._preview_player then
		return false
	end

	local profile = view._presentation_profile
	local talents = Managers.data_service and Managers.data_service.talents

	if not talents or type(talents.load_icons_for_profile) ~= "function" or not profile then
		return false
	end

	local ok, package_ids = pcall(function ()
		return talents:load_icons_for_profile(profile, "RealmsInventoryBackgroundView")
	end)

	if not ok then
		mod:warning("realms_loadout failed to load talent icons for inventory view: %s", tostring(package_ids))

		return false
	end

	view._talent_icons_package_ids = package_ids

	return true
end

function RealmsInventoryBackgroundView:init(settings, context)
	self._context = context

	local player = context and context.player or self:_player()

	if not player or player.__deleted then
		return
	end

	self._preview_player = player
	self.show_locked_cosmetics = true
	self._is_own_player = self._preview_player == self:_player()
	self._is_readonly = context and context.is_readonly

	local profile = self._preview_player and self._preview_player:profile()

	self._player_level = profile.current_level
	self._inventory_items = {}
	self._invalid_slots = {}
	self._modified_slots = {}
	self._duplicated_slots = {}
	self._inventory_synced = false

	RealmsInventoryBackgroundView.super.init(self, InventoryBackgroundViewDefinitions, settings, context)
	mod._inventory_talent_extension.attach(self, context)

	self._pass_draw = context and context.realms_workspace == true
	self._pass_input = context and context.realms_workspace == true
end

function RealmsInventoryBackgroundView:on_enter()
	RealmsInventoryBackgroundView.super.on_enter(self)

	local player = self._preview_player

	if not player or player.__deleted then
		self:_handle_back_pressed()

		return
	end

	self:_fetch_inventory_items()
	if self._rl_inventory_initialization_failed then return end

	local profile = player:profile()
	local player_unit = player.player_unit
	local unit_data = ScriptUnit.has_extension(player_unit, "unit_data_system")
	local inventory_component = unit_data and unit_data:read_component("inventory")
	local wielded_slot = inventory_component and inventory_component.wielded_slot ~= "slot_unarmed" and inventory_component.wielded_slot or "slot_primary"

	self:_set_preview_wield_slot_name(wielded_slot)

	self:_setup_input_legend()
	self:_switch_background_world(BACKGROUND_INVENTORY)

	local profile_archetype = profile.archetype

	self:_setup_background_frames_by_archetype(profile)

	-- The native equipment preview displays combat/Blitz icons. Only their
	-- materials are loaded here; this view has no talent tree or point budget.
	load_talent_icons_for_view(self)
	self._widgets_by_name.character_insigna.content.visible = false
	self._inventory_synced = nil
	local initialized, initialization_error = xpcall(function()
		self:_setup_inventory()
	end, function(reason)
		return { message = type(reason) == "table" and reason.message or reason,
			__traceback = Mods.lua.debug.traceback("RL inventory setup", 2) }
	end)
	if not initialized then self:_inventory_initialization_failed("local_setup", initialization_error) end
end

function RealmsInventoryBackgroundView:_valid_slot_for_archetype(slot_name)
	local slot_settings = ItemSlotSettings[slot_name]

	if not slot_settings then
		return false
	end

	if IGNORED_SLOTS[slot_name] then
		return false
	end

	if not slot_settings.equipped_in_inventory then
		return false
	end

	if not slot_settings.archetype_restrictions then
		return true
	end

	local player = self._preview_player
	local profile = player:profile()
	local profile_archetype = profile.archetype
	local archetype_name = profile_archetype.name

	return not not table.find(slot_settings.archetype_restrictions, archetype_name)
end

function RealmsInventoryBackgroundView:_setup_background_frames_by_archetype(profile)
	local archetype = profile.archetype
	local inventory_frames_by_archetype = UiSettings.inventory_frames_by_archetype
	local frame_textures = inventory_frames_by_archetype[archetype.name]

	if frame_textures.by_home_planet then
		local planet = profile.lore.backstory.planet

		frame_textures = frame_textures.by_home_planet[planet] or frame_textures
	end

	local widgets_by_name = self._widgets_by_name

	widgets_by_name.corner_top_left.content.texture = frame_textures.left_upper_inventory
	widgets_by_name.corner_bottom_left.content.texture = frame_textures.left_lower
	widgets_by_name.corner_top_right.content.texture = frame_textures.right_upper
	widgets_by_name.corner_bottom_right.content.texture = frame_textures.right_lower
end

function RealmsInventoryBackgroundView:_set_player_profile_information(player)
	local profile = player:profile()
	local character_name = player:name()
	local current_level = profile.current_level
	local character_archetype_title = ProfileUtils.character_archetype_title(profile)
	local widgets_by_name = self._widgets_by_name

	widgets_by_name.character_name.content.text = character_name
	widgets_by_name.character_archetype_title.content.text = character_archetype_title
	widgets_by_name.character_level.content.text = tostring(current_level)
	widgets_by_name.character_level_next.content.text = ""

	self:_set_experience_bar(0, 0)

	if self._is_own_player then
		self:_fetch_character_progression(player)
	end

	self:_request_player_icon()
end

function RealmsInventoryBackgroundView:_set_player_profile_title(profile)
	local scenegraph_definition = self._definitions.scenegraph_definition
	local player_title = ProfileUtils.character_title(profile)

	if not player_title or player_title == "" then
		local character_name_pos = scenegraph_definition.character_name_no_title.position

		self:_set_scenegraph_position("character_name", character_name_pos[1], character_name_pos[2], character_name_pos[3])

		local character_archetype_title_pos = scenegraph_definition.character_archetype_title_no_title.position

		self:_set_scenegraph_position("character_archetype_title", character_archetype_title_pos[1], character_archetype_title_pos[2], character_archetype_title_pos[3])
	else
		local character_name_pos = scenegraph_definition.character_name.position

		self:_set_scenegraph_position("character_name", character_name_pos[1], character_name_pos[2], character_name_pos[3])

		local character_archetype_title_pos = scenegraph_definition.character_archetype_title.position

		self:_set_scenegraph_position("character_archetype_title", character_archetype_title_pos[1], character_archetype_title_pos[2], character_archetype_title_pos[3])
	end

	if player_title then
		local widgets_by_name = self._widgets_by_name

		widgets_by_name.character_title.content.text = player_title
	end
end

function RealmsInventoryBackgroundView:_request_player_icon()
	local material_values = self._widgets_by_name.character_portrait.style.texture_portrait.material_values

	material_values.use_placeholder_texture = 1

	self:_load_portrait_icon()
end

function RealmsInventoryBackgroundView:_load_portrait_icon()
	local profile = table.shallow_copy(self._presentation_profile)
	profile.character_id = "realms_inventory_portrait"
	local load_cb = callback(self, "_cb_set_player_icon", profile)
	local unload_cb = callback(self, "_cb_unset_player_icon")
	local icon_load_id = Managers.ui:load_profile_portrait(profile, load_cb, nil, unload_cb)

	self._portrait_loaded_info = {
		icon_load_id = icon_load_id
	}
end

function RealmsInventoryBackgroundView:_unload_portrait_icon()
	local portrait_loaded_info = self._portrait_loaded_info

	if not portrait_loaded_info then
		return
	end

	local icon_load_id = portrait_loaded_info.icon_load_id

	Managers.ui:unload_profile_portrait(icon_load_id)

	self._portrait_loaded_info = nil
end

function RealmsInventoryBackgroundView:_cb_set_player_icon(profile, grid_index, rows, columns, render_target)
	local widget = self._widgets_by_name.character_portrait

	widget.content.texture = self:_get_player_portrait_frame_material(profile)

	local material_values = widget.style.texture_portrait.material_values

	material_values.use_placeholder_texture = 0
	material_values.rows = rows
	material_values.columns = columns
	material_values.grid_index = grid_index - 1
	material_values.texture_icon = render_target
end

function RealmsInventoryBackgroundView:_cb_unset_player_icon(widget)
	local portrait_widget = self._widgets_by_name.character_portrait
	local material_values = portrait_widget.style.texture_portrait.material_values

	material_values.use_placeholder_texture = nil
	material_values.rows = nil
	material_values.columns = nil
	material_values.grid_index = nil
	material_values.texture_icon = nil
	portrait_widget.content.texture = "content/ui/materials/base/ui_portrait_frame_base_no_render"
end

function RealmsInventoryBackgroundView:_request_player_frame(item, ui_renderer)
	self:_unload_portrait_frame(ui_renderer)

	if item then
		self:_load_portrait_frame(item)
	end
end

function RealmsInventoryBackgroundView:_load_portrait_frame(item)
	local cb = callback(self, "_cb_set_player_frame")
	local icon_load_id = Managers.ui:load_item_icon(item, cb)

	self._frame_loaded_info = {
		icon_load_id = icon_load_id
	}
end

function RealmsInventoryBackgroundView:_unload_portrait_frame(ui_renderer)
	local frame_loaded_info = self._frame_loaded_info

	if not frame_loaded_info then
		return
	end

	local widget = self._widgets_by_name.character_portrait

	if not self.destroyed then
		widget.content.texture = UiSettings.portrait_frame_default_material

		local material_values = widget.style.texture_portrait.material_values

		material_values.portrait_frame_texture = "content/ui/textures/nameplates/portrait_frames/default"
	end

	UiWidget.set_visible(widget, ui_renderer, false)

	local icon_load_id = frame_loaded_info.icon_load_id

	Managers.ui:unload_item_icon(icon_load_id)

	self._frame_loaded_info = nil
end

function RealmsInventoryBackgroundView:_cb_set_player_frame(item)
	local widget = self._widgets_by_name.character_portrait
	local material_values = widget.style.texture_portrait.material_values

	if item.icon_material and item.icon_material ~= "" then
		if material_values.portrait_frame_texture then
			material_values.portrait_frame_texture = nil
		end

		widget.content.texture = item.icon_material
	else
		widget.content.texture = UiSettings.portrait_frame_default_material
		material_values.portrait_frame_texture = item.icon
	end
end

function RealmsInventoryBackgroundView:_request_player_insignia(item, ui_renderer)
	self:_unload_insignia(ui_renderer)

	if item then
		self:_load_insignia(item)
	end
end

function RealmsInventoryBackgroundView:_load_insignia(item)
	local cb = callback(self, "_cb_set_player_insignia")
	local icon_load_id = Managers.ui:load_item_icon(item, cb)

	self._insignia_loaded_info = {
		icon_load_id = icon_load_id
	}
end

function RealmsInventoryBackgroundView:_unload_insignia(ui_renderer)
	local insignia_loaded_info = self._insignia_loaded_info

	if not insignia_loaded_info then
		return
	end

	local widget = self._widgets_by_name.character_insigna

	if not self.destroyed then
		widget.content.icon = "content/ui/materials/base/ui_default_base"

		local material_values = widget.style.texture_insignia.material_values

		material_values.texture_map = "content/ui/textures/nameplates/insignias/default"
	end

	UiWidget.set_visible(widget, ui_renderer, false)

	local icon_load_id = insignia_loaded_info.icon_load_id

	Managers.ui:unload_item_icon(icon_load_id)

	self._insignia_loaded_info = nil
	widget.content.visible = false
end

function RealmsInventoryBackgroundView:_cb_set_player_insignia(item)
	local widget = self._widgets_by_name.character_insigna
	local icon_style = widget.style.texture_insignia
	local material_values = icon_style.material_values

	if item.icon_material and item.icon_material ~= "" then
		widget.content.texture_insignia = item.icon_material
		material_values.texture_map = nil
		material_values.use_placeholder_texture = 0
		material_values.use_render_target = 0
		widget.content.use_placeholder_texture = material_values.use_placeholder_texture
	else
		material_values.texture_map = item.icon
		widget.content.use_placeholder_texture = material_values.use_placeholder_texture
	end

	material_values.use_placeholder_texture = 0
	material_values.use_render_target = 0
	widget.content.visible = (item.icon or item.icon_material) and true or false
end

function RealmsInventoryBackgroundView:_get_player_portrait_frame_material(profile)
	local frame_material = UiSettings.portrait_frame_default_material

	if profile and type(profile) == "table" then
		local loadout = profile.loadout

		if loadout then
			local frame_item = loadout.slot_portrait_frame

			if frame_item and frame_item.icon_material and frame_item.icon_material ~= "" then
				frame_material = frame_item.icon_material
			end
		end
	end

	return frame_material
end

function RealmsInventoryBackgroundView:_fetch_character_progression(player)
	if self._character_progression_promise then
		return
	end

	self._fetching_character_progression = true

	local profiles_promise
	local character_id = player:character_id()
	local authenticated = Managers.backend:authenticated()

	if authenticated then
		local backend_interface = Managers.backend.interfaces

		profiles_promise = backend_interface.progression:get_progression("character", character_id):next(function(results)
			local progression_data = results
			local current_level_experience = progression_data and progression_data.currentXpInLevel or 0
			local needed_level_experience = progression_data and progression_data.neededXpForNextLevel or 0
			local normalized_progress = needed_level_experience > 0 and current_level_experience / (current_level_experience + needed_level_experience) or 0

			return normalized_progress
		end):catch(function(error)
			Log.error("RealmsInventoryBackgroundView", "Error fetching character progression: %s", error)
		end)
	else
		profiles_promise = Promise.new()

		local level_experience_progress = 0

		profiles_promise:resolve(level_experience_progress)
	end

	profiles_promise:next(function(level_progress)
		level_progress = level_progress or 0

		self:_set_experience_bar(level_progress, 2)

		self._character_progression_promise = nil
		self._fetching_character_progression = false
		self._dirty_character_list = true
	end):catch(function(error)
		self._character_progression_promise = nil

		Log.error("RealmsInventoryBackgroundView", "Error fetching character progression: %s", error)

		self._fetching_character_progression = false
	end)

	self._character_progression_promise = profiles_promise
end

function RealmsInventoryBackgroundView:_set_experience_bar(experience_fraction, duration)
	local is_nan = experience_fraction ~= experience_fraction
	local experience_fraction_number = not is_nan and experience_fraction or 0

	if duration then
		self._experience_fraction_duration_time = 0
		self._experience_fraction_duration_delay = duration
		self._target_experience_fraction = experience_fraction_number
		experience_fraction_number = 0
	end

	local widgets_by_name = self._widgets_by_name
	local widget = widgets_by_name.character_experience

	widget.content.progress = experience_fraction_number
	self._current_experience_fraction = experience_fraction_number
end

function RealmsInventoryBackgroundView:_update_experience_bar_fill_animation(dt)
	local current_time = self._experience_fraction_duration_time

	if not current_time then
		return
	end

	local anim_duration = self._experience_fraction_duration_delay
	local target_fraction = self._target_experience_fraction

	current_time = current_time + dt

	local time_progress = math.clamp(current_time / anim_duration, 0, 1)
	local anim_progress = math.ease_out_exp(time_progress)
	local anim_fraction = target_fraction * anim_progress

	self:_set_experience_bar(anim_fraction)

	if anim_progress < 1 then
		self._experience_fraction_duration_time = current_time
	else
		self._experience_fraction_duration_time = nil
		self._experience_fraction_duration_delay = nil
	end
end

function RealmsInventoryBackgroundView:_update_equipped_items()
	local player_profile = self._presentation_profile

	if player_profile then
		local loadout = player_profile.loadout
		local preview_profile_equipped_items = self._preview_profile_equipped_items
		local original_equips = self._starting_profile_equipped_items
		local current_equips = self._current_profile_equipped_items

		for slot_name, slot in pairs(ItemSlotSettings) do
			if self:_valid_slot_for_archetype(slot_name) then
				local item = loadout[slot_name]
				local equipped_item = preview_profile_equipped_items[slot_name]

				if item ~= equipped_item then
					preview_profile_equipped_items[slot_name] = item
					original_equips[slot_name] = item
					current_equips[slot_name] = item
				end
			end
		end

		self:_update_presentation_wield_item()
	end
end

function RealmsInventoryBackgroundView:_equip_and_validate_item(slot_name, item, force_update)
	self:_equip_slot_item(slot_name, item, force_update)
	self:_update_loadout_validation()
end

function RealmsInventoryBackgroundView:event_inventory_view_equip_item(slot_name, item, force_update)
	self:_equip_and_validate_item(slot_name, item, force_update)
	self:_auto_save_loadout()
end

function RealmsInventoryBackgroundView:event_change_wield_slot(slot_name)
	self:_set_preview_wield_slot_name(slot_name)
	self:_update_presentation_wield_item()
end

function RealmsInventoryBackgroundView:event_weapon_cosmetic_updated(item)
	if self._destroyed or not WeaponCatalog.is_local_weapon(item) then return end
	local changed = false
	for slot, equipped in pairs(self._preview_profile_equipped_items or {}) do
		if WeaponCatalog.is_local_weapon(equipped) and equipped.source_gear_id == item.source_gear_id then
			local replacement = WeaponCatalog.make_local_weapon_instance(item.__weapon_catalog_entry, slot)
			self._inventory_items[replacement.gear_id] = replacement
			self:_equip_slot_item(slot, replacement, true)
			changed = true
		end
	end
	if changed then
		self:_update_loadout_validation()
		self:_auto_save_loadout()
	end
end

function RealmsInventoryBackgroundView:_equip_slot_item(slot_name, item, force_update)
	local presentation_loadout = self._preview_profile_equipped_items
	local current_loadout = self._current_profile_equipped_items
	local new_item = self:_get_item(item)
	local previous_item = self:_get_item(current_loadout[slot_name])
	local valid_item_change = _is_valid_item_change(new_item, previous_item) or force_update

	if valid_item_change then
		presentation_loadout[slot_name] = new_item

		local player_profile = self._presentation_profile

		if player_profile then
			current_loadout[slot_name] = new_item
		end
	end
end

function RealmsInventoryBackgroundView:_handle_back_pressed()
	if self._context.realms_workspace and self._context.parent then
		self._context.parent:_request_close(false)
		return
	end
	self:_switch_active_view(nil)
	Managers.ui:close_view(self.view_name)
end

function RealmsInventoryBackgroundView:cb_on_close_pressed()
	if self:can_exit() then
		self:_handle_back_pressed()
	end
end

function RealmsInventoryBackgroundView:cb_on_help_pressed()
	local active_view = self._active_view
	local view_instance = Managers.ui:view_instance(active_view)

	view_instance:cb_on_help_pressed()
end

function RealmsInventoryBackgroundView:cb_on_item_stats_toggled()
	local active_view = self._active_view
	local view_instance = Managers.ui:view_instance(active_view)
	local do_save = true

	view_instance:on_item_stats_toggled(nil, do_save)
end

function RealmsInventoryBackgroundView:is_item_stats_toggled()
	local active_view = self._active_view
	local view_instance = Managers.ui:view_instance(active_view)

	return view_instance and view_instance.is_item_stats_toggled and view_instance:is_item_stats_toggled() or false
end

function RealmsInventoryBackgroundView:cb_on_weapon_swap_pressed()
	local slot_name = self._preview_wield_slot_name

	slot_name = slot_name == "slot_primary" and "slot_secondary" or "slot_primary"

	self:_play_sound(UiSoundEvents.weapons_swap)
	self:_set_preview_wield_slot_name(slot_name)
	self:_update_presentation_wield_item()
end

function RealmsInventoryBackgroundView:_setup_top_panel()
	local reference_name = "top_panel"
	local layer = 100

    if self._context.realms_workspace then
        self._top_panel = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/workspace_panel")()
    else
        self._top_panel = self:_add_element(ViewElementMenuPanel, reference_name, layer)
    end

	local player = self._preview_player
	local profile = player:profile()
	local profile_archetype = profile.archetype
	local breed_name = profile_archetype.breed
	local breed = Breeds[breed_name]
	local body_size = breed.body_size
	local is_ogryn_sized = body_size == "ogryn_sized"
	local can_have_companion = not not profile_archetype.companion_breed
	local inventory_view = {
		unlocalized_display_name = mod:localize("realms_tab_prefix") .. Localize("loc_inventory_view_display_name"),
		view_name = "realms_inventory_view",
		update = function(content, style, dt)
			content.hotspot.disabled = not self:is_inventory_synced()

			if not self._is_own_player or self._is_readonly then
				return false
			end

			content.show_warning = self:_has_loadout_slot(self._invalid_slots) or (type(self._missing_content) == "table" and #self._missing_content > 0)
			content.show_modified = self:_has_loadout_slot(self._modified_slots)
		end,
		view_context = {
			tabs = {
				{
					allow_item_hover_information = true,
					is_grid_layout = false,
					telemetry_name = "inventory_view_loadout",
					ui_animation = "loadout_on_enter",
					draw_wallet = self._is_own_player and not self._is_readonly,
					camera_settings = {
						{
							"event_inventory_set_target_camera_offset",
							is_ogryn_sized and 0 or 0.1,
							is_ogryn_sized and -0.25 or 0,
							0
						},
						{
							"event_inventory_set_target_camera_rotation",
							false
						},
						{
							"event_inventory_set_camera_default_focus"
						}
					},
					layout = {
						{
							default_icon = "content/ui/materials/icons/items/weapons/melee/empty",
							loadout_slot = true,
							scenegraph_id = "slot_primary",
							slot_title = "loc_inventory_title_slot_primary",
							widget_type = "item_slot",
							slot = ItemSlotSettings.slot_primary,
							navigation_grid_indices = {
								1,
								1
							},
							item_type = ITEM_TYPES.WEAPON_MELEE,						},
						{
							default_icon = "content/ui/materials/icons/items/weapons/ranged/empty",
							loadout_slot = true,
							scenegraph_id = "slot_secondary",
							slot_title = "loc_inventory_title_slot_secondary",
							widget_type = "item_slot",
							slot = ItemSlotSettings.slot_secondary,
							navigation_grid_indices = {
								2,
								1
							},
							item_type = ITEM_TYPES.WEAPON_RANGED,						},
						{
							display_name = "loc_inventory_loadout_group_attachments",
							scenegraph_id = "slot_attachments_header",
							widget_type = "item_sub_header",
							item_type = ITEM_TYPES.GADGET,
							size = {
								840,
								50
							},
							new_indicator_width_offset = {
								183,
								-20,
								4
							},						},
						{
							default_icon = "content/ui/materials/icons/items/attachments/defensive/empty",
							loadout_slot = true,
							scenegraph_id = "slot_attachment_1",
							slot_title = "loc_inventory_title_slot_attachment_1",
							widget_type = "gadget_item_slot",
							slot = ItemSlotSettings.slot_attachment_1,
							required_level = PlayerProgressionUnlocks.gadget_slot_1,
							navigation_grid_indices = {
								3,
								1
							},
							item_type = ITEM_TYPES.GADGET,						},
						{
							default_icon = "content/ui/materials/icons/items/attachments/tactical/empty",
							loadout_slot = true,
							scenegraph_id = "slot_attachment_2",
							slot_title = "loc_inventory_title_slot_attachment_2",
							widget_type = "gadget_item_slot",
							slot = ItemSlotSettings.slot_attachment_2,
							required_level = PlayerProgressionUnlocks.gadget_slot_2,
							navigation_grid_indices = {
								3,
								2
							},
							item_type = ITEM_TYPES.GADGET,						},
						{
							default_icon = "content/ui/materials/icons/items/attachments/utility/empty",
							loadout_slot = true,
							scenegraph_id = "slot_attachment_3",
							slot_title = "loc_inventory_title_slot_attachment_3",
							widget_type = "gadget_item_slot",
							slot = ItemSlotSettings.slot_attachment_3,
							required_level = PlayerProgressionUnlocks.gadget_slot_3,
							navigation_grid_indices = {
								3,
								3
							},
							item_type = ITEM_TYPES.GADGET,						},
						{
							display_name = "loc_inventory_loadout_group_primary_weapon",
							scenegraph_id = "slot_primary_header",
							widget_type = "item_sub_header",
							item_type = ITEM_TYPES.WEAPON_MELEE,
							size = {
								840,
								50
							},
							new_indicator_width_offset = {
								243,
								-22,
								4
							},						},
						{
							display_name = "loc_inventory_loadout_group_secondary_weapon",
							scenegraph_id = "slot_secondary_header",
							widget_type = "item_sub_header",
							item_type = ITEM_TYPES.WEAPON_RANGED,
							size = {
								840,
								50
							},
							new_indicator_width_offset = {
								211,
								-20,
								4
							},						},
						{
							scenegraph_id = "loadout_frame",
							texture = "content/ui/materials/frames/loadout_main",
							widget_type = "texture",
							size = {
								840,
								840
							}
						},
						{
							scenegraph_id = "loadout_background_1",
							texture = "content/ui/materials/backgrounds/terminal_basic",
							widget_type = "texture",
							size = {
								640,
								380
							},
							color = Color.terminal_grid_background(nil, true)
						},
						{
							scenegraph_id = "loadout_background_2",
							texture = "content/ui/materials/backgrounds/terminal_basic",
							widget_type = "texture",
							size = {
								700,
								320
							},
							color = Color.terminal_grid_background(nil, true)
						}
					}
				}
			}
		}
	}
	local cosmetic_tabs_layout = {
		{
			default_icon = "content/ui/materials/icons/items/gears/head/empty",
			loadout_slot = true,
			scenegraph_id = "slot_gear_head",
			slot_title = "loc_inventory_title_slot_gear_head",
			widget_type = "gear_item_slot",
			slot = ItemSlotSettings.slot_gear_head,
			navigation_grid_indices = {
				1,
				1
			},
			item_type = ITEM_TYPES.GEAR_HEAD,		},
		{
			default_icon = "content/ui/materials/icons/items/gears/arms/empty",
			loadout_slot = true,
			scenegraph_id = "slot_gear_upperbody",
			slot_title = "loc_inventory_title_slot_gear_upperbody",
			widget_type = "gear_item_slot",
			slot = ItemSlotSettings.slot_gear_upperbody,
			navigation_grid_indices = {
				2,
				1
			},
			item_type = ITEM_TYPES.GEAR_UPPERBODY,		},
		{
			default_icon = "content/ui/materials/icons/items/gears/legs/empty",
			loadout_slot = true,
			scenegraph_id = "slot_gear_lowerbody",
			slot_title = "loc_inventory_title_slot_gear_lowerbody",
			widget_type = "gear_item_slot",
			slot = ItemSlotSettings.slot_gear_lowerbody,
			navigation_grid_indices = {
				3,
				1
			},
			item_type = ITEM_TYPES.GEAR_LOWERBODY,		},
		{
			default_icon = "content/ui/materials/icons/items/gears/legs/empty",
			loadout_slot = true,
			scenegraph_id = "slot_gear_extra_cosmetic",
			slot_title = "loc_inventory_title_slot_gear_extra_cosmetic",
			widget_type = "gear_item_slot",
			slot = ItemSlotSettings.slot_gear_extra_cosmetic,
			navigation_grid_indices = {
				1,
				2
			},
			initial_rotation = math.pi,
			item_type = ITEM_TYPES.GEAR_EXTRA_COSMETIC,		},
		{
			default_icon = "content/ui/materials/icons/items/gears/legs/empty",
			loadout_slot = true,
			scenegraph_id = "slot_portrait_frame",
			slot_title = "loc_inventory_title_slot_portrait_frame",
			widget_type = "ui_item_slot",
			slot = ItemSlotSettings.slot_portrait_frame,
			navigation_grid_indices = {
				2,
				2
			},
			item_type = ITEM_TYPES.PORTRAIT_FRAME,		},
		{
			default_icon = "content/ui/materials/icons/items/gears/legs/empty",
			loadout_slot = true,
			scenegraph_id = "slot_insignia",
			slot_title = "loc_inventory_title_slot_insignia",
			widget_type = "ui_item_slot",
			slot = ItemSlotSettings.slot_insignia,
			navigation_grid_indices = {
				3,
				2
			},
			item_type = ITEM_TYPES.CHARACTER_INSIGNIA,		},
		{
			default_icon = "content/ui/materials/icons/items/gears/head/empty",
			loadout_slot = true,
			scenegraph_id = "slot_character_title",
			slot_title = "loc_inventory_title_slot_character_title",
			widget_type = "character_title_item_slot",
			slot = ItemSlotSettings.slot_character_title,
			navigation_grid_indices = {
				4,
				1
			},
			item_type = ITEM_TYPES.CHARACTER_TITLE,		}
	}

	if can_have_companion then
		cosmetic_tabs_layout[#cosmetic_tabs_layout + 1] = {
			default_icon = "content/ui/materials/icons/items/gears/legs/empty",
			loadout_slot = true,
			scenegraph_id = "slot_companion_gear_full",
			slot_title = "loc_inventory_title_slot_companion_gear_full_new",
			widget_type = "gear_item_slot",
			slot = ItemSlotSettings.slot_companion_gear_full,
			item_type = ITEM_TYPES.COMPANION_GEAR_FULL,
			navigation_grid_indices = {
				3,
				1
			},		}
	end

	if not self._is_readonly then
		cosmetic_tabs_layout[#cosmetic_tabs_layout + 1] = {
			default_icon = "content/ui/materials/icons/items/gears/legs/empty",
			display_name = "loc_inventory_title_slot_animation_end_of_round",
			loadout_slot = true,
			scenegraph_id = "button_expressions",
			slot_title = "loc_inventory_title_slot_animation_end_of_round",
			widget_type = "pose_item_slot",
			size = {
				64,
				64
			},
			slot = ItemSlotSettings.slot_animation_end_of_round,
			navigation_grid_indices = {
				6,
				3
			},
			item_type = ITEM_TYPES.END_OF_ROUND,		}
		cosmetic_tabs_layout[#cosmetic_tabs_layout + 1] = {
			animation_event_name_suffix = "_instant",
			default_icon = "content/ui/materials/icons/items/gears/legs/empty",
			disable_rotation_input = false,
			display_name = "loc_inventory_title_slot_animation_emote_1",
			loadout_slot = true,
			scenegraph_id = "button_emote_1",
			slot_title = "loc_inventory_title_slot_animation_emote_1",
			widget_type = "emote_item_slot",
			size = {
				64,
				64
			},
			slot = ItemSlotSettings.slot_animation_emote_1,
			navigation_grid_indices = {
				1,
				3
			},
			animation_event_variable_data = {
				index = "in_menu",
				value = 1
			},
			item_type = ITEM_TYPES.EMOTE,		}
		cosmetic_tabs_layout[#cosmetic_tabs_layout + 1] = {
			animation_event_name_suffix = "_instant",
			default_icon = "content/ui/materials/icons/items/gears/legs/empty",
			disable_rotation_input = false,
			display_name = "loc_inventory_title_slot_animation_emote_2",
			loadout_slot = true,
			scenegraph_id = "button_emote_2",
			slot_title = "loc_inventory_title_slot_animation_emote_2",
			widget_type = "emote_item_slot",
			size = {
				64,
				64
			},
			slot = ItemSlotSettings.slot_animation_emote_2,
			navigation_grid_indices = {
				2,
				3
			},
			animation_event_variable_data = {
				index = "in_menu",
				value = 1
			},
			item_type = ITEM_TYPES.EMOTE,		}
		cosmetic_tabs_layout[#cosmetic_tabs_layout + 1] = {
			animation_event_name_suffix = "_instant",
			default_icon = "content/ui/materials/icons/items/gears/legs/empty",
			disable_rotation_input = false,
			display_name = "loc_inventory_title_slot_animation_emote_3",
			loadout_slot = true,
			scenegraph_id = "button_emote_3",
			slot_title = "loc_inventory_title_slot_animation_emote_3",
			widget_type = "emote_item_slot",
			size = {
				64,
				64
			},
			slot = ItemSlotSettings.slot_animation_emote_3,
			navigation_grid_indices = {
				3,
				3
			},
			animation_event_variable_data = {
				index = "in_menu",
				value = 1
			},
			item_type = ITEM_TYPES.EMOTE,		}
		cosmetic_tabs_layout[#cosmetic_tabs_layout + 1] = {
			animation_event_name_suffix = "_instant",
			default_icon = "content/ui/materials/icons/items/gears/legs/empty",
			disable_rotation_input = false,
			display_name = "loc_inventory_title_slot_animation_emote_4",
			loadout_slot = true,
			scenegraph_id = "button_emote_4",
			slot_title = "loc_inventory_title_slot_animation_emote_4",
			widget_type = "emote_item_slot",
			size = {
				64,
				64
			},
			slot = ItemSlotSettings.slot_animation_emote_4,
			navigation_grid_indices = {
				2,
				3
			},
			animation_event_variable_data = {
				index = "in_menu",
				value = 1
			},
			item_type = ITEM_TYPES.EMOTE,		}
		cosmetic_tabs_layout[#cosmetic_tabs_layout + 1] = {
			animation_event_name_suffix = "_instant",
			default_icon = "content/ui/materials/icons/items/gears/legs/empty",
			disable_rotation_input = false,
			display_name = "loc_inventory_title_slot_animation_emote_5",
			loadout_slot = true,
			scenegraph_id = "button_emote_5",
			slot_title = "loc_inventory_title_slot_animation_emote_5",
			widget_type = "emote_item_slot",
			size = {
				64,
				64
			},
			slot = ItemSlotSettings.slot_animation_emote_5,
			navigation_grid_indices = {
				5,
				3
			},
			animation_event_variable_data = {
				index = "in_menu",
				value = 1
			},
			item_type = ITEM_TYPES.EMOTE,		}
	end

	local inventory_cosmetics_view = {
		unlocalized_display_name = mod:localize("realms_tab_prefix") .. Localize("loc_cosmetics_view_display_name"),
		view_name = "realms_inventory_view",
		update = function(content, style, dt)
			content.hotspot.disabled = not self:is_inventory_synced()

			if not self._is_own_player or self._is_readonly then
				return false
			end

			content.show_warning = self:_has_cosmetic_slot(self._invalid_slots) or (type(self._missing_content) == "table" and #self._missing_content > 0)
			content.show_modified = self:_has_cosmetic_slot(self._modified_slots)
		end,
		view_context = {
			tabs = {
				{
					allow_item_hover_information = true,
					display_name = "tab1",
					draw_wallet = false,
					icon = "content/ui/materials/icons/item_types/outfits",
					is_grid_layout = false,
					telemetry_name = "inventory_view_cosmetics",
					ui_animation = "cosmetics_on_enter",
					camera_settings = {
						{
							"event_inventory_set_cosmetics_target_camera_offset"
						},
						{
							"event_inventory_set_target_camera_rotation",
							false
						},
						{
							"event_inventory_set_camera_default_focus"
						}
					},
					item_hover_information_offset = {
						0
					},
					layout = cosmetic_tabs_layout
				}
			}
		}
	}

	self._views_settings = {
		inventory_view,
		inventory_cosmetics_view
	}

	if self._is_own_player and not self._is_readonly then
		self._views_settings[#self._views_settings + 1] = {
			unlocalized_display_name = mod:localize("weapon_forge_view_display_name"),
			view_name = "realms_weapon_forge_view",
			update = function(content, style, dt)
				content.hotspot.disabled = not self:is_inventory_synced()
			end,
			context = {
				can_exit = true,
				player_mode = true
			},
			view_context = {
				can_exit = true,
				draw_wallet = false,
				player_mode = true,
				camera_settings = {
					{
						"event_inventory_set_camera_default_focus"
					}
				}
			}
		}
		self._views_settings[#self._views_settings + 1] = {
			unlocalized_display_name = mod:localize("workspace_shrine"),
			view_name = "realms_weapon_shrine_view",
			update = function(content, style, dt)
				content.hotspot.disabled = not self:is_inventory_synced()
			end,
			context = { can_exit = true, player_mode = true },
			view_context = {
				can_exit = true,
				draw_wallet = false,
				player_mode = true,
				camera_settings = { { "event_inventory_set_camera_default_focus" } }
			}
		}
	end

	local views_settings = self._views_settings

	for i = 1, #views_settings do
		local settings = views_settings[i]
		local view_name = settings.view_name
		local display_name
		local display_name_loc_key = settings.display_name

		if not display_name_loc_key and settings.unlocalized_display_name then
			display_name = settings.unlocalized_display_name
		else
			if not display_name_loc_key then
				local view_settings = Views[view_name]

				display_name_loc_key = view_settings.display_name
			end

			display_name = Localize(display_name_loc_key)
		end

		local function entry_callback_function()
			self:_on_panel_option_pressed(i)
		end

		local optional_update_function = settings.update
		local cb = callback(entry_callback_function)

		self._top_panel:add_entry(display_name, cb, optional_update_function)
	end

	self._top_panel:set_is_handling_navigation_input(not self._context.realms_workspace)
end

function RealmsInventoryBackgroundView:workspace_children()
	local children = {}
	local views = Managers.ui:active_views()
	for i = #views, 1, -1 do
		local name = views[i]
		local view = Managers.ui:view_instance(name)
		local context = view and view._context
		if name == self._active_view or (view and view._parent == self) or (type(context) == "table" and context.parent == self) then
			children[#children + 1] = name
		end
	end
	return children
end

function RealmsInventoryBackgroundView:can_select_workspace_page(tab)
    local index = WORKSPACE_PANEL_INDEX[tab]
    return self._context.realms_workspace and index and self._top_panel and self._views_settings[index]
        and self:is_inventory_synced() and ((tab ~= "forge" and tab ~= "shrine") or self._is_own_player and not self._is_readonly)
        and self:can_exit() or false
end

function RealmsInventoryBackgroundView:select_workspace_page(tab)
    if not self:can_select_workspace_page(tab) then return false end
    self:_force_select_panel_index(WORKSPACE_PANEL_INDEX[tab])
    return true
end

function RealmsInventoryBackgroundView:_on_panel_option_pressed(index)
	local old_top_panel_selection_index = self._top_panel:selected_index()

	if index == old_top_panel_selection_index then
		return
	end

	local views_settings = self._views_settings
	local old_settings = old_top_panel_selection_index and views_settings[old_top_panel_selection_index]
	local previous_panel_context_changes

	if old_settings and old_settings.leave then
		previous_panel_context_changes = old_settings.leave()
	end

	local settings = views_settings[index]
	local view_name = settings.view_name

	view_name = settings.resolve_function and settings.resolve_function() or view_name

	local new_view_context = table.clone(settings.view_context)
	local view_context = table.merge_recursive(new_view_context, previous_panel_context_changes or {})

	self:_switch_active_view(view_name, view_context)

	if index ~= old_top_panel_selection_index and not index then
		local actieve_view = self._active_view

		if actieve_view and Managers.ui:view_active(actieve_view) then
			Managers.ui:close_view(actieve_view)
		end

		self._active_view = nil
		self._active_view_context = nil
	end

	if not self._using_cursor_navigation then
		self:_play_sound(UiSoundEvents.tab_button_pressed)
	end

	if settings.enter then
		settings.enter()
	end
end

function RealmsInventoryBackgroundView:_can_swap_weapon()
	return true
end

function RealmsInventoryBackgroundView:_force_select_panel_index(index)
	self:_on_panel_option_pressed(index)
	self._top_panel:set_selected_panel_index(index)
end

function RealmsInventoryBackgroundView:_switch_active_view(view_name, additional_context_data)
	if not view_name then
		return
	end

	local active_view = self._active_view

	if not self._pending_workspace_view and active_view == view_name and additional_context_data
		and Managers.ui:view_active(active_view) and not Managers.ui:is_view_closing(active_view)
		and Managers.ui:view_instance(active_view):supports_changeable_context() then
		self._active_view_context.changeable_context = additional_context_data
		return
	end

	self._pending_workspace_view = { name = view_name, context = additional_context_data }
	self:_advance_workspace_view()
end

function RealmsInventoryBackgroundView:_advance_workspace_view()
	local pending = self._pending_workspace_view
	local outgoing = self:workspace_children()[1]
	if outgoing then
		pending.closing = outgoing
		if not Managers.ui:is_view_closing(outgoing) then Managers.ui:close_view(outgoing) end
		return
	end
	self._pending_workspace_view = nil
	self:_open_active_view(pending.name, pending.context)
end

function RealmsInventoryBackgroundView:workspace_view_closed(name)
	if name == self._active_view then
		self._active_view, self._active_view_context = nil, nil
	end
	local pending = self._pending_workspace_view
	if not pending or pending.closing ~= name then return end
	local owner = self._context.parent
	if self.closing_view or (owner and (owner._workspace_closing or owner._closing_views or owner.closing_view)) then
		self._pending_workspace_view = nil
	else
		self:_advance_workspace_view()
	end
end

function RealmsInventoryBackgroundView:_open_active_view(view_name, additional_context_data)
	local context = {
		parent = self,
		player = self._preview_player,
		player_level = self._player_level,
		preview_profile_equipped_items = self._preview_profile_equipped_items,
		current_profile_equipped_items = self._current_profile_equipped_items,
		changeable_context = additional_context_data,
		is_readonly = self._is_readonly
	}

	self._active_view = view_name
	self._active_view_context = context

	self:_ensure_background_for_active_view(view_name)

	if not Managers.ui:view_active(view_name) then
		Managers.ui:open_view(view_name, nil, nil, nil, nil, context)
		local owner = self._context.parent
		if owner and owner.watch_page then owner:watch_page(Managers.ui:view_instance(view_name)) end
	end
end

function RealmsInventoryBackgroundView:_setup_profile_presets()
	if self._profile_presets_element then
		return
	end

	self._profile_presets_element = self:_add_element(RealmsViewElementProfilePresets, "profile_presets", 90, nil, "profile_presets_pivot")
end

function RealmsInventoryBackgroundView:_remove_profile_presets()
	if self._profile_presets_element then
		self:_remove_element("profile_presets")

		self._profile_presets_element = nil
	end
end

function RealmsInventoryBackgroundView:event_on_player_preset_created()
	local snapshot = Storage.prepare_inventory_view_profile(self)
	return snapshot and Storage.add_profile_preset(snapshot, nil, self._rl_preset_id)
end

function RealmsInventoryBackgroundView:event_on_profile_preset_changed(profile_preset, on_preset_deleted)
	if not profile_preset and not on_preset_deleted then
		return
	end

	local player = self._preview_player

	if not player or player.__deleted then
		return
	end

	local resolved = Storage.resolve_loadout(player:profile(), profile_preset or { profile = {} })
	local new_profile = resolved and resolved.profile

	if not new_profile then
		return
	end

	local profile = self._presentation_profile
	if not profile then return end
	self._rl_preset_id = resolved.preset_id

	-- Update the existing profile object in place so views/spawners holding references stay in sync.
	local preview = self._preview_profile_equipped_items or profile.loadout or {}
	table.clear(profile)
	for key, value in pairs(new_profile) do profile[key] = value end
	self._preview_profile_equipped_items = preview

	table.clear(preview)
	table.clear(self._inventory_items)

	for slot_name, item in pairs(new_profile.loadout or {}) do
		preview[slot_name] = item
		if item.gear_id then self._inventory_items[item.gear_id] = item end
	end

	profile.loadout = preview

	local current = self._current_profile_equipped_items

	if not current then
		current = table.clone_instance(preview)
		self._current_profile_equipped_items = current
	end

	table.clear(current)

	for slot_name, item in pairs(preview) do
		current[slot_name] = item
	end

	local starting = self._starting_profile_equipped_items

	if not starting then
		starting = {}
		self._starting_profile_equipped_items = starting
	end

	table.clear(starting)

	for slot_name, item in pairs(preview) do
		starting[slot_name] = item
	end

	self:_update_loadout_validation()
	self:_update_presentation_wield_item()

	if self._active_view == "realms_weapon_forge_view" then
		self._player_spawned = false
	else
		self:_spawn_profile(profile)
	end

	local companion_visibility_changed = self:_check_toggle_companion()
	local selected_index = self._top_panel and self._top_panel:selected_index()

	if companion_visibility_changed and selected_index == 2 then
		Managers.event:trigger("event_inventory_set_cosmetics_target_camera_offset", false, 1.25, math.ease_out_back)
	end

	if profile_preset then Storage.apply_active_on_host({ source = "preset_select", select_workspace = "realms", resolved = resolved }) end
	return resolved
end

function RealmsInventoryBackgroundView:_has_loadout_slot(slots)
	local has_loadout_slot = false

	if slots.slot_primary or slots.slot_secondary or slots.slot_attachment_1 or slots.slot_attachment_2 or slots.slot_attachment_3 then
		has_loadout_slot = true
	end

	return has_loadout_slot
end

function RealmsInventoryBackgroundView:_has_cosmetic_slot(slots)
	local has_cosmetic_slot = false

	if slots.slot_gear_head or slots.slot_gear_upperbody or slots.slot_gear_lowerbody or slots.slot_gear_extra_cosmetic or slots.slot_insignia or slots.slot_portrait_frame or slots.slot_character_title or slots.slot_animation_emote_1 or slots.slot_animation_emote_2 or slots.slot_animation_emote_3 or slots.slot_animation_emote_4 or slots.slot_animation_emote_5 or slots.slot_animation_emote_5 or slots.slot_animation_end_of_round then
		has_cosmetic_slot = true
	end

	return has_cosmetic_slot
end

function RealmsInventoryBackgroundView:_update_missing_warning_marker()
  local invalid, modified, duplicated = self:_validate_loadout(self._current_profile_equipped_items, false)
  self._invalid_slots = table.merge(table.merge({}, invalid), duplicated)
  self._modified_slots = modified
  if self._profile_presets_element then
    self._profile_presets_element:set_current_profile_loadout_status(
      not table.is_empty(invalid) or not table.is_empty(duplicated), not table.is_empty(modified))
  end
end


-- Native cosmetic layouts bind this callback even when no item is marked new.
function RealmsInventoryBackgroundView:remove_new_item_mark() end

function RealmsInventoryBackgroundView:_setup_input_legend()
	self._input_legend_element = self:_add_element(ViewElementInputLegend, "input_legend", 90)

  for _, entry in ipairs(self._definitions.legend_inputs) do
    -- Native definitions are shared. Omit the node-reset legend locally.
    if entry.on_pressed_callback ~= "cb_on_clear_all_talents_pressed" then
      local pressed = entry.on_pressed_callback and callback(self, entry.on_pressed_callback)
      self._input_legend_element:add_entry(entry.display_name, entry.input_action,
        entry.visibility_function, pressed, entry.alignment)
    end
  end
end

function RealmsInventoryBackgroundView:_load_profile(profile)
	if self._loading_profile then
		self._loading_profile_loader:destroy()

		self._loading_profile_loader = nil
		self._loading_profile = nil
	end

	self._item_definitions = MasterItems.get_cached()
	self._profile_loader_index = (self._profile_loader_index or 0) + 1

	local reference_name = self.__class_name .. "_profile_loader_" .. tostring(self._profile_loader_index)
	local character_profile_loader = UiCharacterProfilePackageLoader:new(reference_name, self._item_definitions)

	character_profile_loader:load_profile(profile)

	self._loading_profile = profile
	self._loading_profile_loader = character_profile_loader

	local profile_archetype = profile.archetype
	local breed_name = profile_archetype.breed
	local breed = Breeds[breed_name]
	local body_size = breed.body_size
	local is_ogryn_sized = body_size == "ogryn_sized"
	local camera_position_default_offset = self._camera_position_default_offset

	camera_position_default_offset[1] = is_ogryn_sized and 0 or 0
	camera_position_default_offset[2] = is_ogryn_sized and -1.5 or 0
	camera_position_default_offset[3] = is_ogryn_sized and 0.5 or 0
end

function RealmsInventoryBackgroundView:_setup_inventory_background_world()
	local player = self._preview_player
	local player_profile = player:profile()
	local archetype = player_profile.archetype
	local breed_name = archetype.breed
	local breed = Breeds[breed_name]
	local body_size = breed.body_size
	local default_camera_event_id = string.format("event_register_%s_inventory_default_camera", body_size)

	self[default_camera_event_id] = function(self, camera_unit)
		if self._context then
			self._context.camera_unit = camera_unit
		end

		self._default_camera_unit = camera_unit

		local viewport_name = InventoryBackgroundViewSettings.viewport_name
		local viewport_type = InventoryBackgroundViewSettings.viewport_type
		local viewport_layer = InventoryBackgroundViewSettings.viewport_layer
		local shading_environment = InventoryBackgroundViewSettings.shading_environment

		self._world_spawner:create_viewport(camera_unit, viewport_name, viewport_type, viewport_layer, shading_environment)
		self:_unregister_event(default_camera_event_id)
	end

	self:_register_background_event(default_camera_event_id)

	self._item_camera_by_slot_name = {}

	for slot_name, slot in pairs(ItemSlotSettings) do
		if self:_valid_slot_for_archetype(slot_name) then
			local is_gear = slot.slot_type == "gear"
			local is_body = slot.slot_type == "body"

			if is_gear or is_body then
				local item_camera_event_id = string.format("event_register_%s_%s_inventory_item_camera", body_size, slot_name)

				self[item_camera_event_id] = function(self, camera_unit)
					self._item_camera_by_slot_name[slot_name] = camera_unit

					self:_unregister_event(item_camera_event_id)
				end

				self:_register_background_event(item_camera_event_id)
			end
		end
	end

	self:_register_background_event("event_register_companion_spawn_point")
	self:_register_background_event("event_register_character_spawn_point")

	local world_name = InventoryBackgroundViewSettings.world_name
	local world_layer = InventoryBackgroundViewSettings.world_layer
	local world_timer_name = InventoryBackgroundViewSettings.timer_name

	self._world_spawner = UiWorldSpawner:new(world_name, world_layer, world_timer_name, self.view_name)

	local level_name = InventoryBackgroundViewSettings.level_name

	self._world_spawner:spawn_level(level_name)
	self:_register_background_event("event_inventory_set_target_camera_offset")
	self:_register_background_event("event_inventory_set_cosmetics_target_camera_offset")
	self:_register_background_event("event_inventory_set_target_camera_rotation")
	self:_register_background_event("event_inventory_set_camera_item_slot_focus")
	self:_register_background_event("event_inventory_set_camera_default_focus")
	self:_update_viewport_resolution()
end

function RealmsInventoryBackgroundView:_register_background_event(event_name, function_name)
	if self:_is_event_registered(event_name) then
		self:_unregister_event(event_name)
	end

	self._background_event_names = self._background_event_names or {}
	self._background_event_names[event_name] = true
	self:_register_event(event_name, function_name)
end

function RealmsInventoryBackgroundView:_unregister_background_events()
	local event_names = self._background_event_names

	if not event_names then
		return
	end

	for event_name, _ in pairs(event_names) do
		if self:_is_event_registered(event_name) then
			self:_unregister_event(event_name)
		end
	end

	self._background_event_names = {}
end

function RealmsInventoryBackgroundView:_setup_vendor_background_world(world_params, spawn_character)
	local camera_event_id = world_params.register_camera_event

	self[camera_event_id] = function(instance, camera_unit)
		if instance._context then
			instance._context.camera_unit = camera_unit
		end

		instance._default_camera_unit = camera_unit

		instance._world_spawner:create_viewport(
			camera_unit,
			world_params.viewport_name,
			world_params.viewport_type,
			world_params.viewport_layer,
			world_params.shading_environment
		)
		if world_params == SHRINE_BACKGROUND_WORLD_PARAMS then
			instance._world_spawner:set_listener(world_params.viewport_name)
			instance._world_spawner:play_story("camera_recipe_enter_anim")
		end

		instance:_unregister_event(camera_event_id)
	end

	self:_register_background_event(camera_event_id)
	if spawn_character then
		self:_register_background_event("event_register_character_spawn_point")
	end

	local world_name = world_params.world_name
	local world_layer = world_params.world_layer
	local world_timer_name = world_params.timer_name

	self._world_spawner = UiWorldSpawner:new(world_name, world_layer, world_timer_name, self.view_name)

	local level_name = world_params.level_name

	if level_name then
		self._world_spawner:spawn_level(level_name)
	end

	self:_update_viewport_resolution()
end

function RealmsInventoryBackgroundView:_teardown_background_world()
	self:_unregister_background_events()

	if self._ui_weapon_spawner then
		self._ui_weapon_spawner:destroy()

		self._ui_weapon_spawner = nil
	end

	if self._profile_spawner then
		self._profile_spawner:destroy()

		self._profile_spawner = nil
	end

	if self._world_spawner then
		self._world_spawner:destroy()

		self._world_spawner = nil
	end

	self._player_spawned = false
	self._default_camera_unit = nil
	self._item_camera_by_slot_name = nil
	self._spawn_point_unit = nil
	self._companion_spawn_point_unit = nil

	if self._context then
		self._context.camera_unit = nil
		self._context.spawn_point_unit = nil
		self._context.companion_spawn_point_unit = nil
	end
end

function RealmsInventoryBackgroundView:_switch_background_world(background_name)
	if self._active_background_name == background_name and self._world_spawner then
		return
	end

	self:_teardown_background_world()

	if background_name == BACKGROUND_BRUNT then
		self:_setup_vendor_background_world(BRUNT_BACKGROUND_WORLD_PARAMS, true)
	elseif background_name == BACKGROUND_SHRINE then
		self:_setup_vendor_background_world(SHRINE_BACKGROUND_WORLD_PARAMS, false)
	else
		self:_setup_inventory_background_world()
	end

	self._active_background_name = background_name
end

function RealmsInventoryBackgroundView:_ensure_background_for_active_view(view_name)
	local background_name = view_name == "realms_weapon_forge_view" and BACKGROUND_BRUNT
		or view_name == "realms_weapon_shrine_view" and BACKGROUND_SHRINE or BACKGROUND_INVENTORY

	self:_switch_background_world(background_name)
end

function RealmsInventoryBackgroundView:world_spawner()
	return self._world_spawner
end

function RealmsInventoryBackgroundView:spawn_point_unit()
	return self._spawn_point_unit
end

function RealmsInventoryBackgroundView:companion_spawn_point_unit()
	return self._companion_spawn_point_unit
end

function RealmsInventoryBackgroundView:on_resolution_modified()
	RealmsInventoryBackgroundView.super.on_resolution_modified(self)

	if self._world_spawner then
		self:_update_viewport_resolution()
	end
end

function RealmsInventoryBackgroundView:_update_viewport_resolution()
	self:_force_update_scenegraph()

	local scale = self._render_scale
	local scenegraph = self._ui_scenegraph
	local id = "screen"
	local x_scale, y_scale, w_scale, h_scale = UiScenegraph.get_scenegraph_id_screen_scale(scenegraph, id, scale)

	self._world_spawner:set_viewport_size(w_scale, h_scale)
	self._world_spawner:set_viewport_position(x_scale, y_scale)
end

function RealmsInventoryBackgroundView:event_register_companion_spawn_point(spawn_point_unit)
	self:_unregister_event("event_register_companion_spawn_point")

	self._companion_spawn_point_unit = spawn_point_unit

	if self._context then
		self._context.companion_spawn_point_unit = spawn_point_unit
	end
end

function RealmsInventoryBackgroundView:event_register_character_spawn_point(spawn_point_unit)
	self:_unregister_event("event_register_character_spawn_point")

	self._spawn_point_unit = spawn_point_unit

	if self._context then
		self._context.spawn_point_unit = spawn_point_unit
	end
end

function RealmsInventoryBackgroundView:event_inventory_set_camera_item_slot_focus(slot_name, instant_change)
	local world_spawner = self._world_spawner
	local slot_camera = self._item_camera_by_slot_name[slot_name] or self._default_camera_unit

	world_spawner:interpolate_to_camera(slot_camera, 1, instant_change and 0 or InventoryBackgroundViewSettings.camera_time, math.easeCubic)
end

function RealmsInventoryBackgroundView:event_inventory_set_camera_default_focus(instant_change)
	self._world_spawner:reset_target_camera_fov(instant_change and 0 or InventoryBackgroundViewSettings.camera_time, math.easeCubic)
end

function RealmsInventoryBackgroundView:event_inventory_set_target_camera_rotation(rotation, instant_change)
	self._world_spawner:set_target_camera_rotation(rotation, instant_change and 0 or InventoryBackgroundViewSettings.camera_time, math.easeCubic)
end

function RealmsInventoryBackgroundView:event_inventory_set_target_camera_offset(x, y, z, instant_change)
	self._world_spawner:set_target_camera_offset(x, y, z, instant_change and 0 or InventoryBackgroundViewSettings.camera_time, math.easeCubic)
end

function RealmsInventoryBackgroundView:event_inventory_set_cosmetics_target_camera_offset(instant_change, optional_duration, optional_easing_func)
	local profile = self._presentation_profile
	local profile_archetype = profile.archetype
	local breed_name = profile_archetype.breed
	local breed = Breeds[breed_name]
	local body_size = breed.body_size
	local is_ogryn_sized = body_size == "ogryn_sized"
	local has_companion, _ = self:_has_companion(profile)
	local x = is_ogryn_sized and 0.85 or has_companion and 0.5 or 0.65
	local y = is_ogryn_sized and -0.65 or -0.2
	local z = 0

	self._world_spawner:set_target_camera_offset(x, y, z, instant_change and 0 or optional_duration or InventoryBackgroundViewSettings.camera_time, optional_easing_func or math.easeCubic)
end

function RealmsInventoryBackgroundView:on_exit()
	self._pending_workspace_view = nil
	for _, name in ipairs(self:workspace_children()) do
		if Managers.ui:view_active(name) then Managers.ui:close_view(name, true) end
	end
	self._active_view, self._active_view_context = nil, nil

	if mod:is_enabled() and not self._rl_inventory_initialization_failed then Storage.exit_and_apply_inventory_view(self) end

	self:_unload_portrait_icon()
	self:_unload_portrait_frame(self._ui_renderer)
	self:_unload_insignia(self._ui_renderer)
	if self._talent_icons_package_ids then
		if Managers.data_service and Managers.data_service.talents then
			Managers.data_service.talents:release_icons(self._talent_icons_package_ids)
		end
		self._talent_icons_package_ids = nil
	end
	self:_teardown_background_world()

	RealmsInventoryBackgroundView.super.on_exit(self)
end

function RealmsInventoryBackgroundView:_auto_save_loadout()
	if self._rl_inventory_initialization_failed or not self._rl_preset_id or self._destroyed then return end
	local parent = self._context.realms_workspace and self._context.parent
	if parent and parent._workspace_invalid then return end
	local player = self._preview_player
	if not player or player.__deleted or Managers.player:local_player_safe(1) ~= player
		or player:character_id() ~= self._presentation_profile.character_id then return end
	Storage.save_inventory_view(self)
end

function RealmsInventoryBackgroundView:_has_companion(profile)
  -- Read the applied character for the equipment/cosmetic preview only.
  return ProfileUtils.has_companion(profile)
end

function RealmsInventoryBackgroundView:_check_toggle_companion()
	if self._profile_spawner then
		local profile = self._presentation_profile
		local has_companion, _ = self:_has_companion(profile)

		if has_companion ~= self._profile_spawner:is_companion_showing() then
			self:_spawn_profile(profile, has_companion)

			return true
		end
	end

	return false
end

function RealmsInventoryBackgroundView:can_exit()
	if self:profile_preset_handling_input() then
		return false
	end

	local active_view = self._active_view
	local view_instance = active_view and Managers.ui:view_instance(active_view)

	if view_instance and view_instance.can_exit and not view_instance:can_exit() then
		return false
	end

	return RealmsInventoryBackgroundView.super.can_exit(self)
end

function RealmsInventoryBackgroundView:_handle_input(input_service, dt, t)
	if self._profile_presets_element then
		self:_update_profile_preset_hold_input(input_service, dt)
	end
end

function RealmsInventoryBackgroundView:cb_on_profile_preset_cycle()
	local profile_presets_element = self._profile_presets_element

	if not profile_presets_element or not profile_presets_element:has_active_profile_preset() then
		return
	end

	profile_presets_element:cycle_next_profile_preset()
end

function RealmsInventoryBackgroundView:cb_on_profile_preset_add()
	self._profile_preset_legend_input_pressed_add = true
end

function RealmsInventoryBackgroundView:cb_on_profile_preset_customize()
	self._profile_preset_legend_input_pressed_customize = true
end

function RealmsInventoryBackgroundView:can_add_profile_preset()
	local profile_presets_element = self._profile_presets_element

	if profile_presets_element and profile_presets_element:can_add_profile_preset() then
		return true
	end

	return false
end

function RealmsInventoryBackgroundView:is_preset_costumization_open()
	local profile_presets_element = self._profile_presets_element

	if profile_presets_element and profile_presets_element:is_costumization_open() then
		return true
	end

	return false
end

function RealmsInventoryBackgroundView:can_customize_profile_preset()
	local profile_presets_element = self._profile_presets_element

	if profile_presets_element and profile_presets_element:has_active_profile_preset() then
		return true
	end

	return false
end

function RealmsInventoryBackgroundView:can_cycle_profile_preset()
	local profile_presets_element = self._profile_presets_element

	if profile_presets_element and profile_presets_element:has_profile_presets() then
		return true
	end

	return false
end

function RealmsInventoryBackgroundView:profile_preset_handling_input()
	local profile_presets_element = self._profile_presets_element

	return profile_presets_element and profile_presets_element:handling_input()
end

function RealmsInventoryBackgroundView:_update_profile_preset_hold_input(input_service, dt)
	if self._profile_preset_legend_input_pressed_add or self._profile_preset_legend_input_pressed_customize then
		local profile_presets_element = self._profile_presets_element

		if input_service:get("hotkey_item_profile_preset_input_1_hold") or input_service:get("left_hold") then
			self._profile_preset_input_hold_timer = (self._profile_preset_input_hold_timer or 0) + dt

			if self._profile_preset_legend_input_pressed_customize and profile_presets_element:has_active_profile_preset() and self._profile_preset_input_hold_timer >= 0.75 then
				self._profile_preset_legend_input_pressed_add = false
				self._profile_preset_legend_input_pressed_customize = false
				self._profile_preset_input_hold_timer = 0

				if profile_presets_element then
					profile_presets_element:customize_active_profile_presets()
				end
			end
		elseif self._profile_preset_input_hold_timer and self._profile_preset_input_hold_timer > 0 then
			if self._profile_preset_legend_input_pressed_add and self._profile_preset_input_hold_timer <= 0.25 and profile_presets_element then
				profile_presets_element:cb_add_new_profile_preset()
			end

			self._profile_preset_legend_input_pressed_add = false
			self._profile_preset_legend_input_pressed_customize = false
			self._profile_preset_input_hold_timer = 0
		end
	end
end

function RealmsInventoryBackgroundView:draw(dt, t, input_service, layer)
	if not self:is_inventory_synced() then
		input_service = input_service:null_service()
	end

	RealmsInventoryBackgroundView.super.draw(self, dt, t, input_service, layer)
end

function RealmsInventoryBackgroundView:_draw_widgets(dt, t, input_service, ui_renderer, render_settings)
	RealmsInventoryBackgroundView.super._draw_widgets(self, dt, t, input_service, ui_renderer, render_settings)
end

function RealmsInventoryBackgroundView:update(dt, t, input_service)
	if not self._preview_player or self._preview_player.__deleted then
		self:_handle_back_pressed()

		return
	end

	local profile_preset_handling_input = self:profile_preset_handling_input()
	local active_view = self._active_view
	local view_instance = active_view and Managers.ui:view_instance(active_view)

	if view_instance and view_instance.block_input then
		view_instance:block_input(profile_preset_handling_input)
	end

	self._widgets_by_name.loading.content.visible = not self:is_inventory_synced()

	if not self:is_inventory_synced() then
		input_service = input_service:null_service()
	else
		self:_update_experience_bar_fill_animation(dt)

		if not self._player_spawned and self._spawn_point_unit and self._default_camera_unit then
			local profile = self._presentation_profile

			self:_spawn_profile(profile)

			self._player_spawned = true
		end

		local profile = self._presentation_profile
		local loadout = profile and profile.loadout

		if loadout then
			local frame_item = loadout.slot_portrait_frame
			local frame_item_gear_id = frame_item and frame_item.gear_id

			if frame_item_gear_id ~= self._frame_item_gear_id then
				self._frame_item_gear_id = frame_item_gear_id

				self:_request_player_frame(frame_item, self._ui_renderer)
			end

			local insignia_item = loadout.slot_insignia
			local insignia_item_gear_id = insignia_item and insignia_item.gear_id

			if insignia_item_gear_id ~= self._insignia_item_gear_id then
				self._insignia_item_gear_id = insignia_item_gear_id

				self:_request_player_insignia(insignia_item, self._ui_renderer)
			end

			local title_item = loadout.slot_character_title
			local title_item_gear_id = title_item and title_item.gear_id

			if title_item_gear_id ~= self._title_item_gear_id then
				self._title_item_gear_id = title_item_gear_id

				self:_set_player_profile_title(profile)
			end
		end

		local profile_spawner = self._profile_spawner

		if profile_spawner then
			profile_spawner:update(dt, t, input_service)
		end

		local world_spawner = self._world_spawner

		if world_spawner then
			world_spawner:update(dt, t)
		end
	end

	local pass_input, pass_draw = RealmsInventoryBackgroundView.super.update(self, dt, t, input_service)

	return pass_input, pass_draw
end

function RealmsInventoryBackgroundView:_setup_inventory()
	local player_loadout = self._presentation_profile.loadout
	self._preview_profile_equipped_items = player_loadout
	self._starting_profile_equipped_items = self._context and self._context.starting_profile_equipped_items or table.clone_instance(player_loadout)
	self._current_profile_equipped_items = self._context and self._context.current_profile_equipped_items or table.clone_instance(player_loadout)
	self._widgets_by_name.loading.content.visible = false

	self:_setup_top_panel()
    local index = self._context.realms_workspace and WORKSPACE_PANEL_INDEX[self._context.workspace_tab] or 1
    self:_force_select_panel_index(self._views_settings[index] and index or 1)
	self:_set_player_profile_information(self._preview_player)

	if self._is_own_player and not self._is_readonly then
		self:_setup_profile_presets()
		self:_update_loadout_validation()
	end

	self:_update_equipped_items()
end

function RealmsInventoryBackgroundView:_spawn_profile(profile, is_companion_visible)
	local spawn_point_unit = self._spawn_point_unit
	local world_spawner = self._world_spawner

	if not spawn_point_unit or not world_spawner or not self._default_camera_unit then
		self._player_spawned = false

		return
	end

	local profile_spawner = self._profile_spawner

	if profile_spawner then
		profile_spawner:destroy()

		self._profile_spawner = nil
	end

	local world = self._world_spawner:world()
	local camera = self._world_spawner:camera()
	local unit_spawner = self._world_spawner:unit_spawner()

	profile_spawner = UiProfileSpawner:new("RealmsInventoryBackgroundView", world, camera, unit_spawner)

	local ignored_slots = InventoryBackgroundViewSettings.ignored_slots

	for ii = 1, #ignored_slots do
		local slot_name = ignored_slots[ii]

		profile_spawner:ignore_slot(slot_name)
	end

	local camera_position = ScriptCamera.position(camera)

	camera_position.z = 0

	local spawn_point_unit = self._spawn_point_unit
	local spawn_position = Unit.world_position(spawn_point_unit, 1)
	local spawn_rotation = Unit.world_rotation(spawn_point_unit, 1)
	local selected_archetype = profile.archetype
	local breed_name = selected_archetype.breed
	local inventory_state_machine = selected_archetype.inventory_state_machine
	local has_companion, companion_breed_name = self:_has_companion(profile)

	if is_companion_visible == nil then
		is_companion_visible = has_companion
	end

	local companion_state_machine, companion_animation_event

	if has_companion then
		local companion_breed_settings = Breeds[companion_breed_name]

		companion_state_machine = companion_breed_settings.inventory_state_machine
		companion_animation_event = "idle_inventory"
	end

	local companion_data = {
		position = spawn_position,
		rotation = spawn_rotation,
		state_machine = companion_state_machine,
		animation_event = companion_animation_event,
		ignore = not has_companion
	}

	profile_spawner:spawn_profile(profile, spawn_position, spawn_rotation, nil, inventory_state_machine, nil, nil, nil, nil, nil, nil, nil, companion_data)
	profile_spawner:toggle_companion(is_companion_visible)

	self._profile_spawner = profile_spawner
	self._spawned_profile = profile

	self:_update_presentation_wield_item()
end

function RealmsInventoryBackgroundView:_set_preview_wield_slot_name(slot_name)
	local settings = InventoryBackgroundViewSettings

	if not table.array_contains(settings.allowed_slots, slot_name) then
		slot_name = settings.default_slot
	end

	self._preview_wield_slot_name = slot_name
end

function RealmsInventoryBackgroundView:_update_presentation_wield_item()
	if not self._profile_spawner then
		return
	end

	local slot_name = self._preview_wield_slot_name
	local preview_profile_equipped_items = self._preview_profile_equipped_items
	local presentation_inventory = preview_profile_equipped_items
	local slot_item = presentation_inventory[slot_name]

	self._profile_spawner:wield_slot(slot_name)

	local item_inventory_animation_event = slot_item and slot_item.inventory_animation_event or "inventory_idle_default"

	-- Non-Cryptic human careers use their own inventory state machines, which
	-- do not necessarily contain animation events from Cryptic-exclusive
	-- weapons. Fall back to the default idle animation whenever a non-Cryptic
	-- human is previewing a Cryptic-exclusive weapon so the profile spawner
	-- cannot crash.
	local spawned_profile = self._spawned_profile
	local archetype = spawned_profile and spawned_profile.archetype

	if archetype and archetype.breed == "human" and archetype.name ~= "cryptic" then
		local item_archetypes = type(slot_item.archetypes) == "table" and slot_item.archetypes or {}
		local item_breeds = type(slot_item.breeds) == "table" and slot_item.breeds or {}
		local function is_cryptic_only(list)
			if #list == 0 then
				return false
			end

			for i = 1, #list do
				if list[i] ~= "cryptic" then
					return false
				end
			end

			return true
		end

		local is_cryptic_exclusive_weapon = is_cryptic_only(item_archetypes) or is_cryptic_only(item_breeds)

		if is_cryptic_exclusive_weapon then
			item_inventory_animation_event = "inventory_idle_default"
		end
	end

	if item_inventory_animation_event then
		self._profile_spawner:assign_animation_event(item_inventory_animation_event)
	end
end

function RealmsInventoryBackgroundView:start_present_item(item)
	if self._ui_weapon_spawner then
		self._ui_weapon_spawner:destroy()

		self._ui_weapon_spawner = nil
	end

	local world_spawner = self._world_spawner
	local world = world_spawner:world()
	local camera = world_spawner:camera()
	local unit_spawner = world_spawner:unit_spawner()
	local spawn_position = self:_get_spawn_position()
	local spawn_rotation = Quaternion.axis_angle(Vector3.up(), math.pi / 2)
	local previewer_reference_name = self._reference_name
	local ui_weapon_spawner = UiWeaponSpawner:new(previewer_reference_name, world, camera, unit_spawner)

	ui_weapon_spawner:start_presentation(item, spawn_position, spawn_rotation, nil, nil, true, nil, nil)

	local ignore_spin_randomness = true

	ui_weapon_spawner:activate_auto_spin(ignore_spin_randomness)

	self._ui_weapon_spawner = ui_weapon_spawner
end

function RealmsInventoryBackgroundView:stop_presenting_current_item()
	if self._ui_weapon_spawner then
		self._ui_weapon_spawner:destroy()

		self._ui_weapon_spawner = nil
	end
end

function RealmsInventoryBackgroundView:set_item_position(position)
	if self._ui_weapon_spawner then
		self._ui_weapon_spawner:set_position(position)
	end
end


function RealmsInventoryBackgroundView:_inventory_initialization_failed(stage, reason)
	if self._destroyed then return end
	self._rl_inventory_initialization_failed = true
	self._inventory_synced = false
	local message = type(reason) == "table" and reason.message or reason
	mod:error("RL inventory initialization failed: stage=%s error=%s", stage, tostring(message))
	if type(reason) == "table" and reason.__traceback then mod:error("%s", reason.__traceback) end
	Managers.event:trigger("event_add_notification_message", "alert", {
		text = stage == "inventory_fetch" and Localize("loc_popup_description_backend_error")
			or mod:localize("inventory_local_initialization_failed")
	})
	self:cb_on_close_pressed()
end

function RealmsInventoryBackgroundView:_fetch_inventory_items()
	local ok, resolved = true, self._context and self._context.resolved
	if resolved then
		self._context.resolved = nil
	else
		ok, resolved = pcall(Storage.resolve_active_loadout, self._preview_player:profile())
	end
	if not ok or not resolved then
		self:_inventory_initialization_failed("local_init", resolved or "RL profile unavailable")
		return
	end
	local profile = resolved.profile
	self._rl_preset_id = resolved.preset_id
	self._presentation_profile = profile
	for _, item in pairs(profile.loadout or {}) do
		if item.gear_id then self._inventory_items[item.gear_id] = item end
	end
	self._inventory_synced = true
end

function RealmsInventoryBackgroundView:_validate_loadout(loadout, read_only)
	local invalid_slots = {}
	local modified_slots = {}
	local duplicated_slots = {}


	if not self._is_own_player or self._is_readonly then
		return invalid_slots, modified_slots, duplicated_slots
	end

	for slot_name, slot_data in pairs(ItemSlotSettings) do
		if not self:_valid_slot_for_archetype(slot_name) then
			-- block empty
		else
			local item_data = loadout[slot_name]
			local item = self:_get_item(item_data)
			local item_gear_id = item and item.gear_id
			local fallback_item = MasterItems.find_fallback_item(slot_name)

			if not item or item and not item.always_owned and fallback_item and item.name == fallback_item.name then
				invalid_slots[slot_name] = true
			else
				for checked_slot_name, checked_load_data in pairs(loadout) do
					local checked_gear_id = type(checked_load_data) == "table" and checked_load_data.gear_id or type(checked_load_data) == "string" and checked_load_data

					if checked_gear_id == item_gear_id and checked_slot_name ~= slot_name and not invalid_slots[slot_name] and (not ALLOWED_DUPLICATE_SLOTS[checked_slot_name] or not ALLOWED_DUPLICATE_SLOTS[slot_name]) then
						duplicated_slots[checked_slot_name] = true

						goto label_156_0
					end
				end

				local player = self._preview_player
				local profile = player:profile()

				if item then
					local compatible_profile

					if item.__local_weapon == true or item.__local_attachment == true or CosmeticCatalog.is_local_item(item) then
						-- Local catalog entries were filtered when selected.
						compatible_profile = true
					else
						compatible_profile = Items.is_item_compatible_with_profile(item, profile)
					end

					if not compatible_profile then
						invalid_slots[slot_name] = true
					end
				end
			end
		end

		::label_156_0::
	end

	for slot in pairs(invalid_slots) do
		if not loadout[slot] and ALLOWED_EMPTY_SLOTS[slot] then
			invalid_slots[slot] = nil
		end
	end

	if not read_only then
		self._invalid_slots = invalid_slots
		self._modified_slots = modified_slots
		self._duplicated_slots = duplicated_slots
	end

	return invalid_slots, modified_slots, duplicated_slots
end


function RealmsInventoryBackgroundView:is_inventory_synced()
	return self._inventory_synced == nil
end

function RealmsInventoryBackgroundView:_get_inventory_item_by_id(gear_id)
	if not gear_id then
		return
	end

	return self._inventory_items[gear_id]
end

function RealmsInventoryBackgroundView:_update_loadout_validation()
	if self._profile_presets_element then
		self._profile_presets_element:sync_profiles_states()
	end

	self:_update_missing_warning_marker()
end

function RealmsInventoryBackgroundView:_get_item(item_data)
	if not item_data then
		return
	end

	if type(item_data) == "table" and (item_data.__local_weapon == true or item_data.__local_attachment == true or CosmeticCatalog.is_local_item(item_data)) then
		return item_data
	end

	local gear_id = type(item_data) == "table" and math.is_uuid(item_data.gear_id) and item_data.gear_id or type(item_data) == "string" and math.is_uuid(item_data) and item_data
	local item = gear_id and self:_get_inventory_item_by_id(gear_id) or type(item_data) == "table" and item_data.always_owned and item_data or type(item_data) == "string" and MasterItems.get_item(item_data)

	return item or nil
end

function ui_owner._ensure_background_compat()
    local names = get_mod("LoadoutNames")
    if names and not ui_owner._background_names_installed then
        ui_owner._realms_loadoutnames_background_class = RealmsInventoryBackgroundView
        local applied = ui_owner:io_dofile("realms_loadout/scripts/mods/realms_loadout/loadoutnames_compat")
        ui_owner._realms_loadoutnames_background_class = nil
        ui_owner._background_names_installed = applied == true
    end
end
ui_owner._ensure_background_compat()

ui_owner._ui_class_RealmsInventoryBackgroundView = RealmsInventoryBackgroundView
return RealmsInventoryBackgroundView


