--[[
	File: AuspexHelper_sanity.lua
	Description: Staged sanity runner for Auspex Helper.
	Overall Release Version: 1.0.0
	File Version: 1.0.0
	File Introduced in: 1.0.0
	Last Updated: 2026-03-20
	Author: LAUREHTE
]]

local MinigameSettings = require("scripts/settings/minigame/minigame_settings")
local io = rawget(_G, "io")
if not (io and io.open) then
	io = Mods and Mods.lua and Mods.lua.io
end

local DECODE_SYMBOLS_MINIGAME_TYPE = rawget(MinigameSettings.types, "decode_symbols") or "decode_symbols"
local DRILL_MINIGAME_TYPE = rawget(MinigameSettings.types, "drill") or "drill"
local FREQUENCY_MINIGAME_TYPE = rawget(MinigameSettings.types, "frequency") or "frequency"
local BALANCE_MINIGAME_TYPE = rawget(MinigameSettings.types, "balance") or "balance"
local EXPEDITION_MINIGAME_TYPE = rawget(MinigameSettings.types, "decode_search")
	or rawget(MinigameSettings.types, "expedition")
	or rawget(MinigameSettings.types, "scan")
	or "decode_search"
-- Darktide runs from binaries/, as does DMF's own ../mods file loader.
local REPORT_DIR = "../mods/AuspexHelper/sanity_reports"
local PYTHON_TOOL_PATH = "mods/AuspexHelper/tools/auspex_sanity_report.py"
local PREVIEW_TIMEOUT = 4
local CLOSE_TIMEOUT = 2
local RESULT_ORDER = {
	pass = 1,
	warn = 2,
	skip = 3,
	fail = 4,
}
local PREVIEW_TYPE_CASES = {
	{
		id = "decode_symbols",
		enable_setting = "enable_decode_minigame",
		preview_type = DECODE_SYMBOLS_MINIGAME_TYPE,
	},
	{
		id = "decode_symbols_12",
		enable_setting = "enable_decode_minigame",
		preview_type = "decode_symbols_12",
	},
	{
		id = "drill",
		enable_setting = "enable_drill_minigame",
		preview_type = DRILL_MINIGAME_TYPE,
	},
	{
		id = "frequency",
		enable_setting = "enable_frequency_minigame",
		preview_type = FREQUENCY_MINIGAME_TYPE,
	},
	{
		id = "balance",
		enable_setting = "enable_balance_minigame",
		preview_type = BALANCE_MINIGAME_TYPE,
	},
	{
		id = "decode_search",
		enable_setting = "enable_expedition_minigame",
		preview_type = EXPEDITION_MINIGAME_TYPE,
	},
}
local ITEM_MODE_CASES = {
	{
		id = "decode_symbols_12",
		enable_setting = "enable_decode_minigame",
		preview_type = "decode_symbols_12",
	},
	{
		id = "decode_symbols",
		enable_setting = "enable_decode_minigame",
		preview_type = DECODE_SYMBOLS_MINIGAME_TYPE,
	},
	{
		id = "drill",
		enable_setting = "enable_drill_minigame",
		preview_type = DRILL_MINIGAME_TYPE,
	},
	{
		id = "frequency",
		enable_setting = "enable_frequency_minigame",
		preview_type = FREQUENCY_MINIGAME_TYPE,
	},
	{
		id = "balance",
		enable_setting = "enable_balance_minigame",
		preview_type = BALANCE_MINIGAME_TYPE,
	},
	{
		id = "decode_search",
		enable_setting = "enable_expedition_minigame",
		preview_type = EXPEDITION_MINIGAME_TYPE,
	},
}
local SNAPSHOT_SETTING_IDS = {
	"enable_decode_autosolve",
	"enable_drill_autosolve",
	"enable_frequency_autosolve",
	"enable_balance_autosolve",
	"enable_expedition_autosolve",
	"enable_preview",
	"enable_scanner_visibility",
	"enable_world_scans",
	"enable_decode_minigame",
	"enable_drill_minigame",
	"enable_frequency_minigame",
	"enable_balance_minigame",
	"enable_expedition_minigame",
	"enable_expedition_map_minigame",
	"live_display_mode",
	"overlay_background_opacity",
	"overlay_display_scale",
	"overlay_show_decorations",
	"preview_type",
	"world_scan_always_show",
	"world_scan_display_mode",
	"world_scan_item_overlay",
	"world_scan_through_walls",
}
local SETTING_ROUNDTRIP_SPECS = {
	{
		id = "overlay_display_scale",
		values = { 0.4, 0.8 },
	},
	{
		id = "overlay_background_opacity",
		values = { 0, 96 },
	},
	{
		id = "overlay_show_decorations",
		values = { false, true },
	},
	{
		id = "world_scan_display_mode",
		values = { "highlight", "icon", "both" },
	},
	{
		id = "world_scan_always_show",
		values = { false, true },
	},
	{
		id = "world_scan_through_walls",
		values = { false, true },
	},
	{
		id = "live_display_mode",
		values = { "overlay", "item" },
	},
	{
		id = "enable_scanner_visibility",
		values = { false, true },
	},
}
local REQUIRED_LOCALIZATION_KEYS = {
	"mod_name",
	"mod_description",
	"preview_group",
	"toggle_preview_key",
	"sanity_group",
	"run_sanity_key",
}

