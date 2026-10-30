---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_equipment then
	return mod.hud_studio_player_equipment
end

local Player = mod.dl.player
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local LoadoutCache = mod:core(mod.hud_studio_player_loadout_cache, "sources/player/cache/loadout_cache")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local Localize = mod:core(mod.hud_studio_source_localize, "sources/localize")
local WeaponTemplates = mod:original_require("scripts/settings/equipment/weapon_templates/weapon_templates")

local MELEE_SLOT = WieldedSlot.MELEE
local RANGED_SLOT = WieldedSlot.RANGED

---@type PlayerField
local Field = {
	fields = {
		equipment = {
			melee_id = DataTypes.id_field("weapon_melee", "id of the melee weapon"),
			melee_name = DataTypes.field("string", "display name of the melee weapon"),

			ranged_id = DataTypes.id_field("weapon_ranged", "id of the ranged weapon"),
			ranged_name = DataTypes.field("string", "display name of the ranged weapon"),

			melee_icon = DataTypes.field("material", " path of material to melee weapon icon"),
			ranged_icon = DataTypes.field("material", "path of material to ranged weapon icon"),
			ammo_icon = DataTypes.field("material", "path of material to the weapon's ammo counter icon"),
		},
	},
	sections = {
		{ id = "id", label = "ID" },
		{ id = "current", label = "Currently Equipped" },
		{ id = "charge", label = "Charge" },
		{ id = "special", label = "Special Charges / Alt Mode" },
		{ id = "overheat", label = "Overheat" },
		{ id = "icons", label = "Icons" },
		{ id = "ammo", label = "Reserve Ammo" },
		{ id = "mag", label = "Magazine" },
		{ id = "reload", label = "Reload" },
		{ id = "misc", label = "Misc." },
	},
	field_meta = {
		["equipment.melee_id"] = { section = "id" },
		["equipment.ranged_id"] = { section = "id" },
		["equipment.melee_name"] = { section = "id" },
		["equipment.ranged_name"] = { section = "id" },
		["equipment.melee_icon"] = { section = "icons" },
		["equipment.ranged_icon"] = { section = "icons" },
		["equipment.ammo_icon"] = { section = "icons" },
	},
}

---@param item table | nil
---@return string | nil
local function ammo_icon(item)
	local weapon_template = item and item.weapon_template and rawget(WeaponTemplates, item.weapon_template)
	local hud_configuration = weapon_template and weapon_template.hud_configuration
	return hud_configuration and hud_configuration.hud_ammo_icon
end

local NAME_PARTS = { "loc_weapon_pattern_", "loc_weapon_mark_", "loc_weapon_family_" }

---@type table<string, table>
local name_memo = {}

---@param weapon_id string | nil   weapon template id, e.g. "autogun_p1_m1"
---@return string | nil
local function weapon_name(weapon_id)
	if not weapon_id then
		return nil
	end
	local memo = name_memo[weapon_id]
	if not memo then
		memo = {}
		name_memo[weapon_id] = memo
	end
	local changed = false
	local any = false
	for index = 1, 3 do
		local prefix = NAME_PARTS[index]

		local part = Localize.game(prefix .. weapon_id)
			or Localize.game(prefix .. weapon_id:gsub("_m%d+$", "_m1"))
		if part ~= memo[index + 1] then
			memo[index + 1] = part
			changed = true
		end
		any = any or part ~= nil
	end
	if changed then
		local words = {}
		for index = 2, 4 do
			words[#words + 1] = memo[index]
		end
		memo[1] = any and table.concat(words, " ") or nil
	end
	return memo[1]
end

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local e = values.equipment or {}
	values.equipment = e

	local visual_loadout_system = unit and Player.extensions(unit, "visual_loadout_system")
	local item_melee = LoadoutCache.item(player, visual_loadout_system, MELEE_SLOT)
	local item_ranged = LoadoutCache.item(player, visual_loadout_system, RANGED_SLOT)

	e.melee_id = item_melee and item_melee.weapon_template
	e.ranged_id = item_ranged and item_ranged.weapon_template
	e.melee_name = weapon_name(e.melee_id)
	e.ranged_name = weapon_name(e.ranged_id)
	e.melee_icon = item_melee and (item_melee.hud_icon or item_melee.icon)
	e.ranged_icon = item_ranged and (item_ranged.hud_icon or item_ranged.icon)

	e.ammo_icon = ammo_icon(item_melee) or ammo_icon(item_ranged)
end

mod.hud_studio_player_equipment = Field
return Field
