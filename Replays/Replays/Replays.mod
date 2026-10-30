return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`Replays` encountered an error loading the Darktide Mod Framework.")

		new_mod("Replays", {
			mod_script       = "Replays/scripts/mods/Replays/Replays",
			mod_data         = "Replays/scripts/mods/Replays/Replays_data",
			mod_localization = "Replays/scripts/mods/Replays/Replays_localization",
		})
	end,
	packages = {},
}
