---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_events_form then
	return mod.hud_studio_block_events_form
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Events = mod:core(mod.hud_studio_events, "blocks/events")
local SimpleAudio = mod:core(mod.hud_studio_simple_audio, "blocks/simple_audio")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local History = mod:core(mod.hud_studio_history, "document/history")
local FieldOptions = mod:core(mod.hud_studio_field_options, "hud/editor/forms/field_options")
local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")
local Bindings = mod:core(mod.hud_studio_form_bindings, "hud/editor/forms/bindings")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local Checkbox = mod:core(mod.hud_studio_checkbox_component, "hud/editor/elements/field/checkbox")
local EventActionRows = mod:core(mod.hud_studio_event_action_rows, "hud/editor/forms/event_action_rows")
local SoundLoggerRows = mod:core(mod.hud_studio_sound_logger_rows, "hud/editor/forms/sound_logger_rows")

local MAX_EVENTS = Events.MAX_EVENTS
local MAX_ACTIONS = Events.MAX_ACTIONS
local EDGE_DEFAULT = Events.EDGE_DEFAULT
local EDGE_HELD = Events.EDGE_HELD
local KIND_DEFAULT = Events.KIND_DEFAULT

local TRIGGER_TYPE = "operand"

local WHEN_MODES = { "conditions", "source", "controls", "signals", "code", "sound" }

local SIDE_WEIGHT = 1
local CENTRE_WEIGHT = 1.8
local HELD_WEIGHT = 0.8

local MATCH_WEIGHT = 0.8
local SOUND_NAME_WEIGHT = 1.8
local MUTE_WEIGHT = 0.4

local TIMING_LEVEL = 1
local ADD_ACTION_W = 150

local EDGE_TRUE = { value = "true", text = mod:localize("event_edge_true") }
local EDGE_FALSE = { value = "false", text = mod:localize("event_edge_false") }
local EDGE_CHANGES = { value = "changes", text = mod:localize("event_edge_changes") }
local EDGE_WHILE = { value = EDGE_HELD, text = mod:localize("event_edge_while") }

local EDGE_OPTIONS_ALL = { EDGE_TRUE, EDGE_FALSE, EDGE_CHANGES, EDGE_WHILE }
local EDGE_OPTIONS_HELD = { EDGE_WHILE }
local EDGE_OPTIONS_VALUE = { EDGE_CHANGES }

local MATCH_OPTIONS = {
	{ value = "exact", text = mod:localize("event_match_exact") },
	{ value = "start", text = mod:localize("event_match_start") },
	{ value = "end", text = mod:localize("event_match_end") },
	{ value = "contains", text = mod:localize("event_match_contains") },
	{ value = "pattern", text = mod:localize("event_match_pattern") },
}

local NO_EVENTS = {}
local NO_ACTIONS = {}

local SUMMARY_DETAIL_MAX = 18

local BARE_CHECKBOX = { styles = Checkbox.styles.bare } ---@type CheckboxOpts

---@type ButtonOpts
local BAR_REMOVE_OPTS = {
	icon = EditorIcons.draw_trash_icon,
	styles = {
		backing = { neutral = { color = { 0, 0, 0, 0 } }, hover = { color = { 255, 56, 56, 56 } } },
		outline = { neutral = false },
	},
}

local OPEN_KEY = "__hs_open_events"

---@type table<string, integer>
local open_event = mod:get(OPEN_KEY)
if type(open_event) ~= "table" then
	open_event = {}
end

---@param block Block
---@param index integer|nil  nil == none open
local function set_open_event(block, index)
	open_event[block.name] = index
	mod:set(OPEN_KEY, open_event, false)
end

---@param block Block
---@param index integer  the deleted event's
local function on_event_removed(block, index)
	local open = open_event[block.name]
	if open == index then
		set_open_event(block, nil)
	elseif open and open > index then
		set_open_event(block, open - 1)
	end
end

---@class BlockEventsForm
local BlockEventsForm = {}

