---@class MeSecurumFacioMod:DMFMod
local mod = get_mod("MeSecurumFacio")

mod.version = "1.0.1.1"

local ROOT = "MeSecurumFacio/scripts/mods/MeSecurumFacio/"
local CALLBACK_NAMES = {
    "on_enabled",
    "on_disabled",
    "on_all_mods_loaded",
    "on_game_state_changed",
    "on_setting_changed",
}

local callbacks = {}
local translations = mod:io_dofile(ROOT .. "MeSecurumFacio_localization") or {}
local applying_sprint_preset = false
local original_hook = mod.hook
local original_hook_safe = mod.hook_safe
local collected_hooks = {
    normal = {},
    safe = {},
}
local SPRINT_SETTING_IDS = {
    continuous_sprint_flow = true,
    sprint_forward_auto = true,
    sprint_key_toggle = true,
    sprint_key_hold = true,
    sprint_unless_held = true,
}

local SPRINT_PRESETS = {
    persistent = {
        continuous_sprint_flow = true,
        sprint_forward_auto = false,
        sprint_key_toggle = false,
        sprint_key_hold = false,
        sprint_unless_held = false,
    },
    always = {
        continuous_sprint_flow = true,
        sprint_forward_auto = true,
        sprint_key_toggle = false,
        sprint_key_hold = false,
        sprint_unless_held = false,
    },
    toggle = {
        continuous_sprint_flow = true,
        sprint_forward_auto = false,
        sprint_key_toggle = true,
        sprint_key_hold = false,
        sprint_unless_held = false,
    },
    hold = {
        continuous_sprint_flow = true,
        sprint_forward_auto = false,
        sprint_key_toggle = false,
        sprint_key_hold = true,
        sprint_unless_held = false,
    },
    hold_walk = {
        continuous_sprint_flow = true,
        sprint_forward_auto = false,
        sprint_key_toggle = false,
        sprint_key_hold = false,
        sprint_unless_held = true,
    },
    off = {
        continuous_sprint_flow = false,
        sprint_forward_auto = false,
        sprint_key_toggle = false,
        sprint_key_hold = false,
        sprint_unless_held = false,
    },
}

local function selected_language()
    return mod:get("interface_language") or "en"
end

function mod:msf_localize(text_id, ...)
    local entry = translations[text_id]
    local text = entry and (entry[selected_language()] or entry.en) or text_id
    local ok, formatted = pcall(string.format, text, ...)

    return ok and formatted or text
end

