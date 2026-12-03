return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`PerfPatch` encountered an error loading the Darktide Mod Framework.")

		new_mod("PerfPatch", {
			mod_script       = "PerfPatch/scripts/mods/PerfPatch/PerfPatch",
			mod_data         = "PerfPatch/scripts/mods/PerfPatch/PerfPatch_data",
			mod_localization = "PerfPatch/scripts/mods/PerfPatch/PerfPatch_localization",
		})
	end,
	packages = {},
	version = "0.1.0",
}
