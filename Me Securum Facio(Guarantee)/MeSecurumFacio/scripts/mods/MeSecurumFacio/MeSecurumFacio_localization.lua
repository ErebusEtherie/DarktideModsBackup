-- Me Securum Facio localization catalog.
-- English is the intentional default; the in-mod selector supports all languages below.

local LANGUAGES = { "en", "br-pt", "es", "fr", "zh-cn", "zh-tw", "ja", "ko", "ru", "de" }

local function T(en, br_pt, es, fr, zh_cn, zh_tw, ja, ko, ru, de)
    return {
        en = en,
        ["br-pt"] = br_pt,
        es = es,
        fr = fr,
        ["zh-cn"] = zh_cn,
        ["zh-tw"] = zh_tw,
        ja = ja,
        ko = ko,
        ru = ru,
        de = de,
    }
end

local ENABLE_TEMPLATE = T(
    "Enable or disable %s.",
    "Ative ou desative %s.",
    "Activa o desactiva %s.",
    "Active ou désactive %s.",
    "启用或禁用%s。",
    "啟用或停用%s。",
    "%sを有効または無効にします。",
    "%s을(를) 켜거나 끕니다.",
    "Включает или отключает: %s.",
    "Aktiviert oder deaktiviert %s."
)

local GROUP_TEMPLATE = T(
    "Settings for %s.",
    "Configurações de %s.",
    "Ajustes de %s.",
    "Paramètres de %s.",
    "%s设置。",
    "%s設定。",
    "%sの設定です。",
    "%s 설정입니다.",
    "Настройки: %s.",
    "Einstellungen für %s."
)

local localization = {}

local function generated_description(names, templates)
    local result = {}

    for i = 1, #LANGUAGES do
        local language = LANGUAGES[i]
        result[language] = string.format(templates[language], names[language])
    end

    return result
end

local function option(setting_id, names, descriptions)
    localization[setting_id] = names
    localization[setting_id .. "_description"] = descriptions or generated_description(names, ENABLE_TEMPLATE)
end

local function group(setting_id, names, descriptions)
    localization[setting_id] = names
    localization[setting_id .. "_description"] = descriptions or generated_description(names, GROUP_TEMPLATE)
end

localization.mod_name = T(
    "Me Securum Facio",
    "Me Securum Facio",
    "Me Securum Facio",
    "Me Securum Facio",
    "Me Securum Facio",
    "Me Securum Facio",
    "Me Securum Facio",
    "Me Securum Facio",
    "Me Securum Facio",
    "Me Securum Facio"
)

localization.mod_description = T(
    "Recovers interrupted inputs, smooths movement and checks dangerous drops. Author: Eduardo Do Carmo | Nick: TioKill | Darktide: sicarios.",
    "Recupera comandos interrompidos, melhora o fluxo de movimento e verifica quedas perigosas. Autor: Eduardo Do Carmo | Nick: TioKill | Darktide: sicarios.",
    "Recupera comandos interrumpidos, mejora el flujo de movimiento y comprueba caídas peligrosas. Autor: Eduardo Do Carmo | Nick: TioKill | Darktide: sicarios.",
    "Récupère les commandes interrompues, fluidifie les déplacements et vérifie les chutes dangereuses. Auteur : Eduardo Do Carmo | Pseudo : TioKill | Darktide : sicarios.",
    "恢复被中断的输入、改善移动流程并检查危险坠落。作者：Eduardo Do Carmo | 昵称：TioKill | Darktide：sicarios。",
    "恢復被中斷的輸入、改善移動流程並檢查危險墜落。作者：Eduardo Do Carmo | 暱稱：TioKill | Darktide：sicarios。",
    "中断された入力を再試行し、移動を滑らかにして危険な落下を確認します。作者: Eduardo Do Carmo | ニックネーム: TioKill | Darktide: sicarios。",
    "중단된 입력을 다시 시도하고 이동 흐름을 개선하며 위험한 추락을 검사합니다. 제작자: Eduardo Do Carmo | 닉네임: TioKill | Darktide: sicarios.",
    "Повторяет прерванный ввод, улучшает управление движением и проверяет опасные падения. Автор: Eduardo Do Carmo | Ник: TioKill | Darktide: sicarios.",
    "Wiederholt unterbrochene Eingaben, verbessert den Bewegungsablauf und prüft gefährliche Stürze. Autor: Eduardo Do Carmo | Nick: TioKill | Darktide: sicarios."
)

localization.language_reload_notice = T(
    "Language saved. Reload the mod or restart the game to rebuild the complete menu.",
    "Idioma salvo. Recarregue o mod ou reinicie o jogo para reconstruir todo o menu.",
    "Idioma guardado. Recarga el mod o reinicia el juego para reconstruir todo el menú.",
    "Langue enregistrée. Rechargez le mod ou redémarrez le jeu pour reconstruire tout le menu.",
    "语言已保存。请重新加载模组或重启游戏以重建完整菜单。",
    "語言已儲存。請重新載入模組或重新啟動遊戲以重建完整選單。",
    "言語を保存しました。完全なメニューを再構築するにはModを再読み込みするかゲームを再起動してください。",
    "언어가 저장되었습니다. 전체 메뉴를 다시 구성하려면 모드를 다시 불러오거나 게임을 재시작하세요.",
    "Язык сохранён. Перезагрузите мод или игру, чтобы полностью перестроить меню.",
    "Sprache gespeichert. Lade die Mod neu oder starte das Spiel neu, um das vollständige Menü neu aufzubauen."
)

localization.ledge_blocked_jump = T(
    "Unsafe jump blocked near a ledge.",
    "Pulo inseguro bloqueado perto de uma borda.",
    "Salto inseguro bloqueado cerca de un borde.",
    "Saut dangereux bloqué près d'un rebord.",
    "已阻止边缘附近的不安全跳跃。",
    "已阻止邊緣附近的不安全跳躍。",
    "縁付近の危険なジャンプを防止しました。",
    "가장자리 근처의 위험한 점프를 차단했습니다.",
    "Опасный прыжок у края заблокирован.",
    "Unsicherer Sprung an einer Kante blockiert."
)
localization.ledge_blocked_dodge = T(
    "Unsafe dodge blocked near a ledge.",
    "Esquiva insegura bloqueada perto de uma borda.",
    "Esquiva insegura bloqueada cerca de un borde.",
    "Esquive dangereuse bloquée près d'un rebord.",
    "已阻止边缘附近的不安全闪避。",
    "已阻止邊緣附近的不安全閃避。",
    "縁付近の危険な回避を防止しました。",
    "가장자리 근처의 위험한 회피를 차단했습니다.",
    "Опасное уклонение у края заблокировано.",
    "Unsicheres Ausweichen an einer Kante blockiert."
)
localization.ledge_blocked_dash = T(
    "Unsafe dash ability blocked near a ledge.",
    "Dash de habilidade inseguro bloqueado perto de uma borda.",
    "Desplazamiento de habilidad inseguro bloqueado cerca de un borde.",
    "Ruée de capacité dangereuse bloquée près d'un rebord.",
    "已阻止边缘附近的不安全冲刺技能。",
    "已阻止邊緣附近的不安全衝刺技能。",
    "縁付近の危険なダッシュ能力を防止しました。",
    "가장자리 근처의 위험한 돌진 능력을 차단했습니다.",
    "Опасный рывок способности у края заблокирован.",
    "Unsichere Sturmfähigkeit an einer Kante blockiert."
)