local function register_callback(name, callback)
    local list = callbacks[name]

    if not list then
        list = {}
        callbacks[name] = list
    end

    list[#list + 1] = callback
end

local function canonical_hook_object(object)
    if type(object) == "string" or type(CLASS) ~= "table" then
        return object
    end

    for class_name, class_object in pairs(CLASS) do
        if class_object == object then
            return class_name
        end
    end

    return object
end

local function collect_hook(kind, object, method, handler)
    object = canonical_hook_object(object)
    local object_groups = collected_hooks[kind]
    local method_groups = object_groups[object]

    if not method_groups then
        method_groups = {}
        object_groups[object] = method_groups
    end

    local handlers = method_groups[method]

    if not handlers then
        handlers = {}
        method_groups[method] = handlers
    end

    handlers[#handlers + 1] = handler
end

-- Feature files register through one collector so independent safeguards can share
-- the same game method without silently replacing one another.
mod.hook = function(self, object, method, handler)
    collect_hook("normal", object, method, handler)
end

mod.hook_safe = function(self, object, method, handler)
    collect_hook("safe", object, method, handler)
end

local function capture_module(relative_path)
    for i = 1, #CALLBACK_NAMES do
        mod[CALLBACK_NAMES[i]] = nil
    end

    local ok, result = pcall(mod.io_dofile, mod, ROOT .. relative_path)

    if not ok then
        mod:error("Failed to load feature '%s': %s", relative_path, tostring(result))
        return false
    end

    for i = 1, #CALLBACK_NAMES do
        local name = CALLBACK_NAMES[i]
        local callback = mod[name]

        if type(callback) == "function" then
            register_callback(name, callback)
        end

        mod[name] = nil
    end

    return true
end

-- Hook order is intentional: the conservative ledge guard is registered last so it can
-- veto a dangerous synthetic input produced by an earlier action/movement module.
local modules = {
    "modules/movement_flow",
    "modules/action_recovery",
    "modules/ledge_guard",
}

for i = 1, #modules do
    capture_module(modules[i])
end

mod.hook = original_hook
mod.hook_safe = original_hook_safe

local function normal_hook_chain(handlers)
    local cached_original
    local cached_chain

    return function(original, ...)
        if original ~= cached_original then
            local chain = original

            for i = 1, #handlers do
                local handler = handlers[i]
                local previous = chain
                chain = function(...)
                    return handler(previous, ...)
                end
            end

            cached_original = original
            cached_chain = chain
        end

        return cached_chain(...)
    end
end

local function safe_hook_chain(handlers)
    return function(...)
        for i = 1, #handlers do
            handlers[i](...)
        end
    end
end

local function install_collected_hooks()
    for object, method_groups in pairs(collected_hooks.normal) do
        for method, handlers in pairs(method_groups) do
            original_hook(mod, object, method, normal_hook_chain(handlers))
        end
    end

    for object, method_groups in pairs(collected_hooks.safe) do
        for method, handlers in pairs(method_groups) do
            -- DMF already protects hook_safe callbacks. Keeping this dispatcher allocation-free
            -- avoids building an argument table and an xpcall closure on every fixed update.
            original_hook_safe(mod, object, method, safe_hook_chain(handlers))
        end
    end
end

install_collected_hooks()

local function dispatch(name, ...)
    local list = callbacks[name]

    if not list then
        return
    end

    local args = { ... }
    local arg_count = select("#", ...)

    for i = 1, #list do
        local callback = list[i]
        local ok, error_message = xpcall(function()
            callback(unpack(args, 1, arg_count))
        end, debug.traceback)

        if not ok then
            mod:error("Callback '%s' #%d failed: %s", name, i, tostring(error_message))
        end
    end
end

local function apply_sprint_preset()
    local preset_name = mod:get("simplified_sprint_mode") or "persistent"
    local preset = SPRINT_PRESETS[preset_name]

    if not preset then
        return
    end

    applying_sprint_preset = true

    for setting_id, value in pairs(preset) do
        if mod:get(setting_id) ~= value then
            mod:set(setting_id, value, true)
        end
    end

    applying_sprint_preset = false
end

function mod.print_status()
    local enabled = function(setting_id)
        return mod:msf_localize(mod:get(setting_id) and "status_on" or "status_off")
    end

    mod:echo(
        mod:msf_localize(
            "runtime_status_line",
            mod.version,
            enabled("ability_intent_enabled"),
            enabled("weapon_action_intent_enabled"),
            enabled("equipment_queue_enabled"),
            enabled("movement_flow_enabled"),
            enabled("edge_guard_enabled")
        )
    )
end

function mod.show_thanks()
    mod:echo(mod:msf_localize("thanks_message"))
end

mod.on_enabled = function()
    dispatch("on_enabled")
end

mod.on_disabled = function()
    dispatch("on_disabled")
end

mod.on_all_mods_loaded = function()
    dispatch("on_all_mods_loaded")
    apply_sprint_preset()
    mod:info("Me Securum Facio %s loaded with %d feature modules.", mod.version, #modules)
end

mod.on_game_state_changed = function(status, state_name)
    dispatch("on_game_state_changed", status, state_name)
end

mod.on_setting_changed = function(setting_id)
    dispatch("on_setting_changed", setting_id)

    if setting_id == "simplified_sprint_mode" and not applying_sprint_preset then
        apply_sprint_preset()
    elseif SPRINT_SETTING_IDS[setting_id] and not applying_sprint_preset then
        if mod:get("simplified_sprint_mode") ~= "custom" then
            mod:set("simplified_sprint_mode", "custom", false)
        end
    elseif setting_id == "interface_language" then
        mod:echo(mod:msf_localize("language_reload_notice"))
    end
end
