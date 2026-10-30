---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_blitz_charges then
	return mod.hud_studio_player_blitz_charges
end

local Ability = mod:core(mod.hud_studio_player_ability_read, "sources/player/reads/ability_read")
local AmmoTint = mod:core(mod.hud_studio_player_ammo_tint, "sources/player/reads/ammo_tint")
local Buff = mod:core(mod.hud_studio_player_buff_read, "sources/player/reads/buff_read")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local gameplay_now = mod.dl.time.gameplay

local ABILITY_ID = "grenade_ability"

local scratch = {}

---@param buff_instance DL_BuffInstance
---@return boolean
local function is_refill_timer(buff_instance)
	local template_data = Buff.template_data(buff_instance)
	return template_data ~= nil and template_data.missing_charges ~= nil
end

---@param buff_instance DL_BuffInstance
---@param is_missing_charge boolean
---@param gameplay_time number | nil
---@return number progress  0..1 toward the next charge
---@return number seconds
local function refill_timer(buff_instance, is_missing_charge, gameplay_time)
	local next_grenade_t = Buff.template_data(buff_instance).next_grenade_t
	if not is_missing_charge then
		return 1, 0
	end
	if not next_grenade_t then
		return 0, 0
	end

	local ok, progress = pcall(buff_instance.duration_progress, buff_instance)
	return ok and math.clamp(progress or 0, 0, 1) or 0,
		gameplay_time and math.max(next_grenade_t - gameplay_time, 0) or 0
end

---@type PlayerField
local Field = {
	fields = {
		blitz = {
			count = DataTypes.field("integer", "number of currently available blitz charges"),
			count_percent = DataTypes.field("%", "percentage of currently available blitz charges"),
			max_count = DataTypes.field("integer", "maximum number of blitz charges"),
			uses_charges = DataTypes.field("boolean", "does the blitz use charges?"),
			progress_percent_to_next_charge = DataTypes.field("%", "% progress to next blitz charge"),
			progress_percent_to_max_charges = DataTypes.field("%", "% progress to all blitz charges"),
			cooldown_seconds_to_next_charge = DataTypes.field("number", "seconds left until the next blitz charge"),
			is_ready = DataTypes.field("boolean", "whether at least one blitz charge is ready"),
			color = DataTypes.field(
				"rgba",
				"the vanilla team panel's blitz icon tint: by charges left, full for a blitz with no charges"
			),

			is_refilling = DataTypes.field(
				"boolean",
				"whether the blitz refills by itself; a refill granted by a talent reads for the local player only"
			),

			is_active = DataTypes.field(
				"boolean",
				"blitz is running and holding its cooldown back until it ends (e.g. the servo skull order)?"
			),
			active_progress_percent = DataTypes.local_field(
				"%",
				"% of the running blitz's duration left; 0 unless the blitz names a tracking buff"
			),
			active_seconds = DataTypes.local_field(
				"number",
				"seconds left on the running blitz; 0 unless the blitz names a tracking buff"
			),
		},
	},
	field_meta = {
		["blitz.color"] = { section = "icon" },
		["blitz.count"] = { section = "charges" },
		["blitz.count_percent"] = { section = "charges" },
		["blitz.max_count"] = { section = "charges" },
		["blitz.is_ready"] = { section = "charges" },
		["blitz.is_refilling"] = { section = "charges" },
		["blitz.uses_charges"] = { section = "charges" },
		["blitz.progress_percent_to_next_charge"] = { section = "charges" },
		["blitz.cooldown_seconds_to_next_charge"] = { section = "charges" },
		["blitz.progress_percent_to_max_charges"] = { section = "charges" },
		["blitz.is_active"] = { section = "state" },
		["blitz.active_progress_percent"] = { section = "state" },
		["blitz.active_seconds"] = { section = "state" },
	},
}

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local ability = Ability.read(unit, ABILITY_ID, scratch, player)

	local blitz = values.blitz or {}
	values.blitz = blitz
	blitz.count = ability.charges
	blitz.max_count = ability.max_charges
	blitz.count_percent = blitz.max_count >= 1 and (blitz.count > 0 and ((blitz.count / blitz.max_count) * 100) or 0)
		or 0

	blitz.progress_percent_to_next_charge = ability.progress_percent_to_next_charge
	blitz.progress_percent_to_max_charges = ability.progress_percent_to_max_charges
	blitz.cooldown_seconds_to_next_charge = ability.cooldown_seconds_to_next_charge
	blitz.is_ready = (ability.charges or 0) > 0

	blitz.color = ability.id and AmmoTint.read(player, ability.charges or 0, ability.max_charges or 0) or nil

	blitz.is_active = ability.is_active
	blitz.active_progress_percent = ability.active_progress_percent
	blitz.active_seconds = ability.active_seconds

	blitz.uses_charges = (ability.max_charges or 0) > 0

	local refill_buff = nil
	if blitz.uses_charges and not ability.has_cooldown then
		local buffs = Buff.list(unit)
		refill_buff = buffs and Buff.find_where(buffs, is_refill_timer) or nil
	end
	blitz.is_refilling = blitz.uses_charges and (ability.has_cooldown or refill_buff ~= nil)

	if refill_buff then
		local progress, seconds = refill_timer(refill_buff, blitz.count < blitz.max_count, gameplay_now())
		blitz.progress_percent_to_next_charge = progress * 100
		blitz.cooldown_seconds_to_next_charge = seconds
		blitz.progress_percent_to_max_charges = math.clamp((blitz.count + progress) / blitz.max_count * 100, 0, 100)
	end

end

mod.hud_studio_player_blitz_charges = Field
return Field
