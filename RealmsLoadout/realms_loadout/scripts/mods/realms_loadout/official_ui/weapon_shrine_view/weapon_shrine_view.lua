local ui_owner = get_mod("realms_loadout")

if ui_owner._ui_class_RealmsWeaponShrineView then
	return ui_owner._ui_class_RealmsWeaponShrineView
end

require("realms_loadout/scripts/mods/realms_loadout/official_ui/weapon_forge_view/weapon_forge_view")

local ItemGridViewBase = require("scripts/ui/views/item_grid_view_base/item_grid_view_base")
local init_grid = require("realms_loadout/scripts/mods/realms_loadout/official_ui/private_grid_init")
local CraftingModifyView = require("scripts/ui/views/crafting_mechanicus_modify_view/crafting_mechanicus_modify_view")
local CraftingDefinitions = require("scripts/ui/views/crafting_mechanicus_modify_view/crafting_mechanicus_modify_view_definitions")
local ForgeDefinitions = require("scripts/ui/views/credits_goods_vendor_view/credits_goods_vendor_view_definitions")
local ItemSlotSettings = require("scripts/settings/item/item_slot_settings")
local WeaponCatalog = require("realms_loadout/scripts/mods/realms_loadout/weapon_catalog")
local AttachmentCatalog = require("realms_loadout/scripts/mods/realms_loadout/attachment_catalog")
local Storage = require("realms_loadout/scripts/mods/realms_loadout/storage")
local mod = get_mod("realms_loadout")
local RealmsWeaponShrineView = class("RealmsWeaponShrineView", "RealmsWeaponForgeView")
local ShrineDefinitions = table.shallow_copy(ForgeDefinitions)

ShrineDefinitions.scenegraph_definition = table.shallow_copy(ForgeDefinitions.scenegraph_definition)
for _, name in ipairs({ "item_grid_pivot", "grid_tab_panel", "grid_tab_panel_background" }) do
	ShrineDefinitions.scenegraph_definition[name] = CraftingDefinitions.scenegraph_definition[name]
end
ShrineDefinitions.widget_definitions = table.shallow_copy(ForgeDefinitions.widget_definitions)
ShrineDefinitions.widget_definitions.tabs_background = CraftingDefinitions.widget_definitions.tabs_background
ShrineDefinitions.grid_settings = table.clone_instance(CraftingDefinitions.grid_settings)
-- This page is hosted by RL's inventory view, not the native CraftingView.
-- Keep Hadron's grid appearance and controls, but give the grid its own GUI
-- instead of borrowing a renderer that changes with the RL background world.
ShrineDefinitions.grid_settings.use_parent_ui_renderer = false

local function draft_slots(selected, count)
	local slots = {}

	for i = 1, count do
		local value = selected and selected[i]
		slots[i] = value and table.clone_instance(value) or { id = nil, rarity = 0 }
	end

	return slots
end

local function set_save_button_text(view, localization_key)
	local button = view._widgets_by_name and view._widgets_by_name.purchase_button

	if button then
		local text = Utf8.upper(mod:localize(localization_key))
		button.content.original_text = text
		button.content.text = text
	end
end

function RealmsWeaponShrineView:init(settings, context)
	self._is_readonly = context.is_readonly
	self._parent = context.parent
	init_grid(self, ShrineDefinitions, settings, context)
end

function RealmsWeaponShrineView:on_enter()
	RealmsWeaponShrineView.super.on_enter(self)
	self._item_grid:update_dividers("content/ui/materials/frames/item_list_top_hollow", {
		652, 118
	}, { 0, -88, 200 }, "content/ui/materials/frames/item_info_lower", nil, nil)

	set_save_button_text(self, "shrine_save_button")
end

function RealmsWeaponShrineView:_setup_item_grid()
	local widgets = self._widgets_by_name
	widgets.title_text.content.visible = false
	widgets.description_text.content.visible = false
	widgets.divider.content.visible = false
	return ItemGridViewBase._setup_item_grid(self)
