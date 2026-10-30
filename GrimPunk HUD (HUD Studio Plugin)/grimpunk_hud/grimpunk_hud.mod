return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`grimpunk_hud` encountered an error loading the Darktide Mod Framework.")

		new_mod("grimpunk_hud", {
			mod_script = "grimpunk_hud/scripts/mods/grimpunk_hud/grimpunk_hud",
			mod_data = "grimpunk_hud/scripts/mods/grimpunk_hud/grimpunk_hud_data",
			mod_localization = "grimpunk_hud/scripts/mods/grimpunk_hud/grimpunk_hud_localization",
		})
	end,
	packages = {},
}
