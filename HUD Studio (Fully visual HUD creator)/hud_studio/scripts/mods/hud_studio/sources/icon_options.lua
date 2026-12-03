---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_icon_options then
	return mod.hud_studio_icon_options
end

local ICON_MATERIAL = "content/ui/materials/icons/talents/hud/combat_container"
local ICON_TEXTURE_SLOT = "talent_icon"
local ICON_MASK_SLOT = "mask"
local ICON_RAMP_SLOT = "ramp"
local ICON_PROGRESS_SLOT = "progress"

local PREVIEW_ICONS = {
	ability = "content/ui/textures/icons/buffs/hud/veteran/veteran_ability_volley_fire",
	talent = "content/ui/textures/icons/buffs/hud/veteran/veteran_aura_assault_unit",
}

local PREVIEW_PROGRESS = { full = 1, none = 0 }

local LABELS = {

	["ability_mask_battery"] = "Ability Skitarii",
	["talent_default_mask"] = "Ability Square",
	["circle_frame_horde_mask"] = "Ability Circle",
	["square_frame_mask"] = "Small Square",
	["hex_frame_mask"] = "Small Hexagon",
	["circular_frame_mask"] = "Small Circle",
	["gradient_radial_invert"] = "Radial Fade 1",
	["blur_straight_02"] = "Radial Fade 2",
	["blur_straight"] = "Square Fade",
	["gradient_horizontal_tapered"] = "Horizontal Fade",

	["talent_ability"] = "Ability Red",
	["warp_ramp_03"] = "Ability Skitarii",
	["talent_aura"] = "Aura Gold",
	["talent_blitz"] = "Blitz Green",
	["talent_keystone"] = "Keystone Purple",

	["rarity_04"] = "Purple 1",
	["purple_ramp_01"] = "Purple 2",
	["warp_ramp_02"] = "Purple 3",

	["freeze_ramp_01"] = "Light Blue 1",
	["talent_default"] = "Light Blue 2",
	["horde_buff_family_gradient"] = "Light Blue 3",

	["blue_01"] = "Blue 1",

	["blue_ramp_01"] = "Dark Blue 1",
	["thunder_ramp"] = "Dark Blue 2",
	["blue_ramp_02"] = "Dark Blue 3",
	["plasma_rifle_ramp_02"] = "Dark Blue 4",
	["warp_ramp"] = "Dark Blue 5",
}

local MASK_PATHS = {
	"content/ui/textures/icons/talents/menu/talent_default_mask",
	"content/ui/textures/frames/horde/circle_frame_horde_mask",
	"content/ui/textures/icons/abilities/hud/ability_mask_battery",
	"content/ui/textures/frames/talents/square_frame_mask",
	"content/ui/textures/frames/talents/circular_frame_mask",
	"content/ui/textures/frames/talents/hex_frame_mask",
	"content/ui/textures/masks/gradient_radial_invert",
	"content/ui/textures/masks/blur_straight_02",
	"content/ui/textures/masks/blur_straight",
	"content/ui/textures/masks/gradient_horizontal_tapered",
	"content/ui/materials/masks/drop_shadow_center_fade",
}

