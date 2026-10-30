-- File: RingHud/scripts/mods/RingHud/systems/vanilla_hud_manager.lua
local mod = get_mod("RingHud")
if not mod then
    return
end

mod.vanilla_hud_manager                = mod.vanilla_hud_manager or {}
local VanillaHudManager                = mod.vanilla_hud_manager

local Status                           = mod.team_status
    or mod:io_dofile("RingHud/scripts/mods/RingHud/team/team_icon")
local C                                = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/constants")
local TeamPockets                      = mod.team_pocketables
    or mod:io_dofile("RingHud/scripts/mods/RingHud/team/team_pocketables")
local TeamAmmo                         = mod.team_ammo_text
    or mod:io_dofile("RingHud/scripts/mods/RingHud/team/team_ammo")

local Streamliner                      = mod.objective_feed_streamliner
    or mod:io_dofile("RingHud/scripts/mods/RingHud/systems/objective_feed_streamliner")

-- Shared HUD helpers (centralised)
local HudUtils                         = mod.utils
    or mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils")
local get_current_hud_instances        = HudUtils.get_current_hud_instances
local resolve_element_instance         = HudUtils.resolve_element_instance

local PSYKER_NON_GRENADE_ICON          = "content/ui/materials/icons/throwables/hud/small/party_non_grenade"

-- ─────────────────────────────────────────────────────────────────────────────
-- RingHud visibility logic
-- ─────────────────────────────────────────────────────────────────────────────

-- Runtime hook guard has the same lifetime as the DMF mod instance.
-- Do not hook transient element objects: DMF retains hook target references.
mod._ringhud_hooked_draw_classes = mod._ringhud_hooked_draw_classes or {}
mod._ringhud_visibility_applied_to_hud = mod._ringhud_visibility_applied_to_hud
    or setmetatable({}, { __mode = "k" })

local function _draw_if_not_hidden(func, self, ...)
    if self._is_hidden_by_ringhud then return end
    return func(self, ...)
end

-- Classes whose draw hook is installed elsewhere in this file, with the hidden check merged in.
-- DMF allows one hook per function per mod, so the generic hook must not be added to these again
-- (doing so logs "Attempting to rehook active hook [draw]" and is ignored).
local OWN_DRAW_HOOK_CLASSES = {
    HudElementTeamPlayerPanel = true, -- see _team_panel_draw in VanillaHudManager.init
}

local function _ensure_class_draw_hook(element)
    local class_name = element and element.__class_name
    if not class_name or OWN_DRAW_HOOK_CLASSES[class_name] then return end
    local cls = CLASS and rawget(CLASS, class_name)
    if type(cls) ~= "table" or type(rawget(cls, "draw")) ~= "function" then return end
    if mod._ringhud_hooked_draw_classes[cls] then return end
    mod._ringhud_hooked_draw_classes[cls] = true
    mod:hook(cls, "draw", _draw_if_not_hidden)
end

local RING_HUD_VISIBILITY_RULES        = {
    {
        id = "WeaponCounter",
        class_name = "HudElementWeaponCounter",
        condition_func = function()
            return mod._settings.charge_kills_enabled == true
        end,
    },
    {
        id = "Blocking",
        class_name = "HudElementBlocking",
        condition_func = function()
            return mod._settings.stamina_viz_threshold >= 0
        end,
    },
    {
        id = "Overcharge",
        class_name = "HudElementOvercharge",
        condition_func = function()
            return mod._settings.peril_label_enabled == true
        end,
    },
    {
        id = "PlayerAbility",
        class_name = "HudElementPlayerAbilityHandler",
        condition_func = function()
            return mod._settings.hide_default_ability == true
        end,
        target_scenegraph_for_condition = "slot_combat_ability",
    },
    {
        id = "PlayerWeapons",
        class_name = "HudElementPlayerWeaponHandler",
        condition_func = function()
            return mod._settings.hide_default_weapons == true
        end,
        target_scenegraphs_for_condition = { "weapon_pivot", "weapon_slot_5", "weapon_slot_6" },
    },
    {
        id = "PersonalPlayerPanel",
        class_name = "HudElementPersonalPlayerPanel",
        condition_func = function()
            return mod._settings.hide_default_player == true
        end,
    },
    {
        id = "PersonalPlayerPanelHub",
        class_name = "HudElementPersonalPlayerPanelHub",
        condition_func = function()
            return mod._settings.hide_default_player == true
        end,
    },
}

