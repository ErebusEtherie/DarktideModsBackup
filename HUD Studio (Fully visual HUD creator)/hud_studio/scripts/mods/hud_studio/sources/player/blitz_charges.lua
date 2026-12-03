---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_blitz_charges then
	return mod.hud_studio_player_blitz_charges
end

local BlitzChargesFields = mod:core(mod.hud_studio_blitz_charges_fields, "sources/player/fields/blitz/charges")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")

local write = BlitzChargesFields.write

---@type PlayerField
local Field = {
	fields = {
		blitz = {
			count = DataTypes.integer({ short = "Current Blitz charges" }),
			count_percent = DataTypes.percent({ short = "% of max Blitz charges held" }),
			max_count = DataTypes.integer({ short = "Maximum Blitz charges" }),
			uses_charges = DataTypes.boolean({
				short = "Blitz uses charges?",
				long = "Brain Rupture does not; grenades do",
			}),
			progress_percent_to_next_charge = DataTypes.percent({ short = "% progress to next Blitz charge" }),
			progress_percent_to_max_charges = DataTypes.percent({ short = "% progress to all Blitz charges" }),
			cooldown_seconds_to_next_charge = DataTypes.number({ short = "Seconds until next Blitz charge" }),
			is_ready = DataTypes.boolean({ short = "Any Blitz charges available?" }),
			color = DataTypes.argb({
				short = "Vanilla Blitz icon tint by charges left",
				long = "Gray for no-charge (Brain Rupture); red at empty; orange at low; else white",
			}),

			is_refilling = DataTypes.boolean({
				short = "Refills by itself?",
				long = "Assail refills blades over time; Immolation Grenades do not",
			}),

			is_active = DataTypes.boolean({
				short = "Active, holding back its cooldown?",
				long = "e.g. the Servo Skull Order",
			}),
			active_progress_percent = DataTypes.percent({
				short = "% of active duration remaining",
				long = "0 unless the blitz names a tracking buff",
				local_only = true,
			}),
			active_seconds = DataTypes.number({
				short = "Seconds remaining on active Blitz",
				long = "0 unless the blitz names a tracking buff",
				local_only = true,
			}),
		},
	},
	field_meta = {
		["blitz.color"] = { section = "icon" },
		["blitz.count"] = { section = "charges" },
		["blitz.count_percent"] = { section = "charges" },
		["blitz.max_count"] = { section = "charges" },
		["blitz.is_ready"] = { section = "charges" },
		["blitz.is_refilling"] = { section = "charges" },
		["blitz.uses_charges"] = { section = "charges" },
		["blitz.progress_percent_to_next_charge"] = { section = "charges" },
		["blitz.cooldown_seconds_to_next_charge"] = { section = "charges" },
		["blitz.progress_percent_to_max_charges"] = { section = "charges" },
		["blitz.is_active"] = { section = "state" },
		["blitz.active_progress_percent"] = { section = "state" },
		["blitz.active_seconds"] = { section = "state" },
	},
	write = function(values, player, unit)
		local blitz = values.blitz or {}
		values.blitz = blitz

		write(blitz, player, unit)
	end,
}

mod.hud_studio_player_blitz_charges = Field
return Field
