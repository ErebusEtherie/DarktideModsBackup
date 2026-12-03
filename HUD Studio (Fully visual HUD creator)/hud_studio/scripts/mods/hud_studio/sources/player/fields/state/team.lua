---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_state_team_fields then
	return mod.hud_studio_state_team_fields
end

local Party = mod:core(mod.hud_studio_player_party, "sources/player/party")
local StateTeamRead = mod:core(mod.hud_studio_player_state_team_read, "sources/player/reads/state_team_read")
local Player = mod.dl.player

local is_bot, is_speaking, read_coherency = StateTeamRead.is_bot, StateTeamRead.is_speaking, StateTeamRead.coherency
local get_local_player, get_spectated_player = Player.local_player, Player.spectated_player
local is_in_party = Party.is_in_party

---@class StateTeamFields : FieldWriter
local StateTeamFields = {}

---@param out table
local function write_defaults_local(out)
	out.bot, out.local_player, out.talking = false, false, false
	out.spectating, out.spectated = false, false
	out.in_party = false
	out.in_coherency, out.in_your_coherency = false, false
	out.coherency_count, out.coherency_others = 0, 0
end

StateTeamFields.write_defaults = write_defaults_local

---@param out table
---@param player DL_PlayerObject | nil
---@param unit Unit | nil
function StateTeamFields.write(out, player, unit)
	if not player then
		return write_defaults_local(out)
	end

	local local_player = get_local_player()

	local coherency_count, coherency_others, with_you =
		read_coherency(unit, local_player and local_player.player_unit or nil)
	out.coherency_count = coherency_count
	out.coherency_others = coherency_others
	out.in_coherency = coherency_others > 0
	out.in_your_coherency = with_you

	out.bot = is_bot(player)
	out.local_player = player == local_player
	out.in_party = is_in_party(player)
	out.talking = is_speaking(player)

	local spectated_player = get_spectated_player()
	local is_spectating = spectated_player ~= nil and spectated_player ~= local_player
	out.spectated = is_spectating and spectated_player == player
	out.spectating = is_spectating and out.local_player
end

mod.hud_studio_state_team_fields = StateTeamFields

return StateTeamFields
