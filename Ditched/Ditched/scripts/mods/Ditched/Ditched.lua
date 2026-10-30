local mod = get_mod("Ditched")

local ContentList = require("scripts/ui/view_elements/view_element_player_social_popup/view_element_player_social_popup_content_list")
local PartyImmateriumManager = require("scripts/managers/party_immaterium/party_immaterium_manager")
local SocialConstants = require("scripts/managers/data_service/services/social/social_constants")
local PartyConstants = require("scripts/settings/network/party_constants")

local PartyStatus = SocialConstants.PartyStatus
local PartyState = PartyConstants.State
local Managers = Managers

local DITCH_WINDOW = 30

local watched_party_id = nil
local present_members = {}
local departed_members = {}
local ditch_running = false

local function _reason(err)
	if type(err) == "table" then
		return tostring(err.error_details or err.error_code or "unknown")
	end

	return tostring(err)
end

local function _notify(text)
	local shown = pcall(function ()
		Managers.event:trigger("event_add_notification_message", "default", text)
	end)

	if not shown then
		mod:echo(text)
	end
end

local function _party()
	return Managers.party_immaterium
end

local function _now()
	local ok, t = pcall(function ()
		return Managers.time:time("main")
	end)

	return ok and t or nil
end

local function _in_mission()
	local ok, state = pcall(function ()
		return _party():current_state()
	end)

	return ok and state == PartyState.in_mission
end

local function _party_id(party)
	if not party then
		return ""
	end

	local ok, id = pcall(function ()
		return party:party_id()
	end)

	return ok and id or ""
end

local function _members(party)
	if not party then
		return {}
	end

	local ok, list = pcall(function ()
		return party:all_members()
	end)

	return (ok and list) or {}
end

local function _member_name(member)
	local ok, name = pcall(function ()
		return member:name()
	end)

	return (ok and name) or ""
end

local function _my_account_id(party)
	if not party then
		return nil
	end

	local ok, myself = pcall(function ()
		return party:get_myself()
	end)

	if ok and myself then
		return myself:account_id()
	end

	return nil
end

local function _refresh_membership()
	local party = _party()
	local party_id = _party_id(party)

	if party_id ~= watched_party_id then
		watched_party_id = party_id
		present_members = {}
		departed_members = {}
	end

	local seen = {}
	local members = _members(party)

	for i = 1, #members do
		local member = members[i]
		local account_id = member and member:account_id()

		if account_id then
			local name = _member_name(member)

			if name == "" then
				name = present_members[account_id] or ""
			end

			seen[account_id] = name
			departed_members[account_id] = nil
		end
	end

	local now = _now()

	for account_id, name in pairs(present_members) do
		if not seen[account_id] then
			departed_members[account_id] = {
				name = name,
				at = now,
			}
		end
	end

	present_members = seen
end

local function _others_remaining(exclude_account_id)
	local party = _party()
	local my_id = _my_account_id(party)
	local members = _members(party)
	local count = 0

	for i = 1, #members do
		local member = members[i]
		local account_id = member and member:account_id()

		if account_id and account_id ~= my_id and account_id ~= exclude_account_id then
			count = count + 1
		end
	end

	return count
end

