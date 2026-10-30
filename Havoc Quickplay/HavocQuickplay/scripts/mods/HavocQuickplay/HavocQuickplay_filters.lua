local mod = get_mod("HavocQuickplay")

local C = mod.C
local S = mod.S

local REGION_NAMES_PATH = "scripts/settings/backend/region_localization"
local CIRCUMSTANCES_PATH = "scripts/settings/circumstance/circumstance_templates"
local THEME_PREFIX = "theme:"
local THEME_NAMES = {
	toxic_gas = "loc_circumstance_toxic_gas_title",
	ventilation_purge = "loc_circumstance_ventilation_purge_title",
	darkness = "loc_circumstance_darkness_title",
	ember = "loc_circumstance_ember_title",
}
local RANK_BOUND = {
	mutator_increased_difficulty = true,
	mutator_highest_difficulty = true,
}

local function settings_table(path)
	local ok, result = pcall(require, path)

	return ok and type(result) == "table" and result or nil
end

local function localized(key)
	local localize = rawget(_G, "Localize")

	if type(key) ~= "string" or not localize then
		return tostring(key)
	end

	local ok, text = pcall(localize, key)

	return ok and type(text) == "string" and text or key
end

local function region_service()
	return Managers.data_service and Managers.data_service.region_latency
end

mod.refresh_regions = function()
	if S.regions_pending then
		return
	end

	local service = region_service()

	if not service or not service.get_region_latencies then
		return
	end

	local ok, promise = pcall(service.get_region_latencies, service)

	if not ok or not promise then
		return
	end

	S.regions_pending = true

	promise:next(function(list)
		S.regions_pending = false

		if type(list) ~= "table" then
			return
		end

		local regions = {}

		for i = 1, #list do
			local entry = list[i]
			local reefs = type(entry) == "table" and entry.reefs
			local latency = type(entry) == "table" and tonumber(entry.latency)

			if type(reefs) == "table" then
				for j = 1, #reefs do
					local name = reefs[j]
					local region = regions[name]

					if not region then
						region = {}
						regions[name] = region
					end

					if latency and latency >= 0 then
						if not region.min or latency < region.min then
							region.min = latency
						end

						if not region.max or region.max < latency then
							region.max = latency
						end
					end
				end
			end
		end

		S.regions = regions
	end):catch(function()
		S.regions_pending = false
	end)
end

mod.ensure_region = function()
	local region = mod.region()

	if region and region ~= "" then
		return
	end

	local service = region_service()

	if service and service.fetch_regions_latency then
		pcall(service.fetch_regions_latency, service)
	end
end

