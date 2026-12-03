local mod = get_mod("darktide_tracker")
local version = mod:io_dofile("darktide_tracker/scripts/mods/darktide_tracker/version")
local transport = mod:io_dofile("darktide_tracker/scripts/mods/darktide_tracker/transport")
local portraits = mod:io_dofile("darktide_tracker/scripts/mods/darktide_tracker/portraits")
local combat = mod:io_dofile("darktide_tracker/scripts/mods/darktide_tracker/combat_live")
local telemetry = mod:io_dofile("darktide_tracker/scripts/mods/darktide_tracker/mission_telemetry")
local recruitment = mod:io_dofile("darktide_tracker/scripts/mods/darktide_tracker/recruitment")(combat.call)
local party_finder = mod:io_dofile("darktide_tracker/scripts/mods/darktide_tracker/party_finder")(combat.call,recruitment)
local auto_recruit = mod:io_dofile("darktide_tracker/scripts/mods/darktide_tracker/auto_recruit")(combat.call,recruitment)
local live_social = mod:io_dofile("darktide_tracker/scripts/mods/darktide_tracker/live_social")(combat.call,recruitment,party_finder,transport.wake)
local progression = mod:io_dofile("darktide_tracker/scripts/mods/darktide_tracker/progression")(combat.call)
local Breed = require("scripts/utilities/breed")
local Items = require("scripts/utilities/items")
local MasterItems = require("scripts/backend/master_items")
local ProfileUtils = require("scripts/utilities/profile_utils")
local WeaponTemplate = require("scripts/utilities/weapon/weapon_template")
local Havoc = require("scripts/utilities/havoc")
local MissionTemplates = require("scripts/settings/mission/mission_templates")
local Circumstances = require("scripts/settings/circumstance/circumstance_templates")
local TalentDefinitions = require("scripts/settings/ability/archetype_talents/archetype_talents")
local time = Mods.lua.os.time
local run, suspended, inside, next_sample, clock, seq = nil, nil, false, 0, 0, 0
local mission_lobby, gameplay_mission, deployment
local selecting_character = false
local last_party
local next_finder_check, next_candidate_havoc, next_control_check = 0, 0, 0
local applicant_profiles = setmetatable({},{__mode="k"})
local candidate_scope,candidate_sent,candidate_revision=nil,{},0
local score_candidate, pending_result
local enemy_labels, submit_roster = {}, false
local next_roster_check, last_roster_upload, roster_snapshot = 0, -600, nil
local preset_snapshots={}
local catalog_queue, next_catalog, prepared_catalog = {}, 0, false
local havoc_request, havoc_snapshot
local next_havoc_check, last_havoc_upload, was_in_havoc_lobby = 0, -60, false
local other_havoc, advertised_havoc, dashboard_switch = {}, {}, 0
local matches_excluded = { hub=true, shooting_range=true, training_grounds=true, prologue=true, prologue_hub=true }
local slots = {
    {"slot_primary","melee"},{"slot_secondary","ranged"},{"slot_attachment_1","curio1"},
    {"slot_attachment_2","curio2"},{"slot_attachment_3","curio3"},
}

local call = combat.call
local function loose_name(v)
    return type(v) == "string" and v:gsub("^loc_",""):gsub("_"," "):gsub("^%l",string.upper) or nil
end
local function translated(v)
    if type(v) == "table" then v = v.loc_id end
    if type(v) ~= "string" or v == "" then return nil end
    if v:sub(1,4) ~= "loc_" then return v end
    local ok, value = pcall(Localize, v)
    if not ok or type(value) ~= "string" or value == "" or value == v then return nil end
    local lower = value:lower()
    if lower:find("<missing",1,true) or lower:find("<unlocalized",1,true)
        or lower:find("string not found",1,true) or lower:sub(1,4) == "loc_" then return nil end
    return value
end
local function loc(v, alternate)
    return translated(v) or alternate or loose_name(v)
end
local function circumstance(id)
    local template = Circumstances[id]
    local ui = template and template.ui
    local icon = ui and type(ui.icon) == "string" and ui.icon:match("/([%w_]+)$")
    return {id=id,name=loc(ui and (ui.display_name or ui.name),loose_name(id)),icon=icon or nil}
end
local function count(v)
    return type(v) == "number" and v == v and math.max(0, math.floor(v+0.5)) or 0
end
local function account(p)
    local id = call(p,"account_id")
    return type(id) == "string" and id ~= "" and id or nil
end
local function own_player()
    return call(Managers.player, "local_player_safe", 1)
end
local game_build_sync = mod:io_dofile("darktide_tracker/scripts/mods/darktide_tracker/build_sync")(call, function()
    if selecting_character or deployment or mission_lobby or call(Managers.state and Managers.state.game_mode, "game_mode_name") ~= "hub" then return end
    return own_player()
end, transport.wake, function() next_roster_check = 0 end)
local function progression_service()
    local backend = Managers.backend
    if call(backend,"authenticated") and backend.interfaces then return backend.interfaces.progression end
end

mod:hook_safe(ProfileUtils,"character_to_profile",function(character, _, data)
    progression.capture(character and character.id,data,clock)
end)
mod:hook_safe(ProfileUtils,"backend_profile_data_to_profile",function(data)
    progression.capture(data and data.character and data.character.id,data and data.progression,clock)
end)
local function gear_text(value)
    local text = translated(value)
    if not text then return nil end
    text = text:gsub("{#[^}]+}",""):match("^%s*(.-)%s*$")
    return text ~= "" and text or nil
end
local function gear_affix(row)
    local id = type(row) == "table" and (row.id or row.name)
    if type(id) ~= "string" or id == "" then return nil end
    local found, item = pcall(MasterItems.get_item, id)
    local tier = count(row.rarity)
    if not found or not item then return {tier=tier} end
    local formatted, description = pcall(Items.trait_description, item, tier, row.value)
    return {name=gear_text(item.display_name), description=formatted and gear_text(description) or nil,
        tier=tier, icon=item.icon}
end
local function read_talent_tree(path, profile, definitions, concise)
    if type(path) ~= "string" then return end
    local ok, layout = pcall(require, path)
    if not ok or not layout.nodes then return end
    local parser_ok, parser = pcall(require, "scripts/ui/views/talent_builder_view/utilities/talent_layout_parser")
    local node_points = profile.selected_nodes or {}
    local by_widget = {}
    for _, value in pairs(profile.talents or {}) do
        if type(value) == "table" and type(value.node_name) == "string" then
            by_widget[value.node_name] = value.tier
        end
    end
    local selection = {}
    for _, node in ipairs(layout.nodes) do
        local points = node_points[node.widget_name] or by_widget[node.widget_name]
        if type(points) == "number" and points > 0 then
            local chosen = {points=count(points)}
            if not concise then
                local def = definitions[node.talent]
                local title, description
                if def and parser_ok and Color then
                    local format_ok, localized_title, localized_description = pcall(function()
                        local spent = points * node.cost
                        local font_color = Color.ui_terminal(255, true)
                        return parser.talent_title(def, spent, font_color), parser.talent_description(def, spent, font_color)
                    end)
                    if format_ok then
                        title = localized_title and localized_title:gsub("{#[^}]+}","")
                        description = localized_description and localized_description:gsub("{#[^}]+}","")
                    end
                end
                chosen.name = title or loc(def and def.display_name, loose_name(node.talent))
                chosen.description = description or loc(def and def.description)
            end
            selection[node.widget_name] = chosen
        end
    end
    if next(selection) or profile.selected_nodes then
        return {name=layout.name, version=layout.version, selected=selection}
    end
