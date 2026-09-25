return {
    run = function()
        fassert(rawget(_G, "new_mod"), "`TalentSearch` encountered an error loading the Darktide Mod Framework.")

        new_mod("TalentSearch", {
            mod_script       = "TalentSearch/scripts/mods/TalentSearch/main",
        })
    end,
    packages = {},
}
