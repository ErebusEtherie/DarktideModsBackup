-- Native widgets built only from rect/text/hotspot passes (no extra packages or
-- materials). Dynamic state lives in widget content; change/visibility
-- functions translate it into colours each frame without allocating.
-- Layout follows the 1.8 interface proposal: header, link bar, a navigation
-- rail on the left (Build / Library / Tools), a build card with the step
-- tracker, the content area, and a footer with status and the commit actions.
local UIWidget = require("scripts/managers/ui/ui_widget")
local Workspace = require("scripts/settings/ui/ui_workspace_settings")
local Input = require("scripts/ui/pass_templates/text_input_pass_templates")
local W, H = 1600, 940
-- Content area: below the build card for build views, from the card's top for
-- library and tool views (they have no build card).
local CX, CW = 248, 1328
local BY, LY, BOTTOM = 256, 152, 844
local D = {width = W, height = H, scenegraph_definition = {screen = Workspace.screen,
    panel = {parent = "screen", horizontal_alignment = "center", vertical_alignment = "center", size = {W, H}, position = {0, 0, 40}},
    tree = {parent = "panel", horizontal_alignment = "left", vertical_alignment = "top", size = {880, 540}, position = {CX, BY, 8}},
    pv_tree = {parent = "panel", horizontal_alignment = "left", vertical_alignment = "top", size = {872, 568}, position = {CX, 224, 8}}},
    widget_definitions = {}}
D.content = {x = CX, w = CW, build_y = BY, library_y = LY, bottom = BOTTOM}
-- Tree drawing areas (inside their scenegraph nodes).
D.tree_area = {tree = {w = 840, h = 500, x = 20, y = 20}, pv_tree = {w = 832, h = 528, x = 20, y = 20}}
-- Colours as ARGB tables (design tokens). dim is decorative only; readable
-- labels use muted or brighter. Gold is reserved for the primary action and
-- the active selection.
D.colors = {
    backdrop = {150, 0, 0, 0}, panel = {215, 9, 12, 11}, header = {228, 15, 20, 18}, rail = {222, 12, 16, 14},
    card = {255, 18, 24, 22}, card_hi = {255, 27, 35, 32}, card_hover = {255, 38, 47, 43}, line = {255, 46, 58, 52},
    gold = {255, 226, 188, 110}, gold_hover = {255, 244, 210, 140}, gold_dim = {255, 120, 100, 62},
    text = {255, 226, 228, 214}, muted = {255, 150, 157, 146}, dim = {255, 88, 96, 90}, ink = {255, 14, 16, 14},
    ok = {255, 120, 205, 125}, warn = {255, 236, 178, 72}, error = {255, 226, 92, 80}, info = {255, 120, 170, 210},
    busy = {255, 96, 180, 168}, current = {255, 96, 180, 168}, disabled = {255, 32, 36, 34},
    on_gold = {255, 243, 234, 214}, info_bg = {255, 15, 22, 20}, info_line = {255, 45, 69, 86},
    quote_bg = {255, 20, 19, 14}, run_line = {255, 107, 83, 38}, stop_bg = {255, 42, 26, 23}, stop_line = {255, 107, 58, 50},
    none = {0, 0, 0, 0},
}
local C = D.colors
local FONT, FONT_BODY, FONT_TITLE = "proxima_nova_bold", "proxima_nova_medium", "itc_novarese_bold"
local function paint(target, color) target[1], target[2], target[3], target[4] = color[1], color[2], color[3], color[4] end
D.paint = paint
local function tone(content, fallback) return C[content.tone or ""] or C[fallback] end
local function node(name, x, y, w, h, z)
    D.scenegraph_definition[name] = {parent = "panel", horizontal_alignment = "left", vertical_alignment = "top", size = {w, h}, position = {x, y, z or 4}}
end
local function clone(color) return {color[1], color[2], color[3], color[4]} end
local function text_style(size, color, font, h_align, v_align, offset, box)
    return {font_type = font or FONT_BODY, font_size = size or 18, text_color = clone(color or C.text),
        text_horizontal_alignment = h_align or "left", text_vertical_alignment = v_align or "top", offset = offset or {0, 0, 2}, size = box}
end
-- Stepped corners: rect passes can't round, so a surface of radius r is two
-- overlapping rects (inset r horizontally, inset r vertically) plus a small
-- square in each corner. Degrades to square corners at odd UI scales.
local function surface(passes, x, y, w, h, r, color, z, change_function, visibility_function)
    local function add(ox, oy, sw, sh)
        passes[#passes + 1] = {pass_type = "rect", style = {color = clone(color), size = {sw, sh}, offset = {x + ox, y + oy, z or 0}},
            change_function = change_function, visibility_function = visibility_function}
    end
    if not r or r <= 0 then add(0, 0, w, h); return passes end
    add(r, 0, w - 2 * r, h)
    add(0, r, w, h - 2 * r)
    local c = r - 1
    if c > 0 then add(1, 1, c, c); add(w - 1 - c, 1, c, c); add(1, h - 1 - c, c, c); add(w - 1 - c, h - 1 - c, c, c) end
    return passes
end
-- Filled surface with a 1 px outline (outer surface in the line colour).
local function outlined(passes, x, y, w, h, r, fill, outline, z, visibility_function)
    surface(passes, x, y, w, h, r, outline, z, nil, visibility_function)
    surface(passes, x + 1, y + 1, w - 2, h - 2, math.max(0, r - 1), fill, (z or 0) + 0.5, nil, visibility_function)
    return passes
end
D.surface, D.outlined = surface, outlined

function D.rect(name, x, y, w, h, color, z, radius)
    node(name, x, y, w, h, z or 2)
    D.widget_definitions[name] = UIWidget.create_definition(surface({}, 0, 0, w, h, radius, color), name)
end
function D.card(name, x, y, w, h, fill, outline, radius, z)
    node(name, x, y, w, h, z or 2)
    local passes = outline and outlined({}, 0, 0, w, h, radius or 4, fill, outline) or surface({}, 0, 0, w, h, radius or 4, fill)
    D.widget_definitions[name] = UIWidget.create_definition(passes, name)
end
-- color is a D.colors key; content.tone overrides it at runtime.
function D.label(name, x, y, w, h, text, size, color, opts)
    opts, color = opts or {}, color or "text"
    node(name, x, y, w, h, opts.z)
    D.widget_definitions[name] = UIWidget.create_definition({{pass_type = "text", value = text or "", value_id = "text", style_id = "text",
        style = text_style(size, C[color], opts.font, opts.align, opts.valign),
        change_function = function(content, style) paint(style.text_color, tone(content, color)) end}}, name)
end
-- Small caps section heading.
local function heading(name, x, y, w, h, text, opts)
    opts = opts or {}
    D.label(name, x, y, w, h, text, opts.size or 12, opts.color or "muted", {font = FONT, valign = "center", align = opts.align})
