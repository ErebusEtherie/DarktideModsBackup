---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_ability_fields then
	return mod.hud_studio_ability_fields
end

local Player = mod.dl.player
local Ability = mod:core(mod.hud_studio_player_ability_read, "sources/player/reads/ability_read")
local Localize = mod:core(mod.hud_studio_source_localize, "sources/localize")
local IconOptions = mod:core(mod.hud_studio_icon_options, "sources/icon_options")

local localize = Localize.game
local math_clamp = math.clamp
local math_max = math.max
local math_min = math.min
local type = type
local player_extensions = Player.extensions

local ability_identity, ability_config, ability_charges, ability_regen, ability_active, ability_seconds_to_next_charge =
	Ability.identity, Ability.config, Ability.charges, Ability.regen, Ability.active, Ability.seconds_to_next_charge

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

local BATTERY_FRAME = "content/ui/textures/icons/talents/hud/combat_frame_battery_inner"
local BATTERY_GLOW_SHAPE = "content/ui/textures/effects/hud/combat_ability_battery_glow_shape"
local BATTERY_GLOW_SPIN = "content/ui/textures/effects/hud/combat_ability_battery_glow_spin"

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

---@class AbilityFields : FieldWriter
local AbilityFields = {}

---@param group table
---@param options table<string, string>
---@return string|table|nil
function AbilityFields.resolve_icon(group, options)
	local mask, ramp, fill = options.mask, options.ramp, options.fill_behaviour
	if mask == "adaptive" and ramp == "adaptive" and fill == "cooldown" then
		return group.icon
	end
	local parts = group._icon_parts
	if not parts then
		return nil
	end
	local progress
	if fill == "cooldown" then
		progress = parts.fill
	elseif fill == "ready_only" then
		progress = parts.gray_fill
	elseif fill == "ability_active" then
		local percent = group.is_active and group.active_progress_percent
		progress = type(percent) == "number" and math_max(0, math_min(1, percent / 100)) or 0
	elseif fill == "full" then
		progress = 1
	else
		progress = 0
	end
	return icon_to_descriptor(
		parts.texture,
		IconOptions.mask_path(mask, parts.mask),
		IconOptions.ramp_path(ramp, parts.ramp),
		parts.state,
		options,
		progress
	)
end

---@param group table
---@param options table<string, string>
---@return table|nil
function AbilityFields.resolve_frame(group, options)
	local shape = options.shape
	if shape ~= "hexagon" and shape ~= "battery" then
		return group.icon_frame
	end
	local parts = group._icon_parts
	if not (parts and parts.has_ability) then
		return nil
	end
	return frame_descriptor(parts.state, shape == "battery" and BATTERY_FRAME or nil)
end

---@param group table
---@param options table<string, string>
---@return table|nil
function AbilityFields.resolve_glow(group, options)
	local shape = options.shape
	if shape ~= "hexagon" and shape ~= "battery" then
		return group.icon_glow
	end
	local parts = group._icon_parts
	if not (parts and parts.has_ability and parts.glow_on) then
		return nil
	end
	if shape == "battery" then
		return glow_descriptor(parts.state, BATTERY_GLOW_SHAPE, BATTERY_GLOW_SPIN)
	end
	return glow_descriptor(parts.state, nil, nil)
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

---@param out table
---@param config table | nil
local function write_identity(out, config)

	local identity = ability_identity(config)
	out.id = identity and identity.id or nil
	out.group = identity and identity.group or nil
	out.talent_key = identity and identity.talent_key or nil
	out.name_loc = identity and identity.name_loc or nil

	out.icon = config and config.hud_icon or nil
	out.icon_mask = config and config.hud_icon_mask or nil
	out.icon_ramp = config and config.hud_icon_ramp or nil

	out.inventory_item_name = config and config.inventory_item_name or nil

	out.icon_frame = config and config.hud_icon_frame or nil

	out.glow_shape = config and config.hud_icon_frame_glow or nil
	out.glow_spin = config and config.hud_icon_frame_glow_spin or nil
end

