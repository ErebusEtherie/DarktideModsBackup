local mod = get_mod("ParticlePicker")

local function toggle(id, default)
    return {
        setting_id = id,
        title = id,
        type = "checkbox",
        default_value = default,
        tooltip = id .. "_tooltip",
    }
end

-- 圈颜色 RGB 拉条（v2.6.0，v2.6.1 修标题）：每个颜色一个子分组
-- （分组标题用本地化键 id，显示友好名），内含 R/G/B 三条 0~255 数值
-- 拉条。拉条标题共用 rgb_red/green/blue_title 三条本地化（否则 DMF
-- 找不到键会把原始 setting_id 变量名直接显示出来——v2.6.0 的教训），
-- tooltip 复用基础色的 id_tooltip。numeric 自带滑条旁显示数值、拖动
-- 即时生效（样式同 CustomDamageNumbers 的颜色拉条）。
-- 注意：调用处必须逐条写字面量 id（评审脚本按文本正则解析），不用循环。
local function color_rgb(id, default_rgb)
    local function slider(ch, title_key, default)
        return {
            setting_id    = id .. "_" .. ch,
            title         = title_key,
            type          = "numeric",
            default_value = default,
            tooltip       = id .. "_tooltip",
            range         = { 0, 255 },
            decimals_number = 0,
        }
    end
    return {
        setting_id = id .. "_grp",
        title      = id,
        type       = "group",
        sub_widgets = {
            slider("r", "rgb_red_title",   default_rgb[1]),
            slider("g", "rgb_green_title", default_rgb[2]),
            slider("b", "rgb_blue_title",  default_rgb[3]),
        },
    }
end

-- 替换式下拉（）：把某一类特效换成另一种画法。三条硬约束，别省：
-- options 至少两项 —— 少于 2 项 DMF 直接 throw_error，整个 mod 会从
-- 设置菜单消失、主脚本连带不加载；
-- 每个 option 的 text 是本地化键不是显示文本 —— 键缺失时 DMF 会把
-- 原始字符串直接显示给玩家（满屏变量名那次的教训）；
-- 调用处把选项逐条写成字面量（评审脚本按文本正则解析，）。
local function dropdown(id, default, opts)
    local options = {}
    for i = 1, #opts do
        options[i] = { text = opts[i][1], value = opts[i][2] }
    end
    return {
        setting_id    = id,
        title         = id,
        type          = "dropdown",
        default_value = default,
        tooltip       = id .. "_tooltip",
        options       = options,
    }
end

local function group(id)
    return {
        setting_id = id,
        title = id,
        type = "group",
        sub_widgets = {},
    }
end

-- ---------------------------------------------------------------------------
-- 语义：隐藏类开关【开 = 保留（默认）】【关 = 隐藏】；
-- 替换类开关（*_to_circle / circle_*）：见各自 tooltip。
-- 开关默认值的设计原则：画面与原版一致，仅两个「明确要求要替换」
-- 的开关（关闭烟雾 / 关闭圆盾）默认开启替换。
-- ---------------------------------------------------------------------------

local g_corpses = group("g_corpses")
g_corpses.sub_widgets = {
-- 强制项：开 = 尸体死亡瞬间清除（最高权限，凌驾于任何「减少数量」类设置）。
-- 默认关 = 原版。与其它 hide_ 开关语义相反，属于 opt-in 功能开关
-- （opt-in 功能开关，与「特效替换」组里那几项同类）
    toggle("corpse_force_remove", false),
}

local g_diag = group("g_diag")
g_diag.sub_widgets = {
    toggle("probe_mode", false),
}

local g_explosion = group("g_explosion")
g_explosion.sub_widgets = {
    toggle("hide_explosion_grenade", true),
    toggle("hide_explosion_force", true),
    toggle("hide_explosion_plasma", true),
    toggle("hide_explosion_barrel", true),
    toggle("hide_explosion_bolter", true),
    toggle("hide_death_bursts", true),
    toggle("hide_broker_boom", true),
    toggle("hide_arc_grenade", true),
    toggle("hide_shock_mine", true),
    toggle("hide_dog_arc", true),
}

