return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`strategium` requires the Darktide Mod Framework.")

		new_mod("strategium", {
			mod_script       = "strategium/scripts/mods/strategium/strategium",
			mod_data         = "strategium/scripts/mods/strategium/strategium_data",
			mod_localization = "strategium/scripts/mods/strategium/strategium_localization",
		})
	end,
	packages = {},
}
