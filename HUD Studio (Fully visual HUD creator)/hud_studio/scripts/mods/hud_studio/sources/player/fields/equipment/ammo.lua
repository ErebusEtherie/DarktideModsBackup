---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_ammo_fields then
	return mod.hud_studio_ammo_fields
end

local pcall, require = pcall, require

local utility_ready = false
local max_ammo_in_reserve, max_ammo_in_clips, current_ammo_in_clips, current_ammo_in_reserve

local function ready_utility()
	if not utility_ready then
		local ok, result = pcall(require, "scripts/utilities/ammo")

		if
			ok
			and result
			and result.max_ammo_in_reserve
			and result.max_ammo_in_clips
			and result.current_ammo_in_clips
			and result.current_ammo_in_reserve
		then
			max_ammo_in_reserve = result.max_ammo_in_reserve
			max_ammo_in_clips = result.max_ammo_in_clips
			current_ammo_in_clips = result.current_ammo_in_clips
			current_ammo_in_reserve = result.current_ammo_in_reserve
			utility_ready = true
		end
	end

	return utility_ready
end

---@class AmmoFields : FieldWriter
local AmmoFields = {}

function AmmoFields.clear_cached()
	utility_ready = false
end

---@param out table
local function write_defaults_local(out)
	out.ranged_uses_ammo = false
	out.ammo_mag_max = 0
	out.ammo_mag_remaining = 0
	out.ammo_reserve = 0
	out.ammo_reserve_max = 0
	out.ammo_reserve_percent = 0
	out.ammo_mags_capacity = 0
	out.ammo_rounds_remaining = 0
	out.ammo_rounds_remaining_percent = 0
	out.ammo_mag_remaining_percent = 0
	out.ammo_reserve_mags = 0
	out.ammo_reserve_mag_remaining = 0
	out.ammo_reserve_mag_remaining_percent = 0
	out.ammo_mags_remaining = 0
	out.ammo_mags_remaining_percent = 0
end

AmmoFields.write_defaults = write_defaults_local

---@param out table
---@param ranged_weapon_slot_component table | nil
function AmmoFields.write(out, ranged_weapon_slot_component)
	if not ranged_weapon_slot_component or not ready_utility() then
		return write_defaults_local(out)
	end

	local reserve_max = max_ammo_in_reserve(ranged_weapon_slot_component) or 0

	if reserve_max <= 0 then
		return write_defaults_local(out)
	end

	local mag_max = max_ammo_in_clips(ranged_weapon_slot_component) or 0

	if mag_max <= 0 then
		return write_defaults_local(out)
	end

	local mag_remaining = current_ammo_in_clips(ranged_weapon_slot_component) or 0

	local reserve_remaining = current_ammo_in_reserve(ranged_weapon_slot_component) or 0

	if reserve_remaining > reserve_max then
		reserve_remaining = reserve_max
	end

	local rounds_remaining = mag_remaining + reserve_remaining
	local reserve_mags = reserve_remaining / mag_max
	local mags_capacity = 1 + reserve_max / mag_max
	local mags_remaining = rounds_remaining / mag_max
	local reserve_mags_remaining = rounds_remaining > mag_max and reserve_mags + 1 or (reserve_mags + mags_remaining)

	out.ranged_uses_ammo = true
	out.ammo_mag_max = mag_max
	out.ammo_mag_remaining = mag_remaining
	out.ammo_reserve = reserve_remaining
	out.ammo_reserve_max = reserve_max
	out.ammo_reserve_percent = reserve_remaining / reserve_max * 100
	out.ammo_mags_capacity = mags_capacity
	out.ammo_rounds_remaining = rounds_remaining
	out.ammo_rounds_remaining_percent = rounds_remaining / (mag_max + reserve_max) * 100
	out.ammo_mag_remaining_percent = mag_remaining / mag_max * 100
	out.ammo_reserve_mags = reserve_mags
	out.ammo_reserve_mag_remaining = reserve_mags_remaining
	out.ammo_reserve_mag_remaining_percent = reserve_mags_remaining / mags_capacity * 100
	out.ammo_mags_remaining = mags_remaining
	out.ammo_mags_remaining_percent = mags_remaining / mags_capacity * 100
end

mod.hud_studio_ammo_fields = AmmoFields

return AmmoFields
