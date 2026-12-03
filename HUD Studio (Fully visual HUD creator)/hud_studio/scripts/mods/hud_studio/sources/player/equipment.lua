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

local player_extensions, loadout_item, localize_game = Player.extensions, LoadoutCache.item, Localize.game
local read_wielded_slot = WieldedSlot.read
local rawget, table_concat = rawget, table.concat

local MELEE_SLOT = WieldedSlot.MELEE
local RANGED_SLOT = WieldedSlot.RANGED

---@param item table | nil
---@return string | nil
local function ammo_icon(item)
	local weapon_template = item and item.weapon_template and rawget(WeaponTemplates, item.weapon_template)
	local hud_configuration = weapon_template and weapon_template.hud_configuration
	return hud_configuration and hud_configuration.hud_ammo_icon
end

---@type LeafOption[]
local WEAPON_OPTIONS = { { id = "weapon", choices = { "wielded", "melee", "ranged" }, default = "wielded" } }

---@param group table
---@param options table<string, string>
---@return string|nil
local function resolve_icon(group, options)
	local weapon = options.weapon
	if weapon == "melee" then
		return group._melee_icon
	elseif weapon == "ranged" then
		return group._ranged_icon
	end
	return group.icon
end

local NAME_PARTS ={ "loc_weapon_pattern_", "loc_weapon_mark_", "loc_weapon_family_" }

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

		local part = localize_game(prefix .. weapon_id) or localize_game(prefix .. weapon_id:gsub("_m%d+$", "_m1"))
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
		memo[1] = any and table_concat(words, " ") or nil
	end
	return memo[1]
end

---@type PlayerField
local Field = {
	fields = {
		equipment = {
			melee_id = DataTypes.id("weapon_melee", {
				short = "Melee weapon template ID",
				long = "e.g. powermaul_shield_p1_m2",
			}),
			melee_name = DataTypes.string({ short = "Melee weapon display name" }),
			ranged_id = DataTypes.id("weapon_ranged", {
				short = "Ranged weapon template ID",
				long = "e.g. autogun_p1_m1",
			}),
			ranged_name = DataTypes.string({
				short = "Ranged weapon display name",
				long = "e.g. Agripinaa Mk VIII Braced Autogun",
			}),
			icon = DataTypes.material({
				short = "Weapon icon",
				long = "Wielded: the weapon in hand, or the last one held while holding anything else",
				options = WEAPON_OPTIONS,
				resolve = resolve_icon,
			}),
			ammo_icon = DataTypes.material({
				short = "Weapon's ammo counter icon",
				long = "Only shivs set one; nil for every other weapon",
			}),
		},
	},
	sections = {
		{ id = "id", label = "ID", group = true },
		{ id = "current", label = "Currently Equipped", group = true },
		{ id = "charge", label = "Charge", group = true },
		{ id = "melee_special", label = "Melee Special / Alt", group = true },
		{ id = "ranged_special", label = "Ranged Special / Alt", group = true },
		{ id = "overheat", label = "Overheat", group = true },
		{ id = "icons", label = "Icons", group = true },
		{ id = "ammo", label = "Reserve Ammo", group = true },
		{ id = "mag", label = "Magazine", group = true },
		{ id = "reload", label = "Reload", group = true },
		{ id = "misc", label = "Misc.", group = true },
	},
	field_meta = {
		["equipment.melee_id"] = { section = "id" },
		["equipment.ranged_id"] = { section = "id" },
		["equipment.melee_name"] = { section = "id" },
		["equipment.ranged_name"] = { section = "id" },
		["equipment.icon"] = { section = "icons" },
		["equipment.ammo_icon"] = { section = "icons" },
	},

	ingredients = { equipment = { "_melee_icon", "_ranged_icon" } },
	write = function(values, player, unit, time_now)
		local e = values.equipment or {}
		values.equipment = e

		local visual_loadout_system = unit and player_extensions(unit, "visual_loadout_system")
		local item_melee = loadout_item(player, visual_loadout_system, MELEE_SLOT)
		local item_ranged = loadout_item(player, visual_loadout_system, RANGED_SLOT)

		e.melee_id = item_melee and item_melee.weapon_template
		e.ranged_id = item_ranged and item_ranged.weapon_template
		e.melee_name = weapon_name(e.melee_id)
		e.ranged_name = weapon_name(e.ranged_id)
		e._melee_icon = item_melee and (item_melee.hud_icon or item_melee.icon)
		e._ranged_icon = item_ranged and (item_ranged.hud_icon or item_ranged.icon)

		local unit_data = unit and player_extensions(unit, "unit_data_system")
		local wielded_slot = unit_data and read_wielded_slot(unit_data)
		if wielded_slot == MELEE_SLOT or wielded_slot == RANGED_SLOT then
			e._last_weapon = wielded_slot
		end
		if e._last_weapon == RANGED_SLOT then
			e.icon = e._ranged_icon
		else
			e.icon = e._melee_icon
		end

		e.ammo_icon = ammo_icon(item_melee) or ammo_icon(item_ranged)
	end,
}

mod.hud_studio_player_equipment = Field
return Field
