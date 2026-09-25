return {
    run = function()
        fassert(rawget(_G, "new_mod"), "`for_the_emperor_sometimes` requires the Darktide Mod Framework.")
        new_mod("for_the_emperor_sometimes", {
            mod_script = "for_the_emperor_sometimes/scripts/mods/for_the_emperor_sometimes/for_the_emperor_sometimes",
            mod_data = "for_the_emperor_sometimes/scripts/mods/for_the_emperor_sometimes/for_the_emperor_sometimes_data",
            mod_localization = "for_the_emperor_sometimes/scripts/mods/for_the_emperor_sometimes/for_the_emperor_sometimes_localization",
        })
    end,
    packages = {},
}
