---@class mod : DMFMod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library then
	return mod.hud_studio_block_library
end

local Schema = mod:core(mod.hud_studio_schema, "document/schema")
local Store = mod:core(mod.hud_studio_store, "document/store")
local Rebind = mod:core(mod.hud_studio_rebind, "document/rebind")
local Block = mod:core(mod.hud_studio_block, "blocks/block")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local Scaffold = mod:core(mod.hud_studio_mod_scaffold, "document/mod_scaffold")
local ModInfo = mod:core(mod.hud_studio_mod_info, "document/mod_info")
local History = mod:core(mod.hud_studio_history, "document/history")
local SimpleAssets = mod:core(mod.hud_studio_simple_assets, "blocks/simple_assets")
local SimpleAudio = mod:core(mod.hud_studio_simple_audio, "blocks/simple_audio")
local Variables = mod:core(mod.hud_studio_variables, "document/variables")

local prettify, strip_rich_text = mod.dl.str.machine_to_human_text, mod.dl.str.strip_rich_text

---@alias LibraryOrigin "mod"|"user"|"external"

---@alias LibrarySync "unexported"|"changed"|"synced"

---@class LibraryCatalogueEntry
---@field id string             "mod:<relpath>" | "user:<name>" | "user:<workspace>:<name>" | "ext:<owner>:<relpath>"
---@field origin LibraryOrigin
---@field workspace string?      user entries: the mod workspace it is saved in, nil for My workspace
---@field sync LibrarySync?      mod workspace entries: where the mod's copy stands against this one
---@field kind "block"|"folder"  a single block, or a folder saved whole
---@field block_count integer?   members, on folder entries only
---@field name string           the relpath for mod/external entries, the file stem for user ones
---@field relpath string?        mod workspace entries: the block's path inside the mod, once exported
---@field label string          short caption, the grid button face
---@field summary string?       one or two sentences, the details pane body
---@field tags string[]         authored keywords: shown in the details pane, and what the grid's tag filter offers
---@field saved_at string?      user entries only
---@field owner string?         mod and external entries: the registering mod's id
---@field owner_label string?   mod and external entries: that mod's display label
---@field author string?        mod and external entries: who the registering mod credits
---@field version integer?      mod and external entries: the author's content version for this entry
---@field path string?          mod and external entries: what io_dofile takes
---@field requires string[]?    mod and external entries: other mod ids the block's code reachesinto

---@class LibraryCategory
---@field kind "all"|"workspace"|"mod"
---@field key string          ALL_CATEGORY / MY_WORKSPACE_CATEGORY / "workspace:<id>" / the owning mod's id
---@field workspace string?   workspace categories only: the mod workspace's id, nil for My workspace
---@field label string        the button face; a mod's is its registered display label
---@field author string?      mod categories only: the author the registration credits

---@class LibraryDetails
---@field is_folder boolean
---@field block_count integer   1 for a single block, the member count for a folder
---@field node_count integer    summed across the members
---@field tiers { data: integer, animation: integer, frame: integer }  nodes per resolved update tier, summed
---@field sources string[]      every source id the block reads, sorted
---@field bind_options string[] player slots offered as rebind targets ({} when the author offers none)
---@field bind_from string?     the block's subject slot, the one a rebind re-points; nil when it reads no

---@class BlockLibrary
local BlockLibrary = {}

BlockLibrary.MY_WORKSPACE_CATEGORY = "Saved"
BlockLibrary.ALL_CATEGORY = "All"

local PLAYER_SLOTS = { "player_1", "player_2", "player_3", "player_4", "player_spectated" }
BlockLibrary.PLAYER_SLOTS = PLAYER_SLOTS

local NO_READ_FROM = {}

---@param blocks BlockData[]
---@return ReadFromSpec
local function read_from_of(blocks)
	for i = 1, #blocks do
		if type(blocks[i].read_from) == "table" then
			return blocks[i].read_from
		end
	end
	return NO_READ_FROM
end
BlockLibrary.read_from_of = read_from_of

local deep_copy = History.copy

---@param t table
---@return table
local function shallow_copy(t)
	local out = {}
	for k, v in pairs(t) do
		out[k] = v
	end
	return out
end
BlockLibrary.record_copy = shallow_copy

---@type LibraryCatalogueEntry[]?
local catalogue = nil

local reuse_external = false

---@type table<string, BlockData>
local loaded = {}

---@type table<string, string>
local failed = {}

---@type table<string, table>?
local owners = nil

---@type LibraryCategory[]?
local categories = nil

---@type table<string, { path: string, mod_exists: boolean, file_exists: boolean }>
local export_targets = {}

---@param requires string[]?
---@return string[]?
local function requires_copy(requires)
	if type(requires) ~= "table" or #requires == 0 then
		return nil
	end
	return History.copy(requires)
end

local TAG_DROPPED = "[^A-Za-z_%-%s]"

---@param text string?
---@return string
function BlockLibrary.clean_tag(text)
	return (strip_rich_text(tostring(text or "")):gsub(TAG_DROPPED, ""))
end

---@param tag string?
---@return string
function BlockLibrary.tag_label(tag)
	local label = prettify(BlockLibrary.clean_tag(tag))
	return label:match("%S") and label or ""
end

