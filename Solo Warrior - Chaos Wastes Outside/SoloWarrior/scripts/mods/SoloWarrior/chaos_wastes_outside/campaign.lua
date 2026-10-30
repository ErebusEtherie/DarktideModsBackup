local mod = get_mod("SoloWarrior")
local SoloWarrior = get_mod("SoloWarrior")

local Campaign = {}
Campaign.nodes = {
	{ id = "cwo_day", label = mod:localize("cwo_day"), tier = 1, time_of_day = "day", expedition = "sand_vortex", expedition_event = "spawn_sand_vortex", map_position = { 2430, 380 }, requires = { "no_mans_land" }, launch_handler = "chaos_wastes_outside" },
	-- Keep the node IDs so previously saved campaign progress remains valid.
	{ id = "cwo_sunset", label = mod:localize("cwo_sunset"), tier = 2, time_of_day = "darkness", expedition = "lightning", expedition_event = "lightning_strikes_targeted_random_player_looping", map_position = { 2650, 380 }, requires = { "cwo_day" }, launch_handler = "chaos_wastes_outside" },
	{ id = "cwo_night", label = mod:localize("cwo_night"), tier = 3, time_of_day = "dawn", expedition = "nurgle_flies", expedition_event = "spawn_nurgle_flies", map_position = { 2860, 380 }, requires = { "cwo_sunset" }, launch_handler = "chaos_wastes_outside" },
}

function Campaign.register()
	if not SoloWarrior or not SoloWarrior.register_campaign_extension then
		mod:error("Solo Warrior campaign extension API is unavailable")
		return false
	end
	return SoloWarrior.register_campaign_extension("ChaosWastesOutside", { nodes = Campaign.nodes }) == true
end

function Campaign.record_completion(node_id)
	local campaign_api = SoloWarrior and SoloWarrior._campaign_api
	if not campaign_api or type(campaign_api.record_completion) ~= "function" then
		mod:error("Solo Warrior campaign progress API is unavailable")
		return false
	end
	return campaign_api.record_completion(node_id)
end

return Campaign
