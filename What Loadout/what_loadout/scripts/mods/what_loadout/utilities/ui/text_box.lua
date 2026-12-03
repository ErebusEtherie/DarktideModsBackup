local Box = {}
local PADDING, FOOTER, MAX_ROWS = 8, 26, 40

local function characters(text)
	local out = {}
	if rawget(_G, "Utf8") then
		for i = 1, Utf8.string_length(text or "") do out[i] = Utf8.sub_string(text, i, i) end
		return out
	end
	for char in tostring(text or ""):gmatch("[%z\1-\127\194-\244][\128-\191]*") do out[#out + 1] = char end
	return out
end

-- Character indices match the native keyboard/selection code's UTF-8 caret.
function Box.wrap(text, width, measure)
	local chars, lines = characters(text), {}
	local first, count = 1, #chars
	while first <= count do
		local last, space = first, nil
		while last <= count and chars[last] ~= "\n" do
			if measure(table.concat(chars, "", first, last)) > width and last > first then break end
			if chars[last] == " " then space = last end
			last = last + 1
		end
		local next_first
		if chars[last] == "\n" then
			next_first = last + 1
		elseif last <= count and space and space >= first then
			last = space + 1
			next_first = last
		else
			next_first = last
		end
		lines[#lines + 1] = { first = first, last = last - 1, text = table.concat(chars, "", first, last - 1) }
		first = next_first
	end
	if count == 0 or chars[count] == "\n" then
		lines[#lines + 1] = { first = count + 1, last = count, text = "" }
	end
	return lines, count
end

local function caret_row(lines, caret)
	for i = #lines, 1, -1 do if caret >= lines[i].first then return i end end
	return 1
end

local function nearest_caret(line, x, measure)
	local chars = characters(line.text)
	local best, distance = line.first, math.huge
	for i = 0, #chars do
		local d = math.abs(measure(table.concat(chars, "", 1, i)) - x)
		if d < distance then best, distance = line.first + i, d end
	end
	return best
end

local function copy_color(color)
	local result = {}
	for key, value in pairs(color) do result[key] = value end
	return result
end

local COLOR_ROLES = {
	background = "panel_dark", focused = "corner_selected", baseline = "frame",
	display_text = "value", active_placeholder = "muted", limit_text = "muted", input_caret = "value",
}

function Box.passes(selection_color, ui_colors)
	local Templates = require("scripts/ui/pass_templates/text_input_pass_templates")
	local Text = require("scripts/utilities/ui/text")
	local passes = table.clone(Templates.simple_input_box_field_text)
	local logic = {}
	for _, pass in ipairs(passes) do if pass.pass_type == "logic" then logic[#logic + 1] = pass end end
	-- Native logic: keyboard, console keyboard, selection editing, horizontal
	-- crop/caret, single-row selection geometry. Replace only the last two.
	assert(#logic == 5, "Unexpected native text-input template")
	local keyboard = logic[1].value
	logic[1].value = function(pass, renderer, style, content, position, size)
		keyboard(pass, renderer, style, content, position, size)
		local input = renderer.input_service
		if not content.is_writing or input:is_null_service() then return end
		if input:get("confirm_pressed") and not (content.last_input or ""):find("[\r\n]") then
			content.input_text = Utf8.string_insert(content.input_text or "", content.caret_position or 1, "\n")
			content.caret_position = (content.caret_position or 1) + 1
			content.last_input = "\n"
		end
		if content.wl_lines and content.wl_measure then
			local direction = input:get("navigate_up_pressed") and -1 or input:get("navigate_down_pressed") and 1
			if direction then
				local row = caret_row(content.wl_lines, content.caret_position or 1)
				local target = math.max(1, math.min(#content.wl_lines, row + direction))
				local line = content.wl_lines[row]
				local prefix = Utf8.sub_string(line.text, 1, (content.caret_position or 1) - line.first)
				content.caret_position = nearest_caret(content.wl_lines[target], content.wl_measure(prefix), content.wl_measure)
			end
		end
	end
	logic[4].value = function(pass, renderer, style, content, position, size)
		local styles = style.parent
		local text_style = styles.display_text
		local width = math.max(1, size[1] - PADDING * 2)
		local pitch = math.ceil(text_style.font_size * text_style.line_spacing)
		local rows = math.max(1, math.min(MAX_ROWS, math.floor((size[2] - PADDING * 2 - FOOTER) / pitch)))
		local measure = function(text)
			if text == "" then return 0 end
			local _, _, _, caret = Text.text_size(renderer, text, text_style, { 100000, pitch }, true)
			return caret[1]
		end
		local text = (content.input_text or ""):gsub("\r\n", "\n"):gsub("\r", "\n")
		local length = Utf8.string_length(text)
		if length > (content.max_length or math.huge) then
			text = content._input_text or ""
			length = Utf8.string_length(text)
			content.caret_position = content._caret_position
		end
		content.input_text = text
		if text ~= content._input_text or width ~= content.wl_width or not content.wl_lines then
			content.wl_lines = Box.wrap(text, width, measure)
			content.wl_width = width
		end
		local lines = content.wl_lines
		local caret = math.max(1, math.min(length + 1, content.caret_position or length + 1))
		local first = content.wl_first_row or 1
		if content.wl_place_caret then
			local cursor = renderer.input_service:get("cursor")
			if cursor then
				local scale = renderer.scale or 1
				local row = math.max(1, math.min(#lines, first + math.floor((cursor[2] / scale - position[2] - PADDING) / pitch)))
				caret = nearest_caret(lines[row], cursor[1] / scale - position[1] - PADDING, measure)
			end
			content.selected_text, content._selection_start, content._selection_end = nil, nil, nil
			content.wl_place_caret = nil
		end
		local row = caret_row(lines, caret)
		first = math.max(1, math.min(first, #lines - rows + 1))
		if content.is_writing then
			if row < first then first = row elseif row >= first + rows then first = row - rows + 1 end
		end
		local displayed = {}
		for i = first, math.min(#lines, first + rows - 1) do displayed[#displayed + 1] = lines[i].text:gsub(" +$", "") end
		content.display_text = table.concat(displayed, "\n")
		content.caret_position, content._caret_position = caret, caret
		content._input_text, content.wl_first_row, content.wl_measure = text, first, measure
		content._input_text_first_visible_pos = 1
		content.force_caret_update = nil
		local caret_style = styles.input_caret
		local prefix = Utf8.sub_string(lines[row].text, 1, caret - lines[row].first)
		caret_style.offset[1] = PADDING + math.min(width, measure(prefix))
		caret_style.offset[2] = PADDING + (row - first) * pitch
		caret_style.size = { 2, pitch }
		for i = 1, MAX_ROWS do
			local selection = styles["wl_selection_" .. i]
			local line = lines[first + i - 1]
			selection.size = { 0, pitch }
			if i <= rows and line and content._selection_start and content._selection_end then
				local start = math.max(line.first, content._selection_start)
				local finish = math.min(line.last + 1, content._selection_end)
				if finish > start then
					local x = measure(Utf8.sub_string(line.text, 1, start - line.first))
					local right = measure(Utf8.sub_string(line.text, 1, finish - line.first))
					selection.offset = { PADDING + x, PADDING + (i - 1) * pitch, 0 }
					selection.size[1] = math.min(width, right) - x
				end
			end
		end
	end
	logic[5].value = function() end
	for _, pass in ipairs(passes) do
		local role = ui_colors and COLOR_ROLES[pass.style_id]
		if role then
			pass.style[pass.pass_type == "text" and "text_color" or "color"] = copy_color(ui_colors[role])
		end
		if pass.pass_type == "hotspot" then
			pass.change_function = function(hotspot)
				if hotspot.on_pressed and not hotspot.disabled then
					hotspot.parent.is_writing = true
					hotspot.parent.wl_place_caret = true
				end
			end
		elseif pass.style_id == "selection" then
			pass.visibility_function = function() return false end
		elseif pass.style_id == "input_caret" then
			pass.style.size_addition = { 0, 0 }
			if ui_colors then
				local blink = pass.change_function
				pass.change_function = function(content, style, animations, dt)
					blink(content, style, animations, dt)
					if style.color[1] > 0 then style.color[1] = ui_colors.value[1] end
				end
			end
		elseif pass.pass_type == "text" then
			pass.style.font_size = 18
			pass.style.line_spacing = 1.2
			pass.style.offset = { PADDING, PADDING, 1 }
			pass.style.size_addition = { -PADDING * 2, -PADDING * 2 - FOOTER }
			if pass.style_id == "limit_text" then
				pass.style.font_size = 14
				pass.style.vertical_alignment = "bottom"
				pass.style.offset = { PADDING, -4, 1 }
				pass.style.size = { nil, 20 }
				pass.style.size_addition = { -PADDING * 2, 0 }
			end
		end
	end
	for i = 1, MAX_ROWS do
		passes[#passes + 1] = {
			pass_type = "rect", style_id = "wl_selection_" .. i,
			style = { color = copy_color(selection_color),
				size = { 0, 0 }, offset = { 0, 0, 0 } },
		}
	end
	return passes
end

return Box
