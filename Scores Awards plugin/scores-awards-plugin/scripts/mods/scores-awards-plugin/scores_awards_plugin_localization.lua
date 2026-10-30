local mod = get_mod("scores-awards-plugin")
mod.version = "1.2"

local function localized(en, zh_cn, ru, fr, es, de)
	return {en = en, ["zh-cn"] = zh_cn, ru = ru, fr = fr, es = es, de = de}
end

local ok, UISettings = pcall(mod.original_require, mod, "scripts/settings/ui/ui_settings")
if not ok then
	UISettings = {}
end

local function icon_from(settings, group, key)
	local icons = settings[group]
	return icons and icons[key] or nil
end

local title_symbol = UISettings.penance_font_icon
	or UISettings.penance_icon
	or icon_from(UISettings, "font_icons", "penance")
	or icon_from(UISettings, "ui_font_icons", "penance")
	or icon_from(UISettings, "menu_icons", "penance")
	or icon_from(UISettings, "hud_icons", "penance")
	or icon_from(UISettings, "font_icons", "achievement")
	or icon_from(UISettings, "ui_font_icons", "achievement")
	or icon_from(UISettings, "font_icons", "medal")
	or icon_from(UISettings, "ui_font_icons", "medal")
	or ""
local title_prefix = title_symbol ~= "" and "{#color(255,170,32)}"..title_symbol.." " or ""
local flashy_title = title_prefix
	.."{#color(255,64,0)}S{#color(255,112,0)}c{#color(255,160,0)}o{#color(255,208,0)}r{#color(255,246,80)}e{#color(255,255,128)}s "
	.."{#color(169,191,153)}Awards plugin{#reset()}"

