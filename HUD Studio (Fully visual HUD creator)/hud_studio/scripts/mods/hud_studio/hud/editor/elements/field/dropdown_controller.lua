
local mod = get_mod("hud_studio")

if mod.hud_studio_dropdown_controller then
	return mod.hud_studio_dropdown_controller
end

local Dropdown = mod:core(mod.hud_studio_dropdown_component, "hud/editor/elements/field/dropdown")
local DropdownGrid = mod:core(mod.hud_studio_dropdown_grid_component, "hud/editor/elements/field/dropdown_grid")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local KeyboardNav = mod:core(mod.hud_studio_keyboard_nav, "hud/editor/input/keyboard_nav")

local DropdownController = {}

local collapsed_by_ctrl = setmetatable({}, { __mode = "k" })

local seen_by_ctrl = setmetatable({}, { __mode = "k" })

local function collapsed_set(ctrl)
	local set = collapsed_by_ctrl[ctrl]
	local seen = seen_by_ctrl[ctrl]
	if not set then
		set, seen = {}, {}
		collapsed_by_ctrl[ctrl], seen_by_ctrl[ctrl] = set, seen
	end
	local options = Dropdown.options(ctrl)
	for i = 1, #options do
		local key = Dropdown.group_key(options[i])
		if key and not seen[key] then

			local seed = ctrl.default_collapsed or Dropdown.default_collapsed

			local seeded = seed(options, ctrl.open_value_group ~= false and ctrl.get() or nil)
			for j = i, #options do
				local unseen = Dropdown.group_key(options[j])
				if unseen and not seen[unseen] then
					seen[unseen] = true
					set[unseen] = seeded[unseen]
				end
			end
			break
		end
	end
	return set
end

local SEARCH_TOKEN = "hud_studio_dropdown_search"

local press_cursor

local grid_opts_by_ctrl = setmetatable({}, { __mode = "k" })

local function grid_opts(ctrl)
	local opts = grid_opts_by_ctrl[ctrl]
	if not opts then

		local config = ctrl.dropdown_grid
		opts = {
			value = ctrl.get,
			columns = config.columns,
			visible_rows = config.visible_rows,
			slot_size = config.slot_size,
		}
		grid_opts_by_ctrl[ctrl] = opts
	end
	return opts
end

