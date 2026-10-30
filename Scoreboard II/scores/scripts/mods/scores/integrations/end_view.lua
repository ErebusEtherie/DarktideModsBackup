local mod = get_mod("scores")

local CLASS = CLASS
local string_find = string.find
local string_format = string.format
local string_lower = string.lower
local table_sort = table.sort
local table_remove = table.remove
local tostring = tostring
local type = type

local native_scoreboard_key_patterns = {
	"score",
	"stat",
	"mission",
	"result",
	"round",
	"player",
	"team",
	"carousel",
	"reward",
	"summary",
	"report",
}

local function safe_tostring(value)
	local ok, text = pcall(tostring, value)
	return ok and text or "<tostring failed>"
end

local function safe_pairs(value)
	local ok, iterator, table_value, first_key = pcall(pairs, value)
	if ok then
		return iterator, table_value, first_key
	end
end

local function key_matches(key)
	local text = string_lower(safe_tostring(key))
	for i = 1, #native_scoreboard_key_patterns do
		if string_find(text, native_scoreboard_key_patterns[i], 1, true) then
			return true
		end
	end

	return false
end

local function sorted_interesting_keys(source, include_all, limit)
	local keys = {}
	local iterator, table_value, first_key = safe_pairs(source)
	if not iterator then
		return keys
	end

	for key in iterator, table_value, first_key do
		if include_all or key_matches(key) then
			keys[#keys+1] = key
			if #keys >= limit then
				break
			end
		end
	end

	table_sort(keys, function(a, b)
		return safe_tostring(a) < safe_tostring(b)
	end)

	return keys
end

local function value_summary(value)
	local value_type = type(value)
	if value_type == "string" or value_type == "number" or value_type == "boolean" or value == nil then
		return safe_tostring(value)
	end

	return value_type.." "..safe_tostring(value)
end

local function append_table_summary(lines, label, source, depth)
	if type(source) ~= "table" then
		lines[#lines+1] = label..": "..value_summary(source)
		return
	end

	local keys = sorted_interesting_keys(source, depth == 0, 40)
	lines[#lines+1] = string_format("%s: table %s; matching keys=%d", label, safe_tostring(source), #keys)

	for i = 1, #keys do
		local key = keys[i]
		local ok, value = pcall(function()
			return source[key]
		end)
		if ok then
			local child_label = label.."."..safe_tostring(key)
			lines[#lines+1] = string_format("  %s = %s", child_label, value_summary(value))
			if depth < 2 and type(value) == "table" then
				local child_keys = sorted_interesting_keys(value, false, 20)
				if #child_keys > 0 then
					for j = 1, #child_keys do
						local child_key = child_keys[j]
						local child_ok, child_value = pcall(function()
							return value[child_key]
						end)
						if child_ok then
							lines[#lines+1] = string_format("    %s.%s = %s", child_label, safe_tostring(child_key), value_summary(child_value))
						end
					end
				end
			end
		else
			lines[#lines+1] = string_format("  %s.%s = <read failed>", label, safe_tostring(key))
		end
	end
end

local function prompt_text_flags(value)
	if type(value) ~= "string" then
		return false, false
	end

	local text = string_lower(value)
	local has_tab = string_find(text, "tab", 1, true) or string_find(text, "hotkey_menu_special_1", 1, true)
	local has_stats = string_find(text, "score", 1, true) or string_find(text, "stat", 1, true) or string_find(text, "mission", 1, true)

	return has_tab, has_stats
end

local function table_contains_prompt_text(source, depth)
	if type(source) ~= "table" or depth > 3 then
		return false
	end

	local iterator, table_value, first_key = safe_pairs(source)
	if not iterator then
		return false
	end

	local found_tab = false
	local found_stats = false
	for key, value in iterator, table_value, first_key do
		local key_has_tab, key_has_stats = prompt_text_flags(key)
		local value_has_tab, value_has_stats = prompt_text_flags(value)
		found_tab = found_tab or key_has_tab or value_has_tab
		found_stats = found_stats or key_has_stats or value_has_stats
		if found_tab and found_stats then
			return true
		end
		if table_contains_prompt_text(value, depth + 1) then
			return true
		end
	end

	return false
end

local function table_contains_text(source, text, depth)
	if type(source) ~= "table" or depth > 3 then
		return false
	end

	local iterator, table_value, first_key = safe_pairs(source)
	if not iterator then
		return false
	end

	for key, value in iterator, table_value, first_key do
		if type(key) == "string" and string_find(string_lower(key), text, 1, true) then
			return true
		end
		if type(value) == "string" and string_find(string_lower(value), text, 1, true) then
			return true
		end
		if table_contains_text(value, text, depth + 1) then
			return true
		end
	end

	return false
end

local function widget_looks_like_native_stats_prompt(name, widget)
	local text = string_lower(safe_tostring(name))
	local name_mentions_prompt = string_find(text, "input", 1, true)
		or string_find(text, "legend", 1, true)
		or string_find(text, "hint", 1, true)
		or string_find(text, "button", 1, true)
		or string_find(text, "tab", 1, true)
	local name_mentions_stats = string_find(text, "score", 1, true)
		or string_find(text, "stat", 1, true)
		or string_find(text, "mission", 1, true)

	return (name_mentions_prompt and name_mentions_stats)
		or table_contains_prompt_text(widget and widget.content, 0)
		or table_contains_prompt_text(widget and widget.style, 0)
end

local function strip_native_stats_prompt_definitions(source, depth, seen)
	if type(source) ~= "table" or depth > 8 then
		return
	end

	seen = seen or {}
	if seen[source] then
		return
	end
	seen[source] = true

	for key, value in pairs(source) do
		if type(value) == "table" then
			local is_native_stats_prompt = value.input_action == "hotkey_menu_special_1"
				and (table_contains_text(value, "team", 0) or table_contains_text(value, "stat", 0))
			if is_native_stats_prompt then
				if type(key) == "number" then
					table_remove(source, key)
				else
					source[key] = nil
				end
			else
				strip_native_stats_prompt_definitions(value, depth + 1, seen)
			end
		end
	end
end

local function set_widget_hidden_by_scores(widget, hidden)
	if not widget then
		return
	end

	if hidden then
		if widget._scores_native_prompt_hidden == nil then
			widget._scores_native_prompt_hidden = true
			widget._scores_native_prompt_visible = widget.visible
			widget._scores_native_prompt_alpha = widget.alpha_multiplier
		end
		widget.visible = false
		widget.alpha_multiplier = 0
	elseif widget._scores_native_prompt_hidden then
		widget.visible = widget._scores_native_prompt_visible
		widget.alpha_multiplier = widget._scores_native_prompt_alpha
		widget._scores_native_prompt_hidden = nil
		widget._scores_native_prompt_visible = nil
		widget._scores_native_prompt_alpha = nil
	end
end

local function set_element_hidden_by_scores(element, hidden)
	if not element then
		return
	end

	if hidden then
		if element._scores_native_prompt_hidden == nil then
			element._scores_native_prompt_hidden = true
			element._scores_native_prompt_visible = element.visible
			element._scores_native_prompt_alpha = element.alpha_multiplier
		end
		element.visible = false
		element.alpha_multiplier = 0
	elseif element._scores_native_prompt_hidden then
		element.visible = element._scores_native_prompt_visible
		element.alpha_multiplier = element._scores_native_prompt_alpha
		element._scores_native_prompt_hidden = nil
		element._scores_native_prompt_visible = nil
		element._scores_native_prompt_alpha = nil
	end

	if element.set_visible then
		pcall(element.set_visible, element, not hidden)
	end
	if element.set_visibility then
		pcall(element.set_visibility, element, not hidden)
	end
	if element.set_alpha_multiplier then
		pcall(element.set_alpha_multiplier, element, hidden and 0 or 1)
	end
end

mod.set_native_end_scoreboard_prompt_visible = function(self, view, visible)
	local widgets_by_name = view and view._widgets_by_name
	local hidden = visible == false

	set_element_hidden_by_scores(view and view._input_legend_element, hidden)
	set_element_hidden_by_scores(view and view._input_legend, hidden)
	set_element_hidden_by_scores(view and view._legend_element, hidden)

	if type(widgets_by_name) ~= "table" then
		return
	end

	for name, widget in pairs(widgets_by_name) do
		if widget_looks_like_native_stats_prompt(name, widget) then
			set_widget_hidden_by_scores(widget, hidden)
		end
	end
end

local function input_service_pressed(input_service, action)
	if not input_service or not input_service.get then
		return false
	end

	local ok, pressed = pcall(input_service.get, input_service, action)
	return ok and pressed or false
end

local function native_stats_toggle_pressed(input_service)
	if input_service_pressed(input_service, "hotkey_menu_special_1") then
		return true
	end

	if Keyboard and Keyboard.button_index and Keyboard.pressed then
		local ok, pressed = pcall(function()
			return Keyboard.pressed(Keyboard.button_index("tab"))
		end)
		if ok and pressed then
			return true
		end
	end

	local input_manager = Managers and Managers.input
	if not input_manager or not input_manager.get_input_service then
		return false
	end

	local service_names = {"View", "EndView", "end_view", "end_player_view", "IngameMenu"}
	for i = 1, #service_names do
		local ok, service = pcall(input_manager.get_input_service, input_manager, service_names[i])
		if ok and input_service_pressed(service, "hotkey_menu_special_1") then
			return true
		end
	end

	return false
end

local function sync_scores_visibility_from_native_tab(input_service)
	if mod.end_scoreboard_base_visible == false then
		return
	end

	local pressed = native_stats_toggle_pressed(input_service)
	if pressed and not mod._native_end_stats_tab_pressed then
		if not mod._scores_native_stats_tab_handled then
			mod.end_scoreboard_visible = mod.end_scoreboard_visible == false
			mod:apply_end_scoreboard_visibility()
		end
	elseif not pressed then
		mod._scores_native_stats_tab_handled = nil
	end

	mod._native_end_stats_tab_pressed = pressed
end

local function move_scores_end_scoreboard(from_offset, to_offset)
	if not mod.ui_manager then
		return
	end

	local view = mod.ui_manager:view_instance("scores_view")
	if view and view.end_view and view.move_scoreboard and view._end_scoreboard_visible ~= false then
		view:move_scoreboard(from_offset, to_offset)
	end
end

mod.native_scoreboard_diagnostics_enabled = function(self)
	return self:get("dev_mode") == true and self:get("native_scoreboard_diagnostics") == true
end

mod.dump_native_scoreboard_diagnostics = function(self, source, view, ...)
	if not self:native_scoreboard_diagnostics_enabled() then
		return
	end

	self.native_scoreboard_diagnostic_seen = self.native_scoreboard_diagnostic_seen or {}
	local seen_key = source
	if self.native_scoreboard_diagnostic_seen[seen_key] then
		return
	end
	self.native_scoreboard_diagnostic_seen[seen_key] = true

	local lines = {
		"[Scores native scoreboard diagnostics] "..source,
		"version: "..safe_tostring(self.version),
	}

	local argument_count = select("#", ...)
	for i = 1, argument_count do
		lines[#lines+1] = string_format("arg%d: %s", i, value_summary(select(i, ...)))
	end

	append_table_summary(lines, "EndPlayerView", view, 0)
	append_table_summary(lines, "EndPlayerView._context", view and view._context, 0)
	append_table_summary(lines, "EndPlayerView._widgets_by_name", view and view._widgets_by_name, 0)
	append_table_summary(lines, "EndPlayerView._definitions", view and view._definitions, 0)

	self.native_scoreboard_diagnostic_snapshot = lines

	if self.info then
		self:info(table.concat(lines, "\n"))
	elseif self.echo then
		self:echo(table.concat(lines, "\n"))
	end
end

mod:hook_safe(CLASS.EndView, "on_enter", function(self, ...)
	mod.native_end_view = self
	mod.native_scoreboard_diagnostic_seen = nil
	mod._native_end_stats_tab_pressed = nil
	mod._scores_native_stats_tab_handled = nil
	mod.end_scoreboard_base_visible = mod:get("show_scoreboard_on_mission_end") ~= false
	mod.end_scoreboard_visible = mod.end_scoreboard_base_visible
	local opened = mod:show_scoreboard_view({end_view = true})
	if opened and mod.end_scoreboard_visible == false then
		mod:apply_end_scoreboard_visibility()
	elseif not opened and mod.announce_end_view_scoreboard_fallback then
		mod:announce_end_view_scoreboard_fallback()
	end
end)

mod:hook_safe(CLASS.EndView, "on_exit", function(self, ...)
	mod:set_native_end_scoreboard_prompt_visible(self, true)
	if mod.native_end_view == self then
		mod.native_end_view = nil
	end
	mod:close_scoreboard_view()
end)

mod:hook_safe(CLASS.EndView, "update", function(self, dt, t, input_service, ...)
	mod.native_end_view = self
	sync_scores_visibility_from_native_tab(input_service)
	mod:set_native_end_scoreboard_prompt_visible(self, mod.end_scoreboard_visible == false)
end)

mod:hook_require("scripts/ui/views/end_view/end_view_definitions", function(instance)
	if not instance then
		return
	end

	strip_native_stats_prompt_definitions(instance, 0)
end)

mod:hook_require("scripts/ui/views/end_player_view/end_player_view_definitions", function(instance)
	if not instance then
		return
	end

	strip_native_stats_prompt_definitions(instance, 0)

	local card_carousel = instance.scenegraph_definition.card_carousel
	if card_carousel then
		card_carousel.horizontal_alignment = "right"
		card_carousel.position = {-130, 350, 0}
	end
end)

mod:hook_safe(CLASS.EndPlayerView, "on_enter", function(self, ...)
	mod.native_end_player_view = self
	mod:dump_native_scoreboard_diagnostics("EndPlayerView.on_enter", self, ...)
	mod:set_native_end_scoreboard_prompt_visible(self, mod.end_scoreboard_visible == false)
	-- Keep the classic mission-end choreography: Scores opens centered with
	-- EndView, then moves left only once EndPlayerView appears behind it.
	move_scores_end_scoreboard(0, -300)
end)

mod:hook_safe(CLASS.EndPlayerView, "_set_carousel_state", function(self, ...)
	mod:dump_native_scoreboard_diagnostics("EndPlayerView._set_carousel_state", self, ...)
	mod:set_native_end_scoreboard_prompt_visible(self, mod.end_scoreboard_visible == false)
end)

mod:hook_safe(CLASS.EndPlayerView, "update", function(self, dt, t, input_service, ...)
	mod.native_end_player_view = self
	sync_scores_visibility_from_native_tab(input_service)
	mod:set_native_end_scoreboard_prompt_visible(self, mod.end_scoreboard_visible == false)
end)

mod:hook_safe(CLASS.EndPlayerView, "on_exit", function(self, ...)
	mod:set_native_end_scoreboard_prompt_visible(self, true)
	move_scores_end_scoreboard(-300, 0)
	if mod.native_end_player_view == self then
		mod.native_end_player_view = nil
	end
end)

return mod
