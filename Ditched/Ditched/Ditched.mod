return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`Ditched` encountered an error loading the Darktide Mod Framework.")

		new_mod("Ditched", {
			mod_script = "Ditched/scripts/mods/Ditched/Ditched",
			mod_data = "Ditched/scripts/mods/Ditched/Ditched_data",
			mod_localization = "Ditched/scripts/mods/Ditched/Ditched_localization",
		})
	end,
	packages = {},
}
