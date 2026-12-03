local mod = get_mod("what_loadout")
local Equipment = mod.what_loadout_load_module("utilities/equipment")
local Dump = mod.what_loadout_load_module("managers/builds/dump")
local Profile = mod.what_loadout_load_module("ui/view_elements/dossier/profile")
local MasterItems = require("scripts/backend/master_items")
local Mastery = require("scripts/utilities/mastery")
local Items = require("scripts/utilities/items")
local ProfileUtils = require("scripts/utilities/profile_utils")
local Unlocks = require("scripts/settings/player/player_progression_unlocks")

local EquipmentImport = {}
local operations = {}

local function context(view)
	local root = view and view._context and view._context.parent
	if not root or root._destroyed or root._is_own_player ~= true or root._is_readonly
		or view._destroyed or view._is_own_player ~= true or view._is_readonly then
		return nil, "equipment_import_own_inventory"
	end
	if not root:is_inventory_synced() then return nil, "equipment_import_loading" end
	local profile = root._preview_player and root._preview_player:profile()
	if not profile then return nil, "equipment_import_own_inventory" end
	return root, profile
end

local function enrich(saved)
	local result = {}
	for key, value in pairs(saved) do result[key] = value end
	local item = type(saved.master_id) == "string" and MasterItems.get_item(saved.master_id)
	if item then
		local metadata = Dump.item_snapshot(item, Profile)
		result.pattern = metadata.pattern or result.pattern
		local template = Profile.deps.weapon_template(item)
		local keys = {}
		for _, stat in ipairs(saved.base_stats or {}) do
			local definition = template and template.base_stats and template.base_stats[stat.name]
			if definition and definition.display_name then keys[stat.name] = definition.display_name end
		end
		result.stat_keys = next(keys) and keys or result.stat_keys
		result.display_name = result.display_name or Items.display_name(item)
	end
	return result
end

local function options()
	return {mode = mod:get("equipment_import_matching"),
		stat_tolerance = mod:get("equipment_import_stat_tolerance"),
		rank_tolerance = mod:get("equipment_import_rank_tolerance"),
		auto_marks = mod:get("equipment_import_auto_marks")}
end

local function valid_slot(root, profile, item, slot)
	if not root:_valid_slot_for_archetype(slot) or not table.contains(item.slots or {}, slot)
		or not Items.is_item_compatible_with_profile(item, profile)
		or Items.character_level(item) > (profile.current_level or 0) then return false end
	local attachment = slot:match("^slot_attachment_(%d)$")
	local unlock = attachment and Unlocks["gadget_slot_" .. attachment]
	return not unlock or (profile.current_level or 0) >= unlock
end

