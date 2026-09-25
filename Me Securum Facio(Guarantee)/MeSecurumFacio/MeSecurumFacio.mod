return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`MeSecurumFacio` encountered an error loading the Darktide Mod Framework.")

		new_mod("MeSecurumFacio", {
			mod_script       = "MeSecurumFacio/scripts/mods/MeSecurumFacio/MeSecurumFacio",
			mod_data         = "MeSecurumFacio/scripts/mods/MeSecurumFacio/MeSecurumFacio_data",
			mod_localization = "MeSecurumFacio/scripts/mods/MeSecurumFacio/MeSecurumFacio_localization",
		})
	end,
	load_after = {
		"dmf",
	},
	packages = {},
}