local g_ogryn = group("g_ogryn")
g_ogryn.sub_widgets = {
    toggle("hide_ogryn_launcher", true),
    toggle("hide_ogryn_gauntlet", true),
    toggle("hide_ogryn_nuke", true),
}

local g_fire = group("g_fire")
g_fire.sub_widgets = {
-- v2.6.4：地面火焰拆为「持续地面火区」与「燃烧弹爆开火焰动画」两个开关，
-- 消除此前与 circle_flamer_ground 的重复控制。
    toggle("hide_fire_ground", true),
    toggle("hide_fire_grenade", true),
-- 灼热手雷独立开关（Nexus 请求）
    toggle("hide_immolation", true),
-- 火兵四开关：喷火锥（路径提示）/ 地面火（液体+残火）× 两阵营
    toggle("flamer_cone_renegade", true),
    toggle("flamer_cone_cultist", true),
    toggle("flamer_ground_renegade", true),
    toggle("flamer_ground_cultist", true),
-- v2.5.0 ：默认改为关（隐藏）——玩家明确要求消掉自己喷火枪的火焰。
    toggle("hide_flamer_player", false),
    toggle("hide_fire_staff", true),
    toggle("hide_fire_staff_charge", true),
    toggle("hide_burning_dot", true),
-- ：火兵液体渲染（毒火兵地面绿火 / 普通火兵地面火）。默认开=保留液体渲染；
-- 关=隐藏液体视觉（配 circle_flamer_ground 红圈提示范围）。
}

-- 随身火焰 / 炼钢厂环境火焰（玩家 2026-09-18 报：炼钢厂系列地图开局，
-- 队友身上冒出巨大火焰遮挡视野）。两个开关方向不同、故意分开，便于二分定位：
-- hide_foundry_env_fire = 世界空间环境火焰（走通用抑制，安全）
-- hide_carried_flamer = 挂在单位上、跟着人走的火焰（走隐形路径，见主 lua
-- 的 MOUNTED_INVIS_GROUPS —— 绝不能换名重定向，
-- 链接式粒子换名会渲染成黑色雾团，）
-- 默认均为 true = 保留（与原版一致），玩家自己关掉才隐藏。
local g_foundry = group("g_foundry")
g_foundry.sub_widgets = {
    toggle("hide_foundry_env_fire", true),
    toggle("hide_carried_flamer", true),
-- 临时诊断用：按关键词把所有火焰类粒子都走「原位隐形」通道。
-- 目的是二分确认「玩家看到的那颗直冲天际的火柱」到底是不是火焰类 ——
-- 若它消失了就说明是，再用火焰追踪探针抓真名做精准开关。
-- ⚠ 命中面很宽（含地图火焰），只在排查期间关掉，事后请开回来。
    toggle("hide_all_fire", true),
}

local g_toxin = group("g_toxin")
g_toxin.sub_widgets = {
    toggle("hide_gas_grenade", true),
    toggle("hide_toxin_poison", true),
    toggle("hide_chem_grenade", true),
}

local g_nurgle = group("g_nurgle")
g_nurgle.sub_widgets = {
    toggle("hide_nurgle_fx", true),
    toggle("hide_rotten_armor", true),
}

local g_sniper = group("g_sniper")
g_sniper.sub_widgets = {
    toggle("hide_sniper_lasers", true),
}

local g_psyker = group("g_psyker")
g_psyker.sub_widgets = {
    toggle("hide_staff_charge", true),
    toggle("hide_staff_projectile", true),
    toggle("hide_staff_impact", true),
    toggle("hide_psyker_smite", true),
    toggle("hide_psyker_venting", true),
    toggle("hide_psyker_souls", true),
    toggle("hide_psyker_writhe", true),
    toggle("hide_psyker_shield", true),
}

