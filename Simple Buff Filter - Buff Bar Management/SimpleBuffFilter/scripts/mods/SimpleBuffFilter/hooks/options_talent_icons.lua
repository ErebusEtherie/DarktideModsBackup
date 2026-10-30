-- File: scripts/mods/SimpleBuffFilter/hooks/options_talent_icons.lua
local mod = get_mod("SimpleBuffFilter")
if not mod then return end

--[[
SBF talent dropdown buff icons.

DMF's options view path is registered with add_require_path(), so opening the
view executes dmf_options_view.lua through dmf:io_dofile() again. That creates
a fresh DMFOptionsView class table for the live view. Hooking the earlier
CLASS.DMFOptionsView instance during on_all_mods_loaded therefore does not
reach the live widget construction path.

1.6.0 solved that by hooking methods directly on each live DMFOptionsView
instance. DMF's hook registry strongly retains every hooked object, however,
so every closed options view (and all of its widgets/settings data) remained
reachable for the rest of the session.

Instead, keep the one long-lived UIViewHandler._open hook and install temporary
direct wrappers on the transient live view. The wrappers restore themselves
on exit/delete/destroy, are never registered in DMF's global hook registry,
and therefore do not keep closed views alive.

DMF still owns selection, expansion, scrolling, row positions, visibility and
text. SBF only replaces the live preview/row icon passes for dropdowns whose
options carry sbf_hud_icon metadata.
]]

local UIRenderer = require("scripts/managers/ui/ui_renderer")

local BUFF_ICON_MATERIAL = "content/ui/materials/icons/buffs/hud/buff_container_with_background"

local watcher_installed = false
local owned_materials = {}

local function _widget_has_sbf_talent_art(widget)
    local options = widget and widget.content and widget.content.options
    if type(options) ~= "table" then
        return false
    end

    for i = 1, #options do
        local option = options[i]
        if type(option) == "table"
            and type(option.sbf_hud_icon) == "string"
            and option.sbf_hud_icon ~= ""
            and type(option.sbf_hud_icon_gradient_map) == "string"
            and option.sbf_hud_icon_gradient_map ~= "" then
            return true
        end
    end

    return false
end

local function _selected_option(content)
    local entry = content and content.entry
    local value = entry and entry.get_function and entry:get_function()
        or content and content.internal_value
        or "<not selected>"

    return content and content.options_by_value and content.options_by_value[value] or nil
end

local function _row_option(content, row_index)
    local options = content and content.options
    if type(options) ~= "table" then
        return nil
    end

    local num_options = #options
    local num_visible = content.num_visible_options or 0

    if num_options == 0 or row_index < 1 or row_index > num_visible then
        return nil
    end

    local start_index = content.start_index or 1
    local end_index = math.min(start_index + num_visible - 1, num_options)
    local source_index = start_index + row_index - 1

    if source_index > end_index then
        return nil
    end

    local actual_index = source_index
    if content.grow_downwards == false then
        actual_index = end_index - source_index + start_index
    end

    return options[actual_index]
end

local function _option_art(option)
    if type(option) ~= "table" then
        return nil, nil
    end

    local icon = option.sbf_hud_icon
    local gradient_map = option.sbf_hud_icon_gradient_map

    if type(icon) ~= "string" or icon == ""
        or type(gradient_map) ~= "string" or gradient_map == "" then
        return nil, nil
    end

    return icon, gradient_map
end

local function _make_icon_draw(row_index)
    local material
    local material_renderer
    local bound_icon
    local bound_gradient

    return function(pass, ui_renderer, style, content, position, size)
        local option = row_index and _row_option(content, row_index) or _selected_option(content)
        local icon, gradient_map = _option_art(option)

        if not icon then
            return
        end

        if not material or material_renderer ~= ui_renderer then
            material = UIRenderer.create_material(ui_renderer, BUFF_ICON_MATERIAL, false)
            material_renderer = ui_renderer
            bound_icon = nil
            bound_gradient = nil

            owned_materials[#owned_materials + 1] = {
                renderer = ui_renderer,
                material = material,
            }
        end

        if bound_icon ~= icon then
            Material.set_texture(material, "talent_icon", icon)
            bound_icon = icon
        end

        if bound_gradient ~= gradient_map then
            Material.set_texture(material, "gradient_map", gradient_map)
            bound_gradient = gradient_map
        end

        Material.set_scalar(material, "opacity", 1)
        Material.set_scalar(material, "progress", 1)

        UIRenderer.script_draw_bitmap(ui_renderer, material, position, size, style.color)
    end
end

local function _replace_live_icon_pass(widget, pass, row_index, draw_id)
    pass.pass_type = "logic"
    pass.value_id = draw_id
    pass.retained_mode = nil
    pass.data = { _parent_name = widget.name }

    widget.content[draw_id] = _make_icon_draw(row_index)
end

local function _install_live_icon_draws(widget)
    if not widget or widget.sbf_talent_icon_draws_installed or type(widget.passes) ~= "table" then
        return 0
    end

    local converted = 0

    for i = 1, #widget.passes do
        local pass = widget.passes[i]
        local style_id = pass.style_id

        if style_id == "icon" then
            _replace_live_icon_pass(widget, pass, nil, "sbf_talent_preview_icon_draw")
            converted = converted + 1
        elseif type(style_id) == "string" then
            local row_index = tonumber(string.match(style_id, "^option_icon_(%d+)$"))

            if row_index then
                _replace_live_icon_pass(
                    widget,
                    pass,
                    row_index,
                    "sbf_talent_option_icon_draw_" .. row_index
                )
                converted = converted + 1
            end
        end
    end

    if converted > 0 then
        widget.sbf_talent_icon_draws_installed = true
    end

    return converted