return {
	mod_title = localized(flashy_title, flashy_title, flashy_title, flashy_title, flashy_title, flashy_title),
	mod_description = localized(
		"Gives awards to players in chat at the end of the mission. Requires Scores mod.",
		"在任务结束时为每位活跃的人类玩家分配一个奖励。需要 Scores。",
		"Назначает по одной награде каждому активному игроку в конце миссии. Требуется Scores.",
		"Attribue une récompense à chaque joueur humain actif en fin de mission. Nécessite Scores.",
		"Asigna un premio a cada jugador humano activo al final de la misión. Requiere Scores.",
		"Weist jedem aktiven menschlichen Spieler am Missionsende eine Auszeichnung zu. Benötigt Scores."
	),
	group_general = localized("General", "常规", "Общие", "Général", "General", "Allgemein"),
	award_announcements = localized("Awards", "奖励", "Награды", "Récompenses", "Premios", "Auszeichnungen"),
	award_announcements_description = localized(
		"Sends a team chat message at the end screen assigning one award to each active human player.",
		"在结算界面向团队聊天发送消息，为每位活跃的人类玩家分配一个奖励。",
		"Отправляет сообщение в командный чат на итоговом экране, назначая по одной награде каждому активному игроку.",
		"Envoie un message dans le chat d'équipe à l'écran de fin avec une récompense pour chaque joueur humain actif.",
		"Envía un mensaje al chat del equipo en la pantalla final asignando un premio a cada jugador humano activo.",
		"Sendet auf dem Abschlussbildschirm eine Teamchat-Nachricht mit einer Auszeichnung für jeden aktiven menschlichen Spieler."
	),
	award_announcements_local_only = localized("Local only", "仅本地", "Только локально", "Local uniquement", "Solo local", "Nur lokal"),
	award_announcements_local_only_description = localized(
		"Shows the end-screen award message only to you instead of sending it to team chat.",
		"仅向你显示结算界面的奖励消息，而不是发送到团队聊天。",
		"Показывает сообщение о наградах на итоговом экране только вам, не отправляя его в командный чат.",
		"Affiche le message de récompenses de fin uniquement pour vous au lieu de l'envoyer dans le chat d'équipe.",
		"Muestra el mensaje de premios final solo para ti en vez de enviarlo al chat del equipo.",
		"Zeigt die Auszeichnungsnachricht am Abschlussbildschirm nur dir an, statt sie in den Teamchat zu senden."
	),
	announcement_prefix = localized("[Scores] [Awards]", "[Scores] [奖励]", "[Scores] [Награды]", "[Scores] [Récompenses]", "[Scores] [Premios]", "[Scores] [Auszeichnungen]"),
	award_destroyer = localized("Destroyer", "毁灭者", "Разрушитель", "Destructeur", "Destructor", "Zerstörer"),
	award_slayer = localized("Slayer", "屠戮者", "Истребитель", "Tueur", "Aniquilador", "Schlächter"),
	award_survivalist = localized("Survivalist", "生存专家", "Выживальщик", "Survivant", "Superviviente", "Überlebenskünstler"),
	award_operative = localized("Operative", "干员", "Оперативник", "Agent", "Operativo", "Agent"),
	award_specialist = localized("Specialist", "特种猎手", "Специалист", "Spécialiste", "Especialista", "Spezialist"),
	award_elite_hunter = localized("Elite hunter", "精英猎手", "Охотник на элиту", "Chasseur d'élite", "Cazador de élites", "Elitejäger"),
	award_crowd_clearer = localized("Crowd clearer", "清场高手", "Чистильщик орд", "Nettoyeur de hordes", "Limpiador de hordas", "Hordenräumer"),
	award_boss_breaker = localized("Boss breaker", "首领粉碎者", "Крушитель боссов", "Briseur de boss", "Rompejefes", "Bossbrecher"),
	award_overkiller = localized("Overkiller", "溢出杀手", "Добиватель", "Exécuteur", "Aniquilador excesivo", "Overkiller"),
	award_sharpshooter = localized("Sharpshooter", "神射手", "Меткий стрелок", "Tireur d'élite", "Tirador experto", "Scharfschütze"),
	award_surgical = localized("Surgical", "精准打击", "Хирургическая точность", "Chirurgical", "Quirúrgico", "Chirurgisch"),
	award_deadeye = localized("Deadeye", "鹰眼", "Соколиный глаз", "Œil de lynx", "Ojo certero", "Adlerauge"),
	award_critical_edge = localized("Critical edge", "暴击大师", "Мастер критов", "Maître des critiques", "Maestro crítico", "Kritischer Meister"),
	award_gunner = localized("Gunner", "枪手", "Стрелок", "Tireur", "Artillero", "Schütze"),
	award_brawler = localized("Brawler", "格斗家", "Драчун", "Bagarreur", "Peleador", "Nahkämpfer"),
	award_lifeline = localized("Lifeline", "生命线", "Спасательный круг", "Soutien vital", "Salvavidas", "Lebensretter"),
	award_guardian = localized("Guardian", "守护者", "Страж", "Gardien", "Guardián", "Wächter"),
	award_coherent = localized("Coherent", "默契十足", "Сплочённый", "Cohérent", "Coherente", "Kohärent"),
	award_ability_specialist = localized("Ability specialist", "技能专家", "Специалист способностей", "Spécialiste des capacités", "Especialista en habilidades", "Fähigkeitenspezialist"),
	award_scavenger = localized("Scavenger", "拾荒者", "Собиратель", "Récupérateur", "Recolector", "Sammler"),
	award_plasteel_prospector = localized("Plasteel prospector", "塑钢勘探者", "Старатель пластали", "Prospecteur de plasteel", "Buscador de plastiacero", "Plasteel-Schürfer"),
	award_diamantine_prospector = localized("Diamantine prospector", "金刚晶勘探者", "Старатель диамантина", "Prospecteur de diamantine", "Buscador de diamantina", "Diamantine-Schürfer"),
	award_quartermaster = localized("Quartermaster", "军需官", "Квартирмейстер", "Intendant", "Intendente", "Quartiermeister"),
	award_ammo_efficient = localized("Ammo Efficient", "弹药高效", "Экономный стрелок", "Économe en munitions", "Eficiente con la munición", "Munitionseffizient"),
	award_bulwark = localized("Bulwark", "壁垒", "Оплот", "Rempart", "Baluarte", "Bollwerk"),
	award_hard_to_kill = localized("Hard to Kill", "难以击杀", "Живучий", "Dur à tuer", "Duro de matar", "Schwer zu töten"),
	award_untouchable = localized("Untouchable", "不可触碰", "Неприкасаемый", "Intouchable", "Intocable", "Unantastbar"),
	award_unstoppable = localized("Unstoppable", "势不可挡", "Неостановимый", "Inarrêtable", "Imparable", "Unaufhaltsam"),
	award_self_sufficient = localized("Self-sufficient", "自给自足", "Самодостаточный", "Autonome", "Autosuficiente", "Selbstversorger"),
	award_persistent = localized("Persistent", "坚持不懈", "Настойчивый", "Persévérant", "Persistente", "Beharrlich"),
	award_dependable = localized("Dependable", "可靠", "Надёжный", "Fiable", "Confiable", "Verlässlich"),
	award_steady = localized("Steady", "稳健", "Стойкий", "Constant", "Constante", "Beständig"),
}
