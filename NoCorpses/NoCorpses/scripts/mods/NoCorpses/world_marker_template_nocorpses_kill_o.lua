local UIFontSettings = require("scripts/managers/ui/ui_font_settings")
local UIWidget = require("scripts/managers/ui/ui_widget")
local Color = Color
local mod = get_mod and get_mod("NoCorpses")
local math_floor = math.floor
local math_abs = math.abs
local math_clamp = math.clamp or function(value, min, max)
    if value < min then
        return min
    elseif value > max then
        return max
    end
    return value
end

local NOC_DISTANCE_SCALE_MIN_DISTANCE = 2
local NOC_DISTANCE_SCALE_MAX_DISTANCE = 30
local NOC_DISTANCE_SCALE_FAR = 0.5
local NOC_DISTANCE_SCALE_NEAR = 1

local NOC_ULTRA_DISTANCE_START = 28
local NOC_ULTRA_DISTANCE_END = 35
local NOC_ULTRA_DISTANCE_FIXED_SCALE = 0.24
local NOC_ULTRA_DISTANCE_MIN_DRAW_SCALE = 0.20
local NOC_ULTRA_DISTANCE_MAX_DRAW_SCALE = 0.28

local NOC_INTEGER_SCALE_SETTING_ID = "x_marker_integer_switch"

local function _noc_use_integer_scale()
    if not mod or not mod.get then
        return false
    end

    local ok, value = pcall(function()
        return mod:get(NOC_INTEGER_SCALE_SETTING_ID)
    end)

    return ok and value == true
end

local function _noc_vector_distance(a, b)
    if not a or not b then
        return nil
    end

    if Vector3 and Vector3.distance then
        local ok, distance = pcall(Vector3.distance, a, b)
        if ok and type(distance) == "number" then
            return distance
        end
    end

    local ax, ay, az = a[1], a[2], a[3]
    local bx, by, bz = b[1], b[2], b[3]
    if ax == nil or ay == nil or az == nil or bx == nil or by == nil or bz == nil then
        return nil
    end

    local dx = ax - bx
    local dy = ay - by
    local dz = az - bz
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function _noc_get_local_player_position()
    if not Managers or not Managers.player or not Unit then
        return nil
    end

    local ok, position = pcall(function()
        local local_player = Managers.player:local_player_safe(1)
        local player_unit = local_player and local_player.player_unit
        if not player_unit then
            return nil
        end

        if Unit.alive and not Unit.alive(player_unit) then
            return nil
        end

        return Unit.world_position(player_unit, 1)
    end)

    if ok then
        return position
    end

    return nil
end

local function _noc_get_marker_distance(marker)
    local distance = marker and marker.distance
    if type(distance) == "number" then
        return distance
    end

    local widget_content = marker and marker.widget and marker.widget.content
    distance = widget_content and widget_content.distance
    if type(distance) == "number" then
        return distance
    end

    local data = marker and marker.data
    distance = data and data.distance
    if type(distance) == "number" then
        return distance
    end

    local position = data and data.noc_world_position
    if not position and marker then
        position = marker.position or marker.world_position
    end

    local player_position = _noc_get_local_player_position()
    if position and player_position then
        return _noc_vector_distance(position, player_position)
    end

    return nil
end

local function _noc_apply_ultra_far_hard_cap(distance, draw_scale)
    draw_scale = draw_scale or NOC_DISTANCE_SCALE_NEAR

    if type(distance) ~= "number" then
        return math_clamp(draw_scale, NOC_ULTRA_DISTANCE_MIN_DRAW_SCALE, NOC_ULTRA_DISTANCE_MAX_DRAW_SCALE)
    end

    if distance < NOC_ULTRA_DISTANCE_START then
        return draw_scale
    end

    if distance >= NOC_ULTRA_DISTANCE_END then
        return NOC_ULTRA_DISTANCE_FIXED_SCALE
    end

    local fraction = math_clamp((distance - NOC_ULTRA_DISTANCE_START) / (NOC_ULTRA_DISTANCE_END - NOC_ULTRA_DISTANCE_START), 0, 1)
    local result = draw_scale + (NOC_ULTRA_DISTANCE_FIXED_SCALE - draw_scale) * fraction
    return math_clamp(result, NOC_ULTRA_DISTANCE_MIN_DRAW_SCALE, math.max(draw_scale, NOC_ULTRA_DISTANCE_MAX_DRAW_SCALE))