end

function RealmsWeaponShrineView:present_grid_layout(layout, on_present_callback)
	return ItemGridViewBase.present_grid_layout(self, layout, on_present_callback)
end

-- Use the same native item cards as Hadron's select-item screen, not Brunt's
-- price-bearing goods cards. The centre/right editing components stay Forge's.
function RealmsWeaponShrineView:_build_forge_weapon_layout()
	local player = self._preview_player or Managers.player:local_player(1)
	local profile = player and player:profile()
	local layout = {}
	local seen = {}

	if not profile then
		return layout
	end

	for _, slot_name in ipairs({ "slot_primary", "slot_secondary" }) do
		local items = WeaponCatalog.local_instances(profile, slot_name)

		for i = 1, #items do
			local item = items[i]
			local source_gear_id = item and item.source_gear_id

			if source_gear_id and not seen[source_gear_id] then
				seen[source_gear_id] = true
				layout[#layout + 1] = {
					widget_type = "item",
					item = item,
					slot = ItemSlotSettings[slot_name],
					filter_slots = item.slots,
				}
			end
		end
	end

	return layout
end

function RealmsWeaponShrineView:_build_forge_attachment_layout()
	local player = self._preview_player or Managers.player:local_player(1)
	local profile = player and player:profile()
	local layout = {}

	if not profile then
		return layout
	end

	local items = AttachmentCatalog.local_instances(profile)

	for i = 1, #items do
		local item = items[i]
		local slot_name = item.slots and item.slots[1]

		if slot_name and ItemSlotSettings[slot_name] then
			layout[#layout + 1] = {
				widget_type = "item",
				item = item,
				slot = ItemSlotSettings[slot_name],
				filter_slots = item.slots,
			}
		end
	end

	return layout
end

function RealmsWeaponShrineView:_setup_menu_tabs()
	return CraftingModifyView._setup_menu_tabs(self, table.clone_instance(CraftingDefinitions.item_category_tabs_content))
end

function RealmsWeaponShrineView:_setup_sort_options()
	return CraftingModifyView._setup_sort_options(self)
end

