return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`havoc_tally` encountered an error loading the Darktide Mod Framework.")

		new_mod("havoc_tally", {
			mod_script       = "havoc_tally/scripts/mods/havoc_tally/havoc_tally",
			mod_data         = "havoc_tally/scripts/mods/havoc_tally/havoc_tally_data",
			mod_localization = "havoc_tally/scripts/mods/havoc_tally/havoc_tally_localization",
		})
	end,
}
