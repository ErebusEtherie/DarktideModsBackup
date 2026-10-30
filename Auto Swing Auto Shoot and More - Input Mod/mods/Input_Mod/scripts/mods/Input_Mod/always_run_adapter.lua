-- Emulate holding the native sprint key; movement and action rules stay native.
local M={}
function M.decide(handler,cache,index,options)
    local mode=Managers.state and Managers.state.game_mode
    local name=mode and mode:game_mode_name()
    local hub=name=="hub" or name=="hub_singleplay" or name=="prologue_hub"
    if not options.always_run_enabled and not (hub and options.mourningstar_always_run_enabled) then return end
    local player=Managers.player and Managers.player:local_player_safe(1)
    if not player or handler._player~=player then return end
    local unit=player.player_unit
    local ui=Managers.ui
    if not unit or not ALIVE[unit] or (ui and (ui:has_active_view()
        or ui.inputs_in_use and next(ui:inputs_in_use() or {})~=nil)) then return end
    local data=ScriptUnit.has_extension(unit,"unit_data_system")
    if not data or not data:is_local_unit() then return end
    local character=data:read_component("character_state")
    local disabled=data:read_component("disabled_character_state")
    local movement=data:read_component("movement_state")
    local state=character and character.state_name
    if not disabled or disabled.is_disabled or not movement
        or (state~="hub_jog" and state~="walking" and state~="sprinting"
            and state~="jumping" and state~="falling" and state~="dodging" and state~="sliding") then return end
    local function input(name)
        local key=handler._action_lookup[name]
        local row=key and cache[key]
        return row and row[index]
    end
    if type(input("sprinting"))~="boolean" or type(input("hold_to_sprint"))~="boolean" then return end
    if options.sprint_key_walks and input("sprinting") then
        local edits={sprinting=false,hold_to_sprint=true}
        -- Suppress the press as well: native interrupt rules also inspect it.
        if type(input("sprint"))=="boolean" then edits.sprint=false end
        return edits
    end
    return {sprinting=true,hold_to_sprint=true}
end
return M