local g_screen = group("g_screen")
g_screen.sub_widgets = {
    toggle("hide_screen_corruption", true),
    toggle("hide_screen_stimm", true),
    toggle("hide_screen_rage", true),
    toggle("hide_screen_veteran", true),
    toggle("hide_screen_other", true),
}

local g_blood = group("g_blood")
g_blood.sub_widgets = {
    toggle("hide_blood_splatter", true),
    toggle("hide_gibs", true),
    toggle("hide_poxwalker_fx", true),
}

local g_gunfire = group("g_gunfire")
g_gunfire.sub_widgets = {
    toggle("hide_plasma_impact", true),
    toggle("hide_helbore_charge", true),
    toggle("hide_shock_maul", true),
    toggle("hide_muzzle_flash", true),
    toggle("hide_beams", true),
    toggle("hide_smoke_trails", true),
    toggle("hide_shell_casings", true),
}

local g_enemy = group("g_enemy")
g_enemy.sub_widgets = {
    toggle("hide_enemy_glow_eyes", true),
    toggle("hide_enemy_buffs", true),
    toggle("hide_enemy_burning", true),
    toggle("hide_enemy_warpfire", true),
    toggle("hide_enemy_bleeding", true),
    toggle("hide_netgunner", true),
    toggle("keep_enemy_tracers", true),
    toggle("hide_charger_streaks", true),
    toggle("hide_daemonhost_fx", true),
}

local g_player = group("g_player")
g_player.sub_widgets = {
    toggle("hide_player_netted", true),
    toggle("hide_player_buffs", true),
}

local g_ambient = group("g_ambient")
g_ambient.sub_widgets = {
    toggle("hide_ambient_fog", true),
    toggle("hide_dustmites", true),
    toggle("hide_braziers", true),
    toggle("hide_cooling_snow", true),
    toggle("hide_sparks_fuse", true),
    toggle("hide_footstep_dust", true),
}

local g_impacts = group("g_impacts")
g_impacts.sub_widgets = {
    toggle("hide_impact_surfaces", true),
    toggle("hide_impact_penetration", true),
}

local g_smoke = group("g_smoke")
g_smoke.sub_widgets = {
-- 圈与雾环互相独立、可同时开（已确认）：
-- 圈标半径、雾环给质感，两件事不冲突。雾环在「特效替换」组。
    toggle("smoke_to_circle", true),
}

-- 特效替换：把某一类特效换成另一种画法，统一归在这一组
-- （玩家：「再把这些特效替换的全部放一起，因为这个是统一特效替换的」）。
-- 和「隐藏」类开关是两回事：这里换的是画法，那边是藏不藏。
local g_replace = group("g_replace")
g_replace.sub_widgets = {
    dropdown("gas_low_vfx", "off", {
        { "gas_low_off",          "off" },
        { "gas_low_ground_cloud", "ground_cloud" },
        { "gas_low_green_fire",   "green_fire" },
        { "gas_low_slime",        "slime" },
    }),
-- 默认 low_fire = v3.10.0 之前就有的低矮火（含毒火兵绿色分色），
-- 也就是「不改变现状」那一档
    dropdown("fire_low_vfx", "low_fire", {
        { "fire_low_default",       "low_fire" },
        { "fire_low_slime",         "slime" },
        { "fire_low_corruptor_goo", "corruptor_goo" },
        { "fire_low_nurgle_goo",    "nurgle_goo" },
        { "fire_low_gas_cloud",     "gas_cloud" },
    }),
-- 玩家火雷（狂信徒燃烧弹）：只控玩家自己丢的那颗，起爆火焰 +
-- 地面持续火 + 池边那圈火一起换。默认 keep = 完全不介入（与 v3.11.0
-- 逐字一致）。敌方火雷/火兵地面火/燃烧桶仍归上面那条 fire_low_vfx 管。
    dropdown("fire_nade_vfx", "keep", {
        { "fire_nade_keep",          "keep" },
        { "fire_nade_low_fire",      "low_fire" },
        { "fire_nade_slime",         "slime" },
        { "fire_nade_corruptor_goo", "corruptor_goo" },
        { "fire_nade_nurgle_goo",    "nurgle_goo" },
        { "fire_nade_gas_cloud",     "gas_cloud" },
    }),
    toggle("smoke_low_fog", false),
}

