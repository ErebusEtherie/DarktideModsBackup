local mod = get_mod("vox-caster")
local CLASS = CLASS
local unpack = table.unpack or unpack
local ChatManagerConstants = require("scripts/foundation/managers/chat/chat_manager_constants")

local transform = mod:io_dofile("vox-caster/scripts/mods/vox-caster/vox_caster_transform")
local expedition = mod:io_dofile("vox-caster/scripts/mods/vox-caster/vox_caster_expedition")
local profiles = mod:io_dofile("vox-caster/scripts/mods/vox-caster/vox_caster_profiles")
local class_transform = mod:io_dofile("vox-caster/scripts/mods/vox-caster/vox_caster_class_transform")

local COMMUNICATION_WHEEL_MESSAGES = {
	loc_communication_wheel_need_health = true,
	loc_communication_wheel_thanks = true,
	loc_communication_wheel_need_ammo = true,
}

local COMMUNICATION_WHEEL_PRESET_INPUTS = {
	loc_communication_wheel_thanks = "thanks",
}

local DEFAULT_STYLE_INTENSITY = 50

local function text_conversion_enabled()
	return mod:get("conversion_enabled") ~= false
end

local function prefab_messages_enabled()
	return mod:get("prefab_messages_enabled") ~= false
end

local function local_player_class_profile()
	local player_manager = Managers and Managers.player
	local player = player_manager and player_manager:local_player(1)
	local profile = player and player:profile()
	local archetype_name = profile and profile.archetype and profile.archetype.name

	local profile_id, class_profile = profiles.identify(archetype_name)
	if class_profile and mod:get(class_profile.setting_id) ~= false then
		return profile_id, class_profile
	end
end

local function preset_settings()
	return {
		gg = mod:get("preset_gg") ~= false,
		nt = mod:get("preset_nt") ~= false,
		hello = mod:get("preset_hello") ~= false,
		cya = mod:get("preset_cya") ~= false,
		thanks = mod:get("preset_thanks") ~= false,
		affirmative = mod:get("preset_affirmative") ~= false,
		negative = mod:get("preset_negative") ~= false,
		apology = mod:get("preset_apology") ~= false,
		praise = mod:get("preset_praise") ~= false,
		welcome = mod:get("preset_welcome") ~= false,
		afk = mod:get("preset_afk") ~= false,
		brb = mod:get("preset_brb") ~= false,
		move = mod:get("preset_move") ~= false,
	}
end

local function last_prefab_messages(profile_id)
	mod._last_prefab_messages = mod._last_prefab_messages or {}
	mod._last_prefab_messages[profile_id] = mod._last_prefab_messages[profile_id] or {}
	return mod._last_prefab_messages[profile_id]
end

local function transform_message(message, profile_id, class_profile)
	local text_enabled = text_conversion_enabled()
	local prefabs_enabled = prefab_messages_enabled()
	local options = {
		text_conversion_enabled = text_enabled,
		prefab_messages_enabled = prefabs_enabled,
		artifact_intensity = DEFAULT_STYLE_INTENSITY,
		presets = preset_settings(),
		last_prefab_messages = last_prefab_messages(profile_id),
	}

	if not class_profile.machine then
		return class_transform.transform(message, class_profile, options, math.random)
	end

	return transform.transform(message, {
		enabled = text_enabled or prefabs_enabled,
		text_conversion_enabled = text_enabled,
		leet_intensity = DEFAULT_STYLE_INTENSITY,
		artifact_intensity = DEFAULT_STYLE_INTENSITY,
		machine_case = true,
		presets = prefabs_enabled and options.presets or nil,
		last_prefab_messages = options.last_prefab_messages,
	}, math.random)
end

local function localized_communication_wheel_message(key, context)
	local preset_input = COMMUNICATION_WHEEL_PRESET_INPUTS[key]
	if preset_input then
		return preset_input
	end

	local localization_manager = Managers and Managers.localization
	if localization_manager and type(localization_manager.localize) == "function" then
		return localization_manager:localize(key, false, context or {})
	end
end

local function pack(...)
	return {n = select("#", ...), ...}
end

local function guarded_player_input(func, self, ...)
	local arguments = pack(...)
	mod._player_chat_submission_depth = (mod._player_chat_submission_depth or 0) + 1

	local results = pack(xpcall(function()
		return func(self, unpack(arguments, 1, arguments.n))
	end, function(error_message)
		return error_message
	end))

	mod._player_chat_submission_depth = math.max(0, (mod._player_chat_submission_depth or 1) - 1)

	if not results[1] then
		error(results[2], 0)
	end

	return unpack(results, 2, results.n)
end

local chat_channel_handle

local function install_player_input_hook()
	if mod._player_input_hook_method or not CLASS or not CLASS.ConstantElementChat then
		return
	end

	local chat_class = CLASS.ConstantElementChat
	local method_name
	if type(chat_class._handle_active_chat_input) == "function" then
		method_name = "_handle_active_chat_input"
	elseif type(chat_class._handle_input) == "function" then
		method_name = "_handle_input"
	end

	if not method_name then
		return
	end

	mod:hook(chat_class, method_name, function(func, self, ...)
		return guarded_player_input(func, self, ...)
	end)
	mod._player_input_hook_method = method_name
end

