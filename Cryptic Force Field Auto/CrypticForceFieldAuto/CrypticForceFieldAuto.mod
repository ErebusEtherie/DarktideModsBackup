return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`CrypticForceFieldAuto` encountered an error loading the Darktide Mod Framework.")

		new_mod("CrypticForceFieldAuto", {
			mod_script       = "CrypticForceFieldAuto/scripts/mods/CrypticForceFieldAuto/CrypticForceFieldAuto",
			mod_data         = "CrypticForceFieldAuto/scripts/mods/CrypticForceFieldAuto/CrypticForceFieldAuto_data",
			mod_localization = "CrypticForceFieldAuto/scripts/mods/CrypticForceFieldAuto/CrypticForceFieldAuto_localization",
		})
	end,
	packages = {},
}
