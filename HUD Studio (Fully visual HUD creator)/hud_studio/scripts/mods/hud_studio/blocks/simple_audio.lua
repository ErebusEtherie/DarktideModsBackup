---@class mod : DMFMod
local mod = get_mod("hud_studio")

if mod.hud_studio_simple_audio then
	return mod.hud_studio_simple_audio
end

local Promise = require("scripts/foundation/utilities/promise")
local File = mod.dl.file

local OWN_MOD = "hud_studio"
local AUDIO_ROOT = "mods/%s/audio/"
local ROOTED_PATTERN = "^mods/([^/]+)/audio/(.*)$"

local VOLUME_DEFAULT = 100

local ORPHAN_SECONDS = 0.5

---@class SimpleAudio
local SimpleAudio = {}

SimpleAudio.VOLUME_DEFAULT = VOLUME_DEFAULT
SimpleAudio.VOLUME_MAX = 400

---@return table|nil
local function simple_audio_mod()
	local audio_mod = get_mod("SimpleAudio")
	if audio_mod and audio_mod.play_file and audio_mod:is_enabled() then
		return audio_mod
	end
	return nil
end

---@return boolean
function SimpleAudio.available()
	return simple_audio_mod() ~= nil
end

---@param file string|nil
---@return string mod_name
---@return string path
function SimpleAudio.split(file)
	local path = type(file) == "string" and file or ""
	local mod_name, inner = path:match(ROOTED_PATTERN)
	if mod_name then
		return mod_name, inner
	end
	return OWN_MOD, path
end

---@param mod_name string
---@param path string
---@return string
function SimpleAudio.join(mod_name, path)
	if mod_name == OWN_MOD then
		return path
	end
	return AUDIO_ROOT:format(mod_name) .. path
end

local RANDOM_SEGMENT = "*"

local AUDIO_EXTENSIONS = {
	mp3 = true,
	ogg = true,
	wav = true,
	flac = true,
	opus = true,
	m4a = true,
	aac = true,
	wma = true,
}

---@param path string
---@return boolean
local function is_audio_file(path)
	local extension = path:match("%.([^./\\]+)$")
	return extension ~= nil and AUDIO_EXTENSIONS[extension:lower()] == true
end

---@param file string|nil
---@return boolean
function SimpleAudio.is_random(file)
	return type(file) == "string" and (file == RANDOM_SEGMENT or file:sub(-2) == "/" .. RANDOM_SEGMENT)
end

---@param path string
---@return string
function SimpleAudio.folder_of(path)
	return path:match("^(.*)/[^/]*$") or ""
end

---@param folder string
---@return string
function SimpleAudio.random_path(folder)
	return folder == "" and RANDOM_SEGMENT or (folder .. "/" .. RANDOM_SEGMENT)
end

---@class AudioPool
---@field files string[]   the folder's audio files, as paths to hand SimpleAudio
---@field last integer?    the one picked last
---@field streak integer?  how many times running `last` has been picked

---@type table<string, AudioPool>
local pools = {}

local MAX_STREAK = 2