local function known_region_ids()
	local ids = {}
	local seen = {}
	local regions = S.regions

	if regions then
		for id in pairs(regions) do
			if type(id) == "string" and not seen[id] then
				seen[id] = true
				ids[#ids + 1] = id
			end
		end
	end

	local names = settings_table(REGION_NAMES_PATH)

	if names then
		for id in pairs(names) do
			if type(id) == "string" and not seen[id] then
				seen[id] = true
				ids[#ids + 1] = id
			end
		end
	end

	table.sort(ids)

	return ids
end

mod.known_region_ids = known_region_ids

mod.region_rows = function()
	local names = settings_table(REGION_NAMES_PATH)
	local regions = S.regions
	local ids = known_region_ids()
	local rows = {}

	for i = 1, #ids do
		local id = ids[i]
		local key = names and rawget(names, id)
		local name = key and localized(key) or id
		local data = regions and regions[id]
		local low = data and data.min
		local high = data and data.max
		local text = name

		if low and high then
			if high - low < 5 then
				text = string.format("%s %dms", name, low)
			else
				text = string.format("%s %d-%dms", name, low, high)
			end
		end

		rows[i] = {
			id = id,
			name = name,
			text = text,
			latency = low,
		}
	end

	table.sort(rows, function(a, b)
		local la = a.latency or math.huge
		local lb = b.latency or math.huge

		if la ~= lb then
			return la < lb
		end

		return a.id < b.id
	end)

	return rows
end

local function stored_regions()
	local list = mod.setting("hq_regions")

	if type(list) ~= "table" or type(list[1]) ~= "string" then
		return nil
	end

	return list
end

mod.queue_regions = function()
	local regions = {}
	local stored = stored_regions()

	if stored then
		for i = 1, #stored do
			if type(stored[i]) == "string" and stored[i] ~= "" then
				regions[#regions + 1] = stored[i]
			end
		end
	end

	if #regions == 0 then
		local region = mod.region()

		if region and region ~= "" then
			regions[1] = region
		end
	end

	return regions
end

mod.region_selected = function(id)
	local stored = stored_regions()

	if stored then
		for i = 1, #stored do
			if stored[i] == id then
				return true
			end
		end

		return false
	end

	return mod.region() == id
end

mod.set_region_selected = function(id, selected)
	if type(id) ~= "string" or id == "" then
		return
	end

	local current = mod.queue_regions()
	local regions = {}

	for i = 1, #current do
		if current[i] ~= id then
			regions[#regions + 1] = current[i]
		end
	end

	if selected then
		regions[#regions + 1] = id
	end

	table.sort(regions)
	mod:set("hq_regions", regions)
end

local function describe_modifier(circumstance)
	if type(circumstance) ~= "string" or RANK_BOUND[circumstance] then
		return nil
	end

	local templates = settings_table(CIRCUMSTANCES_PATH)
	local template = templates and rawget(templates, circumstance)

	if type(template) ~= "table" then
		return nil
	end

	local ui = rawget(template, "ui")
	local name = type(ui) == "table" and rawget(ui, "display_name") or nil
	local theme = rawget(template, "theme_tag")

	if type(name) ~= "string" then
		name = nil
	end

	if type(theme) == "string" and theme ~= "default" then
		return THEME_PREFIX .. theme, THEME_NAMES[theme] or name
	end

	return circumstance, name
end

mod.config_modifiers = function(config)
	local found = {}

	if type(config) ~= "table" then
		return found
	end

	for key, value in pairs(config) do
		if type(key) == "string" and key:find("^havoc_circ") then
			local id, name = describe_modifier(value)

			if id then
				found[id] = name or found[id] or false
			end
		end
	end

	local theme = config.havoc_theme

	if type(theme) == "string" and theme ~= "" and theme ~= "default" then
		local id = THEME_PREFIX .. theme

		if not found[id] then
			found[id] = THEME_NAMES[theme] or false
		end
	end

	return found
end

mod.note_modifiers = function(config)
	local found = mod.config_modifiers(config)

	for id, name in pairs(found) do
		if name then
			S.pool[id] = name
		end
	end

	return found
end

local function note_own_order()
	local order = S.order
	local blueprint = order and order.blueprint
	local flags = blueprint and blueprint.flags

	if type(flags) ~= "table" then
		return
	end

	local config = {}
	local count = 0

	for key, value in pairs(flags) do
		local flag = type(key) == "string" and key or value

		if type(flag) == "string" then
			if flag:find("^havoc%-circ%-") then
				count = count + 1
				config["havoc_circ_" .. count] = flag:sub(#"havoc-circ-" + 1)
			elseif flag:find("^havoc%-theme%-") then
				config.havoc_theme = flag:sub(#"havoc-theme-" + 1)
			end
		end
	end

	mod.note_modifiers(config)
end

mod.avoided_modifier = function()
	local id = mod.setting("hq_avoid_modifier")

	if type(id) ~= "string" or id == "" or id == C.MODIFIER_NONE then
		return nil
	end

	return id
end

mod.set_avoided_modifier = function(id)
	if type(id) ~= "string" or id == "" then
		id = C.MODIFIER_NONE
	end

	mod:set("hq_avoid_modifier", id)
end

mod.listing_avoided = function(listing)
	local avoided = mod.avoided_modifier()

	if not avoided or not listing then
		return false
	end

	local found = listing.modifiers or mod.config_modifiers(listing.config)

	return found[avoided] ~= nil
end

local function modifier_name_key(id)
	if S.pool[id] then
		return S.pool[id]
	end

	if id:sub(1, #THEME_PREFIX) == THEME_PREFIX then
		return THEME_NAMES[id:sub(#THEME_PREFIX + 1)]
	end

	local _, name = describe_modifier(id)

	return name
end

mod.modifier_options = function()
	note_own_order()

	local options = {}

	for id, name in pairs(S.pool) do
		options[#options + 1] = {
			id = id,
			value = id,
			display_name = name,
			sort_name = localized(name),
		}
	end

	local avoided = mod.avoided_modifier()

	if avoided and not S.pool[avoided] then
		local name = modifier_name_key(avoided)

		options[#options + 1] = {
			id = avoided,
			value = avoided,
			display_name = name or avoided,
			ignore_localization = not name,
			sort_name = name and localized(name) or avoided,
		}
	end

	table.sort(options, function(a, b)
		if a.sort_name ~= b.sort_name then
			return a.sort_name < b.sort_name
		end

		return a.id < b.id
	end)

	table.insert(options, 1, {
		id = C.MODIFIER_NONE,
		value = C.MODIFIER_NONE,
		display_name = C.MODIFIER_NONE_NAME,
	})

	return options
end

local function abort(id)
	local grpc = Managers.grpc

	if id and grpc and grpc.abort_operation then
		pcall(grpc.abort_operation, grpc, id)
	end
end

local function settle()
	return
end

mod.start_scan = function()
	if S.scan then
		return false
	end

	local now = mod.now()

	if S.scan_at and now - S.scan_at < C.SCAN_COOLDOWN then
		return false
	end

	local grpc = Managers.grpc

	if not grpc or not grpc.party_finder_list_advertisements_stream then
		return false
	end

	local ids = known_region_ids()
	local streams = {}
	local opened = 0

	for i = 1, #ids do
		local region = ids[i]

		if not S.streams[region] then
			local ok, promise, id = pcall(grpc.party_finder_list_advertisements_stream, grpc, region, { "havoc", "my_havoc_order" })

			if ok and promise and id then
				streams[region] = id
				opened = opened + 1

				promise:next(settle):catch(settle)
			end
		end
	end

	if opened == 0 then
		return false
	end

	S.scan = {
		streams = streams,
		ends_at = now + C.SCAN_TIMEOUT,
		next_poll = now,
	}
	S.scan_at = now

	mod.debug("modifier scan opened %d regions", opened)

	return true
end

mod.scan_update = function()
	local scan = S.scan

	if not scan then
		return
	end

	local now = mod.now()

	if now < scan.next_poll then
		return
	end

	scan.next_poll = now + C.SCAN_POLL

	local grpc = Managers.grpc
	local expired = now >= scan.ends_at
	local open = 0

	for region, id in pairs(scan.streams) do
		local answered = false

		if grpc and grpc.get_party_finder_list_advertisements_events then
			local ok, events = pcall(grpc.get_party_finder_list_advertisements_events, grpc, tostring(id))

			if ok and type(events) == "table" then
				for i = 1, #events do
					local event = events[i]

					if event and event.type == "advertisement_entries_update" then
						local entries = event.entries or {}

						for j = 1, #entries do
							mod.note_modifiers(entries[j] and entries[j].config)
						end

						answered = true
					end
				end
			end
		end

		if answered or expired then
			abort(id)

			scan.streams[region] = nil
		else
			open = open + 1
		end
	end

	if open == 0 then
		S.scan = nil

		mod.debug("modifier scan finished")
	end
end

mod.stop_scan = function()
	local scan = S.scan

	S.scan = nil

	if not scan then
		return
	end

	for _, id in pairs(scan.streams) do
		abort(id)
	end
end

mod.pool_count = function()
	local n = 0

	for _ in pairs(S.pool) do
		n = n + 1
	end

	return n
end