end
-- variant: primary | secondary | outline | toggle | segment | rail | row.
-- content.active marks the selected item; hotspot.disabled greys it out.
local function button_colors(variant, content)
    local hot = content.hotspot or {}
    if hot.disabled then
        if variant == "row" then return C.card, C.muted end
        if variant == "segment" or variant == "rail" then return C.none, C.dim end
        if variant == "outline" then return C.card, C.dim end
        return C.disabled, C.dim
    end
    if variant == "primary" then return hot.is_hover and C.gold_hover or C.gold, C.ink end
    if variant == "rail" then
        if content.active then return C.card_hi, C.gold end
        return hot.is_hover and C.card or C.none, hot.is_hover and C.text or C.muted
    end
    if variant == "segment" then
        if content.active then return C.gold_dim, C.on_gold end
        return hot.is_hover and C.card_hover or C.none, hot.is_hover and C.text or C.muted
    end
    if variant == "toggle" then
        if content.active then return C.gold_dim, C.on_gold end
        return hot.is_hover and C.card_hover or C.card_hi, hot.is_hover and C.text or C.muted
    end
    if variant == "outline" then return hot.is_hover and C.card_hover or C.card, hot.is_hover and C.text or C.muted end
    if variant == "row" then return hot.is_hover and C.card_hover or C.card, C.text end
    if variant == "stop" then return hot.is_hover and C.stop_line or C.stop_bg, C.error end
    return hot.is_hover and C.card_hover or C.card_hi, hot.is_hover and C.gold_hover or C.gold
