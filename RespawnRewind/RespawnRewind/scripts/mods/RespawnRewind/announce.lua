local mod = get_mod("RespawnRewind")

-- ##### Chat announcement ############################################################################
-- Opt-in ("announce_in_chat", off by default). Once per respawn episode, when a short fall-back would
-- move a dead teammate's respawn a long way closer, say so in the mission chat, in words a player without
-- this mod can act on: the hold-back marker means nothing to someone who cannot see it.
--
-- Off by default because it sends text to real players, often strangers, and once per episode for the
-- same reason. Sent through ChatManager.send_channel_message on the connected channel tagged MISSION, the
-- call the game's own chat box makes (constant_element_chat.lua). With no mission channel (solo play) the
-- text is shown to this player only, marked as not sent, so the feature can be tried out offline.
--
-- Two players running this mod would both announce. Each waits a random 0.5 to 2.5 seconds before
-- sending and stays quiet if another announcement arrived in the meantime, recognised by its prefix.
--
-- The text is in the sender's game language (RespawnRewind_localization.lua), with a singular and a
-- plural form since most of the twelve languages conjugate by number. The prefix stays English in every
-- language: it is how the other copy recognises an announcement, whatever language its sender plays in.
local Announce = {}

-- Every line this mod logs goes through here, with each percent sign spelled out; RespawnRewind.lua uses
-- it too (it loads this file first). With DMF's "Output Logs to Developer Console" option on (new in DMF,
-- 2026-08-19), DMF prints through the game's own Log._default_print, which runs string.format over the
-- finished line again: a "%" throws, DMF's report of that error carries it too, and the game closes.
-- RitualDangerZones 1.4.0 did that to a player on 2026-10-11. These lines carry teammates' names and
-- chat text, which this mod does not control.
function mod.log_text(text)
	return (string.gsub(tostring(text), "%%", " pct"))
end

local function info(text)
	mod:info("%s", mod.log_text(text))
end

local PREFIX = "[Respawn Rewind]"

-- A fall-back longer than this is not "nearby", and the team is unlikely to do it mid-fight.
local MAX_FALLBACK = 40
-- The respawn has to move at least this much closer for the message to be worth sending.
local MIN_GAIN = 25
local DELAY_MIN, DELAY_SPREAD = 0.5, 2.0
-- Another player's announcement heard this recently counts for the current episode.
local HEARD_WINDOW = 20

-- episode = { due = seconds until send, or nil; done = true once sent or skipped }
local episode = nil
local heard_t = nil
local last_sent = nil

local function now()
	local time = Managers.time
	if not (time and time.time) then
		return 0
	end
	local ok, t = pcall(time.time, time, "main")
	return (ok and type(t) == "number") and t or 0
end

local function announce_enabled()
	return mod:get("announce_in_chat") == true
end

local function join_names(names)
	local n = #names
	if n == 0 then
		return mod:localize("announce_someone")
	elseif n == 1 then
		return names[1]
	end
	return table.concat(names, mod:localize("announce_separator"), 1, n - 1) .. mod:localize("announce_and") .. names[n]
end

-- The message for this model, or nil when it is not worth sending. ahead is the team's furthest-ahead
-- route progress, the number the game's rule uses. All three distances are along the route.
function Announce.message(model, ahead, names)
	if not (model and model.active and model.active.distance and model.runback_offset
		and model.runback_beacon_distance and ahead) then
		return nil
	end
	local fall_back = math.ceil(math.max(model.runback_offset, 0) + 1)
	local gain = model.active.distance - model.runback_beacon_distance
	if fall_back > MAX_FALLBACK or gain < MIN_GAIN then
		return nil
	end
	local respawn_ahead = math.max(0, math.floor(model.active.distance - ahead + 0.5))
	-- Placeholders in this order in every language: who, metres ahead, metres to fall back, metres closer.
	local key = (#names > 1) and "announce_message_many" or "announce_message_one"
	return PREFIX .. " " .. mod:localize(key, join_names(names), respawn_ahead, fall_back, math.floor(gain + 0.5))
end

local function mission_channel()
	local chat = Managers.chat
	if not (chat and chat.connected_chat_channels) then
		return nil
	end
	local ok, channels = pcall(chat.connected_chat_channels, chat)
	if not ok or type(channels) ~= "table" then
		return nil
	end
	for handle, channel in pairs(channels) do
		if channel.tag == "MISSION" then
			return handle
		end
	end
	return nil
end

local function send(text)
	local handle = mission_channel()
	if handle then
		last_sent = text
		local ok, err = pcall(Managers.chat.send_channel_message, Managers.chat, handle, text)
		if ok then
			info("RR announce: sent: " .. text)
		else
			info("RR announce: send failed (" .. tostring(err) .. "): " .. text)
		end
	else
		mod:echo("%s", mod.log_text("(Respawn Rewind, not sent: no mission chat) " .. text))
		info("RR announce: no mission chat, shown locally: " .. text)
	end
end

-- Every refresh while a respawn episode is showing markers. dt is the refresh interval.
function Announce.update(model, ahead, names, dt)
	if not announce_enabled() then
		return
	end
	episode = episode or {}
	if episode.done then
		return
	end
	if heard_t and now() - heard_t < HEARD_WINDOW then
		episode.done = true
		info("RR announce: another player announced this respawn, staying quiet")
		return
	end
	local text = Announce.message(model, ahead, names)
	if episode.due then
		episode.due = episode.due - (dt or 0)
		if episode.due > 0 then
			return
		end
		episode.due = nil
		-- Re-checked with this refresh's numbers: the team may have fallen back during the wait.
		if text then
			episode.done = true
			send(text)
		end
		return
	end
	if text then
		episode.due = DELAY_MIN + math.random() * DELAY_SPREAD
	end
end

function Announce.end_episode()
	episode = nil
end

-- Another player's announcement, recognised by its prefix. This player's own message comes back through
-- the same event and is ignored.
mod:hook_safe(CLASS.ConstantElementChat, "cb_chat_manager_message_recieved", function(_self, _channel_handle, _participant, message)
	local body = type(message) == "table" and message.message_body
	if type(body) == "string" and body:sub(1, #PREFIX) == PREFIX and body ~= last_sent then
		heard_t = now()
	end
end)

return Announce