function RealmsWeaponShrineView:_preview_item(item)
	if self._weapon_stats then
		self._weapon_stats:stop_presenting()
	end

	self._previewed_item = item
	self._forge_preview_item = nil

	if not item then
		return
	end

	local player = self._preview_player or Managers.player:local_player(1)
	local profile = player and player:profile()
	local source_gear_id = item.source_gear_id
	local is_attachment = item.__local_attachment == true
	local catalog = profile and (is_attachment and AttachmentCatalog.ensure_catalog(profile) or WeaponCatalog.ensure_catalog(profile))
	local entry = catalog and catalog.by_source and catalog.by_source[source_gear_id]

	if not entry then
		mod:warning("RL shrine cannot find local item %s", tostring(source_gear_id))
		return
	end

	local slot_name = item.slots and item.slots[1]
	local preview_item = is_attachment and AttachmentCatalog.make_local_attachment_instance(table.clone_instance(entry))
		or WeaponCatalog.make_local_weapon_instance(table.clone_instance(entry), slot_name)

	if not preview_item then
		return
	end

	local uncapped = mod:get("allow_uncapped_weapon_stats")
	local slot_count = uncapped and WeaponCatalog.MAX_MODIFIER_SLOTS
		or is_attachment and math.max(3, #(preview_item.perks or {}))
		or math.max(2, #(preview_item.perks or {}), #(preview_item.traits or {}))
	local innate_trait = is_attachment and preview_item.traits and preview_item.traits[1]
	local stat_cap = math.max(uncapped and 1 or 0.8, innate_trait and tonumber(innate_trait.value) or 0)

	for i = 1, #(preview_item.base_stats or {}) do
		stat_cap = math.max(stat_cap, tonumber(preview_item.base_stats[i].value) or 0)
	end

	preview_item.__forge_perk_slots = draft_slots(preview_item.perks, slot_count)
	preview_item.__forge_stat_cap = stat_cap
	self._forge_preview_item = preview_item
	self:_set_forge_weapon_stats_visible(true)
	set_save_button_text(self, is_attachment and "shrine_save_attachment_button" or "shrine_save_button")

	if is_attachment then
		self:_set_forge_perks_grid_height(970)

		if self._forge_trait_inventory and self._forge_trait_inventory.hide then
			self._forge_trait_inventory:hide()
		end
	else
		preview_item.__forge_trait_slots = draft_slots(preview_item.traits, slot_count)
		self:_set_forge_perks_grid_height(self._forge_perks_height or 550)
		self:_restore_forge_trait_inventory_position()

		if self._forge_trait_inventory and self._forge_trait_inventory.show then
			self._forge_trait_inventory:show()
		end
	end

	local ok, err = xpcall(function()
		self._weapon_stats:present_item(preview_item, { hide_source = true })
	end, function(message)
		return debug.traceback(tostring(message), 2)
	end)

	if not ok then
		mod:warning("RL shrine failed to present item stats: %s", tostring(err))
		self._weapon_stats:stop_presenting()
	end

	self:_present_forge_perks(preview_item)

	if not is_attachment then
		self:_present_forge_trait_inventory(preview_item)
	end
end

function RealmsWeaponShrineView:cb_on_obtain_pressed()
	local preview_item = self._forge_preview_item
	local player = self._preview_player or Managers.player:local_player(1)
	local profile = player and player:profile()
	local is_attachment = preview_item and preview_item.__local_attachment == true
	local error_key = is_attachment and "shrine_attachment_save_error" or "shrine_save_error"

	if not preview_item or not profile then
		mod:notify(mod:localize(error_key))
		return
	end

	local update_item = is_attachment and AttachmentCatalog.update_local_attachment or WeaponCatalog.update_local_weapon
	local ok, updated_item, save_error = pcall(update_item, profile, preview_item.source_gear_id, preview_item)

	if not ok or not updated_item then
		mod:warning("RL shrine save failed: %s", tostring(ok and save_error or updated_item))
		mod:notify(mod:localize(error_key))
		return
	end

	for i = 1, #self._offer_items_layout do
		local layout_item = self._offer_items_layout[i].item

		if layout_item and layout_item.source_gear_id == updated_item.source_gear_id then
			self._offer_items_layout[i].item = updated_item
		end
	end

	local parent = self._parent
	local equipped = parent and parent._preview_profile_equipped_items
	local equipped_changed = false

	for slot_name, current in pairs(equipped or {}) do
		if current and (is_attachment and current.__local_attachment or not is_attachment and current.__local_weapon)
			and current.source_gear_id == updated_item.source_gear_id then
			local replacement = is_attachment and AttachmentCatalog.make_local_attachment_instance(updated_item.__attachment_catalog_entry)
				or WeaponCatalog.make_local_weapon_instance(updated_item.__weapon_catalog_entry, slot_name)
			parent:_equip_slot_item(slot_name, replacement, true)
			equipped_changed = true
		end
	end

	if equipped_changed then
		parent:_update_loadout_validation()
		parent:_auto_save_loadout()
	end

	self:_preview_item(updated_item)
	local notice = is_attachment and "shrine_attachment_save_success" or "shrine_save_success"

	if equipped_changed then
		if is_attachment then
			notice = Storage.realms_profile_changes_allowed() and "shrine_attachment_save_submitted" or "shrine_attachment_save_local_only"
		else
			notice = Storage.realms_profile_changes_allowed() and "shrine_save_submitted" or "shrine_save_local_only"
		end
	end

	mod:notify(mod:localize(notice))
end

ui_owner._ui_class_RealmsWeaponShrineView = RealmsWeaponShrineView
return RealmsWeaponShrineView
