-- Volatile bridge only: chat text never enters the mission spool.
return function(call, recruitment, finder, wake)
    local api={}
    local constants=require("scripts/foundation/managers/chat/chat_manager_constants")
    local wall=Mods.lua.os.time
    local seed=tostring(wall()).."-"..tostring({}):gsub("%W","")
    local serial, messages, events, outcomes, performed=0,{},{},{},{}
    local party_id,scope,account,channel,launch,operation
    local function ident() serial=serial+1;return seed.."-"..serial end
    local function clean(text,limit)
        if type(text)~="string" then return end
        text=text:gsub("{[^}]*}",""):gsub("[%z\1-\8\11-\31]","")
        if text=="" or #text>limit then return end
        return text
    end
    function api.shortcut(kind)
        events[#events+1]={id=ident(),kind=kind,at=wall()}
        while #events>12 do table.remove(events,1) end
        wake()
    end
    local function connected()
        for handle,value in pairs(call(Managers.chat,"connected_chat_channels") or {}) do
            if value.tag==constants.ChannelTag.PARTY then return handle end
        end
    end
    function api.message(handle,participant,message)
        if not party_id or handle~=connected() then return end
        local text=clean(message and message.message_body,1600)
        if not text or not participant or participant.is_validated~=true or participant.is_text_muted_for_me then return end
        local info=call(Managers.data_service and Managers.data_service.social,"get_player_info_by_account_id",participant.account_id)
        local name=clean(call(info,"character_name"),160) or clean(participant.displayname,160) or "Player"
        messages[#messages+1]={id=ident(),at=wall(),name=name,text=text,account=participant.account_id}
        while #messages>40 do table.remove(messages,1) end
        wake()
    end
    local function eligible(party,who,order)
        local service=Managers.data_service and Managers.data_service.havoc
        local ctx=finder.live_context()
        if call(Managers.state and Managers.state.game_mode,"game_mode_name")~="hub"
            or not ctx or not ctx.hub or ctx.account~=who or not ctx.party or not order or not order.id then return false,"unavailable" end
        local listing=recruitment.current()
        if listing and listing.host~=who then return false,"host" end
        if call(party,"are_all_members_in_hub")~=true then return false,"hub" end
        if call(service,"can_all_party_members_play_havoc")~=true then return false,"eligibility" end
        local vote=call(party,"party_vote_state") or {}
        if vote.state=="ONGOING" then return false,"vote" end
        local members=call(party,"all_members") or {}
        local settings=call(service,"get_settings") or {}
        if #members<(settings.min_participants or 1) then return false,"members" end
        if order.participants then
            local allowed={};for _,id in ipairs(order.participants) do allowed[id]=true end
            for _,member in pairs(members) do if not allowed[call(member,"account_id")] then return false,"participants" end end
        end
        return true
    end
    function api.tick(party,who,hub)
        account=who
        local group=hub and recruitment.current()
        local next_party,next_scope=group and group.party,group and group.scope
        if party_id~=next_party or scope~=next_scope then
            party_id,scope,messages=next_party,next_scope,{}
        end
        channel=party_id and connected() or nil
        local ctx=hub and finder.live_context()
        local order=ctx and finder.live_order(who)
        launch=nil
        if ctx and ctx.hub then
            local allowed,reason=eligible(party,who,order)
            launch={party=ctx.party,scope=ctx.scope,order=order and order.id,rank=order and order.data.rank,
                can_launch=allowed and not operation,reason=operation and "pending" or reason}
        end
        local now=wall()
        for i=#messages,1,-1 do if messages[i].at<now-120 then table.remove(messages,i) end end
        for i=#events,1,-1 do if events[i].at<now-20 then table.remove(events,i) end end
        for id,expiry in pairs(performed) do if expiry<now then performed[id],outcomes[id]=nil,nil end end
        if operation and (not hub or operation.expires<now) then
            outcomes[operation.id]={id=operation.id,status="failed",reason="stale"};operation=nil;wake()
        end
    end
    function api.payload()
        local rows={}
        for _,row in ipairs(messages) do rows[#rows+1]=row end
        local results={};for _,row in pairs(outcomes) do results[#results+1]=row end
        return {chat=party_id and {party=party_id,scope=scope,ready=channel~=nil,messages=rows} or nil,
            launch=launch,ui=events,results=results}
    end
    function api.receive(value,party,who,hub)
        if type(value)~="table" then return end
        for _,id in ipairs(value.acks or {}) do
            outcomes[id]=nil
            for i=#messages,1,-1 do if messages[i].id==id then table.remove(messages,i) end end
            for i=#events,1,-1 do if events[i].id==id then table.remove(events,i) end end
        end
        for _,cmd in ipairs(value.commands or {}) do
            if type(cmd.id)=="string" and not performed[cmd.id] then
                local now=wall();performed[cmd.id]=now+180
                outcomes[cmd.id]={id=cmd.id,status="failed",reason="stale"}
                local valid=hub and tonumber(cmd.expires) and tonumber(cmd.expires)>=now and account==who
                if valid and cmd.action=="chat" and cmd.party==party_id and cmd.scope==scope then
                    local text=clean(cmd.text,1600);local handle=connected()
                    -- Never execute slash commands or markup submitted from a browser.
                    if text and not text:match("^%s*/") and handle then
                        local ok=pcall(function() Managers.chat:send_channel_message(handle,text) end)
                        outcomes[cmd.id]={id=cmd.id,status=ok and "sent" or "failed",reason=not ok and "chat" or nil}
                    end
                    wake()
                elseif valid and cmd.action=="launch" and not operation then
                    local ctx=finder.live_context()
                    if ctx and cmd.party==ctx.party and cmd.scope==ctx.scope then
                        local pending={id=cmd.id,expires=tonumber(cmd.expires)};operation=pending
                        local function done(status,reason)
                            if operation~=pending then return end
                            outcomes[cmd.id]={id=cmd.id,status=status,reason=reason};operation=nil;wake()
                        end
                        local function fresh(order)
                            local c=finder.live_context()
                            return operation==pending and wall()<=pending.expires and c and c.party==cmd.party and c.scope==cmd.scope
                                and order and order.id==cmd.order and eligible(party,who,order)
                        end
                        local service=Managers.data_service and Managers.data_service.havoc
                        local request=call(service,"available_orders")
                        if not request then done("failed","unavailable")
                        else call(call(request,"next",function(orders)
                            local order=type(orders)=="table" and orders[1]
                            if not fresh(order) then done("failed","eligibility");return end
                            local function select_mission(mission)
                                if not mission or not mission.id or not fresh(order) then done("failed","stale");return end
                                local region=call(Managers.data_service and Managers.data_service.region_latency,"get_prefered_mission_region")
                                local promise=call(party,"wanted_mission_selected",mission.id,false,region)
                                if not promise then done("failed","game_error");return end
                                -- Preserve the native ready vote and matchmaking flow for every teammate.
                                call(promise,"catch",function() end)
                                done("launched")
                            end
                            if order.ongoing_mission_id then select_mission({id=order.ongoing_mission_id})
                            else
                                local activation=call(service,"activate_havoc_mission",order.id)
                                if not activation then done("failed","game_error")
                                else call(call(activation,"next",select_mission),"catch",function() done("failed","game_error") end) end
                            end
                        end),"catch",function() done("failed","game_error") end) end
                    end
                end
            end
        end
    end
    function api.reset()
        messages,events,outcomes,performed={},{},{},{}
        party_id,scope,account,channel,launch,operation=nil,nil,nil,nil,nil,nil
    end
    return api
end
