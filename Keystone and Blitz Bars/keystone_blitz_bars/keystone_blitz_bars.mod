return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`keystone_blitz_bars` encountered an error loading the Darktide Mod Framework.")

		new_mod("keystone_blitz_bars", {
			mod_script       = "keystone_blitz_bars/scripts/mods/keystone_blitz_bars/keystone_blitz_bars",
			mod_data         = "keystone_blitz_bars/scripts/mods/keystone_blitz_bars/keystone_blitz_bars_data",
			mod_localization = "keystone_blitz_bars/scripts/mods/keystone_blitz_bars/keystone_blitz_bars_localization",
		})
	end,
	packages = {},
}
