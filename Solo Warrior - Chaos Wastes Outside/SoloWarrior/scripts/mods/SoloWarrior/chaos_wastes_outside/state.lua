local mod = get_mod("SoloWarrior")

local state = mod._run_state or {
	launch_pending = false,
	active = false,
	campaign_node_id = nil,
	zone_index = nil,
	zone_count = nil,
	archetype = nil,
	shop_hint_shown = false,
	boons = {},
	wave_triggers = {},
	pending_encounters = {},
	purchase_pending = nil,
	majoris_index = 0,
	time_of_day = nil,
	expedition_event_id = nil,
	restore_pending = false,
	gameplay_entered = false,
	dormant_host_sections = {},
	portal_ritual_sections = {},
	relic_capture_player_count = 0,
}
mod._run_state = state
state.wave_triggers = state.wave_triggers or {}
state.pending_encounters = state.pending_encounters or {}
state.relic_capture_player_count = state.relic_capture_player_count or 0

local State = {}
function State.get() return state end
local function matching_solo_warrior_launch()
	return mod:is_enabled() and mod._solo_warrior_run_active == true
		and mod._solo_warrior_mission_id == "exp_wastes"
end
function State.ensure_active()
	local mechanism = Managers.mechanism
	local actual_name = mechanism and mechanism.mechanism_name and mechanism:mechanism_name()
	local mechanism_data = mechanism and mechanism._mechanism and mechanism._mechanism._mechanism_data
	local matching_mission = not mechanism_data or not mechanism_data.mission_name
		or mechanism_data.mission_name == "exp_wastes"
	if state.launch_pending and matching_solo_warrior_launch()
		and actual_name == "expedition" and matching_mission then
		state.launch_pending = false
		state.active = true
		mod._chaos_wastes_outside_active = true
		mod:info("Chaos Wastes Outside activated for the Expedition mechanism")
	end
	return state.active == true and matching_solo_warrior_launch()
		and actual_name == "expedition" and matching_mission
end
function State.is_active()
	return State.ensure_active()
end
function State.begin(campaign_node_id, time_of_day, expedition_event_id)
	mod._cwo_site_work_groups = {}
	mod._external_encounter_seq = 0
	state.launch_pending = true
	state.active = false
	state.campaign_node_id = campaign_node_id
	state.zone_index = nil
	state.zone_count = nil
	state.archetype = nil
	state.shop_hint_shown = false
	state.boons = {}
	state.wave_triggers = {}
	state.pending_encounters = {}
	state.early_extraction_suppressed = {}
	state.early_extraction_completion_blocked = false
	state.early_extraction_interaction_error = false
	state.purchase_pending = nil
	state.majoris_index = 0
	state.time_of_day = time_of_day
	state.expedition_event_id = expedition_event_id
	state.restore_pending = false
	state.gameplay_entered = false
	state.dormant_host_sections = {}
	state.portal_ritual_sections = {}
	state.relic_capture_player_count = 0
	mod._chaos_wastes_outside_active = nil
end
function State.activate()
	if not state.launch_pending or not matching_solo_warrior_launch() then return false end
	state.launch_pending = false
	state.active = true
	mod._chaos_wastes_outside_active = true
	mod:info("Chaos Wastes Outside activated")
	return true
end
function State.set_zone(index, count)
	if type(index) == "number" then state.zone_index = index end
	if type(count) == "number" then state.zone_count = count end
end
function State.record_boon(name)
	if type(name) ~= "string" then return end
	state.boons[name] = (state.boons[name] or 0) + 1
end
function State.reset(reason)
	mod._cwo_site_work_groups = {}
	if state.active or state.launch_pending then mod:info("Expedition run reset: " .. tostring(reason)) end
	state.launch_pending = false
	state.active = false
	state.campaign_node_id = nil
	state.zone_index = nil
	state.zone_count = nil
	state.archetype = nil
	state.shop_hint_shown = false
	state.boons = {}
	state.wave_triggers = {}
	state.pending_encounters = {}
	state.early_extraction_suppressed = {}
	state.early_extraction_completion_blocked = false
	state.early_extraction_interaction_error = false
	state.purchase_pending = nil
	state.majoris_index = 0
	state.time_of_day = nil
	state.expedition_event_id = nil
	state.restore_pending = false
	state.gameplay_entered = false
	state.dormant_host_sections = {}
	state.portal_ritual_sections = {}
	state.relic_capture_player_count = 0
	mod._chaos_wastes_outside_active = nil
end

return State
