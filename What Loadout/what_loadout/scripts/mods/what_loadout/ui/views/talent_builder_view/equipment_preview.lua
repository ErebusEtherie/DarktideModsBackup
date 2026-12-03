local mod = get_mod("what_loadout")
local Profile = mod.what_loadout_load_module("ui/view_elements/dossier/profile")
local Widgets = mod.what_loadout_load_module("ui/view_elements/dossier/widgets")
local MasterItems = require("scripts/backend/master_items")
local Preview = {}
local GOLD = Widgets.COLOR.accent
local NUMBER = "([%+%-]?%d+[.,]?%d*%%?)"

local function accent(value)
	return Widgets.tinted(tostring(value), GOLD)
end

local function percent(value)
	if type(value) ~= "number" then return "?" end
	return string.format("%.1f", value * 100):gsub("%.0$", "")
end

local function display_name(trait)
	local item = MasterItems.get_item(trait.id)
	local key = item and item.display_name
	return key and key ~= "" and Localize(key) or nil
end

-- Perks have an empty display_name; their rolled description is their name.
local function trait_name(trait)
	local name = display_name(trait)
	if name then return name end
	local description = Profile.trait_description(trait)
	return description ~= "" and description or trait.id
end

local function item_name(item)
	return item and (item.display_name or item.master_id) or "-"
end

local function stat_cell(value)
	return value == nil and "-" or percent(value) .. "%"
end

-- An unnamed trait's leading amount moves to the value column.
local function amount_cell(trait)
	if not trait then return "-", nil end
	local text = Profile.trait_description(trait)
	local value, rest = text:match("^" .. NUMBER .. "%s+(.+)$")
	return value or tostring(trait.rarity or "?"), rest or (text ~= "" and text or nil)
end

local function comparison_rows(match)
	local rows = {{label = "", tone = "accent",
		values = {mod:localize("build_import_column_saved"), mod:localize("build_import_column_owned")}}}
	local has_roll = false
	local function add(label, saved, owned)
		rows[#rows + 1] = {label = label, values = {saved, owned}, value_tone = saved == owned and "value" or "accent"}
	end
	for _, pair in ipairs(match.comparison or {}) do
		local saved, owned = pair.saved, pair.actual
		if pair.kind == "stat" then
			-- Enhanced Descriptions colours some stat names.
			add((Localize(pair.id):gsub("{#[^}]*}", "")), stat_cell(pair.wanted), stat_cell(pair.actual))
		else
			local name = display_name(saved or owned)
			if name then
				add(name, saved and tostring(saved.rarity or "?") or "-", owned and tostring(owned.rarity or "?") or "-")
				if saved and owned and stat_cell(saved.value) ~= stat_cell(owned.value) then
					add(mod:localize("build_import_trait_roll", name), stat_cell(saved.value), stat_cell(owned.value))
					has_roll = true
				end
			else
				local saved_value, saved_label = amount_cell(saved)
				local owned_value, owned_label = amount_cell(owned)
				add(saved_label or owned_label or (saved or owned).id, saved_value, owned_value)
			end
		end
	end
	return rows, has_roll
end

local function summary(match, saved_name, mode)
	local actual_name = item_name(match.actual)
	local lines = {mod:localize("build_import_mode", mod:localize("equipment_import_" .. mode))}
	if saved_name ~= actual_name and not match.mark_change then
		lines[#lines + 1] = mod:localize("build_import_saved", accent(saved_name))
	end
	if match.manual then lines[#lines + 1] = mod:localize("build_import_manual_weapon") end
	if match.own_id then lines[#lines + 1] = mod:localize("build_import_original_item") end
	if match.mark_change then
		lines[#lines + 1] = mod:localize("build_import_mark_" .. match.mark_status, accent(saved_name))
	end
	local rows, has_roll = comparison_rows(match)
	local notes = {}
	if has_roll then notes[1] = mod:localize("build_import_roll_explanation") end
	for _, field in ipairs({"blessings", "perks"}) do
		for _, trait in ipairs(match.actual[field] or {}) do
			local name = display_name(trait)
			local description = name and Profile.trait_description(trait) or ""
			if description ~= "" then
				notes[#notes + 1] = Widgets.tinted(name, Widgets.COLOR.value) .. ": "
					.. description:gsub(NUMBER, accent)
			end
		end
	end
	return {title = actual_name, description = table.concat(lines, "\n"), rows = rows,
		notes = table.concat(notes, "\n")}
end

function Preview.slot_name(index)
	if index == 1 then return mod:localize("build_import_melee") end
	if index == 2 then return mod:localize("build_import_ranged") end
	return mod:localize("build_import_curio", index - 2)
end

function Preview.row(row, index, options)
	local match = row.match
	local saved_name = item_name(row.saved)
	local entry = {title = Preview.slot_name(index), date = "",
		description = mod:localize("build_import_saved", saved_name), text2 = ""}
	local mode = index > 2 and options.mode == "similar" and "exact" or options.mode
	if not match then
		entry.date = mod:localize("build_import_no_match")
		-- This message includes assignment conflicts, not just inventory absence.
		entry.text2 = mod:localize(row.saved and "build_import_reason_" .. row.reason or "build_import_not_saved")
		entry.tooltip = table.concat({mod:localize("build_import_saved", accent(saved_name)),
			mod:localize("build_import_mode", mod:localize("equipment_import_" .. mode)), entry.text2}, "\n")
		return entry
	end
	entry.date = mod:localize(match.exact and "build_import_properties_exact"
		or "build_import_properties_differ", #match.differences)
	entry.text2 = mod:localize("build_import_matched", item_name(match.actual))
	if match.mark_change then
		entry.title = entry.title .. " — " .. mod:localize("build_import_mark_differs")
		local mark = mod:localize("build_import_mark_" .. match.mark_status, saved_name)
		entry.text2 = entry.text2 .. " — " .. mark
	end
	entry.summary = summary(match, saved_name, mode)
	return entry
end

function Preview.choice(row, match, index, options)
	local entry = Preview.row({saved = row.saved, match = match}, index, options)
	entry.title = item_name(match.actual)
	if match.mark_change then entry.title = entry.title .. " — " .. mod:localize("build_import_mark_differs") end
	local stats, traits = {}, {}
	for _, stat in ipairs(match.actual.base_stats or {}) do
		local key = match.actual.stat_keys and match.actual.stat_keys[stat.name]
		stats[#stats + 1] = (key and Localize(key) or stat.name) .. " " .. percent(stat.value) .. "%"
	end
	for _, field in ipairs({"blessings", "perks"}) do
		for _, trait in ipairs(match.actual[field] or {}) do
			local name = trait_name(trait)
			traits[#traits + 1] = field == "perks" and name or name .. " " .. tostring(trait.rarity or "?")
		end
	end
	entry.description = table.concat(stats, " / ")
	entry.text2 = table.concat(traits, " / ")
	return entry
end

return Preview
