---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_stimms_wielded then
	return mod.hud_studio_player_stimms_wielded
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Pocketable = mod:core(mod.hud_studio_player_pocketable_read, "sources/player/reads/pocketable_read")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local Player = mod.dl.player

local STIM_SLOT = WieldedSlot.STIMM

---@type PlayerField
local Field = {
	fields = {
		stimms = {
			stimm_is_equipped = DataTypes.field("boolean", "whether the carried stim is currently in hand"),
		},
	},
	field_meta = {
		["stimms.stimm_is_equipped"] = { section = "status" },
	},
}

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local stimms = values.stimms or {}
	values.stimms = stimms

	local unit_data = unit and Player.extensions(unit, "unit_data_system")

	stimms.stimm_is_equipped = unit_data ~= nil
		and WieldedSlot.read(unit_data) == STIM_SLOT
		and Pocketable.read(unit, STIM_SLOT) ~= nil
end

mod.hud_studio_player_stimms_wielded = Field
return Field
