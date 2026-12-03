return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`Automation` encountered an error loading the Darktide Mod Framework.")

		new_mod("Automation", {
			mod_script       = "Automation/scripts/mods/Automation/Automation",
			mod_data         = "Automation/scripts/mods/Automation/Automation_data",
			mod_localization = "Automation/scripts/mods/Automation/Automation_localization",
		})
	end,
	packages = {},
}
