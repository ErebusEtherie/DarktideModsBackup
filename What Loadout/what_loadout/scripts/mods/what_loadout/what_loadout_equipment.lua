-- Inventory matching is independent of views and backend calls. Missing slots
-- are left unchanged, and an owned item can satisfy at most one curio slot.
local Equipment = {}
Equipment.SLOTS = {"slot_primary", "slot_secondary",
	"slot_attachment_1", "slot_attachment_2", "slot_attachment_3"}

local function finite(value)
	return type(value) == "number" and value == value
		and value ~= math.huge and value ~= -math.huge
end

local function has_id(saved, id)
	if saved.gear_id == id then return true end
	for _, candidate in ipairs(saved.gear_ids or {}) do
		if candidate == id then return true end
	end
	return false
end

local function numeric_match(actual, wanted, mode, tolerance)
	if mode == "similar" and (actual == nil or wanted == nil) then
		return true, actual == wanted and 0 or 1
	end
	if wanted == nil then return actual == nil, 0 end
	if not finite(actual) or not finite(wanted) then return false, 0 end
	local delta = actual - wanted
	if mode == "similar" then return true, math.abs(delta) end
	if mode == "exact" then return math.abs(delta) < 0.000001, math.abs(delta) end
	return delta >= -tolerance - 0.000001, math.abs(delta)
end

local function traits_by_key(entries, deps)
	if type(entries) ~= "table" then return nil end
	local result = {}
	for _, entry in ipairs(entries) do
		if type(entry) ~= "table" or type(entry.id) ~= "string" then return nil end
		local key = deps.trait_key and deps.trait_key(entry.id) or entry.id
		if not key or result[key] then return nil end
		result[key] = entry
	end
	return result
end

