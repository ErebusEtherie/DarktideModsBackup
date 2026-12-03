return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`OpeningSalvo` encountered an error loading the Darktide Mod Framework.")

		new_mod("OpeningSalvo", {
			mod_script = "OpeningSalvo/scripts/mods/OpeningSalvo/OpeningSalvo",
			mod_data = "OpeningSalvo/scripts/mods/OpeningSalvo/OpeningSalvo_data",
			mod_localization = "OpeningSalvo/scripts/mods/OpeningSalvo/OpeningSalvo_localization",
		})
	end,
	packages = {},
}
