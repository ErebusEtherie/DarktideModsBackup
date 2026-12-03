local mod = get_mod("darktide_tracker")
local version = mod:io_dofile("darktide_tracker/scripts/mods/darktide_tracker/version")
return {
    name = "Darktide Tracker v" .. version,
    description = mod:localize("description"),
    is_togglable = true,
    options = {widgets = {
        {setting_id="open_live",type="keybind",default_value={"f10"},
            keybind_trigger="pressed",keybind_type="function_call",function_name="open_live"},
        {setting_id="toggle_live_fullscreen",type="keybind",default_value={"f11"},
            keybind_trigger="pressed",keybind_type="function_call",function_name="toggle_live_fullscreen"},
        {setting_id="next_dashboard",type="keybind",default_value={"f9"},
            keybind_trigger="pressed",keybind_type="function_call",function_name="next_dashboard"},
    }},
}
