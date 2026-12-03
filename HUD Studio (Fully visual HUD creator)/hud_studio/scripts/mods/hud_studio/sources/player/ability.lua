---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_ability then
	return mod.hud_studio_player_ability
end

local AbilityFields = mod:core(mod.hud_studio_ability_fields, "sources/player/fields/ability/ability")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local IconOptions = mod:core(mod.hud_studio_icon_options, "sources/icon_options")

local write, write_presentation = AbilityFields.write, AbilityFields.write_presentation

local ABILITY_ID = "combat_ability"

local ACTIVE_LONG =
	"Applies to abilities that hold back the cooldown (e.g. Rampage) or ones that apply a temporary stance buff (e.g. Executioner's Stance)"

---@type PlayerField
local Field = {
	fields = {
		ability = {
			id = DataTypes.id("ability", {
				short = "Ability ID, e.g. veteran_combat_ability_stealth",
			}),
			group = DataTypes.id("ability_group", {
				short = "Ability Group ID; same for talent's base and improved variants",
			}),
			icon = DataTypes.material({
				short = "Ability Icon Face; use with_options",
				long = [[Shapes: 
- [Vanilla] Adapts To Class (Skitarii battery; rest are hexagon)
- .. the rest are custom shapes (masks) - **see below for full list**

Fill Color: 
- [Vanilla] Adapts To Class (Skitarii blue; rest are Red)
- .. the rest are custom colors (ramps) - **see below for full list**

Fill Behaviours: 
- [Vanilla] Cooldown & Active (fills up to your next charge, drains while in active state)
- Empty Until a Charge is Ready
- Active Duration Left 
- Always Full or Always Empty
]],
				options = IconOptions.axes(
					"ability",
					"adaptive",
					"[Vanilla] Adapts To Class",
					nil,
					IconOptions.ABILITY_RAMP,
					{ "cooldown", "ready_only", "ability_active", "full", "none" }
				),
				resolve = AbilityFields.resolve_icon,
			}),
			icon_frame = DataTypes.material({
				short = "Ability Icon Frame; use with_options",
				long = [[Shapes:
- [Vanilla] Adapts To Class (Skitarii battery; rest are hexagon)
- Hexagon
- Skitarii Battery
]],
				options = { { id = "shape", choices = { "adaptive", "hexagon", "battery" }, default = "adaptive" } },
				resolve = AbilityFields.resolve_frame,
			}),
			icon_glow = DataTypes.material({
				short = "Ability Icon Glow; use has_options",
				long = [[_Hidden while the ability is on cooldown._

Shapes:
- [Vanilla] Adapts To Class (Skitarii battery; rest are hexagon)
- Hexagon
- Skitarii Battery
]],
				options = { { id = "shape", choices = { "adaptive", "hexagon", "battery" }, default = "adaptive" } },
				resolve = AbilityFields.resolve_glow,
			}),
			is_ready = DataTypes.boolean({
				short = "At least one Ability charge ready?",
			}),
			name = DataTypes.string({
				short = "Natively localized Ability name, e.g. Shroudfield",
			}),
			name_simple = DataTypes.string({
				short = "HUD Studio Ability name short-hand, e.g. Shroudfield -> *Stealth*",
			}),
			progress_percent_to_next_charge = DataTypes.percent({
				short = "% progress to next Ability charge",
			}),
			cooldown_seconds_to_next_charge = DataTypes.number({
				short = "Seconds until next Ability charge",
			}),
			progress_percent_to_max_charges = DataTypes.percent({
				short = "% progress to all Ability charges",
			}),
			is_active = DataTypes.boolean({
				short = "Ability is running/active?",
				long = ACTIVE_LONG,
			}),
			active_progress_percent = DataTypes.percent({
				short = "% of Ability `is_active` duration remaining",
				long = ACTIVE_LONG,
				local_only = true,
			}),
			active_seconds = DataTypes.number({
				short = "Seconds of Ability `is_active` duration remaining",
				long = ACTIVE_LONG,
				local_only = true,
			}),
			charges = DataTypes.integer({
				short = "Number of current Ability charges",
				range = "1 .. n",
			}),
			max_charges = DataTypes.integer({
				short = "Number of max Ability charges",
				range = "1 .. n",
			}),
		},
	},
	sections = {
		{ id = "icon", label = "Icon" },
		{ id = "status", label = "Status" },
		{ id = "charges", label = "Charges" },
		{ id = "name", label = "Name" },
		{ id = "id", label = "ID" },
	},
	field_meta = {
		["ability.name"] = { section = "name" },
		["ability.name_simple"] = { section = "name" },
		["ability.icon"] = { section = "icon", label = mod:localize("ability_icon") },
		["ability.icon_frame"] = { section = "icon" },
		["ability.icon_glow"] = { section = "icon" },
		["ability.charges"] = { section = "charges" },
		["ability.max_charges"] = { section = "charges" },
		["ability.is_ready"] = { section = "status" },
		["ability.progress_percent_to_next_charge"] = { section = "status" },
		["ability.progress_percent_to_max_charges"] = { section = "status" },
		["ability.cooldown_seconds_to_next_charge"] = { section = "status" },
		["ability.is_active"] = { section = "status" },
		["ability.active_progress_percent"] = { section = "status" },
		["ability.active_seconds"] = { section = "status" },
		["ability.id"] = { section = "id" },
		["ability.group"] = { section = "id" },
	},

	ingredients = { ability = { "_icon_parts" } },
	write = function(values, player, unit)
		local ability = values.ability or {}
		values.ability = ability

		write(ability, unit, ABILITY_ID, player)
		write_presentation(ability, values)
	end,
}

mod.hud_studio_player_ability = Field
return Field
