-- The engine handles HTTPS asynchronously through its own BackendManager.
-- This code does not spawn a process or use Fatshark authentication for Tracker requests.
local mod = get_mod("darktide_tracker")
local transport = {}
local origin = "https://darktide-tracker.com"
local url = origin .. "/api/v1/telemetry"
local directory = "../mods/darktide_tracker/"
local spool = directory .. "pending-missions.json"
local io = Mods.lua.io
local os = Mods.lua.os or _G.os
local queue, snapshot, havoc_assignment = {}, nil, nil
local completions = {}
local key, last_key_check = nil, -100
local next_heartbeat, tick_time = 0, 0
local next_mission_portrait = 0
local next_release_check, announced_release = 0, nil
local last_ok, last_live_rtt, local_error
local realtime = {retry_at=0, delay=0.5, initial_delay=0.5, max_delay=4, timeout=3}
local background = {retry_at=0, delay=2, initial_delay=2, max_delay=45, timeout=9}
local confirmed_live
function transport.wake() next_heartbeat=0 end
local MAX_PENDING = 128
local MAX_BYTES = 375 * 1024

local function read(path, max_size)
    local f = io.open(path, "rb")
    if not f then return nil end
    local v = f:read(max_size + 1)
    f:close()
    return v and #v <= max_size and v or nil
end
local function save()
    local ok, value = pcall(cjson.encode, queue)
    if not ok then return end
    local tmp = spool .. ".tmp"
    local f = io.open(tmp, "wb")
    if not f then return end
    local written = f:write(value)
    local closed = f:close()
    if not written or not closed then return end
    if not os.rename(tmp, spool) then
        -- Windows does not replace an existing destination with rename.
        os.remove(spool .. ".bak")
        os.rename(spool, spool .. ".bak")
        if os.rename(tmp, spool) then os.remove(spool .. ".bak")
        else os.rename(spool .. ".bak", spool) end
    end
