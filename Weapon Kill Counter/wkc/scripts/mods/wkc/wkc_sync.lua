local mod = get_mod("wkc")

local PAGE_IDS = { "wkc.p1", "wkc.p2", "wkc.p3" }
local PAGE_CHARS = 164
local HEAD_CHARS = 20
local PAGE_INTERVAL = 3.5
local SERVE_IDLE = 10
local NO_ANSWER = 25
local RETRY_AFTER = 60
local DETECT_GRACE = 8
local PEERS_MAX = 16
local ROW_FIELDS = mod._CLASS_FIELDS
local ALL = mod._CLASS_ALL
local ALPHA = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
local BYTE_T, BYTE_D, BYTE_M = 116, 100, 109
local FETCH_BATCH = 8
local RESEND_AFTER = 10
local DETAIL_FIELDS = {
	"armored_hound_leap_kills", "backstab_kills", "blessing_instakills", "crit_kills", "damage",
	"dot_kills", "elite_kills", "full_charge_special_kills", "havoc_kills", "havoc_missions_played",
	"havoc_missions_won", "hound_leap_kills", "kills", "melee_kills", "missions_played", "missions_won",
	"parry_kills", "scab_bomber_pin_denied", "shots_fired", "shots_hit", "soulblaze_kills",
	"special_active_hits", "special_active_kills", "special_kills", "tox_bomber_pin_denied",
	"warpshock_slash_kills", "weakspot_kills",
}
local EMPTY = {}

mod._SYNC_PAGE_IDS = PAGE_IDS

local CHAR, VALUE = {}, {}
for i = 1, #ALPHA do
	CHAR[i - 1] = ALPHA:sub(i, i)
	VALUE[ALPHA:byte(i)] = i - 1
end

local api
local clock = 0
local visit, gen_visit = 0, -1
local gen
local my_prefix
local snapshot
local details_cache = {}
local slots, slot_strings = {}, {}
local registered = false
local serving = false
local last_request_t = 0
local next_serve_t = 0
local requests = {}
local sent_to = {}
local cursor = 0

local dict
local peers = {}
local focus, focus_player, focus_t
local target, target_reader
local request_string
local request_dirty = false
local read_rev = -1
local finished = {}
local in_mission_now = false

mod._sync_rev = 0

