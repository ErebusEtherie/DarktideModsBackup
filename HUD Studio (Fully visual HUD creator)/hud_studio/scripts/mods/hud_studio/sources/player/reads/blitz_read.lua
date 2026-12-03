---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_blitz_read then
	return mod.hud_studio_player_blitz_read
end

local MasterItems = mod:core(mod.hud_studio_master_items, "sources/master_items")
local LoadoutCache = mod:core(mod.hud_studio_player_loadout_cache, "sources/player/cache/loadout_cache")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local WeaponTemplates = mod:original_require("scripts/settings/equipment/weapon_templates/weapon_templates")
local AbilityTemplates = mod:original_require("scripts/settings/ability/ability_templates/ability_templates")
local Player = mod.dl.player

local rawget = rawget
local master_items_all, player_extensions, loadout_cache_item = MasterItems.all, Player.extensions, LoadoutCache.item

local ABILITY_SLOT = WieldedSlot.BLITZ

local DEFAULT_BLITZ_ICON_SMALL = "content/ui/materials/hud/icons/party_throwable"

---@type table<string, table|false>
local item_by_name = {}

---@param inventory_item_name string | nil
---@return table | nil
local function master_item(inventory_item_name)
	if not inventory_item_name then
		return nil
	end
	local cached = item_by_name[inventory_item_name]
	if cached ~= nil then
		return cached or nil
	end

	local items = master_items_all()
	local item = items and items[inventory_item_name] or nil

	if item then
		item_by_name[inventory_item_name] = item
	end
	return item
end

local Blitz = {}

---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
---@param inventory_item_name string | nil the master item the ability config names
---@return table | nil item
function Blitz.item(player, unit, inventory_item_name)

	local visual_loadout = unit and player_extensions(unit, "visual_loadout_system")
	return loadout_cache_item(player, visual_loadout, ABILITY_SLOT) or master_item(inventory_item_name)
end

---@param item table | nil
---@param config table | nil   the ability's PlayerAbilities config
---@return string | nil
function Blitz.icon_small(item, config)

	local weapon_template_name = item and item.weapon_template
	local weapon_template = weapon_template_name and rawget(WeaponTemplates, weapon_template_name)
	local ability_template_name = config and config.ability_template
	local ability_template = ability_template_name and rawget(AbilityTemplates, ability_template_name)
	return weapon_template and weapon_template.hud_icon_small
		or config and config.hud_icon_small
		or ability_template and ability_template.hud_icon_small
		or config and DEFAULT_BLITZ_ICON_SMALL
		or nil
end

mod.hud_studio_player_blitz_read = Blitz
return Blitz
