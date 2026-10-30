local mod = get_mod("keystone_blitz_bars")
local UIHudSettings = mod:original_require("scripts/settings/ui/ui_hud_settings")

mod.text_options = table.enum(
	"none",
	"text_option_blitz",
	"text_option_charges",
	"text_option_grenades",
	-- PSYKER
	"text_option_assail",
	"text_option_souls",
	"text_option_warp",
	"text_option_warpcharges",
	"text_option_psionics",
	"text_option_destiny",
	"text_option_marks",
	"text_option_kinetic_flayer",
	-- ZEALOT
	"text_option_martyrdom",
	"text_option_knife",
	"text_option_piety",
	"text_option_inexorable",
	"text_option_stun",
	"text_option_flame",
	-- VETERAN
	"text_option_frag",
	"text_option_krak",
	"text_option_smoke",
    "text_option_snipers_focus",
    "text_option_improved_tag",
    "text_option_weapon_switch",
	-- OGRYN
	"text_option_heavy_hitter",
	"text_option_leadbelcher",
	"text_option_box",
	"text_option_armour",
	"text_option_nuke",
	"text_option_rock",
	-- ARBITRATOR (ADAMANT)
	"text_option_forceful",
	"text_option_terminus_warrant",
	"text_option_execution_order",
	"text_option_whistle",
	"text_option_mine",
	"text_option_adamant_grenade",
	-- HIVE SCUM (BROKER)
	"text_option_adrenaline_junkie",
	"text_option_vultures_mark",
	"text_option_chemical_dependency",
	"text_option_blinder",
	"text_option_missile_launcher",
	"text_option_chem_grenade",
	-- SKITARII (CRYPTIC)
	"text_option_overload",
	"text_option_power_gen",
	"text_option_flensing",
	"text_option_arc_grenade",
	"text_option_force_field",
	"text_option_servo_skull"
)

-- Declared order of text_options. table.enum returns an unordered hash, but the menu
-- should list resources grouped by class in the order they are written above, so keep
-- an explicit ordered mirror. Generated from the enum, same source of truth.
mod.text_options_order = {
	"text_option_blitz",
	"text_option_charges",
	"text_option_grenades",
	"text_option_assail",
	"text_option_souls",
	"text_option_warp",
	"text_option_warpcharges",
	"text_option_psionics",
	"text_option_destiny",
	"text_option_marks",
	"text_option_kinetic_flayer",
	"text_option_martyrdom",
	"text_option_knife",
	"text_option_piety",
	"text_option_inexorable",
	"text_option_stun",
	"text_option_flame",
	"text_option_frag",
	"text_option_krak",
	"text_option_smoke",
	"text_option_snipers_focus",
	"text_option_improved_tag",
	"text_option_weapon_switch",
	"text_option_heavy_hitter",
	"text_option_leadbelcher",
	"text_option_box",
	"text_option_armour",
	"text_option_nuke",
	"text_option_rock",
	"text_option_forceful",
	"text_option_terminus_warrant",
	"text_option_execution_order",
	"text_option_whistle",
	"text_option_mine",
	"text_option_adamant_grenade",
	"text_option_adrenaline_junkie",
	"text_option_vultures_mark",
	"text_option_chemical_dependency",
	"text_option_blinder",
	"text_option_missile_launcher",
	"text_option_chem_grenade",
	"text_option_overload",
	"text_option_power_gen",
	"text_option_flensing",
	"text_option_arc_grenade",
	"text_option_force_field",
	"text_option_servo_skull",
}
mod.value_options = table.enum(
	"none",
	"value_option_damage",
	"value_option_stacks",
	"value_option_time_percent",
	"value_option_time_seconds",
	"value_option_stacks_and_time"
)
mod.blitz_value_options = table.enum(
	"none",
	"value_option_stacks",
	"value_option_time_percent",
	"value_option_time_seconds",
	"value_option_stacks_and_time"
)
mod.orientation_options = table.enum(
	"orientation_option_horizontal",
	"orientation_option_horizontal_flipped",
	"orientation_option_vertical",
	"orientation_option_vertical_flipped"
)

