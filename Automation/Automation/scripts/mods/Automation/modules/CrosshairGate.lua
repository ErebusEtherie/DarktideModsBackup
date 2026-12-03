-- Exact sight-ray permission, with the game's enemy registry. Never writes aim/camera.
local Health=require("scripts/utilities/health")
local HitZone=require("scripts/utilities/attack/hit_zone")
local Policy=get_mod("Automation"):io_dofile("Automation/scripts/mods/Automation/modules/WeaponPolicy")
local Gate={}
Gate.__index=Gate
function Gate:new(mod) return setmetatable({mod=mod,armed=true,reason="not_sampled"},self) end
function Gate:clear() self._time=nil; self._unit=nil; self._target=nil; self._ready=false end
function Gate:enabled()
    return self.armed and self.mod:get("crosshair_fire_enabled")==true
        and not (self.mod.purgatio_compat and self.mod.purgatio_compat:owns_ranged())
        and Policy.weapon_equipped()
        and self.mod.weapon_manager and self.mod.weapon_manager:weapon_type()=="RANGED"
end
local function ignored(unit,actor,local_unit)
    if unit==local_unit then return true end
    if unit and type(Health.is_ragdolled)=="function" then
        local ok,value=pcall(Health.is_ragdolled,unit)
        if ok and value then return true end
    end
    if unit and type(Health.can_actor_collide_with_attack_type)=="function" then
        local ok,value=pcall(Health.can_actor_collide_with_attack_type,unit,actor,"ranged")
        if ok and value==false then return true end
    end
    if unit and type(HitZone.get_name)=="function" and HitZone.hit_zone_names then
        local ok,name=pcall(HitZone.get_name,unit,actor)
        if ok and name~=nil and name==HitZone.hit_zone_names.afro then return true end
    end
    return false
end
function Gate:_ray(unit)
    local data=unit and ScriptUnit.has_extension(unit,"unit_data_system")
    local first=data and data:read_component("first_person")
    local extensions=Managers.state and Managers.state.extension
    local side_system=extensions and extensions:system("side_system")
    local side=side_system and side_system.side_by_unit and side_system.side_by_unit[unit]
    local targeting=unit and ScriptUnit.has_extension(unit,"smart_targeting_system")
    local weapon=unit and ScriptUnit.has_extension(unit,"weapon_system")
    local physics=targeting and targeting._physics_world or weapon and weapon._physics_world
    if not first or not first.position or not first.rotation or not side or not physics then
        self.reason="world_not_ready"; return false
    end
    local hits=PhysicsWorld.raycast(physics,first.position,Quaternion.forward(first.rotation),300,
        "all","types","both","max_hits",256,"collision_filter","filter_player_character_shooting_raycast")
    if not hits then self.reason="no_hit"; return false end
    local nearest,hit_unit=math.huge,nil
    for i=1,#hits do
        local hit=hits[i]
        local actor=hit.actor or hit[4]
        local distance=hit.distance or hit[2]
        local target
        if actor then local ok,value=pcall(Actor.unit,actor); if ok then target=value end end
        if type(distance)=="number" and distance<nearest and (not actor or not ignored(target,actor,unit)) then
            nearest,hit_unit=distance,target
        end
    end
    if not hit_unit then self.reason=nearest<math.huge and "obstacle" or "no_hit"; return false end
    local hostile=side.enemy_units_lookup and side.enemy_units_lookup[hit_unit]~=nil
    if type(side_system.is_enemy)=="function" then hostile=side_system:is_enemy(unit,hit_unit) end
    if hostile and HEALTH_ALIVE and HEALTH_ALIVE[hit_unit] then
        self._target=hit_unit; self.reason="enemy_on_sight"; return true
    end
    self.reason=hostile and "dead_target" or "obstacle_or_ally"
    return false
end
function Gate:ready(sample_t)
    local player=Managers.player:local_player_safe(1)
    local unit=player and player.player_unit
    local t=sample_t or Managers.time:time("gameplay")
    if self._time~=t or self._unit~=unit then
        self._time,self._unit,self._target=t,unit,nil
        local ok,value=self.mod.diagnostics:call("crosshair_ray",self._ray,self,unit)
        self._ready=ok and value==true
        if not ok then self.reason="ray_unavailable" end
    end
    return self._ready and self._target~=nil and HEALTH_ALIVE~=nil and HEALTH_ALIVE[self._target]==true
end
function Gate:blocks(name)
    return (name=="action_one_hold" or name=="action_one_pressed") and self:enabled() and not self:ready() or false
end
return Gate
