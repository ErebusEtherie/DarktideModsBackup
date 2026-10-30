return {
    run = function()
        fassert(rawget(_G, "new_mod"), "Teletubbies requires the Darktide Mod Framework.")
        new_mod("Teletubbies", {
            mod_script = "Teletubbies/scripts/mods/Teletubbies/Teletubbies",
            mod_data = "Teletubbies/scripts/mods/Teletubbies/Teletubbies_data",
            mod_localization = "Teletubbies/scripts/mods/Teletubbies/Teletubbies_localization",
        })
    end,
    version = "1.0.0",
    require = { "CustomAssets" },
    load_after = { "CustomAssets" },
    packages = {},
}
