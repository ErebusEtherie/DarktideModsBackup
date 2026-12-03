return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`WeaponSpecialCooldown` encountered an error loading the Darktide Mod Framework.")

		new_mod("WeaponSpecialCooldown", {
			mod_script       = "WeaponSpecialCooldown/scripts/mods/WeaponSpecialCooldown/WeaponSpecialCooldown",
			mod_data         = "WeaponSpecialCooldown/scripts/mods/WeaponSpecialCooldown/WeaponSpecialCooldown_data",
			mod_localization = "WeaponSpecialCooldown/scripts/mods/WeaponSpecialCooldown/WeaponSpecialCooldown_localization",
		})
	end,
	packages = {},
}
