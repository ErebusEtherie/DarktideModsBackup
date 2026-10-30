-- Save the automatic ability controls by character and native build-preset ID.
local ProfileUtils=require("scripts/utilities/profile_utils")
local Profiles={}
Profiles.__index=Profiles
local KEY="auto_ability_build_profiles_v1"
local function delay(value)
    local n=tonumber(value) or 0
    return n==n and math.abs(n)<math.huge and math.max(0,math.min(10,n)) or 0
end
function Profiles.new(mod)
    local saved=mod:get(KEY)
    if type(saved)~="table" then saved={characters={}} end
    if type(saved.characters)~="table" then saved.characters={} end
    return setmetatable({mod=mod,saved=saved},Profiles)
end
function Profiles:identity()
    local manager=Managers and Managers.player
    local player=manager and manager:local_player_safe(1)
    local id=player and player:character_id()
    if not id or not ProfileUtils.get_profile_presets() then return end
    return tostring(id),tostring(ProfileUtils.get_active_profile_preset_id() or "unassigned")
end
function Profiles:weapon_identity()
    local manager=Managers and Managers.player
    local player=manager and manager:local_player_safe(1)
    local unit=player and player.player_unit
    local visual=unit and ScriptUnit and ScriptUnit.has_extension(unit,"visual_loadout_system")
    if not visual then return end
    local ok,item=pcall(function()return visual.item_in_slot and visual:item_in_slot("slot_primary")end)
    local gear=ok and type(item)=="table" and item.gear_id
    if (type(gear)=="string" or type(gear)=="number") and tostring(gear)~="" then return "gear:"..tostring(gear)end
    -- Some replicated/test loadouts do not provide an item instance. Native
    -- template identity still prevents one weapon family/mark enabling another.
    local ok,template=pcall(function()return visual:weapon_template_from_slot("slot_primary")end)
    if ok and type(template)=="table" and type(template.name)=="string" then return "template:"..template.name end
end
function Profiles:sync()
    local character,preset=self:identity()
    local weapon=character and self:weapon_identity()
    local scope_changed=character~=self.character or preset~=self.preset
    local weapon_changed=weapon~=self.weapon
    local changed=scope_changed or weapon_changed
    self.character,self.preset,self.weapon=character,preset,weapon
    if not character then
        -- Loading/character selection must never inherit the previous build's toggle.
        if self.mod:get("auto_ability_enabled")~=false then self.mod:set("auto_ability_enabled",false,false) end
        if self.mod:get("auto_ability_active")~=false then self.mod:set("auto_ability_active",false,false) end
        if self.mod:get("auto_ability_delay_seconds")~=0 then self.mod:set("auto_ability_delay_seconds",0,false) end
        if self.mod:get("auto_weapon_special_enabled")~=false then self.mod:set("auto_weapon_special_enabled",false,false) end
        return changed,false,0,false
    end
    local records=self.saved.characters[character]
    if type(records)~="table" then records={};self.saved.characters[character]=records end
    local record=records[preset]
    if type(record)~="table" then record={enabled=false,delay=0,weapon_special=false};records[preset]=record end
    local dirty=false
    if type(record.active)~="boolean" then record.active=record.enabled==true;dirty=true end
    if type(record.weapons)~="table" then record.weapons={}end
    if weapon and record.weapon_special~=nil then
        -- Old builds only had one melee-special choice. Bind it to the currently
        -- equipped melee weapon once; do not propagate it to later weapons.
        record.weapons[weapon]=record.weapon_special==true
        record.weapon_special=nil
        dirty=true
    end
    if scope_changed then
        self.mod:set("auto_ability_enabled",record.enabled==true,false)
        self.mod:set("auto_ability_active",record.active==true,false)
        self.mod:set("auto_ability_delay_seconds",delay(record.delay),false)
    else
        -- The displayed/current settings govern this build. Silent settings
        -- updates must not leave old saved On values authorizing actions.
        local enabled=self.mod:get("auto_ability_enabled")==true
        local active=self.mod:get("auto_ability_active")==true
        local seconds=delay(self.mod:get("auto_ability_delay_seconds"))
        if record.enabled~=enabled or record.active~=active or delay(record.delay)~=seconds then
            record.enabled,record.active,record.delay=enabled,active,seconds
            dirty=true
            changed=true -- Invalidate cached options and any in-flight automation.
        end
    end
    local special=weapon and record.weapons[weapon]==true or false
    if scope_changed or weapon_changed or not weapon then
        if self.mod:get("auto_weapon_special_enabled")~=special then self.mod:set("auto_weapon_special_enabled",special,false)end
    else
        local current=self.mod:get("auto_weapon_special_enabled")==true
        if special~=current then record.weapons[weapon]=current;special=current;dirty=true;changed=true end
    end
    if dirty then self.mod:set(KEY,self.saved,false)end
    return changed,record.enabled==true and record.active==true,delay(record.delay),special
end
function Profiles:setting_changed(setting)
    if setting~="auto_ability_enabled" and setting~="auto_ability_active" and setting~="auto_ability_delay_seconds"
        and setting~="auto_weapon_special_enabled" then return end
    -- Capture the edited value before restoring a newly selected build.
    local value=self.mod:get(setting)
    self:sync()
    if not self.character then return end
    local record=self.saved.characters[self.character][self.preset]
    if setting=="auto_ability_enabled" then
        record.enabled=value==true
        record.active=record.enabled
        self.mod:set("auto_ability_active",record.active,false)
    elseif setting=="auto_ability_active" then record.active=value==true
    elseif setting=="auto_weapon_special_enabled" then
        if not self.weapon then return end
        record.weapons[self.weapon]=value==true
    else record.delay=delay(value) end
    if setting=="auto_ability_enabled" then self.mod:set(setting,record.enabled,false)
    elseif setting=="auto_ability_active" then self.mod:set(setting,record.active,false)
    elseif setting=="auto_weapon_special_enabled" then self.mod:set(setting,record.weapons[self.weapon],false)
    else self.mod:set(setting,record.delay,false) end
    self.mod:set(KEY,self.saved,false)
end
return Profiles
