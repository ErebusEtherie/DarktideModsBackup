local mod = get_mod("WeaponSpecialCooldown")

local FixedFrame = require("scripts/utilities/fixed_frame")

local timed_special_classes = {
	WeaponSpecialDeactivateAfterNumActivations = true,
	WeaponSpecialSelfDisorientation = true,
	WeaponSpecialWarpChargedAttacks = true,
}

-- These marks share special classes with weapons outside the timed set.
local timed_special_marks = {
	forcesword_2h_p1_m1 = true,
	forcesword_2h_p1_m2 = true,
	powermaul_2h_p1_m1 = true,
}

local power_sword_marks = {
	powersword_p1_m1 = true,
	powersword_p1_m2 = true,
}

local impact_special_end = setmetatable({}, { __mode = "k" })

mod:hook_safe("WeaponSpecialExplodeOnImpactCooldown", "on_special_deactivation", function(special, t)
	local deadline = special._next_charge_recovery_time
	if deadline and deadline > t then
		impact_special_end[special] = { time = t, deadline = deadline }
	end
end)

local function armed_timer(slot_component, duration, earlier_end)
	if not (Managers.state and Managers.state.extension) then
		return
	end

	local start_t = slot_component.special_active_start_t
	if earlier_end then
		duration = math.min(duration, earlier_end - start_t)
		if duration <= 0 then
			return 0, 0, "active"
		end
	end
	local expires_at = start_t + duration
	local fraction = math.clamp01((expires_at - FixedFrame.get_latest_fixed_time()) / duration)
	return fraction * duration, fraction, "active"
end

local function power_cycler_end(template, tweak, slot_component, extensions, slot)
	local spent = slot_component.num_special_charges
	local independent_uses = tweak.num_activations
	local buff_extension = extensions.buff
	if spent < independent_uses or not buff_extension then
		return
	end

	local has_power_cycler = false
	for _, buff in ipairs(buff_extension:buffs()) do
		local buff_template = buff:template()
		if buff_template.name == "weapon_trait_bespoke_powersword_p1_extended_activation_duration_on_chained_attacks" then
			has_power_cycler = has_power_cycler or buff:template_context().item_slot_name == slot
		elseif buff_template.name == "veteran_power_proficiency" then
			independent_uses = independent_uses + buff_template.stat_buffs.weapon_special_max_activations * buff:stat_buff_stacking_count()
		end
	end
	if not has_power_cycler or spent < independent_uses then
		return
	end

	-- Power Cycler loses its extra uses when the weapon action combo resets.
	local action = extensions.unit_data:read_component("weapon_action")
	if action.combo_count == 0 then
		return slot_component.special_active_start_t
	end
	local current_action = action.current_action_name
	local looping = action.end_t == action.start_t and current_action and current_action ~= "none"
	if not looping then
		return action.end_t + (template.combo_reset_duration or 0.2)
	end
end

local function additional_special_status(template, slot_component, extensions, slot)
	local class = template.weapon_special_class
	local tweak = template.weapon_special_tweak_data
	if not tweak then
		return
	end

	local active = slot_component.special_active
	if timed_special_classes[class] or timed_special_marks[template.name] then
		if active and tweak.active_duration and tweak.active_duration > 0 then
			local combo_end = power_sword_marks[template.name] and power_cycler_end(template, tweak, slot_component, extensions, slot)
			return armed_timer(slot_component, tweak.active_duration, combo_end)
		end
		return 0, 1, "ready"
	end

	if class == "WeaponSpecialCharging" then
		local cooling = slot_component.overheat_state == "lockout"
		local headroom = math.clamp01(1 - slot_component.overheat_current_percentage)
		if not active and not cooling and headroom == 1 then
			return nil, 1, "ready"
		end
		local readout = string.format("%d%%", math.floor(headroom * 100 + 0.5))
		return nil, headroom, cooling and "cooldown" or "active", readout
	end

	if class == "WeaponSpecialHitCharges" then
		local charges = slot_component.num_special_charges
		local uses = math.floor(charges / tweak.num_charges_to_consume_on_sweep)
		if not active and charges < tweak.num_charges_to_activate then
			return nil, math.clamp01(charges / tweak.num_charges_to_activate), "cooldown", uses
		end
		return nil, math.clamp01(charges / tweak.max_charges), active and "active" or "ready", uses
	end

	if class == "WeaponSpecialShovels" then
		return nil, 1, active and "active" or "ready"
	end

	local load_action = template.actions.action_weapon_special
	if tweak.keep_active_until_shot_complete and load_action and load_action.kind == "ranged_load_special" then
		if active then
			return nil, 1, "active"
		end
		local can_load
		if class == "WeaponSpecialFakeSeparateAmmoPool" then
			can_load = slot_component.num_special_charges > 0
		else
			can_load = slot_component.current_ammunition_reserve >= load_action.reload_settings.cost
		end
		return nil, can_load and 1 or 0, can_load and "ready" or "cooldown"
	end
end

function mod.weapon_special_status(extensions, slot)
	local weapon_extension = extensions and extensions.weapon
	local weapons = weapon_extension and weapon_extension._weapons
	local unit_data = extensions and extensions.unit_data

	if not weapons or not unit_data then
		return
	end

	slot = slot or unit_data:read_component("inventory").wielded_slot
	local weapon = weapons[slot]
	local template = weapon and weapon.weapon_template
	local slot_component = weapon and weapon.inventory_slot_component

	if not template or not slot_component then
		return
	end
	if template.weapon_special_class ~= "WeaponSpecialExplodeOnImpactCooldown" then
		if mod:get("show_additional_specials") then
			return additional_special_status(template, slot_component, extensions, slot)
		end
		return
	end

	local tweak = template.weapon_special_tweak_data
	local charges = slot_component.num_special_charges
	local required = tweak.num_charges_to_consume_on_activation
	local active_duration = tweak.active_duration or 0
	local active = slot_component.special_active and active_duration > 0

	if not active and charges >= required then
		return 0, 1, "ready"
	end
	if active then
		return armed_timer(slot_component, active_duration)
	end
	if not (Managers.state and Managers.state.extension) then
		return
	end

	local now = FixedFrame.get_latest_fixed_time()
	local special = weapon.weapon_special_implementation
	local next_charge = special and special._next_charge_recovery_time

	if not next_charge or next_charge <= 0 then
		return
	end

	-- The native deadline includes the active window and keeps ticking while stowed.
	local extra_intervals = math.ceil(required - charges) - 1
	local ready_at = next_charge + extra_intervals * tweak.cooldown
	local remaining = ready_at - now
	local impact_end = impact_special_end[special]
	local duration = active_duration + (extra_intervals + 1) * tweak.cooldown
	if impact_end and impact_end.deadline == next_charge and impact_end.time <= now then
		duration = ready_at - impact_end.time
	end

	if remaining > 0 and duration > 0 then
		return remaining, math.clamp01(1 - remaining / duration), "cooldown"
	end
end

mod:io_dofile("WeaponSpecialCooldown/scripts/mods/WeaponSpecialCooldown/weapon_tile_cooldown")
