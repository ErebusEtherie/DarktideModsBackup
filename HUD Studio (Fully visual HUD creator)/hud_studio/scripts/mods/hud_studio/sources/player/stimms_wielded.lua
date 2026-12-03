---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_stimms_wielded then
	return mod.hud_studio_player_stimms_wielded
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Pocketable = mod:core(mod.hud_studio_player_pocketable_read, "sources/player/reads/pocketable_read")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")

local player_extensions, wielded_read, pocketable_read = mod.dl.player.extensions, WieldedSlot.read, Pocketable.read

local STIM_SLOT = WieldedSlot.STIMM

---@type PlayerField
local Field = {
	fields = {
		stimms = {
			stimm_is_equipped = DataTypes.boolean({ short = "Is the carried stim in hand?" }),
		},
	},
	field_meta = {
		["stimms.stimm_is_equipped"] = { section = "status" },
	},
	write = function(values, player, unit, time_now)
		local stimms = values.stimms or {}
		values.stimms = stimms

		local unit_data = unit and player_extensions(unit, "unit_data_system")

		stimms.stimm_is_equipped = unit_data ~= nil
			and wielded_read(unit_data) == STIM_SLOT
			and pocketable_read(unit, STIM_SLOT) ~= nil
	end,
}

mod.hud_studio_player_stimms_wielded = Field
return Field
