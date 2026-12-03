return function(call, recruitment)
    local finder = {}
    local seed=tostring(Mods.lua.os.time()).."-"..tostring({}):gsub("%W","")
    local serial, signature, scope, catalog, pending_tags, retry = 0,nil,nil,nil,nil,0
    local orders, orders_account, performed, outcomes, owners, pending = nil,nil,{},{},{},nil
    local last_context
    local local_profile, profile_account
    function finder.live_context() return last_context end
    function finder.live_order(account) return account==orders_account and orders and orders[1] end

    function finder.profile(profile, account)
        -- Reuse the profile already read by the normal squad capture. Never look up an engine player here.
        if type(profile)=="table" and type(profile.current_level)=="number" and profile.character_id then
            local_profile={character_id=profile.character_id,current_level=profile.current_level}
            profile_account=account
        end
    end

    local function context(party, account, hub)
        hub=hub and call(Managers.state and Managers.state.game_mode,"game_mode_name")=="hub"
        -- No player/party lookup during engine startup, title screens or teardown.
        if not hub or type(account)~="string" or account=="" then
            signature,scope=nil,nil
            last_context={account=account,hub=false,active=false,count=0,level=0}
            return last_context
        end
        local id=call(party,"party_id")
        local myself=call(party,"get_myself")
        -- Keep the working 0.4.11 path: the party already owns its member profiles.
        local profile=profile_account==account and local_profile or call(myself,"profile") or {}
        if not profile.current_level and profile_account==account and local_profile then profile=local_profile end
        local active=call(party,"is_party_advertisement_active")==true
        local listing=recruitment.current()
        local members=call(party,"all_members") or {}
        local count,level=0,math.huge
        for _,member in pairs(members) do
            count=count+1
            local p=call(member,"profile") or {}
            if (member==myself or call(member,"account_id")==account) and not p.current_level then p=profile end
            level=math.min(level,tonumber(p.current_level) or 1)
        end
        local mark=table.concat({account or "",id or "",profile.character_id or "",hub and "hub" or "away",
            active and (listing and listing.scope or "active") or "idle"},"/")
        if mark~=signature then
            serial=serial+1;scope=seed.."-"..serial;signature=mark
        end
        last_context={party=id,account=account,character=profile.character_id,scope=scope,active=active,
            host=listing and listing.host,hub=hub and id and id~="",count=count,level=level,listing=listing}
        return last_context
    end

    local function current_order(values)
        -- The native Group Finder advertises available_orders()[1].
        local order=type(values)=="table" and values[1]
        local data,blueprint=order and order.data,order and order.blueprint
        local rank=data and tonumber(data.rank)
        if order and order.id and rank and rank>=1 and rank<=40 and blueprint and blueprint.template
            and type(blueprint.template.id)=="string" and type(blueprint.flags)=="table" and next(blueprint.flags) then return order end
    end
    function finder.orders(values, account) orders,orders_account=values,account end

    local function load_tags(now, changed)
        if catalog or pending_tags or now<retry then return end
        retry=now+20
        local service=Managers.data_service and Managers.data_service.social
        local promise=call(service,"get_group_finder_tags")
        if not promise then return end
        pending_tags=promise
        call(call(promise,"next",function(data)
            if pending_tags~=promise then return end
            pending_tags=nil
            local values=data and data.tags and data.tags.tags
            if type(values)~="table" or #values==0 then return end
            catalog={}
            for _,tag in ipairs(values) do
                if type(tag.name)=="string" then
                    local copy={};for key,value in pairs(tag) do copy[key]=value end
                    catalog[tag.name]=copy
                end
            end
            for _,tag in pairs(catalog) do
                for _,child in ipairs(tag.unlocks or {}) do
                    if catalog[child] and catalog[child].locked then
                        local parents=catalog[child]._tracker_parents or {}
                        parents[#parents+1]=tag.name;catalog[child]._tracker_parents=parents
                    end
                end
            end
            -- Mirror GroupFinderView's exclusion expansion for child filter tags.
            for _,tag in pairs(catalog) do
                if not tag.rootTag and tag.unlocks and tag.mutuallyExclusive then
                    local excluded={};for _,name in ipairs(tag.mutuallyExclusive) do excluded[#excluded+1]=name end
                    local own={};for _,name in ipairs(tag.unlocks) do own[name]=true end
                    for _,name in ipairs(tag.mutuallyExclusive) do
                        for _,child in ipairs(catalog[name] and catalog[name].unlocks or {}) do
                            if not own[child] then excluded[#excluded+1]=child end
                        end
                    end
                    tag.mutuallyExclusive=excluded
                end
            end
            changed()
        end),"catch",function() if pending_tags==promise then pending_tags=nil end end)
    end

    local function allowed(tag, ctx, visiting)
        -- GroupFinderView uses pattern to hide technical tags in its summary, not to lock selection.
        if not tag or tag.rootTag then return false end
        if (tonumber(tag.levelRequirement) or 0)>ctx.level then return false end
        local board=Managers.data_service and Managers.data_service.mission_board
        if tag.accessRequirement and not call(board,"is_key_unlocked","group_finder",tag.accessRequirement) then return false end
        -- Eligibility follows the native tag selector. Fetch the actual order when starting,
        -- rather than blocking a valid tag on a separate background cache.
        visiting=visiting or {}
        if visiting[tag.name] then return false end
        visiting[tag.name]=true
        local parents=tag._tracker_parents
        local nonroot,reachable=false,false
        for _,name in ipairs(parents or {}) do
            local parent=catalog[name]
            if parent and not parent.rootTag then
                nonroot=true
                if allowed(parent,ctx,visiting) then reachable=true end
            end
        end
        visiting[tag.name]=nil
        return not nonroot or reachable
    end

    function finder.snapshot(party, account, now, hub, translate, changed)
        local ctx=context(party,account,hub)
        if not ctx.hub then return end
        load_tags(now,changed)
        local tags={}
        local havoc=catalog and allowed(catalog.my_havoc_order,ctx)
        if havoc then
            local tag=catalog.my_havoc_order
            tags[1]={name=tag.name,label=translate(tag.display and tag.display.text) or tag.name,
                group=tag.display and tag.display.uiGroup or "game_mode",exclusive={}}
        end
        return {party=ctx.party,scope=ctx.scope,active=ctx.active,host=ctx.host,can_start=not ctx.active and ctx.count<4 and havoc==true,
            can_stop=ctx.active and ctx.host==account,supported=true,loading=not catalog,tags=tags,selected=havoc and {"my_havoc_order"} or {},
            reason=ctx.count>=4 and "full" or not catalog and "loading" or not havoc and "havoc" or nil}
    end

    local function validate(names, ctx)
        if type(names)~="table" or #names==0 or #names>24 then return end
        local set,tags={},{}
        local function add(name) if not set[name] then set[name]=true;tags[#tags+1]=name end end
        for _,name in ipairs(names) do
            local tag=catalog and catalog[name]
            if not allowed(tag,ctx) then return end
            for _,excluded in ipairs(tag.mutuallyExclusive or {}) do
                for _,selected in ipairs(names) do if excluded==selected then return end end
            end
            add(name)
            for _,parent in ipairs(tag._tracker_parents or {}) do if catalog[parent] and catalog[parent].rootTag then add(parent) end end
        end
        if set.my_havoc_order then
            -- Match selecting Havoc, then My Havoc Order in the native menu, including a non-root Havoc tag.
            local havoc=catalog.havoc
            if havoc and not havoc.rootTag and not allowed(havoc,ctx) then return end
            add("havoc")
            for _,parent in ipairs(havoc and havoc._tracker_parents or {}) do
                if catalog[parent] and catalog[parent].rootTag then add(parent) end
            end
        end
        return tags,set
    end

    function finder.tick(party,account,now,hub,changed)
        local ctx=context(party,account,hub)
        if pending and (not ctx.hub or pending.scope~=ctx.scope or Mods.lua.os.time()>pending.expires) then
            outcomes[pending.id]={id=pending.id,status="failed",reason=ctx.hub and "timeout" or "stale"}
            pending=nil;changed()
        end
    end

    function finder.receive(commands, acknowledged, party, account, now, hub, changed)
        for _,id in ipairs(acknowledged or {}) do if owners[id]==account then outcomes[id]=nil end end
        for id,deadline in pairs(performed) do if deadline<now then performed[id],outcomes[id],owners[id]=nil,nil,nil end end
        local ctx=context(party,account,hub)
        if pending and Mods.lua.os.time()>pending.expires then
            outcomes[pending.id]={id=pending.id,status="failed",reason="timeout"};pending=nil;changed()
        end
        for _,command in ipairs(commands or {}) do
            local id,action=command.id,command.action
            if type(id)=="string" and not performed[id] then
                performed[id]=now+90
                owners[id]=account
                local expires=tonumber(command.expires)
                local valid=not pending and expires and expires>=Mods.lua.os.time() and ctx.hub
                    and command.scope==ctx.scope and (action=="start" and not ctx.active and ctx.count<4 or action=="stop" and ctx.active and ctx.host==account)
                outcomes[id]={id=id,status="failed",reason="stale"}
                if valid then
                    local operation={id=id,expires=expires,party=ctx.party,scope=ctx.scope}
                    pending=operation;outcomes[id]=nil
                    local function done(status,reason)
                        if pending~=operation then return end
                        pending=nil;outcomes[id]={id=id,status=status,reason=reason};changed()
                    end
                    local function still_valid()
                        local fresh=context(party,account,last_context and last_context.hub)
                        local gm=call(Managers.state and Managers.state.game_mode,"game_mode_name")
                        return pending==operation and operation.expires>=Mods.lua.os.time() and gm=="hub"
                            and fresh.scope==operation.scope and fresh.party==operation.party
                    end
                    local function confirm(promise)
                        if not promise then done("failed","game_error");return end
                        call(call(promise,"next",function()
                            if pending~=operation then return end
                            if action=="start" then recruitment.started(ctx.party,account,now) end
                            recruitment.update(party,now)
                            done(action=="start" and "started" or "stopped")
                        end),"catch",function() done("failed","game_error") end)
                    end
                    if action=="stop" then
                        confirm(call(party,"cancel_party_finder_advertise"))
                    else
                        local tags,set=validate(command.tags,ctx)
                        if not tags or not set.my_havoc_order then done("failed","filters")
                        else
                            local function start(order)
                                if not still_valid() then done("failed","stale");return end
                                local fresh=context(party,account,hub)
                                local verified=validate(command.tags,fresh)
                                if not verified or fresh.count>=4 then done("failed","filters");return end
                                local config={dt_tracker_host=account}
                                if set.my_havoc_order then
                                    if not order then done("failed","havoc");return end
                                    config.havoc_order_owner,config.havoc_order_id=account,order.id
                                    config.havoc_order_rank=tostring(order.data.rank)
                                    config.havoc_mission_template=order.blueprint.template.id
                                    local i=1
                                    for flag in pairs(order.blueprint.flags) do
                                        if flag:find("^havoc%-circ%-") then config["havoc_circ_"..i]=flag:sub(#"havoc-circ-"+1);i=i+1
                                        elseif flag:find("^havoc%-theme%-") then config.havoc_theme=flag:sub(#"havoc-theme-"+1)
                                        elseif flag:find("^havoc%-threshold%-") then
                                            for j=#tags,1,-1 do if tags[j]:find("^havoc_order_threshold_") then table.remove(tags,j) end end
                                            tags[#tags+1]=flag:sub(#"havoc-threshold-"+1)
                                        end
                                    end
                                end
                                local regions=Managers.data_service and Managers.data_service.region_latency
                                local function advertise(region)
                                    if not still_valid() then done("failed","stale");return end
                                    local ready=context(party,account,last_context and last_context.hub)
                                    if ready.count>=4 or not validate(command.tags,ready) then done("failed","filters");return end
                                    if type(region)~="string" or region=="" then done("failed","region");return end
                                    confirm(call(party,"start_party_finder_advertise",config,tags,region))
                                end
                                local region=call(regions,"get_prefered_mission_region")
                                if type(region)=="string" and region~="" then advertise(region)
                                else
                                    local request=call(regions,"fetch_regions_latency")
                                    if not request then done("failed","region")
                                    else call(call(request,"next",function() advertise(call(regions,"get_prefered_mission_region")) end),
                                        "catch",function() done("failed","region") end) end
                                end
                            end
                            if set.my_havoc_order then
                                local request=call(Managers.data_service and Managers.data_service.havoc,"available_orders")
                                if not request then done("failed","havoc")
                                else call(call(request,"next",function(values)
                                    finder.orders(values,account);start(current_order(values))
                                end),"catch",function() done("failed","havoc") end) end
                            else start() end
                        end
                    end
                end
            end
        end
    end
    function finder.results(account)
        local values={}
        for id,value in pairs(outcomes) do if owners[id]==account then values[#values+1]=value end end
        return values
    end
    function finder.reset()
        if pending then outcomes[pending.id]={id=pending.id,status="failed",reason="stale"} end
        signature,scope,pending=nil,nil,nil
        local_profile,profile_account=nil,nil
    end
    return finder
end
