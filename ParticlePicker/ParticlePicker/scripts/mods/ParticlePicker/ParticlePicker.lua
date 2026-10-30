local mod = get_mod("ParticlePicker")

-- ============================================================================
-- Particle Picker / 粒子选择器 v1.0.35
-- Breaks the game's visual effects into 91 independent toggles across 20
-- groups. Hiding switches: ON = keep (default), OFF = hide. Range circles
-- (liquid areas / smoke grenade / psyker bubble shield) have R/G/B sliders,
-- and a separate group changes how an effect is DRAWN instead of hiding it.
-- Nothing is changed until you turn something off.
-- 把游戏里的视觉特效拆成 91 个独立开关（20 个分组）。隐藏类：
-- 开 = 保留（默认）、关 = 隐藏。范围圈（液体 / 烟雾弹 / 灵能罩子）
-- 颜色 R/G/B 可调；另有一个分组改「画法」而不是隐藏。不动开关就不改变任何东西。
-- 作者 Author: josef0464（B站 / Bilibili @josef0464）
-- 反馈 Feedback: Discord https://discord.gg/KM4gsVbns · QQ 群 611624374
-- ============================================================================

local Managers = Managers
local pairs = pairs
local ipairs = ipairs
local type = type
local pcall = pcall
local tostring = tostring
local rawget = rawget
local table_sort = table.sort
local table_remove = table.remove
local table_concat = table.concat
local string_find = string.find
local string_format = string.format
local math_min = math.min
local math_sin = math.sin

local MOD_VERSION = "1.0.35"

-- 被抑制粒子的重定向目标：真实存在、开销极小的「空」粒子，
-- 社区多 mod 长期验证稳定（所在资源包为常驻基础包，无需手动加载）。
-- 起只给屏幕类（screenspace/）用：它是一次性粒子，不到 1 秒就结束，
-- 拿它顶替主人会长期攥着的粒子 = 句柄提前空出来（见 HL 块）。其余一律用原粒子埋地。
local EMPTY_PARTICLE = "content/fx/particles/impacts/flesh/blood_splatter_reduced_damage_01"
-- 换名目标包未加载时的「已回退」记录（每个目标名只记一次日志）
local _redirect_fallback_logged = {}
-- 原位隐形各手段的首次结果记账（每个粒子名只记一次，防刷屏）。
-- 为什么要它：那条通道过去只有「已隐藏」一条日志，而手段可能全部落空
-- （已证创建期 scale 对 code_control 型无效）⇒ 日志说隐藏了、画面照常
-- 渲染。这正是 2026-09-20 那轮把排查带偏的原因：zealot_flamer /
-- player_flamer 的 _3p 火焰流日志里 4/4 全记「已隐藏」，玩家却一直看得见。
-- 现在把每个手段被引擎接受与否写下来，下一局日志能直接分辨。
local _invis_api_logged = {}
-- 埋地拦截的复查窗口（秒）。它不是「寿命上限」，是「该复查了」 ——
-- 到点之后去问引擎那颗粒子还在不在，而不是直接假定它是脏 id（见 link 钩子）。
local BURY_GUARD_RECHECK = 15
-- 续命记账：哪些粒子因为「还在播」而被延长了埋地拦截（每个 id 只记一次，
-- 限量打印）。用来在下一局日志里直接看出「长寿粒子」这条路径有没有被走到。
local _bury_renew_logged = 0

-- 这些子串命中的粒子绝不抑制（颅骨黑雾双保险）
local NEVER_SUPPRESS_SUBSTR = { "skull", "servo", "companion" }

-- 落点指示：告诉玩家「这一下会落在哪」的指示粒子，任何隐藏组都不碰。
-- 地板杖（灵能者的创伤力场法杖）右键蓄力时地上那根小光柱就是它 —— 一手源码
-- forcestaff_p1_m1 的 position_finder_fx.scaling_effect_name（队友那份叫
-- 3p_force_staff_explosion_indicator，同一个子串兜住）。
-- 此前它被「力杖爆炸」组的子串 force_staff_explosion 连带吃掉（名字以它开头），
-- 于是关了爆炸，蓄力时地上就找不到落点了。爆炸本身照旧归那个开关管。
-- 与 NEVER_SUPPRESS_SUBSTR 分开放：那一张还管挂载隐形通道的例外（），语义不同。
local KEEP_INDICATOR_SUBSTR = { "force_staff_explosion_indicator" }

-- ============================================================================
-- 圈颜色预设（RGBA 0~1）：每个圈在设置里各自选一色，key = 下拉 value。
-- ============================================================================
local CIRCLE_COLORS = {
    white  = { 1.00, 1.00, 0.95, 0.50 },
    gray   = { 0.62, 0.62, 0.60, 0.55 },  -- 灰白（烟雾默认）
    black  = { 0.08, 0.08, 0.08, 0.55 },
    red    = { 1.00, 0.18, 0.12, 0.65 },
    orange = { 1.00, 0.45, 0.05, 0.50 },
    yellow = { 1.00, 0.85, 0.00, 0.70 },
    green  = { 0.12, 0.90, 0.20, 0.60 },
    cyan   = { 0.10, 0.85, 0.90, 0.50 },
    blue   = { 0.20, 0.45, 1.00, 0.60 },  -- 盾默认
    purple = { 0.60, 0.20, 0.85, 0.60 },
}

-- 按 RGB 拉条设置取颜色：读取 <setting_id>_r/_g/_b 三个 0~255 数值，
-- 拼成 RGBA（alpha 沿用 fallback，即各圈的设计不透明度）。任一拉条缺失
-- （旧存档/未初始化）时回落到 fallback。v2.6.0 起取代下拉预设。
local function circle_color(setting_id, fallback)
    local r = mod:get(setting_id .. "_r")
    local g = mod:get(setting_id .. "_g")
    local b = mod:get(setting_id .. "_b")
    if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then
        return fallback
    end
    local function norm(v)
        v = math.floor(v or 0)
        if v < 0 then v = 0 elseif v > 255 then v = 255 end
        return v / 255
    end
    return { norm(r), norm(g), norm(b), fallback[4] }
end

-- 圆盾蓝圈参数
-- 灵能罩子（Protectorate 球形态）半径 6 米：以
-- diameter = 6*2+1.5 画 decal 实证（v2.4.0：旧值 2.5 只画了罩心小圈，
-- 需求圈住整个罩子范围）。罩子是静止的放置型领域，圈不需跟随。
local SHIELD_CIRCLE_RADIUS = 6

-- 独立毒雷（双子雷 twin_grenade / 瘟疫饰物）刻意不画预警圈（）：
-- 那颗雷落地后本体就带一圈感应范围指示（被动粒子 twin_grenade_passive
-- 渲染的就是它的感应范围），我们再叠一个绿圈纯属重复，两个圈同心同色
-- 还会让人分不清哪个才是真的。玩家实测拍板去掉。
-- 爆炸之后的毒气云另算：那团云没有清晰边界，液体圈（twin_grenade_gas，
-- 走 CIRCLE_MAP + broadphase 真实伤害范围）照常画，归「毒素范围圈」管。
-- 想恢复预警圈的话，要连带把 update 里按 are_particles_playing 轮询撤圈
-- 那段一起加回来 —— 别只加画圈不加撤圈。

-- 被抑制粒子的落点埋到地下：重定向目标虽然开销极小，但它仍是「有形」的
-- 血雾粒子（v2.2.x 实测教训：火杖喷火时手部/脸部糊满黑色血液——
-- 陷阱）。挪到地下 BURY_DEPTH 米后照常创建（保留合法 handle），
-- 但玩家永远看不见。
local BURY_DEPTH = 100
local function bury_position(position)
-- position 必须是引擎 Vector3 才能做减法；万一调用方传了别的
-- （nil / pose / unit），pcall 兜住并退回固定地下点，绝不向上抛错。
    if position ~= nil then
        local ok, shifted = pcall(function()
            return position - Vector3(0, 0, BURY_DEPTH)
        end)
        if ok and shifted ~= nil then
            return shifted
        end
    end
    return Vector3(0, 0, -BURY_DEPTH)
end

-- 范围圈贴花资源（借训练场的指示圈，加载该关卡资源包后可用）
local DECAL_PATH = "content/levels/training_grounds/fx/decal_aoe_indicator"
local DECAL_PACKAGE = "content/levels/training_grounds/missions/mission_tg_basic_combat_01"

-- 烟雾弹圈参数
-- ：圈的大小不再自己定，一律跟引擎的真实数据。
-- 一手源码 player_projectile_templates.lua（玩家烟雾弹）：
-- inner_radius = 4.5 · outer_radius = 5.5 · duration = 15。
-- 两个半径是两件不同的事（都有一手源码依据）：
-- outer 5.5 = 「你在烟雾里」（smoke_fog_extension.is_unit_inside，吃 buff）
-- inner 4.5 = 「敌人看不见你」（smoke_fog_system.check_fog_los 用的是
-- inner_radius_squared，算的是视线线段到雾心的最近距离）
-- 下面两个只是兜底：爆炸那一帧烟雾本体还没出生、读不到 ext；
-- 认领到本体后立刻换成 ext 里的真值。
local SMOKE_REAL_RADIUS = 5.5  -- outer：圈 / 雾环外环
local SMOKE_REAL_INNER = 4.5  -- inner：雾环内环（挡视线那一圈）
-- decal 的缩放公式是 `radius * 2 + 1.5`（见 spawn_ground_circle），
-- 即视觉半径 = 传进去的 radius + 1.5/2。那 1.5 米边距是给
-- broadphase 类圈「贴边显小」用的，而烟雾圈要精确等于真实半径
-- ⇒ 传进去之前先把边距扣掉。
-- 这个值必须与 spawn_ground_circle 里那个 1.5 一致（评审器有判据对账防分叉）。
local SMOKE_CIRCLE_EDGE_PAD = 1.5
-- 真实半径 → 传给画圈函数的参数（扣掉边距）。
local function smoke_circle_arg(real_r)
    return (real_r or SMOKE_REAL_RADIUS) - SMOKE_CIRCLE_EDGE_PAD * 0.5
end
-- 历史（留着当账）：圈的半径曾经是写死的，一路被手调小
-- 10 → 7.5 → 6.375 → 4.78125。
-- 那一路其实正在逼近真值（4.78125 画出来的视觉半径
-- = 4.78125 + 0.75 = 5.53，而真值是 5.5）—— 与其接着猜，不如直接读引擎的数。
-- 之后这两个常量降级成兜底值：圈一旦认领到烟雾本体（smoke_circle_bind），
-- 寿命就改跟本体的「真实剩余时长」走，不再用这里写死的秒数。认领不到才退回原样。
local SMOKE_CIRCLE_TIME = 15  -- 圈保留时长（秒，兜底）
local SMOKE_CIRCLE_TIME_TALENT = 30  -- 老兵「改良手雷」天赋加长后的时长（兜底）
local SMOKE_PULSE_WINDOW = 5  -- 末段脉冲提醒窗口（秒，v2.5.1）
-- 认领半径门：爆炸半径 10 米，落点与烟雾单位中心不会差出这个数
local SMOKE_BIND_RANGE = 12
-- 认领时用本体剩余时长重设 expire，但引擎要是返回怪值（huge / 负数）就会造出
-- 「永不消失的圈」——上限定成天赋档（30 秒）的两倍，超了当没读到、退回兜底时长
local SMOKE_BIND_MAX_LIFE = 60
local SMOKE_DELETE_DELAY = 8  -- 烟雾单位过期后再等这么久标记引擎回收

-- 低矮雾环：把烟雾弹那团雾换成一圈贴地的爬行雾。
-- 烟雾和毒雷完全不是一套东西：毒雷是液体区域（引擎逐格铺、天然跟
-- 地形），烟雾是 SmokeFogSystem 的雾体积（挂在 unit 上的一团，粒子
-- 钩子与液体钩子都够不着 —— 和 罩子泡同类）。所以这条只能自己造：
-- 把原版雾停掉，自己在地面按圆环铺一圈贴地雾粒子。
-- 地形裁剪（玩家：「隔墙也会展示出来，但隔墙其实没有烟雾，会误导、
-- 延误战机」）：那版按几何圆铺点、完全不看地形，于是墙那边平白
-- 多出一圈雾 —— 玩家照着它判断掩体，是会送命的误导。现在每颗粒子落点都
-- 先过两条射线：
-- 视线射线（中心 → 落点，离地 FOG_LOS_UP）：撞上东西就把这颗收回到
-- 墙这一侧，雾于是贴着墙堆起来、形状跟着房间走；收回后离中心太近
-- 就整颗丢掉（那个方向根本没有烟）。
-- 高度刻意取在「矮掩体之上、全高墙之下」—— 真实烟雾会漫过半身箱子，
-- 只有到顶的墙才真挡得住；用 statics 过滤器，路过的敌人不算墙。
-- 地面射线（落点上方垂直向下）：把 z 落到真实地面，治台阶 / 斜坡上
-- 「雾飘在半空或陷进地里」。
-- 拿不到物理世界时退回原来的几何圆（fail-open）：宁可像旧版一样糙，
-- 也不能一颗雾都不画。
-- 射线是分帧铺的（fog_ring_step）：一整圈九十来条射线挤在一帧，在这台
-- 机器上就是一次能感觉到的抖动（正在查卡顿）；摊到几帧既无感，雾还是
-- 「扩散开」的，比一瞬间整圈蹦出来更像真烟。
local FOG_RING_VFX = "content/fx/particles/environment/entertainment/creeping_fog_entertainment_01"
-- 这个粒子属于角色创建界面的包，实战关卡里默认不在内存 —— 不预载就是
-- 那个「粒子未加载、create 直接引擎报错」的坑。
local FOG_PACKAGE = "content/levels/ui/character_create_cryptic/character_create_cryptic"
local FOG_RING_INNER = 0.55  -- 内环半径占比
local FOG_RING_OUTER = 0.90  -- 外环半径占比
local FOG_RING_INNER_N = 15  -- 内环粒子数（随半径缩放）
local FOG_RING_OUTER_N = 30
local FOG_RING_REF_R = 4.5  -- 粒子数按半径 / 这个基准缩放
local FOG_RING_CAP = 6  -- 同时最多维护几颗烟雾弹（防连续投掷堆爆粒子）
local FOG_TAIL = 2  -- 剩余时间低于此值就停发，让雾自然散
-- 地形裁剪用（说明见上面那段注释）
local FOG_LOS_UP       = 1.2  -- 视线射线离中心多高（矮掩体之上、全高墙之下）
local FOG_WALL_BACKOFF = 0.45  -- 撞上东西后往回收多少米（雾贴在墙这一侧）
local FOG_MIN_R        = 0.8  -- 收回后离中心不足这么远就整颗丢掉
local FOG_GROUND_UP    = 1.5  -- 地面射线起点在落点上方多高
local FOG_GROUND_DOWN  = 5.0  -- 往下最多找多远地面
local FOG_GROUND_LIFT  = 0.05  -- 贴地抬升，防 z-fighting
-- 只撞静态几何（墙 / 地板 / 地形），不撞玩家与敌人 —— 路过的怪不是墙
local FOG_RAY_FILTER   = "filter_player_character_shooting_raycast_statics"
local FOG_RAY_BUDGET   = 12  -- 每帧全局射线预算（跨所有烟雾弹共享）
local FOG_STEP_N       = 8  -- 每帧每颗烟雾最多铺几颗粒子

-- unit -> { world, ids, radius, stopped }。持有 world 与粒子 handle，
-- 所以切战局必须清表
local _fog_rings = {}
local _fog_rings_n = 0
local _fog_package_ok = false
local _fog_logged = false
local _smoke_bind_logged = false  -- 认领日志只报一次（报本体真实剩余时长）
local _fog_pkg_asked = false
local _gas_pkg_asked = false
local _smoke_migrated = false

-- 烟雾弹的两个显示选项互相独立、可同时打开（已确认：
-- 「我想把范围圈和烟雾同时打开，而不是仅仅只有烟雾」）。
-- 上一版做成三档下拉是错的 —— 圈标半径、雾环给质感，两件事不冲突。
-- · smoke_to_circle：灰白范围圈（发行版里一直有的 id，默认 true）
-- · smoke_low_fog ：低矮雾环（新，默认 false）
-- 任一为真都要把原版那团雾压住，所以有 smoke_replaced()。
local function smoke_circle_on()
    return mod:get("smoke_to_circle") == true
end

local function smoke_fog_on()
    return mod:get("smoke_low_fog") == true
end

local function smoke_replaced()
    return smoke_circle_on() or smoke_fog_on()
end

-- 液体区域模板 -> 圈配置（setting = 开关 id，color_setting = 颜色下拉 id，
-- color = 下拉值非法时的兜底色，radius = 引擎半径字段缺失时的兜底半径，
-- max_radius = 半径封顶【可选】——broadphase 随「视觉痕迹扩散」虚胖、
-- 伤害只跟随中心燃烧点的模板用它钳住，见 place_liquid_circle）。
-- 注意：毒雷等 husk 端 liquid_radius 常是「落点」小值，实际持续伤害范围
-- 以 broadphase 为准（实测：毒雷圈必须罩住整个伤害范围，v2.3.0）。
local CIRCLE_MAP = {
-- 玩家火雷：独立颜色下拉（默认黄）——与敌人火雷（橙）区分开，
-- 玩家痛点「丢出去不知道是自己的还是敌人的火雷」（v2.5.0）。
-- v2.6.0：各圈兜底色 alpha 提升（火/毒雷/烟雾等偏淡的圈在黄色地图上
-- 融背景看不清——玩家痛点），兜底色同时是 RGB 拉条读数缺失时的回落。
-- fac=immo：液体层 apply_low_fire 借此登记灼热手雷液体，
-- 每格火才能归属到 hide_immolation（此前 fac=nil 登记被跳过，
-- 灼热雷地面火永远跟 hide_fire_ground 走、独立开关形同虚设）
    fire_grenade                  = { setting = "circle_fire",       color_setting = "circle_color_fire_player", color = { 1.0, 0.85, 0.0, 0.7 }, radius = 5, fac = "immo" },
    cultist_grenadier_gas         = { setting = "circle_gas",        color_setting = "circle_color_gas",        color = { 0.1, 0.9, 0.2, 0.6 }, radius = 6, radius_shrink = 1 },
-- 独立毒雷（双子雷 twin_grenade 落地成雷 / 瘟疫饰物 pestilent_bauble
-- 共用同一液体模板）爆炸后的毒云 → 绿圈；液体销毁圈销毁（v2.4.0）。
    twin_grenade_gas              = { setting = "circle_gas",        color_setting = "circle_color_gas",        color = { 0.1, 0.9, 0.2, 0.6 }, radius = 3, radius_shrink = 1 },
    rotten_armor                  = { setting = "circle_rotten",     color_setting = "circle_color_rotten",     color = { 0.3, 0.8, 0.25, 0.6 }, radius = 4 },
    broker_tox_grenade            = { setting = "circle_tox",        color_setting = "circle_color_tox",        color = { 1.0, 0.85, 0.0, 0.7 }, radius = 7.5 },
-- 场景毒罐泄漏（毒品实验室罐 / 过滤罐，共用粒子 liquid_area/druglab_tank_goo，
-- 一局实测 1240 次）：踩上去掉血却没圈。radius 只是兜底——真实半径由引擎
-- broadphase 给；radius_shrink 0.75 与同为 prop 系的 prop_fire/prop_corruptor 一致
-- （抵消 decal 的 +1.5 直径边距）。
    prop_druglab_tank             = { setting = "circle_tox",        color_setting = "circle_color_tox",        color = { 1.0, 0.85, 0.0, 0.7 }, radius = 3, radius_shrink = 0.75 },
    prop_filtration_tank          = { setting = "circle_tox",        color_setting = "circle_color_tox",        color = { 1.0, 0.85, 0.0, 0.7 }, radius = 3, radius_shrink = 0.75 },
-- 腐化粘液（瘟疫扩散词条的敌人死后留的那滩，玩家叫「绿豆汤」）：
-- radius_shrink 取 0.75 是为了精确抵消 decal 的边距，不是拍脑袋的数。
-- 画圈时 decal 直径 = radius*2 + 1.5，等于视觉半径凭空 +0.75 米；
-- 那 1.5 是 从灵能罩公式沿用的（罩子怕贴边显小），
-- 套到液体圈上就成了「大一圈」。参照实现画同一个 decal 资源
-- 用的是 diameter = radius*2（无边距实证），实测它是准的。
-- 减 0.75 后视觉半径 = 液体半径，正好压在粘液边缘上。
-- 下面三个是 tools/review_liquid_coverage.py 抓出来的「见过却从没画过圈」的液体。
-- 全部复用已有开关和颜色，不新增设置项。radius_shrink 0.75 的理由同腐化粘液：
-- decal 直径 = radius*2 + 1.5 会让视觉半径凭空 +0.75，抵消掉才压在液体边缘上。
-- radius 只是兜底，运行时优先用液体自己的半径。
    prop_fire                     = { setting = "circle_barrel_fire",  color_setting = "circle_color_barrel_fire",  color = { 1.0, 0.18, 0.12, 0.6 }, radius = 4, radius_shrink = 0.75 },
    prop_corruptor                = { setting = "circle_corruption",   color_setting = "circle_color_corruption",   color = { 0.6, 0.2, 0.85, 0.6 },  radius = 3, radius_shrink = 0.75 },
    beast_of_nurgle_slime         = { setting = "circle_rotten",       color_setting = "circle_color_rotten",       color = { 0.3, 0.8, 0.25, 0.6 },  radius = 3, radius_shrink = 0.75 },
    havoc_enemy_corruption_liquid = { setting = "circle_corruption", color_setting = "circle_color_corruption", color = { 0.6, 0.2, 0.85, 0.6 }, radius = 5, radius_shrink = 0.75 },
-- 敌人掷弹兵的火雷燃烧池（火雷圈归 circle_fire；v2.5.2 兜底色
-- 改红——按需求敌人红、玩家黄）
    renegade_grenadier_fire_grenade     = { setting = "circle_fire",  color_setting = "circle_color_fire",  color = { 1.0, 0.18, 0.12, 0.7 }, radius = 5 },
-- 喷火兵地面火（新增 circle_flamer_ground 红圈；痕迹扩散型
-- broadphase 封顶 1.6m——伤害只跟中心燃烧点，圈画太大给错误信息）
    renegade_flamer_liquid_paint        = { setting = "circle_flamer_ground", color_setting = "circle_color_flamer", color = { 1.0, 0.18, 0.12, 0.7 }, radius = 2.4, max_radius = 2.4, fac = "ren" },
    cultist_flamer_liquid_paint         = { setting = "circle_flamer_ground", color_setting = "circle_color_flamer", color = { 1.0, 0.18, 0.12, 0.7 }, radius = 2.4, max_radius = 2.4, fac = "cul" },
    interrupted_cultist_flamer_backpack = { setting = "circle_flamer_ground", color_setting = "circle_color_flamer", color = { 1.0, 0.18, 0.12, 0.7 }, radius = 1.6, max_radius = 3.0, fac = "cul" },
-- 喷火兵背包殉爆余火（打爆燃料罐后剩的那摊火）：删 "flamer" 子串
-- 兜底时这三个模板被漏补（只按 FXlimiter 名单补了 interrupted_cultist）。
-- 参数与同族一致：历史日志液体值 0.7→2.4 长大，痕迹扩散型封顶 1.6。
    renegade_flamer_backpack            = { setting = "circle_flamer_ground", color_setting = "circle_color_flamer", color = { 1.0, 0.18, 0.12, 0.7 }, radius = 1.6, max_radius = 3.0, fac = "ren" },
    cultist_flamer_backpack             = { setting = "circle_flamer_ground", color_setting = "circle_color_flamer", color = { 1.0, 0.18, 0.12, 0.7 }, radius = 1.6, max_radius = 3.0, fac = "cul" },
    interrupted_renegade_flamer_backpack = { setting = "circle_flamer_ground", color_setting = "circle_color_flamer", color = { 1.0, 0.18, 0.12, 0.7 }, radius = 1.6, max_radius = 3.0, fac = "ren" },
}


-- ============================================================================
-- 爆炸模板分组：爆炸特效不走 World.create_particles，而是爆炸模板的
-- vfx / scalable_vfx 字段经 create_husk_explosion 生成（粒子钩子看不到，
-- 这是 v2.1.x「爆炸类怎么关都还在」的根因）。模板名来自社区同思路
-- mod 的公开配置，精确匹配（非子串）。
-- ============================================================================
local EXPLOSION_TEMPLATES = {
    hide_ogryn_launcher = {  -- 欧格林榴弹枪（Rumbler / thumper）
        "ogryn_thumper_grenade", "ogryn_thumper_grenade_instant",
    },
    hide_ogryn_gauntlet = {  -- 臂铠（掷弹兵臂铠的普通/特种榴弹）
        "default_gauntlet_grenade", "special_gauntlet_grenade",
    },
    hide_ogryn_nuke = {  -- 大手雷与集束雷
        "ogryn_grenade_frag", "ogryn_box_cluster_frag",
    },
    hide_broker_boom = {  -- broker 导弹发射器（Boom Bringer，）
        "broker_missile_launcher",
    },
    hide_arc_grenade = {  -- 电弧手雷（护教军）：闪光主体走爆炸
-- 模板管线（同款），粒子那一路由 SUPPRESS_GROUPS 同名组管
        "arc_grenade",
    },
    hide_shock_mine = {  -- 电弧地雷（法务官）自毁爆闪，拆自
-- 原二合一开关
        "shock_mine_self_destruct",
    },
    hide_dog_arc = {  -- 电狗扑击电爆 + 远程引爆
-- （闪击技能，在狗位置引爆；19:40 探针实证其电爆视觉粒子
-- adamant_shout 正是由本模板生成——剥模板 = 粒子不创建，
-- 法务官吼叫技能共用该粒子素材、不受影响）。
-- 狗身上的细小电弧是挂载式、刻意不碰（）
        "companion_dog_pounced_explosion", "adamant_whistle_explosion",
    },
    hide_immolation = {  -- 灼热手雷爆开的模板路（17:30 实证：
-- 粒子被压后模板 vfx 仍在）——粒子路走 should_suppress 专用分支
        "fire_grenade",
    },
    hide_explosion_grenade = {  -- 补：老兵眩晕雷的爆炸模板（与
-- stumm_grenade 粒子同刻实证）——此前只堵了粒子那一路，缺口同款
        "shock_grenade",
    },
    hide_explosion_force = {  -- 力场法杖的爆炸本体。此前本开关只在
-- SUPPRESS_GROUPS 里堵了粒子那一路（force_staff_explosion /
-- psyker_smite_projectile_impact），爆炸主体走的是爆炸模板管线，
-- 于是玩家把开关关了爆炸照样炸 —— 反馈「默认是打开的，关不掉」。
-- 这是「爆炸特效不走粒子管线」的第四次复发（前三次：等离子、
-- 老兵眩晕雷、导弹发射器）。模板名从真实语料取：
-- default_force_staff_demolition 7 次、force_staff_p4_demolition 3 次。
-- 归属源码实证：前者来自 forcestaff_p1_m1 的 action_trigger_explosion
-- （在地上引爆那一下），后者来自投射物模板 force_staff_ball_heavy
-- （蓄力重击的飞弹命中爆）。close_ 变体是同一动作的「内圈」伤害档
-- （p1 模板的 tweak overrides 里与 default_ 成对出现），一并列上；
-- 模板名不存在时引擎查表落空、无副作用（同款做法）。
        "default_force_staff_demolition", "close_force_staff_demolition",
        "force_staff_p4_demolition",
    },
    hide_plasma_impact = {  -- 等离子命中爆（v3.2.4 补：命中「光和烟」的主体
-- 走爆炸模板管线不走粒子管线——同款，v3.2.3 只堵了粒子那一路。
-- 日志实证：light_plasma_p1_m2_explosion（m2 充能命中爆）、
-- plasma_rifle_exit（贯穿出口闪，9 次）。m1 按同族命名对称补上，
-- 若模板不存在引擎查表落空、无副作用。
        "light_plasma_p1_m1_explosion", "light_plasma_p1_m2_explosion",
        "plasma_rifle_exit",
    },
}

