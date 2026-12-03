---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_device then
	return mod.hud_studio_player_device
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Pocketable = mod:core(mod.hud_studio_player_pocketable_read, "sources/player/reads/pocketable_read")

local player_extensions = mod.dl.player.extensions

local OBJECTIVE_SLOT = "slot_device"

local ITEM_ID_BY_NAME = {}

---@param item_name string
---@return string
local function item_id(item_name)
	local id = ITEM_ID_BY_NAME[item_name]

	if not id then
		id = item_name:match("[^/]+$") or item_name
		ITEM_ID_BY_NAME[item_name] = id
	end

	return id
end

---@type PlayerField
local Field = {
	fields = {
		device = {
			id = DataTypes.id("device", {
				short = "Carried objective device ID",
				long = "e.g. auspex_scanner",
			}),
			icon = DataTypes.material({ short = "Carried objective device icon" }),
			held = DataTypes.boolean({ short = "Any objective being carried?" }),
			is_equipped = DataTypes.boolean({ short = "Any objective device in hand?" }),
		},
	},
	write = function(values, player, unit)
		local device = values.device or {}
		values.device = device

		local item_name, icon = Pocketable.read(unit, OBJECTIVE_SLOT)

		local unit_data = player_extensions(unit, "unit_data_system")
		local inventory = unit_data and unit_data:read_component("inventory")
		local slot_is_wielded = (inventory and inventory.wielded_slot) == OBJECTIVE_SLOT

		device.id = item_name and item_id(item_name) or nil
		device.icon = icon
		device.held = item_name ~= nil
		device.is_equipped = device.held and slot_is_wielded
	end,
}

mod.hud_studio_player_device = Field
return Field
