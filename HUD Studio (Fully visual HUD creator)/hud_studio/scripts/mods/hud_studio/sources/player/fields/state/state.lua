---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_state_fields then
	return mod.hud_studio_state_fields
end

local PlayerUnitStatus = mod:original_require("scripts/utilities/attack/player_unit_status")
local StateRead = mod:core(mod.hud_studio_player_state_read, "sources/player/reads/state_read")
local Player = mod.dl.player
local Gameplay = mod.dl.gameplay

local read_assist, read_status = StateRead.assist, StateRead.status
local read_carrying_luggable = StateRead.carrying_luggable
local read_seconds_until_rescuable = StateRead.seconds_until_rescuable
local player_component, player_is_disabled = Player.component, PlayerUnitStatus.is_disabled
local is_in_hub, is_social_space = Gameplay.is_in_hub, Gameplay.is_social_space
local pcall, unit_alive = pcall, Unit.alive

---@class StateFields : FieldWriter
local StateFields = {}

---@param out table
local function write_defaults_local(out)
	out.exists = false
	out.warp_grabbed, out.disabled, out.requires_help = false, false, false
	out.dead, out.alive, out.in_play = false, false, false
	out.downed, out.hogtied, out.ledge_hanging = false, false, false
	out.pounced, out.netted, out.grabbed = false, false, false
	out.mutant_charged, out.consumed, out.vortex_grabbed = false, false, false
	out.carrying_luggable = false
	out.being_revived, out.reviving = false, false
	out.status_icon, out.status_color = nil, nil
	out.seconds_until_rescuable = 0
end

StateFields.write_defaults = write_defaults_local

---@param out table
---@param player DL_PlayerObject | nil
---@param unit Unit | nil
function StateFields.write(out, player, unit)

	if not player then
		return write_defaults_local(out)
	end

	out.exists = true

	local dead = not unit_alive(unit) and not is_in_hub()
	out.dead = dead
	out.alive = not dead

	local character_state = not dead and player_component(unit, "character_state") or nil
	local disabled_state = not dead and player_component(unit, "disabled_character_state") or nil
	local disabled, requires_help = false, false
	if character_state then
		disabled, requires_help = player_is_disabled(character_state)
	end
	out.disabled = disabled or false
	out.requires_help = requires_help or false
	local state_name = character_state and character_state.state_name

	local disabling_type = disabled_state and disabled_state.is_disabled and disabled_state.disabling_type
	out.downed = state_name == "knocked_down"
	out.hogtied = state_name == "hogtied"
	out.in_play = not dead and not out.hogtied
	out.ledge_hanging = state_name == "ledge_hanging"
	out.pounced = disabling_type == "pounced"
	out.netted = disabling_type == "netted"
	out.grabbed = disabling_type == "grabbed"
	out.warp_grabbed = disabling_type == "warp_grabbed"
	out.mutant_charged = disabling_type == "mutant_charged"
	out.consumed = disabling_type == "consumed"
	out.vortex_grabbed = disabling_type == "vortex_grabbed"

	out.carrying_luggable = not dead and not out.disabled and read_carrying_luggable(unit) or false

	if dead then
		out.reviving, out.being_revived = false, false
	else
		local assist_ok, reviving, being_revived = pcall(read_assist, unit)
		out.reviving = assist_ok and reviving or false
		out.being_revived = assist_ok and being_revived or false
	end

	if is_social_space() then
		out.status_icon, out.status_color = nil, nil
	else
		out.status_icon, out.status_color = read_status(out)
	end

	out.seconds_until_rescuable = dead and read_seconds_until_rescuable(player, out.hogtied) or 0
end

mod.hud_studio_state_fields = StateFields

return StateFields