-- Per-resource value overrides. Every resource_info carries a stable display_name (a
-- text_options key such as "text_option_assail"), so a bar can be keyed by the RESOURCE
-- it is showing rather than by the class it belongs to. "inherit" means "use the class
-- setting", which keeps existing setups untouched.
--
-- This is what lets one class hold different preferences at once: Brain Burst wants a
-- cooldown, Assail wants stacks AND cooldown, Warp Siphon wants stacks and duration -
-- all on Psyker, all surviving a build swap, with nothing to re-adjust.
mod.value_override_options = table.enum(
	"inherit",
	"none",
	"value_option_stacks",
	"value_option_time_percent",
	"value_option_time_seconds",
	"value_option_stacks_and_time"
)

local function list_options(enum)
	local options = {}
	for k, v in pairs(enum) do
		table.insert(options, { text = k, value = v })
	end
	return options
end

local colors = {}

-- All engine colours (includes the Citadel range, etc.) - same full list Custom UI Colors uses.
for _, color_name in ipairs(Color.list) do
	table.insert(colors, { text = color_name, value = color_name })
end

table.sort(colors, function(a, b)
	return a.text < b.text
end)

local function get_colors()
	return table.clone(colors)
end

local function archetype_options()
	local archetypes = { "psyker", "veteran", "zealot", "ogryn", "adamant", "broker", "cryptic" }
	-- Curated bar color defaults; classes not listed fall back to "ui_<archetype>" / "ui_<archetype>_text"
	-- Veteran defaults to regen countdown: the ammo UI already shows the count.
	-- Psyker Blitz only ever shows Assail or Kinetic Flayer (both cooldown/replenish), so a
	-- recharge countdown is more useful there than a stack count.
	local blitz_value_defaults = {
		psyker = mod.value_options["value_option_time_seconds"],
		veteran = mod.value_options["value_option_time_seconds"],
		-- Arbitrator: the dog recharges, and dog-less builds (adamant_disable_companion) regen
		-- grenades, so a recharge countdown is the more useful default for most builds.
		adamant = mod.value_options["value_option_time_seconds"],
	}
	local color_defaults = {
		psyker = { full = "ui_blue_light", empty = "ui_psyker" },
		veteran = { full = "ui_terminal_highlight", empty = "ui_toughness_buffed" },
		adamant = { full = "item_rarity_4", empty = "ui_ability_purple" },
		broker = { full = "ui_green_light", empty = "ui_green_medium" },
	}
	local defaults = {
		psyker = {
			text = mod.text_options["text_option_warp"],
			text_options = table.enum(
				mod.text_options["none"],
				mod.text_options["text_option_blitz"],
				mod.text_options["text_option_charges"],
				mod.text_options["text_option_warp"],
				mod.text_options["text_option_warpcharges"],
				mod.text_options["text_option_souls"],
				mod.text_options["text_option_psionics"],
				mod.text_options["text_option_destiny"],
				mod.text_options["text_option_marks"],
				mod.text_options["text_option_assail"],
				mod.text_options["text_option_kinetic_flayer"]
			),
			value = mod.value_options["value_option_stacks"],
			value_options = mod.value_options
		},
		veteran = {
			text = mod.text_options["text_option_grenades"],
			text_options = table.enum(
				mod.text_options["none"],
				mod.text_options["text_option_blitz"],
				mod.text_options["text_option_charges"],
				mod.text_options["text_option_grenades"],
				mod.text_options["text_option_frag"],
				mod.text_options["text_option_krak"],
				mod.text_options["text_option_smoke"],
                mod.text_options["text_option_snipers_focus"],
                mod.text_options["text_option_improved_tag"],
                mod.text_options["text_option_weapon_switch"]
			),
			value = mod.value_options["value_option_stacks"],
			value_options = table.enum(
				mod.value_options["none"],
				mod.value_options["value_option_stacks"],
				mod.value_options["value_option_time_seconds"],
				mod.value_options["value_option_time_percent"]
			)
		},
		zealot = {
			text = mod.text_options["text_option_blitz"],
			text_options = table.enum(
				mod.text_options["none"],
				mod.text_options["text_option_blitz"],
				mod.text_options["text_option_charges"],
				mod.text_options["text_option_grenades"],
				mod.text_options["text_option_stun"],
				mod.text_options["text_option_flame"],
				mod.text_options["text_option_knife"],
				mod.text_options["text_option_piety"],
				mod.text_options["text_option_martyrdom"],
				mod.text_options["text_option_inexorable"]
			),
			value = mod.value_options["value_option_stacks"],
			value_options = mod.value_options
		},
		ogryn = {
			text = mod.text_options["text_option_grenades"],
			text_options = table.enum(
				mod.text_options["none"],
				mod.text_options["text_option_blitz"],
				mod.text_options["text_option_charges"],
				mod.text_options["text_option_grenades"],
				mod.text_options["text_option_box"],
				mod.text_options["text_option_frag"],
				mod.text_options["text_option_nuke"],
				mod.text_options["text_option_rock"],
				mod.text_options["text_option_armour"]
			),
			value = mod.value_options["value_option_stacks"],
			value_options = mod.value_options
		},
		adamant = {
			text = mod.text_options["text_option_grenades"],
			text_options = table.enum(
				mod.text_options["none"],
				mod.text_options["text_option_blitz"],
				mod.text_options["text_option_charges"],
				mod.text_options["text_option_grenades"],
				mod.text_options["text_option_whistle"],
				mod.text_options["text_option_mine"],
				mod.text_options["text_option_adamant_grenade"]
			),
			value = mod.value_options["value_option_stacks"],
			value_options = table.enum(
				mod.value_options["none"],
				mod.value_options["value_option_stacks"],
				mod.value_options["value_option_time_seconds"],
				mod.value_options["value_option_time_percent"]
			)
		},
		broker = {
			text = mod.text_options["text_option_grenades"],
			text_options = table.enum(
				mod.text_options["none"],
				mod.text_options["text_option_blitz"],
				mod.text_options["text_option_charges"],
				mod.text_options["text_option_grenades"],
				mod.text_options["text_option_blinder"],
				mod.text_options["text_option_missile_launcher"],
				mod.text_options["text_option_chem_grenade"]
			),
			value = mod.value_options["value_option_time_seconds"],
			value_options = table.enum(
				mod.value_options["none"],
				mod.value_options["value_option_stacks"],
				mod.value_options["value_option_time_seconds"],
				mod.value_options["value_option_time_percent"]
			)
		},
		cryptic = {
			text = mod.text_options["text_option_overload"],
			text_options = table.enum(
				mod.text_options["none"],
				mod.text_options["text_option_blitz"],
				mod.text_options["text_option_charges"],
				mod.text_options["text_option_grenades"],
				mod.text_options["text_option_overload"],
				mod.text_options["text_option_power_gen"],
				mod.text_options["text_option_flensing"],
				mod.text_options["text_option_arc_grenade"],
				mod.text_options["text_option_force_field"],
				mod.text_options["text_option_servo_skull"]
			),
			value = mod.value_options["value_option_stacks"],
			value_options = mod.value_options
		},
	}
	local archetype_widgets = {}
	for _, archetype in pairs(archetypes) do
		local default = defaults[archetype]
		-- hacky adamant override lol
		-- ui_adamant and ui_adamant_text are not in colors.lua, so use veteran colors
		--	are you FUCKING kidding me it happened to hive scum too?
		local archetype_for_color = archetype
		-- ui_adamant / ui_broker / ui_cryptic aren't in colors.lua, so borrow veteran's
		if (archetype == "adamant") or (archetype == "broker") or (archetype == "cryptic") then
			archetype_for_color = "veteran"
		end
		local sub_widgets = {}

		table.insert(sub_widgets, {
			setting_id = archetype .. "_show_keystone_bar",
			type = "checkbox",
			default_value = true
		})
		table.insert(sub_widgets, {
			setting_id = archetype .. "_gauge_value",
			type = "dropdown",
			default_value = default.value,
			options = list_options(default.value_options)
		})

		table.insert(sub_widgets, {
			setting_id = archetype .. "_show_blitz_bar",
			type = "checkbox",
			default_value = true
		})
		table.insert(sub_widgets, {
			setting_id = archetype .. "_blitz_gauge_value",
			type = "dropdown",
			default_value = blitz_value_defaults[archetype] or mod.value_options["value_option_stacks"],
			options = list_options(mod.blitz_value_options)
		})
		local archetype_colors = color_defaults[archetype]

		table.insert(sub_widgets, {
			setting_id = archetype .. "_color_full",
			type = "dropdown",
			default_value = archetype_colors and archetype_colors.full or ("ui_" .. archetype_for_color),
			options = get_colors()
		})
		table.insert(sub_widgets, {
			setting_id = archetype .. "_color_empty",
			type = "dropdown",
			default_value = archetype_colors and archetype_colors.empty or ("ui_" .. archetype_for_color .. "_text"),
			options = get_colors()
		})

		local widget = {
			setting_id = archetype .. "_show_gauge",
			type = "checkbox",
			default_value = true,
			sub_widgets = sub_widgets
		}
		table.insert(archetype_widgets, widget)
	end
	return archetype_widgets