end
do
    local existing = read(spool, MAX_BYTES * MAX_PENDING) or read(spool .. ".bak", MAX_BYTES * MAX_PENDING)
    if existing then
        local ok, data = pcall(cjson.decode, existing)
        if ok and type(data) == "table" then
            for i = 1, math.min(#data, MAX_PENDING) do
                local row = data[i]
                if type(row) == "table" and (row.kind == "roster" or row.kind == "match" or row.kind == "portrait" or row.kind == "talent_catalog"
                    or row.kind=="build_presets" or row.kind=="recruitment_candidate") then
                    queue[#queue+1] = row
                end
            end
        end
    end
end
local function refresh_key(now)
    if now-last_key_check < 6 then return end
    last_key_check = now
    local file = read(directory .. "darktide-tracker.key", 128)
    local candidate = file and file:match("^%s*(dt_[%w_%-]+)%s*$")
    if candidate and #candidate ~= 46 then candidate = nil end
    if candidate ~= key then
        for _, lane in ipairs({realtime,background}) do
            lane.flight, lane.retry_at, lane.delay, lane.error = nil,0,lane.initial_delay,nil
        end
        confirmed_live, last_ok, last_live_rtt, local_error, next_heartbeat = nil,nil,nil,nil,0
    end
    key = candidate
end
function transport.ready(now)
    refresh_key(now)
    return key ~= nil
end
local function decoded_body(response)
    local body = response and response.body
    if type(body) == "string" then
        local ok, value = pcall(cjson.decode,body)
        body = ok and value or nil
    end
    return type(body) == "table" and body or nil
end
local function version_number(version)
    if type(version) ~= "string" then return nil end
    local a,b,c = version:match("^(%d%d?%d?)%.(%d%d?%d?)%.(%d%d?%d?)$")
    return a and (tonumber(a)*1000000+tonumber(b)*1000+tonumber(c)) or nil
end
function transport.check_release(now, installed)
    if now < next_release_check or not Managers.backend or not Managers.event then return end
    next_release_check = now+45
    local current = version_number(installed)
    if not current then return end
    pcall(function()
        Managers.backend:url_request(origin .. "/api/v1/release", {
            method="GET", require_auth=false, response_timeout_seconds=5,
            headers={["Accept"]="application/json"},
        }):next(function(response)
            if tonumber(response and (response.status_code or response.status)) ~= 200 then return end
            local body = decoded_body(response)
            local latest = body and body.version
            local remote = version_number(latest)
            if not remote then return end
            next_release_check = now+900
            if remote > current and announced_release ~= latest then
                announced_release = latest
                mod:notify("Darktide Tracker v%s disponible. Télécharge la mise à jour sur darktide-tracker.com.",latest)
            end
        end):catch(function() end)
    end)
end
local function remove_pending(index, accepted)
    local item = table.remove(queue,index)
    local callback = completions[item]
    completions[item] = nil
    if callback then pcall(callback,accepted) end
end

function transport.enqueue(data, durable, completion)
    if not key then return end
    if data.kind == "havoc_assignment" then
        havoc_assignment = data
    elseif durable then
        -- JSON round-trip detaches the mutable capture tables from the queue.
        local ok, raw = pcall(cjson.encode, data)
        if not ok or #raw > MAX_BYTES then
            local_error = "données trop volumineuses"
            return
        end
        if data.kind == "portrait" or data.kind=="recruitment_candidate" then
            local inflight = background.flight and background.flight.item
            for i = #queue, 1, -1 do
                local row = queue[i]
                local same=row.kind==data.kind and row.account==data.account and (data.kind=="portrait"
                    and row.subject==data.subject and row.character==data.character or data.kind=="recruitment_candidate"
                    and row.profile and row.profile.account==data.profile.account and row.profile.character==data.profile.character)
                if row ~= inflight and same then
                    remove_pending(i,false)
                end
            end
        end
        if data.kind=="match" then
            local count,oldest=0,nil
            for i,row in ipairs(queue) do if row.kind=="match" then count=count+1;oldest=oldest or i end end
            if count>=32 then remove_pending(oldest,false) end
        end
        if #queue >= MAX_PENDING then
            local remove
            for i,row in ipairs(queue) do
                if row.kind=="portrait" and (not background.flight or row~=background.flight.item) then remove=i;break end
            end
            if not remove and data.kind=="portrait" then return end
            for i,row in ipairs(queue) do
                if not remove and row.kind~="match" and (not background.flight or row~=background.flight.item) then remove=i;break end
            end
            -- Candidate/portrait bursts cannot evict an unacknowledged mission.
            if not remove then return end
            remove_pending(remove,false)
        end
        local queued = cjson.decode(raw)
        queue[#queue+1] = queued
        completions[queued] = completion
        save()
        local_error = nil
        if data.kind == "match" and snapshot and snapshot.id == data.id then snapshot = nil end
    else
        snapshot = data
    end
    return true
end
local function drop(item, accepted)
    if snapshot == item then snapshot = nil end
    if havoc_assignment == item then havoc_assignment = nil end
    for i = 1, #queue do
        if queue[i] == item then
            remove_pending(i,accepted)
            save()
            return
        end
    end
end

local function reset(lane)
    lane.retry_at, lane.delay, lane.error = 0,lane.initial_delay,nil
end

local function acknowledge(lane, ticket, ok, code, duplicate)
    if lane.flight ~= ticket then return end
    lane.flight = nil
    if ok then
        drop(ticket.item,true)
        reset(lane)
        last_ok = os.time()
        if lane == realtime and ticket.item.status == "live" then
            last_live_rtt = math.floor(math.max(0,tick_time-ticket.sent)*1000)
            if ticket.baseline and not duplicate then confirmed_live = ticket.baseline end
        end
    else
        lane.error = code and code > 0 and ("HTTP " .. tostring(code)) or "réseau indisponible"
        if code == 400 or code == 413 or code == 415 or code == 422 then
            drop(ticket.item)
        end
        lane.retry_at = tick_time + ((code == 401 or code == 409) and 30 or lane.delay)
        lane.delay = math.min(lane.max_delay, lane.delay * 2)
    end
end

local function live_body(item, now)
    local prior = confirmed_live
    local full = not prior or prior.id ~= item.id or now-prior.full_at >= 30
    local baseline = {id=item.id, full_at=full and now or prior.full_at, builds={}}
    local body = table.shallow_copy(item)
    body.players = {}
    -- Every update contains all combat counters. An unchanged build is omitted after delivery is confirmed.
    for i, p in ipairs(item.players) do
        local ident = p.account .. "/" .. tostring(p.character or "")
        baseline.builds[ident] = p.build
        local row = table.shallow_copy(p)
        if not full and prior.builds[ident] == p.build then
            row.build = nil
        end
        body.players[i] = row
    end
    body.compact = not full
    return body, baseline
end

local function send(lane, item, now)
    local body, baseline = item, nil
    -- Add volatile data only to this request, never to queued or persisted packets.
    if lane == realtime and item.status == "live" then body, baseline = live_body(item,now) end
    if transport.command_results then
        body=table.shallow_copy(body)
        body.command_results=transport.command_results()
    end
    if transport.automation_results then
        body=table.shallow_copy(body)
        body.auto_results=transport.automation_results()
        if #body.auto_results>0 then
            local ok,encoded=pcall(cjson.encode,body)
            while ok and #encoded>MAX_BYTES and #body.auto_results>0 do
                table.remove(body.auto_results)
                ok,encoded=pcall(cjson.encode,body)
            end
            if not ok or #body.auto_results==0 then body.auto_results=nil end
        end
    end
    if transport.live_events then
        body=table.shallow_copy(body)
        body.live_events=transport.live_events()
        local ok,encoded=pcall(cjson.encode,body)
        -- A large mission report has priority; volatile messages can use the next heartbeat.
        if not ok or #encoded>MAX_BYTES then body.live_events=nil end
    end
    if lane == realtime and transport.build_sync then
        body = table.shallow_copy(body)
        body.build_sync = transport.build_sync()
    end
    local ticket = {item=item, sent=now, baseline=baseline}
    lane.flight = ticket
    local ok = pcall(function()
        Managers.backend:url_request(url, {
            method = "POST",
            require_auth = false,
            headers = {
                ["Authorization"] = "Bearer " .. key,
                ["Content-Type"] = "application/json",
                ["Accept"] = "application/json",
            },
            response_timeout_seconds = lane.timeout,
            body = body,
        }):next(function(response)
            if lane.flight ~= ticket then return end
            local body = decoded_body(response)
            local code = response and (response.status_code or response.status)
            local accepted = body and body.ok == true
            acknowledge(lane,ticket,accepted,tonumber(code),accepted and body.duplicate == true)
            if accepted and body.live_events and transport.receive_live_events then
                pcall(transport.receive_live_events,body.live_events)
            end
            if accepted and body.build_sync and transport.receive_build_sync then
                pcall(transport.receive_build_sync,body.build_sync)
            end
            if accepted and transport.receive_commands and (body.commands or body.command_acks or body.auto_recruitment or body.auto_acks) then
                pcall(transport.receive_commands,body.commands or {},body.command_acks or {},body.auto_recruitment,body.auto_acks or {})
            end
        end):catch(function(err)
            local code = type(err) == "table" and (err.status_code or err.status or err.code)
            acknowledge(lane,ticket,false,tonumber(code))
        end)
    end)
    if not ok then acknowledge(lane,ticket,false) end
end

local function can_send(lane, now)
    if lane.flight and now-lane.flight.sent > lane.timeout+1 then
        acknowledge(lane,lane.flight,false)
    end
    return not lane.flight and now >= lane.retry_at
end

function transport.tick(now, account, in_mission, deployment)
    tick_time = now
    refresh_key(now)
    if not key or not Managers.backend then return end
    local wall = os.time()
    if can_send(realtime,now) then
        if snapshot and wall-snapshot.captured > 8 then snapshot = nil end
        local item = snapshot
        if not item and account and now >= next_heartbeat then
            item = {version=1, kind="heartbeat", account=account}
        end
        if item then
            next_heartbeat = now+5
            send(realtime,item,now)
        end
    end
    if not can_send(background,now) then return end
    local item
    for _, candidate in ipairs(queue) do
        if candidate.kind == "match" then item = candidate; break end
    end
    if not item and not in_mission and not deployment then item = havoc_assignment or queue[1] end
    if not item and in_mission and now >= next_mission_portrait then
        for _, candidate in ipairs(queue) do
            if candidate.kind == "portrait" then
                item = candidate
                next_mission_portrait = now + 5
                break
            end
        end
    end
    if item then
        local expiry = item.kind == "havoc_assignment" and 45 or 6*86400
        if item.captured and wall-item.captured > expiry then drop(item)
        else send(background,item,now) end
    end
end
function transport.status(now)
    refresh_key(now)
    if not key then return "Darktide Tracker : fichier darktide-tracker.key absent ou invalide." end
    local issue = realtime.error or local_error or background.error
    return ("Darktide Tracker : %s · %d fichier(s) en attente%s%s"):format(
        last_ok and "dernière transmission reçue" or "clé chargée", #queue,
        last_live_rtt and (" · live " .. last_live_rtt .. " ms") or "",
        issue and (" · " .. issue) or "")
end
return transport