localization.tab_general =
    T("General", "Geral", "General", "Général", "常规", "一般", "一般", "일반", "Общие", "Allgemein")
localization.tab_actions = T(
    "Action Flow",
    "Fluxo de ações",
    "Flujo de acciones",
    "Flux d’actions",
    "操作流程",
    "操作流程",
    "操作フロー",
    "동작 흐름",
    "Управление действиями",
    "Aktionsablauf"
)
localization.tab_movement = T(
    "Movement Flow",
    "Fluxo de movimento",
    "Flujo de movimiento",
    "Fluidité des déplacements",
    "移动流程",
    "移動流程",
    "移動フロー",
    "이동 흐름",
    "Управление движением",
    "Bewegungsablauf"
)
localization.tab_safety = T(
    "Fall Safety",
    "Segurança contra quedas",
    "Seguridad contra caídas",
    "Sécurité antichute",
    "防坠落",
    "防墜落",
    "落下防止",
    "추락 방지",
    "Защита от падений",
    "Absturzschutz"
)
localization.tab_diagnostics = T(
    "Support",
    "Suporte",
    "Asistencia",
    "Assistance",
    "支持",
    "支援",
    "サポート",
    "지원",
    "Поддержка",
    "Support"
)

group(
    "general_group",
    T(
        "Language and status",
        "Idioma e status",
        "Idioma y estado",
        "Langue et état",
        "语言与状态",
        "語言與狀態",
        "言語と状態",
        "언어 및 상태",
        "Язык и состояние",
        "Sprache und Status"
    )
)
group(
    "actions_group",
    T(
        "Input recovery",
        "Recuperação de comandos",
        "Recuperación de comandos",
        "Récupération des commandes",
        "输入恢复",
        "輸入恢復",
        "入力リカバリー",
        "입력 복구",
        "Восстановление ввода",
        "Eingabewiederholung"
    )
)
group(
    "movement_group",
    T(
        "Movement flow",
        "Fluxo de movimento",
        "Flujo de movimiento",
        "Fluidité des déplacements",
        "移动流程",
        "移動流程",
        "移動フロー",
        "이동 흐름",
        "Управление движением",
        "Bewegungsablauf"
    )
)
group(
    "safety_group",
    T(
        "Fall prevention",
        "Prevenção de quedas",
        "Prevención de caídas",
        "Prévention des chutes",
        "防止坠落",
        "防止墜落",
        "落下防止",
        "추락 방지",
        "Предотвращение падений",
        "Sturzvermeidung"
    )
)
option(
    "interface_language",
    T(
        "Menu language",
        "Idioma do menu",
        "Idioma del menú",
        "Langue du menu",
        "菜单语言",
        "選單語言",
        "メニュー言語",
        "메뉴 언어",
        "Язык меню",
        "Menüsprache"
    ),
    T(
        "English is the default. Changing this setting requires a mod reload or game restart.",
        "Inglês é o padrão. Alterar esta opção exige recarregar o mod ou reiniciar o jogo.",
        "El inglés es el idioma predeterminado. Cambiar esta opción requiere recargar el mod o reiniciar el juego.",
        "L'anglais est la langue par défaut. Ce changement exige de recharger le mod ou de redémarrer le jeu.",
        "英语为默认语言。更改后需要重新加载模组或重启游戏。",
        "英文為預設語言。變更後需要重新載入模組或重新啟動遊戲。",
        "英語が既定です。変更後はModの再読み込みまたはゲームの再起動が必要です。",
        "영어가 기본값입니다. 변경 후 모드 재로드 또는 게임 재시작이 필요합니다.",
        "По умолчанию используется английский. После изменения перезагрузите мод или игру.",
        "Englisch ist die Standardsprache. Nach einer Änderung muss die Mod oder das Spiel neu geladen werden."
    )
)
option(
    "print_status_button",
    T(
        "Runtime status",
        "Status de execução",
        "Estado de ejecución",
        "État d'exécution",
        "运行状态",
        "執行狀態",
        "実行状態",
        "실행 상태",
        "Состояние работы",
        "Laufzeitstatus"
    ),
    T(
        "Print the active module state to chat.",
        "Mostra no chat o estado dos módulos ativos.",
        "Muestra en el chat el estado de los módulos activos.",
        "Affiche dans le chat l'état des modules actifs.",
        "在聊天中显示活动模块状态。",
        "在聊天中顯示啟用模組狀態。",
        "有効なモジュール状態をチャットに表示します。",
        "활성 모듈 상태를 채팅에 표시합니다.",
        "Выводит состояние активных модулей в чат.",
        "Zeigt den Zustand der aktiven Module im Chat an."
    )
)
localization.print_status_button_text = T(
    "Show status",
    "Mostrar status",
    "Mostrar estado",
    "Afficher l'état",
    "显示状态",
    "顯示狀態",
    "状態を表示",
    "상태 표시",
    "Показать состояние",
    "Status anzeigen"
)

