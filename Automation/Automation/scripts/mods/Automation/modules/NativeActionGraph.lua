-- Automation | Sicarius | TioKill
-- Plans short paths through live weapon metadata. The game remains the validator.
local Graph={}
local cache=setmetatable({},{__mode="k"})
local PREP={start_attack=true,block=true,push=true}
local GOALS={light_attack=true,heavy_attack=true,push=true,push_attack=true,block=true,
    special_action=true,special_invert=true}
local function edges(action)
    local out={}
    for input,variants in pairs(action.allowed_chain_actions or {}) do
        if variants.action_name then out[#out+1]={input=input,to=variants.action_name,chain=variants}
        else
            for _,entry in ipairs(variants) do
                if entry.action_name then out[#out+1]={input=input,to=entry.action_name,chain=entry} end
            end
        end
    end
    table.sort(out,function(a,b) return a.input==b.input and a.to<b.to or a.input<b.input end)
    return out
end
function Graph.read(template)
    local cached=cache[template]
    if cached and cached.actions==template.actions then return cached end
    local graph={nodes={},roots={},routes={},actions=template.actions}
    for name,action in pairs(template.actions or {}) do
        graph.nodes[name]=edges(action)
        if action.start_input then graph.roots[#graph.roots+1]={input=action.start_input,to=name,chain={action_name=name}} end
    end
    table.sort(graph.roots,function(a,b) return a.input==b.input and a.to<b.to or a.input<b.input end)
    cache[template]=graph
    return graph
end
local function matches(input,goal)
    if goal=="push_attack" then return input=="push_follow_up" end
    if goal=="special_action" or goal=="special_invert" then
        return input=="special_action" or input=="special_action_hold"
    end
    return input==goal
end
function Graph.route(template,current,goal)
    if not GOALS[goal] then return nil end
    local graph=Graph.read(template)
    current=current or "none"
    local routes=graph.routes[current]
    if not routes then routes={};graph.routes[current]=routes end
    local cached=routes[goal]
    if cached~=nil then
        if cached then return cached.edge,cached.terminal end
        return nil
    end
    local queue={{node=current,depth=0}}; local visited={[current or "none"]=true}; local head=1
    while head<=#queue and head<=64 do
        local path=queue[head]; head=head+1
        local list=graph.nodes[path.node] or graph.roots
        for _,edge in ipairs(list) do
            if matches(edge.input,goal) then
                local result={edge=path.first or edge,terminal=path.depth==0}
                routes[goal]=result
                return result.edge,result.terminal
            end
        end
        if path.depth<3 then
            for _,edge in ipairs(list) do
                local preparation=PREP[edge.input] and (edge.input~="push" or goal=="push_attack")
                if preparation and not visited[edge.to] then
                    visited[edge.to]=true
                    queue[#queue+1]={node=edge.to,depth=path.depth+1,first=path.first or edge}
                end
            end
        end
    end
    routes[goal]=false
end
function Graph.acknowledges(template,from,input,current)
    local graph=Graph.read(template)
    for _,edge in ipairs(graph.nodes[from] or graph.roots) do
        if edge.input==input and edge.to==current then return true end
    end
    return false
end
-- A recipe is evaluated into one frame, not by calling InputService recursively.
function Graph.recipe(template,input,elapsed,ready,out)
    local rule=template.action_inputs and template.action_inputs[input]
    if not rule then return false end
    local offset=0
    for _,step in ipairs(rule.input_sequence or {}) do
        local duration=tonumber(step.duration) or 0
        if step.hold_input then out[step.hold_input]=true end
        if step.input then out[step.input]=step.value==true end
        for _,part in ipairs(step.inputs or {}) do out[part.input]=part.value==true end
        offset=offset+duration
        if elapsed<offset or not ready then break end
    end
    return true
end
return Graph
