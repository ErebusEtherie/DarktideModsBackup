---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_state_team then
	return mod.hud_studio_player_state_team
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Party = mod:core(mod.hud_studio_player_party, "sources/player/party")
local Player = mod.dl.player

---@param player DL_PlayerObject
---@return boolean
local function is_bot(player)
	local ok, human_controlled = pcall(player.is_human_controlled, player)
	if not ok then
		return false
	end
	return human_controlled == false
end

---@param player DL_PlayerObject
---@return boolean
local function is_speaking(player)
	local Managers = _G.Managers
	local chat_manager = Managers and Managers.chat or nil
	if not chat_manager then
		return false
	end

	local ok, account_id = pcall(Player.account_id, player)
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
local function read_coherency(unit, local_unit)
	if not unit then
		return 0, 0, false
	end

	local coherency_extension = ScriptUnit.has_extension(unit, "coherency_system")
	if not coherency_extension then
		return 0, 0, false
	end

	local count = coherency_extension:num_units_in_coherency() or 0
	local with_you = local_unit ~= nil
		and local_unit ~= unit
		and coherency_extension:in_coherence_units()[local_unit] ~= nil

	return count, math.max(0, count - 1), with_you
end

---@type PlayerField
local Field = {
	fields = {
		state = {
			in_coherency = DataTypes.field("boolean", "whether this player is in coherency of at least 1 other player"),
			coherency_count = DataTypes.field(
				"number",
				"the game's own coherency count. NOTE: the player counts themselves, so being alone reads 1"
			),
			coherency_others = DataTypes.field("number", "how many OTHER players are in coherency with this one"),
			in_your_coherency = DataTypes.field(
				"boolean",
				"whether this player is in coherency with YOU. Always false on your own slot"
			),
			in_party = DataTypes.field("boolean", "whether this player slot is occupied and in your party"),

			bot = DataTypes.field("boolean", "whether this player slot is occupied by a bot"),
			local_player = DataTypes.field("boolean", "whether this player slot is occupied by a human"),

			talking = DataTypes.field("boolean", "whether this player is speaking on voice chat"),

			spectating = DataTypes.local_field("boolean", "whether you are spectating"),

			spectated = DataTypes.field("boolean", "whether this player is the one you are currently watching"),
		},
	},

	field_meta = {
		["state.bot"] = { section = "identity" },
		["state.local_player"] = { section = "identity" },
		["state.in_party"] = { section = "team" },
		["state.in_coherency"] = { section = "team" },
		["state.coherency_count"] = { section = "team" },
		["state.coherency_others"] = { section = "team" },
		["state.in_your_coherency"] = { section = "team" },
		["state.talking"] = { section = "team" },
		["state.spectating"] = { section = "team" },
		["state.spectated"] = { section = "team" },
	},
}

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local state = values.state or {}
	values.state = state

	if not player then
		state.bot, state.local_player, state.talking = false, false, false
		state.spectating, state.spectated = false, false
		state.in_party = false
		state.in_coherency, state.in_your_coherency = false, false
		state.coherency_count, state.coherency_others = 0, 0
		return
	end

	local local_player = Player.local_player()

	local coherency_count, coherency_others, with_you =
		read_coherency(unit, local_player and local_player.player_unit or nil)
	state.coherency_count = coherency_count
	state.coherency_others = coherency_others
	state.in_coherency = coherency_others > 0
	state.in_your_coherency = with_you

	state.bot = is_bot(player)
	state.local_player = player == local_player
	state.in_party = Party.is_in_party(player)
	state.talking = is_speaking(player)

	local spectated_player = Player.spectated_player()
	local is_spectating = spectated_player ~= nil and spectated_player ~= local_player
	state.spectated = is_spectating and spectated_player == player
	state.spectating = is_spectating and state.local_player
end

mod.hud_studio_player_state_team = Field
return Field
