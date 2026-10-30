-- DMF echoes become temporary popups until its chat input hook has run.
-- Queue our chat copies until then so "Both" does not produce two popups.
local Chat = {}

function Chat.bind(mod)
	-- Retain queued messages through a mod reload; readiness is checked again.
	local state = mod._what_notification_chat or {pending = {}}
	mod._what_notification_chat = state
	state.observed, state.ready = false, false

	mod:hook_safe("ConstantElementChat", "_handle_input", function()
		state.observed = true
	end)
	mod:hook_safe("ConstantElementChat", "destroy", function()
		state.observed, state.ready = false, false
	end)

	local function send(text)
		if type(mod.echo) ~= "function" then return false end
		-- Keep queued messages in order until the next update flushes them.
		if state.ready and #state.pending == 0 then
			mod:echo("%s", text)
		else
			state.pending[#state.pending + 1] = text
		end
		return true
	end

	local function update()
		-- Flush after every _handle_input hook has returned. DMF's own safe
		-- hook may run after ours, so sending from our hook would still race.
		state.ready = state.observed
		if not state.ready or #state.pending == 0 then return end
		local pending = state.pending
		state.pending = {}
		for i = 1, #pending do mod:echo("%s", pending[i]) end
	end

	return send, update
end

return Chat
