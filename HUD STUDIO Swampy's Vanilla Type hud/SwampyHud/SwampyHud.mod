return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`SwampyHud` encountered an error loading the Darktide Mod Framework.")

		new_mod("SwampyHud", {
			mod_script       = "SwampyHud/scripts/mods/SwampyHud/SwampyHud",
			mod_data         = "SwampyHud/scripts/mods/SwampyHud/SwampyHud_data",
			mod_localization = "SwampyHud/scripts/mods/SwampyHud/SwampyHud_localization",
		})
	end,
	packages = {},
}
