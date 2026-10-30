---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_ability then
	return mod.hud_studio_player_ability
end

local Ability = mod:core(mod.hud_studio_player_ability_read, "sources/player/reads/ability_read")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Localize = mod:core(mod.hud_studio_source_localize, "sources/localize")

local ABILITY_ID = "combat_ability"

local ICON_MATERIAL = "content/ui/materials/icons/talents/hud/combat_container"
local ICON_TEXTURE_SLOT = "talent_icon"
local ICON_MASK_SLOT = "mask"
local ICON_RAMP_SLOT = "ramp"

local ICON_PROGRESS_SLOT = "progress"

local FRAME_MATERIAL = "content/ui/materials/icons/talents/hud/combat_frame_inner"
local FRAME_TEXTURE_SLOT = "texture_map"
local GLOW_MATERIAL = "content/ui/materials/effects/hud/combat_talent_glow"
local GLOW_SHAPE_SLOT = "glow_shape"
local GLOW_SPIN_SLOT = "glow_spin"

local function is_material_path(path)
	return type(path) == "string" and path:find("content/ui/materials/", 1, true) == 1
end

---@param values table   the per-slot source state
---@param texture string|nil  the ability's hud_icon_frame override, if it has one
---@return table
local function frame_descriptor(values, texture)
	local cache = values.frame_descriptors
	if not cache then
		cache = {}
		values.frame_descriptors = cache
	end
	local key = texture or "default"
	local descriptor = cache[key]
	if not descriptor then
		descriptor = { material = FRAME_MATERIAL, values = {} }

		descriptor.values[FRAME_TEXTURE_SLOT] = texture
		cache[key] = descriptor
	end
	return descriptor
end

---@param values table
---@param shape string|nil
---@param spin string|nil
---@return table
local function glow_descriptor(values, shape, spin)
	local cache = values.glow_descriptors
	if not cache then
		cache = {}
		values.glow_descriptors = cache
	end
	local key = shape or "default"
	local descriptor = cache[key]
	if not descriptor then
		descriptor = { material = GLOW_MATERIAL, values = {} }
		descriptor.values[GLOW_SHAPE_SLOT] = shape
		descriptor.values[GLOW_SPIN_SLOT] = spin
		cache[key] = descriptor
	end
	return descriptor
end

local function icon_to_descriptor(icon, icon_mask, icon_ramp, state, state_descriptor_key, progress)

	if icon and not is_material_path(icon) then

		local by_mask = state[state_descriptor_key]
		if not by_mask then
			by_mask = {}
			state[state_descriptor_key] = by_mask
		end
		local by_ramp = by_mask[icon_mask or "default"]
		if not by_ramp then
			by_ramp = {}
			by_mask[icon_mask or "default"] = by_ramp
		end
		local descriptor = by_ramp[icon_ramp or "default"]
		if not descriptor then
			descriptor = { material = ICON_MATERIAL, values = {} }
			descriptor.values[ICON_MASK_SLOT] = icon_mask
			descriptor.values[ICON_RAMP_SLOT] = icon_ramp
			by_ramp[icon_ramp or "default"] = descriptor
		end
		descriptor.values[ICON_TEXTURE_SLOT] = icon

		descriptor.values[ICON_PROGRESS_SLOT] = progress or 1
		return descriptor
	end
	return icon
end

