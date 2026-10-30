return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`Vox-caster` encountered an error loading the Darktide Mod Framework.")

		new_mod("vox-caster", {
			mod_script       = "vox-caster/scripts/mods/vox-caster/vox_caster",
			mod_data         = "vox-caster/scripts/mods/vox-caster/vox_caster_data",
			mod_localization = "vox-caster/scripts/mods/vox-caster/vox_caster_localization",
		})
	end,
	packages = {},
}
