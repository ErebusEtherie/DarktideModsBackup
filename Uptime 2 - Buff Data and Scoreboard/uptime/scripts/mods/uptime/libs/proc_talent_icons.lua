-- File: uptime/scripts/mods/uptime/libs/proc_talent_icons.lua
local mod = get_mod("uptime"); if not mod then return end

local Archetypes = mod:original_require("scripts/settings/archetype/archetypes")

local FRAME_PATH = "content/ui/textures/frames/talents/"
local GRADIENT_PATH = "content/ui/textures/color_ramps/talent_"

local PROC_ICON_SIZE = 49
local PROC_ICON_SIZE_LEGACY = 38
local PROC_ICON_SIZE_AURA = 56

-- Classify the resolved texture, not the talent ID or fallback source.
-- Numbered legacy directories take precedence over aura classification.
local function get_proc_icon_size(icon, node_type)
    if type(icon) == "string" and string.find(icon, "/talents/%a+_%d+/") then
        return PROC_ICON_SIZE_LEGACY
    end

    if node_type == "aura" or (type(icon) == "string" and string.find(icon, "_aura", 1, true)) then
        return PROC_ICON_SIZE_AURA
    end

    return PROC_ICON_SIZE
end
-- Native talent builder node shapes and colour ramps. Use the standard
-- circular passive frame for innate talents without a talent tree node.
local node_styles = {
    default = { "circular_frame", "default" },
    ability = { "hex_frame", "ability" },
    ability_modifier = { "hex_frame", "ability" },
    aura = { "circular_frame", "aura" },
    aura_modifier = { "circular_frame", "aura" },
    keystone = { "circular_frame", "keystone" },
    keystone_modifier = { "circular_frame", "keystone" },
    tactical = { "square_frame", "blitz" },
    tactical_modifier = { "square_frame", "blitz" },
    broker_stimm = { "diamond_frame", "default" },
}

function mod.get_proc_talent_icon_data(archetype, talent_id, definition, node_name, saved_icon, saved_gradient)
    local settings = type(archetype) == "table" and archetype or Archetypes[archetype]
    if not settings and type(talent_id) == "string" then
        settings = Archetypes[string.match(talent_id, "^([^_]+)_")]
    end
    local layout_path = settings and settings.talent_layout_file_path
    local layout = layout_path and mod:original_require(layout_path)
    local nodes = layout and layout.nodes
    local node
    if nodes then
        for i = 1, #nodes do
            local candidate = nodes[i]
            if candidate.talent == talent_id and type(candidate.icon) == "string" and candidate.icon ~= "" then
                node = node or candidate
                if candidate.widget_name == node_name then
                    node = candidate
                    break
                end
            end
        end
    end

    local style = node_styles[node and node.type] or node_styles.default
    local icon = node and node.icon or saved_icon or (definition and definition.icon)
    local gradient = node and (GRADIENT_PATH .. style[2]) or saved_gradient
        or (definition and (definition.gradient or definition.gradient_map)) or (GRADIENT_PATH .. style[2])
    return icon, gradient, FRAME_PATH .. style[1], FRAME_PATH .. style[1] .. "_mask",
        get_proc_icon_size(icon, node and node.type)
end
