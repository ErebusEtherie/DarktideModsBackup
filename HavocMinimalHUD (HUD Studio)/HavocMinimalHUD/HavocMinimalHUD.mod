return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`HavocMinimalHUD` encountered an error loading the Darktide Mod Framework.")

		new_mod("HavocMinimalHUD", {
			mod_script = "HavocMinimalHUD/scripts/mods/HavocMinimalHUD/HavocMinimalHUD",
			mod_data = "HavocMinimalHUD/scripts/mods/HavocMinimalHUD/HavocMinimalHUD_data",
			mod_localization = "HavocMinimalHUD/scripts/mods/HavocMinimalHUD/HavocMinimalHUD_localization",
		})
	end,
	packages = {},
}
