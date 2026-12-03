-- Automation | Sicarius | TioKill
-- The old setting identifiers are a data format, not an execution engine.
local Store={}
Store.__index=Store
local WORDS={"one","two","three","four","five","six","seven","eight","nine","ten","eleven","twelve"}
local MELEE={sequence_cycle_point="sequence_step_one",cycle_preset="custom"}
for _,word in ipairs(WORDS) do MELEE["sequence_step_"..word]="none" end
local RANGED={automatic_fire="none",auto_charge_threshold=100,ads_filter="ads_hip"}
local PRESETS={lights={"light_attack"},heavies={"heavy_attack"},mixed={"light_attack","heavy_attack"},
    push_heavy={"push","heavy_attack"},push_follow_heavy={"push_attack","heavy_attack"}}
local function copy(value)
    if type(value)~="table" then return value end
    local result={}; for key,item in pairs(value) do result[key]=copy(item) end; return result
end
function Store:new(mod)
    local self=setmetatable({mod=mod},self)
    local saved=mod:get("bind_data")
    self.bind_data=type(saved)=="table" and copy(saved) or {}
    local archive=copy(mod:get("archived_profiles_pre130") or {})
    for key,value in pairs(self.bind_data) do
        if key~="override_primary" then archive[key]=value; self.bind_data[key]=nil end
    end
    if next(archive) then mod:set("archived_profiles_pre130",archive,false) end
    local bind=self.bind_data.override_primary
    if type(bind)~="table" then bind={}; self.bind_data.override_primary=bind end
    for _,kind in ipairs({"MELEE","RANGED"}) do
        if type(bind[kind])~="table" then bind[kind]={} end
        for _,data in pairs(bind[kind]) do
            if type(data)=="table" then
                for key,value in pairs(data) do if value=="special_heavy" then data[key]="heavy_attack" end end
                -- Legacy enabled modes share the same contextual firing policy.
                -- Consolidate the menu without changing charge or weapon settings.
                if data.automatic_fire=="special_charged" or data.automatic_fire=="standard"
                    or data.automatic_fire=="charged" then data.automatic_fire="adaptive" end
            end
        end
    end
    mod:set("keybind_selection_melee","override_primary",false)
    mod:set("keybind_selection_ranged","override_primary",false)
    self:save(); self:show("MELEE"); self:show("RANGED")
    return self
end
function Store:save() self.mod:set("bind_data",self.bind_data,false) end
function Store:get_bind_data() return self.bind_data end
function Store:selected(kind)
    local id=kind=="MELEE" and "melee_weapon_selection" or "ranged_weapon_selection"
    local name=self.mod:get(id)
    return type(name)=="string" and name or (kind=="MELEE" and "global_melee" or "global_ranged")
end
function Store:record(kind,name,create)
    local records=self.bind_data.override_primary[kind]
    if create and type(records[name])~="table" then records[name]=copy(kind=="MELEE" and MELEE or RANGED) end
    return records[name]
end
function Store:show(kind)
    local data=self:record(kind,self:selected(kind),true)
    for key,value in pairs(kind=="MELEE" and MELEE or RANGED) do self.mod:set(key,data[key]==nil and value or data[key],false) end
    self:save()
end
function Store:bind_setting(id)
    return MELEE[id]~=nil or RANGED[id]~=nil or id=="melee_weapon_selection" or id=="ranged_weapon_selection"
end
function Store:set_bind_setting(id)
    if id=="melee_weapon_selection" then self:show("MELEE"); return end
    if id=="ranged_weapon_selection" then self:show("RANGED"); return end
    local kind=MELEE[id]~=nil and "MELEE" or "RANGED"
    local data=self:record(kind,self:selected(kind),true)
    data[id]=self.mod:get(id)
    if id=="cycle_preset" and PRESETS[data[id]] then
        local preset=PRESETS[data[id]]
        for i,word in ipairs(WORDS) do data["sequence_step_"..word]=preset[i] or "none" end
        data.sequence_cycle_point="sequence_step_one"
        self:show(kind)
    elseif id:match("^sequence_step_") then
        data.cycle_preset="custom"; self.mod:set("cycle_preset","custom",false)
    elseif id=="auto_charge_threshold" then data.charge_override=true end
    self:save()
end
function Store:cycle(weapon)
    local function populated(data)
        if type(data)~="table" then return false end
        for _,word in ipairs(WORDS) do local v=data["sequence_step_"..word]; if v and v~="none" then return true end end
        return false
    end
    local data=self:record("MELEE",weapon)
    if not populated(data) then data=self:record("MELEE","global_melee") end
    if not populated(data) then return {},0 end
    local steps,repeat_at={},nil
    local point=data.sequence_cycle_point or "sequence_step_one"
    local point_index=1
    for i,word in ipairs(WORDS) do if point=="sequence_step_"..word then point_index=i end end
    for i,word in ipairs(WORDS) do
        local action=data["sequence_step_"..word]
        if action and action~="none" then
            steps[#steps+1]={action=action,source=i}
            if i>=point_index and not repeat_at then repeat_at=#steps end
        end
    end
    return steps,point=="no_repeat" and 0 or repeat_at or 1
end
return Store
