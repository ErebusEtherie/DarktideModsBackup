---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_state_team_read then
	return mod.hud_studio_player_state_team_read
end

local player_account_id = mod.dl.player.account_id
local has_extension, math_max = ScriptUnit.has_extension, math.max
local pairs, pcall, type = pairs, pcall, type

---@class StateTeamRead
local StateTeamRead = {}

---@param player DL_PlayerObject
---@return boolean
function StateTeamRead.is_bot(player)
	local ok, human_controlled = pcall(player.is_human_controlled, player)
	if not ok then
		return false
	end
	return human_controlled == false
end

---@param player DL_PlayerObject
---@return boolean
function StateTeamRead.is_speaking(player)
	local Managers = _G.Managers
	local chat_manager = Managers and Managers.chat or nil
	if not chat_manager then
		return false
	end

	local ok, account_id = pcall(player_account_id, player)
	if not ok or type(account_id) ~= "string" or account_id == "" then
		return false
	end

	local sessions_ok, sessions = pcall(chat_manager.sessions, chat_manager)
	if not sessions_ok or type(sessions) ~= "table" then
		return false
	end

	for _, session in pairs(sessions) do
		local participants = type(session) == "table" and session.participants or nil
		if type(participants) == "table" then
			for _, participant in pairs(participants) do
				if participant.account_id == account_id and participant.is_speaking then
					return true
				end
			end
		end
	end

	return false
end

---@param unit Unit | nil
---@param local_unit Unit | nil   your own live unit
---@return number count, number others, boolean with_you
function StateTeamRead.coherency(unit, local_unit)
	if not unit then
		return 0, 0, false
	end

	local coherency_extension = has_extension(unit, "coherency_system")
	if not coherency_extension then
		return 0, 0, false
	end

	local count = coherency_extension:num_units_in_coherency() or 0
	local with_you = local_unit ~= nil
		and local_unit ~= unit
		and coherency_extension:in_coherence_units()[local_unit] ~= nil

	return count, math_max(0, count - 1), with_you
end

mod.hud_studio_player_state_team_read = StateTeamRead

return StateTeamRead
