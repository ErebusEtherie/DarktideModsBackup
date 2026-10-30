---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_blitz_wielded then
	return mod.hud_studio_player_blitz_wielded
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local Player = mod.dl.player

---@type PlayerField
local Field = {
	fields = {
		blitz = {
			is_equipped = DataTypes.field("boolean", "whether the blitz is currently in hand"),
		},
	},
	field_meta = {
		["blitz.is_equipped"] = { section = "state" },
	},
}

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local blitz = values.blitz or {}
	values.blitz = blitz

	local unit_data = unit and Player.extensions(unit, "unit_data_system")
	blitz.is_equipped = unit_data ~= nil and WieldedSlot.read(unit_data) == WieldedSlot.BLITZ
end

mod.hud_studio_player_blitz_wielded = Field
return Field
