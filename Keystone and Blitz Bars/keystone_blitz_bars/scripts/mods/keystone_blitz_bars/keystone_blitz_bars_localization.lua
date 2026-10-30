local mod = get_mod("keystone_blitz_bars")
--local InputUtils = mod:original_require("scripts/managers/input/input_utils")

local function cf(color_name)
	local color = Color[color_name](255, true)
	return string.format("{#color(%s,%s,%s)}", color[2], color[3], color[4])
end

local localizations = {
	mod_name = {
		en = "Keystone & Blitz Bars",
		["zh-cn"] = "楔石与闪击状态条",
	},
	mod_description = {
		en = "Stamina-style bars for your Keystone stacks and Blitz charges - shown separately, at the same time.\n\n"
			.. "Based on Blitz Bar by Tomohawk5 and its community patches.",
		["zh-cn"] = "为楔石层数和闪击充能分别显示类似体力条的状态条，可同时显示。\n基于 Tomohawk5 的 Blitz Bar 及其社区补丁。",
	},
	show_gauge = {
		en = "Always show",
		["zh-cn"] = "总是显示",
	},
	show_gauge_description = {
		en = "Show even when empty.\n\n"
			.. cf("ui_disabled_text_color") .. "Options that " .. cf("ui_hud_green_medium") .. "refill" .. cf("ui_disabled_text_color") .. " over time will always be shown.",
		["zh-cn"] = "即使为空也显示。\n\n"
			.. cf("ui_disabled_text_color") .. "随时间" .. cf("ui_hud_green_medium") .. "补充" .. cf("ui_disabled_text_color") .. "的选项将会始终显示。",
	},
	gauge_orientation = {
		en = "Orientation",
		["zh-cn"] = "方向",
	},
	keystone_gauge_orientation = {
		en = cf("item_rarity_4") .. "Keystone{#reset()} Bar Orientation",
		["zh-cn"] = cf("item_rarity_4") .. "楔石{#reset()}条方向",
	},
	blitz_gauge_orientation = {
		en = cf("item_rarity_1") .. "Blitz{#reset()} Bar Orientation",
		["zh-cn"] = cf("item_rarity_1") .. "闪击{#reset()}条方向",
	},
	orientation_option_horizontal = {
		en = "Horizontal (Bottom)",
		["zh-cn"] = "水平（底部）",
	},
	orientation_option_horizontal_flipped = {
		en = "Horizontal (Top)",
		["zh-cn"] = "水平（顶部）",
	},
	orientation_option_vertical = {
		en = "Vertical (Left)",
		["zh-cn"] = "垂直（左侧）",
	},
	orientation_option_vertical_flipped = {
		en = "Vertical (Right)",
		["zh-cn"] = "垂直（右侧）",
	},
	auto_text_option = {
		en = "Auto gauge text",
		["zh-cn"] = "自动指示器文本",
	},
	auto_text_option_description = {
		en = "Automatically sets gauge text to match what the bar is displaying.",
		["zh-cn"] = "自动设置指示器文本，以匹配当前显示的状态条。",
	},

	-- ##############################
	-- #        TEXT_OPTIONS        #
	-- ##############################
	none = {
		en = "",
	},
	none_display = {
		en = "",
	},
	text_option_blitz = {
		en = "Blitz",
		["zh-cn"] = "闪击",
	},
	text_option_charges = {
		en = "Charges",
		["zh-cn"] = "充能",
	},
	text_option_grenades = {
		en = "Grenades",
		["zh-cn"] = "手雷",
	},

	-- ##############################
	-- #           PSYKER           #
	-- ##############################
	text_option_assail = {
		en = "Assail",
		["zh-cn"] = "灵能飞刀",
	},
	text_option_souls = {
		en = "Souls",
		["zh-cn"] = "灵魂",
	},
	text_option_warp = {
		en = "Warp",
		["zh-cn"] = "亚空间",
	},
	text_option_warpcharges = {
		en = "Warp charges",
		["zh-cn"] = "亚空间充能",
	},
	text_option_psionics = {
		en = "Psionics",
		["zh-cn"] = "灵能强化",
	},
	text_option_destiny = {
		en = "Destiny",
		["zh-cn"] = "颠覆命运",
	},
	text_option_marks = {
		en = "Marks",
		["zh-cn"] = "标记",
	},
	text_option_kinetic_flayer = {
		en = "Kinetic Flayer",
	},

	-- ##############################
	-- #           ZEALOT           #
	-- ##############################
	text_option_martyrdom = {
		en = "Martyrdom",
		["zh-cn"] = "殉道",
	},
	text_option_knife = {
		en = "Knife",
		["zh-cn"] = "小刀",
	},
	text_option_piety = {
		en = "Piety",
		["zh-cn"] = "炽热虔诚",
	},
	text_option_inexorable = {
		en = "Inexorable",
		["zh-cn"] = "无情审判",
	},
	text_option_stun = {
		en = "Stun",
		["zh-cn"] = "眩晕",
	},
	text_option_flame = {
		en = "Flame",
		["zh-cn"] = "燃烧",
	},

	-- ##############################
	-- #          VETERAN           #
	-- ##############################
	text_option_frag = {
		en = "Frag",
		["zh-cn"] = "破片",
	},
	text_option_krak = {
		en = "Krak",
		["zh-cn"] = "穿甲",
	},
	text_option_smoke = {
		en = "Smoke",
		["zh-cn"] = "烟雾",
	},
	text_option_snipers_focus = {
		en = "Marksman"
	},
	text_option_improved_tag = {
		en = "Focus"
	},
	text_option_weapon_switch = {
		en = "Weapon Specialist"
	},
	text_option_heavy_hitter = {
		en = "Heavy Hitter",
	},
	text_option_leadbelcher = {
		en = "Leadbelcher",
	},

	-- ##############################
	-- #           OGRYN           #
	-- ##############################
	text_option_box = {
		en = "Box",
		["zh-cn"] = "手雷箱",
	},
	text_option_armour = {
		en = "Armour",
		["zh-cn"] = "麻木",
	},
	text_option_nuke = {
		en = "Nuke",
		["zh-cn"] = "核弹",
	},
	text_option_rock = {
		en = "Rock",
		["zh-cn"] = "巨石",
	},

	-- ##############################
	-- #        ARBITRATOR          #
	-- ##############################
	text_option_forceful = {
		en = "Forceful",
	},
	text_option_terminus_warrant = {
		en = "Terminus Warrant",
	},
	text_option_execution_order = {
		en = "Execution Order",
	},
	text_option_adrenaline_junkie = {
		en = "Adrenaline Junkie",
	},
	text_option_vultures_mark = {
		en = "Vulture's Mark",
	},
	text_option_chemical_dependency = {
		en = "Chem Dependency",
	},
	text_option_whistle = {
		en = "Dog"
		--en = Localize("loc_talent_ability_detonate")
	},
	text_option_mine = {
		en = "Mine"
		--en = Localize("loc_talent_ability_shock_mine")
	},
	text_option_adamant_grenade = {
		en = "Impact"
		--en = Localize("loc_talent_ability_adamant_grenade")
	},

	-- ##############################
	-- #         HIVE SCUM          #
	-- ##############################
	text_option_blinder = {
		en = "Blinder"
		--en = Localize("loc_talent_broker_blitz_flash_grenade")
	},
	text_option_missile_launcher = {
		en = "Bazooka"
		--en = Localize("loc_talent_broker_blitz_missile_launcher")
	},
	text_option_chem_grenade = {
		en = "Chem"
		--en = Localize("loc_talent_broker_blitz_tox_grenade")
	},

	-- ##############################
	-- #      SKITARII (CRYPTIC)    #
	-- ##############################
	text_option_overload = {
		en = "Overload"
	},
	-- Skitarii keystone "Redline Capacitors". Shown as REDLINES: the full name is too
	-- long for the gauge label, and "Power Gen" (the internal Power Generation buff
	-- name) did not read as the talent the player actually picked.
	text_option_power_gen = {
		en = "Redlines"
	},
	text_option_flensing = {
		en = "Flensing"
	},
	text_option_arc_grenade = {
		en = "Arc"
	},
	text_option_force_field = {
		en = "Force Field"
	},
	text_option_servo_skull = {
		en = "Servo-Skull"
	},

	-- ##############################
	-- #           VALUE            #
	-- ##############################
	value_decimals = {
		en = "Decimals",
		["zh-cn"] = "小数",
	},
	value_decimals_description = {
		en = "Show 1 decimal place for percentage values.\n\n"
		.. cf("ui_ogryn") .. "Ogryn{#reset()}" .. cf("ui_ogryn_text") .. " Feel no pain" .. cf("ui_disabled_text_color") .. " will appear incorrect with this off.",
		["zh-cn"] = "百分比数据显示 1 位小数。\n\n"
		.. "如果禁用，" .. cf("ui_ogryn") .. "欧格林{#reset()}的" .. cf("ui_ogryn_text") .. "麻木" .. cf("ui_disabled_text_color") .. "就无法正确显示。",
	},
	gauge_value = {
		en = "Value",
		["zh-cn"] = "数据",
	},
	value_option_damage = {
		en = "Damage",
		["zh-cn"] = "伤害",
	},
	value_option_damage_display = {
		en = "DMG:",
		["zh-cn"] = "伤害：",
	},
	value_option_stacks = {
		en = "Stacks",
		["zh-cn"] = "数量",
	},
	value_option_stacks_display = {
		en = "STK:",
		["zh-cn"] = "数量：",
	},
	value_option_time_percent = {
		en = "Time (%%)",
		["zh-cn"] = "时间（%%）",
	},
	value_option_time_percent_display = {
		en = "T:",
		["zh-cn"] = "时间：",
	},
	value_option_time_seconds = {
		en = "Time (s)",
		["zh-cn"] = "时间（秒）",
	},
	value_option_time_seconds_display = {
		en = "T:",
		["zh-cn"] = "时间：",
	},
	gauge_color_1 = {
		en = "Value text color",
		["zh-cn"] = "数据文本颜色",
	},
	gauge_color_2 = {
		en = "Gauge color",
		["zh-cn"] = "指示器颜色",
	},
	value_time_full_empty = {
		en = "Full/Empty",
		["zh-cn"] = "满/空",
	},
	value_time_full_empty_description = {
		en = "Instead of numerical values for the " .. cf("item_rarity_2") .. "Stacks{#reset()} option when at maximum or 0 stacks.\n"
			.. "\n"
			.. cf("item_rarity_1") .. "Grenade\t{#reset()}:  " .. cf("terminal_text_header") .. "FULL{#reset()} and " .. cf("terminal_text_body") .. "EMPTY{#reset()}\n"
			.. cf("item_rarity_4") .. "Keystone\t{#reset()}:  " .. cf("ui_interaction_critical") .. "MAX{#reset()} and " .. cf("ui_disabled_text_color") .. "[NOTHING]{#reset()}\n",
		["zh-cn"] = "在" .. cf("item_rarity_2") .. "数量{#reset()}选项为最大值或 0 时，不显示数字。\n"
			.. "\n"
			.. cf("item_rarity_1") .. "手雷\t{#reset()}：" .. cf("terminal_text_header") .. "满{#reset()}和" .. cf("terminal_text_body") .. "空{#reset()}\n"
			.. cf("item_rarity_4") .. "楔石\t{#reset()}：" .. cf("ui_interaction_critical") .. "最大{#reset()}和" .. cf("ui_disabled_text_color") .. "[无]{#reset()}\n",
	},
	martyrdom = {
		en = "Zealot martyrdom",
		["zh-cn"] = "狂信徒殉道",
	},
	martyrdom_description = {
		en = "Use bar to display stacks of the Zealot passive " .. cf("item_rarity_5") .. "Martyrdom{#reset()}." ..
			"\n\n" .. cf("ui_disabled_text_color") .. "Will show " .. cf("item_rarity_dark_5") .. "Stun Grenade" .. cf("ui_disabled_text_color") .. " charges if not enabled.",
		["zh-cn"] = "使用状态条显示狂信徒被动技能" .. cf("item_rarity_5") .. "殉道{#reset()}的层数。" ..
			"\n\n" .. cf("ui_disabled_text_color") .. "如果禁用则显示" .. cf("item_rarity_dark_5") .. "眩晕手雷" .. cf("ui_disabled_text_color") .. "的数量。",
	},
	veteran_override_replenish_text = {
		en = "Replenish time value",
		["zh-cn"] = "补充时间数据",
	},
	veteran_override_replenish_text_description = {
		en = "Automatically change " .. cf("item_rarity_2") .. "Stacks{#reset()} value to\n"
			.. cf("item_rarity_2") .. "Time (s){#reset()} for options that " .. cf("ui_hud_green_light") .. "refill{#reset()} over time.\n",
		["zh-cn"] = "对于随时间" .. cf("ui_hud_green_light") .. "补充{#reset()}的选项，\n"
			.. "自动将" .. cf("item_rarity_2") ..  "数量{#reset()}数据修改为" .. cf("item_rarity_2") .. "时间（秒）{#reset()}。\n",
	},
	archetype_options = {
		en = "Archetypes",
		["zh-cn"] = "职业",
	},
	psyker = {
		en = "Psyker",
		["zh-cn"] = "灵能者",
	},
	veteran = {
		en = "Veteran",
		["zh-cn"] = "老兵",
	},
	zealot = {
		en = "Zealot",
		["zh-cn"] = "狂信徒",
	},
	ogryn = {
		en = "Ogryn",
		["zh-cn"] = "欧格林",
	},
	adamant = {
		en = "Arbitrator"
	},
	broker = {
		en = "Hive Scum"
	},
	cryptic = {
		en = "Skitarii"
	},
	_grenade = {
		en = "Prefer Grenade",
		["zh-cn"] = "优先手雷",
	},
	_grenade_description = {
		en = "Will display " .. cf("item_rarity_1") .. "Grenade{#reset()} charges over " .. cf("item_rarity_4") .. "Keystone{#reset()} charges if possible.",
		["zh-cn"] = "如果可能，则优先显示" .. cf("item_rarity_1") .. "手雷{#reset()}而非" .. cf("item_rarity_4") .. "楔石{#reset()}充能。",
	},
	_show_gauge_description = {
		en = "Show the bar on this archetype.",
		["zh-cn"] = "在此职业下显示状态条。",
	},
	_gauge_text = {
		en = "Gauge Text",
		["zh-cn"] = "指示器文本",
	},
	_gauge_text_description = {
		en = "What text should appear next to the gauge.\n"
			.. "\n"
			.. cf("ui_disabled_text_color") .. "Will have no affect if " .. cf("terminal_text_body") .. "Auto gauge text" .. cf("ui_disabled_text_color") .. " is enabled.",
		["zh-cn"] = "指示器旁边应该显示什么文本。\n"
			.. "\n"
			.. cf("ui_disabled_text_color") .. "如果启用" .. cf("terminal_text_body") .. "自动指示器文本" .. cf("ui_disabled_text_color") .. "则无效果。",
	},
	_gauge_value = {
		en = "Value",
		["zh-cn"] = "数据",
	},
	_gauge_value_description = {
		en = "Value to be displayed next to the gauge. \n" ..
			"If the value would make no sense then " .. cf("ui_disabled_text_color") .. "[NOTHING]{#reset()} will be shown instead",
		["zh-cn"] = "指示器旁边显示的数据。\n" ..
			"如果选择的数据没有意义，则" .. cf("ui_disabled_text_color") .. "[无]{#reset()}显示。",
	},
	_gauge_value_text = {
		en = "Value text",
		["zh-cn"] = "数据文本",
	},
	_gauge_value_text_description = {
		en = "Show additional text before value.",
		["zh-cn"] = "在数据前显示的附加文本。",
	},
	_color_full = {
		en = "Full color",
		["zh-cn"] = "满时颜色",
	},
	_color_full_description = {
		en = "Color of each bar when full.",
		["zh-cn"] = "状态条满时的颜色。",
	},
	_color_empty = {
		en = "Empty color",
		["zh-cn"] = "空时颜色",
	},
	_color_empty_description = {
		en = "Color of each bar when empty.\n" ..
			"Transparent at a value of 0.",
		["zh-cn"] = "状态条空时的颜色。\n" ..
			"数据为 0 时则透明。",
	},
	_show_keystone_bar = {
		en = "Show " .. cf("item_rarity_4") .. "Keystone{#reset()} Bar",
		["zh-cn"] = "显示" .. cf("item_rarity_4") .. "楔石{#reset()}状态条",
	},
	_show_keystone_bar_description = {
		en = "Show a bar tracking your " .. cf("item_rarity_4") .. "Keystone{#reset()} stacks (Martyrdom, Warp Charges, Focus, etc.).",
		["zh-cn"] = "显示追踪" .. cf("item_rarity_4") .. "楔石{#reset()}层数的状态条。",
	},
	_show_blitz_bar = {
		en = "Show " .. cf("item_rarity_1") .. "Blitz{#reset()} Bar",
		["zh-cn"] = "显示" .. cf("item_rarity_1") .. "闪击{#reset()}状态条",
	},
	_show_blitz_bar_description = {
		en = "Show a bar tracking your " .. cf("item_rarity_1") .. "Blitz{#reset()} charges (grenades, knives, etc.).\n\nBoth bars can be shown at the same time - adjust their offsets under Bar Positions.",
		["zh-cn"] = "显示追踪" .. cf("item_rarity_1") .. "闪击{#reset()}充能（手雷、飞刀等）的状态条。\n\n两个状态条可以同时显示 - 在状态条位置中调整偏移。",
	},
	_blitz_gauge_value = {
		en = "Blitz Value",
		["zh-cn"] = "闪击数据",
	},
	_blitz_gauge_value_description = {
		en = "Value to be displayed next to the " .. cf("item_rarity_1") .. "Blitz{#reset()} bar.",
		["zh-cn"] = "在" .. cf("item_rarity_1") .. "闪击{#reset()}状态条旁边显示的数据。",
	},
	full = {
		en = "FULL",
		["zh-cn"] = "满",
	},
	max = {
		en = "MAX",
		["zh-cn"] = "最大",
	},
	empty = {
		en = "EMPTY",
		["zh-cn"] = "空",
	},
	ready = {
		en = "READY",
	}
}

