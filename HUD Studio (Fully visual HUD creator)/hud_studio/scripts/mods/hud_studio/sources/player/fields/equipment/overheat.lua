---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_overheat_fields then
	return mod.hud_studio_overheat_fields
end

local utility_ready = false
local configuration

local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")

local MELEE_SLOT = WieldedSlot.MELEE
local RANGED_SLOT = WieldedSlot.RANGED
local LOCKOUT_STATE = "lockout"
local pcall, require = pcall, require

local function ready_utility()
	if not utility_ready then
		local ok, result = pcall(require, "scripts/utilities/overheat")

		if ok and result and result.configuration then
			configuration = result.configuration
			utility_ready = true
		end
	end

	return utility_ready
end

---@class OverheatFields : FieldWriter
local OverheatFields = {}

---@param out table
local function write_defaults_local(out)
	out.melee_overheat_percent = 0
	out.melee_overheat_lockout = false
	out.melee_overheats = false
	out.ranged_overheat_percent = 0
	out.ranged_overheat_lockout = false
	out.ranged_overheats = false
end

OverheatFields.write_defaults = write_defaults_local

function OverheatFields.clear_cached()
	utility_ready = false
end

---@param out table
---@param overheat_percent number
---@param is_locked_out boolean
---@param overheats boolean
local function assign_ranged(out, overheat_percent, is_locked_out, overheats)
	out.ranged_overheat_percent = overheat_percent
	out.ranged_overheat_lockout = is_locked_out
	out.ranged_overheats = overheats
end

---@param out table
---@param weapon_slot string | nil
---@param weapon_component table | nil
---@param visual_loadout_system table | nil
local function assign_melee(out, overheat_percent, is_locked_out, overheats)
	out.melee_overheat_percent = overheat_percent
	out.melee_overheat_lockout = is_locked_out
	out.melee_overheats = overheats
end

---@param out table
---@param weapon_slot string
---@param weapon_component table | nil
---@param visual_loadout_system table | nil
function OverheatFields.write(out, weapon_slot, weapon_component, visual_loadout_system)
	local assign = weapon_slot == RANGED_SLOT and assign_ranged or weapon_slot == MELEE_SLOT and assign_melee

	if not assign then
		return
	end

	if
		not weapon_component
		or not visual_loadout_system
		or not ready_utility()
		or not configuration(visual_loadout_system, weapon_slot)
	then
		return assign(out, 0, false, false)
	end

	return assign(
		out,
		(weapon_component.overheat_current_percentage or 0) * 100,
		weapon_component.overheat_state == LOCKOUT_STATE,
		true
	)
end

mod.hud_studio_overheat_fields = OverheatFields

return OverheatFields
