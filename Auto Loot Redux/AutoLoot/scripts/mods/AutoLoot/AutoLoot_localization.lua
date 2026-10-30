return {
	-- ───────────────────── ❀ ─────────────────────
	--  Mod Entry
	-- ───────────────────── ❀ ─────────────────────
	mod_name = {
		en = "Auto Loot",
		ru = "Автосбор лута",
	},
	mod_description = {
		en = "Automatically picks up crafting materials and other loot.",
		es = "Recoge automáticamente materiales de fabricación y otros objetos.",
		ru = "Auto Loot — Автоматически подбирает материалы для крафта и прочий лут.",
	},
	-- ───────────────────── ❀ ─────────────────────
	--  Aim Gate
	-- ───────────────────── ❀ ─────────────────────
	aim_limit = {
		en = "How closely you must aim",
		es = "Precisión de apuntado necesaria",
		ru = "Точность прицеливания",
	},
	aim_limit_description = {
		en = "An item is only taken when you are pointing within this many centimetres of it. At 75 it takes anything the game offers, the way older versions did.",
		es = "Un objeto solo se recoge cuando apuntas a no más de este número de centímetros de él. En 75 recoge todo lo que el juego ofrece, como hacían las versiones anteriores.",
		ru = "Предмет подбирается, только когда вы целитесь не дальше указанного числа сантиметров от него. При 75 подбирается всё, что предлагает игра, как в прежних версиях.",
	},
	press_delay_seconds = {
		en = "Wait before picking up",
		es = "Espera antes de recoger",
		ru = "Задержка перед подбором",
	},
	press_delay_seconds_description = {
		en = "Holds each pickup until the same item has been under your crosshair for this many seconds. 0 takes it the moment you look at it.",
		es = "Retrasa cada recogida hasta que el mismo objeto lleve este número de segundos bajo tu punto de mira. Con 0 se recoge en cuanto lo miras.",
		ru = "Откладывает подбор, пока один и тот же предмет не пробудет под прицелом указанное число секунд. При 0 подбирается сразу, как только вы на него посмотрите.",
	},
	-- ───────────────────── ❀ ─────────────────────
	--  Ammo Sliders
	-- ───────────────────── ❀ ─────────────────────
	ammo_clip_threshold = {
		en = "Ammo clip pickup threshold",
		es = "Umbral de recogida de cargadores de munición",
		ru = "Порог подбора малых обойм",
	},
	ammo_clip_threshold_description = {
		en = "Takes a small ammo clip when your spare ammo is at or below this percent of its maximum, not counting rounds loaded in your weapons. At 0 it only takes one when your spare ammo is empty.",
		es = "Recoge un cargador pequeño cuando tu munición de reserva está en este porcentaje de su máximo o por debajo, sin contar las balas cargadas en tus armas. En 0 solo lo recoge cuando la reserva está vacía.",
		ru = "Подбирает малую обойму, когда запас боеприпасов составляет не больше этого процента от максимума, не считая патронов в оружии. При 0 подбирает её, только когда запас пуст.",
	},
	ammo_bag_threshold = {
		en = "Ammo bag pickup threshold",
		es = "Umbral de recogida de bolsas de munición",
		ru = "Порог подбора больших сумок с патронами",
	},
	ammo_bag_threshold_description = {
		en = "Takes a large ammo bag when your spare ammo is at or below this percent of its maximum, not counting rounds loaded in your weapons. At 0 it only takes one when your spare ammo is empty.",
		es = "Recoge una bolsa de munición grande cuando tu munición de reserva está en este porcentaje de su máximo o por debajo, sin contar las balas cargadas en tus armas. En 0 solo la recoge cuando la reserva está vacía.",
		ru = "Подбирает большую сумку с патронами, когда запас боеприпасов составляет не больше этого процента от максимума, не считая патронов в оружии. При 0 подбирает её, только когда запас пуст.",
	},
	-- ───────────────────── ❀ ─────────────────────
	--  Groups & Stimms
	-- ───────────────────── ❀ ─────────────────────
	other_group = {
		en = "Other",
		es = "Otros",
		ru = "Прочее",
	},
	stimms_group = {
		en = "Stimms",
		es = "Estimulantes",
		ru = "Стимуляторы",
	},
	pickup_stimms = {
		en = "Automatically pick up stimms",
		es = "Recoger automáticamente estimulantes",
		ru = "Автоматически подбирать стимуляторы",
	},
	pickup_stimms_description = {
		en = "Turns stimm pickups on or off. When off, every other stimm option has no effect.",
		es = "Activa o desactiva la recogida de estimulantes. Si está desactivado, el resto de opciones de estimulantes no tiene efecto.",
		ru = "Включает или выключает подбор стимуляторов. Если опция выключена, остальные настройки стимуляторов не действуют.",
	},
	per_class_stimms = {
		en = "Per-class priorities",
		es = "Prioridades por clase",
		ru = "Приоритеты для каждого класса",
	},
	per_class_stimms_description = {
		en = "When off, one shared list is used for every class, reset to the default priorities (Med, Combat, Celerity, Concentration). Per-class lists are kept and come back when re-enabled.",
		es = "Cuando está desactivado, todas las clases comparten una única lista con las prioridades predeterminadas (Médico, Combate, Celeridad y Concentración). Las listas por clase se conservan y se restauran al volver a activarlo.",
		ru = "Если выключено, используется один общий список для всех классов, сброшенный к приоритетам по умолчанию (лечебный, боевой, скорости, концентрации). Списки для каждого класса сохраняются и возвращаются при повторном включении.",
	},
	stimm_med_enabled = {
		en = "{#color(80,255,120)}Med Stimm{#reset()}",
		es = "{#color(80,255,120)}Estimulante Médico{#reset()}",
		ru = "{#color(80,255,120)}Лечебный стимулятор{#reset()}",
	},
	stimm_med_enabled_description = {
		en = "The healing stimm. Restores 25% of max health or one health segment, whichever is higher, and heals corruption damage.",
		es = "El estimulante curativo. Restaura un 25 % de la salud máxima o un segmento de salud, lo que sea mayor, y cura el daño de corrupción.",
		ru = "Лечебный стимулятор. Восстанавливает 25% максимального здоровья или один сегмент здоровья, в зависимости от того, что больше, и излечивает повреждения от порчи.",
	},
	stimm_med_rank = {
		en = "Med Stimm priority",
		es = "Prioridad del estimulante Médico",
		ru = "Приоритет лечебного стимулятора",
	},
	stimm_med_rank_description = {
		en = "1 is the highest priority and 4 the lowest. A stimm with a lower number is swapped in over a held stimm with a higher number. Equal priority never swaps.",
		es = "1 es la prioridad más alta y 4 la más baja. Un estimulante con un número menor sustituye al que llevas si este tiene un número mayor. Si ambas prioridades son iguales, no se sustituye.",
		ru = "1 — наивысший приоритет, 4 — самый низкий. Стимулятор с меньшим номером заменяет имеющийся у вас стимулятор с большим номером. При равном приоритете замена не происходит.",
	},
	stimm_combat_enabled = {
		en = "{#color(255,90,40)}Combat Stimm{#reset()}",
		es = "{#color(255,90,40)}Estimulante de Combate{#reset()}",
		ru = "{#color(255,90,40)}Боевой стимулятор{#reset()}",
	},
	stimm_combat_enabled_description = {
		en = "The damage stimm. For 15 seconds: +25% Damage & Stagger power. +25% Rending (armour penetration). -33% Peril generation.",
		es = "El estimulante de daño. Durante 15 segundos: +25 % de daño y poder de tambaleo, +25 % de perforación de armadura y -33 % de generación de peligro.",
		ru = "Боевой стимулятор. На 15 секунд: +25% урона и силы оглушения. +25% пробивания брони. -33% накопления опасности.",
	},
	stimm_combat_rank = {
		en = "Combat Stimm priority",
		es = "Prioridad del estimulante de Combate",
		ru = "Приоритет боевого стимулятора",
	},
	stimm_combat_rank_description = {
		en = "1 is the highest priority and 4 the lowest. A stimm with a lower number is swapped in over a held stimm with a higher number. Equal priority never swaps.",
		es = "1 es la prioridad más alta y 4 la más baja. Un estimulante con un número menor sustituye al que llevas si este tiene un número mayor. Si ambas prioridades son iguales, no se sustituye.",
		ru = "1 — наивысший приоритет, 4 — самый низкий. Стимулятор с меньшим номером заменяет имеющийся у вас стимулятор с большим номером. При равном приоритете замена не происходит.",
	},
	stimm_celerity_enabled = {
		en = "{#color(70,170,255)}Celerity Stimm{#reset()}",
		es = "{#color(70,170,255)}Estimulante de Celeridad{#reset()}",
		ru = "{#color(70,170,255)}Стимулятор скорости{#reset()}",
	},
	stimm_celerity_enabled_description = {
		en = "The speed stimm. For 15 seconds: +15% reload speed, +20% attack speed, +25% peril quelling, -25% stamina cost of blocking and pushing, -50% sprint cost, and 25% faster charging for plasma guns, staves, Brain Burst, Smite and Assail.",
		es = "El estimulante de velocidad. Durante 15 segundos: +15 % de velocidad de recarga, +20 % de velocidad de ataque, +25 % de velocidad para disipar peligro, -25 % de coste de aguante al bloquear y empujar, -50 % de coste al esprintar y carga un 25 % más rápida con rifles de plasma, bastones, Estallido cerebral, Castigo y Asalto.",
		ru = "Стимулятор скорости. На 15 секунд: +15% скорости перезарядки, +20% скорости атаки, +25% скорости подавления опасности, -25% расхода выносливости на блоки и толчки, -50% расхода на спринт и на 25% более быстрая зарядка плазменных пушек, посохов, «Взрыва мозга», «Кары» и «Нападения».",
	},
	stimm_celerity_rank = {
		en = "Celerity Stimm priority",
		es = "Prioridad del estimulante de Celeridad",
		ru = "Приоритет стимулятора скорости",
	},
	stimm_celerity_rank_description = {
		en = "1 is the highest priority and 4 the lowest. A stimm with a lower number is swapped in over a held stimm with a higher number. Equal priority never swaps.",
		es = "1 es la prioridad más alta y 4 la más baja. Un estimulante con un número menor sustituye al que llevas si este tiene un número mayor. Si ambas prioridades son iguales, no se sustituye.",
		ru = "1 — наивысший приоритет, 4 — самый низкий. Стимулятор с меньшим номером заменяет имеющийся у вас стимулятор с большим номером. При равном приоритете замена не происходит.",
	},
	stimm_concentration_enabled = {
		en = "{#color(255,191,0)}Concentration Stimm{#reset()}",
		es = "{#color(255,191,0)}Estimulante de Concentración{#reset()}",
		ru = "{#color(255,191,0)}Стимулятор концентрации{#reset()}",
	},
	stimm_concentration_enabled_description = {
		en = "The ability stimm. For 15 seconds your combat ability recharges 4 times as fast (+300%).",
		es = "El estimulante de habilidad. Durante 15 segundos tu habilidad de combate se recarga 4 veces más rápido (+300 %).",
		ru = "Стимулятор способностей. На 15 секунд боевая способность восстанавливается в 4 раза быстрее (+300%).",
	},
	stimm_concentration_rank = {
		en = "Concentration Stimm priority",
		es = "Prioridad del estimulante de Concentración",
		ru = "Приоритет стимулятора концентрации",
	},
	stimm_concentration_rank_description = {
		en = "1 is the highest priority and 4 the lowest. A stimm with a lower number is swapped in over a held stimm with a higher number. Equal priority never swaps.",
		es = "1 es la prioridad más alta y 4 la más baja. Un estimulante con un número menor sustituye al que llevas si este tiene un número mayor. Si ambas prioridades son iguales, no se sustituye.",
		ru = "1 — наивысший приоритет, 4 — самый низкий. Стимулятор с меньшим номером заменяет имеющийся у вас стимулятор с большим номером. При равном приоритете замена не происходит.",
	},
	-- ───────────────────── ❀ ─────────────────────
	--  Ammo
	-- ───────────────────── ❀ ─────────────────────
	pickup_ammo = {
		en = "Automatically pick up ammo",
		es = "Recoger automáticamente munición",
		ru = "Автоматически подбирать боеприпасы",
	},
	auto_ammo_thresholds = {
		en = "Automatic ammo thresholds",
		es = "Umbrales de munición automáticos",
		ru = "Автоматические пороги боеприпасов",
	},
	auto_ammo_thresholds_description = {
		en = "Takes ammo only when the whole pickup fits, so no round is wasted, and adjusts for Havoc by itself. The two ammo pickup thresholds are ignored while this is on.",
		es = "Recoge munición solo cuando cabe entera, sin desperdiciar balas, y se ajusta sola a Havoc. Los dos umbrales de recogida de munición se ignoran mientras está activado.",
		ru = "Подбирает боеприпасы, только когда они помещаются полностью, чтобы ни один патрон не пропал, и сам учитывает Хавок. Пока опция включена, оба порога подбора боеприпасов не действуют.",
	},
	show_auto_ammo_threshold_notifications = {
		en = "Show automatic thresholds at mission start",
		es = "Mostrar los umbrales automáticos al iniciar la misión",
		ru = "Показывать автоматические пороги в начале миссии",
	},
	show_auto_ammo_threshold_notifications_description = {
		en = "Prints the two automatic thresholds to your chat window when a mission begins. Has no effect unless Automatic ammo thresholds is on.",
		es = "Muestra los dos umbrales automáticos en tu ventana de chat al comenzar una misión. No tiene efecto si los umbrales de munición automáticos están desactivados.",
		ru = "Выводит два автоматических порога в окно чата в начале миссии. Не действует, если автоматические пороги боеприпасов отключены.",
	},
	-- ───────────────────── ❀ ─────────────────────
	--  Loot & Chests
	-- ───────────────────── ❀ ─────────────────────
	pickup_materials = {
		en = "Automatically pick up crafting materials",
		es = "Recoger automáticamente materiales de fabricación",
		ru = "Автоматически подбирать материалы для крафта",
	},
	pickup_expedition_materials = {
		en = "Automatically pick up expedition materials",
		es = "Recoger automáticamente materiales de expedición",
		ru = "Автоматически подбирать материалы экспедиций",
	},
	pickup_event_items = {
		en = "Automatically pick up event items",
		es = "Recoger automáticamente objetos de evento",
		ru = "Автоматически подбирать предметы событий",
	},
	pickup_event_items_description = {
		en = "Picks up live event collectibles such as the Tainted, Defiled, and Corrupted Relics.",
		es = "Recoge los coleccionables de los eventos en curso, como las Reliquias Mancilladas, Profanadas y Corruptas.",
		ru = "Подбирает коллекционные предметы временных событий, такие как Испорченные, Осквернённые и Порченные реликвии.",
	},
	open_chests = {
		en = "Automatically open chests",
		es = "Abrir automáticamente los cofres",
		ru = "Автоматически открывать сундуки",
	},
	pickup_crates = {
		en = "Automatically pick up medical and ammo crates",
		es = "Recoger automáticamente cajas médicas y de munición",
		ru = "Автоматически подбирать медицинские ящики и ящики с боеприпасами",
	},
	pickup_crates_description = {
		en = "Only picks up a crate when your crate slot is empty.",
		es = "Solo recoge una caja cuando tu ranura de caja está vacía.",
		ru = "Подбирает ящик, только если ячейка для ящика пуста.",
	},
	-- ───────────────────── ❀ ─────────────────────
	--  Grenades
	-- ───────────────────── ❀ ─────────────────────
	pickup_grenades = {
		en = "Automatically pick up grenades",
		es = "Recoger automáticamente granadas",
		ru = "Автоматически подбирать гранаты",
	},
	grenades_threshold = {
		en = "Grenade pickup threshold",
		es = "Umbral de recogida de granadas",
		ru = "Порог подбора гранат",
	},
	grenades_threshold_description = {
		en = "Takes grenades when you carry this many or fewer. At 0 it only takes them when you have none.",
		es = "Recoge granadas cuando llevas esta cantidad o menos. En 0 solo las recoge cuando no te queda ninguna.",
		ru = "Подбирает гранаты, когда у вас их столько или меньше. При 0 подбирает, только когда гранат нет.",
	},
	skip_grenades_on_regen = {
		en = "Leave grenades when yours refill themselves",
		es = "Dejar granadas si las tuyas se recargan solas",
		ru = "Оставлять гранаты, если ваши восполняются сами",
	},
	skip_grenades_on_regen_description = {
		en = "Skips grenades while one of your talents refills them on its own, so they are left for the team.",
		es = "Omite las granadas mientras uno de tus talentos las recarga por sí solo, para dejarlas al equipo.",
		ru = "Пропускает гранаты, пока один из ваших талантов восполняет их сам, чтобы оставить их команде.",
	},
	grenadesammo_group = {
		en = "Grenades/Ammo",
		es = "Granadas/Munición",
		ru = "Гранаты/Боеприпасы",
	},
}
