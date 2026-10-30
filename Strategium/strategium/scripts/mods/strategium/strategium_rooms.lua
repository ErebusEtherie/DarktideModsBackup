--[[
	The deck plan: twelve rooms on a 4x3 grid, one game screen each.

	Every room opens exactly one screen, the way walking up to it in the
	Mourningstar does. What lives inside those screens stays inside them:
	Party Finder and campaigns are in the Mission Board, talents, masteries and
	the stimm lab are tabs of the Inventory, live events are a tab at Melk's,
	and Social / News / Options are in the ESC menu on character select.

	  name   our string id for the room's full name (the info line)
	  short  our string id for the name on the tile, when the full name won't fit
	  icon   the game's own icon for the service: the Mourningstar's walk-up
	         prompt icon (hud/interactions, loaded with the interaction HUD
	         package) or the ESC menu's icon (icons/system/escape, loaded with the
	         system menu)
	  view   the screen it opens, with the hub's own { hub_interaction = true }
	  lock   a rule in strategium_services.lua
	  hint   a live status line in strategium_hints.lua
--]]

local HUD_ICONS = "content/ui/materials/hud/interactions/icons/"
local ESC_ICONS = "content/ui/materials/icons/system/escape/"

local Rooms = {
	{
		id = "mission_board",
		col = 1,
		row = 1,
		icon = HUD_ICONS .. "mission_board",
		view = "mission_board_view",
		hint = "missions",
	},
	{
		id = "psykhanium",
		col = 2,
		row = 1,
		icon = HUD_ICONS .. "training_grounds",
		view = "training_grounds_view",
		lock = "psykhanium",
	},
	{
		id = "havoc",
		col = 3,
		row = 1,
		icon = HUD_ICONS .. "havoc",
		view = "havoc_background_view",
		lock = "havoc",
		hint = "havoc",
	},
	{
		id = "expeditions",
		col = 4,
		row = 1,
		icon = HUD_ICONS .. "expeditions",
		view = "expedition_view",
		lock = "expeditions",
	},
	{
		id = "inventory",
		col = 1,
		row = 2,
		icon = ESC_ICONS .. "inventory",
		icon_from_menu = true,
		view = "inventory_background_view",
	},
	{
		id = "armoury",
		col = 2,
		row = 2,
		icon = HUD_ICONS .. "credits_store",
		view = "credits_vendor_background_view",
		lock = "armoury",
		hint = "armoury",
	},
	{
		id = "shrine",
		col = 3,
		row = 2,
		icon = HUD_ICONS .. "forge",
		view = "crafting_view",
		lock = "shrine",
		hint = "shrine",
	},
	{
		id = "melk",
		col = 4,
		row = 2,
		icon = HUD_ICONS .. "contracts",
		view = "contracts_background_view",
		lock = "melk",
		hint = "contracts",
	},
	{
		id = "penances",
		col = 1,
		row = 3,
		icon = HUD_ICONS .. "penances",
		view = "penance_overview_view",
		context = {
			can_exit = true,
		},
		hint = "penances",
	},
	{
		id = "commissary",
		col = 2,
		row = 3,
		icon = HUD_ICONS .. "cosmetics_store",
		view = "cosmetics_vendor_background_view",
		lock = "commissary",
	},
	{
		id = "vestures",
		col = 3,
		row = 3,
		icon = HUD_ICONS .. "premium_store",
		view = "store_view",
		context = {
			can_exit = true,
		},
		hint = "vestures",
	},
	{
		id = "barber",
		col = 4,
		row = 3,
		icon = HUD_ICONS .. "barber",
		view = "barber_vendor_background_view",
	},
}

local by_id = {}

for i = 1, #Rooms do
	local room = Rooms[i]

	room.index = i
	room.name = "room_" .. room.id
	room.short = "room_" .. room.id .. "_short"
	room.description = "room_" .. room.id .. "_description"
	by_id[room.id] = room
end

-- The layouts other than the deck plan group the rooms the same way: what
-- you do, what you buy, what is yours.
local GROUPS = {
	{
		id = "operations",
		name = "group_operations",
		rooms = {
			"mission_board",
			"psykhanium",
			"havoc",
			"expeditions",
		},
	},
	{
		id = "requisition",
		name = "group_requisition",
		rooms = {
			"armoury",
			"shrine",
			"melk",
			"commissary",
			"vestures",
		},
	},
	{
		id = "personal",
		name = "group_personal",
		rooms = {
			"inventory",
			"penances",
			"barber",
		},
	},
}

local grouped = {}

for _, group in ipairs(GROUPS) do
	for position, id in ipairs(group.rooms) do
		by_id[id].group = group.id
		by_id[id].group_position = position
		grouped[#grouped + 1] = id
	end
end

return {
	list = Rooms,
	by_id = by_id,
	GROUPS = GROUPS,
	GROUPED = grouped,
	COLUMNS = 4,
	ROWS = 3,
	-- The walk-up icons are drawn in the hub by the world markers (the
	-- interaction marker template), so their textures come with those HUD
	-- packages; both are loaded.
	HUD_ICON_PACKAGES = {
		"packages/ui/hud/world_markers/world_markers",
		"packages/ui/hud/interaction/interaction",
	},
}
