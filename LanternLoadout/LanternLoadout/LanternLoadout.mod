return {
    run = function()
        fassert(rawget(_G, "new_mod"), "LanternLoadout requires Darktide Mod Framework")
        new_mod("LanternLoadout", {
            mod_script = "LanternLoadout/scripts/mods/LanternLoadout/LanternLoadout",
            mod_data = "LanternLoadout/scripts/mods/LanternLoadout/LanternLoadout_data",
            mod_localization = "LanternLoadout/scripts/mods/LanternLoadout/LanternLoadout_localization",
        })
        -- Auto Max Mastery ships inside this package as its own DMF mod, so its
        -- settings, keybinds and saved run journal keep their "AutoMaxMastery"
        -- name. A standalone copy loaded earlier wins; never register it twice.
        if not get_mod("AutoMaxMastery") then
            new_mod("AutoMaxMastery", {
                mod_script = "LanternLoadout/scripts/mods/AutoMaxMastery/AutoMaxMastery",
                mod_data = "LanternLoadout/scripts/mods/AutoMaxMastery/AutoMaxMastery_data",
                mod_localization = "LanternLoadout/scripts/mods/AutoMaxMastery/AutoMaxMastery_localization",
            })
        end
    end,
}
