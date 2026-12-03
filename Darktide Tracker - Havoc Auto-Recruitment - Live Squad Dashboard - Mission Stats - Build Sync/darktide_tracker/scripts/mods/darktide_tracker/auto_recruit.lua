return function(call,recruitment)
    local auto={}
    local plan={enabled=false,slots={}}
    local scope, seats, reservations, first_seen, handled, notes = nil,{},{},{},{},{}
    local outcomes,serial={},0
    local latest_now=0
    local owner_account
    local seed=tostring(Mods.lua.os.time()).."-"..tostring({}):gsub("%W","")
    local fault_revision
    local event_file="../mods/darktide_tracker/auto-recruitment-events.json"
    local io,os=Mods.lua.io,Mods.lua.os
    local function save_events()
        if not io or not cjson or not os.rename then return end
        local rows={}
        for _,row in pairs(outcomes) do if #rows<128 then rows[#rows+1]=row end end
        local ok,encoded=pcall(cjson.encode,rows)
        if not ok or #encoded>128*1024 then return end
        local file=io.open(event_file..".tmp","wb")
        if not file then return end
        local written=file:write(encoded);local closed=file:close()
        if not written or not closed then return end
        if not os.rename(event_file..".tmp",event_file) then
            os.remove(event_file..".bak");os.rename(event_file,event_file..".bak")
            if os.rename(event_file..".tmp",event_file) then os.remove(event_file..".bak")
            else os.rename(event_file..".bak",event_file) end
        end
    end
    if io and cjson then
        local file=io.open(event_file,"rb") or io.open(event_file..".bak","rb")
        if file then
            local raw=file:read(128*1024+1);file:close()
            if raw and #raw<=128*1024 then
                local ok,rows=pcall(cjson.decode,raw)
                if ok and type(rows)=="table" then
                    for i=1,math.min(#rows,128) do
                        local row=rows[i]
                        if type(row)=="table" and type(row.id)=="string" and type(row.host)=="string" and type(row.seq)=="number" then
                            if row.status=="pending" then row.status,row.reason,row.seq="failed","game_restarted",row.seq+1 end
                            outcomes[row.id]=row
                        end
                    end
                end
            end
        end
    end
    local function canonical(role)
        return role=="arbites" and "adamant" or role=="hive_scum" and "broker" or role
    end
    local function has(list,value)
        for _,v in ipairs(list or {}) do if v==value then return true end end
        return false
    end
    local function alternate_match(review, player, slots, configured)
        for _, slot in ipairs(slots) do
            for _, rule in ipairs(configured[slot]) do
                for _, alternate in ipairs(review.alternates or {}) do
                    local known = {role=alternate.role, build=alternate.build, best_havoc=player.best_havoc}
                    if auto.match(rule, known) == true then
                        return {character=alternate.character, slot=slot, profile=rule.name, revision=player.review_revision}
                    end
                end
            end
        end
    end
    function auto.match(rule,player)
        if player.pending_profile or not player.role or player.role=="unknown" then return nil,{"profile"} end
        if canonical(player.role)~=rule.role then return false,{"class"} end
        local missing,unknown={},{}
        local rank=tonumber(player.best_havoc)
        if (rule.havoc_min or 0)>0 then
            if not rank then unknown[#unknown+1]="havoc"
            elseif rank<rule.havoc_min then missing[#missing+1]="havoc" end
        end
        local build=player.build or {}
        for tree,wanted in pairs(rule.talents or {}) do
            if next(wanted.nodes or {}) then
                local captured
                for _,item in ipairs(build.talent_trees or {}) do if item.name==tree then captured=item;break end end
                if not captured or captured.version~=wanted.version then unknown[#unknown+1]="tree:"..tree
                else
                    for _,node in ipairs(wanted.nodes) do
                        if not captured.selected or not captured.selected[node] or (captured.selected[node].points or 0)<1 then
                            missing[#missing+1]="talent:"..tree..":"..node
                        end
                    end
                end
            end
        end
        for _,slot in ipairs({"melee","ranged"}) do
            local allowed=(rule.weapons or {})[slot] or {}
            if next(allowed) then
                local weapon
                for _,gear in ipairs(build.gear or {}) do if gear.slot==slot then weapon=gear.weapon;break end end
                if type(weapon)~="string" or weapon=="" then unknown[#unknown+1]="weapon:"..slot
                elseif not has(allowed,weapon) then missing[#missing+1]="weapon:"..slot end
            end
        end
        if #missing>0 then return false,missing end
        if #unknown>0 then return nil,unknown end
        return true,{}
    end
    local function counter(value)
        if type(value)=="number" and value>=0 and value<9007199254740992 then value=string.format("%.0f",value) end
        if type(value)~="string" or #value>20 or not value:match("^%d+$") then return end
        value=value:gsub("^0+","")
        return value=="" and "0" or value
    end
    local function compare(a,b)
        a,b=counter(a) or "0",counter(b) or "0"
        if #a~=#b then return #a>#b and 1 or -1 end
        return a==b and 0 or a>b and 1 or -1
    end
    function auto.receive(value,acks)
        local changed=false
        local cleared=false
        for _,ack in ipairs(acks or {}) do
            local row=type(ack)=="table" and outcomes[ack.id]
            if row and row.seq==ack.seq then outcomes[ack.id]=nil;cleared=true end
        end
        if type(value)=="table" and type(value.revision)=="string" and counter(value.generation)
            and (compare(value.generation,plan.generation)>0 or compare(value.generation,plan.generation)==0
                and value.revision==plan.revision and compare(value.delivery,plan.delivery)>=0
                and (tonumber(value.expires) or 0)>=(tonumber(plan.expires) or 0)) then
            if value.revision~=plan.revision then fault_revision=nil;changed=true end
            if value.enabled and (not plan.enabled or value.revision~=plan.revision) then
                for ref in pairs(first_seen) do first_seen[ref]=latest_now end
            end
            value.generation=counter(value.generation)
            plan=value
        end
        if cleared then save_events() end
        return changed
    end
    function auto.results(owner)
        local result={}
        for _,row in pairs(outcomes) do if not owner or row.host==owner then result[#result+1]=row end end
        table.sort(result,function(a,b) return a.captured<b.captured end)
        while #result>32 do table.remove(result) end
        return result
    end
    local function record(row,status)
        row.seq=(row.seq or 0)+1
        row.status,row.captured=status,Mods.lua.os.time()
        outcomes[row.id]=row
        save_events()
    end
    local function event(player,action,reason,slot,rule,details)
        serial=serial+1
        return {id=seed.."-"..serial,scope=scope,host=owner_account,account=player.account,character=player.character,name=player.name,role=player.role,
            best_havoc=player.best_havoc,action=action,reason=reason,slot=slot,profile=rule and rule.name,
            details=details or {},started=latest_now}
    end
    local function reset_group(value)
        scope=value
        seats,reservations,first_seen,handled,notes={},{},{},{},{}
    end
    function auto.reset() reset_group(nil);plan={enabled=false,slots={}} end
    function auto.enabled() return plan.enabled==true end
    function auto.failed()
        fault_revision=plan.revision
        return {enabled=false,state="error",revision=plan.revision,generation=plan.generation}
    end
    function auto.update(active,members,applicants,local_account,party,now,refresh_player)
        latest_now=now
        owner_account=local_account
        if not active then
            if scope then reset_group(nil) end
            return nil
        end
        if active.scope~=scope then reset_group(active.scope) end
        local present,occupied={},{}
        for _,player in ipairs(members) do present[player.account]=true end
        for account,slot in pairs(seats) do if not present[account] and not reservations[slot] then seats[account]=nil end end
        for _,player in ipairs(members) do
            local held=seats[player.account]
            for slot,reservation in pairs(reservations) do
                if reservation.account==player.account then
                    held=slot;reservations[slot]=nil
                    if reservation.event.status~="joined" then record(reservation.event,"joined") end
                    break
                end
            end
            if held and not occupied[held] then occupied[held]=player.account else seats[player.account]=nil end
        end
        if present[active.host] and not seats[active.host] and not occupied[1] then seats[active.host]=1;occupied[1]=active.host end
        local accounts={}
        for account in pairs(present) do accounts[#accounts+1]=account end
        table.sort(accounts)
        for _,account in ipairs(accounts) do
            if not seats[account] then
                for slot=1,4 do
                    if not occupied[slot] and not reservations[slot] then seats[account]=slot;occupied[slot]=account;break end
                end
            end
        end
        for _,row in pairs(handled) do
            if row.status=="pending" and now-row.started>12 then row.reason="game_timeout";record(row,"failed") end
        end
        for slot,reservation in pairs(reservations) do
            if reservation.event.status=="failed" or now>reservation.expires then
                if reservation.event.status~="failed" then record(reservation.event,"not_joined") end
                reservations[slot]=nil;seats[reservation.account]=nil
            end
        end
        local state=not plan.enabled and (plan.requested_enabled and plan.control_state or "paused") or fault_revision==plan.revision and "error"
            or active.host~=local_account and "host_required" or plan.scope~=active.scope and "waiting"
            or (tonumber(plan.expires) or 0)<Mods.lua.os.time() and "expired" or "active"
        local configured,free={},{}
        for _,slot in ipairs(plan.slots or {}) do
            if type(slot.slot)=="number" and slot.slot>=1 and slot.slot<=4 and type(slot.profiles)=="table" and next(slot.profiles) then
                configured[slot.slot]=slot.profiles
                if not occupied[slot.slot] and not reservations[slot.slot] then free[#free+1]=slot.slot end
            end
        end
        table.sort(free)
        if state=="active" and #free==0 then state=#members>=4 and "full" or "waiting_slots" end
        notes={}
        local candidates,edges={},{}
        local needs_review = plan.review_until ~= nil
        local reviews = needs_review and tonumber(plan.review_until) and tonumber(plan.review_until) >= Mods.lua.os.time() and plan.reviews or {}
        for _,player in ipairs(applicants) do
            local ref=player.request
            if ref and not first_seen[ref] then first_seen[ref]=now end
            if ref and not handled[ref] and not recruitment.was_responded(ref) then
                local review = reviews[ref]
                if review and review.banned then
                    notes[ref] = {request=ref, state="banned", reason="manual"}
                elseif needs_review and (not review or review.revision ~= (player.review_revision or 0)) then
                    notes[ref] = {request=ref, state="waiting", reason="review_pending"}
                else
                    local matches, uncertain, details = {}, false, {}
                    for _, slot in ipairs(free) do
                        for _, rule in ipairs(configured[slot]) do
                            local fit, reasons = auto.match(rule, player)
                            if fit then matches[slot]=rule;break end
                            if fit==nil then uncertain=true end
                            for _, reason in ipairs(reasons) do if #details<12 then details[#details+1]=reason end end
                        end
                    end
                    local alternate = state == "active" and review and not next(matches) and alternate_match(review, player, free, configured)
                    if alternate then
                        notes[ref] = {request=ref, state="alternate", alternate=alternate}
                    else
                        candidates[#candidates+1] = player
                        edges[ref] = matches
                        notes[ref] = {request=ref, state="waiting", reason=uncertain and "data_pending" or "no_match", details=details, unknown=uncertain}
                    end
                end
            end
        end
        local assignments={}
        local function assign(player,visited)
            for _,slot in ipairs(free) do
                if edges[player.request][slot] and not visited[slot] then
                    visited[slot]=true
                    local prior=assignments[slot]
                    if not prior or assign(prior,visited) then assignments[slot]=player;return true end
                end
            end
            return false
        end
        -- Augmenting paths preserve flexible seats when a candidate also fits a more specific seat.
        for _,player in ipairs(candidates) do assign(player,{}) end
        local assigned={}
        for slot,player in pairs(assignments) do assigned[player.request]={slot=slot,rule=edges[player.request][slot]} end
        if state=="active" then
            local ordered={}
            for _,player in ipairs(candidates) do if assigned[player.request] then ordered[#ordered+1]=player end end
            for _,player in ipairs(candidates) do if not assigned[player.request] then ordered[#ordered+1]=player end end
            for _,player in ipairs(ordered) do
                local ref=player.request
                local choice=assigned[ref]
                local ready=now-(first_seen[ref] or now)>=.75
                if ready and choice then
                    if refresh_player then
                        local revision = player.review_revision
                        refresh_player(player)
                        if needs_review and revision ~= player.review_revision then break end
                        if auto.match(choice.rule,player)~=true then break end
                    end
                    local row=event(player,"accept","matched",choice.slot,choice.rule)
                    local request=recruitment.respond(ref,true,party)
                    handled[ref]=row
                    if request then
                        record(row,"pending")
                        reservations[choice.slot]={account=player.account,event=row,expires=now+35}
                        seats[player.account]=choice.slot
                        call(call(request,"next",function()
                            if row.status=="pending" then
                                record(row,"accepted")
                                local reservation=reservations[choice.slot]
                                if reservation and reservation.event==row then reservation.expires=latest_now+35 end
                            end
                        end),"catch",function() if row.status=="pending" then record(row,"failed") end end)
                    else record(row,"failed") end
                    break
                elseif ready and not next(edges[ref]) and #free>0 and (not notes[ref].unknown or now-first_seen[ref]>=10) then
                    if refresh_player then
                        local revision = player.review_revision
                        refresh_player(player)
                        if needs_review and revision ~= player.review_revision then break end
                        local reconsider,unknown,details=false,false,{}
                        for _,slot in ipairs(free) do
                            for _,rule in ipairs(configured[slot]) do
                                local fit,why=auto.match(rule,player)
                                if fit==nil then unknown=true end
                                for _,reason in ipairs(why) do if #details<12 then details[#details+1]=reason end end
                                if fit or fit==nil and now-first_seen[ref]<10 then reconsider=true;break end
                            end
                        end
                        if reconsider then break end
                        notes[ref].unknown,notes[ref].details=unknown,details
                    end
                    local reserved_match=false
                    for slot in pairs(reservations) do
                        for _,rule in ipairs(configured[slot] or {}) do if auto.match(rule,player) then reserved_match=true;break end end
                    end
                    if not reserved_match and reviews[ref] then
                        local reserved_slots = {}
                        for slot in pairs(reservations) do
                            if configured[slot] then reserved_slots[#reserved_slots+1] = slot end
                        end
                        reserved_match = alternate_match(reviews[ref], player, reserved_slots, configured) ~= nil
                    end
                    if not reserved_match then
                        local row=event(player,"decline",notes[ref].unknown and "unverifiable" or "no_match",0,nil,notes[ref].details)
                        local request=recruitment.respond(ref,false,party)
                        handled[ref]=row
                        if request then
                            record(row,"pending")
                            call(call(request,"next",function() if row.status=="pending" then record(row,"declined") end end),
                                "catch",function() if row.status=="pending" then record(row,"failed") end end)
                        else record(row,"failed") end
                        break
                    end
                end
            end
        end
        local snapshot={enabled=state=="active",revision=plan.revision,generation=plan.generation,state=state,slots={},candidates={}}
        for account,slot in pairs(seats) do snapshot.slots[#snapshot.slots+1]={account=account,slot=slot,reserved=reservations[slot]~=nil} end
        for _,player in ipairs(applicants) do
            local row=handled[player.request]
            snapshot.candidates[#snapshot.candidates+1]=row and {request=player.request,state=row.status,reason=row.reason,slot=row.slot,profile=row.profile}
                or notes[player.request] or {request=player.request,state="manual"}
        end
        return snapshot
    end
    return auto
end