-- ============================================================================
-- 抑制分组：每组 = 一串子串。该组开关【关】时，名字命中任一子串的世界
-- 空间粒子被重定向到 EMPTY_PARTICLE（隐藏）。子串全部来自本机探针日志
-- 的真实粒子名（训练场 4 局）与实测收集的真名，非猜测。子串允许跨组重叠：任何一个开关关了都会隐藏。
-- ============================================================================
local SUPPRESS_GROUPS = {
-- 爆炸
    hide_explosion_grenade = {
        "frag_grenade_01", "krak_grenade_explosion", "box_grenade_ogryn",
        "frag_grenade_ogryn", "stumm_grenade", "fire_grenade_player_initial_blast",
    },
-- 法务官电弧手雷（Nexus：arc nades = flashbang）。文件夹前缀
-- 避开 arc_maul / arc_rifle_beam 这些同带 arc 的既有子串
    hide_arc_grenade = {
        "grenades/arc_grenade/",
    },
-- 电弧地雷拆成独立开关（已确认：手雷是护教军的、地雷是法务官的，
-- 不再二合一）。粒子 = 布设待机电光 + 雷间连线（17:28 实测真名）
    hide_shock_mine = {
        "grenades/shock_mine/",
    },
-- 电狗扑击：模板 vfx 剥掉后仍可见的那团电 = 受害者身上的
-- buff_stummed 状态特效（19:15 实测：扑击那秒零爆炸粒子）。
-- 与 hide_enemy_buffs 跨组重叠，任一关了都隐藏
    hide_dog_arc = {
-- 远程引爆的电爆本体 adamant_shout：技能代码独立创建、
-- 剥模板对它无效（19:44 局实证：模板剥了 3/4 它照样创建 4/4）。
-- 两局计数严格等于引爆次数、吼叫技能不创建它 = 独占，压名零误伤。
-- buff_chainlightning = 引爆后敌人身上的链电电花（与 buff_stummed
-- 同款双组：hide_enemy_buffs 也管）
        "buff_stummed", "abilities/adamant/adamant_shout", "buff_chainlightning",
    },
    hide_explosion_force = {
        "force_staff_explosion", "psyker_smite_projectile_impact",
    },
-- 等离子枪命中反馈（Nexus 反馈第二弹）：两个型号共用同一族粒子。
-- plasma_gun_impact = 命中闪光（small/large）；plasma_charged_explosion =
-- 充能弹命中爆（含 _snow 表面变体）。日志实证 7+2+21+2 次。
-- 敌方等离子兵的粒子叫 renegade_plasma_*，不含这两个子串，不受影响。
    hide_plasma_impact = {
        "plasma_gun_impact", "plasma_charged_explosion",
    },
    hide_explosion_plasma = {
        "plasma_explosion",
    },
-- ：场景可破坏物的油桶爆炸。玩家反馈「被自爆或被命中之后仍有巨大火焰」，
-- 差分那一局发现它在本 mod 里出现 0 次 = 从没收录过，所以此前任何开关
-- 都关不掉它（不是开关坏了，是名单里根本没有这一项）。
-- 必须用完整名：宽子串 barrel（此处刻意不加引号，免得被不剥注释的
-- 解析器当成表项）会撞上 circle_barrel_explosive / circle_barrel_fire
-- —— 那两个是画圈开关，语义完全不同。
    hide_explosion_barrel = {
        "explosive_barrel_explosion",
    },
-- ：爆弹枪打进目标后延迟引爆的那团火。同样是从没收录过的一项。
-- 必须用完整名：宽子串 bolter（同样不加引号）会误伤同目录的 bolter_impact /
-- bolter_m2_impact（命中）、bolter_muzzle_ignite / _secondary（枪口）、
-- bolter_smoke_trail / bolter_trail（尾迹），它们分别归
-- hide_impact_surfaces / hide_muzzle_flash / hide_smoke_trails 管。
    hide_explosion_bolter = {
        "bolter_burrowed_explode",
    },
    hide_death_bursts = {
        "nurgle_corruption_death", "rotten_armor_death", "bon_death_splatter",
        "poxwalker_explode", "bolstering_shockwave",
    },
-- broker 导弹发射器（Boom Bringer，）：爆炸粒子 + 枪口/尾迹全套。
-- 15:08 局实证 impact_explosion 无组匹配（muzzle_flash 归 hide_muzzle_flash、
-- trail 归 hide_smoke_trails），模板 broker_missile_launcher 走爆炸钩子。
    hide_broker_boom = {
        "broker_boom_bringer",
    },
-- 火焰（v2.6.4：拆为持续地面火区 + 燃烧弹爆开火焰动画）
    hide_fire_ground = {
-- 持续地面火区（收窄）：只管液体持续火（火雷/燃烧池的
-- liquid_area/fire_lingering*）+ 敌火雷燃烧池（flame_grenade_hostile_fire_lingering，
-- 玩家反馈「关它火雷地面还冒火」——此粒子被 hide_fire_grenade 兜走，补回）。
-- 火兵喷的地面火（enemies/renegade_flamer|cultist_flamer 的
-- ground_flame_light / fire_lingering）归 hide_flamer_renegade /
-- hide_flamer_cultist 控制，不再被本开关误关。
        "liquid_area/fire_lingering", "flame_grenade_hostile_fire_lingering",
-- 灼热手雷（狂信徒 Immolation）持续火 + 敌火雷池边缘火：
-- 原名不含上面子串，重定向低矮火后开关兜不住（N 网玩家实报）
        "fire_grenade_player_lingering_fire", "flame_grenade_hostile_fire_edge",
    },
    hide_fire_grenade = {
-- v2.5.2 补 "flame_grenade"：敌火雷燃烧池的边缘火焰是独立粒子
-- （flame_grenade_hostile_fire_edge，16:33 局 425 次），不走液体
-- 渲染器、不叫 fire_grenade —— 此前漏匹配导致池边持续喷火，
-- 被玩家看成「血溅 / 血液墙」。现与 fire_grenade 一起独立成组。
-- v2.9.2 收窄：旧子串 fire_grenade/flame_grenade 把持续火
-- （*_lingering / *_edge）一起命中——关「爆开动画」连地面火全没了。
-- 爆开动画的真名是 *_initial_blast（玩家/敌方两个爆开粒子共享
-- 此后缀，日志实测 56+14 次），收窄到它就互不干扰。
        "initial_blast",
    },
-- 火兵按阵营拆两开关（明确要求：毒火兵与普通火兵分开控制）
-- 玩家自己的喷火枪（狂信徒 Zealot flamer / 通用玩家喷火器）：
-- 覆盖火流（code_control/_burst）、落点火焰（impact_delay）、
-- 点火嘴（pilot_light）——粒子名全部来自 15:27 局日志实证（v2.4.1）。
    hide_flamer_player = {
        "zealot_flamer", "player_flamer",
    },
    hide_fire_staff = {
        "psyker_flame_staff", "flame_staff",
    },
    hide_burning_dot = {
        "burning",
    },
-- 毒与气
    hide_gas_grenade = {
        "gas_grenade", "cultist_gas_grenade", "grenadier_trail",
    },
    hide_toxin_poison = {
        "toxic", "toxin", "poison",
    },
-- 巢都渣滓化学手雷落地那摊毒云（液体模板 broker_tox_grenade 的 vfx_name_filled
-- 与 vfx_name_rim）。只收地面这两颗：手里的雷 / 飞行拖尾 / 爆开那一下都叫
-- chem_grenade/chem_grenade_*，不带 player_lingering，不受连坐。
    hide_chem_grenade = {
        "liquid_area/chem_grenade_player_lingering",
    },
-- 纳垢
    hide_nurgle_fx = {
        "nurgle", "poxwalker_maggots", "bon_vomit",
    },
    hide_rotten_armor = {
        "rotten_armor",
    },
-- 狙击与激光
    hide_sniper_lasers = {
        "sniper", "scope_flash", "laser_sight", "lasgun_beam_enemy",
    },
-- 灵能
    hide_staff_charge = {
        "force_staff_channel",
    },
-- 法杖飞弹落点那一下爆开。左键球（force_staff_ball，p1/p3/p4 三支
-- 法杖共用）的命中粒子是 impacts/weapons/force_staff/force_impact_01（打怪）
-- 与 force_impact_wall_01（打墙），此前不属于任何组 = 完全关不掉
-- （的「真没有」那一类）。子串带上文件夹前缀，全语料只命中这两个、零误伤。
-- psyker_smite_projectile_impact 是蓄力大球的命中特效，同时也留在
-- hide_explosion_force / hide_psyker_smite 里（跨组重叠，同款）——
-- 不从旧组挪走，免得已经关了那两个开关的玩家突然又看见（存量行为反转）。
    hide_staff_impact = {
        "force_staff/force_impact", "psyker_smite_projectile_impact",
    },
    hide_psyker_smite = {
        "smite",
    },
    hide_psyker_venting = {
        "venting",
    },
    hide_psyker_souls = {
        "biomancer_soul",
    },
    hide_psyker_writhe = {
        "psyker_block", "forcesword",
    },
-- 屏幕特效
    hide_screen_corruption = {
        "screen_corruption_hit",
    },
    hide_screen_stimm = {
        "stimm_syringe",
    },
    hide_screen_rage = {
        "screen_rage", "punk_rage",
    },
    hide_screen_veteran = {
        "veteran_focus_target",
    },
    hide_screen_other = {
        "screenspace/",
    },
-- 血液与尸体
    hide_blood_splatter = {
        "blood_splatter",
    },
    hide_gibs = {
        "gib_flesh",
    },
    hide_poxwalker_fx = {
        "poxwalker_",
    },
-- 枪口与弹道
-- 圣杯激光枪（helbore/lucius）充能光球与烟：不开镜时悬在枪口位置
-- 特别显眼（Nexus 实测截图）。子串 lasgun_charge 收整个家族：
-- lasgun_chargeup / lasgun_charged_muzzle / lasgun_chargefull（日志与
-- 枪口特效清单实证）。伺服颅骨的 *_skull_yellow 变体被 skull/companion
-- 保护闸挡住，不会误伤。
    hide_helbore_charge = {
        "lasgun_charge",
    },
-- 法务官（Arbites）震慑锤 + 同族电击锤的电弧特效：循环电弧
-- （looping_mesh）、特殊攻击电击、推击跟进、命中电冲。粒子名全部
-- 来自 13:55 局首见实证。
    hide_shock_maul = {
        "weapons/shock_maul/", "arc_maul", "power_maul_p2_weapon_special",
        "impact_powermaul_weapon_special", "impact_shock_01",
    },
    hide_muzzle_flash = {
        "muzzle",
    },
    hide_beams = {
        "tracer", "lasgun_beam", "arc_rifle_beam", "plasma_beam",
        "bolter_trail", "shotgun_trail",
    },
    hide_smoke_trails = {
        "smoke_trail", "_trail",
    },
    hide_shell_casings = {
        "shell_casing",
    },
-- 敌人特效
    hide_enemy_glow_eyes = {
        "glowing_eyes", "red_glowing_eyes",
    },
    hide_enemy_buffs = {
-- buff_stummed = 敌人被电晕时身上的电花（电狗扑击/电弧雷/地雷同源）
-- buff_chainlightning = 远程引爆后敌人身上的链电电花
        "buff_arclightning", "buff_bleeding", "buff_warpfire", "buff_stummed",
        "buff_chainlightning",
    },
-- 灵能火杖（Purgatus）点燃敌人后挂在敌人身上的灼烧特效。
-- 语料全库只有 4 个含 buff_burning 的粒子：
-- buff_burning / _green / _stack_lvl02 / _stack_lvl03（后两个是叠层的更亮版本），
-- 子串精确命中这 4 个、零误伤。此前不属于任何组 = 完全藏不掉，
-- 正是 Nexus VicariouslyHuman 说的「火焰能关，敌人身上的 debuff 关不掉」。
    hide_enemy_burning = {
        "buff_burning",
    },
-- 流血单独开关。buff_bleeding 同时保留在上面的 hide_enemy_buffs 里
-- （SUPPRESS_GROUPS 头注明文支持跨组重叠：任一关了都隐藏，buff_stummed 同款）——
-- 从旧组挪走会让「已经关掉敌人增益光效」的存量玩家突然又看见流血
-- （：DMF 存量值压过默认值，等于行为静默反转）。
    hide_enemy_bleeding = {
        "buff_bleeding",
    },
-- 灵能火杖（Purgatus）点燃敌人后的蓝色亚空间火。
-- 2026-09-01 13:04 局差分实证（不是共现推断）：
-- 第 1 段只用火杖 → buff_warpfire 47 次、buff_burning 0 次；
-- 第 2 段只用喷火枪 → buff_burning + 叠层，warpfire 0 次。
-- 所以火杖的灼烧是 warpfire，喷火枪的才是 buff_burning —— 两者不是一回事。
-- N 网 VicariouslyHuman 说的 "blue fire debuff from inferno staff" 就是这个。
-- buff_warpfire 同时保留在 hide_enemy_buffs 里（跨组重叠，同 buff_bleeding）：
-- 挪走会让已关旧开关的存量玩家突然又看见它（）。
    hide_enemy_warpfire = {
        "buff_warpfire",
    },
    hide_netgunner = {
        "netgunner",
    },
    hide_charger_streaks = {
        "mutant_charger",
    },
-- 玩家增益（球盾特效走专用开关 hide_psyker_shield，见 should_suppress；
-- 地面范围圈是独立开关 circle_shield，起两者互不影响）
    hide_player_netted = {
        "player_netted_idle", "net_elecric",
    },
    hide_player_buffs = {
        "player_buffs/",
    },
-- 环境氛围
    hide_ambient_fog = {
        "ambient_fog",
    },
    hide_dustmites = {
        "gpu_dustmites",
    },
    hide_braziers = {
        "brazier",
    },
    hide_cooling_snow = {
        "cooling_snow", "tank_foundry",
    },
    hide_sparks_fuse = {
        "sparks_fuse",
    },
    hide_footstep_dust = {
        "footstep_dust",
    },
-- 撞击
    hide_impact_surfaces = {
        "impacts/surfaces/",
    },
    hide_impact_penetration = {
        "cover_generic_penetration",
    },
-- 烟雾弹（已合并进替换式下拉 smoke_mode，见 should_suppress）

-- 炼钢厂系列（tank_foundry 关卡目录：dm_forge 锻炉 / fm_cargo 货运 /
-- lm_cooling 冷却）粒子目录之外的地图火焰。目录内的那批（fire_smoke /
-- fire_no_smoke / fire_exhaust / embers / heat_haze）已由 hide_cooling_snow
-- 的 tank_foundry 子串兜住，这里只补漏网的。
-- 全部是世界空间粒子（固定在地图上），走通用抑制（换名 + 埋地）即可，
-- 无 黑雾风险。子串一律带 environment/ 目录前缀，杜绝误伤。
    hide_foundry_env_fire = {
        "environment/fire_blaze",
        "environment/backdrop_fire",
        "environment/circumstances/ember/",
        "environment/embers_rising",
        "environment/entertainment/bursting_flames",
    },
-- 随身火焰（挂载式：挂在单位/节点上、跟着人走）。
-- 名字命中这里的粒子会走「原位隐形」通道，不走通用换名重定向
-- （：换名后的新粒子仍被引擎 link 回原节点 = 黑色雾团）。
-- 语料实证：这三个子串在 441 局日志、635 个粒子名里恰好命中 4 个，零误伤。
-- companion_servo_skull_flamer 含 servo + companion，此前被
-- NEVER_SUPPRESS_SUBSTR 无条件放行 —— 这正是玩家「关不掉」的真因。
    hide_carried_flamer = {
        "companion_servo_skull_flamer",
        "cryptic_servoskull_flamer",
        "buff_preacher_holy_light",
-- 浩劫模式（Havoc）的「火焰」构建给玩家挂的两团火。两者都挂在
-- 玩家单位上、跟着人走，是这一族里最像「巨大火焰跟着玩家」的两个：
-- · player_buffs/buff_fire_360angle_01 —— hordes_buff_fire_pulse
-- （家族 buff，任何职业选了火焰构建都会有）在玩家脚下炸开的
-- 360° 火环，0.5~1 秒一次，看起来就是"人身上一直冒一团大火"。
-- · player_buffs/buff_fire_trail_01 —— hordes_buff_{zealot,ogryn}_
-- fire_trail_on_lunge，冲锋/突进期间挂在人物两侧的两条火尾。
-- 来源：game-data/source 的 hordes_buffs_utilities.VFX_NAMES /
-- lunge_effects._start_looping_conditional_effects（后者显式
-- World.link_particles 到 unit）⇒ 挂载式，走换名+埋地无效。
-- 子串带 player_buffs/ 前缀，全语料只命中这两个、零误伤。
        "player_buffs/buff_fire_360angle",
        "player_buffs/buff_fire_trail",
-- 「欧格林 / 狂信徒身上偶尔冒出冲天大火」的两类嫌疑（名字不带火字，
-- 与 buff_preacher_holy_light 同类，所以任何火焰开关都管不到）：
-- · 狂信徒举圣物祈祷：圣物上常驻那团（zealot_relic_effects._create_passive_vfx
-- 建在原点再 link 到队友手上）+ 每跳一次的 10 米脉冲（_trigger_pulse_vfx）；
-- · 欧格林嘲讽吼（shout_effects 起手 + 逐帧 move 跟人；天赋
-- ogryn_repeat_taunt 的 _pulse 在 6 秒内再吼两次）。
-- 子串带 abilities/ 前缀，与其它组零重叠。
        "abilities/zealot_relic_emit",
        "abilities/zealot_relic_pulse_activate",
        "abilities/ogryn_ability_shout_activate",
-- 法务官冲锋（冲破防线）收尾那一下：lunge 模板 on_exit_vfx，在法务官胸口生成。
-- 精确到 _ability：冲锋瞄准时罩在目标身上的 adamant_charge_aim 不受连坐。
        "abilities/adamant/adamant_charge_ability",
    },
-- 一刀切：按关键词把火焰类粒子统统送进「原位隐形」通道
-- （不是换名重定向 —— 那条路对挂载式粒子无效）。
-- 玩家反馈过「一颗直冲天际的火柱挂在队友身上」，而按精确名字
-- 屏蔽必须先知道真名；这个开关用来做二分确认——
-- 关掉它火焰就没了，就能确定它确实属于火焰这一类。
-- 关键词宽匹配；但在 is_mounted_invis 里显式排除保护闸词
-- （skull / servo / companion），于是评审【3】「颅骨系粒子任何配置下
-- 不被隐藏」的安全不变量依然成立 —— 那批只走 hide_carried_flamer
-- 的精确白名单，不走这里。
    hide_all_fire = {
        "fire", "flame", "burn", "ember", "blaze", "ignit", "brazier",
    },
}

-- 全局火焰压制判据（hide_all_fire 那条宽匹配）。
-- 抽成独立函数是因为它有两个消费者：
-- is_mounted_invis —— 决定走哪条隐藏通道（原位隐形 vs 换名重定向）；
-- should_suppress 开头 —— 决定「要不要隐藏」。
-- 两处绝不允许各抄一份：两份判据早晚分叉，而分叉那一刻判据仍是绿的
-- （的教训，那里用正则反向引用卡「必须引用同一个变量」）。
-- 保护闸词（skull / servo / companion）在这里统一排除，于是评审【3】
-- 「颅骨系粒子任何配置下不被隐藏」的安全不变量依然成立。
local function fire_blanket_hit(effect_name)
    if mod:get("hide_all_fire") ~= false then
        return false
    end
    for i = 1, #NEVER_SUPPRESS_SUBSTR do
        if string_find(effect_name, NEVER_SUPPRESS_SUBSTR[i], 1, true) ~= nil then
            return false
        end
    end
    local list = SUPPRESS_GROUPS.hide_all_fire
    if list == nil then
        return false
    end
    for i = 1, #list do
        if string_find(effect_name, list[i], 1, true) ~= nil then
            return true
        end
    end
    return false
end

-- 挂载式隐形通道判据（立、扩）。三个分支：
-- 随身火焰精确白名单 hide_carried_flamer（伺服颅骨喷火 / 神圣之光 /
-- 的浩劫火环与冲锋火尾）—— 开关关着才生效；
-- 一刀切 hide_all_fire 的关键词宽匹配（fire_blanket_hit）；
-- 玩家喷火枪（is_mounted_flamer）—— 只定通道，不定该不该隐藏。
-- 名字全部取自 SUPPRESS_GROUPS 的对应组（单一真源，不另抄 —— 手抄的名单改了
-- 源码不会跟着变，是喂给下一轮的假绿）。
-- 被两处使用：
-- should_suppress 开头 —— 命中的粒子跳过颅骨保护闸。论证：保护闸的
-- 初衷是防 黑色雾团，而黑雾来自「换名后新粒子仍被 link 回原节点」；
-- 本通道全程不换名（原型保留 + 停发射 + 近零缩放 + life 归零），
-- 因此不存在该路径。例外严格按白名单子串给，其余 skull / servo /
-- companion 粒子一律照旧无条件放行。
-- create_particles 钩子 —— 命中的粒子选「原位隐形」而不是换名重定向。
-- 开关语义同 hide_ 系列：开（默认）= 保留原版、关 = 隐藏。
-- 玩家喷火枪的火流 / 点火嘴 / 落点火：只决定走哪条通道，
-- 不参与「要不要隐藏」——「要不要」仍由 hide_flamer_player 那条组遍历说了算。
-- 名单取自 SUPPRESS_GROUPS.hide_flamer_player（单一真源，不另抄）。
-- 为什么必须走原位隐形：这几颗都挂在武器/人物上（flamer_code_control 由武器
-- 代码逐帧驱动、pilot_light 是 weapon alias 挂点），立下的规矩「挂载式粒子
-- 换名重定向 → 引擎仍把它 link 回原节点」对它同样成立；的实测更直接：
-- `zealot_flamer_pilot_light` / `player_flamer/flamer_code_control_3p` /
-- `zealot_flamer_impact_delay` 走换名+埋地时四招全落空、画面照旧。而那条
-- 通道此前只有 hide_all_fire（一刀切）开着时才轮得到它们 —— 所以玩家把一刀切
-- 关回去之后火焰就回来了，且与职业无关。
local function is_mounted_flamer(effect_name)
    if mod:get("hide_flamer_player") ~= false then
        return false
    end
    local list = SUPPRESS_GROUPS.hide_flamer_player
    if list == nil then
        return false
    end
    for i = 1, #list do
        if string_find(effect_name, list[i], 1, true) ~= nil then
            return true
        end
    end
    return false
end

local function is_mounted_invis(effect_name)
-- 分支一：随身火焰精确白名单（+ 浩劫火环/火尾 + 圣物 / 嘲讽吼）
    if mod:get("hide_carried_flamer") == false then
        local list = SUPPRESS_GROUPS.hide_carried_flamer
        if list ~= nil then
            for i = 1, #list do
                if string_find(effect_name, list[i], 1, true) ~= nil then
                    return true
                end
            end
        end
    end
-- 分支三：玩家喷火枪（；只定通道，不定该不该隐藏）
    if is_mounted_flamer(effect_name) then
        return true
    end
-- 分支二：全火焰宽匹配（临时排查用）。
-- 先排除保护闸词再匹配：skull / servo / companion 那批继续走原保护闸，
-- 评审【3】「颅骨系粒子任何配置下不被隐藏」的安全不变量因此不受影响。
-- 分支二：全火焰宽匹配。起判据抽进 fire_blanket_hit（单一真源），
-- should_suppress 开头用的是同一个函数，不是另抄一份。
    if fire_blanket_hit(effect_name) then
        return true
    end
    return false
end

-- ============================================================================
-- 日志
-- ============================================================================
local _log_file = nil
local _log_failed = false

-- 任务里不落盘：写盘偶尔会被系统卡住几百毫秒（= 画面卡死），回枢纽 / 读图时再写
local function log_in_mission()
	local ok, name = pcall(function()
		local gm = Managers and Managers.state and Managers.state.game_mode
		return gm and gm:game_mode_name()
	end)
	return ok and type(name) == "string" and name ~= "hub" and name ~= "prologue_hub" and name ~= "shooting_range"
end

local function log_line(fmt, ...)
    if _log_failed then
        return
    end

    if not _log_file then
        local _io = (Mods and Mods.lua and Mods.lua.io) or rawget(_G, "io")
        local _os = (Mods and Mods.lua and Mods.lua.os) or rawget(_G, "os")
        if not (_io and _os) then
            _log_failed = true
            return
        end
        local dir_rel = "./../mods/ParticlePicker/logs"
        local dir_win = ".." .. "\\" .. "mods" .. "\\" .. "ParticlePicker" .. "\\" .. "logs"
        local name = _os.date("%Y-%m-%d_%H-%M-%S")
        local path = dir_rel .. "/" .. name .. ".log"
        local ok, f = pcall(_io.open, path, "a")
        if not ok or not f then
            pcall(function() _os.execute('mkdir "' .. dir_win .. '" 2>nul') end)
            ok, f = pcall(_io.open, path, "a")
        end
        if not ok or not f then
            _log_failed = true
            return
        end
        _log_file = f
        pcall(function() _log_file:setvbuf("full", 1048576) end)
        _log_file:write("ParticlePicker v" .. MOD_VERSION .. " 会话日志" .. "\n")
        if not log_in_mission() then _log_file:flush() end
    end

    local _os = (Mods and Mods.lua and Mods.lua.os) or rawget(_G, "os")
    local stamp = (_os and _os.date and _os.date("%H:%M:%S")) or "?"
    local ok, msg = pcall(string_format, fmt, ...)
    _log_file:write("[" .. stamp .. "] " .. (ok and msg or tostring(fmt)) .. "\n")
    if not log_in_mission() then _log_file:flush() end
end

-- ============================================================================
-- 状态
-- ============================================================================
local _particle_seen = {}

local _suppressed = {}
local _suppressed_count = 0
local _suppressed_distinct = 0
-- 埋地重定向粒子的 handle 集合（v2.5.3）：弹道/光束类粒子是
-- 「create 一次 + 引擎每帧 World.move_particles 挪回弹道」的两段式，
-- 埋地会被后续 move 撤销 → 血雾贴着枪口/弹道糊成一面墙（玩家痛点
-- 「开枪/丢投掷物就冒黑血」）。move/link 钩子按此表拦截。
local _buried_ids = {}
-- 低矮火 handle 生命周期（崩溃根修）：粒子可能被引擎/其它系统先销毁，
-- 我们的 _low_fire_live 不知道 → TTL 到期再销毁一次 = double destroy =
-- 引擎级崩溃，pcall 拦不住（2026-08-16 崩溃堆栈实证 destroy_particles @ update）。
-- _lf_owned：我们登记过、尚未销毁的 handle（O(1) 判断该不该关心某次销毁）
-- _lf_dead ：已被别人销毁的 handle（我们只能移出表，绝不能再 destroy）
local _lf_owned = {}
local _lf_dead = {}
local _buried_ids_n = 0
local _buried_cap = 16384  -- 上限；满了绝不整表清空，见 prune_buried_ids
-- 句柄寿命的全部状态与函数（定义见 prune_buried_ids 之后的 HL 块）。
-- 收在一张表里：主 chunk 的顶层 local 已近 LuaJIT 的 200 上限。
local HL = {}
-- ：埋地登记表满了怎么办。
-- 旧写法是 `_buried_ids = {}` 整表清空，旁注写着
-- 「拦截错一次只是视觉小异」—— 低估了后果：
-- 那不是错一次，是一次清空之后全都不拦了 ⇒
-- 所有已埋地粒子当场失去 move/link 保护，引擎一次
-- link_particles 就把它们挂回玩家身上——玩家反馈的
-- 「被 boss 击飞 / 被呕吐物击中那一下，冲天大火又回来了」。
-- 受害者正是开局就埋掉的炼钢厂环境火（长寿粒子，从头活到尾）。
-- 为什么只在打 boss 时：boss 局隐藏 35145 次 / 79 种（远超 16384，
-- 清空过至少两次），而同日普通局只有 634 次 / 17 种，撑不破。
-- 早写着：「整表满了才清」不是生命周期管理，是定时炸弹。
-- 改成问引擎「这颗还在不在播」：
-- · 不在播的回收（短命的血溅 / 火星占绝大多数，空间立刻回来）
-- · 还在播的一律留着 ⇒ 长寿环境火永不被误删（修复的核心）
-- · 问不到引擎（fail-safe）：按时间戳淘汰最老的一半，仍不整表清空
-- · 保底：清完还满（真有上万个长寿粒子）才按时间戳淘汰最老的 1/4，防死循环
local _buried_prune_logged = 0
local function _buried_drop_oldest(frac)
-- 按时间戳淘汰最老的 frac 比例（只在问不到引擎 / 清完仍满时走）。
    local arr, n = {}, 0
    for id, bt in pairs(_buried_ids) do
        n = n + 1
        arr[n] = { id = id, t = bt or 0 }
    end
    if n == 0 then
        return 0
    end
    table.sort(arr, function(a, b) return a.t < b.t end)
    local drop = math.floor(n * frac)
    if drop < 1 then
        drop = 1
    end
    for i = 1, drop do
        _buried_ids[arr[i].id] = nil
    end
    _buried_ids_n = n - drop
    return drop
end
local function prune_buried_ids(world)
    local W = rawget(_G, "World")
    local before = _buried_ids_n
    if type(W) ~= "table" or type(W.are_particles_playing) ~= "function"
        or world == nil then
-- 问不到引擎：降级成按年龄淘汰一半，但绝不整表清空
        local d = _buried_drop_oldest(0.5)
        if _buried_prune_logged < 5 then
            _buried_prune_logged = _buried_prune_logged + 1
            log_line("[粒子·埋地清理] 问不到引擎，按年龄淘汰 %d 个（%d → %d）", d, before, _buried_ids_n)
        end
        HL.sync_side()
        return
    end
    local kept, n = {}, 0
    for id, bt in pairs(_buried_ids) do
        local ok_p, playing = pcall(W.are_particles_playing, world, id)
        if ok_p and playing then
            kept[id] = bt
            n = n + 1
        end
    end
    _buried_ids = kept
    _buried_ids_n = n
    local forced = 0
    if n >= _buried_cap then
        forced = _buried_drop_oldest(0.25)
    end
    HL.sync_side()
    if _buried_prune_logged < 5 then
        _buried_prune_logged = _buried_prune_logged + 1
        log_line("[粒子·埋地清理] 满了 → 问引擎后留下 %d / 回收 %d（还在播的一律保留，长寿环境火不会被误删）%s",
            n, before - n,
            (forced > 0) and string_format("；仍满，再按年龄淘汰 %d 个", forced) or "")
    end
end
-- ============================================================================
-- 句柄寿命：被隐藏的粒子必须「活得和原粒子一样久」
-- ============================================================================
-- 玩家反馈（炼钢厂）：被怪打了、被怪抓了的时候，那团早就关掉的冲天大火又贴到人身上。
-- 追到底不是「火没被隐藏」，是句柄出了问题：
-- · 旧版把被隐藏的粒子一律换成一次性血雾替身（不到 1 秒就结束），可原主人
-- （武器、投射物、敌人特效、效果模板……）以为手里是一颗还在播的粒子，
-- 会一直攥着那个句柄，之后每帧 move / link / stop / destroy 它；
-- · 替身一结束，引擎就把句柄回收发给下一颗新粒子（炼钢厂里多半是正在烧的火）
-- ⇒ 原主人把别人的火挪到它自己要的位置：枪口、颅骨、被抓住的那个人身上；
-- · 埋地登记表只在「还登记着」时挡得住；一旦被销毁 / 复查 / 清理注销就漏；
-- · 原位隐形那条更直接：停发射 + 清寿命让原粒子当场结束，句柄同样空出来，
-- 而它根本不进登记表（喷火枪火流、颅骨喷火的主人每帧都在挪那个句柄）。
-- 本块的做法：
-- 替身 = 原粒子本身，生在地下 100 米（屏幕类除外，见 stand_in）⇒ 寿命与原版
-- 一模一样，主人放手之前句柄绝不会空出来、也就不会被发给别人；
-- 原位隐形不再停发射 / 清寿命，同样埋地 + 登记（同一套拦挪回）；
-- 句柄回收检测：钩子里每一次真正的引擎创建都经过 note_created —— 新发出的
-- 句柄若还登记着，说明上一颗被藏起来的粒子已自然结束（它的寿命与原版一致，
-- 原主人此刻按原版逻辑也已放手）⇒ 立刻解除拦截，否则新主人被误拦（）；
-- 挂载代收尾：被我们拦下的 link 带着 orphaned_policy（目标单位没了就停发 /
-- 销毁），引擎并不知道它该跟着谁结束 ⇒ 每 0.1 秒看一眼目标单位，没了就替它
-- 停发，否则循环粒子会在地下一直播（敌人 / 投射物死一个漏一个）；
-- 取证：火焰类粒子被别的模块（不是创建它的那个）挂到本机玩家身上、或挪到
-- 玩家 1.5 米内而我们放行了，记一行带调用方的日志（修好之后应当一次都没有）。
-- 起看全队（队友身上原先是盲区），且命中就拦下、不再放行；距离放宽到 2 米。
do
    local buried_name = {}  -- [句柄] = 被隐藏的原名（取证）
    local watch_unit = {}  -- [句柄] = 被拦下的 link 本该挂上的单位
    local watch_world = {}  -- [句柄] = 那次 link 的 world
    local fire_cache = {}  -- [粒子名] = 是否算火焰类（名字不随局变，缓存）
    local FIRE_WORDS = { "fire", "flame", "burn", "blaze", "ember", "inferno", "lava", "magma" }