end

local function _noc_get_distance_draw_scale(marker, user_scale)
    user_scale = math_clamp(user_scale or NOC_DISTANCE_SCALE_NEAR, 0, 10)

    -- Fixed scaling disables the distant-icon size reduction.
    -- Use the same user-defined size at every distance and apply changes immediately.
    if _noc_use_integer_scale() then
        return user_scale
    end

    local distance = _noc_get_marker_distance(marker)

    local mid_distance = NOC_DISTANCE_SCALE_MID_DISTANCE or NOC_DISTANCE_SCALE_MAX_DISTANCE
    local max_distance = NOC_DISTANCE_SCALE_MAX_DISTANCE or mid_distance
    local mid_scale = NOC_DISTANCE_SCALE_MID or NOC_DISTANCE_SCALE_FAR
    local far_scale = NOC_DISTANCE_SCALE_FAR or mid_scale

    local draw_scale
    if type(distance) ~= "number" then
        draw_scale = user_scale
    elseif distance <= NOC_DISTANCE_SCALE_MIN_DISTANCE then
        draw_scale = user_scale
    elseif distance <= mid_distance then
        local denominator = math.max(mid_distance - NOC_DISTANCE_SCALE_MIN_DISTANCE, 0.0001)
        local fraction = 1 - (distance - NOC_DISTANCE_SCALE_MIN_DISTANCE) / denominator
        draw_scale = mid_scale + fraction * (user_scale - mid_scale)
    elseif distance < max_distance then
        local denominator = math.max(max_distance - mid_distance, 0.0001)
        local fraction = 1 - (distance - mid_distance) / denominator
        draw_scale = far_scale + fraction * (mid_scale - far_scale)
    else
        draw_scale = far_scale
    end

    return _noc_apply_ultra_far_hard_cap(distance, draw_scale)
end

local function _noc_disable_official_scale(marker, template)
    if template then
        template.scale_settings = nil
        template.fade_settings = nil
    end

    if marker then
        marker.ignore_scale = true
        marker.scale = 1
        marker.distance_scale = 1

        if marker.template then
            marker.template.scale_settings = nil
            marker.template.fade_settings = nil
        end

        local widget = marker.widget
        if widget and widget.content then
            widget.content._noc_force_draw_lock = true
        end
    end
end

local function _noc_prepare_text_draw_lock(widget)
    local style = widget and widget.style
    local content = widget and widget.content

    if not style or not content then
        return
    end

    content._noc_force_draw_lock = true

    local directions = {
        x_outline_1 = { 1, 0 },
        x_outline_2 = { -1, 0 },
        x_outline_3 = { 0, 1 },
        x_outline_4 = { 0, -1 },
        x_outline_5 = { 1, 1 },
        x_outline_6 = { -1, 1 },
        x_outline_7 = { 1, -1 },
        x_outline_8 = { -1, -1 },
        x_text = { 0, 0 },
    }

    for style_id, direction in pairs(directions) do
        local s = style[style_id]

        if s then
            s._noc_lock_text_size = true
            s._noc_outline_dir_x = direction[1]
            s._noc_outline_dir_y = direction[2]
            s.default_size = nil
            s.default_offset = nil
        end
    end
end

local function _noc_lock_root_widget_size(widget, locked_w, locked_h)
    if not widget or not widget.content then
        return
    end

    -- Source-based redline: do not change root projection values.
    -- HudElementWorldMarkers writes widget.offset from Camera.world_to_screen(),
    -- and UIWidget.draw uses content.size/widget.scale as the parent transform.
    -- Therefore root size/scale must remain untouched; only child pass sizes are locked.
    widget.content._noc_force_draw_lock = true
    widget.content._noc_locked_root_w = nil
    widget.content._noc_locked_root_h = nil
end

local function _noc_lock_text_size_before_draw(pass_content, style_data, animations, dt)
    if not pass_content or not style_data or not style_data._noc_lock_text_size then
        return
    end

    local locked_font_size = pass_content._noc_locked_font_size
    if locked_font_size then
        style_data.font_size = locked_font_size
    end

    local locked_w = pass_content._noc_locked_w
    local locked_h = pass_content._noc_locked_h
    if locked_w and locked_h and style_data.size then
        style_data.size[1] = locked_w
        style_data.size[2] = locked_h

        style_data.default_size = nil
        style_data.default_offset = nil
        style_data.default_pivot = nil
        style_data.scale = nil
        style_data.size_addition = nil
    end

    local offset = style_data.offset
    if offset then
        local outline_offset = pass_content._noc_locked_outline_offset or 0
        offset[1] = (style_data._noc_outline_dir_x or 0) * outline_offset
        offset[2] = (style_data._noc_outline_dir_y or 0) * outline_offset
    end
