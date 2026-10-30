return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`FuryOfTheFaithfulEnhanced` encountered an error loading the Darktide Mod Framework.")

		new_mod("FuryOfTheFaithfulEnhanced", {
			mod_script       = "FuryOfTheFaithfulEnhanced/scripts/mods/FuryOfTheFaithfulEnhanced/FuryOfTheFaithfulEnhanced",
			mod_data         = "FuryOfTheFaithfulEnhanced/scripts/mods/FuryOfTheFaithfulEnhanced/FuryOfTheFaithfulEnhanced_data",
			mod_localization = "FuryOfTheFaithfulEnhanced/scripts/mods/FuryOfTheFaithfulEnhanced/FuryOfTheFaithfulEnhanced_localization",
		})
	end,
	packages = {},
}
