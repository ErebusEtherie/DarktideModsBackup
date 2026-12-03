return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`Maintenance` encountered an error loading the Darktide Mod Framework.")

		new_mod("Maintenance", {
			mod_script       = "Maintenance/scripts/mods/Maintenance/Maintenance",
			mod_data         = "Maintenance/scripts/mods/Maintenance/Maintenance_data",
			mod_localization = "Maintenance/scripts/mods/Maintenance/Maintenance_localization",
		})
	end,
	version = "1.0.1",
	packages = {},
}
