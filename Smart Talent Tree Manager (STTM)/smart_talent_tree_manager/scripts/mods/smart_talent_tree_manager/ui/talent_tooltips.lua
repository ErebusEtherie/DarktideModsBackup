--[[
    TalentTooltips — Tooltip system for STTM talent overlay

    PURPOSE:
    Provides tooltips for talents in the overlay.

    USAGE:
    local TalentTooltips = require("scripts/mods/smart_talent_tree_manager/ui/talent_tooltips")

    -- Show a tooltip
    TalentTooltips.show(node_id, { x = 100, y = 200 })

    -- Hide a tooltip
    TalentTooltips.hide()

    -- Update position
    TalentTooltips.update_position({ x = 150, y = 250 })
]]

local TalentTooltips = {}
local mod = get_mod("smart_talent_tree_manager")
local DebugFileLog = mod:io_dofile("smart_talent_tree_manager/scripts/mods/smart_talent_tree_manager/utils/debug_file_log") or { write = function() end }

local TooltipState = {
    visible = false,
    node_id = nil,
    position = { x = 0, y = 0 },
    node_data = nil,
    panel = nil,
}

local PADDING = 8
local FONT_SIZE = 13
local HEADER_FONT_SIZE = 15
local MAX_WIDTH = 350

function TalentTooltips.initialize()
    DebugFileLog.write("[STTM] TalentTooltips: Initialized")
end

function TalentTooltips.show(node_id, position)
    if not node_id then return end

    local sttm = rawget(_G, "STTM")
    local tp = sttm and sttm.talent_parser
    local node = tp and tp.get_node(node_id)

    if not node then
        mod:warning("[STTM] TalentTooltips: Node not found: " .. tostring(node_id))
        return
    end

    TooltipState.visible = true
    TooltipState.node_id = node_id
    TooltipState.position = position or { x = 0, y = 0 }
    TooltipState.node_data = node

    DebugFileLog.write("[STTM] TalentTooltips: Showing for " .. tostring(node.name or node_id))
end

function TalentTooltips.hide()
    TooltipState.visible = false
    TooltipState.node_id = nil
    TooltipState.node_data = nil
end

function TalentTooltips.update_position(position)
    TooltipState.position = position or TooltipState.position
end

function TalentTooltips.is_visible()
    return TooltipState.visible
end

function TalentTooltips.get_tooltip_lines()
    if not TooltipState.visible or not TooltipState.node_data then
        return {}
    end

    local node = TooltipState.node_data
    local lines = {}

    table.insert(lines, {
        text = node.name or "Unknown Node",
        is_header = true,
        color = { 255, 200, 50 },
    })

    if node.tier then
        table.insert(lines, {
            text = "Tier: " .. node.tier,
            is_subheader = true,
            color = { 180, 180, 180 },
        })
    end

    if node.costs then
        table.insert(lines, {
            text = "Cost: " .. node.costs .. " points",
            is_subheader = true,
            color = { 180, 180, 180 },
        })
    end

    if node.description then
        table.insert(lines, { text = "" })
        table.insert(lines, {
            text = node.description,
            is_description = true,
            color = { 220, 220, 220 },
        })
    end

    if node.stats then
        table.insert(lines, { text = "" })
        table.insert(lines, {
            text = "Stats:",
            is_subheader = true,
            color = { 200, 200, 200 },
        })

        for stat_name, stat_data in pairs(node.stats) do
            local value = stat_data.value or 0
            local display_value = tostring(value)

            if stat_data.type == "percentage" then
                display_value = string.format("+%.1f%%", value * 100)
            elseif stat_data.type == "flat" then
                display_value = string.format("+%.0f", value)
            end

            table.insert(lines, {
                text = "  " .. stat_name .. ": " .. display_value,
                color = { 150, 255, 150 },
            })
        end
    end

    if node.prerequisites and #node.prerequisites > 0 then
        table.insert(lines, { text = "" })
        table.insert(lines, {
            text = "Requires:",
            is_subheader = true,
            color = { 200, 200, 200 },
        })

        for _, prereq_id in ipairs(node.prerequisites) do
            local sttm = rawget(_G, "STTM")
            local tp = sttm and sttm.talent_parser
            local prereq_node = tp and tp.get_node(prereq_id)
            local prereq_name = prereq_node and prereq_node.name or prereq_id
            table.insert(lines, {
                text = "  - " .. prereq_name,
                color = { 255, 150, 150 },
            })
        end
    end

    return lines
end

function TalentTooltips.render(ui_renderer)
    if not TooltipState.visible then return end
    if not ui_renderer then return end

    local lines = TalentTooltips.get_tooltip_lines()
    if #lines == 0 then return end

    local x = TooltipState.position.x + 20
    local y = TooltipState.position.y
    local font_size = FONT_SIZE

    for _, line in ipairs(lines) do
        if line.is_header then
            font_size = HEADER_FONT_SIZE
            TalentTooltips._draw_text(ui_renderer, x, y, line.text, line.color or { 255, 255, 255 }, font_size)
            y = y + font_size + 4
        elseif line.is_subheader then
            TalentTooltips._draw_text(ui_renderer, x, y, line.text, line.color or { 200, 200, 200 }, font_size - 1)
            y = y + font_size + 2
        elseif line.is_description then
            TalentTooltips._draw_text(ui_renderer, x, y, line.text, line.color or { 220, 220, 220 }, font_size - 1)
            y = y + font_size + 2
        elseif line.text == "" then
            y = y + 4
        else
            TalentTooltips._draw_text(ui_renderer, x, y, line.text, line.color or { 255, 255, 255 }, font_size - 1)
            y = y + font_size + 1
        end
    end
end

function TalentTooltips._draw_text(ui_renderer, x, y, text, color, font_size)
    if not ui_renderer or not text then return end

    local font = "materials/fonts/system_font"
    local material = font .. "_regular"

    if UIResolution then
        local ok, scaled = pcall(UIResolution.scale_render_position, UIResolution, Vector2(x, y))
        if ok and scaled then
            x = scaled.x
            y = scaled.y
        end
    end

    local text_style = {
        font_type = material,
        font_size = font_size,
        text_color = Color(color[1], color[2], color[3], 255),
        offset = { x, y, 11 },
    }

    local ok, text_widget = pcall(UIWidget.create_text_widget, text, text_style)
    if ok and text_widget then
        pcall(UIWidget.draw, text_widget, ui_renderer)
    end
end

function TalentTooltips.get_state()
    return {
        visible = TooltipState.visible,
        node_id = TooltipState.node_id,
        position = TooltipState.position,
    }
end

return TalentTooltips