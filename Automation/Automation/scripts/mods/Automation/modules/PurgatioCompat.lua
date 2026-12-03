-- Purgatio owns ranged inputs when active. No load-order or setting mutation.
local Policy=get_mod("Automation"):io_dofile("Automation/scripts/mods/Automation/modules/WeaponPolicy")
local Compat={}
Compat.__index=Compat
local FIRE={action_one_pressed=true,action_one_hold=true,action_two_pressed=true,action_two_hold=true}
function Compat:new(mod,warp) return setmetatable({mod=mod,warp=warp},self) end
function Compat:loaded()
    if not self.other then
        local ok,other=pcall(get_mod,"Purgatio Accurata")
        if ok and type(other)=="table" then self.other=other end
    end
    return self.other
end
function Compat:active()
    local other=self:loaded()
    if not other or other._pa_lifecycle_enabled==false then return false end
    if type(other.is_enabled)=="function" then
        local ok,enabled=pcall(other.is_enabled,other)
        if not ok or enabled~=true then return false end
    end
    if type(other.get)=="function" then
        local ok,enabled=pcall(other.get,other,"enabled")
        if not ok or enabled==false then return false end
    end
    return true
end
function Compat:owns_ranged()
    return self:active() and Policy.weapon_equipped()
        and self.mod.weapon_manager and self.mod.weapon_manager:weapon_type()=="RANGED" or false
end
function Compat:owns_input(name) return FIRE[name]==true and self:owns_ranged() end
function Compat:install()
    local other=self:loaded()
    if not other or self.bridged==other or type(other._pa_staff_input_allowed)~="function" then return end
    -- Purgatio can sit outside Automation in the DMF chain. Respect its decision
    -- while preventing its synthetic staff fire from undoing an emergency quell.
    self.mod:hook(other,"_pa_staff_input_allowed",function(original,data,...)
        local allowed=original(data,...)
        if not allowed or not self.mod:ready() or not self:active() then return allowed end
        local check=other._pa_is_psyker_force_staff
        if type(check)~="function" then return allowed end
        local ok,staff=pcall(check,data)
        if not ok or not staff then return allowed end
        local success,safe=self.mod.diagnostics:call("purgatio_warp",self.warp.can_generate_peril,self.warp)
        return success and safe==true
    end)
    self.bridged=other
    self.mod.diagnostics:event("purgatio_compat","ready","Purgatio owns ranged input; Warp safety bridge attached")
end
return Compat
