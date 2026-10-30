-- Original environment effects only; body wound reception disabled by user.
local M = {}
local owner,api,lookup,geometry
local parents={id="Teletubbies:SurfaceParents",ready=false,retry_at=0}
-- Original bundles contain resident texture headers, including wound_shape.
-- Listing their hashes in a custom package cannot register those headers.
local texture_packages={
    "content/characters/enemy/chaos_traitor_guard/gibbing/newly_infected/left_entire_arm_flesh_gib_01",
    "content/characters/player/human/attachments_gear/special/prisoner_male_lowerbody_01/prisoner_male_pants_attach_01",
}
local texture_manager,texture_ids,texture_retry=nil,{},0
local counts={hits=0,applied=0,environment=0,failures=0}
local EMPTY={}
local function alive(u)return u and Unit.alive(u)end
local function model(r)return r and r.native_link and alive(r.visual)and geometry and geometry[r.asset.name.."_"..r.family]end
local function warn(e)
    counts.failures=counts.failures+1
    if owner and counts.failures<=3 then owner:warning("TB_NATIVE_SURFACE failure | reason=%s",tostring(e))end
end
local function sub(a,b)return {a[1]-b[1],a[2]-b[2],a[3]-b[3]}end
local function dot(a,b)return a[1]*b[1]+a[2]*b[2]+a[3]*b[3]end
local function along(a,b,t)return {a[1]+b[1]*t,a[2]+b[2]*t,a[3]+b[3]*t}end
local function segment(p,a,b)
    local d=sub(b,a);local n=dot(d,d)
    return along(a,d,n>1e-14 and math.max(0,math.min(1,dot(sub(p,a),d)/n))or 0)
end
-- Closest point on actual costume geometry, not a stain silhouette or texture.
function M.closest_point(p,a,b,c)
    local ab,ac,ap=sub(b,a),sub(c,a),sub(p,a)
    local d1,d2=dot(ab,ap),dot(ac,ap)
    if d1<=0 and d2<=0 then return a end
    local bp=sub(p,b);local d3,d4=dot(ab,bp),dot(ac,bp)
    if d3>=0 and d4<=d3 then return b end
    local vc=d1*d4-d3*d2
    if vc<=0 and d1>=0 and d3<=0 and d1-d3>1e-14 then return along(a,ab,d1/(d1-d3))end
    local cp=sub(p,c);local d5,d6=dot(ab,cp),dot(ac,cp)
    if d6>=0 and d5<=d6 then return c end
    local vb=d5*d2-d1*d6
    if vb<=0 and d2>=0 and d6<=0 and d2-d6>1e-14 then return along(a,ac,d2/(d2-d6))end
    local va=d3*d6-d5*d4
    if va<=0 and d4-d3>=0 and d5-d6>=0 and d4-d3+d5-d6>1e-14 then return along(b,sub(c,b),(d4-d3)/(d4-d3+d5-d6))end
    local n=va+vb+vc
    if math.abs(n)<1e-14 then
        local best,dist
        for _,v in ipairs({segment(p,a,b),segment(p,b,c),segment(p,c,a)})do
            local d=sub(v,p);local dd=dot(d,d)
            if not dist or dd<dist then best,dist=v,dd end
        end
        return best
    end
    return along(along(a,ab,vb/n),ac,vc/n)
end
function M.initialize_record(r)
    if not model(r)then return end
    r.native_surface_positions=nil
    local ok,e=pcall(function()
        -- Keep the costume intact. Existing remapped wound records must not
        -- reactivate a body-blood receiver on record reinitialization.
        Unit.set_permutation_for_materials(r.visual,"HAVE_WOUNDS",false,false)
        -- Copy only environment items actually selected by the original minion.
        -- No unconditional snow, artificial whitening or custom snow image.
        if r.extension and r.extension.material_override_slots then
            local custom=require("scripts/extension_systems/visual_loadout/utilities/visual_loadout_customization")
            local defs=require("scripts/backend/master_items").get_cached()
            for _,slot in pairs(r.extension:material_override_slots()or EMPTY)do
                for _,item in pairs(slot.item_data and slot.item_data.material_override_items or EMPTY)do
                    if type(item)=="string"and item:find("content/items/characters/minions/environment_overrides/",1,true)==1 then
                        custom.apply_material_override_item(r.visual,r.visual,false,item,false,defs)
                        counts.environment=counts.environment+1
                    end
                end
            end
        end
    end)
    if not ok then warn(e)end
end
-- Keep these callbacks present so the shared hook still isolates the visual
-- from recursive native wound writes and does not enable retired fake blood.
-- Original enemy wound calculation/application and D4 dismemberment continue.
function M.native_wound_calculated()end
function M.native_wound_applied()end
local function ensure_original_textures(now)
    local manager=Managers and Managers.package
    if not manager or manager._shutdown_has_started then return false end
    if texture_manager~=manager then
        texture_manager=manager;texture_ids={};texture_retry=0
    end
    for i,name in ipairs(texture_packages)do
        if not texture_ids[i]then
            if now<texture_retry then return false end
            local ok,id=pcall(manager.load,manager,name,"Teletubbies:NativeSurfaceTextures:"..i,nil,true,true)
            if not ok or not id then
                texture_retry=now+5;warn("original surface texture package unavailable: "..name);return false
            end
            texture_ids[i]=id
        end
        if not manager:has_loaded(name)or not manager:has_loaded_id(texture_ids[i])then return false end
    end
    return true
end
function M.ensure_assets(mod,now)
    owner=mod or owner;api=api or get_mod("CustomAssets")
    if not api or not api.is_api_compatible(1)then api=nil;return false end
    now=now or 0
    -- No custom material/body may load before the original texture owners.
    if not ensure_original_textures(now)then return false end
    if parents.ready then return true end
    if parents.ticket then
        local status=api.status(parents.ticket)
        if status=="pending"then return false end
        if status=="loaded"then
            local loaded=true
            for i=0,2 do loaded=api.can_get_resource("material","content/mods/teletubbies/native_surface/parent_"..i)==true and loaded end
            if loaded then parents.ready=true;return true end
        end
        pcall(api.release,parents.ticket);parents.ticket=nil;parents.retry_at=now+5
        warn("native surface parents unavailable");return false
    end
    if now<parents.retry_at then return false end
    parents.retry_at=now+5
    parents.ticket=api.acquire(owner,parents.id,nil,{prioritize=true,resident=true,reference_name=parents.id})
    if parents.ticket then return M.ensure_assets(owner,now)end
    warn("native surface provider acquire failed");return false
end
function M.install(mod,record_lookup,receiver_geometry)
    owner=mod;lookup=record_lookup;geometry=receiver_geometry
    -- No DecalManager hook: every original projection call remains unchanged.
    mod:command("teletubbies_blood_stats","Original environment receiver counters; body wounds disabled",function()
        owner:echo("TB_NATIVE_SURFACE | hits=%d | applied=%d | environment=%d | failures=%d | body wounds=off | custom blood=0",counts.hits,counts.applied,counts.environment,counts.failures)
    end)
end
function M.refresh_record()end
function M.update()end
function M.cleanup_record(r)r.native_surface_positions=nil end
function M.release()
    if api and parents.ticket then pcall(api.release,parents.ticket)end
    parents.ticket=nil;parents.ready=false;parents.retry_at=0;api=nil
    -- Keep exactly two original texture leases per PackageManager lifetime.
    -- Custom consumer unloads are asynchronous; releasing these here would
    -- race them. The native manager destroys leases in reverse load-ID order
    -- after flushing pending unloads. Reentry reuses them, never adds leases.
end
function M.status()return counts end
return M
