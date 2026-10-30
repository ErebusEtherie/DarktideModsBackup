local mod = get_mod("smart_talent_tree_manager")

return {
    mod_name = {
        en = "Smart Talent Tree Manager",
        ru = "Умный менеджер талантов",
        zh = "智能天赋树管理器",
    },
    mod_description = {
        en = "Visual talent tree enhancer with real-time stat simulation, search/filter, and graphical build analysis.",
        ru = "Визуальный улучшитель дерева талантов с реалтайм-симуляцией статов, поиском/фильтрами и графическим анализом билдов.",
        zh = "可视化天赋树增强器，支持实时属性模拟、搜索/过滤和图形化配置分析。",
    },
    font_type = {
        en = "Font",
        ru = "Шрифт",
        zh = "字体",
    },
    font_size = {
        en = "Font Size Override",
        ru = "Размер шрифта",
        zh = "字体大小",
    },
    ui_opacity = {
        en = "Text Opacity",
        ru = "Прозрачность текста",
        zh = "文字透明度",
    },
    debug_enabled = {
        en = "Debug Logger",
        ru = "Отладочные логи",
        zh = "调试日志",
    },
    panel_opacity = {
        en = "Panel Opacity",
        ru = "Прозрачность панели",
        zh = "面板透明度",
    },
    compact_mode = {
        en = "Compact Mode",
        ru = "Компактный режим",
        zh = "紧凑模式",
    },
    -- Settings tooltips
    sttm_debug_logger_tooltip = {
        en = "Enable debug logging in console",
        ru = "Включить отладочные логи в консоль",
        zh = "在控制台启用调试日志",
    },
    sttm_font_type_tooltip = {
        en = "Font used in STTM overlay",
        ru = "Шрифт оверлея",
        zh = "叠加层使用的字体",
    },
    sttm_font_size_tooltip = {
        en = "Override font size (0 = use default for each element)",
        ru = "Переопределить размер шрифта (0 = размер по умолчанию)",
        zh = "覆盖字体大小（0 = 使用默认大小）",
    },
    sttm_ui_opacity_tooltip = {
        en = "Overlay text opacity multiplier",
        ru = "Непрозрачность текста оверлея",
        zh = "叠加层文字透明度倍数",
    },
    sttm_panel_opacity_tooltip = {
        en = "Overlay panel background opacity",
        ru = "Непрозрачность фона панели",
        zh = "叠加层面板背景透明度",
    },
    sttm_compact_mode_tooltip = {
        en = "Start overlay in compact mode (remembered)",
        ru = "Запускать оверлей в компактном режиме (запоминается)",
        zh = "以紧凑模式启动叠加层（记忆）",
    },
    -- Font options
    font_machine_medium = {
        en = "Machine Medium (default)",
        ru = "Machine Medium (по умолчанию)",
        zh = "Machine Medium（默认）",
    },
    font_friz_quadrata = {
        en = "Friz Quadrata",
        ru = "Friz Quadrata",
        zh = "Friz Quadrata",
    },
    font_friz_quadrata_regular = {
        en = "Friz Quadrata Regular",
        ru = "Friz Quadrata Regular",
        zh = "Friz Quadrata Regular",
    },
    font_rexlia = {
        en = "Rexlia",
        ru = "Rexlia",
        zh = "Rexlia",
    },
    font_arial = {
        en = "Arial",
        ru = "Arial",
        zh = "Arial",
    },
    font_proxima_nova_bold = {
        en = "Proxima Nova Bold",
        ru = "Proxima Nova Bold",
        zh = "Proxima Nova Bold",
    },
    font_proxima_nova_medium = {
        en = "Proxima Nova Medium",
        ru = "Proxima Nova Medium",
        zh = "Proxima Nova Medium",
    },
    font_proxima_nova_light = {
        en = "Proxima Nova Light",
        ru = "Proxima Nova Light",
        zh = "Proxima Nova Light",
    },
    font_proxima_nova_regular = {
        en = "Proxima Nova Regular",
        ru = "Proxima Nova Regular",
        zh = "Proxima Nova Regular",
    },
    font_itc_novarese_medium = {
        en = "ITC Novarese Medium",
        ru = "ITC Novarese Medium",
        zh = "ITC Novarese Medium",
    },
    font_itc_novarese_bold = {
        en = "ITC Novarese Bold",
        ru = "ITC Novarese Bold",
        zh = "ITC Novarese Bold",
    },
    -- Search
    search_placeholder = {
        en = "Search talents...",
        ru = "Поиск талантов...",
        zh = "搜索天赋...",
    },
    search_filter_tier = {
        en = "Tier",
        ru = "Уровень",
        zh = "等级",
    },
    search_filter_type = {
        en = "Type",
        ru = "Тип",
        zh = "类型",
    },
    search_filter_stats = {
        en = "Stats",
        ru = "Статы",
        zh = "属性",
    },
    search_no_results = {
        en = "No talents found",
        ru = "Таланты не найдены",
        zh = "未找到天赋",
    },
    -- Stat Simulator
    stat_simulator_title = {
        en = "Stat Simulator",
        ru = "Симулятор статов",
        zh = "属性模拟器",
    },
    stat_simulator_active = {
        en = "SIMULATION ACTIVE",
        ru = "СИМУЛЯЦИЯ АКТИВНА",
        zh = "模拟已激活",
    },
    stat_simulator_start = {
        en = "Start Simulation",
        ru = "Начать симуляцию",
        zh = "开始模拟",
    },
    stat_simulator_stop = {
        en = "Stop Simulation",
        ru = "Остановить симуляцию",
        zh = "停止模拟",
    },
    stat_simulator_apply = {
        en = "Apply Simulation",
        ru = "Применить симуляцию",
        zh = "应用模拟",
    },
    stat_health = {
        en = "Health",
        ru = "Здоровье",
        zh = "生命值",
    },
    stat_toughness = {
        en = "Toughness",
        ru = "Стойкость",
        zh = "韧性",
    },
    stat_toughness_regen = {
        en = "Toughness Regen",
        ru = "Восст. стойкости",
        zh = "韧性恢复",
    },
    stat_cooldown_reduction = {
        en = "Cooldown Reduction",
        ru = "Сокр. перезарядки",
        zh = "冷却缩减",
    },
    stat_power = {
        en = "Power",
        ru = "Сила",
        zh = "力量",
    },
    stat_crit_chance = {
        en = "Crit Chance",
        ru = "Шанс крита",
        zh = "暴击率",
    },
    stat_movement_speed = {
        en = "Movement Speed",
        ru = "Скорость",
        zh = "移动速度",
    },
    stat_damage_reduction = {
        en = "Damage Reduction",
        ru = "Сниж. урона",
        zh = "伤害减免",
    },
    -- Blitz Swapper
    blitz_swap_title = {
        en = "Blitz Swap",
        ru = "Смена блица",
        zh = "切换技能",
    },
    blitz_swap_confirm = {
        en = "Swap to: %s",
        ru = "Сменить на: %s",
        zh = "切换至: %s",
    },
    blitz_swap_operations = {
        en = "Operations needed: %d remove, %d add",
        ru = "Операций: %d удалить, %d добавить",
        zh = "需要操作: %d 删除, %d 添加",
    },
    blitz_swap_success = {
        en = "Blitz swap completed!",
        ru = "Смена блица выполнена!",
        zh = "技能切换完成!",
    },
    -- Build Diff
    build_diff_title = {
        en = "Build Diff",
        ru = "Разница билдов",
        zh = "配置差异",
    },
    build_diff_add = {
        en = "Add",
        ru = "Добавить",
        zh = "添加",
    },
    build_diff_remove = {
        en = "Remove",
        ru = "Удалить",
        zh = "移除",
    },
    -- Build History
    build_history_title = {
        en = "Build History",
        ru = "История билдов",
        zh = "配置历史",
    },
    build_history_undo = {
        en = "Undo",
        ru = "Отменить",
        zh = "撤销",
    },
    build_history_redo = {
        en = "Redo",
        ru = "Повторить",
        zh = "重做",
    },
    -- Synergies
    synergy_title = {
        en = "Active Synergies",
        ru = "Активные синергии",
        zh = "激活的协同",
    },
    synergy_none = {
        en = "No active synergies",
        ru = "Нет активных синергий",
        zh = "没有激活的协同",
    },
    synergy_count = {
        en = "%d synergy active",
        ru = "%d синергия активна",
        zh = "%d 个协同激活",
    },
    -- Tooltip Talent Types
    tooltip_type_blitz = {
        en = "Blitz",
        ru = "Блиц",
        zh = "技能",
    },
    tooltip_type_aura = {
        en = "Aura",
        ru = "Аура",
        zh = "光环",
    },
    tooltip_type_keystone = {
        en = "Keystone",
        ru = "Кистоун",
        zh = "核心",
    },
    tooltip_type_normal = {
        en = "Talent",
        ru = "Талант",
        zh = "天赋",
    },
    -- Validation Errors
    error_missing_prerequisite = {
        en = "Missing prerequisite: %s",
        ru = "Отсутствует требование: %s",
        zh = "缺少前置条件: %s",
    },
    error_not_enough_points = {
        en = "Not enough talent points (need %d, have %d)",
        ru = "Недостаточно очков талантов (нужно %d, есть %d)",
        zh = "天赋点不足 (需要 %d, 拥有 %d)",
    },
    error_invalid_build = {
        en = "Invalid build configuration",
        ru = "Неверная конфигурация билда",
        zh = "无效的配置",
    },
    -- Patch Impact
    patch_impact_title = {
        en = "Patch Impact Report",
        ru = "Отчёт о влиянии патча",
        zh = "补丁影响报告",
    },
    patch_impact_none = {
        en = "No changes detected",
        ru = "Изменений не обнаружено",
        zh = "未检测到变更",
    },
    patch_impact_changed = {
        en = "Talent changed: %s - %s",
        ru = "Талант изменён: %s - %s",
        zh = "天赋变更: %s - %s",
    },
}