local function grid_rect(ctrl, box)
	local layout = DropdownGrid.layout(#Dropdown.options(ctrl), grid_opts(ctrl))
	local w, h = layout.w, layout.h
	local x, y = Dropdown.place(box, w, h)
	return x, y, w, h
end

local function token_of(ctx)
	return (ctx and ctx.search_token) or SEARCH_TOKEN
end

local function searchable(ctrl)
	return ctrl ~= nil and ctrl.searchable == true and not ctrl.dropdown_grid
end

local function query(state)
	if not (state and searchable(state.ctrl) and TextEdit.is_focused(state.search_token or SEARCH_TOKEN)) then
		return ""
	end
	return TextEdit.text()
end

local function visible_options(ctrl, state)
	local options = Dropdown.options(ctrl)
	local typed = query(state)
	local shown = Dropdown.filter(options, typed, state and state.expanded)
		or Dropdown.visible_options(options, collapsed_set(ctrl))

	local extra = typed ~= "" and ctrl.query_option and ctrl.query_option(typed)
	if extra then

		local with_extra = { extra }
		for i = 1, #shown do
			with_extra[i + 1] = shown[i]
		end
		shown = with_extra
	end
	return shown
end

local function selected_row(ctrl, options, searching)
	local current = ctrl.get()
	local index = Dropdown.selected_index(options, current)
	if index or searching then
		return index, nil
	end
	return Dropdown.folded_selection(Dropdown.options(ctrl), options, current)
end

local function unfocus_search(token)
	if TextEdit.is_focused(token or SEARCH_TOKEN) then
		TextEdit.cancel()
	end
end

local function toggle_group(state, option)
	local key = Dropdown.group_key(option)
	if not key then
		return
	end
	local set = collapsed_set(state.ctrl)
	set[key] = (not set[key]) or nil

	state.row_h = nil
	state.scroll = math.min(state.scroll or 0, Dropdown.max_scroll(#visible_options(state.ctrl, state), nil, state.cap))
	state.accum = 0
end

local function open_group_of(ctrl, value)

	local set = collapsed_set(ctrl)
	local chain = Dropdown.ancestors(Dropdown.options(ctrl), value)
	for k = 1, (chain and #chain or 0) do
		set[Dropdown.group_key(chain[k])] = nil
	end
end

local function press_option(ctx, state, option)
	local ctrl = state.ctrl
	if option.more then

		local expanded = { [option.more] = true }
		for key in pairs(state.expanded or {}) do
			expanded[key] = true
		end
		state.expanded = expanded
		state.row_h = nil
	elseif Dropdown.is_section(option) then

	elseif Dropdown.is_group(option) then

		if query(state) == "" then
			toggle_group(state, option)
		end
	else

		if not ctrl.keep_open then
			if query(state) ~= "" then
				open_group_of(ctrl, option.value)
			end
			unfocus_search(token_of(ctx))
			ctx.close()
		end

		ctx.edit(ctrl, option.value)
	end
end

press_cursor = function(ctx, state)
	local option = state.cursor and visible_options(state.ctrl, state)[state.cursor]
	if option then
		press_option(ctx, state, option)
	end
end

local function step_cursor(state, options, direction)
	local index = state.cursor
		or selected_row(state.ctrl, options, query(state) ~= "")
		or (direction > 0 and 0 or #options + 1)
	repeat
		index = index + direction
	until not options[index] or not Dropdown.is_section(options[index])
	if options[index] then
		state.cursor = index
	end
end

local function reveal_cursor(state, count)
	local cursor = state.cursor
	if not (cursor and state.cap) then
		return
	end
	state.accum = 0
	if cursor <= state.scroll then
		state.scroll = cursor - 1
		return
	end
	local window_h = state.cap * Dropdown.OPTION_H
	while state.scroll < cursor - 1 do
		local rows = Dropdown.row_layout(count, state.row_h, state.scroll, window_h)
		local last = rows[#rows]
		if not last or last.index >= cursor then
			return
		end
		state.scroll = state.scroll + 1
	end
end

local function fold_cursor(state, options, key)
	local index = state.cursor
	local option = index and options[index]
	if not option then
		return
	end
	local depth = Dropdown.depth(option)
	local own_key = Dropdown.group_key(option)
	local open_header = own_key ~= nil and collapsed_set(state.ctrl)[own_key] ~= true
	if key == "collapse" and depth > 0 and not open_header then
		repeat
			index = index - 1
		until index < 1 or (Dropdown.is_group(options[index]) and Dropdown.depth(options[index]) < depth)
		if index < 1 then
			return
		end
		state.cursor, option = index, options[index]
	end
	local key_of_group = Dropdown.group_key(option)
	if not key_of_group then
		return
	end
	local folded = collapsed_set(state.ctrl)[key_of_group] == true
	if key == "collapse" then
		if not folded then
			toggle_group(state, option)
		end
	elseif folded then
		toggle_group(state, option)
	elseif options[index + 1] and Dropdown.depth(options[index + 1]) > Dropdown.depth(option) then
		state.cursor = index + 1
	end
end

local key_claim = false

function DropdownController.take_key_claim()
	local claimed = key_claim
	key_claim = false
	return claimed
end

local function handle_keys(ctx, state, now)
	key_claim = true
	local options = visible_options(state.ctrl, state)
	local direction = KeyboardNav.list_step(now)
	if direction then
		step_cursor(state, options, direction)
		state.keyed = true
	end
	local key = KeyboardNav.list_key()
	if key == "pick" then
		if not state.keyed then

		elseif searchable(state.ctrl) then

			state.pick_pending = true
		else
			press_cursor(ctx, state)
		end
	elseif key and query(state) == "" then
		fold_cursor(state, options, key)
		state.keyed = true
		options = visible_options(state.ctrl, state)
	end
	if direction or key then
		reveal_cursor(state, #options)
	end
end

function DropdownController.open_state(ctrl, search_token)
	if ctrl.dropdown_grid then
		DropdownGrid.forget(ctrl)
		return { ctrl = ctrl, scroll = 0, accum = 0 }
	end
	local options = visible_options(ctrl, nil)
	local selected = selected_row(ctrl, options)
	if searchable(ctrl) then

		TextEdit.focus(search_token or SEARCH_TOKEN, "")
	end
	return {
		ctrl = ctrl,
		scroll = Dropdown.centered_scroll(#options, selected),
		accum = 0,
		query = "",
		search_token = search_token,
	}
end

function DropdownController.update(ctx)
	local state = ctx.state
	local token = token_of(ctx)
	if not state then
		unfocus_search(token)
		return
	end
	if not searchable(state.ctrl) then
		return
	end
	if not TextEdit.is_focused(token) then

		if state.pick_pending then
			state.pick_pending = nil
			TextEdit.focus(token, state.query)
			press_cursor(ctx, state)
			return
		end
		ctx.close()
		return
	end
	local current = TextEdit.text()
	if current ~= state.query then
		state.query = current
		state.expanded = nil
		state.cursor = nil
		state.row_h = nil
		state.scroll = 0
		state.accum = 0
	end
end

local function trigger_box(ctx)
	local parts = ctx.state and ctx.state.parts
	return ctx.box or (parts and parts.box)
end

function DropdownController.handle_scroll(ctx, d)
	local state = ctx.state
	if not state then
		return
	end
	if not trigger_box(ctx) or state.ctrl.dropdown_grid then
		return
	end
	handle_keys(ctx, state, d.t or 0)
	local max_scroll = Dropdown.max_scroll(#visible_options(state.ctrl, state), state.row_h, state.cap)
	Scroll.wheel(d, state, max_scroll, 2)
	Scroll.clamp(state, max_scroll)
end

local function draw_card(d, ctx, state, box, z)
	local ctrl = state.ctrl
	if ctrl.dropdown_grid then
		local card_x, card_y, card_w, card_h = grid_rect(ctrl, box)

		CursorState.claim(d, "dropdown_grid_card", d:in_rect(card_x, card_y, card_w, card_h), z)

		local opts = grid_opts(ctrl)
		local grid = ctx.opts and ctx.opts.grid
		opts.styles = grid and grid.styles
		opts.selected_styles = grid and grid.selected_styles
		opts.card_styles = grid and grid.card_styles
		local clicked, value, option = DropdownGrid.draw(d, ctrl, card_x, card_y, z, Dropdown.options(ctrl), opts)
		if clicked and option.action then

			ctx.close()
			ctx.press_button({ action = option.action, browse = ctrl })
		elseif clicked then
			if ctrl.dropdown_grid.close_on_click then
				ctx.close()
			end
			ctx.edit(ctrl, value)
		end
		return clicked and true or false
	end

	local options = visible_options(ctrl, state)
	local search
	if searchable(ctrl) then

		state.search_ctrl = state.search_ctrl
			or {
				token = token_of(ctx),
				get = function()
					return query(state)
				end,
			}
		search = {
			ctrl = state.search_ctrl,
			focused = TextEdit.is_focused(token_of(ctx)),
			placeholder = ctrl.search_placeholder or (Dropdown.selected_label(ctrl)),
		}
	end

	local searching = query(state) ~= ""
	local selected_index, folded_text = selected_row(ctrl, options, searching)
	local pressed_index, pressed_search_box = Dropdown.draw_popup(
		d,
		box,
		options,
		z,
		state.scroll,
		not searching and collapsed_set(ctrl) or nil,
		selected_index,

		math.max(#Dropdown.options(ctrl), #options),
		state,
		search,
		ctx.opts,
		folded_text
	)
	if pressed_search_box then

		if ctx.press_textbox then
			ctx.press_textbox(state.search_ctrl, pressed_search_box, d.cx, d.cy)
		end
		return true
	end
	local option = pressed_index and options[pressed_index]
	if not option then
		return false
	end
	press_option(ctx, state, option)
	return true
end

function DropdownController.draw_popup(d, ctx, z)
	local state = ctx.state
	if not state then
		return
	end
	local box = trigger_box(ctx)
	if not box then
		return
	end

	local owner = d.claim_owner
	d.claim_owner = "popup"
	local took_press = draw_card(d, ctx, state, box, z)

	local on_card = d.hot_owner == "popup" or d.hot_owner_prev == "popup"
	d.claim_owner = owner

	if not took_press and state.shown and d.left_pressed and not on_card then
		unfocus_search(token_of(ctx))
		ctx.close()
	end
	state.shown = true
end

mod.hud_studio_dropdown_controller = DropdownController

return DropdownController
