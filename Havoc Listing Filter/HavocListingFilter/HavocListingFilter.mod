return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`HavocListingFilter` encountered an error loading the Darktide Mod Framework.")

		new_mod("HavocListingFilter", {
			mod_script       = "HavocListingFilter/scripts/mods/HavocListingFilter/HavocListingFilter",
			mod_data         = "HavocListingFilter/scripts/mods/HavocListingFilter/HavocListingFilter_data",
			mod_localization = "HavocListingFilter/scripts/mods/HavocListingFilter/HavocListingFilter_localization",
		})
	end,
	packages = {},
}