option(
    "ability_intent_enabled",
    T(
        "Retry one combat-ability press",
        "Repetir um comando de habilidade",
        "Reintentar una pulsación de habilidad",
        "Relancer une seule commande de capacité",
        "重试一次战斗技能输入",
        "重試一次戰鬥技能輸入",
        "戦闘アビリティ入力を1回再試行",
        "전투 능력 입력 한 번 재시도",
        "Повторять одно нажатие боевой способности",
        "Einen Kampffähigkeitsbefehl erneut versuchen"
    ),
    T(
        "Keeps one combat-ability press briefly during compatible interruptions. Once accepted, it is cleared so it cannot consume another charge.",
        "Mantém brevemente um comando de habilidade de combate durante interrupções compatíveis. Após ser aceito, ele é limpo para não consumir outra carga.",
        "Conserva brevemente una pulsación de la habilidad de combate durante interrupciones compatibles. Al ser aceptada, se elimina para que no consuma otra carga.",
        "Mémorise brièvement une commande de capacité de combat pendant les interruptions compatibles. Une fois acceptée, elle est effacée afin de ne pas consommer une autre charge.",
        "在兼容的中断期间短暂保留一次战斗技能输入。输入被接受后会立即清除，避免消耗另一层充能。",
        "在相容的中斷期間短暫保留一次戰鬥技能輸入。輸入被接受後會立即清除，避免消耗另一層充能。",
        "対応する中断中、戦闘アビリティ入力を1回だけ短時間保持します。受理後は消去され、別のチャージを消費しません。",
        "호환되는 중단 중 전투 능력 입력 한 번을 잠시 유지합니다. 입력이 승인되면 즉시 지워져 다른 충전을 소모하지 않습니다.",
        "Кратковременно сохраняет одно нажатие боевой способности при совместимых прерываниях. После принятия ввод очищается и не может израсходовать ещё один заряд.",
        "Speichert bei kompatiblen Unterbrechungen kurzzeitig genau einen Kampffähigkeitsbefehl. Nach der Annahme wird er gelöscht und kann keine weitere Ladung verbrauchen."
    )
)
option(
    "protect_active_ability_key",
    T(
        "Ignore a repeated ability key while active",
        "Ignorar nova tecla de habilidade enquanto ela estiver ativa",
        "Ignorar otra pulsación de habilidad mientras esté activa",
        "Ignorer une nouvelle pression de capacité tant qu’elle est active",
        "技能激活时忽略重复按键",
        "技能啟用時忽略重複按鍵",
        "アビリティ発動中の再入力を無視",
        "능력 활성 중 반복 입력 무시",
        "Игнорировать повторное нажатие во время действия способности",
        "Erneuten Fähigkeitstastendruck während der Aktivität ignorieren"
    ),
    T(
        "Extends repeated-press protection for the full active ability, beyond the short duplicate guard that always follows acceptance.",
        "Estende a proteção contra novos pressionamentos durante toda a habilidade ativa, além da trava curta contra duplicação aplicada após a aceitação.",
        "Amplía la protección contra pulsaciones repetidas durante toda la habilidad activa, además del breve bloqueo de duplicados aplicado tras la aceptación.",
        "Étend la protection contre les pressions répétées pendant toute la capacité active, au-delà du bref verrouillage anti-doublon appliqué après l’acceptation.",
        "在技能整个生效期间持续阻止重复按键，并延长输入被接受后始终启用的短暂防重复保护。",
        "在技能整個生效期間持續阻止重複按鍵，並延長輸入被接受後一律啟用的短暫防重複保護。",
        "入力受理後に常時適用される短い重複防止に加え、アビリティの発動中ずっと再入力を防ぎます。",
        "입력 승인 후 항상 적용되는 짧은 중복 방지에 더해, 능력이 활성화된 동안 반복 입력을 계속 차단합니다.",
        "Продлевает защиту от повторных нажатий на всё время действия способности, дополняя короткую обязательную блокировку после принятия ввода.",
        "Erweitert den Schutz vor wiederholtem Drücken auf die gesamte aktive Fähigkeit, zusätzlich zur kurzen Duplikatsperre nach der Annahme."
    )
)
option(
    "protect_active_ability_sprint",
    T(
        "Ignore sprint while an ability is active",
        "Ignorar corrida enquanto a habilidade estiver ativa",
        "Ignorar el sprint mientras la habilidad esté activa",
        "Ignorer le sprint tant qu’une capacité est active",
        "技能激活时忽略冲刺",
        "技能啟用時忽略衝刺",
        "アビリティ発動中のスプリントを無視",
        "능력 활성 중 질주 무시",
        "Игнорировать спринт во время действия способности",
        "Sprint während einer aktiven Fähigkeit ignorieren"
    ),
    T(
        "Prevents sprint input from interrupting an ability that is already being performed.",
        "Impede que a corrida interrompa uma habilidade que já está em execução.",
        "Evita que el sprint interrumpa una habilidad que ya se está ejecutando.",
        "Empêche le sprint d’interrompre une capacité déjà en cours.",
        "防止冲刺输入中断正在施放的技能。",
        "防止衝刺輸入中斷正在施放的技能。",
        "実行中のアビリティがスプリント入力で中断されるのを防ぎます。",
        "질주 입력이 진행 중인 능력을 중단하는 것을 방지합니다.",
        "Не позволяет спринту прервать уже выполняемую способность.",
        "Verhindert, dass Sprint eine bereits laufende Fähigkeit unterbricht."
    )
)
option(
    "suppress_ability_hold",
    T(
        "Disable held ability input",
        "Desativar comando de habilidade mantido",
        "Desactivar la entrada mantenida de habilidad",
        "Désactiver le maintien de la capacité",
        "禁用技能长按输入",
        "停用技能長按輸入",
        "アビリティ長押し入力を無効化",
        "능력 길게 누르기 입력 비활성화",
        "Отключить удержание клавиши способности",
        "Gehaltene Fähigkeitseingabe deaktivieren"
    ),
    T(
        "Blocks the held-input variant while leaving the normal ability press available.",
        "Bloqueia a variação de comando mantido sem afetar o pressionamento normal da habilidade.",
        "Bloquea la variante de entrada mantenida sin afectar la pulsación normal de la habilidad.",
        "Bloque la variante maintenue sans affecter la pression normale de la capacité.",
        "阻止技能长按输入，同时保留普通按键输入。",
        "阻止技能長按輸入，同時保留一般按鍵輸入。",
        "通常のアビリティ入力を残したまま、長押し入力だけを無効にします。",
        "일반 능력 입력은 유지하고 길게 누르기 입력만 차단합니다.",
        "Блокирует удержание, сохраняя обычное нажатие способности.",
        "Blockiert die gehaltene Eingabe, während der normale Fähigkeitstastendruck verfügbar bleibt."
    )
)

option(
    "weapon_action_intent_enabled",
    T(
        "Retry special action and reload",
        "Repetir ação especial e recarga",
        "Reintentar acción especial y recarga",
        "Relancer l’action spéciale et le rechargement",
        "重试特殊动作和装填",
        "重試特殊動作和裝填",
        "特殊アクションとリロードを再入力",
        "특수 동작 및 재장전 입력 재시도",
        "Повторять спецдействие и перезарядку",
        "Spezialaktion und Nachladen erneut auslösen"
    ),
    T(
        "Buffers supported weapon-special and reload inputs until the action can start.",
        "Mantém entradas compatíveis de especial e recarga até a ação poder começar.",
        "Conserva entradas compatibles de acción especial y recarga hasta que puedan comenzar.",
        "Mémorise les entrées compatibles d'action spéciale et de rechargement jusqu'à leur démarrage.",
        "缓冲受支持的武器特殊动作和装填输入，直到动作可以开始。",
        "緩衝支援的武器特殊動作與裝填輸入，直到動作可以開始。",
        "対応する武器特殊アクションとリロード入力を、開始可能になるまで保持します。",
        "지원되는 무기 특수 동작과 재장전 입력을 실행 가능할 때까지 버퍼링합니다.",
        "Буферизует поддерживаемые спецдействия оружия и перезарядку до возможности запуска.",
        "Puffert unterstützte Spezialaktions- und Nachladeeingaben, bis die Aktion starten kann."
    )
)
option(
    "special_block_priority",
    T(
        "Block takes priority over melee special",
        "Bloqueio tem prioridade sobre especial corpo a corpo",
        "Bloqueo tiene prioridad sobre especial cuerpo a cuerpo",
        "La parade prime sur l'action spéciale de mêlée",
        "格挡优先于近战特殊动作",
        "格擋優先於近戰特殊動作",
        "近接特殊よりブロックを優先",
        "근접 특수 동작보다 방어 우선",
        "Блок важнее спецдействия ближнего боя",
        "Blocken hat Vorrang vor Nahkampf-Spezialaktion"
    )
)
option(
    "special_aim_priority",
    T(
        "ADS takes priority over ranged special",
        "Mira tem prioridade sobre especial à distância",
        "Apuntar tiene prioridad sobre especial a distancia",
        "La visée prime sur l'action spéciale à distance",
        "瞄准优先于远程特殊动作",
        "瞄準優先於遠程特殊動作",
        "遠隔特殊より照準を優先",
        "원거리 특수 동작보다 조준 우선",
        "Прицеливание важнее дальнего спецдействия",
        "Zielen hat Vorrang vor Fernkampf-Spezialaktion"
    )
)

