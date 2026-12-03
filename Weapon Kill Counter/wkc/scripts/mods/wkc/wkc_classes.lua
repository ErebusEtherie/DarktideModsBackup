local mod = get_mod("wkc")

local FIELDS = mod._CLASS_FIELDS
local ALL = "all"
local ALL_ICON = "content/ui/materials/icons/system/escape/social"
local TAB_ICON = "content/ui/materials/hud/interactions/icons/pocketable_syringe_power"
local TAB_ICON_PACKAGE = "packages/ui/hud/interaction/interaction"
local VIEW_NAME = "wkc_class_view"
local BACKGROUND = {
	level = "content/levels/ui/inventory_weapon_view/inventory_weapon_view",
	camera_event = "event_register_inventory_weapon_preview_camera",
	shading = "content/shading_environments/ui/inventory",
}
local VIEW_PACKAGES = {
	"packages/ui/views/inventory_weapons_view/inventory_weapons_view",
	"packages/ui/views/system_view/system_view",
	"packages/ui/views/group_finder_view/group_finder_view",
}

mod._CLASS_ALL = ALL
mod._CLASS_ALL_ICON = ALL_ICON
mod._CLASS_VIEW_NAME = VIEW_NAME

local class_list
local playable
local template_info
local owner_class = {}
local owner_gear = {}
local owner_state
local owned_classes
local pins = mod:persistent_table("wkc_package_pins")

local function pin(package_name, on_loaded)
	if pins[package_name] == nil then
		pins[package_name] = Application.can_get_resource("package", package_name)
			and Managers.package:load(package_name, "wkc", on_loaded, true) or false
	end
	return pins[package_name] ~= false and Managers.package:has_loaded(package_name)
end

local function icon_loaded()
	mod._class_rev = (mod._class_rev or 0) + 1
end

function mod._class_icon(icon)
	return icon and pin(icon, icon_loaded) and icon or nil
end

