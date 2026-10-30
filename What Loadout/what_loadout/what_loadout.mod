return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`what_loadout` encountered an error loading the Darktide Mod Framework.")

		new_mod("what_loadout", {
			mod_script       = "what_loadout/scripts/mods/what_loadout/what_loadout",
			mod_data         = "what_loadout/scripts/mods/what_loadout/what_loadout_data",
			mod_localization = "what_loadout/scripts/mods/what_loadout/what_loadout_localization",
		})
	end,
	packages = {
		-- Melk's contract-card upper/lower frame used by the dossier.
		"packages/ui/views/contracts_view/contracts_view",
		-- Live-event card rails and their end-of-round skull ornament.
		"packages/ui/views/live_events_view/live_events_view",
		-- Saved-builds panel background gradient (matches what_stats' history browser).
		"packages/ui/views/end_player_view/end_player_view",
	},
}
