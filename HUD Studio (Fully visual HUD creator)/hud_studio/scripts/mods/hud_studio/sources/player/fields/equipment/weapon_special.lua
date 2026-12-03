---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_weapon_special then
	return mod.hud_studio_weapon_special
end

local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")

local MELEE_SLOT = WieldedSlot.MELEE
local RANGED_SLOT = WieldedSlot.RANGED

local math_max = math.max

local gameplay_now = mod.dl.time.gameplay

---@param weapon_extension table | nil
---@param weapon_slot string
---@return number
local function max_extra_activations(weapon_extension, weapon_slot)
	local buff_extension = weapon_extension and weapon_extension._buff_extension
	local buffs = buff_extension and buff_extension._buffs

	if not buffs then
		return 0
	end

	local extra = 0

	for i = 1, #buffs do
		local buff = buffs[i]
		local template = buff._template
		local conditional = template and template.conditional_stat_buffs
		local per_step = conditional and conditional.weapon_special_max_activations
		local context = per_step and buff._template_context

		if context and context.item_slot_name == weapon_slot then
			local override = buff._template_override_data
			local override_data = override and override.buff_data
			local steps = override_data and override_data.extra_hits_max
				or template.buff_data and template.buff_data.extra_hits_max
				or 1

			extra = extra + per_step * steps
		end
	end

	return extra
end

---@param weapon_slot string
---@param weapon_component table
---@param visual_loadout_system table
---@param weapon_extension table | nil
---@return number charges
---@return number max_charges
---@return number seconds_until_next_charge
---@return number progress_percent_to_next_charge
---@return number progress_percent_to_max_charges
---@return boolean has_alternate_mode
---@return boolean alternate_mode_active
---@return number threshold_count
---@return number threshold_current
---@return boolean has_thresholds
local function read_special_charges(weapon_slot, weapon_component, visual_loadout_system, weapon_extension)
	local vl_weapon_template = visual_loadout_system:weapon_template_from_slot(weapon_slot)
	local tweak = vl_weapon_template and vl_weapon_template.weapon_special_tweak_data

	local charges = weapon_component.num_special_charges or 0
	local special_active = weapon_component.special_active
	local alternate_mode_active = special_active == true
	local max_charges = weapon_component.max_num_special_charges or 0

	local threshold_count, threshold_current, has_thresholds = 0, 0, false

	if tweak then

		max_charges = tweak.max_charges or tweak.max_num_charges or max_charges

		local thresholds_table = tweak.thresholds
		local band_count = thresholds_table and #thresholds_table or 0

		if band_count > 1 then
			has_thresholds = true
			threshold_count = band_count - 1

			for i = 2, band_count do
				if charges < thresholds_table[i].threshold then
					break
				end
				threshold_current = i - 1
			end
		end

		local base_activations = not tweak.max_charges and tweak.num_activations

		if base_activations then
			local activations = base_activations + max_extra_activations(weapon_extension, weapon_slot)

			if activations > 1 then
				max_charges = activations
				charges = special_active and math_max(activations - charges, 0) or 0
			end
		end
	end

	local has_alternate_mode = special_active ~= nil or max_charges > 0

	local seconds_until_next_charge, progress_percent_to_next_charge, progress_percent_to_max_charges

	if not tweak or max_charges <= 0 or charges >= max_charges then

		local full_percent = max_charges > 0 and 100 or 0

		seconds_until_next_charge, progress_percent_to_next_charge, progress_percent_to_max_charges =
			0, full_percent, full_percent
	else
		local recharge_seconds = tweak.passive_charge_add_interval
		local charge_ready_time = weapon_component.special_charge_remove_at_t

		if not recharge_seconds then
			recharge_seconds = tweak.cooldown

			local weapons = weapon_extension and weapon_extension._weapons
			local weapon = weapons and weapons[weapon_slot]
			local special_implementation = weapon and weapon.weapon_special_implementation

			charge_ready_time = special_implementation and special_implementation._next_charge_recovery_time
		end

		local gameplay_time = gameplay_now()

		if not charge_ready_time or not gameplay_time or not recharge_seconds or recharge_seconds <= 0 then

			seconds_until_next_charge, progress_percent_to_next_charge, progress_percent_to_max_charges =
				0, 0, charges / max_charges * 100
		else
			seconds_until_next_charge = math_max(charge_ready_time - gameplay_time, 0)

			local recharge_window_seconds = math_max(recharge_seconds, seconds_until_next_charge)
			local progress_to_next_charge = 1 - seconds_until_next_charge / recharge_window_seconds

			progress_percent_to_next_charge = progress_to_next_charge * 100
			progress_percent_to_max_charges = (charges + progress_to_next_charge) / max_charges * 100
		end
	end

	return charges,
		max_charges,
		seconds_until_next_charge,
		progress_percent_to_next_charge,
		progress_percent_to_max_charges,
		has_alternate_mode,
		alternate_mode_active,
		threshold_count,
		threshold_current,
		has_thresholds