---@param out table
---@param config table | nil
local function write_no_extension(out, config)
	write_identity(out, config)

	local known = config ~= nil
	out.progress_percent_to_next_charge = known and 100 or 0
	out.progress_percent_to_max_charges = known and 100 or 0
	out.cooldown_seconds_to_next_charge = 0
	out.charges, out.max_charges = 0, 0
	out.has_cooldown = false
	out.is_ready = false
	out.is_active = false
	out.active_progress_percent, out.active_seconds = 0, 0
end

---@param out table
function AbilityFields.write_defaults(out)
	write_no_extension(out, nil)
end

---@param out table
---@param unit Unit | nil
---@param ability_id string
---@param player DL_PlayerObject | nil
---@return table out, table | nil config
function AbilityFields.write_config(out, unit, ability_id, player)
	local ext = unit and player_extensions(unit, "ability_system") or nil
	local config = ability_config(ext, ability_id, player)
	write_identity(out, config)
	return out, config
end

---@param out table                       reused in place, no per-frame alloc
---@param unit Unit | nil                 the player's live unit, or nil when dead/absent
---@param ability_id string               "combat_ability" | "grenade_ability" | "pocketable_ability"
---@param player DL_PlayerObject | nil    the slot's occupant, for the no-unit profile fallback
---@return table out
function AbilityFields.write(out, unit, ability_id, player)
	---@type DL_AbilityExtension | nil
	local ext = unit and player_extensions(unit, "ability_system") or nil
	if not ext then
		write_no_extension(out, ability_config(nil, ability_id, player))
		return out
	end

	local config = ability_config(ext, ability_id, player)

	write_identity(out, config)

	out.charges, out.max_charges = ability_charges(ext, ability_id)

	out.has_cooldown = config ~= nil and not config.only_uses_charges

	local progress, paused = ability_regen(ext, ability_id)

	out.is_active, out.active_progress_percent, out.active_seconds =
		ability_active(ext, unit, ability_id, config, paused)

	if progress == nil then
		out.cooldown_seconds_to_next_charge = 0
		out.progress_percent_to_next_charge = 100
		out.progress_percent_to_max_charges = 100
	else
		out.progress_percent_to_next_charge = math_clamp(progress, 0, 1) * 100
		out.cooldown_seconds_to_next_charge = ability_seconds_to_next_charge(ext, config, ability_id)

		if out.charges and out.max_charges and out.max_charges > 0 then
			out.progress_percent_to_max_charges = math_clamp(((out.charges + progress) / out.max_charges) * 100, 0, 100)
		else
			out.progress_percent_to_max_charges = 100
		end
	end

	out.is_ready = out.charges and out.charges ~= 0

	return out
end

---@param out table      the slot's `ability` group, already written by write()
---@param values table   the per-slot source state, holding the descriptor memos
function AbilityFields.write_presentation(out, values)
	local template_icon = out.icon

	local fill = out.progress_percent_to_next_charge / 100

	local gray_fill = fill >= 1 and 1 or 0
	local running = out.is_active and fill == 0 and out.active_progress_percent > 0
	if running then
		fill = out.active_progress_percent / 100
		gray_fill = fill
	end

	local ramp = out.icon_ramp or IconOptions.ABILITY_RAMP
	out.icon = icon_to_descriptor(template_icon, out.icon_mask, ramp, values, "icon_descriptor", fill)

	local parts = out._icon_parts
	if not parts then
		parts = {}
		out._icon_parts = parts
	end
	parts.texture, parts.mask, parts.ramp = template_icon, out.icon_mask, ramp
	parts.fill, parts.gray_fill, parts.state = fill, gray_fill, values
	parts.has_ability = out.id ~= nil

	parts.glow_on = (out.charges or 0) > 0 or fill >= 1 or running

	if out.id then
		out.icon_frame = frame_descriptor(values, out.icon_frame)
		out.icon_glow = parts.glow_on and glow_descriptor(values, out.glow_shape, out.glow_spin) or nil
	else
		out.icon_frame, out.icon_glow = nil, nil
	end

	local name_loc = out.name_loc
	local name = nil
	if name_loc then
		name = name_by_loc_id[name_loc]
		if name == nil then
			name = localize(name_loc) or false
			name_by_loc_id[name_loc] = name
		end
	end
	out.name = name or nil

	out.name_simple = out.group and simple_name_by_group[out.group] or nil
end

mod.hud_studio_ability_fields = AbilityFields

return AbilityFields