end

local function _destroy_owned_materials()
    for i = 1, #owned_materials do
        local record = owned_materials[i]

        if record.renderer and record.material then
            UIRenderer.destroy_material(record.renderer, record.material, false)
        end
    end

    table.clear(owned_materials)
end

local function _raw_method_state(instance, method_name)
    local raw_method = rawget(instance, method_name)
    return raw_method ~= nil, raw_method, instance[method_name]
end

local function _restore_method(instance, method_name, had_raw_method, raw_method)
    if had_raw_method then
        rawset(instance, method_name, raw_method)
    else
        rawset(instance, method_name, nil)
    end
end

local function _wrap_live_options_view(instance)
    if type(instance) ~= "table" or instance._sbf_talent_dropdown_wrappers_installed then
        return false
    end

    local had_raw_create, raw_create, original_create = _raw_method_state(instance, "_create_settings_widget_from_config")
    local had_raw_exit, raw_exit, original_exit = _raw_method_state(instance, "on_exit")
    local had_raw_delete, raw_delete, original_delete = _raw_method_state(instance, "delete")
    local had_raw_destroy, raw_destroy, original_destroy = _raw_method_state(instance, "destroy")

    if type(original_create) ~= "function" or type(original_exit) ~= "function" then
        return false
    end

    instance._sbf_talent_dropdown_wrappers_installed = true

    local cleaned = false

    local function cleanup(self)
        if cleaned then
            return
        end

        cleaned = true

        -- Materials must die while their renderer is still valid.
        _destroy_owned_materials()

        _restore_method(self, "_create_settings_widget_from_config", had_raw_create, raw_create)
        _restore_method(self, "on_exit", had_raw_exit, raw_exit)
        _restore_method(self, "delete", had_raw_delete, raw_delete)
        _restore_method(self, "destroy", had_raw_destroy, raw_destroy)
        self._sbf_talent_dropdown_wrappers_installed = nil

        if mod.packages and mod.packages.unload_dropdown_icon_packages then
            mod.packages.unload_dropdown_icon_packages()
        end
    end

    instance._create_settings_widget_from_config = function(self, config, ...)
        local widget, alignment = original_create(self, config, ...)

        if _widget_has_sbf_talent_art(widget) then
            _install_live_icon_draws(widget)
        end

        return widget, alignment
    end

    instance.on_exit = function(self, ...)
        cleanup(self)
        return original_exit(self, ...)
    end

    -- _force_close() can delete a view that never entered, in which case
    -- on_exit() is skipped. Cover both destruction paths without DMF hooks.
    if type(original_delete) == "function" then
        instance.delete = function(self, ...)
            cleanup(self)
            return original_delete(self, ...)
        end
    end

    if type(original_destroy) == "function" then
        instance.destroy = function(self, ...)
            cleanup(self)
            return original_destroy(self, ...)
        end
    end

    return true
end

function mod.install_talent_dropdown_icon_hooks()
    if watcher_installed then
        return true
    end

    local UIViewHandler = CLASS and CLASS.UIViewHandler
    if type(UIViewHandler) ~= "table" then
        mod:warning("Talent dropdown view watcher not installed: CLASS.UIViewHandler is unavailable")
        return false
    end

    watcher_installed = true

    mod:hook(UIViewHandler, "_open", function(func, self, view_name, ...)
        func(self, view_name, ...)

        if view_name ~= "dmf_options_view" then
            return
        end

        local active_views_data = self._active_views_data
        local view_data = active_views_data and active_views_data[view_name]
        local instance = view_data and view_data.instance

        if not instance then
            mod:warning("Talent dropdown live DMFOptionsView instance unavailable after UIViewHandler._open")
            return
        end

        if mod.packages and mod.packages.load_dropdown_icon_packages then
            mod.packages.load_dropdown_icon_packages()
        end

        if not _wrap_live_options_view(instance) then
            -- If the instance was already wrapped, its package references are
            -- already valid. Otherwise release anything acquired by this open.
            if not instance._sbf_talent_dropdown_wrappers_installed
                and mod.packages and mod.packages.unload_dropdown_icon_packages then
                mod.packages.unload_dropdown_icon_packages()
            end
        end
    end)

    -- Defensive support for a view that was somehow already open when the
    -- watcher was installed.
    local view_handler = Managers.ui and Managers.ui._view_handler
    local active_views_data = view_handler and view_handler._active_views_data
    local existing_view_data = active_views_data and active_views_data.dmf_options_view
    local existing_instance = existing_view_data and existing_view_data.instance

    if existing_instance then
        if mod.packages and mod.packages.load_dropdown_icon_packages then
            mod.packages.load_dropdown_icon_packages()
        end

        if not _wrap_live_options_view(existing_instance)
            and not existing_instance._sbf_talent_dropdown_wrappers_installed
            and mod.packages and mod.packages.unload_dropdown_icon_packages then
            mod.packages.unload_dropdown_icon_packages()
        end
    end

    return true
end

return true
