return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`BossThresholds` encountered an error loading the Darktide Mod Framework.")

		new_mod("BossThresholds", {
			mod_script       = "BossThresholds/scripts/mods/BossThresholds/BossThresholds",
			mod_data         = "BossThresholds/scripts/mods/BossThresholds/BossThresholds_data",
			mod_localization = "BossThresholds/scripts/mods/BossThresholds/BossThresholds_localization",
		})
	end,
	packages = {},
}