function mod._class_list()
	if class_list then return class_list end
	local ArchetypeSettings = require("scripts/settings/archetype/archetype_settings")
	local Archetypes = require("scripts/settings/archetype/archetypes")
	local list, seen = {}, {}
	local function add(name)
		if type(name) ~= "string" or seen[name] then return end
		local archetype = Archetypes[name]
		if type(archetype) ~= "table" then return end
		seen[name] = true
		list[#list + 1] = {
			name = name,
			loc = archetype.archetype_name or ("loc_class_" .. name .. "_name"),
			icon = archetype.archetype_icon_large or ("content/ui/materials/icons/classes/" .. name),
		}
	end
	local order = ArchetypeSettings.archetype_ui_selection_order or {}
	for i = 1, #order do
		add(order[i])
	end
	local rest = {}
	for name in pairs(Archetypes) do
		if type(name) == "string" and not seen[name] then
			rest[#rest + 1] = name
		end
	end
	table.sort(rest)
	for i = 1, #rest do
		add(rest[i])
	end
	class_list = list
	return list
end

function mod._class_playable()
	if not playable then
		playable = {}
		local list = mod._class_list()
		for i = 1, #list do
			playable[list[i].name] = i
		end
	end
	return playable
end

local function lore_part(f, item)
	local v = f(item)
	if type(v) == "string" and v ~= "" and v ~= "n/a" and v ~= "-" then return v end
	return nil
end

local function full_weapon_name(Items, item)
	local family = lore_part(Items.weapon_lore_family_name, item)
	if not family then return nil end
	local name = family
	local pattern = lore_part(Items.weapon_lore_pattern_name, item)
	if pattern then name = name .. " " .. pattern end
	local mark = lore_part(Items.weapon_lore_mark_name, item)
	if mark then name = name .. " " .. mark end
	return name
end

local function build_template_info()
	local MasterItems = require("scripts/backend/master_items")
	local Items = require("scripts/utilities/items")
	local cached = MasterItems.get_cached()
	if type(cached) ~= "table" then return nil end
	local known = mod._class_playable()
	local info = {}
	for name, item in pairs(cached) do
		local template = type(item) == "table" and item.weapon_template
		local archetypes = template and item.archetypes
		if type(template) == "string" and template ~= "" and type(archetypes) == "table"
			and type(name) == "string" and name:find("/weapons/player/", 1, true) then
			local e = info[template]
			if not e then
				e = { classes = {}, n = 0 }
				info[template] = e
			end
			for _, a in pairs(archetypes) do
				if known[a] and not e.classes[a] then
					e.classes[a] = true
					e.n = e.n + 1
				end
			end
			if not e.icon and type(item.hud_icon) == "string" and item.hud_icon ~= "" then
				e.icon = item.hud_icon
			end
			if not e.name_item or name < e.name_item then
				local full = full_weapon_name(Items, item)
				if full then
					e.name, e.name_item = full, name
				end
			end
			if not e.slot and type(item.slots) == "table" then
				for _, slot in pairs(item.slots) do
					if slot == "slot_primary" or slot == "slot_secondary" then
						e.slot = slot
						e.melee = slot == "slot_primary"
					end
				end
			end
		end
	end
	return info
end

function mod._class_template_info()
	if not template_info then
		template_info = build_template_info()
	end
	return template_info
end

function mod._class_owner_state()
	return owner_state
end

function mod._class_owned()
	return owned_classes
end

function mod._class_fetch_owners()
	if owner_state == "loading" then return end
	local gear_service = Managers.data_service and Managers.data_service.gear
	local interfaces = Managers.backend and Managers.backend.interfaces
	local characters = interfaces and interfaces.characters
	if not (gear_service and characters) then return end
	local first = owner_state ~= "ready"
	owner_state = first and "loading" or "refreshing"
	Promise.all(gear_service:fetch_gear(), characters:fetch()):next(function(results)
		local gear_list, character_list = results[1], results[2]
		local known = mod._class_playable()
		local class_by_character = {}
		local owned = {}
		if type(character_list) == "table" then
			for _, c in pairs(character_list) do
				if type(c) == "table" and c.id and known[c.archetype] then
					class_by_character[c.id] = c.archetype
					owned[c.archetype] = true
				end
			end
		end
		local classes, gears = {}, {}
		if type(gear_list) == "table" then
			for gear_id, gear in pairs(gear_list) do
				local class = type(gear) == "table" and gear.characterId and class_by_character[gear.characterId]
				if class then
					local id = gear.uuid or gear_id
					classes[id] = class
					gears[id] = gear
				end
			end
		end
		owner_class, owner_gear, owned_classes = classes, gears, owned
		owner_state = "ready"
		mod._class_rev = (mod._class_rev or 0) + 1
	end):catch(function()
		owner_state = first and "failed" or "ready"
	end)
end

function mod._class_item_for_gear(gear_id)
	local gear = gear_id and owner_gear[gear_id]
	if not gear then return nil end
	local MasterItems = require("scripts/backend/master_items")
	return MasterItems.get_item_instance(gear, gear_id)
end

local function weapon_label(w, template_name)
	local family = w and w.display_family or ""
	local mark = w and w.display_mark or ""
	local label = family
	if mark ~= "" then
		label = (label ~= "" and (label .. " ") or "") .. mark
	end
	if label == "" then
		label = template_name
	end
	return label
end

function mod._class_build_rows(stats, info, owners)
	local weapons = stats and stats.weapons or {}
	local instances = stats and stats.instances or {}
	local known = mod._class_playable()
	local by_class = {}
	local function row_for(class, template_name)
		local list = by_class[class]
		if not list then
			list = {}
			by_class[class] = list
		end
		local r = list[template_name]
		if not r then
			local w = weapons[template_name]
			local e = info and info[template_name]
			r = { template = template_name, total_kills = w and w.kills or 0,
				label = e and e.name or weapon_label(w, template_name),
				best_kills = -1 }
			for i = 1, #FIELDS do
				r[FIELDS[i]] = 0
			end
			list[template_name] = r
		end
		return r
	end
	local function add(r, src)
		for i = 1, #FIELDS do
			local f = FIELDS[i]
			r[f] = r[f] + (src[f] or 0)
		end
	end
	local function offer_copy(r, gear_id, inst)
		if owners and owners[gear_id] and (inst.kills or 0) > r.best_kills then
			r.best_kills = inst.kills or 0
			r.gear_id = gear_id
		end
	end
	for template_name, w in pairs(weapons) do
		add(row_for(ALL, template_name), w)
		local e = info and info[template_name]
		if e and e.n == 1 then
			add(row_for(next(e.classes), template_name), w)
		end
	end
	for gear_id, inst in pairs(instances) do
		local template_name = inst.template
		local class = inst.class or (owners and owners[gear_id])
		if template_name and weapons[template_name] then
			offer_copy(row_for(ALL, template_name), gear_id, inst)
			local e = info and info[template_name]
			if e and e.n == 1 then
				offer_copy(row_for(next(e.classes), template_name), gear_id, inst)
			elseif known[class] then
				offer_copy(row_for(class, template_name), gear_id, inst)
			end
		end
		if known[class] then
			for mark_template, ledger in pairs(mod._mark_ledgers(inst)) do
				local e = info and info[mark_template]
				if weapons[mark_template] and not (e and e.n == 1) then
					add(row_for(class, mark_template), ledger)
				end
			end
		end
	end
	local out = {}
	for class, list in pairs(by_class) do
		local rows = {}
		for _, r in pairs(list) do
			if r.kills > 0 or r.missions_played > 0 then
				local e = info and info[r.template]
				r.icon = e and e.icon
				r.melee = e and e.melee or false
				r.slot = e and e.slot
				r.best_kills = nil
				rows[#rows + 1] = r
			end
		end
		out[class] = rows
	end
	return out
end

function mod._class_own_rows()
	return mod._class_build_rows(mod._stats, mod._class_template_info(), owner_class)
end

local SORTERS = {
	name = function(r) return r.label end,
	kills = function(r) return r.kills end,
	total_kills = function(r) return r.total_kills end,
	winrate = function(r)
		if r.missions_played <= 0 then return -1 end
		return r.missions_won / r.missions_played
	end,
	havoc_winrate = function(r)
		if r.havoc_missions_played <= 0 then return -1 end
		return r.havoc_missions_won / r.havoc_missions_played
	end,
	damage = function(r) return r.damage end,
	accuracy = function(r)
		if r.melee or r.shots_fired <= 0 then return -1 end
		return r.shots_hit / r.shots_fired
	end,
}
mod._CLASS_SORTERS = SORTERS

function mod._class_sort_rows(rows, key, descending)
	local get = SORTERS[key] or SORTERS.kills
	table.sort(rows, function(a, b)
		local va, vb = get(a), get(b)
		if va == vb then
			if a.kills ~= b.kills then return a.kills > b.kills end
			return a.label < b.label
		end
		if descending then return va > vb end
		return va < vb
	end)
	return rows
end

local function rate_text(won, played)
	if played <= 0 then return mod:localize("wkc_na") end
	local fmt_num = mod._fmt_num
	return string.format("%d%% (%s/%s)", math.floor(won / played * 100 + 0.5), fmt_num(won), fmt_num(played))
end

function mod._class_row_texts(r)
	local fmt_num = mod._fmt_num
	local winrate = rate_text(r.missions_won, r.missions_played)
	local accuracy
	if r.melee or r.shots_fired <= 0 then
		accuracy = mod:localize("wkc_na")
	else
		accuracy = string.format("%.1f%%", math.min(r.shots_hit / r.shots_fired, 1) * 100)
	end
	return fmt_num(r.kills), fmt_num(r.total_kills), winrate, mod._fmt_damage(r.damage), accuracy,
		rate_text(r.havoc_missions_won, r.havoc_missions_played)
end

function mod._class_background()
	return BACKGROUND
end

local view_registered = false

local function register_class_view()
	if view_registered then return true end
	mod:add_require_path("wkc/scripts/mods/wkc/wkc_classview")
	view_registered = mod:register_view({
		view_name = VIEW_NAME,
		view_settings = {
			init_view_function = function()
				return true
			end,
			class = "WeaponKillCounterClassView",
			disable_game_world = true,
			display_name = "wkc",
			load_always = true,
			levels = { BACKGROUND.level },
			load_in_hub = true,
			package = VIEW_PACKAGES,
			parent_transition_view = "inventory_background_view",
			path = "wkc/scripts/mods/wkc/wkc_classview",
			state_bound = true,
			use_transition_ui = false,
			wwise_states = { options = "ingame_menu" },
		},
		view_transitions = {},
		view_options = {
			close_all = false,
			close_previous = false,
			close_transition_time = nil,
			transition_time = nil,
		},
	}) == true
	return view_registered
end

register_class_view()

local tab_icon_ready = false
local TAB_ICON_SIZE, TAB_ICON_GAP, TAB_TEXT_MARGIN = 34, 8, 30

local function tab_update(content, style)
	if not tab_icon_ready then
		tab_icon_ready = pin(TAB_ICON_PACKAGE)
	end
	content.show_warning = tab_icon_ready and content.wkc_tab_icon or false
	local icon_style = style.exclamation_mark
	local text_style = style.text
	if icon_style and text_style and text_style.text_color then
		local c, t = icon_style.color, text_style.text_color
		c[1], c[2], c[3], c[4] = t[1], t[2], t[3], t[4]
	end
end

local function decorate_tab_widget(panel, widget)
	if not widget then return end
	local content, style = widget.content, widget.style
	local passes = widget.passes or {}
	for i = 1, #passes do
		local pass = passes[i]
		if pass.style_id == "exclamation_mark" and pass.value_id then
			content[pass.value_id] = TAB_ICON
			content.wkc_tab_icon = true
		end
	end
	local icon_style = style.exclamation_mark
	local text_style = style.text
	if not (icon_style and text_style) then return end
	icon_style.horizontal_alignment = "left"
	icon_style.vertical_alignment = "center"
	icon_style.size = { TAB_ICON_SIZE, TAB_ICON_SIZE }
	icon_style.offset = { TAB_TEXT_MARGIN, text_style.offset and text_style.offset[2] or 0, 2 }
	icon_style.color = { 255, 255, 255, 255 }
	local Text = require("scripts/utilities/ui/text")
	local height = content.size and content.size[2] or 100
	local text_width = Text.text_width(panel:ui_renderer(), content.text, text_style, { 2000, height })
	local extra = TAB_ICON_SIZE + TAB_ICON_GAP
	content.size = { text_width + TAB_TEXT_MARGIN * 2 + extra, height }
	local offset = text_style.offset
	if offset then
		offset[1] = offset[1] + extra / 2
	end
	panel._content_grid = panel:_setup_grid(panel._content_widgets, panel._alignment_list)
end

mod:hook_safe(CLASS.InventoryBackgroundView, "_setup_top_panel", function(self)
	if not register_class_view() then return end
	local settings = self._views_settings
	local panel = self._top_panel
	if not (settings and panel) then return end
	local index = #settings + 1
	settings[index] = {
		view_name = VIEW_NAME,
		unlocalized_display_name = mod:localize("wkc_class_tab"),
		update = tab_update,
		context = {
			can_exit = true,
			player_mode = true,
		},
		view_context = {
			can_exit = true,
			player_mode = true,
		},
	}
	panel:add_entry(mod:localize("wkc_class_tab"), function()
		self:_on_panel_option_pressed(index)
	end, tab_update)
	mod._class_list()
	mod._class_template_info()
	mod._class_fetch_owners()
end)

mod:hook_safe(CLASS.ViewElementMenuPanel, "add_entry", function(self)
	local entries = self._content
	local widgets = self._content_widgets
	if not (entries and widgets) then return end
	for i = 1, #entries do
		if entries[i].update == tab_update then
			decorate_tab_widget(self, widgets[i])
		end
	end
end)

mod:hook_safe(CLASS.InventoryBackgroundView, "_show_player_stats_from_tab_index", function(self)
	if self._active_view == VIEW_NAME and self._player_stats then
		self._player_stats:show(false)
	end
end)

mod:hook(CLASS.InventoryBackgroundView, "_can_swap_weapon", function(func, self, ...)
	if self._active_view == VIEW_NAME then
		return false
	end
	return func(self, ...)
end)
