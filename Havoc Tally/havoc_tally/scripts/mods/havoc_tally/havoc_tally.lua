local mod = get_mod("havoc_tally")

mod._info = {
	title = "Havoc Tally",
	version = "0.3.3",
}

-- ############################################################
-- Constants
-- ############################################################

local SHARE_KEY = "havoc_tally" -- presence key shared between Havoc Tally users
local STAT_NAME = "havoc_missions" -- penance-tracked Havoc completion count
local MAX_DIGITS = 6
local MARKER = "\xC2\xB7" -- middle dot, separates our segment from True Level output
local POLL_INTERVAL = 2


-- ############################################################
-- Logging. DMF re-formats message bodies: escape every %.
-- Errors are latched per tag so a per-frame failure logs once, never floods.
-- ############################################################

local _err_seen = {}

local function _fmt(fmt, ...)
	local msg = select("#", ...) > 0 and string.format(fmt, ...) or fmt

	return (msg:gsub("%%", "%%%%"))
end

local function _info(fmt, ...)
	mod:info(_fmt("[havoc_tally] " .. fmt, ...))
end

local function _try(tag, fn, ...)
	local ok, res = pcall(fn, ...)

	if not ok and not _err_seen[tag] then
		_err_seen[tag] = true
		mod:error(_fmt("[havoc_tally] %s error (latched): %s", tag, tostring(res)))
	end

	return ok, res
end

-- ############################################################
-- State
-- ############################################################

mod._shared = mod:persistent_table("shared") -- account_id -> count, received via presence
mod._self_count = nil
mod._published = nil -- last value pushed to presence ("" clears)
mod._tl_missing_logged = false

-- ############################################################
-- Local account / stat access
-- ############################################################

local function _local_account_id()
	local player = Managers.player and Managers.player:local_player_safe(1)

	return player and player:account_id()
end

local function _read_self_count()
	local stats = Managers and Managers.stats

	if not (stats and stats.read_user_stat and stats.user_state) then
		return nil
	end

	local ok_state, state = pcall(stats.user_state, stats, 1)

	if not ok_state or state == nil or state == "pulling" or state == "pushing" then
		return nil
	end

	local ok_value, value = pcall(stats.read_user_stat, stats, 1, STAT_NAME)

	if ok_value and type(value) == "number" then
		return value
	end

	return nil
end

local function _now()
	local time_manager = Managers.time

	return time_manager and time_manager:has_timer("main") and time_manager:time("main") or 0
end

-- ############################################################
-- Presence publish (same partial-update technique True Level uses)
-- ############################################################

local function _push_presence()
	local presence_manager = Managers.presence

	if presence_manager and type(presence_manager._update_my_presence) == "function" then
		pcall(presence_manager._update_my_presence, presence_manager, {
			[SHARE_KEY] = true,
		})
	end
end

local function _publish(force_clear)
	local value = ""

	if not force_clear and mod:get("share_tally") and mod._self_count and mod._self_count > 0 then
		value = tostring(mod._self_count)
	end

	if value == "" and mod._published == nil then
		return -- nothing published yet, nothing to clear
	end

	if value ~= mod._published then
		mod._published = value

		_push_presence()
	end
end

mod:hook(CLASS.PresenceEntryMyself, "create_key_values", function(func, self, white_list)
	local key_values = func(self, white_list)

	if mod._published and (not white_list or white_list[SHARE_KEY]) then
		key_values[SHARE_KEY] = mod._published
	end

	return key_values
end)

-- ############################################################
-- Presence receive
-- ############################################################

local _desync_true_level
_desync_true_level = function()
	local tl = get_mod("true_level")

	if tl and tl.desync_all then
		pcall(tl.desync_all)
	end
end

mod:hook_safe(CLASS.PresenceEntryImmaterium, "update_with", function(self, new_entry)
	local account_id = new_entry and new_entry.account_id

	if not account_id then
		return
	end

	local ok, raw = pcall(self._key_value_string, self, SHARE_KEY)

	if not ok or type(raw) ~= "string" then
		return
	end

	if raw == "" then
		if mod._shared[account_id] ~= nil then
			mod._shared[account_id] = nil

			_desync_true_level()
		end

		return
	end

	if #raw <= MAX_DIGITS and raw:match("^%d+$") then
		local count = tonumber(raw)

		if mod._shared[account_id] ~= count then
			mod._shared[account_id] = count

			_desync_true_level()
		end
	end
end)

