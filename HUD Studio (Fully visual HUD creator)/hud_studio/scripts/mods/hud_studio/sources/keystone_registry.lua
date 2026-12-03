

local Registry = {}

Registry.KIND_DURATION = "duration"
Registry.KIND_STACK_DECAY = "stack_decay"
Registry.KIND_STACK_SHARED = "stack_shared"
Registry.KIND_STACK_DISCRETE = "stack_discrete"
Registry.KIND_HYBRID = "hybrid"
Registry.KIND_PROC_COOLDOWN = "proc_cooldown"
Registry.KIND_REPLENISHMENT = "replenishment"
Registry.KIND_NONE = "none"

Registry.KIND_AURA = "aura"

Registry.SLOT_INNER = "inner"
Registry.SLOT_OUTER = "outer"

Registry.CAP_MAX_STACKS = "max_stacks"
Registry.CAP_MAX_STACKS_CAP = "max_stacks_cap"
Registry.CAP_TEMPLATE_DATA = "template_data"
Registry.CAP_CHILD_TEMPLATE = "child_template"
Registry.CAP_TALENT_RESOURCE = "talent_resource"

local KIND_DURATION = Registry.KIND_DURATION
local KIND_STACK_DECAY = Registry.KIND_STACK_DECAY
local KIND_STACK_SHARED = Registry.KIND_STACK_SHARED
local KIND_STACK_DISCRETE = Registry.KIND_STACK_DISCRETE
local KIND_HYBRID = Registry.KIND_HYBRID
local KIND_PROC_COOLDOWN = Registry.KIND_PROC_COOLDOWN
local KIND_REPLENISHMENT = Registry.KIND_REPLENISHMENT
local KIND_NONE = Registry.KIND_NONE
local SLOT_INNER = Registry.SLOT_INNER
local SLOT_OUTER = Registry.SLOT_OUTER
local CAP_MAX_STACKS = Registry.CAP_MAX_STACKS
local CAP_MAX_STACKS_CAP = Registry.CAP_MAX_STACKS_CAP
local CAP_TEMPLATE_DATA = Registry.CAP_TEMPLATE_DATA
local CAP_CHILD_TEMPLATE = Registry.CAP_CHILD_TEMPLATE
local CAP_TALENT_RESOURCE = Registry.CAP_TALENT_RESOURCE