---@param block Block
---@return FormControl
local function events_snapshot(block)
	return {
		rebinds = true,
		owner = block,
		get = function()
			return block.events or NO_EVENTS
		end,
		set = function(events)
			block.events = #events > 0 and History.copy(events) or nil
		end,
	}
end

---@param trigger table|nil
---@return string
local function trigger_mode(trigger)
	local kind = trigger and trigger.kind
	if kind == "code" or kind == "sound" then
		return kind
	elseif kind == "source" then
		return FieldOptions.source_mode(trigger.source)
	end
	return "conditions"
end

---@param record table|nil
---@return string
local function edge_of(record)
	return record and record.edge or EDGE_DEFAULT
end

---@param record table|nil
---@return boolean
local function is_held(record)
	return edge_of(record) == EDGE_HELD
end

---@param record table|nil
---@return boolean
local function sound_trigger(record)
	return record ~= nil and Events.sound_trigger(record)
end

---@param record table|nil
---@return boolean
local function value_trigger(record)
	local trigger = record and record.when
	return trigger ~= nil and trigger.kind == "source" and Bindings.source_primitive(trigger) ~= "boolean"
end

---@param record table|nil
---@param can fun(action: EventAction|nil): boolean
---@return boolean
local function any_action(record, can)
	local list = record and record.actions or NO_ACTIONS
	if #list == 0 then
		return can(nil)
	end
	for i = 1, #list do
		if can(list[i]) then
			return true
		end
	end
	return false
end

---@param record table|nil
---@return FormOption[]
local function edge_options(record)
	if value_trigger(record) then
		return EDGE_OPTIONS_VALUE
	end
	return any_action(record, Events.fires) and EDGE_OPTIONS_ALL or EDGE_OPTIONS_HELD
end

---@param record table|nil
local function sync_edge(record)
	if not record then
		return
	end

	if not sound_trigger(record) then
		local list = record.actions or NO_ACTIONS
		for i = 1, #list do
			if list[i].kind == "replay" then
				list[i].kind = Events.KIND_DEFAULT
			end
		end
	end
	if sound_trigger(record) then
		record.edge = nil
	elseif value_trigger(record) then
		record.edge = EDGE_CHANGES.value
	elseif not any_action(record, Events.fires) and any_action(record, Events.holds) then

		record.edge = EDGE_HELD
	end
end

---@param record table
---@param mode string  one of WHEN_MODES
local function set_trigger_mode(record, mode)
	local trigger = record.when or {}
	record.when = trigger
	if mode == "code" then
		trigger.kind = "code"
		if trigger.body == nil then
			trigger.body = ""
		end
	elseif mode == "sound" then
		trigger.kind = "sound"
	elseif FieldOptions.is_source_mode(mode) then
		trigger.kind = "source"

		if not trigger.source or FieldOptions.source_mode(trigger.source) ~= mode then
			trigger.source = FieldOptions.first_value(FieldOptions.sources(TRIGGER_TYPE, mode))
			trigger.field = FieldOptions.first_value(FieldOptions.fields(trigger.source, TRIGGER_TYPE))
		end
	else
		trigger.kind = "conditions"
		Visibility.ensure_conditions(trigger)
	end
	sync_edge(record)
end

---@param record table|nil
---@return boolean
local function delay_ignored(record)
	local edge = edge_of(record)
	return edge == EDGE_CHANGES.value
		or sound_trigger(record)
		or (edge == EDGE_TRUE.value and trigger_mode(record and record.when) == "signals")
end

---@param face string
---@param detail string  "" for none yet
---@param more integer
---@return string
local function summary_text(face, detail, more)
	local text = EventActionRows.face_text(face)
	if detail ~= "" then
		local shown = detail
		local clipped = mod.dl.utf8.clip(shown, SUMMARY_DETAIL_MAX)
		if clipped ~= shown then
			shown = clipped .. "..."
		end
		text = mod:localize("event_summary", text, shown)
	end
	if more > 0 then
		text = mod:localize("event_summary_more", text, more)
	end
	return text
end

---@param members FormControl[]
---@param hidden (fun(): boolean)|nil
---@return FormControl[]
local function split(members, hidden)
	members.hidden = hidden
	return members
