return {
    run = function()
        fassert(rawget(_G, "new_mod"), "`smart_talent_tree_manager` encountered an error loading the Darktide Mod Framework.")

        new_mod("smart_talent_tree_manager", {
            mod_script       = "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/smart_talent_tree_manager",
            mod_data         = "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/smart_talent_tree_manager_data",
            mod_localization = "smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/smart_talent_tree_manager_localization",
        })
    end,
    packages = {},
}