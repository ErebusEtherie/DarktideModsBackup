local mod = get_mod("darktide-lua-gambits")

local loc = {
    mod_name = {
        en = "Priority Target Auto-Aim",
        ru = "Автонаведение на приоритетные цели",
        de = "Automatisches Zielen auf Prioritätsziele"
    },
    mod_description = {
        en = "Automatically aims at priority special enemies when right-clicking or using a custom keybind. Includes optional triggerbot.",
        ru = "Автоматически наводится на приоритетных особых врагов при нажатии ПКМ или пользовательской клавиши. Включает опциональный триггербот.",
        de = "Zielt automatisch auf priorisierte Spezialgegner beim Rechtsklick oder mit einer benutzerdefinierten Taste. Enthält optionalen Triggerbot."
    },

    -- Priority Levels (0 = Off, 1–15 = numeric priority; higher wins)
    Off   = { en = "Off", ru = "Выкл", de = "Aus" },
    ["1"]  = { en = "1"  },
    ["2"]  = { en = "2"  },
    ["3"]  = { en = "3"  },
    ["4"]  = { en = "4"  },
    ["5"]  = { en = "5"  },
    ["6"]  = { en = "6"  },
    ["7"]  = { en = "7"  },
    ["8"]  = { en = "8"  },
    ["9"]  = { en = "9"  },
    ["10"] = { en = "10" },
    ["11"] = { en = "11" },
    ["12"] = { en = "12" },
    ["13"] = { en = "13" },
    ["14"] = { en = "14" },
    ["15"] = { en = "15" },
    
    -- General Settings
    general_settings = {
        en = "General Settings",
        ru = "Общие настройки",
        de = "Allgemeine Einstellungen"
    },
    enable_fov_check = {
        en = "Enable Field of View Check",
        ru = "Включить проверку поля зрения",
        de = "Sichtfeldprüfung aktivieren"
    },
    enable_fov_check_description = {
        en = "Only target enemies within your field of view cone",
        ru = "Наводиться только на врагов в пределах вашего поля зрения",
        de = "Nur Gegner im Sichtfeldkegel anvisieren"
    },
    fov_angle = {
        en = "Field of View Angle",
        ru = "Угол поля зрения",
        de = "Sichtfeldwinkel"
    },
    fov_angle_description = {
        en = "Angle in degrees for field of view targeting (10-360)",
        ru = "Угол в градусах для наведения по полю зрения (10–360)",
        de = "Winkel in Grad für das Sichtfeld-Zielen (10–360)"
    },
    enable_hard_lock = {
        en = "Hard Lock Target"
    },
    enable_hard_lock_description = {
        en = "Once aim priority locks onto an enemy, stay on it until it dies or you lose line of sight entirely -- ignores whether a higher-priority enemy becomes visible in the meantime. Off by default (soft-lock: always re-evaluates and can switch to a better target each frame)."
    },
    use_custom_aim_key = {
        en = "Use Custom Aim Key",
        ru = "Использовать пользовательскую клавишу прицеливания",
        de = "Benutzerdefinierte Zieltaste verwenden"
    },
    use_custom_aim_key_description = {
        en = "Enable to use a custom keybind instead of right mouse button",
        ru = "Включите, чтобы использовать пользовательскую клавишу вместо правой кнопки мыши",
        de = "Aktivieren, um eine benutzerdefinierte Taste statt der rechten Maustaste zu verwenden"
    },
    use_custom_aim_key_2 = {
        en = "Use Custom Aim Key (2nd)"
    },
    use_custom_aim_key_2_description = {
        en = "An additional, independent aim key -- either this or the one above will activate aiming. Useful if you want a different key for specific weapons rather than replacing the first one."
    },
    aim_key = {
        en = "Custom Aim Key",
        ru = "Пользовательская клавиша прицеливания",
        de = "Benutzerdefinierte Zieltaste"
    },
    aim_key_description = {
        en = "Key to activate auto-aim (only if custom key is enabled)",
        ru = "Клавиша для активации автонаведения (только если включена пользовательская клавиша)",
        de = "Taste zum Aktivieren des Auto-Zielens (nur wenn benutzerdefinierte Taste aktiviert ist)"
    },
    use_mouse2_fallback = {
        en = "Use Mouse2 (Right Click).",
        ru = "Использовать Mouse2 (ПКМ).",
        de = "Mouse2 (Rechtsklick) verwenden."
    },
    use_mouse2_fallback_description = {
        en = "If enabled, auto-aim will trigger when holding Mouse2 (right click). If disabled, uses custom keybind.",
        ru = "Если включено, автонаведение активируется при удержании ПКМ. Если выключено — используется пользовательская клавиша.",
        de = "Wenn aktiviert, wird Auto-Zielen beim Halten von Mouse2 (Rechtsklick) ausgelöst. Wenn deaktiviert, wird die benutzerdefinierte Taste verwendet."
    },
    disable_when_teammates_are_dead = {
        en = "Disable auto-aim When Teammates Are Dead",
        ru = "Отключить автонаведение, когда товарищи по команде мертвы",
        de = "Auto-Zielen deaktivieren, wenn Teammitglieder tot sind"
    },
    disable_when_teammates_are_dead_description = {
        en = "If enabled, auto-aim will be disabled when any teammate is dead.",
        ru = "Если включено, автонаведение будет отключено, когда любой товарищ по команде мёртв или связан.",
        de = "Wenn aktiviert, wird das Auto-Zielen deaktiviert, wenn ein Teammitglied tot ist."
    },

    -- Smooth Aim Settings
    enable_smooth_aim = {
        en = "Enable Smooth Aim",
        ru = "Включить плавное наведение",
        de = "Sanftes Zielen aktivieren"
    },
    enable_smooth_aim_description = {
        en = "Smoothly interpolates aim towards the target instead of snapping instantly.",
        ru = "Плавно перемещает прицел к цели вместо мгновенного захвата.",
        de = "Zielt sanft auf das Ziel statt sofort einzurasten."
    },
    smooth_aim_speed = {
        en = "Smooth Aim Speed",
        ru = "Скорость плавного наведения",
        de = "Geschwindigkeit des sanften Zielens"
    },
    smooth_aim_speed_description = {
        en = "Maximum rotation speed in degrees per second (10 = very slow, 360 = near-instant).",
        ru = "Максимальная скорость поворота в градусах в секунду (10 = очень медленно, 360 = почти мгновенно).",
        de = "Maximale Rotationsgeschwindigkeit in Grad pro Sekunde (10 = sehr langsam, 360 = nahezu sofort)."
    },
    smooth_aim_ease = {
        en = "Smooth Aim Easing",
        ru = "Плавность наведения",
        de = "Weichheit des sanften Zielens"
    },
    smooth_aim_ease_description = {
        en = "How gradually the aim accelerates and slows down. Higher values ease over a wider angle, giving a softer start and a gentler settle onto the target; 1 reaches full speed almost immediately and feels much snappier.",
        ru = "Насколько плавно наведение разгоняется и замедляется. Более высокие значения дают более мягкое начало и плавную остановку на цели; значение 1 почти сразу выходит на полную скорость и ощущается резче.",
        de = "Wie sanft das Zielen beschleunigt und abbremst. Höhere Werte sorgen für einen weicheren Start und ein sanfteres Einpendeln auf das Ziel; 1 erreicht fast sofort die volle Geschwindigkeit und wirkt deutlich direkter."
    },
    smooth_aim_when_teammate_dead = {
        en = "Smooth Aim When Teammate Is Dead",
        ru = "Плавное наведение при гибели союзника",
        de = "Sanftes Zielen bei totem Teamkollegen"
    },
    smooth_aim_when_teammate_dead_description = {
        en = "If enabled, smooth aim activates automatically whenever a teammate dies or is downed, regardless of the Smooth Aim toggle.",
        ru = "Если включено, плавное наведение активируется автоматически, когда союзник погибает или повержен, независимо от переключателя плавного наведения.",
        de = "Wenn aktiviert, wird das sanfte Zielen automatisch aktiviert, wenn ein Teamkollege stirbt oder niedergekämpft wird, unabhängig vom Schalter für sanftes Zielen."
    },
    crosshair_priority = {
        en = "Prioritize Closest to Crosshair",
        ru = "Приоритет ближайшего к прицелу",
        de = "Nächstes zum Fadenkreuz priorisieren"
    },
    crosshair_priority_description = {
        en = "Target the enemy closest to your current crosshair position instead of using the priority score.",
        ru = "Прицеливаться на врага, ближайшего к текущему положению прицела, вместо использования приоритетного счёта.",
        de = "Zielt auf den Feind, der dem aktuellen Fadenkreuz am nächsten ist, anstatt den Prioritätswert zu verwenden."
    },
    prioritize_closest_distance = {
        en = "Prioritize Closest by Distance"
    },
    prioritize_closest_distance_description = {
        en = "Target whichever enemy is physically nearest to you (in meters), instead of using the priority score. If both this and 'Prioritize Closest to Crosshair' are enabled, crosshair proximity takes precedence."
    },
    enable_projectile_lead = {
        en = "Projectile Prediction"
    },
    enable_projectile_lead_description = {
        en = "For weapons that fire a real physical projectile (e.g. the grenade launcher), aim ahead of a moving target based on its current speed and direction, plus the projectile's real flight arc -- gravity AND air drag, simulated directly rather than estimated -- instead of aiming straight at where it is right now. Off by default -- this is new, so it's worth testing rather than trusting blindly."
    },
    projectile_aim_zone = {
        en = "Default Aim Zone (Projectile)"
    },
    projectile_aim_zone_description = {
        en = "Which body part to aim for by default while using a weapon Projectile Prediction is actively adjusting for. Only applies when both Projectile Prediction is enabled AND the current weapon is a detected projectile type -- otherwise the normal built-in targeting logic is used instead (hitscan weapons always use that). Doesn't apply to breeds with their own specific weakspot/torso override."
    },
    projectile_lead_compensation_percent = {
        en = "Lead Compensation (Percent)"
    },
    projectile_lead_compensation_percent_description = {
        en = "Manual fine-tune on top of Projectile Prediction's automatic lead calculation (which already accounts for target speed, projectile flight time, and your current network latency). If shots still land slightly behind fast-moving targets for you, increase this. If they land slightly ahead, decrease it. 0 is the default, unadjusted lead -- most people shouldn't need to touch this."
    },
    prioritize_desperado_highlighted = {
        en = "Prioritize Enhanced Desperado Highlighted Enemies?"
    },
    prioritize_desperado_highlighted_description = {
        en = "While Enhanced Desperado (Focus Stance) is active, it highlights nearby enemies with an outline. If enabled, a highlighted enemy is always targeted over anything else, completely overwriting your normal priority settings -- including breeds you've set to Off. See the Override Duration setting below to control how long this lasts after activation."
    },
    desperado_override_duration = {
        en = "Desperado Override Duration (seconds)"
    },
    desperado_override_duration_description = {
        en = "How long after Enhanced Desperado activates to keep overwriting normal priority for highlighted enemies. After this many seconds, targeting goes back to your normal priority settings even if the ability itself is still active. For reference: each valid kill within the first 20s after activation extends the ability's own duration by 1s; once 20s have elapsed, the amount of time added per kill decreases to 0.2s, and continues decreasing further every 20s. Use that to judge how long it's actually worth keeping highlighted enemies as your priority."
    },
    prioritize_psyker_marked = {
        en = "Prioritize Psyker Marked Targets?"
    },
    prioritize_psyker_marked_description = {
        en = "If a Psyker keystone (e.g. Disrupt Destiny) has currently Marked an enemy, always target it over anything else, completely overwriting your normal priority settings -- including breeds you've set to Off. Unlike Enhanced Desperado, there's no time window here: only one enemy can be Marked at a time, so this simply always follows whichever one currently is. See the setting below to control at what stack count this stops."
    },
    psyker_stop_override_at_stacks = {
        en = "Stop Override at Stack Count"
    },
    psyker_stop_override_at_stacks_description = {
        en = "Once your current Precision stacks reach this number, stop overriding your normal priority for the Marked target. Base cap is 15, or 25 with Perfectionism -- set this to whatever stack count you feel isn't worth chasing the mark past anymore. Set it to 25 (or above your actual cap) to effectively never stop."
    },
    psyker_mark_max_hp_percent = {
        en = "Only Override if Marked Target Below X Percent HP"
    },
    psyker_mark_max_hp_percent_description = {
        en = "Only prioritize the Marked target if its current health is at or below this percentage. Lets you focus whatever's actually attacking you in the heat of battle, only chasing the mark when it's a quick, easy kill. Set to 100 to always chase the mark regardless of its health."
    },
    prioritize_toxined_targets = {
        en = "Prioritize Toxined Targets? (Needle Pistol)"
    },
    prioritize_toxined_targets_description = {
        en = "Hive Scum only, and only while actually holding a Needle Pistol (all three marks) -- swap to any other weapon and normal targeting resumes immediately. While an enemy carries the chem-toxin debuff and is still BELOW the stack threshold, it's targeted over anything else, completely overwriting your normal priority settings including breeds you've set to Off. Once it reaches the threshold it's treated as already dead and skipped entirely, until its stacks decay back below it. Toxin itself is detected via the game's own 'toxin' buff keyword, so it still counts stacks applied by talents or tox grenades -- you just have to be holding the Needle Pistol for the override to act on them."
    },
    toxin_auto_lethal_stacks = {
        en = "...Auto-Calculate Lethal Stacks?"
    },
    toxin_auto_lethal_stacks_description = {
        en = "Instead of one fixed number for every enemy, work out per target how many toxin stacks it actually needs to die, and stop targeting it once it has them. Uses the target's CURRENT health (so an enemy you've already damaged needs fewer) and its armour type -- toxin does 2.5x to unarmoured, 2.0x to Ragers/Mutants, 1.5x to armoured, and only 0.9x to Crushers, Bulwarks and bosses. Tough targets the toxin can't finish on its own are still dropped once they reach the 30-stack cap, since further shots can't add stacks and the Needle Pistol's own impact damage is negligible. Replaces the fixed stack count below entirely while enabled."
    },
    toxin_auto_safety_margin = {
        en = "...Auto Safety Margin (Percent)"
    },
    toxin_auto_safety_margin_description = {
        en = "Extra headroom added to the auto calculation, so it demands slightly more toxin than the bare minimum before giving up on a target. Raise this if enemies are surviving after being abandoned; lower it toward 0 to squeeze out maximum efficiency. Only used when Auto-Calculate Lethal Stacks is on."
    },
    toxin_ignore_at_stacks = {
        en = "Ignore Toxined Target at Stack Count (Manual)"
    },
    toxin_ignore_at_stacks_description = {
        en = "Once a toxined enemy reaches this many stacks, stop targeting it -- the damage over time will finish it, so shots are better spent stacking toxin on something else. It becomes a valid target again as soon as its stacks decay below this number. The game's cap is 30. If EVERY available target is already at or above this threshold, normal targeting resumes so the aimbot never sits idle. The triggerbot also holds fire on enemies at or above this count."
    },
    prioritize_adamant_pounced = {
        en = "Prioritize Cyber-Mastiff's Pounced Target?"
    },
    prioritize_adamant_pounced_description = {
        en = "If your Cyber-Mastiff has an enemy pinned AND that enemy is also tagged by Execution Order, always target it over anything else, completely overwriting your normal priority settings -- including breeds you've set to Off. Only triggers on the specific enemy the dog is currently pouncing, not just any tagged enemy, and clears the moment the pin ends."
    },
    adamant_pounce_override_without_tag = {
        en = "...Even Without Execution Order Tag?"
    },
    adamant_pounce_override_without_tag_description = {
        en = "If enabled, the override above triggers on ANY enemy your Cyber-Mastiff has pinned, whether or not it's tagged by Execution Order -- useful if you don't run that keystone, or just want the dog's current pin prioritized regardless. Has no effect unless the setting above is also enabled."
    },
    psyker_mark_tag_settings = {
        en = "Psyker Marked Target Highlight"
    },
    psyker_mark_tag_settings_description = {
        en = "Draws a customizable box, and optionally the enemy's name, around whichever enemy the Psyker's Disrupt Destiny keystone has currently Marked -- the base game's own mark is a faint blue glow that's easy to lose in a fight."
    },
    psyker_mark_box_enabled = {
        en = "Show Marked Target Box?"
    },
    psyker_mark_box_enabled_description = {
        en = "Draw a box around whichever enemy is currently marked by Disrupt Destiny. Independent from the name tag setting below -- either can be turned off while leaving the other on."
    },
    psyker_mark_box_shape = {
        en = "Box Shape"
    },
    psyker_mark_box_shape_description = {
        en = "Shape of the outline drawn around the marked target. Circle/Oval/Triangle/Diamond are drawn as an outline made of straight segments, same thickness/color/size controls as the rectangle."
    },
    psyker_mark_box_shape_rectangle = {
        en = "Rectangle"
    },
    psyker_mark_box_shape_square = {
        en = "Square"
    },
    psyker_mark_box_shape_circle = {
        en = "Circle"
    },
    psyker_mark_box_shape_oval = {
        en = "Oval"
    },
    psyker_mark_box_shape_triangle = {
        en = "Triangle"
    },
    psyker_mark_box_shape_diamond = {
        en = "Diamond"
    },
    psyker_mark_box_thickness = {
        en = "Box Border Thickness (pixels)"
    },
    psyker_mark_box_thickness_description = {
        en = "How thick the teal box outline drawn around a Psyker's Disrupt Destiny marked target is."
    },
    psyker_mark_box_size = {
        en = "Box Size"
    },
    psyker_mark_box_size_description = {
        en = "Scales the marked-target box up or down around its own center. 1.0 is the box's natural size based on the target's on-screen height."
    },
    psyker_mark_box_color_r = {
        en = "R"
    },
    psyker_mark_box_color_r_description = {
        en = "Red channel of the marked-target box color."
    },
    psyker_mark_box_color_g = {
        en = "G"
    },
    psyker_mark_box_color_g_description = {
        en = "Green channel of the marked-target box color."
    },
    psyker_mark_box_color_b = {
        en = "B"
    },
    psyker_mark_box_color_b_description = {
        en = "Blue channel of the marked-target box color."
    },
    psyker_mark_name_enabled = {
        en = "Show Marked Target Name Tag?"
    },
    psyker_mark_name_enabled_description = {
        en = "Draw the enemy's name above whichever enemy is currently marked by Disrupt Destiny. Independent from the box setting above -- either can be turned off while leaving the other on."
    },
    psyker_mark_name_text_size = {
        en = "Name Tag Text Size"
    },
    psyker_mark_name_text_size_description = {
        en = "Font size of the enemy name label drawn above the marked-target box."
    },
    psyker_mark_name_font_weight = {
        en = "Name Tag Font Thickness (1 = Light, 2 = Medium, 3 = Bold)"
    },
    psyker_mark_name_font_weight_description = {
        en = "How thick/bold the name tag's font is. 1 = Light, 2 = Medium, 3 = Bold."
    },
    psyker_mark_name_color_r = {
        en = "R"
    },
    psyker_mark_name_color_r_description = {
        en = "Red channel of the name tag's text color."
    },
    psyker_mark_name_color_g = {
        en = "G"
    },
    psyker_mark_name_color_g_description = {
        en = "Green channel of the name tag's text color."
    },
    psyker_mark_name_color_b = {
        en = "B"
    },
    psyker_mark_name_color_b_description = {
        en = "Blue channel of the name tag's text color."
    },
    enable_projectile_lead_debug = {
        en = "[Debug] Log Projectile Prediction"
    },
    enable_projectile_lead_debug_description = {
        en = "Temporary: logs the detected weapon's projectile speed/gravity and the exact aim offset being applied, throttled to twice a second. Use this to check whether a specific weapon is even being detected, and how much lead/drop it's actually computing. Safe to leave off."
    },
    gambits_debug_fire_mode = {
        en = "[Debug] Log Weapon Fire-Mode Data"
    },
    gambits_debug_fire_mode_description = {
        en = "Temporary: prints the equipped weapon's raw fire-mode data to chat on your next shot. Used to diagnose new weapons the auto-fire logic misclassifies. Safe to leave off."
    },
    enable_weakspot_debug_scan = {
        en = "[Debug] Scan Enemies for Weakspots"
    },
    enable_weakspot_debug_scan_description = {
        en = "Temporary: scans each new enemy breed you see and prints whether a weakspot actor was found on it, to help extend weakspot-priority aiming to more enemy types. Safe to leave off."
    },
    enable_timing_debug_scan = {
        en = "[Debug] Log Attack Timing Data"
    },
    enable_timing_debug_scan_description = {
        en = "Temporary: for Meatgrinder testing. Logs every enemy attack event plus the exact moment you take damage, so real per-breed timing data can be collected instead of guessing one universal window. Best used one enemy at a time. Safe to leave off."
    },

    -- Triggerbot Settings
    triggerbot_settings = {
        en = "Triggerbot Settings",
        ru = "Настройки триггербота",
        de = "Triggerbot-Einstellungen"
    },
    enable_triggerbot = {
        en = "Enable Triggerbot",
        ru = "Включить триггербот",
        de = "Triggerbot aktivieren"
    },
    enable_triggerbot_description = {
        en = "Automatically fire weapon when conditions are met.",
        ru = "Автоматически стрелять из оружия при выполнении условий.",
        de = "Automatisches Feuern der Waffe, wenn Bedingungen erfüllt sind."
    },
    triggerbot_require_main_weapon = {
        en = "Require Main Weapon"
    },
    triggerbot_require_main_weapon_description = {
        en = "If enabled, the triggerbot (including melee auto-fight) only operates with your main (ranged) weapon equipped. Independent from the aim system's own Require Main Weapon setting. Off by default so melee auto-fight keeps working for anyone already using it."
    },
    triggerbot_use_raycast = {
        en = "Use Raycast Mode",
        ru = "Использовать режим трассировки луча",
        de = "Raycast-Modus verwenden"
    },
    triggerbot_use_raycast_description = {
        en = "If enabled, fires when crosshair is directly on an enemy. If disabled, fires when aimbot has locked onto a target.",
        ru = "Если включено, стреляет, когда прицел наведён прямо на врага. Если выключено — стреляет, когда аимбот захватил цель.",
        de = "Wenn aktiviert, feuert bei direktem Fadenkreuz auf Feind. Wenn deaktiviert, feuert wenn Aimbot ein Ziel erfasst hat."
    },
    triggerbot_keybind = {
        en = "Triggerbot Keybind",
        ru = "Клавиша триггербота",
        de = "Triggerbot-Taste"
    },
    triggerbot_keybind_description = {
        en = "If unbound, triggerbot will activate automatically when enabled.",
        ru = "Если не привязана, триггербот будет активироваться автоматически при включении.",
        de = "Wenn nicht gebunden, aktiviert sich der Triggerbot automatisch, wenn er aktiviert ist."
    },
    triggerbot_keybind_2 = {
        en = "Triggerbot Keybind (2nd)"
    },
    triggerbot_keybind_2_description = {
        en = "An additional, independent triggerbot key -- either this or the one above will activate it. Useful if you want a different key for specific weapons rather than replacing the first one."
    },
    triggerbot_weakspot_only = {
        en = "Weakspot Only",
        ru = "Только слабые места",
        de = "Nur Schwachstellen"
    },
    triggerbot_weakspot_only_description = {
        en = "If enabled, triggerbot will only fire when aiming at enemy weakspots.",
        ru = "Если включено, триггербот будет стрелять только при наведении на слабые места врагов.",
        de = "Wenn aktiviert, feuert der Triggerbot nur beim Zielen auf feindliche Schwachstellen."
    },
    triggerbot_respect_priority = {
        en = "Respect Priority Targets",
        ru = "Учитывать приоритетные цели",
        de = "Prioritätsziele beachten"
    },
    triggerbot_respect_priority_description = {
        en = "If enabled, triggerbot will only fire at enemies marked as priority targets. This only applies to Raycast Mode.",
        ru = "Если включено, триггербот будет стрелять только по врагам, отмеченным как приоритетные цели. Это применимо только к режиму Raycast.",
        de = "Wenn aktiviert, feuert der Triggerbot nur auf als Prioritätsziele markierte Gegner. Dies gilt nur für den Raycast-Modus."
    },
    require_main_weapon = {
        en = "Require Main Weapon",
        ru = "Требовать основное оружие",
        de = "Hauptwaffe erforderlich"
    },
    require_main_weapon_description = {
        en = "If enabled, aimbot will only activate when your main weapon (slot 2) is equipped.",
        ru = "Если включено, аимбот будет активироваться только при экипировке основного оружия (слот 2).",
        de = "Wenn aktiviert, wird der Aimbot nur aktiviert, wenn Ihre Hauptwaffe (Slot 2) ausgerüstet ist."
    },
    enable_spread_compensation = {
        en = "Enable Spread Compensation",
        ru = "Включить компенсацию разброса",
        de = "Streuungskompensation aktivieren"
    },
    enable_spread_compensation_description = {
        en = "If enabled, aim and triggerbot raycast will predict and compensate for weapon spread.",
        ru = "Если включено, прицел и луч триггербота будут предсказывать и компенсировать разброс оружия.",
        de = "Wenn aktiviert, werden Zielen und Triggerbot-Raycast die Waffenstreuung vorhersagen und kompensieren."
    },
    wait_for_crits = {
        en = "Wait for Surgical Crits",
        ru = "Ждать критов (Хирург)",
        de = "Auf Chirurgie-Krit warten"
    },
    wait_for_crits_description = {
        en = "If enabled, triggerbot will hold fire when aiming longer will guarantee a critical hit via the Surgical perk.",
        ru = "Если включено, триггербот удерживает огонь, если дополнительное время прицеливания гарантирует критический удар через перк «Хирург».",
        de = "Wenn aktiviert, hält der Triggerbot das Feuer zurück, wenn längeres Zielen durch den Chirurgie-Perk einen kritischen Treffer garantiert."
    },
    enable_tap_fire = {
        en = "Tap Fire"
    },
    enable_tap_fire_description = {
        en = "If enabled, full-auto and charge weapons are tapped at the interval set below instead of held down continuously (useful for firing quick uncharged shots on charge weapons). If disabled, the interval below has no effect and these weapons fire/charge normally."
    },
    trigger_min_interval_ms = {
        en = "Minimum Time Between Shots (ms)"
    },
    trigger_min_interval_ms_description = {
        en = "Forces at least this many milliseconds between semi-auto shots, on top of the existing ping-based spacing. Raise this if the triggerbot fires faster than feels right on a low-ping connection."
    },
    melee_attack_mode = {
        en = "Melee Attack Mode"
    },
    melee_attack_mode_description = {
        en = "Auto picks light or heavy based on what's in range (heavy against bosses/elites/specials, light against regular enemies). Force Light or Force Heavy overrides that and always uses one or the other."
    },
    melee_attack_mode_auto = {
        en = "Auto (based on target)"
    },
    melee_attack_mode_light = {
        en = "Always Light Attack"
    },
    melee_attack_mode_heavy = {
        en = "Always Heavy Attack"
    },

    -- Auto Guard Settings
    auto_guard_settings = {
        en = "Auto Guard Settings",
        ru = "Настройки автоблока",
        de = "Auto-Block-Einstellungen"
    },
    enable_auto_guard = {
        en = "Enable Auto Guard",
        ru = "Включить автоблок",
        de = "Auto-Block aktivieren"
    },
    enable_auto_guard_description = {
        en = "Automatically block when a nearby enemy is performing a power attack.",
        ru = "Автоматически блокировать атаку, если ближайший враг наносит усиленный удар.",
        de = "Automatisch blocken, wenn ein nahegelegener Feind einen Kraftangriff ausführt."
    },
    auto_guard_range = {
        en = "Guard Detection Range (meters)",
        ru = "Дальность обнаружения (метры)",
        de = "Erkennungsreichweite (Meter)"
    },
    auto_guard_range_description = {
        en = "Radius in meters to scan for incoming enemy attacks.",
        ru = "Радиус в метрах для обнаружения вражеских атак.",
        de = "Radius in Metern zum Scannen nach eingehenden feindlichen Angriffen."
    },
    auto_guard_heavy_only = {
        en = "Power Attacks Only",
        ru = "Только усиленные атаки",
        de = "Nur Kraftangriffe"
    },
    auto_guard_heavy_only_description = {
        en = "If enabled, only block attacks with a heavy damage profile or running charge. If disabled, block any melee attack.",
        ru = "Если включено, блокировать только удары с тяжёлым профилем урона или атаки с разбега. Если выключено — блокировать любую атаку в ближнем бою.",
        de = "Wenn aktiviert, nur Angriffe mit schwerem Schadensprofil oder Anrennangriff blocken. Wenn deaktiviert, jeden Nahkampfangriff blocken."
    },
    enable_parry_priority = {
        en = "Use Parry Instead of Block"
    },
    enable_parry_priority_description = {
        en = "If your equipped weapon has a parry special action (e.g. Devil's Claw combat sword), auto-guard uses that instead of a regular block whenever it's available -- detected automatically from the weapon's own data, no per-weapon setup needed. Falls back to normal block on weapons without one."
    },

    -- Don't Interrupt User Input
    no_interrupt_settings = {
        en = "Don't Interrupt User Input"
    },
    enable_no_interrupt_input = {
        en = "Don't Interrupt User Input"
    },
    enable_no_interrupt_input_description = {
        en = "Master toggle -- when on, auto-guard skips forcing block/parry during whichever situations below are enabled, so it never yanks control away from what you're already doing."
    },
    no_interrupt_while_sprinting = {
        en = "While Sprinting"
    },
    no_interrupt_while_sprinting_description = {
        en = "Don't force guard while you're actually sprinting."
    },
    no_interrupt_while_moving = {
        en = "While Moving"
    },
    no_interrupt_while_moving_description = {
        en = "Don't force guard while you're providing any movement input at all (walking included, not just sprinting)."
    },
    no_interrupt_while_attacking = {
        en = "While Attacking"
    },
    no_interrupt_while_attacking_description = {
        en = "Don't force guard while your current attack is still playing out. Once you release the attack button it becomes free to guard again -- but if you release and press again quickly enough to continue your combo, guard keeps staying out of the way instead of cutting the chain. Uses the game's own action-completion signal to detect this precisely, not a guessed timer."
    },

    enable_guard_facing_check = {
        en = "Require Attacker Facing Me"
    },
    enable_guard_facing_check_description = {
        en = "Only auto-guard against an attack if the enemy is actually facing you within the cone below. Filters out guarding against enemies attacking someone else nearby."
    },
    guard_facing_angle = {
        en = "Facing Check Cone (degrees)"
    },
    guard_facing_angle_description = {
        en = "Total width of the cone (centered on the enemy's forward direction) that must contain you for their attack to count as guard-worthy. Wider = more lenient (fewer missed blocks, more unnecessary ones)."
    },
    enable_guard_targets_me_only = {
        en = "Only Guard If Targeting Me"
    },
    enable_guard_targets_me_only_description = {
        en = "Only auto-guard against an attack if the server confirms this specific enemy's current target is you, not a teammate. More precise than the facing check above (reads the enemy's actual AI target instead of just its facing direction), so the two can be used together or separately."
    },
    enable_guard_push_swarm = {
        en = "Push When Swarmed"
    },
    enable_guard_push_swarm_description = {
        en = "If enabled, performs a push instead of holding guard when enough attacking enemies are in front of you and within push range, to create separation instead of getting locked into blocking."
    },
    guard_push_swarm_threshold = {
        en = "Enemies Needed to Trigger Push"
    },
    guard_push_swarm_threshold_description = {
        en = "Minimum number of attacking enemies in your push arc at once before a push is triggered instead of guarding."
    },
    guard_push_range = {
        en = "Push Range (meters)"
    },
    guard_push_range_description = {
        en = "How close an attacking enemy must be, in front of you, to count toward the push-swarm threshold."
    },

    -- Auto Guard Whitelist
    tab_auto_guard_whitelist = {
        en = "Auto Guard Whitelist"
    },
    auto_guard_whitelist_settings = {
        en = "Whitelist For Auto-Block and Auto-Parry"
    },
    auto_guard_whitelist_settings_description = {
        en = "Per-enemy control over which attacks auto-guard and auto-parry react to. Each tier has a master toggle that overrides every individual toggle beneath it. Everything defaults to on, so nothing changes until you turn something off."
    },
    auto_guard_whitelist_master_regular = {
        en = "Toggle Regular"
    },
    auto_guard_whitelist_master_regular_description = {
        en = "Master switch for every Regular-tier enemy below. Off overrides all of their individual toggles."
    },
    auto_guard_whitelist_master_elite = {
        en = "Toggle Elite"
    },
    auto_guard_whitelist_master_elite_description = {
        en = "Master switch for every Elite-tier enemy below. Off overrides all of their individual toggles."
    },
    auto_guard_whitelist_master_specialist = {
        en = "Toggle Specialist"
    },
    auto_guard_whitelist_master_specialist_description = {
        en = "Master switch for every Specialist-tier enemy below. Off overrides all of their individual toggles."
    },
    auto_guard_whitelist_master_boss = {
        en = "Toggle Boss"
    },
    auto_guard_whitelist_master_boss_description = {
        en = "Master switch for every Boss-tier enemy below. Off overrides all of their individual toggles."
    },
    auto_guard_whitelist_master_other = {
        en = "Toggle Other"
    },
    auto_guard_whitelist_master_other_description = {
        en = "Master switch for this tier. Currently empty -- every enemy the game has today already sorted into Regular/Elite/Specialist/Boss above."
    },
    -- Regular
    auto_guard_whitelist_armoured_groaner = {
        en = "Armoured Groaner"
    },
    auto_guard_whitelist_dreg_bruiser = {
        en = "Dreg Bruiser"
    },
    auto_guard_whitelist_dreg_ritualist = {
        en = "Dreg Ritualist"
    },
    auto_guard_whitelist_dreg_stalker = {
        en = "Dreg Stalker"
    },
    auto_guard_whitelist_groaner = {
        en = "Groaner"
    },
    auto_guard_whitelist_mutated_poxwalker = {
        en = "Mutated Poxwalker"
    },
    auto_guard_whitelist_poxwalker = {
        en = "Poxwalker"
    },
    auto_guard_whitelist_scab_bruiser = {
        en = "Scab Bruiser"
    },
    auto_guard_whitelist_scab_shooter = {
        en = "Scab Shooter"
    },
    auto_guard_whitelist_scab_stalker = {
        en = "Scab Stalker"
    },
    auto_guard_whitelist_tentacled_poxwalker = {
        en = "Tentacled Poxwalker"
    },
    -- Elite
    auto_guard_whitelist_bulwark = {
        en = "Bulwark"
    },
    auto_guard_whitelist_crusher = {
        en = "Crusher"
    },
    auto_guard_whitelist_dreg_gunner = {
        en = "Dreg Gunner"
    },
    auto_guard_whitelist_dreg_rager = {
        en = "Dreg Rager"
    },
    auto_guard_whitelist_dreg_shotgunner = {
        en = "Dreg Shotgunner"
    },
    auto_guard_whitelist_dreg_vanguard = {
        en = "Dreg Vanguard"
    },
    auto_guard_whitelist_reaper = {
        en = "Reaper"
    },
    auto_guard_whitelist_scab_gunner = {
        en = "Scab Gunner"
    },
    auto_guard_whitelist_scab_mauler = {
        en = "Scab Mauler"
    },
    auto_guard_whitelist_scab_plasma_gunner = {
        en = "Scab Plasma Gunner"
    },
    auto_guard_whitelist_scab_radio_operator = {
        en = "Scab Radio Operator"
    },
    auto_guard_whitelist_scab_rager = {
        en = "Scab Rager"
    },
    auto_guard_whitelist_scab_shotgunner = {
        en = "Scab Shotgunner"
    },
    auto_guard_whitelist_scab_vanguard = {
        en = "Scab Vanguard"
    },
    -- Specialist
    auto_guard_whitelist_armoured_poxhound = {
        en = "Armoured Poxhound"
    },
    auto_guard_whitelist_dreg_tox_bomber = {
        en = "Dreg Tox Bomber"
    },
    auto_guard_whitelist_dreg_tox_flamer = {
        en = "Dreg Tox Flamer"
    },
    auto_guard_whitelist_mutant = {
        en = "Mutant"
    },
    auto_guard_whitelist_pox_hound = {
        en = "Pox Hound"
    },
    auto_guard_whitelist_poxburster = {
        en = "Poxburster"
    },
    auto_guard_whitelist_scab_bomber = {
        en = "Scab Bomber"
    },
    auto_guard_whitelist_scab_flamer = {
        en = "Scab Flamer"
    },
    auto_guard_whitelist_scab_sniper = {
        en = "Scab Sniper"
    },
    auto_guard_whitelist_scab_trapper = {
        en = "Scab Trapper"
    },
    -- Boss
    auto_guard_whitelist_admonition_champion = {
        en = "Admonition Champion"
    },
    auto_guard_whitelist_beast_of_nurgle = {
        en = "Beast of Nurgle"
    },
    auto_guard_whitelist_chaos_spawn = {
        en = "Chaos Spawn"
    },
    auto_guard_whitelist_daemonhost = {
        en = "Daemonhost"
    },
    auto_guard_whitelist_pack_master = {
        en = "Pack Master"
    },
    auto_guard_whitelist_plague_ogryn = {
        en = "Plague Ogryn"
    },
    auto_guard_whitelist_rinda_karnak = {
        en = "Rinda Karnak"
    },
    auto_guard_whitelist_rodin_karnak = {
        en = "Rodin Karnak"
    },
    auto_guard_whitelist_scab_captain = {
        en = "Scab Captain"
    },

    -- Latency Settings
    latency_settings = {
        en = "Latency Auto-Adjust"
    },
    enable_latency_auto_adjust = {
        en = "Latency Auto-Adjust"
    },
    enable_latency_auto_adjust_description = {
        en = "When you're playing with other people, you're connected to a game server, and there's always a small delay (lag) between what happens on the server and what you see on your screen. When this is ON, the mod automatically adjusts a few timing-sensitive features -- like leading your shots at moving enemies and the Poxburster push timing -- to account for your current lag, so they stay accurate whether your connection is great or bad. When this is OFF, those features act as if you had zero lag, which only really makes sense if you're playing alone."
    },
    latency_check_interval = {
        en = "Check Ping Every X Interval"
    },
    latency_check_interval_description = {
        en = "How often (in seconds) the mod re-checks your current lag to the server. A smaller number reacts faster if your connection quality suddenly changes (like a brief Wi-Fi hiccup), but checks more often; a bigger number checks less often. Checking your lag is extremely cheap for your PC to do, so it's safe to set this low (even below 0.1) if you have an unstable connection -- there's no real performance cost either way."
    },

    -- Poxburster Settings
    poxburster_settings = {
        en = "Poxburster Auto-Push"
    },
    enable_poxburster_push = {
        en = "Auto-Push Poxbursters"
    },
    enable_poxburster_push_description = {
        en = "When a Poxburster (chaos_poxwalker_bomber) lunges specifically at you, automatically turns you toward it and pushes it away after the delay below. Ignored if it's targeting someone else. Off by default -- this is new and worth testing carefully."
    },
    poxburster_push_delay_ms = {
        en = "Push Delay After Lunge (ms)"
    },
    poxburster_push_delay_ms_description = {
        en = "How long after the Poxburster's lunge animation starts to perform the push, at zero network latency (e.g. solo). Your actual delay is this value minus your current one-way ping, floored at 0 -- so on a real server the push fires sooner automatically the higher your latency, since the lunge notification itself already arrives late. Tune this value based on solo/local testing. The camera snaps to face it, pushes, then snaps straight back to exactly where you were looking -- the whole reaction is instant, not a visible turn."
    },

    -- Priority Targets
    priority_targets = {
        en = "Priority Targets",
        ru = "Приоритетные цели",
        de = "Prioritätsziele"
    },
    target_bosses = {
        en = "Target Bosses",
        ru = "Наводиться на боссов",
        de = "Bosse anvisieren"
    },
    target_bosses_description = {
        en = "Automatically aim at Champions/Beast of Nurgle/Chaos Spawn/Plague Ogryn/Rinda and Rodin/Captains.",
        ru = "Автоматически наводиться на Чемпионов/Зверя Нургла/Порождение Хаоса/Чумного Огрина/Ринду и Родина/Капитанов.",
        de = "Automatisch Champions/Bestie des Nurgle/Chaosbrut/Seuchen-Ogryn/Rinda und Rodin/Kapitäne anvisieren."
    },
    target_berzerkers = {
        en = "Target Ragers",
        ru = "Наводиться на Берсерков",
        de = "Rasende anvisieren"
    },
    target_berzerkers_description = {
        en = "Automatically aim at Ragers",
        ru = "Автоматически наводиться на Берсерков",
        de = "Automatisch Rasende anvisieren"
    },
    target_hounds = {
        en = "Target Pox Hounds",
        ru = "Наводиться на Чумных-гончих",
        de = "Pox-Hunde anvisieren"
    },
    target_hounds_description = {
        en = "Automatically aim at Pox Hounds",
        ru = "Автоматически наводиться на Чумных-гончих",
        de = "Automatisch Pox-Hunde anvisieren"
    },
    target_netgunners = {
        en = "Target Trappers",
        ru = "Наводиться на Ловчих",
        de = "Fänger anvisieren"
    },
    target_netgunners_description = {
        en = "Automatically aim at Trappers",
        ru = "Автоматически наводиться на Ловчих",
        de = "Automatisch Fänger anvisieren"
    },
    target_flamers = {
        en = "Target Flamers",
        ru = "Наводиться на Огнемётчиков",
        de = "Flammenwerfer anvisieren"
    },
    target_flamers_description = {
        en = "Automatically aim at Flamers.",
        ru = "Автоматически наводиться на Огнемётчиков.",
        de = "Automatisch Flammenwerfer anvisieren."
    },
    target_snipers = {
        en = "Target Snipers",
        ru = "Наводиться на Снайперов",
        de = "Scharfschützen anvisieren"
    },
    target_snipers_description = {
        en = "Automatically aim at Snipers.",
        ru = "Автоматически наводиться на Снайперов.",
        de = "Automatisch Scharfschützen anvisieren."
    },
    target_bombers = {
        en = "Target Bombers",
        ru = "Наводиться на Бомбардиров",
        de = "Bombenschützen anvisieren"
    },
    target_bombers_description = {
        en = "Automatically aim at Bombers and Grenadiers.",
        ru = "Автоматически наводиться на Бомбардиров и Гренадёров.",
        de = "Automatisch Bombenschützen und Grenadiere anvisieren."
    },
    target_poxwalkers = {
        en = "Target Poxbursters"
    },
    target_poxwalkers_description = {
        en = "Automatically aim at Poxbursters."
    },
    target_gunners = {
        en = "Target Gunners",
        ru = "Наводиться на Стрелков",
        de = "Schützen anvisieren"
    },
    target_gunners_description = {
        en = "Automatically aim at Elite Gunner enemies.",
        ru = "Автоматически наводиться на Элитных Стрелков.",
        de = "Automatisch Elite-Schützen anvisieren."
    },
    target_mutants = {
        en = "Target Mutants",
        ru = "Наводиться на Мутантов",
        de = "Mutanten anvisieren"
    },
    target_mutants_description = {
        en = "Automatically aim at Mutants.",
        ru = "Автоматически наводиться на Мутантов.",
        de = "Automatisch Mutanten anvisieren."
    },
    target_reapers = {
        en = "Target Reapers",
        ru = "Наводиться на Жнецов",
        de = "Schnitter anvisieren"
    },
    target_reapers_description = {
        en = "Automatically aim at Reapers.",
        ru = "Автоматически наводиться на Жнецов.",
        de = "Automatisch Schnitter anvisieren."
    },
    target_crushers = {
        en = "Target Crushers",
        ru = "Наводиться на Дробителей",
        de = "Zertrümmerer anvisieren"
    },
    target_crushers_description = {
        en = "Automatically aim at Crushers.",
        ru = "Автоматически наводиться на Дробителей.",
        de = "Automatisch Zertrümmerer anvisieren."
    },
    target_bulwarks = {
        en = "Target Bulwarks",
        ru = "Наводиться на Щитоносцев",
        de = "Bulwarks anvisieren"
    },
    target_bulwarks_description = {
        en = "Automatically aim at Bulwarks.",
        ru = "Автоматически наводиться на Щитоносцев.",
        de = "Automatisch Bulwarks anvisieren."
    },
    target_vanguards = {
        en = "Target Vanguards"
    },
    target_vanguards_description = {
        en = "Automatically aim at Vanguards. Off by default -- their shield makes them expensive to shoot for the ammo spent."
    },
    target_dreg_vanguards = {
        en = "Target Dreg Vanguards"
    },
    target_dreg_vanguards_description = {
        en = "Automatically aim at Dreg Vanguards. Separate from (Scab) Vanguards so you can set them independently."
    },
    target_mauler = {
        en = "Target Scab Maulers",
        ru = "Наводиться на Скабов-Палачей",
        de = "Scab-Maulere anvisieren"
    },
    target_mauler_description = {
        en = "Automatically aim at Scab Maulers.",
        ru = "Автоматически наводиться на Скабов-Палачей.",
        de = "Automatisch Scab-Maulere anvisieren."
    },
    target_melee_regular = {
        en = "Target Regular Melee Enemies",
        ru = "Наводиться на обычных ближних врагов",
        de = "Normale Nahkampfgegner anvisieren"
    },
    target_melee_regular_description = {
        en = "Automatically aim at regular melee enemies (e.g., Poxwalkers, Groaners, Dreg Bruisers).",
        ru = "Автоматически наводиться на обычных ближних врагов (например, Поксвокеров, Стонущих, Дрег-Громил).",
        de = "Automatisch normale Nahkampfgegner anvisieren (z.B. Poxwalker, Groaner, Dreg-Schläger)."
    },
    target_ranged_regular = {
        en = "Target Regular Ranged Enemies",
        ru = "Наводиться на обычных дальних врагов",
        de = "Normale Fernkampfgegner anvisieren"
    },
    target_ranged_regular_description = {
        en = "Automatically aim at regular ranged enemies (e.g., Dreg Stalkers, Scab Shooters, Scab Stalkers).",
        ru = "Автоматически наводиться на обычных дальних врагов (например, Дрег-Охотников, Скаб-Стрелков, Скаб-Охотников).",
        de = "Automatisch normale Fernkampfgegner anvisieren (z.B. Dreg-Jäger, Scab-Schützen, Scab-Jäger)."
    },

    -- Profile selector
    priority_profile = {
        en = "Priority Profile",
        ru = "Профиль приоритетов",
        de = "Prioritätsprofil"
    },
    priority_profile_description = {
        en = "Select a priority profile. 'Auto' detects your current class automatically. 'Custom' uses the values in the Priority Targets group.",
        ru = "Выберите профиль приоритетов. «Авто» автоматически определяет ваш класс. «Пользовательский» использует значения из группы приоритетных целей.",
        de = "Prioritätsprofil wählen. 'Auto' erkennt die aktuelle Klasse. 'Benutzerdefiniert' nutzt die Prioritätsziele-Werte."
    },

    -- Profile option labels
    AutoClass    = { en = "Auto",    ru = "Авто",              de = "Auto"              },
    CustomClass  = { en = "Custom",  ru = "Пользовательский",  de = "Benutzerdefiniert" },
    VeteranClass = { en = "Veteran", ru = "Ветеран",           de = "Veteran"           },
    ZealotClass  = { en = "Zealot",  ru = "Фанатик",           de = "Zelot"             },
    PsykerClass  = { en = "Psyker",  ru = "Псайкер",           de = "Psyker"            },
    OgrynClass   = { en = "Ogryn",   ru = "Огрин",             de = "Ogryn"             },
    ArbitratorClass   = { en = "Arbitrator",   ru = "Арбитратор",             de = "Arbitrator"             },
    BrokerClass   = { en = "Hive Scum",   ru = "Скотина улья",             de = "Hive Scum"             },
    SkitariiClass = { en = "Skitarii",    ru = "Скитарий",                 de = "Skitarii"              },

    -- Class profile group headings
    veteran_profile_targets = { en = "Veteran — Priority Targets",    ru = "Ветеран — Приоритетные цели",      de = "Veteran — Prioritätsziele"    },
    zealot_profile_targets  = { en = "Zealot — Priority Targets",     ru = "Фанатик — Приоритетные цели",      de = "Zelot — Prioritätsziele"      },
    psyker_profile_targets  = { en = "Psyker — Priority Targets",     ru = "Псайкер — Приоритетные цели",      de = "Psyker — Prioritätsziele"     },
    ogryn_profile_targets   = { en = "Ogryn — Priority Targets",      ru = "Огрин — Приоритетные цели",        de = "Ogryn — Prioritätsziele"      },
    adamant_profile_targets = { en = "Arbitrator — Priority Targets", ru = "Арбитратор — Приоритетные цели",   de = "Arbitrator — Prioritätsziele" },
    broker_profile_targets  = { en = "Hive Scum — Priority Targets",  ru = "Скотина улья — Приоритетные цели", de = "Hive Scum — Prioritätsziele"  },
    skitarii_profile_targets = { en = "Skitarii — Priority Targets",  ru = "Скитарий — Приоритетные цели",     de = "Skitarii — Prioritätsziele"   },

    -- Per-class target labels
    veteran_target_bosses         = { en = "Target Bosses"                }, veteran_target_bosses_description         = { en = "Automatically aim at Champions/Beast of Nurgle/Chaos Spawn/Plague Ogryn/Captains." },
    veteran_target_berzerkers     = { en = "Target Ragers"                }, veteran_target_berzerkers_description     = { en = "Automatically aim at Ragers." },
    veteran_target_hounds         = { en = "Target Pox Hounds"            }, veteran_target_hounds_description         = { en = "Automatically aim at Pox Hounds." },
    veteran_target_netgunners     = { en = "Target Trappers"              }, veteran_target_netgunners_description     = { en = "Automatically aim at Trappers." },
    veteran_target_flamers        = { en = "Target Flamers"               }, veteran_target_flamers_description        = { en = "Automatically aim at Flamers." },
    veteran_target_snipers        = { en = "Target Snipers"               }, veteran_target_snipers_description        = { en = "Automatically aim at Snipers." },
    veteran_target_bombers        = { en = "Target Bombers"               }, veteran_target_bombers_description        = { en = "Automatically aim at Bombers and Grenadiers." },
    veteran_target_poxwalkers     = { en = "Target Poxbursters"           }, veteran_target_poxwalkers_description     = { en = "Automatically aim at Poxbursters." },
    veteran_target_gunners        = { en = "Target Gunners"               }, veteran_target_gunners_description        = { en = "Automatically aim at Elite Gunner enemies." },
    veteran_target_mutants        = { en = "Target Mutants"               }, veteran_target_mutants_description        = { en = "Automatically aim at Mutants." },
    veteran_target_crushers       = { en = "Target Crushers"              }, veteran_target_crushers_description       = { en = "Automatically aim at Crushers." },
    veteran_target_bulwarks       = { en = "Target Bulwarks"              }, veteran_target_bulwarks_description       = { en = "Automatically aim at Bulwarks." },
    veteran_target_vanguards      = { en = "Target Vanguards"             }, veteran_target_vanguards_description      = { en = "Automatically aim at Vanguards." },
    veteran_target_dreg_vanguards = { en = "Target Dreg Vanguards"        }, veteran_target_dreg_vanguards_description = { en = "Automatically aim at Dreg Vanguards." },
    veteran_target_reapers        = { en = "Target Reapers"               }, veteran_target_reapers_description        = { en = "Automatically aim at Reapers." },
    veteran_target_mauler         = { en = "Target Scab Maulers"          }, veteran_target_mauler_description         = { en = "Automatically aim at Scab Maulers." },
    veteran_target_melee_regular  = { en = "Target Regular Melee Enemies" }, veteran_target_melee_regular_description  = { en = "Automatically aim at regular melee enemies." },
    veteran_target_ranged_regular = { en = "Target Regular Ranged Enemies"}, veteran_target_ranged_regular_description = { en = "Automatically aim at regular ranged enemies." },

    zealot_target_bosses          = { en = "Target Bosses"                }, zealot_target_bosses_description          = { en = "Automatically aim at Champions/Beast of Nurgle/Chaos Spawn/Plague Ogryn/Captains." },
    zealot_target_berzerkers      = { en = "Target Ragers"                }, zealot_target_berzerkers_description      = { en = "Automatically aim at Ragers." },
    zealot_target_hounds          = { en = "Target Pox Hounds"            }, zealot_target_hounds_description          = { en = "Automatically aim at Pox Hounds." },
    zealot_target_netgunners      = { en = "Target Trappers"              }, zealot_target_netgunners_description      = { en = "Automatically aim at Trappers." },
    zealot_target_flamers         = { en = "Target Flamers"               }, zealot_target_flamers_description         = { en = "Automatically aim at Flamers." },
    zealot_target_snipers         = { en = "Target Snipers"               }, zealot_target_snipers_description         = { en = "Automatically aim at Snipers." },
    zealot_target_bombers         = { en = "Target Bombers"               }, zealot_target_bombers_description         = { en = "Automatically aim at Bombers and Grenadiers." },
    zealot_target_poxwalkers      = { en = "Target Poxbursters"           }, zealot_target_poxwalkers_description      = { en = "Automatically aim at Poxbursters." },
    zealot_target_gunners         = { en = "Target Gunners"               }, zealot_target_gunners_description         = { en = "Automatically aim at Elite Gunner enemies." },
    zealot_target_mutants         = { en = "Target Mutants"               }, zealot_target_mutants_description         = { en = "Automatically aim at Mutants." },
    zealot_target_crushers        = { en = "Target Crushers"              }, zealot_target_crushers_description        = { en = "Automatically aim at Crushers." },
    zealot_target_bulwarks        = { en = "Target Bulwarks"              }, zealot_target_bulwarks_description        = { en = "Automatically aim at Bulwarks." },
    zealot_target_vanguards       = { en = "Target Vanguards"             }, zealot_target_vanguards_description       = { en = "Automatically aim at Vanguards." },
    zealot_target_dreg_vanguards  = { en = "Target Dreg Vanguards"        }, zealot_target_dreg_vanguards_description  = { en = "Automatically aim at Dreg Vanguards." },
    zealot_target_reapers         = { en = "Target Reapers"               }, zealot_target_reapers_description         = { en = "Automatically aim at Reapers." },
    zealot_target_mauler          = { en = "Target Scab Maulers"          }, zealot_target_mauler_description          = { en = "Automatically aim at Scab Maulers." },
    zealot_target_melee_regular   = { en = "Target Regular Melee Enemies" }, zealot_target_melee_regular_description   = { en = "Automatically aim at regular melee enemies." },
    zealot_target_ranged_regular  = { en = "Target Regular Ranged Enemies"}, zealot_target_ranged_regular_description  = { en = "Automatically aim at regular ranged enemies." },

    psyker_target_bosses          = { en = "Target Bosses"                }, psyker_target_bosses_description          = { en = "Automatically aim at Champions/Beast of Nurgle/Chaos Spawn/Plague Ogryn/Captains." },
    psyker_target_berzerkers      = { en = "Target Ragers"                }, psyker_target_berzerkers_description      = { en = "Automatically aim at Ragers." },
    psyker_target_hounds          = { en = "Target Pox Hounds"            }, psyker_target_hounds_description          = { en = "Automatically aim at Pox Hounds." },
    psyker_target_netgunners      = { en = "Target Trappers"              }, psyker_target_netgunners_description      = { en = "Automatically aim at Trappers." },
    psyker_target_flamers         = { en = "Target Flamers"               }, psyker_target_flamers_description         = { en = "Automatically aim at Flamers." },
    psyker_target_snipers         = { en = "Target Snipers"               }, psyker_target_snipers_description         = { en = "Automatically aim at Snipers." },
    psyker_target_bombers         = { en = "Target Bombers"               }, psyker_target_bombers_description         = { en = "Automatically aim at Bombers and Grenadiers." },
    psyker_target_poxwalkers      = { en = "Target Poxbursters"           }, psyker_target_poxwalkers_description      = { en = "Automatically aim at Poxbursters." },
    psyker_target_gunners         = { en = "Target Gunners"               }, psyker_target_gunners_description         = { en = "Automatically aim at Elite Gunner enemies." },
    psyker_target_mutants         = { en = "Target Mutants"               }, psyker_target_mutants_description         = { en = "Automatically aim at Mutants." },
    psyker_target_crushers        = { en = "Target Crushers"              }, psyker_target_crushers_description        = { en = "Automatically aim at Crushers." },
    psyker_target_bulwarks        = { en = "Target Bulwarks"              }, psyker_target_bulwarks_description        = { en = "Automatically aim at Bulwarks." },
    psyker_target_vanguards       = { en = "Target Vanguards"             }, psyker_target_vanguards_description       = { en = "Automatically aim at Vanguards." },
    psyker_target_dreg_vanguards  = { en = "Target Dreg Vanguards"        }, psyker_target_dreg_vanguards_description  = { en = "Automatically aim at Dreg Vanguards." },
    psyker_target_reapers         = { en = "Target Reapers"               }, psyker_target_reapers_description         = { en = "Automatically aim at Reapers." },
    psyker_target_mauler          = { en = "Target Scab Maulers"          }, psyker_target_mauler_description          = { en = "Automatically aim at Scab Maulers." },
    psyker_target_melee_regular   = { en = "Target Regular Melee Enemies" }, psyker_target_melee_regular_description   = { en = "Automatically aim at regular melee enemies." },
    psyker_target_ranged_regular  = { en = "Target Regular Ranged Enemies"}, psyker_target_ranged_regular_description  = { en = "Automatically aim at regular ranged enemies." },

    ogryn_target_bosses           = { en = "Target Bosses"                }, ogryn_target_bosses_description           = { en = "Automatically aim at Champions/Beast of Nurgle/Chaos Spawn/Plague Ogryn/Captains." },
    ogryn_target_berzerkers       = { en = "Target Ragers"                }, ogryn_target_berzerkers_description       = { en = "Automatically aim at Ragers." },
    ogryn_target_hounds           = { en = "Target Pox Hounds"            }, ogryn_target_hounds_description           = { en = "Automatically aim at Pox Hounds." },
    ogryn_target_netgunners       = { en = "Target Trappers"              }, ogryn_target_netgunners_description       = { en = "Automatically aim at Trappers." },
    ogryn_target_flamers          = { en = "Target Flamers"               }, ogryn_target_flamers_description          = { en = "Automatically aim at Flamers." },
    ogryn_target_snipers          = { en = "Target Snipers"               }, ogryn_target_snipers_description          = { en = "Automatically aim at Snipers." },
    ogryn_target_bombers          = { en = "Target Bombers"               }, ogryn_target_bombers_description          = { en = "Automatically aim at Bombers and Grenadiers." },
    ogryn_target_poxwalkers       = { en = "Target Poxbursters"           }, ogryn_target_poxwalkers_description       = { en = "Automatically aim at Poxbursters." },
    ogryn_target_gunners          = { en = "Target Gunners"               }, ogryn_target_gunners_description          = { en = "Automatically aim at Elite Gunner enemies." },
    ogryn_target_mutants          = { en = "Target Mutants"               }, ogryn_target_mutants_description          = { en = "Automatically aim at Mutants." },
    ogryn_target_crushers         = { en = "Target Crushers"              }, ogryn_target_crushers_description         = { en = "Automatically aim at Crushers." },
    ogryn_target_bulwarks         = { en = "Target Bulwarks"              }, ogryn_target_bulwarks_description         = { en = "Automatically aim at Bulwarks." },
    ogryn_target_vanguards        = { en = "Target Vanguards"             }, ogryn_target_vanguards_description        = { en = "Automatically aim at Vanguards." },
    ogryn_target_dreg_vanguards   = { en = "Target Dreg Vanguards"        }, ogryn_target_dreg_vanguards_description   = { en = "Automatically aim at Dreg Vanguards." },
    ogryn_target_reapers          = { en = "Target Reapers"               }, ogryn_target_reapers_description          = { en = "Automatically aim at Reapers." },
    ogryn_target_mauler           = { en = "Target Scab Maulers"          }, ogryn_target_mauler_description           = { en = "Automatically aim at Scab Maulers." },
    ogryn_target_melee_regular    = { en = "Target Regular Melee Enemies" }, ogryn_target_melee_regular_description    = { en = "Automatically aim at regular melee enemies." },
    ogryn_target_ranged_regular   = { en = "Target Regular Ranged Enemies"}, ogryn_target_ranged_regular_description   = { en = "Automatically aim at regular ranged enemies." },

    adamant_target_bosses         = { en = "Target Bosses"                }, adamant_target_bosses_description         = { en = "Automatically aim at Champions/Beast of Nurgle/Chaos Spawn/Plague Ogryn/Captains." },
    adamant_target_berzerkers     = { en = "Target Ragers"                }, adamant_target_berzerkers_description     = { en = "Automatically aim at Ragers." },
    adamant_target_hounds         = { en = "Target Pox Hounds"            }, adamant_target_hounds_description         = { en = "Automatically aim at Pox Hounds." },
    adamant_target_netgunners     = { en = "Target Trappers"              }, adamant_target_netgunners_description     = { en = "Automatically aim at Trappers." },
    adamant_target_flamers        = { en = "Target Flamers"               }, adamant_target_flamers_description        = { en = "Automatically aim at Flamers." },
    adamant_target_snipers        = { en = "Target Snipers"               }, adamant_target_snipers_description        = { en = "Automatically aim at Snipers." },
    adamant_target_bombers        = { en = "Target Bombers"               }, adamant_target_bombers_description        = { en = "Automatically aim at Bombers and Grenadiers." },
    adamant_target_poxwalkers     = { en = "Target Poxbursters"           }, adamant_target_poxwalkers_description     = { en = "Automatically aim at Poxbursters." },
    adamant_target_gunners        = { en = "Target Gunners"               }, adamant_target_gunners_description        = { en = "Automatically aim at Elite Gunner enemies." },
    adamant_target_mutants        = { en = "Target Mutants"               }, adamant_target_mutants_description        = { en = "Automatically aim at Mutants." },
    adamant_target_crushers       = { en = "Target Crushers"              }, adamant_target_crushers_description       = { en = "Automatically aim at Crushers." },
    adamant_target_bulwarks       = { en = "Target Bulwarks"              }, adamant_target_bulwarks_description       = { en = "Automatically aim at Bulwarks." },
    adamant_target_vanguards      = { en = "Target Vanguards"             }, adamant_target_vanguards_description      = { en = "Automatically aim at Vanguards." },
    adamant_target_dreg_vanguards = { en = "Target Dreg Vanguards"        }, adamant_target_dreg_vanguards_description = { en = "Automatically aim at Dreg Vanguards." },
    adamant_target_reapers        = { en = "Target Reapers"               }, adamant_target_reapers_description        = { en = "Automatically aim at Reapers." },
    adamant_target_mauler         = { en = "Target Scab Maulers"          }, adamant_target_mauler_description         = { en = "Automatically aim at Scab Maulers." },
    adamant_target_melee_regular  = { en = "Target Regular Melee Enemies" }, adamant_target_melee_regular_description  = { en = "Automatically aim at regular melee enemies." },
    adamant_target_ranged_regular = { en = "Target Regular Ranged Enemies"}, adamant_target_ranged_regular_description = { en = "Automatically aim at regular ranged enemies." },

    broker_target_bosses          = { en = "Target Bosses"                }, broker_target_bosses_description          = { en = "Automatically aim at Champions/Beast of Nurgle/Chaos Spawn/Plague Ogryn/Captains." },
    broker_target_berzerkers      = { en = "Target Ragers"                }, broker_target_berzerkers_description      = { en = "Automatically aim at Ragers." },
    broker_target_hounds          = { en = "Target Pox Hounds"            }, broker_target_hounds_description          = { en = "Automatically aim at Pox Hounds." },
    broker_target_netgunners      = { en = "Target Trappers"              }, broker_target_netgunners_description      = { en = "Automatically aim at Trappers." },
    broker_target_flamers         = { en = "Target Flamers"               }, broker_target_flamers_description         = { en = "Automatically aim at Flamers." },
    broker_target_snipers         = { en = "Target Snipers"               }, broker_target_snipers_description         = { en = "Automatically aim at Snipers." },
    broker_target_bombers         = { en = "Target Bombers"               }, broker_target_bombers_description         = { en = "Automatically aim at Bombers and Grenadiers." },
    broker_target_poxwalkers      = { en = "Target Poxbursters"           }, broker_target_poxwalkers_description      = { en = "Automatically aim at Poxbursters." },
    broker_target_gunners         = { en = "Target Gunners"               }, broker_target_gunners_description         = { en = "Automatically aim at Elite Gunner enemies." },
    broker_target_mutants         = { en = "Target Mutants"               }, broker_target_mutants_description         = { en = "Automatically aim at Mutants." },
    broker_target_crushers        = { en = "Target Crushers"              }, broker_target_crushers_description        = { en = "Automatically aim at Crushers." },
    broker_target_bulwarks        = { en = "Target Bulwarks"              }, broker_target_bulwarks_description        = { en = "Automatically aim at Bulwarks." },
    broker_target_vanguards       = { en = "Target Vanguards"             }, broker_target_vanguards_description       = { en = "Automatically aim at Vanguards." },
    broker_target_dreg_vanguards  = { en = "Target Dreg Vanguards"        }, broker_target_dreg_vanguards_description  = { en = "Automatically aim at Dreg Vanguards." },
    broker_target_reapers         = { en = "Target Reapers"               }, broker_target_reapers_description         = { en = "Automatically aim at Reapers." },
    broker_target_mauler          = { en = "Target Scab Maulers"          }, broker_target_mauler_description          = { en = "Automatically aim at Scab Maulers." },
    broker_target_melee_regular   = { en = "Target Regular Melee Enemies" }, broker_target_melee_regular_description   = { en = "Automatically aim at regular melee enemies." },
    broker_target_ranged_regular  = { en = "Target Regular Ranged Enemies"}, broker_target_ranged_regular_description  = { en = "Automatically aim at regular ranged enemies." },

    skitarii_target_bosses         = { en = "Target Bosses"                }, skitarii_target_bosses_description         = { en = "Automatically aim at Champions/Beast of Nurgle/Chaos Spawn/Plague Ogryn/Captains." },
    skitarii_target_berzerkers     = { en = "Target Ragers"                }, skitarii_target_berzerkers_description     = { en = "Automatically aim at Ragers." },
    skitarii_target_hounds         = { en = "Target Pox Hounds"            }, skitarii_target_hounds_description         = { en = "Automatically aim at Pox Hounds." },
    skitarii_target_netgunners     = { en = "Target Trappers"              }, skitarii_target_netgunners_description     = { en = "Automatically aim at Trappers." },
    skitarii_target_flamers        = { en = "Target Flamers"               }, skitarii_target_flamers_description        = { en = "Automatically aim at Flamers." },
    skitarii_target_snipers        = { en = "Target Snipers"               }, skitarii_target_snipers_description        = { en = "Automatically aim at Snipers." },
    skitarii_target_bombers        = { en = "Target Bombers"               }, skitarii_target_bombers_description        = { en = "Automatically aim at Bombers and Grenadiers." },
    skitarii_target_poxwalkers     = { en = "Target Poxbursters"           }, skitarii_target_poxwalkers_description     = { en = "Automatically aim at Poxbursters." },
    skitarii_target_gunners        = { en = "Target Gunners"               }, skitarii_target_gunners_description        = { en = "Automatically aim at Elite Gunner enemies." },
    skitarii_target_mutants        = { en = "Target Mutants"               }, skitarii_target_mutants_description        = { en = "Automatically aim at Mutants." },
    skitarii_target_crushers       = { en = "Target Crushers"              }, skitarii_target_crushers_description       = { en = "Automatically aim at Crushers." },
    skitarii_target_bulwarks       = { en = "Target Bulwarks"              }, skitarii_target_bulwarks_description       = { en = "Automatically aim at Bulwarks." },
    skitarii_target_vanguards      = { en = "Target Vanguards"             }, skitarii_target_vanguards_description      = { en = "Automatically aim at Vanguards." },
    skitarii_target_dreg_vanguards = { en = "Target Dreg Vanguards"        }, skitarii_target_dreg_vanguards_description = { en = "Automatically aim at Dreg Vanguards." },
    skitarii_target_reapers        = { en = "Target Reapers"               }, skitarii_target_reapers_description        = { en = "Automatically aim at Reapers." },
    skitarii_target_mauler         = { en = "Target Scab Maulers"          }, skitarii_target_mauler_description         = { en = "Automatically aim at Scab Maulers." },
    skitarii_target_melee_regular  = { en = "Target Regular Melee Enemies" }, skitarii_target_melee_regular_description  = { en = "Automatically aim at regular melee enemies." },
    skitarii_target_ranged_regular = { en = "Target Regular Ranged Enemies"}, skitarii_target_ranged_regular_description = { en = "Automatically aim at regular ranged enemies." },
}

return loc