-- Plain snapshots only. Sorting makes preview comparisons independent of hash order.
local function signature(value)
	if type(value) ~= "table" then return type(value) .. ":" .. tostring(value) end
	local keys, parts = {}, {}
	for key in pairs(value) do keys[#keys + 1] = key end
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	for _, key in ipairs(keys) do
		parts[#parts + 1] = signature(key) .. "=" .. signature(value[key])
	end
	return "{" .. table.concat(parts, "|") .. "}"
end

local function snapshot(value)
	if type(value) ~= "table" then return value end
	local result = {}
	for key, entry in pairs(value) do result[key] = snapshot(entry) end
	return result
end

-- Keep the original values as well as the signature so a rejected recheck
-- identifies the field that changed, even when its source was mutated in place.
local function first_change(before, after, path)
	if type(before) ~= "table" or type(after) ~= "table" then
		if before ~= after then return path, before, after end
		return
	end
	local keys, seen = {}, {}
	for key in pairs(before) do keys[#keys + 1], seen[key] = key, true end
	for key in pairs(after) do if not seen[key] then keys[#keys + 1] = key end end
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	for _, key in ipairs(keys) do
		local changed, old, new = first_change(before[key], after[key],
			path == "" and tostring(key) or path .. "." .. tostring(key))
		if changed then return changed, old, new end
	end
end

local function describe(value)
	return type(value) == "table" and "table" or (type(value) .. ":" .. tostring(value))
end

local function mark_status(root, match, auto_marks)
	if not match.mark_change then return "same" end
	if not auto_marks then return "needed" end
	local mastery = root.masteries_data and root.masteries_data[match.actual.pattern]
	if not mastery then return "unavailable" end
	for _, mark in ipairs(Mastery.get_all_mastery_marks(mastery)) do
		if mark.item and mark.item.name == match.saved.master_id then
			return mark.unlocked and "change" or "locked"
		end
	end
	return "unavailable"
end

function EquipmentImport.plan(view, record, selections)
	local root, profile = context(view)
	if not root then return nil, profile end
	if type(record) ~= "table" or type(record.player) ~= "table" then
		return nil, "build_unavailable"
	end
	local trait_keys = {}
	local plan, err, detail = Equipment.plan(record, root._inventory_items, options(), {
		snapshot_live = function(item)
			if not math.is_uuid(item.gear_id) then return nil end
			if item.item_type ~= "WEAPON_MELEE" and item.item_type ~= "WEAPON_RANGED"
				and item.item_type ~= "GADGET" then return nil end
			local snapshot = Dump.item_snapshot(item, Profile)
			snapshot.display_name = Items.display_name(item)
			return snapshot
		end,
		snapshot_saved = enrich,
		trait_key = function(id)
			if not trait_keys[id] then trait_keys[id] = Profile.trait_name(id) or id end
			return trait_keys[id]
		end,
		valid_slot = function(item, slot) return valid_slot(root, profile, item, slot) end,
		current_id = function(slot)
			local item = root:_get_item(root._preview_profile_equipped_items[slot])
			return item and item.gear_id
		end,
	}, selections)
	if not plan then return nil, err, detail end
	local mark_statuses = {}
	local function status(match)
		if not match.mark_change then return "same" end
		local key = tostring(match.actual.pattern) .. "|" .. match.saved.master_id
		if not mark_statuses[key] then mark_statuses[key] = mark_status(root, match, plan.options.auto_marks) end
		return mark_statuses[key]
	end
	local stamp = {options = plan.options, record = record, selections = plan.selections, current = {}, selected = {}}
	for _, row in ipairs(plan.rows) do
		for _, candidate in ipairs(row.candidates) do
			candidate.mark_status = status(candidate)
		end
		local current = root._preview_profile_equipped_items[row.slot]
		stamp.current[row.slot] = current and current.gear_id
		if row.match then
			row.match.mark_status = status(row.match)
			stamp.selected[row.slot] = {item = row.match.actual, mark = row.match.mark_status}
		end
	end
	plan.root, plan.character_id = root, profile.character_id
	plan.preset_id = ProfileUtils.get_active_profile_preset_id()
	stamp.character, stamp.preset = plan.character_id, plan.preset_id
	plan.signature = signature(stamp)
	plan.validation = snapshot(stamp)
	return plan
end

-- Recheck the preview before any writes. Native mark changes are sequential
-- and finish their cosmetic updates before gear equips use normal validation.
function EquipmentImport.apply(view, preview, done)
	local latest, err, detail = EquipmentImport.plan(view, preview.record, preview.selections)
	if not latest then
		mod:error("equipment import recheck failed: %s; weapon choices: %s",
			tostring(detail or err), signature(preview.selections))
		done(false, err) return
	end
	if latest.root ~= preview.root or latest.signature ~= preview.signature then
		if latest.root ~= preview.root then
			mod:error("equipment import recheck failed: inventory view instance changed")
		else
			local field, old, new = first_change(preview.validation, latest.validation, "")
			mod:error("equipment import recheck failed: %s changed from %s to %s; weapon choices: %s",
				field or "preview signature", describe(old), describe(new), signature(preview.selections))
		end
		done(false, "equipment_import_changed")
		return
	end
	local root = latest.root
	if root._wl_equipment_busy then done(false, "equipment_import_busy") return end
	local op = {root = root}
	operations[op] = true
	root._wl_equipment_busy = true
	local report = {applied = 0, skipped = latest.skipped, marks_changed = 0,
		marks_pending = 0, marks_failed = 0}
	local function finish(ok, reason)
		if not operations[op] then return end
		operations[op] = nil
		root._wl_equipment_busy = nil
		done(ok, reason, report)
	end
	local function still_open()
		local current, profile = context(view)
		return not op.cancelled and current == root and view._wl_import_open == true
			and root._active_view == "talent_builder_view"
			and profile.character_id == latest.character_id
			and ProfileUtils.get_active_profile_preset_id() == latest.preset_id
	end
	local function equip()
		if not still_open() then finish(false, "equipment_import_cancelled") return end
		local originals = {}
		for _, row in ipairs(latest.rows) do
			if row.match then
				local item = root._inventory_items[row.match.gear_id]
				if not item or not valid_slot(root, root._preview_player:profile(), item, row.slot) then
					mod:error("equipment import equip rejected: %s weapon %s is %s",
						row.slot, row.match.gear_id, item and "no longer eligible" or "missing from inventory")
					finish(false, "equipment_import_changed") return
				end
				originals[row.slot] = {item = root._preview_profile_equipped_items[row.slot]}
			end
		end
		local ok, failure = pcall(function()
			for _, row in ipairs(latest.rows) do
				if row.match then
					root:event_inventory_view_equip_item(row.slot,
						root._inventory_items[row.match.gear_id], true)
					report.applied = report.applied + 1
				end
			end
			for _, row in ipairs(latest.rows) do
				if row.match then
					local item = root:_get_item(root._preview_profile_equipped_items[row.slot])
					if not item or item.gear_id ~= row.match.gear_id
						or root._invalid_slots[row.slot] or root._duplicated_slots[row.slot] then
						error("inventory rejected " .. row.slot)
					end
				end
			end
		end)
		if not ok then
			for slot, original in pairs(originals) do
				pcall(root.event_inventory_view_equip_item, root, slot, original.item, true)
			end
			mod:error("equipment import failed: %s", tostring(failure))
			report.applied = 0
			finish(false, "equipment_import_failed")
			return
		end
		finish(true)
	end
	local index = 0
	local function next_mark()
		if not still_open() then finish(false, "equipment_import_cancelled") return end
		index = index + 1
		local row = latest.rows[index]
		if not row then equip() return end
		local match = row.match
		if not match or not match.mark_change then next_mark() return end
		if match.mark_status ~= "change" then
			report.marks_pending = report.marks_pending + 1
			next_mark()
			return
		end
		local ok, promise = pcall(root.event_switch_mark,
			root, match.gear_id, match.saved.master_id)
		if not ok or not promise then
			report.marks_failed = report.marks_failed + 1
			report.marks_pending = report.marks_pending + 1
			next_mark()
			return
		end
		promise:next(function()
			if not operations[op] then return end
			-- The native promise resolves without a value after refreshing the view.
			local item = root._inventory_items[match.gear_id]
			if item and item.name == match.saved.master_id then
				report.marks_changed = report.marks_changed + 1
			else
				report.marks_failed = report.marks_failed + 1
				report.marks_pending = report.marks_pending + 1
			end
			next_mark()
		end):catch(function(failure)
			if not operations[op] then return end
			mod:error("equipment mark change failed: %s", tostring(failure))
			report.marks_failed = report.marks_failed + 1
			report.marks_pending = report.marks_pending + 1
			next_mark()
		end)
	end
	next_mark()
end

function EquipmentImport.on_unload()
	for op in pairs(operations) do
		op.cancelled = true
		op.root._wl_equipment_busy = nil
		operations[op] = nil
	end
end

return EquipmentImport
