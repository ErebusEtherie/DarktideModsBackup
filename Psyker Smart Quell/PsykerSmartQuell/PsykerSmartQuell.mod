return {
    run = function()
        fassert(rawget(_G, "new_mod"), "`PsykerSmartQuell` encountered an error loading the Darktide Mod Framework.")

        new_mod("PsykerSmartQuell", {
            mod_script       = "PsykerSmartQuell/scripts/mods/PsykerSmartQuell/PsykerSmartQuell",
            mod_data         = "PsykerSmartQuell/scripts/mods/PsykerSmartQuell/PsykerSmartQuell_data",
            mod_localization = "PsykerSmartQuell/scripts/mods/PsykerSmartQuell/PsykerSmartQuell_localization",
        })
    end,
    packages = {},
}
