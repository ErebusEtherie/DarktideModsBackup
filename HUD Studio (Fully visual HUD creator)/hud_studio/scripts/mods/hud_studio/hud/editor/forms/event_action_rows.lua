---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_event_action_rows then
	return mod.hud_studio_event_action_rows
end

local Events = mod:core(mod.hud_studio_events, "blocks/events")
local SimpleAudio = mod:core(mod.hud_studio_simple_audio, "blocks/simple_audio")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local Session = mod:core(mod.hud_studio_session, "document/session")

local OWN_MOD = "hud_studio"
local KIND_DEFAULT = Events.KIND_DEFAULT

local DETAIL_INSET = 40
local DETAIL_STEM_INSET = 34

local PICKER_WEIGHT = 8
local PLAY_WEIGHT = 1
local PLAY_GLYPH = mod.dl.icons.icons.caret_right

local TIMING_WEIGHT = 1

local REMOVE_OPTS = { icon = EditorIcons.draw_trash_icon }

local FACE_RANDOM = "random"
local ACTION_OPTIONS = {
	{ value = "audio", text = mod:localize("event_action_audio") },
	{ value = FACE_RANDOM, text = mod:localize("event_action_random") },
	{ value = "wwise", text = mod:localize("event_action_wwise") },
	{ value = "silence", text = mod:localize("event_action_silence") },
}

local SOUND_ACTION_OPTIONS = {
	ACTION_OPTIONS[1],
	ACTION_OPTIONS[2],
	ACTION_OPTIONS[3],
	ACTION_OPTIONS[4],
	{ value = "replay", text = mod:localize("event_action_replay") },
}
local ACTION_TEXT = {}
for i = 1, #SOUND_ACTION_OPTIONS do
	ACTION_TEXT[SOUND_ACTION_OPTIONS[i].value] = SOUND_ACTION_OPTIONS[i].text
end

---@type FieldNumberSpec
local VOLUME_NUMBER =
	{ default = SimpleAudio.VOLUME_DEFAULT, step = 5, max = SimpleAudio.VOLUME_MAX, decimals = 0, unit = "%" }

local VOLUME_MODES = {
	{ value = "fixed", text = mod:localize("field_mode_fixed") },
	{ value = "variable", text = mod:localize("field_mode_variable") },
}
local NO_OPTIONS = {}

local LOOP_GAPLESS, LOOP_RETRIGGER, LOOP_CUSTOM, LOOP_OFF = "gapless", "retrigger", "custom", "off"
local LOOP_OPTIONS = {
	{ value = LOOP_GAPLESS, text = mod:localize("event_loop_gapless") },
	{ value = LOOP_RETRIGGER, text = mod:localize("event_loop_retrigger") },
	{ value = LOOP_CUSTOM, text = mod:localize("event_loop_custom") },
	{ value = LOOP_OFF, text = mod:localize("event_loop_off") },
}
local RANDOM_LOOP_OPTIONS = { LOOP_OPTIONS[3], LOOP_OPTIONS[4] }

local REPEAT_FALLBACK = 1

---@type FieldNumberSpec
local SECONDS_NUMBER = { default = 0, step = 0.1, max = 600, decimals = 2, unit = "s" }
---@type FieldNumberSpec
local FADE_NUMBER = { default = 0, step = 0.05, max = 10, decimals = 2, unit = "s" }

---@type FieldNumberSpec
local REPEAT_NUMBER = { default = 0, step = 0.01, max = 600, decimals = 3, unit = "s" }

---@class EventCardHandle
---@field block Block
---@field token string  the stem of the card's text tokens ("block/event.<i>.")
---@field field string  the stem of the card's control fields ("event_<i>")
---@field event fun(): table|nil  the event record
---@field actions fun(): EventAction[]  its actions, never nil
---@field held fun(): boolean  whether the event runs While its trigger holds
---@field sound_trigger fun(): boolean  whether its trigger is a game sound
---@field sync_edge fun()  re-picks the stored edge after a write that can change what is offered
---@field snapshot FormControl  the whole event as one undo pair

