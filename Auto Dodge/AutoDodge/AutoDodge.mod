return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`AutoDodge` encountered an error loading the Darktide Mod Framework.")

		new_mod("AutoDodge", {
			mod_script = "AutoDodge/scripts/mods/AutoDodge/AutoDodge",
			mod_data = "AutoDodge/scripts/mods/AutoDodge/AutoDodge_data",
			mod_localization = "AutoDodge/scripts/mods/AutoDodge/AutoDodge_localization",
		})
	end,
	packages = {},
}
