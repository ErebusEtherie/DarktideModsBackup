return {
    run = function()
        fassert(rawget(_G, "new_mod"), "No More Camera Shake requires Darktide Mod Framework.")

        new_mod("no_more_camera_shake", {
            mod_script = "no_more_camera_shake/scripts/mods/no_more_camera_shake/no_more_camera_shake",
            mod_data = function()
                return {
                    name = "No More Camera Shake",
                }
            end,
        })
    end,
    packages = {},
}