-------------------------------------------------------------------------------
-- Helpers
-------------------------------------------------------------------------------

local function apply_visibility_to_player_panel(panel_instance)
    if not panel_instance or not panel_instance.__class_name then
        return
    end

    local panel_class_name = panel_instance.__class_name
    local should_hide_panel = false

    if mod:is_enabled()
        and (panel_class_name == "HudElementPersonalPlayerPanel"
            or panel_class_name == "HudElementPersonalPlayerPanelHub")
    then
        if mod._settings.hide_default_player == true then
            should_hide_panel = true
        end
    end

    panel_instance._is_hidden_by_ringhud = should_hide_panel

    -- On the class, not the short-lived HUD instance. No per-instance hook retention.
    _ensure_class_draw_hook(panel_instance)
end

local function update_element_visibility()
    local hud, const = get_current_hud_instances()
    if not hud and not const then
        return
    end

    for _, rule in ipairs(RING_HUD_VISIBILITY_RULES) do
        if rule.id == "PersonalPlayerPanel" or rule.id == "PersonalPlayerPanelHub" then
            goto continue_rule_loop
        end

        local element_instance = resolve_element_instance(hud, const, rule.class_name)
        if element_instance then
            element_instance._is_hidden_by_ringhud =
                (mod:is_enabled() and rule.condition_func()) or false

            _ensure_class_draw_hook(element_instance)
        end

        ::continue_rule_loop::
    end
end

local function reset_all_visibility_flags()
    local hud, const = get_current_hud_instances()
    if not hud and not const then
        return
    end

    for _, rule in ipairs(RING_HUD_VISIBILITY_RULES) do
        local inst = resolve_element_instance(hud, const, rule.class_name)
        if inst then
            inst._is_hidden_by_ringhud = false
        end
    end

    local team_panel_handler = hud and hud:element("HudElementTeamPanelHandler")
    if team_panel_handler and team_panel_handler._player_panels_array then
        for _, panel_data in ipairs(team_panel_handler._player_panels_array) do
            if panel_data and panel_data.panel then
                panel_data.panel._is_hidden_by_ringhud = false
            end
        end
    end
end

-- Thin vanilla team panel: hide the throwable icon when it carries no information
-- (Psyker blitzes, or the generic "non-grenade" icon). Only hides; never forces visible.
local function _hide_thin_panel_throwable(element_instance)
    local widgets          = element_instance._widgets_by_name
    local throwable_widget = widgets and widgets.throwable

    if not (throwable_widget and throwable_widget.visible) then
        return
    end

    local player    = element_instance._player or (element_instance._data and element_instance._data.player)
    local is_psyker = player and not player.__deleted and player.archetype_name
        and player:archetype_name() == "psyker"
    local texture   = throwable_widget.content and throwable_widget.content.texture

    if is_psyker or texture == PSYKER_NON_GRENADE_ICON then
        throwable_widget.visible = false
        throwable_widget.dirty   = true
    end
end

-- Thin vanilla team panel helper
function VanillaHudManager.apply_team_panel_thin_styles(element_instance)
    if not (element_instance and mod._settings) then
        return
    end

    local mode = mod._settings.team_hud_mode

    -- Only the remaining explicit "thin" mode matters now.
    if mode ~= "team_hud_floating_thin" then
        return
    end

    local widgets_by_name = element_instance._widgets_by_name
    if not widgets_by_name then
        return
    end

    local function _hide(widget_name, style_id)
        local widget = widgets_by_name[widget_name]

        if widget and widget.style then
            local style = widget.style[style_id]

            if style and style.visible ~= false then
                style.visible = false
                widget.dirty = true
            end
        end
    end

    _hide("coherency_indicator", "texture")
    _hide("panel_background", "background")
    _hide("panel_background", "hit_indicator")
    _hide("panel_background", "hit_indicator_armor_break")

    -- ProfilePictures compat: if it is present, do NOT hide the icon texture
    if not (mod._compat_profile_pictures == true) then
        _hide("player_icon", "texture")
    end

    -- Enforce slot coloring on player name
    if mod.team_slot_tint_argb then
        local player = element_instance._player
            or (element_instance._data and element_instance._data.player)

        if player then
            local name_widget = widgets_by_name["player_name"]

            if name_widget and name_widget.style and name_widget.style.text then
                local tint = mod.team_slot_tint_argb(player, nil)
                local tc = name_widget.style.text.text_color

                if tc and tint then
                    if tc[1] ~= tint[1]
                        or tc[2] ~= tint[2]
                        or tc[3] ~= tint[3]
                        or tc[4] ~= tint[4]
                    then
                        tc[1] = tint[1]
                        tc[2] = tint[2]
                        tc[3] = tint[3]
                        tc[4] = tint[4]
                        name_widget.dirty = true
                    end
                end
            end
        end
    end
