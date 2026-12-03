-- Manual presses stay native; held repetition and automatic casts use the sight gate.
local Policy=get_mod("Automation"):io_dofile("Automation/scripts/mods/Automation/modules/WeaponPolicy")
local Runtime={}
Runtime.__index=Runtime
local EMPTY={}
local INPUTS={action_one_hold=true,action_one_pressed=true,action_two_hold=true,action_two_pressed=true}
function Runtime:new(mod,gate) return setmetatable({mod=mod,gate=gate},self) end
function Runtime:clear()
    self._time=nil; self._template=nil; self._release_at=nil
    self._release_action=nil; self._release_start=nil
    self._owned=false
end
function Runtime:owns_input(service,name)
    return INPUTS[name]==true and self._owned==true
        and self._time==(service._last_time or Managers.time:time("gameplay"))
end
function Runtime:secondary_intent(service,physical)
    return not (self.mod.purgatio_compat and self.mod.purgatio_compat:owns_ranged())
        and Policy.weapon_equipped() and physical(service,"action_two_hold")==true
        and Policy.read(self.mod.weapon_manager:current_template()).secondary_charge==true
end
function Runtime:_settings(template)
    local binds=self.mod.bind_manager:get_bind_data().override_primary
    local all=binds and binds.RANGED or EMPTY
    local data=all[template.name]
    local charge=data
    if not data or not data.automatic_fire or data.automatic_fire=="none" then
        data=all.global_ranged
        if not charge or not charge.charge_override and (charge.auto_charge_threshold==nil or charge.auto_charge_threshold==100) then charge=data end
    end
    return data or EMPTY,charge or data or EMPTY
end
function Runtime:input(service,name,value,physical)
    if not INPUTS[name] then return value end
    if self.mod.purgatio_compat and self.mod.purgatio_compat:owns_ranged() then self:clear(); return value end
    -- Blitz and consumables have their own native input/channel contracts.
    if not Policy.weapon_equipped() then self:clear(); return value end
    local manager=self.mod.weapon_manager
    local template=manager:current_template()
    if not template then return value end
    local data,charge_settings=self:_settings(template)
    local mode=data.automatic_fire or "none"
    -- Opt-in global fallback. Existing per-weapon modes and charge settings stay
    -- intact; removing the shortcut never rewrites the saved weapon records.
    local repeat_fire=self.mod.get and self.mod:get("repeat_fire_enabled")==true
    if mode=="none" and repeat_fire
        and (physical(service,"action_one_hold") or physical(service,"action_one_pressed")) then
        mode="adaptive"
    end
    local gated=self.gate:enabled()
    if mode=="none" and not gated then self._owned=false; return value end
    self._owned=true
    local t=service._last_time or Managers.time:time("gameplay")
    if self._time~=t or self._template~=template then
        if self._template~=template then self._release_at=nil end
        self._time,self._template=t,template
        self._manual_primary=physical(service,"action_one_pressed")==true
        self._one=physical(service,"action_one_hold") or self._manual_primary
        self._two=physical(service,"action_two_hold")
        self._policy=Policy.read(template)
        -- Holding primary must never select the secondary attack, in any mode.
        self._charged=self._two and self._policy.secondary_charge or false
        self._ready=(self._one or self._charged) and (not gated or self.gate:ready(t)) or false
        local aiming=manager:is_aiming()
        self._ads_allowed=gated or not data.ads_filter or data.ads_filter=="ads_hip" or data.ads_filter=="ads_only" and aiming or data.ads_filter=="hip_only" and not aiming
        local player=Managers.player:local_player_safe(1)
        local unit=player and player.player_unit
        local ext=unit and ScriptUnit.has_extension(unit,"weapon_system")
        local unit_data=unit and ScriptUnit.has_extension(unit,"unit_data_system")
        local component=unit_data and unit_data:read_component("weapon_action")
        local action=template.actions and component and template.actions[component.current_action_name]
        local kind=action and action.kind or ""
        local weapons=ext and ext._weapons
        local inventory=ext and ext._inventory_component
        local wielded=weapons and inventory and weapons[inventory.wielded_slot]
        local slot=wielded and wielded.inventory_slot_component
        self._hot=(tonumber(slot and slot.overheat_current_percentage) or 0)>=0.90 and (template.name or ""):find("plasmagun",1,true)~=nil
        self._cancel_press=action and Policy.requires((template.action_inputs or EMPTY)[action.stop_input],"action_two_pressed",true)
        self._channel=kind=="flamer_gas" or kind=="chain_lightning"
        self._charging=kind:find("charge",1,true)~=nil and not kind:find("shoot",1,true)
        self._secondary_action=self._charging and Policy.requires(self._policy.inputs and self._policy.inputs[action.start_input],"action_two_hold",true)
        local charge=ext and ext._action_module_charge_component
            or unit_data and unit_data:read_component("action_module_charge")
        local ratio=charge and tonumber(charge.charge_level) or 0
        local maximum=charge and tonumber(charge.max_charge) or 1
        local threshold=math.max(0.01,math.min(1,(tonumber(charge_settings.auto_charge_threshold) or 100)/100))
        self._full=ratio>=math.min(maximum>0 and maximum or 1,threshold)-0.0001 and ratio>0
        local action_name=component and component.current_action_name
        local start=component and component.start_t
        if not self._charging or self._release_action~=action_name or self._release_start~=start then
            self._release_at=nil
        end
        self._release_action,self._release_start=action_name,start
        self._release=false
        if self._policy.primary_charge and self._one and self._ready and self._charging and self._full then
            self._release_at=self._release_at or t
        end
        -- Hold the release until native action identity/start time acknowledges it.
        -- A one-frame release can be lost between engine input and fixed updates.
        self._release=self._release_at~=nil and self._ready
    end
    if not self._one and not self._charged then return value end
    -- Native "pressed" is a new physical click, not an automatic repeat.
    -- Include the hold pulse for weapons whose native firing rule reads hold only.
    if self._manual_primary then
        if name=="action_one_pressed" or name=="action_one_hold" then return true end
        return value
    end
    if not self._ads_allowed then
        if self.gate:enabled() and not self._ready and (name=="action_one_hold" or name=="action_one_pressed") then return false end
        return value
    end
    if self._hot then
        if name=="action_two_pressed" and self._cancel_press then return true end
        return false
    end
    -- User reload, special, swap and combat ability keep their native inputs.
    if name=="action_two_pressed" then return value end
    if name=="action_two_hold" then
        -- Physical secondary owns charge/aim. Charging itself needs no enemy.
        if self._charged and self._channel and gated and not self._ready then return false end
        return value
    end
    if self._charged then
        -- Native staff casts require primary while secondary remains held;
        -- releasing secondary at the threshold would cancel their charge.
        -- Once the native cast starts, do not queue new primary attacks.
        return self._ready and self._secondary_action and self._full
    end
    if self._policy.primary_charge then
        if name=="action_one_pressed" then return self._ready and not self._charging end
        return not self._release and (self._ready or self._charging)
    end
    -- Let a released secondary leave its native charge before requesting primary.
    if self._secondary_action then return false end
    return self._ready
end
return Runtime
