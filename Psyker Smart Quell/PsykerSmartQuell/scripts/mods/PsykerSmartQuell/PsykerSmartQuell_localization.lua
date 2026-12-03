-- PsykerSmartQuell v1.0.14 灵能者智能散热
-- 原作者 Kevinna（Warp God，与 CrazyMonkey 合作）；整合与优化 josef0464
-- 反馈：Discord https://discord.gg/XQHduCapd  QQ 群 611624374
return {
    mod_name = { en = "{#color(32,178,170)}\xEE\x80\xA4灵能者智能散热\xEE\x80\xA4{#reset()}", ["zh-cn"] = "{#color(32,178,170)}\xEE\x80\xA4灵能者智能散热\xEE\x80\xA4{#reset()}" },
    mod_description = {
        en = "Smart quelling for psykers, plus Poxburster protection.\nAuthor: Bilibili / Douyin josef0464",
        ["zh-cn"] = "灵能者智能散热，兼防自爆。\n作者：B站、抖音 josef0464",
    },
    grp_explosion = { en = "防自爆", ["zh-cn"] = "防自爆" },
    grp_staff = { en = "火杖智能散热", ["zh-cn"] = "火杖智能散热" },
    grp_auto = { en = "散热", ["zh-cn"] = "散热" },
    grp_cond = { en = "散热条件", ["zh-cn"] = "散热条件" },
    grp_ability = { en = "自动技能", ["zh-cn"] = "自动技能" },
    grp_debug = { en = "诊断", ["zh-cn"] = "诊断" },
    prevent_explosion_enable = { en = "防自爆（紧急停火）", ["zh-cn"] = "防自爆（紧急停火）" },
    prevent_explosion_enable_description = {
        en = "到防自爆线就停火并散热；一直降不下来会定期放行一次。",
        ["zh-cn"] = "到防自爆线就停火并散热；一直降不下来会定期放行一次。",
    },
    auto_quell = { en = "自动散热", ["zh-cn"] = "自动散热" },
    auto_quell_description = {
        en = "所有会涨热量的武器（法杖、灵能剑、巨剑、决斗剑、闪击等），温度到线就散热。",
        ["zh-cn"] = "所有会涨热量的武器（法杖、灵能剑、巨剑、决斗剑、闪击等），温度到线就散热。",
    },
    auto_quell_threshold = { en = "自动散热线", ["zh-cn"] = "自动散热线" },
    auto_quell_threshold_description = {
        en = "危机值到这条线开始散热。",
        ["zh-cn"] = "危机值到这条线开始散热。",
    },
    vent_hold = { en = "散热时长（秒）", ["zh-cn"] = "散热时长（秒）" },
    vent_hold_description = {
        en = "大于 0：每次散热固定按住这么久（只保留 5%% 硬线）；等于 0：按「危机值不低于」自动停。",
        ["zh-cn"] = "大于 0：每次散热固定按住这么久（只保留 5%% 硬线）；等于 0：按「危机值不低于」自动停。",
    },
    vent_ignore_floor = { en = "极限散热（无视下限）", ["zh-cn"] = "极限散热（无视下限）" },
    vent_ignore_floor_description = {
        en = "开启后散热时长内不受「危机值不低于」限制，只保留 5%% 硬安全线。默认关。",
        ["zh-cn"] = "开启后散热时长内不受「危机值不低于」限制，只保留 5%% 硬安全线。默认关。",
    },
    smart_staff = { en = "火杖喷完再散热", ["zh-cn"] = "火杖喷完再散热" },
    smart_staff_description = {
        en = "下一发装不下才散热，不掐断火。",
        ["zh-cn"] = "下一发装不下才散热，不掐断火。",
    },
    floor = { en = "危机值不低于", ["zh-cn"] = "危机值不低于" },
    floor_description = {
        en = "散热不会散到这条线以下。",
        ["zh-cn"] = "散热不会散到这条线以下。",
    },
    ceiling = { en = "上限", ["zh-cn"] = "上限" },
    ceiling_description = {
        en = "火杖一轮涨多少的判定上限。",
        ["zh-cn"] = "火杖一轮涨多少的判定上限。",
    },
    emergency = { en = "防自爆线", ["zh-cn"] = "防自爆线" },
    emergency_description = {
        en = "到这条线就停火并散热，防止自爆。",
        ["zh-cn"] = "到这条线就停火并散热，防止自爆。",
    },
    run_no_vent = { en = "冲刺时不散热", ["zh-cn"] = "冲刺时不散热" },
    run_no_vent_description = {
        en = "方便跑出火圈。滑铲中照样散热。",
        ["zh-cn"] = "方便跑出火圈。滑铲中照样散热。",
    },
    hit_no_vent = { en = "挨打时不散热", ["zh-cn"] = "挨打时不散热" },
    hit_no_vent_description = {
        en = "火里完全不散热；毒气里每次散热一直散到「危机值不低于」。",
        ["zh-cn"] = "火里完全不散热；毒气里每次散热一直散到「危机值不低于」。",
    },
    fortress_no_vent = { en = "凝视时不散热", ["zh-cn"] = "凝视时不散热" },
    fortress_no_vent_description = {
        en = "占卜师的凝视和亚空间解放期间不会自爆，让危机值顶满。",
        ["zh-cn"] = "占卜师的凝视和亚空间解放期间不会自爆，让危机值顶满。",
    },
    unbound_end_vent = { en = "亚空间解放结束前散热", ["zh-cn"] = "亚空间解放结束前散热" },
    unbound_end_vent_description = {
        en = "结束前这么多秒停火散热。0 = 不散。",
        ["zh-cn"] = "结束前这么多秒停火散热。0 = 不散。",
    },
    auto_gaze_enable = { en = "自动开启凝视大招", ["zh-cn"] = "自动开启凝视大招" },
    auto_gaze_enable_description = {
        en = "点亚空间解放时，冷却好了自动开凝视。",
        ["zh-cn"] = "点亚空间解放时，冷却好了自动开凝视。",
    },
    auto_vent_enable = { en = "自动刺耳尖啸", ["zh-cn"] = "自动刺耳尖啸" },
    auto_vent_enable_description = {
        en = "热量到防自爆线时自动放刺耳尖啸。",
        ["zh-cn"] = "热量到防自爆线时自动放刺耳尖啸。",
    },
    debug_log = { en = "写诊断日志", ["zh-cn"] = "写诊断日志" },
    debug_log_description = {
        en = "出问题时把最新日志发给作者。",
        ["zh-cn"] = "出问题时把最新日志发给作者。",
    },
}
