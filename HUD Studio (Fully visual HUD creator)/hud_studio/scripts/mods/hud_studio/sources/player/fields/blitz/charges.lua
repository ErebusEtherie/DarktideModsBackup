---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_blitz_charges_fields then
	return mod.hud_studio_blitz_charges_fields
end

local AbilityFields = mod:core(mod.hud_studio_ability_fields, "sources/player/fields/ability/ability")
local AmmoTint = mod:core(mod.hud_studio_player_ammo_tint, "sources/player/reads/ammo_tint")
local BlitzRefill = mod:core(mod.hud_studio_player_blitz_refill_read, "sources/player/reads/blitz_refill_read")

local write_ability, ammo_tint, find_refill_buff, read_refill_timer =
	AbilityFields.write, AmmoTint.read, BlitzRefill.find, BlitzRefill.timer
local math_clamp = math.clamp

local ABILITY_ID = "grenade_ability"

local scratch = {}

---@class BlitzChargesFields : FieldWriter
local BlitzChargesFields = {}

---@param out table
function BlitzChargesFields.write_defaults(out)
	out.count, out.max_count, out.count_percent = 0, 0, 0
	out.progress_percent_to_next_charge, out.progress_percent_to_max_charges = 0, 0
	out.cooldown_seconds_to_next_charge = 0
	out.is_ready, out.uses_charges, out.is_refilling = false, false, false
	out.color = nil
	out.is_active, out.active_progress_percent, out.active_seconds = false, 0, 0
end

---@param out table
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function BlitzChargesFields.write(out, player, unit)
	local ability = write_ability(scratch, unit, ABILITY_ID, player)
	local count, max_count = ability.charges, ability.max_charges

	out.count = count
	out.max_count = max_count
	out.count_percent = max_count >= 1 and (count > 0 and ((count / max_count) * 100) or 0) or 0

	out.progress_percent_to_next_charge = ability.progress_percent_to_next_charge
	out.progress_percent_to_max_charges = ability.progress_percent_to_max_charges
	out.cooldown_seconds_to_next_charge = ability.cooldown_seconds_to_next_charge
	out.is_ready = (count or 0) > 0

	out.color = ability.id and ammo_tint(player, count or 0, max_count or 0) or nil

	out.is_active = ability.is_active
	out.active_progress_percent = ability.active_progress_percent
	out.active_seconds = ability.active_seconds

	local uses_charges = (max_count or 0) > 0
	out.uses_charges = uses_charges

	local refill_buff = nil
	if uses_charges and not ability.has_cooldown then
		refill_buff = find_refill_buff(unit)
	end
	out.is_refilling = uses_charges and (ability.has_cooldown or refill_buff ~= nil)

	if refill_buff then
		local progress, seconds = read_refill_timer(refill_buff, count < max_count)
		out.progress_percent_to_next_charge = progress * 100
		out.cooldown_seconds_to_next_charge = seconds
		out.progress_percent_to_max_charges = math_clamp((count + progress) / max_count * 100, 0, 100)
	end
end

mod.hud_studio_blitz_charges_fields = BlitzChargesFields

return BlitzChargesFields
