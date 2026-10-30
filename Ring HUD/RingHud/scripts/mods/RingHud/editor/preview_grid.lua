-- Alignment guides for RingHud's advanced player and teammate previews.
-- Square lines at 10-unit intervals, major lines at 50 units, axes at zero;
-- concentric circles every 10 units from radius 20 to 120. A grid unit is
-- exactly one offset/radius-slider unit in the corresponding real HUD preview.
-- These widgets are editor-only; no gameplay HUD definitions or settings change.
local mod = get_mod("RingHud")
if not mod then return end

local UIWidget = require("scripts/managers/ui/ui_widget")
local C = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/constants")

mod.advanced_grid = {}
local SPAN, STEP, MAX_RADIUS = 130, 10, 120
local PARENTS = {
    { "rh_actual_player_stage" },
    { "rh_real_floating_node_1", "rh_real_floating_node_2" },
    { "rh_real_docked_rh_team_1_group", "rh_real_docked_rh_team_2_group" },
}
local PREFIX = "rh_editor_grid_"

local function definition(unit, parent)
    local passes = Script.new_array(76)
    local line_length = 2 * SPAN * unit
    local count = 0

    for k = -SPAN, SPAN, STEP do
        local alpha = k == 0 and 150 or (k % 50 == 0 and 90 or 40)
        for axis = 1, 2 do
            count = count + 1
            passes[count] = {
                pass_type = "rect",
                style_id = (k == 0 and "ga" or "gl") .. count,
                style = {
                    visible = false,
                    horizontal_alignment = "center",
                    vertical_alignment = "center",
                    size = axis == 1 and { line_length, 1 } or { 1, line_length },
                    offset = axis == 1 and { 0, k * unit, -1 } or { k * unit, 0, -1 },
                    color = { alpha, 210, 210, 210 },
                },
            }
        end
    end

    -- Fatshark's ring material draws a full reference circle as two rotated
    -- half arcs, matching Polivox without segment tessellation or extra assets.
    local quad_base = 2 * (MAX_RADIUS + 10)
    local quad = quad_base * unit
    -- The two shader half-arcs overlap horizontally by about a full 10-unit
    -- grid square after the first correction. Move each half outward by another
    -- 1/3 square, for a total of 2/3 square per side, preserving its radius and
    -- arc_top_bottom values. Normal UVs draw the right half before rotation.
    local half_x_shift = (2 * STEP / 3) * unit
    for r = 20, MAX_RADIUS, STEP do
        for half = 0, 1 do
            count = count + 1
            passes[count] = {
                pass_type = "rotated_texture",
                value = "content/ui/materials/effects/forcesword_bar",
                style_id = "gc" .. count,
                style = {
                    visible = false,
                    horizontal_alignment = "center",
                    vertical_alignment = "center",
                    size = { quad, quad },
                    offset = { half == 0 and half_x_shift or -half_x_shift, 0, 0 },
                    pivot = { quad * 0.5, quad * 0.5 },
                    angle = half * math.pi,
                    uvs = { { 0, 0 }, { 1, 1 } },
                    color = { r % 50 == 0 and 120 or 60, 255, 255, 255 },
                    material_values = {
                        amount = 1,
                        glow_on_off = 0,
                        lightning_opacity = 0,
                        arc_top_bottom = { 1, 0 },
                        fill_outline_opacity = { 1, 0 },
                        outline_color = { 0.75, 0.75, 0.75, 1 },
                        SizeThicknessOutline = { 2 * r / quad_base, 0.004, 0 },
                    },
                },
            }
        end
    end

    return UIWidget.create_definition(passes, parent)
end

function mod.advanced_grid.install(scene, widgets)
    local player_unit = mod.advanced_preview.player_unit or 1
    local team_unit = (C.TILE_SIZE or 240) / 240
    for page = 1, #PARENTS do
        local parents = PARENTS[page]
        local unit = page == 1 and player_unit or team_unit
        for i = 1, #parents do
            local parent = parents[i]
            if scene[parent] then
                local name = PREFIX .. page .. "_" .. i
                -- All styles begin hidden. Only selected pages/modes are drawn.
                widgets[name] = definition(unit, parent)
            end
        end
    end
end

-- Visibility is changed only when the editor is refreshed, never per frame.
-- Inactive previews are hidden as a whole, avoiding unnecessary pass updates.
function mod.advanced_grid.refresh(widgets, active_page, modes)
    for page = 1, #PARENTS do
        local selected_mode = modes[page] or 0
        local active = page == active_page and selected_mode ~= 0
        local parents = PARENTS[page]
        for i = 1, #parents do
            local widget = widgets[PREFIX .. page .. "_" .. i]
            if widget then
                widget.visible = active
                if active and widget._ringhud_grid_mode ~= selected_mode then
                    local square = selected_mode % 2 == 1
                    local circles = selected_mode >= 2
                    for id, style in pairs(widget.style) do
                        local kind = string.sub(id, 1, 2)
                        if kind == "gl" then
                            style.visible = square
                        elseif kind == "gc" then
                            style.visible = circles
                        elseif kind == "ga" then
                            style.visible = true
                        end
                    end
                    widget._ringhud_grid_mode = selected_mode
                    widget.dirty = true
                end
            end
        end
    end
end

return mod.advanced_grid
