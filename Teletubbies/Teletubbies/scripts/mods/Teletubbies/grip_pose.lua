-- Cosmetic arm rotations only. Never move native weapons, collision actors,
-- muzzle nodes, source translations, source scales or the head-aligned root.
local M = {}
local function add(a,b)return {a[1]+b[1],a[2]+b[2],a[3]+b[3]}end
local function sub(a,b)return {a[1]-b[1],a[2]-b[2],a[3]-b[3]}end
local function mul(a,s)return {a[1]*s,a[2]*s,a[3]*s}end
local function dot(a,b)return a[1]*b[1]+a[2]*b[2]+a[3]*b[3]end
local function cross(a,b)return {a[2]*b[3]-a[3]*b[2],a[3]*b[1]-a[1]*b[3],a[1]*b[2]-a[2]*b[1]}end
local function length(a)return math.sqrt(dot(a,a))end
local function normal(a)local l=length(a);return l>1e-8 and mul(a,1/l) or nil end
local function position(unit,node,offset)
    offset=offset or {0,0,0}
    local p=Matrix4x4.transform(Unit.world_pose(unit,node),Vector3(offset[1],offset[2],offset[3]))
    return {p.x,p.y,p.z}
end
local function between(a,b)
    a,b=normal(a),normal(b)
    if not a or not b then return Quaternion.from_elements(0,0,0,1) end
    local c=cross(a,b)
    local w=1+math.max(-1,math.min(1,dot(a,b)))
    if w<1e-7 then
        c=normal(cross(a,math.abs(a[1])<.8 and {1,0,0} or {0,1,0}))
        return Quaternion.from_elements(c[1],c[2],c[3],0)
    end
    local s=1/math.sqrt(dot(c,c)+w*w)
    return Quaternion.from_elements(c[1]*s,c[2]*s,c[3]*s,w*s)
end
local function set_world_rotation(unit,joint,desired)
    Unit.set_local_rotation(unit,joint[2],Quaternion.multiply(
        Quaternion.inverse(Unit.world_rotation(unit,joint[3])),desired))
end
local function aim(unit,joint,end_node,target,offset,limit)
    local start=position(unit,joint[2])
    local delta=between(sub(position(unit,end_node,offset),start),sub(target,start))
    -- Limit swing added to the original animation. Never add axial twist.
    -- The local wrist rotation is never overridden by this solver.
    local x,y,z,w=Quaternion.to_elements(delta)
    local angle=2*math.acos(math.max(-1,math.min(1,w)))
    if angle>limit then
        local axis=normal({x,y,z})
        local s=math.sin(limit*.5)
        delta=Quaternion.from_elements(axis[1]*s,axis[2]*s,axis[3]*s,math.cos(limit*.5))
    end
    set_world_rotation(unit,joint,Quaternion.multiply(delta,Unit.world_rotation(unit,joint[2])))
end
local function solve_arm(record,arm)
    local unit=record.visual
    local upper,elbow,hand=arm.upper,arm.elbow,arm.hand
    local a,b,c=position(unit,upper[2]),position(unit,elbow[2]),position(unit,hand[2],arm.palm)
    local target=position(record.unit,arm.grip_node)
    local l1,l2=length(sub(b,a)),length(sub(c,b))
    local direction=normal(sub(target,a))
    if not direction or l1<1e-6 or l2<1e-6 then return length(sub(c,target)) end
    -- Keep the current animated elbow pole, avoiding a left/right bend swap.
    local pole=normal(sub(sub(b,a),mul(direction,dot(sub(b,a),direction))))
    if not pole then
        pole=normal(cross(direction,math.abs(direction[3])<.8 and {0,0,1} or {0,1,0}))
    end
    local distance=math.max(math.abs(l1-l2)+1e-6,math.min(l1+l2-1e-6,length(sub(target,a))))
    local along=(l1*l1-l2*l2+distance*distance)/(2*distance)
    local height=math.sqrt(math.max(0,l1*l1-along*along))
    local elbow_target=add(a,add(mul(direction,along),mul(pole,height)))
    local wrist_target=add(a,mul(direction,distance))
    aim(unit,upper,elbow[2],elbow_target,nil,math.rad(80))
    aim(unit,elbow,hand[2],wrist_target,arm.palm,math.rad(110))
    return length(sub(position(unit,hand[2],arm.palm),target))
end
function M.update(record)
    local right,left=false,false
    local metadata=record.extension._inventory and record.extension._inventory.slots or {}
    for name,slot in pairs(record.extension._slots or {}) do
        local info=metadata[name]
        if info and info.is_weapon and slot.unit and Unit.alive(slot.unit)
            and slot.visible~=false and (slot.state==nil or slot.state=='wielded') then
            if name:find('shield',1,true) then left=true
            else right=true; if name:find('ranged',1,true) then left=true end end
        end
    end
    record.grip_gap=0
    for _,arm in ipairs(record.grip_arms or {})do
        if (arm.side=='right' and right) or (arm.side=='left' and left) then
            record.grip_gap=math.max(record.grip_gap,solve_arm(record,arm))
        end
    end
end
return M