local simple_name_by_group = {

	zealot_dash = mod:localize("talent_zealot_dash_simple"),
	bolstering_prayer = mod:localize("talent_zealot_chorus_simple"),
	zealot_invisibility = mod:localize("talent_zealot_stealth_simple"),

	volley_fire_stance = mod:localize("talent_veteran_outline_simple"),
	voice_of_command = mod:localize("talent_veteran_voc_simple"),
	veteran_stealth = mod:localize("talent_veteran_stealth_simple"),

	psyker_shield = mod:localize("talent_psyker_shield_simple"),
	psyker_shout = mod:localize("talent_psyker_vent_shout_simple"),
	psyker_overcharge_stance = mod:localize("talent_psyker_scrier_simple"),

	ogryn_taunt_shout = mod:localize("talent_ogryn_taunt_simple"),
	ogryn_charge = mod:localize("talent_ogryn_charge_simple"),
	ogryn_gunlugger_stance = mod:localize("talent_ogryn_barrage_simple"),

	adamant_stance = mod:localize("talent_arbitrator_castigator_simple"),
	adamant_charge = mod:localize("talent_arbitrator_bash_simple"),
	adamant_area_buff_drone = mod:localize("talent_arbitrator_nuncio_aquila_simple"),

	broker_punk_rage_stance = mod:localize("talent_hive_scum_rage_simple"),
	broker_focus_stance = mod:localize("talent_hive_scum_desperado_simple"),
	broker_stimm_field = mod:localize("talent_hive_scum_stimm_field_simple"),

	cryptic_chordclaw = mod:localize("talent_cryptic_chordclaw_simple"),
	cryptic_discharge = mod:localize("talent_cryptic_discharge_simple"),
	cryptic_precision_stance = mod:localize("talent_cryptic_precision_stance_simple"),
}

local name_by_loc_id = {}

