---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_pocketables then
	return mod.hud_studio_player_pocketables
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local PocketablesFields = mod:core(mod.hud_studio_pocketables_fields, "sources/player/fields/pocketables/pocketables")
local write = PocketablesFields.write

---@type PlayerField
local Field = {
	fields = {
		pocketables = {
			id = DataTypes.id("pocketable", { short = "Carried item ID" }),
			icon = DataTypes.material({
				short = "Carried item icon",
				options = DataTypes.VARIANT_OPTIONS,
				resolve = DataTypes.resolve_icon_variant,
			}),
			color = DataTypes.argb({ short = "Carried item color tint" }),

			held = DataTypes.boolean({ short = "Is anything carried in the slot?" }),
			is_equipped = DataTypes.boolean({ short = "Is the carried item in hand?" }),

			deployable_is_held = DataTypes.boolean({
				short = "Is a deployable carried?",
				long = "e.g. ammo/health crate",
			}),
			deployable_is_equipped = DataTypes.boolean({
				short = "Is a deployable in hand?",
				long = "e.g. ammo/health crate",
			}),

			tome_is_held = DataTypes.boolean({ short = "Is a Scripture carried?" }),
			tome_is_equipped = DataTypes.boolean({ short = "Is a Scripture in hand?" }),

			grimoire_is_held = DataTypes.boolean({ short = "Is a Grimoire carried?" }),
			grimoire_is_equipped = DataTypes.boolean({ short = "Is a Grimoire in hand?" }),
		},
	},
	sections = {
		{ id = "id", label = "ID" },
		{ id = "icon", label = "Icon" },
		{ id = "status", label = "Status" },
		{ id = "deployables", label = "Deployables" },
		{ id = "tomes", label = "Tomes" },
	},
	field_meta = {
		["pocketables.id"] = { section = "id" },
		["pocketables.icon"] = { section = "icon" },
		["pocketables.held"] = { section = "icon" },
		["pocketables.is_equipped"] = { section = "icon" },
		["pocketables.deployable_is_held"] = { section = "deployables" },
		["pocketables.deployable_is_equipped"] = { section = "deployables" },
		["pocketables.tome_is_held"] = { section = "tomes" },
		["pocketables.tome_is_equipped"] = { section = "tomes" },
		["pocketables.grimoire_is_held"] = { section = "tomes" },
		["pocketables.grimoire_is_equipped"] = { section = "tomes" },
	},

	ingredients = { pocketables = { "_icon_small" } },
	write = function(values, player, unit)
		local pocketables = values.pocketables or {}
		values.pocketables = pocketables

		write(pocketables, unit)
	end,
}

mod.hud_studio_player_pocketables = Field
return Field