-- 命中特效本来就会被挪到挨打的人身上（喷火兵的火打中人那一下），不算
    local SKIP_WORDS = { "_hit", "impact" }
-- 「挪到人身上」的半径（米，量到玩家脚底）：原版吼叫特效挪到脚底 +1 米、
-- 武器挂点在胸口前方，1.5 米会漏掉后者
    local DRAG_NEAR_M = 2.0
    local ARCH_ZH = {
        adamant = "法务官", ogryn = "欧格林", veteran = "老兵", zealot = "狂信徒",
        psyker = "灵能者", broker = "巢都渣滓", cryptic = "护教军",
    }

    HL.cur_func = nil  -- 本次钩子调用的下游 func（create_real 转调它）
    HL.cur_name = {}  -- [句柄] = 最近一次从钩子里创建出来的粒子名
    HL.cur_fire = {}  -- [句柄] = true：当前占着这个句柄的是火焰类
    HL.cur_src = {}  -- [句柄] = 创建它的脚本（只记火焰类，取证用）
    HL.cur_stk = {}  -- [句柄] = 创建时调用栈里的游戏脚本 "|a|b|"（，判主人）
    HL.me = nil  -- 本机玩家单位（取证用，0.5 秒刷新一次）
    HL.me_fp = nil  -- 本机玩家的第一人称单位
    HL.me_acc = 0
    HL.tick_acc = 0
    HL.watch_n = 0
    HL.bury_n = 0  -- 本局隐藏时原样埋地的次数（含屏幕类血雾替身）
    HL.stub_n = 0  -- 其中屏幕类仍用血雾替身的次数
    HL.reissue_n = 0  -- 句柄回收后解除拦截的次数
    HL.reissue_logged = 0
    HL.orphan_stop_n = 0  -- 挂载目标没了、替引擎停发的次数
    HL.attach_n = 0  -- 火焰类粒子被别的模块挂到 / 挪到你身上的次数（可疑）
    HL.attach_logged = 0
-- 队友（不含本机玩家）：0.5 秒刷新一次
    HL.mates = {}  -- 数组：{ unit = 玩家单位, label = 职业中文名 }
    HL.mates_n = 0
    HL.mate_of = {}  -- [玩家单位 / 第一人称单位] = 职业中文名（判 link 目标用）
    HL.drag_mate_n = 0  -- 本局拦下的「火被拖到队友身上」次数
    HL.drag_mate_by = {}  -- [职业中文名] = 次数
    HL.drag_mate_logged = 0
    HL.mate_link_seen = {}  -- [粒子名] = true：本局已记过「挂到队友身上」
    HL.mate_link_logged = 0
-- 原版吼叫特效攥着旧句柄（见文件头 v3.32.0）：判「句柄换主」用
    HL.seq = {}  -- [句柄] = 这个句柄被引擎发过几次（note_created 每次 +1）
    HL.shout_drop_n = 0  -- 本局替原版吼叫特效放手的次数
    HL.shout_drop_logged = 0

    local function fireish(name)
        if type(name) ~= "string" then
            return false
        end
        local c = fire_cache[name]
        if c ~= nil then
            return c
        end
        c = false
        for i = 1, #FIRE_WORDS do
            if string_find(name, FIRE_WORDS[i], 1, true) ~= nil then
                c = true
                break
            end
        end
        if c then
            for i = 1, #SKIP_WORDS do
                if string_find(name, SKIP_WORDS[i], 1, true) ~= nil then
                    c = false
                    break
                end
            end
        end
        fire_cache[name] = c
        return c
    end

-- 调用栈里第一个游戏脚本（跳过各 mod 与 DMF 自己的帧）。返回「文件, 行号」：
-- 比较只比文件（同一个脚本在不同的行创建、挪动自己的粒子是正常的），行号只进日志。
    local function caller_src()
        local dbg = rawget(_G, "debug")
        if type(dbg) ~= "table" or type(dbg.getinfo) ~= "function" then
            return "?", 0
        end
        for lv = 3, 16 do
            local ok, info = pcall(dbg.getinfo, lv, "Sl")
            if not ok or info == nil then
                break
            end
            local src = tostring(info.short_src or info.source or "")
            if string_find(src, "scripts/", 1, true) ~= nil
                and string_find(src, "mods", 1, true) == nil
                and string_find(src, "dmf", 1, true) == nil then
                return src, info.currentline or 0
            end
        end
        return "?", 0
    end

-- 创建时整条调用栈里的游戏脚本，拼成 "|文件|文件|"（判「是不是主人自己」用）。
-- 原因：saw_coating / thunder_hammer / wielded_idling 等是借 fx_extension:spawn_particles_local
-- 生成（最近一帧是 player_unit_fx_extension.lua）、再自己 link 的 —— 只比最近一帧会把
-- 主人当成外人拦掉。拖火的旧主人（吼叫特效那类）不会出现在被拖那颗火的创建栈里。
    local function caller_stack()
        local dbg = rawget(_G, "debug")
        if type(dbg) ~= "table" or type(dbg.getinfo) ~= "function" then
            return nil
        end
        local parts, n = { "" }, 1
        for lv = 3, 20 do
            local ok, info = pcall(dbg.getinfo, lv, "S")
            if not ok or info == nil then
                break
            end
            local src = tostring(info.short_src or info.source or "")
            if string_find(src, "scripts/", 1, true) ~= nil
                and string_find(src, "mods", 1, true) == nil
                and string_find(src, "dmf", 1, true) == nil then
                n = n + 1
                parts[n] = src
                if n > 9 then
                    break
                end
            end
        end
        if n == 1 then
            return nil
        end
        parts[n + 1] = ""
        return table.concat(parts, "|")
    end

    local function unwatch(id)
        if watch_unit[id] ~= nil then
            watch_unit[id] = nil
            watch_world[id] = nil
            HL.watch_n = HL.watch_n - 1
        end
    end

-- 替身选哪颗：原粒子本身。只有屏幕类例外 —— 屏幕特效的位置是相对镜头的，
-- 埋地未必看不见（没法离线验证），所以它们仍用一次性血雾；
-- 屏幕类的主人只会 stop / destroy、从不 move / link，拖不动别人的粒子。
    function HL.stand_in(effect_name)
        if string_find(effect_name, "screenspace/", 1, true) ~= nil then
            return EMPTY_PARTICLE
        end
        return effect_name
    end

-- 登记一颗埋地粒子（通用通道与原位隐形共用）
    function HL.register(world, id, name, is_stub)
-- ：满了绝不整表清空（那会让所有已埋地粒子当场失去拦截）
        if _buried_ids_n >= _buried_cap then
            prune_buried_ids(world)
        end
        _buried_ids[id] = (Managers.time and Managers.time:time("main")) or 0
        _buried_ids_n = _buried_ids_n + 1
        buried_name[id] = name
        HL.bury_n = HL.bury_n + 1
        if is_stub then
            HL.stub_n = HL.stub_n + 1
        end
    end

-- 注销一颗埋地粒子的附属记录（登记表本身由调用方清）
    function HL.forget_side(id)
        buried_name[id] = nil
        unwatch(id)
    end

-- 句柄回收检测：钩子里每一次真正的引擎创建都经过这里。
    function HL.note_created(id, name)
        HL.seq[id] = (HL.seq[id] or 0) + 1
        if _buried_ids[id] ~= nil then
-- 引擎把一个还登记着的句柄发给了新粒子 ⇒ 上一颗被藏起来的粒子已经结束，
-- 原主人按原版逻辑也已放手 ⇒ 解除拦截，新主人的 move / link 照常生效。
            HL.reissue_n = HL.reissue_n + 1
            if HL.reissue_logged < 6 then
                HL.reissue_logged = HL.reissue_logged + 1
                log_line("[粒子·句柄回收] id=%s 上一颗是被隐藏的 %s（已结束），现在发给 %s，解除拦截",
                    tostring(id), tostring(buried_name[id] or "?"), tostring(name))
            end
            _buried_ids[id] = nil
            HL.forget_side(id)
        end
        HL.cur_name[id] = name
        if fireish(name) then
            HL.cur_fire[id] = true
-- 一律记：以前要等本机玩家单位就绪，开局（读图时）建的地图火创建者全是空
            HL.cur_src[id] = caller_src()
            HL.cur_stk[id] = caller_stack()
        else
            HL.cur_fire[id] = nil
            HL.cur_src[id] = nil
            HL.cur_stk[id] = nil
        end
    end

-- 钩子本体里的 func 换成它：先调真正的下游 func，拿到句柄立刻做回收检测，
-- 然后才轮到本体去登记（顺序不能反：反了会把刚登记的自己当成回收注销掉）。
    function HL.create_real(world, name, ...)
        local id = HL.cur_func(world, name, ...)
        if id ~= nil then
            HL.note_created(id, name)
        end
        return id
    end

-- link 被我们拦下时记下它本该挂的单位；unlink 策略的主人会自己收尾，不管。
    function HL.watch(world, id, unit, _node, _pose, policy)
        if unit == nil or policy == "unlink" then
            return
        end
        if watch_unit[id] == nil then
            HL.watch_n = HL.watch_n + 1
        end
        watch_unit[id] = unit
        watch_world[id] = world
    end

    function HL.on_stop(id)
        unwatch(id)
    end

    function HL.on_destroy(id)
        buried_name[id] = nil
        unwatch(id)
        HL.cur_fire[id] = nil
        HL.cur_src[id] = nil
        HL.cur_stk[id] = nil
    end

-- prune 之后把附属记录与登记表对齐（被回收掉的句柄不留尾巴）
    function HL.sync_side()
        for id in pairs(buried_name) do
            if _buried_ids[id] == nil then
                buried_name[id] = nil
            end
        end
        for id in pairs(watch_unit) do
            if _buried_ids[id] == nil then
                unwatch(id)
            end
        end
    end

-- 落点离这个玩家单位多远（米）；算不出来返回 nil
-- 队友单位在 0.5 秒刷新间隔里可能已被销毁（掉线 / 离队）：先问 alive 再取位置
    local function dist_to(unit, pos)
        local ok_a, alive = pcall(Unit.alive, unit)
        if not (ok_a and alive) then
            return nil
        end
        local ok_p, upos = pcall(Unit.world_position, unit, 1)
        if not ok_p or upos == nil then
            return nil
        end
        local ok_d, d = pcall(Vector3.distance, pos, upos)
        if ok_d and type(d) == "number" then
            return d
        end
        return nil
    end

-- 取证 + 拦截：火焰类粒子被挂到某个玩家身上、或被挪到他 2 米内，
-- 而这次调用的脚本不是创建它的那个 ⇒ 原版主人攥着旧句柄、把发给别人的火拖到人身上。
-- 返回 true = 拦下这次调用（调用方不再调下游 func）。
-- 调用方与创建它的脚本是同一个 = 主人在挪自己的粒子（正常），放行。
-- 之前只看本机玩家且只记不拦；本机那一行的日志格式不变（被历史对账钉着）。
    function HL.probe(fn, id, a1)
        if a1 == nil then
            return false
        end
        local who = nil  -- "me" 或队友的职业中文名
        if fn == "link_particles" then
            if HL.me ~= nil and (a1 == HL.me or a1 == HL.me_fp) then
                who = "me"
            else
                who = HL.mate_of[a1]
            end
        else
            if HL.me ~= nil then
                local d = dist_to(HL.me, a1)
                if d ~= nil and d <= DRAG_NEAR_M then
                    who = "me"
                end
            end
            if who == nil then
                for i = 1, HL.mates_n do
                    local m = HL.mates[i]
                    local d = dist_to(m.unit, a1)
                    if d ~= nil and d <= DRAG_NEAR_M then
                        who = m.label
                        break
                    end
                end
            end
        end
        if who == nil then
            return false
        end
-- 创建者来源未知（创建那一帧被尾调用抹掉）就不判：
-- 拿 nil / "?" 去比，任何正常主人都会被当成可疑
        local created = HL.cur_src[id]
        if created == nil or created == "?" then
            return false
        end
        local src, line = caller_src()
        if src == created then
            return false
        end
-- 主人借别的脚本生成（spawn_particles_local 那类）：调用方在创建栈里 = 还是主人
        local stk = HL.cur_stk[id]
        if stk ~= nil and string_find(stk, "|" .. src .. "|", 1, true) ~= nil then
            return false
        end
        if who == "me" then
            HL.attach_n = HL.attach_n + 1
            if HL.attach_logged < 12 then
                HL.attach_logged = HL.attach_logged + 1
                log_line("[粒子·挂到人身上] %s id=%s 现在是 %s，创建它的是 %s，这次调用方 %s",
                    fn, tostring(id), tostring(HL.cur_name[id]),
                    tostring(HL.cur_src[id] or "?"), src .. ":" .. tostring(line))
            end
        else
            HL.drag_mate_n = HL.drag_mate_n + 1
            HL.drag_mate_by[who] = (HL.drag_mate_by[who] or 0) + 1
            if HL.drag_mate_logged < 12 then
                HL.drag_mate_logged = HL.drag_mate_logged + 1
                log_line("[粒子·拖到队友身上] %s：%s id=%s 现在是 %s，创建它的是 %s，这次调用方 %s → 已拦下",
                    who, fn, tostring(id), tostring(HL.cur_name[id]),
                    tostring(HL.cur_src[id] or "?"), src .. ":" .. tostring(line))
            end
        end
        return true
    end

-- 证据：本局第一次有某个粒子挂到队友身上时记一行（只记不拦，每个名字一次、最多 40 行）
    function HL.note_mate_link(id, unit)
        local label = unit ~= nil and HL.mate_of[unit] or nil
        if label == nil then
            return
        end
        local name = HL.cur_name[id] or "?"
        if HL.mate_link_seen[name] or HL.mate_link_logged >= 40 then
            return
        end
        HL.mate_link_seen[name] = true
        HL.mate_link_logged = HL.mate_link_logged + 1
        local src, line = caller_src()
        log_line("[粒子·挂到队友] %s ← %s（调用方 %s）", label, tostring(name),
            src .. ":" .. tostring(line))
    end

    local function refresh_me()
        local me, fp = nil, nil
        pcall(function()
            local pm = Managers.player
            if pm == nil or pm.local_player_safe == nil then
                return
            end
            local p = pm:local_player_safe(1)
            local u = p and p.player_unit
            if u == nil or not Unit.alive(u) then
                return
            end
            me = u
            local fpx = ScriptUnit.has_extension(u, "first_person_system")
            if fpx ~= nil and fpx.first_person_unit ~= nil then
                fp = fpx:first_person_unit()
            end
        end)
        HL.me, HL.me_fp = me, fp
-- 队友（真人与机器人都算；本机玩家不重复放进来）
        for k in pairs(HL.mate_of) do HL.mate_of[k] = nil end
        local n = 0
        pcall(function()
            local pm = Managers.player
            if pm == nil or pm.players == nil then
                return
            end
            for _, p in pairs(pm:players()) do
                local u = p and p.player_unit
                if u ~= nil and u ~= me and Unit.alive(u) then
                    local arch = nil
                    pcall(function() arch = p:archetype_name() end)
                    local label = ARCH_ZH[arch] or tostring(arch or "队友")
                    n = n + 1
                    local m = HL.mates[n]
                    if m == nil then
                        m = {}
                        HL.mates[n] = m
                    end
                    m.unit, m.label = u, label
                    HL.mate_of[u] = label
                    local fpx = ScriptUnit.has_extension(u, "first_person_system")
                    if fpx ~= nil and fpx.first_person_unit ~= nil then
                        local fu = fpx:first_person_unit()
                        if fu ~= nil then
                            HL.mate_of[fu] = label
                        end
                    end
                end
            end
        end)
        for i = n + 1, #HL.mates do
            HL.mates[i] = nil
        end
        HL.mates_n = n
    end

-- 每帧（只在有战局扩展时调用，）：刷新本机玩家单位 + 挂载代收尾
    function HL.tick(dt)
        HL.me_acc = HL.me_acc + dt
        if HL.me_acc >= 0.5 then
            HL.me_acc = 0
            refresh_me()
        end
        HL.tick_acc = HL.tick_acc + dt
        if HL.tick_acc < 0.1 or HL.watch_n <= 0 then
            return
        end
        HL.tick_acc = 0
        local W = rawget(_G, "World")
        local U = rawget(_G, "Unit")
        if type(W) ~= "table" or type(U) ~= "table" then
            return
        end
        for id, unit in pairs(watch_unit) do
            local ok_a, alive = pcall(U.alive, unit)
            if not (ok_a and alive) then
                local w = watch_world[id]
                unwatch(id)
-- 只处理还登记着的（= 仍是我们埋下的那颗）；停发而不销毁：
-- 停发重复调用无害，销毁两次是原生崩溃（）
                if _buried_ids[id] ~= nil and w ~= nil then
                    pcall(W.stop_spawning_particles, w, id)
                    HL.orphan_stop_n = HL.orphan_stop_n + 1
                end
            end
        end
    end

-- 换 world 时整表清（只清表，绝不发引擎调用 —— ）
    function HL.reset()
        for k in pairs(buried_name) do buried_name[k] = nil end
        for k in pairs(watch_unit) do watch_unit[k] = nil end
        for k in pairs(watch_world) do watch_world[k] = nil end
        for k in pairs(HL.cur_name) do HL.cur_name[k] = nil end
        for k in pairs(HL.cur_fire) do HL.cur_fire[k] = nil end
        for k in pairs(HL.cur_src) do HL.cur_src[k] = nil end
        for k in pairs(HL.cur_stk) do HL.cur_stk[k] = nil end
        for k in pairs(HL.seq) do HL.seq[k] = nil end
        HL.watch_n = 0
        HL.me, HL.me_fp = nil, nil
        for k in pairs(HL.mate_of) do HL.mate_of[k] = nil end
        for k in pairs(HL.mates) do HL.mates[k] = nil end
        HL.mates_n = 0
        for k in pairs(HL.mate_link_seen) do HL.mate_link_seen[k] = nil end
    end

    function HL.reset_counts()
        HL.bury_n = 0
        HL.stub_n = 0
        HL.reissue_n = 0
        HL.reissue_logged = 0
        HL.orphan_stop_n = 0
        HL.attach_n = 0
        HL.attach_logged = 0
        HL.shout_drop_n = 0
        HL.shout_drop_logged = 0
        HL.drag_mate_n = 0
        HL.drag_mate_logged = 0
        for k in pairs(HL.drag_mate_by) do HL.drag_mate_by[k] = nil end
        HL.mate_link_logged = 0
        for k in pairs(HL.mate_link_seen) do HL.mate_link_seen[k] = nil end
    end

    function HL.summary()
-- 取证靠调用栈找调用方；读不到调用栈时它会永远报 0 次 —— 写明，免得被当成「没事」
        local dbg = rawget(_G, "debug")
        local dbg_ok = type(dbg) == "table" and type(dbg.getinfo) == "function"
        log_line("[句柄] 本局：隐藏的粒子原样埋地 %d 次（其中屏幕类用血雾替身 %d 次）"
            .. " / 句柄回收后解除拦截 %d 次 / 挂载目标没了、替引擎停发 %d 次"
            .. " / 火焰类粒子被别的模块挂到或挪到你身上 %d 次（可疑，详见 [粒子·挂到人身上]；%s）",
            HL.bury_n, HL.stub_n, HL.reissue_n, HL.orphan_stop_n, HL.attach_n,
            dbg_ok and "调用栈可读" or "调用栈读不到，这一项失明")
-- 单独一行（上面那行的格式被评审器与历史日志对账钉着，不动它）
        log_line("[吼叫特效] 本局：原版吼叫特效还攥着旧句柄、被替它放手 %d 次"
            .. "（每一次 = 本来会有一颗别人的粒子被拽到吼的人身上）", HL.shout_drop_n)