local RAMP_PATHS = {

	"content/ui/textures/color_ramps/talent_ability",
	"content/ui/textures/color_ramps/talent_aura",
	"content/ui/textures/color_ramps/talent_blitz",
	"content/fx/textures/ramps/warp_ramp_03",
	"content/ui/textures/color_ramps/talent_keystone",

	"content/ui/textures/color_ramps/rarity_04",
	"content/fx/textures/ramps/purple_ramp_01",
	"content/fx/textures/ramps/warp_ramp_02",

	"content/ui/textures/color_ramps/fire_01",
	"content/fx/textures/ramps/lasgun_ramp_01",
	"content/fx/textures/ramps/fire_ramp_03",
	"content/ui/textures/mission_board/gradient_digital_blood_red",
	"content/ui/textures/color_ramps/rarity_06",
	"content/fx/textures/ramps/bleedfire_ramp_01",

	"content/fx/textures/ramps/fire_ramp_01",
	"content/fx/textures/ramps/lasgun_ramp_02",
	"content/fx/textures/ramps/fire_ramp_02",
	"content/ui/textures/mission_board/gradient_digital_frame_red",
	"content/ui/textures/mission_board/gradient_farme_selected_red",
	"content/ui/textures/mission_board/gradient_digital_disabled_red",
	"content/ui/textures/color_ramps/rarity_05",
	"content/ui/textures/color_ramps/fire_04",
	"content/ui/textures/color_ramps/fuse_01",

	"content/fx/textures/ramps/yellow_ramp_01",

	"content/ui/textures/mission_board/gradient_digital_green",
	"content/fx/textures/ramps/healing_ramp",
	"content/fx/textures/ramps/green_ramp_02",
	"content/fx/textures/ramps/enemy_fire_01",
	"content/fx/textures/ramps/yellow_green_ramp_01",

	"content/ui/textures/mission_board/gradient_farme_selected_green",
	"content/ui/textures/color_ramps/rarity_02",
	"content/ui/textures/mission_board/gradient_digital_disabled_green",
	"content/ui/textures/color_ramps/fuse_02",
	"content/fx/textures/ramps/yellow_white_ramp_01",

	"content/ui/textures/color_ramps/blue_01",
	"content/fx/textures/ramps/blue_ramp_01",
	"content/fx/textures/ramps/thunder_ramp",
	"content/fx/textures/ramps/blue_ramp_02",
	"content/fx/textures/ramps/plasma_rifle_ramp_02",
	"content/fx/textures/ramps/warp_ramp",
	"content/fx/textures/ramps/warp_ramp_controlled_03",
	"content/fx/textures/ramps/warp_ramp_controlled_01",
	"content/ui/textures/color_ramps/rarity_03",

	"content/ui/textures/color_ramps/hordes/horde_buff_family_gradient",
	"content/fx/textures/ramps/freeze_ramp_01",
	"content/ui/textures/color_ramps/talent_default",

	"content/ui/textures/color_ramps/rarity_01",
	"content/fx/textures/ramps/white_ramp_01",

	"content/fx/textures/ramps/green_ramp_01",
}

---@class IconOptions
local IconOptions = {

	MATERIAL = ICON_MATERIAL,
	TEXTURE_SLOT = ICON_TEXTURE_SLOT,
	PROGRESS_SLOT = ICON_PROGRESS_SLOT,
}

local MASK_OF, RAMP_OF = {}, {}
for i = 1, #MASK_PATHS do
	MASK_OF[string.match(MASK_PATHS[i], "([^/]+)$")] = MASK_PATHS[i]
end
for i = 1, #RAMP_PATHS do
	RAMP_OF[string.match(RAMP_PATHS[i], "([^/]+)$")] = RAMP_PATHS[i]
end

IconOptions.ABILITY_RAMP = RAMP_OF.talent_ability
IconOptions.KEYSTONE_RAMP = RAMP_OF.talent_keystone
IconOptions.AURA_RAMP = RAMP_OF.talent_aura

---@param id string
---@return string
local function label_of(id)
	return (string.gsub(" " .. string.gsub(id, "_", " "), " (%l)", function(c)
		return " " .. string.upper(c)
	end)):sub(2)
end