local function sanitize_prettify_tags(tags)
	local out = {}
	for i = 1, tags and #tags or 0 do
		if type(tags[i]) == "string" then
			local label = BlockLibrary.tag_label(tags[i])
			if label ~= "" then
				out[#out + 1] = label
			end
		end
	end
	return out
end

---@type ExternalBlockRegistration|false|nil
local shipped_memo = nil

---@return ExternalBlockRegistration?
local function shipped_registration()
	if shipped_memo == nil then
		local ok, manifest = pcall(mod.io_dofile, mod, Store.manifest_file(mod:get_name()))
		shipped_memo = ok and type(manifest) == "table" and mod.normalise_block_manifest(mod:get_name(), manifest) or false
	end
	return shipped_memo or nil
end

---@return LibraryCatalogueEntry[]
local function read_mod_entries()
	local registration = shipped_registration()
	if not registration then
		return {}
	end

	local out = {}
	for i = 1, #registration.entries do
		local entry = registration.entries[i]
		out[#out + 1] = {

			id = "mod:" .. entry.relpath,
			origin = "mod",

			owner = registration.owner,
			owner_label = registration.owner_label,
			author = registration.author,
			version = entry.version,

			kind = entry.kind or "block",
			name = entry.relpath,
			label = entry.label,
			summary = entry.summary,

			tags = sanitize_prettify_tags(entry.tags),
			requires = entry.requires,
			path = entry.path,
		}
	end
	return out
end

---@return LibraryCatalogueEntry[]
local function read_external_entries()
	local ok, registrations = pcall(mod.external_block_registrations, reuse_external)
	reuse_external = false
	if not ok or type(registrations) ~= "table" then
		mod.dl.log.error("block library: could not read external registrations: %s", tostring(registrations))
		return {}
	end

	local out = {}
	for i = 1, #registrations do
		local reg = registrations[i]

		local read_ok, reason = pcall(function()
			for e = 1, #reg.entries do
				local entry = reg.entries[e]

				out[#out + 1] = {

					id = "ext:" .. reg.owner .. ":" .. entry.relpath,
					origin = "external",

					kind = entry.kind == "folder" and "folder" or "block",
					name = entry.relpath,
					label = entry.label,
					summary = entry.summary,
					tags = sanitize_prettify_tags(entry.tags),
					owner = reg.owner,
					owner_label = reg.owner_label or reg.owner,
					author = reg.author,
					version = entry.version,
					requires = entry.requires,
					path = entry.path,
				}
			end
		end)
		if not read_ok then
			mod.dl.log.error("block library: skipped registration from '%s': %s", tostring(reg.owner), tostring(reason))
		end
	end
	return out
end

---@param block BlockData
---@return string
function BlockLibrary.member_id(block)
	return block.member_id or block.name
end

---@param entry LibraryCatalogueEntry
---@return BlockData? block
---@return string? reason
local function load_registered_block(entry)
	if type(entry.path) ~= "string" or not Schema.is_valid_relpath(entry.path) then
		return nil, "invalid registered path"
	end
	local ok, data = pcall(mod.io_dofile, mod, entry.path)
	if not ok then
		return nil, tostring(data)
	end
	if type(data) ~= "table" then
		return nil, "registered block did not return a table"
	end
	return Schema.load_record(data)
end

---@param name string
---@param workspace string?  a mod workspace's id, nil for My workspace
---@return string
function BlockLibrary.user_entry_id(name, workspace)
	return workspace and ("user:" .. workspace .. ":" .. name) or ("user:" .. name)
end

---@param data BlockData|Block|nil
---@return string? workspace
function BlockLibrary.workspace_of(data)
	return Store.workspace_id(data and data.export_mod)
end

---@param out LibraryCatalogueEntry[]
---@param workspace string?  a mod workspace's id, nil for My workspace
local function read_workspace_entries(out, workspace)
	local rows = Store.list_library(workspace)
	for i = 1, #rows do
		local entry = rows[i]
		out[#out + 1] = {
			id = BlockLibrary.user_entry_id(entry.name, workspace),
			origin = "user",
			workspace = workspace,
			sync = workspace
				and (not entry.relpath and "unexported" or entry.synced and "synced" or "changed")
				or nil,
			kind = entry.kind or "block",
			block_count = entry.block_count,
			name = entry.name,
			relpath = entry.relpath,
			label = entry.label or entry.name,

			summary = entry.summary,

			tags = sanitize_prettify_tags(entry.tags),

			requires = entry.requires,
			saved_at = entry.saved_at,
		}
	end
end

---@return LibraryCatalogueEntry[]
local function read_user_entries()
	local out = {}
	read_workspace_entries(out, nil)
	local workspaces = Store.list_workspaces()
	for i = 1, #workspaces do
		read_workspace_entries(out, workspaces[i].id)
	end
	return out
end

---@return LibraryCatalogueEntry[]
function BlockLibrary.catalogue()
	if catalogue then
		return catalogue
	end
	local out = read_user_entries()
	if mod:get("show_hud_studio_library") then
		local shipped = read_mod_entries()
		for i = 1, #shipped do
			out[#out + 1] = shipped[i]
		end
	end

	local external = read_external_entries()
	for i = 1, #external do
		out[#out + 1] = external[i]
	end
	catalogue = out
	return catalogue
end

---@param reuse boolean?
function BlockLibrary.refresh(reuse)
	reuse_external = reuse == true
	shipped_memo = nil

	ModInfo.drop_cache()
	export_targets = {}
	catalogue = nil
	loaded = {}
	failed = {}
	owners = nil
	categories = nil
end

---@param id string?
---@return { label: string, author: string?, installed: boolean }
function BlockLibrary.owner_info(id)
	id = tostring(id or "?")
	if not owners then
		owners = {}
		local entries = BlockLibrary.catalogue()
		for i = 1, #entries do
			local entry = entries[i]
			if entry.owner and not owners[entry.owner] then
				owners[entry.owner] = {
					label = entry.owner_label or entry.owner,
					author = entry.author,
					installed = true,
				}
			end
		end
	end
	local known = owners[id]
	if known then
		return known
	end

	local gone = { label = id, installed = false }
	owners[id] = gone
	return gone
end

---@param id string
---@return LibraryCatalogueEntry?
function BlockLibrary.get(id)
	local entries = BlockLibrary.catalogue()
	for i = 1, #entries do
		if entries[i].id == id then
			return entries[i]
		end
	end
	return nil
end

---@return LibraryCategory[]
function BlockLibrary.categories()
	if categories then
		return categories
	end
	local entries = BlockLibrary.catalogue()
	local out = { { kind = "all", key = BlockLibrary.ALL_CATEGORY, label = BlockLibrary.ALL_CATEGORY } }

	out[#out + 1] = {
		kind = "workspace",
		key = BlockLibrary.MY_WORKSPACE_CATEGORY,
		label = BlockLibrary.MY_WORKSPACE_CATEGORY,
	}
	local workspaces = Store.list_workspaces()
	for i = 1, #workspaces do
		local id = workspaces[i].id

		out[#out + 1] = { kind = "workspace", key = "workspace:" .. id, label = id, workspace = id }
	end

	local seen_owner = {}
	for i = 1, #entries do
		local entry = entries[i]
		if
			(entry.origin == "mod" or entry.origin == "external")
			and not seen_owner[entry.owner]
		then
			seen_owner[entry.owner] = true
			out[#out + 1] = {
				kind = "mod",
				key = entry.owner,
				label = prettify(strip_rich_text(entry.owner_label or entry.owner or "?")),
				author = entry.author,
			}
		end
	end
	categories = out
	return categories
end

---@param category LibraryCategory?
---@return LibraryCatalogueEntry[]
function BlockLibrary.entries_in(category)
	local entries = BlockLibrary.catalogue()
	local kind = category and category.kind or "all"
	if kind == "all" then
		return entries
	end

	local key = category.key
	local out = {}
	for i = 1, #entries do
		local entry = entries[i]
		if kind == "workspace" then
			if entry.origin == "user" and entry.workspace == category.workspace then
				out[#out + 1] = entry
			end
		elseif kind == "mod" then

			if entry.owner == key and entry.origin ~= "user" then
				out[#out + 1] = entry
			end
		end
	end
	return out
end

---@param entry LibraryCatalogueEntry
---@return integer index  into BlockLibrary.categories()
function BlockLibrary.category_index_of(entry)
	local cats = BlockLibrary.categories()
	for i = 1, #cats do
		local cat = cats[i]
		if
			(cat.kind == "workspace" and entry.origin == "user" and entry.workspace == cat.workspace)
			or (cat.kind == "mod" and entry.origin ~= "user" and entry.owner == cat.key)
		then
			return i
		end
	end
	return 1
end

---@param id string
---@return BlockData? data
---@return string? reason
function BlockLibrary.load(id)
	local cached = loaded[id]
	if cached then
		return cached
	end

	local why = failed[id]
	if why then
		return nil, why
	end
	local entry = BlockLibrary.get(id)
	if not entry then
		local reason = "no library entry " .. tostring(id)
		failed[id] = reason
		return nil, reason
	end

	local data, reason
	if entry.origin == "user" then
		data, reason = Store.load_library(entry.name, entry.workspace)
	else

		data, reason = load_registered_block(entry)
	end
	if not data then
		reason = tostring(reason)
		failed[id] = reason
		mod.dl.log.error("block library: could not load '%s': %s", entry.id, reason)
		return nil, reason
	end

	entry.kind = BlockLibrary.is_folder(data) and "folder" or "block"

	loaded[id] = data
	return data
end

---@param record table?
---@return boolean
function BlockLibrary.is_folder(record)
	return type(record) == "table" and record.kind == "folder" and type(record.blocks) == "table"
end

---@param record table
---@return BlockData[]
function BlockLibrary.blocks_of(record)
	return BlockLibrary.is_folder(record) and record.blocks or { record }
end

---@param record table   BlockData or a folder bundle
---@return LibraryDetails
function BlockLibrary.details(record)
	local blocks = BlockLibrary.blocks_of(record)

	local seen, sources, node_count, slot_reads = {}, {}, 0, {}
	local tiers = { data = 0, animation = 0, frame = 0 }
	for i = 1, #blocks do
		node_count = node_count + #(blocks[i].nodes or {})
		local counts = Block.count_tiers(blocks[i].nodes or {})
		for tier, n in pairs(counts) do
			tiers[tier] = tiers[tier] + n
		end

		local used = Rebind.sources_used(blocks[i], true)
		for u = 1, #used do
			if not seen[used[u]] then
				seen[used[u]] = true
				sources[#sources + 1] = used[u]
			end
		end
		Rebind.count_reads(blocks[i], PLAYER_SLOTS, slot_reads)
	end
	table.sort(sources)

	local spec = read_from_of(blocks)
	local subject = type(spec.subject) == "string" and spec.subject or nil
	if not subject then
		local most = 0
		for i = 1, #PLAYER_SLOTS do
			local reads = slot_reads[PLAYER_SLOTS[i]] or 0
			if reads > most then
				subject, most = PLAYER_SLOTS[i], reads
			end
		end
	end

	local offer = {}
	if spec.offer ~= false then
		offer = type(spec.offer) == "table" and spec.offer or PLAYER_SLOTS
	end

	return {
		is_folder = BlockLibrary.is_folder(record),
		block_count = #blocks,
		node_count = node_count,
		tiers = tiers,
		sources = sources,
		bind_options = offer,
		bind_from = #offer > 0 and subject or nil,
	}
end

---@param blocks BlockData[]
---@param pct number  the HUD-scale slider to measure at, or 1 for the authored footprint
---@return number? x0, number? y0, number? x1, number? y1   nil when there was nothing to measure
local function union_box(blocks, pct)
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	for i = 1, #blocks do

		local bx0, by0, bx1, by1 = Block.screen_box(blocks[i])
		x0 = math.min(x0, bx0 * pct)
		y0 = math.min(y0, by0 * pct)
		x1 = math.max(x1, bx1 * pct)
		y1 = math.max(y1, by1 * pct)
	end
	if x0 == math.huge then
		return nil
	end
	return x0, y0, x1, y1
end

---@param blocks BlockData[]
---@param aspect number? the aspect the blocks were authored on; nil assumes 16:9
---@return string anchor  the region they were composed against (Block.SCREEN_ANCHORS)
local function translate_for_screen(blocks, aspect)

	local anchor
	for i = 1, #blocks do
		if blocks[i].screen_anchor then
			anchor = blocks[i].screen_anchor
			break
		end
	end

	local player_pct = HudScale.pct()
	local author_pct = blocks[1] and blocks[1].design_hud_scale
	if type(author_pct) ~= "number" or author_pct ~= author_pct or author_pct <= 0 then
		author_pct = player_pct
	end

	if not anchor then

		local x0, y0, x1, y1 = union_box(blocks, author_pct)
		if not x0 then
			return "center"
		end
		anchor = Block.derive_screen_anchor(x0, y0, x1, y1, aspect)
	end

	local author_w, author_h = Block.design_screen(aspect)
	local player_w, player_h = HudScale.screen()
	local dx, dy = Block.screen_anchor_delta(anchor, author_w, author_h, player_w, player_h)

	local ratio = author_pct / player_pct
	dx, dy = dx / player_pct, dy / player_pct
	if ratio ~= 1 then
		local bx0, by0, bx1, by1 = union_box(blocks, 1)
		if bx0 then
			local edge_x = (anchor == "left" or anchor == "top_left" or anchor == "bottom_left") and bx0
				or ((anchor == "right" or anchor == "top_right" or anchor == "bottom_right") and bx1)
			local edge_y = (anchor == "top" or anchor == "top_left" or anchor == "top_right") and by0
				or ((anchor == "bottom" or anchor == "bottom_left" or anchor == "bottom_right") and by1)
			dx = dx + (edge_x or 0) * (ratio - 1)
			dy = dy + (edge_y or 0) * (ratio - 1)
		end
	end

	for i = 1, #blocks do
		local block = blocks[i]

		block.screen_anchor = nil
		block.design_aspect = nil
		block.design_hud_scale = nil
		block.design_resolution = nil
		if dx ~= 0 or dy ~= 0 then
			local offset = block.offset
			if not offset then
				offset = { 0, 0 }
				block.offset = offset
			end
			offset[1] = (offset[1] or 0) + dx
			offset[2] = (offset[2] or 0) + dy
		end
	end
	return anchor
end

---@param blocks BlockData[]
---@param anchor string?  the region the blocks were composed against; the axes it resolved are left alone
local function clamp_on_screen(blocks, anchor)

	local screen_w, screen_h = HudScale.screen()
	local pct = HudScale.pct()
	local half_w, half_h = screen_w * 0.5, screen_h * 0.5

	local skip_x = anchor == "left" or anchor == "right"
	local skip_y = anchor == "top" or anchor == "bottom"
	if anchor == "top_left" or anchor == "top_right" or anchor == "bottom_left" or anchor == "bottom_right" then
		skip_x, skip_y = true, true
	end
	if skip_x and skip_y then
		return
	end

	local x0, y0, x1, y1 = union_box(blocks, pct)
	if not x0 then
		return
	end

	local dx, dy = 0, 0
	if not skip_x then
		if x1 > half_w then
			dx = half_w - x1
		end
		if x0 + dx < -half_w then
			dx = -half_w - x0
		end
	end
	if not skip_y then
		if y1 > half_h then
			dy = half_h - y1
		end
		if y0 + dy < -half_h then
			dy = -half_h - y0
		end
	end
	if dx == 0 and dy == 0 then
		return
	end

	dx, dy = dx / pct, dy / pct
	for i = 1, #blocks do
		local offset = blocks[i].offset
		if offset then
			offset[1] = (offset[1] or 0) + dx
			offset[2] = (offset[2] or 0) + dy
		end
	end
end

---@param id string
---@param label string?     display label; insert_block slugifies it into a unique on-disk name
---@param bind_from string?
---@param bind_to string?
---@return BlockData[]? blocks   one block, or a folder's members in tree order
---@return string|integer? reason_or_skipped
---@return boolean? is_folder    true when the caller should file the blocks into a new folder
function BlockLibrary.prepare(id, label, bind_from, bind_to)
	local source, reason = BlockLibrary.load(id)
	if not source then
		return nil, reason
	end
	local entry = BlockLibrary.get(id)

	local is_folder = BlockLibrary.is_folder(source)
	local blocks = {}
	for i, block in ipairs(BlockLibrary.blocks_of(source)) do
		blocks[i] = deep_copy(block)

		blocks[i].folder = nil
		blocks[i].trashed_from = nil

		local origin = BlockLibrary.origin_of(entry)
		blocks[i].origin = origin
		if origin then

			blocks[i].export_mod = nil

			origin.member = is_folder and BlockLibrary.member_id(block) or nil

			if bind_from and bind_to and bind_from ~= bind_to then
				origin.bind_from, origin.bind_to = bind_from, bind_to
			end
		end
	end

	if label and label ~= "" and not is_folder then
		blocks[1].label = label
	end

	if not is_folder then
		blocks[1].save_name = entry and entry.name

		blocks[1].export_mod = entry and entry.workspace or nil

		blocks[1].library_label = blocks[1].library_label or (entry and entry.label)
	end

	local aspect = blocks[1] and blocks[1].design_aspect
	if not aspect and not BlockLibrary.origin_of(entry) then
		local author_w, author_h = HudScale.screen()
		aspect = author_w / author_h
	end
	local anchor = translate_for_screen(blocks, aspect)
	clamp_on_screen(blocks, anchor)

	local skipped = 0
	if bind_from and bind_to and bind_from ~= bind_to then

		local include_code = read_from_of(blocks).code
		if include_code == nil then
			include_code = true
		end
		for i = 1, #blocks do
			local _, n = Rebind.run(blocks[i], bind_from, bind_to, include_code)
			skipped = skipped + n
		end
	end
	return blocks, skipped, is_folder
end

---@param entry LibraryCatalogueEntry?
---@return BlockOrigin?
function BlockLibrary.origin_of(entry)
	if not entry or entry.origin == "user" or not entry.owner then
		return nil
	end
	return {
		mod = entry.owner,
		file = entry.name,
		version = entry.version or 1,

		requires = requires_copy(entry.requires),
	}
end

---@param origin BlockOrigin?
---@param entry LibraryCatalogueEntry?
---@return boolean
function BlockLibrary.origin_matches(origin, entry)
	if type(origin) ~= "table" or not entry then
		return false
	end
	return origin.mod == entry.owner and origin.file == entry.name
end

---@param origin BlockOrigin?
---@param entry LibraryCatalogueEntry?
---@return boolean
function BlockLibrary.has_update(origin, entry)
	if not BlockLibrary.origin_matches(origin, entry) then
		return false
	end
	return (entry.version or 1) > (origin.version or 1)
end

local KEEP_UPDATED_KEY = "library_keep_updated"

---@param owner string
---@return boolean
function BlockLibrary.keeps_updated(owner)
	local off = mod:get(KEEP_UPDATED_KEY)
	return not (type(off) == "table" and off[owner] == false)
end

---@param owner string
---@param on boolean
function BlockLibrary.set_keeps_updated(owner, on)
	local stored = mod:get(KEEP_UPDATED_KEY)

	local off = {}
	if type(stored) == "table" then
		for id, value in pairs(stored) do
			off[id] = value
		end
	end

	if on then
		off[owner] = nil
	else
		off[owner] = false
	end
	mod:set(KEEP_UPDATED_KEY, off, false)
end

---@param entry LibraryCatalogueEntry?
---@return string[] missing
function BlockLibrary.missing_requires(entry)
	if not entry then
		return {}
	end
	return mod.missing_required_mods(entry.requires)
end

---@param blocks BlockData[]
local function stamp_authoring(blocks)
	local screen_w, screen_h = HudScale.screen()
	local aspect = screen_w / screen_h
	local overridden = false
	for i = 1, #blocks do
		if blocks[i].screen_anchor then
			overridden = true
			break
		end
	end
	if not overridden then

		local x0, y0, x1, y1 = union_box(blocks, HudScale.pct())
		local anchor = x0 and Block.derive_screen_anchor(x0, y0, x1, y1, aspect) or "center"
		for i = 1, #blocks do

			blocks[i].screen_anchor = anchor ~= "center" and anchor or nil
		end
	end

	local pct = HudScale.pct()
	local res_w, res_h = HudScale.resolution()
	for i = 1, #blocks do
		local block = blocks[i]
		block.design_aspect = aspect
		block.design_hud_scale = pct
		block.design_resolution = { res_w, res_h }
	end
end

---@param data BlockData
---@param name string
---@return boolean ok
---@return string name_or_reason  the slugified name on success, the failure reason otherwise
---@return string? entry_id       the catalogue id of the entry written
function BlockLibrary.save(data, name)
	local slug = Schema.address(name or "")
	if slug == "" then
		return false, "no name"
	end

	local stamped = shallow_copy(data)
	stamp_authoring({ stamped })
	local workspace = BlockLibrary.workspace_of(data)
	local label = data and (data.library_label or data.label or data.name) or slug
	local ok, reason = Store.save_library(stamped, slug, label, workspace)
	if not ok then
		return false, tostring(reason)
	end
	BlockLibrary.refresh()
	return true, slug, BlockLibrary.user_entry_id(slug, workspace)
end

---@param name string
---@param mod_name string
---@return string path
---@return boolean mod_exists
---@return boolean file_exists
function BlockLibrary.export_target(name, mod_name)
	local slug = Schema.address(name or "")
	if slug == "" or not Schema.is_valid_name(mod_name) then
		return "", false, false
	end
	local key = mod_name .. "/" .. slug
	local target = export_targets[key]
	if not target then
		local path, _, mod_exists, file_exists = Store.export_target(slug, mod_name)

		target = { path = Store.display_path(path), mod_exists = mod_exists, file_exists = file_exists }
		export_targets[key] = target
	end
	return target.path, target.mod_exists, target.file_exists
end

---@alias RegistrationState "not_loaded"|"not_registered"|"by_hand"|"generated"

---@param id string
---@return DL_Mod?
local function loaded_mod(id)
	local exact = get_mod(id)
	if exact then
		return exact
	end
	local wanted = string.lower(id)
	local enabled = mod.dl.mods.enabled()
	for i = 1, #enabled do
		if string.lower(enabled[i]:get_name()) == wanted then
			return enabled[i]
		end
	end
	return nil
end

---@param workspace string  a mod workspace's id, which is the mod's
---@return RegistrationState state
---@return DL_Mod? owner  the mod, when it is loaded
function BlockLibrary.registration_state(workspace)
	local owner = loaded_mod(workspace)
	if not owner then
		return "not_loaded"
	end

	if owner == mod then
		return "generated", owner
	end
	local registration = rawget(owner, "hud_studio_blocks")
	if type(registration) ~= "table" then
		return "not_registered", owner
	end

	local manifest = registration.manifest
	local generated = type(manifest) == "table" and manifest.generated_by == Store.MANIFEST_GENERATOR
	return generated and "generated" or "by_hand", owner
end

---@param workspace string
---@return table<string, boolean>?
local function hand_list(workspace)
	local state, owner = BlockLibrary.registration_state(workspace)
	if state ~= "by_hand" then
		return nil
	end
	local paths = {}
	local entries = rawget(owner, "hud_studio_blocks").entries or {}
	for i = 1, #entries do
		paths[entries[i].relpath] = true
	end
	return paths
end

---@param workspace string
---@param relpath string
---@return boolean
function BlockLibrary.hand_listed(workspace, relpath)
	local paths = hand_list(workspace)
	return paths ~= nil and paths[relpath] == true
end

---@param state RegistrationState?
---@param relpath string?  the one file exported, nil for several
---@return string?
function BlockLibrary.registration_hint(state, relpath)
	if state == "by_hand" then
		return relpath and string.format('add "%s" to its register_blocks list', relpath)
			or "add the new files to its register_blocks list"
	elseif state == "not_registered" then
		return "it does not register its blocks yet: Block Library > Manage > Copy Registration Snippet"
	elseif state == "not_loaded" then
		return "that mod is not loaded"
	end
	return nil
end

---@param workspace string
---@param manifest table?  the list as just written, nil when nothing was
---@return RegistrationState state
local function reregister(workspace, manifest)
	local state, owner = BlockLibrary.registration_state(workspace)
	if state == "generated" and manifest and owner ~= mod then
		mod.register_blocks(owner, manifest)
	end
	BlockLibrary.refresh()
	return state
end

---@param block Block|BlockData
---@param mod_name string
function BlockLibrary.declare_asset_mods(block, mod_name)
	local image_mods = SimpleAssets.required_mods(block.nodes or {}, block.variables)

	local audio_mods = SimpleAudio.required_mods(block.events)
	for i = 1, #audio_mods do
		image_mods[#image_mods + 1] = audio_mods[i]
	end
	local declared = {}
	for i = 1, #(block.requires or {}) do
		declared[block.requires[i]] = true
	end
	for i = 1, #image_mods do
		local mod_id = image_mods[i]
		if not declared[mod_id] and mod_id ~= mod_name then
			block.requires = block.requires or {}
			block.requires[#block.requires + 1] = mod_id
		end
	end
end

---@param data BlockData|table
---@param mod_name string
---@return BlockData|table
local function shippable(data, mod_name)
	local shipped = deep_copy(data)
	local blocks = shipped.kind == "folder" and shipped.blocks or { shipped }
	for i = 1, #blocks do
		blocks[i].deleted_nodes = nil
		blocks[i].export_mod = nil
		blocks[i].locked = nil
		blocks[i].row_color, blocks[i].row_tag = nil, nil
		local nodes = blocks[i].nodes or {}
		for n = 1, #nodes do
			nodes[n].row_color, nodes[n].row_tag = nil, nil
		end
		Rebind.cleanup(blocks[i])
		BlockLibrary.declare_asset_mods(blocks[i], mod_name)
	end

	if shipped.kind == "folder" then
		shipped.requires = Schema.member_union(blocks, "requires")
	end
	return shipped
end

---@param data BlockData
---@param name string
---@param mod_name string
---@return boolean ok
---@return string relpath_or_reason  the path the block is registered under, or the failure reason
---@return RegistrationState? state
function BlockLibrary.export_to_mod(data, name, mod_name)
	local slug = Schema.address(name or "")
	if slug == "" then
		return false, "no name"
	end
	if not Schema.is_valid_name(mod_name) then
		return false, "no mod name"
	end
	local shipped = shippable(data, mod_name)
	stamp_authoring({ shipped })
	local ok, result, manifest = Store.export_to_mod(shipped, slug, mod_name)
	if not ok then
		return false, tostring(result)
	end
	return true, result, reregister(mod_name, manifest)
end

---@param name string
---@param workspace string
---@return boolean ok
---@return string relpath_or_reason
---@return RegistrationState? state
function BlockLibrary.export_entry(name, workspace)
	local data, reason = Store.load_library(name, workspace)
	if not data then
		return false, tostring(reason)
	end
	local ok, result, manifest = Store.export_to_mod(shippable(data, workspace), name, workspace)
	if not ok then
		return false, tostring(result)
	end
	return true, result, reregister(workspace, manifest)
end

---@param workspace string
---@return integer exported
---@return integer failed
---@return RegistrationState state
---@return string? first_failure  "<name>: <reason>" of the first entry that failed
---@return boolean functions_only  no entry needed exporting, but a function edit did and went
function BlockLibrary.export_all(workspace)
	local names = {}
	local rows = Store.list_library(workspace)
	for i = 1, #rows do
		local in_mod = rows[i].synced and select(4, Store.export_target(rows[i].name, workspace))
		if not in_mod then
			names[#names + 1] = rows[i].name
		end
	end

	local exported, failed, manifest, first_failure = 0, 0, nil, nil
	for i = 1, #names do
		local data, reason = Store.load_library(names[i], workspace)
		local ok, result, written
		if data then
			ok, result, written = Store.export_to_mod(shippable(data, workspace), names[i], workspace)
		else
			ok, result = false, reason
		end
		if ok then
			exported, manifest = exported + 1, written
		else
			failed = failed + 1
			first_failure = first_failure or (names[i] .. ": " .. tostring(result))
			mod.dl.log.error("block library: could not export '%s' to '%s': %s", names[i], workspace, tostring(result))
		end
	end

	local functions_only = false
	local index = not manifest and Store.workspace(workspace)
	if index and index.functions_dirty then
		local wrote, result = Store.write_manifest(workspace)
		if wrote then
			manifest, functions_only = result, true
		else
			failed = failed + 1
			first_failure = first_failure or ("functions: " .. tostring(result))
		end
	end
	return exported, failed, reregister(workspace, manifest), first_failure, functions_only
end

---@class WorkspaceCard
---@field id string
---@field author string?   the mod's info.json `author`; nil when it names nobody
---@field name string?     the mod's info.json `name`; nil when it has none
---@field state RegistrationState
---@field entries integer   blocks and groups it holds, each one line of the mod's registration
---@field pending integer   blocks saved since their last export, or never exported; +1 for a function edit not shipped
---@field unlisted integer  "by_hand" only: exported blocks the mod's own list does not name
---@field unadopted integer "by_hand" only: blocks the mod's own list names that the workspace lacks

---@param workspace string
---@return WorkspaceCard?
function BlockLibrary.workspace_card(workspace)
	local index = Store.workspace(workspace)
	if not index then
		return nil
	end

	local state = BlockLibrary.registration_state(workspace)
	local registered = hand_list(workspace) or {}

	local pending, unlisted = index.functions_dirty and 1 or 0, 0
	for i = 1, #index.entries do
		local entry = index.entries[i]
		if not entry.synced then
			pending = pending + 1
		end
		if state == "by_hand" and entry.relpath and not registered[entry.relpath] then
			unlisted = unlisted + 1
		end
	end

	local unadopted = 0
	for relpath in pairs(registered) do
		local held = false
		for i = 1, #index.entries do
			held = held or index.entries[i].relpath == relpath
		end
		if not held then
			unadopted = unadopted + 1
		end
	end
	return {
		id = index.id,
		author = ModInfo.read(index.id).author,
		name = ModInfo.read(index.id).name,
		state = state,
		entries = #index.entries,
		pending = pending,
		unlisted = unlisted,
		unadopted = unadopted,
	}
end

local tags_memo = { entries = nil, tags = nil }

---@param workspace string?  a mod workspace's id, nil for My workspace
---@return string[] tags
function BlockLibrary.workspace_tags(workspace)
	local entries = Store.list_library(workspace)
	if tags_memo.entries == entries then
		return tags_memo.tags
	end
	local seen, tags = {}, {}
	for i = 1, #entries do
		local entry_tags = entries[i].tags
		for t = 1, entry_tags and #entry_tags or 0 do
			local tag = entry_tags[t]
			if type(tag) == "string" and tag ~= "" and not seen[tag] then
				seen[tag] = true
				tags[#tags + 1] = tag
			end
		end
	end
	table.sort(tags)
	tags_memo.entries, tags_memo.tags = entries, tags
	return tags
end

---@alias NewWorkspaceKind "invalid"|"reserved"|"taken"|"too_long"|"create"|"adopt"

---@param id string?
---@return NewWorkspaceKind
function BlockLibrary.new_workspace_kind(id)
	if not Schema.is_valid_name(id) then
		return "invalid"
	end
	if Store.is_reserved(id) then
		return "reserved"
	end
	if Store.workspace_id(id) then
		return "taken"
	end
	if Scaffold.mod_exists(id) then
		return "adopt"
	end
	return #id > Schema.LIMITS.mod_id and "too_long" or "create"
end

---@param id string
---@return ExternalBlockRegistration?
function BlockLibrary.registration_of(id)
	local owner = loaded_mod(id)
	local registration = owner and rawget(owner, "hud_studio_blocks")
	if owner == mod then
		registration = shipped_registration()
	end
	return type(registration) == "table" and type(registration.entries) == "table" and registration or nil
end

BlockLibrary.EXPORT_DIR = Store.EXPORT_DIR

---@param owner string
local function recompile_function_callers(owner)
	mod:core(mod.hud_studio_session, "document/session").recompile_function_callers(owner)
end

---@param workspace string
---@return integer brought
---@return integer failed
function BlockLibrary.bring_in(workspace)
	local registration = BlockLibrary.registration_of(workspace)
	local entries = registration and registration.entries or {}
	local before = #Store.list_library(workspace)
	local failed = 0

	local adopted, why, added = Store.adopt_functions(workspace, registration and registration.functions)
	if not adopted then
		mod.dl.log.error("block library: could not bring the functions of '%s' in: %s", workspace, tostring(why))
	elseif added then

		recompile_function_callers(workspace)
	end
	for i = 1, #entries do
		local adopted, why = Store.adopt_block(workspace, entries[i].relpath, entries[i])
		if not adopted then
			failed = failed + 1
			mod.dl.log.error(
				"block library: could not bring '%s' into workspace '%s': %s",
				entries[i].relpath,
				workspace,
				tostring(why)
			)
		end
	end
	local brought = #Store.list_library(workspace) - before
	BlockLibrary.refresh()
	return brought, failed
end

---@param id string
---@return boolean ok
---@return string? reason
function BlockLibrary.adopt_workspace(id)
	if not Scaffold.mod_exists(id) then
		return false, "mod does not exist"
	end
	if not get_mod(id) then
		local owner = loaded_mod(id)
		id = owner and owner:get_name() or id
	end
	local ok, reason = Store.create_workspace(id)
	if not ok then
		return false, reason
	end
	BlockLibrary.bring_in(id)
	return true
end

---@param id string
---@param details NewWorkspaceDetails
---@return boolean ok
---@return string? reason
local function create_mod(id, details)
	if not Scaffold.load_order_readable() then
		return false, "mod_load_order.txt could not be read"
	end
	local ok, reason = Store.create_workspace(id)
	if not ok then
		return false, reason
	end
	ok, reason = Scaffold.create(id, Store.manifest_path(id), details.name, details.author)
	if not ok then
		Store.remove_workspace(id)
		BlockLibrary.refresh()
		return false, reason
	end
	local wrote, why = Store.write_manifest(id)
	if not wrote then
		mod.dl.log.error("block library: '%s' was created, but its registration list was not: %s", id, tostring(why))
	end
	ok, reason = Scaffold.add_to_load_order(id)
	if not ok then
		mod.dl.log.error("block library: '%s' was created; add it to mod_load_order.txt by hand: %s", id, tostring(reason))
	end
	BlockLibrary.refresh()
	return true
end

---@class NewWorkspaceDetails
---@field name string?        a new mod's readable name. An existing mod has its own, in its info.json
---@field author string?      a new mod's author, likewise

---@param id string
---@param details NewWorkspaceDetails?
---@return boolean ok
---@return NewWorkspaceKind|string kind_or_reason  what was done, or why nothing was
function BlockLibrary.new_workspace(id, details)
	details = details or {}
	local kind = BlockLibrary.new_workspace_kind(id)
	if kind ~= "create" and kind ~= "adopt" then
		return false, kind
	end
	local ok, reason
	if kind == "create" then
		ok, reason = create_mod(id, details)
	else
		ok, reason = BlockLibrary.adopt_workspace(id)
	end
	if not ok then
		return false, tostring(reason)
	end

	recompile_function_callers(Store.MY_WORKSPACE)
	return true, kind
end

---@param name string
---@param workspace string?
---@return boolean ok
---@return string? reason
---@return boolean? still_listed  the mod registers from a list the author wrote, which still names it
function BlockLibrary.delete(name, workspace)

	local still_listed = false
	if workspace then
		local rows = Store.list_library(workspace)
		for i = 1, #rows do
			if rows[i].name == name and rows[i].relpath then
				still_listed = BlockLibrary.hand_listed(workspace, rows[i].relpath)
			end
		end
	end
	local ok, reason, manifest = Store.delete_library(name, workspace)
	if not ok then
		return false, reason
	end
	if still_listed and not reason then
		reason = "the mod's own register_blocks list still names it"
	end
	if workspace then
		reregister(workspace, manifest)
	else
		BlockLibrary.refresh()
	end
	return true, reason, still_listed
end

---@param names string[]
---@param workspace string?
---@return boolean ok
---@return string? reason
function BlockLibrary.reorder(names, workspace)
	local ok, reason, manifest = Store.reorder_library(names, workspace)
	if not ok then
		return false, reason
	end
	if workspace then
		reregister(workspace, manifest)
	else
		BlockLibrary.refresh()
	end
	return true, reason
end

---@param id string
---@return boolean ok
---@return string? reason
function BlockLibrary.remove_workspace(id)
	local stored = Store.workspace_id(id)
	local ok, reason = Store.remove_workspace(id)
	if not ok then
		return false, reason
	end
	BlockLibrary.refresh()

	if stored then
		recompile_function_callers(stored)
	end
	return true
end

---@param workspace string
---@return string?
function BlockLibrary.registration_snippet(workspace)
	local path = Store.manifest_path(workspace)
	return path and Scaffold.registration_snippet(path) or nil
end

---@param workspace string
---@return boolean ok
---@return string? reason
function BlockLibrary.ensure_manifest(workspace)
	return Store.ensure_manifest(workspace)
end

---@param workspace string
---@return string
function BlockLibrary.nexus_description_snippet(workspace)
	local _, owner = BlockLibrary.registration_state(workspace)
	local registration = owner and rawget(owner, "hud_studio_blocks")
	local label = type(registration) == "table" and registration.owner_label or ModInfo.read(workspace).name or workspace
	return Scaffold.nexus_description_snippet(prettify(strip_rich_text(label)))
end

---@param blocks BlockData[]
---@param name string
---@param label string?
---@param settings FolderData?
---@return boolean ok
---@return string name_or_reason
---@return string? entry_id  the catalogue id of the entry written
function BlockLibrary.save_folder(blocks, name, label, settings)
	local slug = Schema.address(name or "")
	if slug == "" then
		return false, "no name"
	end
	settings = settings or {}
	local stamped = {}
	for i = 1, #blocks do
		stamped[i] = shallow_copy(blocks[i])

		stamped[i].export_mod = settings.export_mod
	end
	stamp_authoring(stamped)
	local workspace = BlockLibrary.workspace_of(settings)
	local ok, reason = Store.save_library_folder(
		stamped,
		slug,
		label or slug,
		settings.summary,
		settings.tags,
		workspace,
		settings.mod_version,

		Variables.bake(settings.variables, settings.variable_values, History.copy)
	)
	if not ok then
		return false, tostring(reason)
	end
	BlockLibrary.refresh()
	return true, slug, BlockLibrary.user_entry_id(slug, workspace)
end

local BLOCK_METADATA = { "library_label", "summary", "tags", "requires", "screen_anchor", "read_from" }

local MEMBER_METADATA = { "requires", "read_from" }

---@param a any
---@param b any
---@return boolean
local function same_value(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for k, v in pairs(a) do
		if not same_value(v, b[k]) then
			return false
		end
	end
	for k in pairs(b) do
		if a[k] == nil then
			return false
		end
	end
	return true
end

---@param before table
---@param after table
---@param target table  the live Block, or a FolderData
---@param keys string[]
---@return boolean changed
local function copy_changed(before, after, target, keys)
	local changed = false
	for k = 1, #keys do
		local key = keys[k]
		if not same_value(before[key], after[key]) then
			target[key] = type(after[key]) == "table" and History.copy(after[key]) or after[key]
			changed = true
		end
	end
	local was = {}
	for _, variable in ipairs(before.variables or {}) do
		was[variable.id] = variable.exposed
	end
	for _, variable in ipairs(after.variables or {}) do
		if was[variable.id] ~= variable.exposed then
			for _, own in ipairs(target.variables or {}) do
				if own.id == variable.id then
					own.exposed = variable.exposed
					changed = true
				end
			end
		end
	end
	return changed
end

---@param before BlockData|table
---@param after BlockData|table
---@param name string
---@param workspace string?
---@param datas BlockData[]
---@param blocks Block[]
---@param folders table<string, FolderData>
---@return integer[] changed  the indices of the blocks written to; the caller saves them
---@return FolderData? folder  the group's record, when it was written to
function BlockLibrary.write_back(before, after, name, workspace, datas, blocks, folders)
	local changed = {}
	local function ours(data)
		return data and not data.origin and BlockLibrary.workspace_of(data) == workspace
	end

	if not BlockLibrary.is_folder(after) then
		for i = 1, #datas do
			if ours(datas[i]) and datas[i].save_name == name and copy_changed(before, after, blocks[i], BLOCK_METADATA) then
				changed[#changed + 1] = i
			end
		end
		return changed, nil
	end

	for folder_name, record in pairs(folders) do
		if record.save_name == name and BlockLibrary.workspace_of(record) == workspace then
			local folder_changed = copy_changed(before, after, record, { "summary", "tags" })

			local was, now = {}, {}
			for _, member in ipairs(before.blocks or {}) do
				was[BlockLibrary.member_id(member)] = member
			end
			for _, member in ipairs(after.blocks or {}) do
				now[BlockLibrary.member_id(member)] = member
			end
			for i = 1, #datas do
				local data = datas[i]
				local id = ours(data) and data.folder == folder_name and data.member_id
				if id and was[id] and now[id] and copy_changed(was[id], now[id], blocks[i], MEMBER_METADATA) then
					changed[#changed + 1] = i
				end
			end
			return changed, folder_changed and record or nil
		end
	end
	return changed, nil
end

---@param data BlockData?
---@return string
function BlockLibrary.default_save_name(data)

	if data and data.save_name then
		return Schema.address(data.save_name)
	end
	local label = data and (data.library_label or data.label)
	if label then
		return Schema.slugify(label)
	end
	return Schema.address((data and data.name) or "")
end

BlockLibrary.import_dir = Store.import_dir
BlockLibrary.export_dir = Store.export_dir
BlockLibrary.pending_imports = Store.list_imports
BlockLibrary.discard_import = Store.discard_import

---@class ExportUnit
---@field block BlockData?     a single block
---@field folder string?       a group's name, with `blocks`
---@field blocks BlockData[]?  the group's members, in tree order
---@field variables VariableData[]?  the group's variables, user values baked in

---@param count integer
---@param noun string
---@return string
local function counted(count, noun)
	return string.format("%d %s%s", count, noun, count == 1 and "" or "s")
end

---@param units ExportUnit[]
---@param asset_paths string[]?
---@param pause (fun(done: integer, total: integer))?  see Store.write_export
---@param functions WorkspaceFunctionRecord[]?  bundled as they are (Store.write_export)
---@return boolean ok
---@return string file_name_or_reason
---@return integer? missing  how many of `asset_paths` named no file, and were left out
function BlockLibrary.export_file(units, asset_paths, pause, functions)
	local records, blocks, groups = {}, 0, 0
	for i = 1, #units do
		local unit = units[i]
		local stamped = {}
		for m, member in ipairs(unit.blocks or { unit.block }) do
			stamped[m] = shallow_copy(member)
		end
		stamp_authoring(stamped)
		if unit.folder then
			groups = groups + 1
			records[i] = shippable({ kind = "folder", label = unit.folder, blocks = stamped, variables = unit.variables })
		else
			blocks = blocks + 1
			records[i] = shippable(stamped[1])
		end
	end
	if #records == 0 then
		return false, "nothing to export"
	end

	local holds = {}
	if blocks > 0 then
		holds[#holds + 1] = counted(blocks, "block")
	end
	if groups > 0 then
		holds[#holds + 1] = counted(groups, "group")
	end
	local file_name = "HUD Studio Export - " .. table.concat(holds, ", ") .. "." .. Store.TRANSFER_EXTENSION
	local ok, result = Store.write_export(records, file_name, asset_paths, pause, functions)
	if not ok then
		return false, tostring(result)
	end
	return true, file_name, result
end

---@class ImportUnit
---@field blocks BlockData[]
---@field folder string?  the group to make for them; nil for a single block
---@field variables VariableData[]?  the group's variables

---@param file_name string  as BlockLibrary.pending_imports names it
---@return ImportUnit[]? units
---@return string|integer|nil reason_or_kept  on success: its files left alone, another of that name being there
---@return WorkspaceFunctionRecord[]? functions  the workspace functions the file's blocks call
function BlockLibrary.import_file(file_name)
	local records, assets, functions = Store.read_import(file_name)
	if not records then
		return nil, assets
	end
	local _, kept = Store.write_import_assets(assets)
	local units = {}
	for i = 1, #records do
		local record = records[i]
		local blocks = BlockLibrary.blocks_of(record)
		for b = 1, #blocks do
			local block = blocks[b]
			block.folder, block.trashed_from, block.locked = nil, nil, nil
			block.origin, block.export_mod, block.save_name = nil, nil, nil
		end
		clamp_on_screen(blocks, translate_for_screen(blocks, blocks[1] and blocks[1].design_aspect))
		local is_group = BlockLibrary.is_folder(record)
		units[i] = {
			blocks = blocks,
			folder = is_group and tostring(record.label or "") or nil,
			variables = is_group and record.variables or nil,
		}
	end
	return units, kept, functions
end

mod.hud_studio_block_library = BlockLibrary

return BlockLibrary
