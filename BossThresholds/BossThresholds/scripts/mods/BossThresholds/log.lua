local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- The one place this mod writes a line. Every line is `BT <kind> key=value ...` so a mission's log can
-- be read back with grep.
--
-- Always mod:info("%s", line), never mod:info(line). DMF runs string.format on its first argument, so a
-- finished line containing `%` (a percentage, or a breed name a patch might give one) is silently
-- dropped, or worse, consumes arguments that are not there.
--
-- And no `%` in the line at all: it is spelled `pct` (one word, so a value stays one grep token). With
-- DMF's "Output Logs to Developer Console" option on (new in DMF, 2026-08-19), DMF prints through the
-- game's own Log._default_print, which runs string.format over the finished line again. A `%` then throws,
-- DMF's report of the error carries it too, and the game closes: RitualDangerZones 1.4.0 did that to a
-- player on 2026-10-11. A hook_error line carries a Lua error message, which can hold one.
local Log = {}

local function without_percent(text)
	return (string.gsub(tostring(text), "%%", "pct"))
end

local function format_value(value)
	if value == nil then
		return "-"
	end
	local kind = type(value)
	if kind == "number" then
		-- Counts, ids and sections are whole numbers and read wrong as "6.0". Distances and times that
		-- land exactly on a whole metre or second print the same way, which loses nothing.
		if value == math.floor(value) and math.abs(value) < 1e15 then
			return string.format("%d", value)
		end
		return string.format("%.1f", value)
	end
	if kind == "boolean" then
		return value and "yes" or "no"
	end
	return tostring(value)
end

-- pairs_list is an array of { key, value } pairs, in the order they should print. A nil value is a
-- legitimate "unknown" and prints as `-`.
function Log.line(kind, pairs_list)
	local ok, line = pcall(function()
		local parts = { "BT", tostring(kind) }
		for i = 1, #(pairs_list or {}) do
			local pair = pairs_list[i]
			parts[#parts + 1] = tostring(pair[1]) .. "=" .. format_value(pair[2])
		end
		return table.concat(parts, " ")
	end)
	if not ok then
		line = "BT log_error kind=" .. tostring(kind) .. " reason=" .. tostring(line)
	end
	line = without_percent(line)
	-- The BT lines are the Phase 0 validation log, behind the debug_log setting. A hook error always
	-- logs: it is the one line a user without the debug log on still needs to send.
	local Settings = modules.Settings
	local debug = not Settings or Settings.debug_log()
	if debug or kind == "hook_error" then
		mod:info("%s", line)
	end
	return line
end

-- True the first time a game table is seen. DMF replays a hook_require callback on every instance of the
-- file in its require store, and the game re-requires some files (the world-markers HUD element on every
-- HUD rebuild) while class() hands back the same class table each time. Hooking it again makes DMF print
-- "Attempting to rehook active hook" for every method, so each callback hooks a table only once.
local hooked = setmetatable({}, { __mode = "k" })
function Log.first_hook(game_table)
	if type(game_table) ~= "table" or hooked[game_table] then
		return false
	end
	hooked[game_table] = true
	return true
end

function Log.raw(text)
	mod:info("%s", without_percent(text))
end

modules.Log = Log
return Log