local function put(out, n)
	n = math.floor((n or 0) + 0.5)
	if n < 0 then n = 0 end
	while n >= 32 do
		local d = n % 32
		out[#out + 1] = CHAR[d + 32]
		n = (n - d) / 32
	end
	out[#out + 1] = CHAR[n]
end

local function take(s, pos)
	local n, mult = 0, 1
	local v = VALUE[s:byte(pos)]
	while v do
		pos = pos + 1
		if v < 32 then return n + v * mult, pos end
		n = n + (v - 32) * mult
		mult = mult * 32
		v = VALUE[s:byte(pos)]
	end
	return nil, pos
end

local function missing_bits(have, total)
	local out = {}
	local v, bit = 0, 1
	for i = 1, total do
		if not have[i] then v = v + bit end
		bit = bit * 2
		if bit == 64 or i == total then
			out[#out + 1] = CHAR[v]
			v, bit = 0, 1
		end
	end
	return table.concat(out)
end

local function is_missing(s, pos, i)
	if not s or pos > #s then return true end
	local v = VALUE[s:byte(pos + math.floor((i - 1) / 6))]
	if not v then return true end
	return math.floor(v / 2 ^ ((i - 1) % 6)) % 2 == 1
end

mod._sync_put = put
mod._sync_take = take
mod._sync_missing_bits = missing_bits
mod._sync_is_missing = is_missing

local function hash_add(h, s)
	for i = 1, #s do
		h = (h * 31 + s:byte(i)) % 32749
	end
	return (h * 31 + 7) % 32749
end

local function sorted_unique(list)
	table.sort(list)
	local out = {}
	for i = 1, #list do
		if list[i] ~= out[#out] then out[#out + 1] = list[i] end
	end
	return out
end

local function detail_lists()
	local fields, breeds = {}, {}
	for i = 1, #DETAIL_FIELDS do fields[#fields + 1] = DETAIL_FIELDS[i] end
	local groups = mod._BREED_GROUPS or EMPTY
	for g = 1, #groups do
		local rows = groups[g].rows or EMPTY
		for r = 1, #rows do
			local row = rows[r]
			if type(row.stat) == "string" then fields[#fields + 1] = row.stat end
			local sub = row.sub and row.sub.stat
			if type(sub) == "string" then
				fields[#fields + 1] = sub
			elseif type(sub) == "table" then
				for i = 1, #sub do fields[#fields + 1] = sub[i] end
			end
			local list = row.breeds or EMPTY
			for i = 1, #list do breeds[#breeds + 1] = list[i] end
		end
	end
	local havoc = {}
	local modifiers = mod._HAVOC_MODIFIERS or EMPTY
	for i = 1, #modifiers do havoc[#havoc + 1] = modifiers[i].key end
	local damage_types = {}
	local listed = mod._DETAIL_DAMAGE_TYPES or EMPTY
	for i = 1, #listed do damage_types[#damage_types + 1] = listed[i] end
	return sorted_unique(fields), sorted_unique(breeds), sorted_unique(damage_types), havoc
end

local function dictionary()
	if dict then return dict end
	local info = mod._class_template_info()
	if not info then return nil end
	local names = {}
	for t in pairs(info) do names[#names + 1] = t end
	table.sort(names)
	local h = 17
	local index = {}
	for i = 1, #names do
		index[names[i]] = i
		h = hash_add(h, names[i])
	end
	local classes = mod._class_list()
	local class_index = {}
	for i = 1, #classes do
		class_index[classes[i].name] = i
		h = hash_add(h, classes[i].name)
	end
	local keys = {}
	local fields, breeds, damage_types, havoc = detail_lists()
	local lists = { fields, breeds, damage_types, havoc }
	for kind = 1, #lists do
		local list = lists[kind]
		for i = 1, #list do
			keys[#keys + 1] = { kind = kind, name = list[i] }
			h = hash_add(h, list[i])
		end
	end
	dict = {
		names = names, index = index, info = info, classes = classes,
		class_index = class_index, keys = keys, hash = h,
	}
	return dict
end
mod._sync_dictionary = dictionary

local function local_player()
	local pm = Managers.player
	return pm and pm:local_player_safe(1)
end

local function account_of(player)
	if type(player) ~= "table" or rawget(player, "__deleted") then return nil end
	if type(player.account_id) ~= "function" then return nil end
	local id = player:account_id()
	if type(id) == "string" and id ~= "" then return id end
	return nil
end

local function my_class()
	local player = local_player()
	return player and player:archetype_name()
end

local function counter()
	return mod._stats and mod._stats.save_counter or 0
end

function mod._sync_gen()
	if not gen then
		gen = counter()
		gen_visit = visit
	end
	return gen
end

local function header(kind, g, cc, d)
	local out = { kind }
	put(out, g)
	put(out, cc)
	put(out, d.hash)
	return out
end

local function row_group(d, template, all_row, class_rows)
	local out = {}
	put(out, d.index[template])
	put(out, #class_rows)
	for f = 1, #ROW_FIELDS do
		put(out, all_row and all_row[ROW_FIELDS[f]] or 0)
	end
	for i = 1, #class_rows do
		local rec = class_rows[i]
		put(out, rec.ci)
		for f = 1, #ROW_FIELDS do
			put(out, rec.row[ROW_FIELDS[f]])
		end
	end
	return table.concat(out)
end

local function pack(chunks, head_count)
	local bodies, body, len = {}, {}, 0
	local head_pages = 0
	for i = 1, #chunks do
		local chunk = chunks[i]
		if len > 0 and len + #chunk > PAGE_CHARS - HEAD_CHARS then
			bodies[#bodies + 1] = table.concat(body)
			body, len = {}, 0
		end
		body[#body + 1] = chunk
		len = len + #chunk
		if i == head_count then head_pages = #bodies + 1 end
	end
	if len > 0 or #bodies == 0 then bodies[#bodies + 1] = table.concat(body) end
	return bodies, head_pages
end

local function owned_bits(d, owned)
	local bits, bit = 0, 1
	for ci = 1, #d.classes do
		if owned and owned[d.classes[ci].name] then bits = bits + bit end
		bit = bit * 2
	end
	return bits
end

local function owned_set(d, bits)
	if bits <= 0 then return nil end
	local set = {}
	for ci = 1, #d.classes do
		if bits % 2 == 1 then set[d.classes[ci].name] = true end
		bits = math.floor(bits / 2)
	end
	return set
end

local function encode_snapshot(d, rows, cc_name, g, owned)
	local cc = d.class_index[cc_name] or 0
	local owned_value = owned_bits(d, owned)
	local all_rows = rows[ALL] or {}
	local all_by_t = {}
	for i = 1, #all_rows do
		all_by_t[all_rows[i].template] = all_rows[i]
	end
	local class_recs = {}
	for ci = 1, #d.classes do
		local list = rows[d.classes[ci].name] or EMPTY
		for i = 1, #list do
			local r = list[i]
			local e = d.info[r.template]
			if not (e and e.n == 1) then
				local recs = class_recs[r.template]
				if not recs then
					recs = {}
					class_recs[r.template] = recs
				end
				recs[#recs + 1] = { ci = ci, row = r }
			end
		end
	end
	local order, seen = {}, {}
	local function add(t)
		if d.index[t] and not seen[t] then
			seen[t] = true
			order[#order + 1] = t
		end
	end
	local mine = rows[cc_name] or {}
	mod._class_sort_rows(mine, "kills", true)
	for i = 1, #mine do add(mine[i].template) end
	local head_count = #order
	mod._class_sort_rows(all_rows, "kills", true)
	for i = 1, #all_rows do add(all_rows[i].template) end
	for t in pairs(class_recs) do add(t) end
	local counts = {}
	for ci = 0, #d.classes do counts[ci] = 0 end
	local chunks = {}
	for i = 1, #order do
		local t = order[i]
		local all_row = all_by_t[t]
		local recs = class_recs[t] or EMPTY
		chunks[i + 1] = row_group(d, t, all_row, recs)
		if all_row and ((all_row.kills or 0) > 0 or (all_row.missions_played or 0) > 0) then
			counts[0] = counts[0] + 1
			local e = d.info[t]
			local ci = e and e.n == 1 and d.class_index[next(e.classes)]
			if ci then counts[ci] = counts[ci] + 1 end
		end
		for j = 1, #recs do
			local r = recs[j].row
			if (r.kills or 0) > 0 or (r.missions_played or 0) > 0 then
				counts[recs[j].ci] = counts[recs[j].ci] + 1
			end
		end
	end
	local head = { 0 }
	put(head, #d.classes + 1)
	for ci = 0, #d.classes do put(head, counts[ci]) end
	chunks[1] = table.concat(head)
	local bodies, head_pages = pack(chunks, head_count > 0 and head_count + 1 or 0)
	local n = #bodies
	local pages = {}
	for i = 1, n do
		local out = header("t", g, cc, d)
		put(out, i)
		put(out, n)
		put(out, head_pages)
		put(out, owned_value)
		out[#out + 1] = bodies[i]
		pages[i] = table.concat(out)
	end
	return { cc = cc, cc_name = cc_name, pages = pages, n = n }
end
mod._sync_encode_snapshot = encode_snapshot

local function build_snapshot()
	local d = dictionary()
	if not d then return nil end
	local state = mod._class_owner_state()
	if state == nil then
		mod._class_fetch_owners()
		return nil
	end
	if state == "loading" then return nil end
	local rows = mod._class_own_rows()
	local snap = encode_snapshot(d, rows, my_class(), gen, mod._class_owned())
	return snap
end

local function detail_value(w, key)
	local kind, name = key.kind, key.name
	if kind == 1 then return w[name] end
	local tbl
	if kind == 2 then
		tbl = w.breeds
	elseif kind == 3 then
		tbl = w.damage_type_kills
	else
		tbl = w.havoc
	end
	local v = type(tbl) == "table" and tbl[name] or nil
	if kind == 2 then return type(v) == "table" and v.kills or nil end
	return v
end

local function encode_detail(d, w, tidx, g, cc)
	local chunks = {}
	if type(w) == "table" then
		for k = 1, #d.keys do
			local v = detail_value(w, d.keys[k])
			if type(v) == "number" and v >= 0.5 then
				local out = {}
				put(out, k)
				put(out, v)
				chunks[#chunks + 1] = table.concat(out)
			end
		end
	end
	local bodies = pack(chunks, 0)
	local pages = {}
	for p = 1, #bodies do
		local out = header("d", g, cc, d)
		put(out, tidx)
		put(out, p)
		put(out, #bodies)
		out[#out + 1] = bodies[p]
		pages[p] = table.concat(out)
	end
	return pages
end
mod._sync_encode_detail = encode_detail

local function detail_pages(tidx)
	local cached = details_cache[tidx]
	if cached then return cached end
	local d = dictionary()
	local t = d and d.names[tidx]
	if not (t and snapshot) then return nil end
	local w = mod._stats and mod._stats.weapons and mod._stats.weapons[t]
	local pages = encode_detail(d, w, tidx, gen, snapshot.cc)
	details_cache[tidx] = pages
	return pages
end

local function set_slots(picks)
	local changed = false
	for k = 1, #PAGE_IDS do
		local s = picks[k]
		if s ~= slot_strings[k] then
			slot_strings[k] = s
			slots[k] = s and { s = s } or nil
			changed = true
		end
	end
	if changed and api then api.mark_dirty(PAGE_IDS[1]) end
end

local function ensure_registered()
	if registered then return true end
	for k = 1, #PAGE_IDS do
		local ok = api.register(PAGE_IDS[k], mod, function() return slots[k] end)
		if not ok then return false end
	end
	registered = true
	return true
end

local function parse_request(q, g, cc)
	local qgen, pos = take(q, 9)
	local qcc
	qcc, pos = take(q, pos)
	local mode = q:byte(pos)
	if not (qgen and qcc and mode) then return nil end
	local current = g ~= nil and qgen == g and qcc == cc
	if mode == BYTE_D then
		local tidx
		tidx, pos = take(q, pos + 1)
		if not tidx then return nil end
		return { detail = tidx, bits = current and q or nil, pos = pos }
	end
	if mode == BYTE_M then
		local list = {}
		local v
		v, pos = take(q, pos + 1)
		while v do
			list[#list + 1] = v
			v, pos = take(q, pos)
		end
		if #list == 0 then return nil end
		return { many = list, pos = pos }
	end
	return { bits = current and q or nil, pos = pos + 1 }
end
mod._sync_parse_request = parse_request

function mod._sync_requests_from(nearby)
	local list, from = {}, {}
	if not my_prefix then return list, from end
	for account, readable in pairs(nearby) do
		local data = api.get(readable, "wkc.kills")
		local q = type(data) == "table" and data.q or nil
		if type(q) == "string" and #q > 9 and q:sub(1, 8) == my_prefix then
			list[#list + 1] = q
			from[#list] = account
		end
	end
	return list, from
end

local function fresh(recent, key)
	local sent = recent and recent[key]
	return not (sent and clock - sent < RESEND_AFTER)
end

local function pick_batch(r, picks, picked, max, detail_of)
	local recent = r.recent
	if r.many then
		for j = 1, #r.many do
			local room = max - #picks
			if room <= 0 then return end
			local tidx = r.many[j]
			if fresh(recent, tidx) then
				local pages = detail_of(tidx) or EMPTY
				if #pages <= room then
					for p = 1, #pages do
						local s = pages[p]
						if not picked[s] then
							picked[s] = true
							picks[#picks + 1] = s
						end
					end
					if recent then recent[tidx] = clock end
				elseif #picks == 0 then
					for p = 1, room do
						picked[pages[p]] = true
						picks[#picks + 1] = pages[p]
					end
				end
			end
		end
	end
end

local function table_key(i)
	return 1000000 + i
end

local function pick_table_in_order(reqs, snap, picks, picked, max)
	local n = snap.n
	local progress = true
	while #picks < max and progress do
		progress = false
		for k = 1, #reqs do
			local r = reqs[k]
			if #picks >= max then break end
			if r.recent and not (r.detail or r.many) then
				for i = 1, n do
					local s = snap.pages[i]
					if not picked[s] and is_missing(r.bits, r.pos, i) and fresh(r.recent, table_key(i)) then
						picked[s] = true
						picks[#picks + 1] = s
						for j = 1, #reqs do
							local o = reqs[j]
							if o.recent and not (o.detail or o.many) and is_missing(o.bits, o.pos, i) then
								o.recent[table_key(i)] = clock
							end
						end
						progress = true
						break
					end
				end
			end
		end
	end
end

local function pick_pages(reqs, snap, detail_of, start)
	local picks, picked = {}, {}
	local max = #PAGE_IDS
	for i = 1, #reqs do
		local r = reqs[i]
		if r.detail then
			local pages = detail_of(r.detail) or EMPTY
			for p = 1, #pages do
				local s = pages[p]
				if #picks < max and not picked[s] and is_missing(r.bits, r.pos, p) then
					picked[s] = true
					picks[#picks + 1] = s
				end
			end
		end
	end
	pick_table_in_order(reqs, snap, picks, picked, max)
	local n = snap.n
	local last = start
	local step = 0
	while #picks < max and step < n do
		step = step + 1
		local i = (start + step - 1) % n + 1
		for k = 1, #reqs do
			local r = reqs[k]
			if not (r.recent or r.detail or r.many) and is_missing(r.bits, r.pos, i) then
				picks[#picks + 1] = snap.pages[i]
				last = i
				break
			end
		end
	end
	for i = 1, #reqs do
		if #picks >= max then break end
		pick_batch(reqs[i], picks, picked, max, detail_of)
	end
	return picks, last
end
mod._sync_pick_pages = pick_pages

local function serve()
	if not snapshot then
		snapshot = build_snapshot()
		details_cache = {}
		cursor = 0
		if not snapshot then return end
		for _, recent in pairs(sent_to) do
			for key in pairs(recent) do recent[key] = nil end
		end
		for i = 1, #requests do
			local old = requests[i]
			local r = parse_request(old.raw, gen, snapshot.cc)
			if r then
				r.raw, r.recent = old.raw, old.recent
				requests[i] = r
			end
		end
	end
	local picks
	picks, cursor = pick_pages(requests, snapshot, detail_pages, cursor)
	set_slots(picks)
end

local function owner_poll(nearby)
	mod._sync_gen()
	if not my_prefix then
		local id = account_of(local_player())
		my_prefix = id and id:sub(1, 8)
	end
	if visit ~= gen_visit and not in_mission_now then
		gen_visit = visit
		local c = counter()
		if c ~= gen then
			gen = c
			snapshot = nil
			details_cache = {}
		end
	end
	local raw, from = mod._sync_requests_from(nearby)
	local list, kept = {}, {}
	for i = 1, #raw do
		local r = parse_request(raw[i], snapshot and gen, snapshot and snapshot.cc)
		if r then
			local account = from[i]
			local recent = sent_to[account] or {}
			kept[account] = recent
			r.raw, r.recent = raw[i], recent
			list[#list + 1] = r
		end
	end
	requests = list
	sent_to = kept
	if #list > 0 then
		if not serving then
			if not ensure_registered() then return end
			serving = true
			next_serve_t = clock
			if snapshot and snapshot.cc_name ~= my_class() then
				snapshot = nil
			end
		end
		last_request_t = clock
	elseif serving and clock - last_request_t > SERVE_IDLE then
		serving = false
		set_slots(EMPTY)
	end
end

local function new_peer(account)
	local count, oldest, oldest_t = 0, nil, math.huge
	for id, p in pairs(peers) do
		count = count + 1
		if id ~= focus and id ~= target and p.seen_t < oldest_t then
			oldest, oldest_t = id, p.seen_t
		end
	end
	if count >= PEERS_MAX and oldest then peers[oldest] = nil end
	local peer = { pages = {}, have = 0, details = {}, seen_t = clock }
	peers[account] = peer
	return peer
end

local function advertised(reader)
	local data = api.get(reader, "wkc.kills")
	if type(data) ~= "table" then
		if data == false then return false end
		return nil
	end
	if type(data.r) ~= "number" then return false end
	return data.r
end

local function read_row(d, s, pos, tidx)
	local t = d.names[tidx]
	if not t then return nil, pos end
	local e = d.info[t]
	local r = {
		template = t,
		label = e and e.name or t,
		icon = e and e.icon,
		melee = e and e.melee or false,
		slot = e and e.slot,
	}
	for f = 1, #ROW_FIELDS do
		local v
		v, pos = take(s, pos)
		if not v then return nil, pos end
		r[ROW_FIELDS[f]] = v
	end
	return r, pos
end

local function add_row(by_class, class, r)
	if r.kills <= 0 and r.missions_played <= 0 then return end
	local list = by_class[class]
	if not list then
		list = {}
		by_class[class] = list
	end
	list[#list + 1] = r
end

local function build_rows(d, peer, upto)
	local by_class = { [ALL] = {} }
	local counts
	local threshold = math.huge
	local cls = d.classes[peer.cc or 0]
	local cc_name = cls and cls.name
	for i = 1, upto do
		local s = peer.pages[i]
		local pos = 1
		while pos <= #s do
			local tidx, k
			tidx, pos = take(s, pos)
			k, pos = take(s, pos)
			if not (tidx and k) then break end
			if tidx == 0 then
				counts = {}
				for j = 0, k - 1 do
					local v
					v, pos = take(s, pos)
					local c = j == 0 and ALL or (d.classes[j] and d.classes[j].name)
					if c and v then counts[c] = v end
				end
			else
				local all_row
				all_row, pos = read_row(d, s, pos, tidx)
				if not all_row then break end
				all_row.total_kills = all_row.kills
				add_row(by_class, ALL, all_row)
				local e = d.info[all_row.template]
				local head = e and e.n == 1 and cc_name ~= nil and e.classes[cc_name] == true
				if e and e.n == 1 then
					local copy = {}
					for key, v in pairs(all_row) do copy[key] = v end
					add_row(by_class, next(e.classes), copy)
				end
				for _ = 1, k do
					local ci, r
					ci, pos = take(s, pos)
					if not ci then break end
					r, pos = read_row(d, s, pos, tidx)
					if not r then break end
					r.total_kills = all_row.kills
					local c = d.classes[ci]
					if c then
						add_row(by_class, c.name, r)
						if c.name == cc_name then head = true end
					end
				end
				if not head then threshold = all_row.kills end
			end
		end
	end
	return by_class, counts, threshold
end
mod._sync_build_rows = build_rows

local function decode_detail(d, det)
	local b = { breeds = {}, damage_type_kills = {}, havoc = {} }
	for f = 1, #ROW_FIELDS do b[ROW_FIELDS[f]] = 0 end
	for p = 1, det.total do
		local s = det.have[p]
		local pos = 1
		while pos <= #s do
			local k, v
			k, pos = take(s, pos)
			v, pos = take(s, pos)
			if not (k and v) then break end
			local key = d.keys[k]
			if key then
				if key.kind == 1 then
					b[key.name] = v
				elseif key.kind == 2 then
					b.breeds[key.name] = { kills = v }
				elseif key.kind == 3 then
					b.damage_type_kills[key.name] = v
				else
					b.havoc[key.name] = v
				end
			end
		end
	end
	return b
end

local function has_pages(peer, upto)
	for i = 1, upto do
		if not peer.pages[i] then return false end
	end
	return true
end

local function take_page(peer, s)
	local d = dictionary()
	if not d then return end
	local kind = s:byte(1)
	local pgen, pos = take(s, 2)
	local pcc, phash
	pcc, pos = take(s, pos)
	phash, pos = take(s, pos)
	if not (pgen and pcc and phash) then return end
	if phash ~= d.hash then
		peer.mismatch = true
		return
	end
	if pgen ~= peer.gen or pcc ~= peer.cc then
		peer.gen, peer.cc = pgen, pcc
		peer.pages, peer.have, peer.total, peer.head = {}, 0, nil, nil
		peer.details = {}
		peer.complete, peer.decoded = false, 0
		peer.owned = nil
		peer.queue = nil
	end
	peer.got_t = clock
	if kind == BYTE_T then
		local idx, total, head, owned
		idx, pos = take(s, pos)
		total, pos = take(s, pos)
		head, pos = take(s, pos)
		owned, pos = take(s, pos)
		if not (idx and total and head and owned) or idx < 1 or idx > total then return end
		if not peer.owned then peer.owned = owned_set(d, owned) end
		if peer.pages[idx] then return end
		peer.pages[idx] = s:sub(pos)
		peer.have = peer.have + 1
		peer.total, peer.head = total, head
		peer.dirty = true
	elseif kind == BYTE_D then
		local tidx, part, parts
		tidx, pos = take(s, pos)
		part, pos = take(s, pos)
		parts, pos = take(s, pos)
		if not (tidx and part and parts) or part < 1 or part > parts then return end
		local det = peer.details[tidx]
		if not det then
			det = { have = {}, n = 0 }
			peer.details[tidx] = det
		end
		if det.bucket or det.have[part] then return end
		det.have[part] = s:sub(pos)
		det.n = det.n + 1
		det.total = parts
		if det.n >= parts then
			det.bucket = decode_detail(d, det)
			if peer.want == tidx then peer.want = nil end
			peer.dirty = true
		end
	end
end
mod._sync_take_page = take_page

local function fetch_queue(d, peer)
	local shown = peer.shown or EMPTY
	local all = shown[ALL] or EMPTY
	local rows = {}
	for i = 1, #all do rows[i] = all[i] end
	mod._class_sort_rows(rows, "kills", true)
	local queue = {}
	for i = 1, #rows do
		local tidx = d.index[rows[i].template]
		if tidx then queue[#queue + 1] = tidx end
	end
	return queue
end

local function next_detail(peer)
	local queue = peer.queue
	if not queue then return nil end
	local i = peer.queue_pos or 1
	while queue[i] do
		local det = peer.details[queue[i]]
		if not (det and det.bucket) then break end
		i = i + 1
	end
	peer.queue_pos = i
	return queue[i]
end

local function prefix_pages(peer)
	local k = 0
	while peer.pages[k + 1] do k = k + 1 end
	return k
end

local function progress_of(d, peer, rows, counts, threshold, upto)
	local cls = d.classes[peer.cc or 0]
	local head_done = upto >= (peer.head or 0)
	local exact = {}
	for name, list in pairs(rows) do
		if cls and name == cls.name then
			exact[name] = #list
		elseif head_done then
			local n = 0
			for i = 1, #list do
				if list[i].kills > threshold then n = n + 1 end
			end
			exact[name] = n
		else
			exact[name] = 0
		end
	end
	return { exact = exact, counts = counts or {} }
end

local function after_pages(peer)
	local d = dictionary()
	if peer.total and peer.have >= peer.total then
		if not peer.complete then
			peer.complete = true
			peer.shown, peer.ready = build_rows(d, peer, peer.total), true
			peer.queue = fetch_queue(d, peer)
			peer.queue_pos = 1
		end
	else
		local upto = prefix_pages(peer)
		if upto > (peer.decoded or 0) then
			peer.decoded = upto
			local rows, counts, threshold = build_rows(d, peer, upto)
			peer.shown = rows
			peer.ready = progress_of(d, peer, rows, counts, threshold, upto)
		end
	end
	mod._sync_rev = mod._sync_rev + 1
	request_dirty = true
end
mod._sync_after_pages = after_pages

local function current_gen(peer)
	return not (peer.adv and peer.adv ~= peer.gen and not in_mission_now)
end

local function batch(out, peer, queue, pos, done)
	local n = 0
	while queue[pos] and n < FETCH_BATCH do
		local v = queue[pos]
		if not done(peer, v) then
			put(out, v)
			n = n + 1
		end
		pos = pos + 1
	end
end

local function detail_started(peer, tidx)
	local det = peer.details[tidx]
	return det and (det.bucket or det.total) and true or false
end

local function build_request(account, peer)
	local out = { account:sub(1, 8) }
	put(out, peer.gen or 0)
	put(out, peer.cc or 0)
	local want = peer.want
	local det = want and peer.details[want]
	if det and det.bucket then want = nil end
	local background = not want and peer.complete and current_gen(peer)
	if background then
		local first = next_detail(peer)
		local fdet = first and peer.details[first]
		if fdet and fdet.total then
			want, det = first, fdet
		elseif first then
			out[#out + 1] = "m"
			batch(out, peer, peer.queue, peer.queue_pos, detail_started)
			return table.concat(out)
		end
	end
	if want then
		out[#out + 1] = "d"
		put(out, want)
		if det and det.total then out[#out + 1] = missing_bits(det.have, det.total) end
	else
		out[#out + 1] = "t"
		if peer.total then out[#out + 1] = missing_bits(peer.pages, peer.total) end
	end
	return table.concat(out)
end
mod._sync_build_request = build_request

local function blocked(peer)
	if peer.mismatch then return true end
	return peer.failed_t ~= nil and clock - peer.failed_t < RETRY_AFTER
end

local function needs_table(peer, adv)
	if blocked(peer) then return false end
	if peer.want then return true end
	if not peer.complete then return true end
	return adv ~= peer.gen and not in_mission_now
end

local function needs_fetch(peer, adv)
	if needs_table(peer, adv) then return true end
	if blocked(peer) or not peer.complete then return false end
	return next_detail(peer) ~= nil
end

local function update_request()
	request_dirty = false
	local q = nil
	if target then
		local peer = peers[target]
		if peer and needs_fetch(peer, peer.adv) then
			q = build_request(target, peer)
		else
			target, target_reader = nil, nil
		end
	end
	if q ~= request_string then
		request_string = q
		if mod._share_refresh then mod._share_refresh(in_mission_now) end
	end
end

function mod._sync_request()
	return request_string
end

local function choose_target(nearby)
	if focus and focus_player then
		local reader = mod._share_readable_for(focus_player)
		local adv = reader and advertised(reader)
		if adv then
			local peer = peers[focus] or new_peer(focus)
			peer.adv, peer.seen_t = adv, clock
			if needs_fetch(peer, adv) then return focus, reader end
		end
	end
	if target and target ~= focus then
		local reader = nearby[target]
		local peer = peers[target]
		if reader and peer and needs_table(peer, peer.adv) then return target, reader end
	end
	for account, reader in pairs(nearby) do
		local adv = advertised(reader)
		if adv then
			local peer = peers[account] or new_peer(account)
			peer.adv, peer.seen_t = adv, clock
			if needs_table(peer, adv) then return account, reader end
		end
	end
	if target and target ~= focus then
		local reader = nearby[target]
		local peer = peers[target]
		if reader and peer and needs_fetch(peer, peer.adv) then return target, reader end
	end
	for account, reader in pairs(nearby) do
		local peer = peers[account]
		if peer and peer.adv and needs_fetch(peer, peer.adv) then return account, reader end
	end
	return nil, nil
end

local function viewer_poll(nearby)
	if target then
		local peer = peers[target]
		if peer and clock - (peer.got_t or peer.asked_t or clock) > NO_ANSWER then
			peer.failed_t = clock
			peer.want = nil
			target, target_reader = nil, nil
			mod._sync_rev = mod._sync_rev + 1
		end
	end
	local account, reader = choose_target(nearby)
	if account ~= target then
		target, target_reader = account, reader
		read_rev = -1
		if account then
			local peer = peers[account]
			peer.asked_t, peer.got_t, peer.failed_t = clock, nil, nil
		end
	elseif reader then
		target_reader = reader
	end
	if focus and not (peers[focus] and peers[focus].shown) then
		mod._sync_rev = mod._sync_rev + 1
	end
	update_request()
end

function mod._sync_busy()
	return target, focus
end

local function check_finished(account, peer)
	if finished[account] or not peer.complete or next_detail(peer) then return end
	if mod._share_quiet and mod._share_quiet(account) then return end
	finished[account] = true
	local presence = Managers.presence
	local entry = presence and presence:get_presence(account)
	local name = entry and entry:character_name()
	if type(name) == "string" and name ~= "" then
		mod:echo(mod:localize("wkc_share_finished", name))
	end
end
mod._sync_check_finished = check_finished

function mod._sync_poll(manifold, nearby, mission)
	api = manifold
	in_mission_now = mission
	if not api then return end
	owner_poll(nearby)
	viewer_poll(nearby)
	for account, peer in pairs(peers) do
		check_finished(account, peer)
	end
end

local function read_target()
	local peer = peers[target]
	if not peer then return end
	for k = 1, #PAGE_IDS do
		local data = api.get(target_reader, PAGE_IDS[k])
		local s = type(data) == "table" and data.s or nil
		if type(s) == "string" then take_page(peer, s) end
	end
	if peer.dirty then
		peer.dirty = nil
		after_pages(peer)
		check_finished(target, peer)
	end
end

function mod._sync_update(dt)
	clock = clock + dt
	if not api then return end
	if serving and clock >= next_serve_t then
		next_serve_t = clock + PAGE_INTERVAL
		serve()
	end
	if target and target_reader and read_rev ~= mod._share_rev then
		read_rev = mod._share_rev
		read_target()
	end
	if request_dirty then update_request() end
end

function mod._sync_focus(player)
	local account = account_of(player)
	if account ~= focus then
		focus, focus_player, focus_t = account, player, clock
	elseif account then
		focus_player = player
	end
	local peer = account and peers[account]
	if peer and peer.failed_t then peer.failed_t = nil end
end

function mod._class_share_rows(player)
	if not api then return "unavailable" end
	local account = account_of(player)
	if not account then return "unavailable" end
	local peer = peers[account]
	if peer and peer.shown then return "ready", peer.shown, peer.ready, peer.owned end
	if peer and (peer.mismatch or peer.failed_t) then return "unavailable" end
	local reader = mod._share_readable_for(player)
	local adv = reader and advertised(reader)
	if adv == false then return "unavailable" end
	if not adv and account == focus and clock - focus_t > DETECT_GRACE then return "unavailable" end
	return "loading", nil, nil, peer and peer.owned
end

function mod._sync_details(player, template)
	local account = account_of(player)
	local peer = account and peers[account]
	local d = dictionary()
	local tidx = d and d.index[template]
	if not (peer and tidx) then return "unavailable" end
	local det = peer.details[tidx]
	if det and det.bucket then return "ready", det.bucket end
	if peer.failed_t or peer.mismatch then return "unavailable" end
	if peer.want ~= tidx then
		peer.want = tidx
		request_dirty = true
	end
	return "loading"
end

function mod._sync_state_changed()
	visit = visit + 1
end

function mod._sync_shutdown()
	if api and registered then
		for k = 1, #PAGE_IDS do api.unregister(PAGE_IDS[k]) end
	end
	registered, serving = false, false
	slots, slot_strings = {}, {}
	snapshot, details_cache, requests = nil, {}, {}
	peers, target, target_reader, request_string = {}, nil, nil, nil
	api = nil
end