local function _run_ditch(target_account_id)
	if ditch_running then
		return
	end

	local party = _party()

	if _party_id(party) == "" then
		return
	end

	local my_id = _my_account_id(party)
	local members = _members(party)
	local coming = {}

	for i = 1, #members do
		local member = members[i]
		local account_id = member and member:account_id()

		if account_id and account_id ~= target_account_id and account_id ~= my_id then
			coming[#coming + 1] = {
				account_id = account_id,
				name = _member_name(member),
			}
		end
	end

	ditch_running = true
	_notify(mod:localize("notify_started"))

	local started = pcall(function ()
		Managers.grpc:create_empty_party(Managers.connection.combined_hash):next(function (response)
			local code = "i:" .. tostring(response.party_id) .. ":" .. tostring(response.invite_token)

			return party:join_party(code)
		end):next(function ()
			_refresh_membership()

			if #coming == 0 then
				_notify(mod:localize("notify_none"))
			else
				_notify(mod:localize("notify_done", #coming))
			end

			for i = 1, #coming do
				local entry = coming[i]
				local queued, err = pcall(function ()
					party:invite_to_party(entry.account_id):catch(function (invite_error)
						_notify(mod:localize("notify_invite_failed", entry.name, _reason(invite_error)))
					end)
				end)

				if not queued then
					_notify(mod:localize("notify_invite_failed", entry.name, _reason(err)))
				end
			end

			ditch_running = false
		end):catch(function (chain_error)
			ditch_running = false

			_notify(mod:localize("notify_failed", _reason(chain_error)))
		end)
	end)

	if not started then
		ditch_running = false

		_notify(mod:localize("notify_failed", "call rejected"))
	end
end

local function _confirm_ditch(player_info, target_account_id)
	local name = ""
	local named, display = pcall(function ()
		return player_info:user_display_name()
	end)

	if named and display then
		name = display
	end

	local alone = _others_remaining(target_account_id) == 0
	local body_key = alone and "confirm_body_alone" or "confirm_body"

	Managers.event:trigger("event_show_ui_popup", {
		title_text_unlocalized = mod:localize("confirm_title"),
		description_text_unlocalized = mod:localize(body_key, name),
		options = {
			{
				close_on_pressed = true,
				text = "loc_popup_button_confirm",
				callback = function ()
					_run_ditch(target_account_id)
				end,
			},
			{
				close_on_pressed = true,
				hotkey = "back",
				text = "loc_popup_button_cancel",
			},
		},
	})
end

local function _begin_ditch(player_info)
	local ok, target_account_id = pcall(function ()
		return player_info:account_id()
	end)

	if not ok or not target_account_id then
		return
	end

	if mod:get("confirm_first") then
		_confirm_ditch(player_info, target_account_id)
	else
		_run_ditch(target_account_id)
	end
end

local function _append_ditch_item(items, count, player_info)
	if player_info:is_myself() then
		return nil
	end

	if player_info:party_status() ~= PartyStatus.mine then
		return nil
	end

	if _party_id(_party()) == "" then
		return nil
	end

	local index = count + 1
	local item = {}

	item.blueprint = "button"
	item.label = mod:localize("ditch_button")
	item.callback = function ()
		_begin_ditch(player_info)
	end

	items[index] = item

	return index
end

local function _recently_departed(account_id)
	local departed = departed_members[account_id]
	local now = _now()

	if not departed or not departed.at or not now then
		return false
	end

	return now - departed.at <= DITCH_WINDOW
end

local function _looks_like_a_ditch(inviter_account_id, invite_party_id)
	if not mod:get("answer_invites") then
		return false
	end

	if _in_mission() then
		return false
	end

	if not _recently_departed(inviter_account_id) and not present_members[inviter_account_id] then
		return false
	end

	if invite_party_id == _party_id(_party()) then
		return false
	end

	return _others_remaining(inviter_account_id) > 0
end

local function _show_ditch_prompt(party, party_id, invite_token, inviter_account_id)
	local departed = departed_members[inviter_account_id]
	local name = (departed and departed.name) or present_members[inviter_account_id] or ""

	party:_close_invite_popup(party_id)

	Managers.event:trigger("event_show_ui_popup", {
		title_text_unlocalized = mod:localize("prompt_title"),
		description_text_unlocalized = mod:localize("prompt_body", name),
		options = {
			{
				close_on_pressed = true,
				text = "loc_popup_button_confirm",
				callback = function ()
					pcall(function ()
						party._invite_popups[party_id] = nil

						party:join_party({
							party_id = party_id,
							invite_token = invite_token,
						})
					end)
				end,
			},
			{
				close_on_pressed = true,
				hotkey = "back",
				text = "loc_popup_button_cancel",
				callback = function ()
					pcall(function ()
						party._invite_popups[party_id] = nil

						party:_decline_party_invite(party_id, invite_token)
					end)
				end,
			},
		},
	}, function (id)
		pcall(function ()
			party._invite_popups[party_id] = id
		end)
	end)
end

mod:hook(ContentList, "from_player_info", function (func, parent, player_info)
	local items, count = func(parent, player_info)

	local ok, index = pcall(_append_ditch_item, items, count, player_info)

	if ok and index then
		return items, index
	end

	return items, count
end)

mod:hook(PartyImmateriumManager, "_handle_party_update_event", function (func, self, event)
	func(self, event)

	pcall(_refresh_membership)
end)

mod:hook(PartyImmateriumManager, "_handle_immaterium_invite", function (func, self, party_id, invite_token, inviter_account_id)
	local matched, is_ditch = pcall(_looks_like_a_ditch, inviter_account_id, party_id)

	if not matched or not is_ditch then
		return func(self, party_id, invite_token, inviter_account_id)
	end

	local shown = pcall(_show_ditch_prompt, self, party_id, invite_token, inviter_account_id)

	if not shown then
		return func(self, party_id, invite_token, inviter_account_id)
	end
end)

mod.on_all_mods_loaded = function ()
	pcall(_refresh_membership)
end

mod.on_game_state_changed = function ()
	pcall(_refresh_membership)
end
