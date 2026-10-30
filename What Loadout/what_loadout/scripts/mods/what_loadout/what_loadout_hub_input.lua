local mod = get_mod("what_loadout")
local HubInput = {}
local CURSOR_REF = "what_loadout_party_cards"
local cursor_owner
local Call = mod and mod.what_loadout_load_module
	and mod.what_loadout_load_module("what_common/call")
	or require("what_common/call")
local call = Call.method

function HubInput.allowed()
	if type(mod.is_enabled) == "function" and not mod:is_enabled() then return false end
	local state = Managers and Managers.state
	local mode = call(state and state.game_mode, "game_mode_name")
	if mode ~= "hub" and mode ~= "prologue_hub" then return false end
	local top = call(Managers and Managers.ui, "active_top_view")
	return top == nil or top == "hub_view"
end

function HubInput.close()
	if mod.mourningstar_loadout_open and mod.cancel_build_save then mod.cancel_build_save() end
	mod.mourningstar_loadout_open = false
	if cursor_owner then
		local owner = cursor_owner
		cursor_owner = nil
		call(owner, "pop_cursor", CURSOR_REF)
	end
	return false
end

function HubInput.toggle()
	if mod.mourningstar_loadout_open then return HubInput.close() end
	if not HubInput.allowed() then return false end
	local input = Managers and Managers.input
	if not input or type(input.push_cursor) ~= "function" or type(input.pop_cursor) ~= "function" then return false end
	local ok = pcall(input.push_cursor, input, CURSOR_REF)
	if not ok then return false end
	cursor_owner = input
	mod.mourningstar_loadout_open = true
	return true
end

function HubInput.update()
	if mod.mourningstar_loadout_open and (not HubInput.allowed()
		or cursor_owner ~= (Managers and Managers.input)) then
		HubInput.close()
	elseif not mod.mourningstar_loadout_open and cursor_owner then
		HubInput.close()
	end
end

function HubInput.gameplay_input(input)
	if mod.mourningstar_loadout_open and cursor_owner and input and type(input.null_service) == "function" then
		return input:null_service()
	end
	return input
end

-- Called before UIManager handles Escape, so closing the cards does not also
-- open the game menu. Other views keep their own back/cursor handling.
function HubInput.consume_back(ui)
	HubInput.update()
	if not mod.mourningstar_loadout_open then return false end
	local service = call(ui, "input_service") or call(Managers and Managers.input, "get_input_service", "View")
	if call(service, "get", "back") then
		HubInput.close()
		return true
	end
	return false
end

return HubInput
