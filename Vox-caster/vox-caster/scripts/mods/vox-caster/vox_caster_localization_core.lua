local mod = get_mod("vox-caster")

local function localized(en, zh_cn, ru, fr, es, de)
	return {
		en = en,
		["zh-cn"] = zh_cn,
		ru = ru,
		fr = fr,
		es = es,
		de = de,
	}
end

local mod_title = "{#color(255,64,0)}V"
	.. "{#color(255,84,0)}o"
	.. "{#color(255,104,0)}x"
	.. "{#color(255,124,0)}-"
	.. "{#color(255,144,0)}c"
	.. "{#color(255,164,0)}a"
	.. "{#color(255,184,0)}s"
	.. "{#color(255,204,0)}t"
	.. "{#color(255,228,30)}e"
	.. "{#color(255,255,128)}r"
	.. "{#reset()}"

return {
	mod_title = localized(mod_title, mod_title, mod_title, mod_title, mod_title, mod_title),
	mod_description = localized(
		"Lore inspired chat modification",
		"Lore inspired chat modification",
		"Lore inspired chat modification",
		"Lore inspired chat modification",
		"Lore inspired chat modification",
		"Lore inspired chat modification"
	),
	group_general = localized("General", "常规", "Общие", "Général", "General", "Allgemein"),
	conversion_enabled = localized("Text conversion", "文本转换", "Преобразование текста", "Conversion du texte", "Conversión de texto", "Textumwandlung"),
	conversion_enabled_description = localized(
		"Applies the active class's casing and voice style to non-prefab chat.",
		"Applies the active class's casing and voice style to non-prefab chat.",
		"Applies the active class's casing and voice style to non-prefab chat.",
		"Applies the active class's casing and voice style to non-prefab chat.",
		"Applies the active class's casing and voice style to non-prefab chat.",
		"Applies the active class's casing and voice style to non-prefab chat."
	),
	prefab_messages_enabled = localized("Prefab messages", "预制消息", "Готовые сообщения", "Messages prédéfinis", "Mensajes predefinidos", "Vorgefertigte Nachrichten"),
	prefab_messages_enabled_description = localized(
		"Enables exact-trigger prefab responses. Individual response groups can still be controlled below.",
		"启用精确触发的预制回复。仍可在下方单独控制各回复组。",
		"Включает готовые ответы по точному совпадению. Отдельные группы ответов по-прежнему настраиваются ниже.",
		"Active les réponses prédéfinies déclenchées par correspondance exacte. Chaque groupe reste configurable ci-dessous.",
		"Activa respuestas predefinidas mediante coincidencia exacta. Cada grupo puede seguir configurándose abajo.",
		"Aktiviert vorgefertigte Antworten bei exakter Übereinstimmung. Einzelne Gruppen bleiben unten einstellbar."
	),
	toggle_conversion = localized("Toggle text conversion", "切换文本转换", "Переключить преобразование текста", "Basculer la conversion du texte", "Alternar conversión de texto", "Textumwandlung umschalten"),
	toggle_conversion_description = localized(
		"Optional hotkey that switches Text conversion only. Unassigned by default.",
		"仅切换文本转换的可选快捷键。默认未分配。",
		"Необязательная клавиша, переключающая только преобразование текста. По умолчанию не назначена.",
		"Raccourci facultatif qui bascule uniquement la conversion du texte. Non attribué par défaut.",
		"Atajo opcional que solo alterna la conversión de texto. Sin asignar de forma predeterminada.",
		"Optionale Taste, die nur die Textumwandlung umschaltet. Standardmäßig nicht belegt."
	),
	announce_expedition_targets = localized("Announce expedition targets", "播报远征目标", "Объявлять цели экспедиции", "Annoncer les cibles d’expédition", "Anunciar objetivos de expedición", "Expeditionsziele ankündigen"),
	announce_expedition_targets_description = localized(
		"Sends the selected location, door, or extraction target to strike-team chat using the active class's voice style.",
		"使用 Skitarii 时，通过 Auspex 确认位置、门或撤离点目标后，将其发送到小队聊天。",
		"Отправляет выбранную точку, дверь или цель эвакуации в чат ударной группы после подтверждения на ауспексе за скитария.",
		"Envoie le lieu, la porte ou la cible d’extraction sélectionnée dans le chat de l’équipe après confirmation avec l’Auspex en jouant un Skitarii.",
		"Envía la ubicación, puerta u objetivo de extracción seleccionado al chat del equipo tras confirmarlo con el Auspex mientras juegas como Skitarii.",
		"Sendet das gewählte Orts-, Tür- oder Extraktionsziel an den Einsatzteam-Chat, wenn es beim Spielen als Skitarii mit dem Auspex bestätigt wird."
	),
	effects_header = localized("Conversion", "转换", "Преобразование", "Conversion", "Conversión", "Umwandlung"),
	group_effects = localized("Conversion", "转换", "Преобразование", "Conversion", "Conversión", "Umwandlung"),
	leet_intensity = localized("1337 intensity", "1337 强度", "Интенсивность 1337", "Intensité 1337", "Intensidad 1337", "1337-Intensität"),
	leet_intensity_description = localized(
		"Controls 1337 substitutions. Slider 10 gives a 10% chance, the midpoint gives 30%, and maximum gives 50%.",
		"控制 1337 字符替换。滑块 10 为 10% 概率，中间值为 30%，最大值为 50%。",
		"Управляет заменами 1337. Уровень 10 даёт шанс 10%, середина — 30%, максимум — 50%.",
		"Contrôle les substitutions 1337. Le niveau 10 donne 10 % de chances, le milieu 30 % et le maximum 50 %.",
		"Controla las sustituciones 1337. El nivel 10 da un 10 %, el punto medio un 30 % y el máximo un 50 %.",
		"Steuert 1337-Ersetzungen. Stufe 10 ergibt 10 %, die Mitte 30 % und das Maximum 50 %."
	),
	artifact_intensity = localized("Artifact intensity", "干扰效果强度", "Интенсивность артефактов", "Intensité des artefacts", "Intensidad de artefactos", "Artefakt-Intensität"),
	artifact_intensity_description = localized(
		"Controls machine artifacts. At the midpoint, compact wrappers and tags have a 35% chance each. Maximum gives 50%, and grouped pipe wrappers unlock at 75.",
		"控制机械干扰效果。在中间值时，紧凑型包裹符和标签各有 35% 的概率。最大值为 50%，成组竖线包裹符在 75 时解锁。",
		"Управляет машинными артефактами. В средней точке компактные рамки и теги имеют шанс 35% каждый. Максимум даёт 50%, рамки из вертикальных черт доступны с уровня 75.",
		"Contrôle les artefacts mécaniques. Au milieu, les encadrements compacts et les balises ont chacun 35 % de chances. Le maximum donne 50 %, et les encadrements en barres groupées sont disponibles à partir de 75.",
		"Controla los artefactos mecánicos. En el punto medio, los marcos compactos y las etiquetas tienen un 35 % de probabilidad cada uno. El máximo da un 50 % y los marcos de barras agrupadas se desbloquean en 75.",
		"Steuert Maschinenartefakte. In der Mitte haben kompakte Rahmen und Tags jeweils 35 % Chance. Das Maximum ergibt 50 %, gruppierte Strich-Rahmen werden ab 75 freigeschaltet."
	),
	group_presets = localized("Prefabs", "预制消息", "Готовые сообщения", "Messages préfabriqués", "Mensajes prefabricados", "Vorgefertigte Nachrichten"),
	preset_gg = localized("GG", "GG", "GG", "GG", "GG", "GG"),
	preset_gg_description = localized(
		"Randomizes exact messages: gg, good game, well played, wp, ggwp.",
		"随机替换完整消息：gg、good game、well played、wp、ggwp。",
		"Случайно заменяет точные сообщения: gg, good game, well played, wp, ggwp.",
		"Remplace aléatoirement les messages exacts : gg, good game, well played, wp, ggwp.",
		"Sustituye aleatoriamente los mensajes exactos: gg, good game, well played, wp, ggwp.",
		"Ersetzt exakte Nachrichten zufällig: gg, good game, well played, wp, ggwp."
	),
	preset_nt = localized("NT", "NT", "NT", "NT", "NT", "NT"),
	preset_nt_description = localized(
		"Randomizes exact messages: nt, nice try, good effort.",
		"Randomizes exact messages: nt, nice try, good effort.",
		"Randomizes exact messages: nt, nice try, good effort.",
		"Randomizes exact messages: nt, nice try, good effort.",
		"Randomizes exact messages: nt, nice try, good effort.",
		"Randomizes exact messages: nt, nice try, good effort."
	),
	preset_hello = localized("Greetings", "问候", "Приветствия", "Salutations", "Saludos", "Begrüßungen"),
	preset_hello_description = localized(
		"Randomizes exact messages: hello, hi, greetings.",
		"随机替换完整消息：hello、hi、greetings。",
		"Случайно заменяет точные сообщения: hello, hi, greetings.",
		"Remplace aléatoirement les messages exacts : hello, hi, greetings.",
		"Sustituye aleatoriamente los mensajes exactos: hello, hi, greetings.",
		"Ersetzt exakte Nachrichten zufällig: hello, hi, greetings."
	),
	preset_cya = localized("Farewells", "告别", "Прощания", "Adieux", "Despedidas", "Verabschiedungen"),
	preset_cya_description = localized(
		"Randomizes exact messages: cya, bye, goodbye.",
		"随机替换完整消息：cya、bye、goodbye。",
		"Случайно заменяет точные сообщения: cya, bye, goodbye.",
		"Remplace aléatoirement les messages exacts : cya, bye, goodbye.",
		"Sustituye aleatoriamente los mensajes exactos: cya, bye, goodbye.",
		"Ersetzt exakte Nachrichten zufällig: cya, bye, goodbye."
	),
	preset_thanks = localized("Thanks", "感谢", "Благодарность", "Remerciements", "Agradecimientos", "Dank"),
	preset_thanks_description = localized(
		"Randomizes exact messages: thanks, thank you, thankyou.",
		"随机替换完整消息：thanks、thank you、thankyou。",
		"Случайно заменяет точные сообщения: thanks, thank you, thankyou.",
		"Remplace aléatoirement les messages exacts : thanks, thank you, thankyou.",
		"Sustituye aleatoriamente los mensajes exactos: thanks, thank you, thankyou.",
		"Ersetzt exakte Nachrichten zufällig: thanks, thank you, thankyou."
	),
	preset_affirmative = localized("Affirmative", "肯定", "Подтверждение", "Affirmatif", "Afirmativo", "Bestätigung"),
	preset_affirmative_description = localized(
		"Randomizes exact messages: yes, yep, yeah, affirmative.",
		"随机替换完整消息：yes、yep、yeah、affirmative。",
		"Случайно заменяет точные сообщения: yes, yep, yeah, affirmative.",
		"Remplace aléatoirement les messages exacts : yes, yep, yeah, affirmative.",
		"Sustituye aleatoriamente los mensajes exactos: yes, yep, yeah, affirmative.",
		"Ersetzt exakte Nachrichten zufällig: yes, yep, yeah, affirmative."
	),
	preset_negative = localized("Negative", "否定", "Отрицание", "Négatif", "Negativo", "Ablehnung"),
	preset_negative_description = localized(
		"Randomizes exact messages: no, nope, nah, negative.",
		"随机替换完整消息：no、nope、nah、negative。",
		"Случайно заменяет точные сообщения: no, nope, nah, negative.",
		"Remplace aléatoirement les messages exacts : no, nope, nah, negative.",
		"Sustituye aleatoriamente los mensajes exactos: no, nope, nah, negative.",
		"Ersetzt exakte Nachrichten zufällig: no, nope, nah, negative."
	),
	preset_apology = localized("Apologies", "道歉", "Извинения", "Excuses", "Disculpas", "Entschuldigungen"),
	preset_apology_description = localized(
		"Randomizes exact messages: oops, my bad, sorry, apologies.",
		"随机替换完整消息：oops、my bad、sorry、apologies。",
		"Случайно заменяет точные сообщения: oops, my bad, sorry, apologies.",
		"Remplace aléatoirement les messages exacts : oops, my bad, sorry, apologies.",
		"Sustituye aleatoriamente los mensajes exactos: oops, my bad, sorry, apologies.",
		"Ersetzt exakte Nachrichten zufällig: oops, my bad, sorry, apologies."
	),
	preset_praise = localized("Praise", "Praise", "Praise", "Praise", "Praise", "Praise"),
	preset_praise_description = localized(
		"Randomizes exact messages: praise, emp, emperor, emprah, omni, omnissiah, praise the emperor, praise the omnissiah, for the emperor.",
		"Randomizes exact messages: praise, emp, emperor, emprah, omni, omnissiah, praise the emperor, praise the omnissiah, for the emperor.",
		"Randomizes exact messages: praise, emp, emperor, emprah, omni, omnissiah, praise the emperor, praise the omnissiah, for the emperor.",
		"Randomizes exact messages: praise, emp, emperor, emprah, omni, omnissiah, praise the emperor, praise the omnissiah, for the emperor.",
		"Randomizes exact messages: praise, emp, emperor, emprah, omni, omnissiah, praise the emperor, praise the omnissiah, for the emperor.",
		"Randomizes exact messages: praise, emp, emperor, emprah, omni, omnissiah, praise the emperor, praise the omnissiah, for the emperor."
	),
	preset_welcome = localized("Welcome", "不客气", "Не за что", "De rien", "De nada", "Gern geschehen"),
	preset_welcome_description = localized(
		"Randomizes exact messages: welcome, you're welcome, youre welcome, yw.",
		"随机替换完整消息：welcome、you're welcome、youre welcome、yw。",
		"Случайно заменяет точные сообщения: welcome, you're welcome, youre welcome, yw.",
		"Remplace aléatoirement les messages exacts : welcome, you're welcome, youre welcome, yw.",
		"Sustituye aleatoriamente los mensajes exactos: welcome, you're welcome, youre welcome, yw.",
		"Ersetzt exakte Nachrichten zufällig: welcome, you're welcome, youre welcome, yw."
	),
	preset_afk = localized("AFK", "AFK", "AFK", "AFK", "AFK", "AFK"),
	preset_afk_description = localized(
		"Randomizes exact messages: afk.",
		"Randomizes exact messages: afk.",
		"Randomizes exact messages: afk.",
		"Randomizes exact messages: afk.",
		"Randomizes exact messages: afk.",
		"Randomizes exact messages: afk."
	),
	preset_brb = localized("BRB", "BRB", "BRB", "BRB", "BRB", "BRB"),
	preset_brb_description = localized(
		"Randomizes exact messages: brb.",
		"Randomizes exact messages: brb.",
		"Randomizes exact messages: brb.",
		"Randomizes exact messages: brb.",
		"Randomizes exact messages: brb.",
		"Randomizes exact messages: brb."
	),
	preset_move = localized("Move", "Move", "Move", "Move", "Move", "Move"),
	preset_move_description = localized(
		"Randomizes exact messages: gogo, gogogo, run.",
		"Randomizes exact messages: gogo, gogogo, run.",
		"Randomizes exact messages: gogo, gogogo, run.",
		"Randomizes exact messages: gogo, gogogo, run.",
		"Randomizes exact messages: gogo, gogogo, run.",
		"Randomizes exact messages: gogo, gogogo, run."
	),
	status_enabled = localized("Text conversion enabled.", "文本转换已启用。", "Преобразование текста включено.", "Conversion du texte activée.", "Conversión de texto activada.", "Textumwandlung aktiviert."),
	status_disabled = localized("Text conversion disabled.", "文本转换已禁用。", "Преобразование текста выключено.", "Conversion du texte désactivée.", "Conversión de texto desactivada.", "Textumwandlung deaktiviert."),
}
