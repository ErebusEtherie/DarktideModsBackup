local UIWidget = require("scripts/managers/ui/ui_widget")
local Panel = {}
local WIDTH, HEIGHT = 550, 770
local colors = {
    running = {255,108,193,215}, preview = {255,228,193,117}, complete = {255,120,210,150},
    stopped = {255,228,193,117}, stopping = {255,228,193,117}, error = {255,239,136,126},
}
local rows = {
    {"title",16,24,18}, {"name",44,34,27}, {"mark",80,24,17}, {"stage",109,30,23},
    {"detail",145,70,18}, {"mastery",225,26,21}, {"xp",255,26,18},
    {"confirmed_label",290,22,16}, {"prepared_label",334,22,16},
    {"estimate",380,64,17}, {"weapons",456,26,16}, {"dockets",488,26,18},
    {"plasteel",517,26,18}, {"wallet",546,26,16}, {"last_event",582,52,17},
    {"footer",648,46,16}, {"button",720,28,19}, {"secondary",720,28,17},
}
local compact_y = {title=12,name=36,stage=75,detail=108,mastery=164,xp=190,confirmed_label=218,
    prepared_label=253,weapons=300,dockets=332,plasteel=359,last_event=389,footer=443,button=512,secondary=512}
function Panel.definition(callback, details)
    local passes = {
        {pass_type="rect",style_id="background",style={color={242,12,19,24},size={WIDTH,HEIGHT}}},
        {pass_type="rect",style_id="accent",style={color=colors.running,size={4,HEIGHT},offset={0,0,1}}},
    }
    for _, row in ipairs(rows) do
        local id = row[1]
        local button = id == "button" or id == "secondary"
        passes[#passes+1] = {pass_type="text",value_id=id,style_id=id,value="",
            visibility_function=function(content) return not content.compact or compact_y[id] ~= nil end,
            style={font_type="proxima_nova_bold",font_size=row[4],text_color={255,225,231,232},
                text_horizontal_alignment=button and "center" or "left",text_vertical_alignment="top",
                offset={id=="secondary" and 370 or 24,row[2],5},size={button and (id=="button" and 326 or 156) or WIDTH-48,row[3]},
                text_fit_with=id~="detail" and id~="estimate" and id~="last_event" and id~="footer"}}
    end
    for _, bar in ipairs({{"progress",314},{"prepared_progress",358}}) do
        passes[#passes+1]={pass_type="rect",style_id=bar[1].."_track",style={color={255,42,54,61},size={WIDTH-48,8},offset={24,bar[2],2}}}
        passes[#passes+1]={pass_type="rect",style_id=bar[1],style={color=colors.running,size={0,8},offset={24,bar[2],3}}}
    end
    for _, button in ipairs({{"hotspot","button_bg",24,326,callback},{"details_hotspot","details_bg",370,156,details}}) do
        local content_id=button[1]
        passes[#passes+1]={pass_type="rect",style_id=button[2],style={color={255,36,54,62},size={button[4],46},offset={button[3],710,3}},
            change_function=function(content,style)
                style.color=content[content_id].is_hover and {255,58,83,93} or {255,36,54,62}
            end}
        passes[#passes+1]={pass_type="hotspot",content_id=content_id,style_id=content_id,style={size={button[4],46},offset={button[3],710,6}}}
    end
    return UIWidget.create_definition(passes,"canvas",{hotspot={pressed_callback=callback},details_hotspot={pressed_callback=details}},{WIDTH,HEIGHT})
end
local function layout(widget, options)
    options=options or {}
    local scale=math.max(0.8,math.min(1.2,options.scale or 1))
    local compact=options.compact==true
    local height=compact and 560 or HEIGHT
    widget.content.compact=compact
    widget.offset={math.max(10,math.min(1920-WIDTH*scale-10,options.x or 1280)),
        math.max(10,math.min(1080-height*scale-10,options.y or 100)),80}
    widget.style.background.size={WIDTH*scale,height*scale}
    widget.style.accent.size={4*scale,height*scale}
    for _,row in ipairs(rows) do
        local id=row[1]; local style=widget.style[id]
        local button=id=="button" or id=="secondary"
        style.offset={(id=="secondary" and 370 or 24)*scale,(compact and compact_y[id] or row[2] or 0)*scale,5}
        style.size={(button and (id=="button" and 326 or 156) or WIDTH-48)*scale,
            (compact and id=="detail" and 48 or row[3])*scale}
        style.font_size=row[4]*scale
    end
    for _,bar in ipairs({{"progress",compact and 239 or 314},{"prepared_progress",compact and 275 or 358}}) do
        widget.style[bar[1].."_track"].offset={24*scale,bar[2]*scale,2}
        widget.style[bar[1].."_track"].size={(WIDTH-48)*scale,8*scale}
        widget.style[bar[1]].offset={24*scale,bar[2]*scale,3}
        widget.style[bar[1]].size[2]=8*scale
    end
    for _,button in ipairs({{"hotspot","button_bg",24,326},{"details_hotspot","details_bg",370,156}}) do
        for _,id in ipairs({button[1],button[2]}) do
            widget.style[id].offset={button[3]*scale,(compact and 502 or 710)*scale,id==button[1] and 6 or 3}
            widget.style[id].size={button[4]*scale,46*scale}
        end
    end
    widget._amm_scale=scale
end
function Panel.update(view,model,callback,details,options)
    if not view._ui_scenegraph or not view._ui_scenegraph.canvas then return end
    local widget=view._widgets_by_name.amm_progress_panel
    if not widget then
        if not model then return end
        widget=view:_create_widget("amm_progress_panel",Panel.definition(callback,details))
        view._widgets[#view._widgets+1]=widget
    end
    widget.visible=model~=nil
    if not model then return end
    local key=tostring(options and options.x)..":"..tostring(options and options.y)..":"..tostring(options and options.scale)..":"..tostring(options and options.compact)
    if widget._amm_layout_key~=key then layout(widget,options); widget._amm_layout_key=key; widget._amm_model=nil end
    if widget._amm_model~=model then
        for _,row in ipairs(rows) do widget.content[row[1]]=model[row[1]] or "" end
        if #widget.content.detail>185 then
            widget.content.detail=widget.content.detail:sub(1,155):gsub("%s+%S*$","").."... /amm status"
        end
        local color=colors[model.tone] or colors.running
        widget.style.accent.color=color; widget.style.stage.text_color=color
        widget.style.progress.color=colors.complete
        widget.style.prepared_progress.color=color
        local width=(WIDTH-48)*(widget._amm_scale or 1)
        widget.style.progress.size[1]=width*math.max(0,math.min(1,model.ratio or 0))
        widget.style.prepared_progress.size[1]=width*math.max(0,math.min(1,model.prepared_ratio or 0))
        widget.content.hotspot.disabled=model.button_disabled==true
        widget._amm_model=model
    end
    widget.style.button_bg.color=model.focused and {255,58,83,93} or {255,36,54,62}
    widget.content.hotspot.pressed_callback=callback
    widget.content.details_hotspot.pressed_callback=details
end
return Panel
