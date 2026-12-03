---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_state_read then
	return mod.hud_studio_player_state_read
end

local UIHudSettings = mod:original_require("scripts/settings/ui/ui_hud_settings")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")

local read_wielded_slot, LUGGABLE_SLOT = WieldedSlot.read, WieldedSlot.LUGGABLE
local player_status_icons, player_status_colors = UIHudSettings.player_status_icons, UIHudSettings.player_status_colors
local has_extension, math_max, pcall = ScriptUnit.has_extension, math.max, pcall
local gameplay_now = mod.dl.time.gameplay
local Managers = _G.Managers

local ASSIST_INTERACTIONS = {
	revive = true, 
	rescue = true, 
	pull_up = true, 
	remove_net = true, 
}

---@class StateRead
local StateRead = {}

---@param unit Unit
---@return boolean reviving, boolean being_revived
function StateRead.assist(unit)
	local unit_data = has_extension(unit, "unit_data_system")
	if not unit_data then
		return false, false
	end

	local assisted_state = unit_data:read_component("assisted_state_input")
	local being_revived = assisted_state ~= nil and assisted_state.in_progress == true

	local interaction = unit_data:read_component("interaction")
	local reviving = interaction ~= nil
		and interaction.state == "is_interacting"
		and ASSIST_INTERACTIONS[interaction.type] == true

	return reviving, being_revived
end

local state_dead = "dead"
local state_hogtied = "hogtied"
local state_pounced = "pounced"
local state_netted = "netted"
local state_warp_grabbed = "warp_grabbed"
local state_vortex_grabbed = "vortex_grabbed"
local state_mutant_charged = "mutant_charged"
local state_consumed = "consumed"
local state_grabbed = "grabbed"
local state_knocked_down = "knocked_down"
local state_ledge_hanging = "ledge_hanging"
local state_luggable = "luggable"

---@param state table  the leaves already written this frame
---@return string|nil status_icon, table|nil status_color
function StateRead.status(state)
	local status = (state.dead and state_dead)
		or (state.hogtied and state_hogtied)
		or (state.pounced and state_pounced)
		or (state.netted and state_netted)
		or (state.warp_grabbed and state_warp_grabbed)
		or (state.vortex_grabbed and state_vortex_grabbed)
		or (state.mutant_charged and state_mutant_charged)
		or (state.consumed and state_consumed)
		or (state.grabbed and state_grabbed)
		or (state.downed and state_knocked_down)
		or (state.ledge_hanging and state_ledge_hanging)
		or (state.carrying_luggable and state_luggable)

	if not status then
		return nil, nil
	end

	return player_status_icons[status], player_status_colors[status]
end

---@param unit Unit
---@return boolean
function StateRead.carrying_luggable(unit)
	local unit_data = has_extension(unit, "unit_data_system")
	return unit_data ~= nil and read_wielded_slot(unit_data) == LUGGABLE_SLOT
end

---@param player DL_PlayerObject | nil
---@param hogtied boolean
---@return number
function StateRead.seconds_until_rescuable(player, hogtied)
	if not player or hogtied then
		return 0
	end

	local game_mode = Managers and Managers.state and Managers.state.game_mode or nil

	local gameplay_time = gameplay_now()

	if not gameplay_time or not game_mode then
		return 0
	end

	local ok, ready_time = pcall(game_mode.player_time_until_spawn, game_mode, player)
	if not ok or not ready_time then
		return 0
	end

	return math_max(0, ready_time - gameplay_time)
end

mod.hud_studio_player_state_read = StateRead

return StateRead
