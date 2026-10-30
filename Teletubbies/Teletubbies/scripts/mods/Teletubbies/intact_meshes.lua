-- Intact render consolidation. Original D4 mesh indices 1..17 stay authoritative.
-- No timers, per-frame polling, pose changes, engine handles, files or commands.
local M = {}
local MERGED = {18,19}
local SINGLE = {[8]=true,[15]=true,[16]=true}
local function valid(record)
    local state = record and record.intact_mesh_state
    return state and state.unit == record.visual and Unit.alive(record.visual)
end
function M.supports(record)
    return valid(record) and Unit.num_meshes(record.visual) == 19
end
local function selected(record, mesh, partitioned)
    if mesh > 17 then return not partitioned end
    if partitioned then return not (record.d4_hidden_meshes and record.d4_hidden_meshes[mesh]) end
    return SINGLE[mesh] == true
end
local function apply(record, partitioned, previous)
    -- Hide first, show second. There is no rendered frame in this synchronous
    -- transition, but this also avoids temporary duplicate surfaces in hooks.
    for _, visible in ipairs({false,true}) do
        for mesh=1,19 do
            if selected(record, mesh, partitioned) == visible then
                local ok, err = pcall(Unit.set_mesh_visibility, record.visual, mesh, visible)
                if not ok then
                    -- A failed transition restores the last complete selection.
                    if previous ~= nil then
                        for i=1,19 do
                            pcall(Unit.set_mesh_visibility, record.visual, i, selected(record,i,previous))
                        end
                    end
                    return false, tostring(err)
                end
            end
        end
    end
    record.intact_mesh_state.partitioned = partitioned
    return true
end
function M.initialize(record)
    if not record or not record.visual or not Unit.alive(record.visual)
            or Unit.num_meshes(record.visual) ~= 19
            or not Unit.has_node(record.visual,"tb_intact_merge_1")
            or not Unit.has_node(record.visual,"tb_intact_merge_2") then
        return false, "Optimization test needs the matching 19-mesh assets; run CustomAssets patcher after installing"
    end
    record.intact_mesh_state = {unit=record.visual,partitioned=false}
    local ok,err = apply(record,false)
    if not ok then record.intact_mesh_state=nil end
    return ok,err
end
function M.partition(record)
    if not M.supports(record) then return false,"Unverified optimized body layout" end
    if record.intact_mesh_state.partitioned then return true end
    return apply(record,true,false)
end
function M.refresh(record)
    if not valid(record) then return true end
    local partitioned=record.intact_mesh_state.partitioned
    return apply(record,partitioned,partitioned)
end
return M