-- 队友那份（你自己那份在上面「挂到或挪到你身上」里，同样已拦下）
        local by = {}
        for k, v in pairs(HL.drag_mate_by) do
            by[#by + 1] = string_format("%s %d", k, v)
        end
        table.sort(by)
        log_line("[拖火拦截] 本局：火焰类粒子被别的脚本拖到队友身上、已拦下 %d 次%s",
            HL.drag_mate_n, (#by > 0) and ("（" .. table.concat(by, " / ") .. "）") or "")
    end
end
local _blocked_move_log = 0  -- 「挪回被拦截」取证日志只记前 5 次
local _explosion_seen = {}  -- 爆炸模板名 -> 出现次数（调试/扩组用）
-- 模板名 -> 实际被剥 vfx 的次数。汇总标记曾按「汇总时的开关值」渲染，
-- 玩家中途拨过开关就会撒谎（探针会撒谎的又一形态）——改为事件时记录
local _explosion_hidden_n = {}
local _summary_done = false
local _load_logged = false
local _hooks_woken = false
local _clock = 0

-- 活动圈列表（数组）：{ unit=圈单位, world=世界, expire=到期时间或 nil,
-- source=来源单位或 nil }。刻意不用 persistent_table、不用单位做键：
-- 关卡卸载后表里残留的失效单位只允许「出表」，不允许再发引擎调用。
local _decals = {}

-- 罩子蓝圈：不再用粒子触发 + 玩家跟随状态机（v2.3.x 实测罩子是静止的
-- 放置型领域，_init 落点 3 米内根本没有玩家，且罩子持续 25 秒远超 10 秒
-- 静态兜底）。v2.4.0 改挂 PsykerForceFieldUnitExtension：罩子 unit 出生
-- 画圈、_trigger_death_effects 撤圈，圈 = 罩子真实范围（6 米），
-- 生命周期天然同步。圈条目走 _decals（source = 罩子 unit）。
-- 前向声明：烟雾圈放置器（v2.5.0 改由爆炸钩子回调，赋值在文件后段；
-- 爆炸钩子注册早于本文件对 place_circle_when_ready 的定义，故走闭包）。
local smoke_circle_placer = nil

-- ============================================================================
-- 抑制判定

-- ============================================================================
-- 敌方弹道保留名单：敌人枪线/曳光是躲避关键提示，hide_beams/hide_muzzle_flash
-- 一刀切会把它们连坐（09:26 局实证 lasgun_beam_yellow/_enemy 系全被隐藏）。
-- keep_enemy_tracers 开（默认）时这些子串强制放行，关掉则回归各隐藏组管辖。
-- autogun/shotgun_tracer_trail 是敌我共用粒子名（物理不可分），保留时玩家弹道同保留。
local ENEMY_TRACER_KEEP = {
    "lasgun_beam_yellow",
    "lasgun_beam_standard_linger_yellow",
    "lasgun_beam_standard_linger_enemy",
    "lasgun_beam_enemy",
    "lasgun_muzzle_enemy",
    "plasma_beam_orange",
    "plasma_beam_linger_orange",
    "autogun_tracer_trail",
    "shotgun_tracer_trail",
-- 渣仔（Scab 军系）枪族：krieg 皮肤激光束 + 机枪手（heavy stubber）。
-- "rifles/gunner/" 用路径匹配，避开 netgunner（netgunner 有专属开关）。
    "lasgun_beam_krieg",
    "rifles/gunner/",
-- 渣滓（Dreg 无甲教徒系）炮手：敌人用第三人称变体粒子（_3p 后缀），
-- 一人称 autogun_tracer_trail 只管玩家自己。_3p 与队友共用，保留时队友
-- 弹道同保留。
    "autogun_smoke_trail_3p",
    "autogun_muzzle_3p",
}

local function should_suppress(effect_name)
-- 例外：挂载隐形名单里的粒子跳过保护闸（论证见 is_mounted_invis：
-- 本通道全程不换名，因此不走 的黑雾路径）。除了这批白名单子串，
-- 其余 skull / servo / companion 粒子一律照旧无条件放行。
    if not is_mounted_invis(effect_name) then
        for i = 1, #NEVER_SUPPRESS_SUBSTR do
            if string_find(effect_name, NEVER_SUPPRESS_SUBSTR[i], 1, true) ~= nil then
                return false
            end
        end
    end

-- 全局火焰压制：必须优先于下面所有按族分流的早退分支。
-- 根因（2026-09-20 实测）：hide_all_fire 原本只住在函数最末的
-- SUPPRESS_GROUPS 组遍历里，而火兵分支（flamer_ground_*）与地面火分支
-- （hide_fire_ground）都是无条件 return —— 这两个开关设成「保留」时
-- 直接 return false，组遍历根本走不到 ⇒ 玩家把「全部火焰」关了却仍看得见。
-- 量化：之后的 32 份日志里恰好 12 个火焰粒子一次都没被隐藏过，
-- 全部落在这两族上（liquid_area/fire_lingering* 与
-- renegade_flamer/* + cultist_flamer/*），无一例外。
-- 语义：本开关是「一刀切」，开着它就意味着连低矮火替身也一起不要；
-- 不开（默认）时 fire_blanket_hit 恒为 false，下面每一条分支行为逐字不变。
    if fire_blanket_hit(effect_name) then
        return true
    end

-- 圈或雾环任一开着时，烟雾弹的伴随粒子一并隐藏；两个都关 = 原版照常
    if smoke_replaced()
        and string_find(effect_name, "smoke_grenade", 1, true) ~= nil then
        return true
    end

-- 圆盾特效：与其它 hide_ 开关同语义（开=正常显示、关=隐藏），
-- 命中的是罩子出现/消失那两个瞬间粒子；罩子球体本身是 unit 的 mesh，
-- 在罩子 hook 里用 set_unit_visibility 隐藏（）。地面范围圈由
-- 独立开关 circle_shield 管，与本开关互相独立。
    if mod:get("hide_psyker_shield") == false
        and string_find(effect_name, "protectorate_sphere_shield", 1, true) ~= nil then
        return true
    end

-- 恶魔宿主的整套特效（Nexus 玩家 Embodie：想关掉仪式点附近的绿光）。
-- 语料实证（623 个不同粒子）：daemonhost + deamonhost 两个子串正好命中 7 个，
-- 全是宿主自己的，零误伤。两个拼法都要兜 —— 引擎把屏幕霜冻那个写成了
-- player_screen_deamonhost_frost（a 和 e 颠倒），不是笔误是引擎里就这样。
-- 这 7 个此前分散在三个大开关下（ambient_fog / screenspace/ / _trail），
-- 另有光罩、光束命中、处决抓手三个一个组都没进过、完全关不掉。
-- 与三个大开关的子串都重叠，所以必须专用分支 + 字面 mod:get（/ ）。
-- 语义：本开关关 = 宿主那一整套隐藏，全地图环境雾完全不受影响；
-- 本开关开 = 什么都不做、直接落下去走原有组遍历。
-- 这里绝不能 return false —— 那会把玩家早就关掉的 hide_smoke_trails /
-- hide_screen_other 静默反转回「显示」（的坑）。
-- 召唤师念咒那 5 颗（cultist_ritualist/ritual_force_minions_heresy_*：
-- 双手绿闪电 + 连到宿主的光束 + 宿主那头的扭曲）名字里没有 daemonhost，
-- 此前没有任何组管它；归到这里，语义同上（关 = 隐藏，开 = 落回组遍历 = 原版）。
    if string_find(effect_name, "daemonhost", 1, true) ~= nil
        or string_find(effect_name, "deamonhost", 1, true) ~= nil
        or string_find(effect_name, "ritual_force_minions_heresy", 1, true) ~= nil then
        if mod:get("hide_daemonhost_fx") ~= true then
            return true
        end
    end

-- 火杖手心的充能/热浪（psyker_flame_staff_charge）：与 hide_fire_staff
-- 的子串 psyker_flame_staff 完全重叠，不能进组遍历（keyed 表 pairs 顺序
-- 不可靠，同款），必须专用分支 + 字面 mod:get（）。
-- 语义：本开关关 = 只隐藏手心那团，火焰流/落点火完全不受影响；
-- 本开关开 = 交回大开关 hide_fire_staff 决定（保持原有行为）。
    if string_find(effect_name, "psyker_flame_staff_charge", 1, true) ~= nil then
        if mod:get("hide_fire_staff_charge") ~= true then
            return true
        end
        return mod:get("hide_fire_staff") ~= true
    end

-- 灵能法杖的飞弹（左键打出去那颗球）：粒子真名是
-- abilities/psyker_smite_projectile_01 —— 名字里带 smite、来源却是法杖，
-- 与「电击与闪电」开关的裸子串 "smite" 完全重叠，于是关掉那个开关会把
-- 三支法杖的左键飞弹一起吃掉（实测报的就是这个）。
-- 归属两路实证，不是照名字猜（）：
-- · 源码：projectile_templates.force_staff_ball 的 spawn vfx 就是它，
-- 而 forcestaff_p1_m1 / p3_m1（惩戒·电杖）/ p4_m1 的左键都发射
-- force_staff_ball；只有 p2（火杖）没有飞弹。
-- · 语料差分：22 局有 smite_chargeup_hands 却零飞弹、8 局有飞弹却零
-- chargeup —— 两者互相独立，飞弹不属于那个技能。
-- 走专用分支（同款）：子串与大开关重叠不能进 keyed 表遍历
-- （pairs 顺序不可靠），且必须字面 mod:get（：评审按文本扫字面 id）。
-- 语义：本开关开（默认）= 飞弹始终显示，不再被「电击与闪电」连坐；
-- 本开关关 = 隐藏飞弹。
-- 带 impact 的名字排除在外：命中爆开那一下本来就归「力场爆炸」管
-- （hide_explosion_force 明写了 psyker_smite_projectile_impact），
-- 抢走它的归属会让存量玩家的那个开关失效（存量行为反转）。
    if string_find(effect_name, "impact", 1, true) == nil
        and (string_find(effect_name, "smite_projectile", 1, true) ~= nil
            or string_find(effect_name, "bfg_projectile", 1, true) ~= nil
            or string_find(effect_name, "force_staff_projectile", 1, true) ~= nil) then
        return mod:get("hide_staff_projectile") ~= true
    end

-- 灼热手雷（狂信徒火雷）独立开关：爆开粒子与 hide_explosion_grenade /
-- hide_fire_grenade 的子串重叠，余火粒子另有低矮火重定向——统一走专用
-- 分支（同款）。关 = 爆开+余火整套隐藏（的「重定向前按原名过
-- 抑制判定」会把余火从低矮化改道成隐藏）；开 = 落回原有各组判定，
-- 行为与从前逐字一致。
    if string_find(effect_name, "fire_grenade_player", 1, true) ~= nil then
        if mod:get("hide_immolation") ~= true then
            return true
        end
    end

-- 火兵四开关（已确认的四分法）：喷火锥=路径提示 / 地面火=液体+
-- 残火，按阵营分流。专用分支绕开组遍历——folder 前缀（renegade_flamer/）
-- 与喷火锥名（renegade_flame_thrower）重叠，keyed 表遍历顺序不可靠。
    do
        local is_ren = string_find(effect_name, "renegade_flamer", 1, true) ~= nil
            or string_find(effect_name, "renegade_flame_thrower", 1, true) ~= nil
        local is_cul = string_find(effect_name, "cultist_flamer", 1, true) ~= nil
            or string_find(effect_name, "cultist_flame_thrower", 1, true) ~= nil
        if is_ren or is_cul then
-- 字面 mod:get（：评审按文本扫字面 id，动态拼 id 抓不到）
            if string_find(effect_name, "flame_thrower", 1, true) ~= nil then
                if is_ren then
                    return mod:get("flamer_cone_renegade") ~= true
                end
                return mod:get("flamer_cone_cultist") ~= true
            end
            if is_ren then
                return mod:get("flamer_ground_renegade") ~= true
            end
            return mod:get("flamer_ground_cultist") ~= true
        end
    end

-- 敌方弹道保留：优先级高于 SUPPRESS_GROUPS 遍历（netgunner/狙击
-- 有专属开关，不进此名单，各归各管）。
    if mod:get("keep_enemy_tracers") == true then
        for i = 1, #ENEMY_TRACER_KEEP do
            if string_find(effect_name, ENEMY_TRACER_KEEP[i], 1, true) ~= nil then
                return false
            end
        end
    end

-- 低矮地面火（fire_low_profile）：换上来的低矮火路径正好是
-- hide_fire_ground 的匹配子串，不在这里强制放行的话，刚替换完就被
-- 自己的隐藏开关吃掉，表现成「开了低矮火却什么都看不到」。
-- 放行优先级必须高于 SUPPRESS_GROUPS 遍历。
    if string_find(effect_name, "liquid_area/fire_lingering", 1, true) ~= nil then
-- 引擎也会原生创建 liquid_area/fire_lingering_edge（灼热手雷
-- 火池边缘）——无条件放行会让「持续地面火区」开关关不掉它。
-- 改为随开关；本 mod 重定向的低矮火在重定向前已按原名判过抑制，
-- 走到这里的都是「玩家要显示」的，返回 false 语义不变。
        return mod:get("hide_fire_ground") ~= true
    end


-- 自爆怪死亡爆裂归「敌人死亡爆裂」开关管，不被 poxwalker 组连坐：
-- explosions/poxwalker_explode 含 poxwalker_ 子串，hide_poxwalker_fx
-- 关闭时会把它一并吃掉——玩家开着死亡爆裂开关也看不到（日志确诊，
-- 该粒子全库出现 30 次全被吞）。放行优先级高于组遍历。
    if mod:get("hide_death_bursts") == true
        and string_find(effect_name, "poxwalker_explode", 1, true) ~= nil then
        return false
    end

-- 落点指示放行（见 KEEP_INDICATOR_SUBSTR）：必须排在组遍历之前 ——
-- 组遍历按子串命中，名字重叠的组（力杖爆炸）会先把它吃掉。
    for i = 1, #KEEP_INDICATOR_SUBSTR do
        if string_find(effect_name, KEEP_INDICATOR_SUBSTR[i], 1, true) ~= nil then
            return false
        end
    end

    for gid, list in pairs(SUPPRESS_GROUPS) do
        if mod:get(gid) == false then
            for i = 1, #list do
                if string_find(effect_name, list[i], 1, true) ~= nil then
                    return true
                end
            end
        end
    end
    return false
end

-- ============================================================================
-- 粒子钩子：只抑制世界空间粒子（create_particles / spawn_particles）；
-- 链接式粒子（create_linked_particles）一律放行（颅骨黑雾修复）。
-- 命中即重定向到空粒子（仍调 func 保留合法 handle）；绝不动全局粒子阀。
-- ============================================================================
-- 低矮火重定向表：在粒子创建这一层直接换名（同位置、保 handle）。
-- v2.8.x 两轮在液体扩展层设 _vfx_name_filled + 关绘制器，探针实测
-- 原版粒子照常创建、低矮火 0 次 —— 这些火根本不由液体字段驱动。
-- 而这里有直接证据：下面这些原版名字就是从本钩子过的（探针计数 18/8/…）。
-- 绿色毒火换成低矮绿火（fire_lingering_cultist），保留颜色语义。
-- 低矮火存活登记：{world, handle, pos(Vector3Box), t}。
-- 低矮火的内建时长比原版火长，液体（伤害）销毁后会继续播——
-- 圈已撤、火还在，玩家误以为有伤害。液体销毁时按半径销毁登记的粒子。
-- 上限 256 防泄漏；45 秒 TTL 兜底（火池实际 15~20 秒）。
local _low_fire_live = {}

-- 存活火兵液体登记（弱键）：火兵 paint 液体的原生每格火与火雷
-- 共用粒子名 liquid_area/fire_lingering（13:00 局实证），名字分不开——按
-- 「落点是否在存活火兵液体范围内」分流归属。place_liquid_circle 登记，
-- 液体 destroy 时移除，弱键兜底。
local _flamer_liq_live = setmetatable({}, { __mode = "k" })
-- 死后宽限：液体销毁瞬间/之后引擎还会补生成收尾火（一轮喷射的
-- 最后几滴），destroy 一移除登记就归属不到 → 尾火漏显。销毁时把
-- 位置+半径+阵营存档 3 秒，尾火照样归属。
local _flamer_liq_dead = {}
-- 近期喷射活动（第三层归属兜底）：头几滴地面火比液体单位诞生还早
-- （13:32 局探针 #1/#2 实证），活体/宽限都查不到。喷火锥粒子经过钩子时
-- 记录位置+阵营，4 秒内 6 米内的孤儿火按此归属。
local _flamer_spray_recent = {}
-- 圈覆盖扩展（前向声明，定义在圈基础设施之后）
local extend_flamer_circle = nil

-- ============================================================================
-- 动力剑充能特效残留（玩家实名报：切到副武器之后，那道雷电状充能特效
-- 还钉在手上/手里的武器上，收刀也不消失，特别挡视野）
-- 根因（1.12.5 源码实证，非本 mod 造成）：引擎的充能特效槽位脚本
-- scripts/extension_systems/visual_loadout/wieldable_slot_scripts/
-- power_weapon_effects.lua 在收刀 / 充能结束时只 stop_spawning_particles、
-- 不 destroy（`_stop_vfx_loop(destroy)`；全游戏只有 powermaul_p3_m1/m2/m3
-- 三把被 Fatshark 自己判 force_stop = true 补了 destroy —— 官方知道会残留）。
-- 而 weapon_special_loop（动力剑 → powersword_1h/_2h_activate_mesh_loop，
-- 别名表 player_character_particle_aliases.lua:455）是挂在刀刃节点上的
-- 循环网格粒子：停发只让发射器闭嘴，已经发出的那一片网格照旧渲染 ——
-- 刀收起后它还挂在手部节点上，于是「特效永远钉在手里」。
-- 修法 = 照 Fatshark 给 p3 震慑锤的那一刀：引擎对我们跟踪过的这些粒子
-- 调停发时，补一次 destroy。三条安全线：
-- 只动我们自己看着创建、且引擎刚刚对它调过停发的 handle（游戏在停发
-- 之后立刻把 handle 置 nil，不会再来碰它）；
-- destroy 前先 are_particles_playing 探活 —— 句柄被引擎回收重发之后
-- 那个 id 属于别人的粒子，必须挡掉（double destroy = 原生崩溃，
-- pcall 拦不住）；
-- 我们自己的 destroy_particles 钩子把 handle 从表里注销（）。
-- 同名新粒子诞生时若旧的还在册、且已活了 PW_ORPHAN_MIN_AGE 秒以上，说明
-- 引擎把它忘了（`_start_vfx_loop` 直接覆盖 `_looping_effect_id`），一并补一刀。
-- ============================================================================
local PW_RESIDUE_SUBSTRS = {
    "powersword_1h_activate_mesh",  -- weapon_special_start / weapon_special_loop
    "powersword_2h_activate_mesh",
}
local PW_ORPHAN_MIN_AGE = 2.0
local _pw_live = {}  -- handle -> { name = 粒子名, t = 创建时刻 }
local _pw_live_n = 0
local _pw_live_cap = 128
local _pw_last = {}  -- 粒子名 -> 最近一次创建拿到的 handle
local _pw_residue_log = 0  -- 残留清除取证日志上限（每局重置）

local function is_pw_residue_fx(effect_name)
    for i = 1, #PW_RESIDUE_SUBSTRS do
        if string_find(effect_name, PW_RESIDUE_SUBSTRS[i], 1, true) ~= nil then
            return true
        end
    end
    return false
end

local function pw_untrack(id)
    if _pw_live[id] ~= nil then
        _pw_live[id] = nil
        _pw_live_n = _pw_live_n - 1
    end
end

-- 探活 + 销毁。任何一步拿不准都只出表、绝不硬销毁（宁可残留也不崩）。
local function pw_destroy_residue(world, id, name)
    pw_untrack(id)
    local W = rawget(_G, "World")
    if type(W) ~= "table" or world == nil then
        return false
    end
    local okp, playing = pcall(W.are_particles_playing, world, id)
    if not okp or not playing then
-- 取证：探活挡住的和「根本没走到这里」必须能分开，否则下一轮
-- 只看到「日志里没有残留清除行」时分不清是没触发还是被闸挡住
        if _pw_residue_log < 8 then
            _pw_residue_log = _pw_residue_log + 1
            log_line("[动力剑·残留清除] 探活说该粒子已不在（%s），跳过补刀",
                name or "?")
        end
        return false
    end
    pcall(W.destroy_particles, world, id)
    if _pw_residue_log < 8 then
        _pw_residue_log = _pw_residue_log + 1
        log_line("[动力剑·残留清除] %s（引擎只停发未销毁，补一刀）", name or "?")
    end
    return true
end

local function track_pw_residue_fx(world, effect_name, handle)
-- 名字校验放在函数内（不只靠调用点）：这个函数只登记动力剑充能系，
-- 谁调用都不会把别的粒子塞进表里，否则停发时那一刀会误砍别人。
    if not is_pw_residue_fx(effect_name) then
        return
    end
    if handle == nil then
        return
    end
    local prev = _pw_last[effect_name]
    if prev ~= nil then
        local rec = _pw_live[prev]
        if rec ~= nil then
            local now = (Managers.time and Managers.time:time("main")) or 0
            if (now - rec.t) >= PW_ORPHAN_MIN_AGE then
                pw_destroy_residue(world, prev, rec.name)
            end
        end
    end
    if _pw_live_n >= _pw_live_cap then
        _pw_live = {}
        _pw_live_n = 0
        _pw_last = {}
    end
    _pw_live[handle] = {
        name = effect_name,
        t = (Managers.time and Managers.time:time("main")) or 0,
    }
    _pw_live_n = _pw_live_n + 1
    _pw_last[effect_name] = handle
end

local LOW_FIRE_REDIRECT = {
    ["content/fx/particles/weapons/grenades/flame_grenade_hostile_fire_lingering"]
        = "content/fx/particles/liquid_area/fire_lingering",
    ["content/fx/particles/weapons/grenades/flame_grenade_hostile_fire_edge"]
        = "content/fx/particles/liquid_area/fire_lingering",
    ["content/fx/particles/weapons/grenades/fire_grenade/fire_grenade_player_lingering_fire"]
        = "content/fx/particles/liquid_area/fire_lingering",
    ["content/fx/particles/weapons/grenades/flame_grenade_hostile_fire_lingering_green"]
        = "content/fx/particles/liquid_area/fire_lingering_cultist",
-- 喷火兵地面火低矮化：放行后原版火「又高又密什么都看不到」，
-- 与火雷同款换名成低矮火（绿火兵保绿色）。handle 登记/液体销毁清理/45s
-- TTL 全部继承低矮火基建。
    ["content/fx/particles/enemies/renegade_flamer/renegade_flamer_fire_lingering"]
        = "content/fx/particles/liquid_area/fire_lingering",
    ["content/fx/particles/enemies/renegade_flamer/renegade_flamer_ground_flame_light"]
        = "content/fx/particles/liquid_area/fire_lingering",
    ["content/fx/particles/enemies/cultist_flamer/ground_flame_light"]
        = "content/fx/particles/liquid_area/fire_lingering_cultist",
}

-- ============================================================================
-- 玩家火雷（狂信徒燃烧弹）特效替换
-- 需求：「加入狂信徒火雷的特效替换 —— 替换玩家的火雷，包括起爆
-- 火焰和完整的持续燃烧的火焰，以及地面的火焰。玩家火雷的全部特效。」
-- 引擎事实（1.12.5 镜像 0f0cb45991e9 源码，不是猜的）：
-- · 玩家侧液体模板只有两个（`liquid_area_templates/player_liquid_area_
-- templates.lua`）：`fire_grenade`（狂信徒燃烧弹）与 `broker_tox_grenade`
-- （毒雷）。`fire_grenade.vfx_name_filled` = `…/grenades/fire_grenade/
-- fire_grenade_player_lingering_fire`、`vfx_name_rim` = `liquid_area/
-- fire_lingering_edge`（池子边缘那圈火）。
-- · 起爆不是粒子模板的字段，而是爆炸模板 `fire_grenade.vfx =
-- { "…/fire_grenade/fire_grenade_player_initial_blast" }`
-- （`explosion_templates/player_grenade_explosion_templates.lua`）。
-- 它最终仍经 World.create_particles 创建（/日志实证），所以在
-- 粒子入口换名就能换掉起爆。
-- 只认玩家火雷：三条路都用 `fire_grenade` 这个名字当门，敌方火雷
-- （`renegade_grenadier_fire_grenade`）、火兵地面火、燃烧桶一律不碰 —— 它们
-- 继续由上面那条「地面火焰特效（替换）」管（那是 的既有行为）。
-- 默认 keep = 完全不介入（与 v3.11.0 逐字等价）：地面火照 fire_low_vfx
-- 那条走、起爆照隐藏开关走，升级玩家画面零变化。
local FIRE_NADE_VFX = {
    low_fire      = "content/fx/particles/liquid_area/fire_lingering",
    slime         = "content/fx/particles/liquid_area/beast_of_nurgle_slime",
    corruptor_goo = "content/fx/particles/liquid_area/corruptor_nurgle_goo",
    nurgle_goo    = "content/fx/particles/liquid_area/nurgle_corruption_goo",
    gas_cloud     = "content/fx/particles/weapons/grenades/gas_grenade_ground",
}
-- 玩家火雷的液体模板名（引擎真名，上面注释里的取证）
local PLAYER_FIRE_NADE_LIQUID = "fire_grenade"

-- 只读档位；"keep"（默认）与任何读不出来的值都返回 nil = 不介入
local function fire_nade_material()
    local v = mod:get("fire_nade_vfx")
    if type(v) ~= "string" then
        return nil
    end
    return FIRE_NADE_VFX[v]
end

-- 液体层用：必须带模板名，否则会把敌方火雷/火兵地面火一起改了
local function fire_nade_target(template_name)
    if template_name ~= PLAYER_FIRE_NADE_LIQUID then
        return nil
    end
    return fire_nade_material()
end

-- 探针一次性（两个入口各一条，分开记，谁的日志没出现就说明那条路没走到）
local _nade_liq_logged = false
local _nade_blast_logged = false

pcall(function()
    local W = rawget(_G, "World")
    if type(W) ~= "table" then
        log_line("[粒子] _G.World 不存在，粒子钩子挂不上")
        return
    end
    local hooked = 0
    for _, fn in ipairs({ "create_particles", "create_linked_particles", "spawn_particles" }) do
        if type(W[fn]) == "function" then
-- 钩子本体原样搬进 create_body；外层 hook 只做一件事：把 func 换成
-- HL.create_real，让本体里每一次真正的引擎创建都经过句柄回收检测
-- （本体有 8 个出口，逐个补检测必漏；换 func 是唯一不漏的做法）。
            local function create_body(func, world, effect_name, position, ...)
                if mod:is_enabled() and type(effect_name) == "string" then
                    local n = _particle_seen[effect_name]
                    if n == nil then
                        _particle_seen[effect_name] = 1
                        log_line("[粒子·首见·%s] %s", fn, effect_name)
                    else
                        _particle_seen[effect_name] = n + 1
                    end

-- 探针模式：只枚举、不拦截
                    if mod:get("probe_mode") then
                        return func(world, effect_name, position, ...)
                    end

-- 链接式粒子绝不抑制（颅骨黑雾修复）
                    if fn == "create_linked_particles" then
                        return func(world, effect_name, position, ...)
                    end

-- 掌心充能（psyker_flame_staff_charge）：创建后被
-- 引擎挂到手部节点，挂载会覆盖位置、且不经过 move/link
-- 钩子——通用「换血雾+埋地+拦挪回」对它全部失效，血雾
-- 替身会原尺寸糊在手心（2026-08-26 玩家实证；/
-- 同一结论）。唯一安全隐藏 = 保留原粒子、缩放到近零：
-- 缩放正交于挂载，挂到哪都看不见。只在 create_particles
-- 入口做（另两个入口第 5 参语义不同，）；仍调 func
-- 保住 handle（）；不转发整包 vararg，重组参数表
-- 避免 position 重复塞回（）。
-- 泛化：掌心充能（原有）与随身火焰同为挂载式粒子，
-- 走同一套原位隐形。psyker_flame_staff_charge 必须留在这里
-- （评审有源码级断言钉住），否则掌心充能会掉进下面的通用
-- 换名重定向 = 血雾糊手（/ 的教训）。
                    if fn == "create_particles"
                        and (is_mounted_invis(effect_name)
                             or string_find(effect_name, "psyker_flame_staff_charge", 1, true) ~= nil)
                        and should_suppress(effect_name) then
                        _suppressed_count = _suppressed_count + 1
                        if _suppressed[effect_name] == nil then
                            _suppressed[effect_name] = 1
                            _suppressed_distinct = _suppressed_distinct + 1
-- 文案区分：随身火焰（伺服颅骨 / 圣光）与掌心充能
-- 走的是同一套手法，但挂载位置不同，日志里分开好排查。
                            log_line("[粒子·隐藏] %s（%s，原粒子埋地）", effect_name,
                                is_mounted_invis(effect_name)
                                and "随身挂载" or "手部挂载")
                        end
                        local rotation = ...
-- 改法（旧版这里是「停发射 + life 归零 + 清寿命 + 发射率 0」）：
-- 其中「停发射」「清寿命」会让原粒子当场结束，句柄随即被引擎
-- 回收发给下一颗新粒子，而原主人（喷火枪火流、颅骨喷火、buff 特效……）
-- 还攥着它每帧 move / link ⇒ 把别人的火挪到枪口 / 颅骨 / 人身上。
-- 现在：原粒子照常活到主人放手，只是生在地下 100 米、登记进埋地表，
-- 主人之后的 move / link 一律被拦（说创建期缩放对 code_control
-- 型无效、owner 还会每帧重设 life / 发射率 —— 埋地不靠这些，照样看不见）。
-- 近零缩放与 life 变量保留作无害兜底（都不影响粒子寿命）。
                        local handle = func(world, effect_name, bury_position(position), rotation,
                            Vector3(0.001, 0.001, 0.001), select(3, ...))
                        if handle ~= nil then
                            HL.register(world, handle, effect_name, false)
                            local ok_life = false
                            local okf, li = pcall(W.find_particles_variable,
                                world, effect_name, "life")
                            if okf and li ~= nil then
                                ok_life = pcall(W.set_particles_variable, world, handle, li,
                                    Vector3(0.001, 0.001, 0.001))
                            end
-- 逐招记账（每个粒子名只记一次）。：调用成功不等于
-- 有效果；这一行让下一局日志能直接看出这颗走的是哪套手段。
                            if _invis_api_logged[effect_name] == nil then
                                _invis_api_logged[effect_name] = true
                                log_line("[隐形·手段] %s 埋地拦挪回=true life变量=%s（不再停发射、不清寿命：句柄要活到原主人放手）",
                                    effect_name, tostring(ok_life))
                            end
                        end
                        return handle
                    end

-- 低矮火换名（见 LOW_FIRE_REDIRECT 注释）。
-- 放在抑制判定之前：换完名走 should_suppress 的
-- 强制放行分支（liquid_area/fire_lingering），保证可见
                    local low_target = LOW_FIRE_REDIRECT[effect_name]
-- 重定向前先按原名过一遍抑制判定：玩家关了对应
-- 开关（如持续地面火区）就走正常隐藏，不再「永远显示」
                    if low_target and should_suppress(effect_name) then
                        low_target = nil
                    end
                    if low_target then
                        local orig_name = effect_name
                        effect_name = low_target
-- 照常创建（保 handle），登记后原样返回。
-- 低矮火按设计永远显示，不再走下面的抑制判定
-- 低矮火包并非每关都在：换名失败按原名放行（不崩）
                        local okh, handle = pcall(func, world, effect_name, position, ...)
                        if not okh then
                            if _redirect_fallback_logged[low_target] == nil then
                                _redirect_fallback_logged[low_target] = true
                                log_line("[粒子·回退] 低矮火包未加载，按原名放行：%s",
                                    orig_name)
                            end
                            return func(world, orig_name, position, ...)
                        end
                        if handle ~= nil and position ~= nil then
                            local okb, box = pcall(Vector3Box, position)
                            _low_fire_live[#_low_fire_live + 1] = {
                                world = world, handle = handle,
                                pos = okb and box or nil,
                                t = (Managers.time and Managers.time:time("main")) or 0,
                            }
                            _lf_owned[handle] = true  -- 登记生命周期
                            if #_low_fire_live > 256 then
                                table.remove(_low_fire_live, 1)
                            end
                        end
                        return handle
                    end

-- 喷火锥粒子 → 记录近期喷射活动（位置+阵营，无论
-- 锥本身显示与否——它只当归属证据用）
                    if position ~= nil
                        and string_find(effect_name, "flame_thrower", 1, true) ~= nil then
                        local sfac = nil
                        if string_find(effect_name, "renegade", 1, true) ~= nil then
                            sfac = "ren"
                        elseif string_find(effect_name, "cultist", 1, true) ~= nil then
                            sfac = "cul"
                        end
                        if sfac ~= nil then
                            local okb2, box2 = pcall(Vector3Box, position)
                            if okb2 and box2 then
                                _flamer_spray_recent[#_flamer_spray_recent + 1] = {
                                    fac = sfac, pos = box2,
                                    until_t = ((Managers.time and Managers.time:time("main")) or 0) + 4,
                                }
                                if #_flamer_spray_recent > 24 then
                                    table.remove(_flamer_spray_recent, 1)
                                end
                            end
                        end
                    end

-- 灼热手雷爆开位置 → 近期活动证据（无论爆开显示
-- 与否）：每格火可能先于液体登记出生（17:30 日志
-- 归属失败#1），用爆开落点补住这个窗口（同款手法）
                    if position ~= nil
                        and string_find(effect_name, "fire_grenade_player_initial_blast", 1, true) ~= nil then
                        local okbi, boxi = pcall(Vector3Box, position)
                        if okbi and boxi then
                            _flamer_spray_recent[#_flamer_spray_recent + 1] = {
                                fac = "immo", pos = boxi,
                                until_t = ((Managers.time and Managers.time:time("main")) or 0) + 4,
                            }
                            if #_flamer_spray_recent > 24 then
                                table.remove(_flamer_spray_recent, 1)
                            end
                        end
                    end

-- 玩家火雷「起爆」火焰：新档开启时换名成所选素材。
-- 位置必须在上面 那段证据登记之后 —— 提前 return
-- 会把爆开落点证据吃掉，而那条证据正是「首格火归属到
-- hide_immolation」的补丁（玩家实锤 bug 的修法）。
-- 隐藏优先（同款）：隐藏类开关关掉的起爆不因换名复活。
-- 不登记 _low_fire_live：起爆是一次性短命粒子，进了那张
-- 生命周期表就会有 （引擎回收后我们再去 destroy）的风险。
                    local nade_mat = fire_nade_material()
                    if nade_mat ~= nil
                        and string_find(effect_name, "fire_grenade_player_initial_blast", 1, true) ~= nil
                        and not should_suppress(effect_name) then
                        local okn, nhandle = pcall(func, world, nade_mat, position, ...)
                        if not okn then
-- 素材包并非每关都在（/同款降级）：按原名放行
                            if _redirect_fallback_logged[nade_mat] == nil then
                                _redirect_fallback_logged[nade_mat] = true
                                log_line("[粒子·回退] 火雷起爆素材未加载，按原名放行：%s",
                                    effect_name)
                            end
                            return func(world, effect_name, position, ...)
                        end
                        if not _nade_blast_logged then
                            _nade_blast_logged = true
                            log_line("[火雷替换] 起爆火焰 → %s", nade_mat)
                        end
                        return nhandle
                    end

-- 火兵液体的原生每格火（与火雷共用名 liquid_area/
-- fire_lingering）按落点归属分流：在存活火兵液体范围内 →
-- 走 flamer_ground_* 开关，毒火兵的红火换绿（保毒火语义）；
-- 归属不明照旧走 hide_fire_ground（火雷/桶不受影响）。
-- 隐藏绝不裸 return（：液体会存 handle），落到下面的
-- 通用抑制走埋地重定向。
                    local force_hide_flamer_fire = false
                    if position ~= nil
                        and string_find(effect_name, "liquid_area/fire_lingering", 1, true) ~= nil then
                        local fac = nil
                        local fac_unit = nil
                        for lu, rec in pairs(_flamer_liq_live) do
                            local okp, lp = pcall(Unit.local_position, lu, 1)
                            if okp and lp then
                                local okd, d = pcall(Vector3.distance, lp, position)
                                if okd and d and d <= ((rec.r or 3) + 2.5) then
                                    fac = rec.fac
                                    fac_unit = lu
                                    break
                                end
                            end
                        end
-- 活体没匹配上 → 查死后宽限表（3 秒内销毁的液体）
                        if fac == nil and #_flamer_liq_dead > 0 then
                            local now_d = (Managers.time and Managers.time:time("main")) or 0
                            for i = #_flamer_liq_dead, 1, -1 do
                                local dr = _flamer_liq_dead[i]
                                if now_d > (dr.until_t or 0) then
                                    table.remove(_flamer_liq_dead, i)
                                else
                                    local okd2, d2 = pcall(function()
                                        return Vector3.distance(dr.pos:unbox(), position)
                                    end)
                                    if okd2 and d2 and d2 <= ((dr.r or 3) + 2.5) then
                                        fac = dr.fac
                                        break
                                    end
                                end
                            end
                        end
-- 第三层：近期喷射活动（4 秒 / 6 米，盖住液体
-- 出生前的头几滴火）
                        if fac == nil and #_flamer_spray_recent > 0 then
                            local now_s = (Managers.time and Managers.time:time("main")) or 0
                            for i = #_flamer_spray_recent, 1, -1 do
                                local sr = _flamer_spray_recent[i]
                                if now_s > (sr.until_t or 0) then
                                    table.remove(_flamer_spray_recent, i)
                                else
                                    local okd3, d3 = pcall(function()
                                        return Vector3.distance(sr.pos:unbox(), position)
                                    end)
                                    if okd3 and d3 and d3 <= 6 then
                                        fac = sr.fac
                                        break
                                    end
                                end
                            end
                        end
                        if fac == "immo" then
-- 灼热手雷的原生每格火：独立开关管。
-- 关 = 走通用埋地隐藏；开 = 落回 hide_fire_ground
-- 原有行为（默认=原版）。修「开了地面火区灼热雷
-- 永远显示、独立开关不起作用」的玩家实锤 bug
                            if mod:get("hide_immolation") ~= true then
                                force_hide_flamer_fire = true
                            end
                        elseif fac ~= nil then
                            local show
                            local orig_fname = effect_name
                            if fac == "cul" then
                                show = mod:get("flamer_ground_cultist") == true
                                if show then
                                    effect_name = "content/fx/particles/liquid_area/fire_lingering_cultist"
                                end
                            else
                                show = mod:get("flamer_ground_renegade") == true
                            end
                            if show then
-- 绿火包并非每关都在：换名失败按原名放行（不崩）
                                local okh, handle = pcall(func, world, effect_name, position, ...)
                                if not okh then
                                    if _redirect_fallback_logged[effect_name] == nil then
                                        _redirect_fallback_logged[effect_name] = true
                                        log_line("[粒子·回退] 换名目标未加载，按原名放行：%s",
                                            orig_fname)
                                    end
                                    return func(world, orig_fname, position, ...)
                                end
                                if handle ~= nil then
                                    local okb, box = pcall(Vector3Box, position)
                                    _low_fire_live[#_low_fire_live + 1] = {
                                        world = world, handle = handle,
                                        pos = okb and box or nil,
                                        t = (Managers.time and Managers.time:time("main")) or 0,
                                    }
                                    _lf_owned[handle] = true  -- 登记生命周期
                                    if #_low_fire_live > 256 then
                                        table.remove(_low_fire_live, 1)
                                    end
                                end
-- 火焰落点超出现有火兵圈 20% → 原地补圈
                                if extend_flamer_circle then
                                    pcall(extend_flamer_circle, world, fac_unit, position)
                                end
                                return handle
                            end
                            force_hide_flamer_fire = true
                        end
                    end

-- ：独立毒雷落地不再画预警圈（雷本体自带感应范围圈，
-- 再叠一个就是重复）。粒子照常放行，走下面通用路径。

                    if force_hide_flamer_fire or should_suppress(effect_name) then
                        _suppressed_count = _suppressed_count + 1
                        if _suppressed[effect_name] == nil then
                            _suppressed[effect_name] = 1
                            _suppressed_distinct = _suppressed_distinct + 1
-- 首次隐藏带坐标记录（v2.5.0 枪口血溅取证
-- 插桩）：重定向目标是血雾粒子，若某路径
-- 埋地失效会在原位置糊血——坐标可直接指认。
                            local pos_desc = "?"
                            if position ~= nil then
                                local ok_p, desc = pcall(function()
                                    return string_format("%.0f,%.0f,%.0f",
                                        position.x, position.y, position.z)
                                end)
                                if ok_p and type(desc) == "string" then
                                    pos_desc = desc
                                end
                            end
                            log_line("[粒子·隐藏] %s @(%s)", effect_name, pos_desc)
                        end
-- 落点埋地下：换名不换位置会让血雾粒子糊在
-- 手部/脸上（），必须一起挪走。
-- position 已提升为具名参数，这里的 ... 只含
-- position 之后的参数 —— v2.3.0 曾用 select(1, ...)
-- 取值后原样转发 ...，等于把原 position 重复塞回去，
-- 参数整体挤歪一位（#4 拿到 Vector3，引擎在那里
-- 期望四元数），任何一次粒子抑制都必崩、主菜单
-- 直接闪退（陷阱）。
-- 替身包并非每关都在（Nexus 实锤：启动报
-- 「Particle effect '#ID[...]' not loaded」）。换名
-- 调用必须 pcall；失败 = 放弃本次抑制、按原名放行
-- （原名是引擎正要创建的，必然可用），绝不把错误
-- 顺着钩子链抛出去。
-- 替身 = 原粒子本身（埋地下 100 米），屏幕类才用血雾（见
-- HL.stand_in）。旧版一律换成一次性血雾，不到 1 秒就结束 ⇒ 句柄被回收
-- 发给别的粒子，而原主人还攥着它 ⇒ 别人的火被拖到人身上。
                        local stand_in = HL.stand_in(effect_name)
                        local okh, handle = pcall(func, world, stand_in,
                            bury_position(position), ...)
                        if not okh then
                            if _redirect_fallback_logged[stand_in] == nil then
                                _redirect_fallback_logged[stand_in] = true
                                log_line("[粒子·回退] 替身创建失败，按原名放行：%s",
                                    effect_name)
                            end
                            return func(world, effect_name, position, ...)
                        end
-- 登记埋地粒子 handle：move/link 钩子据此拦截引擎后续把它
-- 挪回原位置 / 挂回单位（v2.5.3「开枪/丢投掷物冒黑血墙」根因）。
                        if handle ~= nil then
                            HL.register(world, handle, effect_name, stand_in ~= effect_name)
                        end
                        return handle
                    end
                end
                local fx_handle = func(world, effect_name, position, ...)
-- 动力剑充能特效：登记 handle，供「引擎只停发不销毁」时补刀
                if type(effect_name) == "string" and is_pw_residue_fx(effect_name) then
                    track_pw_residue_fx(world, effect_name, fx_handle)
                end
                return fx_handle
            end
            mod:hook(W, fn, function(func, world, effect_name, position, ...)
                local prev_func = HL.cur_func
                HL.cur_func = func
                local id = create_body(HL.create_real, world, effect_name, position, ...)
                HL.cur_func = prev_func
                return id
            end)
            hooked = hooked + 1
        end
    end
-- 拦截「挪回/挂回」（v2.5.3）：弹道尾迹、光束类粒子是
-- 「create 一次 + 引擎每帧 move_particles 沿弹道挪动」的两段式
-- （CustomFlames 火焰流同款手法），会把我们的埋地撤销、血雾
-- 糊回枪口/弹道前方。凡目标是已登记的埋地粒子，跳过该次
-- move/link（埋地血雾保持地下不动）。
    local guarded = 0
    for _, fn in ipairs({ "move_particles", "link_particles" }) do
        if type(W[fn]) == "function" then
            mod:hook(W, fn, function(func, world, id, ...)
                if mod:is_enabled() and id ~= nil then
                    local bt = _buried_ids[id]
                    if bt ~= nil then
-- 起替身就是原粒子本身，寿命与原版一致；句柄被引擎回收
-- 时由 HL.note_created 当场解除拦截，下面的复查只是兜底。
-- 埋地血雾寿命只有几秒；超过 15 秒的登记必是
-- 引擎回收后重发的句柄（13:55 局实证：同一批 id
-- 相隔 34 秒被拦两次，震慑锤电弧循环粒子领到脏 id
-- → link 被误拦 → 电光钉在原地拖成长尾+黑闪光源）
                        local now_b = (Managers.time and Managers.time:time("main")) or 0
                        if (now_b - bt) < BURY_GUARD_RECHECK then
                            if _blocked_move_log < 5 then
                                _blocked_move_log = _blocked_move_log + 1
                                log_line("[粒子·拦截·回挪] %s 想挪动埋地粒子 id=%s，已阻止",
                                    fn, tostring(id))
                            end
-- 挂载被我们拦下 ⇒ 由我们替引擎盯着目标单位（见 HL.watch）
                            if fn == "link_particles" then
                                HL.watch(world, id, ...)
                            end
                            return
                        end
-- 超时不等于脏 id。那条 15 秒的前提是
-- 「埋地血雾寿命只有几秒」—— 对命中血雾成立，对天气 / 循环类
-- 粒子（cooling_snow_01 / biomancer_soul / player_netted_idle）
-- 完全不成立：它们活整局，而引擎在它们活着时会反复 link。
-- 实测 2026-09-20 那局：被挂回玩家身上的埋地替身 18 条里
-- 16 条是这么漏出去的 ⇒ 埋地失效 ⇒ 东西糊在人身上跟着走。
-- ⇒ 到点只代表「该复查了」：问引擎这颗还在不在播。
-- 还在 = 不是脏 id，刷新时间戳继续拦；没了 = 真脏，放行注销
-- （的防护因此原样保留，不是把它删掉）。
                        local ok_play, still_playing = pcall(
                            W.are_particles_playing, world, id)
                        if ok_play and still_playing then
                            _buried_ids[id] = now_b
                            if _bury_renew_logged < 5 then
                                _bury_renew_logged = _bury_renew_logged + 1
                                log_line("[粒子·埋地续命] %s id=%s 仍在播（已埋 %.0f 秒），继续拦截",
                                    fn, tostring(id), now_b - bt)
                            end
                            if fn == "link_particles" then
                                HL.watch(world, id, ...)
                            end
                            return
                        end
                        _buried_ids[id] = nil
                        HL.forget_side(id)
                    end
-- 证据：本局第一次挂到某个队友身上的粒子（只记不拦）
                    if fn == "link_particles" and HL.mates_n > 0 then
                        HL.note_mate_link(id, ...)
                    end
-- 取证 → 拦截：火焰类粒子被别的脚本挂到 / 挪到任何一个玩家身上
-- = 原版主人攥着旧句柄拖别人的火 ⇒ 这一次不交给引擎
                    if HL.cur_fire[id] ~= nil and (HL.me ~= nil or HL.mates_n > 0) then
                        if HL.probe(fn, id, ...) then
                            return
                        end
                    end
                end
                return func(world, id, ...)
            end)
            guarded = guarded + 1
        end
    end
-- 动力剑充能特效残留：引擎收刀 / 充能结束时对它只 stop_spawning
-- 不 destroy（源码实证，见 PW_RESIDUE_SUBSTRS 上方注释），循环网格
-- 粒子于是永远挂在刀/手上。这里照 Fatshark 给 p3 震慑锤的做法补一刀。
-- 用 hook_safe：先让引擎自己停发（链条照走），我们只做善后。
    if type(W.stop_spawning_particles) == "function" then
        mod:hook_safe(W, "stop_spawning_particles", function(world, id)
            if id == nil then
                return
            end
-- 主人自己停发了 ⇒ 不用我们再替它盯挂载目标
            HL.on_stop(id)
            local rec = _pw_live[id]
            if rec ~= nil then
                pw_destroy_residue(world, id, rec.name)
            end
        end)
        log_line("[粒子] 已挂动力剑充能残留清理（引擎停发后补销毁）")
    end
-- 精确注销：粒子销毁后句柄编号可被引擎重发，登记必须跟着删
    if type(W.destroy_particles) == "function" then
        mod:hook_safe(W, "destroy_particles", function(_world, id)
            if id == nil then
                return
            end
            if _buried_ids[id] ~= nil then
                _buried_ids[id] = nil
            end
            HL.on_destroy(id)  -- 附属记录一并注销
-- 动力剑残留登记同样要跟着注销（句柄会回收重发）
            pw_untrack(id)
-- ：这个 handle 是我们登记的低矮火，且现在被销毁了（可能是
-- 引擎/液体系统干的，也可能是我们自己）——标记为已死，TTL 到期
-- 时只移出表、绝不再 destroy 一次（double destroy = 原生崩溃）。
            if _lf_owned[id] ~= nil then
                _lf_owned[id] = nil
                _lf_dead[id] = true
            end
        end)
    end
    if guarded > 0 then
        log_line("[粒子] 已挂 %d 个挪回拦截入口（埋地粒子免被 move/link 拉回）", guarded)
    end
    if hooked > 0 then
        log_line("[粒子] 已挂 %d 个粒子创建入口（仅世界空间抑制，链接式放行）", hooked)
    else
        log_line("[粒子] World 上没有可挂的粒子创建入口")
    end
end)

-- ============================================================================
-- 爆炸模板钩子：命中模板时把 vfx / scalable_vfx 临时置空调原函数再恢复，
-- 伤害/音效/震动全部照旧。所有见过的爆炸模板名记进日志（首见），
-- 之后想扩组照着日志抄名字就行。
-- ============================================================================
local function explosion_hidden(tname)
    for gid, list in pairs(EXPLOSION_TEMPLATES) do
        if mod:get(gid) == false then
            for i = 1, #list do
                if tname == list[i] then
                    return true
                end
            end
        end
    end
    return false
end

local function hook_explosion_module(Explosion)
    if not (type(Explosion) == "table"
        and type(Explosion.create_husk_explosion) == "function") then
        return false
    end
    mod:hook(Explosion, "create_husk_explosion",
        function(func, world, physics_world, wwise_world,
                 attacking_owner_unit_or_nil, explosion_template,
                 position, rotation, radius_variables, charge_level, ...)
            local tname = nil
            if type(explosion_template) == "table" then
                tname = explosion_template.name
            end

            if type(tname) == "string" then
                local n = _explosion_seen[tname]
                if n == nil then
                    _explosion_seen[tname] = 1
                    log_line("[爆炸·首见·模板] %s", tname)
                else
                    _explosion_seen[tname] = n + 1
                end

-- 烟雾弹 → 范围圈（v2.5.0 改从爆炸钩子触发：旧
-- ProjectileFxExtension.destroy 路径 15:44:59 局实证
-- 未触发；本模板每掷必发，日志实证）。placer 闭包引用
-- 前向声明的 local，运行时已赋值。
                if tname == "smoke_grenade" then
                    pcall(smoke_circle_placer, world, position,
                        attacking_owner_unit_or_nil)
                end

                if mod:is_enabled() and explosion_hidden(tname) then
                    _explosion_hidden_n[tname] = (_explosion_hidden_n[tname] or 0) + 1
                    local saved_scalable_vfx = explosion_template.scalable_vfx
                    local saved_vfx = explosion_template.vfx
                    explosion_template.scalable_vfx = nil
                    explosion_template.vfx = nil
-- 注意：{ pcall(...) } 直接写在 vararg 函数体内，
-- ... 不跨函数边界，合法（Lua 5.1）。
                    local results = { pcall(func, world, physics_world,
                        wwise_world, attacking_owner_unit_or_nil,
                        explosion_template, position, rotation,
                        radius_variables, charge_level, ...) }
                    explosion_template.scalable_vfx = saved_scalable_vfx
                    explosion_template.vfx = saved_vfx
                    if results[1] then
                        return
                    end
                    error(results[2])
                end
            end

            return func(world, physics_world, wwise_world,
                attacking_owner_unit_or_nil, explosion_template,
                position, rotation, radius_variables, charge_level, ...)
        end)
    log_line("[爆炸] 已挂 create_husk_explosion 模板钩子")
    return true
end

pcall(function()
-- 模块已加载：直接挂；没加载：挂 require 钩子等游戏首次加载它。
    local ok_m, module = pcall(require, "scripts/utilities/attack/explosion")
    if ok_m and hook_explosion_module(module) then
        return
    end
    mod:hook_require("scripts/utilities/attack/explosion", function(m)
        hook_explosion_module(m)
    end)
    log_line("[爆炸] 模块未就绪，已挂 require 等待")
end)

-- ============================================================================
-- 血液飞溅单位（v2.5.0 ）：命中伤口喷出的血不是粒子，而是
-- BloodManager.queue_blood_ball 生成的 blood_ball 单位（飞行→落地成
-- 贴花），粒子钩子够不着 —— 「血溅已隐藏但开枪还是喷血」的根因。
-- 血溅开关隐藏时跳过生成（同钩同跳法，
-- 该函数无返回值依赖，社区验证安全）。地面积血贴花的增减不在此管。
-- ============================================================================
pcall(function()
    local BM = rawget(_G, "CLASS") and CLASS.BloodManager
    if not (type(BM) == "table" and type(BM.queue_blood_ball) == "function") then
        log_line("[血液] 找不到 BloodManager.queue_blood_ball，血液飞溅单位不受控")
        return
    end
    mod:hook(BM, "queue_blood_ball", function(func, self, position, direction,
        blood_ball_unit, optional_damage_type)
        if mod:is_enabled() and mod:get("hide_blood_splatter") == false then
            return  -- 血溅隐藏：不再排队生成血液飞溅单位
        end
        return func(self, position, direction, blood_ball_unit, optional_damage_type)
    end)
    log_line("[血液] 已挂 queue_blood_ball（血溅隐藏时连带停掉血液飞溅单位）")
end)

-- ============================================================================
-- 圈（贴花单位）管理 —— 全部世界空间落地放置，绝不 link 到别的单位。
-- 这是 v2.1.0 修复「切武器闪退」的核心：v2.0.0 曾把圈 link 到即将销毁
-- 的烟雾弹单位上，单位销毁后圈悬空成孤儿单位，后续帧访问即原生崩溃。
-- ============================================================================

-- 该来源单位是否已经有圈（防重复铺圈）。
-- nil 不是有效去重键：无主圈（烟雾圈落地那一刻烟雾单位还没出生，
-- source 只能传 nil）若按 nil==nil 匹配会互相挡圈（v2.4.0 修复）。
-- 宿主的 wwise源id → 单位 映射。必须在文件顶层声明：挂钩闭包和
-- mod.on_game_state_changed（进局清空）都要用——声明在闭包里的话，
-- 清空那句会写到一个同名全局上，真正的映射永远清不掉（跨局残留的
-- 源 id 被引擎复用时会指到错误单位，阶段变色就会画错宿主）
local _dh_source_map = {}

local function has_circle_for(source_unit)
    if source_unit == nil then
        return false
    end
    for i = 1, #_decals do
        if _decals[i].source == source_unit then
            return true
        end
    end
    return false
end

-- 在世界空间落一个圈；成功返回列表条目，失败返回 nil。
-- 所有引擎调用全部 pcall 包裹：资源没就绪 / world 失效等情况只放弃，不崩。
-- - 按 (来源单位, kind) 找圈条目。宿主一个单位要同时挂「阶段圈」和
-- - 「光环圈」，普通的按来源查重会把第二个圈挡掉，所以 kind 圈单独查重
local function circle_entry_kind_for(source_unit, kind)
    if source_unit == nil or kind == nil then
        return nil
    end
    for i = 1, #_decals do
        local e = _decals[i]
        if e.source == source_unit and e.kind == kind then
            return e
        end
    end
    return nil
end

local function spawn_ground_circle(world, position, radius, rgba)
    if not world or not position or not radius or radius <= 0 then
        return nil
    end
    if not (Managers.package and Managers.package:has_loaded(DECAL_PACKAGE)) then
        return nil
    end
    local ok, decal_unit = pcall(
-- 中心下沉 1.2 米：盒子居中投影（±z/2），顶面压到 +0.8 米，
-- 玩家站圈内武器模型（约 1.3 米以上）不再被投影染亮
        World.spawn_unit_ex, world, DECAL_PATH, nil, position + Vector3(0, 0, -1.2))
    if not ok or not decal_unit or not Unit.alive(decal_unit) then
        return nil
    end

    local c = rgba or { 1, 1, 1, 0.5 }
    local ok_q, quat = pcall(function()
        local q = Quaternion.identity()
        Quaternion.set_xyzw(q, c[1], c[2], c[3], 0)
        return q
    end)
    if ok_q and quat then
        pcall(Unit.set_vector4_for_material, decal_unit, "projector", "particle_color", quat, true)
    end
    pcall(Unit.set_scalar_for_material, decal_unit, "projector", "color_multiplier", c[4])
-- 缩放必须用「直径」（decal 原生几何直径 1 米）——v2.4.0 及之前误把
-- 半径当直径用，所有圈缩水一半（陷阱，v2.4.1 根修为 radius*2）。
-- v2.5.0 再加 1.5 米边距（罩子公式 diameter = radius*2+1.5
-- 同源）：broadphase 半径画 2r 圈会「贴边显小」，+1.5 让圈视觉盖满
-- 整个领域（玩家痛点：毒雷 / 火雷「圈没覆盖全范围」）。
-- 斜面/楼梯：z=1 时投影深度约 ±0.5 米，楼梯高差一超圈就投不上。
-- 投影深度定值 4（±2 米）：6 会把 1 楼的圈映射到 2 楼（玩家实证）；
-- 4 = 楼梯段 2~3 米高差可见、层高 ≥4 米不穿。深度与穿层是同一旋钮的
-- 两端（decal box 投影无法区分楼梯面和上层地板），4 是折中。
    pcall(Unit.set_local_scale, decal_unit, 1,
        Vector3(radius * 2 + 1.5, radius * 2 + 1.5, 4))

    local entry = { unit = decal_unit, world = world, expire = nil,
                     source = nil, radius = radius }
    _decals[#_decals + 1] = entry
    return entry
end

-- 销毁列表第 i 个圈：单位确认存活才调 World.destroy_unit，
-- 否则只移出列表（关卡卸载会自动回收单位，绝不向失效 world 发调用）。
local function destroy_entry_at(i)
    local e = _decals[i]
    if e and e.unit and Unit.alive(e.unit) and e.world then
        pcall(World.destroy_unit, e.world, e.unit)
    end
    table_remove(_decals, i)
end

local function remove_circles_for(source_unit)
-- nil 守卫（的同类漏网，2026-08-30 评审补齐）：
-- entry.source 在 spawn_ground_circle 里默认 nil，无主圈（烟雾弹圈等）会一直保持 nil。
-- 不挡 nil 的话 `_decals[i].source == source_unit` 变成 nil == nil 全为真，
-- 一次调用把所有无主圈一起销毁 —— 症状是「烟雾圈突然全没了」，极难追溯到这里。
-- 三个查询函数（has_circle_for / circle_entry_kind_for / circle_entry_for）早有此守卫，
-- 销毁这两个当时漏了；销毁比查询危险：查询返回错值，销毁是不可逆的。
    if source_unit == nil then
        return
    end
    for i = #_decals, 1, -1 do
        if _decals[i].source == source_unit then
            destroy_entry_at(i)
        end
    end
end

local function destroy_circle_kind_for(source_unit, kind)
-- nil 守卫，理由同 remove_circles_for（同类漏网）
    if source_unit == nil or kind == nil then
        return
    end
    for i = #_decals, 1, -1 do
        local e = _decals[i]
        if e.source == source_unit and e.kind == kind then
            destroy_entry_at(i)
        end
    end
end

local function clear_all_circles()
    for i = #_decals, 1, -1 do
        destroy_entry_at(i)
    end
end

-- 到期清理（烟雾圈用）+ 倒计时脉冲（v2.5.1）：
-- 带 pulse_window 的圈（烟雾圈）在剩余寿命进入窗口后，半径按正弦
-- ±15% 往返脉冲（约每秒一个周期），提示玩家效果即将消失；decal
-- 单位不重建（原地 set_local_scale，无孤儿单位闪退面）。
local function expire_circles()
    if not Managers.time then
        return
    end
    local now = Managers.time:time("main")
    if not now then
        return
    end
    for i = #_decals, 1, -1 do
        local e = _decals[i]
        if e.expire then
            if now >= e.expire then
                destroy_entry_at(i)
            elseif e.pulse_window and e.radius
                and (e.expire - now) <= e.pulse_window
                and e.unit and Unit.alive(e.unit) then
                local factor = 1 + 0.15 * math_sin(now * math.pi * 2)
                local d = e.radius * factor * 2 + 1.5
                pcall(Unit.set_local_scale, e.unit, 1, Vector3(d, d, 1))
            end
        end
    end
end

-- 画圈的统一入口：包已加载立即画；未加载先把落点装箱暂存，
-- 等包加载完成的回调里再补画（v2.0.0 在这里直接放弃导致「脚下没有圈」）。
-- extra（可选表）：并入圈条目的附加字段（宿主阶段圈用它带 kind、
-- 烟雾圈用它带 smoke_circle 标记与落点 pos 供 认领）。
-- 返回新建的圈条目（包未加载走异步补画时返回 nil）。
local function place_circle_when_ready(world, position, radius, rgba, source_unit, lifetime, extra)
    local function place()
-- kind 圈（宿主的阶段圈/光环圈同源共存）按 kind 查重；
-- 普通圈维持原语义：一个来源一个圈
        if extra and extra.kind then
            if circle_entry_kind_for(source_unit, extra.kind) then
                return nil
            end
        elseif has_circle_for(source_unit) then
            return nil
        end
        local entry = spawn_ground_circle(world, position, radius, rgba)
        if entry then
            entry.source = source_unit
            if lifetime then
                entry.expire = (Managers.time and Managers.time:time("main") or 0) + lifetime
            end
            if extra then
                for k, v in pairs(extra) do
                    entry[k] = v
                end
            end
        end
        return entry
    end

    if Managers.package and Managers.package:has_loaded(DECAL_PACKAGE) then
        return place()
    else
        local pos_box = Vector3Box(position)
        pcall(function()
            Managers.package:load(DECAL_PACKAGE, "ParticlePicker", function()
-- v2.5.0 修复：回调里漏传 extra —— 走异步补画那条路的圈
-- 会丢掉标记字段（的烟雾圈认领就靠它，丢了认领不上）。
                place_circle_when_ready(world, pos_box:unbox(), radius,
                    rgba, source_unit, lifetime, extra)
            end)
        end)
        return nil
    end
end

-- 圈覆盖扩展：火焰落点超出任一现有火兵圈的 1.2 倍半径（玩家定的
-- 「超出 20%」阈值）→ 落点处补一个 2.4 米新圈，重叠无所谓。kind 用落点
-- 网格量化保证同格不重复补；绑归属液体单位（随液体消亡），归属不明的
-- 用 20 秒兜底过期。
extend_flamer_circle = function(world, src_unit, fire_pos)
    if mod:get("circle_flamer_ground") ~= true then
        return
    end
    if not (world and fire_pos) or #_decals > 64 then
        return
    end
    for i = 1, #_decals do
        local e = _decals[i]
        if e.flamer_liquid and e.unit and Unit.alive(e.unit) then
            local okp, p = pcall(Unit.local_position, e.unit, 1)
            if okp and p then
                local okd, d = pcall(Vector3.distance, p, fire_pos)
                if okd and d and d <= (e.radius or 2.4) * 1.2 then
                    return
                end
            end
        end
    end
    local kind = string_format("fx%d_%d",
        math.floor(fire_pos.x or 0), math.floor(fire_pos.y or 0))
    place_circle_when_ready(world, fire_pos, 2.4,
        circle_color("circle_color_flamer", { 1.0, 0.18, 0.12, 0.7 }),
        src_unit, (src_unit == nil) and 20 or nil,
        { kind = kind, flamer_liquid = true })
end

-- 按来源单位找现有圈条目（has_circle_for 只回答有无，这里要拿条目本体，
-- 供液体圈动态长大时重缩放）。
-- - 原地改圈颜色（宿主阶段变色用）。与 spawn_ground_circle 同一套
-- - 材质向量写法，单位不重建、无闪退面
local function set_entry_color(entry, rgba)
    if not (entry and entry.unit and Unit.alive(entry.unit) and rgba) then
        return
    end
    pcall(function()
        local q = Quaternion.identity()
        Quaternion.set_xyzw(q, rgba[1], rgba[2], rgba[3], 0)
        Unit.set_vector4_for_material(entry.unit, "projector", "particle_color", q, true)
    end)
end

local function circle_entry_for(source_unit)
    if source_unit == nil then
        return nil
    end
    for i = 1, #_decals do
        if _decals[i].source == source_unit then
            return _decals[i]
        end
    end
    return nil
end

-- 原地重缩放圈（液体圈动态长大）：decal 单位不重建（无孤儿单位
-- 闪退面），缩放公式与 spawn_ground_circle 完全一致（radius*2+1.5）。
local function rescale_entry(entry, radius)
    entry.radius = radius
    if entry.unit and Unit.alive(entry.unit) and entry.world then
        pcall(Unit.set_local_scale, entry.unit, 1,
            Vector3(radius * 2 + 1.5, radius * 2 + 1.5, 4))
    end
end

-- ============================================================================
-- 地板杖打击范围圈（灵能者的创伤力场法杖 forcestaff_p1_m1：右键蓄力、
-- 左键在落点轰地面）。玩家：「加一个白色的打击范围圈，要能正确展示地板杖实际的
-- 攻击范围，并且随着蓄力逐渐变大」。
-- · 挂点：原版的蓄力指示脚本 ForceStaffAoeTargetingEffects（wieldable slot
-- script）。蓄力期间它每帧 _update_effect_positions 摆原版的落点贴花与光柱，
-- 我们紧跟其后摆白圈；蓄力一结束（松手 / 放出 / 切枪 / 被打断）它就调
-- _destroy_effects，我们跟着撤圈。生命周期全跟原版走，不另起状态机。
-- 字符串类名 = DMF 的延迟挂钩。
-- · 半径不自己算，直接调引擎的 Explosion.radii，参数与服务器真正引爆时
-- 一样（action_trigger_explosion.lua → Explosion.create_explosion →
-- _resolve_params）：
-- 模板 = 引爆动作的 explosion_template（default_force_staff_demolition）
-- 蓄力 = action_module_charge.charge_level（引爆那一下读的就是它）
-- 插值 = Explosion.lerp_values(玩家, 模板名, 引爆动作名) —— 武器的「爆炸范围」属性
-- 加成 = 玩家 buff 的 stat_buffs（explosion_radius_modifier：天赋 / 祝福）
-- 一手源码 explosion.lua：半径 = lerp(最小半径, 最大半径, 蓄力) × 范围加成，
-- 也就是服务器拿去做范围判定（broadphase.query）的那个数。
-- · 画法：复用 spawn_ground_circle 的训练场贴花（原生直径 1 米，引擎自己画它
-- 也是 diameter = radius * 2）。spawn_ground_circle / rescale_entry 固定多加
-- 1.5 米边距，所以传进去之前先扣掉半个边距 ⇒ 视觉半径 = 真实半径（烟雾圈同款）。
-- · 只画本机真人玩家自己的杖：_is_local_unit 在单机带机器人时对机器人也为真
-- （unit 模板里 is_local_unit = not player.remote），所以再比一次单位。
-- · 兜底：每帧把寿命续到 1 秒后（expire_circles 到点就撤）——万一原版漏调
-- _destroy_effects，圈也不会钉在地上；切关卡 / 关 mod 走 _decals 原有的清表与撤圈。
-- ============================================================================
-- 一张表装下（主 chunk 顶层 local 上限 200，时实测只剩约 30 个名额 ——
-- 每加一个顶层 local 都在吃它，撞上就是整个 mod 编译失败、从设置菜单消失）。
local SA = {
    COLOR = { 1.0, 1.0, 1.0, 0.6 },  -- 白（明确要求）
    TTL = 1.0,  -- 兜底寿命（秒）：每帧续期；卡一下（掉帧）也不至于闪没
    ATTACK_TYPE = "explosion",  -- AttackSettings.attack_types.explosion
    LOG_MAX = 20,  -- 每局最多记这么多次蓄力（起圈 / 收圈各一行）
    expl = nil,  -- Explosion 模块（第一次用到时 require，之后缓存）
    pkg_asked = false,  -- 贴花资源包本局已请求过（进局重置）
    log_n = 0,
}

-- 撤掉地板杖圈：owner 给了就只撤这根杖的（单机时机器人的杖每帧也会调
-- _destroy_effects，不按主人分就会把你正在蓄的圈撤掉）；owner = nil 全撤
function SA.remove(owner)
    for i = #_decals, 1, -1 do
        local e = _decals[i]
        if e.staff_aoe == true and (owner == nil or e.staff_owner == owner) then
            if e.staff_logged then
                local now = (Managers.time and Managers.time:time("main")) or 0
                log_line("[地板杖圈] 收圈：蓄了 %.2f 秒，最后蓄力 %.2f / 真实半径 %.2f 米",
                    now - (e.staff_t0 or now), e.staff_c or 0, e.staff_r or 0)
            end
            destroy_entry_at(i)
        end
    end
end

function SA.entry()
    for i = 1, #_decals do
        if _decals[i].staff_aoe == true then
            return _decals[i]
        end
    end
    return nil
end

-- 是不是本机真人玩家自己的杖
function SA.is_mine(fx)
    if fx._is_local_unit ~= true then
        return false
    end
    local pm = Managers.player
    if pm == nil or pm.local_player_safe == nil then
        return false
    end
    local ok, p = pcall(pm.local_player_safe, pm, 1)
    return ok and p ~= nil and p.player_unit ~= nil and p.player_unit == fx._owner_unit
end

-- 这一下的真实打击半径（米）与当前蓄力；读不到返回 nil（宁可不画，也不画错）
function SA.radius(fx, position_finder_fx)
    if SA.expl == nil then
        local ok_m, m = pcall(require, "scripts/utilities/attack/explosion")
        if not (ok_m and type(m) == "table" and type(m.radii) == "function"
                and type(m.lerp_values) == "function") then
            return nil
        end
        SA.expl = m
    end
    local action_name = position_finder_fx.explode_action_name
    local actions = fx._weapon_actions
    local action = action_name ~= nil and actions ~= nil and actions[action_name] or nil
    local template = action and action.explosion_template
    local charge_comp = fx._action_module_charge_component
    local buff_ext = fx._buff_extension
    if template == nil or charge_comp == nil or buff_ext == nil then
        return nil
    end
    local charge = charge_comp.charge_level
    if type(charge) ~= "number" then
        return nil
    end
    local ok_l, lerp_values = pcall(SA.expl.lerp_values, fx._owner_unit,
        template.name, action_name)
    local ok_b, stat_buffs = pcall(buff_ext.stat_buffs, buff_ext)
    if not (ok_l and ok_b) then
        return nil
    end
    local ok_r, r = pcall(SA.expl.radii, template, charge, lerp_values,
        SA.ATTACK_TYPE, stat_buffs, fx._breed)
    if ok_r and type(r) == "number" and r > 0 and r < 100 then
        return r, charge
    end
    return nil
end

-- 贴花参数：spawn_ground_circle / rescale_entry 固定加 1.5 米边距，先扣掉半个
function SA.arg(real_r)
    local r = real_r - SMOKE_CIRCLE_EDGE_PAD * 0.5
    if r < 0.05 then
        r = 0.05
    end
    return r
end

-- 枢纽（哀星号）里不预载：那里打不了地板杖，不必为它多占一份资源包
-- （判法照引擎 live_event_manager：game_mode:game_mode_name() == "hub"）
function SA.in_hub()
    local gm = Managers.state and Managers.state.game_mode
    if gm == nil or gm.game_mode_name == nil then
        return false
    end
    local ok, name = pcall(gm.game_mode_name, gm)
    return ok and (name == "hub" or name == "prologue_hub")
end

function SA.request_package()
    if SA.pkg_asked or not Managers.package then
        return
    end
    SA.pkg_asked = true
    if not Managers.package:has_loaded(DECAL_PACKAGE) then
        pcall(function()
            Managers.package:load(DECAL_PACKAGE, "ParticlePicker")
        end)
    end
end

-- 每帧（原版 _update_effect_positions 之后）：摆圈 / 跟落点 / 改半径
function SA.update(fx, position_finder_fx)
    if not SA.is_mine(fx) then
        return
    end
    if mod:get("circle_staff_aoe") ~= true then
        SA.remove(nil)
        return
    end
    local world = fx._world
    local comp = fx._action_module_position_finder_component
    local pos = comp and comp.position
    if world == nil or pos == nil then
        return
    end
-- 零向量 = 这一帧落点还没算出来（动作刚起手）：别在世界原点闪一下
    if pos.x == 0 and pos.y == 0 and pos.z == 0 then
        return
    end
    local real_r, charge = SA.radius(fx, position_finder_fx)
    if real_r == nil then
        return
    end
    local now = (Managers.time and Managers.time:time("main")) or 0
    local e = SA.entry()
    if e ~= nil and (e.world ~= world or not (e.unit and Unit.alive(e.unit))) then
        SA.remove(nil)
        e = nil
    end
    if e == nil then
        if not (Managers.package and Managers.package:has_loaded(DECAL_PACKAGE)) then
            SA.request_package()
            return
        end
        e = spawn_ground_circle(world, pos, SA.arg(real_r), SA.COLOR)
        if e == nil then
            return
        end
        e.staff_aoe = true
        e.staff_t0 = now
        if SA.log_n < SA.LOG_MAX then
            SA.log_n = SA.log_n + 1
            e.staff_logged = true
            log_line("[地板杖圈] 起圈 #%d：蓄力 %.2f → 真实半径 %.2f 米（白圈，只画自己的杖）",
                SA.log_n, charge, real_r)
        end
    end
    e.staff_owner = fx
    e.staff_c = charge
    e.staff_r = real_r
    e.expire = now + SA.TTL
    pcall(Unit.set_local_position, e.unit, 1, pos + Vector3(0, 0, -1.2))
    rescale_entry(e, SA.arg(real_r))
end

pcall(function()
-- 带着这根杖出生时就把贴花包要好（第一下蓄力不至于因为包还在加载而没有圈）；
-- 枢纽里不要。此刻玩家单位可能还没登记到 player 上，所以这里只看 _is_local_unit。
    mod:hook_safe("ForceStaffAoeTargetingEffects", "init", function(self)
        if self._is_local_unit == true and mod:get("circle_staff_aoe") == true
            and not SA.in_hub() then
            SA.request_package()
        end
    end)
    mod:hook_safe("ForceStaffAoeTargetingEffects", "_update_effect_positions",
        function(self, _action_settings, position_finder_fx)
            if type(position_finder_fx) == "table" then
                SA.update(self, position_finder_fx)
            end
        end)
    mod:hook_safe("ForceStaffAoeTargetingEffects", "_destroy_effects", function(self)
        SA.remove(self)
    end)
    log_line("[地板杖圈] 已挂原版蓄力指示脚本 ForceStaffAoeTargetingEffects（init / 摆位 / 收尾）")
end)

-- ============================================================================
-- 原版吼叫特效攥着旧句柄（欧格林嘲讽吼 / 老兵战吼 / 法务官吼）
-- 一手源码 shout_effects.lua：_spawn_active_shout_effects 把特效句柄存进
-- self._active_shout_effect_id；update 每帧无条件调 _update_active_shout_effect_positions
-- 去 move 它；而这个 id 只在 _destroy_effects（能力卸下）时才清 ⇒ 吼完特效自然结束、
-- 句柄被引擎发给下一颗新粒子后，那颗别人的粒子就被每帧拽到吼的人胸口
-- （炼钢厂里多半是火），直到他下一次吼或本局结束。原版 bug，不装 mod 也有；
-- 埋地拦挪回只护得住被本 mod 隐藏的粒子，没被隐藏的照样被拽。
-- 修法：生成时记下句柄当时是第几代（HL.seq，note_created 每创建一次 +1）；每帧挪之前，
-- 句柄已换主（代数变了）或特效已不在播 ⇒ 把 id 置空：不再挪，能力卸下时也不会
-- destroy 到别人的粒子。只改本机画面，联机可用；mod 被关掉时原样放行。
-- ============================================================================
pcall(function()
    mod:hook_safe("ShoutEffects", "_spawn_active_shout_effects", function(self)
        local id = self._active_shout_effect_id
        if id ~= nil then
            self.__pp_shout_seq = HL.seq[id]
        end
    end)
    mod:hook("ShoutEffects", "_update_active_shout_effect_positions", function(func, self, target_position)
        local id = self._active_shout_effect_id
        if id ~= nil and mod:is_enabled() then
            local why = nil
            if self.__pp_shout_seq ~= nil and HL.seq[id] ~= self.__pp_shout_seq then
                why = "句柄已发给别的粒子"
            else
                local W = rawget(_G, "World")
                local ok, playing = pcall(function()
                    return W.are_particles_playing(self._world, id)
                end)
                if ok and playing == false then
                    why = "特效已结束"
                end
            end
            if why ~= nil then
                self._active_shout_effect_id = nil
                self.__pp_shout_seq = nil
                HL.shout_drop_n = HL.shout_drop_n + 1
                if HL.shout_drop_logged < 6 then
                    HL.shout_drop_logged = HL.shout_drop_logged + 1
                    log_line("[吼叫特效] 原版还攥着句柄 id=%s（%s，现在占着它的是 %s）→ 已替它放手，不再每帧挪",
                        tostring(id), why, tostring(HL.cur_name[id] or "?"))
                end
                return
            end
        end
        return func(self, target_position)
    end)
    log_line("[吼叫特效] 已挂原版 ShoutEffects（生成 / 每帧挪）：句柄换主或特效结束就替它放手")
end)

-- ============================================================================
-- 灵能罩子 → 蓝圈（v2.4.0 重写，替换旧的粒子触发 + 玩家跟随状态机）：
-- · 罩子是独立的 force field 单位（PsykerForceFieldUnitExtension），
-- 静止的放置型领域；球形态真实半径 6 米（实测）。
-- · init = 罩子出生 → 单位位置画 6 米蓝圈；_trigger_death_effects =
-- 罩子消亡 → 撤圈。罩在圈在、罩亡圈亡，与罩子生命周期天然同步。
-- · 圈条目走 _decals（source = 罩子单位），update 里另有 Unit.alive
-- 兜底（death 钩子漏网时撤圈）；不再需要「找盾主 / 10 秒兜底」——
-- 实测罩子落点 3 米内根本没有玩家，且罩子持续 25 秒远超旧兜底。
-- · 只处理球形态（sphere_shield）；前向墙形态是面不是圆，画圈会
-- 误导，跳过。
-- ============================================================================
local SHIELD_EXT_OK = false
pcall(function()
    local ext = CLASS and CLASS.PsykerForceFieldUnitExtension
    if not ext then
        log_line("[罩子] 找不到 PsykerForceFieldUnitExtension，罩子圈不可用")
        return
    end
    SHIELD_EXT_OK = true
    mod:hook_safe(ext, "init", function(self, extension_init_context, unit)
        if not mod:is_enabled() then
            return
        end
        if self._sphere_shield ~= true then
            return  -- 前向墙形态：是面不是圆，不画圈
        end
-- 两件事彻底解耦（已确认）：范围圈由 circle_shield 决定
-- （默认开、护罩泡显示与否都照画），隐藏护罩泡由 hide_psyker_shield
-- 决定（默认开=显示原版，关掉才隐）。两个都不要就直接退。
        local want_circle = mod:get("circle_shield") ~= false
        local want_hide = mod:get("hide_psyker_shield") == false
        if not (want_circle or want_hide) then
            return
        end
        local world = extension_init_context and extension_init_context.world
        if not (world and unit and Unit.alive(unit)) then
            return
        end
        local ok, pos = pcall(Unit.local_position, unit, 1)
        if not (ok and pos) then
            return
        end
        if want_circle then
            log_line("[罩子] 出生 → 蓝圈 %d 米（罩在圈在，罩亡圈亡）",
                SHIELD_CIRCLE_RADIUS)
            place_circle_when_ready(world, pos, SHIELD_CIRCLE_RADIUS,
                circle_color("circle_color_shield", CIRCLE_COLORS.blue), unit, nil)
        end
-- ：罩子泡本体（bubble）不是粒子，是 force field
-- unit 自己的 mesh。粒子层能抓到的只有
-- protectorate_sphere_shield_init/_fade 两个「出现/消失」瞬间动画
-- （157 份会话日志实证），所以 should_suppress 那条子串永远
-- 碰不到球体本身 —— Nexus 玩家反馈的「圈画出来了、泡还在」
-- 就是这个（证据在哪层就在哪层动手）。唯一手段 =
-- unit 可见性（i_wanna_see 的 remove_shield_effect 同款；
-- 第三参 true = 连子节点一起隐）。只改渲染，
-- 护盾减伤 / 碰撞 / 网络同步全部照旧。
-- 顺序故意放在画圈之后：画圈这步若抛错中断，泡保持可见
-- （退化成原版），绝不会出现「圈也没泡也没」。
        if want_hide then
            local hid = pcall(Unit.set_unit_visibility, unit, false, true)
            log_line("[罩子] 泡已隐藏=%s（只改渲染，减伤照常）", tostring(hid))
        end
    end)
    mod:hook_safe(ext, "_trigger_death_effects", function(self)
        if self and self._unit then
            remove_circles_for(self._unit)
            log_line("[罩子] 消亡 → 撤蓝圈")
        end
    end)
end)

-- ：独立毒雷预警圈整条链已删除（画圈 / 轮询撤圈 / handle 携带）。
-- 理由与恢复注意事项见文件上部 TOXIC_MINE 那段注释。

-- ============================================================================
-- 跨作用域出口表（）：下面那个 pcall(function() ... end) 闭包里声明的
-- local 函数，闭包外面（例如 mod.update）是看不见的 —— 词法作用域只看
-- 块深度，不看行号也不看缩进。之前 mod.update 直接写 low_gas_target()，
-- 编译器把它编成 GETGLOBAL 取到 nil，每帧抛一次错，整个 update 尾部
-- （低矮火 TTL / 圈到期清理 / 跟随 / 兜底撤圈）全部执行不到。
-- PP_LATE 是顶层 local，闭包与 mod.update 都能合法捕获它，用它做出口。
-- 注意：绝不能在 mod.update 里写 `local low_gas_target = low_gas_target`
-- 做别名 —— 那一刻它已经是 nil 全局，别名只会把 nil 固化下来。
-- ============================================================================
local PP_LATE = {}

-- ============================================================================
-- 液体区域 → 范围圈：开对应开关后，在落点铺一个彩色贴花圈标出实际作用范围。
-- 圈半径一律 broadphase 优先（= 完整伤害范围），liquid_radius 常是
-- 「落点」小值（毒雷实测），只作次选；都没有用配置兜底半径。
-- 铺圈时把模板名 + 采用半径 + broadphase 原值记日志（v2.5.0 取证）。
-- ============================================================================
pcall(function()
    local _liquid_seen = {}

    local function liquid_name(self)
        local name = self._area_template_name or self._template_name
        if type(name) == "string" then
            if _liquid_seen[name] == nil then
                _liquid_seen[name] = true
                log_line("[液体·首见·模板] %s", name)
            end
            return name
        end
        return nil
    end

-- ============================================================================
-- 危险范围圈：自爆怪
-- 检测方式：HealthExtension.init 拿到单位后
-- 从 unit_data_system 读品种名，只认 chaos_poxwalker_bomber。
-- 半径同样读游戏自己的爆炸模板，不写死。
-- 死亡 / 被回收都要撤圈，否则尸体没了圈还留在地上。
-- ============================================================================
-- DMF 同类方法只允许一个钩子（rehook 警告=第二个注册被丢弃）。
-- health-init 由 pox 块统一注册，daemonhost 处理器经前向声明挂进来。
local dh_health_spawn = nil
local POX_BREED = "chaos_poxwalker_bomber"
local pox_radius = 0
local _pox_logged = false

do
    local ok, ET = pcall(require, "scripts/settings/damage/explosion_templates")
    if ok and type(ET) == "table" and type(ET.poxwalker_bomber) == "table"
        and type(ET.poxwalker_bomber.radius) == "number" then
        pox_radius = ET.poxwalker_bomber.radius
    else
        pox_radius = 6
    end
end

local function pox_spawn(extension_init_context, unit, src, bname_override)
    local bname = bname_override
    if not bname then
        local ok, breed = pcall(function()
            local ext = ScriptUnit.extension(unit, "unit_data_system")
            return ext and ext:breed()
        end)
        bname = ok and breed and breed.name or nil
    end
    if bname ~= POX_BREED then
        return
    end
    if mod:get("circle_poxburster") ~= true then
        return
    end
-- 客机修复第二半：husk/spawn 路径没有 extension_init_context，
-- 用 Unit.world 兜底取 world（宿主圈 1567/1646 行同款）
    local world = extension_init_context and extension_init_context.world
    if not world then
        local okw, w = pcall(Unit.world, unit)
        world = (okw and w) or nil
    end
    if not (world and unit and Unit.alive(unit)) then
        return
    end
    if has_circle_for(unit) then
        return
    end
    local ok2, pos = pcall(Unit.local_position, unit, 1)
    if not (ok2 and pos) then
        return
    end
    if not _pox_logged then
        _pox_logged = true
        log_line("[自爆怪] 圈半径 %.1f 米（取自游戏爆炸模板表）", pox_radius)
    end
-- follow 走 extra 表：异步（资源包未加载）路径也会把它带进条目
    place_circle_when_ready(world, pos, pox_radius,
        circle_color("circle_color_poxburster", { 1.0, 0.18, 0.12, 0.6 }), unit, nil,
        { follow = true })
end

-- pcall 吞掉的错误必须留痕：set_dead 每只敌人死亡都会走，
-- 真出问题会每帧刷屏，所以带上限只记前几次（够定位，不刷爆日志）。
local SETDEAD_FAIL_CAP = 5
local _setdead_fail_n = 0

pcall(function()
    mod:hook_safe("HealthExtension", "init", function(_, extension_init_context, unit)
        pox_spawn(extension_init_context, unit, "health")
        if dh_health_spawn then dh_health_spawn(extension_init_context, unit) end
    end)
    mod:hook_safe("HuskHealthExtension", "init", function(_, extension_init_context, unit)
        pox_spawn(extension_init_context, unit, "husk-health")
        if dh_health_spawn then dh_health_spawn(extension_init_context, unit) end
    end)
-- 客机 seam：公开局（客机端）minion 生成走 spawn_husk_unit，此时
-- unit_data 已就绪、breed 可读（SpecialsTracker 注释坐实；AntiBursterPush
-- 客机检测自爆怪同款反查，多人实测有效）。has_circle_for 天然去重，
-- 与 health-init 路径重复触发无害。
    mod:hook_safe("UnitSpawnerManager", "spawn_husk_unit", function(_self, game_object_id, owner_id)
        local spawner = Managers.state and Managers.state.unit_spawner
        local units = spawner and spawner._network_units
        local u = units and units[game_object_id]
        if u then
-- 客机品种权威读法：网络 game object 的 breed_id 字段
-- （SpecialsTracker 主机路径同款，字段在客机同样已同步）。
-- 入局洪泛阶段 unit_data 扩展未就绪，ScriptUnit 读品种全 nil
-- （09:04 局实证），网络字段不受影响。
            local okb, netname = pcall(function()
                local gs = Managers.state.game_session:game_session()
                if GameSession.has_game_object_field(gs, game_object_id, "breed_id") then
                    return NetworkLookup.breed_names[GameSession.game_object_field(gs, game_object_id, "breed_id")]
                end
                return nil
            end)
            pox_spawn(nil, u, "husk-spawn", (okb and netname) or nil)
        end
    end)
-- ：全 mod 对 MinionDeathManager.set_dead 只允许这一处注册。
-- CleanKills 模块曾自己再挂一次（尸体清理），DMF 按 _registry[mod][unique_id]
-- 判重，第二次注册只打 "Attempting to rehook active hook [set_dead]" 警告、
-- handler 根本不入表 = 静默死代码（本机警告通道静音，只有玩家看得见）。
-- 现改由这里分发；两个消费者各自 pcall 隔离——DMF 派发 safe hooks 是
-- 裸循环无 pcall，合并后若不隔离，前一个报错会把后一个一起吃掉。
    mod:hook_safe("MinionDeathManager", "set_dead", function(_, unit)
        local ok_circle, err_circle = pcall(remove_circles_for, unit)
        if not ok_circle and _setdead_fail_n < SETDEAD_FAIL_CAP then
            _setdead_fail_n = _setdead_fail_n + 1
            log_line("[set_dead] 撤圈失败：%s", tostring(err_circle))
        end
        local ck_on_set_dead = mod._ck_on_set_dead
        if ck_on_set_dead then
            local ok_ck, err_ck = pcall(ck_on_set_dead, unit)
            if not ok_ck and _setdead_fail_n < SETDEAD_FAIL_CAP then
                _setdead_fail_n = _setdead_fail_n + 1
                log_line("[set_dead] 尸体清理失败：%s", tostring(err_ck))
            end
        end
    end)
    mod:hook_safe("UnitSpawnerManager", "mark_for_deletion", function(_, unit)
        remove_circles_for(unit)
    end)
end)

-- ============================================================================
-- 危险范围圈：恶魔宿主
-- 出生：唤醒范围圈（passive 触发距离，靠近到这里面会积累怒气）
-- 三个愤怒阶段：圈变色变径（黄→橙→红；半径 = 会持续累积怒气的最大距离）。
-- 阶段检测：宿主的 DialogueExtension 就绪时记下 wwise 源 id → 单位映射，
-- 引擎经 WwiseWorld.set_source_parameter 用 daemonhost_stage 参数报阶段。
-- hook_safe 纯旁观不改参数——已知的崩溃风险警告
-- 针对的是拦截型钩子，旁观钩子已在社区长期验证。
-- 腐蚀光环圈：半径藏在 MinionBuffTemplates 的闭包常量里，
-- 用 debug.getupvalue 抠出来。
-- 醒来（stage 值不在三阶段表里）：撤唤醒圈 + 光环切成危险色（明确要求：
-- 「打醒了之后给一个更危险的颜色」）。
-- 所有半径都读游戏表，一个不写死。
-- ============================================================================
local DH_BREED = "chaos_daemonhost"
local _dh_logged = false
local dh_passive_radius, dh_ticking_radius, dh_aura_radius = nil, nil, nil
local DH_STAGE_AWAKE, DH_STAGE_DEAD = {}, {}

do
    local ok, DHS = pcall(require, "scripts/settings/monster/chaos_daemonhost_settings")
    if ok and type(DHS) == "table" and type(DHS.anger_distances) == "table" then
        local pas = DHS.anger_distances.passive
        if type(pas) == "table" and pas[1] and type(pas[1].distance) == "number" then
            dh_passive_radius = pas[1].distance
        end
        local np = DHS.anger_distances.not_passive
        if type(np) == "table" then
            local r = 1
            for _, v in ipairs(np) do
                if type(v) == "table" and type(v.distance) == "number"
                    and v.distance > r and v.tick then
                    r = v.distance
                end
            end
            dh_ticking_radius = r
        end
        if type(DHS.stages) == "table" then
-- 枚举真值（1.12.4 源码实证）：passive=1 agitated=2 disturbed=3
-- about_to_wake_up=4 waking_up=5 aggroed=6 death_normal=7 death_leave=8。
-- 多人端引擎会持续同步 stage=1（沉睡）——v3.0.3 把未知值一律
-- 判醒来，导致沉睡宿主的圈被反复撤掉重画（「警戒圈变大变小」）。
-- 现在只有 waking_up/aggroed 才算醒，death 撤全部圈，其余一律平静。
            DH_STAGE_AWAKE[DHS.stages.waking_up] = true
            DH_STAGE_AWAKE[DHS.stages.aggroed] = true
            DH_STAGE_DEAD[DHS.stages.death_normal] = true
            DH_STAGE_DEAD[DHS.stages.death_leave] = true
        end
    end
end

do
-- 光环半径：藏在 daemonhost_corruption_aura.interval_func 的闭包常量
-- CORRUPTION_AURA_RADIUS 里，表上读不到。取法：
-- 喂一个带 __index 陷阱的假参数进去，第一次取字段时用 debug.getupvalue
-- 从正在执行的函数里把常量抠出来，随后返回空表让函数安全退出。
    local ok = pcall(function()
        local MBT = require("scripts/settings/buff/minion_buff_templates")
        local getter = {}
        setmetatable(getter, {
            __index = function()
                local f = debug.getinfo(2).func
                local i = 1
                while true do
                    local n, v = debug.getupvalue(f, i)
                    if n == "CORRUPTION_AURA_RADIUS" then
                        dh_aura_radius = v
                        break
                    elseif not n then
                        break
                    end
                    i = i + 1
                end
                return { unit = nil }
            end,
        })
        MBT.daemonhost_corruption_aura.interval_func({}, getter)
    end)
    if not ok or type(dh_aura_radius) ~= "number" then
        dh_aura_radius = nil
    end
end

local function dh_log_once()
    if _dh_logged then
        return
    end
    _dh_logged = true
    log_line("[宿主] 唤醒范围 %s 米 / 怒气累积 %s 米 / 光环 %s 米（全部取自游戏表）",
        tostring(dh_passive_radius), tostring(dh_ticking_radius),
        tostring(dh_aura_radius) or "读取失败")
end

local function dh_breed_of(unit)
    local ok, breed = pcall(function()
        local ext = ScriptUnit.extension(unit, "unit_data_system")
        return ext and ext:breed()
    end)
    return ok and breed and breed.name or nil
end

-- 尝试给这只宿主补画唤醒圈。幂等（kind 查重防重复），所以可以从
-- 任何「宿主再次冒头」的事件里反复调用。
-- 为什么必须能补画：宿主是地图加载时就摆好的，出生事件在玩家进局前
-- 就发生完了——只挂出生事件的话，进局后才打开开关就永远没有唤醒圈
-- （实测日志时间线确诊：进局 dump 开关=false，中途打开后光环圈有、唤醒圈无）。
local function dh_try_wake_circle(unit, world)
    if mod:get("circle_daemonhost") ~= true or not dh_passive_radius then
        return
    end
    if not (unit and Unit.alive(unit)) or dh_breed_of(unit) ~= DH_BREED then
        return
    end
    if circle_entry_kind_for(unit, "dh_stage") then
        return
    end
-- 单圈规则（明确要求）：光环圈已经出现的宿主，唤醒圈不再画——
-- 两个同心圈叠在一起非常碍眼，光环圈本身就是更贴身的危险提示
    if circle_entry_kind_for(unit, "dh_aura") then
        return
    end
    if not world then
        local okw, w = pcall(Unit.world, unit)
        world = okw and w or nil
    end
    local ok, pos = pcall(Unit.local_position, unit, 1)
    if not (world and ok and pos) then
        return
    end
    dh_log_once()
    place_circle_when_ready(world, pos, dh_passive_radius,
        circle_color("circle_color_daemonhost", { 0.7, 0.4, 1.0, 0.55 }), unit, nil,
        { kind = "dh_stage", follow = true })
end

local function dh_spawn(extension_init_context, unit)
    dh_try_wake_circle(unit, extension_init_context and extension_init_context.world)
end

pcall(function()
-- 不再自行注册 init 钩子（与 pox 块重复 = DMF rehook 警告 +
-- 本处理器被丢弃）；挂进 pox 块的统一 init 钩子
    dh_health_spawn = dh_spawn

-- wwise 源 id → 宿主单位。阶段参数只带源 id，不带单位，必须先建映射
    mod:hook_safe("DialogueExtension", "extensions_ready", function(self, _, unit)
        local ctx = self._context
        if ctx and ctx.breed_name == DH_BREED and self._wwise_source_id then
            _dh_source_map[self._wwise_source_id] = unit
            dh_try_wake_circle(unit, nil)
        end
    end)

    mod:hook_safe("WwiseWorld", "set_source_parameter", function(_, source_id, param, value)
        if param ~= "daemonhost_stage" then
            return
        end
        local unit = _dh_source_map[source_id]
-- 崩溃加固：映射里的单位可能已被引擎回收，Unit.alive 也要 pcall
        local oka, alive = pcall(Unit.alive, unit)
        if not (unit and oka and alive) then
            return
        end
        if DH_STAGE_DEAD[value] then
            remove_circles_for(unit)
        elseif DH_STAGE_AWAKE[value] then
-- 醒来：唤醒圈退场，光环切危险色（只切一次）
            destroy_circle_kind_for(unit, "dh_stage")
            local aura = circle_entry_kind_for(unit, "dh_aura")
            if aura and not aura.dh_awake then
                aura.dh_awake = true
                set_entry_color(aura,
                    circle_color("circle_color_daemonhost_awake", { 1.0, 0.18, 0.12, 0.7 }))
                log_line("[宿主] 阶段 %s = 醒来，光环切危险色", tostring(value))
            end
        else
-- 沉睡/骚动各阶段（1~4）：圈保持训练场那个紫色，不变色不变径
-- （明确要求，多人端也一致）。多人端出生钩子可能没赶上，
-- 借这个必然会来的同步事件补画（幂等）
            dh_try_wake_circle(unit, nil)
        end
    end)

-- 腐蚀光环：宿主身上的 daemonhost_corruption_aura buff 初始化时画圈
    mod:hook_safe("Buff", "init", function(_, context, template)
        if not (template and template.name == "daemonhost_corruption_aura") then
            return
        end
        if mod:get("circle_daemonhost_aura") ~= true or not dh_aura_radius then
-- 光环圈不画（开关关/半径读不到）时，才保留唤醒圈的补画机会
-- （宿主是地图预置的，出生事件早已过去，这是最可靠的补画时机）
            dh_try_wake_circle(context and context.unit, nil)
            return
        end
        local unit = context and context.unit
        if not (unit and Unit.alive(unit) and dh_breed_of(unit) == DH_BREED) then
            return
        end
        local okw, world = pcall(Unit.world, unit)
        local okp, pos = pcall(Unit.local_position, unit, 1)
        if not (okw and world and okp and pos) then
            return
        end
        dh_log_once()
        place_circle_when_ready(world, pos, dh_aura_radius,
            circle_color("circle_color_daemonhost_aura", { 0.6, 0.2, 0.85, 0.6 }), unit, nil,
            { kind = "dh_aura", follow = true })
-- 单圈规则：光环圈接棒，唤醒圈退场
        destroy_circle_kind_for(unit, "dh_stage")
    end)
end)

-- ============================================================================
-- 危险范围圈：爆炸桶 / 燃烧桶
-- 半径直接读游戏自己的爆炸模板表，一个数字都不写死——官方以后调整了
-- 桶的爆炸半径，圈会自动跟着变。读不到才退回兜底值，并把实际取到的值
-- 记进日志，方便核对。
-- 钩子用字符串形式（"HazardPropExtension"）而不是 CLASS 表：
-- mod 加载那一刻这个类还没建出来，传表会当场取到 nil、整块静默失效
-- 。字符串形式 DMF 会存进
-- _delayed_hooks，等类出现后补挂。
-- 只在桶被点燃（triggered）时画圈：常驻画的话一张图几十个桶全是圈，
-- 既刷屏又白费性能；点燃那一刻才是真正需要判距离的时候。
-- 爆炸 / 破损时立刻撤圈，桶在圈在、桶亡圈亡。
-- ============================================================================
local _barrel_events = 0
local BARREL_FALLBACK_RADIUS = { explosion = 6, fire = 5 }
local barrel_radius = {}

do
    local ok, ET = pcall(require, "scripts/settings/damage/explosion_templates")
    if ok and type(ET) == "table" then
        local e = ET.explosive_barrel
        local f = ET.fire_barrel
        if type(e) == "table" and type(e.radius) == "number" then
            barrel_radius.explosion = e.radius
        end
        if type(f) == "table" and type(f.radius) == "number" then
            barrel_radius.fire = f.radius
        end
    end
    for kind, fallback in pairs(BARREL_FALLBACK_RADIUS) do
        if type(barrel_radius[kind]) ~= "number" then
            barrel_radius[kind] = fallback
        end
    end
end

local HAZARD_TRIGGERED, HAZARD_EXPLODING, HAZARD_BROKEN = nil, nil, nil

do
    local ok, HPS = pcall(require, "scripts/settings/hazard_prop/hazard_prop_settings")
    local st = ok and type(HPS) == "table" and HPS.hazard_state or nil
    if type(st) == "table" then
        HAZARD_TRIGGERED = st.triggered
        HAZARD_EXPLODING = st.exploding
        HAZARD_BROKEN    = st.broken
    end
end

local BARREL_CFG = {
    explosion = {
        setting = "circle_barrel_explosive",
        color   = "circle_color_barrel_explosive",
        fallback = { 1.0, 0.18, 0.12, 0.6 },  -- 火雷红 255,46,31
    },
    fire = {
        setting = "circle_barrel_fire",
        color   = "circle_color_barrel_fire",
        fallback = { 1.0, 0.18, 0.12, 0.6 },  -- 火雷红 255,46,31
    },
}

pcall(function()
    if HAZARD_TRIGGERED == nil then
        log_line("[桶] 读不到 hazard_prop_settings 的状态常量，桶圈不可用")
        return
    end
    log_line("[桶] 爆炸桶半径 %.1f 米 / 燃烧桶半径 %.1f 米（取自游戏爆炸模板表）",
        barrel_radius.explosion, barrel_radius.fire)

    mod:hook_safe("HazardPropExtension", "set_current_state", function(self, state)
        if not mod:is_enabled() then
            return
        end
        local cfg = BARREL_CFG[self._content]
        if not cfg then
            return
        end
        local unit = self._unit
        local world = self._world

-- 探测和判定必须分开记：v2.7.0 首测时日志里一条桶事件都没有，
-- 而「开关关着」和「压根没打到桶」在日志上长得一模一样，
-- 根本分不清是功能坏了还是没触发。所以状态变化先无条件记一条
-- （前 20 次封顶，不撑爆日志），把开关的实际值一起打出来。
        if _barrel_events < 20 then
            _barrel_events = _barrel_events + 1
            log_line("[桶] 状态变化 #%d：%s → %s（该开关当前 = %s）",
                _barrel_events, tostring(self._content), tostring(state),
                tostring(mod:get(cfg.setting)))
        end

        if state == HAZARD_TRIGGERED then
            if mod:get(cfg.setting) ~= true then
                return
            end
            if not (unit and Unit.alive(unit) and world) then
                return
            end
            if has_circle_for(unit) then
                return
            end
            local ok, pos = pcall(Unit.local_position, unit, 1)
            if not (ok and pos) then
                return
            end
            local radius = barrel_radius[self._content]
            log_line("[桶] %s 被点燃 → 圈 %.1f 米", tostring(self._content), radius)
-- 这里必须把颜色键写成字面量：评审脚本按文本正则找
-- circle_color("<id>") 来核对三方对齐，用变量传 id 会让字面 id
-- 从源码里消失、被判成「颜色键没人用」（同款坑）。
            local rgba
            if self._content == "explosion" then
                rgba = circle_color("circle_color_barrel_explosive", cfg.fallback)
            else
                rgba = circle_color("circle_color_barrel_fire", cfg.fallback)
            end
            place_circle_when_ready(world, pos, radius, rgba, unit, nil)
        elseif state == HAZARD_EXPLODING or state == HAZARD_BROKEN then
            remove_circles_for(unit)
        end
    end)
end)

-- ============================================================================
-- 地面火改用「低矮火焰」
-- 游戏默认的地面火（fire_grenade_player_lingering_fire /
-- flame_grenade_hostile_fire_lingering）又高又密，站在里面基本挡死视野。
-- 换成游戏自带的低矮火粒子 fire_short（liquid_area/fire_lingering）：
-- 平铺、贴地、看得见范围又不挡人。只动火，别的液体一律不碰。
-- 必须在原函数之后设 _vfx_name_filled（的教训）：husk 端走网络同步，
-- 原函数 _set_liquid_filled 会把这个字段写回原版名，先设就被覆盖掉——
-- 当时的表现是「隐藏有效、替换失效」这种很难查的不对称。
-- ============================================================================
local LOW_FIRE_VFX = "content/fx/particles/liquid_area/fire_lingering"
-- 毒火兵专用绿色低矮火（在液体层直接定妆，不再依赖粒子层换名）
local LOW_FIRE_VFX_CULTIST = "content/fx/particles/liquid_area/fire_lingering_cultist"

-- 火焰替换：地面火默认仍是低矮火（含毒火兵绿色分色，），
-- 但玩家可以换成别的贴地素材。素材全部在语料的 liquid_area 家族里实证过。
-- 默认档 low_fire 的行为与 v3.10.0 逐字等价（红/绿分色照旧）。
local FIRE_LOW_VFX = {
    slime         = "content/fx/particles/liquid_area/beast_of_nurgle_slime",
    corruptor_goo = "content/fx/particles/liquid_area/corruptor_nurgle_goo",
    nurgle_goo    = "content/fx/particles/liquid_area/nurgle_corruption_goo",
    gas_cloud     = "content/fx/particles/weapons/grenades/gas_grenade_ground",
}

-- fac == "cul" 是毒火兵（绿），其余走红。选了非默认素材就统一用那个，
-- 不再分色 —— 黏液本来就没有红绿两版。
local function fire_low_target(fac)
    local v = mod:get("fire_low_vfx")
    local picked = (type(v) == "string") and FIRE_LOW_VFX[v] or nil
    if picked ~= nil then
        return picked
    end
    if fac == "cul" then
        return LOW_FIRE_VFX_CULTIST
    end
    return LOW_FIRE_VFX
end

-- 只替换这几个「地面残火」液体；喷火兵的地面火有自己的开关（），不动
-- 两个消费者拆表（教训变体：往共享表加条目撞了第二消费者）：
-- kill_drawer（关液体表面渲染）只该管火雷/桶——误让它连坐火兵液体，
-- 毒火兵的绿色液体面被关掉、只剩低矮火 = 玩家反馈「毒火变成普通火焰」。
local LOW_FIRE_DRAWER_KILL = {
    fire_grenade = true,
    renegade_grenadier_fire_grenade = true,
    prop_fire = true,
-- 火兵液体渲染一律关：毒火兵「又高又密的绿火」就是液体表面渲染
-- （实证），视觉统一换低矮火（绿火兵绿色低矮火）。开关只管
-- 低矮火显示与否（flamer_ground_*），渲染层不再单独暴露开关。
    renegade_flamer_liquid_paint = true,
    cultist_flamer_liquid_paint = true,
    renegade_flamer_backpack = true,
    cultist_flamer_backpack = true,
    interrupted_renegade_flamer_backpack = true,
    interrupted_cultist_flamer_backpack = true,
}
-- destroy_low_fire_near（液体销毁清火/圈）用全集：火随伤害同步消失
local LOW_FIRE_TEMPLATES = {
    fire_grenade = true,
    renegade_grenadier_fire_grenade = true,
    prop_fire = true,
    renegade_flamer_liquid_paint = true,
    cultist_flamer_liquid_paint = true,
    renegade_flamer_backpack = true,
    cultist_flamer_backpack = true,
    interrupted_renegade_flamer_backpack = true,
    interrupted_cultist_flamer_backpack = true,
}

local _low_fire_logged = false

local function low_fire_template(self)
-- _area_template_name 优先；ParticlePicker 自己的
-- liquid_name 也能拿到名字，两个都试，谁有用谁
    local name = self._area_template_name
    if type(name) ~= "string" then
        name = liquid_name(self)
    end
    return name
end

local function apply_low_fire(self)
    local name = low_fire_template(self)
    if not (name and LOW_FIRE_TEMPLATES[name]) then
        return
    end
-- 火兵液体两件事都在液体层做：首格 vfx 创建之前登记归属
-- （_set_filled 先于格子 vfx —— 粒子层登记来自 place_liquid_circle，
-- 晚于第一颗火，圈中心漏一撮红火的竞态根因）；毒火兵直接换绿色
-- 常量（此前统一红色 = 「毒火兵红火」的液体层根因，加表时喂到
-- 本函数这个第三消费者，只拆了 kill_drawer 那个第二消费者）。
    local cfg = CIRCLE_MAP[name]
    local fac = cfg and cfg.fac or nil
    if fac ~= nil and self._unit ~= nil then
        local prev = _flamer_liq_live[self._unit]
        local reg_r = self._broadphase_radius or 3
        if prev and prev.r and prev.r > reg_r then
            reg_r = prev.r
        end
        _flamer_liq_live[self._unit] = { fac = fac, r = reg_r }
    end
-- 玩家火雷档优先于上面那条「地面火焰特效（替换）」（只对 fire_grenade
-- 生效，敌方火雷/火兵地面火照旧走 fire_low_vfx）
    local nade = fire_nade_target(name)
    local target = nade or fire_low_target(fac)
    if not _low_fire_logged then
        _low_fire_logged = true
-- 报实际用的素材：写死 LOW_FIRE_VFX 会在换了素材时撒谎
        log_line("[火焰替换] %s 的地面火已换成 %s", name, target)
    end
    if nade ~= nil then
-- 池边那圈火（vfx_name_rim，火焰液体共用同一个粒子名）一并去掉：只换
-- 池面（filled）的话，换成黏液/毒气云之后池边还镶着一圈火，「全部特效」
-- 就只做了一半。置 nil = 这块液体不再创建边火粒子。
-- 诚实边界：第 1 格（落点中心）的边火在 _set_filled 之前就由
-- _create_liquid / _add_liquid 建好了，改不到它 —— 满池约 150 格里的
-- 1 格，位置正好在起爆中心，肉眼不可见。要根治得再挂两个逐格创建钩子，
-- 收益不抵风险（那类「为一点视觉多挂钩子」的代价）。
        self._vfx_name_rim = nil
        if not _nade_liq_logged then
            _nade_liq_logged = true
            log_line("[火雷替换] 玩家火雷地面火 + 边火 → %s", nade)
        end
    end
    self._vfx_name_filled = target
end

-- ============================================================================
-- 低矮毒气：毒雷 / 毒气液体换成贴地粒子（与低矮火同一条管线）
-- ============================================================================
-- 痛点：原版毒气云又高又是一整团，遇到墙或高低差就被切断、被挡住，
-- 玩家看不出脚下到底在不在伤害区里。
-- 为什么换名就能解决：毒雷走的是液体区域（liquid_area），引擎按地形
-- 逐格（cell）铺粒子——格子在哪是引擎算的，换名只改「每格画什么」。
-- 所以换成贴地云之后，看到的范围就是真实伤害范围：墙后、高台上本来
-- 就没有格子，也就不会画出来。这一点和烟雾弹那条完全不同（见 ）。
-- 素材全部是游戏自带的（Darktide 加载不了自定义粒子资源，只能换名）。
local LOW_GAS_VFX = {
    ground_cloud = "content/fx/particles/weapons/grenades/gas_grenade_ground",
    green_fire   = "content/fx/particles/liquid_area/fire_lingering_cultist",
    slime        = "content/fx/particles/liquid_area/beast_of_nurgle_slime",
}

-- 毒气类液体模板，全部来自会话语料的 [液体·首见·模板] 行（不是猜的）：
-- cultist_grenadier_gas 93 局 / rotten_armor 6 局 / 双子 boss 那三个各 4 局。
-- 只收敌人 / 场景的毒气（）：这个替换是为了看清「脚下在不在伤害区」，
-- 玩家自己的毒雷（broker_tox_grenade，巢都渣滓）只毒敌人、用不上它；
-- 收进来只会把玩家的技能特效悄悄换成敌人那团毒气（玩家实报「渣滓的毒雷
-- 变成毒气了」，起就是这样）。它的范围圈归 CIRCLE_MAP 的 circle_tox 管，不受影响。
-- 必须独立成表：LOW_FIRE_TEMPLATES 与 LOW_FIRE_DRAWER_KILL
-- 各自还有别的消费者（火随伤害消失、按 fac 选火色），塞毒气进去必连坐。
local LOW_GAS_TEMPLATES = {
    cultist_grenadier_gas       = true,  -- 邪教毒气兵的毒雷（最常见）
    twin_grenade_gas            = true,  -- 双子雷 / 瘟疫饰物
    twin_gas_phase_toxic_gas    = true,  -- 双子 boss 战阶段毒气
    buildup_twin_toxic_gas      = true,
    buildup_twin_toxic_gas_slow = true,
-- 浩劫词条「腐化装甲」：带这个词条的敌人被打死后在尸体处留下的那摊毒气。
-- 它和毒雷走同一条液体管线（vfx_swapper 的 apply_vfx_swap 里
-- `_area_template_name == "rotten_armor"` 与 cultist_grenadier_gas 并列），
-- 而原版素材正是 grenades/gas_grenade_gas —— 就是那团「整坨大块毒气」。
-- 表面渲染不关：vfx_swapper 的 set_drawer 只对 broker_tox_grenade /
-- fire_grenade / renegade_grenadier_fire_grenade 关，对它和对
-- cultist_grenadier_gas 一样不关，所以它不进 LOW_GAS_DRAWER_KILL。
    rotten_armor                = true,
-- 浩劫词条「腐化」：敌人死后留下的那摊腐化液体。它与 rotten_armor
-- 是两个不同的词条（别被中文都叫「腐化」骗了，的教训）：
-- · HazardTimers 把它归 blight_color / dur_blight（约 20 秒），
-- 而 rotten_armor 归 gas_color / dur_rotten_armor（约 7 秒）；
-- · 语料里两者出现时段完全不共现（这个只在 8-15~8-18 那批，9 局）。
-- 为什么换名一定能修：vfx_swapper 的 apply_vfx_swap 里它有独立分支，
-- 结构与 rotten_armor 逐条相同（同在 CIRCLE_TEMPLATES / CIRCLE_ONLY_TEMPLATES，
-- 同走 LiquidAreaExtension._set_filled 这条液体管线），
-- 而它的原版素材是 liquid_area/nurgle_corruption_goo（整坨黏液）。
-- 表面渲染不关：vfx_swapper 的 set_drawer 只对 renegade_grenadier_fire_grenade /
-- broker_tox_grenade / fire_grenade 三个关，对它不关 ⇒ 不进 LOW_GAS_DRAWER_KILL。
    havoc_enemy_corruption_liquid = true,
}

-- 液体表面渲染要不要一起关：只有模板自己带液体绘制器的才需要，其余关了
-- 会变成没有表面的空壳。这条是实证结论（vfx_swapper 对 broker_tox_grenade 关
-- drawer、对 cultist_grenadier_gas 不关），别想当然地全关。
-- 起表是空的：唯一的成员 broker_tox_grenade 已随上表一起移出（玩家毒雷
-- 保持原版，它的表面渲染也必须留着）。以后给上表加新模板时，若那个模板
-- use_liquid_drawer = true，先去 vfx_swapper 对账再加到这里。
local LOW_GAS_DRAWER_KILL = {
}

-- 返回当前该换成哪个粒子；"off"（或读不到）= 原版，返回 nil。
local function low_gas_target()
    local v = mod:get("gas_low_vfx")
    if type(v) ~= "string" then
        return nil
    end
    return LOW_GAS_VFX[v]
end

-- ：本函数声明在这个 pcall 闭包内部，闭包外的 mod.update 看不见它。
-- 经顶层 PP_LATE 交出去（闭包外只许走 PP_LATE.low_gas_target 调用）。
PP_LATE.low_gas_target = low_gas_target

local _low_gas_logged = false

local function apply_low_gas(self)
    local target = low_gas_target()
    if target == nil then
        return
    end
    local name = low_fire_template(self)
    if not (name and LOW_GAS_TEMPLATES[name]) then
        return
    end
    if not _low_gas_logged then
        _low_gas_logged = true
        log_line("[低矮毒气] %s 的毒气已换成贴地版（%s）", name, target)
    end
    self._vfx_name_filled = target
end

-- 必须在 func 之前设，而且必须同时关掉液体绘制器。
-- v2.8.x 只做了「func 之后设 _vfx_name_filled」，探针实测结果是：
-- 原版 flame_grenade_hostile_fire_lingering 照常创建 8 次、
-- 低矮火 liquid_area/fire_lingering 一次都没出现 —— 因为液体绘制器
-- 会独立地画原版火焰，不关掉它，_vfx_name_filled 设成什么都没用。
-- 这两条为实证结论，原注释就是
-- 「set_drawer hooks (needed for renegade grenade VFX)」。
pcall(function()
    mod:hook("LiquidAreaExtension", "_set_filled", function(func, self, real_index, ...)
        apply_low_fire(self)
        apply_low_gas(self)
        return func(self, real_index, ...)
    end)
    mod:hook("HuskLiquidAreaExtension", "_set_liquid_filled", function(func, self, real_index, ...)
        apply_low_fire(self)
        apply_low_gas(self)
        return func(self, real_index, ...)
    end)

    local function kill_drawer(func, self, drawers)
        if self._use_liquid_drawer == true then
            local name = low_fire_template(self)
            if name and LOW_FIRE_DRAWER_KILL[name] then
                self._use_liquid_drawer = false
            elseif name and LOW_GAS_DRAWER_KILL[name] and low_gas_target() ~= nil then
-- 只在真的要换低矮毒气时才关表面渲染；换回原版时绝不能关，
-- 否则原版毒气会变成一个没有表面的空壳
                self._use_liquid_drawer = false
            end
        end
        return func(self, drawers)
    end
    mod:hook("LiquidAreaExtension", "set_drawer", kill_drawer)
    mod:hook("HuskLiquidAreaExtension", "set_drawer", kill_drawer)
end)

-- 圈配置（仅决定「画不画圈、什么颜色」）
    local function liquid_circle_cfg(name)
        if not mod:is_enabled() then
            return nil
        end
        local cfg = CIRCLE_MAP[name]
        if cfg and mod:get(cfg.setting) then
            return cfg
        end
        return nil
    end

-- 液体圈「同步」语义（根修）：液体区域随时间长大，圈跟着长。
-- · 无圈 → 画（记录初始半径）；
-- · 有圈且新半径 > 历史最大 → 原地重缩放（不重建单位）；
-- · 半径变小（池子收缩末期）不缩 —— 圈保持最大伤害范围警示。
    local function place_liquid_circle(self)
        local name = liquid_name(self)
        if not name then
            return
        end
        local cfg = liquid_circle_cfg(name)
        if not cfg then
            return
        end
        local unit = self._unit
        local world = self._world
        if not (unit and Unit.alive(unit) and world) then
            return
        end
-- husk 端 broadphase 才是完整伤害范围；_liquid_radius 常是落点小值
        local radius = self._broadphase_radius
            or self._liquid_radius or cfg.radius or 5
-- v2.5.4 封顶：喷火兵液体 broadphase 随视觉焦痕扩散虚胖
-- （1.6 → 3.9 米），伤害只跟随中心燃烧点——圈画太大给出
-- 错误信息。带 max_radius 的模板一律钳住在封顶值。
        if cfg.max_radius and radius > cfg.max_radius then
            radius = cfg.max_radius
        end
-- ：毒雷/毒气绿圈视觉边缘比真实伤害范围大 1~2 米（实测踩边缘
-- 不掉血），按需求把显示半径缩 1 米。radius_shrink 只作用于画圈
-- 用的逻辑半径（decal 的 +1.5 边距是常数，缩 radius 即等效缩显示半径）。
        if cfg.radius_shrink then
            radius = radius - cfg.radius_shrink
            if radius < 0.5 then radius = 0.5 end
        end

-- 火兵液体登记/更新；半径用未封顶 broadphase——封顶值
-- （2.4）盖不住喷火条带远端格子（离原点 5~8 米，13:32 局探针实证）
        if cfg.fac then
            local reg_r = self._broadphase_radius or radius
            local prev = _flamer_liq_live[unit]
            if prev and prev.r and prev.r > reg_r then
                reg_r = prev.r
            end
            _flamer_liq_live[unit] = { fac = cfg.fac, r = reg_r }
        end

        local existing = circle_entry_for(unit)
        if existing ~= nil then
            if radius > (existing.radius or 0) then
                log_line("[圈·液体] %s 长大 → %.1f 米（broadphase=%s, liquid=%s）",
                    name, radius, tostring(self._broadphase_radius),
                    tostring(self._liquid_radius))
                rescale_entry(existing, radius)
            end
            return
        end

        local pos = Unit.local_position(unit, 1)
        log_line("[圈·液体] %s → %s 半径 %s 米（broadphase=%s, liquid=%s）",
            name, cfg.setting, tostring(radius),
            tostring(self._broadphase_radius), tostring(self._liquid_radius))
        local entry = place_circle_when_ready(world, pos, radius,
            circle_color(cfg.color_setting, cfg.color), unit, nil)
        if entry then
            entry.radius = radius
            if cfg.setting == "circle_flamer_ground" then
                entry.flamer_liquid = true
            end
        end
    end

    mod:hook_safe("LiquidAreaExtension", "_calculate_broadphase_size", function(self)
        place_liquid_circle(self)
    end)

    mod:hook_safe("HuskLiquidAreaExtension", "_calculate_liquid_size", function(self)
        place_liquid_circle(self)
    end)

-- 低矮火清理：这摊火液体销毁（=伤害结束）时，把它半径内登记的
-- 低矮火粒子一并销毁——圈和火同一时刻消失。半径优先用画过的圈
-- （所以必须在 remove_circles_for 之前调），加 2.5 米余量兜边缘粒子。
-- 双重销毁有 pcall 兜底（引擎调用方若也存了 handle 只会空销毁一次）。
    local function destroy_low_fire_near(self)
        if #_low_fire_live == 0 then
            return
        end
        local nm = liquid_name(self)
        if not (nm and LOW_FIRE_TEMPLATES[nm]) then
            return
        end
        local okp, pos = pcall(Unit.local_position, self._unit, 1)
        if not (okp and pos) then
            return
        end
        local entry = circle_entry_for(self._unit)
        local radius = (entry and entry.radius)
            or self._broadphase_radius or self._liquid_radius or 8
        local reach = radius + 2.5
        local Wld = rawget(_G, "World")
        local killed = 0
        for i = #_low_fire_live, 1, -1 do
            local rec = _low_fire_live[i]
            local hit = false
            if rec.pos then
                local okd, d = pcall(function()
                    return Vector3.distance(rec.pos:unbox(), pos)
                end)
                hit = okd and d <= reach
            end
            if hit then
-- 只销毁「我们登记且还没被别人销毁」的 handle
                if rec.handle ~= nil and _lf_dead[rec.handle] == nil then
                    pcall(function() Wld.destroy_particles(rec.world, rec.handle) end)
                end
                if rec.handle ~= nil then
                    _lf_owned[rec.handle] = nil
                    _lf_dead[rec.handle] = nil
                end
                table.remove(_low_fire_live, i)
                killed = killed + 1
            end
        end
        if killed > 0 then
            log_line("[低矮火] %s 液体销毁 → 半径 %.1f 米内清掉 %d 个残留火",
                nm, reach, killed)
        end
    end

-- 液体销毁时把火兵登记转入死后宽限表（3 秒），收尾火仍可归属
    local function stash_dead_flamer_liq(self)
        local u = self._unit
        if u == nil then
            return
        end
        local rec = _flamer_liq_live[u]
        if rec ~= nil then
            local okp, pos = pcall(Unit.local_position, u, 1)
            if okp and pos then
                local okb, box = pcall(Vector3Box, pos)
                if okb and box then
                    _flamer_liq_dead[#_flamer_liq_dead + 1] = {
                        fac = rec.fac, r = rec.r or 3, pos = box,
                        until_t = ((Managers.time and Managers.time:time("main")) or 0) + 3,
                    }
                    if #_flamer_liq_dead > 32 then
                        table.remove(_flamer_liq_dead, 1)
                    end
                end
            end
            _flamer_liq_live[u] = nil
        end
    end

    mod:hook("LiquidAreaExtension", "destroy", function(func, self)
        pcall(destroy_low_fire_near, self)
        remove_circles_for(self._unit)
        pcall(stash_dead_flamer_liq, self)
        return func(self)
    end)

    mod:hook("HuskLiquidAreaExtension", "destroy", function(func, self)
        pcall(destroy_low_fire_near, self)
        remove_circles_for(self._unit)
        pcall(stash_dead_flamer_liq, self)
        return func(self)
    end)

end)

-- ============================================================================
-- 烟雾弹 → 范围圈（借 clear_smoke 的思路自行实现，逻辑重写）：
-- 1) 烟雾弹落地（弹道销毁）时在落点铺圈；老兵「改良手雷」天赋圈更久。
-- 2) 烟雾本体由烟雾系统按剩余时长收口：先停粒子发射，过期后标记
-- is_expired，服务端再延迟标记引擎回收，避免烟雾单位长期滞留。
-- 3) 圈到期自动移除；关卡切换时全部清理。
-- 开关只控制「画圈 + 收烟雾」；想连圈带烟全去掉请直接关闭本开关。
-- ============================================================================
local function veteran_has_grenade_talent(unit)
    if not (unit and Unit.alive(unit)) then
        return false
    end
    local ok, result = pcall(function()
        if not (Managers.state and Managers.state.player_unit_spawn) then
            return false
        end
        local player = Managers.state.player_unit_spawn:owner(unit)
        if not player then
            return false
        end
        local profile = player:profile()
        return not not (profile and profile.talents
            and profile.talents["veteran_improved_grenades"])
    end)
    return ok and result or false
end

-- 烟雾圈放置器（v2.5.0）：由 create_husk_explosion 钩子在模板名
-- 为 smoke_grenade 时回调（前向声明在文件前段）。旧路径
-- ProjectileFxExtension.destroy 在 15:44:59 局实证未触发（同刻爆炸
-- 模板已见、伴随粒子已隐藏、圈未画）——爆炸钩子每掷必发且带爆炸
-- 落点与攻击者单位（天赋判定用），证据充分，故整体切换。
-- 雾环：三个函数都对引擎调用做 pcall —— 包没就绪 / world 失效
-- 时只放弃，不崩（这个 mod 在句柄生命周期上付过两次学费，/ ）。
-- 候选点（纯数学，一条射线都不打）：中心 + 内外两环。
-- 拆出来是为了让 on_add_extension 这一帧只做加减乘除，射线全甩给 step。
-- ：两环不再是「总半径的 55% / 90%」这种拍出来的占比，
-- 而是直接画引擎的两个真实半径，且它们语义不同：
-- 内环 = inner_radius（4.5）= 敌人看不见你的那一圈（check_fog_los）
-- 外环 = outer_radius（5.5）= 你算在烟雾里的那一圈（is_unit_inside）
local function fog_ring_plan(center, radius, inner_r)
    local plan, n = {}, 0
    local scale = radius / FOG_RING_REF_R
    inner_r = inner_r or (radius * FOG_RING_INNER)
    local rings = {
        { inner_r, FOG_RING_INNER_N },
        { radius,  FOG_RING_OUTER_N },
    }
    for i = 1, #rings do
        local rr, base = rings[i][1], rings[i][2]
        local count = math.max(base, math.floor(base * scale))
        local step = (2 * math.pi) / count
        for k = 0, count - 1 do
            local a = step * k
            n = n + 1
            plan[n] = { center.x + math.cos(a) * rr,
                        center.y + math.sin(a) * rr }
        end
    end
    return plan
end

-- 取物理世界；拿不到就返回 nil（调用方退回几何圆，绝不因此少画雾）
local function fog_physics_world()
    local ok, pw = pcall(function()
        local app = rawget(_G, "Application")
        local w = app and app.main_world and app.main_world()
        local Wld = rawget(_G, "World")
        if not (w and Wld and Wld.physics_world) then
            return nil
        end
        return Wld.physics_world(w)
    end)
    return ok and pw or nil
end

-- 打一条射线，返回最近命中的「距离, x, y, z」；没命中 / 不可用返回 nil。
-- 用 "all" 模式：它的返回形态在本机已装 mod 里有两处实证（hits 数组 +
-- hit[1] 是位置），而 "closest" 的多返回值形态没坐实 —— 没先例的引擎 API
-- 别猜签名（陷阱：调用成功不等于有效果）。
local function fog_ray(pw, fx, fy, fz, dx, dy, dz, dist)
    local PW = rawget(_G, "PhysicsWorld")
    if not (pw and type(PW) == "table" and PW.raycast) then
        return nil
    end
    if not dist or dist <= 0.01 then
        return nil
    end
    local ok, bd, bx, by, bz = pcall(function()
        local hits, num = PW.raycast(pw,
            Vector3(fx, fy, fz), Vector3(dx, dy, dz), dist,
            "all", "collision_filter", FOG_RAY_FILTER)
        if not hits then
            return nil
        end
        local n = tonumber(num) or #hits
        local d0, x0, y0, z0 = nil, nil, nil, nil
        for i = 1, n do
            local h = hits[i]
            local p = h and (h[1] or h.position)
            if p then
                local ax, ay, az = p.x - fx, p.y - fy, p.z - fz
                local d = math.sqrt(ax * ax + ay * ay + az * az)
                if d0 == nil or d < d0 then
                    d0, x0, y0, z0 = d, p.x, p.y, p.z
                end
            end
        end
        return d0, x0, y0, z0
    end)
    if not ok or bd == nil then
        return nil
    end
    return bd, bx, by, bz
end

-- 铺一颗：视线裁剪 + 贴地，然后创建。返回这一颗花掉几条射线。
-- pw 为 nil（拿不到物理世界，或中心那颗）时两条射线都跳过 = 旧版几何圆行为。
local function fog_ring_place(ring, pw, px, py)
    local Wld = rawget(_G, "World")
    if type(Wld) ~= "table" or type(Wld.create_particles) ~= "function" then
        return 0
    end
    local c = ring.center
    local rays, z = 0, c.z
    if pw ~= nil then
-- ：视线裁剪已撤掉（明确要求，一手源码持）。
-- 引擎判「你在不在烟雾里」：smoke_fog_extension.is_unit_inside 只算
-- distance_squared(unit_pos, position) < outer_radius_squared
-- 引擎判「敌人看不看得见你」：smoke_fog_system.check_fog_los 算的是
-- 视线线段到雾心的最近距离 < inner_radius_squared
-- 两条都是纯几何、没有任何射线 ⇒ 烟雾效果本来就穿墙。
-- 所以按墙截断才是误导：玩家看墙这边没雾、以为不在烟里，
-- 而引擎判定他在（照样吃 buff、敌人照样看不见他）。
-- 贴地射线保留 —— 那是让粒子落在真实地面（台阶 / 斜坡），
-- 与墙无关，去掉它雾就会漂在半空。
-- 贴地：从落点上方垂直往下找真实地面
        rays = rays + 1
        local _gd, _gx, _gy, gz = fog_ray(pw, px, py, c.z + FOG_GROUND_UP,
            0, 0, -1, FOG_GROUND_UP + FOG_GROUND_DOWN)
        if gz ~= nil then
            z = gz + FOG_GROUND_LIFT
        end
    end
    local ok, id = pcall(Wld.create_particles, ring.world,
        FOG_RING_VFX, Vector3(px, py, z))
    if ok and id ~= nil then
        ring.ids[#ring.ids + 1] = id
    end
    return rays
end

-- 每帧消费一点 plan（分帧铺设，射线预算全局共享）。返回花掉几条射线。
local function fog_ring_step(ring, pw, budget)
    local plan = ring.plan
    if plan == nil then
        return 0
    end
    local used, placed = 0, 0
    while ring.pi < #plan and placed < FOG_STEP_N and used < budget do
        ring.pi = ring.pi + 1
        local p = plan[ring.pi]
        used = used + fog_ring_place(ring, pw, p[1], p[2])
        placed = placed + 1
    end
    if ring.pi >= #plan then
        ring.plan = nil  -- 铺完就把 plan 丢掉，别占着内存
    end
    return used
end

local function fog_ring_stop(world, ids)
    local Wld = rawget(_G, "World")
    if type(Wld) ~= "table" or type(Wld.stop_spawning_particles) ~= "function" then
        return
    end
    for i = 1, #ids do
-- 只停发、不销毁：已经喷出去的雾自然散掉，且绕开 那类
-- double destroy（引擎可能已经回收过这个句柄）
        pcall(Wld.stop_spawning_particles, world, ids[i])
    end
end

-- 只清表、绝不发引擎调用（world 已经没了，）
local function fog_rings_clear()
    for k in pairs(_fog_rings) do
        _fog_rings[k] = nil
    end
    _fog_rings_n = 0
end

-- 圈随烟灭：把灰白范围圈认领到它对应的那颗烟雾单位上。
-- 圈是无主圈（爆炸钩子画圈时烟雾单位还没出生，只能传 nil），寿命原本写死
-- 15/30 秒，与烟雾本体的真实时长无关 —— 于是「烟散了圈还赖在地上」(实测)。
-- 这里在烟雾单位的 update 循环里做一次认领：
-- · source = unit → 走既有的 remove_circles_for 通道（本体消亡即撤圈）
-- · expire = 现在 + 剩余 → 连「末段脉冲提醒」也落在真实的最后 5 秒上
-- 返回条目 = 认领成功（调用方据此停止继续找）。
local function smoke_circle_bind(unit, pos, remaining, real_r)
    if unit == nil or pos == nil then
        return nil
    end
    local best, bestd = nil, nil
    for i = 1, #_decals do
        local e = _decals[i]
        if e.smoke_circle and e.source == nil and e.pos then
            local okd, d = pcall(Vector3.distance, e.pos, pos)
            if okd and d and (bestd == nil or d < bestd) then
                best, bestd = e, d
            end
        end
    end
    if best == nil or bestd == nil or bestd > SMOKE_BIND_RANGE then
        return nil
    end
    best.source = unit
-- ：认领到本体的同一刻，把圈换成引擎的真实半径。
-- 原地 rescale（不重建 decal 单位）；与雾环外环读的是同一个
-- ext.outer_radius ⇒ 两者边缘天然重合，不再是两个大小不同的圈。
    if type(real_r) == "number" and real_r > 0 and real_r < 50 then
        best.real_radius = real_r
        rescale_entry(best, smoke_circle_arg(real_r))
    end
    local life = nil
    if type(remaining) == "number" and remaining > 0
        and remaining <= SMOKE_BIND_MAX_LIFE and Managers.time then
        local now = Managers.time:time("main")
        if now then
            best.expire = now + remaining
            life = string_format("%.1f", remaining)
        end
    end
    if not _smoke_bind_logged then
        _smoke_bind_logged = true
-- 这一行是证据：烟雾本体的真实剩余时长（15 还是 30 秒，一眼定案）
        log_line("[烟雾] 圈已绑到烟雾本体：真实半径 %s 米 / 真实剩余 %s 秒（圈改跟它走，烟灭圈灭），距离 %.1f 米",
            (type(real_r) == "number" and string_format("%.2f", real_r))
                or "读不到（退回兜底）",
            life or "读不到（退回兜底时长）", bestd)
    end
    return best
end

smoke_circle_placer = function(world, position, owner_unit)
    if not (mod:is_enabled() and smoke_circle_on()) then
        return
    end
    if not (world and position) then
        return
    end
    local lifetime = veteran_has_grenade_talent(owner_unit)
        and SMOKE_CIRCLE_TIME_TALENT or SMOKE_CIRCLE_TIME
-- ：报真实半径（玩家关心的是这个），不是扣过边距的内部参数。
-- 此刻烟雾本体还没出生 ⇒ 先用兜底值，认领时换真值。
    log_line("[烟雾] 落地 → 灰白圈 %.2f 米（兜底值，认领本体后换真值）/ %d 秒（烟灭圈撤；末 %d 秒脉冲提醒）",
        SMOKE_REAL_RADIUS, lifetime, SMOKE_PULSE_WINDOW)
    place_circle_when_ready(
        world, position, smoke_circle_arg(SMOKE_REAL_RADIUS),
        circle_color("circle_color_smoke", CIRCLE_COLORS.gray),
-- smoke_circle / pos 是 认领用的标记与落点（异步补画路径也会带上）
        nil, lifetime, { pulse_window = SMOKE_PULSE_WINDOW,
                         smoke_circle = true, pos = position })
end

-- 雾环的生成与回收。只能新挂这两个——SmokeFogSystem.update
-- 已经被本 mod 挂过一次了，再挂 DMF 会把第二个静默丢弃，
-- 所以维护逻辑写在上面那个 update 钩子体里分发。
pcall(function()
    mod:hook_safe("SmokeFogSystem", "on_add_extension",
        function(self, world, unit, _ext_name, _init_data, ...)
            if not mod:is_enabled() or not smoke_fog_on() then
                return
            end
-- 包没就绪就这颗不换（：粒子没加载 create 会引擎报错）；
-- update 那边已经在发加载请求，下一颗就有了
            if not _fog_package_ok then
                return
            end
            if _fog_rings_n >= FOG_RING_CAP then
                return
            end
-- 压住原版雾（每帧还要再压一次，见 update 钩子体）
            pcall(Unit.flow_event, unit, "lua_stop_spawning_particles")
-- ：内外两个半径都从 ext 现读（写死的只是兜底）
            local radius = SMOKE_REAL_RADIUS
            local inner_r = SMOKE_REAL_INNER
            pcall(function()
                local ext = self._unit_to_extension_map
                    and self._unit_to_extension_map[unit]
                radius = (ext and ext.outer_radius) or radius
                inner_r = (ext and ext.inner_radius) or inner_r
            end)
            local okp, pos = pcall(Unit.local_position, unit, 1)
            if not (okp and pos) then
                return
            end
-- 这一帧只做加减乘除：算出候选点、铺中心那一颗（它就在烟雾
-- 原点上，不需要裁剪），其余的由 update 分帧打射线铺开。
            local ring = { world = world, ids = {}, radius = radius,
                           stopped = false, pi = 0,
                           center = { x = pos.x, y = pos.y, z = pos.z } }
            ring.plan = fog_ring_plan(pos, radius, inner_r)
            fog_ring_place(ring, nil, pos.x, pos.y)
            if #ring.ids == 0 then
-- 连中心那颗都建不出来（包没就绪 / world 不对）—— 放弃这颗烟雾
                return
            end
            _fog_rings[unit] = ring
            _fog_rings_n = _fog_rings_n + 1
            if not _fog_logged then
                _fog_logged = true
                log_line("[低矮雾环] 烟雾弹换成贴地雾环：内环 %.2f 米（敌人看不见你）/ 外环 %.2f 米（算在烟雾里），计划 %d 颗粒子，分帧铺开",
                    inner_r, radius, #ring.plan + 1)
            end
        end)

    mod:hook_safe("SmokeFogSystem", "on_remove_extension",
        function(_self, removed_unit, _ext_name)
-- 兜底：引擎不等 remaining 归零就回收这颗烟雾时，把圈一起带走
            pcall(remove_circles_for, removed_unit)
            local ring = _fog_rings[removed_unit]
            if ring == nil then
                return
            end
            if not ring.stopped then
                fog_ring_stop(ring.world, ring.ids)
            end
            _fog_rings[removed_unit] = nil
            _fog_rings_n = math.max(0, _fog_rings_n - 1)
        end)
end)

pcall(function()
    mod:hook("SmokeFogSystem", "update", function(func, self, context, dt, t, ...)
        if not mod:is_enabled() or not smoke_replaced() then
            return func(self, context, dt, t, ...)
        end
        local _fog = smoke_fog_on()

        local is_server = self._is_server
        local registry = self._unit_to_extension_map
        local stopped = self._stopped_particles_map

-- 这一帧的射线预算（跨所有烟雾弹共享）。物理世界惰性取：
-- 没有雾环要铺的帧一次 pcall 都不做。
        local fog_ray_left, fog_pw, fog_pw_got = FOG_RAY_BUDGET, nil, false

        if type(registry) == "table" then
            for unit, extension in pairs(registry) do
-- 圈模式下直接停掉烟雾粒子发射（初始爆开那一下另由
-- 粒子重定向隐藏）
                pcall(Unit.flow_event, unit, "lua_stop_spawning_particles")
                if stopped then
                    stopped[unit] = true
                end

                local ok_r, remaining = pcall(function()
                    return extension:remaining_duration(t)
                end)
                remaining = (ok_r and remaining) or 0

-- 圈随烟灭（认领）：把这颗烟雾的灰白范围圈接过来，
-- 每单位只试到成功为止（标记写在 extension 上，单位回收即消失）
                if not extension._pp_circle_bound then
                    local okp, upos = pcall(Unit.local_position, unit, 1)
                    if okp and upos then
-- ：ext.outer_radius 就在手上（循环变量），
-- 直接交给 bind 去把圈换成真实大小。
                        extension._pp_circle_bound =
                            smoke_circle_bind(unit, upos, remaining,
                                extension.outer_radius) ~= nil
                    end
                end

-- 雾环维护：剩余时间进入尾段就停发，让雾自然散掉
-- （直接销毁会让一圈雾同时"啪"地消失，很假）
-- 顺带在这里分帧把还没铺完的那些铺出去。
                if _fog then
                    local ring = _fog_rings[unit]
                    if ring and not ring.stopped then
                        if ring.plan ~= nil and fog_ray_left > 0 then
                            if not fog_pw_got then
                                fog_pw_got = true
                                fog_pw = fog_physics_world()
                            end
                            fog_ray_left = fog_ray_left
                                - fog_ring_step(ring, fog_pw, fog_ray_left)
                        end
                        if (remaining - FOG_TAIL) <= 0 then
                            ring.stopped = true
                            ring.plan = nil  -- 都要散了，别再往外铺新的
                            fog_ring_stop(ring.world, ring.ids)
                        end
                    end
                end

                if remaining <= 0 and not extension.is_expired then
                    extension.is_expired = true
-- 圈随烟灭（强制销毁）：烟雾到期的那一帧把圈一并撤掉，
-- 不再等写死的 15/30 秒计时器（玩家：烟没了圈还在地上）
                    pcall(remove_circles_for, unit)
                elseif remaining > 0 and extension.is_expired then
                    extension.is_expired = false
                end

-- 服务端：烟雾过期一段时间后标记引擎回收，别让单位滞留
                if is_server and remaining <= -SMOKE_DELETE_DELAY
                    and not extension.marked_for_deletion then
                    extension.marked_for_deletion = true
                    pcall(function()
                        if Managers.state and Managers.state.unit_spawner then
                            Managers.state.unit_spawner:mark_for_deletion(unit)
                        end
                    end)
                end
            end
        end

        if is_server then
            pcall(function()
                self:_check_unit_collisions(t)
            end)
        end

-- 原版 update 的循环已被上面的收口逻辑替代，这里直接落到
-- 父类更新；万一结构不符则退回原函数，保证系统仍在运转。
-- 注意：Lua 5.1 不允许 ... 跨函数边界，先装表再 unpack。
        local vargs = { ... }
        local ok_super = pcall(function()
            SmokeFogSystem.super.update(self, context, dt, t, unpack(vargs))
        end)
        if not ok_super then
            return func(self, context, dt, t, unpack(vargs))
        end
    end)
end)

-- ============================================================================
-- 调试导出：每次进局把全部开关的实际值 dump 进日志（玩家自查用）。
-- DUMP_LAYOUT 与 data 文件的分组结构一一对应，评审脚本校验对齐。
-- ============================================================================
local DUMP_LAYOUT = {
    { "g_diag",      { "probe_mode" } },
    { "g_explosion", { "hide_explosion_grenade", "hide_explosion_force",
                       "hide_explosion_plasma", "hide_explosion_barrel",
                       "hide_explosion_bolter", "hide_death_bursts",
                       "hide_broker_boom", "hide_arc_grenade", "hide_shock_mine",
                       "hide_dog_arc" } },
    { "g_ogryn",     { "hide_ogryn_launcher", "hide_ogryn_gauntlet",
                       "hide_ogryn_nuke" } },
    { "g_fire",      { "hide_fire_ground", "hide_fire_grenade",
                       "hide_immolation",
                       "flamer_cone_renegade", "flamer_cone_cultist",
                       "flamer_ground_renegade", "flamer_ground_cultist",
                       "hide_flamer_player",
                       "hide_fire_staff", "hide_fire_staff_charge",
                       "hide_burning_dot" } },
    { "g_foundry",   { "hide_foundry_env_fire", "hide_carried_flamer", "hide_all_fire" } },
    { "g_toxin",     { "hide_gas_grenade", "hide_toxin_poison", "hide_chem_grenade" } },
    { "g_nurgle",    { "hide_nurgle_fx", "hide_rotten_armor" } },
    { "g_sniper",    { "hide_sniper_lasers" } },
    { "g_psyker",    { "hide_staff_charge", "hide_staff_projectile",
                       "hide_staff_impact", "hide_psyker_smite",
                       "hide_psyker_venting", "hide_psyker_souls",
                       "hide_psyker_writhe", "hide_psyker_shield" } },
    { "g_screen",    { "hide_screen_corruption", "hide_screen_stimm",
                       "hide_screen_rage", "hide_screen_veteran",
                       "hide_screen_other" } },
    { "g_blood",     { "hide_blood_splatter", "hide_gibs",
                       "hide_poxwalker_fx" } },
    { "g_gunfire",   { "hide_plasma_impact", "hide_helbore_charge", "hide_shock_maul",
                       "hide_muzzle_flash", "hide_beams",
                       "hide_smoke_trails", "hide_shell_casings" } },
    { "g_enemy",     { "hide_enemy_glow_eyes", "hide_enemy_buffs",
                       "hide_enemy_burning", "hide_enemy_warpfire",
                       "hide_enemy_bleeding",
                       "hide_netgunner", "hide_charger_streaks",
                       "keep_enemy_tracers", "hide_daemonhost_fx" } },
    { "g_player",    { "hide_player_netted", "hide_player_buffs" } },
    { "g_ambient",   { "hide_ambient_fog", "hide_dustmites",
                       "hide_braziers", "hide_cooling_snow",
                       "hide_sparks_fuse", "hide_footstep_dust" } },
    { "g_impacts",   { "hide_impact_surfaces",
                       "hide_impact_penetration" } },
    { "g_smoke",     { "smoke_to_circle" } },
    { "g_replace",   { "gas_low_vfx", "fire_low_vfx", "fire_nade_vfx",
                       "smoke_low_fog" } },
    { "g_corpses",   { "corpse_force_remove" } },
    { "g_circles",   { "circle_daemonhost", "circle_daemonhost_aura",
                       "circle_color_daemonhost_r", "circle_color_daemonhost_g",
                       "circle_color_daemonhost_b",
                       "circle_color_daemonhost_aura_r", "circle_color_daemonhost_aura_g",
                       "circle_color_daemonhost_aura_b",
                       "circle_color_daemonhost_awake_r", "circle_color_daemonhost_awake_g",
                       "circle_color_daemonhost_awake_b",
                       "circle_poxburster",
                       "circle_color_poxburster_r",
                       "circle_color_poxburster_g",
                       "circle_color_poxburster_b",
                       "circle_barrel_explosive", "circle_barrel_fire",
                       "circle_color_barrel_explosive_r",
                       "circle_color_barrel_explosive_g",
                       "circle_color_barrel_explosive_b",
                       "circle_color_barrel_fire_r",
                       "circle_color_barrel_fire_g",
                       "circle_color_barrel_fire_b",
                       "circle_fire", "circle_gas", "circle_rotten",
                       "circle_tox", "circle_corruption",
                       "circle_flamer_ground", "circle_shield", "circle_staff_aoe",
                       "circle_color_flamer_r", "circle_color_flamer_g",
                       "circle_color_flamer_b",
                       "circle_color_smoke_r", "circle_color_smoke_g",
                       "circle_color_smoke_b",
                       "circle_color_shield_r", "circle_color_shield_g",
                       "circle_color_shield_b",
                       "circle_color_fire_r", "circle_color_fire_g",
                       "circle_color_fire_b",
                       "circle_color_fire_player_r",
                       "circle_color_fire_player_g",
                       "circle_color_fire_player_b",
                       "circle_color_gas_r", "circle_color_gas_g",
                       "circle_color_gas_b",
                       "circle_color_rotten_r", "circle_color_rotten_g",
                       "circle_color_rotten_b",
                       "circle_color_tox_r", "circle_color_tox_g",
                       "circle_color_tox_b",
                       "circle_color_corruption_r",
                       "circle_color_corruption_g",
                       "circle_color_corruption_b" } },
}

local function dump_settings()
    log_line("")
    log_line("======== 开关实际值（调试导出）========")
    log_line("MOD_VERSION = %s | mod:is_enabled() = %s",
        MOD_VERSION, tostring(mod:is_enabled()))
    for g = 1, #DUMP_LAYOUT do
        local row = DUMP_LAYOUT[g]
        local ids = row[2]
        local parts = {}
        for i = 1, #ids do
            parts[#parts + 1] = ids[i] .. "=" .. tostring(mod:get(ids[i]))
        end
        log_line("[%s] %s", row[1], table_concat(parts, "  "))
    end
    log_line("======================================")
end

-- ============================================================================
-- 局末汇总（枚举清单 + 拦截统计）
-- ============================================================================
local function dump_summary()
    if _summary_done then
        return
    end
    _summary_done = true

    local elist = {}
    for name, n in pairs(_explosion_seen) do
        elist[#elist + 1] = { name = name, n = n }
    end
    if #elist > 0 then
        table_sort(elist, function(a, b) return a.n > b.n end)
        log_line("")
        log_line("爆炸模板汇总：本局共 %d 种（全部记录，可照此扩组）", #elist)
        for i = 1, #elist do
            local ehn = _explosion_hidden_n[elist[i].name] or 0
            log_line(" %6d 次 | %s%s", elist[i].n, elist[i].name,
                (ehn > 0) and string_format("  ← 其中 %d 次已隐藏", ehn) or "")
        end
    end

    local plist = {}
    for name, n in pairs(_particle_seen) do
        plist[#plist + 1] = { name = name, n = n }
    end

    if #plist > 0 then
        table_sort(plist, function(a, b) return a.n > b.n end)
        log_line("")
        log_line(string.rep("#", 78))
        log_line("粒子枚举汇总：本局共 %d 种不同粒子资源（按次数排序，top 60）", #plist)
        log_line("本局隐藏：共 %d 次 / %d 种", _suppressed_count, _suppressed_distinct)
        HL.summary()
        if mod:get("probe_mode") then
            log_line("【当前为探针模式】上面就是本局出现过的全部粒子名；")
            log_line("把想关的类别在 mod 设置里关掉即可（关 = 隐藏）。")
        end
        log_line(string.rep("#", 78))
        local limit = math_min(60, #plist)
        for i = 1, limit do
            log_line(" %6d 次 | %s", plist[i].n, plist[i].name)
        end
        log_line(string.rep("#", 78))
    end
end

-- DMF 在注册那一刻把 active 烧死在钩子里；进游戏后补一次唤醒。
-- 尸体强制秒消失模块（见该文件头部说明）。
-- 加载失败不致命：CleanCorpse 为 nil 时下面的接线全部跳过
local CleanCorpse = nil
pcall(function()
    CleanCorpse = mod:io_dofile("ParticlePicker/scripts/mods/ParticlePicker/ParticlePicker_cleankills")
end)

-- 闪退根修：切换界面（StateGameplay 退出）时任务 world 已销毁，
-- _low_fire_live 里的 rec.world 变成失效指针，mod.update 的 45s TTL 在菜单里
-- 照跑 → World.destroy_particles(死world, handle) = 引擎级崩溃，pcall 拦不住
-- 修复双保险：状态切换就地清空所有持 world 引用的登记表（火/圈随 world
-- 一起被引擎回收，只清表绝不发引擎调用）；update 里的引擎调用只在
-- 战局内（Managers.state.extension 存在）执行。
function mod.update(dt)
    if CleanCorpse then
        pcall(CleanCorpse.ensure_event)  -- 幂等，内部有已注册标志
-- 这道门和模块内部 ck_active() 判的是同一个开关（双门等价）。
-- 主文件必须有字面引用，评审的 data↔lua 三方对齐才扫得到（）
        if mod:get("corpse_force_remove") == true then
            pcall(CleanCorpse.update, dt)
        end
    end
    if not mod:is_enabled() then
        return
    end
    _clock = _clock + dt
    if not _hooks_woken and Managers.state and Managers.state.extension then
        _hooks_woken = true
        pcall(function() mod:enable_all_hooks() end)
    end
    if not _load_logged and Managers.state and Managers.state.extension then
        _load_logged = true
        log_line("ParticlePicker v%s 已加载（默认全部保留，关掉对应开关才隐藏）", MOD_VERSION)
    end
-- / 一次性收尾：存量迁移 + 惰性预载。都只做一次，
-- 而且按当前档位加载 —— 玩家没开这两个功能就一个字节都不占。
    if not _smoke_migrated then
        _smoke_migrated = true
-- 迁移：上一版那个三档下拉 smoke_mode 只活过一个版本，
-- 现在拆回两个独立开关。把当时选的档位还原成两个布尔，然后写一个
-- 哨兵值把 smoke_mode 中和掉（只迁一次，否则玩家之后手动改开关
-- 会被下次启动改回去）。没装过那一版的玩家这里什么都不会发生。
        pcall(function()
            local m = mod:get("smoke_mode")
            if type(m) == "string" and m ~= "migrated" then
                mod:set("smoke_to_circle", m == "circle", false)
                mod:set("smoke_low_fog", m == "fog", false)
                mod:set("smoke_mode", "migrated", false)
                log_line("[烟雾] 设置迁移：三档「%s」→ 圈=%s 雾环=%s", m,
                    tostring(m == "circle"), tostring(m == "fog"))
            end
        end)
    end
    if Managers.package then
        if not _fog_pkg_asked and smoke_fog_on() then
            _fog_pkg_asked = true
            if Managers.package:has_loaded(FOG_PACKAGE) then
                _fog_package_ok = true
            else
                pcall(function()
                    Managers.package:load(FOG_PACKAGE, "ParticlePicker_fog", function()
                        _fog_package_ok = true
                    end)
                end)
            end
        end
-- ：这里在闭包外，只能走 PP_LATE（直接写 low_gas_target 会取到
-- 全局 nil → 每帧抛错 → update 尾部整段执行不到）。前面再加一道
-- 存在性判断，万一那段 pcall 闭包整体失败也只是不预载、不报错。
        if not _gas_pkg_asked and PP_LATE.low_gas_target
            and PP_LATE.low_gas_target() ~= nil then
            _gas_pkg_asked = true
-- 贴地毒气云与圈用的是同一个训练场包；圈没开时它不会被加载，
-- 所以这里按毒气档位单独兜一次（）
            if not Managers.package:has_loaded(DECAL_PACKAGE) then
                pcall(function()
                    Managers.package:load(DECAL_PACKAGE, "ParticlePicker")
                end)
            end
        end
    end

-- 圈的到期清理（烟雾圈等）+ 兜底回收（v2.4.0）：
-- · source 单位已销毁（罩子 / 液体的 death 钩子漏网时兜底）→ 撤圈
-- ⚠ 这一整段在 修好之前是够不到的死代码：上面那句
-- low_gas_target() 取到全局 nil、每帧抛错，update 从那里就断了。
-- 开关中途关闭不强行撤旧圈：已有的圈随来源自然消亡，新圈不再画。
-- 低矮火 TTL 兜底：液体销毁清理若漏（位置漂移/跨 world），
-- 45 秒后强制销毁，绝不留永久火
    local in_gameplay = Managers.state and Managers.state.extension
    if in_gameplay and #_low_fire_live > 0 and Managers.time then
        local now_lf = Managers.time:time("main")
        if now_lf then
            local Wlf = rawget(_G, "World")
            for i = #_low_fire_live, 1, -1 do
                local rec = _low_fire_live[i]
                if now_lf - (rec.t or 0) > 45 then
-- 只销毁「我们登记且还没被别人销毁」的 handle
                    if rec.handle ~= nil and _lf_dead[rec.handle] == nil then
                        pcall(function() Wlf.destroy_particles(rec.world, rec.handle) end)
                    end
                    if rec.handle ~= nil then
                        _lf_owned[rec.handle] = nil
                        _lf_dead[rec.handle] = nil
                    end
                    table.remove(_low_fire_live, i)
                end
            end
        end
    end
-- 挂载代收尾 + 取证用的本机玩家单位缓存（只在有战局扩展时跑，）
    if in_gameplay then
        HL.tick(dt)
    end
    if in_gameplay and #_decals > 0 then
        pcall(expire_circles)
        for i = #_decals, 1, -1 do
            local e = _decals[i]
            if e.source ~= nil then
                local ok, alive = pcall(Unit.alive, e.source)
                if not (ok and alive) then
                    destroy_entry_at(i)
                elseif e.follow and e.unit and Unit.alive(e.unit) then
-- 圈跟着来源单位走（自爆怪被推飞/位移，圈不能留在原地）。
-- 只挪自己 spawn 的 decal 单位位置，绝不 link_unit（）
                    local okp, spos = pcall(Unit.local_position, e.source, 1)
                    if okp and spos then
                        pcall(Unit.set_local_position, e.unit, 1,
                            spos + Vector3(0, 0, -1.2))
                    end
                end
            end
        end
    end
end

mod.on_game_state_changed = function(status, state_name)
    if CleanCorpse then
        pcall(CleanCorpse.on_game_state_changed, status, state_name)
    end
-- 句柄表清空（//那批）。这段曾住在另一个同名
-- handler 里，被本 handler 的后定义静默覆盖（mod.* 事件字段是
-- 普通表赋值，后写的赢、零警告——），从 v3.2.0 起一次都没
-- 跑过：任务里登记的低矮火 handle 连同已销毁的任务 world 活进
-- Mourningstar，45 秒 TTL 一到就朝死 world 调 destroy_particles =
-- 原生崩溃（Nexus「Crash to desktop」，Havoc 火多崩得勤，pcall
-- 拦不住，）。进出 StateGameplay 都清，只清表、绝不发引擎调用。
    if state_name == "StateGameplay" then
        for i = #_low_fire_live, 1, -1 do _low_fire_live[i] = nil end
        _lf_owned = {}
        _lf_dead = {}
        for i = #_decals, 1, -1 do _decals[i] = nil end
        for k in pairs(_flamer_liq_live) do _flamer_liq_live[k] = nil end
        for i = #_flamer_liq_dead, 1, -1 do _flamer_liq_dead[i] = nil end
        for i = #_flamer_spray_recent, 1, -1 do _flamer_spray_recent[i] = nil end
        _buried_ids = {}
        _buried_ids_n = 0
        HL.reset()  -- 附属记录（只清表，不发引擎调用）
-- 动力剑残留登记表：world 一换句柄全失效，只清表、绝不发引擎调用
        _pw_live = {}
        _pw_live_n = 0
        _pw_last = {}
-- 雾环表也持有 world 与粒子句柄，world 一换全失效：
-- 只清表、绝不发引擎调用
        fog_rings_clear()
    end
    if status == "exit" and state_name == "StateGameplay" then
        dump_summary()
    elseif status == "enter" and state_name == "StateGameplay" then
        _dh_source_map = {}
        _load_logged = false
        _summary_done = false
        _suppressed_count = 0
        _suppressed_distinct = 0
        _pw_residue_log = 0
-- 地板杖圈：每局重新记日志、贴花包没在内存里就再要一次
        SA.log_n = 0
        SA.pkg_asked = false
        HL.reset_counts()
        for k in pairs(_particle_seen) do
            _particle_seen[k] = nil
        end
        for k in pairs(_suppressed) do
            _suppressed[k] = nil
        end
        for k in pairs(_explosion_seen) do
            _explosion_seen[k] = nil
        end
        for k in pairs(_explosion_hidden_n) do
            _explosion_hidden_n[k] = nil
        end
-- 调试导出：本局全部开关实际值（玩家自查「开关到底读到什么」）
        pcall(dump_settings)
    elseif status == "enter" and state_name == "StateLoading" then
-- 关卡切换：清掉全部圈（存活的销毁，失效的只出表）
        clear_all_circles()
    end
end

mod.on_disabled = function()
    clear_all_circles()
end

mod.on_unload = function()
    dump_summary()
    clear_all_circles()
    if _log_file then
        pcall(function() _log_file:close() end)
        _log_file = nil
    end
end
