local mod = get_mod("LoadoutMonitor")
if not mod.loading_plugin_round("AML") then return end
local replays = get_mod("Replays")
if not replays then return end
mod:hook(replays.rec.hudlink,"note_focus_change",function(func,profile)
	local changed = func(profile)
	if changed then
		 local hud = Managers.ui and Managers.ui:get_hud()
		 local handler = hud and hud:element("HudElementTeamPanelHandler")
		 local panels = handler and handler._player_panels_array
		 if panels then
			for i = 1,#panels do
				panels[i].panel.loadout_intel_setting = nil
			end		 
		 end
	end
	return changed
end)
return true