Registry.ENTRIES = {

	{

		archetype = "veteran",
		talent = "veteran_snipers_focus",
		kind = KIND_STACK_DECAY,
		slot = SLOT_INNER,
		buffs = { "veteran_snipers_focus_stat_buff", "veteran_snipers_focus_stat_buff_increased_stacks" },
		cap = CAP_MAX_STACKS,
	},
	{

		archetype = "veteran",
		talent = "veteran_improved_tag",
		kind = KIND_STACK_DISCRETE,
		slot = SLOT_INNER,
		buffs = { "veteran_improved_tag" },
		cap = CAP_TEMPLATE_DATA,
	},
	{

		archetype = "veteran",
		talent = "veteran_weapon_switch_passive",
		kind = KIND_HYBRID,
		slot = SLOT_INNER,
		active = { "veteran_weapon_switch_ranged_buff", "veteran_weapon_switch_melee_buff" },
		by_slot = {
			slot_primary = "veteran_weapon_switch_ranged_visual",
			slot_secondary = "veteran_weapon_switch_melee_visual",
		},
		icon_by_slot = {
			slot_primary = "veteran_weapon_switch_melee_visual",
			slot_secondary = "veteran_weapon_switch_ranged_visual",
		},
		cap = CAP_MAX_STACKS,
	},

	{

		archetype = "zealot",
		talent = "zealot_resist_death",
		kind = KIND_PROC_COOLDOWN,
		slot = SLOT_OUTER,
		buffs = { "zealot_resist_death" },
		active = { "zealot_resist_death_temp" },
	},
	{

		archetype = "zealot",
		talent = "zealot_fanatic_rage",
		kind = KIND_HYBRID,
		slot = SLOT_INNER,
		active = { "zealot_fanatic_rage_buff" },
		buffs = { "zealot_fanatic_rage" },
		cap = CAP_TALENT_RESOURCE,
	},
	{

		archetype = "zealot",
		talent = "zealot_martyrdom",
		kind = KIND_STACK_DISCRETE,
		slot = SLOT_INNER,
		buffs = { "zealot_martyrdom_base" },
		cap = CAP_TEMPLATE_DATA,
	},
	{

		archetype = "zealot",
		talent = "zealot_quickness_passive",
		kind = KIND_HYBRID,
		slot = SLOT_INNER,
		active = { "zealot_quickness_active", "zealot_quickness_active_increased_duration" },
		buffs = { "zealot_quickness_passive" },
		cap = CAP_CHILD_TEMPLATE,
	},

	{

		archetype = "ogryn",
		talent = "ogryn_passive_heavy_hitter",
		kind = KIND_STACK_SHARED,
		slot = SLOT_INNER,
		buffs = { "ogryn_heavy_hitter_damage_effect" },
		cap = CAP_MAX_STACKS,
	},
	{

		archetype = "ogryn",
		talent = "ogryn_leadbelcher_no_ammo_chance",
		kind = KIND_STACK_SHARED,
		slot = SLOT_INNER,
		buffs = { "ogryn_blo_stacking_buff" },
		cap = CAP_MAX_STACKS,
	},
	{

		archetype = "ogryn",
		talent = "ogryn_carapace_armor",
		kind = KIND_STACK_DISCRETE,
		slot = SLOT_INNER,
		buffs = { "ogryn_carapace_armor_parent" },
		cap = CAP_CHILD_TEMPLATE,
	},

	{

		archetype = "psyker",
		talent = "psyker_passive_souls_from_elite_kills",
		kind = KIND_STACK_DECAY,
		slot = SLOT_INNER,
		buffs = { "psyker_souls", "psyker_souls_increased_max_stacks" },
		cap = CAP_MAX_STACKS,
	},
	{

		archetype = "psyker",
		talent = "psyker_new_mark_passive",
		kind = KIND_STACK_DECAY,
		slot = SLOT_INNER,
		buffs = {
			"psyker_marked_enemies_passive_bonus_stacking",
			"psyker_marked_enemies_passive_bonus_stacking_increased_stacks",
			"psyker_marked_enemies_passive_bonus_stacking_increased_duration",
		},
		cap = CAP_MAX_STACKS,
	},
	{

		archetype = "psyker",
		talent = "psyker_empowered_ability",
		kind = KIND_STACK_DISCRETE,
		slot = SLOT_INNER,
		buffs = { "psyker_empowered_grenades_passive_visual_buff", "psyker_empowered_grenades_passive_visual_buff_increased" },
		cap = CAP_TEMPLATE_DATA,
	},

	{

		archetype = "adamant",
		talent = "adamant_execution_order",
		kind = KIND_DURATION,
		slot = SLOT_INNER,
		active = { "adamant_execution_order_buff" },
	},
	{

		archetype = "adamant",
		talent = "adamant_terminus_warrant",
		kind = KIND_HYBRID,
		slot = SLOT_INNER,
		active = {
			"adamant_terminus_warrant_melee_stat_buff",
			"adamant_terminus_warrant_ranged_stat_buff",
			"adamant_terminus_warrant_melee_stat_buff_improved",
			"adamant_terminus_warrant_ranged_stat_buff_improved",
		},
		by_slot = {
			slot_primary = "adamant_terminus_warrant_ranged",
			slot_secondary = "adamant_terminus_warrant_melee",
		},
		icon_by_slot = {
			slot_primary = "adamant_terminus_warrant_melee",
			slot_secondary = "adamant_terminus_warrant_ranged",
		},
		cap = CAP_MAX_STACKS,
	},
	{

		archetype = "adamant",
		talent = "adamant_forceful",
		kind = KIND_STACK_DECAY,
		slot = SLOT_INNER,
		buffs = { "adamant_forceful_stacks" },
		cap = CAP_MAX_STACKS,
	},
	{

		archetype = "adamant",
		talent = "adamant_disable_companion",
		kind = KIND_REPLENISHMENT,
		slot = SLOT_OUTER,
		buffs = { "adamant_grenade_replenishment" },
	},
	{

		archetype = "adamant",
		talent = "adamant_companion_focus_ranged",
		kind = KIND_NONE,
		hud_icon = "content/ui/textures/icons/buffs/hud/adamant/adamant_dog_focus_ranged",
		slot = SLOT_OUTER,
	},
	{

		archetype = "adamant",
		talent = "adamant_companion_focus_elite",
		kind = KIND_NONE,
		hud_icon = "content/ui/textures/icons/buffs/hud/adamant/adamant_dog_focus_elites",
		slot = SLOT_OUTER,
	},

	{

		archetype = "broker",
		talent = "broker_keystone_vultures_mark_on_kill",
		kind = KIND_STACK_SHARED,
		slot = SLOT_INNER,
		buffs = { "vultures_mark" },
		cap = CAP_MAX_STACKS,
	},
	{

		archetype = "broker",
		talent = "broker_keystone_adrenaline_junkie",
		kind = KIND_HYBRID,
		slot = SLOT_INNER,
		active = { "broker_keystone_adrenaline_junkie_proc" },
		buffs = { "broker_keystone_adrenaline_junkie_stack" },
		cap = CAP_MAX_STACKS,
	},
	{

		archetype = "broker",
		talent = "broker_keystone_chemical_dependency",
		kind = KIND_STACK_DECAY,
		slot = SLOT_INNER,
		buffs = { "broker_keystone_chemical_dependency_stack" },
		cap = CAP_MAX_STACKS_CAP,
	},

	{

		archetype = "cryptic",
		talent = "cryptic_redline",
		kind = KIND_STACK_DECAY,
		slot = SLOT_INNER,
		buffs = { "cryptic_redline_stack" },
		cap = CAP_MAX_STACKS_CAP,
	},
	{

		archetype = "cryptic",
		talent = "cryptic_overload_keystone",
		kind = KIND_HYBRID,
		slot = SLOT_INNER,
		active = { "cryptic_overload_keystone_allies_buff" },
		buffs = { "cryptic_overload_keystone_stack" },
		cap = CAP_MAX_STACKS_CAP,
	},
	{

		archetype = "cryptic",
		talent = "cryptic_dissector",
		kind = KIND_STACK_DISCRETE,
		slot = SLOT_INNER,
		buffs = { "cryptic_dissector_stack" },
		cap = CAP_MAX_STACKS_CAP,
	},
}

return Registry