option(
    "equipment_queue_enabled",
    T(
        "Queue weapon changes",
        "Enfileirar trocas de arma",
        "Poner cambios de arma en cola",
        "Mettre les changements d’arme en file",
        "将武器切换加入队列",
        "將武器切換加入佇列",
        "武器切替をキューに保存",
        "무기 교체 입력 대기열",
        "Ставить смену оружия в очередь",
        "Waffenwechsel puffern"
    ),
    T(
        "Keeps short-lived weapon and Blitz change requests until the game accepts the selected slot.",
        "Mantém brevemente pedidos de troca de arma e Blitz até o jogo aceitar o espaço selecionado.",
        "Conserva brevemente las solicitudes de cambio de arma y Blitz hasta que el juego acepte la ranura seleccionada.",
        "Conserve brièvement les demandes de changement d’arme et de Blitz jusqu’à ce que le jeu accepte l’emplacement choisi.",
        "短暂保留武器和闪击切换请求，直到游戏接受所选栏位。",
        "短暫保留武器和閃擊切換要求，直到遊戲接受所選欄位。",
        "選択したスロットをゲームが受け付けるまで、武器とブリッツの切替要求を短時間保持します。",
        "게임이 선택한 슬롯을 받아들일 때까지 무기 및 블리츠 교체 요청을 잠시 유지합니다.",
        "Кратковременно сохраняет запросы смены оружия и блица, пока игра не примет выбранный слот.",
        "Speichert Waffen- und Blitzwechsel kurzzeitig, bis das Spiel den gewählten Platz akzeptiert."
    )
)
option(
    "queue_limit",
    T(
        "Weapon-swap queue limit",
        "Limite da fila de troca",
        "Límite de cola de cambio",
        "Limite de file de changement",
        "武器切换队列上限",
        "武器切換佇列上限",
        "武器切替キュー上限",
        "무기 교체 대기열 제한",
        "Лимит очереди смены оружия",
        "Limit der Waffenwechsel-Warteschlange"
    ),
    T(
        "Maximum number of pending swap requests (1–5).",
        "Número máximo de trocas pendentes (1–5).",
        "Número máximo de cambios pendientes (1–5).",
        "Nombre maximal de changements en attente (1–5).",
        "待处理切换请求的最大数量（1–5）。",
        "待處理切換要求的最大數量（1–5）。",
        "保留する切替要求の最大数（1～5）。",
        "대기 중인 교체 요청의 최대 수(1~5).",
        "Максимум ожидающих запросов смены (1–5).",
        "Maximale Anzahl ausstehender Wechsel (1–5)."
    )
)
option(
    "queue_blitz_switch",
    T(
        "Queue quick blitzes",
        "Enfileirar blitz rápidos",
        "Encolar blitz rápidos",
        "Mettre en file les blitz rapides",
        "队列化快速闪击",
        "佇列化快速閃擊",
        "クイック・ブリッツをキュー化",
        "빠른 블리츠 대기열",
        "Ставить быстрые блицы в очередь",
        "Schnelle Blitzfähigkeiten puffern"
    )
)

option(
    "movement_flow_enabled",
    T(
        "Enable movement flow",
        "Ativar fluxo de movimento",
        "Activar flujo de movimiento",
        "Activer la fluidité des déplacements",
        "启用移动流程",
        "啟用移動流程",
        "移動フローを有効化",
        "이동 흐름 활성화",
        "Включить управление движением",
        "Bewegungsablauf aktivieren"
    ),
    T(
        "Coordinates sprint, dodge, slide, crouch and vault assists. It never removes enemy collision or grants noclip.",
        "Coordena assistências de corrida, esquiva, deslize, agachamento e transposição. Nunca remove colisão inimiga nem concede noclip.",
        "Coordina ayudas de carrera, esquiva, deslizamiento, agachado y franqueo. Nunca elimina la colisión enemiga ni concede noclip.",
        "Coordonne les aides au sprint, à l’esquive, à la glissade, à l’accroupissement et au franchissement. Ne supprime jamais les collisions ennemies et n’accorde pas de noclip.",
        "协调冲刺、闪避、滑铲、蹲伏和翻越辅助。绝不会移除敌人碰撞或启用无碰撞模式。",
        "協調衝刺、閃避、滑鏟、蹲伏和翻越輔助。絕不會移除敵人碰撞或啟用無碰撞模式。",
        "ダッシュ、回避、スライド、しゃがみ、乗り越えをまとめて補助します。敵との当たり判定を消したり、すり抜けを付与したりしません。",
        "질주, 회피, 슬라이드, 웅크리기 및 장애물 넘기 보조를 함께 제어합니다. 적 충돌을 제거하거나 충돌 무시 모드를 제공하지 않습니다.",
        "Согласует помощь при спринте, уклонении, скольжении, приседании и преодолении препятствий. Не отключает столкновения с врагами и не включает прохождение сквозь объекты.",
        "Koordiniert Hilfen für Sprint, Ausweichen, Rutschen, Ducken und Übersteigen. Gegnerkollisionen werden nicht entfernt und ein Durchqueren von Objekten wird nicht ermöglicht."
    )
)
group(
    "sprint_settings",
    T(
        "Quick sprint setup",
        "Configuração rápida de corrida",
        "Configuración rápida de carrera",
        "Réglage rapide du sprint",
        "快速冲刺设置",
        "快速衝刺設定",
        "ダッシュ簡単設定",
        "빠른 질주 설정",
        "Быстрая настройка спринта",
        "Sprint-Schnelleinstellung"
    )
)
option(
    "simplified_sprint_mode",
    T(
        "Sprint style",
        "Estilo de corrida",
        "Estilo de carrera",
        "Style de sprint",
        "冲刺方式",
        "衝刺方式",
        "ダッシュ方式",
        "질주 방식",
        "Режим спринта",
        "Sprintverhalten"
    ),
    T(
        "Choose a ready-to-use sprint behavior. Editing an advanced sprint option changes this selector to Custom.",
        "Escolha um comportamento de corrida pronto para uso. Alterar uma opção avançada muda este seletor para Personalizado.",
        "Elige un comportamiento de carrera listo para usar. Cambiar una opción avanzada establece este selector en Personalizado.",
        "Choisissez un comportement de sprint prêt à l'emploi. Modifier une option avancée place ce sélecteur sur Personnalisé.",
        "选择一个即用型冲刺行为。修改高级冲刺选项会将此选择器改为自定义。",
        "選擇一個即用型衝刺行為。修改進階衝刺選項會將此選擇器改為自訂。",
        "すぐ使えるダッシュ動作を選択します。詳細設定を変更すると、この選択はカスタムになります。",
        "바로 사용할 질주 동작을 선택합니다. 고급 질주 옵션을 변경하면 이 선택기가 사용자 지정으로 바뀝니다.",
        "Выберите готовый вариант спринта. Изменение расширенной настройки переводит список в режим «Пользовательский».",
        "Wähle ein sofort nutzbares Sprintverhalten. Wird eine erweiterte Option geändert, wechselt diese Auswahl zu Benutzerdefiniert."
    )
)
localization.sprint_mode_persistent = T(
    "Persistent (recommended)",
    "Persistente (recomendado)",
    "Persistente (recomendado)",
    "Persistant (recommandé)",
    "持续（推荐）",
    "持續（建議）",
    "持続（推奨）",
    "지속 (권장)",
    "Непрерывный (рекомендуется)",
    "Anhaltend (empfohlen)"
)
localization.sprint_mode_always = T(
    "Always sprint forward",
    "Sempre correr para frente",
    "Correr siempre hacia delante",
    "Toujours sprinter vers l'avant",
    "始终向前冲刺",
    "始終向前衝刺",
    "前進時は常にダッシュ",
    "전진 시 항상 질주",
    "Всегда бежать вперёд",
    "Vorwärts immer sprinten"
)
localization.sprint_mode_toggle = T(
    "Toggle on/off",
    "Alternar ligado/desligado",
    "Alternar activado/desactivado",
    "Basculer marche/arrêt",
    "切换开/关",
    "切換開/關",
    "オン・オフ切替",
    "켜기/끄기 전환",
    "Переключение вкл./выкл.",
    "Ein/Aus umschalten"
)
localization.sprint_mode_hold = T(
    "Hold sprint key",
    "Segurar tecla de corrida",
    "Mantener tecla de carrera",
    "Maintenir la touche de sprint",
    "按住冲刺键",
    "按住衝刺鍵",
    "ダッシュキーを長押し",
    "질주 키 길게 누르기",
    "Удерживать клавишу спринта",
    "Sprinttaste halten"
)
localization.sprint_mode_hold_walk = T(
    "Sprint by default; hold to walk",
    "Correr por padrão; segurar para andar",
    "Correr por defecto; mantener para caminar",
    "Sprint par défaut ; maintenir pour marcher",
    "默认冲刺；按住行走",
    "預設衝刺；按住行走",
    "通常はダッシュ・長押しで歩く",
    "기본 질주, 길게 눌러 걷기",
    "Спринт по умолчанию; удерживать для шага",
    "Standardmäßig sprinten; zum Gehen halten"
)
localization.sprint_mode_off = T(
    "Game default",
    "Padrão do jogo",
    "Predeterminado del juego",
    "Comportement du jeu",
    "游戏默认",
    "遊戲預設",
    "ゲーム標準",
    "게임 기본값",
    "По умолчанию в игре",
    "Spielstandard"
)
localization.sprint_mode_custom = T(
    "Custom",
    "Personalizado",
    "Personalizado",
    "Personnalisé",
    "自定义",
    "自訂",
    "カスタム",
    "사용자 지정",
    "Пользовательский",
    "Benutzerdefiniert"
)
option(
    "continuous_sprint_flow",
    T(
        "Keep sprint intent",
        "Manter intenção de correr",
        "Mantener intención de correr",
        "Conserver l’intention de sprinter",
        "保持冲刺意图",
        "保持衝刺意圖",
        "ダッシュ入力を維持",
        "질주 입력 유지",
        "Сохранять намерение бежать",
        "Sprintabsicht beibehalten"
    )
)
option(
    "sprint_forward_auto",
    T(
        "Sprint while moving forward",
        "Correr ao avançar",
        "Correr al avanzar",
        "Sprinter en avançant",
        "前进时冲刺",
        "前進時衝刺",
        "前進中はダッシュ",
        "전진 시 질주",
        "Бежать при движении вперёд",
        "Beim Vorwärtsgehen sprinten"
    )
)
option(
    "sprint_key_toggle",
    T(
        "Sprint key toggles intent",
        "Tecla de corrida alterna a intenção",
        "La tecla de carrera alterna la intención",
        "La touche de sprint active ou coupe l’intention",
        "冲刺键切换冲刺意图",
        "衝刺鍵切換衝刺意圖",
        "ダッシュキーで維持を切替",
        "질주 키로 입력 유지 전환",
        "Клавиша спринта переключает намерение",
        "Sprinttaste schaltet die Absicht um"
    )
)
option(
    "sprint_key_hold",
    T(
        "Sprint only while held",
        "Correr somente enquanto segura",
        "Correr solo mientras se mantiene",
        "Sprinter uniquement en maintenant la touche",
        "仅在按住时冲刺",
        "僅在按住時衝刺",
        "長押し中のみダッシュ",
        "누르는 동안만 질주",
        "Бежать только при удержании",
        "Nur beim Halten sprinten"
    )
)
option(
    "sprint_unless_held",
    T(
        "Sprint by default; hold to walk",
        "Correr por padrão; segurar para andar",
        "Correr por defecto; mantener para caminar",
        "Sprinter par défaut ; maintenir pour marcher",
        "默认冲刺；按住可行走",
        "預設衝刺；按住可行走",
        "通常はダッシュ、長押しで歩く",
        "기본 질주, 길게 눌러 걷기",
        "Бежать по умолчанию; удерживать для ходьбы",
        "Standardmäßig sprinten; zum Gehen halten"
    )
)
option(
    "sprint_slide_assist",
    T(
        "Dodge key slides while sprinting",
        "Tecla de esquiva desliza durante a corrida",
        "La tecla de esquiva desliza durante la carrera",
        "La touche d’esquive fait glisser pendant le sprint",
        "冲刺时按闪避键滑铲",
        "衝刺時按閃避鍵滑鏟",
        "ダッシュ中に回避キーでスライド",
        "질주 중 회피 키로 슬라이드",
        "Клавиша уклонения запускает скольжение в спринте",
        "Beim Sprinten mit der Ausweichtaste rutschen"
    )
)