end

local template = {}
local size = {
    160,
    160,
}

template.size = size

template.name = "nocorpses_kill_o"

template.using_smart_tag_system = false

template.max_distance = 999
template.screen_clamp = false
template.check_line_of_sight = false

template.scale_settings = nil
template.fade_settings = nil

template.create_widget_defintion = function(template, scenegraph_id)
    local font_settings = UIFontSettings.hud_body or UIFontSettings.body
    local font_color = Color.red(255, true)

    local base_font_size = (font_settings and font_settings.font_size or 32) * 2.25

    local shadow_color = Color.black(255, true)
    local shadow_offset = 2

    local widget_size = { size[1], size[2] }

    return UIWidget.create_definition({

        {
            pass_type = "text",
            change_function = _noc_lock_text_size_before_draw,
            style_id = "x_outline_1",
            value = "O",
            value_id = "x_text",
            style = {
                horizontal_alignment = "center",
                vertical_alignment = "center",
                text_horizontal_alignment = "center",
                text_vertical_alignment = "center",
                size = widget_size,
                default_size = widget_size,
                offset = {
                    shadow_offset,
                    0,
                    8,
                },
                font_type = font_settings and font_settings.font_type or "arial",
                font_size = base_font_size,
                text_color = shadow_color,
                default_text_color = table.clone(shadow_color),
            },
        },
        {
            pass_type = "text",
            change_function = _noc_lock_text_size_before_draw,
            style_id = "x_outline_2",
            value = "O",
            value_id = "x_text",
            style = {
                horizontal_alignment = "center",
                vertical_alignment = "center",
                text_horizontal_alignment = "center",
                text_vertical_alignment = "center",
                size = widget_size,
                default_size = widget_size,
                offset = {
                    -shadow_offset,
                    0,
                    8,
                },
                font_type = font_settings and font_settings.font_type or "arial",
                font_size = base_font_size,
                text_color = shadow_color,
                default_text_color = table.clone(shadow_color),
            },
        },
        {
            pass_type = "text",
            change_function = _noc_lock_text_size_before_draw,
            style_id = "x_outline_3",
            value = "O",
            value_id = "x_text",
            style = {
                horizontal_alignment = "center",
                vertical_alignment = "center",
                text_horizontal_alignment = "center",
                text_vertical_alignment = "center",
                size = widget_size,
                default_size = widget_size,
                offset = {
                    0,
                    shadow_offset,
                    8,
                },
                font_type = font_settings and font_settings.font_type or "arial",
                font_size = base_font_size,
                text_color = shadow_color,
                default_text_color = table.clone(shadow_color),
            },
        },
        {
            pass_type = "text",
            change_function = _noc_lock_text_size_before_draw,
            style_id = "x_outline_4",
            value = "O",
            value_id = "x_text",
            style = {
                horizontal_alignment = "center",
                vertical_alignment = "center",
                text_horizontal_alignment = "center",
                text_vertical_alignment = "center",
                size = widget_size,
                default_size = widget_size,
                offset = {
                    0,
                    -shadow_offset,
                    8,
                },
                font_type = font_settings and font_settings.font_type or "arial",
                font_size = base_font_size,
                text_color = shadow_color,
                default_text_color = table.clone(shadow_color),
            },
        },
        {
            pass_type = "text",
            change_function = _noc_lock_text_size_before_draw,
            style_id = "x_outline_5",
            value = "O",
            value_id = "x_text",
            style = {
                horizontal_alignment = "center",
                vertical_alignment = "center",
                text_horizontal_alignment = "center",
                text_vertical_alignment = "center",
                size = widget_size,
                default_size = widget_size,
                offset = {
                    shadow_offset,
                    shadow_offset,
                    8,
                },
                font_type = font_settings and font_settings.font_type or "arial",
                font_size = base_font_size,
                text_color = shadow_color,
                default_text_color = table.clone(shadow_color),
            },
        },
        {
            pass_type = "text",
            change_function = _noc_lock_text_size_before_draw,
            style_id = "x_outline_6",
            value = "O",
            value_id = "x_text",
            style = {
                horizontal_alignment = "center",
                vertical_alignment = "center",
                text_horizontal_alignment = "center",
                text_vertical_alignment = "center",
                size = widget_size,
                default_size = widget_size,
                offset = {
                    -shadow_offset,
                    shadow_offset,
                    8,
                },
                font_type = font_settings and font_settings.font_type or "arial",
                font_size = base_font_size,
                text_color = shadow_color,
                default_text_color = table.clone(shadow_color),
            },
        },
        {
            pass_type = "text",
            change_function = _noc_lock_text_size_before_draw,
            style_id = "x_outline_7",
            value = "O",
            value_id = "x_text",
            style = {
                horizontal_alignment = "center",
                vertical_alignment = "center",
                text_horizontal_alignment = "center",
                text_vertical_alignment = "center",
                size = widget_size,
                default_size = widget_size,
                offset = {
                    shadow_offset,
                    -shadow_offset,
                    8,
                },
                font_type = font_settings and font_settings.font_type or "arial",
                font_size = base_font_size,
                text_color = shadow_color,
                default_text_color = table.clone(shadow_color),
            },
        },
        {
            pass_type = "text",
            change_function = _noc_lock_text_size_before_draw,
            style_id = "x_outline_8",
            value = "O",
            value_id = "x_text",
            style = {
                horizontal_alignment = "center",
                vertical_alignment = "center",
                text_horizontal_alignment = "center",
                text_vertical_alignment = "center",
                size = widget_size,
                default_size = widget_size,
                offset = {
                    -shadow_offset,
                    -shadow_offset,
                    8,
                },
                font_type = font_settings and font_settings.font_type or "arial",
                font_size = base_font_size,
                text_color = shadow_color,
                default_text_color = table.clone(shadow_color),
            },
        },
        {
            pass_type = "text",
            change_function = _noc_lock_text_size_before_draw,
            style_id = "x_text",
            value = "O",
            value_id = "x_text",
            style = {
                horizontal_alignment = "center",
                vertical_alignment = "center",
                text_horizontal_alignment = "center",
                text_vertical_alignment = "center",
                size = widget_size,
                default_size = widget_size,
                offset = {
                    0,
                    0,
                    10,
                },
                font_type = font_settings and font_settings.font_type or "arial",
                font_size = base_font_size,
                text_color = font_color,
                default_text_color = table.clone(font_color),
            },
        },
    }, scenegraph_id)
