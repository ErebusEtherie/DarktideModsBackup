local mod = get_mod("scores-awards-plugin")
local scoreboard = get_mod("scores")

local Managers = Managers
local ChatManagerConstants = mod:original_require("scripts/foundation/managers/chat/chat_manager_constants")
local CLASS = CLASS
local math_random = math.random
local string_format = string.format
local string_gsub = string.gsub
local string_sub = string.sub
local table_concat = table.concat
local table_sort = table.sort

local send_retry_delay = 5
local base_initial_send_delay = 3
local staggered_initial_send_delay = 3
local max_send_attempts = 4
local max_no_channel_attempts = 2
local scoreboard_announcement_prefix = "[Scores]"
local signature_awards_color = {169, 191, 153}
local fallback_award_tier = 5
local award_tier_colors = {
	[1] = {255, 154, 58},
	[2] = {188, 116, 255},
	[3] = {92, 170, 255},
	[4] = {126, 211, 89},
	[5] = {220, 220, 220},
}

local chat_receive_methods = {
	"add_message",
	"_add_message",
	"append_message",
	"_append_message",
	"event_add_message",
	"_event_add_message",
	"add_chat_message",
	"_add_chat_message",
	"message_received",
	"_message_received",
	"channel_message_received",
	"_channel_message_received",
	"receive_channel_message",
	"_receive_channel_message",
	"received_channel_message",
	"_received_channel_message",
	"on_channel_message",
	"_on_channel_message",
	"on_message_received",
	"_on_message_received",
}

local award_rows = {
	{row_name = "damage_dealt", label = "award_destroyer", direction = "highest", require_positive = true, priority = 1},
	{row_name = "kills", label = "award_slayer", direction = "highest", require_positive = true, priority = 1},
	{row_name = "damage_taken", label = "award_survivalist", direction = "lowest", priority = 1},
	{row_name = "operated", label = "award_operative", direction = "highest", require_positive = true, priority = 1},
	{row_name = "special_threats", label = "award_specialist", direction = "highest", require_positive = true, priority = 2},
	{row_name = "melee_ranged_threats", label = "award_elite_hunter", direction = "highest", require_positive = true, priority = 2},
	{row_name = "lesser_enemies", label = "award_crowd_clearer", direction = "highest", require_positive = true, priority = 2},
	{row_name = "boss_damage_dealt", label = "award_boss_breaker", direction = "highest", require_positive = true, priority = 2},
	{row_name = "overkill_damage_dealt", label = "award_overkiller", direction = "highest", require_positive = true, priority = 3},
	{row_name = "weakspot_hits", label = "award_sharpshooter", direction = "highest", require_positive = true, priority = 2},
	{row_name = "weakspot_hit_percent", label = "award_surgical", tie_break_rows = "weakspot_damaging_hits", direction = "highest", require_positive = true, priority = 3},
	{row_name = "accuracy", label = "award_deadeye", tie_break_rows = "ranged_shots_hit", direction = "highest", require_positive = true, priority = 3},
	{row_name = "critical_hits", label = "award_critical_edge", tie_break_rows = "critical_damaging_hits", direction = "highest", require_positive = true, priority = 3},
	{row_name = "ranged_kills", label = "award_gunner", direction = "highest", require_positive = true, priority = 3},
	{row_name = "melee_kills", label = "award_brawler", direction = "highest", require_positive = true, priority = 3},
	{row_name = "revived_rescued", label = "award_lifeline", direction = "highest", require_positive = true, priority = 3},
	{row_name = "team_saves", label = "award_guardian", direction = "highest", require_positive = true, priority = 3},
	{row_name = "coherency_efficiency", label = "award_coherent", direction = "highest", require_positive = true, priority = 3},
	{row_name = "combat_ability_uses", label = "award_ability_specialist", direction = "highest", require_positive = true, priority = 3},
	{row_name = "resources_collected", label = "award_scavenger", direction = "highest", require_positive = true, priority = 3},
	{row_name = "plasteel", label = "award_plasteel_prospector", direction = "highest", require_positive = true, priority = 4},
	{row_name = "diamantine", label = "award_diamantine_prospector", direction = "highest", require_positive = true, priority = 4},
	{
		row_name = "ammo_collected",
		label = "award_quartermaster",
		labels = {[true] = "award_ammo_efficient", [false] = "award_quartermaster"},
		setting = "ammo_efficiency",
		default_setting = true,
		tie_break_rows = {[true] = "ammo_score_nominal"},
		direction = "highest",
		require_positive = true,
		priority = 3,
	},
	{row_name = "attacks_blocked", label = "award_bulwark", direction = "highest", require_positive = true, priority = 3},
	{row_name = "deaths", label = "award_hard_to_kill", direction = "lowest", priority = 4},
	{row_name = "times_downed", label = "award_untouchable", direction = "lowest", priority = 4},
	{row_name = "times_disabled", label = "award_unstoppable", direction = "lowest", priority = 4},
	{row_name = "heal_station_used", label = "award_self_sufficient", direction = "lowest", priority = 4},
}

