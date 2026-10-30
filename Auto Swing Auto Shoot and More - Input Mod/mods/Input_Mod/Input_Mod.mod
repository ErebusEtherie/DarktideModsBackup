return {
	version = "1.7.3",
	run = function()
		fassert(rawget(_G, "new_mod"), "`Input_Mod` requires the Darktide Mod Framework.")

		new_mod("Input_Mod", {
			mod_script = "Input_Mod/scripts/mods/Input_Mod/Input_Mod",
			mod_data = "Input_Mod/scripts/mods/Input_Mod/Input_Mod_data",
			mod_localization = "Input_Mod/scripts/mods/Input_Mod/Input_Mod_localization",
		})
	end,
	packages = {},
}
