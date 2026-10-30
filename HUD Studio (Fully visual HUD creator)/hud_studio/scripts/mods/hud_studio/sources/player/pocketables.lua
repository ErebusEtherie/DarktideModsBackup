---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_pocketables then
	return mod.hud_studio_player_pocketables
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Pocketable = mod:core(mod.hud_studio_player_pocketable_read, "sources/player/reads/pocketable_read")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local Player = mod.dl.player

local POCKETABLE_SLOT = WieldedSlot.POCKETABLE

local COLLECTIBLES = {
	tome = {
		item = "tome_pocketable",
		icon = "content/ui/materials/icons/pocketables/hud/scripture",
		icon_small = "content/ui/materials/icons/pocketables/hud/small/party_scripture",
		color = { 255, 235, 200, 110 },
	},
	grimoire = {
		item = "grimoire_pocketable",
		icon = "content/ui/materials/icons/pocketables/hud/grimoire",
		icon_small = "content/ui/materials/icons/pocketables/hud/small/party_grimoire",
		color = { 255, 175, 95, 220 },
	},
}

local DEPLOYABLE_COLOR = { 255, 255, 255, 255 }

---@type PlayerField
local Field = {
	fields = {
		pocketables = {
			id = DataTypes.id_field("pocketable", "id of the carried item"),
			icon = DataTypes.field("material", "path of material to the carried item's icon"),
			icon_small = DataTypes.field("material", "path of material to the carried item's icon (small)"),
			color = DataTypes.field("rgba", "the color tint for the carried item"),

			held = DataTypes.field("boolean", "whether anything is currently carried in the slot"),
			is_equipped = DataTypes.field("boolean", "whether the carried item is currently in hand"),

			deployable_is_held = DataTypes.field(
				"boolean",
				"whether a deployable (ammo/health crate) is currently carried"
			),
			deployable_is_equipped = DataTypes.field(
				"boolean",
				"whether a deployable (ammo/health crate) is currently in hand"
			),

			tome_is_held = DataTypes.field("boolean", "whether a Scripture is currently carried"),
			tome_is_equipped = DataTypes.field("boolean", "whether a Scripture is currently in hand"),

			grimoire_is_held = DataTypes.field("boolean", "whether a Grimoire is currently carried"),
			grimoire_is_equipped = DataTypes.field("boolean", "whether a Grimoire is currently in hand"),
		},
	},
	sections = {
		{ id = "id", label = "ID" },
		{ id = "icon", label = "Icon" },
		{ id = "status", label = "Status" },
		{ id = "deployables", label = "Deployables" },
		{ id = "tomes", label = "Tomes" },
	},
	field_meta = {
		["pocketables.id"] = { section = "id" },
		["pocketables.icon"] = { section = "icon" },
		["pocketables.icon_small"] = { section = "icon" },
		["pocketables.held"] = { section = "icon" },
		["pocketables.is_equipped"] = { section = "icon" },
		["pocketables.deployable_is_held"] = { section = "deployables" },
		["pocketables.deployable_is_equipped"] = { section = "deployables" },
		["pocketables.tome_is_held"] = { section = "tomes" },
		["pocketables.tome_is_equipped"] = { section = "tomes" },
		["pocketables.grimoire_is_held"] = { section = "tomes" },
		["pocketables.grimoire_is_equipped"] = { section = "tomes" },
	},
	write = function(values, player, unit)
		local pocketables = values.pocketables or {}
		values.pocketables = pocketables

		local item_name, icon, icon_small, _, template_name = Pocketable.read(unit, POCKETABLE_SLOT)
		pocketables.id = template_name

		local unit_data = Player.extensions(unit, "unit_data_system")
		local slot_is_wielded = WieldedSlot.read(unit_data) == POCKETABLE_SLOT

		local tome = COLLECTIBLES.tome
		local grimoire = COLLECTIBLES.grimoire

		pocketables.tome_is_held = item_name ~= nil and item_name:find(tome.item, 1, true) ~= nil
		pocketables.grimoire_is_held = item_name ~= nil and item_name:find(grimoire.item, 1, true) ~= nil

		pocketables.held = item_name ~= nil
		pocketables.deployable_is_held = pocketables.held
			and not pocketables.tome_is_held
			and not pocketables.grimoire_is_held

		pocketables.is_equipped = pocketables.held and slot_is_wielded
		pocketables.tome_is_equipped = pocketables.tome_is_held and slot_is_wielded
		pocketables.grimoire_is_equipped = pocketables.grimoire_is_held and slot_is_wielded
		pocketables.deployable_is_equipped = pocketables.deployable_is_held and slot_is_wielded

		local collectible = (pocketables.tome_is_held and tome) or (pocketables.grimoire_is_held and grimoire) or nil

		if collectible then
			pocketables.icon = collectible.icon
			pocketables.icon_small = collectible.icon_small
			pocketables.color = collectible.color
		elseif pocketables.deployable_is_held then
			pocketables.icon = icon
			pocketables.icon_small = icon_small
			pocketables.color = DEPLOYABLE_COLOR
		else
			pocketables.icon = nil
			pocketables.icon_small = nil
			pocketables.color = nil
		end
	end,
}

mod.hud_studio_player_pocketables = Field
return Field