local function display_name(text)
	local display_text = ""
	local words = string.split(text, "_")
	for _, word in ipairs(words) do
		word = (word:gsub("^%l", string.upper)) -- Parenthesis [https://www.luafaq.org/gotchas.html#T8.1]
		display_text = display_text .. " " .. word
	end
	return display_text
end

local color_names = Color.list
for _, color_name in ipairs(color_names) do
	localizations[color_name] = { en = cf(color_name) .. display_name(color_name) .. "{#reset()}"}
end

local archetypes = { "psyker", "veteran", "zealot", "ogryn", "adamant", "broker", "cryptic" }
local options = { "_show_keystone_bar", "_show_blitz_bar", "_gauge_value", "_blitz_gauge_value", "_color_full", "_color_empty"}
for _, archetype in pairs(archetypes) do
	-- hacky adamant override lol
	local archetype_for_color = archetype
	if (archetype == "adamant") or (archetype == "broker") or (archetype == "cryptic") then
		archetype_for_color = "veteran"
	end
	
	localizations[archetype .. "_show_gauge"] = {
		en = cf("ui_" .. archetype_for_color) .. localizations[archetype].en .. "{#reset()}"
    }
	for language, _ in pairs(localizations[archetype]) do
		localizations[archetype .. "_show_gauge"][language] = cf("ui_" .. archetype_for_color) .. localizations[archetype][language] .. "{#reset()}"
	end
	for _, option in pairs(options) do
		localizations[archetype .. option] = table.clone(localizations[option])
		localizations[archetype .. option .. "_description"] = table.clone(localizations[option .. "_description"])
		for language, _ in pairs(localizations[archetype .. option]) do
			localizations[archetype .. option][language] = cf("ui_" .. archetype_for_color .. "_text") .. localizations[archetype .. option][language] .. "{#reset()}"
			localizations[archetype .. option .. "_description"][language] = localizations[archetype .. option .. "_description"][language]
		end
	end
end


-- ---------------------------------------------------------------------------
-- Per-resource value overrides
-- ---------------------------------------------------------------------------
localizations.value_option_stacks_and_time = {
	en = "Stacks + Time",
	["zh-cn"] = "数量 + 时间",
}
localizations.inherit = {
	en = "Use class setting",
	["zh-cn"] = "使用职业设置",
}
localizations.resource_overrides = {
	en = "Per-Resource Values",
	["zh-cn"] = "各资源数值",
}
localizations.resource_overrides_description = {
	en = "Override the value readout for one specific keystone or blitz, instead of setting it for the whole class.\n\nUseful when one class wants different readouts at once - a cooldown for Brain Burst, stacks and cooldown for Assail - and it sticks across build changes.\n\nAnything left on \"Use class setting\" behaves exactly as before.",
	["zh-cn"] = "为某个特定的楔石或闪击单独设置数值显示，而不是按职业统一设置。\n\n保持“使用职业设置”的项目行为与以前完全相同。",
}

-- Reuse each class's existing label rather than writing fresh en-only strings: psyker,
-- veteran, zealot and ogryn already carry zh-cn above, and duplicating them in English
-- would regress those users to English inside an otherwise translated menu.
for _, group in ipairs({
	{ key = "psyker", en = "Psyker" },
	{ key = "zealot", en = "Zealot" },
	{ key = "veteran", en = "Veteran" },
	{ key = "ogryn", en = "Ogryn" },
	{ key = "adamant", en = "Arbitrator" },
	{ key = "broker", en = "Hive Scum" },
	{ key = "cryptic", en = "Skitarii" },
}) do
	local existing = localizations[group.key]
	local entry = {}

	if type(existing) == "table" then
		for language, text in pairs(existing) do
			entry[language] = text
		end
	end

	entry.en = entry.en or group.en
	localizations["resource_overrides_" .. group.key] = entry
end

-- Label each override with the resource's OWN name rather than maintaining a second list
-- of 40+ names that would drift the moment a resource is added. Derived from this table,
-- so it needs nothing from the data file (which DMF loads after this one). Collected first
-- because assigning into a table while iterating it with pairs() is not safe.
do
	local override_labels = {}

	for key, entry in pairs(localizations) do
		if string.find(key, "text_option_", 1, true) == 1
			and not string.find(key, "_description", 1, true)
			and type(entry) == "table"
		then
			local copy = {}
			for language, text in pairs(entry) do
				copy[language] = text
			end
			override_labels["value_override_" .. key] = copy
		end
	end

	for key, entry in pairs(override_labels) do
		if not localizations[key] then
			localizations[key] = entry
		end
	end
end

return localizations