end

template.on_enter = function(widget, marker, template)
    local style = widget.style
    local data = marker.data or {}

    _noc_disable_official_scale(marker, template)
    _noc_prepare_text_draw_lock(widget)
    local scale = data.scale or 1
    local alpha = data.alpha or 1

    local font_settings = UIFontSettings.hud_body or UIFontSettings.body
    local base_font_size = (font_settings and font_settings.font_size or 32) * 2.25

    local x_style = style.x_text
    local outline_styles = {
        style.x_outline_1,
        style.x_outline_2,
        style.x_outline_3,
        style.x_outline_4,
        style.x_outline_5,
        style.x_outline_6,
        style.x_outline_7,
        style.x_outline_8,
    }
    widget.content._noc_outline_styles = outline_styles

    local outline_thickness = 2
    if mod and mod.noc_get_x_marker_value then
        outline_thickness = mod:noc_get_x_marker_value("x_marker_outline_thickness", outline_thickness) or outline_thickness
    elseif mod and mod.get then
        outline_thickness = mod:get("x_marker_outline_thickness") or outline_thickness
    end
    outline_thickness = math_clamp(outline_thickness, 0, 10)

    widget.content._noc_outline_thickness = outline_thickness
    widget.content._noc_scale = scale
    widget.content._noc_distance_scale = NOC_DISTANCE_SCALE_NEAR
    widget.content._noc_alpha = alpha

    local outline_color_name = "black"
    if mod and mod.get then
        outline_color_name = (mod._noc_marker_runtime and mod._noc_marker_runtime.x_marker_outline_color) or mod:get("x_marker_outline_color") or outline_color_name
    end
    local outline_color = (Color[outline_color_name] and Color[outline_color_name](255, true)) or Color.black(255, true)

    widget.content._noc_outline_color_name = outline_color_name

    for _, s in ipairs(outline_styles) do
        if s then
            local sc = s.text_color or s.default_text_color
            if sc then
                sc[2] = outline_color[2]
                sc[3] = outline_color[3]
                sc[4] = outline_color[4]
            end
            if s.default_text_color then
                s.default_text_color[2] = outline_color[2]
                s.default_text_color[3] = outline_color[3]
                s.default_text_color[4] = outline_color[4]
            end
        end
    end

    if x_style then

        local override_color = data.color
        if override_color then
            local target_color = x_style.text_color or x_style.default_text_color
            if target_color then
                target_color[2] = override_color[2]
                target_color[3] = override_color[3]
                target_color[4] = override_color[4]
            end

            if x_style.default_text_color then
                x_style.default_text_color[2] = override_color[2]
                x_style.default_text_color[3] = override_color[3]
                x_style.default_text_color[4] = override_color[4]
            end
        end

        local initial_draw_scale = _noc_get_distance_draw_scale(marker, scale)
        local initial_font_size = base_font_size * initial_draw_scale
        local initial_w = size[1] * initial_draw_scale
        local initial_h = size[2] * initial_draw_scale
        local initial_outline_offset = outline_thickness > 0 and math.min(outline_thickness * initial_draw_scale, 1) or 0

        widget.content._noc_locked_font_size = initial_font_size
        widget.content._noc_locked_w = initial_w
        widget.content._noc_locked_h = initial_h
        widget.content._noc_locked_outline_offset = initial_outline_offset

        _noc_lock_root_widget_size(widget, initial_w, initial_h)

        x_style.font_size = initial_font_size
        if x_style.size then
            x_style.size[1] = initial_w
            x_style.size[2] = initial_h
        end

        for _, s in ipairs(outline_styles) do
            if s then
                s.font_size = initial_font_size
                if s.size then
                    s.size[1] = initial_w
                    s.size[2] = initial_h
                end
            end
        end

        local a = math_clamp(alpha, 0, 1)
        a = math_floor(a * 255)

        local color = x_style.text_color or x_style.default_text_color
        if color then
            color[1] = a
        end

        local outline_a = outline_thickness > 0 and math_clamp(math_floor(a * 1.15), 0, 255) or 0
        for _, s in ipairs(outline_styles) do
            local sc = s and (s.text_color or s.default_text_color)
            if sc then
                sc[1] = outline_a
            end
        end

        local d = widget.content._noc_locked_outline_offset or 0
        local offsets = {
            { d, 0 },
            { -d, 0 },
            { 0, d },
            { 0, -d },
            { d, d },
            { -d, d },
            { d, -d },
            { -d, -d },
        }

        for i = 1, 8 do
            local s = outline_styles[i]
            if s and s.offset then
                s.offset[1] = offsets[i][1]
                s.offset[2] = offsets[i][2]
            end
        end
    end
