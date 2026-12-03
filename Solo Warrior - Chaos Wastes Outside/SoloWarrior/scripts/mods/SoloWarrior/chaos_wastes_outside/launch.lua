local mod = get_mod("SoloWarrior")
local SoloWarrior = get_mod("SoloWarrior")
local SoloPlay = get_mod("SoloPlay")
local State = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/chaos_wastes_outside/state")
local AssetLoader = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/chaos_wastes_outside/asset_loader")
local MissionTemplates = require("scripts/settings/mission/mission_templates")

local Launch = {}

local function expedition_mission_id()
	local template = MissionTemplates.exp_wastes
	return template and template.mechanism_name == "expedition" and "exp_wastes" or nil
end

local theme_circumstance = { day = "default", dawn = "exps_dawn", darkness = "exps_dark" }

function Launch.start(campaign_node_id, selected_time_of_day, selected_event_id)
	local realms = SoloWarrior._realms_integration
	local queue_transition = realms and type(realms.can_queue_mission_transition) == "function"
		and realms.can_queue_mission_transition()
	if not SoloPlay or not SoloPlay.can_start_game() and not queue_transition then
		mod:echo(mod:localize("cwo_launch_unavailable"))
		return false
	end
	local mission_id = expedition_mission_id()
	if not mission_id then
		mod:error("No Expedition mission template exists in this game build")
		mod:echo(mod:localize("cwo_expedition_unavailable"))
		return false
	end

	local campaign_node = campaign_node_id and SoloWarrior._campaign_api and SoloWarrior._campaign_api.node(campaign_node_id)
	local time_of_day = campaign_node and campaign_node.time_of_day or selected_time_of_day
	local event_id = campaign_node and campaign_node.expedition_event or selected_event_id
	local circumstance = theme_circumstance[time_of_day]
	if not circumstance then
		mod:error("Unknown native Expedition lighting selection: " .. tostring(time_of_day))
		return false
	end
	local tier = campaign_node and tonumber(campaign_node.tier) or tonumber(mod:get("difficulty_tier")) or 1
	mod:set("difficulty_tier", tier)
	mod._active_difficulty_tier = tier
	State.begin(campaign_node_id, time_of_day, event_id)
	mod:info("Chaos Wastes Outside launch requested: campaign=" .. tostring(campaign_node_id)
		.. ", lighting=" .. tostring(time_of_day) .. ", circumstance=" .. circumstance
		.. ", expedition_event=" .. tostring(event_id)
		.. ", tier=" .. tostring(tier))
	SoloPlay:set("choose_mission", mission_id)
	-- Stock Expedition circumstances select the native level theme at generation.
	-- Event selection is independent and is started by ExpeditionLogicServer.
	SoloPlay:set("choose_circumstance", circumstance)
	SoloWarrior._menu_circumstance_id = "default"
	SoloWarrior._menu_mode = campaign_node_id and "campaign" or "chaos_wastes_outside"
	SoloWarrior._menu_mission_id = mission_id
	SoloWarrior._menu_campaign_node_id = campaign_node_id
	SoloWarrior._menu_expedition_event_id = "none"
	SoloWarrior._chaos_wastes_outside_launch_pending = true
	SoloWarrior._solo_warrior_campaign_launch_pending = campaign_node_id ~= nil
	SoloWarrior._solo_warrior_campaign_launch_node_id = campaign_node_id
	SoloWarrior._solo_warrior_campaign_debug_launch = false
	SoloWarrior._solo_warrior_launch_pending = true
	AssetLoader.request()
	local run_context = {
		mode = "chaos_wastes_outside",
		mission_id = mission_id,
		difficulty = tier,
		campaign_node_id = campaign_node_id,
		time_of_day = time_of_day,
		expedition_event_id = event_id or "none",
	}
	if queue_transition then
		local ok_context, mission_context = pcall(SoloPlay.gen_normal_mission_context)
		if not ok_context or type(mission_context) ~= "table" then
			if SoloWarrior._cwo_abort_launch then SoloWarrior._cwo_abort_launch("Realms transition context failed") end
			mod:error("Could not build Chaos Wastes Outside Realms transition: " .. tostring(mission_context))
			return false
		end
		local queued, reason = realms.queue_mission_transition(mission_context, run_context)
		if not queued then
			if SoloWarrior._cwo_abort_launch then SoloWarrior._cwo_abort_launch("Realms rejected transition") end
			mod:echo(tostring(reason or mod:localize("cwo_launch_unavailable")))
			return false
		end
		return true
	end
	if realms and type(realms.set_host_run_context) == "function" then
		realms.set_host_run_context(run_context)
	end
	local ok, result = pcall(SoloPlay.start_game, "normal")
	if not ok or result == false then
		if SoloWarrior._cwo_abort_launch then SoloWarrior._cwo_abort_launch("Solo Play launch failed") end
		mod:error("Chaos Wastes Outside could not start: " .. tostring(result))
		return false
	end
	if not State.get().launch_pending and not State.get().active then return false end
	return true
end

return Launch
