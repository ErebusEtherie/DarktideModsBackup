-- Out-of-combat fade for buff bars (idea from the BuffOut mod).
-- One hook on HudElementPlayerBuffs.draw covers the vanilla bar AND every BBM bar:
-- HudElementBBMBuffBar:draw ends in super.draw, which resolves to the hooked function.
-- BBM bars carry their own settings (self._bbm_fade = the bar config, edited in the editor);
-- the vanilla bar uses the DMF options. Each element eases its own alpha.
-- "Combat" = the local player hit / was hit (attack report) or started a non-trivial action.
local mod = get_mod('better_buff_management')

-- DMF options, used by the vanilla bar only.
local SETTINGS = {
    combat_fade_enabled = false,
    combat_fade_timeout = 5,
    combat_fade_in_duration = 0.25,
    combat_fade_out_duration = 1,
    combat_fade_opacity = 0,
}

local IGNORED_ACTION_KEYWORDS = { 'sprint', 'wield', 'inspect', 'scan', 'luggable' }

local _last_combat_t = nil

local function load_settings()
    for key, default in pairs(SETTINGS) do
        local value = mod:get(key)
        if value == nil then
            value = default
        end
        SETTINGS[key] = value
    end
end

local function gameplay_time()
    local time_manager = Managers.time
    return time_manager and time_manager:has_timer('gameplay') and time_manager:time('gameplay') or nil
end

local function is_local_player_unit(unit)
    if unit == nil then
        return false
    end
    -- local_player(1) C-crashes with no human player bound (state transitions).
    local player_manager = Managers.player
    if not player_manager or player_manager._num_human_players == 0 then
        return false
    end
    local player = player_manager:local_player(1)
    return player ~= nil and player.player_unit == unit
end

local function mark_combat()
    local t = gameplay_time()
    if t then
        _last_combat_t = t
    end
end

local function in_combat(timeout)
    local t = gameplay_time()
    return t ~= nil and _last_combat_t ~= nil and t - _last_combat_t <= timeout
end

-- Returns enabled, timeout, fade_in, fade_out, out-of-combat opacity for this element.
local function fade_params(self)
    local cfg = self._bbm_fade
    if cfg then
        return cfg.fade_enabled, cfg.fade_timeout or 5, cfg.fade_in or 0.25, cfg.fade_out or 1, cfg.fade_opacity or 0
    end
    return SETTINGS.combat_fade_enabled, SETTINGS.combat_fade_timeout, SETTINGS.combat_fade_in_duration,
        SETTINGS.combat_fade_out_duration, SETTINGS.combat_fade_opacity
end

local CombatFade = {}

CombatFade.on_setting_changed = function(setting_id)
    if SETTINGS[setting_id] ~= nil then
        load_settings()
    end
end

CombatFade.reset = function()
    _last_combat_t = nil
end

mod:hook('HudElementPlayerBuffs', 'draw', function(func, self, dt, t, ui_renderer, render_settings, input_service)
    local alpha = 1
    local enabled, timeout, fade_in, fade_out, opacity = fade_params(self)
    if enabled then
        alpha = self._bbm_fade_alpha or 1
        local target = in_combat(timeout) and 1 or opacity
        if alpha < target then
            alpha = fade_in <= 0 and target or math.min(target, alpha + dt / fade_in)
        elseif alpha > target then
            alpha = fade_out <= 0 and target or math.max(target, alpha - dt / fade_out)
        end
    end
    self._bbm_fade_alpha = alpha

    -- Retained mode: widgets stay on screen until destroyed, so a fully faded bar
    -- destroys them once and then skips drawing entirely.
    if alpha <= 0.001 then
        if not self._bbm_combat_hidden then
            self._bbm_combat_hidden = true
            self._bbm_combat_alpha = nil
            self:_destroy_widgets(ui_renderer)
        end
        return
    end
    self._bbm_combat_hidden = nil

    -- Retained widgets bake their alpha when drawn: re-dirty on every alpha change.
    if alpha ~= self._bbm_combat_alpha then
        self._bbm_combat_alpha = alpha
        self:set_dirty()
    end

    if alpha >= 0.999 then
        return func(self, dt, t, ui_renderer, render_settings, input_service)
    end

    local prev = render_settings.alpha_multiplier
    render_settings.alpha_multiplier = (prev or 1) * alpha
    func(self, dt, t, ui_renderer, render_settings, input_service)
    render_settings.alpha_multiplier = prev
end)

mod:hook_safe('AttackReportManager', 'add_attack_result', function(self, damage_profile, attacked_unit, attacking_unit)
    if is_local_player_unit(attacking_unit) or is_local_player_unit(attacked_unit) then
        mark_combat()
    end
end)

mod:hook_safe('ActionHandler', 'start_action', function(self, id, action_objects, action_name)
    if type(action_name) ~= 'string' or not is_local_player_unit(self._unit) then
        return
    end
    for i = 1, #IGNORED_ACTION_KEYWORDS do
        if string.find(action_name, IGNORED_ACTION_KEYWORDS[i], 1, true) then
            return
        end
    end
    mark_combat()
end)

load_settings()

return CombatFade