---@type PlayerField
local Field = {
	fields = {
		ability = {
			id = DataTypes.id("ability", {
				short = "Internal Ability ID, e.g. veteran_combat_ability_stealth",
			}),
			group = DataTypes.id("ability_group", {
				short = "Internal Ability Group ID; same for a talent's base and improved variants",
			}),
			icon = DataTypes.material({
				short = "Dynamic Ability icon face; vanilla appearance",
			}),
			icon_gray_til_charge = DataTypes.material({
				short = "Dynamic Ability icon face; stays gray until a charge is ready",
			}),
			icon_hexagon = DataTypes.material({
				short = "Dynamic Ability icon face; forces hexagon shape",
			}),
			icon_hexagon_gray_til_charge = DataTypes.material({
				short = "Dynamic Ability icon face; forces hexagon shape; stays gray until a charge is ready",
			}),
			icon_frame = DataTypes.material({
				short = "Static Ability icon frame; vanilla appearance",
			}),
			icon_frame_hexagon = DataTypes.material({
				short = "Static Ability icon frame; forces hexagon shape",
			}),
			icon_frame_glow = DataTypes.material({
				short = "Dynamic Ability icon glow; vanilla appearance",
			}),
			icon_frame_glow_hexagon = DataTypes.material({
				short = "Dynamic Ability icon glow; forces hexagon shape",
			}),
			is_ready = DataTypes.boolean({
				short = "At least 1 Ability charge ready?",
			}),
			name = DataTypes.string({
				short = "Natively localized name of Ability, e.g. Shroudfield",
			}),
			name_simple = DataTypes.string({
				short = "HUD Studio short-label for Ability, e.g. Shroudfield -> *Stealth*",
			}),
			progress_percent_to_next_charge = DataTypes.percent({
				short = "Progress % to next Ability charge",
			}),
			cooldown_seconds_to_next_charge = DataTypes.number({
				short = "Seconds remaining until next Ability charge",
			}),
			progress_percent_to_max_charges = DataTypes.percent({
				short = "Progress % to all Ability charges",
			}),
			is_active = DataTypes.boolean({
				short = "Ability is running/active?",
				long = "Applies to abilities that hold back the cooldown (e.g. Rampage) or ones that apply a temporary stance buff (e.g. Executioner's Stance)",
			}),
			active_progress_percent = DataTypes.percent({
				short = "Percentage remaining of Ability `is_active` duration",
				long = "Applies to abilities that hold back the cooldown (e.g. Rampage) or ones that apply a temporary stance buff (e.g. Executioner's Stance)",
				local_only = true,
			}),
			active_seconds = DataTypes.number({
				short = "Seconds remaining of Ability `is_active` duration",
				long = "Applies to abilities that hold back the cooldown (e.g. Rampage) or ones that apply a temporary stance buff (e.g. Executioner's Stance)",
				local_only = true,
			}),
			charges = DataTypes.integer({
				short = "Number of current Ability charges",
			}),
			max_charges = DataTypes.integer({
				short = "Number of max Ability charges",
			}),
		},
	},
	sections = {
		{ id = "icon", label = "Icon" },
		{ id = "status", label = "Status" },
		{ id = "charges", label = "Charges" },
		{ id = "name", label = "Name" },
		{ id = "id", label = "ID" },
	},
	field_meta = {
		["ability.name"] = { section = "name" },
		["ability.name_simple"] = { section = "name" },
		["ability.icon"] = { section = "icon", label = mod:localize("ability_icon") },
		["ability.icon_hexagon"] = { section = "icon" },
		["ability.icon_gray_til_charge"] = { section = "icon" },
		["ability.icon_hexagon_gray_til_charge"] = { section = "icon" },
		["ability.icon_frame"] = { section = "icon" },
		["ability.icon_frame_glow"] = { section = "icon" },
		["ability.icon_frame_glow_hexagon"] = { section = "icon" },
		["ability.icon_frame_hexagon"] = { section = "icon" },
		["ability.charges"] = { section = "charges" },
		["ability.max_charges"] = { section = "charges" },
		["ability.is_ready"] = { section = "status" },
		["ability.progress_percent_to_next_charge"] = { section = "status" },
		["ability.progress_percent_to_max_charges"] = { section = "status" },
		["ability.cooldown_seconds_to_next_charge"] = { section = "status" },
		["ability.is_active"] = { section = "status" },
		["ability.active_progress_percent"] = { section = "status" },
		["ability.active_seconds"] = { section = "status" },
		["ability.id"] = { section = "id" },
		["ability.group"] = { section = "id" },
	},
	write = function(values, player, unit)

		local ability = Ability.read(unit, ABILITY_ID, values.ability, player)
		values.ability = ability

		local template_icon = ability.icon

		local fill = ability.progress_percent_to_next_charge / 100

		local gray_fill = fill >= 1 and 1 or 0
		if ability.is_active and fill == 0 and ability.active_progress_percent > 0 then
			fill = ability.active_progress_percent / 100
			gray_fill = fill
		end

		ability.icon_hexagon =
			icon_to_descriptor(template_icon, nil, ability.icon_ramp, values, "icon_hexagon_descriptor", fill)

		ability.icon =
			icon_to_descriptor(template_icon, ability.icon_mask, ability.icon_ramp, values, "icon_descriptor", fill)

		ability.icon_gray_til_charge = icon_to_descriptor(
			template_icon,
			ability.icon_mask,
			ability.icon_ramp,
			values,
			"icon_gray_til_charge_descriptor",
			gray_fill
		)

		ability.icon_hexagon_gray_til_charge = icon_to_descriptor(
			template_icon,
			nil,
			ability.icon_ramp,
			values,
			"icon_hexagon_gray_til_charge_descriptor",
			gray_fill
		)

		if ability.id then
			ability.icon_frame = frame_descriptor(values, ability.icon_frame)
			ability.icon_frame_hexagon = frame_descriptor(values, nil)
			ability.icon_frame_glow = glow_descriptor(values, ability.icon_frame_glow, ability.icon_frame_glow_spin)
			ability.icon_frame_glow_hexagon = glow_descriptor(values, nil, nil)
		else
			ability.icon_frame, ability.icon_frame_glow = nil, nil
			ability.icon_frame_hexagon, ability.icon_frame_glow_hexagon = nil, nil
		end

		local name_loc = ability.name_loc
		local name = nil
		if name_loc then
			name = name_by_loc_id[name_loc]
			if name == nil then
				name = Localize.game(name_loc) or false
				name_by_loc_id[name_loc] = name
			end
		end
		ability.name = name or nil

		ability.name_simple = ability.group and simple_name_by_group[ability.group] or nil
	end,
}

mod.hud_studio_player_ability = Field
return Field