local function install_chat_send_hook()
	if not CLASS or not CLASS.ChatManager then
		return
	end

	local chat_manager_class = CLASS.ChatManager
	if not mod._chat_send_hooked and type(chat_manager_class.send_channel_message) == "function" then
		mod:hook(chat_manager_class, "send_channel_message", function(func, self, channel_handle, message, ...)
			if channel_handle == nil and chat_channel_handle then
				channel_handle = chat_channel_handle(self)
			end
			if channel_handle == nil then
				return false
			end

			local profile_id, class_profile = local_player_class_profile()
			if (mod._player_chat_submission_depth or 0) > 0 and (text_conversion_enabled() or prefab_messages_enabled()) and class_profile then
				message = transform_message(message, profile_id, class_profile)
			end

			return func(self, channel_handle, message, ...)
		end)
		mod._chat_send_hooked = true
	end

	if not mod._localized_chat_send_hooked and type(chat_manager_class.send_loc_channel_message) == "function" then
		mod:hook(chat_manager_class, "send_loc_channel_message", function(func, self, channel_handle, key, context, ...)
			local profile_id, class_profile = local_player_class_profile()
			if COMMUNICATION_WHEEL_MESSAGES[key] and (text_conversion_enabled() or prefab_messages_enabled()) and class_profile then
				local message = localized_communication_wheel_message(key, context)
				if message then
					return self:send_channel_message(channel_handle, transform_message(message, profile_id, class_profile))
				end
			end

			return func(self, channel_handle, key, context, ...)
		end)
		mod._localized_chat_send_hooked = true
	end
end

local function connected_chat_channels(chat_manager)
	if type(chat_manager.connected_chat_channels) ~= "function" then
		return nil
	end

	local ok, channels = pcall(chat_manager.connected_chat_channels, chat_manager)
	return ok and channels or nil
end

chat_channel_handle = function(chat_manager)
	local channels = connected_chat_channels(chat_manager) or {}
	local channel_tags = ChatManagerConstants and ChatManagerConstants.ChannelTag
	local mission_tag = channel_tags and channel_tags.MISSION
	local party_tag = channel_tags and channel_tags.PARTY
	local party_handle

	for channel_handle, channel in pairs(channels) do
		if mission_tag and channel.tag == mission_tag then
			return channel_handle
		elseif party_tag and channel.tag == party_tag then
			party_handle = party_handle or channel_handle
		end
	end

	if party_handle then
		return party_handle
	end

	for channel_handle in pairs(channels) do
		return channel_handle
	end
end

local function send_expedition_target(label)
	local profile_id, class_profile = local_player_class_profile()
	if mod:get("announce_expedition_targets") == false or not class_profile then
		return false
	end

	local chat_manager = Managers and Managers.chat
	if profile_id ~= "skitarii" then
		if label == "D00R" then
			label = "the door"
		elseif label == "EXTRaCT" then
			label = "extraction"
		else
			local ordinal = label:match("(%d+)$")
			label = ordinal and "objective " .. ordinal or label
		end
		if profile_id == "ogryn" then
			label = string.upper(label)
		end
	end
	local message = profile_id == "skitarii"
		and expedition.target_message(label)
		or class_transform.target_message(label, class_profile)
	if not chat_manager or type(chat_manager.send_channel_message) ~= "function" or not message then
		return false
	end

	local channel_handle = chat_channel_handle(chat_manager)
	if not channel_handle then
		return false
	end

	return pcall(chat_manager.send_channel_message, chat_manager, channel_handle, message)
end

local function install_expedition_map_hooks(expedition_map_class)
	if mod._expedition_map_hooked or type(expedition_map_class) ~= "table" then
		return
	end

	if type(expedition_map_class.on_action_pressed) ~= "function" then
		return
	end

	mod:hook(expedition_map_class, "on_action_pressed", function(func, self, ...)
		local selected_level_index = type(self.selected_level) == "function" and self:selected_level()
		local handler = self._handler
		local local_player = type(self.local_player) == "function" and self:local_player()
		local player_slot = local_player and local_player.slot and local_player:slot()
		local results = pack(func(self, ...))

		if selected_level_index and handler and player_slot and type(handler.player_slots_by_level_marked) == "function" then
			local marked_slots = handler:player_slots_by_level_marked(selected_level_index)
			local target = marked_slots and marked_slots[player_slot] and expedition.selected_target(handler, selected_level_index)

			if target then
				send_expedition_target(target)
			end
		end

		return unpack(results, 1, results.n)
	end)

	mod._expedition_map_hooked = true
end

function mod.toggle_conversion()
	local enabled = not text_conversion_enabled()
	mod:set("conversion_enabled", enabled, true)
	mod:echo(mod:localize(enabled and "status_enabled" or "status_disabled"))
end

install_player_input_hook()
install_chat_send_hook()

mod:hook_require("scripts/ui/constant_elements/elements/chat/constant_element_chat", function()
	install_player_input_hook()
	install_chat_send_hook()
end)

mod:hook_require("scripts/foundation/managers/chat/chat_manager", function()
	install_chat_send_hook()
end)

mod:hook_require("scripts/extension_systems/minigame/minigames/minigame_expedition_map", function(expedition_map_class)
	install_expedition_map_hooks(expedition_map_class)
end)