local fallback_awards = {"award_persistent", "award_dependable", "award_steady"}

local function starts_with(value, prefix)
	return type(value) == "string" and string_sub(value, 1, #prefix) == prefix
end

local function color_text(text, color)
	return string_format("{#color(%d,%d,%d)}%s{#reset()}", color[1], color[2], color[3], text)
end

local function award_tier_color(tier)
	return award_tier_colors[tier] or award_tier_colors[fallback_award_tier]
end

local function strip_color_tags(text)
	return type(text) == "string" and string_gsub(text, "{#.-%}", "") or text
end

local function announcement_prefix()
	return color_text(mod:localize("announcement_prefix"), signature_awards_color)
end

local function extract_message_text(value, visited, depth)
	if type(value) == "string" then
		return value
	end
	if type(value) ~= "table" then
		return nil
	end

	visited = visited or {}
	if visited[value] then
		return nil
	end
	visited[value] = true
	depth = depth or 0
	if depth > 3 then
		return nil
	end

	for _, key in ipairs({"message", "text", "body", "content", "localized_message"}) do
		local text = extract_message_text(value[key], visited, depth + 1)
		if text then
			return text
		end
	end

	for _, nested in pairs(value) do
		local text = extract_message_text(nested, visited, depth + 1)
		if text then
			return text
		end
	end
end

local function hook_chat_method(class, method_name, hook_key)
	if type(method_name) ~= "string" or not class or type(class[method_name]) ~= "function" or mod[hook_key] then
		return false
	end

	local ok = pcall(function()
		mod:hook_safe(class, method_name, function(_, ...)
			mod:track_award_chat_message(...)
		end)
	end)
	mod[hook_key] = ok or nil
	return ok
end

local function hook_chat_class(class, class_key)
	if not class then
		return false
	end

	local hooked = false
	for i = 1, #chat_receive_methods do
		local method_name = chat_receive_methods[i]
		hooked = hook_chat_method(class, method_name, "_award_chat_hook_"..class_key.."_"..method_name) or hooked
	end
	return hooked
end

local function hook_chat_manager()
	local chat_manager_class
	local ok, required = pcall(mod.original_require, mod, "scripts/foundation/managers/chat/chat_manager")
	if ok then
		chat_manager_class = required
	end

	local hooked = hook_chat_class(chat_manager_class, "manager_class")
	hooked = hook_chat_class(Managers and Managers.chat, "manager_instance") or hooked
	return hooked
end

local function install_award_chat_hooks()
	local hooked = hook_chat_manager()
	hooked = hook_chat_class(CLASS and CLASS.ConstantElementChat, "constant_element") or hooked
	hooked = hook_chat_class(CLASS and CLASS.HudElementChat, "hud_element") or hooked
	return hooked
end

function mod:set_scoreboard_dependency(scoreboard_mod)
	scoreboard = scoreboard_mod
end

local function all_rows(sorted_rows)
	local result = {{}}
	local seen = {}
	for _, group in pairs(sorted_rows or {}) do
		for _, row in pairs(group) do
			result[1][#result[1] + 1] = row
			seen[row.name] = true
		end
	end
	for _, row in pairs(scoreboard.registered_scoreboard_rows or {}) do
		if row.name and not seen[row.name] then
			result[1][#result[1] + 1] = row
			seen[row.name] = true
		end
	end
	return result
end

local function row_lookup(sorted_rows)
	local rows = {}
	for _, group in pairs(sorted_rows or {}) do
		for _, row in pairs(group) do rows[row.name] = row end
	end
	return rows
end

local function player_marker(player, name)
	return scoreboard:safe_player_call(player, name)
end

local function is_bot_player(player)
	local is_bot = player_marker(player, "is_bot")
	if is_bot ~= nil then return is_bot == true end
	local bot = player_marker(player, "bot")
	if bot ~= nil then return bot == true end
	local is_human = player_marker(player, "is_human_controlled")
	if is_human ~= nil then return is_human == false end
	local human = player_marker(player, "human_controlled")
	if human ~= nil then return human == false end
	return false
end

local function award_players(model)
	local players = {}
	for i = 1, math.min(#(model.players or {}), 4) do
		local player = model.players[i]
		local account_id = scoreboard:account_id_from_player(player)
		if account_id and not is_bot_player(player) then
			players[#players + 1] = {player = player, account_id = account_id, index = i}
		end
	end
	return players
end

local function sorted_scores(model, players, direction, require_positive, tie_break_data)
	local scores = {}
	for i = 1, #players do
		local account_id = players[i].account_id
		local row_data = model.display_data and model.display_data[account_id]
		local score = row_data and row_data.score
		if score ~= nil and (not require_positive or score > 0) then
			local tie_values = tie_break_data and tie_break_data[account_id]
			scores[#scores + 1] = {
				account_id = account_id,
				score = score,
				tie_break_score = tie_values and tie_values.score or 0,
				player_index = players[i].index,
			}
		end
	end
	table_sort(scores, function(a, b)
		if a.score == b.score then
			if a.tie_break_score ~= b.tie_break_score then return a.tie_break_score > b.tie_break_score end
			return a.player_index < b.player_index
		end
		if direction == "lowest" then
			return a.score < b.score
		end
		return a.score > b.score
	end)
	return scores
end

local function player_index(players, account_id)
	for i = 1, #players do
		if players[i].account_id == account_id then return i end
	end
	return 999
end

local function configured_value(award, values)
	if not values then return nil end
	if not award.setting then return values end
	local setting_value = scoreboard:get(award.setting)
	if setting_value == nil then setting_value = award.default_setting end
	return values[setting_value]
end

local function candidates(sorted_rows, groups, loaded_players)
	local complete_rows = all_rows(sorted_rows)
	local rows = row_lookup(complete_rows)
	local players
	local result = {}
	for award_index = 1, #award_rows do
		local award = award_rows[award_index]
		local row = rows[award.row_name]
		if row and (not scoreboard.row_setting_valid or scoreboard:row_setting_valid(row)) then
			local model = scoreboard:row_display_model(row, complete_rows, groups, loaded_players, false, true)
			players = players or award_players(model)
			local tie_break_row = rows[configured_value(award, award.tie_break_rows)]
			local scores = sorted_scores(model, players, award.direction, award.require_positive, tie_break_row and tie_break_row.data)
			local label = configured_value(award, award.labels) or award.label
			for rank = 1, #scores do
				if #players == 1 or rank < #players then
					result[#result + 1] = {
						account_id = scores[rank].account_id,
						label = label,
						rank = rank,
						priority = award.priority or 99,
						award_index = award_index,
						player_index = player_index(players, scores[rank].account_id),
					}
				end
			end
		end
	end
	table_sort(result, function(a, b)
		if a.rank ~= b.rank then return a.rank < b.rank end
		if a.priority ~= b.priority then return a.priority < b.priority end
		if a.player_index ~= b.player_index then return a.player_index < b.player_index end
		return a.award_index < b.award_index
	end)
	return players or {}, result
end

function mod:award_assignments(sorted_rows, groups, loaded_players)
	local players, available = candidates(sorted_rows, groups, loaded_players)
	local assigned_players, used_awards, assignments = {}, {}, {}
	for i = 1, #available do
		local candidate = available[i]
		if not assigned_players[candidate.account_id] and not used_awards[candidate.label] then
			assigned_players[candidate.account_id] = true
			used_awards[candidate.label] = true
			assignments[#assignments + 1] = candidate
		end
	end
	local fallback_index = 1
	for i = 1, #players do
		local player = players[i]
		if not assigned_players[player.account_id] then
			assignments[#assignments + 1] = {
				account_id = player.account_id,
				player_index = player.index,
				label = fallback_awards[fallback_index] or fallback_awards[#fallback_awards],
				priority = fallback_award_tier,
			}
			fallback_index = fallback_index + 1
		end
	end
	table_sort(assignments, function(a, b) return a.player_index < b.player_index end)
	return assignments, players
end

local function connected_channels(chat_manager)
	if type(chat_manager.connected_chat_channels) ~= "function" then return {} end
	local ok, channels = pcall(chat_manager.connected_chat_channels, chat_manager)
	return ok and channels or {}
end

local function chat_channel_handle(chat_manager)
	local channels = connected_channels(chat_manager)
	local tags = ChatManagerConstants and ChatManagerConstants.ChannelTag
	for _, wanted_tag in ipairs({tags and tags.MISSION, tags and tags.PARTY}) do
		if wanted_tag then
			for handle, channel in pairs(channels) do
				if channel.tag == wanted_tag then return handle end
			end
		end
	end
	for handle in pairs(channels) do return handle end
end

function mod:send_award_message(message)
	local chat_manager = Managers and Managers.chat
	if not chat_manager or type(chat_manager.send_channel_message) ~= "function" then return false, "no_channel" end
	local handle = chat_channel_handle(chat_manager)
	if not handle then return false, "no_channel" end
	local ok = pcall(chat_manager.send_channel_message, chat_manager, handle, message)
	return ok, ok and nil or "send_failed"
end

function mod:track_award_chat_message(...)
	for i = 1, select("#", ...) do
		local value = select(i, ...)
		local text = extract_message_text(value)
		if starts_with(strip_color_tags(text), scoreboard_announcement_prefix) then
			local pending = self.award_announcement_pending
			if pending and pending.local_only then
				return true
			end
			self.award_announcement_seen = true
			if self.award_announcement_pending and not self.award_announcement_sent then
				self.award_announcement_sent = true
				self.award_announcement_pending = nil
				self.award_announcement_retry_timer = nil
			end
			return true
		end
	end
	return false
end

function mod:install_award_chat_hooks()
	self._award_chat_hooks_installed = install_award_chat_hooks() or self._award_chat_hooks_installed
end

function mod:update_award_chat_hooks(dt)
	if self._award_chat_hooks_installed then
		return
	end

	self.award_chat_hook_retry_timer = (self.award_chat_hook_retry_timer or 0) - dt
	if self.award_chat_hook_retry_timer <= 0 then
		self.award_chat_hook_retry_timer = 1
		self:install_award_chat_hooks()
	end
end

function mod:clear_award_announcements()
	self.award_announcement_sent = nil
	self.award_announcement_seen = nil
	self.award_announcement_pending = nil
	self.award_announcement_retry_timer = nil
end

function mod:announce_awards(sorted_rows, groups, loaded_players, is_history, end_view)
	local local_only = self:get("award_announcements_local_only") == true
	if not end_view
		or is_history
		or self.award_announcement_sent
		or self.award_announcement_pending
		or (not local_only and self.award_announcement_seen)
		or not self:get("award_announcements") then
		return
	end
	local assignments, players = self:award_assignments(sorted_rows, groups, loaded_players)
	if #assignments == 0 or #players == 0 then self.award_announcement_sent = true return end
	local player_lookup = {}
	for i = 1, #players do player_lookup[players[i].account_id] = players[i].player end
	local parts = {}
	for i = 1, #assignments do
		local assignment = assignments[i]
		local name = scoreboard:safe_player_call(player_lookup[assignment.account_id], "name") or "Player"
		parts[#parts + 1] = string_format("%s : %s", name, color_text(self:localize(assignment.label), award_tier_color(assignment.priority)))
	end
	self.award_announcement_pending = {
		message = announcement_prefix().." "..table_concat(parts, " // "),
		attempts = 0,
		local_only = local_only,
	}
	self.award_announcement_retry_timer = base_initial_send_delay + math_random() * staggered_initial_send_delay
end

function mod:flush_award_announcement()
	local pending = self.award_announcement_pending
	if not pending or self.award_announcement_sent then return end
	if pending.local_only then
		self:echo(pending.message)
		self.award_announcement_sent = true
		self.award_announcement_pending = nil
		self.award_announcement_retry_timer = nil
		return
	end
	if self.award_announcement_seen then
		self.award_announcement_sent = true
		self.award_announcement_pending = nil
		self.award_announcement_retry_timer = nil
		return
	end
	local sent, reason = self:send_award_message(pending.message)
	if sent then
		self.award_announcement_sent = true
		self.award_announcement_pending = nil
		self.award_announcement_retry_timer = nil
		return
	end
	pending.attempts = pending.attempts + 1
	local limit = reason == "no_channel" and max_no_channel_attempts or max_send_attempts
	if pending.attempts >= limit then
		self.award_announcement_sent = true
		self.award_announcement_pending = nil
		self.award_announcement_retry_timer = nil
	else
		self.award_announcement_retry_timer = send_retry_delay
	end
end

function mod:update_award_announcements(dt)
	if not self.award_announcement_pending or self.award_announcement_sent then return end
	self.award_announcement_retry_timer = (self.award_announcement_retry_timer or 0) - dt
	if self.award_announcement_retry_timer <= 0 then self:flush_award_announcement() end
end

return mod