end

---@class WeaponSpecialFields : FieldWriter
local WeaponSpecialFields = {}

local function assign_melee(
	out,
	charges,
	max_charges,
	seconds_until_next_charge,
	progress_percent_to_next_charge,
	progress_percent_to_max_charges,
	has_alternate_mode,
	alternate_mode_active,
	threshold_count,
	threshold_current,
	has_thresholds
)
	out.melee_special_charges = charges
	out.melee_special_charges_max = max_charges
	out.melee_special_charge_time_remaining_seconds = seconds_until_next_charge
	out.progress_percent_to_melee_special_charge = progress_percent_to_next_charge
	out.progress_percent_to_melee_special_charges = progress_percent_to_max_charges
	out.melee_special_thresholds_max = threshold_count
	out.melee_special_thresholds_current = threshold_current
	out.melee_has_alternate_or_special_mode = has_alternate_mode
	out.melee_special_active = alternate_mode_active
	out.melee_special_has_thresholds = has_thresholds
	out.melee_uses_special_charges = max_charges > 0
end

local function assign_ranged(
	out,
	charges,
	max_charges,
	seconds_until_next_charge,
	progress_percent_to_next_charge,
	progress_percent_to_max_charges,
	has_alternate_mode,
	alternate_mode_active,
	threshold_count,
	threshold_current,
	has_thresholds
)
	out.ranged_special_charges = charges
	out.ranged_special_charges_max = max_charges
	out.ranged_special_charge_time_remaining_seconds = seconds_until_next_charge
	out.progress_percent_to_ranged_special_charge = progress_percent_to_next_charge
	out.progress_percent_to_ranged_special_charges = progress_percent_to_max_charges
	out.ranged_special_thresholds_max = threshold_count
	out.ranged_special_thresholds_current = threshold_current
	out.ranged_has_alternate_or_special_mode = has_alternate_mode
	out.ranged_special_active = alternate_mode_active
	out.ranged_special_has_thresholds = has_thresholds
	out.ranged_uses_special_charges = max_charges > 0
end

---@param out table
local function write_defaults_local(out)
	assign_melee(out, 0, 0, 0, 0, 0, false, false, 0, 0, false)
	assign_ranged(out, 0, 0, 0, 0, 0, false, false, 0, 0, false)
end

WeaponSpecialFields.write_defaults = write_defaults_local

function WeaponSpecialFields.clear_cached() end

---@param out table
---@param weapon_slot string
---@param weapon_component table | nil
---@param visual_loadout_system table | nil
---@param weapon_extension table | nil
function WeaponSpecialFields.write(out, weapon_slot, weapon_component, visual_loadout_system, weapon_extension)
	local assign = weapon_slot == MELEE_SLOT and assign_melee or weapon_slot == RANGED_SLOT and assign_ranged

	if not assign then
		return
	end

	if not weapon_component or not visual_loadout_system then
		return assign(out, 0, 0, 0, 0, 0, false, false, 0, 0, false)
	end

	return assign(
		out,
		read_special_charges(weapon_slot, weapon_component, visual_loadout_system, weapon_extension)
	)
end

mod.hud_studio_weapon_special = WeaponSpecialFields

return WeaponSpecialFields
