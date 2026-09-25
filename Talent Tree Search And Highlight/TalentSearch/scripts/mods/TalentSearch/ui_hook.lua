---@diagnostic disable: undefined-global

local mod = get_mod("TalentSearch")
local TextInputPassTemplates = require("scripts/ui/pass_templates/text_input_pass_templates")
local UIWidget = require("scripts/managers/ui/ui_widget")
local Views = require("scripts/ui/views/views")

-- Track if textbox is focused globally
mod.textbox_focused = false

-- Helper used to detect whether the user is typing into our textbox
function mod.is_user_typing()
    return mod.textbox_focused
end

-- Prevent a callback from running while the user is typing
local function _restrict_cb(func, ...)
    if not mod.is_user_typing() then
        func(...)
    end
end

-- Hook some common view callbacks that close views or switch tabs so they
-- don't trigger while the user is typing in the search box.
mod:hook("InventoryBackgroundView", "cb_on_clear_all_talents_pressed", _restrict_cb)
mod:hook("TalentBuilderView", "cb_on_talent_summary_pressed", _restrict_cb)
mod:hook("ViewElementMenuPanel", "_select_next_tab", _restrict_cb)

-- Hook into the talent view initialization
mod:hook_safe("TalentBuilderView", "on_enter", function(self, ...)
    if self._talent_search_widget then
        return
    end

    self._talent_search_widget = mod:ui_create_textbox(self, "talent_search_box", {
        x = 20,
        y = -80,
        width = 360,
        height = 40,
        placeholder = mod.search_placeholder,
    })

    self._widgets[#self._widgets + 1] = self._talent_search_widget
    mod:highlight_matching_nodes(self)
end)

mod:hook("TalentBuilderView", "_handle_input", function(func, self, input_service, dt, t)
    -- If typing in your search box, block ALL input for this view
    if mod.textbox_focused then
        return
    end

    -- Otherwise, run the original input handler
    return func(self, input_service, dt, t)
end)

-- Hook into update to read input and trigger search
mod:hook_safe("TalentBuilderView", "update", function(self, dt, t)
    if not self._talent_search_widget then return end

    -- Update focus state
    local content = self._talent_search_widget.content
    local is_writing = content and content.is_writing or false

    if mod._textbox_was_focused == nil then
        mod._textbox_was_focused = is_writing
    end

    mod.textbox_focused = is_writing

    Views["inventory_background_view"].close_on_hotkey_pressed = not mod.textbox_focused

    local text = string.lower(mod:ui_textbox_value(self._talent_search_widget) or "")

    -- Only run the search when focus is lost, so typing does not constantly re-filter.
    if mod._textbox_was_focused and not is_writing then
        if text ~= mod.search_text then
            mod:set_search_text(text)
            mod:highlight_matching_nodes(self)
            Views["inventory_background_view"].close_on_hotkey_pressed = not mod.textbox_focused
        end
    end

    mod._textbox_was_focused = is_writing
end)


mod:hook("TalentBuilderView", "_allowed_node_input", function(func, self)
    local search_widget = self._talent_search_widget

    if search_widget and search_widget.content and search_widget.content.is_writing then
        return false
    end

    return func(self)
end)

function mod:ui_create_textbox(view, name, opts)
    local size = {opts.width, opts.height}
    local pass_template = TextInputPassTemplates.terminal_input_field
    local widget_definition = UIWidget.create_definition(pass_template, "info_banner", nil, size)

    local widget = view:_create_widget(name, widget_definition)
    local content = widget.content

    content.input_text = mod.search_text or ""
    content.placeholder_text = opts.placeholder or mod.search_placeholder
    content.active_placeholder_text = opts.placeholder or mod.search_placeholder
    content.virtual_keyboard_title = opts.placeholder or mod.search_placeholder
    content.max_length = opts.max_length or 128
    content.caret_position = (mod.search_text and #mod.search_text or 0) + 1
    content.hide_baseline = false
    content.hide_background = false
    content.is_text_box = true
    content.is_writing = false
    content.force_caret_update = true

    content.hotspot.use_is_focused = true

    widget.offset = {opts.x, opts.y, 350}

    return widget
end

function mod:ui_textbox_value(widget)
    if not widget or not widget.content then
        return ""
    end

    return widget.content.input_text or widget.content.text or widget.value or ""
end