---@param audio_mod table
---@param pattern string  the random path, in its `mods/...` form
---@return string|nil
local function pick(audio_mod, pattern)
	local pool = pools[pattern]
	if not pool then
		pool = { files = {} }

		local matched, result = pcall(audio_mod.glob, pattern)
		if matched then
			local found = result:list()
			for i = 1, #found do
				if is_audio_file(found[i]) then
					pool.files[#pool.files + 1] = found[i]
				end
			end
		end
		pools[pattern] = pool
	end
	local count = #pool.files
	if count == 0 then
		return nil
	end
	local index = 1
	if count > 1 then
		local exclude = (pool.streak or 0) >= MAX_STREAK and pool.last or nil

		index = math.random(exclude and (count - 1) or count)
		if exclude and index >= exclude then
			index = index + 1
		end
	end
	pool.streak = index == pool.last and (pool.streak or 0) + 1 or 1
	pool.last = index
	return pool.files[index]
end

---@type table<string, string>
local versioned = {}

---@param path string
---@return string
local function versioned_path(path)
	local result = versioned[path]
	if not result then
		local folder, name = path:match("^(.*/)([^/]*)$")
		local disk_path = File.mods(path:sub(#"mods/" + 1))
		local size = File.size(disk_path)
		local modified = size and File.modified(disk_path)
		result = (folder and size) and string.format("%s~v%d_%.0f/../%s", folder, size, modified or 0, name) or path
		versioned[path] = result
	end
	return result
end

---@param audio_mod table
---@param action EventAction
---@return string|nil
local function virtual_path(audio_mod, action)
	local mod_name, path = SimpleAudio.split(action.file)
	if path == "" then
		return nil
	end
	local rooted = AUDIO_ROOT:format(mod_name) .. path
	if SimpleAudio.is_random(path) then
		local picked = pick(audio_mod, rooted)
		return picked and versioned_path(picked)
	end
	return versioned_path(rooted)
end

function SimpleAudio.refresh()
	versioned = {}
	SimpleAudio.refresh_listings()
end

---@param action EventAction
---@param values table<string, any>|nil  the block's variable values
---@return number
function SimpleAudio.volume(action, values)
	local read = action.volume_read
	local value = read and values and values[read.variable]
	if type(value) == "number" then
		return math.max(0, math.min(SimpleAudio.VOLUME_MAX, value))
	end
	return action.volume or VOLUME_DEFAULT
end

local PLAYBACK = { audio_type = "sfx", volume = VOLUME_DEFAULT }

---@param action EventAction
---@param values table<string, any>|nil  the block's variable values
---@param playing any[]|nil  ids of the playbacks still going, kept by the caller
---@return boolean played
function SimpleAudio.play(action, values, playing)
	local audio_mod = simple_audio_mod()
	local path = audio_mod and virtual_path(audio_mod, action)
	if not path then
		return false
	end
	PLAYBACK.volume = SimpleAudio.volume(action, values)
	local called, play_id = pcall(audio_mod.play_file, path, PLAYBACK)
	local played = called and play_id ~= false
	if played and playing then

		local kept = 0
		for i = 1, #playing do
			local id = playing[i]
			if audio_mod.is_file_playing and audio_mod.is_file_playing(id) then
				kept = kept + 1
				playing[kept] = id
			end
		end
		for i = #playing, kept + 1, -1 do
			playing[i] = nil
		end
		playing[kept + 1] = play_id
	end
	return played
end

---@param playing any[]
---@param fade_out number|nil
function SimpleAudio.stop_playing(playing, fade_out)
	local audio_mod = simple_audio_mod()
	for i = #playing, 1, -1 do
		if audio_mod and audio_mod.stop_file then
			pcall(audio_mod.stop_file, playing[i], fade_out)
		end
		playing[i] = nil
	end
end

---@param sound string
---@return boolean played
local function trigger_sound(sound)
	local audio_mod = simple_audio_mod()
	return audio_mod ~= nil and (pcall(audio_mod.play, sound, mod.dl.player.local_player_unit()))
end

local PACKAGE_REFERENCE = OWN_MOD
local WWISE_EVENT_PREFIX = "wwise/events/"

---@param action EventAction
---@return boolean played
function SimpleAudio.play_sound(action)
	local sound = action.sound
	if not simple_audio_mod() or not sound or sound == "" then
		return false
	end
	local packages = Managers.package
	local needs_package = string.starts_with(sound, WWISE_EVENT_PREFIX)
		and not packages:has_loaded(sound)
		and Application.can_get_resource("package", sound)
	if not needs_package then
		return trigger_sound(sound)
	end
	if packages:is_loading(sound) then
		return false
	end
	packages:load(sound, PACKAGE_REFERENCE, function()
		trigger_sound(sound)
	end)
	return true
end

---@param action EventAction
---@return boolean
function SimpleAudio.can_hold(action)
	return not SimpleAudio.is_random(action.file)
end

---@class AudioHandle : EventHandle
---@field play_id any     SimpleAudio's id for the playback
---@field idle number       seconds since the runtime last vouched for it (it zeroes this each tick)
---@field stopped boolean?  a stop has been asked for; the watchdog stands down
---@field length number?    a loop: the file's seconds, when SimpleAudio could read them
---@field played number?    a loop: seconds since it started
---@field stop_at number?   finishing: `played` at the end of the pass it is on
---@field retriggers boolean?  played again as each pass ends (loop "retrigger"), not looped natively

---@type table<string, number|false>
local lengths = {}

---@param audio_mod table
---@param path string
---@return number|nil
local function file_length(audio_mod, path)
	local length = lengths[path]
	if length == nil then
		local read, info = pcall(audio_mod.file_info, path)
		length = read
				and type(info) == "table"
				and type(info.duration) == "number"
				and info.duration > 0
				and info.duration
			or false
		lengths[path] = length
	end
	return length or nil
end

---@param action EventAction
---@return number|nil
function SimpleAudio.length(action)
	local audio_mod = simple_audio_mod()
	local path = audio_mod and virtual_path(audio_mod, action)
	return path and file_length(audio_mod, path) or nil
end

---@param action EventAction
---@param values table<string, any>|nil  the block's variable values
---@return AudioHandle|nil
function SimpleAudio.start(action, values)
	local audio_mod = simple_audio_mod()

	local path = audio_mod and SimpleAudio.can_hold(action) and virtual_path(audio_mod, action)
	if not path then
		return nil
	end
	local retriggers = action.loop == "retrigger"
	local loops = action.loop ~= false and not retriggers
	---@type AudioHandle
	local handle = { idle = 0, retriggers = retriggers or nil }

	if loops then
		handle.length = file_length(audio_mod, path)
		handle.played = 0
	end
	local settings = {
		audio_type = "sfx",
		volume = SimpleAudio.volume(action, values),
		loop = loops,
		on_update = function(id, dt)
			if handle.played then
				handle.played = handle.played + dt
				if handle.stop_at and handle.played >= handle.stop_at then
					handle.stop_at = nil
					pcall(audio_mod.stop_file, id)
				end
			end
			if handle.stopped then
				return
			end
			handle.idle = handle.idle + dt
			if handle.idle > ORPHAN_SECONDS then
				handle.stopped = true
				pcall(audio_mod.stop_file, id)
			end
		end,
	}

	if retriggers then
		settings.on_finished = function()
			if handle.stopped then
				return
			end
			local again, next_id = pcall(audio_mod.play_file, path, settings)
			if again and next_id ~= false then
				handle.play_id = next_id
			end
		end
	end
	local called, play_id = pcall(audio_mod.play_file, path, settings)
	if not called or play_id == false then
		return nil
	end
	handle.play_id = play_id
	return handle
end

---@param action EventAction
---@param handle AudioHandle
function SimpleAudio.stop(action, handle)
	if handle.stopped then
		return
	end
	handle.stopped = true

	if handle.retriggers then
		return
	end
	local length = handle.length
	if length then

		local passes = math.ceil(handle.played / length)
		handle.stop_at = math.max(passes, 1) * length
		return
	end
	local audio_mod = simple_audio_mod()
	if audio_mod and audio_mod.stop_file then
		pcall(audio_mod.stop_file, handle.play_id, action.fade_out)
	end
end

---@class SilenceHandle : EventHandle
---@field pattern string
---@field vouched_at number         the game's main time when the runtime last vouched for it (SimpleAudio.vouch)
---@field mutes boolean?            drops the matching sound
---@field on_sound fun(now: number, heard: HeardSound)?  a sound trigger's: called as a matching sound plays

---@class HeardSound
---@field sound string?  its name
---@field target any     what it played on: nothing, a boolean, a source id, a Vector3 or a Unit
---@field node any

---@type HeardSound
local heard = {}

---@type table<string, SilenceHandle[]>
local silencers = {}

local sounding = false

local replaying = false

---@return number
local function main_time()
	local managers = rawget(_G, "Managers")
	local time = managers and managers.time
	return time and time:time("main") or 0
end

---@param handles SilenceHandle[]
---@param sound_name string
---@param target any
---@param node any
---@return boolean|nil
local function drop_while_held(handles, sound_name, target, node)
	local count = #handles
	if count == 0 or replaying then
		return nil
	end
	local now = main_time()
	local held = false
	for i = count, 1, -1 do

		local handle = handles[i]
		if handle then
			if now - handle.vouched_at > ORPHAN_SECONDS then
				table.remove(handles, i)
			else
				held = held or handle.mutes == true
				if handle.on_sound and not sounding then

					sounding = true
					heard.sound, heard.target, heard.node = sound_name, target, node
					pcall(handle.on_sound, now, heard)
					sounding = false
				end
			end
		end
	end
	if held then
		return false
	end
	return nil
end

SimpleAudio.MATCH_DEFAULT = "exact"

---@param text string|nil
---@param match string|nil
---@return string
function SimpleAudio.match_pattern(text, match)
	if type(text) ~= "string" or text == "" then
		return ""
	end
	if match == "pattern" then
		return text
	end
	local literal = text:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
	if match == "contains" then
		return literal
	elseif match == "start" then
		return "^" .. literal
	elseif match == "end" then
		return literal .. "$"
	end
	return "^" .. literal .. "$"
end

---@param pattern string|nil
---@return boolean
function SimpleAudio.valid_pattern(pattern)
	return type(pattern) == "string" and pattern ~= "" and (pcall(string.find, "", pattern))
end

---@param pattern string|nil
---@return SilenceHandle|nil
local function hold_pattern(pattern)
	local audio_mod = simple_audio_mod()
	if not (audio_mod and audio_mod.hook_sound and SimpleAudio.valid_pattern(pattern)) then
		return nil
	end
	local handles = silencers[pattern]
	if not handles then
		handles = {}
		silencers[pattern] = handles

		audio_mod.hook_sound(pattern, function(_, sound_name, _, target, node)
			return drop_while_held(handles, sound_name, target, node)
		end)
	end
	local handle = { pattern = pattern, vouched_at = main_time() }
	handles[#handles + 1] = handle
	return handle
end

---@param handles EventHandle[]
function SimpleAudio.vouch(handles)
	local now = main_time()
	for i = 1, #handles do
		local handle = handles[i]
		handle.idle = 0
		handle.vouched_at = now
	end
end

---@param action EventAction
---@return SilenceHandle|nil
function SimpleAudio.silence(action)
	local handle = hold_pattern(action.pattern)
	if handle then
		handle.mutes = true
	end
	return handle
end

---@param pattern string|nil
---@param mutes boolean
---@param on_sound fun(now: number, heard: HeardSound)  `now` is the game's main time
---@return SilenceHandle|nil
function SimpleAudio.listen(pattern, mutes, on_sound)
	local handle = hold_pattern(pattern)
	if handle then
		handle.mutes = mutes
		handle.on_sound = on_sound
	end
	return handle
end

---@param _ EventAction
---@param _ table<string, any>|nil
---@param _ any[]|nil
---@param sound HeardSound|nil
---@return boolean played
function SimpleAudio.replay(_, _, _, sound)
	local audio_mod = simple_audio_mod()
	if not (audio_mod and sound) then
		return false
	end
	local on_own_target = type(sound.target) == "userdata"
	local target = on_own_target and sound.target or mod.dl.player.local_player_unit()
	replaying = true
	local played = pcall(audio_mod.play, sound.sound, target, on_own_target and sound.node or nil)
	replaying = false
	return played
end

---@param action EventAction|nil
---@param handle SilenceHandle
function SimpleAudio.unsilence(action, handle)
	local handles = silencers[handle.pattern]
	for i = #(handles or {}), 1, -1 do
		if handles[i] == handle then
			table.remove(handles, i)
		end
	end
end

local LOG_MAX = 20

local LOG_PATTERN = "^()"

local LOG_CLOSED_SECONDS = 10

local LOG_IGNORED = {
	"wwise/events/minions/",
	"wwise/events/player/play_melee_charge_grip_hands",
	"wwise/events/player/play_swing_light_gen",
	"wwise/events/player/stop_melee_charge_grip_hands",
	"wwise/events/weapon/play_weapon_silence",
	"wwise/events/weapon/play_bullet_hits_gen",
}

local UI_SOUND = "events/ui/"

local COMMON_SOUNDS = { "husk", "foley", "footstep", "locomotion", "material", "upper_body", "vce" }

---@type string[]
local logged_sounds = {}

---@type string[]
local sorted_sounds = {}

---@type table<string, string>
local sort_keys = {}

---@type table<string, string|false>
local stop_names = {}

---@type table<string, string|false>
local finish_names = {}

---@type table<string, string|false>
local play_names = {}

---@type table<string, true>
local heard_sounds = {}
local logging = false

local log_hooked = false
local log_ui, log_common = false, false

---@type number|nil
local log_closed_at = nil

---@param sound_name string
---@return string
local function sort_key(sound_name)
	local key = sort_keys[sound_name]
	if not key then
		local event = sound_name:match("([^/]*)$")
		key = event:match("^play_(.*)$") or event:match("^stop_(.*)$") or event:match("^finish_(.*)$") or event
		sort_keys[sound_name] = key
	end
	return key
end

---@param a string
---@param b string
---@return boolean
local function by_event(a, b)
	local key_a, key_b = sort_key(a), sort_key(b)
	if key_a ~= key_b then
		return key_a < key_b
	end
	return a < b
end

---@param _ string  the sound's type
---@param sound_name string
local function log_sound(_, sound_name)
	heard_sounds[sound_name] = true
	if not logging then
		return
	end
	if mod.hud_studio_editor_active == true then
		log_closed_at = nil
	else
		local now = main_time()
		log_closed_at = log_closed_at or now
		if now - log_closed_at > LOG_CLOSED_SECONDS then
			return
		end
	end
	for i = 1, #LOG_IGNORED do
		if sound_name:find(LOG_IGNORED[i], 1, true) then
			return
		end
	end
	if not log_ui and sound_name:find(UI_SOUND, 1, true) then
		return
	end
	if not log_common then
		for i = 1, #COMMON_SOUNDS do
			if sound_name:find(COMMON_SOUNDS[i], 1, true) then
				return
			end
		end
	end
	for i = 1, #logged_sounds do
		if logged_sounds[i] == sound_name then
			return
		end
	end
	table.insert(logged_sounds, 1, sound_name)
	logged_sounds[LOG_MAX + 1] = nil
	for i = 1, #logged_sounds do
		sorted_sounds[i] = logged_sounds[i]
	end
	table.sort(sorted_sounds, by_event)
end

SimpleAudio.LOG_MAX = LOG_MAX

---@return boolean
function SimpleAudio.logging()
	return logging
end

---@param on boolean
function SimpleAudio.set_logging(on)
	if on then
		local audio_mod = simple_audio_mod()
		if not (audio_mod and audio_mod.hook_sound) then
			return
		end
		log_ui = audio_mod:get("log_wwise_ui") == true
		log_common = audio_mod:get("log_wwise_common") == true
		if not log_hooked then

			audio_mod.hook_sound(LOG_PATTERN, log_sound)
			log_hooked = true
		end
	end
	logging = on
end

---@return string[]
function SimpleAudio.logged_sounds()
	return sorted_sounds
end

function SimpleAudio.clear_logged()
	table.clear(logged_sounds)
	table.clear(sorted_sounds)
end

---@param sound_name string
---@param from string
---@param to string
---@return string|false
local function swap_event_word(sound_name, from, to)
	local folder, event = sound_name:match("^(.-)([^/]*)$")
	local swapped_event, swapped = event:gsub(from, to, 1)
	return swapped > 0 and (folder .. swapped_event) or false
end

---@param sound_name string
---@return boolean
function SimpleAudio.is_loop(sound_name)
	local stop = stop_names[sound_name]
	if stop == nil then
		stop = swap_event_word(sound_name, "play", "stop")
		stop_names[sound_name] = stop
		finish_names[sound_name] = swap_event_word(sound_name, "play", "finish")
	end
	return stop ~= false and (heard_sounds[stop] == true or heard_sounds[finish_names[sound_name]] == true)
end

---@param sound_name string
---@return boolean
function SimpleAudio.is_loop_end(sound_name)
	local play = play_names[sound_name]
	if play == nil then
		play = swap_event_word(sound_name, "stop", "play") or swap_event_word(sound_name, "finish", "play")
		play_names[sound_name] = play
	end
	return play ~= false and heard_sounds[play] == true
end

local TEST_STOP_SECONDS = 1

---@param sound_name string
---@return string|nil
function SimpleAudio.stop_name(sound_name)
	local stop = swap_event_word(sound_name, "play", "stop")
	if not stop then
		return nil
	end
	if not heard_sounds[stop] then
		local finish = swap_event_word(sound_name, "play", "finish")
		if heard_sounds[finish] then
			return finish
		end
	end
	return stop
end

---@param sound_name string
---@return boolean played
function SimpleAudio.test_sound(sound_name)
	if not SimpleAudio.play_sound({ sound = sound_name }) then
		return false
	end
	if SimpleAudio.stop_name(sound_name) then
		Promise.delay(TEST_STOP_SECONDS):next(function()

			local stop = SimpleAudio.stop_name(sound_name)
			if heard_sounds[stop] then
				SimpleAudio.play_sound({ sound = stop })
			end
		end)
	end
	return true
end

---@type table<string, string[]>
local listings = {}

local LISTING_PATTERNS = { "*", "*/*", "*/*/*" }

---@param mod_name string
---@return string[]
function SimpleAudio.files(mod_name)
	local files = listings[mod_name]
	if files then
		return files
	end
	files = {}
	local audio_mod = simple_audio_mod()
	if audio_mod and audio_mod.glob then
		local root = AUDIO_ROOT:format(mod_name)
		for _, pattern in ipairs(LISTING_PATTERNS) do

			local matched, result = pcall(audio_mod.glob, root .. pattern)
			if matched then
				local found = result:list()
				for i = 1, #found do
					local path = found[i]:gsub("\\", "/")
					if is_audio_file(path) then
						files[#files + 1] = path:sub(1, #root) == root and path:sub(#root + 1) or path
					end
				end
			end
		end
		table.sort(files)
	end
	listings[mod_name] = files
	return files
end

---@class AudioFolder
---@field folder string  the path inside the audio folder; "" is the audio folder itself
---@field count integer  the audio files directly in it

---@type table<string, AudioFolder[]>
local folder_listings = {}

---@param mod_name string
---@return AudioFolder[]
function SimpleAudio.folders(mod_name)
	local folders = folder_listings[mod_name]
	if folders then
		return folders
	end
	folders = {}
	local by_folder = {}
	local files = SimpleAudio.files(mod_name)
	for i = 1, #files do
		local folder = SimpleAudio.folder_of(files[i])
		local entry = by_folder[folder]
		if not entry then
			entry = { folder = folder, count = 0 }
			by_folder[folder] = entry
			folders[#folders + 1] = entry
		end
		entry.count = entry.count + 1
	end
	table.sort(folders, function(a, b)
		return a.folder < b.folder
	end)
	folder_listings[mod_name] = folders
	return folders
end

function SimpleAudio.refresh_listings()
	listings = {}
	folder_listings = {}
	pools = {}
end

---@param events BlockEvent[]|nil
---@return string[] mod_ids  sorted
function SimpleAudio.required_mods(events)
	local found = {}
	for i = 1, #(events or {}) do
		local when = events[i].when
		if when and when.kind == "sound" and when.pattern and when.pattern ~= "" then
			found.SimpleAudio = true
		end
		local actions = events[i].actions or {}
		for action_index = 1, #actions do
			local action = actions[action_index]
			if action.kind == "wwise" then
				if action.sound and action.sound ~= "" then
					found.SimpleAudio = true
				end
			elseif action.kind == "silence" then
				if action.pattern and action.pattern ~= "" then
					found.SimpleAudio = true
				end
			elseif action.kind == "audio" then
				local mod_name, path = SimpleAudio.split(action.file)
				if path ~= "" then
					found.SimpleAudio = true
					if mod_name ~= OWN_MOD then
						found[mod_name] = true
					end
				end
			end
		end
	end
	local mod_ids = {}
	for mod_id in pairs(found) do
		mod_ids[#mod_ids + 1] = mod_id
	end
	table.sort(mod_ids)
	return mod_ids
end

mod.hud_studio_simple_audio = SimpleAudio
return SimpleAudio
