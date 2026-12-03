local telemetry = {}
local has_ammo, Ammo = pcall(require, "scripts/utilities/ammo")

local supplies = {
    medical_crate_pocketable="medkit", medical_crate="medkit",
    ammo_cache_pocketable="ammo_crate", ammo_cache_deployable="ammo_crate",
    syringe_ability_boost_pocketable="stim_ability", syringe_ability_boost="stim_ability",
    syringe_corruption_pocketable="stim_health", syringe_corruption="stim_health",
    syringe_power_boost_pocketable="stim_combat", syringe_power_boost="stim_combat",
    syringe_speed_boost_pocketable="stim_speed", syringe_speed_boost="stim_speed",
    syringe_broker_pocketable="stim_broker", syringe_broker="stim_broker",
}
local slots = {"slot_primary","slot_secondary"}
local pocket_slots = {"slot_pocketable","slot_pocketable_small"}
local explosion_profiles = {
    poxwalker_explosion="poxburster", poxwalker_explosion_close="poxburster",
    poxwalker_explosion_mild="poxburster", poxwalker_explosion_close_mild="poxburster",
    barrel_explosion="barrel", barrel_explosion_close="barrel",
    fire_barrel_explosion="fire_barrel", fire_barrel_explosion_close="fire_barrel",
    promethium_barrel_explosion="barrel", promethium_barrel_explosion_close="barrel",
}
local hp_hit = {damaged=true,died=true,knock_down=true,toughness_absorbed_melee=true,toughness_broken=true}
telemetry.events = {"revived_by","rescued_by","pounced","netted","freed_hound","freed_net","saved_hound","saved_net",
    "supplies_picked","supplies_used","supplies_given","supplies_received","supplies_given_estimated",
    "supplies_received_estimated","medicae"}

function telemetry.init(run)
    run.telemetry = {feed={}, incidents={}, last_explosion={}, hounds=setmetatable({},{__mode="k"}),
        aggro=setmetatable({},{__mode="k"}),feed_id=0,incident_id=0}
end

local function elapsed(run, now)
    return math.max(0,math.floor(now-run.clock_start+(run.event_offset or 0)+.5))
end

local function bump(player, metric, delta)
    local stats = player.metrics or {}
    player.metrics = stats
    stats[metric] = (stats[metric] or 0) + (delta or 1)
end
telemetry.bump = bump

local function rounded(value)
    return math.floor(value+.5)
end