local function compare_traits(wanted, actual, kind, options, deps, differences, allow_different)
	local left, right = traits_by_key(wanted, deps), traits_by_key(actual, deps)
	if not left or not right then return nil, "traits_unavailable" end
	local score = 0
	for key, entry in pairs(left) do
		local candidate = right[key]
		if not candidate then
			if not allow_different then return nil, "different_traits" end
			differences[#differences + 1] = {kind = kind, id = entry.id, field = "missing"}
			score = score + 100
		else
			local tolerance = options.mode == "tolerant" and options.rank_tolerance or 0
			local ok, delta = numeric_match(candidate.rarity, entry.rarity, options.mode, tolerance)
			if not ok then return nil, "trait_rank" end
			score = score + delta * 5
			if delta > 0.000001 then
				differences[#differences + 1] = {kind = kind, id = entry.id,
					field = "rank", wanted = entry.rarity, actual = candidate.rarity}
			end
			-- Rank tolerance does not relax rolls. Similar weapons permits both.
			ok, delta = numeric_match(candidate.value, entry.value, options.mode, 0)
			if not ok then return nil, "trait_roll" end
			score = score + delta
			if delta > 0.000001 then
				differences[#differences + 1] = {kind = kind, id = entry.id,
					field = "roll", wanted = entry.value, actual = candidate.value}
			end
			right[key] = nil
		end
	end
	if next(right) and not allow_different then return nil, "different_traits" end
	for _, entry in pairs(right) do
		differences[#differences + 1] = {kind = kind, id = entry.id, field = "added"}
		score = score + 100
	end
	return score
end

local function stats_by_key(item)
	if type(item.base_stats) ~= "table" then return nil end
	local result = {}
	for _, stat in ipairs(item.base_stats) do
		local key = type(stat) == "table" and (item.stat_keys and item.stat_keys[stat.name] or stat.name)
		if type(key) ~= "string" or result[key] ~= nil or not finite(stat.value) then return nil end
		result[key] = stat.value
	end
	return result
end

-- Every stat and trait side by side, in the owned item's stat order.
local function comparison(saved, actual, deps, weapon)
	local rows = {}
	if weapon then
		local wanted = stats_by_key(saved) or {}
		for _, stat in ipairs(actual.base_stats or {}) do
			local key = actual.stat_keys and actual.stat_keys[stat.name] or stat.name
			rows[#rows + 1] = {kind = "stat", id = key, wanted = wanted[key], actual = stat.value}
		end
	end
	local function key(entry) return deps.trait_key and deps.trait_key(entry.id) or entry.id end
	for _, field in ipairs({"blessings", "perks"}) do
		local owned = traits_by_key(actual[field], deps) or {}
		for _, entry in ipairs(saved[field] or {}) do
			rows[#rows + 1] = {kind = field, saved = entry, actual = owned[key(entry)]}
			owned[key(entry)] = nil
		end
		for _, entry in ipairs(actual[field] or {}) do
			if owned[key(entry)] then rows[#rows + 1] = {kind = field, actual = entry} end
		end
	end
	return rows
end

local function compare(saved, candidate, options, deps, slot, allow_different)
	if not deps.valid_slot(candidate.item, slot) then return nil, "incompatible_slot" end
	local actual = candidate.saved
	local weapon = slot == "slot_primary" or slot == "slot_secondary"
	-- Relaxation applies to weapons. A curio's bonus is still part of the build.
	if options.mode == "similar" and not weapon then
		options = {mode = "exact", stat_tolerance = 0, rank_tolerance = 0}
	end
	if allow_different then options = {mode = "similar", stat_tolerance = 0, rank_tolerance = 0} end
	if weapon then
		local same_mark = actual.master_id == saved.master_id
		if not same_mark and (not saved.pattern or actual.pattern ~= saved.pattern) then
			return nil, "different_pattern"
		end
	else
		-- Curio cosmetic master IDs do not determine their main bonus. Its trait
		-- identity is checked with every other blessing below.
		if saved.item_type and actual.item_type ~= saved.item_type then
			return nil, "incompatible_slot"
		end
	end
	local differences, score = {}, 0
	if weapon then
		local wanted_stats, actual_stats = stats_by_key(saved), stats_by_key(actual)
		if not wanted_stats or not actual_stats or not next(wanted_stats) then
			return nil, "stats_unavailable"
		end
		for key, value in pairs(wanted_stats) do
			local tolerance = options.mode == "tolerant" and options.stat_tolerance / 100 or 0
			local ok, delta = numeric_match(actual_stats[key], value, options.mode, tolerance)
			if not ok then return nil, "weapon_stats" end
			score = score + delta
			if delta > 0.000001 then
				differences[#differences + 1] = {kind = "stat", id = key,
					wanted = value, actual = actual_stats[key]}
			end
			actual_stats[key] = nil
		end
		if next(actual_stats) then return nil, "stats_unavailable" end
	end
	for _, field in ipairs({"perks", "blessings"}) do
		local trait_score, reason = compare_traits(saved[field], actual[field],
			field, options, deps, differences, allow_different)
		if not trait_score then return nil, reason end
		score = score + trait_score
	end
	table.sort(differences, function(a, b)
		return a.kind .. a.id .. (a.field or "") < b.kind .. b.id .. (b.field or "")
	end)
	local same_mark = not weapon or saved.master_id == actual.master_id
	return {
		item = candidate.item, saved = saved, actual = actual, slot = slot,
		gear_id = actual.gear_id, differences = differences,
		comparison = comparison(saved, actual, deps, weapon),
		exact = #differences == 0, own_id = has_id(saved, actual.gear_id),
		mark_change = weapon and not same_mark,
		-- Prefer exact properties, then the original instance, then its mark.
		cost = (#differences == 0 and 0 or 1000) + score * 10
			+ (has_id(saved, actual.gear_id) and 0 or 2) + (same_mark and 0 or 1),
	}
end

function Equipment.options(values)
	values = values or {}
	local mode = values.mode
	if mode ~= "minimum" and mode ~= "tolerant" and mode ~= "similar" then mode = "exact" end
	return {mode = mode, stat_tolerance = math.max(0, math.min(20, tonumber(values.stat_tolerance) or 5)),
		rank_tolerance = math.max(0, math.min(3, math.floor(tonumber(values.rank_tolerance) or 0))),
		auto_marks = values.auto_marks == true}
end

function Equipment.plan(record, inventory, values, deps, selections)
	local player = type(record) == "table" and record.player
	if type(player) ~= "table" or type(inventory) ~= "table" then return nil, "build_unavailable" end
	local options = Equipment.options(values)
	local wanted, weapons = {}, type(player.weapons) == "table" and player.weapons or {}
	wanted[1], wanted[2] = weapons.melee, weapons.ranged
	for i, curio in ipairs(player.curios or {}) do
		if i > 3 then break end
		local index = tonumber(tostring(curio.slot or ""):match("^slot_attachment_(%d)$")) or i
		if index >= 1 and index <= 3 then wanted[index + 2] = curio.item end
	end
	local candidates, seen = {}, {}
	for _, item in pairs(inventory) do
		if type(item) == "table" and type(item.gear_id) == "string" and not seen[item.gear_id] then
			seen[item.gear_id] = true
			local saved = deps.snapshot_live(item)
			if saved then candidates[#candidates + 1] = {item = item, saved = saved} end
		end
	end
	table.sort(candidates, function(a, b) return a.saved.gear_id < b.saved.gear_id end)
	local plan = {rows = {}, matched = 0, skipped = 0, options = options, record = record, selections = {}}
	local curio_matches = {}
	for index, slot in ipairs(Equipment.SLOTS) do
		local source = type(wanted[index]) == "table" and deps.snapshot_saved(wanted[index]) or nil
		local row = {slot = slot, saved = source, reason = source and "no_match" or "not_saved", candidates = {}}
		plan.rows[index] = row
		if source then
			local matches, best, best_reason, best_progress = {}, nil, nil, -1
			local progress = {different_pattern = 0, incompatible_slot = 0,
				stats_unavailable = 1, weapon_stats = 2, traits_unavailable = 3,
				different_traits = 3, trait_rank = 4, trait_roll = 5}
			for j, candidate in ipairs(candidates) do
				if index <= 2 then
					local alternative = compare(source, candidate, options, deps, slot, true)
					if alternative then row.candidates[#row.candidates + 1] = alternative end
				end
				local match, reason = compare(source, candidate, options, deps, slot)
				if match then
					matches[j] = match
					if not best or match.cost < best.cost then best = match end
				elseif (progress[reason] or 0) > best_progress then
					best_reason, best_progress = reason, progress[reason] or 0
				end
			end
			row.reason = best and "no_match" or best_reason or row.reason
			if index <= 2 then
				row.match = best
				table.sort(row.candidates, function(a, b)
					return a.cost < b.cost or a.cost == b.cost and a.gear_id < b.gear_id
				end)
				local selected = selections and selections[slot]
				if selected ~= nil then
					plan.selections[slot] = selected
					row.match = nil
					if selected == false then
						row.reason = "kept_current"
					else
						for _, alternative in ipairs(row.candidates) do
							if alternative.gear_id == selected then
								row.match = alternative
								row.match.manual = true
								break
							end
						end
						if not row.match then
							return nil, "equipment_import_changed", "selected " .. slot .. " weapon "
								.. tostring(selected) .. " is unavailable or incompatible"
						end
					end
				end
			else curio_matches[index - 2] = matches end
		end
	end
	-- Three slots have eight assignment states. This is linear in inventory
	-- size rather than enumerating every combination of three curios.
	local bits = {1, 2, 4}
	local best = {cost = 0, matches = {}, count = 0}
	for target_mask = 1, 7 do
		-- Curios in slots we cannot replace remain equipped. Reserve those IDs
		-- so a partial import cannot create a duplicate in another slot.
		local reserved = {}
		for i = 1, 3 do
			if math.floor(target_mask / bits[i]) % 2 == 0 and deps.current_id then
				local id = deps.current_id(Equipment.SLOTS[i + 2])
				if id then reserved[id] = true end
			end
		end
		local states = {[0] = {cost = 0, matches = {}, count = 0}}
		for j, candidate in ipairs(candidates) do
			if not reserved[candidate.saved.gear_id] then
				local previous = {}
				for mask, state in pairs(states) do previous[mask] = state end
				for mask, state in pairs(previous) do
					for i = 1, 3 do
						local match = curio_matches[i] and curio_matches[i][j]
						if match and math.floor(target_mask / bits[i]) % 2 == 1
							and math.floor(mask / bits[i]) % 2 == 0 then
							local next_mask, cost = mask + bits[i], state.cost + match.cost
							if not states[next_mask] or cost < states[next_mask].cost then
								local matches = {}
								for k, value in pairs(state.matches) do matches[k] = value end
								matches[i] = match
								states[next_mask] = {cost = cost, matches = matches, count = state.count + 1}
							end
						end
					end
				end
			end
		end
		local state = states[target_mask]
		if state and (state.count > best.count or state.count == best.count and state.cost < best.cost) then
			best = state
		end
	end
	for i = 1, 3 do plan.rows[i + 2].match = best.matches[i] end
	for _, row in ipairs(plan.rows) do
		if row.match then plan.matched = plan.matched + 1
		else plan.skipped = plan.skipped + 1 end
	end
	return plan
end

return Equipment