end

-- One dropdown per resource, grouped by class. The list is derived from text_options, so
-- any resource added later gets its override automatically - no second list to maintain.
local RESOURCE_GROUPS = {
	{ key = "psyker", first = "text_option_assail", last = "text_option_kinetic_flayer" },
	{ key = "zealot", first = "text_option_martyrdom", last = "text_option_flame" },
	{ key = "veteran", first = "text_option_frag", last = "text_option_weapon_switch" },
	{ key = "ogryn", first = "text_option_heavy_hitter", last = "text_option_rock" },
	{ key = "adamant", first = "text_option_forceful", last = "text_option_adamant_grenade" },
	{ key = "broker", first = "text_option_adrenaline_junkie", last = "text_option_chem_grenade" },
	{ key = "cryptic", first = "text_option_overload", last = "text_option_servo_skull" },
}

-- Label-only entries: these exist so a player can rename a bar, but no resource ever
-- reports them as its display_name, so an override keyed to them could never fire.
-- Generating dropdowns for them would be dead UI.
local NOT_A_RESOURCE = {
	text_option_blitz = true,
	text_option_charges = true,
	text_option_grenades = true,
	text_option_souls = true,
	text_option_warp = true,
	text_option_marks = true,
}

local function resource_override_widgets()
	local groups = {}

	for _, group in ipairs(RESOURCE_GROUPS) do
		local subs = {}
		local collecting = false

		-- text_options is an enum (unordered hash), so walk the ordered mirror instead and
		-- slice out each class's run. That keeps the menu grouped by class in the same order
		-- the resources are declared, rather than in hash order.
		for _, name in ipairs(mod.text_options_order or {}) do
			if name == group.first then
				collecting = true
			end

			if collecting and not NOT_A_RESOURCE[name] then
				subs[#subs + 1] = {
					setting_id = "value_override_" .. name,
					type = "dropdown",
					default_value = mod.value_override_options["inherit"],
					options = list_options(mod.value_override_options),
				}
			end

			if name == group.last then
				break
			end
		end

		if #subs > 0 then
			groups[#groups + 1] = {
				setting_id = "resource_overrides_" .. group.key,
				type = "group",
				sub_widgets = subs,
			}
		end
	end

	return groups
end

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			{
				setting_id = "keystone_gauge_orientation",
				type = "dropdown",
				default_value = mod.orientation_options["orientation_option_horizontal_flipped"],
				options = list_options(mod.orientation_options)
			},
			{
				setting_id = "blitz_gauge_orientation",
				type = "dropdown",
				default_value = mod.orientation_options["orientation_option_horizontal_flipped"],
				options = list_options(mod.orientation_options)
			},
			{
				setting_id = "gauge_color_2",
				type = "dropdown",
				default_value = "terminal_text_body",
				options = get_colors()
			},
			{
				setting_id = "gauge_color_1",
				type = "dropdown",
				default_value = "ui_blue_light",
				options = get_colors()
			},
			{
				setting_id = "show_gauge",
				type = "checkbox",
				default_value = true
			},
			{
				setting_id = "value_time_full_empty",
				type = "checkbox",
				default_value = false
			},
			{
				setting_id = "value_decimals",
				type = "checkbox",
				default_value = false
			},
			{
				setting_id = "archetype_options",
				type = "group",
				sub_widgets = archetype_options()
			}
			,{
				setting_id = "resource_overrides",
				type = "group",
				sub_widgets = resource_override_widgets()
			}
		}
	}
}
