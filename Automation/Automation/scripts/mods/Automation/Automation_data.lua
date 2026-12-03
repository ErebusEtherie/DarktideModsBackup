-- Automation | Sicarius | TioKill
local mod=get_mod("Automation")
mod:io_dofile("Automation/scripts/mods/Automation/modules/Language").install(mod)
local templates=require("scripts/settings/equipment/weapon_templates/weapon_templates")
local ui=require("scripts/settings/ui/ui_settings")
local function native(key)
    if not key then return nil end
    local text=Localize(key)
    if type(text)=="string" and text~="" and text:sub(1,1)~="<" then return text end
end
local function weapon_options(kind)
    local global=kind=="MELEE" and "global_melee" or "global_ranged"
    local result={localize=false,{value=global,text=mod:localize(global)}}
    local names={}
    for family,pattern in pairs(ui.weapon_patterns or {}) do
        if not family:match("^bot_") then
            for _,mark in ipairs(pattern.marks or {}) do
                local template=templates[mark.name]
                local eligible=false
                for _,tag in ipairs(template and template.keywords or {}) do
                    if tag==(kind=="MELEE" and "melee" or "ranged") then eligible=true end
                end
                if kind=="MELEE" and mark.name=="ogryn_gauntlet_p1_m1" then eligible=true end
                if eligible then
                    local parts={}
                    local pattern_name=native("loc_weapon_pattern_"..mark.name) or native("loc_weapon_pattern_"..mark.name:gsub("_m%d+$","_m1"))
                    local mark_name=native("loc_weapon_mark_"..mark.name)
                    local family_name=native(pattern.display_name or "loc_weapon_family_"..family)
                    for _,label in ipairs({pattern_name or "",mark_name or "",family_name or ""}) do
                        if label~="" then parts[#parts+1]=label end
                    end
                    names[mark.name]=#parts>0 and table.concat(parts," ") or mark.name
                end
            end
        end
    end
    if kind=="RANGED" then
        names.psyker_throwing_knives=native("loc_ability_psyker_blitz_throwing_knives") or "Assail"
        names.psyker_chain_lightning=native("loc_ability_psyker_chain_lightning") or "Smite"
    end
    local sorted={}
    for name,label in pairs(names) do sorted[#sorted+1]={value=name,text=label} end
    table.sort(sorted,function(a,b) return a.text==b.text and a.value<b.value or a.text<b.text end)
    for _,entry in ipairs(sorted) do result[#result+1]=entry end
    return result
end

local function title(id) return "{#color(232,241,242)}"..mod:localize(id).."{#reset()}" end
local function checkbox(id, default)
    return {setting_id=id,type="checkbox",default_value=default,title=title(id),tooltip=mod:localize(id.."_tooltip")}
end
local function number(id, default, minimum, maximum)
    return {setting_id=id,type="numeric",default_value=default,range={minimum,maximum},title=title(id),tooltip=mod:localize(id.."_tooltip")}
end
local function options(ids)
    local out={localize=false}
    for _,id in ipairs(ids) do out[#out+1]={value=id,text=mod:localize(id)} end
    return out
end
local function dropdown(id, default, values)
    return {setting_id=id,type="dropdown",default_value=default,options=values,title=title(id),tooltip=mod:localize(id.."_tooltip")}
end
local function group(id, children)
    return {setting_id=id,type="group",title=mod:localize(id),tooltip=mod:localize(id.."_tooltip"),sub_widgets=children}
end
local function keybind(id, fn, held)
    return {setting_id=id,type="keybind",default_value={},title=title(id),tooltip=mod:localize(id.."_tooltip"),keybind_trigger=held and "held" or "pressed",keybind_type="function_call",function_name=fn}
end


local function equipped_button(kind)
    local id="current_"..kind
    return {setting_id=id,type="button",title=title(id),tooltip=mod:localize(id.."_tooltip"),
        button_text=mod:localize("select_equipped"),function_name="select_equipped_"..kind}
end
local steps={"one","two","three","four","five","six","seven","eight","nine","ten","eleven","twelve"}
local cycle_options=options({"no_repeat"})
for _,word in ipairs(steps) do cycle_options[#cycle_options+1]={value="sequence_step_"..word,text=mod:localize("sequence_step_"..word)} end
local custom={dropdown("sequence_cycle_point","sequence_step_one",cycle_options)}
local attacks=options({"none","light_attack","heavy_attack","push","push_attack","block","special_action","special_invert","wield"})
for _,word in ipairs(steps) do custom[#custom+1]=dropdown("sequence_step_"..word,"none",attacks) end
local languages={localize=false,{value="auto",text=mod:localize("language_auto")}}
for _,item in ipairs({{"en","English"},{"pt-br","Português (Brasil)"},{"fr","Français"},{"de","Deutsch"},{"es","Español"},{"it","Italiano"},{"pl","Polski"},{"ru","Русский"},{"ja","日本語"},{"ko","한국어"},{"zh-cn","简体中文"},{"zh-tw","繁體中文"}}) do languages[#languages+1]={value=item[1],text=item[2]} end
local conditional=checkbox("crosshair_fire_enabled",false)
conditional.sub_widgets={keybind("crosshair_fire_key","crosshair_fire_toggle")}
local ability_response=checkbox("auto_ability_enabled",false)
ability_response.sub_widgets={
    number("auto_ability_toughness",20,0,100),
    number("auto_ability_health",35,0,100),
    number("auto_ability_peril",0,0,100),
}
local fire_modes={localize=false,
    {value="none",text=mod:localize("ranged_default")},
    {value="adaptive",text=mod:localize("adaptive")},
}
return {
    name=mod:localize("mod_name"),description=mod:localize("mod_description"),is_togglable=true,
    options={localize=false,collapsed_widgets={"control_settings","ranged_settings","warp_settings","custom_cycle"},widgets={
        dropdown("interface_language","auto",languages),
        group("general_settings",{checkbox("master_enabled",true),keybind("mod_enable_pressed","mod_enable_toggle")}),
        group("melee_settings",{
            equipped_button("melee"),dropdown("melee_weapon_selection","global_melee",weapon_options("MELEE")),
            dropdown("cycle_preset","custom",options({"custom","lights","heavies","mixed","push_heavy","push_follow_heavy"})),
            group("custom_cycle",custom),
        }),
        group("ranged_settings",{
            equipped_button("ranged"),dropdown("ranged_weapon_selection","global_ranged",weapon_options("RANGED")),
            dropdown("automatic_fire","none",fire_modes),
            checkbox("repeat_fire_enabled",false),
            number("auto_charge_threshold",100,1,100),dropdown("ads_filter","ads_hip",options({"ads_hip","ads_only","hip_only"})),conditional,
        }),
        group("warp_settings",{
            checkbox("warp_enabled",true),checkbox("warp_abilities_enabled",false),
            number("warp_start_percent",95,1,100),number("warp_stop_percent",60,0,99),
        }),
        group("ability_settings",{ability_response}),
        group("control_settings",{
            dropdown("sprint_mode","persistent",options({"native","persistent","always","toggle","hold","hold_walk"})),
            checkbox("sprint_slide_cycle",false),checkbox("dodge_slide_assist",true),checkbox("repeat_dodge_while_held",false),
            checkbox("stamina_assist",true),
            dropdown("knife_mode","single",options({"single","vanilla","repeat_held"})),
            dropdown("grenade_mode","single",options({"single","vanilla","repeat_held"})),
        }),
    }},
}
