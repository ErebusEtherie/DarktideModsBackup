-- V9: render-only Source waist halves and exact native effect composition.
-- Native gib() selects templates, recursive extras, forces and physics.
local M = {}
local d4, owner, api
local CHAR_IDS = { po = "Po", dipsy = "Dipsy", laalaa = "LaaLaa", tinkywinky = "TinkyWinky" }
local SCALE = { poxwalker = 0.9464170095709689, guard = 0.9439434003725847 }
local UPPER = { head = {5,6,7}, lower_left_arm = {8}, lower_right_arm = {9},
    upper_left_arm = {8,12}, upper_right_arm = {9,13} }
local states, active, pending, scopes = {}, {}, {}, {}
local counts = { waist = 0, upper = 0, removed = 0, alias = 0, unsupported = 0, failures = 0 }
local function alive(u) return u ~= nil and Unit.alive(u) end
local function vec(v) return {v.x,v.y,v.z} end
local function quat(q) local x,y,z,w=Quaternion.to_elements(q);return {x,y,z,w} end
local function v3(v) return Vector3(v[1],v[2],v[3]) end
local function q4(q) return Quaternion.from_elements(q[1],q[2],q[3],q[4]) end
local function identity() return Quaternion.from_elements(0,0,0,1) end
local function warn(err)
    counts.failures=counts.failures+1
    if owner then owner:warning("D4_FULL_GIB fail | reason=%s",tostring(err)) end
end
local function destroy(world,u)
    if alive(u) then pcall(World.unlink_unit,world,u,false);pcall(World.destroy_unit,world,u) end
end
local function capable(r)
    return r and r.native_link==true and alive(r.visual) and CHAR_IDS[r.asset and r.asset.name]
        and SCALE[r.family] and type(Unit.num_meshes)=="function" and d4.supports_body(r)
        and type(Unit.has_node)=="function" and Unit.has_node(r.visual,"tb_hips")
end
for char,display in pairs(CHAR_IDS) do
    for _,kind in ipairs({"upper","lower"}) do
        local id=display.."GibTorso"..(kind=="upper" and "Upper" or "Lower")
        states[char..":"..kind]={resource="content/mods/teletubbies_gibs/"..char.."/torso_"..kind,
            logical_id="Teletubbies:"..id,ready=false,retry_at=0}
    end
end
function M.setup(module) d4=module end

