local mod = get_mod("what_loadout")
local I18n = mod.what_loadout_load_module("what_loadout_i18n")
local Names = mod.what_loadout_load_module("what_common/names")
local BuildSave = {}
local pending
local CONFIRM_SECONDS = 5

local function notify(key, ...)
	if type(mod.notify_user) == "function" then
		mod.notify_user(key, key == "wl_build_confirm", ...)
	else
		mod:notify("%s", I18n.format(key, ...))
	end
end

function BuildSave.cancel(owner)
	if pending and (owner == nil or pending.owner == owner) then pending = nil end
end

-- Owners identify the visible card/header, so rebuilding or changing views
-- cannot confirm a click made on an older card. The record also has to match.
function BuildSave.click(owner, record, name)
	local player = type(record) == "table" and type(record.player) == "table" and record.player or {}
	name = tostring(name or Names.shown(mod, player.name, player.gender) or "Unknown")
	if not owner or type(record) ~= "table" or type(record.player) ~= "table" then
		pending = nil
		notify("wl_build_unavailable", name)
		return
	end
	local now = Managers.time:time("main")
	if not pending or pending.owner ~= owner or pending.record ~= record
			or now < pending.started or now > pending.started + CONFIRM_SECONDS then
		pending = { owner = owner, record = record, started = now }
		notify("wl_build_confirm", name)
		return
	end

	-- Consume confirmation before writing, including when saving fails.
	pending = nil
	local ok, saved, added, saved_name, count = pcall(mod.stats_save_build, record)
	if not ok or saved ~= true then
		notify("wl_build_save_failed", name, tostring(ok and added or saved))
	elseif added then
		notify("wl_build_saved", Names.shown(mod, saved_name, player.gender) or name, tonumber(count) or 0)
	else
		notify("wl_build_exists", Names.shown(mod, saved_name, player.gender) or name)
	end
end

function BuildSave.bind(widget, profile, name)
	local hotspot = widget and widget.content.wl_crest_hotspot
	if not hotspot then return end
	local record = mod.stats_build_snapshot(profile)
	hotspot.pressed_callback = function()
		BuildSave.click(widget, record, name)
	end
end

return BuildSave
