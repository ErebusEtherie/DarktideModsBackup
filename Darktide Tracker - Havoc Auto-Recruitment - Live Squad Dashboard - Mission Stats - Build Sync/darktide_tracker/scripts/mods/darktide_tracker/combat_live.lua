local combat = {}
local has_status, unit_status = pcall(require,"scripts/utilities/attack/player_unit_status")
local function invoke(object, method, ...)
    local fn = object[method]
    if type(fn) == "function" then return fn(object, ...) end
end

function combat.call(object, method, ...)
    if not object then return end
    local ok, value = pcall(invoke, object, method, ...)
    if ok then return value end
end

local call = combat.call

function combat.event(run, player, kind, now, target, item)
    if not run or run.finished or not player then return end
    local events=player.events
    local at=math.max(0,math.floor(now-run.clock_start+(run.event_offset or 0)+.5))
    local last=events[#events]
    if last and last.kind==kind and last.t==at and last.target==target and last.item==item then return end
    events[#events+1]={kind=kind,t=at,target=target,item=item}
    player[kind]=(player[kind] or 0)+1
    if #events>192 then table.remove(events,1) end
end

function combat.state(run, player, state, now)
    if not player or not state or state==player.life_state then return end
    if state=="downed" then combat.event(run,player,"downs",now)
    elseif state=="dead" and player.life_state~="rescue" then combat.event(run,player,"deaths",now) end
    player.life_state=state
end

local function amount(value)
    if type(value)=="number" and value==value and value<math.huge and value>=0 then return math.floor(value+.5) end
end

local function read_vitals(unit)
    local health = ScriptUnit.has_extension(unit,"health_system")
    local toughness = ScriptUnit.has_extension(unit,"toughness_system")
    local component = call(ScriptUnit.has_extension(unit,"unit_data_system"),"read_component","character_state")
    local name = component and component.state_name
    local state = "active"
    if name=="hogtied" then state="rescue"
    elseif name=="dead" or call(health,"is_alive")==false then state="dead"
    elseif name=="knocked_down" then state="downed"
    elseif component and has_status and unit_status.requires_help(component) then state="help" end
    if not health and not toughness and state=="active" then return end
    local hp, max_hp = amount(call(health,"current_health")),amount(call(health,"max_health"))
    local max_toughness = amount(call(toughness,"max_toughness"))
    local hp_fraction = call(health,"current_health_percent")
    local toughness_fraction = call(toughness,"current_toughness_percent")
    local current_toughness = max_toughness and type(toughness_fraction)=="number" and amount(toughness_fraction*max_toughness) or nil
    local wounds = state=="active" or state=="help"
    return {state=state,hp=hp,max_hp=max_hp,corruption=wounds and amount(call(health,"permanent_damage_taken")) or nil,
        toughness=current_toughness,max_toughness=max_toughness,
        wounds=wounds and amount(call(health,"num_wounds")) or nil,
        max_wounds=wounds and amount(call(health,"max_wounds")) or nil},
        type(hp_fraction)=="number" and amount(hp_fraction*100) or nil,
        type(toughness_fraction)=="number" and amount(toughness_fraction*100) or nil
end

function combat.vitals(player, game, gameplay_time)
    if not player then return end
    local unit = player.player_unit
    local ok, values, health, toughness = false,nil,nil,nil
    if unit and ScriptUnit then ok,values,health,toughness = pcall(read_vitals,unit) end
    local ready = call(game,"player_time_until_spawn",player)
    local dead = ok and values and values.state=="dead" or call(player,"unit_is_alive")==false
    if dead or (not values and type(ready)=="number") then
        values = {state="dead",hp=0,respawn_remaining=type(ready)=="number" and type(gameplay_time)=="number"
            and math.max(0,math.ceil(ready-gameplay_time)) or nil}
        health, toughness = 0,nil
    end
    if ok or values then return values, health, toughness end
end

function combat.capture_weakness(encounter, extension)
    if encounter and not encounter.weak and call(extension,"is_weakened") == true then
        encounter.weak = true
    end
end

function combat.spawn(run, unit, breed, extension, now, label, observed_start)
    if not run or run.finished or not unit or not breed then return end
    local tags = breed.tags or {}
    local name = breed.name or ""
    local kind = name:find("twin",1,true) and "twins"
        or (tags.captain or tags.cultist_captain or name:find("_captain",1,true)) and "captain"
        or (tags.monster or extension) and "boss"
    if not kind then return end
    local encounters = run.encounters
    local encounter = encounters.units[unit]
    if not encounter then
        encounters.next_id = encounters.next_id + 1
        encounter = {id=encounters.next_id,kind=kind,name=label or name,
            start=now,notified=observed_start==true,damage={},breed=name,dormant=name:find("daemonhost",1,true)~=nil and observed_start~=true}
        encounters.units[unit] = encounter
        encounters.list[#encounters.list+1] = encounter
        if #encounters.list > 48 then table.remove(encounters.list,1) end
    elseif extension then
        encounter.name = label or encounter.name
    end
    combat.capture_weakness(encounter,extension)
    if observed_start then
        if encounter.dormant then encounter.start=now end
        encounter.dormant, encounter.notified = false,true
    end
    return encounter
end

function combat.hit(run, unit, breed, extension, now, label, player, effective, lethal)
    local row = combat.spawn(run,unit,breed,extension,now,label,false)
    if not row or row.finish then return end
    if player and effective > 0 then
        row.damage[player] = (row.damage[player] or 0) + effective
    end
    if lethal then row.finish, row.killer = now,player and player.name end
    return row
end

function combat.new()
    return {units=setmetatable({},{__mode="k"}),list={},next_id=0}
end

function combat.snapshot(run, now)
    local result = {}
    for _, encounter in ipairs(run.encounters.list) do
        local row = {id=encounter.id,kind=encounter.kind,name=encounter.name,
            weak=encounter.weak==true,dormant=encounter.dormant==true,
            notified=encounter.notified,killer=encounter.killer,breed=encounter.breed,
            spawn=math.floor(encounter.start-run.clock_start+(run.event_offset or 0)+.5),
            dead=encounter.finish~=nil,
            duration=math.max(1,math.floor((encounter.finish or now)-encounter.start+.5)),players={}}
        for _, player in ipairs(run.order) do
            local damage = encounter.damage[player]
            if damage then
                row.players[#row.players+1] = {name=player.name,damage=math.floor(damage+.5)}
            end
        end
        table.sort(row.players,function(a,b) return a.damage>b.damage end)
        result[#result+1] = row
    end
    return result
end

local function finite(value)
    return type(value)=="number" and value==value and value>-math.huge and value<math.huge
end

local function player_position(player)
    local unit = player and player.player_unit
    if not unit then return end
    if Unit and Unit.alive then
        local ok, alive = pcall(Unit.alive,unit)
        if not ok or not alive then return end
    end
    if Unit and Unit.local_position then
        local ok, position = pcall(Unit.local_position,unit,1)
        if ok and position then return position end
    end
    return POSITION_LOOKUP and POSITION_LOOKUP[unit]
end

local function marker_position(marker)
    local box = marker and marker.position
    local position = call(box,"unbox")
    if position and finite(position.x) and finite(position.y) and finite(position.z) then return position end
end

local function marker_travel(markers, position)
    local total, nearest, travelled = 0,math.huge,nil
    for i=1,#markers-1 do
        local a, b = marker_position(markers[i]),marker_position(markers[i+1])
        if a and b then
            local dx,dy,dz = b.x-a.x,b.y-a.y,b.z-a.z
            local length_sq = dx*dx+dy*dy+dz*dz
            if finite(length_sq) and length_sq>0 then
                local length = math.sqrt(length_sq)
                local t = math.max(0,math.min(1,((position.x-a.x)*dx+(position.y-a.y)*dy+(position.z-a.z)*dz)/length_sq))
                local px,py,pz = position.x-a.x-t*dx,position.y-a.y-t*dy,position.z-a.z-t*dz
                local distance_sq = px*px+py*py+pz*pz
                if distance_sq<nearest then nearest,travelled = distance_sq,total+t*length end
                total = total+length
            end
        end
    end
    return travelled,total
end

local function path_progress(path, player)
    local position = player_position(player)
    if not position then return end

    -- Same calculation as Mission Progress: travelled metres / summed segment lengths.
    -- The engine's third return and server side-progress counters can stay at zero on clients.
    local total = 0
    for _,segment in ipairs(path._main_path_segments or {}) do
        local length = segment.path_length
        if finite(length) and length>0 then total=total+length end
    end
    local distance
    if EngineOptimized and EngineOptimized.closest_pos_at_main_path then
        local ok, _, travelled = pcall(EngineOptimized.closest_pos_at_main_path,position)
        if ok and finite(travelled) and travelled>=0 then distance=travelled end
    end
    if total<=0 or not distance or distance==0 then
        local projected, length = marker_travel(path._path_markers or {},position)
        if total<=0 then total=length end
        if not distance or distance==0 then distance=projected or distance end
    end
    -- Older game versions can expose a registered engine path without Lua segments/markers.
    if total<=0 and EngineOptimized and EngineOptimized.main_path_total_length then
        local ok, length = pcall(EngineOptimized.main_path_total_length)
        if ok and finite(length) and length>0 then total=length end
    end
    if finite(total) and total>0 and finite(distance) then return distance/total end
end

function combat.progress(state, player, run)
    local path = state and state.main_path
    if not path then return run.progress end
    -- Loading/unloading a path or a player must never interrupt the live upload.
    local ok, percent = pcall(path_progress,path,player)
    if ok and finite(percent) and percent>=0 then
        run.progress = math.max(run.progress or 0,math.min(99,math.floor(percent*100+.5)))
    end
    return run.progress
end

function combat.objective(state, translate)
    local system = state and call(state.extension,"system","mission_objective_system")
    local best, order
    for objective in pairs(system and system._active_objectives or {}) do
        local rank = call(objective,"order_of_activation") or 0
        local name = call(objective,"header") or call(objective,"description")
        if type(name)=="string" and (not order or rank>order) then
            local progress = call(objective,"total_progression")
            best = {name=translate(name),progress=type(progress)=="number" and progress>=0 and progress<=1
                and math.floor(progress*100+.5) or nil}
            order = rank
        end
    end
    return best
end

return combat