-- Save plain numeric data before native scale suppression. Scope nesting follows
-- recursive native gib calls; the queue observer never changes its arguments.
function M.begin(record,minion,requested,attempt,before)
    local context={record=record,minion=minion,requested=requested,attempt=attempt,before=before,scales={}}
    if capable(record) and type(Unit.local_scale)=="function" then
        for _,name in ipairs({"j_spine","j_spine1"}) do
            if Unit.has_node(record.unit,name) then
                context.scales[name]=vec(Unit.local_scale(record.unit,Unit.node(record.unit,name)))
            end
        end
    end
    scopes[#scopes+1]=context
    return context
end
function M.observe_queue(unit,gib_settings,position,rotation,zone,template)
    local c=scopes[#scopes]
    if not c or not c.record or c.minion._unit~=unit or not capable(c.record) then return end
    local scale=template and template.scale_node
    local node=gib_settings and gib_settings.gib_spawn_node
    if zone~="torso" and zone~="center_mass" and zone~="tentacle" then return end
    if type(scale)~="string" then return end
    c.selection={zone=zone,scale_node=scale,spawn_node=node,
        position=vec(position),rotation=quat(rotation)}
end
local function collapsed(c,name)
    local before=c.scales[name];local r=c.record
    if not before or not alive(r.unit) then return false end
    local now=vec(Unit.local_scale(r.unit,Unit.node(r.unit,name)))
    return math.max(now[1],now[2],now[3])<0.02 and math.max(before[1],before[2],before[3])>=0.02
end
local function changed_zone(c,gibs)
    if c.selection then return c.selection.zone end
    if c.requested and c.before[c.requested]~=true and gibs[c.requested] then return c.requested end
    local found
    for _,zone in ipairs({"torso","center_mass","tentacle"}) do
        if not c.before[zone] and gibs[zone] then
            if found then return nil end
            found=zone
        end
    end
    return found
end
local function mask_upper(row)
    local r,u=row.record,row.upper
    if not alive(u) then return end
    local sever=r.d4_body_severs or {}
    local signature=(r.d4_head_sever and "1" or "0")
    for _,zone in ipairs({"lower_left_arm","upper_left_arm","lower_right_arm","upper_right_arm"})do
        signature=signature..(sever[zone] and "1" or "0")
    end
    if row.mask_signature==signature then return end
    local hidden={}
    if r.d4_head_sever then for _,i in ipairs(UPPER.head)do hidden[i]=true end end
    for zone,indices in pairs(UPPER)do
        if zone~="head" and sever[zone] then for _,i in ipairs(indices)do hidden[i]=true end end
    end
    -- Four embedded seals share the exact accepted limb boundary weights.
    local shown_caps={
        [1]=sever.lower_left_arm and not sever.upper_left_arm,
        [2]=sever.upper_left_arm,[3]=sever.lower_right_arm and not sever.upper_right_arm,
        [4]=sever.upper_right_arm}
    for i=1,14 do
        local visible=i<=4 and not not shown_caps[i] or i>4 and not hidden[i]
        Unit.set_mesh_visibility(u,i,visible)
    end
    row.mask_signature=signature
end
local function spawn(row,kind,carrier)
    local state=states[row.variant..":"..kind]
    if not state.ready then return nil,"asset pending" end
    local anchor_node=Unit.node(row.record.visual,"tb_hips")
    local parent=carrier or row.record.visual
    local parent_node=carrier and 1 or anchor_node
    local unit
    local ok,err=pcall(function()
        unit=World.spawn_unit_ex(row.world,state.resource,nil,Unit.world_pose(parent,parent_node))
        if not alive(unit) then error("torso spawn returned no unit") end
        if Unit.num_meshes(unit)~=(kind=="upper" and 14 or 3) then error("unverified torso renderer count") end
        World.link_unit(row.world,unit,1,parent,parent_node,World.LINK_MODE_NONE)
        if carrier then
            local selected=row.selection
            local inv=Quaternion.inverse(q4(selected.rotation))
            Unit.set_local_position(unit,1,Quaternion.rotate(inv,v3(row.anchor.position)-v3(selected.position)))
            Unit.set_local_rotation(unit,1,Quaternion.multiply(inv,q4(row.anchor.rotation)))
        else
            Unit.set_local_position(unit,1,Vector3.zero());Unit.set_local_rotation(unit,1,identity())
        end
        Unit.set_local_scale(unit,1,Vector3(row.scale,row.scale,row.scale))
        d4.apply_pose_snapshot(unit,row.pose,"tb_hips")
        Unit.set_unit_visibility(unit,true,false)
    end)
    if not ok then destroy(row.world,unit);return nil,err end
    return unit
end
local function complete_body(row)
    if row.lower or not capable(row.record) then return row.lower~=nil end
    if row.selection and not states[row.variant..":upper"].ready then return false,"asset pending" end
    local lower,err=spawn(row,"lower")
    if not lower then return false,err end
    local ok,reason,changed=d4.commit_waist_mask(row.record)
    if not ok then destroy(row.world,lower);return false,reason end
    row.lower=lower;row.changed_meshes=changed;row.record.d4_torso=row;active[row]=true
    if not row.selection then d4.retire_upper_caps(row.record) end
    counts.waist=counts.waist+1
    if not row.selection then counts.removed=counts.removed+1 end
    return true
end
local function complete_upper(row)
    if row.upper or not alive(row.carrier) or not capable(row.record) then return row.upper~=nil end
    local upper,err=spawn(row,"upper",row.carrier)
    if not upper then return false,err end
    row.upper=upper
    local ok,reason=pcall(mask_upper,row)
    if not ok or not d4.hide_exact_carrier(row.record,row.carrier,row.zone,row.flesh) then
        destroy(row.world,upper);row.upper=nil;return false,reason or "native carrier hide failed"
    end
    d4.retire_upper_caps(row.record)
    counts.upper=counts.upper+1;return true
end
local function queue(row)
    if pending[row] then return true end
    local count=0;for _ in pairs(pending)do count=count+1 end
    if count>=128 then row.failed=true;warn("pending torso limit reached; retain Source fallback");return false end
    pending[row]=true;return true
end
local function rollback(row)
    d4.rollback_waist_mask(row.record,row.changed_meshes)
    destroy(row.world,row.lower);row.lower=nil;row.record.d4_torso=nil
    active[row]=nil;pending[row]=nil;row.failed=true
end
local function request_body(row)
    local ok,err=complete_body(row)
    if not ok and err=="asset pending" then queue(row)
    elseif not ok then warn(err) end
    return ok
end
function M.finish(c,result,gibs)
    if scopes[#scopes]~=c then error("D4 native gib scope nesting mismatch") end
    scopes[#scopes]=nil
    if not result or not capable(c.record) or not c.attempt then return end
    local zone=changed_zone(c,gibs or {})
    if zone~="torso" and zone~="center_mass" and zone~="tentacle" then return end
    if c.before[zone] or not gibs[zone] then return end
    local s=c.selection;local node=s and s.scale_node
    if s and (node=="j_spine" or node=="j_spine1") and s.spawn_node~="j_hips"
        and s.spawn_node~="j_spine" and s.spawn_node~="j_spine1" then
        counts.unsupported=counts.unsupported+1;warn("unverified torso spawn node");return
    end
    if s and (node=="j_leftarm" or node=="j_leftshoulder" or node=="j_rightarm") then
        local visual_zone=node=="j_rightarm" and "upper_right_arm" or "upper_left_arm"
        local sever,err=d4.commit_alias_sever(c.record,zone,visual_zone,c.before,c.attempt,gibs[zone],s.spawn_node)
        if sever then counts.alias=counts.alias+1 else warn(err) end
        return
    end
    if node=="j_spine" or node=="j_spine1" or not s and (collapsed(c,"j_spine") or collapsed(c,"j_spine1")) then
        local r=c.record
        r.d4_torso_pending=r.d4_torso_pending or {}
        if r.d4_torso or r.d4_torso_pending[zone] then return end
        local row={record=r,world=r.world,variant=r.asset.name,scale=SCALE[r.family],zone=zone,
            pose=c.attempt.pose,anchor=c.attempt.anchors.tb_hips,selection=s}
        r.d4_torso_pending[zone]=row
        request_body(row)
    elseif s then
        counts.unsupported=counts.unsupported+1
        warn("unrecognized native body selection "..tostring(zone)..":"..tostring(node))
    end
    -- No-scale center_mass_lower is owned by its actual recursive leg gibs.
end
function M.capture_carrier(record,zone,carrier,gib_settings,template,flesh)
    if not capable(record) or not alive(carrier) then return false end
    local row=record.d4_torso_pending and record.d4_torso_pending[zone]
    if not row or not row.selection or row.failed then return false end
    if row.selection.spawn_node~=(gib_settings and gib_settings.gib_spawn_node)
        or row.selection.scale_node~=(template and template.scale_node) then warn("torso callback selection mismatch");return false end
    row.carrier=carrier;row.flesh=flesh
    local body_ok=complete_body(row)
    local ok,err=false,nil
    if body_ok then ok,err=complete_upper(row) end
    if not ok then
        if err and err~="asset pending" then rollback(row) else queue(row) end
        -- Keep V8's proven exact native suppression while assets are pending.
        d4.suppress_native_body_carrier(record,zone,carrier,flesh)
        if err and err~="asset pending" then warn(err) end
    end
    return true
end
function M.refresh_record(record)
    local row=record and record.d4_torso
    if not row or not alive(row.lower) or not alive(record.visual) then return end
    if row.upper or not row.selection then d4.retire_upper_caps(record) end
    local vectors,quaternions,matrices=Script.temp_count()
    local ok,err=pcall(function()
        if not row.bindings then
            row.bindings={}
            for _,joint in ipairs(record.pose_nodes or {})do
                local name,node=joint[6],joint[2]
                if name and name~="tb_hips" and Unit.has_node(row.lower,name) then
                    row.bindings[#row.bindings+1]={source=node,node=Unit.node(row.lower,name)}
                end
            end
        end
        for _,target in ipairs(row.bindings)do
                local rotation=Unit.local_rotation(record.visual,target.source)
                local x,y,z,w=Quaternion.to_elements(rotation)
                if x~=target.x or y~=target.y or z~=target.z or w~=target.w then
                    Unit.set_local_rotation(row.lower,target.node,rotation);target.x,target.y,target.z,target.w=x,y,z,w
                end
        end
        local visible=record.native_outline_fallback~=true
        if row.visible~=visible then
            Unit.set_unit_visibility(row.lower,visible,false)
            if alive(row.upper) then Unit.set_unit_visibility(row.upper,visible,false) end
            row.visible=visible
        end
        if alive(row.upper) then mask_upper(row) end
    end)
    Script.set_temp_count(vectors,quaternions,matrices)
    if not ok then warn(err) end
end
function M.update()
    for row in pairs(pending)do
        if not capable(row.record) or row.carrier and not alive(row.carrier) then pending[row]=nil
        else
            local ok,err=complete_body(row)
            if ok and row.carrier then ok,err=complete_upper(row) end
            if ok then pending[row]=nil
            elseif err and err~="asset pending" then rollback(row);warn(err) end
        end
    end
    for row in pairs(active)do
        if not alive(row.record.visual) then M.cleanup_record(row.record)
        elseif row.carrier and not alive(row.carrier) then destroy(row.world,row.upper);row.upper=nil end
    end
end
function M.cleanup_carrier(carrier)
    for row in pairs(active)do if row.carrier==carrier then destroy(row.world,row.upper);row.upper=nil;pending[row]=nil end end
end
function M.cleanup_record(record)
    for row in pairs(active)do
        if row.record==record then destroy(row.world,row.upper);destroy(row.world,row.lower);active[row]=nil;pending[row]=nil end
    end
    for row in pairs(pending)do if row.record==record then pending[row]=nil end end
    if record then record.d4_torso=nil;record.d4_torso_pending=nil end
end
function M.release()
    for row in pairs(active)do M.cleanup_record(row.record) end
    pending={};scopes={}
    for _,state in pairs(states)do
        if api and state.ticket then pcall(api.release,state.ticket)end
        state.ticket=nil;state.ready=false;state.retry_at=0
    end
    api=nil;owner=nil
end
function M.ensure_assets(mod,now)
    owner=mod or owner;api=api or get_mod("CustomAssets")
    if not api or not api.is_api_compatible(1) then return false end
    local ready=true
    for _,state in pairs(states)do
        if state.ticket and api.status(state.ticket)~="loaded" and api.status(state.ticket)~="pending"then
            pcall(api.release,state.ticket);state.ticket=nil;state.ready=false
        end
        if not state.ticket and (now or 0)>=state.retry_at then
            state.retry_at=(now or 0)+5
            local ref=state
            state.ticket=api.acquire(owner,state.logical_id,function(ticket,_asset,err)
                if ticket~=ref.ticket then return end
                ref.ready=not err and api.can_get_resource("unit",ref.resource)==true
            end,{prioritize=true,resident=true,reference_name=state.logical_id})
        end
        ready=ready and state.ready
    end
    return ready
end
function M.status()return counts end
return M
