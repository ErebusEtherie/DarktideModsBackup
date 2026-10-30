---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_stimms_active then
	return mod.hud_studio_player_stimms_active
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Buff = mod:core(mod.hud_studio_player_buff_read, "sources/player/reads/buff_read")

local SYRINGE_KEYWORD = "syringe"

local STIMM_ID_BY_BUFF = {
	syringe_heal_corruption_buff = "syringe_corruption_pocketable",
	syringe_ability_boost_buff = "syringe_ability_boost_pocketable",
	syringe_power_boost_buff = "syringe_power_boost_pocketable",
	syringe_speed_boost_buff = "syringe_speed_boost_pocketable",
	syringe_broker_buff = "syringe_broker_pocketable",
}

---@param unit Unit | nil
---@return number, number, string | nil
local function read_active_stim(unit)
	local buffs = Buff.list(unit)

	if not buffs then
		return 0, 0, nil
	end

	local seconds_remaining, percent_remaining = 0, 0
	local active_buff = nil

	for i = 1, #buffs do
		if Buff.has_keyword(buffs[i], SYRINGE_KEYWORD) then
			local progress, remaining = Buff.remaining(buffs[i])

			if remaining > seconds_remaining then
				seconds_remaining, percent_remaining = remaining, progress * 100
				active_buff = buffs[i]
			end
		end
	end

	local buff_name = active_buff and active_buff:template_name()

	return seconds_remaining, percent_remaining, buff_name and (STIMM_ID_BY_BUFF[buff_name] or buff_name) or nil
end

---@type PlayerField
local Field = {
	fields = {
		stimms = {
			active_id = DataTypes.local_id_field(
				"stimm",
				"id of the injected stim currently active, in the same ids as the held stimm's"
			),
			active = DataTypes.local_field("boolean", "whether an injected stim is currently active"),
			active_seconds_remaining = DataTypes.local_field("number", "stim duration remaining"),
			active_percent_remaining = DataTypes.local_field("number", "% stim duration remaining; 100 = full duration"),
		},
	},
	field_meta = {
		["stimms.active_id"] = { section = "id" },
		["stimms.active"] = { section = "status" },
		["stimms.active_seconds_remaining"] = { section = "status" },
		["stimms.active_percent_remaining"] = { section = "status" },
	},
}

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local stimms = values.stimms or {}
	values.stimms = stimms

	stimms.active_seconds_remaining, stimms.active_percent_remaining, stimms.active_id = read_active_stim(unit)
	stimms.active = stimms.active_seconds_remaining > 0
end

mod.hud_studio_player_stimms_active = Field
return Field