local function _bool(value)
	return value == true
end

local function _shallow_copy(source)
	local copy = {}

	for key, value in pairs(source or {}) do
		copy[key] = value
	end

	return copy
end

local function _table_count(entries)
	local count = 0

	for _ in pairs(entries or {}) do
		count = count + 1
	end

	return count
end

local function _settings_equal(left, right)
	if type(left) == "number" and type(right) == "number" then
		return math.abs(left - right) < 0.0001
	end

	return left == right
end

local function _stringify(value)
	if value == nil then
		return "nil"
	end

	if type(value) == "boolean" then
		return value and "true" or "false"
	end

	if type(value) == "table" then
		return string.format("{table:%d}", _table_count(value))
	end

	return tostring(value)
end

local function _is_array(value)
	local max_index = 0
	local count = 0

	for key in pairs(value) do
		if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
			return false
		end

		max_index = math.max(max_index, key)
		count = count + 1
	end

	return max_index == count
end

local function _json_escape(value)
	value = tostring(value)
	value = value:gsub("\\", "\\\\")
	value = value:gsub("\"", "\\\"")
	value = value:gsub("\r", "\\r")
	value = value:gsub("\n", "\\n")
	value = value:gsub("\t", "\\t")

	return "\"" .. value .. "\""
end

local function _json_encode(value)
	local value_type = type(value)

	if value == nil then
		return "null"
	end

	if value_type == "boolean" then
		return value and "true" or "false"
	end

	if value_type == "number" then
		return tostring(value)
	end

	if value_type == "string" then
		return _json_escape(value)
	end

	if value_type ~= "table" then
		return _json_escape(tostring(value))
	end

	if _is_array(value) then
		local encoded = {}

		for index = 1, #value do
			encoded[index] = _json_encode(value[index])
		end

		return "[" .. table.concat(encoded, ",") .. "]"
	end

	local keys = {}

	for key in pairs(value) do
		keys[#keys + 1] = key
	end

	table.sort(keys, function(left, right)
		local left_order = RESULT_ORDER[left]
		local right_order = RESULT_ORDER[right]

		if left_order and right_order and left_order ~= right_order then
			return left_order < right_order
		end

		return tostring(left) < tostring(right)
	end)

	local encoded = {}

	for index = 1, #keys do
		local key = keys[index]

		encoded[index] = _json_escape(key) .. ":" .. _json_encode(value[key])
	end

	return "{" .. table.concat(encoded, ",") .. "}"
end

local function _log_sanity_event(kind, payload)
	local line = string.format("[sanity][%s] %s", tostring(kind), _json_encode(payload or {}))

	pcall(print, line)
end

local function _write_file(path, content)
	if not io or not io.open then
		return false, "io_unavailable"
	end

	local file, open_error = io.open(path, "wb")

	if not file then
		return false, open_error
	end

	local ok, write_error = file:write(content)

	file:close()

	return ok ~= nil, write_error
end

local function _console_logs_dir()
	local appdata = os and os.getenv and os.getenv("APPDATA") or nil

	if not appdata or appdata == "" then
		return "C:/Users/<user>/AppData/Roaming/Fatshark/Darktide/console_logs"
	end

	return appdata:gsub("\\", "/") .. "/Fatshark/Darktide/console_logs"
end

local function _timestamp()
	if not os or not os.date then
		return "unknown"
	end

	local ok, stamp = pcall(os.date, "!%Y-%m-%dT%H:%M:%SZ")

	if ok then
		return stamp
	end

	return "unknown"
end

local function _filename_timestamp()
	if not os or not os.date then
		return "unknown"
	end

	local ok, stamp = pcall(os.date, "%Y-%m-%d_%H-%M-%S")

	if ok then
		return stamp
	end

	return "unknown"
end

local function _runner_summary(run)
	return string.format(
		"pass=%s warn=%s skip=%s fail=%s",
		tostring(run.summary.pass),
		tostring(run.summary.warn),
		tostring(run.summary.skip),
		tostring(run.summary.fail)
	)
end

local function _append_result(mod, run, status, id, message, data)
	local entry = {
		data = data,
		id = id,
		message = message,
		status = status,
		t = run.now(),
	}

	run.results[#run.results + 1] = entry
	run.summary[status] = (run.summary[status] or 0) + 1

	_log_sanity_event("result", {
		data = data,
		id = id,
		message = message,
		run_id = run.run_id,
		status = status,
		t = entry.t,
	})

	if mod:get("sanity_verbose") or status == "warn" or status == "fail" then
		mod:echo(string.format("[sanity][%s] %s - %s", status, tostring(id), tostring(message)))
	end
end

local function _snapshot_settings(mod)
	local snapshot = {}

	for index = 1, #SNAPSHOT_SETTING_IDS do
		local setting_id = SNAPSHOT_SETTING_IDS[index]
		local ok, value = pcall(function()
			return mod:get(setting_id)
		end)

		snapshot[setting_id] = ok and value or nil
	end

	return snapshot
end

local function _set_setting(mod, setting_id, value)
	local ok, err = pcall(function()
		mod:set(setting_id, value)
	end)

	return ok, err
end

local function _restore_settings(mod, run)
	local restored = true

	for setting_id, original_value in pairs(run.settings_snapshot or {}) do
		local ok = _set_setting(mod, setting_id, original_value)

		if not ok then
			restored = false
			_append_result(mod, run, "fail", "settings.restore." .. setting_id, "Failed to restore setting.", {
				expected = original_value,
			})
		end
	end

	if restored then
		_append_result(mod, run, "pass", "settings.restore", "Restored original sanity settings snapshot.")
	end
end

local function _choose_alternate(spec, current_value)
	for index = 1, #spec.values do
		local candidate = spec.values[index]

		if not _settings_equal(candidate, current_value) then
			return candidate
		end
	end

	return current_value
end

local function _make_text_report(run)
	local lines = {
		"Auspex Helper Sanity Report",
		"Started: " .. tostring(run.started_at_label),
		"Finished: " .. tostring(run.finished_at_label),
		"Summary: " .. _runner_summary(run),
		"Console logs: " .. tostring(run.metadata.console_logs_dir),
		"Python analyzer: " .. tostring(run.metadata.python_tool),
		"",
		"Results:",
	}

	for index = 1, #run.results do
		local result = run.results[index]

		lines[#lines + 1] = string.format("[%s] %s - %s", string.upper(result.status), tostring(result.id), tostring(result.message))

		if type(result.data) == "table" and next(result.data) ~= nil then
			local detail_keys = {}

			for key in pairs(result.data) do
				detail_keys[#detail_keys + 1] = key
			end

			table.sort(detail_keys, function(left, right)
				return tostring(left) < tostring(right)
			end)

			for detail_index = 1, #detail_keys do
				local key = detail_keys[detail_index]

				lines[#lines + 1] = string.format("  %s = %s", tostring(key), _stringify(result.data[key]))
			end
		end
	end

	return table.concat(lines, "\n")
end

local function _write_reports(mod, run)
	if mod:get("sanity_write_report") == false then
		return
	end

	if not io or not io.open then
		_append_result(mod, run, "warn", "report.runtime", "Lua file I/O is unavailable in this runtime. Results stay in memory and chat output only.", {
			python_tool = PYTHON_TOOL_PATH,
			report_dir = REPORT_DIR,
		})

		return
	end

	local base_name = "auspex_sanity_" .. _filename_timestamp()
	local json_path = REPORT_DIR .. "/" .. base_name .. ".json"
	local text_path = REPORT_DIR .. "/" .. base_name .. ".txt"
	local report_payload = {
		metadata = run.metadata,
		results = run.results,
		summary = run.summary,
	}
	local json_ok, json_error = _write_file(json_path, _json_encode(report_payload))
	local text_ok, text_error = _write_file(text_path, _make_text_report(run))

	if json_ok then
		run.metadata.json_report_path = json_path
		mod._sanity_last_report_path = json_path
	else
		_append_result(mod, run, "fail", "report.json", "Failed to write JSON sanity report.", {
			error = json_error,
			path = json_path,
		})
	end

	if text_ok then
		run.metadata.text_report_path = text_path
		mod._sanity_last_text_report_path = text_path
	else
		_append_result(mod, run, "fail", "report.text", "Failed to write text sanity report.", {
			error = text_error,
			path = text_path,
		})
	end
end

local function _finish_run(mod, run)
	run.finished_at_label = _timestamp()
	run.metadata.finished_at = run.finished_at_label
	_restore_settings(mod, run)
	_write_reports(mod, run)
	_log_sanity_event("summary", {
		fail = run.summary.fail,
		finished_at = run.finished_at_label,
		io_available = not not (io and io.open),
		pass = run.summary.pass,
		report_path = run.metadata.json_report_path or run.metadata.text_report_path,
		run_id = run.run_id,
		skip = run.summary.skip,
		started_at = run.started_at_label,
		warn = run.summary.warn,
	})
	mod._sanity_run = nil

	local summary = _runner_summary(run)
	local report_path = run.metadata.json_report_path or run.metadata.text_report_path

	if run.summary.fail > 0 then
		mod:notify(string.format("Auspex sanity finished with failures: %s", summary))
	else
		mod:notify(string.format("Auspex sanity finished: %s", summary))
	end

	if report_path then
		mod:echo(string.format("[sanity] report=%s", tostring(report_path)))
	end
end

local function _feature_localized(mod, key)
	local ok, value = pcall(function()
		return mod:localize(key)
	end)

	if not ok or value == nil or value == "" or value == key then
		return false, value
	end

	return true, value
end

local function _ensure_preview_ready(mod, run, case, display_mode)
	local enable_ok = _set_setting(mod, "enable_preview", true)
	local display_ok = _set_setting(mod, "live_display_mode", display_mode)
	local type_ok = _set_setting(mod, "preview_type", case.preview_type)
	local minigame_ok = case.enable_setting and _set_setting(mod, case.enable_setting, true) or true

	if not enable_ok or not display_ok or not type_ok or not minigame_ok then
		_append_result(mod, run, "fail", "preview.setup." .. case.id, "Failed to prime preview settings.", {
			display_mode = display_mode,
			enable_ok = enable_ok,
			minigame_ok = minigame_ok,
			type_ok = type_ok,
		})

		return false
	end

	return true
end

local function _stage_preflight(mod, run)
	local snapshot = run.capture_state()
	local ui_manager = Managers.ui

	if not ui_manager then
		_append_result(mod, run, "fail", "preflight.ui", "UI manager is unavailable. The suite cannot drive preview checks.")
	else
		_append_result(mod, run, "pass", "preflight.ui", "UI manager is available.")
	end

	if run.env.is_mod_active and not run.env.is_mod_active() then
		_append_result(mod, run, "warn", "preflight.mod", "Mod is currently soft-disabled. Settings checks will still run, but preview checks may skip.")
	else
		_append_result(mod, run, "pass", "preflight.mod", "Mod is active.")
	end

	if snapshot.chat_using_input then
		_append_result(mod, run, "warn", "preflight.chat", "Chat input is active. Preview checks may stall until chat focus is released.")
	end

	if snapshot.practice_active then
		run.env.abort_preview()
		_append_result(mod, run, "warn", "preflight.preview", "Closed an existing preview session before starting sanity checks.")
	end

	run.metadata.initial_state = snapshot

	return true
end

local function _stage_static_checks(mod, run)
	if type(mod.run_sanity_suite) ~= "function" then
		_append_result(mod, run, "fail", "static.entrypoint", "Missing `mod.run_sanity_suite` entrypoint.")
	else
		_append_result(mod, run, "pass", "static.entrypoint", "Sanity hotkey entrypoint is installed.")
	end

	if type(mod.toggle_preview) ~= "function" then
		_append_result(mod, run, "fail", "static.preview_entrypoint", "Missing `mod.toggle_preview`.")
	else
		_append_result(mod, run, "pass", "static.preview_entrypoint", "Preview toggle entrypoint is installed.")
	end

	if type(mod.set) ~= "function" or type(mod.get) ~= "function" then
		_append_result(mod, run, "fail", "static.settings_api", "DMF settings API is unavailable.")
	else
		_append_result(mod, run, "pass", "static.settings_api", "DMF settings API is available.")
	end

	for index = 1, #REQUIRED_LOCALIZATION_KEYS do
		local key = REQUIRED_LOCALIZATION_KEYS[index]
		local localized = _feature_localized(mod, key)

		if localized then
			_append_result(mod, run, "pass", "static.localization." .. key, "Localization key resolved.")
		else
			_append_result(mod, run, "warn", "static.localization." .. key, "Localization key is missing or unresolved.")
		end
	end

	_append_result(mod, run, "pass", "static.paths", "Recorded report and log paths.", {
		console_logs_dir = run.metadata.console_logs_dir,
		python_tool = run.metadata.python_tool,
		report_dir = run.metadata.report_dir,
	})

	return true
end

local function _stage_setting_roundtrip(mod, run)
	for _, id in ipairs({ "enable_decode_autosolve", "enable_drill_autosolve", "enable_frequency_autosolve", "enable_balance_autosolve", "enable_expedition_autosolve" }) do
		_set_setting(mod, id, true)
	end
	for index = 1, #SETTING_ROUNDTRIP_SPECS do
		local spec = SETTING_ROUNDTRIP_SPECS[index]
		local current_value = mod:get(spec.id)
		local target_value = _choose_alternate(spec, current_value)
		local ok, err = _set_setting(mod, spec.id, target_value)

		if not ok then
			_append_result(mod, run, "fail", "settings.roundtrip." .. spec.id, "Failed to set test value.", {
				error = err,
				target = target_value,
			})
		else
			local confirmed_value = mod:get(spec.id)

			if _settings_equal(confirmed_value, target_value) then
				_append_result(mod, run, "pass", "settings.roundtrip." .. spec.id, "Setting roundtrip succeeded.", {
					original = current_value,
					target = target_value,
				})
			else
				_append_result(mod, run, "fail", "settings.roundtrip." .. spec.id, "Setting did not retain the test value.", {
					confirmed = confirmed_value,
					original = current_value,
					target = target_value,
				})
			end
		end
	end

	return true
end

local function _advance_preview_queue(run)
	run.case_index = run.case_index + 1
	run.case_state = nil
	run.case_started_at = nil
	run.case_result_written = false
	run.case_minigame = nil
end

local function _close_preview_after_case(run)
	run.env.abort_preview()
	run.case_state = "closing"
	run.case_started_at = run.now()
end

local function _stage_preview_queue(mod, run, cases, display_mode, phase_id)
	local case = cases[run.case_index]
	local snapshot = run.capture_state()

	if not case then
		return true
	end

	if run.case_state == nil then
		if not _ensure_preview_ready(mod, run, case, display_mode) then
			_advance_preview_queue(run)

			return false
		end

		run.env.abort_preview()
		run.env.open_preview()
		run.case_state = "opening"
		run.case_started_at = run.now()

		return false
	end

	if run.case_state == "opening" then
		run.case_minigame = run.case_minigame or (run.env.practice_minigame and run.env.practice_minigame())
		-- Loading a view is not enough: allow it to render before reporting success.
		if run.now() - (run.case_started_at or run.now()) < 1 then
			return false
		end
		local opened = snapshot.preview_active or snapshot.stock_scanner_active

		if opened then
			if (snapshot.preview_active and (snapshot.preview_draw_error or (snapshot.preview_draw_frames or 0) == 0))
				or (snapshot.stock_scanner_active and (snapshot.stock_draw_frames or 0) == 0) then
				_append_result(mod, run, "fail", phase_id .. "." .. case.id, "Preview opened but did not render successfully.", {
					draw_error = snapshot.preview_draw_error,
					draw_frames = snapshot.preview_draw_frames,
				})
				_close_preview_after_case(run)
				return false
			end
			if display_mode == "overlay" then
				if snapshot.preview_active and snapshot.practice_active then
					_append_result(mod, run, "pass", phase_id .. "." .. case.id, "Overlay preview opened successfully.", {
						practice_item_mode = snapshot.practice_item_mode,
						practice_view_name = snapshot.practice_view_name,
						preview_type = case.preview_type,
					})
				else
					_append_result(mod, run, "warn", phase_id .. "." .. case.id, "Preview opened, but not in the expected overlay state.", {
						preview_active = snapshot.preview_active,
						stock_scanner_active = snapshot.stock_scanner_active,
						practice_item_mode = snapshot.practice_item_mode,
						practice_view_name = snapshot.practice_view_name,
						preview_type = case.preview_type,
					})
				end
			elseif snapshot.stock_scanner_active and (snapshot.stock_draw_frames or 0) > 0 then
				_append_result(mod, run, "pass", phase_id .. "." .. case.id, "Item-mode preview opened in the stock scanner view.", {
					practice_pending_item_mode = snapshot.practice_pending_item_mode,
					practice_view_name = snapshot.practice_view_name,
					preview_type = case.preview_type,
				})
			elseif snapshot.preview_active then
				_append_result(mod, run, "warn", phase_id .. "." .. case.id, "Item-mode preview fell back to overlay mode in this environment.", {
					game_mode = snapshot.game_mode,
					preview_type = case.preview_type,
				})
			end

			run.case_state = "solving"
			run.case_started_at = run.now()

			return false
		end

		if run.now() - (run.case_started_at or run.now()) > PREVIEW_TIMEOUT then
			_append_result(mod, run, "fail", phase_id .. "." .. case.id, "Preview case timed out before any expected view became active.", {
				display_mode = display_mode,
				game_mode = snapshot.game_mode,
				preview_type = case.preview_type,
			})
			_close_preview_after_case(run)
		end

		return false
	end

	if run.case_state == "solving" then
		local minigame = run.case_minigame
		if minigame and minigame:is_completed() then
			_append_result(mod, run, "pass", phase_id .. "." .. case.id .. ".solver", "Practice solver completed the minigame.", {
				seconds = run.now() - run.case_started_at,
			})
			_close_preview_after_case(run)
		elseif run.now() - run.case_started_at > 45 then
			_append_result(mod, run, "fail", phase_id .. "." .. case.id .. ".solver", "Practice solver did not complete before the deadline.", {
				stage = minigame and minigame:current_stage(),
			})
			_close_preview_after_case(run)
		end
		return false
	end

	if run.case_state == "closing" then
		local still_open = snapshot.practice_active
			or snapshot.preview_active
			or snapshot.stock_scanner_active

		if not still_open then
			_advance_preview_queue(run)
		elseif run.now() - (run.case_started_at or run.now()) > CLOSE_TIMEOUT then
			run.env.abort_preview()
			_append_result(mod, run, "warn", phase_id .. "." .. case.id .. ".close", "Forced preview cleanup after close timeout.")
			_advance_preview_queue(run)
		end

		return false
	end

	return false
end

local function _stage_live_runtime(mod, run)
	local snapshot = run.capture_state()
	local issue_count = 0

	run.metadata.final_runtime_state = snapshot

	if snapshot.game_mode == "hub" or snapshot.game_mode == "prologue_hub" then
		_append_result(mod, run, "skip", "runtime.live_context", "Live mission checks were skipped because the suite is running in hub context.", {
			game_mode = snapshot.game_mode,
		})

		return true
	end

	if snapshot.overlay_active and snapshot.stock_scanner_active then
		issue_count = issue_count + 1
		_append_result(mod, run, "warn", "runtime.overlay_overlap", "Overlay view and stock scanner view are both active.", {
			game_mode = snapshot.game_mode,
		})
	end

	if snapshot.scanner_searching_active and not snapshot.scanner_equipped_active and not snapshot.practice_active then
		issue_count = issue_count + 1
		_append_result(mod, run, "warn", "runtime.search_without_equipped", "Scanner searching is latched while the scanner is not marked equipped.")
	end

	if snapshot.world_scan_overlay_active and snapshot.world_scan_icons_active and mod:get("world_scan_display_mode") == "highlight" then
		issue_count = issue_count + 1
		_append_result(mod, run, "warn", "runtime.world_scan_mode", "World-scan icon view is active even though highlight-only mode is selected.")
	end

	if issue_count == 0 then
		_append_result(mod, run, "pass", "runtime.live_context", "Collected live runtime snapshot without obvious state conflicts.", {
			game_mode = snapshot.game_mode,
			live_minigame_type = snapshot.live_minigame_type,
			world_scan_scannable_count = snapshot.world_scan_scannable_count,
		})
	end

	return true
end

local function _stage_finalize(mod, run)
	run.env.abort_preview()

	return true
end

return function(mod, env)
	local function _new_run()
		local now = env.get_time or function()
			return 0
		end
		local capture_state = env.capture_state or function()
			return {}
		end

		return {
			capture_state = capture_state,
			case_index = 1,
			case_started_at = nil,
			case_state = nil,
			env = env,
			metadata = {
				compatibility_build = mod._compatibility_build,
				console_logs_dir = _console_logs_dir(),
				python_tool = PYTHON_TOOL_PATH,
				report_dir = REPORT_DIR,
				started_at = _timestamp(),
			},
			now = now,
			phase_index = 1,
			phases = {
				{
					id = "preflight",
					run = _stage_preflight,
				},
				{
					id = "static",
					run = _stage_static_checks,
				},
				{
					id = "settings",
					run = _stage_setting_roundtrip,
				},
				{
					id = "preview_overlay",
					run = function(local_mod, local_run)
						return _stage_preview_queue(local_mod, local_run, PREVIEW_TYPE_CASES, "overlay", "preview.overlay")
					end,
				},
				{
					id = "preview_item",
					run = function(local_mod, local_run)
						if local_mod:get("sanity_test_item_mode") == false then
							_append_result(local_mod, local_run, "skip", "preview.item", "Item-mode preview checks are disabled in settings.")

							return true
						end

						return _stage_preview_queue(local_mod, local_run, ITEM_MODE_CASES, "item", "preview.item")
					end,
				},
				{
					id = "runtime",
					run = _stage_live_runtime,
				},
				{
					id = "finalize",
					run = _stage_finalize,
				},
			},
			results = {},
			run_id = _filename_timestamp(),
			settings_snapshot = _snapshot_settings(mod),
			started_at_label = _timestamp(),
			summary = {
				fail = 0,
				pass = 0,
				skip = 0,
				warn = 0,
			},
		}
	end

	function mod.run_sanity_suite()
		if mod._sanity_run then
			mod:echo(string.format("[sanity] already running phase=%s", tostring(mod._sanity_run.phases[mod._sanity_run.phase_index] and mod._sanity_run.phases[mod._sanity_run.phase_index].id or "unknown")))

			return
		end

		mod._sanity_run = _new_run()
		_log_sanity_event("start", {
			run_id = mod._sanity_run.run_id,
			started_at = mod._sanity_run.started_at_label,
		})
		mod:notify("Auspex sanity suite started.")
	end

	function mod._sanity_update(dt, t)
		local run = mod._sanity_run

		if not run then
			return
		end

		local phase = run.phases[run.phase_index]

		if not phase then
			_finish_run(mod, run)

			return
		end

		local ok, completed_or_error = xpcall(function()
			return phase.run(mod, run)
		end, debug.traceback)

		if not ok then
			_append_result(mod, run, "fail", "phase." .. tostring(phase.id), "Sanity phase crashed.", {
				error = completed_or_error,
			})
			run.phase_index = #run.phases + 1
		elseif completed_or_error == true then
			run.phase_index = run.phase_index + 1
			run.case_index = 1
			run.case_started_at = nil
			run.case_state = nil
		end

		if run.phase_index > #run.phases then
			_finish_run(mod, run)
		end
	end
end