group(
    "dodge_settings",
    T(
        "Dodge",
        "Esquiva",
        "Esquiva",
        "Esquive",
        "闪避",
        "閃避",
        "回避",
        "회피",
        "Уклонение",
        "Ausweichen"
    )
)
option(
    "directional_jump_guard",
    T(
        "Filter shared-key jumps",
        "Filtrar pulos da tecla compartilhada",
        "Filtrar saltos de la tecla compartida",
        "Filtrer les sauts de la touche partagée",
        "过滤共用按键造成的跳跃",
        "過濾共用按鍵造成的跳躍",
        "共用キーの誤ジャンプを防止",
        "공용 키의 실수 점프 차단",
        "Фильтровать прыжки с общей клавиши",
        "Sprünge der gemeinsamen Taste filtern"
    )
)
option(
    "allow_sprint_dodge",
    T(
        "Allow dodge while sprinting",
        "Permitir esquiva durante a corrida",
        "Permitir esquivar durante la carrera",
        "Autoriser l’esquive pendant le sprint",
        "允许冲刺时闪避",
        "允許衝刺時閃避",
        "ダッシュ中の回避を許可",
        "질주 중 회피 허용",
        "Разрешить уклонение во время спринта",
        "Ausweichen beim Sprinten erlauben"
    )
)
option(
    "dodge_slide_assist",
    T(
        "Second dodge tap slides",
        "Segundo toque de esquiva desliza",
        "El segundo toque de esquiva desliza",
        "Une seconde esquive déclenche la glissade",
        "第二次闪避触发滑铲",
        "第二次閃避觸發滑鏟",
        "回避の2回目入力でスライド",
        "두 번째 회피 입력으로 슬라이드",
        "Второе нажатие уклонения запускает скольжение",
        "Zweites Ausweichen startet Rutschen"
    )
)
option(
    "dodge_hold_slide",
    T(
        "Hold dodge into slide",
        "Segurar esquiva inicia deslize",
        "Mantener esquiva inicia el deslizamiento",
        "Maintenir l’esquive enchaîne une glissade",
        "按住闪避衔接滑铲",
        "按住閃避銜接滑鏟",
        "回避長押しでスライドへ移行",
        "회피를 길게 눌러 슬라이드",
        "Удержание уклонения переходит в скольжение",
        "Ausweichen halten und ins Rutschen wechseln"
    )
)
option(
    "repeat_dodge_while_held",
    T(
        "Hold dodge to repeat",
        "Segurar esquiva para repetir",
        "Mantener esquiva para repetir",
        "Maintenir l’esquive pour répéter",
        "按住闪避以重复",
        "按住閃避以重複",
        "回避長押しで繰り返す",
        "회피를 길게 눌러 반복",
        "Удерживать уклонение для повтора",
        "Ausweichen für Wiederholung halten"
    )
)

