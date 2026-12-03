local mod = get_mod("strategium")

--[[
	The game's own chat, in the people panel's Strike Team tab.

	Character select counts as a menu, and the game hides its chat in menus
	(UIConstantElements: the "in_view" group has no chat). Its manager only
	calls set_visible when that group changes, so a chat shown here stays
	shown until we hand it back, or until the screen changes group (going
	into a mission: the game's next group places it again).

	  * shown in the tab's chat box while you have a strike team: moved there
	    and fitted to its height (the width is the game's own 500, so every
	    message wraps as it always does); its messages stay up while it's
	    there instead of fading after five seconds
	  * handed back whenever it isn't wanted there: the game's own place and
	    size, and the game asked to show or hide it again as it sees fit
	  * messages that come in while the tab is shut are counted, for the tab
	  * Enter opens the tab and the chat with it (strategium_panel's input),
	    as Enter opens the chat in the Mourningstar

	Only the chat's window node, its message area's and scrollbar's heights
	and its inactivity timer are touched; all of it is put back.
--]]

local ChatSettings = require("scripts/ui/constant_elements/elements/chat/constant_element_chat_settings")

local Chat = {}

local INPUT = ChatSettings.input_field_height + 5
local WIDTH = ChatSettings.chat_window_size[1]

Chat.INPUT = INPUT
Chat.WIDTH = WIDTH

-- The game's own place for its chat (the "default" group's parameters).
local DEFAULT = {
	horizontal_alignment = ChatSettings.horizontal_alignment,
	vertical_alignment = ChatSettings.vertical_alignment,
	chat_window_offset = ChatSettings.chat_window_offset,
	chat_window_size = ChatSettings.chat_window_size,
}

Chat.DEFAULT = DEFAULT

local S = mod:persistent_table("strategium_chat", {
	placed = nil,
	unread = 0,
	counting = false,
})

Chat.state = S

Chat.element = function ()
	local ui = Managers.ui
	local elements = ui and ui.ui_constant_elements and ui:ui_constant_elements()

	return elements and elements.element and elements:element("ConstantElementChat") or nil, elements
end

Chat.enabled = function ()
	return mod:is_enabled() and mod:get("team_chat") == true
end

-- The message area and scrollbar keep the window's own margins at any height
-- (the game sizes them once, for 250).
local function fit_children(chat, window_h)
	local sg = chat._ui_scenegraph
	local area, bar = sg and sg.chat_message_area, sg and sg.chat_scrollbar

	if not (area and area.size and bar and bar.size) then
		return false
	end

	local margins, bar_margins = ChatSettings.window_margins, ChatSettings.scrollbar_margins

	area.size[2] = window_h - (margins[2] + margins[4])
	bar.size[2] = window_h - (bar_margins[2] + bar_margins[4])
	chat._update_scenegraph = true

	return true
end

-- Show the chat in a box: x, y its top left and h its whole height (the
-- input field goes under the window, as in the game), in the chat's own UI
-- units (the screen's, as character select's own).
Chat.show_at = function (x, y, h)
	local chat = Chat.element()

	if not chat then
		return false
	end

	local window_h = math.max(math.floor(h - INPUT), 60)
	local x0, y0 = math.floor(x + 0.5), math.floor(y + 0.5)
	local placed = S.placed

	if not placed or placed[1] ~= x0 or placed[2] ~= y0 or placed[3] ~= window_h or not chat._is_visible then
		chat:set_visible(true, {
			horizontal_alignment = "left",
			vertical_alignment = "top",
			chat_window_offset = {
				x0,
				y0,
				DEFAULT.chat_window_offset[3],
			},
			chat_window_size = {
				WIDTH,
				window_h,
			},
		})
		fit_children(chat, window_h)

		S.placed = {
			x0,
			y0,
			window_h,
		}
	end

	-- its messages stay up here, as in a chat box, rather than fading
	if type(chat._time_since_last_update) == "number" then
		chat._time_since_last_update = 0
	end

	S.unread = 0

	return true
end

-- Give the chat back: the game's place and size, hidden for now, and the
-- game asked to decide again (on character select: hidden; in a loading
-- screen or a mission: its own place, shown).
Chat.hand_back = function ()
	if not S.placed then
		return false
	end

	S.placed = nil

	local chat, elements = Chat.element()

	if not chat then
		return false
	end

	chat:set_visible(false, DEFAULT)
	fit_children(chat, DEFAULT.chat_window_size[2])

	if elements and elements._current_group_name ~= nil then
		elements._current_group_name = nil
	end

	return true
end

Chat.placed = function ()
	return S.placed ~= nil
end

-- Messages counted while the tab is shut (on character select only).
Chat.set_counting = function (on)
	S.counting = on == true
end

Chat.unread = function ()
	return S.unread or 0
end

Chat.clear_unread = function ()
	S.unread = 0
end

Chat.install = function ()
	-- a message from someone else while the tab is shut counts for the tab
	mod:hook_safe("ConstantElementChat", "cb_chat_manager_message_recieved", function (self, channel_handle, participant, message)
		if S.counting and not S.placed and not (type(message) == "table" and message.is_current_user) then
			S.unread = (S.unread or 0) + 1
		end
	end)
end

return Chat
