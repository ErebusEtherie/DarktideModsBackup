local localizations = {
	mod_name = {
		en = "Bubblelicious",
		es = "Bubblelicious",
		de = "Bubblelicious"
	},
	mod_description = {
		en = "Adds a HUD indicator showing the psyker shield's remaining time and health",
		es = "Muestra en el HUD el tiempo y la salud restantes del escudo psíquico",
		de = "Zeigt im HUD die verbleibende Zeit und Gesundheit des Psioniker-Schildes"
	},
	behavior_settings = {
		en = "Behavior Settings",
		es = "Configuración de Comportamiento",
		de = "Verhaltenseinstellungen"
	},
	show_as_non_psyker = {
		en = "Show for non-psyker",
		es = "Mostrar para no psíquicos",
		de = "Für Nicht-Psyker anzeigen"
	},
	show_as_non_psyker_tooltip = {
		en = "Show the indicator if you're not a psyker but have a shield psyker on the team",
		es = "Muestra el indicador si no eres psíquico pero tienes un psíquico con escudo en el equipo",
		de = "Zeigt die Anzeige an, wenn du kein Psyker bist, aber ein Psyker mit Schild in deinem Team ist"
	},
	only_my_shields = {
		en = "Only track my shields",
		es = "Solo rastrear mis escudos",
		de = "Nur meine Schilde verfolgen"
	},
	only_my_shields_tooltip = {
		en = "The indicator will only keep track of your own shields\n\nNote: Does not affect the previous setting",
		es = "El indicador solo rastreará tus propios escudos\n\nNota: No afecta a la configuración anterior",
		de = "Die Anzeige verfolgt nur deine eigenen Schilde\n\nHinweis: Beeinträchtigt die obere Einstellung nicht"
	},
	prioritize_closest_shield = {
		en = "Prioritize closest shield",
		es = "Priorizar el escudo más cercano",
		de = "Nächstgelegenen Schild priorisieren"
	},
	prioritize_closest_shield_tooltip = {
		en = "The indicator will show the status of the shield that is closest to you",
		es = "El indicador mostrará el estado del escudo más cercano a ti",
		de = "Die Anzeige zeigt den Status des Schildes an, das dir am nächsten ist"
	},
	effect_settings = {
		en = "FX Settings",
		es = "Configuración de FX",
		de = "FX-Einstellungen"
	},
	hud_element_scale = {
		en = "HUD element size",
		es = "Tamaño del elemento HUD",
		de = "HUD-Elementgröße"
	},
	hud_element_scale_tooltip = {
		en = "Default: 90",
		es = "Predeterminado: 90",
		de = "Standardwert: 90"
	},
	color_shift_enabled = {
		en = "HUD element color shifting",
		es = "Cambio de color del elemento HUD",
		de = "HUD-Element Farbwechsel"
	},
	color_shift_enabled_tooltip = {
		en = "HUD element border color changes based on the shield's health",
		es = "El borde del HUD cambia de color según la vida del escudo",
		de = "Der HUD-Rahmen wechselt die Farbe je nach HP des Schilds"
	},
	reflect_status_enabled = {
		en = "Shield color change",
		es = "Cambio de color del escudo",
		de = "Schildfarbenänderung"
	},
	reflect_status_enabled_tooltip = {
		en = "Changes the shield's color based on remaining shield hp",
		es = "Cambia el color del escudo según su vida",
		de = "Ändert die Schildfarbe basierend auf den verbleibenden Schild-HP"
	},
	reflect_status_opacity = {
		en = "Shield opacity",
		es = "Opacidad del escudo",
		de = "Schild-Deckkraft"
	},
	reflect_status_opacity_tooltip = {
		en = "The shield becomes more transparent the lower the value\n\nNote: only affects the sphere shield",
		es = "El escudo se vuelve más transparente cuanto menor sea el valor\n\nNota: solo afecta al escudo esférico",
		de = "Der Schild wird transparenter, je niedriger der Wert ist\n\nHinweis: Betrifft nur den Sphärenschild"
	},
	intense_bubble_border = {
		en = "Bold bubble outline",
		es = "Borde de burbuja grueso",
		de = "Dicke Blasenkontur"
	},
	intense_bubble_border_tooltip = {
		en = "Makes the shield's border easier to see.\nUseful if the shield is hard to see due to its transparency\n\nNote: only affects the sphere shield",
		es = "Hace que el borde del escudo sea más fácil de ver.\nÚtil si cuesta ver el escudo debido a su transparencia\n\nNota: solo afecta al escudo esférico",
		de = "Hebt den Rand des Schilds deutlicher hervor.\nNützlich, wenn der Schild aufgrund seiner Transparenz schwer zu erkennen ist\n\nHinweis: Betrifft nur den Sphärenschild"
	},
	border_pulse_enabled = {
		en = "Indicator border pulse",
		es = "Pulso del indicador",
		de = "HUD-Anzeigepuls"
	},
	border_pulse_enabled_tooltip = {
		en = "Enables a pulsing effect around the indicator's border",
		es = "Activa un efecto de pulso alrededor del borde del indicador",
		de = "Aktiviert einen pulsierenden Effekt um den Rand der Anzeige"
	},
	glow_threshold = {
		en = "Border glow threshold",
		es = "Umbral de brillo del borde",
		de = "Anzeige-Glühschwelle"
	},
	glow_threshold_tooltip = {
		en = "Sets when the indicator's border glow/pulse activates, based on remaining HP",
		es = "Define con cuánta vida restante se activa el resplandor/pulso del borde del indicador",
		de = "Aktiviert Leuchten/Pulsieren des HUD-Rahmens ab bestimmtem Rest-Leben"
	},
	audio_settings = {
		en = "Audio Settings",
		es = "Configuración de Audio",
		de = "Audioeinstellungen"
	},
	voiceline_enabled = {
		en = "Shield failing psyker voiceline",
		es = "Línea de voz de psíquico con escudo débil",
		de = "Psioniker-Sprachzeile bei niedrigem Schild"
	},
	voiceline_enabled_tooltip = {
		en = "Enables audio playback of the psyker's shield failing voiceline (only for yourself)",
		es = "Activa la línea de voz de fallo del escudo del psíquico (solo para ti)",
		de = "Aktiviert die Sprachzeile für den Schildausfall des Psykers (nur für dich selbst)"
	},
	play_vline_universal = {
		en = "Always play voiceline",
		es = "Reproducir siempre la línea de voz",
		de = "Sprachzeile immer abspielen"
	},
	play_vline_universal_tooltip = {
		en = "Will play the shield failing voiceline in the voice of the owner even if you're not a psyker or the shield is not yours (only for yourself)",
		es = "Reproducirá la línea de voz de fallo del escudo con la voz de su dueño, incluso si no eres psíquico o el escudo no es tuyo (solo para ti)",
		de = "Spielt die Sprachzeile für den Schildausfall mit der Stimme des Besitzers ab, auch wenn du kein Psyker bist oder der Schild nicht dir gehört (nur für dich selbst)"
	},
	play_vline_globally = {
		en = "Team-wide voiceline",
		es = "Línea de voz para todo el equipo",
		de = "Teamweite Sprachzeile"
	},
	play_vline_globally_tooltip = {
		en = "Allows your teammates to hear the shield failing voiceline\n\nnote: Triggering may vary based on the game's dialogue system queue",
		es = "Permite que tus compañeros de equipo escuchen la línea de voz de fallo del escudo\n\nnota: La reproducción puede variar según la cola del sistema de diálogos",
		de = "Ermöglicht es deinen Teammitgliedern, die Sprachzeile für den Schildausfall zu hören\n\nHinweis: Die Wiedergabe kann je nach Warteschlange des Dialogsystems variieren."
	},
	vline_threshold = {
		en = "Shield failing voiceline threshold",
		es = "Umbral de activación de línea de voz por escudo débil",
		de = "Schwellenwert für Sprachzeile bei niedrigem Schild"
	},
	vline_threshold_tooltip = {
		en = "Sets when the shield failing voiceline should be played, based on remaining HP",
		es = "Define cuándo se reproducirá la línea de voz de escudo en fallo, según la vida restante del escudo",
		de = "Legt fest, wann die Stimme für den fehlschlagenden Schild basierend auf der verbleibenden Schild-HP abgespielt wird"
	},
	color_settings = {
		en = "Color Settings",
		es = "Ajustes de Color",
		de = "Farbeinstellungen"
	},
	custom_colors_enabled = {
		en = "Use custom colors",
		es = "Usar colores personalizados",
		de = "Eigene Farben verwenden"
	},
	start_color = {
		en = "Starting Color (100%% HP)",
		es = "Color Inicial (100%% HP)",
		de = "Startfarbe (100%% HP)"
	},
	mid_color = {
		en = "Middle Color (50%% HP)",
		es = "Color Intermedio (50%% HP)",
		de = "Mittel-Farbe (50%% HP)"
	},
	end_color = {
		en = "Final Color (0%% HP)",
		es = "Color Final (0%% HP)",
		de = "Endfarbe (0%% HP)"
	},
	hud_position = {
		en = "Position in HUD",
		es = "Posición en el HUD",
		de = "HUD-Position"
	},
	reset_to_center = {
		en = "Reset to center of the screen",
		es = "Restablecer al centro de la pantalla",
		de = "Auf Bildschirmmitte zurücksetzen"
	},
	x_position = {
		en = "Horizontal Position",
		es = "Posición horizontal",
		de = "Horizontale Position"
	},
	x_position_tooltip = {
		en = "Based on percentages rather than pixels\nFor example: 50 would be the center of the screen\n\nDefault Value = 22\n\nnote: using Custom HUD will override these settings",
		es = "Basado en porcentajes en lugar de píxeles\nPor ejemplo: 50 corresponde al centro de la pantalla\n\nValor predeterminado = 22\n\nnota: El uso de Custom HUD anulará estos ajustes",
		de = "Basiert auf Prozentwerten statt auf Pixeln\nBeispiel: 50 entspricht der Bildschirmmitte\n\nStandardwert = 22\n\nHinweis: Die Verwendung von Custom HUD überschreibt diese Einstellungen"
	},
	y_position = {
		en = "Vertical Position",
		es = "Posición vertical",
		de = "Vertikale Position"
	},
	y_position_tooltip = {
		en = "Based on percentages rather than pixels\nFor example: 50 would be the center of the screen\n\nDefault Value = 16\n\nnote: using Custom HUD will override these settings",
		es = "Basado en porcentajes en lugar de píxeles\nPor ejemplo: 50 corresponde al centro de la pantalla\n\nValor predeterminado = 16\n\nnota: El uso de Custom HUD anulará estos ajustes",
		de = "Basiert auf Prozentwerten statt auf Pixeln\nBeispiel: 50 entspricht der Bildschirmmitte\n\nStandardwert = 16\n\nHinweis: Die Verwendung von Custom HUD überschreibt diese Einstellungen"
	}
}

return localizations