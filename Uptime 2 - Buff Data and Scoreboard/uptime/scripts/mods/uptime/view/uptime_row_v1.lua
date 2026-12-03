-- File: uptime/scripts/mods/uptime/view/uptime_row_v1.lua
local mod = get_mod("uptime"); if not mod then return end
local UIWidget = mod:original_require("scripts/managers/ui/ui_widget")
local Definitions = mod:io_dofile("uptime/scripts/mods/uptime/view/uptime_view_definitions")
local get_barchart_widget = mod:io_dofile("uptime/scripts/mods/uptime/view/barchart_widget")
local get_timeline_widget = mod:io_dofile("uptime/scripts/mods/uptime/view/timeline_widget")
local ui_lib = mod:io_dofile("uptime/scripts/mods/uptime/libs/ui")

local ROW_HEIGHT = 40

local is_stackable = function(buff)
    return buff.stackable
end

local default_width = 95
local combat_percentage_per_stack_width = 400

local archetype_prefixed_column_ids = {
    uptime = true,
    uptime_percentage = true,
    uptime_combat = true,
    uptime_combat_percentage = true,
    average_stacks_combat = true,
    combat_time_at_max_stack = true,
    combat_percentage_at_max_stack = true,
}

local function add_archetype_prefix(buff, column_id, value)
    local prefix = buff and buff.foreign_archetype_text_prefix

    if prefix and archetype_prefixed_column_ids[column_id] then
        return prefix .. value
    end

    return value
end

-- Proc counts share the first visible combat uptime column.
-- If combat uptime is disabled, use the time column for proc rows only.
local function proc_count_column_id()
    if mod.show_uptime_combat_mode == "percentage" then
        return "uptime_combat_percentage"
    end

    return "uptime_combat"
end

local data_columns = {
    {
        id = "uptime",
        display_name = "loc_uptime_header",
        is_active = function()
            local val = mod.show_uptime_mode

            return val == "time" or val == "both"
        end,
        width = default_width,
        accessor = function(buff)
            return ui_lib.format_seconds(buff.uptime)
        end
    }, {
    id = "uptime_percentage",
    display_name = "loc_uptime_percentage_header",
    is_active = function()
        local val = mod.show_uptime_mode

        return val == "percentage" or val == "both"
    end,
    width = default_width,
    accessor = function(buff)
        return string.format("%.1f%%", buff.uptime_percentage)
    end
}, {
    id = "uptime_combat",
    display_name = "loc_uptime_combat_header",
    is_active = function(view)
        local val = mod.show_uptime_combat_mode

        return val == "time" or val == "both"
            or (val ~= "percentage" and view and view.display_values.has_proc_rows)
    end,
    width = default_width,
    accessor = function(buff)
        return ui_lib.format_seconds(buff.uptime_combat)
    end
}, {
    id = "uptime_combat_percentage",
    display_name = "loc_uptime_combat_percentage_header",
    is_active = function()
        local val = mod.show_uptime_combat_mode

        return val == "percentage" or val == "both"
    end,
    width = default_width,
    accessor = function(buff)
        return string.format("%.1f%%", buff.uptime_combat_percentage)
    end
}, {
    id = "combat_percentage_per_stack",
    display_name = "loc_combat_percentage_per_stack_header",
    is_active = function(view)
        return mod.show_combat_percentage_per_stack ~= false or (view and view.display_values.has_proc_rows)
    end,
    width = combat_percentage_per_stack_width,
    accessor = function(buff, uptime_view, index)
        if buff.tracking_type == "proc" then
            return get_timeline_widget(uptime_view, Definitions.row_scene_graph_id,
                combat_percentage_per_stack_width, ROW_HEIGHT - 8, buff.proc_combats,
                buff.mission_time, buff.proc_times, "proc_timeline_" .. index)
        end
        if mod.show_combat_percentage_per_stack == false then return "" end
        return get_barchart_widget(
            uptime_view,
            Definitions.row_scene_graph_id,
            combat_percentage_per_stack_width,
            ROW_HEIGHT - 8,
            buff.combat_percentage_per_stack
        )
    end
}, {
    id = "average_stacks_combat",
    display_name = "loc_avg_stacks_header",
    is_active = function()
        return mod.show_average_stacks_combat ~= false
    end,
    width = default_width,
    condition = is_stackable,
    accessor = function(buff)
        return string.format("%.2f", buff.average_stacks_combat)
    end
}, {
    id = "combat_time_at_max_stack",
    display_name = "loc_combat_time_at_max_stack_header",
    is_active = function()
        local val = mod.show_combat_max_stack_mode

        return val == "time" or val == "both"
    end,
    width = default_width,
    condition = is_stackable,
    accessor = function(buff)
        return ui_lib.format_seconds(buff.combat_time_at_max_stack)
    end
}, {
    id = "combat_percentage_at_max_stack",
    display_name = "loc_percentage_at_max_stacks_header",
    is_active = function()
        local val = mod.show_combat_max_stack_mode

        return val == "percentage" or val == "both"
    end,
    width = default_width,
    condition = is_stackable,
    accessor = function(buff)
        return string.format("%.1f%%", buff.combat_percentage_at_max_stack)
    end
},
}

