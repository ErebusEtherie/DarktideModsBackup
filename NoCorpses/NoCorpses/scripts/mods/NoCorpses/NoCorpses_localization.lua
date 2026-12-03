local Color = Color

local loc = {
    mod_title = {

        ["en"] = "{#color(50,255,50)}NoCorpses（尸体秒消失）{#reset()}",
        ["zh-cn"] = "{#color(50,255,50)}NoCorpses（尸体秒消失）{#reset()}",
    },
    mod_description = {
        ["en"] = "Removes enemy corpses immediately on death to keep the battlefield clean and reduce performance impact from corpse buildup.",
        ["zh-cn"] = "敌人死亡后立即移除尸体，保持战场干净，减少地上尸体堆积带来的性能消耗。",
    },
    enabled = {
        ["en"] = "Enable Instant Corpse Removal",
        ["zh-cn"] = "启用尸体秒消失",
    },
    remove_regular = {
        ["en"] = "Remove Corpses: Regular Enemies",
        ["zh-cn"] = "小怪尸体秒消失",
    },
    remove_elite = {
        ["en"] = "Remove Corpses: Elites",
        ["zh-cn"] = "精英尸体秒消失",
    },
    remove_specialist = {
        ["en"] = "Remove Corpses: Specialists",
        ["zh-cn"] = "特感尸体秒消失",
    },
    remove_boss = {
        ["en"] = "Remove Corpses: Bosses",
        ["zh-cn"] = "Boss 尸体秒消失",
    },
    regular_delay = {
        ["en"] = "Corpse Removal Delay: Regular Enemies (seconds)",
        ["zh-cn"] = "小怪尸体消失延迟（秒）",
    },
    elite_delay = {
        ["en"] = "Corpse Removal Delay: Elites (seconds)",
        ["zh-cn"] = "精英尸体消失延迟（秒）",
    },
    specialist_delay = {
        ["en"] = "Corpse Removal Delay: Specialists (seconds)",
        ["zh-cn"] = "特感尸体消失延迟（秒）",
    },
    boss_delay = {
        ["en"] = "Corpse Removal Delay: Bosses (seconds)",
        ["zh-cn"] = "Boss 尸体消失延迟（秒）",
    },

    group_regular = {
        ["en"] = "Regular Enemy Corpses",
        ["zh-cn"] = "小怪尸体设置",
    },
    group_elite = {
        ["en"] = "Elite Corpses",
        ["zh-cn"] = "精英尸体设置",
    },
    group_specialist = {
        ["en"] = "Specialist Corpses",
        ["zh-cn"] = "特感尸体设置",
    },
    group_boss = {
        ["en"] = "Boss Corpses",
        ["zh-cn"] = "Boss 尸体设置",
    },
    group_x_marker = {
        ["en"] = "Kill Marker",
        ["zh-cn"] = "死亡标记图标",
    },
    x_marker_group_basic = {
        ["en"] = "Kill Marker: Basic Switches",
        ["zh-cn"] = "击杀标记：基础开关",
    },
    x_marker_group_colors = {
        ["en"] = "Kill Marker: Colors",
        ["zh-cn"] = "击杀标记：颜色设置",
    },
    x_marker_group_appearance = {
        ["en"] = "Kill Marker: Icon Style",
        ["zh-cn"] = "击杀标记：图标样式",
    },
    x_marker_duration = {
        ["en"] = "Kill Marker: Duration (seconds)",
        ["zh-cn"] = "击杀标记：持续时间（秒）",
    },
    x_marker_scale = {
        ["en"] = "Kill Marker: Size",
        ["zh-cn"] = "击杀标记：大小（缩放）",
    },
    x_marker_integer_switch = {
        ["en"] = "Integer Switch: Fixed size near and far",
        ["zh-cn"] = "整数开关：近远同大小",
    },
    x_marker_outline_thickness = {
        ["en"] = "Kill Marker: Outline Thickness",
        ["zh-cn"] = "击杀标记：描边粗细",
    },
    x_marker_outline_color = {
        ["en"] = "Kill Marker: Outline Color",
        ["zh-cn"] = "击杀标记：描边颜色",
    },
    x_marker_alpha = {
        ["en"] = "Kill Marker: Opacity (0-10)",
        ["zh-cn"] = "击杀标记：透明度（0-10）",
    },
    x_marker_height = {
        ["en"] = "Kill Marker: Height Offset",
        ["zh-cn"] = "击杀标记：高度偏移",
    },
    x_marker_only_self_kills = {
        ["en"] = "Kill Marker: Only My Kills",
        ["zh-cn"] = "击杀标记：仅自己击杀时显示",
    },

    x_marker_elite_color = {
        ["en"] = "Kill Marker: Elite Color",
        ["zh-cn"] = "击杀标记：精英颜色",
    },
    x_marker_specialist_color = {
        ["en"] = "Kill Marker: Specialist Color",
        ["zh-cn"] = "击杀标记：特感颜色",
    },
    x_marker_color_by_category = {
        ["en"] = "Kill Marker: Enable",
        ["zh-cn"] = "击杀标记：启用图标",
    },
    nocorpses_marker_icon_o = {
        ["en"] = "O Icon",
        ["zh-cn"] = "O图标",
    },

    nocorpses_marker_icon_x = {
        ["en"] = "X Icon",
        ["zh-cn"] = "X图标",
    },

    x_marker_icon_shape = {
        ["en"] = "Kill Marker: Icon",
        ["zh-cn"] = "击杀标记：图标",
    },
}

local function _apply_language_aliases(entry)
    if type(entry) ~= "table" then
        return
    end

    local en = entry["en"]
    if en ~= nil then
        entry["en-us"] = entry["en-us"] or en
        entry["en-gb"] = entry["en-gb"] or en
        entry["en-au"] = entry["en-au"] or en
        entry["en-ca"] = entry["en-ca"] or en
        entry["english"] = entry["english"] or en
    end

    local zhc = entry["zh-cn"]
    if zhc ~= nil then
        entry["zh"] = entry["zh"] or zhc
        entry["zh-hans"] = entry["zh-hans"] or zhc
        entry["zh-sg"] = entry["zh-sg"] or zhc
        entry["chinese"] = entry["chinese"] or zhc
    end
end

for _, entry in pairs(loc) do
    _apply_language_aliases(entry)
end

for _, name in ipairs(Color.list) do
    local c = Color[name](255, true)
    local text = string.format("{#color(%s,%s,%s)}%s{#reset()}", c[2], c[3], c[4], string.gsub(name, "_", " "))

    loc[name] = loc[name] or {}
    loc[name].en = text

    _apply_language_aliases(loc[name])
end

return loc