end
local function build(p, archetype, concise, include_equipment_ids)
    local gear, talents = {}, {}
    local loadout = p.loadout
    for _, pair in ipairs(slots) do
        local item = loadout and loadout[pair[1]]
        if item then
            local displayed, name = pcall(Items.display_name, item)
            local weapon = item.weapon_template
            local g = {name = displayed and name ~= "-" and name or loc(item.display_name, item.name) or pair[2],
                slot = pair[2], rating = count(item.itemLevel or item.baseItemLevel), perks = {}, perk_details = {},
                blessings = {}, stats = {}, icon = item.hud_icon, weapon = weapon, item = item.name,
                pattern = type(weapon) == "string" and weapon:match("^(.+_p%d+)_m%d+") or nil, blessing_icons = {}}
            if include_equipment_ids then
                g.modifier_values = {}
                g.editor = {perks={}, blessings={}}
                for _, perk in ipairs(item.perks or {}) do
                    if type(perk.id) == "string" then
                        g.editor.perks[#g.editor.perks+1] = {id=perk.id, tier=count(perk.rarity)}
                    end
                end
                for _, trait in ipairs(item.traits or {}) do
                    if type(trait.id) == "string" then
                        g.editor.blessings[#g.editor.blessings+1] = {id=trait.id, tier=count(trait.rarity)}
                    end
                end
            end
            for _, perk in ipairs(item.perks or {}) do
                local detail = gear_affix(perk)
                if detail then
                    g.perk_details[#g.perk_details+1] = detail
                    local label = detail.description or detail.name
                    if label then g.perks[#g.perks+1] = label end
                end
            end
            for _, trait in ipairs(item.traits or {}) do
                local detail = gear_affix(trait)
                local label = detail and (detail.name or detail.description)
                if label then
                    if detail.tier > 0 then label = label .. " · " .. detail.tier end
                    g.blessings[#g.blessings+1] = label
                    if type(detail.icon) == "string" then g.blessing_icons[label] = detail.icon end
                end
            end
            local template = weapon and WeaponTemplate.weapon_template_from_item(item)
            for _, stat in ipairs(item.base_stats or {}) do
                local n = stat.name or stat.stat_type
                if type(n) == "string" and type(stat.value) == "number" then
                    local definition = template and template.base_stats and template.base_stats[n]
                    local label = definition and gear_text(definition.display_name)
                    g.stats[label or n] = count(stat.value*100)
                    if g.modifier_values then g.modifier_values[n] = g.stats[label or n] end
                end
            end
            gear[#gear+1] = g
        end
    end
    local definitions = (type(p.archetype)=="table" and p.archetype.talents) or TalentDefinitions[archetype] or {}
    for k,v in pairs(p.talents or {}) do
        local talent = type(k) == "number" and v or k
        if type(talent) == "string" and v ~= 0 and v ~= false then
            local t = definitions[talent]
            talents[#talents+1] = loc(t and (t.display_name or t.name), loose_name(talent))
        end
    end
    table.sort(talents)
    local trees = {}
    if type(p.archetype) == "table" then
        local main = read_talent_tree(p.archetype.talent_layout_file_path, p, definitions, concise)
        local specialty = read_talent_tree(p.archetype.specialization_talent_layout_file_path, p, definitions, concise)
        if main then trees[#trees+1] = main end
        if specialty then trees[#trees+1] = specialty end
    end
    if #gear > 0 or #talents > 0 or #trees > 0 then
        return {gear=gear,talents=talents,talent_trees=trees,lang=call(Managers.localization,"language")}
    end
end
local function character(profile, p, concise)
    profile = profile or {}
    local archetype = profile.archetype
    if type(archetype) == "table" then archetype = archetype.name end
    archetype = archetype or call(p,"archetype_name") or "unknown"
    local ok, b = pcall(build,profile,archetype,concise)
    local id = profile.character_id or call(p,"character_id")
    return {
        character=id,
        name=profile.name or call(p,"name") or "Rejeton inconnu",
        role=archetype, level=count(profile.current_level), true_level=progression.level(id), build=ok and b or nil,
    }
end
local function player_key(id, ch)
    return id .. "/" .. tostring(ch or "")
end
local function track(r, p, meta)
    if not p or not call(p,"is_human_controlled") then return nil end
    local id = account(p)
    if not id then return nil end
    local profile = call(p,"profile")
    local ch_id = (profile and profile.character_id) or call(p,"character_id")
    local key = player_key(id,ch_id)
    local entry = r.players[key]
    if not entry then
        if #r.order >= 24 then return nil end
        local c = character(profile,p)
        entry = {account=id, character=c.character, name=c.name, role=c.role, level=c.level, build=c.build,
            damage=0, taken=0, hits=0, critical=0, weakspot=0, friendly=0, boss=0,
            kills={}, enemy_stats={}, events={},downs=0,deaths=0,revives=0,rescues=0,
            seconds=0, active=true, encounter=clock, profile=profile}
        r.players[key] = entry
        r.order[#r.order+1] = entry
    elseif meta and (entry.profile ~= profile or not entry.build) and profile then
        local c = character(profile,p)
        entry.name, entry.role, entry.level, entry.build, entry.profile = c.name,c.role,c.level,c.build,profile
    end
    if meta and not entry.active then entry.encounter = clock end
    entry.active = true
    return entry
end
local function sample_players(r)
    local present, by_unit = {}, {}
    local service = progression_service()
    -- Prioritize the local player; records are capped during very long sessions with many replacements.
    local me = track(r,own_player(),true)
    if me then present[me] = true end
    for _, p in pairs(Managers.player:players()) do
        local entry = track(r,p,true)
        if entry then
            present[entry] = true
            progression.observe(service,entry.character,entry.level,clock)
            entry.vitals, entry.health, entry.toughness = combat.vitals(p,Managers.state and Managers.state.game_mode,
                call(Managers.time,"time","gameplay"))
            combat.state(r,entry,entry.vitals and entry.vitals.state,clock)
            if p.player_unit then by_unit[p.player_unit]=entry end
            if portraits and Managers.ui then
                portraits.offer(entry.profile,entry.account,r.account,clock,true)
            end
        end
    end
    for _, p in ipairs(r.order) do
        if p.active and not present[p] then
            p.seconds = p.seconds + math.max(0,clock-p.encounter)
            p.active = false
            p.disabled, p.coherence_tick, p.neighbours, p.inventory_unit, p.inventory, p.ammo = nil,nil,nil,nil,nil,nil
        end
    end
    telemetry.sample(r,by_unit,clock,combat)
end
local function serialized(r)
    local result = {}
    for i,p in ipairs(r.order) do
        local enemies={}
        for _, enemy in pairs(p.enemy_stats) do
            enemies[#enemies+1]={breed=enemy.breed,name=enemy.name,damage=count(enemy.damage),kills=enemy.kills}
        end
        result[i] = {account=p.account, character=p.character, name=p.name, role=p.role, level=p.level,
            true_level=progression.level(p.character),
            build=p.build, active=p.active, seconds=count(p.seconds + (p.active and math.max(0,clock-p.encounter) or 0)),
            damage=count(p.damage), taken=count(p.taken), hits=p.hits, critical=p.critical, weakspot=p.weakspot,
            friendly=count(p.friendly), boss=count(p.boss), kills=table.clone(p.kills),
            enemy_stats=enemies,events=p.events,downs=p.downs,deaths=p.deaths,revives=p.revives,rescues=p.rescues,
            melee=count(p.melee), ranged=count(p.ranged), health=p.health, toughness=p.toughness, vitals=p.vitals,
            telemetry=telemetry.player(p)}
        for _, name in ipairs(telemetry.events) do result[i][name]=p[name] or 0 end
    end
    return result
end
local function next_seq()
    seq = math.max(seq+1,time()*1000)
    -- The engine converts large numeric fields to float32. Keep the sequence exact over HTTPS.
    return string.format("%.0f",seq)
end
local function publish(r, state, persisted)
    local now = time()
    if not r or #r.order==0 then return end
    local observed = count((r.suspend_at or clock)-r.clock_start)
    if r == run then
        r.region = r.region or call(Managers.connection,"region")
        local gameplay = call(Managers.time,"time","gameplay")
        if type(gameplay) == "number" and gameplay >= 0 and gameplay < 86400 then
            r.gameplay = math.max(r.gameplay or 0,gameplay)
        end
    end
    local incidents, kill_feed = telemetry.snapshot(r)
    return transport.enqueue({version=1, kind="match", id=r.id, seq=next_seq(), account=r.account,
        status=state, map=r.map, map_id=r.map_id, region=r.region, mode=r.mode, rank=r.rank,
        modifiers=r.modifiers, difficulty=r.difficulty,
        started=r.started, captured=now, duration=math.max(observed,count(r.gameplay)), partial=r.partial,
        effective_damage=true, players=serialized(r),
        progress=state=="win" and 100 or combat.progress(Managers.state,own_player(),r),
        objective=state=="live" and combat.objective(Managers.state,translated) or nil,
        encounters=combat.snapshot(r,clock), dashboard_switch=dashboard_switch,
        incidents=incidents,kill_feed=state=="live" and kill_feed or nil},persisted)
end
local function mission_metadata(map_id, gm, data, h, challenge)
    local modifiers, mod_seen = {}, {}
    local function add(modifier)
        if mod_seen[modifier.id] then return end
        mod_seen[modifier.id] = true
        modifiers[#modifiers+1] = modifier
    end
    local function condition(id)
        if type(id) == "string" and id ~= "" and id ~= "default" then add(circumstance(id)) end
    end
    if data.circumstance_name then condition(data.circumstance_name) end
    for _,id in ipairs(h and h.circumstances or {}) do condition(id) end
    for _,m in ipairs(h and h.modifiers or {}) do
        if m.name and m.name ~= "" then
            local n = m.name:gsub("^mutator_havoc_",""):gsub("^havoc_","")
            local title = translated("loc_havoc_modifier_" .. n)
            if title then add({id=m.name,name=title}) end
        end
    end
    local mode = h and "havoc" or (gm == "expedition" and "expedition") or
        (gm == "survival" and "survival") or "standard"
    local name = MissionTemplates[map_id]
    return {map_id=map_id,map=loc(name and name.mission_name,loose_name(map_id)),mode=mode,
        rank=h and h.havoc_rank or 0,difficulty=count(data.challenge or challenge),modifiers=modifiers,
        region=call(Managers.connection,"region")}
end
local function mission_details()
    local game = Managers.state and Managers.state.game_mode
    local gm = call(game,"game_mode_name")
    if not gm or matches_excluded[gm] then return end
    local data = call(Managers.mechanism,"mechanism_data") or {}
    local map_id = gameplay_mission or data.mission_name
    local template = map_id and MissionTemplates[map_id]
    if not map_id or (template and matches_excluded[template.game_mode_name]) then return end
    local difficulty = Managers.state.difficulty
    return gm, mission_metadata(map_id,gm,data,call(difficulty,"get_parsed_havoc_data"),call(difficulty,"get_challenge"))
end
local function open_run()
    local me = own_player()
    local id = account(me)
    if not id then return end
    local gm, meta = mission_details()
    if not gm then return end
    local session = call(Managers.connection,"session_id")
    local local_id = id .. "/" .. tostring(time()) .. "/" .. tostring(next_seq())
    local stable = type(session) == "string" and session ~= "" and session ~= "local"
    local mission_id = (stable and session or local_id) .. "/" .. gm
    if suspended and suspended.id == mission_id then
        run, suspended = suspended,nil
        run.partial = true
        run.clock_start = run.clock_start + math.max(0,clock-run.suspend_at)
        run.suspend_at = nil
    else
        local game_time = call(Managers.time,"time","gameplay")
        run = meta
        run.id, run.account, run.clock_start = mission_id,id,clock
        run.started, run.partial, run.event_offset = time()-count(game_time),(game_time or 0) > 90,count(game_time)
        run.players, run.order = {},{}
        run.dead, run.health = setmetatable({},{__mode="k"}),setmetatable({},{__mode="k"})
        run.encounters = combat.new()
        telemetry.init(run)
    end
    sample_players(run)
end
local function finish(outcome)
    if not run or run.finished then return end
    if outcome ~= "won" and outcome ~= "lost" then return end
    if transport.ready(clock) then
        sample_players(run)
        run.finished = publish(run,outcome == "won" and "win" or "loss",true) == true
    end
end
local function public_havoc(id, assignment)
    local listing = advertised_havoc[id]
    if listing and clock-listing.at < 120 and not (assignment and assignment.map_id)
        and (not assignment or listing.order==assignment.order or (not assignment.order and listing.rank==assignment.rank)) then
        return listing
    end
    return assignment
end

local function advertised_assignment(data)
    if type(data)~="table" then return end
    local owner, map, rank = data.havoc_order_owner,data.havoc_mission_template,tonumber(data.havoc_order_rank)
    local template = type(map)=="string" and MissionTemplates[map]
    if type(owner)~="string" or not data.havoc_order_id or not template or not rank or rank<1 or rank>40 then return end
    local modifiers = {}
    for k,v in pairs(data) do
        if type(k)=="string" and k:match("^havoc_circ_%d+$") and type(v)=="string" then
            modifiers[#modifiers+1] = circumstance((v:gsub("maelstrom_plus","havoc")))
        end
    end
    table.sort(modifiers,function(a,b) return a.id<b.id end)
    return {available=true,source="listing",at=clock,order=data.havoc_order_id,
        rank=rank,map_id=map,map=loc(template.mission_name,loose_name(map)),modifiers=modifiers,conditions_known=true},owner
end

if CLASS.GRPCManager and CLASS.GRPCManager.get_party_finder_list_advertisements_events then
    mod:hook(CLASS.GRPCManager,"get_party_finder_list_advertisements_events",function(original,...)
        local events = original(...)
        for _, event in ipairs(events or {}) do
            for _, entry in ipairs(event.entries or {}) do
                local assignment, owner = advertised_assignment(entry.config)
                if assignment then advertised_havoc[owner] = assignment end
            end
        end
        return events
    end)
end

local function observe_havoc(id)
    if not id:match("^[%w_%-]+$") or #id > 96 then return end
    local backend = Managers.backend
    if not backend or not call(backend,"authenticated") or not backend.title_request then return public_havoc(id) end
    local entry = other_havoc[id]
    if entry and clock < entry.refresh then return public_havoc(id,entry.assignment) end
    local request = call(backend,"title_request","/data/"..id.."/havoc/summary",{method="GET"})
    if not request then return public_havoc(id) end
    entry = {refresh=clock+45, assignment=entry and entry.assignment}
    other_havoc[id] = entry
    request:next(function(result)
        local body = result and result.status == 200 and result.body
        local order = body and (body.currentOrder or body.current_order)
        local rank = order and tonumber(order.rank)
        if not rank or rank < 1 or rank > 40 then entry.assignment = nil; return end
        local blueprint = order.blueprint
        local map = blueprint and (blueprint.map or (blueprint.template and blueprint.template.id))
        if type(map)=="table" then map=map.id end
        local template = type(map)=="string" and MissionTemplates[map]
        local mods, flags = {}, blueprint and blueprint.flags
        if type(flags)=="table" then
            for key, value in pairs(flags) do
                local flag = type(key)=="string" and key or type(value)=="string" and value
                local modifier = flag and flag:match("^havoc%-circ%-(.+)$")
                if modifier then mods[#mods+1] = circumstance((modifier:gsub("maelstrom_plus","havoc"))) end
            end
            table.sort(mods,function(a,b) return a.id<b.id end)
        end
        entry.assignment = {available=true,rank=rank,source="summary",order=order.id,map_id=template and map or nil,
            map=template and loc(template.mission_name,loose_name(map)) or nil,
            modifiers=mods,conditions_known=type(flags)=="table"}
        next_sample=0
    end):catch(function()
        entry.refresh=clock+60
        entry.assignment=nil
    end)
    return public_havoc(id,entry.assignment)
end

local function recruitment_snapshot(members, service,local_account)
    local active = recruitment.current()
    if not active then return end
    if candidate_scope~=active.scope then candidate_scope,candidate_sent,candidate_revision=active.scope,{},0 end
    local existing = {}
    for _, member in ipairs(members) do existing[member.account] = true end
    local ids = {}
    for id in pairs(active.requests or {}) do
        if type(id)=="string" and not existing[id] then ids[#ids+1] = id end
    end
    table.sort(ids)
    local applicants = {}
    for i=1,math.min(64,#ids) do
        local id = ids[i]
        local request = active.requests[id]
        local presence = request and request.presence
        local profile = call(presence,"character_profile")
        local cached_profile = profile and applicant_profiles[profile]
        if not cached_profile then
            cached_profile = character(profile,nil,true)
            if profile then applicant_profiles[profile] = cached_profile end
        end
        local c = table.shallow_copy(cached_profile)
        c.account, c.pending_profile, c.request = id,not profile,recruitment.reference(id)
        c.review_revision = 0
        c.best_havoc=tonumber((call(presence,"havoc_rank_all_time_high")))
        progression.observe(service,c.character,c.level,clock)
        c.true_level = progression.level(c.character)
        if profile then
            if portraits then portraits.offer(profile,id,local_account,clock) end
            local ref=c.request or id
            local signature=cjson.encode({character=c.character,name=c.name,role=c.role,level=c.level,build=c.build,true_level=c.true_level,best_havoc=c.best_havoc})
            local remembered = candidate_sent[ref]
            if not remembered or remembered.signature ~= signature then
                candidate_revision = candidate_revision + 1
                remembered = {signature=signature, revision=candidate_revision}
                candidate_sent[ref] = remembered
                transport.enqueue({version=1,kind="recruitment_candidate",account=local_account,captured=time(),profile=c},true)
            end
            c.review_revision = remembered.revision
        end
        local cached = other_havoc[id]
        if profile and clock>=next_candidate_havoc and (not cached or clock>=cached.refresh) then
            next_candidate_havoc = clock+1
            c.havoc_observed = observe_havoc(id)
        else
            c.havoc_observed = public_havoc(id,cached and cached.assignment)
        end
        applicants[#applicants+1] = c
    end
    local function refresh_candidate(c)
        local request=active.requests and active.requests[c.account]
        local presence=request and request.presence
        local profile=call(presence,"character_profile")
        local fresh=character(profile,nil,true)
        if profile then applicant_profiles[profile]=fresh end
        local rank = tonumber((call(presence,"havoc_rank_all_time_high")))
        if c.character ~= fresh.character or c.best_havoc ~= rank then
            -- The server cleared the request for the previous character and rank.
            c.review_revision = nil
        end
        c.character = fresh.character
        c.name,c.role,c.level,c.build=fresh.name,fresh.role,fresh.level,fresh.build
        c.pending_profile,c.best_havoc=not profile,rank
    end
    local ok,automation=pcall(auto_recruit.update,active,members,applicants,local_account,Managers.party_immaterium,clock,refresh_candidate)
    if not ok then automation=auto_recruit.failed() end
    return {party=active.party,host=active.host,scope=active.scope,remote_accept=true,remote_decline=true,auto_supported=true,auto_review_supported=true,automation=automation,applicants=applicants,total=#ids,
        order=advertised_assignment(active.advertisement.config)}
end

local function party_snapshot(lobby, deploying, account_id)
    local party = Managers.party_immaterium
    local me = own_player() or call(party,"get_myself")
    local id = account(me) or (deploying and account_id)
    local members = call(party,"all_members")
    if not id or (not lobby and not deploying and not members) then return end
    local by_id = {}
    for _, p in pairs(call(Managers.player,"players") or {}) do
        local a = account(p)
        if a then by_id[a] = p end
    end
    local entries = {}
    local service = progression_service()
    local function push(p, a)
        local profile = call(p,"profile")
        if a==id then party_finder.profile(profile,id) end
        local c = character(profile,p)
        progression.observe(service,c.character,c.level,clock)
        c.true_level = progression.level(c.character)
        if portraits then portraits.offer(profile,a,id,clock) end
        c.account, c.active, c.kills = a,true,{}
        if a~=id and not deploying then c.havoc_observed=observe_havoc(a) end
        entries[#entries+1] = c
    end
    if me then
        push(me,id)
    elseif last_party and last_party.account==id then
        entries[#entries+1] = last_party.players[1]
    else
        return
    end
    if lobby or (deploying and next(by_id)) then
        -- LobbyView is fed from the mission server, including matchmade players.
        local other_players = {}
        for a, player in pairs(by_id) do
            if a ~= id and call(player,"is_human_controlled") then other_players[#other_players+1] = a end
        end
        table.sort(other_players)
        for _, a in ipairs(other_players) do push(by_id[a],a) end
    else
        for _,member in ipairs(members or {}) do
            local a = account(member)
            if a and a ~= id then push(by_id[a] or member,a) end
        end
    end
    if deploying and #entries==1 and not members and last_party and last_party.account==id then
        entries = last_party.players
    end
    last_party = {account=id,players=entries}
    local at = time()
    local info = lobby and lobby._mission_data
    local mission = info and MissionTemplates[info.mission_name]
    transport.enqueue({version=1, kind="match", id="lobby/"..id, seq=next_seq(),
        account=id, status="squad", phase=deploying and "deployment" or lobby and "mission_lobby" or nil,
        map=deploying and (deploying.map or "Déploiement en Valkyrie") or
            (mission and loc(mission.mission_name,loose_name(info.mission_name)) or (lobby and "Salon de mission" or "Mourningstar")),
        map_id=deploying and deploying.map_id,region=deploying and deploying.region,
        mode=deploying and (deploying.mode or "standard") or "standard",
        rank=deploying and deploying.rank,modifiers=deploying and deploying.modifiers,
        captured=at, started=at, duration=0, players=entries,
        recruitment=not deploying and recruitment_snapshot(entries,service,id) or nil,
        party_finder=not deploying and not lobby and party_finder.snapshot(party,id,clock,true,translated,function() next_sample=0 end) or nil})
end

if CLASS.HuskHealthExtension and CLASS.HuskHealthExtension.init then
    mod:hook_safe(CLASS.HuskHealthExtension,"init",function(extension, _, unit)
        if not run or not unit then return end
        local health = call(extension,"current_health")
        run.dead[unit] = nil
        run.health[unit] = type(health) == "number" and health > 0 and health or nil
    end)
end

local function enemy_damage(report, target, damage, lethal, scripted_death)
    local remaining = run.health[target]
    if not lethal and not scripted_death and remaining ~= nil and remaining > 0 then
        run.health[target] = math.max(0,remaining-damage)
        return math.min(damage,remaining),true
    end
    local extension = ScriptUnit.has_extension(target,"health_system")
    local current = call(extension,"current_health")
    if lethal then run.health[target] = nil end
    if report and report._is_server and (lethal or scripted_death) then
        local taken, maximum = call(extension,"damage_taken"), call(extension,"max_health")
        if type(taken) == "number" and type(maximum) == "number" then
            return math.max(0,damage-math.max(0,taken-maximum)),true
        end
    end
    if not lethal and not scripted_death then
        -- An already-spawned replica can still show the health before this hit.
        if type(current) == "number" and current > 0 then run.health[target] = math.max(0,current-damage) end
        return damage,true
    end
    -- The remote attack report carries raw damage, while replicated health is clamped at zero.
    if type(current) == "number" and current > 0 then
        remaining = remaining and math.min(remaining,current) or current
        if not lethal then run.health[target] = math.max(0,remaining-damage) end
    end
    if remaining and remaining>0 then return math.min(damage,remaining),true end
    return 0,false
end

local function boss_fields(extension)
    return extension._unit, extension._breed
end

local function boss_started(extension, awakened)
    if not run or run.finished then return end
    local ok,unit,breed = pcall(boss_fields,extension)
    if not ok or not unit or not breed then return end
    local prior = run.encounters.units[unit]
    local notified = prior and prior.notified
    local dormant = not awakened and breed.name and breed.name:find("daemonhost",1,true)
    combat.spawn(run,unit,breed,extension,clock,
        loc(call(extension,"display_name") or (breed and breed.display_name),breed and loose_name(breed.name)),not dormant)
    if not notified then next_sample=0 end
end

-- The extension is ready before aggro or the first hit can trigger the health bar.
mod:hook_safe("BossExtension","extensions_ready",function(extension) boss_started(extension,false) end)
mod:hook_safe("BossExtension","start_boss_encounter",function(extension) boss_started(extension,true) end)

mod:hook_safe(CLASS.AttackReportManager,"add_attack_result",function(report, profile, target, attacker, _, _, weakspot, damage, result, attack_type, _, critical)
    if not run or run.finished or not target or type(damage) ~= "number" then return end
    if damage<=0 and attack_type~="push" then return end
    local spawner = Managers.state and Managers.state.player_unit_spawn
    if not spawner then return end
    local attacker_player = attacker and spawner:owner(attacker)
    local target_player = spawner:owner(target)
    local a = track(run,attacker_player,false)
    local t = track(run,target_player,false)
    if t then t.taken = t.taken + damage end
    if a and t and a ~= t then a.friendly = a.friendly + damage end
    local profile_name = profile and profile.name
    if a and t and telemetry.incident(run,a,t,profile_name,damage,result,clock) then next_sample=0 end
    if target_player or run.dead[target] then return end
    local breed = Breed.unit_breed_or_nil(target)
    if not Breed.is_minion(breed) then return end
    local lethal = result == "died"
    if a and (lethal or attack_type=="push") and breed.name and breed.name:find("^chaos_hound") then
        run.telemetry.hounds[target]={actor=a,at=clock}
    end
    if damage<=0 then return end
    local effective, known = enemy_damage(report,target,damage,lethal,breed.has_scripted_death_sequence)
    if breed.tags and (breed.tags.monster or breed.tags.captain or breed.tags.cultist_captain) then
        local extension = ScriptUnit.has_extension(target,"boss_system")
        local encounter = combat.hit(run,target,breed,extension,clock,
            loc(call(extension,"display_name") or breed.display_name,loose_name(breed.name)),a,effective,lethal)
        if encounter and lethal then next_sample=0 end
    end
    if lethal then run.dead[target] = true end
    if not a then return end
    local enemy=a.enemy_stats[breed.name]
    if not enemy then
        local label=loc(breed.display_name,loose_name(breed.name)) or "Ennemi inconnu"
        enemy={breed=breed.name,name=label,kills=0,damage=0}
        a.enemy_stats[breed.name]=enemy
    end
    enemy.damage=enemy.damage+effective
    if lethal then enemy.kills=enemy.kills+1 end
    telemetry.attack(run,a,breed,enemy,profile_name,attack_type,lethal,damage,effective,known,
        lethal and call(attacker_player,"slot"),clock)
    a.damage, a.hits = a.damage+effective,a.hits+1
    if attack_type=="melee" then a.melee=(a.melee or 0)+effective end
    if attack_type=="ranged" then a.ranged=(a.ranged or 0)+effective end
    if weakspot then a.weakspot = a.weakspot+1 end
    if critical then a.critical = a.critical+1 end
    if breed.tags and (breed.tags.monster or breed.tags.captain) then a.boss = a.boss+effective end
    if lethal then
        local name = enemy_labels[breed.name]
        if not name then
            name = loc(breed.display_name,loose_name(breed.name)) or "Ennemi inconnu"
            if breed.name then enemy_labels[breed.name] = name end
        end
        a.kills[name] = (a.kills[name] or 0)+1
    end
end)
local function life_event(extension,state)
    if not run or run.finished then return end
    local ok,unit=pcall(function() return extension._unit end)
    if not ok or not unit then return end
    local spawner=Managers.state and Managers.state.player_unit_spawn
    combat.state(run,track(run,call(spawner,"owner",unit),false),state,clock)
    next_sample=0
end
for _,class in ipairs({"PlayerUnitHealthExtension","PlayerHuskHealthExtension"}) do
    mod:hook_safe(class,"entered_knocked_down",function(extension) life_event(extension,"downed") end)
    mod:hook_safe(class,"exited_knocked_down",function(extension) life_event(extension,"active") end)
    mod:hook_safe(class,"kill",function(extension) life_event(extension,"dead") end)
end
local assisting=setmetatable({},{__mode="k"})
mod:hook_safe("PlayerInteracteeExtension","started",function(extension)
    if not run or run.finished then return end
    local ok,unit=pcall(function() return extension._unit end)
    local kind=call(extension,"interaction_type")
    if ok and (kind=="revive" or kind=="rescue" or kind=="remove_net") then
        assisting[extension]={unit=unit,kind=kind}
    end
end)
mod:hook_safe("PlayerInteracteeExtension","stopped",function(extension, result, interactor)
    local interaction=assisting[extension]
    assisting[extension]=nil
    if not interaction or result~="success" or not run or run.finished then return end
    local spawner=Managers.state and Managers.state.player_unit_spawn
    local actor=track(run,call(spawner,"owner",interactor),false)
    local target=track(run,call(spawner,"owner",interaction.unit),false)
    if interaction.kind=="remove_net" then
        telemetry.free(run,actor,target,"netted",clock,combat)
    else
        local rescue = interaction.kind=="rescue"
        combat.event(run,actor,rescue and "rescues" or "revives",clock,target and target.name)
        combat.event(run,target,rescue and "rescued_by" or "revived_by",clock,actor and actor.name)
    end
    next_sample=0
end)

if CLASS.MinionPerceptionExtension and CLASS.MinionPerceptionExtension._set_target_unit then
    mod:hook_safe(CLASS.MinionPerceptionExtension,"_set_target_unit",function(extension,target)
        if run and not run.finished and extension._unit then
            local owner=call(Managers.state and Managers.state.player_unit_spawn,"owner",target)
            telemetry.aggro_target(run,extension._unit,owner and target or nil)
        end
    end)
end

if CLASS.PlayerHuskVisualLoadoutExtension and CLASS.PlayerHuskVisualLoadoutExtension.rpc_player_unequip_item_from_slot then
    mod:hook(CLASS.PlayerHuskVisualLoadoutExtension,"rpc_player_unequip_item_from_slot",function(original,extension,channel,object,slot)
        if run and not run.finished then
            local function item_action()
                local name=NetworkLookup.player_inventory_slot_names[slot]
                local spawner=Managers.state and Managers.state.player_unit_spawn
                local function owner(unit) return track(run,call(spawner,"owner",unit),false) end
                if telemetry.item_action(run,owner(extension._unit),extension,name,clock,owner,combat) then next_sample=0 end
            end
            pcall(item_action)
        end
        return original(extension,channel,object,slot)
    end)
end

if CLASS.ActionGivePocketable and CLASS.ActionGivePocketable.fixed_update then
    mod:hook(CLASS.ActionGivePocketable,"fixed_update",function(original,action,dt,t,elapsed)
        local context
        if run and not run.finished then
            local function snapshot()
                local unit, slot=action._player_unit,action._inventory_component.wielded_slot
                local target=action._action_module_target_finder_component.target_unit_1
                if not target or (slot~="slot_pocketable" and slot~="slot_pocketable_small") then return end
                local loadout=ScriptUnit.has_extension(unit,"visual_loadout_system")
                local template=call(loadout,"weapon_template_from_slot",slot)
                if template then return {unit=unit,slot=slot,loadout=loadout,name=template.name,target=target} end
            end
            local ok,value=pcall(snapshot)
            if ok then context=value end
        end
        original(action,dt,t,elapsed)
        if context and not call(context.loadout,"weapon_template_from_slot",context.slot) then
            local spawner=Managers.state and Managers.state.player_unit_spawn
            local source=track(run,call(spawner,"owner",context.unit),false)
            local target=track(run,call(spawner,"owner",context.target),false)
            if target and target~=source and telemetry.confirmed_item(run,source,"supplies_given",context.name,clock,target,combat) then
                next_sample=0
            end
        end
    end)
end

local supply_interactions=setmetatable({},{__mode="k"})
mod:hook_safe("InteracteeExtension","started",function(extension)
    if not run or run.finished then return end
    local kind=call(extension,"interaction_type")
    if kind=="health_station" then supply_interactions[extension]={kind=kind}
    elseif kind=="pickup" or kind=="pocketable" then
        local ok,name=pcall(function() return Unit.get_data(extension._unit,"pickup_type") end)
        if ok and name and name~="ammo_cache_deployable" then supply_interactions[extension]={kind=kind,name=name} end
    end
end)
mod:hook_safe("InteracteeExtension","stopped",function(extension,result,unit)
    local info=supply_interactions[extension]
    supply_interactions[extension]=nil
    if not info or not run or run.finished or result~="success" then return end
    local p=track(run,call(Managers.state and Managers.state.player_unit_spawn,"owner",unit),false)
    if info.kind=="health_station" then combat.event(run,p,"medicae",clock)
    else telemetry.confirmed_item(run,p,"supplies_picked",info.name,clock,nil,combat) end
    next_sample=0
end)

if CLASS.StatsManager and CLASS.StatsManager.record_private then
    local observed_stats = {hook_on_syringe_use=true,hook_placed_item=true,hook_picked_up_item=true,
        hook_health_station_interaccion_success=true,hook_ability_used=true,hook_damage_dealt=true,hook_buff=true}
    mod:hook_safe(CLASS.StatsManager,"record_private",function(_,name,player,value)
        if not run or run.finished or not observed_stats[name] then return end
        local function lookup(p) return track(run,p,false) end
        if telemetry.stat(run,lookup(player),name,value,clock,lookup,combat) then next_sample=0 end
    end)
end

if CLASS.PlayerManager and CLASS.PlayerManager._show_assist_notification then
    mod:hook_safe(CLASS.PlayerManager,"_show_assist_notification",function(manager,peer,kind)
        if not run or run.finished then return end
        local actor=track(run,call(manager,"player",peer,1),false)
        local victim=track(run,own_player(),false)
        if victim and kind=="saved" and victim.disabled=="pounced" then
            telemetry.free(run,actor,victim,"pounced",clock,combat)
            next_sample=0
        end
    end)
end

function mod.next_dashboard()
    if run and not run.finished then
        dashboard_switch=dashboard_switch+1
        next_sample=0
    end
end
function mod.open_live() live_social.shortcut("open_live") end
function mod.toggle_live_fullscreen() live_social.shortcut("toggle_fullscreen") end
mod:hook_safe("EventManager","trigger",function(_,event,handle,participant,message)
    if event=="chat_manager_message_recieved" then live_social.message(handle,participant,message) end
end)
mod:hook_safe(CLASS.GameModeManager,"_set_end_conditions_met",function(_, outcome)
    finish(outcome)
end)
if CLASS.MechanismManager then
    mod:hook_safe(CLASS.MechanismManager,"rpc_mechanism_event_game_mode_end",function(mechanism)
        finish(call(mechanism,"end_result"))
    end)
end
local function report_group_change()
    next_sample = 0
end
local function prepare_deployment(data)
    local map_id = data and data.mission_name
    local mission = map_id and MissionTemplates[map_id]
    if not mission or matches_excluded[mission.game_mode_name] then return nil end
    local h
    if type(data.havoc_data)=="string" and data.havoc_data~="" then
        local parsed, result = pcall(Havoc.parse_data,data.havoc_data)
        if parsed then h = result end
    end
    return mission_metadata(map_id,mission.game_mode_name,data,h)
end
mod:hook_safe("StateLoading","on_enter",function(_, _, params)
    party_finder.reset()
    local data = call(Managers.mechanism,"mechanism_data")
    deployment = prepare_deployment(data and params and data.mission_name==params.mission_name and data or params)
    next_sample = 0
end)
mod:hook_safe("MissionIntroView","on_enter",function()
    party_finder.reset()
    deployment = prepare_deployment(call(Managers.mechanism,"mechanism_data")) or deployment or {}
    next_sample = 0
end)

if CLASS.PartyImmateriumManager then
    mod:hook_safe(CLASS.PartyImmateriumManager,"_handle_party_update_event",report_group_change)
    mod:hook_safe(CLASS.PartyImmateriumManager,"_reset_party_data",report_group_change)
    if CLASS.PartyImmateriumManager.start_party_finder_advertise then
        mod:hook(CLASS.PartyImmateriumManager,"start_party_finder_advertise",function(original,party,config,...)
            local listing = table.shallow_copy(config or {})
            listing.dt_tracker_host = account(own_player() or call(party,"get_myself"))
            local promise, request = original(party,listing,...)
            local party_id, starter = call(party,"party_id"),account(own_player() or call(party,"get_myself"))
            call(call(promise,"next",function()
                recruitment.started(party_id,starter,clock)
                next_finder_check, next_sample = 0,0
            end),"catch",function() end)
            return promise, request
        end)
    end
end
if CLASS.PlayerManager then
    local function mission_player_changed()
        local gm = call(Managers.state and Managers.state.game_mode,"game_mode_name")
        if mission_lobby or (inside and gm and not matches_excluded[gm]) then
            report_group_change()
        end
    end
    mod:hook_safe(CLASS.PlayerManager,"add_human_player",mission_player_changed)
    mod:hook_safe(CLASS.PlayerManager,"_remove_human_player",mission_player_changed)
end
mod:hook_safe("LobbyView","_sync_players",function(view)
    if mission_lobby ~= view then
        mission_lobby = view
        report_group_change()
    end
end)
mod:hook_safe("LobbyView","on_exit",function(view)
    if mission_lobby == view then mission_lobby = nil end
end)
mod:hook_safe("StateGameplay","on_enter",function(_, _, params)
    gameplay_mission = params and params.mission_name
end)

function mod.on_game_state_changed(status, state)
    if status == "enter" then next_roster_check = 0 end
    if state == "StateMainMenu" then
        selecting_character = status == "enter"
        next_sample = 0
    end
    if status == "enter" and (state == "StateMainMenu" or state == "StateTitle" or state == "StateGameScore") then
        deployment = nil
    end
    if status == "enter" and state == "StateGameScore" and score_candidate
        and clock-score_candidate.suspend_at < 120 then
        local outcome = call(Managers.mechanism,"end_result")
        if outcome == "won" or outcome == "lost" then
            pending_result = {mission=score_candidate,status=outcome == "won" and "win" or "loss"}
            if suspended == score_candidate then suspended = nil end
        end
        score_candidate = nil
    end
    if state == "StateGameplay" and status == "exit" then gameplay_mission = nil end
    if state ~= "GameplayStateRun" then return end
    if status == "enter" then
        inside, next_sample = true,0
    elseif status == "exit" then
        inside, next_sample = false,0
        if run and not run.finished then
            finish(call(Managers.state and Managers.state.game_mode,"end_conditions_met_outcome"))
        end
        if run then
            run.suspend_at = clock
            for _,p in ipairs(run.order) do
                if p.active then p.seconds,p.active = p.seconds+math.max(0,clock-p.encounter),false end
            end
            score_candidate = run
            if not run.finished then
                if suspended then publish(suspended,"abandoned",true) end
                suspended = run
            end
        end
        run = nil
    end
end
local function character_presets(profile, gear, current)
    local saved=call(Managers.save,"character_data",profile.character_id)
    if type(saved)~="table" or type(saved.profile_presets)~="table" then return nil,false end
    local rows,all_complete={},true
    for index,preset in ipairs(saved.profile_presets) do
        if index>20 then break end
        if type(preset.id)=="string" and type(preset.loadout)=="table" then
            local copy={}
            for k,v in pairs(profile) do copy[k]=v end
            copy.loadout,copy.talents,copy.selected_nodes={},{},preset.talents or {}
            local complete=true
            for _,slot in ipairs(slots) do
                local uuid=preset.loadout[slot[1]]
                if uuid then
                    local item=gear and gear[uuid]
                    if item then
                        local ok,instance=pcall(MasterItems.get_item_instance,item,uuid)
                        if ok and instance then copy.loadout[slot[1]]=instance else complete=false end
                    elseif type(uuid)=="string" and uuid:match("^content/items/") then
                        local ok,instance=pcall(MasterItems.get_item,uuid)
                        if ok and instance then copy.loadout[slot[1]]=instance else complete=false end
                    else complete=false end
                end
            end
            if current and current.character_id==profile.character_id and saved.active_profile_preset_id==preset.id then
                copy=current
            end
            local ok,snapshot=pcall(build,copy,type(profile.archetype)=="table" and profile.archetype.name or profile.archetype,true,true)
            if not complete or not ok then all_complete=false
            else
                if snapshot and copy~=current and preset.talents_version then
                    local index=0
                    for layout_version in tostring(preset.talents_version):gmatch("%d+") do
                        index=index+1
                        if snapshot.talent_trees[index] then snapshot.talent_trees[index].version=tonumber(layout_version) end
                    end
                end
                rows[#rows+1]={id=preset.id,name="Loadout "..index,build=snapshot}
            end
        else
            all_complete=false
        end
    end
    return rows,all_complete
end
local function sync_roster(id)
    local service = Managers.data_service and Managers.data_service.profiles
    if not service or not id or submit_roster or clock < next_roster_check then return end
    if not call(Managers.backend,"authenticated") then return end
    local cache_ready, items = pcall(MasterItems.get_cached)
    if not cache_ready or type(items) ~= "table" then return end
    next_roster_check = clock+20
    submit_roster = true
    service:fetch_all_profiles():next(function(result)
        submit_roster = false
        if not result or type(result.profiles) ~= "table" or not transport.ready(clock) then return end
        local characters = {}
        local current = call(own_player(),"profile")
        for _, profile in ipairs(result.profiles) do
            local c = character(profile,nil)
            if type(c.character) ~= "string" or c.character == "" then return end
            local ok,presets,complete=pcall(character_presets,profile,result.gear,current)
            if ok and presets then
                local encoded_presets=cjson.encode({presets=presets,complete=complete})
                if preset_snapshots[c.character]~=encoded_presets or clock-last_roster_upload>=600 then
                    preset_snapshots[c.character]=encoded_presets
                    transport.enqueue({version=1,kind="build_presets",account=id,captured=time(),
                        profile=c,presets=presets,presets_complete=complete},true)
                end
            end
            characters[#characters+1] = c
            if portraits then
                local latest = current and current.character_id == c.character and current or profile
                portraits.offer(latest,id,id,clock)
            end
        end
        table.sort(characters,function(a,b) return a.character < b.character end)
        local encoded = cjson.encode(characters)
        if encoded ~= roster_snapshot or clock-last_roster_upload >= 600 then
            roster_snapshot, last_roster_upload = encoded,clock
            transport.enqueue({version=1,kind="roster",automatic=true,account=id,
                captured=time(),characters=characters},true)
        end
    end):catch(function()
        submit_roster = false
    end)
end

local function refresh_after_character_change()
    next_roster_check = math.min(next_roster_check,clock+3)
end
for _,method in ipairs({"add_profile_preset","remove_profile_preset","save_talent_nodes_for_profile_preset","save_talent_node_for_profile_preset","save_item_id_for_profile_preset","save_active_profile_preset_id","clear_talents_for_profile_preset"}) do
    if type(ProfileUtils[method])=="function" then mod:hook_safe(ProfileUtils,method,refresh_after_character_change) end
end

local function sync_talent_catalog(id)
    if not id or clock < next_catalog then return end
    next_catalog = clock+2
    if not prepared_catalog then
        local ok, archetypes = pcall(require,"scripts/settings/archetype/archetypes")
        if not ok then next_catalog=clock+30; return end
        for _, archetype in pairs(archetypes) do
            if type(archetype)=="table" and type(archetype.talents)=="table" then
                for _, key in ipairs({"talent_layout_file_path","specialization_talent_layout_file_path"}) do
                    local path=archetype[key]
                    if type(path)=="string" then catalog_queue[#catalog_queue+1]={path=path,talents=archetype.talents} end
                end
            end
        end
        prepared_catalog=true
    end
    if #catalog_queue==0 or not Color then return end
    local item=table.remove(catalog_queue,1)
    local ok, layout=pcall(require,item.path)
    local parser_ok, parser=pcall(require,"scripts/ui/views/talent_builder_view/utilities/talent_layout_parser")
    if not ok or not parser_ok then return end
    local descriptions={}
    local color=Color.ui_terminal(255,true)
    for _, node in ipairs(layout.nodes or {}) do
        local definition=item.talents[node.talent]
        if definition then
            local success, label, description=pcall(function()
                return parser.talent_title(definition,0,color),parser.talent_description(definition,0,color)
            end)
            if success and type(label)=="string" and type(description)=="string" then
                descriptions[node.widget_name]={name=label:gsub("{#[^}]+}",""),description=description:gsub("{#[^}]+}","")}
            end
        end
    end
    if next(descriptions) then
        transport.enqueue({version=1,kind="talent_catalog",account=id,tree=layout.name,
            layout_version=layout.version,descriptions=descriptions,captured=time(),
            lang=call(Managers.localization,"language")},true)
    end
end

local function havoc_assignment(orders)
    if orders == nil then return {available=false} end
    if type(orders) ~= "table" then return end
    if next(orders) == nil then return {available=false} end
    local best
    for _, order in ipairs(orders) do
        local rank = order.data and order.data.rank
        if type(rank) == "number" and rank >= 1 and (not best or rank > best.data.rank) then
            best = order
        end
    end
    local blueprint = best and best.blueprint
    local map = blueprint and blueprint.template and blueprint.template.id
    if type(map) ~= "string" or type(blueprint.flags) ~= "table" then return end
    local template = MissionTemplates[map]
    local modifiers = {}
    for flag in pairs(blueprint.flags) do
        local key = type(flag) == "string" and flag:match("^havoc%-circ%-(.+)$")
        if key then
            key = key:gsub("maelstrom_plus","havoc")
            modifiers[#modifiers+1] = circumstance(key)
        end
    end
    table.sort(modifiers,function(a,b) return a.id < b.id end)
    return {available=true,rank=best.data.rank,map_id=map,order=best.id,
        map=loc(template and template.mission_name,loose_name(map)),modifiers=modifiers}
end

local function sync_havoc(id, lobby)
    if not lobby then
        was_in_havoc_lobby = false
        havoc_request = nil
        return
    end
    if not was_in_havoc_lobby then
        was_in_havoc_lobby, next_havoc_check, havoc_snapshot = true, clock, nil
    end
    local orders = Managers.backend and Managers.backend.interfaces and Managers.backend.interfaces.orders
    if not id or not orders or havoc_request or clock < next_havoc_check then return end
    if not call(Managers.backend,"authenticated") then return end
    next_havoc_check = clock+20
    local request = call(orders,"orders_by_order_type","havoc")
    if not request then return end
    havoc_request = request
    request:next(function(result)
        if havoc_request ~= request then return end
        havoc_request = nil
        party_finder.orders(result,id)
        local assignment = havoc_assignment(result)
        if not assignment or not transport.ready(clock) then return end
        local encoded = cjson.encode(assignment)
        if encoded ~= havoc_snapshot or clock-last_havoc_upload >= 60 then
            local sent = transport.enqueue({version=1,kind="havoc_assignment",account=id,
                captured=time(),assignment=assignment})
            if sent then havoc_snapshot, last_havoc_upload = encoded,clock end
        end
    end):catch(function()
        if havoc_request == request then havoc_request = nil end
    end)
end

if CLASS.HavocService and CLASS.HavocService._backend_havoc_mark_change then
    mod:hook_safe(CLASS.HavocService,"_backend_havoc_mark_change",function()
        next_havoc_check = math.min(next_havoc_check,clock+1)
    end)
end
for _, method in ipairs({"create_profile","delete_profile","transform_character","equip_items_in_slots","equip_master_items_in_slots","unequip_slots"}) do
    if CLASS.ProfilesService and CLASS.ProfilesService[method] then
        mod:hook_safe(CLASS.ProfilesService,method,refresh_after_character_change)
    end
end
local function refresh_own_portrait(profile)
    local own = own_player()
    local id = account(own)
    local active = call(own,"profile")
    if portraits and id and profile and profile.character_id == (active and active.character_id or call(own,"character_id"))
        and transport.ready(clock) then
        refresh_after_character_change()
        portraits.offer(profile,id,id,clock)
    end
end
if CLASS.UIManager then
    if CLASS.UIManager.event_player_profile_character_appearance_update then
        mod:hook_safe(CLASS.UIManager,"event_player_profile_character_appearance_update",function(_,profile)
            refresh_own_portrait(profile)
        end)
    end
    if CLASS.UIManager.event_player_profile_updated then
        mod:hook_safe(CLASS.UIManager,"event_player_profile_updated",function(_,_,_,profile)
            refresh_own_portrait(profile)
        end)
    end
end

function mod.update(dt)
    clock = clock + dt
    transport.check_release(clock,version)
    local id = account(own_player())
    if not id and call(Managers.backend,"authenticated") then id = call(Managers.backend,"account_id") end
    if not transport.ready(clock) then return end
    progression.load_curve(progression_service,clock)
    if pending_result and publish(pending_result.mission,pending_result.status,true) then
        pending_result = nil
    end
    local game = Managers.state and Managers.state.game_mode
    local gm = call(game,"game_mode_name")
    local in_character_menu = selecting_character or (not inside and call(Managers.ui,"view_active","main_menu_background_view"))
    local in_mission = not in_character_menu and inside and gm and not matches_excluded[gm]
    local in_hub = not in_character_menu and gm=="hub" and not deployment and not mission_lobby
    if clock>=next_control_check then
        next_control_check=clock+.25
        party_finder.tick(Managers.party_immaterium,id,clock,in_hub,function() next_sample=0 end)
        live_social.tick(Managers.party_immaterium,id,in_hub)
    end
    if in_mission then deployment = nil end
    if not in_mission and not deployment and clock>=next_finder_check then
        next_finder_check = clock+.25
        if recruitment.update(Managers.party_immaterium,clock) then next_sample = 0 end
    end
    sync_havoc(id,not in_character_menu and not deployment and (gm=="hub" or (mission_lobby and (not inside or not gm))))
    if not deployment and (gm=="hub" or (not gm and not inside)) then sync_roster(id) end
    if in_hub then sync_talent_catalog(id) end
    if portraits and Managers.ui then
        if deployment then portraits.pause()
        else portraits.tick(clock,in_hub,transport) end
    end
    if suspended and clock-suspended.suspend_at > 35 then
        suspended.partial = true
        publish(suspended,"abandoned",true)
        suspended = nil
    end
    if clock >= next_sample then
        next_sample = clock+(in_character_menu and 4 or (in_mission or recruitment.current() or gm=="hub") and 1.5 or (mission_lobby or deployment) and 2 or 4)
        if in_character_menu then
            if id then
                local at = time()
                transport.enqueue({version=1,kind="match",id="lobby/"..id,seq=next_seq(),account=id,
                    status="squad",phase="character_selection",captured=at,started=at,duration=0,players={}})
            end
        elseif deployment and not in_mission then
            party_snapshot(nil,deployment,id)
        elseif mission_lobby and not in_mission then
            party_snapshot(mission_lobby)
        elseif in_mission then
            if not run then open_run() end
            if run and not run.finished then
                sample_players(run)
                finish(call(game,"end_conditions_met_outcome"))
                if not run.finished then publish(run,"live") end
            elseif not run and mission_lobby then
                party_snapshot(mission_lobby)
            end
        elseif gm == "hub" or gameplay_mission == "hub_ship" or (not gm and not inside) then
            party_snapshot()
        end
    end
    transport.tick(clock,id,in_mission,deployment)
end

transport.command_results = function()
    local values=recruitment.results()
    local id=account(own_player() or call(Managers.party_immaterium,"get_myself"))
    for _,value in ipairs(party_finder.results(id)) do values[#values+1]=value end
    return values
end
transport.live_events=live_social.payload
transport.build_sync=game_build_sync.payload
transport.receive_build_sync=game_build_sync.receive
transport.receive_live_events=function(value)
    local gm=call(Managers.state and Managers.state.game_mode,"game_mode_name")
    live_social.receive(value,Managers.party_immaterium,account(own_player() or call(Managers.party_immaterium,"get_myself")),
        gm=="hub" and not deployment and not mission_lobby)
end
mod:hook_safe("PartyImmateriumManager","party_finder_respond_to_join_request",function(_,_,account_id)
    recruitment.mark_responded(account_id)
end)
transport.automation_results = function()
    local id=account(own_player() or call(Managers.party_immaterium,"get_myself"))
    return id and auto_recruit.results(id) or {}
end
transport.receive_commands = function(commands, acknowledged,auto_plan,auto_acks)
    local gm=call(Managers.state and Managers.state.game_mode,"game_mode_name")
    local changed
    if deployment or (inside and gm and not matches_excluded[gm]) then
        recruitment.reset();auto_recruit.reset();auto_recruit.receive(nil,auto_acks)
    else changed=auto_recruit.receive(auto_plan,auto_acks) end
    local invitations,listing_commands={},{}
    for _,command in ipairs(commands or {}) do
        local target=(command.action=="start" or command.action=="stop") and listing_commands or invitations
        target[#target+1]=command
    end
    party_finder.receive(listing_commands,acknowledged,Managers.party_immaterium,
        account(own_player() or call(Managers.party_immaterium,"get_myself")),clock,
        gm=="hub" and not deployment and not mission_lobby,function() next_finder_check,next_sample=0,0 end)
    recruitment.receive(invitations,acknowledged,Managers.party_immaterium,clock)
    if changed or #commands>0 or #acknowledged>0 then next_sample = 0 end
end
function mod.on_disabled()
    run, suspended, inside = nil,nil,false
    selecting_character = false
    mission_lobby, gameplay_mission, deployment, last_party = nil,nil,nil,nil
    score_candidate, pending_result = nil,nil
    other_havoc, advertised_havoc = {}, {}
    havoc_request, was_in_havoc_lobby = nil,false
    recruitment.reset()
    party_finder.reset()
    auto_recruit.reset()
    live_social.reset()
    game_build_sync.reset()
    if portraits then portraits.stop() end
end

mod:command("dt_status","Vérifie le fichier de liaison et les transmissions du tracker.",function()
    mod:echo("Darktide Tracker v" .. version)
    mod:echo(transport.status(clock))
    local issue = portraits and portraits.status()
    if issue then mod:echo("Darktide Tracker · Portraits : " .. issue) end
end)
