---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_wielded_slot_fields then
	return mod.hud_studio_wielded_slot_fields
end

---@class WieldedSlot
local WieldedSlot = {}

WieldedSlot.MELEE = "slot_primary"
WieldedSlot.RANGED = "slot_secondary"
WieldedSlot.BLITZ = "slot_grenade_ability"
WieldedSlot.STIMM = "slot_pocketable_small"
WieldedSlot.POCKETABLE = "slot_pocketable"
WieldedSlot.LUGGABLE = "slot_luggable"

---@param unit_data_extension table?
---@return string wielded_slot slot ID, or "none"
function WieldedSlot.read(unit_data_extension)
	local inventory_component = unit_data_extension and unit_data_extension:read_component("inventory")

	return inventory_component and inventory_component.wielded_slot or "none"
end

mod.hud_studio_wielded_slot_fields = WieldedSlot

return WieldedSlot