---@param id string
---@param lead string[][]
---@param paths string[]
---@param preview_of fun(choice: string): table
---@return LeafOption
local function texture_axis(id, lead, paths, preview_of)
	local axis = { id = id, choices = {}, default = lead[1][1], labels = {}, previews = {} }
	local function add(choice, label)
		axis.choices[#axis.choices + 1] = choice
		axis.labels[choice] = label
		axis.previews[choice] = preview_of(choice)
	end
	for i = 1, #lead do
		add(lead[i][1], lead[i][2])
	end
	for i = 1, #paths do
		local choice = string.match(paths[i], "([^/]+)$")
		if not axis.labels[choice] then
			add(choice, LABELS[choice] or label_of(choice))
		end
	end
	return axis
end

---@param choice string
---@param own string|nil
---@return string|nil
function IconOptions.mask_path(choice, own)
	if choice == "adaptive" then
		return own
	end
	return MASK_OF[choice]
end

---@param choice string
---@param own string|nil
---@return string|nil
function IconOptions.ramp_path(choice, own)
	if choice == "adaptive" then
		return own
	end
	return RAMP_OF[choice]
end

---@param mask_choice string
---@param own_mask string|nil
---@param ramp string|nil
---@param progress number
---@return table
function IconOptions.descriptor(mask_choice, own_mask, ramp, progress)
	local values = { [ICON_PROGRESS_SLOT] = progress }
	values[ICON_MASK_SLOT] = IconOptions.mask_path(mask_choice, own_mask)
	values[ICON_RAMP_SLOT] = ramp
	return { material = ICON_MATERIAL, values = values }
end

---@return string
local Ability
local function ability_own_ramp()

	Ability = Ability or mod:core(mod.hud_studio_player_ability_read, "sources/player/reads/ability_read")
	local config = Ability.config(nil, "combat_ability", mod.dl.player.local_player())
	return config and config.hud_icon_ramp or IconOptions.ABILITY_RAMP
end

---@param icon string  the kind's placeholder texture (PREVIEW_ICONS)
---@param mask_choice string
---@param own_mask string|nil
---@param ramp string|nil
---@param progress number
---@return table
local function preview(icon, mask_choice, own_mask, ramp, progress)
	local descriptor = IconOptions.descriptor(mask_choice, own_mask, ramp, progress)
	descriptor.values[ICON_TEXTURE_SLOT] = icon
	return descriptor
end

---@param kind string
---@param vanilla_mask string
---@param vanilla_label string
---@param own_mask string|nil
---@param own_ramp string
---@param fills string[]
---@return LeafOption[]
function IconOptions.axes(kind, vanilla_mask, vanilla_label, own_mask, own_ramp, fills)
	local icon = PREVIEW_ICONS[kind]
	local mask_axis = texture_axis(
		"mask",
		{
			{ vanilla_mask, vanilla_label },
			{ "hexagon", "Ability Hexagon" },
		},
		MASK_PATHS,
		function(choice)
			return preview(icon, choice, own_mask, own_ramp, 1)
		end
	)

	local adaptive_ramp_label = kind == "ability" and vanilla_label
		or "[Vanilla] " .. LABELS[string.match(own_ramp, "([^/]+)$")]

	local ramp_axis = texture_axis("ramp", { { "adaptive", adaptive_ramp_label } }, RAMP_PATHS, function(choice)
		return preview(icon, vanilla_mask, own_mask, IconOptions.ramp_path(choice, own_ramp), 1)
	end)

	if kind == "ability" then
		local adaptive_preview = ramp_axis.previews.adaptive
		ramp_axis.refresh = function()
			adaptive_preview.values[ICON_RAMP_SLOT] = ability_own_ramp()
		end
	end
	local fill_previews = {}
	for i = 1, #fills do
		fill_previews[fills[i]] = preview(icon, vanilla_mask, own_mask, own_ramp, PREVIEW_PROGRESS[fills[i]] or 0.5)
	end
	local fill_axis = { id = "fill_behaviour", choices = fills, default = fills[1], previews = fill_previews }
	mask_axis.loc = kind .. "_mask"
	ramp_axis.loc = kind .. "_ramp"
	fill_axis.loc = kind .. "_fill_behaviour"
	return { mask_axis, ramp_axis, fill_axis }
end

mod.hud_studio_icon_options = IconOptions
return IconOptions