end

---@param ctrl FormControl
---@param hidden (fun(): boolean)|nil
---@return FormControl[]
local function centre(ctrl, hidden)
	ctrl.weight = CENTRE_WEIGHT
	local spacer = Rows.tab_spacer
	return split({ spacer(SIDE_WEIGHT), ctrl, spacer(SIDE_WEIGHT), spacer(HELD_WEIGHT) }, hidden)
end

---@param level integer
---@param members FormControl[]
---@return FormControl[]
local function indented(level, members)
	members.indent = level
	return members
end

---@param ctrl FormControl
---@param members FormControl[]
---@return FormControl[]
local function hung(ctrl, members)
	members.hang = ctrl
	return members
end

---@param members FormControl[]
---@return FormControl[]
local function branch(members)
	members.branch = true
	return members
end

---@param block Block
---@param index integer
---@param snapshot FormControl  the events list's undo pair
---@return FormControl card
local function event_card(block, index, snapshot)
	local token = "block/event." .. index .. "."
	local field = "event_" .. index

	local function event()
		local events = block.events
		return events and events[index]
	end

	local function absent()
		return event() == nil
	end

	local function when()
		local record = event()
		return record and record.when
	end

	local function actions()
		local record = event()
		return record and record.actions or NO_ACTIONS
	end

	---@type FormControl
	local event_snapshot = {
		rebinds = true,
		owner = block,
		get = event,
		set = function(record)
			if block.events and block.events[index] then
				block.events[index] = History.copy(record)
			end
		end,
	}

	local function mode_get()
		return trigger_mode(when())
	end

	local function edge_get()
		return edge_of(event())
	end

	local function held()
		return is_held(event())
	end

	local function sync()
		sync_edge(event())
	end

	local function set_mode(mode)
		local record = event()
		if record then
			set_trigger_mode(record, mode)
		end
	end

	local function seconds(key, label_key, disabled)
		return EventActionRows.numeric(
			token,
			event,
			event,
			key,
			label_key,
			EventActionRows.SECONDS,
			EventActionRows.TIMING_WEIGHT,
			disabled
		)
	end

	local card = {

		gap = 0,
		hidden = absent,
		folded = function()
			return open_event[block.name] ~= index
		end,

		toggle_fold = function()
			set_open_event(block, open_event[block.name] ~= index and index or nil)
		end,

		dimmed = function()
			local record = event()
			return record ~= nil and record.off == true
		end,
		enabled = Control.checkbox({
			checkbox_opts = BARE_CHECKBOX,
			rebinds = true,
			tooltip = { id = "event_enabled_tooltip" },
			get = function()
				local record = event()
				return record ~= nil and not record.off
			end,
			set = function(on)
				local record = event()
				if record then
					record.off = (not on) or nil
				end
			end,
		}),
		remove = Control.button({
			field = field .. "/remove",
			action = "apply_field",
			text = "",
			button_opts = BAR_REMOVE_OPTS,
			tooltip = { id = "event_delete_tooltip" },
			undo_snapshot = snapshot,
			rebinds = true,
			get = function()
				return #(block.events or NO_EVENTS)
			end,
			press_value = function()
				return #(block.events or NO_EVENTS) - 1
			end,
			set = function()
				local events = block.events
				if events and events[index] then
					table.remove(events, index)
					on_event_removed(block, index)
				end
			end,
		}),
	}

	local mode = Rows.mode_dropdown(WHEN_MODES, mode_get, set_mode, true)
	mode.label = mod:localize("field_label_event_when")
	mode.weight = SIDE_WEIGHT

	local edge = Control.dropdown({
		weight = SIDE_WEIGHT,
		label = mod:localize("field_label_event_edge"),
		tooltip = { id = "event_edge_tooltip" },

		rebinds = true,
		options = function()
			return edge_options(event())
		end,
		get = edge_get,
		set = function(value)
			local record = event()
			if record then
				record.edge = value ~= EDGE_DEFAULT and value or nil
			end
		end,
	})

	local function source_mode_hidden()
		return not FieldOptions.is_source_mode(mode_get())
	end

	local function mode_hidden(name)
		return function()
			return mode_get() ~= name
		end
	end

	local source_controls = Rows.source_controls({ get = when, ensure = when }, TRIGGER_TYPE, mode_get)
	for i = 1, #source_controls do
		local write = source_controls[i].set
		source_controls[i].set = function(value)
			write(value)
			sync()
		end
	end

	source_controls[1].label = nil

	local function rules()
		local trigger = when()
		if not trigger then
			return nil
		end
		if trigger.kind == "sound" then

			return trigger.conditions or Visibility.ensure_conditions(trigger)
		end
		return trigger.kind == "conditions" and trigger.conditions or nil
	end

	local conditions = Control.conditions({
		field = field,
		cb_spec = rules,
		cb_event = index,
		get = rules,
	})

	local sound_gate = Control.conditions({
		field = field,
		label = mod:localize("field_label_event_only_when"),
		cb_spec = rules,
		cb_event = index,
		get = rules,
	})

	local code = Rows.ide_button({
		field = field .. "/code",
		ide_block_event = index,
		error = function()
			return block.binding_error and block:binding_error(nil, "event/" .. index)
		end,
	})

	local sound_match = Control.dropdown({
		weight = MATCH_WEIGHT,
		tooltip = { id = "event_match_tooltip" },
		rebinds = true,
		options = MATCH_OPTIONS,
		get = function()
			local trigger = when()
			return trigger and trigger.match or SimpleAudio.MATCH_DEFAULT
		end,
		set = function(value)
			local trigger = when()
			if trigger then
				trigger.match = value ~= SimpleAudio.MATCH_DEFAULT and value or nil
			end
		end,
	})
	local sound_pattern = Control.text({
		weight = SOUND_NAME_WEIGHT,
		tooltip = { id = "event_when_sound_tooltip" },
		token = token .. "when.pattern",
		rebinds = true,
		get = function()
			local trigger = when()
			return trigger and trigger.pattern or ""
		end,
		set = function(value)
			local trigger = when()
			if trigger then
				trigger.pattern = value ~= "" and value or nil
			end
		end,
	})
	local sound_mute = Control.checkbox({
		weight = MUTE_WEIGHT,
		label = mod:localize("field_label_event_mute"),
		tooltip = { id = "field_label_event_mute_tooltip" },
		rebinds = true,
		get = function()
			local trigger = when()
			return trigger ~= nil and trigger.mute == true
		end,
		set = function(on)
			local trigger = when()
			if trigger then
				trigger.mute = on or nil
			end
		end,
	})

	local sound_stop = Control.text({
		label = mod:localize("field_label_event_stop"),
		tooltip = { id = "event_when_stop_tooltip" },
		token = token .. "when.stop",
		rebinds = true,
		get = function()
			local trigger = when()
			return trigger and trigger.stop or ""
		end,
		set = function(value)
			local trigger = when()
			if trigger then
				trigger.stop = value ~= "" and value or nil
			end
		end,
	})

	---@type EventCardHandle
	local handle = {
		block = block,
		token = token,
		field = field,
		event = event,
		actions = actions,
		held = held,
		sound_trigger = function()
			return sound_trigger(event())
		end,
		sync_edge = sync,
		snapshot = event_snapshot,
	}

	local add_action_row = { trunk = true }
	local add_action = Control.button({
		width = ADD_ACTION_W,
		pack_left = true,
		field = field .. "/action/add",
		action = "apply_field",
		text = mod:localize("event_action_add"),
		tooltip = { id = "event_action_add_tooltip" },
		undo_snapshot = event_snapshot,
		rebinds = true,
		get = function()
			return #actions()
		end,
		press_value = function()
			return #actions() + 1
		end,
		set = function()
			local record = event()
			if record then

				record.actions = record.actions or {}
				if #record.actions == 0 then
					record.actions[1] = { kind = KIND_DEFAULT }
				end
				record.actions[#record.actions + 1] = { kind = KIND_DEFAULT }
				sync_edge(record)
			end
		end,
	})

	local delay = seconds("delay", "field_label_event_delay", function()
		return delay_ignored(event())
	end)
	delay.weight = HELD_WEIGHT

	local linger = seconds("linger", "field_label_event_linger", function()
		return not held()
	end)
	local cooldown = seconds("cooldown", "field_label_event_cooldown", held)

	card.run_hidden = Control.checkbox({
		checkbox_opts = BARE_CHECKBOX,
		on_text = mod:localize("event_run_hidden_on"),
		off_text = mod:localize("event_run_hidden_off"),
		tooltip = { id = "field_label_event_run_hidden_tooltip" },
		get = function()
			local record = event()
			return record ~= nil and record.run_hidden == true
		end,
		set = function(on)
			local record = event()
			if record then
				record.run_hidden = on or nil
			end
		end,
	})

	local sound_hidden = mode_hidden("sound")

	local function trigger_line(ctrl, hidden)
		ctrl.weight = CENTRE_WEIGHT
		return split({ mode, ctrl, edge, delay }, hidden)
	end

	card.rows = {

		trigger_line(source_controls[1], source_mode_hidden),
		trigger_line(conditions, mode_hidden("conditions")),
		trigger_line(code, mode_hidden("code")),
		split({ mode, sound_match, sound_pattern, sound_mute }, sound_hidden),

		hung(sound_match, split({ sound_gate }, sound_hidden)),
		hung(sound_match, split({ sound_stop }, sound_hidden)),
		centre(source_controls[2], source_mode_hidden),

		branch(indented(TIMING_LEVEL, { linger, cooldown, inset = EventActionRows.DETAIL_INSET })),
	}

	local first_face, first_detail = nil, nil
	for action_index = 1, MAX_ACTIONS do
		local face, detail = EventActionRows.append(card.rows, handle, action_index)
		first_face, first_detail = first_face or face, first_detail or detail
	end
	add_action_row[1] = add_action
	card.rows[#card.rows + 1] = split(add_action_row, function()
		return #actions() >= MAX_ACTIONS
	end)

	local memo_face, memo_detail, memo_more, memo_title = nil, nil, nil, nil
	card.title = function()
		local face, detail, more = first_face(), first_detail(), math.max(#actions() - 1, 0)
		if face ~= memo_face or detail ~= memo_detail or more ~= memo_more then
			memo_face, memo_detail, memo_more = face, detail, more
			memo_title = summary_text(face, detail, more)
		end
		return memo_title
	end

	return Control.event_card(card)
end

---@param block Block
---@return table[] rows
function BlockEventsForm.rows(block)

	SimpleAudio.refresh_listings()
	EventActionRows.refresh()

	local snapshot = events_snapshot(block)

	local function count()
		return #(block.events or NO_EVENTS)
	end

	local missing_text = mod:localize("event_simple_audio_note")
	local missing = Control.note({
		wrap = true,
		hidden = function()
			return SimpleAudio.available() or #SimpleAudio.required_mods(block.events) == 0
		end,
		value = function()
			return missing_text
		end,
	})

	local rows = {}
	SoundLoggerRows.append(rows)
	rows[#rows + 1] = missing
	for index = 1, MAX_EVENTS do
		rows[#rows + 1] = event_card(block, index, snapshot)
	end

	rows[#rows + 1] = Control.button({

		lead = C.PANEL.FIELD_GAP,
		gap = 0,
		field = "events/add",
		action = "apply_field",
		text = mod:localize("event_add"),
		tooltip = { id = "event_add_tooltip" },
		undo_snapshot = snapshot,
		rebinds = true,
		disabled = function()
			return count() >= MAX_EVENTS
		end,
		get = count,
		press_value = function()
			return count() + 1
		end,

		set = function()
			local trigger = { kind = "conditions" }
			Visibility.ensure_conditions(trigger)
			block.events = block.events or {}
			block.events[#block.events + 1] = { when = trigger, actions = { { kind = KIND_DEFAULT } } }

			set_open_event(block, #block.events)
		end,
	})

	return rows
end

mod.hud_studio_block_events_form = BlockEventsForm

return BlockEventsForm
