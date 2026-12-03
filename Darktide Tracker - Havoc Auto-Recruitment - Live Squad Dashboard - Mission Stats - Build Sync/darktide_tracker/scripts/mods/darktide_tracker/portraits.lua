-- The regular Darktide portrait renderer produces an atlas. Copy just the
-- requested tile to a named target before exporting it through the engine.
local portraits = {}
local io, os = Mods.lua.io, Mods.lua.os
local path = "../mods/darktide_tracker/"
local width, height = 140, 160
local queue, seen = {}, {}
local active, last_problem
local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local max_bytes = 180000

local function uint32(bytes, offset)
    local a,b,c,d = bytes:byte(offset,offset+3)
    if d then return ((d*256+c)*256+b)*256+a end
end

local function base64(bytes)
    local pieces = {}
    for i = 1, #bytes, 3 do
        local a, b, c = bytes:byte(i,i+2)
        local a1 = math.floor(a/4)
        local a2 = (a%4)*16+math.floor((b or 0)/16)
        local a3 = ((b or 0)%16)*4+math.floor((c or 0)/64)
        local a4 = (c or 0)%64
        pieces[#pieces+1] = alphabet:sub(a1+1,a1+1) .. alphabet:sub(a2+1,a2+1)
            .. (b and alphabet:sub(a3+1,a3+1) or "=") .. (c and alphabet:sub(a4+1,a4+1) or "=")
    end
    return table.concat(pieces)
end

local function portrait_generator()
    local handlers = Managers.ui and Managers.ui._back_buffer_render_handlers
    return handlers and handlers.portraits
end

local function is_cached(profile)
    local generator = portrait_generator()
    if not generator or not generator._render_enabled or not generator._default_size then return false end
    local size = generator:_get_key_by_size(generator._default_size)
    local bucket = generator._requests_by_size and generator._requests_by_size[size]
    local request = bucket and bucket[profile.character_id .. "_" .. size]
    return request and request.spawned == true
end

local function material_signature(value, depth)
    local kind = type(value)
    if kind == "string" then return string.format("%q",value) end
    if kind == "number" or kind == "boolean" then return tostring(value) end
    if kind ~= "table" or depth == 0 then return "" end
    local fields = {}
    for name, field in pairs(value) do
        fields[#fields+1] = tostring(name) .. "=" .. material_signature(field,depth-1)
    end
    table.sort(fields)
    return "{" .. table.concat(fields,";") .. "}"
end

local function appearance(profile)
    local slots = {}
    for slot, item in pairs(profile.loadout) do
        if type(slot) == "string" and (slot:find("^slot_body_") or slot:find("^slot_gear_")) then
            local material = ""
            if type(item) == "table" then
                local master = item.__master_item
                local gear = item.gear
                local instance = gear and gear.masterDataInstance
                material = material_signature(item.overrides or (instance and instance.overrides),6)
                item = item.name or (type(master) == "table" and master.name) or item.id or item.gear_id or ""
            end
            slots[#slots+1] = slot .. "=" .. tostring(item) .. material
        end
    end
    table.sort(slots)
    return tostring(profile.archetype.name) .. "/" .. tostring(profile.gender) .. "/"
        .. tostring(profile.character_height) .. "/" .. table.concat(slots,";")
end

function portraits.offer(profile, subject, owner, now, cached_only)
    local id = profile and profile.character_id
    if type(id) ~= "string" or id == "" or type(profile.archetype) ~= "table"
        or type(profile.loadout) ~= "table" or not subject or not owner then return end
    if cached_only then
        local ok, ready = pcall(is_cached,profile)
        if not ok or not ready then return end
    end
    local key = subject .. "/" .. id
    local style = appearance(profile)
    local previous = seen[key]
    if active and active.key == key then
        if active.style == style and not active.superseded then return end
        active.superseded = true
    end
    local already_current = previous and previous.style == style and now < previous.retry_at
    for i, pending in ipairs(queue) do
        if pending.key == key then
            if already_current then
                table.remove(queue,i)
            else
                pending.profile, pending.style = profile,style
                pending.cached_only = pending.cached_only and cached_only
            end
            return
        end
    end
    if already_current or #queue >= 80 then return end
    queue[#queue+1] = {profile=profile, subject=subject, owner=owner, id=id, key=key, style=style, cached_only=cached_only}
end

local function clean(request)
    if request.reference and request.generator then
        pcall(request.generator.unload_profile_portrait, request.generator, request.reference)
    end
    if request.target then pcall(Renderer.destroy_resource, request.target) end
    if request.file then os.remove(request.file) end
    active = nil
end

local function begin(request, now, generator, allowed)
    request.started = now
    request.reused = not allowed
    request.name = "darktide_tracker_portrait_" .. math.uuid()
    request.file = path .. request.name .. ".dds"
    request.generator = generator
    active = request
    local function on_ready(index, rows, columns, atlas)
        if active ~= request or request.target or not atlas or not index or not rows or not columns then return end
        local ok = pcall(function()
            local x = ((index-1)%columns)/columns
            local y = math.floor((index-1)/columns)/rows
            request.target = Renderer.create_resource("render_target", "R8G8B8A8", nil, width, height, request.name)
            Renderer.copy_render_target_rect(atlas, x, y, 1/columns, 1/rows, request.target, 0, 0, 1, 1)
            request.frames = 3
        end)
        if not ok then request.failure = "copie du portrait indisponible" end
    end
    if allowed then
        -- A separate request uses the current loadout even if the HUD still holds an older atlas tile.
        request.reference = generator:_generate_icon_request(request.name,request.profile,on_ready)
    else
        request.reference = generator:load_profile_portrait(request.profile,on_ready)
    end
end

function portraits.tick(now, allowed, transport)
    local request = active
    if request then
        if not allowed and not request.reused then portraits.pause(); return end
        if request.superseded then clean(request); return end
        if request.failure or now-request.started > 16 then
            last_problem = request.failure or "le rendu n’a pas fourni de portrait"
            seen[request.key] = {style=request.style,retry_at=now+30}
            clean(request)
            return
        end
        if request.frames then
            request.frames = request.frames-1
            if request.frames <= 0 then
                request.frames = nil
                local ok = pcall(Renderer.save_resource, request.target, request.file)
                if ok then request.saving = true else request.failure = "export natif du portrait indisponible" end
            end
        elseif request.saving then
            local file = io.open(request.file, "rb")
            if not file then return end
            local size = file:seek("end")
            file:seek("set",0)
            local bytes = file:read(max_bytes+1)
            file:close()
            if not bytes or #bytes < 24 then return end
            if bytes:sub(1,4) ~= "DDS " or uint32(bytes,5) ~= 124 then
                request.failure = ("format de rendu non reconnu (%s octets)"):format(size or #bytes)
                return
            end
            local w,h = uint32(bytes,17),uint32(bytes,13)
            if w ~= width or h ~= height or #bytes > max_bytes then
                request.failure = ("rendu inattendu (%d × %d, %s octets)"):format(w,h,size or #bytes)
                return
            end
            if #bytes >= 128+width*height*4 then
                local capture = {style=request.style,retry_at=now+3600}
                seen[request.key] = capture
                local sent = transport.enqueue({version=1, kind="portrait", account=request.owner, subject=request.subject,
                    character=request.id, captured=os.time(), image=base64(bytes)},true,function(accepted)
                    if seen[request.key] == capture then
                        if accepted then last_problem = nil
                        else
                            capture.retry_at = now+30
                            last_problem = "portrait à retransmettre"
                        end
                    end
                end)
                if not sent then
                    capture.retry_at = now+30
                    last_problem = "portrait en attente d’envoi"
                end
                clean(request)
            end
        end
    elseif queue[1] and Managers.ui then
        if type(Renderer.save_resource) ~= "function" then
            last_problem = "export natif du portrait indisponible"
            return
        end
        local generator = portrait_generator()
        if not generator then return end
        if not generator._render_enabled then
            last_problem = "rendu des portraits désactivé dans le jeu"
            return
        end
        local index
        for i, pending in ipairs(queue) do
            if allowed then
                index = i
                break
            end
            if pending.cached_only then
                local ok, ready = pcall(is_cached,pending.profile)
                if ok and ready then
                    index = i
                    break
                end
            end
        end
        if not index then return end
        local next_request = table.remove(queue,index)
        local ok = pcall(begin,next_request,now,generator,allowed)
        if not ok then
            last_problem = "rendu du portrait indisponible"
            seen[next_request.key] = {style=next_request.style,retry_at=now+30}
            clean(next_request)
        end
    end
end

function portraits.status()
    return last_problem
end

function portraits.pause()
    if not active then return end
    local pending = active
    clean(pending)
    if not pending.superseded then
        table.insert(queue,1,{profile=pending.profile,subject=pending.subject,owner=pending.owner,
            id=pending.id,key=pending.key,style=pending.style,cached_only=pending.cached_only})
    end
end

function portraits.stop()
    if active then clean(active) end
    queue = {}
end

return portraits
