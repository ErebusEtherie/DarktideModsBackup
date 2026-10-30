local function all_locales(text)
	return {en = text, ["zh-cn"] = text, ru = text, fr = text, es = text, de = text}
end

local localization = {
	group_classes = all_locales("Classes"),
	conversion_enabled_description = all_locales("Applies presentation-level conversion to Ogryn and Skitarii free text. Other classes preserve typed text while retaining themed prefabs."),
	preset_praise = all_locales("Praise"),
	preset_praise_description = all_locales("Randomizes exact messages: praise, emp, emperor, emprah, omni, omnissiah, praise the emperor, praise the omnissiah, for the emperor."),
}

local classes = {
	veteran = {"Veteran", "Uses disciplined squad-vox phrasing and military acknowledgements."},
	zealot = {"Zealot", "Uses devotional litanies and proclamations of faith."},
	psyker = {"Psyker", "Uses warp-touched whispers and unsettling observations."},
	ogryn = {"Ogryn", "Uses direct, enthusiastic phrasing fit for the biggest member of the squad."},
	arbites = {"Arbites", "Uses formal Lex Imperialis notices, judgements, and authorizations."},
	hive_scum = {"Hive Scum", "Uses underhive slang and discreet gang-channel framing."},
	skitarii = {"Skitarii", "Uses the original machine casing, 1337 substitutions, and transmission artifacts."},
}

for class_id, class in pairs(classes) do
	localization["class_" .. class_id] = all_locales(class[1])
	localization["class_" .. class_id .. "_description"] = all_locales(class[2])
end

return localization