local function limited_append(list, entry, limit)
    list[#list+1] = entry
    if #list > limit then table.remove(list,1) end
end

function telemetry.incident(run, actor, victim, profile, damage, result, now)
    local cause = explosion_profiles[profile]
    if not cause or not actor or not victim or actor==victim or damage<=0 or not hp_hit[result] then return end
    local store = run.telemetry
    local key = actor.account .. "/" .. cause
    local event = store.last_explosion[key]
    if not event or now-event.at>.4 then
        store.incident_id = store.incident_id+1
        event = {id=store.incident_id, at=now, t=elapsed(run,now), cause=cause,
            actor=actor.name, victims={}, count=0}
        store.last_explosion[key] = event
        limited_append(store.incidents,event,96)
        bump(actor,"incidents")
    end
    if not event.victims[victim] then
        event.count=event.count+1
        bump(victim,"incident_hits")
    end
    event.victims[victim] = (event.victims[victim] or 0)+damage
    bump(actor,"incident_damage",damage)
    return event
end

local function dot_type(profile)
    if type(profile)~="string" then return end
    if profile:find("bleed",1,true) then return "bleed" end
    if profile:find("soulblaze",1,true) or profile:find("warpfire",1,true) then return "soulblaze" end
    if profile:find("toxin",1,true) or profile:find("chem_tox",1,true) then return "toxin" end
    if profile:find("burning",1,true) or profile:find("burn_dot",1,true) then return "burning" end
end

function telemetry.attack(run, actor, breed, enemy, profile, attack_type, lethal, raw, effective, known, slot, now)
    bump(actor,"raw_damage",raw)
    if known then
        bump(actor,"overkill",math.max(0,raw-effective))
    elseif lethal then
        bump(actor,"overkill_unknown")
    end
    local dot = dot_type(profile)
    if dot then
        bump(actor,"dot_damage",effective)
        bump(actor,dot,effective)
    end
    local companion = attack_type=="companion_dog" or (type(profile)=="string" and
        (profile:find("^companion_dog") or profile:find("^companion_servo_skull")))
    if companion then bump(actor,"companion_damage",effective) end
    if attack_type~="melee" and attack_type~="ranged" then bump(actor,"other_damage",effective) end
    if not lethal then return end
    if companion then bump(actor,"companion_kills") end
    local tags = breed.tags or {}
    if tags.special then bump(actor,"special_kills") end
    if tags.elite then
        bump(actor,"elite_kills")
        if breed.ranged or tags.ranged or tags.gunner or tags.sniper then bump(actor,"ranged_elite_kills")
        else bump(actor,"melee_elite_kills") end
    end
    if tags.elite or tags.special or tags.monster or tags.captain or tags.cultist_captain
        or tags.lord or tags.witch or tags.nemesis or breed.combat_feed_message then
        local store = run.telemetry
        store.feed_id = store.feed_id+1
        limited_append(store.feed,{id=store.feed_id,t=elapsed(run,now),actor=actor.name,slot=slot,
            name=enemy.name,breed=enemy.breed,kind=tags.monster and "monster" or "enemy"},16)
    end
end

local function get_item(loadout, slot, call)
    local template = call(loadout,"weapon_template_from_slot",slot)
    return template and supplies[template.name]
end

function telemetry.supply(run, actor, kind, name, now, target, combat)
    local item = supplies[name] or name
    if not item or not actor then return end
    combat.event(run,actor,kind,now,target and target.name,item)
    if kind=="supplies_given" and target then
        combat.event(run,target,"supplies_received",now,actor.name,item)
    end
end

local function confirmed_item(run, player, kind, name, now, target, combat)
    local item = supplies[name]
    if not item or not player then return end
    player.confirmed_supply = player.confirmed_supply or {}
    local prior=player.confirmed_supply[item]
    if prior and prior.kind==kind and now-prior.at<.85 and (not target or prior.target==target) then return true end
    player.confirmed_supply[item] = {kind=kind,at=now,target=target}
    if target and kind=="supplies_given" then
        target.confirmed_supply = target.confirmed_supply or {}
        target.confirmed_supply[item] = {kind="supplies_received",at=now}
    end
    telemetry.supply(run,player,kind,item,now,target,combat)
    return true
end
telemetry.confirmed_item = confirmed_item

function telemetry.stat(run, actor, name, value, now, lookup, combat)
    if name=="hook_on_syringe_use" and type(value)=="table" then
        return confirmed_item(run,actor,"supplies_used",value.pickup_name,now,lookup(value.target_player),combat)
    elseif name=="hook_placed_item" then
        return confirmed_item(run,actor,"supplies_used",value,now,nil,combat)
    elseif name=="hook_picked_up_item" then
        if actor then bump(actor,"pickups") end
        return confirmed_item(run,actor,"supplies_picked",value,now,nil,combat)
    elseif actor and name=="hook_health_station_interaccion_success" then
        combat.event(run,actor,"medicae",now)
        return true
    elseif actor and name=="hook_ability_used" and value=="combat_ability" then
        bump(actor,"abilities")
    elseif actor and name=="hook_damage_dealt" and type(value)=="table" and value.stagger_result=="stagger" then
        bump(actor,"staggers")
    elseif actor and name=="hook_buff" and type(value)=="string" and value~="human" and value~="ogryn" and value~="cryptic" then
        bump(actor,"enemy_buffs")
    end
end

function telemetry.item_action(run, player, extension, slot, now, owner, combat)
    if slot~="slot_pocketable" and slot~="slot_pocketable_small" then return end
    local call=combat.call
    local template=call(extension,"weapon_template_from_slot",slot)
    if not template or not supplies[template.name] then return end
    local data=ScriptUnit.has_extension(extension._unit,"unit_data_system")
    local action=call(data,"read_component","weapon_action")
    if not action then return end
    local names={action_use_self="supplies_used",action_use_ally="supplies_used",action_give="supplies_given",
        action_place_complete="supplies_used"}
    local name=action.current_action_name
    if not names[name] and action.template_name==template.name then name=action.previous_action_name end
    local finder=(name=="action_use_ally" or name=="action_give") and call(data,"read_component","action_module_target_finder")
    local target=finder and owner(finder.target_unit_1)
    if names[name] and (name~="action_give" or target and target~=player) then
        return confirmed_item(run,player,names[name],template.name,now,target,combat)
    end
end

local function read_inventory(unit, call)
    if not unit then return end
    local loadout = ScriptUnit.has_extension(unit,"visual_loadout_system")
    if not loadout then return end
    local room = {}
    for _, slot in ipairs(pocket_slots) do room[slot]=get_item(loadout,slot,call) end
    local data = ScriptUnit.has_extension(unit,"unit_data_system")
    if not (has_ammo and data and Ammo.max_ammo_in_clips) then return room end
    local current, limit = 0,0
    for _,slot in ipairs(slots) do
        local weapon = call(loadout,"weapon_template_from_slot",slot)
        local hud = weapon and weapon.hud_configuration
        local component = hud and hud.uses_ammunition and call(data,"read_component",slot)
        if component then
            current = current+(Ammo.current_ammo_in_clips(component) or 0)+(component.current_ammunition_reserve or 0)
            limit = limit+(Ammo.max_ammo_in_clips(component) or 0)+(component.max_ammunition_reserve or 0)
        end
    end
    return room,limit>0 and {current=rounded(current),max=rounded(limit)} or nil
end

local function state_from_unit(unit, call)
    local data = ScriptUnit.has_extension(unit,"unit_data_system")
    local component = call(data,"read_component","character_state")
    local state = component and component.state_name
    if state=="netted" or state=="pounced" then
        local disabled = call(data,"read_component","disabled_character_state")
        return state,disabled and disabled.disabling_unit
    end
end

function telemetry.disable(run, actor, kind, now, combat)
    if actor.disabled==kind then return end
    actor.disabled,actor.disable_at=kind,now
    actor.disable_id=(actor.disable_id or 0)+1
    combat.event(run,actor,kind,now)
end

function telemetry.free(run, actor, victim, kind, now, combat)
    if not actor or not victim or actor==victim then return end
    local key = kind=="pounced" and "freed_hound" or "freed_net"
    local prior = victim.last_freed
    if prior and prior.kind==kind and (prior.id and prior.id==victim.disable_id or now-prior.at<1.5) then return end
    victim.last_freed={id=victim.disable_id,kind=kind,at=now}
    combat.event(run,actor,key,now,victim.name)
    combat.event(run,victim,kind=="pounced" and "saved_hound" or "saved_net",now,actor.name)
end

local function observe_coherency(player, unit, by_unit, now, call)
    local native = call(ScriptUnit.has_extension(unit,"coherency_system"),"in_coherence_units")
    if type(native)~="table" then player.neighbours=nil;player.coherence_tick=nil;return end
    local neighbours = {}
    for nearby in pairs(native) do
        local neighbour = by_unit[nearby]
        if neighbour and neighbour~=player then neighbours[#neighbours+1]=neighbour end
    end
    local dt = player.coherence_tick and math.min(2,math.max(0,now-player.coherence_tick)) or 0
    player.coherence_tick, player.neighbours = now,neighbours
    player.coherence_total = (player.coherence_total or 0)+dt
    player.coherence_group = (player.coherence_group or 0)+(#neighbours>0 and dt or 0)
    player.coherence_pairs = player.coherence_pairs or {}
    for _,nearby in ipairs(neighbours) do
        player.coherence_pairs[nearby]=(player.coherence_pairs[nearby] or 0)+dt
    end
end

local function observe_inventory(run, player, unit, now, combat, gains, losses)
    local ok, room, ammo = pcall(read_inventory,unit,combat.call)
    if not ok or not room then return end
    local new_unit = player.inventory_unit~=unit
    local previous = not new_unit and player.inventory
    if previous then
        for _,slot in ipairs(pocket_slots) do
            local before, after = previous[slot],room[slot]
            if before~=after then
                if before then losses[#losses+1]={player=player,item=before,unit=unit} end
                if after then gains[#gains+1]={player=player,item=after,unit=unit} end
            end
        end
        if player.ammo and ammo and player.ammo.max==ammo.max and ammo.current>player.ammo.current then
            bump(player,"ammo_gained",ammo.current-player.ammo.current)
        end
    end
    player.inventory_unit,player.inventory,player.ammo=unit,room,ammo
end

local function confirmed(change, now)
    local player = change.player
    local item = player.confirmed_supply and player.confirmed_supply[change.item]
    return item and now-item.at<2.8 and item.kind
end

local function near(a,b)
    local p,q = POSITION_LOOKUP and POSITION_LOOKUP[a], POSITION_LOOKUP and POSITION_LOOKUP[b]
    if not p or not q then return false end
    return Vector3.length_squared(p-q)<20
end

local function correlate(run, gains, losses, now, combat)
    -- Other clients' give RPCs only replicate the resulting inventory changes.
    -- Infer a hand-off only with a unique, nearby loss for the item and no confirmed use or pickup.
    for _, gain in ipairs(gains) do
        if not confirmed(gain,now) then
            local match, candidates, competing_gains = nil,0,0
            for _,other in ipairs(gains) do
                if other.item==gain.item and not confirmed(other,now) then competing_gains=competing_gains+1 end
            end
            for _, loss in ipairs(losses) do
                if loss.item==gain.item and loss.player~=gain.player and not confirmed(loss,now)
                    and near(loss.unit,gain.unit) then match,candidates=loss,candidates+1 end
            end
            if competing_gains==1 and candidates==1 then
                combat.event(run,match.player,"supplies_given_estimated",now,gain.player.name,gain.item)
                combat.event(run,gain.player,"supplies_received_estimated",now,match.player.name,gain.item)
            else
                telemetry.supply(run,gain.player,"supplies_picked",gain.item,now,nil,combat)
            end
        end
    end
end

function telemetry.aggro_target(run, enemy, target)
    run.telemetry.aggro[enemy]=target
    run.telemetry.has_aggro=true
end

function telemetry.sample(run, by_unit, now, combat)
    local gains, losses = {},{}
    local threatened={}
    local store=run.telemetry
    if store.has_aggro then
        for enemy,target in pairs(store.aggro) do
            if ALIVE and not ALIVE[enemy] then store.aggro[enemy]=nil
            elseif by_unit[target] then threatened[by_unit[target]]=true end
        end
    end
    local dt=store.sample_at and math.min(2,math.max(0,now-store.sample_at)) or 0
    store.sample_at=now
    for unit,player in pairs(by_unit) do
        local call = combat.call
        local alive = not player.vitals or (player.vitals.state~="dead" and player.vitals.state~="rescue")
        if alive and threatened[player] then bump(player,"aggro_seconds",dt) end
        if alive then observe_inventory(run,player,unit,now,combat,gains,losses)
        else player.inventory_unit,player.inventory,player.ammo=nil,nil,nil end
        local ok, kind, hound = pcall(state_from_unit,unit,call)
        if ok and kind then
            telemetry.disable(run,player,kind,now,combat)
            if kind=="pounced" and hound then player.hound=hound end
        elseif ok and player.disabled then
            if player.disabled=="pounced" and player.hound then
                local killed = run.telemetry.hounds[player.hound]
                if killed and now-killed.at<3 then telemetry.free(run,killed.actor,player,"pounced",now,combat) end
            end
            player.hound,player.disabled=nil,nil
        end
        if alive and (not player.vitals or player.vitals.state~="downed") then
            local observed = pcall(observe_coherency,player,unit,by_unit,now,call)
            if not observed then player.neighbours,player.coherence_tick=nil,nil end
        else
            player.neighbours,player.coherence_tick=nil,nil
        end
        local hp = player.vitals and player.vitals.hp
        if alive and type(hp)=="number" and type(player.last_hp)=="number" and hp<player.last_hp then
            bump(player,"health_lost",player.last_hp-hp)
        end
        player.last_hp = alive and hp or nil
    end
    pcall(correlate,run,gains,losses,now,combat)
end

function telemetry.player(player)
    local items, neighbours, pairs = {},{},{}
    for _,slot in ipairs(pocket_slots) do
        local item=player.inventory and player.inventory[slot]
        if item then items[#items+1]=item end
    end
    for _,nearby in ipairs(player.neighbours or {}) do neighbours[#neighbours+1]=nearby.name end
    table.sort(neighbours)
    for nearby,seconds in next,player.coherence_pairs or {} do
        pairs[#pairs+1]={name=nearby.name,seconds=rounded(seconds)}
    end
    table.sort(pairs,function(a,b) return a.seconds==b.seconds and a.name<b.name or a.seconds>b.seconds end)
    local metrics={}
    for key,value in next,player.metrics or {} do metrics[key]=rounded(value) end
    return {supplies=items,ammo=player.ammo,metrics=metrics,disabled=player.disabled,
        coherency=player.coherence_total and {observed=rounded(player.coherence_total),
            together=rounded(player.coherence_group),nearby=player.neighbours and neighbours or nil,pairs=pairs} or nil}
end

function telemetry.snapshot(run)
    local incidents={}
    for i, incident in ipairs(run.telemetry.incidents) do
        local victims={}
        for player,damage in pairs(incident.victims) do victims[#victims+1]={name=player.name,damage=rounded(damage)} end
        table.sort(victims,function(a,b) return a.damage==b.damage and a.name<b.name or a.damage>b.damage end)
        incidents[i]={id=incident.id,t=incident.t,cause=incident.cause,actor=incident.actor,victims=victims}
    end
    return incidents, run.telemetry.feed
end

return telemetry
