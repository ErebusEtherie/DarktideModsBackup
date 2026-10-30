-- A small, separately registered settings view. No hooks and no protected calls.
local mod = get_mod("RingHud"); if not mod then return end

local VIEW_NAME = "RingHud_advanced_settings"
local VIEW_PATH = "RingHud/scripts/mods/RingHud/editor/advanced_view"

function mod.register_advanced_editor()
    mod:add_require_path(VIEW_PATH)
    local View = mod:io_dofile(VIEW_PATH)
    if type(View) ~= "table" then
        mod:error("[Advanced Settings] View failed to load")
        return
    end
    mod:register_view({
        view_name = VIEW_NAME,
        view_settings = {
            init_view_function = function() return true end,
            class = "RingHudAdvancedView",
            path = VIEW_PATH,
            package = "packages/ui/views/options_view/options_view",
            display_name = "open_advanced_settings",
            disable_game_world = false,
            game_world_blur = 1,
            load_always = true,
            load_in_hub = true,
            state_bound = true,
            wwise_states = { options = "ingame_menu" },
            enter_sound_events = { "wwise/events/ui/play_ui_enter_short" },
            exit_sound_events = { "wwise/events/ui/play_ui_back_short" },
        },
        view_transitions = {},
        view_options = { close_all = false, close_previous = false },
    })
    mod._advanced_editor_registered = true
end

function mod.open_advanced_editor()
    local ui = Managers.ui
    if not ui then return end
    if not mod._advanced_editor_registered then mod.register_advanced_editor() end
    if mod._advanced_editor_registered and not ui:view_active(VIEW_NAME) then
        ui:open_view(VIEW_NAME, nil, nil, nil, nil, { mod = mod })
    end
end

return mod
