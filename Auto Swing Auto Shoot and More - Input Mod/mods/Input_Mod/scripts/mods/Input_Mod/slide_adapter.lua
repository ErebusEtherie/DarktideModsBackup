local mod=get_mod("Input_Mod")
local Slide=mod:io_dofile("Input_Mod/scripts/mods/Input_Mod/slide_control")
local Constants=require("scripts/settings/player_character/player_character_constants")
local BuffSettings=require("scripts/settings/buff/buff_settings")
local Adapter={}
Adapter.__index=Adapter
local movement_keys={"move_forward","move_backward","move_left","move_right",
    "sprint","sprinting","dodge","crouch","crouching","hold_to_sprint","hold_to_crouch","jump","jump_held"}
local function flat_speed(v)
    if not v then return nil end
    return math.sqrt(v.x*v.x+v.y*v.y)
end
local function finite(n) return type(n)=="number" and n==n and n~=math.huge and n~=-math.huge end
local function has_effective_dodge(data,unit,dodge,t)
    local weapon=ScriptUnit.has_extension(unit,"weapon_system")
    local buff=ScriptUnit.has_extension(unit,"buff_system")
    if not weapon or not weapon.dodge_template or not buff or not buff.stat_buffs then return false end
    if buff.has_keyword and buff:has_keyword(BuffSettings.keywords.free_dodges) then return true end
    local template=weapon:dodge_template()
    local stats=buff:stat_buffs()
    local extra=stats and (stats.extra_consecutive_dodges or 0)
    local limit=template and template.diminishing_return_start or 2
    local count=dodge.consecutive_dodges
    local recovery=dodge.consecutive_dodges_cooldown
    if not finite(extra) or not finite(limit) or not finite(count) or type(recovery)~="number"
        or recovery~=recovery or recovery==math.huge then return false end
    limit=limit+math.floor(extra+0.5)
    local next_count=t>recovery and 1 or count+1
    return next_count<=limit
end
function Adapter.new() return setmetatable({control=Slide.new(),raw_inputs={}},Adapter) end
function Adapter:clear()
    self.control:clear()
    self.handler,self.frame,self.edits,self.unit=nil,nil,nil,nil
end
function Adapter:cancel()
    local owned=self.control.owns_crouch
    self:clear()
    self.control.owns_crouch=owned
end
function Adapter:decide(handler,cache,index,options,pause_automatic)
    local player=Managers.player and Managers.player:local_player_safe(1)
    if not player then self:clear();return nil end
    if handler._player~=player then return nil end
    local unit=player.player_unit
    local ui=Managers.ui
    local mode=Managers.state and Managers.state.game_mode
    local mode_name=mode and mode:game_mode_name()
    if not unit or not ALIVE[unit] or not mode_name or mode_name=="hub" or mode_name=="hub_singleplay" or mode_name=="prologue_hub"
        or (ui and (ui:has_active_view() or next(ui:inputs_in_use())~=nil)) then self:clear();return nil end
    if self.unit and self.unit~=unit then self:clear() end
    self.unit=unit
    if self.handler==handler and self.frame==handler._frame then return self.edits end
    local data=ScriptUnit.has_extension(unit,"unit_data_system")
    if not data or not data:is_local_unit() then self:clear();return nil end
    local character=data:read_component("character_state")
    local disabled=data:read_component("disabled_character_state")
    local dodge=data:read_component("dodge_character_state")
    local sprint=data:read_component("sprint_character_state")
    local movement=data:read_component("movement_state")
    local locomotion=data:read_component("locomotion")
    local steering=data:read_component("locomotion_steering")
    if not character or not disabled or disabled.is_disabled or not dodge or not sprint or not movement then
        self:clear();return nil
    end
    local raw=self.raw_inputs
    for position,key in ipairs(movement_keys) do
        local row=handler._action_lookup[key] and cache[handler._action_lookup[key]]
        if not row or row[index]==nil then self:clear();return nil end
        raw[key]=row[index]
        local expected=position<=4 and "number" or "boolean"
        if type(raw[key])~=expected then self:clear();return nil end
    end
    -- Character-state entry and dodge cooldowns use fixed simulation time.
    -- The gameplay clock can lead or lag the client's predicted input frame;
    -- mixing them rejects our accepted dodge before its crouch sample is sent.
    local session=Managers.state and Managers.state.game_session
    local step=session and session.fixed_time_step
    if not finite(handler._frame) or not finite(step) or step<=0 then self:clear();return nil end
    local now=handler._frame*step
    local edits=self.control:step({valid=true,enabled=not pause_automatic and options.slide_enabled and (not options.slide_keybind_only or mod.slide_held==true or mod.slide_toggled==true),
        require_sprint=options.slide_require_sprint,
        sideways=options.slide_sideways,backwards=options.slide_backwards,repeat_held=options.slide_repeat,
        stop_obstruction=options.slide_stop_obstruction,
        slide_sideways_delay=options.slide_sideways_delay,
        slide_sideways_hold=options.slide_sideways_hold,
        slide_backwards_delay=options.slide_backwards_delay,
        slide_backwards_hold=options.slide_backwards_hold,
        slide_repeat_interval=options.slide_repeat_interval,
        speed=flat_speed(locomotion and locomotion.velocity_current),
        wanted_speed=flat_speed(steering and steering.velocity_wanted),
        raw=raw,now=now,cooldown=dodge.cooldown,state=character.state_name,
        entered=character.entered_t,distance_left=dodge.distance_left,started_crouched=dodge.started_from_crouch,
        slide_speed=Constants.slide_move_speed_threshold,dodges_available=has_effective_dodge(data,unit,dodge,now),
        sprinting=sprint.is_sprinting or sprint.is_sprint_jumping,crouched=movement.is_crouching,
        manual_crouch=raw.crouch or raw.crouching})
    self.handler,self.frame,self.edits=handler,handler._frame,edits
    return edits
end
return Adapter
