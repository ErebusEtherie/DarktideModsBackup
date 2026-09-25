---@diagnostic disable: undefined-global

local mod = get_mod("TalentSearch")
local Archetypes = require("scripts/settings/archetype/archetypes")
local TalentLayoutParser = require("scripts/ui/views/talent_builder_view/utilities/talent_layout_parser")

function mod:set_search_text(text)
    self.search_text = string.lower(tostring(text or ""))
end

local function localize_if_key(value)
    if type(value) ~= "string" then
        return nil
    end

    local ok, localized = pcall(Localize, value)
    if ok and type(localized) == "string" and localized ~= "" then
        return localized
    end

    return value
end

local function normalize_for_search(value)
    return string.lower(tostring(value or "")):gsub("[^%w]+", " ")
end

local function search_matches(search, value)
    if type(value) ~= "string" or value == "" then
        return false
    end

    local search_norm = normalize_for_search(search)
    local value_norm = normalize_for_search(value)

    if search_norm == "" or value_norm == "" then
        return false
    end

    if string.find(value_norm, search_norm, 1, true) then
        return true
    end

    local search_tokens = {}
    for token in search_norm:gmatch("%S+") do
        search_tokens[#search_tokens + 1] = token
    end

    if #search_tokens == 0 then
        return false
    end

    local value_tokens = {}
    for token in value_norm:gmatch("%S+") do
        value_tokens[#value_tokens + 1] = token
    end

    local matched_tokens = 0
    for _, search_token in ipairs(search_tokens) do
        for _, value_token in ipairs(value_tokens) do
            if string.find(value_token, search_token, 1, true) == 1 or string.find(value_token, search_token, 1, true) then
                matched_tokens = matched_tokens + 1
                break
            end
        end
    end

    return matched_tokens == #search_tokens
end

local function collect_text_fields(value, path, search, parts, reasons, visited, depth)
    if value == nil or depth > 4 then
        return
    end

    local value_type = type(value)
    if value_type == "string" then
        local localized = localize_if_key(value) or value
        if localized ~= "" then
            parts[#parts + 1] = localized
            if search and search ~= "" and search_matches(search, localized) then
                reasons[#reasons + 1] = path
            end
        end
        return
    end

    if value_type ~= "table" then
        return
    end

    visited = visited or {}
    if visited[value] then
        return
    end
    visited[value] = true

    for key, child in pairs(value) do
        local child_path = path and (path .. "." .. tostring(key)) or tostring(key)
        collect_text_fields(child, child_path, search, parts, reasons, visited, depth + 1)
    end
end

function mod:get_node_search_details(description, search)
    local parts = {}
    local reasons = {}

    collect_text_fields(description, "description", search, parts, reasons, {}, 0)

    if #parts == 0 then
        return nil, nil
    end

    local searchable_text = table.concat(parts, " ")
    local reason = nil

    if #reasons > 0 then
        reason = table.concat(reasons, ", ")
    elseif search and search ~= "" and search_matches(search, searchable_text) then
        reason = "combined searchable text"
    end

    return searchable_text, reason
end

-- Called whenever search text changes
function mod:highlight_matching_nodes(view)
    local _widgets_by_name = view._widgets_by_name
    if not _widgets_by_name then
        mod:echo("No node widget by name data available, cannot highlight nodes.")
        return
    end

    local search = mod.search_text or ""
    local active_layout = view:get_active_layout()
    local archetype_name = active_layout.archetype_name
	local archetype = archetype_name and Archetypes[archetype_name]
    local match = nil

    for node_name in pairs(_widgets_by_name) do
        local widget = _widgets_by_name[node_name]
        if search ~= "" then
            local node = view:_node_by_name(node_name)
            if node and node.talent then
                local talent_name = node.talent
                local talent = type(node.talent) == "table" and node.talent
                if talent or talent_name and talent_name ~= "not_selected" then
                    if not talent and archetype then
                        talent = archetype.talents[talent_name]
                    end
                end
                if talent then
                    local tier = view._node_widget_tiers[node.widget_name]
                    local points_spent = (tier or 0) * node.cost

                    local description = TalentLayoutParser.talent_description(talent, (points_spent or 1), Color.ui_terminal(255, true))

                    if description then
                        local searchable_text, reason = mod:get_node_search_details(description, search)
                        match = searchable_text and search_matches(search, searchable_text)
                    end
                end
            end
        else
            match = nil
        end
        if match and not widget._highlight then
            mod:_apply_highlight_style(widget.style)
        elseif not match and widget._highlight then
            mod:_restore_highlight_style(widget)
        end
        widget._highlight = match
    end
end

function mod:_apply_highlight_style(style)
    if type(style) ~= "table" then
        return
    end

    local highlight_color = mod.highlight_color or {255, 200, 0, 0}
    local function copy_color(color)
        if type(color) ~= "table" then
            return nil
        end

        return {color[1], color[2], color[3], color[4]}
    end

    local function tint_table(widget_style_key, value, widget_cache)
        if type(value) ~= "table" then
            return
        end

        local cached_style = widget_cache[widget_style_key]
        if not cached_style then
            cached_style = {}
            widget_cache[widget_style_key] = cached_style
        end

        if cached_style.color == nil and value.color ~= nil then
            cached_style.color = copy_color(value.color)
        end

        if cached_style.color_1 == nil and value.color_1 ~= nil then
            cached_style.color_1 = copy_color(value.color_1)
        end

        if value.color then
            value.color = {highlight_color[1], highlight_color[2], highlight_color[3], highlight_color[4]}
        elseif value.color_1 then
            value.color_1 = {highlight_color[1], highlight_color[2], highlight_color[3], highlight_color[4]}
        end
    end

    for key, value in pairs(style) do
        local key_name = tostring(key):lower()

        if key_name:find("border", 1, true)
            or key_name:find("frame", 1, true)
            or key_name:find("outline", 1, true)
            or key_name:find("glow", 1, true)
            or key_name:find("selected", 1, true) then
            local widget_cache = style._talentsearch_style_cache
            if not widget_cache then
                widget_cache = {}
                style._talentsearch_style_cache = widget_cache
            end

            tint_table(tostring(key), value, widget_cache)
        end
    end
end

function mod:_restore_highlight_style(widget)
    local style = widget and widget.style
    local cache = style and style._talentsearch_style_cache

    if type(cache) ~= "table" or type(style) ~= "table" then
        return
    end

    local function copy_color(color)
        if type(color) ~= "table" then
            return nil
        end

        return {color[1], color[2], color[3], color[4]}
    end

    for key, original in pairs(cache) do
        local value = style[key]

        if type(value) == "table" and type(original) == "table" then
            if original.color ~= nil then
                value.color = copy_color(original.color)
            end

            if original.color_1 ~= nil then
                value.color_1 = copy_color(original.color_1)
            end
        end
    end
end