end
D.button_colors = button_colors
local RADIUS = {primary = 3, secondary = 3, outline = 3, toggle = 3, segment = 3, stop = 3, row = 3, rail = 0}
function D.button(name, x, y, w, h, text, variant, size, opts)
    variant, opts = variant or "secondary", opts or {}
    node(name, x, y, w, h, opts.z)
    local passes = {{pass_type = "hotspot", content_id = "hotspot"}}
    local fill = function(content, style) paint(style.color, (button_colors(content.variant or variant, content))) end
    if variant == "outline" then
        surface(passes, 0, 0, w, h, 3, C.line, 0)
        surface(passes, 1, 1, w - 2, h - 2, 2, C.rail, 0.5, fill)
    else
        surface(passes, 0, 0, w, h, RADIUS[variant] or 3, C.card_hi, 0, fill)
    end
    local align = (variant == "rail" or opts.align == "left") and "left" or "center"
    passes[#passes + 1] = {pass_type = "text", value = text, value_id = "text", style_id = "text",
        style = text_style(size or 16, C.gold, FONT, align, "center", {align == "left" and (opts.inset or 20) or 0, 0, 2}, {w - (opts.hint and 44 or 0), h}),
        change_function = function(content, style) paint(style.text_color, select(2, button_colors(content.variant or variant, content))) end}
    if variant == "rail" then
        passes[#passes + 1] = {pass_type = "rect", style = {color = clone(C.gold), size = {3, h}, offset = {0, 0, 2}},
            visibility_function = function(content) return content.active == true end}
        -- Count / warning badge on the right.
        passes[#passes + 1] = {pass_type = "rect", style_id = "badge_bg", style = {color = clone(C.card_hi), size = {28, 18}, offset = {w - 42, (h - 18) / 2, 2}},
            change_function = function(content, style)
                paint(style.color, content.badge_tone == "warn" and C.warn or (content.active and C.line or C.card_hi))
            end,
            visibility_function = function(content) return content.badge ~= nil and content.badge ~= "" end}
        passes[#passes + 1] = {pass_type = "text", value = "", value_id = "badge", style_id = "badge",
            style = text_style(11, C.muted, FONT, "center", "center", {w - 42, (h - 18) / 2, 3}, {28, 18}),
            change_function = function(content, style)
                paint(style.text_color, content.badge_tone == "warn" and C.ink or (content.active and C.text or C.muted))
            end,
            visibility_function = function(content) return content.badge ~= nil and content.badge ~= "" end}
        passes[#passes + 1] = {pass_type = "text", value = "", value_id = "hint", style = text_style(11, C.dim, FONT, "right", "center", {0, 0, 3}, {w - 14, h}),
            visibility_function = function(content) return content.hint ~= nil and content.hint ~= "" end}
    elseif opts.caret then
        for row = 0, 4 do
            passes[#passes + 1] = {pass_type = "rect", style = {color = clone(C.muted), size = {9 - 2 * row, 1}, offset = {w - 22 + row, h / 2 - 2 + row, 3}},
                change_function = function(content, style) paint(style.color, select(2, button_colors(content.variant or variant, content))) end}
        end
        if variant == "secondary" or variant == "toggle" then
            passes[#passes + 1] = {pass_type = "rect", style_id = "edge", style = {color = clone(C.line), size = {w - 6, 1}, offset = {3, h - 1, 3}},
                visibility_function = function(content) return not (content.hotspot and content.hotspot.disabled) end}
        end
    elseif opts.hint then
        passes[#passes + 1] = {pass_type = "rect", style = {color = clone(C.line), size = {34, 18}, offset = {w - 44, (h - 18) / 2, 2}}}
        passes[#passes + 1] = {pass_type = "rect", style = {color = clone(C.card_hi), size = {32, 16}, offset = {w - 43, (h - 16) / 2, 2.5}}}
        passes[#passes + 1] = {pass_type = "text", value = opts.hint, value_id = "key_hint", style = text_style(10, C.dim, FONT, "center", "center", {w - 44, 0, 3}, {34, h})}
    elseif variant == "secondary" or variant == "toggle" then
        passes[#passes + 1] = {pass_type = "rect", style_id = "edge", style = {color = clone(C.line), size = {w - 6, 1}, offset = {3, h - 1, 3}},
            visibility_function = function(content) return not (content.hotspot and content.hotspot.disabled) end}
    end
    D.widget_definitions[name] = UIWidget.create_definition(passes, name)
end
-- Small coloured pill: content.badge text on a content.tone background.
local function chip_passes(x, y, w, h, size)
    local passes = {}
    surface(passes, x, y, w, h, 2, C.dim, 1, function(content, style) paint(style.color, tone(content, "dim")) end,
        function(content) return content.badge ~= nil and content.badge ~= "" end)
    passes[#passes + 1] = {pass_type = "text", value = "", value_id = "badge", style_id = "badge",
        style = text_style(size or 11, C.ink, FONT, "center", "center", {x, y, 2}, {w, h}),
        visibility_function = function(content) return content.badge ~= nil and content.badge ~= "" end}
    return passes
end
function D.chip(name, x, y, w, h, text, tone_name, size)
    node(name, x, y, w, h)
    D.widget_definitions[name] = UIWidget.create_definition(chip_passes(0, 0, w, h, size), name, {badge = text, tone = tone_name})
end
-- Readiness row: status chip, title, two-line detail.
function D.check_row(name, x, y, w, h)
    node(name, x, y, w, h)
    local passes = surface({}, 0, 0, w, h, 3, C.card)
    for _, p in ipairs(chip_passes(16, (h - 24) / 2, 104, 24, 11)) do passes[#passes + 1] = p end
    passes[#passes + 1] = {pass_type = "text", value = "", value_id = "title", style_id = "title", style = text_style(16, C.text, FONT, "left", "center", {134, 0, 2}, {112, h})}
    passes[#passes + 1] = {pass_type = "text", value = "", value_id = "detail", style_id = "detail", style = text_style(15, C.muted, FONT_BODY, "left", "center", {260, 0, 2}, {w - 276, h})}
    D.widget_definitions[name] = UIWidget.create_definition(passes, name)
end
-- Clickable list row with named text columns: cols = {{value_id, x, w, size, color, font, align}}.
local function list_row(name, x, y, w, h, cols, extra)
    node(name, x, y, w, h)
    local passes = {{pass_type = "hotspot", content_id = "hotspot"}}
    surface(passes, 0, 0, w, h, 3, C.card, 0, function(content, style) paint(style.color, (button_colors("row", content))) end)
    for _, p in ipairs(extra or {}) do passes[#passes + 1] = p end
    for _, col in ipairs(cols) do
        local id, cx, cw, size, color, font, align = col[1], col[2], col[3], col[4], col[5], col[6], col[7]
        passes[#passes + 1] = {pass_type = "text", value = "", value_id = id, style_id = id,
            style = text_style(size or 15, C[color or "text"], font or FONT_BODY, align or "left", "center", {cx, 0, 2}, {cw, h}),
            change_function = col.toned and function(content, style) paint(style.text_color, tone(content, color or "muted")) end
                or col.dims and function(content, style) paint(style.text_color, content.hotspot.disabled and C.muted or C[color or "text"]) end or nil}
    end
    D.widget_definitions[name] = UIWidget.create_definition(passes, name)
end
local function checkbox_passes(x, y)
    return {
        {pass_type = "rect", style = {color = clone(C.dim), size = {20, 20}, offset = {x, y, 1}},
            change_function = function(content, style) paint(style.color, content.selected and C.gold or (content.hotspot and content.hotspot.disabled and C.disabled or C.dim)) end},
        {pass_type = "rect", style = {color = clone(C.card), size = {18, 18}, offset = {x + 1, y + 1, 1.5}},
            visibility_function = function(content) return not content.selected end},
        {pass_type = "rect", style = {color = clone(C.ink), size = {10, 10}, offset = {x + 5, y + 5, 2}},
            visibility_function = function(content) return content.selected == true end},
    }
end

-- Shell -------------------------------------------------------------------------
D.widget_definitions.backdrop = UIWidget.create_definition({{pass_type = "rect", style = {color = clone(C.backdrop)}}}, "screen")
do
    -- The background is slightly see-through, so its regions never overlap
    -- (overlapping translucent rects would show darker seams).
    local p = {}
    local function rect(x, y, w, h, color, z) p[#p + 1] = {pass_type = "rect", style = {color = clone(color), size = {w, h}, offset = {x, y, z}}} end
    -- 1 px outline with cut corners
    rect(3, 0, W - 6, 1, C.line, 2); rect(3, H - 1, W - 6, 1, C.line, 2)
    rect(0, 3, 1, H - 6, C.line, 2); rect(W - 1, 3, 1, H - 6, C.line, 2)
    rect(1, 1, 2, 2, C.line, 2); rect(W - 3, 1, 2, 2, C.line, 2); rect(1, H - 3, 2, 2, C.line, 2); rect(W - 3, H - 3, 2, 2, C.line, 2)
    rect(6, 0, W - 12, 2, C.gold, 3)
    -- Header, link bar, rail + content, footer
    rect(3, 1, W - 6, 2, C.header, 1); rect(1, 3, W - 2, 61, C.header, 1)
    rect(1, 64, W - 2, 1, C.line, 2)
    rect(1, 65, W - 2, 71, C.panel, 1)
    rect(1, 136, 222, 1, C.line, 2)
    rect(1, 137, 222, 723, C.rail, 1)
    rect(223, 136, 1, 724, C.line, 2)
    rect(224, 136, W - 225, 724, C.panel, 1)
    rect(1, 860, W - 2, 1, C.line, 2)
    rect(1, 861, W - 2, 76, C.header, 1); rect(3, H - 3, W - 6, 2, C.header, 1)
    D.widget_definitions.panel = UIWidget.create_definition(p, "panel")
end
-- Header
D.label("title", 24, 2, 250, 62, "LANTERN LOADOUT", 24, "gold", {font = FONT_TITLE, valign = "center"})
D.rect("title_divider", 282, 23, 1, 20, C.line, 3)
D.label("subtitle", 298, 2, 360, 62, "Gameslantern build importer", 14, "muted", {valign = "center"})
D.label("context", 760, 2, 690, 62, "", 13, "muted", {align = "right", valign = "center", font = FONT})
D.button("close", 1466, 15, 110, 36, "Close", "secondary", 15, {hint = "ESC"})
-- Link bar
node("url", 24, 76, 1216, 44)
-- No max_length: the native field then draws a "98/4096" counter over the text.
D.widget_definitions.url = UIWidget.create_definition(table.clone(Input.simple_input_field), "url", {input_text = "",
    placeholder_text = "Paste a darktide.gameslantern.com build link or a saved page's path (Ctrl+V), then press Enter"}, nil,
    {display_text = {font_size = 17}, active_placeholder = {font_size = 17}})
D.button("paste", 1250, 76, 116, 44, "Paste", "secondary", 16)
D.button("import", 1376, 76, 200, 44, "Import link", "primary", 17)
D.label("hint", 26, 121, 1548, 15, "", 13, "muted")
-- Navigation rail: three groups; LB/RB walk them in this order.
D.tabs = {"overview", "equipment", "talents", "crafting", "notes", "browse", "favourites", "mybuilds", "history", "loadouts", "mastery"}
D.tab_labels = {overview = "Overview", equipment = "Equipment", talents = "Talents", crafting = "Crafting", notes = "Notes",
    browse = "Browse", favourites = "Favourites", mybuilds = "My Builds", history = "History", loadouts = "Loadouts", mastery = "Mastery"}
D.tab_groups = {{"BUILD", {"overview", "equipment", "talents", "crafting", "notes"}}, {"LIBRARY", {"browse", "favourites", "mybuilds", "history", "loadouts"}},
    {"TOOLS", {"mastery"}}}
-- Views without the build card (they use its space for their own toolbar).
D.library_tabs = {browse = true, favourites = true, mybuilds = true, history = true, loadouts = true, mastery = true}
do
    local y = 136 + 14
    for gi, group in ipairs(D.tab_groups) do
        if gi > 1 then y = y + 22 end
        heading("nav_" .. group[1]:lower(), 20, y, 184, 19, group[1], {size = 11, color = "dim"})
        y = y + 23
        for _, tab in ipairs(group[2]) do
            D.button(tab .. "_tab", 1, y, 222, 38, D.tab_labels[tab], "rail", 15)
            y = y + 38
        end
    end
end
D.button("restore", 16, 808, 192, 36, "Restore snapshot...", "outline", 14)
-- Build card: identity and the step tracker.
D.card("build_bg", CX, 152, CW, 84, C.card, C.line, 4)
D.label("build_name", 270, 160, 450, 38, "No build loaded", 24, "text", {font = FONT_TITLE, valign = "center"})
D.chip("outdated", 270, 204, 96, 20, "", "warn", 11)
D.chip("build_updated", 270, 204, 140, 20, "", "info", 11)
D.label("build_meta", 270, 200, 450, 28, "", 14, "muted", {valign = "center"})
D.steps = {"Import", "Review", "Approve", "Apply"}
D.step_w = {96, 100, 156, 116}
do
    local x = 1268 - (D.step_w[1] + D.step_w[2] + D.step_w[3] + D.step_w[4] + 3 * 20)
    for i, label in ipairs(D.steps) do
        local name, w = "step_" .. i, D.step_w[i]
        node(name, x, 179, w + (i < 4 and 20 or 0), 30)
        local passes = {}
        -- Current step: raised pill with a gold-dim outline.
        outlined(passes, 0, 0, w, 30, 3, C.card_hi, C.gold_dim, 0, function(content) return content.state == "current" end)
        passes[#passes + 1] = {pass_type = "rect", style_id = "box_line", style = {color = clone(C.line), size = {22, 22}, offset = {4, 4, 1}},
            visibility_function = function(content) return content.state == "todo" end}
        passes[#passes + 1] = {pass_type = "rect", style_id = "box", style = {color = clone(C.dim), size = {22, 22}, offset = {4, 4, 1.5}},
            change_function = function(content, style)
                local s = content.state
                if s == "todo" then style.size[1], style.size[2], style.offset[1], style.offset[2] = 20, 20, 5, 5 else style.size[1], style.size[2], style.offset[1], style.offset[2] = 22, 22, 4, 4 end
                paint(style.color, s == "done" and C.ok or s == "current" and C.gold or s == "blocked" and C.warn or C.card_hi)
            end}
        passes[#passes + 1] = {pass_type = "text", value = tostring(i), value_id = "number", style_id = "number", style = text_style(12, C.ink, FONT, "center", "center", {4, 4, 2}, {22, 22}),
            change_function = function(content, style) paint(style.text_color, content.state == "todo" and C.dim or C.ink) end}
        passes[#passes + 1] = {pass_type = "text", value = label, value_id = "text", style_id = "text", style = text_style(14, C.dim, FONT, "left", "center", {34, 0, 2}, {w - 38, 30}),
            change_function = function(content, style)
                local s = content.state
                paint(style.text_color, s == "done" and C.ok or s == "current" and C.gold or s == "blocked" and C.warn or C.dim)
            end}
        if i < 4 then passes[#passes + 1] = {pass_type = "rect", style = {color = clone(C.line), size = {14, 1}, offset = {w + 3, 15, 1}}} end
        D.widget_definitions[name] = UIWidget.create_definition(passes, name)
        x = x + w + 20
    end
end
D.button("favorite", 1290, 176, 96, 36, "Favourite", "outline", 14)
D.button("source", 1394, 176, 170, 36, "View on Gameslantern", "outline", 14)

-- Overview: readiness on the left, the consequences of Apply on the right.
heading("ov_head", CX, BY, 300, 28, "READINESS")
D.label("ov_summary", CX + 300, BY, 484, 28, "", 14, "muted", {align = "right", valign = "center", font = FONT})
D.overview_rows = 9
for i = 1, D.overview_rows do D.check_row("check_" .. i, CX, BY + 34 + (i - 1) * 62, 784, 56) end
local RX, RW = CX + 784 + 32, CW - 784 - 32
heading("mode_header", RX, BY, RW, 20, "APPLY MODE")
D.card("mode_track", RX, BY + 24, RW, 46, C.card, nil, 4)
D.button("mode_talents", RX + 4, BY + 28, 166, 38, "Talents + weapons", "segment", 14)
D.button("mode_equipment", RX + 174, BY + 28, 166, 38, "Weapons only", "segment", 14)
D.button("mode_talents_only", RX + 344, BY + 28, RW - 348, 38, "Talents only", "segment", 14)
D.button("new_loadout", RX, BY + 82, RW, 36, "New loadout (keep the selected one)", "secondary", 15)
D.card("apply_bg", RX, BY + 132, RW, 200, C.card, C.line, 4)
heading("apply_header", RX + 18, BY + 144, RW - 36, 20, "WHAT APPLY WILL DO")
D.label("apply_text", RX + 18, BY + 170, RW - 36, 156, "", 15, "text")
-- Auto Max Mastery (bundled): shown when weapon mastery blocks part of the build.
D.card("mastery_bg", RX, BY + 344, RW, 156, C.info_bg, C.info_line, 4)
D.chip("mastery_chip", RX + 18, BY + 358, 80, 20, "MASTERY", "info", 11)
D.label("mastery_title", RX + 108, BY + 356, RW - 126, 24, "Weapon mastery locks part of this build", 15, "text", {font = FONT, valign = "center"})
D.label("mastery_text", RX + 18, BY + 386, RW - 36, 56, "", 14, "muted")
D.button("max_mastery", RX + 18, BY + 448, RW - 36, 40, "Max mastery", "secondary", 15)
D.button("match_overview", RX, BOTTOM - 70, RW, 46, "Match perks & blessings", "secondary", 16)
D.label("match_caption", RX, BOTTOM - 20, RW / 2, 20, "", 13, "muted", {valign = "center"})
D.label("match_cost", RX + RW / 2, BOTTOM - 20, RW / 2, 20, "", 13, "gold", {align = "right", valign = "center"})

-- Equipment: piece switcher, owned-weapon picker, one aligned comparison table.
D.equipment_tabs = {{"weapon_melee", "Melee"}, {"weapon_ranged", "Ranged"}, {"curio_1", "Curio 1"}, {"curio_2", "Curio 2"}, {"curio_3", "Curio 3"}}
D.card("piece_track", CX, BY, 418, 40, C.card, nil, 4)
for i, tab in ipairs(D.equipment_tabs) do D.button(tab[1], CX + 3 + (i - 1) * 83, BY + 3, 80, 34, tab[2], "segment", 14) end
D.button("previous_weapon", 724, BY, 40, 40, "<", "secondary", 18)
D.card("candidate_bg", 768, BY, 360, 40, C.card, nil, 3)
D.label("candidate", 768, BY, 360, 40, "", 14, "text", {align = "center", valign = "center", font = FONT})
D.button("next_weapon", 1132, BY, 40, 40, ">", "secondary", 18)
D.button("keep_weapon", 1184, BY, 150, 40, "Keep current", "toggle", 14)
D.button("match_equipment", 1346, BY, 230, 40, "Match perks & blessings", "secondary", 15)
D.columns = {"current", "selected", "requested"}
D.column_x = {current = CX + 180, selected = CX + 180 + 386, requested = CX + 180 + 772}
D.column_w = {current = 374, selected = 374, requested = 374}
D.stat_rows, D.prop_rows = 5, 4
D.stat_y = function(i) return BY + 162 + (i - 1) * 36 end
D.prop_y = function(i) return BY + 368 + (i - 1) * 40 end
-- Header strip coloured by content.tone with the column title.
local function column_head(name, x, y, w, h)
    node(name, x, y, w, h)
    local passes = surface({}, 0, 0, w, h, 3, C.card_hi, 0, function(content, style) paint(style.color, tone(content, "card_hi")) end)
    passes[#passes + 1] = {pass_type = "text", value = "", value_id = "text", style = text_style(12, C.ink, FONT, "left", "center", {12, 0, 2}, {w - 24, h})}
    D.widget_definitions[name] = UIWidget.create_definition(passes, name)
end
-- Stat cell: bar (content.fill 0-1), build marker (content.target), value, difference (content.delta, content.tone).
local function stat_cell(name, x, y, w, h)
    node(name, x, y, w, h)
    local track_w = w - 110
    D.widget_definitions[name] = UIWidget.create_definition({
        {pass_type = "rect", style = {color = clone(C.card_hi), size = {track_w, 8}, offset = {0, (h - 8) / 2, 1}}},
        {pass_type = "rect", style_id = "fill", style = {color = clone(C.gold_dim), size = {0, 8}, offset = {0, (h - 8) / 2, 2}},
            change_function = function(content, style)
                style.size[1] = math.max(0, math.min(1, content.fill or 0)) * track_w
                paint(style.color, tone(content, "gold_dim"))
            end},
        {pass_type = "rect", style_id = "marker", style = {color = clone(C.text), size = {3, 18}, offset = {0, (h - 18) / 2, 3}},
            change_function = function(content, style) style.offset[1] = math.max(0, math.min(1, content.target or 0)) * track_w - 1 end,
            visibility_function = function(content) return content.target ~= nil end},
        {pass_type = "text", value = "", value_id = "value", style = text_style(14, C.text, FONT, "right", "center", {track_w + 4, 0, 2}, {48, h})},
        {pass_type = "text", value = "", value_id = "delta", style_id = "delta", style = text_style(14, C.muted, FONT, "right", "center", {track_w + 56, 0, 2}, {52, h}),
            change_function = function(content, style) paint(style.text_color, tone(content, "muted")) end},
    }, name)
end
-- Perk/blessing cell: property text and a status badge. Requested cells are
-- also tier pickers (hotspot enabled when crafting can be planned).
local function prop_cell(name, x, y, w, h)
    node(name, x, y, w, h)
    local passes = {{pass_type = "hotspot", content_id = "hotspot"}}
    surface(passes, 0, 0, w, h, 3, C.card, 0, function(content, style)
        local hot = content.hotspot or {}
        paint(style.color, (hot.is_hover and not hot.disabled) and C.card_hover or C.card)
    end)
    passes[#passes + 1] = {pass_type = "text", value = "", value_id = "text", style_id = "text", style = text_style(14, C.text, FONT_BODY, "left", "center", {12, 0, 2}, {w - 124, h}),
        change_function = function(content, style) paint(style.text_color, C[content.text_tone or ""] or C.text) end}
    for _, pass in ipairs(chip_passes(w - 104, (h - 22) / 2, 98, 22, 10)) do passes[#passes + 1] = pass end
    D.widget_definitions[name] = UIWidget.create_definition(passes, name)
end
D.label("cmp_label_head", CX, BY + 56, 168, 30, "", 11, "dim", {valign = "center", font = FONT})
heading("cmp_label_stats", CX, BY + 140, 168, 18, "STATS  VS BUILD", {size = 11, color = "dim"})
heading("cmp_label_props", CX, BY + 344, 168, 18, "PERKS & BLESSINGS", {size = 11, color = "dim"})
for i = 1, D.stat_rows do D.label("cmp_label_stat_" .. i, CX, D.stat_y(i), 168, 32, "", 15, "muted", {valign = "center"}) end
for i = 1, D.prop_rows do D.label("cmp_label_prop_" .. i, CX, D.prop_y(i), 168, 36, "", 15, "muted", {valign = "center"}) end
for _, col in ipairs(D.columns) do
    local x, w = D.column_x[col], D.column_w[col]
    column_head("cmp_head_" .. col, x, BY + 56, w, 30)
    D.label("cmp_name_" .. col, x + 12, BY + 92, w - 24, 22, "", 16, "text", {font = FONT, valign = "center"})
    D.label("cmp_info_" .. col, x + 12, BY + 116, w - 24, 18, "", 13, "muted", {valign = "center"})
    for i = 1, D.stat_rows do stat_cell("cmp_" .. col .. "_stat_" .. i, x + 12, D.stat_y(i), w - 24, 32) end
    for i = 1, D.prop_rows do
        -- Requested cells keep their old tier_N names: they are the tier pickers.
        prop_cell(col == "requested" and ("tier_" .. i) or ("cmp_" .. col .. "_prop_" .. i), x, D.prop_y(i), w, 36)
    end
end
D.label("cmp_summary", CX, BY + 534, CW, 24, "", 15, "text", {valign = "center", font = FONT})
-- Tier picker over a "Build wants" perk/blessing row: Any, I, II, III, IV.
D.tier_pick = {"Any", "I", "II", "III", "IV"}
for i, label in ipairs(D.tier_pick) do
    local x, w = D.column_x.requested, D.column_w.requested
    D.button("tierpick_" .. i, x + 2 + (i - 1) * (w - 4) / 5, D.prop_y(1), (w - 4) / 5 - 4, 36, label, "toggle", 14, {z = 12})
end

-- Talents: the tree to scale on the left, state and hovered node on the right.
D.card("tree_bg", CX, BY, 880, 540, C.card, nil, 4, 3)
D.chip("legend_selected", CX + 16, BOTTOM - 26, 16, 12, " ", "gold")
D.label("legend_selected_text", CX + 38, BOTTOM - 32, 170, 24, "Will be selected", 13, "muted", {valign = "center"})
D.chip("legend_removed", CX + 200, BOTTOM - 26, 16, 12, " ", "current")
D.label("legend_removed_text", CX + 222, BOTTOM - 32, 230, 24, "Selected now, will be removed", 13, "muted", {valign = "center"})
D.chip("legend_idle", CX + 460, BOTTOM - 26, 16, 12, " ", "dim")
D.label("legend_idle_text", CX + 482, BOTTOM - 32, 140, 24, "Not selected", 13, "muted", {valign = "center"})
D.label("legend_flow", CX + 560, BOTTOM - 32, 320, 24, "Scroll to zoom, drag to move", 13, "dim", {align = "right", valign = "center"})
local TX, TW = CX + 904, CW - 904
D.chip("tree_status", TX, BY, TW, 44, "", "dim", 13)
D.label("tree_hover", TX, BY + 56, TW, 100, "", 16, "text")
D.label("tree_text", TX, BY + 164, TW, 376, "", 15, "muted")

-- Crafting: balances and quote total, itemised operations, approval state.
D.crafting_tiles = 3
for i = 1, D.crafting_tiles do
    local x = CX + (i - 1) * 230
    D.card("wallet_tile_" .. i, x, BY, 220, 64, C.card, nil, 4)
    heading("wallet_name_" .. i, x + 14, BY + 8, 192, 18, "", {size = 11, color = "dim"})
    D.label("wallet_value_" .. i, x + 14, BY + 28, 192, 28, "", 20, "text", {font = FONT, valign = "center"})
end
D.card("quote_bg", CX + 690, BY, CW - 690, 64, C.quote_bg, C.gold_dim, 4)
heading("quote_head", CX + 706, BY + 8, CW - 722, 18, "QUOTE TOTAL", {size = 11, color = "dim"})
D.label("cost_total", CX + 706, BY + 28, CW - 722, 28, "", 19, "gold", {font = FONT, valign = "center"})
heading("ops_head", CX, BY + 76, 760, 24, "OPERATIONS")
D.button("match_crafting", CX + CW - 260, BY + 72, 260, 32, "Match perks & blessings", "secondary", 14)
D.operation_rows = 6
for i = 1, D.operation_rows do
    local name = "operation_" .. i
    local cols_w = CW - 58 - 200 - 280 - 3 * 16 - 18
    node(name, CX, BY + 112 + (i - 1) * 62, CW, 58)
    local passes = {{pass_type = "hotspot", content_id = "hotspot"}}
    surface(passes, 0, 0, CW, 58, 3, C.card, 0, function(content, style) paint(style.color, (button_colors("row", content))) end)
    passes[#passes + 1] = {pass_type = "rect", style = {color = clone(C.dim), size = {20, 20}, offset = {18, 19, 1}},
        change_function = function(content, style) paint(style.color, content.checked and C.gold or (content.locked and C.card_hi or C.dim)) end}
    passes[#passes + 1] = {pass_type = "rect", style = {color = clone(C.card), size = {18, 18}, offset = {19, 20, 1.5}},
        visibility_function = function(content) return not content.checked end}
    passes[#passes + 1] = {pass_type = "rect", style = {color = clone(C.ink), size = {10, 10}, offset = {23, 24, 2}},
        visibility_function = function(content) return content.checked == true end}
    passes[#passes + 1] = {pass_type = "text", value = "", value_id = "text", style = text_style(16, C.text, FONT, "left", "top", {58, 9, 2}, {cols_w, 22})}
    passes[#passes + 1] = {pass_type = "text", value = "", value_id = "detail", style = text_style(13, C.muted, FONT_BODY, "left", "top", {58, 32, 2}, {cols_w, 18})}
    passes[#passes + 1] = {pass_type = "text", value = "", value_id = "target", style = text_style(14, C.muted, FONT_BODY, "left", "center", {58 + cols_w + 16, 0, 2}, {200, 58})}
    passes[#passes + 1] = {pass_type = "text", value = "", value_id = "cost", style_id = "cost", style = text_style(16, C.gold, FONT, "right", "center", {CW - 298, 0, 2}, {280, 58}),
        change_function = function(content, style) paint(style.text_color, tone(content, "gold")) end}
    D.widget_definitions[name] = UIWidget.create_definition(passes, name)
end
D.label("body", CX, BY + 112, CW, 360, "", 16, "text")
D.card("craft_note_bg", CX, BOTTOM - 96, CW, 52, C.card, C.line, 4)
D.chip("craft_note_chip", CX + 16, BOTTOM - 81, 120, 22, "", "warn", 10)
D.label("craft_note", CX + 150, BOTTOM - 96, CW - 166, 52, "", 14, "muted", {valign = "center"})

-- Notes
D.label("notes", CX, BY, CW, 536, "", 16, "text")
D.button("copy_report", CX, BOTTOM - 36, 300, 36, "Copy report (for bug reports)", "secondary", 14)

-- History: recently imported builds; a click imports one again.
D.button("clear_history", CX, LY, 200, 40, "Clear history", "secondary", 14)
D.button("check_updates", CX + 212, LY, 320, 40, "Check applied builds for updates", "secondary", 14)
D.history_rows = 10
for i = 1, D.history_rows do
    list_row("history_" .. i, CX, LY + 52 + (i - 1) * 58, CW, 52,
        {{"text", 18, 820, 16, "text", FONT}, {"detail", 850, CW - 868, 14, "muted", FONT_BODY, "right"}})
end
D.label("history_empty", CX, LY + 52, CW, 60, "", 17, "muted")

-- Mastery: weapon families with a tick box; Auto Max Mastery maxes the ticked ones.
D.label("mq_intro", CX, LY, 830, 40, "", 15, "muted", {valign = "center"})
D.button("mq_all", 1090, LY, 200, 40, "Select all not maxed", "secondary", 14)
D.button("mq_none", 1298, LY, 90, 40, "Clear", "secondary", 14)
D.button("mq_refresh", 1396, LY, 180, 40, "Refresh mastery", "secondary", 14)
D.button("mq_resume", 1090, LY, 200, 40, "Resume unfinished run", "primary", 14)
D.button("mq_forget", 1298, LY, 90, 40, "Forget", "secondary", 14)
D.card("mq_card", CX, LY + 50, CW, 60, C.card, C.line, 4)
D.label("mq_summary", CX + 18, LY + 50, CW - 440, 60, "", 15, "text", {valign = "center"})
D.button("mq_preview", CX + CW - 410, LY + 60, 190, 40, "Preview costs", "secondary", 14)
D.button("mq_start", CX + CW - 212, LY + 60, 194, 40, "Max mastery", "primary", 15)
do
    local cols = {{"mq_col_family", 54, "FAMILY"}, {"mq_col_type", 426, "TYPE"}, {"mq_col_level", 520, "MASTERY"}, {"mq_col_detail", 734, "XP LEFT, ESTIMATE AND STATE"}}
    for _, c in ipairs(cols) do heading(c[1], CX + c[2], LY + 118, 300, 18, c[3], {size = 11, color = "dim"}) end
end
D.mastery_rows = 11
for i = 1, D.mastery_rows do
    list_row("mq_row_" .. i, CX, LY + 140 + (i - 1) * 43, CW, 40,
        {{"text", 54, 358, 15, "text", FONT, dims = true}, {"kind", 426, 80, 14, "muted"}, {"level", 520, 200, 14, "muted", FONT},
            {"detail", 734, CW - 750, 14, "muted", FONT_BODY, toned = true}}, checkbox_passes(16, 10))
end
D.label("mq_empty", CX, LY + 140, CW, 60, "", 17, "muted")

-- Browse (and Favourites): Gameslantern's build list, one page at a time.
D.button("br_prev_class", CX, LY, 36, 40, "<", "secondary", 18)
D.card("br_class_bg", CX + 40, LY, 120, 40, C.card, nil, 3)
D.label("br_class", CX + 40, LY, 120, 40, "", 16, "text", {align = "center", valign = "center", font = FONT})
D.button("br_next_class", CX + 164, LY, 36, 40, ">", "secondary", 18)
D.browse_sorts = {{"br_sort_relevant", "relevant", "Most relevant", 130}, {"br_sort_likes", "likes", "Most liked", 106},
    {"br_sort_views", "views", "Most viewed", 116}, {"br_sort_updated_at", "updated_at", "Recently updated", 150}}
do
    local x = CX + 210
    D.card("br_sort_track", x, LY, 6 + 130 + 106 + 116 + 150 + 9, 40, C.card, nil, 4)
    x = x + 3
    for _, s in ipairs(D.browse_sorts) do D.button(s[1], x, LY + 3, s[4], 34, s[3], "segment", 14); x = x + s[4] + 3 end
end
D.button("br_favs", CX + 737, LY, 150, 40, "Favourites only", "toggle", 14)
D.card("br_search_bg", CX + 897, LY, 281, 40, C.card, C.line, 3)
D.label("br_search", CX + 909, LY, 180, 40, "", 14, "muted", {valign = "center"})
D.button("br_clear", CX + 1092, LY + 6, 80, 28, "Clear", "secondary", 13)
D.button("br_refresh", CX + 1188, LY, 140, 40, "Refresh", "secondary", 14)
do
    local cols = {{"br_col_own", 12, "OWNED"}, {"br_col_build", 84, "BUILD"}, {"br_col_author", 530, "AUTHOR"}, {"br_col_likes", 694, "LIKES"}, {"br_col_weapons", 778, "WEAPONS"}, {"br_col_patch", 1092, "PATCH"}}
    for _, c in ipairs(cols) do heading(c[1], CX + c[2], LY + 48, 200, 18, c[3], {size = 11, color = "dim"}) end
end
D.browse_rows = 12
D.browse_row_y = function(i) return LY + 70 + (i - 1) * 44 end
for i = 1, D.browse_rows do
    -- First column: do you own the build's weapons (content.own / content.own_tone).
    local own = function(content) return content.own ~= nil and content.own ~= "" end
    list_row("br_row_" .. i, CX, D.browse_row_y(i), CW - 56, 40,
        {{"text", 84, 432, 15, "text", FONT}, {"author", 530, 150, 14, "muted"}, {"likes", 694, 70, 14, "text", FONT},
            {"weapons", 778, 300, 14, "muted"}, {"detail", 1092, 170, 13, "muted", FONT, toned = true}},
        {{pass_type = "rect", style = {color = clone(C.dim), size = {62, 20}, offset = {12, 10, 1}},
            change_function = function(content, style) paint(style.color, C[content.own_tone or ""] or C.dim) end, visibility_function = own},
            {pass_type = "text", value = "", value_id = "own", style = text_style(10, C.ink, FONT, "center", "center", {12, 10, 2}, {62, 20}), visibility_function = own}})
    D.button("br_fav_" .. i, CX + CW - 52, D.browse_row_y(i), 52, 40, "Fav", "toggle", 12)
end
D.label("br_empty", CX, LY + 70, CW, 60, "", 17, "muted")
-- Weapon filters: < [Melee: Any] > < [Ranged: Any] >; the middle button clears its filter.
D.button("br_melee_prev", CX, BOTTOM - 36, 36, 36, "<", "secondary", 18)
D.button("br_melee", CX + 40, BOTTOM - 36, 220, 36, "Melee: Any", "toggle", 13, {caret = true})
D.button("br_melee_next", CX + 264, BOTTOM - 36, 36, 36, ">", "secondary", 18)
D.button("br_ranged_prev", CX + 312, BOTTOM - 36, 36, 36, "<", "secondary", 18)
D.button("br_ranged", CX + 352, BOTTOM - 36, 220, 36, "Ranged: Any", "toggle", 13, {caret = true})
D.button("br_ranged_next", CX + 576, BOTTOM - 36, 36, 36, ">", "secondary", 18)
D.button("br_clear_filters", CX + 624, BOTTOM - 36, 130, 36, "Clear filters", "secondary", 13)
D.label("br_note", CX + 766, BOTTOM - 36, 190, 36, "", 13, "muted", {valign = "center"})
-- Hides builds whose weapons you don't own (on the page shown; Gameslantern doesn't know your inventory).
D.button("br_ready", CX + 766, BOTTOM - 36, 150, 36, "Ready only", "toggle", 13)
-- Second filter row: talents, role, difficulty, content (drop-downs).
D.filter_anchor = {melee = {CX + 40, BOTTOM - 36}, ranged = {CX + 352, BOTTOM - 36}}
D.filter_row = {{"keystone", 200}, {"ability", 200}, {"blitz", 180}, {"aura", 190}, {"role", 170}, {"difficulty", 190}, {"content", 150}}
D.filter_w = {melee = 220, ranged = 220}
do
    local x = CX
    for _, f in ipairs(D.filter_row) do
        D.button("br_" .. f[1], x, BOTTOM - 84, f[2], 36, "", "toggle", 13, {caret = true})
        D.filter_anchor[f[1]], D.filter_w[f[1]] = {x, BOTTOM - 84}, f[2]
        x = x + f[2] + 8
    end
end
-- Weapon drop-down: opens upward from the melee button (moved right for ranged).
-- Nodes sit at the size of the longest list; offsets move them down for shorter ones.
D.dd_rows, D.dd_row_h, D.dd_w, D.dd_ranged_x = 17, 30, 260, 312
D.dd_top = BOTTOM - 42 - (D.dd_rows * D.dd_row_h + 8)
-- Clicks outside the list close it. It stops above the filter buttons, so
-- pressing the open button again just closes the list.
node("br_dd_catch", CX, LY, CW, BOTTOM - 90 - LY, 29)
D.widget_definitions.br_dd_catch = UIWidget.create_definition({{pass_type = "hotspot", content_id = "hotspot"}}, "br_dd_catch")
node("br_dd_bg", CX + 40, D.dd_top, D.dd_w, D.dd_rows * D.dd_row_h + 8, 30)
D.widget_definitions.br_dd_bg = UIWidget.create_definition({
    {pass_type = "rect", style = {color = clone(C.line), size = {D.dd_w, 100}, offset = {0, 0, 0}},
        change_function = function(content, style) style.size[2] = content.height or 100 end},
    {pass_type = "rect", style = {color = clone(C.card_hi), size = {D.dd_w - 2, 98}, offset = {1, 1, 0.5}},
        change_function = function(content, style) style.size[2] = (content.height or 100) - 2 end},
}, "br_dd_bg")
for i = 1, D.dd_rows do
    D.button("br_dd_" .. i, CX + 44, D.dd_top + 4 + (i - 1) * D.dd_row_h, D.dd_w - 8, D.dd_row_h - 2, "", "row", 14, {align = "left", inset = 12, z = 31})
end
-- Hover summary for a Browse row, moved next to the hovered row; content.height
-- fits the box to the number of lines.
D.tip_h = 196
node("br_tip", CX + 560, LY + 70, 420, D.tip_h, 30)
do
    local p = {
        {pass_type = "rect", style = {color = clone(C.line), size = {420, D.tip_h}, offset = {0, 0, 0}},
            change_function = function(content, style) style.size[2] = content.height or D.tip_h end},
        {pass_type = "rect", style = {color = clone(C.card_hi), size = {418, D.tip_h - 2}, offset = {1, 1, 0.5}},
            change_function = function(content, style) style.size[2] = (content.height or D.tip_h) - 2 end},
    }
    p[#p + 1] = {pass_type = "text", value = "", value_id = "title", style = text_style(15, C.text, FONT, "left", "top", {16, 12, 2}, {388, 22})}
    p[#p + 1] = {pass_type = "text", value = "", value_id = "text", style = text_style(14, C.muted, FONT_BODY, "left", "top", {16, 38, 2}, {388, D.tip_h - 46})}
    D.widget_definitions.br_tip = UIWidget.create_definition(p, "br_tip")
end

-- Press inside a tree area to drag a zoomed tree (invisible hotspots over each tree).
for _, id in ipairs({"tree", "pv_tree"}) do
    local area = D.scenegraph_definition[id]
    node(id .. "_drag", area.position[1], area.position[2], area.size[1], area.size[2], 1)
    D.widget_definitions[id .. "_drag"] = UIWidget.create_definition({{pass_type = "hotspot", content_id = "hotspot"}}, id .. "_drag")
end
-- Card next to the talent under the pointer; the view moves it with its offset and
-- sizes it to the description (content.height).
D.tree_tip_w = 340
node("tree_tip", 0, 0, D.tree_tip_w, 56, 32)
D.widget_definitions.tree_tip = UIWidget.create_definition({
    {pass_type = "rect", style = {color = clone(C.line), size = {D.tree_tip_w, 56}, offset = {0, 0, 0}},
        change_function = function(content, style) style.size[2] = content.height or 56 end},
    {pass_type = "rect", style = {color = clone(C.card_hi), size = {D.tree_tip_w - 2, 54}, offset = {1, 1, 0.5}},
        change_function = function(content, style) style.size[2] = (content.height or 56) - 2 end},
    {pass_type = "text", value = "", value_id = "desc", style = text_style(13, C.muted, FONT_BODY, "left", "top", {12, 54, 2}, {D.tree_tip_w - 24, 220})},
    {pass_type = "text", value = "", value_id = "title", style_id = "title", style = text_style(15, C.text, FONT, "left", "top", {12, 8, 2}, {D.tree_tip_w - 24, 22}),
        change_function = function(content, style) paint(style.text_color, tone(content, "text")) end},
    {pass_type = "text", value = "", value_id = "text", style = text_style(13, C.muted, FONT_BODY, "left", "top", {12, 31, 2}, {D.tree_tip_w - 24, 20})},
}, "tree_tip")

-- My Builds: your saved loadouts and builds from share codes.
D.button("mb_save", CX, LY, 280, 40, "Save current loadout", "primary", 14)
D.button("mb_import", CX + 292, LY, 220, 40, "Import code", "secondary", 14)
-- Copy the build of anyone in your session or the Mourningstar (drop-down list).
D.button("mb_mates", CX + 524, LY, 300, 40, "", "toggle", 13, {caret = true})
D.label("mb_intro", CX + 836, LY, CW - 836, 40, "", 13, "muted", {valign = "center"})
D.mybuild_rows = 10
for i = 1, D.mybuild_rows do
    local y = LY + 52 + (i - 1) * 58
    list_row("mb_row_" .. i, CX, y, CW - 256, 52, {{"text", 18, 560, 16, "text", FONT}, {"detail", 590, CW - 256 - 608, 14, "muted", FONT_BODY, "right"}})
    D.button("mb_code_" .. i, CX + CW - 248, y, 140, 52, "Copy code", "secondary", 13)
    D.button("mb_del_" .. i, CX + CW - 100, y, 100, 52, "Delete", "secondary", 13)
end
D.label("mb_empty", CX, LY + 52, CW, 80, "", 17, "muted")

-- Confirmation dialog (Apply, spending). While it is open the rest of the window
-- ignores the mouse.
D.modal = {"modal_shade", "modal_bg", "modal_title", "modal_text", "modal_ok", "modal_cancel"}
do
    local MX, MY, MW, MH = 360, 150, 880, 640
    D.rect("modal_shade", 1, 1, W - 2, H - 2, {170, 0, 0, 0}, 50)
    D.card("modal_bg", MX, MY, MW, MH, C.card_hi, C.gold_dim, 6, 51)
    D.label("modal_title", MX + 28, MY + 18, MW - 56, 40, "", 22, "gold", {font = FONT_TITLE, valign = "center", z = 52})
    D.label("modal_text", MX + 28, MY + 70, MW - 56, MH - 160, "", 15, "text", {z = 52})
    D.button("modal_ok", MX + MW - 248, MY + MH - 76, 220, 48, "Confirm", "primary", 16, {z = 52})
    D.button("modal_cancel", MX + MW - 420, MY + MH - 76, 160, 48, "Cancel", "secondary", 16, {z = 52})
end

-- Loadouts: every loadout of this character and the build on it.
D.label("lo_intro", CX, LY, 780, 40, "", 14, "muted", {valign = "center"})
D.button("lo_update_all", CX + CW - 532, LY, 220, 40, "Update all", "secondary", 14)
D.button("lo_check", CX + CW - 300, LY, 300, 40, "Check builds for updates", "secondary", 14)
D.loadout_rows = 8
for i = 1, D.loadout_rows do
    list_row("lo_row_" .. i, CX, LY + 52 + (i - 1) * 62, CW, 56,
        {{"text", 18, 300, 16, "text", FONT}, {"build", 330, 520, 15, "text"}, {"detail", 866, CW - 884, 14, "muted", FONT_BODY, toned = true}},
        {{pass_type = "rect", style = {color = clone(C.gold), size = {3, 56}, offset = {0, 0, 1}},
            visibility_function = function(content) return content.selected == true end}})
end
D.label("lo_empty", CX, LY + 52, CW, 60, "", 17, "muted")

-- Build preview (opens from Browse): talent tree or description on the left, loadout on the right.
D.label("pv_title", CX, LY, 500, 40, "", 24, "gold", {font = FONT_TITLE, valign = "center"})
D.button("pv_similar", CX + 508, LY + 4, 136, 36, "Similar builds", "secondary", 13)
D.label("pv_meta", CX, LY + 42, 872, 22, "", 15, "muted", {valign = "center"})
D.card("pv_track", CX + 652, LY + 4, 220, 36, C.card, nil, 4)
D.button("pv_show_tree", CX + 655, LY + 7, 100, 30, "Talents", "segment", 14)
D.button("pv_show_desc", CX + 758, LY + 7, 111, 30, "Description", "segment", 14)
D.card("pv_bg", CX, 224, 872, 568, C.card, nil, 4, 3)
D.label("pv_desc", CX + 16, 236, 840, 548, "", 15, "text")
D.card("pv_loadout_bg", CX + 888, LY, CW - 888, 640, C.card, C.line, 4)
D.label("pv_loadout", CX + 904, LY + 14, CW - 920, 612, "", 14, "text")
D.label("pv_hover", CX, BOTTOM - 36, 870, 36, "", 14, "muted", {valign = "center"})
D.button("pv_desc_prev", CX + 512, BOTTOM - 36, 40, 36, "<", "secondary", 18)
D.label("pv_desc_page", CX + 556, BOTTOM - 36, 180, 36, "", 13, "muted", {align = "center", valign = "center"})
D.button("pv_desc_next", CX + 740, BOTTOM - 36, 40, 36, ">", "secondary", 18)
D.button("pv_back", CX + 888, BOTTOM - 36, 110, 36, "Back", "secondary", 14)
D.button("pv_open", CX + 1006, BOTTOM - 36, 150, 36, "Open page", "secondary", 14)
D.button("pv_confirm", CX + 1164, BOTTOM - 36, CW - 1164, 36, "Use this build", "primary", 15)

-- Shared pager (bottom right of the content area).
D.label("page_label", 960, BOTTOM - 36, 368, 36, "", 13, "muted", {align = "right", valign = "center"})
D.button("page_previous", 1336, BOTTOM - 36, 116, 36, "Previous", "secondary", 14)
D.button("page_next", 1460, BOTTOM - 36, 116, 36, "Next", "secondary", 14)

-- Footer: status (with its kind) and the commit actions.
node("status", 24, 874, 996, 52)
do
    local p = surface({}, 0, 0, 996, 52, 3, C.card)
    p[#p + 1] = {pass_type = "rect", style_id = "accent", style = {color = clone(C.info), size = {4, 52}, offset = {0, 0, 1}},
        change_function = function(content, style) paint(style.color, tone(content, "info")) end}
    p[#p + 1] = {pass_type = "text", value = "", value_id = "label", style_id = "label", style = text_style(11, C.info, FONT, "left", "center", {20, 0, 2}, {124, 52}),
        change_function = function(content, style) paint(style.text_color, tone(content, "info")) end}
    p[#p + 1] = {pass_type = "text", value = "", value_id = "text", style_id = "text", style = text_style(15, C.text, FONT_BODY, "left", "center", {146, 0, 2}, {834, 52}),
        change_function = function(content, style) paint(style.text_color, content.tone == "error" and C.error or C.text) end}
    D.widget_definitions.status = UIWidget.create_definition(p, "status")
end
D.button("review", 1032, 874, 120, 52, "Review", "secondary", 16)
D.button("spend", 1164, 874, 170, 52, "Approve spend", "secondary", 16)
D.button("apply", 1346, 874, 230, 52, "Apply", "primary", 17)
return D
