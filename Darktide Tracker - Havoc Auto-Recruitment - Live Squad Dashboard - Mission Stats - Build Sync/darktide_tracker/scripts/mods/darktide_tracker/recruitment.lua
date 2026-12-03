return function(call)
    local recruitment = {}
    local current, started
    local seed = tostring(Mods.lua.os.time()).."-"..tostring({}):gsub("%W","")
    local serial, references, performed, outcomes, responded = 0,{},{},{},{}

    local function requests(party)
        return party:advertisement_request_to_join_list()
    end

    function recruitment.started(party_id, account, now)
        if party_id and account then started = {party=party_id,host=account,expires=now+30} end
    end

    function recruitment.update(party, now)
        if started and started.expires<now then started = nil end
        local id = call(party,"party_id")
        local state = id and call(party,"is_party_advertisement_active") and call(party,"advertise_state")
        if type(state)~="table" then
            local ended = current~=nil
            if ended and started and started.party==current.party then started = nil end
            current = nil
            return ended
        end
        local ok, applicants, version = pcall(requests,party)
        local config = state.config or {}
        local host = config.dt_tracker_host or config.havoc_order_owner or (current and current.party==id and current.host)
        if started and started.party==id then
            host, started = started.host,nil
        end
        local changed = not current or current.party~=id or current.host~=host
            or current.version~=version or current.advertisement~=state
        local scope = current and current.party==id and current.scope
        if not scope then
            serial=serial+1
            scope=seed.."-"..serial
            references,responded={},{}
        end
        current = {party=id,host=host,scope=scope,version=version,advertisement=state,requests=ok and applicants or {}}
        for account, request in pairs(current.requests or {}) do
            local cached=references[account]
            if not cached or cached.source~=request then
                serial=serial+1
                references[account]={source=request,ref=scope.."-"..serial}
            end
        end
        for account in pairs(references) do
            if not current.requests[account] then references[account]=nil end
        end
        return changed
    end

    function recruitment.current()
        return current
    end

    function recruitment.reference(account)
        return references[account] and references[account].ref
    end

    function recruitment.results()
        local result={}
        for _, row in pairs(outcomes) do result[#result+1]=row end
        return result
    end

    function recruitment.was_responded(ref) return responded[ref]==true end
    function recruitment.mark_responded(account)
        local reference=references[account]
        if reference then responded[reference.ref]=true end
    end
    function recruitment.respond(ref,accept,party)
        if not current or responded[ref] or call(party,"party_id")~=current.party or not call(party,"is_party_advertisement_active") then return end
        local ok,pending=pcall(requests,party)
        if not ok or type(pending)~="table" then return end
        for account,reference in pairs(references) do
            if reference.ref==ref and pending[account] and reference.source==pending[account] then
                responded[ref]=true
                return call(party,"party_finder_respond_to_join_request",current.party,account,accept)
            end
        end
    end

    function recruitment.receive(commands, acknowledged, party, now)
        for _, id in ipairs(acknowledged or {}) do outcomes[id]=nil end
        for id, deadline in pairs(performed) do
            if deadline<now then performed[id],outcomes[id]=nil,nil end
        end
        for _, command in ipairs(commands or {}) do
            local id=command.id
            if type(id)=="string" and not performed[id] then
                performed[id]=now+90
                local target
                if current and current.scope==command.scope and call(party,"party_id")==current.party
                    and call(party,"is_party_advertisement_active") then
                    local ok, pending=pcall(requests,party)
                    for account, reference in pairs(references) do
                        if ok and type(pending)=="table" and pending[account] and reference.ref==command.request then target=account; break end
                    end
                end
                local expires=tonumber(command.expires)
                local valid=target and expires and expires>=Mods.lua.os.time()
                    and (command.action==nil or command.action=="accept" or command.action=="decline")
                outcomes[id]={id=id,status="failed",reason="stale"}
                if valid then
                    local accept=command.action~="decline"
                    local request=recruitment.respond(command.request,accept,party)
                    outcomes[id].reason="game_error"
                    if request then
                        outcomes[id]=nil
                        call(call(request,"next",function()
                            outcomes[id]={id=id,status=accept and "accepted" or "declined"}
                        end),"catch",function()
                            outcomes[id]={id=id,status="failed",reason="game_error"}
                        end)
                    end
                end
            end
        end
    end

    function recruitment.reset()
        current, started, references,responded = nil,nil,{},{}
    end

    return recruitment
end
