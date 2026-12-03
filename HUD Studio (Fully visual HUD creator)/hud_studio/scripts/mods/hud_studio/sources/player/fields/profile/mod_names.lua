---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_profile_mod_names_fields then
	return mod.hud_studio_profile_mod_names_fields
end

local Player = mod.dl.player
local SynRead = mod:core(mod.hud_studio_player_syn_read, "sources/player/reads/state_your_name_read")
local TlRead = mod:core(mod.hud_studio_player_tl_read, "sources/player/reads/true_level_read")

local read_name, read_player_profile = Player.name, Player.profile
local read_syn_name, read_tl_name = SynRead.read, TlRead.read

---@class ProfileModNamesFields : FieldWriter
local ProfileModNamesFields = {}

---@param out table
local function write_defaults_local(out)
	out.syn_display_name, out.tl_display_name = nil, nil
end

ProfileModNamesFields.write_defaults = write_defaults_local

---@param out table
---@param player DL_PlayerObject | nil
---@param time_now number | nil
function ProfileModNamesFields.write(out, player, time_now)

	if not player then
		return write_defaults_local(out)
	end

	local player_name = read_name(player) or nil
	local player_profile = read_player_profile(player)
	local character_id = player_profile and player_profile.character_id

	if
		not character_id
		or not player_name
		or not (player.is_human_controlled and player:is_human_controlled())
	then
		out.syn_display_name = player_name
		out.tl_display_name = player_name
	else
		out.syn_display_name = read_syn_name(player, character_id, player_name, time_now)
		out.tl_display_name = read_tl_name(character_id, player_name, time_now)
	end
end

mod.hud_studio_profile_mod_names_fields = ProfileModNamesFields

return ProfileModNamesFields
