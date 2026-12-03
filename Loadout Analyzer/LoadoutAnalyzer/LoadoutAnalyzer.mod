return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`LoadoutAnalyzer` encountered an error loading the Darktide Mod Framework.")

		new_mod("LoadoutAnalyzer", {
			mod_script       = "LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/LoadoutAnalyzer",
			mod_data         = "LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/LoadoutAnalyzer_data",
			mod_localization = "LoadoutAnalyzer/scripts/mods/LoadoutAnalyzer/LoadoutAnalyzer_localization",
		})
	end,
	packages = {},
}
