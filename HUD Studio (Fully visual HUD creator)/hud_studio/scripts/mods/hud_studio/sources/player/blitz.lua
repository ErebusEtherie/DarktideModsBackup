---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_blitz then
	return mod.hud_studio_player_blitz
end

local Ability = mod:core(mod.hud_studio_player_ability_read, "sources/player/reads/ability_read")
local MasterItems = mod:core(mod.hud_studio_master_items, "sources/master_items")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local LoadoutCache = mod:core(mod.hud_studio_player_loadout_cache, "sources/player/cache/loadout_cache")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local WeaponTemplates = mod:original_require("scripts/settings/equipment/weapon_templates/weapon_templates")
local AbilityTemplates = mod:original_require("scripts/settings/ability/ability_templates/ability_templates")
local Player = mod.dl.player

local ABILITY_ID = "grenade_ability"

local ABILITY_SLOT = WieldedSlot.BLITZ

local DEFAULT_BLITZ_ICON = "content/ui/materials/icons/abilities/throwables/default"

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

	local items = MasterItems.all()
	local item = items and items[inventory_item_name] or nil

	if item then
		item_by_name[inventory_item_name] = item
	end
	return item
end

local scratch = {}

---@type PlayerField
local Field = {
	fields = {
		blitz = {
			id = DataTypes.id_field("ability", "raw ability key, e.g. zealot_throwing_knives"),

			icon = DataTypes.field("material", "path of material to blitz icon"),
			icon_small = DataTypes.field(
				"material",
				"path of material to blitz icon (small), as on the vanilla team panel"
			),
		},
	},
	sections = {
		{ id = "id", label = "ID" },
		{ id = "icon", label = "Icon" },
		{ id = "state", label = "State" },
		{ id = "charges", label = "Charges" },
	},
	field_meta = {
		["blitz.id"] = { section = "id" },
		["blitz.icon"] = { section = "icon" },
		["blitz.icon_small"] = { section = "icon" },
	},
}

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local blitz = values.blitz or {}
	values.blitz = blitz

	local ability, config = Ability.read_config(unit, ABILITY_ID, scratch, player)

	local visual_loadout = unit and Player.extensions(unit, "visual_loadout_system")
	local item = LoadoutCache.item(player, visual_loadout, ABILITY_SLOT) or master_item(ability.inventory_item_name)
	blitz.id = ability.id
	blitz.icon = (item and item.hud_icon or ability.icon ~= DEFAULT_BLITZ_ICON and ability.icon or ability.icon)

	local weapon_template_name = item and item.weapon_template
	local weapon_template = weapon_template_name and rawget(WeaponTemplates, weapon_template_name)
	local ability_template_name = config and config.ability_template
	local ability_template = ability_template_name and rawget(AbilityTemplates, ability_template_name)
	blitz.icon_small = weapon_template and weapon_template.hud_icon_small
		or config and config.hud_icon_small
		or ability_template and ability_template.hud_icon_small
		or config and DEFAULT_BLITZ_ICON_SMALL
		or nil
end

mod.hud_studio_player_blitz = Field
return Field
