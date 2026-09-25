return {
    run = function()
        fassert(rawget(_G, "new_mod"), "`ParticlePicker` encountered an error loading the Darktide Mod Framework.")

        new_mod("ParticlePicker", {
            mod_script       = "ParticlePicker/scripts/mods/ParticlePicker/ParticlePicker",
            mod_data         = "ParticlePicker/scripts/mods/ParticlePicker/ParticlePicker_data",
            mod_localization = "ParticlePicker/scripts/mods/ParticlePicker/ParticlePicker_localization",
        })
    end,
    packages = {},
}
