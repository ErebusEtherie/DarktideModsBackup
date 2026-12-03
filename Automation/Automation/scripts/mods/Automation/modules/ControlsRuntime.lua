-- MeSecurumFacio features live inside Automation, sharing one input dispatcher.
local Controls = {}
Controls.__index = Controls
local DEFAULTS = {
    ability_intent_enabled=true, weapon_action_intent_enabled=true, equipment_queue_enabled=true,
    queue_limit=3, queue_blitz_switch=false, protect_active_ability_key=false,
    protect_active_ability_sprint=false, suppress_ability_hold=false,
    special_block_priority=true, special_aim_priority=true,
    movement_flow_enabled=true, continuous_sprint_flow=true, sprint_forward_auto=false,
    sprint_key_toggle=false, sprint_key_hold=false, sprint_unless_held=false,
    allow_sprint_dodge=false, dodge_slide_assist=true,
    dodge_hold_slide=false, repeat_dodge_while_held=false, smart_crouch_toggle=false,
    sprint_slide_assist=false, airborne_vault_assist=false, sprint_recovery_pause=true,
    movement_trace_enabled=false,
    ability_trace_enabled=false, weapon_action_trace_enabled=false, equipment_trace_enabled=false,
    stamina_assist=true,
}
local SETTINGS = {"sprint_mode","dodge_slide_assist","repeat_dodge_while_held","stamina_assist"}
local CALLBACKS={"on_enabled","on_disabled","on_all_mods_loaded","on_game_state_changed","on_setting_changed"}
function Controls:new(mod, physical)
    local self=setmetatable({mod=mod, physical=physical, values={}, modules={}, shared={}, source=nil, value=nil},Controls)
    self.reader=function(service,name) return self:read(service,name) end
    self:refresh_values()
    for _,entry in ipairs({{"movement","MovementFlow"},{"recovery","ActionRecovery"}}) do
        local name,file=entry[1],entry[2]
        local feature={name=name,key="controls:"..name}
        local proxy={_msf_runtime=self.shared}
        function proxy:get(id) return self._owner.values[id] end
        proxy._owner=self
        function proxy:physical_input(service,id) return physical(service,id) end
        function proxy:is_operational() return mod:ready() end
        function proxy:is_quelling()
            local phase=mod.psyker_phase and mod.psyker_phase()
            return phase=="quell_pending" or phase=="quelling" or phase=="overloaded"
        end
        function proxy:msf_localize(id,...) return mod:localize(id,...) end
        for _,level in ipairs({"info","warning","error","echo"}) do
            proxy[level]=function(_,format,...)
                local ok,text=pcall(string.format,tostring(format),...)
                mod.diagnostics:event("controls:"..name,level,ok and text or tostring(format))
            end
        end
        function proxy:hook(object,method,handler)
            if (object=="InputService" or CLASS and object==CLASS.InputService) and (method=="_get" or method=="_get_simulate") then
                -- Both engine paths are already routed through Automation; register only once.
                if method=="_get" then feature.input=handler end
            else
                mod:hook(object,method,function(original,...)
                    if not mod:ready() then return original(...) end
                    return handler(original,...)
                end)
            end
        end
        function proxy:hook_safe(object,method,handler)
            mod:hook_safe(object,method,function(...)
                if mod:ready() then return handler(...) end
            end)
        end
        function proxy:hook_require(path,callback) mod:hook_require(path,callback) end
        local factory=mod:io_dofile("Automation/scripts/mods/Automation/modules/"..file)
        assert(type(factory)=="function","Missing Automation feature: "..file)
        factory(proxy)
        for _,callback in ipairs(CALLBACKS) do feature[callback]=proxy[callback] end
        feature.context_refresh=proxy.context_refresh
        self.modules[name]=feature
        mod.diagnostics:register("controls:"..name)
    end
    return self
end
function Controls:refresh_values()
    for name,value in pairs(DEFAULTS) do self.values[name]=value end
    for _,id in ipairs(SETTINGS) do
        local value=self.mod:get(id)
        if value~=nil then self.values[id]=value end
    end
    self.values.input_buffering=true
    local buffering=true
    self.values.ability_intent_enabled=buffering
    self.values.weapon_action_intent_enabled=buffering
    self.values.equipment_queue_enabled=buffering
    local mode=self.values.sprint_mode or "persistent"
    self.values.continuous_sprint_flow=mode~="native"
    self.values.sprint_forward_auto=mode=="always" and not self.mod:get("sprint_slide_cycle")
    self.values.sprint_key_toggle=mode=="toggle"
    self.values.sprint_key_hold=mode=="hold"
    self.values.sprint_unless_held=mode=="hold_walk"
end
function Controls:dispatch(name,...)
    for _,id in ipairs({"movement","recovery"}) do
        local feature=self.modules[id]
        local fn=feature[name]
        if fn then self.mod.diagnostics:call("controls:"..id,fn,...) end
    end
end
function Controls:refresh()
    self:refresh_values()
    -- Hidden presets are authoritative; every module refreshes its cached settings.
    for id in pairs(self.values) do self:dispatch("on_setting_changed",id) end
end
function Controls:clear()
    self:dispatch("on_disabled")
    local player = Managers and Managers.player and Managers.player:local_player_safe(1)
    local unit = player and player.player_unit
    local extension = unit and ScriptUnit.has_extension(unit,"weapon_system")
    local feature=self.modules.recovery
    if extension and feature.context_refresh then
        self.mod.diagnostics:call("controls:context",feature.context_refresh,extension)
    end
end
function Controls:apply(kind, source, service, name, value)
    local feature=self.modules[kind]
    if not feature or not feature.input then return value end
    -- The input source belongs to a stage, not a re-entry into the DMF chain.
    local previous_source,previous_name,previous_value=self.source,self.name,self.value
    self.source,self.name,self.value=source,name,value
    if self.mod.diagnostics:retrying(feature.key) and feature.on_disabled then feature.on_disabled() end
    local ok,result=self.mod.diagnostics:call(feature.key,feature.input,self.reader,service,name)
    self.source,self.name,self.value=previous_source,previous_name,previous_value
    if ok then return result end
    return value
end
-- Called with a stable function by the feature adapters (no closure per input query).
function Controls.read(self,service,name)
    if name==self.name then return self.value end
    return self.source(service,name)
end
function Controls:manual_control_pending()
    return self.shared.manual_control_pending and self.shared.manual_control_pending() or false
end
function Controls:manual_ability_pending()
    return self.shared.ability_pending and self.shared.ability_pending() or false
end
return Controls