local g_circles = group("g_circles")
g_circles.sub_widgets = {
    toggle("circle_daemonhost", false),
    toggle("circle_daemonhost_aura", false),
    toggle("circle_poxburster", false),
    toggle("circle_barrel_explosive", false),
    toggle("circle_barrel_fire", false),
    toggle("circle_fire", false),
    toggle("circle_gas", false),
    toggle("circle_rotten", false),
    toggle("circle_tox", false),
    toggle("circle_corruption", false),
    toggle("circle_flamer_ground", true),
    toggle("circle_shield", true),
-- 地板杖打击范围圈：明确要求要的新功能，默认开（与 circle_shield 同理）
    toggle("circle_staff_aoe", true),
}
-- 圈颜色全部改为 RGB 拉条（R/G/B 各自 0~255），每个颜色三条拉条。
-- default 取原预设色的 0~255 值（见 lua 端 CIRCLE_COLORS / CIRCLE_MAP
-- 的 RGBA 注释）。评审脚本按文本解析 color_rgb("id", {...})，所以这里
-- 必须逐条写字面量、不用循环生成。
local _rgb_widgets = {
    color_rgb("circle_color_daemonhost",       { 178, 102, 255 }),  -- 紫罗兰（宿主唤醒范围）
    color_rgb("circle_color_daemonhost_aura",  { 153, 51, 217 }),  -- 紫（宿主光环·平时）
    color_rgb("circle_color_daemonhost_awake", { 255, 46, 31 }),  -- 红（宿主光环·醒来）
    color_rgb("circle_color_poxburster", { 104, 46, 41 }),  -- 红（自爆怪）
    color_rgb("circle_color_barrel_explosive", { 255, 46, 31 }),  -- 红（与火雷圈同色，按需求）
    color_rgb("circle_color_barrel_fire",      { 255, 46, 31 }),  -- 红（与火雷圈同色，按需求）
    color_rgb("circle_color_smoke",       { 158, 158, 153 }),  -- 灰白
    color_rgb("circle_color_shield",      { 51, 115, 255 }),  -- 蓝
    color_rgb("circle_color_flamer",      { 255, 46, 31 }),  -- 红（火兵地面火圈）
    color_rgb("circle_color_fire",        { 255, 46, 31 }),  -- 红（敌方火雷）
    color_rgb("circle_color_fire_player", { 255, 217, 0 }),  -- 黄（玩家火雷）
    color_rgb("circle_color_gas",         { 31, 230, 51 }),  -- 绿
    color_rgb("circle_color_rotten",      { 77, 204, 64 }),  -- 绿
    color_rgb("circle_color_tox",         { 255, 217, 0 }),  -- 黄
    color_rgb("circle_color_corruption",  { 153, 51, 217 }),  -- 紫
}
for _, _grp in ipairs(_rgb_widgets) do
    g_circles.sub_widgets[#g_circles.sub_widgets + 1] = _grp
end

return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    options = {
        widgets = {
            g_corpses,
            g_diag,
            g_explosion,
            g_ogryn,
            g_fire,
            g_foundry,
            g_toxin,
            g_nurgle,
            g_sniper,
            g_psyker,
            g_screen,
            g_blood,
            g_gunfire,
            g_enemy,
            g_player,
            g_ambient,
            g_impacts,
            g_smoke,
            g_replace,
            g_circles,
        },
    },
}