group(
    "crouch_settings",
    T(
        "Crouch",
        "Agachamento",
        "Agacharse",
        "Accroupissement",
        "蹲伏",
        "蹲伏",
        "しゃがみ",
        "웅크리기",
        "Приседание",
        "Ducken"
    )
)
option(
    "smart_crouch_toggle",
    T(
        "Smart crouch toggle",
        "Alternância inteligente de agachamento",
        "Alternancia inteligente de agacharse",
        "Bascule intelligente de l’accroupissement",
        "智能蹲伏切换",
        "智慧蹲伏切換",
        "スマートしゃがみ切替",
        "스마트 웅크리기 전환",
        "Умное переключение приседания",
        "Intelligentes Umschalten der Ducken-Funktion"
    )
)

group(
    "misc_settings",
    T(
        "Movement utility",
        "Utilidades de mobilidade",
        "Utilidades de movimiento",
        "Utilitaires de déplacement",
        "移动工具",
        "移動工具",
        "移動ユーティリティ",
        "이동 유틸리티",
        "Дополнительное движение",
        "Bewegungshilfen"
    )
)
option(
    "airborne_vault_assist",
    T(
        "Continue vault while airborne",
        "Continuar transposição enquanto estiver no ar",
        "Continuar el franqueo mientras se está en el aire",
        "Continuer le franchissement en l’air",
        "在空中继续翻越",
        "在空中繼續翻越",
        "空中でも乗り越え入力を維持",
        "공중에서도 넘기 입력 유지",
        "Продолжать преодоление препятствия в воздухе",
        "Übersteigen in der Luft fortsetzen"
    )
)
option(
    "sprint_recovery_pause",
    T(
        "Pause sprint for stamina recovery",
        "Pausar corrida para recuperar vigor",
        "Pausar la carrera para recuperar aguante",
        "Suspendre le sprint pour récupérer l’endurance",
        "暂停冲刺以恢复耐力",
        "暫停衝刺以恢復耐力",
        "スタミナ回復のためダッシュを一時停止",
        "스태미나 회복을 위해 질주 일시 중지",
        "Приостанавливать спринт для восстановления выносливости",
        "Sprint zur Ausdauererholung pausieren"
    )
)

option(
    "edge_guard_enabled",
    T(
        "Enable fall check",
        "Ativar verificação de queda",
        "Activar comprobación de caída",
        "Activer la vérification antichute",
        "启用坠落检查",
        "啟用墜落檢查",
        "落下チェックを有効化",
        "추락 검사 활성화",
        "Включить проверку падения",
        "Absturzprüfung aktivieren"
    ),
    T(
        "Checks for landing support before selected inputs. It blocks only when the current floor probe works and every target sample reports a deep drop.",
        "Verifica apoio para aterrissagem antes das entradas selecionadas. Só bloqueia quando a leitura do piso atual funciona e todas as amostras de destino indicam queda profunda.",
        "Comprueba el apoyo de aterrizaje antes de las entradas seleccionadas. Solo bloquea si la lectura del suelo actual funciona y todas las muestras de destino indican una caída profunda.",
        "Vérifie l'appui d'atterrissage avant les entrées choisies. Ne bloque que si le sol actuel est détecté et que tous les échantillons cibles indiquent une chute profonde.",
        "在选定输入前检查落脚支撑。仅当当前地面探测有效且所有目标采样均显示深坠落时才阻止。",
        "在選定輸入前檢查落腳支撐。僅當目前地面探測有效且所有目標取樣均顯示深墜落時才阻止。",
        "選択した入力の前に着地点を確認します。現在の床検出が成功し、全対象サンプルが深い落下を示す場合のみブロックします。",
        "선택한 입력 전에 착지 지지면을 확인합니다. 현재 바닥 검사가 성공하고 모든 대상 샘플이 깊은 낙하를 나타낼 때만 차단합니다.",
        "Проверяет опору перед выбранными действиями. Блокирует только при исправной проверке текущего пола и глубоком падении во всех целевых точках.",
        "Prüft vor ausgewählten Eingaben die Landefläche. Blockiert nur, wenn die Bodenprüfung funktioniert und alle Zielproben einen tiefen Fall melden."
    )
)
option(
    "edge_guard_jump",
    T(
        "Check jumps",
        "Verificar pulos",
        "Comprobar saltos",
        "Vérifier les sauts",
        "检查跳跃",
        "檢查跳躍",
        "ジャンプを確認",
        "점프 검사",
        "Проверять прыжки",
        "Sprünge prüfen"
    )
)
option(
    "edge_guard_dodge",
    T(
        "Check dodges",
        "Verificar esquivas",
        "Comprobar esquivas",
        "Vérifier les esquives",
        "检查闪避",
        "檢查閃避",
        "回避を確認",
        "회피 검사",
        "Проверять уклонения",
        "Ausweichen prüfen"
    )
)
option(
    "edge_guard_dash",
    T(
        "Check dash abilities (experimental)",
        "Verificar habilidades de avanço (experimentais)",
        "Comprobar habilidades de avance (experimentales)",
        "Vérifier les capacités de ruée (expérimentales)",
        "检查突进技能（实验性）",
        "檢查突進技能（實驗性）",
        "突進アビリティを確認（実験的）",
        "돌진 능력 검사 (실험적)",
        "Проверять способности с рывком (экспериментально)",
        "Ansturmfähigkeiten prüfen (experimentell)"
    ),
    T(
        "Experimental: may block a valid targeted dash near complex ramps. Disabled by default.",
        "Experimental: pode bloquear um avanço válido perto de rampas complexas. Desativado por padrão.",
        "Experimental: puede bloquear un desplazamiento válido cerca de rampas complejas. Desactivado por defecto.",
        "Expérimental : peut bloquer une ruée valide près de rampes complexes. Désactivé par défaut.",
        "实验功能：在复杂坡道附近可能阻止有效冲刺。默认关闭。",
        "實驗功能：在複雜坡道附近可能阻止有效衝刺。預設關閉。",
        "実験的機能です。複雑な坂付近で有効なダッシュを止める場合があります。既定では無効です。",
        "실험 기능: 복잡한 경사로 근처에서 정상 돌진을 차단할 수 있습니다. 기본 비활성화입니다.",
        "Экспериментально: может блокировать допустимый рывок у сложных пандусов. По умолчанию выключено.",
        "Experimentell: Kann einen gültigen Ansturm nahe komplexer Rampen blockieren. Standardmäßig aus."
    )
)
option(
    "edge_warning_message",
    T(
        "Notify when input is blocked",
        "Avisar quando um comando for bloqueado",
        "Avisar cuando se bloquee un comando",
        "Signaler lorsqu’une commande est bloquée",
        "输入被阻止时通知",
        "輸入被阻止時通知",
        "入力を止めたときに通知",
        "입력 차단 시 알림",
        "Сообщать о блокировке ввода",
        "Bei blockierter Eingabe benachrichtigen"
    )
)
option(
    "edge_probe_distance",
    T(
        "Jump and dodge check reach",
        "Alcance da verificação de pulo e esquiva",
        "Alcance de comprobación de salto y esquiva",
        "Portée de vérification des sauts et esquives",
        "跳跃和闪避检查距离",
        "跳躍和閃避檢查距離",
        "ジャンプ・回避の確認距離",
        "점프 및 회피 검사 거리",
        "Дальность проверки прыжка и уклонения",
        "Prüfweite für Sprung und Ausweichen"
    ),
    T(
        "Horizontal distance used to sample a possible landing after jump or dodge.",
        "Distância horizontal usada para verificar possível aterrissagem após pulo ou esquiva.",
        "Distancia horizontal usada para comprobar un posible aterrizaje tras salto o esquiva.",
        "Distance horizontale utilisée pour vérifier un atterrissage après saut ou esquive.",
        "用于采样跳跃或闪避后可能落脚点的水平距离。",
        "用於取樣跳躍或閃避後可能落腳點的水平距離。",
        "ジャンプまたは回避後の着地点を調べる水平距離です。",
        "점프 또는 회피 후 착지 가능 지점을 검사하는 수평 거리입니다.",
        "Горизонтальная дальность проверки места приземления после прыжка или уклонения.",
        "Horizontale Entfernung zur Prüfung einer möglichen Landung nach Sprung oder Ausweichen."
    )
)
option(
    "dash_edge_probe_distance",
    T(
        "Dash check reach",
        "Alcance da verificação de avanço",
        "Alcance de comprobación de avance",
        "Portée de vérification des ruées",
        "突进检查距离",
        "突進檢查距離",
        "突進の確認距離",
        "돌진 검사 거리",
        "Дальность проверки рывка",
        "Prüfweite für Sturmfähigkeiten"
    )
)
option(
    "unsafe_drop_depth",
    T(
        "Dangerous drop threshold",
        "Limite de queda perigosa",
        "Umbral de caída peligrosa",
        "Seuil de chute dangereuse",
        "危险坠落阈值",
        "危險墜落閾值",
        "危険な落下のしきい値",
        "위험 낙하 기준",
        "Порог опасного падения",
        "Grenzwert für gefährliche Stürze"
    ),
    T(
        "No support within this vertical depth is treated as a dangerous drop.",
        "Ausência de apoio dentro desta profundidade vertical é tratada como queda perigosa.",
        "La ausencia de apoyo dentro de esta profundidad vertical se considera una caída peligrosa.",
        "L'absence d'appui dans cette profondeur verticale est considérée comme une chute dangereuse.",
        "在此垂直深度内无支撑将视为危险坠落。",
        "在此垂直深度內無支撐將視為危險墜落。",
        "この垂直範囲内に足場がない場合、危険な落下と判断します。",
        "이 수직 깊이 안에 지지면이 없으면 위험한 낙하로 간주합니다.",
        "Отсутствие опоры в пределах этой глубины считается опасным падением.",
        "Fehlender Untergrund innerhalb dieser Tiefe gilt als gefährlicher Fall."
    )
)

