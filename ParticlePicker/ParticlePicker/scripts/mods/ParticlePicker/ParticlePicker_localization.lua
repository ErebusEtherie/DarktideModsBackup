local _loc = {
    mod_name = {
        en = "VFX Control (Particle Picker)",
        ["zh-cn"] = "视觉特效控制",
    },
    mod_description = {
        en = "85+ individual on/off toggles for every VFX category, plus range-circle / smoke-circle / shield-circle replacements with adjustable colors. Hooks particles by resource name and explosion templates, no global particle valve. Author: josef0464 (Bilibili @josef0464)",
        ["zh-cn"] = "85+ 个独立开关逐类控制所有视觉特效，附范围圈 / 烟雾圈 / 盾圈替换且颜色可调。\n按资源名与爆炸模板精准钩子，绝不碰全局粒子阀。作者：josef0464（B站 @josef0464）",
    },

-- ============================ 分组标题 ============================
    corpse_force_remove = {
        en = "Force-remove corpses",
        ["zh-cn"] = "尸体强制秒消失",
    },
    corpse_force_remove_tooltip = {
        en = "ON = enemy corpses are removed the instant they die - hidden immediately, then safely deleted. This is the top-priority option: corpse-count reducers (e.g. graphics settings) can stay on, this simply wins.\nExceptions kept from the original: Beast of Nurgle (you need to see its death burst) and the Twins (temporary-death mechanic).\nOFF = vanilla.",
        ["zh-cn"] = "开 = 敌人死亡瞬间清除尸体——先立即隐藏，再安全删除。这是最高权限选项：各类「减少尸体数量」的设置可以照常开着，此项直接盖过它们。\n保留原作的两个排除：纳垢兽（需要看到它的死亡爆炸）、双子（临时死亡机制）。\n关 = 原版。",
    },
    g_corpses = {
        en = "Corpses",
        ["zh-cn"] = "尸体",
    },
    g_corpses_tooltip = {
        en = "Corpse management. The force-remove switch deletes enemy corpses the moment they die - keeps the battlefield readable and cuts the performance cost of corpse pile-up.",
        ["zh-cn"] = "尸体管理。强制秒消失开关会在敌人死亡瞬间清除尸体——战场更干净，也省掉尸体堆积的性能开销。",
    },
    g_diag = { en = "Diagnostics", ["zh-cn"] = "诊断" },
    g_explosion = { en = "Explosions", ["zh-cn"] = "爆炸" },
    g_ogryn = { en = "Ogryn Explosions", ["zh-cn"] = "欧格林爆炸" },
    g_fire = { en = "Fire", ["zh-cn"] = "火焰" },
    g_foundry = { en = "Foundry & Carried Flames", ["zh-cn"] = "铸造厂与随身火焰" },
    g_toxin = { en = "Toxic & Poison", ["zh-cn"] = "毒气与毒素" },
    g_nurgle = { en = "Nurgle & Corruption", ["zh-cn"] = "纳垢与腐化" },
    g_sniper = { en = "Sniper & Lasers", ["zh-cn"] = "狙击与激光" },
    g_psyker = { en = "Psyker", ["zh-cn"] = "灵能" },
    g_screen = { en = "Screen Effects", ["zh-cn"] = "屏幕特效" },
    g_blood = { en = "Blood & Corpses", ["zh-cn"] = "血液与尸体" },
    g_gunfire = { en = "Muzzle & Tracers", ["zh-cn"] = "枪口与弹道" },
    g_enemy = { en = "Enemy Effects", ["zh-cn"] = "敌人特效" },
    g_player = { en = "Player Buffs", ["zh-cn"] = "玩家增益" },
    g_ambient = { en = "Ambience & Weather", ["zh-cn"] = "环境与氛围" },
    g_impacts = { en = "Impacts", ["zh-cn"] = "撞击特效" },
    gas_low_vfx = {
        en = "Low Gas Cloud (Replace)",
        ["zh-cn"] = "低矮毒气（替换）",
    },
    gas_low_vfx_tooltip = {
        en = "Replaces the tall gas cloud from gas grenades with a ground-hugging effect.\n\n"
            .. "Why this helps: the gas area is drawn cell by cell along the terrain, so a "
            .. "ground-hugging effect shows you exactly where the damage actually is. The "
            .. "original tall cloud gets cut off by walls and ledges, which makes it hard to "
            .. "tell whether you are standing inside it.\n\n"
            .. "IF YOU SEE NOTHING AT ALL: the replacement effect is still subject to the "
            .. "hide switches, because it is judged by its new name. Ground gas cloud needs "
            .. "Gas Grenade Cloud (Toxin group) left ON; Nurgle slime needs Nurgle Effects ON; "
            .. "Low green fire needs Lingering Ground Fire ON.\n\n"
            .. "Off = original. Covers the cultist gas bomber grenade, twin grenades / "
            .. "pestilent bauble, the twins boss gas, the gas pool left behind by enemies "
            .. "killed under the Rotten Armour Havoc modifier, and the corruption pool left "
            .. "by enemies under the Corruption Havoc modifier (a separate modifier that "
            .. "lasts much longer).\n\n"
            .. "The Hive Scum Chem Grenade (yours or a teammate's) is never replaced: it "
            .. "only hurts enemies, so it keeps its original look.",
        ["zh-cn"] = "把毒雷那团又高又密的毒气云换成贴地的画法。\n\n"
            .. "为什么有用：毒气范围是引擎按地形逐格铺出来的，换成贴地效果之后，"
            .. "你看到的就是真实的伤害范围。原版那团云是一整坨，遇到墙或高低差"
            .. "会被切断挡住，站在里面反而看不出自己在不在伤害区。\n\n"
            .. "换完什么都看不见？换上去的特效仍然要按新名字过一遍隐藏判定，"
            .. "所以它依赖对应的开关开着：贴地毒气云 需要「毒素」组的「毒气弹云雾」开着；"
            .. "纳垢黏液 需要「纳垢特效」开着；绿色低矮火 需要「持续地面火区」开着。"
            .. "把对应那个打开就回来了。\n\n"
            .. "关 = 原版。覆盖邪教毒气兵的毒雷、双子雷与瘟疫饰物、"
            .. "双子首领战的毒气、浩劫词条「腐化装甲」的敌人被打死后"
            .. "在尸体处留下的那摊毒气，以及浩劫「腐化」词条的敌人死后留下的"
            .. "那摊腐化液体（和「腐化装甲」是两个不同的词条，这个持续时间长得多）。\n\n"
            .. "巢都渣滓的化学手雷（你自己或队友丢的）不换：它只伤敌人，保持原版样子。",
    },
    gas_low_off = {
        en = "Off (original)",
        ["zh-cn"] = "关闭（原版）",
    },
    gas_low_ground_cloud = {
        en = "Ground gas cloud (recommended)",
        ["zh-cn"] = "贴地毒气云（推荐）",
    },
    gas_low_green_fire = {
        en = "Low green fire",
        ["zh-cn"] = "绿色低矮火",
    },
    gas_low_slime = {
        en = "Nurgle slime",
        ["zh-cn"] = "纳垢黏液",
    },
    g_smoke = {
        en = "Smoke Grenade (Circle)",
        ["zh-cn"] = "烟雾弹（范围圈）",
    },
    g_circles = { en = "Range Circles & Colors", ["zh-cn"] = "范围圈与圈颜色" },
    g_replace = {
        en = "Effect Replacement",
        ["zh-cn"] = "特效替换",
    },
    g_replace_tooltip = {
        en = "Swap certain effects for a different way of drawing them - ground-hugging gas, "
            .. "a different ground fire, a low fog ring for smoke.\n\n"
            .. "Different from the hide switches: those decide whether something is shown at "
            .. "all, these decide what it looks like. A replacement is still subject to the "
            .. "hide switch that matches its NEW name - each option says which one it needs.",
        ["zh-cn"] = "把某一类特效换成另一种画法——贴地毒气、换个地面火、烟雾变成低矮雾环。\n\n"
            .. "和「隐藏」类开关是两回事：那边决定显不显示，这里决定长什么样。"
            .. "换上去的特效仍然要按新名字过一遍隐藏判定，所以每个选项都注明了"
            .. "它依赖哪个开关开着。",
    },
    probe_mode = {
        en = "Probe mode (enumerate only)",
        ["zh-cn"] = "探针模式（只枚举不拦截）",
    },
    probe_mode_tooltip = {
        en = "ON: logs every particle name seen this mission and hides NOTHING.\nUse it to discover what a VFX is really called, then find it in the groups below and turn that group off.\nTurn OFF when you are done hunting.",
        ["zh-cn"] = "开：把本局出现过的所有粒子名记进日志（局末汇总 top60），不隐藏任何特效。\n用法：想关某个特效但不知道它在哪个分组时，开探针打一局，去日志里搜名字，再到下面分组里关对应开关。\n调完记得关掉，否则所有隐藏都不生效。",
    },

-- ============================ 爆炸 ============================
    hide_explosion_grenade = {
        en = "Player grenade explosions",
        ["zh-cn"] = "玩家手雷爆炸",
    },
    hide_explosion_grenade_tooltip = {
        en = "OFF: hide the explosion burst of YOUR frag / krak / ogryn box & frag bombs, stun grenades and your fire grenade's initial blast.\nOnly player-thrown grenades are covered here — enemy incendiary grenade bursts go through the 'Fire grenade burst flames' toggle in the Fire group. The blast sound and damage are unaffected — only the visual.",
        ["zh-cn"] = "关：隐藏你投出的破片雷 / 高爆雷 / 欧格林箱雷和炸弹、眩晕雷、火雷起爆的爆炸视觉。\n本开关只覆盖玩家投掷的手雷；敌方燃烧弹的爆开火焰由「火焰」分组的「燃烧弹爆开火焰动画」控制。只隐画面不隐声音和伤害。",
    },
    hide_explosion_force = {
        en = "Force staff explosions",
        ["zh-cn"] = "力杖爆炸",
    },
    hide_explosion_force_tooltip = {
        en = "The blast a force staff makes: the one you set off on the ground, the burst when a charged shot lands, and the flash where its projectile hits. OFF: hide all of it. Damage and sound are untouched.\nThe target marker on the ground while you charge the Trauma staff is not part of this and always shows.",
        ["zh-cn"] = "力场法杖打出来的爆炸：在地上引爆的那一下、蓄力重击落地炸开的那一下，以及飞弹命中处的闪光。关：全部隐藏。伤害和声音不受影响。\n地板杖蓄力时地上那个落点指示不归这里管，一直照常显示。",
    },
    hide_explosion_plasma = {
        en = "Plasma explosions",
        ["zh-cn"] = "等离子爆炸",
    },
    hide_explosion_barrel = {
        en = "Explosive barrel blasts",
        ["zh-cn"] = "场景油桶爆炸",
    },
    hide_explosion_barrel_tooltip = {
        en = "OFF: hide the fireball from exploding barrels in the level.",
        ["zh-cn"] = "关闭：隐藏场景里油桶被打爆时的火球。伤害与击退照旧，只是不画那团火。",
    },
    hide_explosion_bolter = {
        en = "Bolter delayed detonations",
        ["zh-cn"] = "爆弹枪嵌入引爆",
    },
    hide_explosion_bolter_tooltip = {
        en = "OFF: hide the fireball when a bolt round detonates inside its target.",
        ["zh-cn"] = "关闭：隐藏爆弹枪弹头打进目标后延迟引爆的那团火。枪口火光与弹道尾迹不受影响（另有开关）。",
    },
    hide_explosion_plasma_tooltip = {
        en = "OFF: hide enemy plasma weapon explosion bursts (medium etc.).",
        ["zh-cn"] = "关：隐藏敌人等离子武器的爆炸视觉（中等爆炸等）。",
    },
    hide_death_bursts = {
        en = "Enemy death bursts",
        ["zh-cn"] = "敌人死亡爆裂",
    },
    hide_death_bursts_tooltip = {
        en = "OFF: hide the gore burst when Nurgle enemies / rotten armor / poxwalkers die, and bolstering shockwaves.\nBlood splatter itself is a separate toggle under Blood & Corpses.",
        ["zh-cn"] = "关：隐藏纳垢系敌人 / 腐化甲 / 瘟疫行者死亡时的腐液爆裂与增益冲击波。\n普通血溅在「血液与尸体」分组里单独控制。",
    },

-- ============================ 欧格林爆炸 ============================
-- 爆炸特效不走粒子管线，而是爆炸模板的 vfx 字段，因此这三个开关
-- 走专门的爆炸模板钩子（关 = 隐藏爆炸视觉，伤害音效照旧）。
    hide_ogryn_launcher = {
        en = "Grenade launcher booms",
        ["zh-cn"] = "榴弹枪爆炸",
    },
    hide_ogryn_launcher_tooltip = {
        en = "OFF: hide the big explosion visuals of the Ogryn grenade launcher (Rumbler) — both the timed bounces and the direct-hit instant detonations.\nDamage, sound and screen shake are unchanged; only the fireball disappears.",
        ["zh-cn"] = "关：隐藏欧格林榴弹枪（轰鸣者）的爆炸视觉 —— 落地延时起爆和直接命中的即时起爆都算。\n伤害、声音、屏幕震动全部照旧，只是火球消失。",
    },
    hide_ogryn_gauntlet = {
        en = "Gauntlet grenade blasts",
        ["zh-cn"] = "臂铠榴弹爆炸",
    },
    hide_ogryn_gauntlet_tooltip = {
        en = "OFF: hide the explosion visuals of the grenadier gauntlet's launched grenades (normal and special shots).\nDamage, sound and screen shake are unchanged.",
        ["zh-cn"] = "关：隐藏掷弹兵臂铠发射榴弹的爆炸视觉（普通弹和特种弹都算）。\n伤害、声音、屏幕震动全部照旧。",
    },
    hide_ogryn_nuke = {
        en = "Big frag & cluster bombs",
        ["zh-cn"] = "大手雷与集束雷爆炸",
    },
    hide_ogryn_nuke_tooltip = {
        en = "OFF: hide the explosion visuals of the Ogryn's huge frag bombs (the 'big-big' grenades) and box cluster frags.\nDamage, sound and screen shake are unchanged.",
        ["zh-cn"] = "关：隐藏欧格林大手雷（大-大-手雷）和箱式集束破片雷的爆炸视觉。\n伤害、声音、屏幕震动全部照旧。",
    },
    hide_broker_boom = {
        en = "Missile launcher booms (Boom Bringer)",
        ["zh-cn"] = "导弹发射器爆炸（Boom Bringer）",
    },
    hide_broker_boom_tooltip = {
        en = "OFF: hide the explosion visuals of the Broker's missile launcher (Boom Bringer) — the projectile's impact explosion, muzzle flash and trail.\nDamage, sound and screen shake are unchanged; only the fireball disappears.",
        ["zh-cn"] = "关：隐藏 Broker 职业导弹发射器（Boom Bringer）的爆炸视觉 —— 弹道落地的爆炸、枪口闪光和尾迹。\n伤害、声音、屏幕震动全部照旧，只是火球消失。",
    },
    hide_arc_grenade = {
        en = "Arc grenade",
        ["zh-cn"] = "电弧手雷（护教军）",
    },
    hide_arc_grenade_tooltip = {
        en = "OFF: hide the blinding electric flash when an arc grenade detonates.\nDamage, stagger and sound are unchanged.",
        ["zh-cn"] = "关：隐藏电弧手雷起爆时那团刺眼的电光。\n伤害、硬直、声音全部照旧。",
    },
    hide_shock_mine = {
        en = "Shock mine",
        ["zh-cn"] = "电弧地雷（法务官）",
    },
    hide_shock_mine_tooltip = {
        en = "OFF: hide the deployed shock mine's visuals - the idle glow, the link line between mines and the self-destruct burst.\nDamage, stun and sound are unchanged.",
        ["zh-cn"] = "关：隐藏布设的电弧地雷的视觉——待机电光、雷与雷之间的连线、自毁爆闪。\n伤害、电晕效果、声音全部照旧。",
    },
    hide_dog_arc = {
        en = "Cyber-mastiff pounce blast (Arbites)",
        ["zh-cn"] = "电狗扑击电爆（法务官）",
    },
    hide_dog_arc_tooltip = {
        en = "OFF: hide the cyber-mastiff's electric blasts - the Remote Detonation burst at the dog's position, the chain-lightning crackle it leaves on enemies, the pounce blast, and the stun crackle on zapped targets. Enemies stunned by arc grenades or shock mines share the same crackle, so it disappears there too.\nThe class shout ability keeps its own visual. The small arcs on the dog's body travel with the dog itself and are left alone on purpose.",
        ["zh-cn"] = "关：隐藏电狗的电爆——「远程引爆」在狗位置炸开的那一下、引爆后敌人身上的链电电花、扑击电爆，以及被电晕目标身上的电花。被电弧雷或地雷电晕的敌人身上是同一种电花，也会一并消失。\n职业吼叫技能的特效不受影响。狗身上挂着的细小电弧跟着狗本体走，属于刻意不碰的部分。",
    },

-- ============================ 火焰 ============================
    hide_fire_ground = {
        en = "Ground fire (lingering pools)",
        ["zh-cn"] = "地面火焰（持续火区）",
    },
    hide_fire_ground_tooltip = {
        en = "Note: ground fire is already replaced with the game's low flat flame by default, so it no longer blocks your view. OFF: hide lingering burning ground pools (fire-grenade pools and their light).\nFlamer ground fire is NOT here - it follows the Renegade / Cultist flamer toggles in the Fire group, and you can mark the burn zone with a red circle via the 'Flamer ground fire circle' toggle in Range Circles.\nNOTE: for the full fire effect, the 'Fire grenade burst flames' toggle below must also stay ON.",
        ["zh-cn"] = "说明：地面火默认已经换成游戏自带的低矮平铺火焰，不再挡视野。关：隐藏火雷/燃烧池留下的持续地面火（燃烧残迹与火光）。\n火兵喷在地上的地面火不在本开关——它跟随「火焰」分组的「普通火兵/毒火兵」开关，并可用「范围圈与圈颜色」里的「火兵地面火圈（红圈）」标出燃烧范围。\n注意：想要完整的火焰效果，下面的「燃烧弹爆开火焰动画」也必须保持打开（不隐藏）。",
    },
    hide_fire_grenade = {
        en = "Fire grenade burst flames",
        ["zh-cn"] = "燃烧弹爆开的动画火焰",
    },
    hide_fire_grenade_tooltip = {
        en = "OFF: hide the fire grenade explosion flames and the burning pool animation it leaves on the ground (both player and enemy thrown incendiary grenades).\nThe lingering ground fire from flamers is controlled by the 'Ground fire (lingering pools)' toggle above.",
        ["zh-cn"] = "关：隐藏燃烧弹（火雷）爆开时的火焰动画以及它在地面留下的燃烧池效果（玩家和敌人投掷的燃烧弹都算）。\n火兵留下的持续地面火由上方「地面火焰（持续火区）」开关单独控制。",
    },
    hide_immolation = {
        en = "Immolation grenade fire (Zealot)",
        ["zh-cn"] = "灼热手雷火焰（狂信徒）",
    },
    hide_immolation_tooltip = {
        en = "OFF: hide the zealot immolation grenade's burst flames AND the whole burning patch it leaves on the ground, without touching enemy fire grenades or any other ground fire.\nON (default): exactly as before - the burst follows the grenade switches, the burning patch follows the ground fire switch.",
        ["zh-cn"] = "关：隐藏狂信徒灼热手雷的爆开火焰和它留在地上的整片燃烧区，不影响敌方火雷和其它地面火。\n开（默认）：与从前完全一致——爆开跟随手雷相关开关，燃烧区跟随地面火焰开关。",
    },
    flamer_cone_renegade = {
        en = "Renegade flamer: spray (path hint)",
        ["zh-cn"] = "普通火兵：喷火锥（路径提示）",
    },
    flamer_cone_renegade_tooltip = {
        en = "ON: show the renegade flamer's flame spray and its hit flames, so you can see and dodge the spray path. OFF: hide them (damage unchanged).",
        ["zh-cn"] = "开：显示普通火兵的喷火锥与命中火焰，看得到喷火路径好躲避。关：隐藏（伤害照旧）。",
    },
    flamer_cone_cultist = {
        en = "Cultist flamer: spray (path hint)",
        ["zh-cn"] = "毒火兵：喷火锥（路径提示）",
    },
    flamer_cone_cultist_tooltip = {
        en = "ON: show the cultist (tox) flamer's flame spray and hit flames. OFF: hide them (damage unchanged).",
        ["zh-cn"] = "开：显示毒火兵的喷火锥与命中火焰。关：隐藏（伤害照旧）。",
    },
    flamer_ground_renegade = {
        en = "Renegade flamer: ground fire",
        ["zh-cn"] = "普通火兵：地面火（液体）",
    },
    flamer_ground_renegade_tooltip = {
        en = "ON: ground fire (sprayed pools and backpack aftermath) shows as low-profile flames. OFF: fully hidden. Damage unchanged; the red range circle has its own toggle in Range circles.",
        ["zh-cn"] = "开：喷在地上的火与背包殉爆余火以低矮火显示。关：完全隐藏。伤害照旧；红色范围圈在「范围圈与圈颜色」里另有开关。",
    },
    flamer_ground_cultist = {
        en = "Cultist flamer: ground fire",
        ["zh-cn"] = "毒火兵：地面火（液体）",
    },
    flamer_ground_cultist_tooltip = {
        en = "ON: cultist ground fire shows as low-profile green flames (the tall dense green fire is replaced). OFF: fully hidden. Damage unchanged; range circle has its own toggle.",
        ["zh-cn"] = "开：毒火兵地面火以绿色低矮火显示（原版又高又密的绿火被替换）。关：完全隐藏。伤害照旧；范围圈另有开关。",
    },
    hide_flamer_player = {
        en = "Player flamer (Zealot)",
        ["zh-cn"] = "喷火枪（玩家/狂信徒）",
    },
    hide_flamer_player_tooltip = {
        en = "OFF: hide your own flamer's fire visuals — flame stream, hit flames and the pilot light.\nWARNING: visuals only, damage and ignites stay exactly the same. Enemies set on fire still show their burning buff (toggle it separately in Enemies group).",
        ["zh-cn"] = "关：隐藏你自己喷火枪的全部火焰视觉 —— 火流、落点火焰和点火嘴。\n注意：只是看不见，伤害和点燃效果照常！敌人被点燃后的燃烧特效归「敌人」组单独控制。",
    },
    hide_fire_staff = {
        en = "Flame staff",
        ["zh-cn"] = "灵能火杖",
    },
    hide_fire_staff_tooltip = {
        en = "OFF: hide psyker flame staff stream, charge-up and impact delay VFX.\nSame warning: the burn still applies; you just won't see it.",
        ["zh-cn"] = "关：隐藏灵能火杖的火焰流、充能与命中延迟视觉。\n同样注意：灼烧效果照常生效，只是看不见。",
    },
    hide_fire_staff_charge = {
        en = "Flame staff hand glow",
        ["zh-cn"] = "灵能火杖手心火焰",
    },
    hide_fire_staff_charge_tooltip = {
        en = "OFF: hide only the flame glow and heat haze in the psyker's palm (the charge VFX at the staff muzzle). The fire stream and ground fire are NOT affected.\nUseful if you replaced the staff flame with something else and the leftover flame in the hand breaks the look.",
        ["zh-cn"] = "关：只隐藏灵能火杖手心那团火和热量扭曲（枪口的充能特效），火焰流和落点火完全不受影响。\n适合把火杖火焰换成别的效果之后，手心还残留一团火、看着不搭的情况。",
    },
    hide_burning_dot = {
        en = "Burning DoT particles",
        ["zh-cn"] = "燃烧状态粒子",
    },
    hide_burning_dot_tooltip = {
        en = "OFF: hide the small 'on fire' particles on units afflicted by burn effects.",
        ["zh-cn"] = "关：隐藏单位身上着火燃烧时附着的小火花粒子。",
    },

-- ============================ 毒气与毒素 ============================
    hide_gas_grenade = {
        en = "Gas grenade clouds",
        ["zh-cn"] = "毒气手雷云",
    },
    hide_gas_grenade_tooltip = {
        en = "OFF: hide gas grenade clouds, cultist gas grenades and grenadier projectile trails.\nTip: prefer 'Toxic gas range circle' in Range Circles if you want to keep seeing the danger zone.",
        ["zh-cn"] = "关：隐藏毒气手雷云雾、邪教徒毒气雷与掷弹兵的弹道拖尾。\n提示：想保留危险区提示的话，去「范围圈（替换）」开「毒气范围圈」。",
    },
    hide_chem_grenade = {
        en = "Hive Scum chem grenade cloud",
        ["zh-cn"] = "巢都渣滓化学手雷毒云",
    },
    hide_chem_grenade_tooltip = {
        en = "OFF: hide the poison cloud a Hive Scum chem grenade leaves on the ground, including its edge. Turn it off if the cloud costs you frame rate.\nThe grenade in hand, its flight trail and the burst when it lands stay as they are. Damage is unchanged.\nTo still see where the cloud is, turn on 'Tox range circles' under Range Circles & Colors.",
        ["zh-cn"] = "关：隐藏巢都渣滓化学手雷落地后留下的那摊毒云（连同边缘）。它让你掉帧的话可以关掉。\n手里的雷、飞行拖尾和落地爆开那一下照旧，伤害不变。\n想继续看到毒云范围，去「范围圈与圈颜色」打开「毒素范围圈」。",
    },
    hide_toxin_poison = {
        en = "Toxin & poison",
        ["zh-cn"] = "毒素与毒液",
    },
    hide_toxin_poison_tooltip = {
        en = "OFF: hide toxin/poison projectile and area particles (toxic, toxin, poison names).",
        ["zh-cn"] = "关：隐藏毒素 / 毒液类弹道与区域粒子（名字含 toxic / toxin / poison 的特效）。",
    },

-- ============================ 纳垢与腐化 ============================
    hide_nurgle_fx = {
        en = "Nurgle VFX",
        ["zh-cn"] = "纳垢特效",
    },
    hide_nurgle_fx_tooltip = {
        en = "OFF: hide Nurgle-themed corruption particles (beast of Nurgle, nurgle corruption, maggot bursts, beast vomit).",
        ["zh-cn"] = "关：隐藏纳垢主题腐化粒子（纳垢兽、腐化、蛆虫爆开、纳垢兽呕吐）。",
    },
    hide_rotten_armor = {
        en = "Rotten armor (green goo)",
        ["zh-cn"] = "腐化甲绿豆汤",
    },
    hide_rotten_armor_tooltip = {
        en = "OFF: hide rotten armor (Crusher-type) green goo VFX including the death splatter.\nTip: pair with 'Rotten armor range circle' to keep the danger area visible as a flat circle.",
        ["zh-cn"] = "关：隐藏腐化甲（粉碎者系）的绿色粘液特效与死亡飞溅。\n提示：配合「范围圈」分组的「绿豆汤范围圈」可以保留平面圈提示危险区。",
    },

-- ============================ 狙击与激光 ============================
    hide_sniper_lasers = {
        en = "Sniper beams & laser sights",
        ["zh-cn"] = "狙击光束与瞄准线",
    },
    hide_sniper_lasers_tooltip = {
        en = "OFF: hide enemy sniper aim beams, scope flashes, laser sights and enemy lasgun beams.\nWARNING: hiding sniper beams removes a key dodge cue — expect to get hit more often.",
        ["zh-cn"] = "关：隐藏敌方狙击手的瞄准光束、瞄具闪光、激光瞄准线与敌人激光枪光束。\n注意：狙击线是重要的闪避提示，隐藏后更容易被打中，慎重。",
    },

-- ============================ 灵能 ============================
    hide_staff_charge = {
        en = "Force staff channeling",
        ["zh-cn"] = "力杖充能",
    },
    hide_staff_charge_tooltip = {
        en = "OFF: hide force staff charge-up channel particles and discharge bursts.",
        ["zh-cn"] = "关：隐藏力杖充能引导粒子与释放时的放电视觉。",
    },
    hide_staff_projectile = {
        en = "Force staff projectile",
        ["zh-cn"] = "灵能法杖飞弹",
    },
    hide_staff_projectile_tooltip = {
        en = "The ball your force staff throws on left click, plus its charge-up glow. Three of the four staves fire it, so turning this off removes the shot you actually aim with. OFF: hide it.",
        ["zh-cn"] = "法杖左键打出去的那颗球，以及它蓄力时的光。四把法杖里有三把用的都是它，关掉就等于看不见自己打出去的那一下。关：隐藏。",
    },
    hide_staff_impact = {
        en = "Force staff projectile impact",
        ["zh-cn"] = "法杖飞弹命中特效",
    },
    hide_staff_impact_tooltip = {
        en = "The burst where your force staff's projectile lands, on enemies and on walls alike. Covers the charged shot's impact too. OFF: hide it. Damage and sound are untouched.",
        ["zh-cn"] = "法杖飞弹落点上炸开的那一下——打在敌人身上和打在墙上都算，蓄力重击的落点也一并覆盖。关：隐藏。伤害和声音不受影响。",
    },
    hide_psyker_smite = {
        en = "Smite / lightning",
        ["zh-cn"] = "电击与闪电",
    },
    hide_psyker_smite_tooltip = {
        en = "OFF: hide the lightning that gathers in your hands. It no longer takes the force staff's projectile with it - that ball has its own switch above.",
        ["zh-cn"] = "关：隐藏在手上聚起来的那团闪电。它不会再连带隐藏法杖打出去的飞弹——那颗球由上面的独立开关管。",
    },
    hide_psyker_venting = {
        en = "Psyker venting",
        ["zh-cn"] = "灵能泄压",
    },
    hide_psyker_venting_tooltip = {
        en = "OFF: hide the venting (peril release) burst particles.",
        ["zh-cn"] = "关：隐藏灵能泄压（释放危压）时的喷发粒子。",
    },
    hide_psyker_souls = {
        en = "Psyker souls",
        ["zh-cn"] = "灵能灵魂",
    },
    hide_psyker_souls_tooltip = {
        en = "OFF: hide the floating soul wisps around psykers (biomancer souls).",
        ["zh-cn"] = "关：隐藏灵能者身边漂浮的灵魂光点（活体法师灵魂）。",
    },
    hide_psyker_writhe = {
        en = "Force sword writhing",
        ["zh-cn"] = "力剑特效",
    },
    hide_psyker_writhe_tooltip = {
        en = "OFF: hide force sword block/parry flashes and its ambient writhing VFX.",
        ["zh-cn"] = "关：隐藏力剑格挡 / 弹反闪光与其附着的缠绕特效。",
    },
    hide_psyker_shield = {
        en = "Bubble shield VFX",
        ["zh-cn"] = "圆盾特效",
    },
    hide_psyker_shield_tooltip = {
        en = "ON (default): the psyker protectorate dome shield is drawn normally.\nOFF: the dome bubble is hidden - visual only, damage reduction / collision / net sync are untouched.\nThe ground range circle is a SEPARATE toggle (Bubble shield range circle, under Range Circles & Colors) and shows in both states.\nOnly the sphere form is affected; the forward wall is left alone.",
        ["zh-cn"] = "开（默认）：灵能守护者圆盾正常显示护罩泡。\n关：隐藏护罩泡（只改视觉——减伤、碰撞、网络同步全部照常）。\n地面范围圈是独立开关（「范围圈与圈颜色」里的「圆盾范围圈」），本开关开或关都会显示。\n只影响球形罩子，前向墙形态不动。",
    },
    circle_shield = {
        en = "Bubble shield range circle",
        ["zh-cn"] = "圆盾范围圈",
    },
    circle_shield_tooltip = {
        en = "ON (default): draw a flat circle covering the ENTIRE dome area where the shield lands (~6m radius = real dome size); circle appears with the dome and disappears with it.\nIndependent from the Bubble shield VFX toggle - you get the circle whether the bubble is shown or hidden.\nColor: Shield circle color below.",
        ["zh-cn"] = "开（默认）：罩子落地时在地上画一个罩住整个罩子范围的平面圈（半径 6 米 = 罩子真实大小），罩在圈在、罩亡圈亡。\n与「圆盾特效」开关互相独立——护罩泡显示或隐藏，圈都照画。\n颜色见下面的「盾圈颜色」。",
    },
    circle_staff_aoe = {
        en = "Trauma staff blast circle",
        ["zh-cn"] = "地板杖打击范围圈",
    },
    circle_staff_aoe_tooltip = {
        en = "ON (default): while you hold right click to charge the psyker's Trauma force staff, a white circle is drawn where the blast will land. Its size is the real blast radius of that shot and it grows as the charge builds; enemies inside the circle get hit.\nThe size follows the game's own blast numbers, so the staff's blast radius stat and your talents are included.\nOnly your own staff gets a circle. It goes away when you release, fire or switch weapons.\nOFF: no circle.",
        ["zh-cn"] = "开（默认）：灵能者用创伤力场法杖（地板杖）右键蓄力时，在落点画一个白圈，大小就是这一下实际的打击范围，蓄得越久圈越大；圈里的敌人都会被打到。\n大小按游戏自己的爆炸数值算，武器的爆炸范围属性和天赋加成都算在内。\n只画你自己的杖。松手、放出或切武器时圈就撤掉。\n关：不画。",
    },

-- ============================ 屏幕特效 ============================
    hide_screen_corruption = {
        en = "Corruption hit overlay",
        ["zh-cn"] = "腐化受击屏幕",
    },
    hide_screen_corruption_tooltip = {
        en = "OFF: hide the full-screen corruption damage overlay particles.",
        ["zh-cn"] = "关：隐藏腐化伤害时的全屏覆盖粒子。",
    },
    hide_screen_stimm = {
        en = "Stimm syringe overlay",
        ["zh-cn"] = "兴奋剂屏幕",
    },
    hide_screen_stimm_tooltip = {
        en = "OFF: hide the injectable stimm screen overlay particles.",
        ["zh-cn"] = "关：隐藏注射兴奋剂时的屏幕覆盖粒子。",
    },
    hide_screen_rage = {
        en = "Rage overlays",
        ["zh-cn"] = "狂暴屏幕",
    },
    hide_screen_rage_tooltip = {
        en = "OFF: hide rampage / combat rage persistent screen overlays.",
        ["zh-cn"] = "关：隐藏狂暴 / 战斗怒气类的持续屏幕覆盖特效。",
    },
    hide_screen_veteran = {
        en = "Veteran focus overlay",
        ["zh-cn"] = "老兵专注屏幕",
    },
    hide_screen_veteran_tooltip = {
        en = "OFF: hide the veteran 'focus target' screen overlay.",
        ["zh-cn"] = "关：隐藏老兵「专注目标」技能的屏幕覆盖特效。",
    },
    hide_screen_other = {
        en = "Other screenspace VFX",
        ["zh-cn"] = "其他屏幕特效",
    },
    hide_screen_other_tooltip = {
        en = "OFF: hide ALL remaining particles under the screenspace folder (catch-all for full-screen effects not listed above).",
        ["zh-cn"] = "关：隐藏 screenspace 目录下其余所有全屏粒子（兜底项，上面没单独列出的屏幕特效都归它管）。",
    },

-- ============================ 血液与尸体 ============================
    hide_blood_splatter = {
        en = "Blood splatter",
        ["zh-cn"] = "血溅",
    },
    hide_blood_splatter_tooltip = {
        en = "OFF: hide blood splatter particles from all hits.\nWeakspot crit splashes are included.",
        ["zh-cn"] = "关：隐藏所有命中产生的血溅粒子。\n弱点暴击的飞溅也一并隐藏。",
    },
    hide_gibs = {
        en = "Gibs & flesh bits",
        ["zh-cn"] = "血肉碎块",
    },
    hide_gibs_tooltip = {
        en = "OFF: hide flying flesh chunks when enemies get gibbed.",
        ["zh-cn"] = "关：隐藏敌人被打碎时飞出的血肉碎块粒子。",
    },
    hide_poxwalker_fx = {
        en = "Poxwalker residue",
        ["zh-cn"] = "瘟疫行者残留",
    },
    hide_poxwalker_fx_tooltip = {
        en = "OFF: hide poxwalker blood / maggots / residue particles (the 'poxwalker_' family).\nOverlaps with Nurgle group on purpose — either toggle hides them.",
        ["zh-cn"] = "关：隐藏瘟疫行者的血液 / 蛆虫 / 残留粒子（poxwalker_ 家族）。\n与纳垢分组有意重叠：任一开关关掉都会隐藏。",
    },

-- ============================ 枪口与弹道 ============================
    hide_plasma_impact = {
        en = "Plasma gun hit flash and smoke",
        ["zh-cn"] = "等离子枪命中闪光与烟",
    },
    hide_plasma_impact_tooltip = {
        en = "ON = the impact flash and smoke where your plasma shots land play as normal. OFF = hidden.\nCovers both marks: the hit flash and the charged-shot impact burst. Damage and sound are unchanged. Enemy plasma troopers are not affected.",
        ["zh-cn"] = "开 = 等离子弹着点的闪光与烟正常显示。关 = 隐藏。\n两个型号通用：普通命中闪光和充能弹的命中爆都在内。伤害与声音不变。敌方等离子兵不受影响。",
    },
    hide_helbore_charge = {
        en = "Helbore charge glow and smoke",
        ["zh-cn"] = "圣杯激光枪充能光球与烟",
    },
    hide_helbore_charge_tooltip = {
        en = "ON = the glowing orb and smoke while charging a Helbore lasgun play as normal. OFF = hidden.\nCovers the charge-up glow, the fully-charged muzzle glow and the smoke; damage and sound are unchanged. The servo-skull's own lasgun is not affected.",
        ["zh-cn"] = "开 = 圣杯（Lucius）激光枪充能时的光球与烟正常显示。关 = 隐藏。\n覆盖充能光球、满充枪口光和烟雾；伤害与声音不变。伺服颅骨的激光枪不受影响。",
    },
    hide_shock_maul = {
        en = "Shock maul electric arcs",
        ["zh-cn"] = "震慑锤电弧特效",
    },
    hide_shock_maul_tooltip = {
        en = "ON = the electric arcs on the Arbites shock maul (and related shock mauls) play as normal. OFF = hidden.\nCovers the looping arc glow on the weapon, the special-attack shock, the push follow-up and the shock impact flash. Damage and sound are unchanged.",
        ["zh-cn"] = "开 = 法务官震慑锤（及同族电击锤）的电弧特效正常显示。关 = 隐藏。\n覆盖武器上的循环电弧、特殊攻击电击、推击跟进和命中电冲闪光。伤害与声音不变。",
    },
    hide_muzzle_flash = {
        en = "Muzzle flashes",
        ["zh-cn"] = "枪口火光",
    },
    hide_muzzle_flash_tooltip = {
        en = "OFF: hide muzzle flashes of all guns (yours, teammates' and enemies').\nGreat for visibility when firing full-auto up close.",
        ["zh-cn"] = "关：隐藏所有枪械的枪口火光（自己 / 队友 / 敌人的都算）。\n近距离全自动射击时能明显提升视野。",
    },
    hide_beams = {
        en = "Beams & tracers",
        ["zh-cn"] = "光束与曳光",
    },
    hide_beams_tooltip = {
        en = "OFF: hide tracer rounds, lasgun / arc rifle / plasma beams and bolter & shotgun trails.\nNote: enemy sniper beams have their own toggle under Sniper & Lasers.",
        ["zh-cn"] = "关：隐藏曳光弹、激光枪 / 电弧步枪 / 等离子的光束，以及爆弹枪和霰弹枪的弹道拖尾。\n注：敌方狙击光束在「狙击与激光」分组里单独控制。",
    },
    hide_smoke_trails = {
        en = "Projectile smoke trails",
        ["zh-cn"] = "弹道烟尾",
    },
    hide_smoke_trails_tooltip = {
        en = "OFF: hide smoke trails behind projectiles and grenades (broad match: any name containing 'trail').\nSmoke grenade clouds are NOT here — see the Smoke Grenade group.",
        ["zh-cn"] = "关：隐藏弹道和手雷身后的烟尾（宽匹配：名字含 trail 的都算）。\n烟雾弹的云雾不在此组 —— 见「烟雾弹」分组。",
    },
    hide_shell_casings = {
        en = "Shell casings",
        ["zh-cn"] = "弹壳",
    },
    hide_shell_casings_tooltip = {
        en = "OFF: hide ejected shell casings (bolter etc.).",
        ["zh-cn"] = "关：隐藏抛出的弹壳（爆弹枪等）。",
    },

-- ============================ 敌人特效 ============================
    hide_enemy_glow_eyes = {
        en = "Enemy glowing eyes",
        ["zh-cn"] = "敌人发光眼睛",
    },
    hide_enemy_glow_eyes_tooltip = {
        en = "OFF: hide the glowing / red glowing eyes on elite enemies.\nNote: this removes a quick 'elite nearby' visual cue.",
        ["zh-cn"] = "关：隐藏精英敌人身上的发光 / 红色发光眼睛。\n注意：会损失一个快速识别精英的视觉提示。",
    },
    hide_enemy_buffs = {
        en = "Enemy buff glows",
        ["zh-cn"] = "敌人增益光效",
    },
    hide_enemy_buffs_tooltip = {
        en = "OFF: hide enemy buff glows (arc lightning, bleeding, warp fire, stun). "
          .. "Burning, warp fire and bleeding also have their own switches below.",
        ["zh-cn"] = "关：隐藏敌人身上的增益光效（电弧、流血、亚空间火、电晕）。"
          .. "燃烧、亚空间火与流血在下面还有各自的独立开关。",
    },
    hide_enemy_burning = {
        en = "Burning on enemies",
        ["zh-cn"] = "敌人身上的燃烧",
    },
    hide_enemy_burning_tooltip = {
        en = "OFF: hide the burn that clings to enemies set alight by flamers and other "
          .. "ordinary fire, including the brighter stacked-up versions. The psyker fire "
          .. "staff burns with warp fire instead, which has its own switch below. "
          .. "Fire on the ground and on your weapon are separate switches too.",
        ["zh-cn"] = "关：隐藏被喷火枪等普通火焰点燃的敌人身上那层灼烧，叠层后更亮的版本"
          .. "也一并隐藏。灵能火杖烧出来的是亚空间火，走下面那个独立开关。"
          .. "地上的火和武器上的火焰也是另外的开关。",
    },
    hide_daemonhost_fx = {
        en = "Daemonhost effects (fog, glow, screen distortion, summoner chant)",
        ["zh-cn"] = "恶魔宿主特效（雾、光罩、屏幕扭曲、召唤师念咒）",
    },
    hide_daemonhost_fx_tooltip = {
        en = "OFF: hide the whole daemonhost effect set - the fog around its ritual "
          .. "site, the glow around it, the screen distortion and frost when you get "
          .. "close, its attack trails, and the chanting of the cultists summoning it "
          .. "(the green lightning in their hands, the beam to the daemonhost and the "
          .. "warp distortion at its end). Ambient fog everywhere else on the map is "
          .. "not affected. Leave it ON and the summoners' chant shows as normal, while "
          .. "the rest keep following the ambient fog, screen effects and trail switches "
          .. "as before.",
        ["zh-cn"] = "关：把恶魔宿主的整套特效隐藏掉——仪式点周围那团雾、它身上的光罩、"
          .. "靠近时的屏幕扭曲与霜冻、它攻击时的拖尾，以及召唤它的召唤师念咒时手里的绿色闪电、"
          .. "连到宿主的那道光和宿主那头的扭曲。地图上其它地方的环境雾不受影响。"
          .. "开：召唤师念咒照常显示，其余几样照旧交给「环境雾」「其它屏幕特效」「烟雾拖尾」"
          .. "几个开关管，行为和以前一样。",
    },
    hide_enemy_warpfire = {
        en = "Warp fire on enemies (psyker)",
        ["zh-cn"] = "敌人身上的亚空间火（灵能灼烧）",
    },
    hide_enemy_warpfire_tooltip = {
        en = "OFF: hide the blue warp fire that clings to enemies set alight by the "
          .. "psyker fire staff. The enemy buff glows switch above also covers it, "
          .. "so turning off either one hides it.",
        ["zh-cn"] = "关：隐藏被灵能火杖点燃的敌人身上那层蓝色亚空间火。"
          .. "上面的「敌人增益光效」也包含它，两个开关任意关掉一个都会隐藏。",
    },
    hide_enemy_bleeding = {
        en = "Bleeding on enemies",
        ["zh-cn"] = "敌人流血特效",
    },
    hide_enemy_bleeding_tooltip = {
        en = "OFF: hide the bleeding effect on wounded enemies. "
          .. "The enemy buff glows switch above also covers bleeding, "
          .. "so turning off either one hides it.",
        ["zh-cn"] = "关：隐藏受伤敌人身上的流血特效。上面的「敌人增益光效」也包含流血，"
          .. "两个开关任意关掉一个都会隐藏。",
    },
    keep_enemy_tracers = {
        en = "Keep enemy tracers / gun lines",
        ["zh-cn"] = "保留敌方弹道（枪线/曳光）",
    },
    keep_enemy_tracers_tooltip = {
        en = "ON (default): enemy shooter tracers stay visible even if beams / muzzle flash groups are hidden - lasgun yellow beams, enemy plasma orange trails etc. are key dodge cues. OFF: they follow the hide groups like before. Note: autogun / shotgun tracer trails share one particle with player weapons, so keeping them also keeps yours. Netgunner and sniper have their own toggles.",
        ["zh-cn"] = "开（默认）：即使「光束」「枪口火光」组设为隐藏，敌方射手的弹道仍保留——激光枪黄色光束、敌方等离子橙色弹道等是躲避的关键提示。关：它们照旧跟随各隐藏组被隐藏。注意：普通枪/霰弹枪的曳光与玩家武器共用同一粒子，保留敌方的同时玩家的也会保留。网枪手与狙击手有各自的专属开关。",
    },
    hide_netgunner = {
        en = "Netgunner VFX",
        ["zh-cn"] = "网枪特效",
    },
    hide_netgunner_tooltip = {
        en = "OFF: hide netgunner muzzle flashes and net VFX.\nWARNING: the net still snares you — listen for the audio cue.",
        ["zh-cn"] = "关：隐藏网枪手的枪口特效与网视觉。\n注意：网照样会捆住你，注意听声音提示。",
    },
    hide_charger_streaks = {
        en = "Mutant charge streaks",
        ["zh-cn"] = "变异者冲锋残影",
    },
    hide_charger_streaks_tooltip = {
        en = "OFF: hide the rushing streaks when mutant chargers sprint at you.",
        ["zh-cn"] = "关：隐藏变异者冲锋冲刺时的速度残影。",
    },

-- ============================ 玩家增益 ============================
-- （球盾开关已移到「灵能」分组：关闭圆盾 → 蓝圈替换）
    hide_player_netted = {
        en = "Netted (player) VFX",
        ["zh-cn"] = "被网状态特效",
    },
    hide_player_netted_tooltip = {
        en = "OFF: hide the 'netted & shocked' particles on netted players.",
        ["zh-cn"] = "关：隐藏玩家被网捆住时的电击网粒子。",
    },
    hide_player_buffs = {
        en = "Player buff auras",
        ["zh-cn"] = "玩家增益光环",
    },
    hide_player_buffs_tooltip = {
        en = "OFF: hide player buff aura particles (the player_buffs folder).",
        ["zh-cn"] = "关：隐藏玩家增益光环粒子（player_buffs 目录全家桶）。",
    },

-- ============================ 环境与氛围 ============================
    hide_ambient_fog = {
        en = "Ambient fog wisps",
        ["zh-cn"] = "环境雾气",
    },
    hide_ambient_fog_tooltip = {
        en = "OFF: hide decorative ambient fog wisps (NOT the volumetric world fog).",
        ["zh-cn"] = "关：隐藏装饰性的环境雾气丝（不是地图体积雾）。",
    },
    hide_dustmites = {
        en = "Dust motes",
        ["zh-cn"] = "空气尘埃",
    },
    hide_dustmites_tooltip = {
        en = "OFF: hide floating dust motes / particles in the air.\nCan restore a surprising amount of clarity.",
        ["zh-cn"] = "关：隐藏空气中漂浮的尘埃微粒。\n关掉后画面会干净得惊人，值得试试。",
    },
    hide_braziers = {
        en = "Brazier flames",
        ["zh-cn"] = "火盆火焰",
    },
    hide_braziers_tooltip = {
        en = "OFF: hide decorative brazier / burner flames on maps.",
        ["zh-cn"] = "关：隐藏地图上装饰用的火盆 / 火炉火焰。",
    },
    hide_cooling_snow = {
        en = "Foundry cooling snow",
        ["zh-cn"] = "铸造厂冷却雪",
    },
    hide_cooling_snow_tooltip = {
        en = "OFF: hide the foundry map's cooling steam/snow particles.",
        ["zh-cn"] = "关：隐藏铸造厂地图的冷却蒸汽 / 雪花粒子。",
    },

-- 炼钢厂系列（tank_foundry 关卡目录：dm_forge 锻炉 / fm_cargo 货运 /
-- lm_cooling 冷却）。两个开关方向不同，故意分开便于二分定位。
    hide_foundry_env_fire = {
        en = "Foundry map flames (blaze / ember weather)",
        ["zh-cn"] = "铸造厂地图火焰（烈焰 / 余烬火球）",
    },
    hide_foundry_env_fire_tooltip = {
        en = "OFF: hide the map-side flame effects that sit outside the foundry's own particle folder - clustered blazes, backdrop fires, the ember-weather fire spheres, rising embers and bursting-flame props.\nThese are world-space flames fixed on the map, not attached to anyone. Note: the foundry's own fire and smoke particles are already covered by the 'Foundry cooling snow' switch.\nIf the flame you see follows a teammate around, turn 'Carried flames' off instead.",
        ["zh-cn"] = "关：隐藏铸造厂地图上、不属于铸造厂本体粒子目录的那些场景火焰——成簇烈焰、远景大火、余烬天气火球、上升火星与喷发火焰装置。\n这些是固定在地图上的世界空间火焰，不挂在任何人身上。注意：铸造厂自带的火焰与烟尘粒子已经被上面那个「铸造厂冷却雪」开关一并管住了。\n如果你看到的火焰是跟着队友跑的，请改关下面那个「随身火焰」。",
    },
    hide_carried_flamer = {
        en = "Carried flames (skull flamer, holy light, relic, shout, horde fire)",
        ["zh-cn"] = "随身火焰（颅骨喷火、圣光、圣物、嘲讽吼、浩劫火）",
    },
    hide_carried_flamer_tooltip = {
        en = "OFF: hide the flames that are attached to units and follow them around:\n- the Skitarii Purgator servo-skull flamer (the flying skull's flame stream, fire ring and flame cone)\n- the Zealot preacher's holy-light glow\n- the Zealot's relic prayer: the blaze on the raised relic and the pulses rolling out from it\n- the Ogryn's taunt shout shockwave (some talents make it shout again)\n- the burst on an Arbitrator at the end of their charge ability\n- in Havoc / horde mode: the fire ring the Fire build pulses under a player, and the fire trails an Ogryn or Zealot charge leaves behind\nWorks for every class and does not depend on any other switch.",
        ["zh-cn"] = "关：隐藏挂在单位上、跟着人跑的火焰：\n- 护教军「净化者」伺服颅骨的喷火（那台飞行颅骨的火流、火圈与火锥）\n- 狂信传教士的「神圣之光」光辉\n- 狂信徒举起圣物祈祷时，圣物上那团光焰和一圈圈往外扩的脉冲\n- 欧格林嘲讽吼的冲击波（有的天赋会让它连吼几次）\n- 法务官冲锋技能撞到底时，身上炸开的那一下\n- 浩劫模式（火焰构建）在玩家脚下反复炸开的火环，以及欧格林 / 狂信徒冲锋时身后的火尾\n对所有职业都生效，不依赖其它开关。",
    },
    hide_all_fire = {
        en = "Hide ALL flames (troubleshooting)",
        ["zh-cn"] = "隐藏所有火焰（排查用）",
    },
    hide_all_fire_tooltip = {
        en = "OFF: hide every flame effect in the game regardless of source - map fires, enemy flamers, player weapons, burning states, torches. Map flame decorations and the friendly flame warning go with them.\nThis is a blanket switch. For normal play use the individual fire switches above; reach for this one when you want the whole family gone in one go, or to check whether a stubborn effect belongs to the flame family at all.",
        ["zh-cn"] = "关：隐藏游戏里所有的火焰特效，不问来源——地图火、敌人喷火、玩家武器、燃烧状态、火把；地图上的火焰装饰和友方火焰预警也会一起没。\n这是一刀切开关。日常游玩建议用上面那些分项开关；想一次性把整族火焰去掉，或者想确认某个难缠的特效到底算不算火焰时，再用它。",
    },
    hide_sparks_fuse = {
        en = "Fuse sparks",
        ["zh-cn"] = "环境火花",
    },
    hide_sparks_fuse_tooltip = {
        en = "OFF: hide ambient fuse spark particles in the environment.",
        ["zh-cn"] = "关：隐藏环境里导火索类的零星火花粒子。",
    },
    hide_footstep_dust = {
        en = "Footstep dust",
        ["zh-cn"] = "脚步尘土",
    },
    hide_footstep_dust_tooltip = {
        en = "OFF: hide the dust puffs under footsteps (highest-count particle in probes — a real perf win in hordes).",
        ["zh-cn"] = "关：隐藏脚步落地的尘土（探针日志里次数最多的粒子——怪潮时的性能收益明显）。",
    },

-- ============================ 撞击特效 ============================
    hide_impact_surfaces = {
        en = "Surface impact sparks",
        ["zh-cn"] = "表面撞击火花",
    },
    hide_impact_surfaces_tooltip = {
        en = "OFF: hide bullet/miss impacts on metal, concrete and other surfaces.",
        ["zh-cn"] = "关：隐藏子弹 / 弹药打在金属、混凝土等表面上的撞击火花。",
    },
    hide_impact_penetration = {
        en = "Cover penetration",
        ["zh-cn"] = "掩体穿透特效",
    },
    hide_impact_penetration_tooltip = {
        en = "OFF: hide the cover penetration dust when bullets punch through.",
        ["zh-cn"] = "关：隐藏子弹穿透掩体时的穿透烟尘。",
    },

-- ============================ 烟雾弹（替换） ============================
    smoke_to_circle = {
        en = "Smoke Grenade Range Circle",
        ["zh-cn"] = "烟雾弹范围圈",
    },
    smoke_to_circle_tooltip = {
        en = "Hides the smoke cloud and marks the radius with a grey circle on the ground, "
            .. "pulsing in the last few seconds before it fades.\n\n"
            .. "Independent from Low Fog Ring in the Effect Replacement group - you can have "
            .. "both on at the same time.",
        ["zh-cn"] = "把烟雾藏起来，在地上画一个灰白圈标出半径，散掉前几秒会脉冲提醒。\n\n"
            .. "和「特效替换」组里的「低矮雾环」互相独立，两个可以同时打开。",
    },
    smoke_low_fog = {
        en = "Low Fog Ring (Smoke Grenade)",
        ["zh-cn"] = "低矮雾环（烟雾弹）",
    },
    smoke_low_fog_tooltip = {
        en = "Replaces the smoke cloud with a ring of ground-hugging fog.\n\n"
            .. "The fog sits on the real floor on stairs and slopes, and spreads out over "
            .. "a fraction of a second rather than popping in at once.\n\n"
            .. "The ring is always drawn as a full circle, the part behind a wall included. "
            .. "Smoke in this game works through walls, so a ring cut off at a wall would "
            .. "tell you that you are outside it when you are not.\n\n"
            .. "Two rings: the inner one is the part that blocks enemy sight, the outer one "
            .. "is where the smoke ends.\n\n"
            .. "Independent from the Range Circle - you can have both on at the same time.",
        ["zh-cn"] = "把烟雾换成一圈贴地的雾。\n\n"
            .. "台阶和斜坡上会落在真实地面上，铺开有零点几秒的扩散过程，不是一瞬间整圈"
            .. "蹦出来。\n\n"
            .. "雾环永远画成完整的一圈，墙后那半边也画。这个游戏里烟雾隔着墙照样生效，"
            .. "截掉一半反而会让你以为自己不在烟里。\n\n"
            .. "内外两圈：内圈是挡住敌人视线的部分，外圈是烟雾的边缘。\n\n"
            .. "和「烟雾弹范围圈」互相独立，两个可以同时打开。",
    },
    fire_low_vfx = {
        en = "Ground Fire Effect (Replace)",
        ["zh-cn"] = "地面火焰特效（替换）",
    },
    fire_low_vfx_tooltip = {
        en = "What the lingering ground fire is drawn as - fire grenades, enemy fire "
            .. "grenades, burning barrels and flamer ground fire.\n\n"
            .. "Default keeps the low fire this mod has always used (green for the cultist "
            .. "flamer, red for the rest). The other options swap it for a different "
            .. "ground-hugging effect; those are single-colour, so the green/red split goes "
            .. "away.\n\n"
            .. "IF YOU SEE NOTHING: the replacement is judged by its new name, so Nurgle "
            .. "options need Nurgle Effects ON, and the gas cloud option needs Gas Grenade "
            .. "Cloud ON.",
        ["zh-cn"] = "地面上那层持续燃烧的火用什么画法——火雷、敌方火雷、燃烧桶、"
            .. "火兵喷在地上的火都算。\n\n"
            .. "默认保持这个 mod 一直在用的低矮火（毒火兵绿色、其余红色）。"
            .. "换成别的素材之后是单一颜色，绿/红的区分就没有了。\n\n"
            .. "换完什么都看不见？换上去的特效要按新名字过隐藏判定："
            .. "纳垢系素材 需要「纳垢特效」开着；贴地毒气云 需要「毒气弹云雾」开着。",
    },
    fire_low_default = {
        en = "Low fire (default)",
        ["zh-cn"] = "低矮火（默认）",
    },
    fire_low_slime = {
        en = "Nurgle slime",
        ["zh-cn"] = "纳垢黏液",
    },
    fire_low_corruptor_goo = {
        en = "Corruptor goo",
        ["zh-cn"] = "腐化者黏液",
    },
    fire_low_nurgle_goo = {
        en = "Nurgle corruption goo",
        ["zh-cn"] = "纳垢腐化黏液",
    },
    fire_low_gas_cloud = {
        en = "Ground gas cloud",
        ["zh-cn"] = "贴地毒气云",
    },
-- 玩家火雷（狂信徒燃烧弹）专属替换档
    fire_nade_vfx = {
        en = "Player Fire Grenade (Replace)",
        ["zh-cn"] = "玩家火雷特效（替换）",
    },
    fire_nade_vfx_tooltip = {
        en = "Replaces EVERY effect of the fire grenade YOU throw (Zealot incendiary): "
            .. "the detonation burst, the burning ground and the ring of flame around it.\n\n"
            .. "Only your own grenade. Enemy fire grenades, burning barrels and flamer "
            .. "ground fire are still handled by \"Ground Fire Effect (Replace)\" above.\n\n"
            .. "Default = keep (the picture does not change at all).\n\n"
            .. "IF YOU SEE NOTHING: the swapped effect is judged by its NEW name, so Nurgle "
            .. "materials need \"Nurgle VFX\" ON and the gas cloud needs \"Gas grenade "
            .. "clouds\" ON. The burst also needs BOTH \"Immolation grenade fire (Zealot)\" "
            .. "and \"Fire grenade burst flames\" ON - hiding wins over replacing, so turn "
            .. "them back on and it comes back.",
        ["zh-cn"] = "替换你自己丢的那颗火雷（狂信徒燃烧弹）的全部特效——起爆火焰、"
            .. "地面持续燃烧的火、以及火池边缘那一圈火。\n\n"
            .. "只管你自己丢的：敌方火雷、燃烧桶、火兵喷在地上的火仍由上面那条"
            .. "「地面火焰特效（替换）」管。\n\n"
            .. "默认「不介入」= 画面完全不变。\n\n"
            .. "换完什么都看不见？换上去的特效要按新名字过隐藏判定："
            .. "纳垢系素材 需要「纳垢特效」开着；贴地毒气云 需要「毒气手雷云」开着。"
            .. "起爆那一块还要「灼热手雷火焰（狂信徒）」和「燃烧弹爆开的动画火焰」"
            .. "都开着才看得见——关掉 = 隐藏优先，换名不会让它复活，"
            .. "把对应开关打开就回来了。",
    },
    fire_nade_keep = {
        en = "Keep as is (default)",
        ["zh-cn"] = "不介入（默认）",
    },
    fire_nade_low_fire = {
        en = "Low fire",
        ["zh-cn"] = "低矮火",
    },
    fire_nade_slime = {
        en = "Nurgle slime",
        ["zh-cn"] = "纳垢黏液",
    },
    fire_nade_corruptor_goo = {
        en = "Corruptor goo",
        ["zh-cn"] = "腐化者黏液",
    },
    fire_nade_nurgle_goo = {
        en = "Nurgle corruption goo",
        ["zh-cn"] = "纳垢腐化黏液",
    },
    fire_nade_gas_cloud = {
        en = "Ground gas cloud",
        ["zh-cn"] = "贴地毒气云",
    },

-- ============================ 范围圈（替换） ============================
    circle_flamer_ground = {
        en = "Flamer ground fire circle",
        ["zh-cn"] = "火兵地面火圈（红圈）",
    },
    circle_flamer_ground_tooltip = {
        en = "ON: draw a flat red circle around a flamer's ground fire (Renegade & Cultist flamers and the burning patch left by their fuel) so you can see the burn zone even when the fire visual is hidden.\nThe fire visual itself is controlled by the Renegade / Cultist flamer toggles in the Fire group.\nOFF: no flamer circle is drawn.",
        ["zh-cn"] = "开：在火兵（普通/毒火兵）喷出的地面火周围画一个红色平面圈，即使火焰视觉被隐藏也能看到燃烧范围。\n火焰视觉本身由「火焰」分组的「普通火兵/毒火兵」开关控制。\n关：不画火兵圈。",
    },
    circle_daemonhost = {
        en = "Daemonhost wake-range circle",
        ["zh-cn"] = "宿主唤醒范围圈",
    },
    circle_daemonhost_tooltip = {
        en = "ON: every daemonhost gets a purple circle showing the range where getting close builds its anger, read from the game's own settings.\nThe circle stays the same colour and size the whole time - same look in missions and in the Psykhanium. It is removed once the daemonhost wakes.",
        ["zh-cn"] = "开：恶魔宿主一出现就画出「靠近会积累怒气」的紫色范围圈，数值直接读游戏设置表。\n圈全程不变色不变径——多人对局和灵能室里长得一模一样。宿主彻底醒来后圈撤掉。",
    },
    circle_color_daemonhost = {
        en = "Daemonhost circle color (R/G/B)",
        ["zh-cn"] = "宿主唤醒圈颜色（R/G/B 拉条）",
    },
    circle_color_daemonhost_tooltip = {
        en = "Colour of the wake-range circle. Default violet.",
        ["zh-cn"] = "唤醒范围圈的颜色，默认紫罗兰。",
    },
    circle_daemonhost_aura = {
        en = "Daemonhost corruption-aura circle",
        ["zh-cn"] = "宿主腐蚀光环圈",
    },
    circle_daemonhost_aura_tooltip = {
        en = "ON: a circle marks the corruption aura around the daemonhost - standing inside it corrupts you. The radius is dug out of the game's buff code itself, not guessed.\nWhen the daemonhost wakes up, this circle switches to the danger colour below, so you can tell at a glance it is now hunting.",
        ["zh-cn"] = "开：宿主周身的腐蚀光环画圈——站在里面会被腐蚀。半径取自游戏自己的数值，与游戏内实际范围一致。\n宿主醒来后这个圈会切换成下面的危险色，一眼看出它已经开始猎杀。",
    },
    circle_color_daemonhost_aura = {
        en = "Aura circle color - calm (R/G/B)",
        ["zh-cn"] = "光环圈颜色·平时（R/G/B 拉条）",
    },
    circle_color_daemonhost_aura_tooltip = {
        en = "Aura colour while the daemonhost is still dormant.",
        ["zh-cn"] = "宿主还在沉睡时的光环颜色。",
    },
    circle_color_daemonhost_awake = {
        en = "Aura circle color - awake (R/G/B)",
        ["zh-cn"] = "光环圈颜色·醒来（R/G/B 拉条）",
    },
    circle_color_daemonhost_awake_tooltip = {
        en = "The aura switches to this colour the moment the daemonhost wakes. Default red - make it scream danger.",
        ["zh-cn"] = "宿主醒来的那一刻光环切换成这个颜色。默认红色——就该一眼吓人。",
    },
    circle_poxburster = {
        en = "Poxburster blast circle",
        ["zh-cn"] = "自爆怪爆炸范围圈",
    },
    circle_poxburster_tooltip = {
        en = "ON: every poxburster gets a circle showing its real blast radius, from the moment it spawns until it dies.\nThe radius is read from the game's own explosion template, not a guess.",
        ["zh-cn"] = "开：自爆怪一出现就画出它真实的爆炸范围，直到它死掉。\n半径直接读游戏自己的爆炸模板，与游戏内实际范围一致。",
    },
    circle_color_poxburster = {
        en = "Poxburster circle color (R/G/B)",
        ["zh-cn"] = "自爆怪圈颜色（R/G/B 拉条）",
    },
    circle_color_poxburster_tooltip = {
        en = "Colour of the poxburster circle. Default red.",
        ["zh-cn"] = "自爆怪范围圈的颜色，默认红色。",
    },
    circle_barrel_explosive = {
        en = "Explosive barrel blast circle",
        ["zh-cn"] = "爆炸桶爆炸范围圈",
    },
    circle_barrel_explosive_tooltip = {
        en = "ON: when an explosive barrel is set off, a circle shows its real blast radius until it goes up.\nThe radius is read from the game's own explosion template, not a guess, so it stays correct if the game rebalances it.\nThe circle only appears once the barrel is lit - drawing every barrel all the time would clutter the screen and cost frames.",
        ["zh-cn"] = "开：爆炸桶被点燃后，画出它真实的爆炸半径，直到它炸掉。\n半径直接读游戏自己的爆炸模板，官方以后调数值，圈会跟着变。\n只在点燃后才出现——一直画的话一张图几十个桶全是圈，既刷屏又掉帧。",
    },
    circle_color_barrel_explosive = {
        en = "Explosive barrel circle color (R/G/B)",
        ["zh-cn"] = "爆炸桶圈颜色（R/G/B 拉条）",
    },
    circle_color_barrel_explosive_tooltip = {
        en = "Colour of the explosive barrel circle. Default orange.",
        ["zh-cn"] = "爆炸桶范围圈的颜色，默认橙色。",
    },
    circle_barrel_fire = {
        en = "Fire barrel blast circle",
        ["zh-cn"] = "燃烧桶范围圈",
    },
    circle_barrel_fire_tooltip = {
        en = "ON: when a fire barrel is set off, a circle shows its real blast radius until it goes up.\nSame as the explosive barrel: radius comes from the game's own explosion template, and the circle only appears once the barrel is lit.",
        ["zh-cn"] = "开：燃烧桶被点燃后，画出它真实的爆炸半径，直到它炸掉。\n和爆炸桶同理：半径读游戏自己的爆炸模板，且只在点燃后才出现。",
    },
    circle_color_barrel_fire = {
        en = "Fire barrel circle color (R/G/B)",
        ["zh-cn"] = "燃烧桶圈颜色（R/G/B 拉条）",
    },
    circle_color_barrel_fire_tooltip = {
        en = "Colour of the fire barrel circle. Default red-orange.",
        ["zh-cn"] = "燃烧桶范围圈的颜色，默认橙红。",
    },
    circle_fire = {
        en = "Fire range circle",
        ["zh-cn"] = "火焰范围圈",
    },
    circle_fire_tooltip = {
        en = "ON: fire grenade liquid zones get a flat orange circle showing the actual burn radius.\nTo see ONLY the circle, also turn OFF 'Fire grenade burst flames' in the Fire group.\nOFF: no circle is drawn; fire visuals follow the Fire group toggles.",
        ["zh-cn"] = "开：火雷的燃烧液体区额外画一个橙色平面圈，标出实际燃烧范围。\n想只看圈不看火焰，请同时把「火焰」分组里的「燃烧弹爆开的动画火焰」关掉。\n关：不画圈；火焰视觉由「火焰」分组开关控制。",
    },
    circle_gas = {
        en = "Toxic gas range circle",
        ["zh-cn"] = "毒气范围圈",
    },
    circle_gas_tooltip = {
        en = "ON: cultist grenadier gas clouds and toxic mine (twin grenade) poison clouds are replaced by a flat green circle showing the actual radius; cloud VFX removed while ON.\nA landed toxic mine also gets a small 3m warning circle for as long as the mine exists — mine triggers/expires, circle goes; then the poison cloud circle takes over until the gas disperses.\nOFF: normal gas visuals.",
        ["zh-cn"] = "开：邪教徒掷弹兵的毒气云、独立毒雷（双子雷）爆出的毒云，都改为绿色平面圈标出实际范围；开启期间云雾视觉被去掉。\n毒雷落地未爆期间也会在雷位画 3 米预警圈，雷存在多久圈就存在多久——雷爆 / 被清理圈即撤，随后由毒云圈接管直到毒气散尽。\n关：恢复正常毒气。",
    },
    circle_rotten = {
        en = "Rotten armor range circle",
        ["zh-cn"] = "绿豆汤范围圈",
    },
    circle_rotten_tooltip = {
        en = "ON: rotten armor (green goo) pools are replaced by a flat green circle; goo VFX removed while ON.\nOFF: normal goo visuals.",
        ["zh-cn"] = "开：腐化甲的绿豆汤（绿色粘液）改为绿色平面圈标出范围；开启期间粘液视觉被去掉。\n关：恢复正常粘液。",
    },
    circle_tox = {
        en = "Tox range circles (grenade + leaking tanks)",
        ["zh-cn"] = "毒素范围圈（毒气雷 + 泄漏毒罐）",
    },
    circle_tox_tooltip = {
        en = "ON: tox zones are marked with a flat yellow circle - broker tox grenades, plus leaking scenery tanks (drug lab / filtration) whose goo damages you but had no marker before.\nOFF: normal visuals.",
        ["zh-cn"] = "开：毒素区域用黄色平面圈标出——毒气雷，以及场景里泄漏的毒罐（毒品实验室罐 / 过滤罐），后者的黏液会掉血但此前没有任何标记。\n关：恢复正常视觉。",
    },
    circle_corruption = {
        en = "Havoc corruption circle",
        ["zh-cn"] = "浩劫腐化液范围圈",
    },
    circle_corruption_tooltip = {
        en = "ON: havoc modifier corruption liquid pools are replaced by a flat purple circle; liquid VFX removed while ON.\nOFF: normal visuals.",
        ["zh-cn"] = "开：浩劫词条的腐化液（踩上受腐化伤害的绿色液体）改为紫色平面圈；开启期间液体视觉被去掉。\n关：恢复正常视觉。",
    },
-- ============================ 圈颜色（RGB 拉条） ============================
-- RGB 三通道拉条的共用标题（v2.6.1：v2.6.0 把拉条 title 写成 setting_id
-- 变量名直接显示，改为共用本地化键）
    rgb_red_title   = { en = "Red (R)",   ["zh-cn"] = "红 (R)" },
    rgb_green_title = { en = "Green (G)", ["zh-cn"] = "绿 (G)" },
    rgb_blue_title  = { en = "Blue (B)",  ["zh-cn"] = "蓝 (B)" },
    circle_color_smoke = {
        en = "Smoke circle color (R/G/B)",
        ["zh-cn"] = "烟雾圈颜色（R/G/B 拉条）",
    },
    circle_color_smoke_tooltip = {
        en = "Smoke grenade circle color as three RGB sliders (0-255). Default 158/158/153 (gray-white). To stand out on yellow maps, raise blue for a cool gray.",
        ["zh-cn"] = "烟雾弹范围圈颜色，R/G/B 三条拉条（0-255）。默认 158/158/153（灰白）。黄色地图上想更醒目，把 B 拉高调成冷灰。",
    },
    circle_color_shield = {
        en = "Shield circle color (R/G/B)",
        ["zh-cn"] = "盾圈颜色（R/G/B 拉条）",
    },
    circle_color_shield_tooltip = {
        en = "Bubble-shield circle color as three RGB sliders (0-255). Default 51/115/255 (blue).",
        ["zh-cn"] = "圆盾范围圈颜色，R/G/B 三条拉条（0-255）。默认 51/115/255（蓝）。",
    },
    circle_color_flamer = {
        en = "Flamer ground fire circle color (R/G/B)",
        ["zh-cn"] = "火兵地面火圈颜色（R/G/B 拉条）",
    },
    circle_color_flamer_tooltip = {
        en = "Flamer ground fire circle color as three RGB sliders (0-255). Default 255/46/31 (red).",
        ["zh-cn"] = "火兵地面火圈颜色，R/G/B 三条拉条（0-255）。默认 255/46/31（红）。",
    },
    circle_color_fire = {
        en = "Enemy fire circle color (R/G/B)",
        ["zh-cn"] = "敌方火雷圈颜色（R/G/B 拉条）",
    },
    circle_color_fire_tooltip = {
        en = "Enemy grenadier fire-grenade circle color as three RGB sliders (0-255). Default 255/46/31 (red). Your own fire grenades use a separate color (yellow by default).",
        ["zh-cn"] = "敌方掷弹兵火雷范围圈颜色，R/G/B 三条拉条（0-255）。默认 255/46/31（红）。你自己的火雷圈另有独立颜色（默认黄）。",
    },
    circle_color_gas = {
        en = "Toxic gas circle color (R/G/B)",
        ["zh-cn"] = "毒气圈颜色（R/G/B 拉条）",
    },
    circle_color_gas_tooltip = {
        en = "Cultist gas circle color as three RGB sliders (0-255). Default 31/230/51 (green).",
        ["zh-cn"] = "邪教徒毒气范围圈颜色，R/G/B 三条拉条（0-255）。默认 31/230/51（绿）。",
    },
    circle_color_rotten = {
        en = "Goo pool circle color (R/G/B)",
        ["zh-cn"] = "绿豆汤圈颜色（R/G/B 拉条）",
    },
    circle_color_rotten_tooltip = {
        en = "Rotten armor goo pool circle color as three RGB sliders (0-255). Default 77/204/64 (green).",
        ["zh-cn"] = "腐化甲绿豆汤范围圈颜色，R/G/B 三条拉条（0-255）。默认 77/204/64（绿）。",
    },
    circle_color_tox = {
        en = "Tox grenade circle color (R/G/B)",
        ["zh-cn"] = "毒气雷圈颜色（R/G/B 拉条）",
    },
    circle_color_tox_tooltip = {
        en = "Broker tox grenade circle color as three RGB sliders (0-255). Default 255/217/0 (yellow). On yellow maps lower G and raise B for magenta, which reads better.",
        ["zh-cn"] = "毒气雷范围圈颜色，R/G/B 三条拉条（0-255）。默认 255/217/0（黄）。黄色地图上把 G 拉低、B 拉高成品红，更醒目。",
    },
    circle_color_corruption = {
        en = "Corruption liquid circle color (R/G/B)",
        ["zh-cn"] = "腐化液圈颜色（R/G/B 拉条）",
    },
    circle_color_corruption_tooltip = {
        en = "Havoc corruption liquid circle color as three RGB sliders (0-255). Default 153/51/217 (purple).",
        ["zh-cn"] = "浩劫腐化液范围圈颜色，R/G/B 三条拉条（0-255）。默认 153/51/217（紫）。",
    },
    circle_color_fire_player = {
        en = "YOUR fire grenade circle color (R/G/B)",
        ["zh-cn"] = "玩家火雷圈颜色（自己的，R/G/B 拉条）",
    },
    circle_color_fire_player_tooltip = {
        en = "Circle color for fire grenades thrown by PLAYERS (you / teammates), as three RGB sliders (0-255).\nKept separate from the enemy fire-grenade circle so you can tell whose fire it is at a glance. Default 255/217/0 (yellow). On yellow maps, try magenta (raise B) or cyan (raise G+B) so it does not blend into the ground.",
        ["zh-cn"] = "玩家（你 / 队友）扔出的火雷范围圈颜色，R/G/B 三条拉条（0-255）。\n与敌人火雷圈分开设置，一眼分清火是谁扔的。默认 255/217/0（黄）。黄色地图上黄圈易融背景，建议改成品红（拉高 B）或青（拉高 G+B）。",
    },

}

return _loc
