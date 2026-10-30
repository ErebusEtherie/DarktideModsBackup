-- RememberDifficultyUpdated.lua (main)
local mod = get_mod("RememberDifficultyUpdated")

local _save_selected_difficulty_index = function(self, index)
    local view_name = self.view_name or self._view_name
    if view_name and index then
        mod:set(view_name, index)
    end
end

local _load_last_selected_difficulty_index = function(self)
    local view_name = self.view_name or self._view_name
    local index = view_name and mod:get(view_name)
    if index and self._set_selected_option then
        local ignore_sound = true
        pcall(function()
            self:_set_selected_option(index, ignore_sound)
        end)
    end
end

-- Use hook (or hook_safe if your framework actually has it)
local hook = mod:hook_safe or mod:hook

hook("HordePlayView", "_cb_on_options_button_pressed", _save_selected_difficulty_index)
hook("StoryMissionPlayView", "_cb_on_options_button_pressed", _save_selected_difficulty_index)
hook("HordePlayView", "_fetch_success", _load_last_selected_difficulty_index)
hook("StoryMissionPlayView", "_fetch_success", _load_last_selected_difficulty_index)