group(
    "advanced_sprint_settings",
    T(
        "Fine-tune sprint",
        "Ajuste fino de corrida",
        "Ajuste fino de carrera",
        "Réglage avancé du sprint",
        "冲刺微调",
        "衝刺微調",
        "ダッシュ詳細設定",
        "질주 세부 조정",
        "Точная настройка спринта",
        "Sprint-Feineinstellung"
    ),
    T(
        "Used only when Sprint style is Custom. Presets update these switches automatically.",
        "Usado somente quando Estilo de corrida está em Personalizado. Os modos prontos ajustam estas opções automaticamente.",
        "Solo se usa cuando Estilo de carrera está en Personalizado. Los modos predefinidos ajustan estas opciones automáticamente.",
        "Utilisé uniquement lorsque Style de sprint est réglé sur Personnalisé. Les préréglages modifient automatiquement ces options.",
        "仅在冲刺方式设为自定义时使用。预设会自动调整这些选项。",
        "僅在衝刺方式設為自訂時使用。預設會自動調整這些選項。",
        "ダッシュ方式がカスタムの場合のみ使用します。プリセットでは自動的に設定されます。",
        "질주 방식이 사용자 지정일 때만 사용합니다. 프리셋은 이 옵션들을 자동으로 조정합니다.",
        "Используется только в пользовательском режиме спринта. Готовые режимы настраивают эти параметры автоматически.",
        "Wird nur beim benutzerdefinierten Sprintverhalten verwendet. Voreinstellungen setzen diese Optionen automatisch."
    )
)

group(
    "advanced_ledge_settings",
    T(
        "Fall-check distances",
        "Distâncias da verificação de queda",
        "Distancias de comprobación de caída",
        "Distances de vérification antichute",
        "坠落检查距离",
        "墜落檢查距離",
        "落下チェック距離",
        "추락 검사 거리",
        "Дистанции проверки падения",
        "Absturz-Prüfdistanzen"
    ),
    T(
        "Advanced reach and depth values. Keep the defaults unless the check is too strict or too permissive.",
        "Valores avançados de alcance e profundidade. Mantenha os padrões, salvo se a verificação estiver rígida ou permissiva demais.",
        "Valores avanzados de alcance y profundidad. Mantén los valores predeterminados salvo que la comprobación sea demasiado estricta o permisiva.",
        "Valeurs avancées de portée et de profondeur. Conservez les valeurs par défaut sauf si la vérification est trop stricte ou trop permissive.",
        "高级距离和深度数值。除非检查过严或过松，否则请保留默认值。",
        "進階距離和深度數值。除非檢查過嚴或過鬆，否則請保留預設值。",
        "確認距離と深さの詳細設定です。判定が厳しすぎる、または緩すぎる場合以外は既定値を推奨します。",
        "검사 거리와 깊이의 고급 설정입니다. 판정이 너무 엄격하거나 느슨하지 않다면 기본값을 유지하세요.",
        "Расширенные значения дальности и глубины. Оставьте значения по умолчанию, если проверка не слишком строгая или мягкая.",
        "Erweiterte Werte für Reichweite und Tiefe. Behalte die Standardwerte bei, sofern die Prüfung nicht zu streng oder zu großzügig ist."
    )
)

group(
    "debug_settings",
    T(
        "Diagnostic switches",
        "Opções de diagnóstico",
        "Opciones de diagnóstico",
        "Options de diagnostic",
        "诊断选项",
        "診斷選項",
        "診断オプション",
        "진단 옵션",
        "Параметры диагностики",
        "Diagnoseoptionen"
    ),
    T(
        "Developer-oriented logs for troubleshooting. Leave disabled during normal play.",
        "Registros voltados à solução de problemas. Deixe desativado durante o jogo normal.",
        "Registros para solucionar problemas. Déjalos desactivados durante el juego normal.",
        "Journaux destinés au dépannage. Laissez-les désactivés pendant une partie normale.",
        "用于故障排查的开发日志。正常游戏时请保持关闭。",
        "用於疑難排解的開發記錄。正常遊戲時請保持關閉。",
        "トラブル対策用の開発ログです。通常プレイでは無効のままにしてください。",
        "문제 해결용 개발 로그입니다. 일반 플레이 중에는 비활성화하세요.",
        "Журналы для поиска неисправностей. Во время обычной игры оставьте их выключенными.",
        "Entwicklerprotokolle zur Fehlersuche. Im normalen Spiel deaktiviert lassen."
    )
)