---@class EventActionRows
local EventActionRows = {
	DETAIL_INSET = DETAIL_INSET,
	---@type FieldNumberSpec
	SECONDS = SECONDS_NUMBER,
	TIMING_WEIGHT = TIMING_WEIGHT,
}

---@type string[]|nil
local audio_mods_cache = nil

local function audio_mods()
	if not audio_mods_cache then
		local File = mod.dl.file
		audio_mods_cache = { OWN_MOD }
		local enabled_mods = mod.dl.mods.enabled()
		for i = 1, #enabled_mods do
			local name = enabled_mods[i]:get_name()
			if name ~= OWN_MOD and File.is_dir(File.mods(name .. "/audio")) then
				audio_mods_cache[#audio_mods_cache + 1] = name
			end
		end
	end
	return audio_mods_cache
end

function EventActionRows.refresh()
	audio_mods_cache = nil
end

---@param mod_name string
---@param random_pick boolean
---@return table[]
local function audio_listing(mod_name, random_pick)
	return random_pick and SimpleAudio.folders(mod_name) or SimpleAudio.files(mod_name)
end

---@param mod_name string
---@param random_pick boolean
---@param options FormOption[]  appended to
---@param stored string
---@return boolean found  whether `stored` was among them
local function append_audio_leaves(mod_name, random_pick, options, stored)
	local found = false
	local count = #options
	local list = audio_listing(mod_name, random_pick)
	for i = 1, #list do
		local value, text
		if random_pick then
			local name = list[i].folder
			local shown = name == "" and mod:localize("event_folder_top") or (name .. "/")
			value = SimpleAudio.join(mod_name, SimpleAudio.random_path(name))
			text = mod:localize("event_folder_count", shown, list[i].count)
		else
			value, text = SimpleAudio.join(mod_name, list[i]), list[i]
		end

		local selected = not random_pick and text:match("[^/]+$") or nil
		options[#options + 1] = { value = value, text = text, child = true, selected = selected }
		found = found or value == stored
	end

	if #options == count then
		local key = SimpleAudio.available() and "event_files_none" or "event_simple_audio_missing"
		options[#options + 1] = { value = false, text = mod:localize(key), disabled = true, child = true }
	end
	return found
end

---@param stored_file fun(): string  the action's file; "" for none
---@param random_pick fun(): boolean
---@return fun(): FormOption[]
local function audio_tree_options(stored_file, random_pick)
	local memo = { lists = {} }
	return function()
		local mods = audio_mods()
		local stored, random = stored_file(), random_pick()
		local fresh = memo.options ~= nil and memo.mods == mods and memo.stored == stored and memo.random == random
		for i = 1, #mods do
			fresh = fresh and memo.lists[i] == audio_listing(mods[i], random)
		end
		if fresh then
			return memo.options
		end
		local options = {}
		local found = stored == ""
		for i = 1, #mods do
			memo.lists[i] = audio_listing(mods[i], random)
			options[#options + 1] = { value = mods[i], text = mods[i], group = true }
			found = append_audio_leaves(mods[i], random, options, stored) or found
		end

		if not found then
			local _, path = SimpleAudio.split(stored)
			table.insert(options, 1, { value = stored, text = mod:localize("image_file_missing", path) })
		end
		memo.mods, memo.stored, memo.random, memo.options = mods, stored, random, options
		return options
	end
end

---@param token string  the stem of its text token: the event's, or one action's
---@param carrier fun(): table|nil  the record to read
---@param ensure fun(): table|nil   ...and to write, allocated
---@param key string
---@param label_key string
---@param number FieldNumberSpec
---@param weight number?  its share of the line
---@param disabled (fun(): boolean)|nil
---@return FormControl
function EventActionRows.numeric(token, carrier, ensure, key, label_key, number, weight, disabled)
	local default = number.default
	return Control.numeric({
		label = mod:localize(label_key),
		tooltip = { id = label_key .. "_tooltip" },
		weight = weight,
		disabled = disabled,
		token = token .. key,
		step = number.step,
		min = 0,
		max = number.max,
		decimals = number.decimals,
		unit = number.unit,
		get = function()
			local record = carrier()
			return (record and record[key]) or default
		end,
		set = function(value)
			local record = ensure()
			if record then
				record[key] = value ~= default and value or nil
			end
		end,
	})
end
local numeric = EventActionRows.numeric

---@param face string
---@return string
function EventActionRows.face_text(face)
	return ACTION_TEXT[face] or face
end

---@param block Block
---@param token string
---@param action fun(): EventAction|nil
---@param ensure_action fun(): EventAction|nil
---@return FormControl[]
local function volume_controls(block, token, action, ensure_action)

	local volume_memo = { revision = nil, options = NO_OPTIONS }
	---@return FormOption[]
	local function volume_variable_options()
		local revision = Session.revision()
		if volume_memo.revision ~= revision then
			local options = {}
			local variables = block.variables or NO_OPTIONS
			for i = 1, #variables do
				local variable = variables[i]
				if variable.type == "number" then
					options[#options + 1] = { value = variable.id, text = variable.label or variable.id }
				end
			end
			volume_memo.revision, volume_memo.options = revision, options
		end
		return volume_memo.options
	end

	local volume = numeric(token, action, ensure_action, "volume", "field_label_event_volume_value", VOLUME_NUMBER)
	local function volume_read()
		local record = action()
		return record and record.volume_read
	end
	local volume_mode = Control.dropdown({
		label = mod:localize("field_label_event_volume"),
		tooltip = { id = "field_label_event_volume_mode_tooltip" },
		rebinds = true,
		options = VOLUME_MODES,
		get = function()
			return volume_read() and "variable" or "fixed"
		end,

		set = function(mode)
			local record = ensure_action()
			if record then
				record.volume_read = mode == "variable"
						and { kind = "variable", variable = (volume_variable_options()[1] or NO_OPTIONS).value }
					or nil
			end
		end,
	})

	volume.hidden = volume_read
	volume.absorb_hidden_next = true
	local volume_variable = Control.dropdown({
		label = "",
		tooltip = { id = "variable_read_tooltip" },
		rebinds = true,
		absorb_hidden_prev = true,
		options = volume_variable_options,
		hidden = function()
			return not volume_read()
		end,
		get = function()
			local read = volume_read()
			return read and read.variable
		end,
		set = function(id)
			local read = volume_read()
			if read then
				read.variable = id
			end
		end,
	})
	return { volume_mode, volume, volume_variable }
end

---@param rows table[]
---@param card EventCardHandle
---@param action_index integer
---@return fun(): string face    what the Action dropdown shows
---@return fun(): string detail  the file, folder or sound it names; "" for none yet
function EventActionRows.append(rows, card, action_index)
	local block, event, actions, held, sync_edge = card.block, card.event, card.actions, card.held, card.sync_edge
	local action_token = card.token .. "action." .. action_index .. "."
	local action_field = card.field .. "/action." .. action_index

	local function action()
		return actions()[action_index]
	end

	local function ensure_action()
		local record = event()
		if not record then
			return nil
		end
		record.actions = record.actions or {}
		if action_index == 1 then
			record.actions[1] = record.actions[1] or { kind = KIND_DEFAULT }
		end
		return record.actions[action_index]
	end

	local function absent_action()
		return action_index > 1 and action() == nil
	end

	local function kind_get()
		local record = action()
		return record and record.kind or KIND_DEFAULT
	end

	local function random()
		local record = action()
		return record ~= nil and kind_get() == "audio" and SimpleAudio.is_random(record.file)
	end

	local function face_get()
		return random() and FACE_RANDOM or kind_get()
	end

	local function audio_hidden()
		return kind_get() ~= "audio"
	end

	local function file_parts()
		local record = action()
		return SimpleAudio.split(record and record.file)
	end

	local function set_file(record, mod_name, path)
		local file = SimpleAudio.join(mod_name, path)
		record.file = file ~= "" and file or nil
	end

	local function detail_get()
		local face = face_get()
		local record = action()
		if face == "wwise" then
			return record and record.sound or ""
		elseif face == "silence" then
			return record and record.pattern or ""
		elseif face == "replay" then
			return ""
		end
		local _, path = file_parts()
		if face == FACE_RANDOM then
			local folder = SimpleAudio.folder_of(path)
			return folder == "" and mod:localize("event_folder_top") or (folder .. "/")
		end
		return path
	end

	local function text(key, label_key, tooltip_key, weight)
		return Control.text({
			weight = weight,
			label = mod:localize(label_key),
			tooltip = { id = tooltip_key },
			token = action_token .. key,
			get = function()
				local record = action()
				return record and record[key] or ""
			end,
			set = function(value)
				local record = ensure_action()
				if record then
					record[key] = value ~= "" and value or nil
				end
			end,
		})
	end

	local test = Control.button({
		field = action_field .. "/test",
		weight = PLAY_WEIGHT,
		text = PLAY_GLYPH,
		tooltip = { id = "event_test_tooltip" },
		on_click = function()
			local record = action()
			if record then
				Events.fire({ actions = { record } }, block._env and rawget(block._env, "__hud_studio_variables"))
			end
		end,
	})

	local kind = Control.dropdown({
		weight = 4.4,

		rebinds = true,

		undo_snapshot = card.snapshot,
		options = function()
			return card.sound_trigger() and SOUND_ACTION_OPTIONS or ACTION_OPTIONS
		end,
		get = face_get,
		set = function(face)
			local record = ensure_action()
			if not record then
				return
			end

			local was_random = SimpleAudio.is_random(record.file)
			record.kind = face == FACE_RANDOM and "audio" or face

			if face == "replay" then
				record.wait, record.every = nil, nil
			end
			if record.kind == "audio" and (face == FACE_RANDOM) ~= was_random then

				local mod_name, path = file_parts()
				local folder = SimpleAudio.folder_of(path)
				if face == FACE_RANDOM then
					set_file(record, mod_name, SimpleAudio.random_path(folder))
				else
					set_file(record, mod_name, "")
				end
			end
			sync_edge()
		end,
	})

	local remove = Control.button({
		field = action_field .. "/remove",
		action = "apply_field",
		weight = PLAY_WEIGHT,
		text = "",
		button_opts = REMOVE_OPTS,
		tooltip = { id = "event_action_delete_tooltip" },
		undo_snapshot = card.snapshot,
		rebinds = true,
		hidden = function()
			return #actions() < 2
		end,
		get = function()
			return #actions()
		end,
		press_value = function()
			return #actions() - 1
		end,
		set = function()
			local list = actions()
			if list[action_index] then
				table.remove(list, action_index)
				sync_edge()
			end
		end,
	})

	local volume_line = volume_controls(block, action_token, action, ensure_action)

	local function stored_file()
		local record = action()
		return record and record.file or ""
	end
	local function audio_picker(label_key, tooltip_key)
		return Control.dropdown({
			weight = PICKER_WEIGHT,

			absorb_hidden_next = true,
			label = mod:localize(label_key),
			searchable = true,
			tooltip = { id = tooltip_key },
			options = audio_tree_options(stored_file, random),
			get = stored_file,
			set = function(file)
				local record = ensure_action()
				if record and type(file) == "string" then
					record.file = file ~= "" and file or nil
				end
			end,
		})
	end
	local audio_file = audio_picker("field_label_event_file", "event_file_tooltip")
	local audio_folder = audio_picker("field_label_event_subfolder", "event_subfolder_tooltip")

	local sound = text("sound", "field_label_event_sound", "event_sound_tooltip", PICKER_WEIGHT)
	sound.input_opts = { placeholder = mod:localize("event_sound_placeholder") }
	sound.absorb_hidden_next = true

	local pattern = text("pattern", "field_label_event_pattern", "event_pattern_tooltip", PICKER_WEIGHT + PLAY_WEIGHT)
	pattern.input_opts = { placeholder = mod:localize("event_sound_placeholder") }
	pattern.absorb_hidden_next = true

	local function loop_mode()
		local record = action()
		if Events.repeats(record) then
			return LOOP_CUSTOM
		end
		if random() or (record and record.loop == false) then
			return LOOP_OFF
		end
		return (record and record.loop == "retrigger") and LOOP_RETRIGGER or LOOP_GAPLESS
	end
	local loop = Control.dropdown({
		label = mod:localize("field_label_event_loop"),
		tooltip = { id = "field_label_event_loop_tooltip" },

		rebinds = true,
		undo_snapshot = card.snapshot,
		options = function()
			return random() and RANDOM_LOOP_OPTIONS or LOOP_OPTIONS
		end,
		hidden = function()
			return not held() or audio_hidden()
		end,
		get = loop_mode,
		set = function(mode)
			local record = ensure_action()
			if not record then
				return
			end

			if mode == LOOP_OFF then
				record.loop = false
			elseif mode == LOOP_RETRIGGER then
				record.loop = "retrigger"
			else
				record.loop = nil
			end
			if mode ~= LOOP_CUSTOM then
				record.every = nil
			elseif not Events.repeats(record) then

				local length = SimpleAudio.length(record)
				record.every = length and math.floor(length * 1000 + 0.5) / 1000 or REPEAT_FALLBACK
			end
		end,
	})
	volume_line[#volume_line + 1] = loop
	local fade_out = numeric(action_token, action, ensure_action, "fade_out", "field_label_event_fade_out", FADE_NUMBER)

	local wait = numeric(
		action_token,
		action,
		ensure_action,
		"wait",
		"field_label_event_wait",
		SECONDS_NUMBER,
		TIMING_WEIGHT,
		function()
			local record = action()
			return not Events.fires(record) or (held() and Events.held_in_window(record))
		end
	)
	wait.rebinds = true
	local every = numeric(
		action_token,
		action,
		ensure_action,
		"every",
		"field_label_event_every",
		REPEAT_NUMBER,
		TIMING_WEIGHT,
		function()
			local record = event()
			return not (held() or (record ~= nil and Events.stop_name(record) ~= nil))
		end
	)
	every.rebinds = true

	local function timing_line()
		local record = action()
		if not Events.fires(record) or kind_get() == "replay" then
			return nil
		end
		if held() then
			if kind_get() ~= "audio" then
				return "repeat"
			end
			local mode = loop_mode()
			if mode == LOOP_CUSTOM then
				return "custom"
			elseif mode == LOOP_OFF then
				return random() and "delay" or "fade"
			end
			return nil
		end
		local record_event = event()
		return (record_event and Events.stop_name(record_event)) and "repeat" or "delay"
	end
	local function timing_hidden(name)
		return function()
			return timing_line() ~= name
		end
	end

	local function line(level, members, hidden)
		members.indent = level
		members.inset = level > 0 and DETAIL_INSET or nil
		members.stem_inset = level > 0 and DETAIL_STEM_INSET or nil
		members.hidden = function()
			return absent_action() or (hidden ~= nil and hidden())
		end
		return members
	end

	local remove_gutter = { remove }
	local function head(members, face, unlabelled)
		local head_line = line(0, members, function()
			return face_get() ~= face
		end)
		head_line.branch = true
		head_line.unlabelled = unlabelled

		head_line.gutter = remove_gutter
		head_line.trunk = true
		rows[#rows + 1] = head_line
	end
	head({ kind, audio_file, test }, "audio")
	head({ kind, audio_folder, test }, FACE_RANDOM)
	head({ kind, sound, test }, "wwise")
	head({ kind, pattern }, "silence")
	head({ kind }, "replay", true)
	rows[#rows + 1] = line(1, volume_line, audio_hidden)
	rows[#rows + 1] = line(1, { wait, every, fade_out }, timing_hidden("custom"))
	rows[#rows + 1] = line(1, { fade_out }, timing_hidden("fade"))
	rows[#rows + 1] = line(1, { wait, every }, timing_hidden("repeat"))
	rows[#rows + 1] = line(1, { wait }, timing_hidden("delay"))

	return face_get, detail_get
end

mod.hud_studio_event_action_rows = EventActionRows

return EventActionRows