local ICON_PADDING = 2
local ICON_SIZE = ROW_HEIGHT - ICON_PADDING
local row_pass_template = {
    {
        pass_type = "texture",
        style_id = "buff_icon",
        value = "content/ui/materials/icons/buffs/hud/buff_container_with_background",
        style = {
            size = {
                ICON_SIZE,
                ICON_SIZE,
            },
            offset = {
                ICON_PADDING, ICON_PADDING / 2, 0
            },
            material_values = {}
        }
    }, {
    content_id = "hotspot",
    pass_type = "hotspot",
    style = {
        offset = { 0, 0, 100 },
        size = {
            ROW_HEIGHT, ROW_HEIGHT
        }
    }
}
}

local function get_active_columns(uptime_view)
    local active_columns = {}

    for _, column in pairs(data_columns) do
        if column.is_active(uptime_view) then
            active_columns[#active_columns + 1] = column
        end
    end

    return active_columns
end

local function get_width(uptime_view)
    local width = ROW_HEIGHT

    for _, col in pairs(get_active_columns(uptime_view)) do
        width = width + col.width
    end

    return width
end

local colors = {
    row = {
        Color.terminal_text_body(0, true),
        Color.terminal_frame(100, true),
    },
    alternate = {
        Color.terminal_frame(150, true),
        Color.terminal_frame(200, true),
    }
}

local function add_columns(pass_template, column_definitions, background_colors, row_height)
    local offset = ICON_SIZE
    local alternate = true
    local padding = 12
    local half_padding = padding / 2

    for _, column in pairs(column_definitions) do
        local template = {
            pass_type = "text",
            value_id = column.id,
            style_id = column.id,
            style = {
                line_spacing = 1.2,
                font_size = 22,
                drop_shadow = true,
                font_type = "machine_medium",
                text_vertical_alignment = "center",
                text_horizontal_alignment = "right",
                size = { column.width - padding, row_height - padding },
                offset = { offset + half_padding, half_padding, 0 },
                text_color = Color.terminal_text_header(255, true),
            },
        }
        local color
        if alternate then
            color = background_colors[1]
        else
            color = background_colors[2]
        end
        local background_template = {
            pass_type = "rect",
            style_id = column.id .. "_background",
            style = {
                offset = { offset, 0, -1 },
                size = { column.width, row_height, -1 },
                color = color,
            },
        }
        pass_template[#pass_template + 1] = background_template
        pass_template[#pass_template + 1] = template

        offset = offset + column.width
        alternate = not alternate
    end

    return pass_template
end

local function create_header_row_widget_v1(uptime_view)
    local columns = get_active_columns(uptime_view)
    local template = add_columns(table.clone(row_pass_template), columns, colors.row, ROW_HEIGHT * 2)
    local row_widget_def = UIWidget.create_definition(template, Definitions.row_scene_graph_id)
    local widget = uptime_view:_create_widget("header_row", row_widget_def)

    for _, column in pairs(columns) do
        local display_name = column.display_name
        if column.id == "combat_percentage_per_stack" and uptime_view.display_values.has_proc_rows then
            display_name = mod.show_combat_percentage_per_stack ~= false
                and "loc_proc_and_uptime_timeline_header" or "loc_proc_timeline_header"
        end
        widget.content[column.id] = mod:localize(display_name)
    end

    widget.style.buff_icon.visible = false

    return widget
end

local function create_row_widget(uptime_view, buff, index)
    local columns = get_active_columns(uptime_view)

    local row_colors
    if index % 2 == 1 then
        row_colors = colors.row
    else
        row_colors = colors.alternate
    end

    local template = table.clone(row_pass_template)
    if buff.tracking_type == "proc" then
        local icon_pass = template[1]
        icon_pass.value = "content/ui/materials/base/ui_gradient_color_base"
        local icon_size = buff.proc_icon_size or 49
        local expansion = (icon_size - ICON_SIZE) / 2
        icon_pass.style.size = { icon_size, icon_size }
        icon_pass.style.offset = {
            ICON_PADDING - expansion,
            ICON_PADDING / 2 - expansion,
            0,
        }
    end
    template = add_columns(template, columns, row_colors, ROW_HEIGHT)
    local row_widget_def = UIWidget.create_definition(template, Definitions.row_scene_graph_id)

    local widget = uptime_view:_create_widget("row" .. index, row_widget_def)
    widget.buff = buff

    local material = widget.style.buff_icon.material_values or {}
    if buff.tracking_type == "proc" then
        material.texture_map = buff.icon
    else
        material.talent_icon = buff.icon
    end
    material.gradient_map = buff.gradient_map
    widget.style.buff_icon.material_values = material

    local top_offset = (index * ROW_HEIGHT)

    local additional_widgets = {}
    local total_width = ICON_SIZE
    local proc_row = buff.tracking_type == "proc"
    local count_column_id = proc_row and proc_count_column_id()
    local combat_mode = mod.show_uptime_combat_mode
    for _, column in pairs(columns) do
        widget.content[column.id] = ""
        local forced_combat_column = column.id == "uptime_combat"
            and combat_mode ~= "time" and combat_mode ~= "both"
        local show_column = (proc_row and column.id == "combat_percentage_per_stack")
            or (not proc_row and not forced_combat_column and (not column.condition or column.condition(buff)))
        if proc_row and column.id == count_column_id then
            widget.content[column.id] = tostring(buff.proc_count)
        elseif show_column then
            local value = column.accessor(buff, uptime_view, index)
            if type(value) == "string" then
                widget.content[column.id] = add_archetype_prefix(buff, column.id, value)
            else
                -- value is a widget
                value.offset = { total_width, top_offset + 4 }
                additional_widgets[#additional_widgets + 1] = value
            end
        end
        total_width = total_width + column.width
    end

    widget.offset[2] = top_offset

    return { widget, unpack(additional_widgets) }
end

local function create_weapon_row_template(uptime_view)
    return {
        {
            pass_type = 'text',
            value_id = "text",
            style = {
                size = { get_width(uptime_view), ROW_HEIGHT },
                text_vertical_alignment = "center",
                line_spacing = 1.2,
                font_size = 26,
                drop_shadow = true,
                font_type = "machine_medium",
                text_color = Color.terminal_text_header(255, true),
            },
        }
    }
end

local function get_weapon_row(uptime_view, weapon_name, weapon_entry, index)
    local widget_def = UIWidget.create_definition(create_weapon_row_template(uptime_view), Definitions.row_scene_graph_id)
    local widget = uptime_view:_create_widget("weapon_row_" .. weapon_name, widget_def)
    local weapon_combat_uptime = mod.ui.format_seconds(weapon_entry.uptime_combat)
    local weapon_combat_uptime_percentage = string.format("%.1f", weapon_entry.uptime_combat_percentage) .. "%"
    widget.content.text = weapon_name .. " - " .. weapon_combat_uptime .. " (" .. weapon_combat_uptime_percentage .. ")"
    local top_offset = ((index) * ROW_HEIGHT)
    widget.offset[2] = top_offset

    return widget
end

return {
    get_width = get_width,
    row_height = ROW_HEIGHT,
    create_header_row = create_header_row_widget_v1,
    create_row = create_row_widget,
    create_weapon_row = get_weapon_row
}
