local mod = get_mod("Input_Mod")
local title_attempted, menu_seen = false, false

local function enabled()
    return mod:get("auto_login_enabled") == true
end

-- Use the native continue action once; errors/sign-in prompts remain manual.
mod:hook_safe("TitleView", "update", function(self, dt, t, input_service)
    if title_attempted or menu_seen or not enabled() then return end
    if self._continue_triggered then title_attempted = true; return end
    if self.closing_view or not input_service or input_service:is_null_service() then return end
    title_attempted = true
    self:_continue()
end)

local function has_saved_profile(profiles, selected)
    if not selected or not selected.character_id then return false end
    for _, profile in ipairs(profiles or {}) do
        if profile.character_id == selected.character_id then return true end
    end
    return false
end

local function restore_menu(self)
    self._input_auto_login = nil
    self:_set_view_state_cb("main_menu")
end

local function session_ready()
    local party = Managers.party_immaterium
    -- Native spelling: this becomes true only after the first server response.
    return party and type(party.have_recieved_game_state) == "function"
        and party:have_recieved_game_state() == true
end

local function ongoing_session()
    local party = Managers.party_immaterium
    return party and party:game_session_in_progress()
end

-- Native code calls this only after it has received a valid reconnect ticket.
-- Keep its exact prompt for the default-Off choice. The opt-in path waits for
-- character synchronization and invokes the same native reconnect action.
mod:hook("StateMainMenu", "_show_reconnect_popup", function(func, self)
    if self._input_auto_login then restore_menu(self) end
    if self._input_auto_rejoin_pending or self._input_auto_rejoin_requested
        or self._reconnect_pressed or self._continue then return end
    if mod:get("auto_rejoin_enabled") ~= true or self._input_auto_rejoin_attempted then
        return func(self)
    end
    self._input_auto_rejoin_pending = {elapsed = 0, show = func}
    -- Suspend repeated ticket requests while this already-validated ticket waits.
    self._reconnect_popup_activated = false
end)

local function update_rejoin(self, dt)
    if self._input_auto_rejoin_requested then
        if self._continue then
            self._input_auto_rejoin_requested = nil
        elseif self._events_registered then
            -- Native reconnect failure registers menu events again. Show a
            -- manual choice; the per-state attempted flag prevents retry loops.
            self._input_auto_rejoin_requested = nil
            self._reconnect_pressed = false
            if ongoing_session() then self:_show_reconnect_popup() end
        end
    end
    local pending = self._input_auto_rejoin_pending
    if not pending then return end
    pending.elapsed = pending.elapsed + (dt or 0)
    local error_state = Managers.error:wanted_transition()
    if error_state or self._continue or self._reconnect_pressed or not ongoing_session() then
        self._input_auto_rejoin_pending = nil
        self._reconnect_popup_activated = true
        return
    end
    if mod:get("auto_rejoin_enabled") ~= true or self._character_create or pending.elapsed > 30 then
        self._input_auto_rejoin_pending = nil
        self._reconnect_popup_activated = true
        pending.show(self)
        return
    end
    local profiles_syncing, character_syncing = self:_waiting_for_synchronizations()
    if not session_ready() or profiles_syncing or character_syncing
        or not self._events_registered or not self._selected_profile
        or not self._selected_profile.character_id then return end
    self._input_auto_rejoin_pending = nil
    self._reconnect_popup_activated = true
    self._input_auto_rejoin_attempted = true
    self._input_auto_rejoin_requested = true
    self._reconnect_pressed = true
    self:_rejoin_game()
end

-- Retain the native state and package loader, but do not open the character
-- presentation scene. The account-selected profile is the last one played.
mod:hook("StateMainMenu", "_stay_in_main_menu", function(func, self, profiles, selected)
    local first_menu = not menu_seen
    menu_seen = true
    if not first_menu or not enabled() or not has_saved_profile(profiles, selected) then
        return func(self, profiles, selected)
    end
    self._input_auto_login = {elapsed = 0, requested = false}
    self:_set_profiles(profiles)
    self:_set_selected_profile(selected)
end)

-- Also consume startup for accounts that enter character creation directly.
mod:hook_safe("StateMainMenu", "on_enter", function() menu_seen = true end)

mod:hook_safe("StateMainMenu", "update", function(self, dt)
    update_rejoin(self, dt)
    local attempt = self._input_auto_login
    if not attempt then return end
    if self._continue then self._input_auto_login = nil; return end
    attempt.elapsed = attempt.elapsed + (dt or 0)

    if attempt.requested then
        -- Native failure restores event registration; do not retry login.
        if self._events_registered then restore_menu(self) end
        return
    end

    local error_state = Managers.error:wanted_transition()
    if error_state then self._input_auto_login = nil; return end
    if not enabled() or ongoing_session() or self._reconnect_popup_id
        or self._character_create or not self._selected_profile or attempt.elapsed > 30 then
        restore_menu(self)
        return
    end
    -- A false session-in-progress result before the first party response means
    -- "not known yet", not "safe to enter the Mourningstar".
    if not session_ready() then return end
    local profiles_syncing, character_syncing = self:_waiting_for_synchronizations()
    if profiles_syncing or character_syncing or not self._events_registered then return end
    attempt.requested = true
    self:event_continue_cb()
end)

return true