end

template.update_function = function(parent, ui_renderer, widget, marker, template, dt, t)

    _noc_disable_official_scale(marker, template)
    _noc_prepare_text_draw_lock(widget)

    if not mod or not mod.get then
        return
    end

    local thickness
    if mod and mod.noc_get_x_marker_value then
        thickness = mod:noc_get_x_marker_value("x_marker_outline_thickness", nil)
    else
        thickness = mod:get("x_marker_outline_thickness")
    end
    if thickness == nil then
        thickness = widget.content._noc_outline_thickness or 2
    end

    thickness = math_clamp(thickness, 0, 10)

    local runtime = mod._noc_marker_runtime
    local color_name = (runtime and runtime.x_marker_outline_color) or mod:get("x_marker_outline_color") or widget.content._noc_outline_color_name or "black"

    local scale
    if mod and mod.noc_get_x_marker_value then
        scale = mod:noc_get_x_marker_value("x_marker_scale", nil)
    else
        scale = mod:get("x_marker_scale")
    end
    if scale == nil then
        scale = widget.content._noc_scale or (marker.data and marker.data.scale) or 1
    end
    scale = math_clamp(scale, 0, 10)

    local user_scale = scale

    local draw_scale = _noc_get_distance_draw_scale(marker, user_scale)
    local distance_scale = draw_scale

    local alpha_raw
    if mod and mod.noc_get_x_marker_value then
        alpha_raw = mod:noc_get_x_marker_value("x_marker_alpha", nil)
    else
        alpha_raw = mod:get("x_marker_alpha")
    end
    local alpha
    if alpha_raw == nil then
        alpha = widget.content._noc_alpha or (marker.data and marker.data.alpha) or 1
    else

        if type(alpha_raw) == "number" and alpha_raw > 1 then
            alpha = alpha_raw / 10
        else
            alpha = alpha_raw
        end
    end
    alpha = math_clamp(alpha or 1, 0, 1)

    local last_t = widget.content._noc_outline_thickness
    local last_c = widget.content._noc_outline_color_name
    local last_s = widget.content._noc_scale
    local last_distance_scale = widget.content._noc_distance_scale
    local last_a = widget.content._noc_alpha

    local changed = false
    if last_t == nil or math_abs(last_t - thickness) > 0.0001 then
        changed = true
    elseif last_c ~= color_name then
        changed = true
    elseif last_s == nil or math_abs(last_s - user_scale) > 0.0001 then
        changed = true
    elseif last_distance_scale == nil or math_abs(last_distance_scale - distance_scale) > 0.0001 then
        changed = true
    elseif last_a == nil or math_abs(last_a - alpha) > 0.0001 then
        changed = true
    end

    widget.content._noc_outline_thickness = thickness
    widget.content._noc_outline_color_name = color_name
    widget.content._noc_scale = user_scale
    widget.content._noc_distance_scale = distance_scale
    widget.content._noc_alpha = alpha

    -- Skip style recalculation while the settings and distance scale are unchanged.
    if not changed then
        return
    end

    local style = widget.style
    local outline_styles = widget.content._noc_outline_styles
    if not outline_styles then
        outline_styles = {
        style.x_outline_1,
        style.x_outline_2,
        style.x_outline_3,
        style.x_outline_4,
        style.x_outline_5,
        style.x_outline_6,
        style.x_outline_7,
        style.x_outline_8,
    }
        widget.content._noc_outline_styles = outline_styles
    end

    local font_settings = UIFontSettings.hud_body or UIFontSettings.body
    local base_font_size = (font_settings and font_settings.font_size or 32) * 2.25

    local locked_font_size = base_font_size * draw_scale
    local locked_w = size[1] * draw_scale
    local locked_h = size[2] * draw_scale

    local locked_outline_offset = thickness > 0 and math.min(thickness * draw_scale, 1) or 0

    widget.content._noc_locked_font_size = locked_font_size
    widget.content._noc_locked_w = locked_w
    widget.content._noc_locked_h = locked_h
    widget.content._noc_locked_outline_offset = locked_outline_offset

    _noc_lock_root_widget_size(widget, locked_w, locked_h)

    local x_style = style.x_text
    if x_style then
        x_style.font_size = locked_font_size
        if x_style.size then
            x_style.size[1] = locked_w
            x_style.size[2] = locked_h
        end
    end
    for _, s in ipairs(outline_styles) do
        if s then
            s.font_size = locked_font_size
            if s.size then
                s.size[1] = locked_w
                s.size[2] = locked_h
            end
        end
    end
    local outline_color = (Color[color_name] and Color[color_name](255, true)) or Color.black(255, true)
    for _, s in ipairs(outline_styles) do
        if s then
            local sc = s.text_color or s.default_text_color
            if sc then
                sc[2] = outline_color[2]
                sc[3] = outline_color[3]
                sc[4] = outline_color[4]
            end
            if s.default_text_color then
                s.default_text_color[2] = outline_color[2]
                s.default_text_color[3] = outline_color[3]
                s.default_text_color[4] = outline_color[4]
            end
        end
    end

    local d = widget.content._noc_locked_outline_offset or 0
    local offsets = {
        { d, 0 },
        { -d, 0 },
        { 0, d },
        { 0, -d },
        { d, d },
        { -d, d },
        { d, -d },
        { -d, -d },
    }

    for i = 1, 8 do
        local s = outline_styles[i]
        if s and s.offset then
            s.offset[1] = offsets[i][1]
            s.offset[2] = offsets[i][2]
        end
    end

    local a = math_floor(math_clamp(alpha, 0, 1) * 255)
    if x_style then
        local main_color = x_style.text_color or x_style.default_text_color
        if main_color then
            main_color[1] = a
        end
    end

    local outline_a = d > 0 and math_clamp(math_floor(a * 1.15), 0, 255) or 0
    for _, s in ipairs(outline_styles) do
        local sc = s and (s.text_color or s.default_text_color)
        if sc then
            sc[1] = outline_a
        end
    end

end

return template