end

-------------------------------------------------------------------------------
-- Hooks
-------------------------------------------------------------------------------

-- Vanilla team panels draw only in the team modes that use them, with thin-mode styling applied.
local function _team_panel_draw(func, self, ...)
    if self._is_hidden_by_ringhud then return end

    local mode = mod._settings and mod._settings.team_hud_mode
    if mode ~= "team_hud_disabled"
        and mode ~= "team_hud_floating_vanilla"
        and mode ~= "team_hud_floating_thin"
        and mode ~= "team_hud_icons_vanilla"
    then
        return
    end

    VanillaHudManager.apply_team_panel_thin_styles(self)

    return func(self, ...)
end

function VanillaHudManager.init()
    -- [NEW] Inject ammo text widget into vanilla team panel definitions
    mod:hook_require("scripts/ui/hud/elements/team_player_panel/hud_element_team_player_panel_definitions",
        function(definitions)
            local UIWidget = require("scripts/managers/ui/ui_widget")

            if definitions and definitions.widget_definitions then
                definitions.widget_definitions.ringhud_ammo_text = UIWidget.create_definition({
                    {
                        value_id = "text",
                        style_id = "text",
                        pass_type = "text",
                        value = "",
                        style = {
                            vertical_alignment = "center",
                            horizontal_alignment = "left",
                            text_vertical_alignment = "center",
                            text_horizontal_alignment = "left",
                            size = { 100, 20 },
                            offset = { 80, -16, 3 },
                            font_type = "proxima_nova_bold",
                            font_size = 16,
                            text_color = mod.PALETTE_ARGB255.GENERIC_WHITE,
                            drop_shadow = true,
                            visible = false
                        },
                    },
                }, "toughness_bar")
            end
        end)

    -- Hook team panel creation once so we can hide the vanilla panel when requested
    if CLASS and CLASS.HudElementTeamPanelHandler then
        mod:hook(CLASS.HudElementTeamPanelHandler, "_add_panel",
            function(func, self_team_panel_handler, unique_id, ui_renderer, fixed_scenegraph_id)
                func(self_team_panel_handler, unique_id, ui_renderer, fixed_scenegraph_id)

                local panel_data_entry = self_team_panel_handler._player_panel_by_unique_id
                    and self_team_panel_handler._player_panel_by_unique_id[unique_id]

                if panel_data_entry and panel_data_entry.panel then
                    apply_visibility_to_player_panel(panel_data_entry.panel)
                end
            end
        )
    end

    -- Hook vanilla team panel status icon update to inject RingHud icons
    if CLASS and CLASS.HudElementTeamPlayerPanel then
        mod:hook(CLASS.HudElementTeamPlayerPanel, "_set_status_icon",
            function(func, self, status_icon, status_color, ui_renderer)
                local s = mod._settings

                if s then
                    local icon_mode = s.team_name_icon
                    local hud_mode = s.team_hud_mode

                    -- Updated logic: check for 'status1'
                    local special_icon = icon_mode
                        and string.find(icon_mode, "status1")

                    -- Only care about modes where vanilla panels are actually visible.
                    local target_hud_mode =
                        (hud_mode == "team_hud_disabled")
                        or (hud_mode == "team_hud_floating_vanilla")
                        or (hud_mode == "team_hud_floating_thin")

                    if special_icon and target_hud_mode then
                        local player = self._player
                            or (self._data and self._data.player)
                        local unit = player and player.player_unit

                        local kind = Status.for_unit(unit)

                        if kind then
                            local mat = C.STATUS_ICON_MATERIALS
                                and C.STATUS_ICON_MATERIALS[kind]

                            if mat then
                                status_icon = mat

                                if kind == "auspex" then
                                    status_color = { 255, 216, 237, 190 } -- Light Green
                                end
                            end
                        end
                    end
                end

                return func(self, status_icon, status_color, ui_renderer)
            end
        )

        -- The only draw hook for vanilla team panels (previously in RingHud.lua). It also carries the
        -- RingHud hidden flag check that _ensure_class_draw_hook would otherwise add, since a second
        -- draw hook on this class is rejected by DMF.
        mod:hook(CLASS.HudElementTeamPlayerPanel, "draw", _team_panel_draw)

        mod:hook(CLASS.HudElementTeamPlayerPanel, "update",
            function(func, self, ...)
                local ret = func(self, ...)

                -- Pocketable tints: logic lives in team/team_pocketables.lua
                if TeamPockets and TeamPockets.apply_vanilla_tints then
                    TeamPockets.apply_vanilla_tints(self)
                end

                -- Thin-panel ammo reserve text: logic lives in team/team_ammo.lua
                if TeamAmmo and TeamAmmo.apply_vanilla_text then
                    TeamAmmo.apply_vanilla_text(self)
                end

                local s = mod._settings

                if s and s.team_hud_mode == "team_hud_floating_thin" then
                    _hide_thin_panel_throwable(self)
                end

                return ret
            end
        )
    end

    -- Apply static visibility (weapons, overcharge, etc.) once per UIHud instance
    mod:hook(CLASS.UIHud, "update",
        function(func, self_ui_hud_instance, dt, t, input_service)
            if not mod._ringhud_visibility_applied_to_hud[self_ui_hud_instance] then
                update_element_visibility()
                mod._ringhud_visibility_applied_to_hud[self_ui_hud_instance] = true
            end

            return func(self_ui_hud_instance, dt, t, input_service)
        end
    )

    -- Delegate to the objective feed streamliner for minimal objective / declutter logic
    if Streamliner and Streamliner.init then
        Streamliner.init()
    end
