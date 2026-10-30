---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_signals_sound then
	return mod.hud_studio_signals_sound
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")

---@type table<string, string>
local SOUND_SIGNAL = {
	["wwise/events/player/play_player_dodge_melee_success"] = "dodged_melee_attack",
	["wwise/events/player/play_player_dodge_melee_success_specials"] = "dodged_melee_attack",
}

---@type SignalFeed
local Sound = {
	fields = {
		defence = {
			dodged_melee_attack = DataTypes.field("boolean", "once per melee attack your dodge beat"),
		},
	},
	field_meta = {
		["defence.dodged_melee_attack"] = { label = "Dodged Melee Attack" },
	},
}

local installed = false
---@type SignalSlot|nil
local reported_slot = nil

---@param file_path string
local function on_resource_event(_, file_path)
	local signal = SOUND_SIGNAL[file_path]
	if not signal then
		return
	end
	local slot = reported_slot
	local unit = slot and slot.unit
	if unit == nil then
		return
	end

	local Player = mod.dl.player
	if Player.is_dead(unit) or Player.is_disabled(unit) then
		return
	end
	slot.pending[signal] = true
end

---@param slot SignalSlot
function Sound.watch(slot)
	reported_slot = slot
	if installed then
		return
	end
	installed = true
	mod:hook_safe("WwiseWorld", "trigger_resource_event", on_resource_event)
end

mod.hud_studio_signals_sound = Sound
return Sound
