-- One real DMF hook per object/method/kind; later listeners reuse that dispatcher.
local Bus = {}
Bus.__index = Bus
local function canonical(object)
    if type(object) ~= "string" and CLASS then
        for name, value in pairs(CLASS) do if value == object then return name end end
    end
    return object
end
function Bus:new(mod)
    local self = setmetatable({mod=mod, groups={normal={},safe={}}, originals={normal=mod.hook,safe=mod.hook_safe}}, Bus)
    mod.hook=function(_,object,method,handler) self:add("normal",object,method,handler) end
    mod.hook_safe=function(_,object,method,handler) self:add("safe",object,method,handler) end
    return self
end
function Bus:add(kind, object, method, handler)
    object = canonical(object)
    local objects = self.groups[kind]
    if not objects[object] then objects[object] = {} end
    local group = objects[object][method]
    if not group then group={handlers={},keys={}}; objects[object][method]=group end
    group.handlers[#group.handlers+1]=handler
    group.keys[#group.handlers]="hook:"..tostring(object)..":"..method..":"..#group.handlers
    group.chain=nil -- invalidate only when a listener is added, never per call
    if self.installed then self:install_group(kind,object,method,group) end
end
function Bus:install_group(kind, object, method, group)
    if group.installed then return end
    local callback
    if kind == "safe" then
        callback=function(...)
            for i=1,#group.handlers do
                local diagnostics=self.mod.diagnostics
                if diagnostics then
                    diagnostics:call(group.keys[i],group.handlers[i],...)
                else group.handlers[i](...) end
            end
        end
    else
        callback=function(original,...)
            if group.original ~= original or not group.chain then
                local chain=original
                for i=1,#group.handlers do
                    local previous, handler=chain,group.handlers[i]
                    chain=function(...) return handler(previous,...) end
                end
                group.original, group.chain=original,chain
            end
            return group.chain(...)
        end
    end
    self.originals[kind](self.mod,object,method,callback)
    group.installed=true
end
function Bus:install()
    self.installed=true
    for kind,objects in pairs(self.groups) do
        for object,methods in pairs(objects) do
            for method,group in pairs(methods) do self:install_group(kind,object,method,group) end
        end
    end
end
return Bus
