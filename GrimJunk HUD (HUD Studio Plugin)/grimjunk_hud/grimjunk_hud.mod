return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`grimjunk_hud` encountered an error loading the Darktide Mod Framework.")

		new_mod("grimjunk_hud", {
			mod_script = "grimjunk_hud/scripts/mods/grimjunk_hud/grimjunk_hud",
			mod_data = "grimjunk_hud/scripts/mods/grimjunk_hud/grimjunk_hud_data",
			mod_localization = "grimjunk_hud/scripts/mods/grimjunk_hud/grimjunk_hud_localization",
		})
	end,
	packages = {},
}