group(
    "diagnostics_group",
    T(
        "MSF notes",
        "Notas do MSF",
        "Notas de MSF",
        "Notes MSF",
        "MSF 说明",
        "MSF 說明",
        "MSFノート",
        "MSF 안내",
        "Сведения MSF",
        "MSF-Hinweise"
    ),
    T(
        "Optional diagnostic messages and project information.",
        "Mensagens opcionais de diagnóstico e informações do projeto.",
        "Mensajes de diagnóstico opcionales e información del proyecto.",
        "Messages de diagnostic facultatifs et informations sur le projet.",
        "可选的诊断消息和项目信息。",
        "可選的診斷訊息和專案資訊。",
        "任意の診断メッセージとプロジェクト情報です。",
        "선택적 진단 메시지와 프로젝트 정보입니다.",
        "Необязательные диагностические сообщения и сведения о проекте.",
        "Optionale Diagnosemeldungen und Projektinformationen."
    )
)
option(
    "edge_trace_enabled",
    T(
        "Log fall-check failures",
        "Registrar falhas da verificação de queda",
        "Registrar fallos de la comprobación de caída",
        "Journaliser les échecs de vérification antichute",
        "记录坠落检查故障",
        "記錄墜落檢查故障",
        "落下チェック失敗をログ出力",
        "추락 검사 실패 기록",
        "Записывать сбои проверки падения",
        "Fehler der Absturzprüfung protokollieren"
    )
)
option(
    "ability_trace_enabled",
    T(
        "Ability recovery messages",
        "Mensagens da recuperação de habilidade",
        "Mensajes de recuperación de habilidad",
        "Messages de récupération de capacité",
        "技能恢复消息",
        "技能恢復訊息",
        "アビリティ復旧メッセージ",
        "능력 복구 메시지",
        "Сообщения восстановления способности",
        "Meldungen zur Fähigkeitswiederholung"
    )
)
option(
    "weapon_action_trace_enabled",
    T(
        "Weapon action recovery messages",
        "Mensagens da recuperação de ações da arma",
        "Mensajes de recuperación de acciones del arma",
        "Messages de récupération des actions d’arme",
        "武器动作恢复消息",
        "武器動作恢復訊息",
        "武器アクション復旧メッセージ",
        "무기 동작 복구 메시지",
        "Сообщения восстановления действий оружия",
        "Meldungen zur Wiederholung von Waffenaktionen"
    )
)
option(
    "equipment_trace_enabled",
    T(
        "Equipment recovery messages",
        "Mensagens da recuperação de equipamento",
        "Mensajes de recuperación de equipo",
        "Messages de récupération de l’équipement",
        "装备切换恢复消息",
        "裝備切換恢復訊息",
        "装備切替復旧メッセージ",
        "장비 전환 복구 메시지",
        "Сообщения восстановления смены снаряжения",
        "Meldungen zur Ausrüstungswiederholung"
    )
)
option(
    "movement_trace_enabled",
    T(
        "Movement flow messages",
        "Mensagens do fluxo de movimento",
        "Mensajes del flujo de movimiento",
        "Messages du flux de déplacement",
        "移动流程消息",
        "移動流程訊息",
        "移動フローメッセージ",
        "이동 흐름 메시지",
        "Сообщения управления движением",
        "Meldungen zum Bewegungsablauf"
    )
)

localization.status_on = T("On", "Ativo", "Activo", "Activé", "开启", "開啟", "オン", "켜짐", "Вкл.", "Ein")
localization.status_off =
    T("Off", "Inativo", "Inactivo", "Désactivé", "关闭", "關閉", "オフ", "꺼짐", "Выкл.", "Aus")
localization.runtime_status_line = T(
    "MSF %s | Ability %s | Special %s | Swap %s | Movement %s | Fall check %s",
    "MSF %s | Habilidade %s | Especial %s | Troca %s | Movimento %s | Verificação de queda %s",
    "MSF %s | Habilidad %s | Especial %s | Cambio %s | Movimiento %s | Comprobación de caída %s",
    "MSF %s | Capacité %s | Spécial %s | Changement %s | Déplacement %s | Vérification antichute %s",
    "MSF %s | 技能 %s | 特殊动作 %s | 切换 %s | 移动 %s | 坠落检查 %s",
    "MSF %s | 技能 %s | 特殊動作 %s | 切換 %s | 移動 %s | 墜落檢查 %s",
    "MSF %s | アビリティ %s | 特殊 %s | 切替 %s | 移動 %s | 落下確認 %s",
    "MSF %s | 능력 %s | 특수 동작 %s | 교체 %s | 이동 %s | 추락 검사 %s",
    "MSF %s | Способность %s | Спецдействие %s | Смена %s | Движение %s | Проверка падения %s",
    "MSF %s | Fähigkeit %s | Spezialaktion %s | Wechsel %s | Bewegung %s | Absturzprüfung %s"
)

group(
    "thanks_footer",
    T(
        "Special thanks — Chio and Potty",
        "Agradecimentos especiais — Chio e Potty",
        "Agradecimientos especiales — Chio y Potty",
        "Remerciements particuliers — Chio et Potty",
        "特别感谢 — Chio 和 Potty",
        "特別感謝 — Chio 與 Potty",
        "スペシャルサンクス — Chio と Potty",
        "특별 감사 — Chio와 Potty",
        "Особая благодарность — Chio и Potty",
        "Besonderer Dank — Chio und Potty"
    ),
    T(
        "Thank you both for giving me the idea that became Me Securum Facio.",
        "Obrigado aos dois por me darem a ideia que se tornou o Me Securum Facio.",
        "Gracias a ambos por darme la idea que se convirtió en Me Securum Facio.",
        "Merci à vous deux de m’avoir donné l’idée qui est devenue Me Securum Facio.",
        "感谢你们两位提出了最终成为 Me Securum Facio 的创意。",
        "感謝你們兩位提出了最終成為 Me Securum Facio 的創意。",
        "Me Securum Facioのきっかけとなるアイデアをくれたお二人に感謝します。",
        "Me Securum Facio의 시작이 된 아이디어를 준 두 분께 감사드립니다.",
        "Спасибо вам обоим за идею, которая воплотилась в Me Securum Facio.",
        "Vielen Dank euch beiden für die Idee, aus der Me Securum Facio entstanden ist."
    )
)

group(
    "thanks_message",
    T(
        "Thank you both for giving me the idea that became this mod.",
        "Obrigado aos dois por me darem a ideia que se tornou este mod.",
        "Gracias a ambos por darme la idea que se convirtió en este mod.",
        "Merci à vous deux de m’avoir donné l’idée qui est devenue ce mod.",
        "感谢你们两位提出了最终成为这个模组的创意。",
        "感謝你們兩位提出了最終成為這個模組的創意。",
        "このModのきっかけとなるアイデアをくれたお二人に感謝します。",
        "이 모드의 시작이 된 아이디어를 준 두 분께 감사드립니다.",
        "Спасибо вам обоим за идею, которая воплотилась в этом моде.",
        "Vielen Dank euch beiden für die Idee, aus der diese Mod entstanden ist."
    ),
    T(
        "Chio and Potty inspired the original idea for Me Securum Facio.",
        "Chio e Potty inspiraram a ideia original do Me Securum Facio.",
        "Chio y Potty inspiraron la idea original de Me Securum Facio.",
        "Chio et Potty ont inspiré l’idée originale de Me Securum Facio.",
        "Chio 和 Potty 启发了 Me Securum Facio 的最初创意。",
        "Chio 與 Potty 啟發了 Me Securum Facio 的最初創意。",
        "ChioとPottyがMe Securum Facioの原案を与えてくれました。",
        "Chio와 Potty가 Me Securum Facio의 최초 아이디어에 영감을 주었습니다.",
        "Chio и Potty вдохновили первоначальную идею Me Securum Facio.",
        "Chio und Potty inspirierten die ursprüngliche Idee zu Me Securum Facio."
    )
)

localization.thanks_button_text = T(
    "Thank them",
    "Agradecer",
    "Dar las gracias",
    "Les remercier",
    "表示感谢",
    "表示感謝",
    "感謝を表示",
    "감사 표시",
    "Поблагодарить",
    "Dank anzeigen"
)

return localization