mod._count_for = function(account_id)
	if not account_id then
		return nil
	end

	if account_id == _local_account_id() then
		return mod._self_count
	end

	return mod._shared[account_id]
end

-- ############################################################
-- Display segment
-- ############################################################

local function _segment(count)
	local symbol = mod:get("tally_symbol")
	local body = tostring(count)

	if symbol and symbol ~= "" then
		body = body .. " " .. symbol
	end

	local color_id = mod:get("tally_color")

	if color_id and color_id ~= "default" and Color[color_id] then
		local ok, c = pcall(Color[color_id], 255, true)

		if ok and c then
			body = string.format("\x7B#color(%s,%s,%s)\x7D%s\x7B#reset()\x7D", c[2], c[3], c[4], body)
		end
	end

	return body
end

-- Strip our previously appended segment from the tail of the first line,
-- so repeated renders never stack duplicates.
local _strip_tail
_strip_tail = function(text)
	local newline = string.find(text, "\n", 1, true)
	local line = newline and string.sub(text, 1, newline - 1) or text
	local rest = newline and string.sub(text, newline) or ""

	for _ = 1, 2 do
		local stripped = line:gsub("%s*" .. MARKER .. "%s*\x7B#color%(%d+,%d+,%d+%)\x7D%d+ ?[^%s\x7B]*\x7B#reset%(%)\x7D$", "")

		if stripped == line then
			stripped = line:gsub("%s*" .. MARKER .. "%s*%d+ ?[^%s\x7B]*$", "")
		end

		if stripped == line then
			break
		end

		line = stripped
	end

	return line .. rest
end

local _append_segment
_append_segment = function(text, body)
	local newline = string.find(text, "\n", 1, true)

	if newline then
		return string.sub(text, 1, newline - 1) .. " " .. MARKER .. " " .. body .. string.sub(text, newline)
	end

	return text .. " " .. MARKER .. " " .. body
end

mod._decorate = function(text, true_levels)
	if type(text) ~= "string" or type(true_levels) ~= "table" then
		return text
	end

	local count = mod._count_for(true_levels.account_id)
	local clean = _strip_tail(text)

	if not count or (count <= 0 and mod:get("hide_zero")) then
		return clean
	end

	return _append_segment(clean, _segment(count))
end

-- ############################################################
-- True Level integration
-- ############################################################

local function _install_true_level_hook()
	local tl = get_mod("true_level")

	if not tl then
		if not mod._tl_missing_logged then
			mod._tl_missing_logged = true
			_info("True Level not found; display disabled")
		end

		return
	end

	mod:hook(tl, "replace_level", function(func, text, true_levels, reference, need_adding)
		local result = func(text, true_levels, reference, need_adding)
		local ok, decorated = _try("decorate", mod._decorate, result, true_levels)

		return ok and decorated or result
	end)

	_info("True Level detected; tally attached")
end

mod.on_all_mods_loaded = function()
	_install_true_level_hook()
	_publish(false)
end

-- ############################################################
-- Lifecycle
-- ############################################################

local _poll_countdown = 0

mod.update = function(dt)
	_poll_countdown = _poll_countdown - dt

	if _poll_countdown > 0 then
		return
	end

	_poll_countdown = POLL_INTERVAL

	local ok, value = _try("poll", _read_self_count)

	if ok and value and value ~= mod._self_count then
		mod._self_count = value

		_publish(false)
	end
end

mod.on_game_state_changed = function(status, state_name)
	if state_name == "StateGameplay" then
		_poll_countdown = 0
	end
end

mod.on_enabled = function()
	_publish(false)
end

mod.on_disabled = function()
	_publish(true)
end

mod.on_setting_changed = function(id)
	if id == "share_tally" then
		_publish(not mod:get("share_tally"))
	end
end

mod:info("Havoc Tally " .. mod._info.version .. " loaded")