end

-- Called by settings_manager.lua's single central mod.on_setting_changed(...)
function VanillaHudManager.apply_settings(setting_id)
    -- Existing visibility rules below
    local relevant_to_hiding = false
    local is_player_panel_setting = (setting_id == "hide_default_player")

    for _, rule in ipairs(RING_HUD_VISIBILITY_RULES) do
        if (setting_id == "charge_kills_enabled" and rule.id == "WeaponCounter")
            or (setting_id == "stamina_viz_threshold" and rule.id == "Blocking")
            or (setting_id == "peril_label_enabled" and rule.id == "Overcharge")
            or (setting_id == "hide_default_ability" and rule.id == "PlayerAbility")
            or (setting_id == "hide_default_weapons" and rule.id == "PlayerWeapons")
            or (is_player_panel_setting
                and (rule.id == "PersonalPlayerPanel"
                    or rule.id == "PersonalPlayerPanelHub"))
        then
            relevant_to_hiding = true
            break
        end
    end

    if relevant_to_hiding then
        update_element_visibility()

        if is_player_panel_setting then
            local hud = Managers.ui and Managers.ui._hud
            local team_panel_handler_instance = hud
                and hud:element("HudElementTeamPanelHandler")

            if team_panel_handler_instance
                and team_panel_handler_instance._player_panels_array
            then
                for _, panel_data in ipairs(team_panel_handler_instance._player_panels_array) do
                    if panel_data and panel_data.panel then
                        apply_visibility_to_player_panel(panel_data.panel)
                    end
                end
            end
        end

        local current_hud_instance = Managers.ui and Managers.ui._hud
        if current_hud_instance then
            mod._ringhud_visibility_applied_to_hud[current_hud_instance] = nil
        end
    end
end

function VanillaHudManager.on_mod_disabled()
    reset_all_visibility_flags()

    local current_hud_instance = Managers.ui and Managers.ui._hud
    if current_hud_instance then
        mod._ringhud_visibility_applied_to_hud[current_hud_instance] = nil
    end
end

function VanillaHudManager.on_game_state_changed(status, state_name)
    if state_name == "StateLoading" and status == "enter" then
        local current_hud_instance = Managers.ui and Managers.ui._hud
        if current_hud_instance then
            mod._ringhud_visibility_applied_to_hud[current_hud_instance] = nil
        end
    end
end

function VanillaHudManager.on_all_mods_loaded() end

return VanillaHudManager
