-- Language refresh only. All controls/tooltips use native DMF widgets; no custom text renderer.
local Runtime={}
Runtime.__index=Runtime
function Runtime:new(mod) return setmetatable({mod=mod},self) end
function Runtime:language_changed()
    local dmf=get_mod("DMF")
    if not dmf or type(dmf.initialize_mod_options)~="function" then return end
    local data=self.mod:io_dofile("Automation/scripts/mods/Automation/Automation_data")
    local list=dmf.options_widgets_data
    if type(data)~="table" or type(list)~="table" then return end
    local index
    for i,row in ipairs(list) do if row[1] and row[1].mod_name=="Automation" then index=i; break end end
    local ok,err=pcall(dmf.initialize_mod_options,self.mod,data.options)
    if not ok then self.mod.diagnostics:event("menu","error",tostring(err)); return end
    local new=table.remove(list)
    if index then list[index]=new else list[#list+1]=new end
    self.dirty=true
end
function Runtime:update()
    if not self.dirty then return end
    local ui=Managers and Managers.ui
    if not ui or not ui.view_active or not ui.view_instance then return end
    if ui:view_active("dmf_options_view") then return end
    local view=ui:view_instance("dmf_options_view")
    if view then view._options_templates=nil end
    self.dirty=false
end
return Runtime
