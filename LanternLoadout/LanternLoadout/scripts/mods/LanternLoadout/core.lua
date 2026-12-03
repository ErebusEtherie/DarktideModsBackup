-- Pure logic: no game services or mutations. Also run by the offline test suite.
local M = {}
function M.copy(v)
    if type(v) ~= "table" then return v end
    local r = {}; for k, x in pairs(v) do r[k] = M.copy(x) end; return r
end
function M.equal(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for k, v in pairs(a) do if not M.equal(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end
function M.count(t) local n = 0; for _ in pairs(t or {}) do n = n + 1 end; return n end
function M.clean(s)
    s = (s or ""):gsub("&#0?39;", "'"):gsub("&quot;", '"'):gsub("&amp;", "&"):gsub("&nbsp;", " ")
    return (s:gsub("<[^>]*>", ""):gsub("{[^}]*}", ""):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", ""))
end
-- Errors can arrive as tables: the game's promises wrap errors raised inside
-- them as {fatal = true, message = ...}, and backend errors carry fields.
function M.error_message(err, depth)
    if type(err) ~= "table" then return tostring(err) end
    depth = depth or 0
    local code, description = rawget(err, "code"), rawget(err, "description")
    if type(description) == "string" and description ~= "" then
        return (code and ("Code: " .. tostring(code) .. " ") or "") .. 'Description: "' .. description .. '"'
    end
    for _, key in ipairs({"message", "error", "reason", "msg", "body"}) do
        local value = rawget(err, key)
        if type(value) == "string" and value ~= "" then return value end
        if type(value) == "table" and depth < 3 then return M.error_message(value, depth + 1) end
    end
    local meta = getmetatable(err)
    if meta and meta.__tostring then return tostring(err) end
    local parts, keys = {}, {}
    for k in pairs(err) do keys[#keys + 1] = tostring(k) end
    table.sort(keys)
    for _, k in ipairs(keys) do
        local value = err[k]
        if type(value) ~= "table" and type(value) ~= "function" and #parts < 6 then parts[#parts + 1] = k .. "=" .. tostring(value) end
    end
    return #parts > 0 and table.concat(parts, ", ") or "unknown error"
end
-- Server errors arrive with a long Lua traceback; keep what the server said.
function M.error_text(text)
    text = tostring(text or "")
    local said, code = text:match('Description:%s*"(.-)"'), text:match("Code:%s*(%d+)")
    if said then return "The server refused the request: " .. said .. (code and (" (code " .. code .. ")") or "") end
    return (text:gsub("%s*[Ss]tack traceback:.*$", ""):gsub("%s*Traceback:.*$", ""))
end
function M.key(s) return M.clean(s):lower():gsub("[^%w]", "") end
function M.shape(s) return M.key(M.clean(s):gsub("[+%-]?%d+%.?%d*%%?", "")) end
local function weapon_words(s)
    local text = M.clean(s):lower():gsub("[^%w]", " "):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    return text:gsub("%f[%a]dueling%f[%A]", "duelling")
end
local function weapon_key(s) return (weapon_words(s):gsub(" ", "")) end
local function family_key(s)
    local text = weapon_words(s)
    -- Site category slugs can be plural; the native lore family is singular.
    text = text:gsub("%f[%a]knives$", "knife"):gsub("%f[%a]staves$", "staff")
    if text:sub(-1) == "s" and text:sub(-2) ~= "ss" then text = text:sub(1, -2) end
    return (text:gsub(" ", ""))
end
function M.weapon_name_matches(target, item)
    local keys = {[weapon_key(item.name)] = true}
    local p = item.name_parts
    if p and #p == 3 then
        -- Gameslantern and the client put family, pattern and mark in different
        -- orders. Compare complete component permutations, never substrings.
        for i = 1, 3 do for j = 1, 3 do for k = 1, 3 do
            if i ~= j and i ~= k and j ~= k then keys[weapon_key(p[i] .. " " .. p[j] .. " " .. p[k])] = true end
        end end end
    end
    local name, slug = weapon_key(target.name), weapon_key(target.slug)
    return (name ~= "" and keys[name] == true) or (slug ~= "" and keys[slug] == true)
end
function M.weapon_match_kind(target, item)
    if M.weapon_name_matches(target, item) then return "exact" end
    local family = item.family_name or (item.name_parts and item.name_parts[1])
    if not family or family == "n/a" or family == "" then return nil end
    -- Compare whole category identities, not overlapping weapon-name substrings.
    if target.family and family_key(target.family) == family_key(family) then return "family" end
    -- Some categories have different labels from the lore family. In that case
    -- require the entire family+pattern title to match after removing only Mk.
    local pattern = item.pattern_name or (item.name_parts and item.name_parts[2])
    if not pattern or pattern == "n/a" or pattern == "" then return nil end
    local keys = {[weapon_key(family .. " " .. pattern)] = true, [weapon_key(pattern .. " " .. family)] = true}
    for _, text in ipairs({target.name or "", target.slug or ""}) do
        local without_mark, removed = weapon_words(text):gsub("%f[%w]mk%s+[%w]+%f[%W]", "")
        if removed == 1 and keys[weapon_key(without_mark)] then return "family" end
    end
    return nil
end
local UUID = "%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x"
-- Finds a build link anywhere in pasted text (browser bar, Discord message,
-- "<link>", missing scheme, www., query string, fragment, trailing punctuation)
-- or a bare build UUID. The fetched URL is always rebuilt from the UUID and a
-- [a-z0-9-] slug, so nothing else from the pasted text reaches the helper.
function M.url(s)
    -- Not M.clean: that strips "<...>" as HTML, which is how Discord wraps links.
    local text = tostring(s or ""):lower()
    local id, rest = text:match("gameslantern%.com/builds/(" .. UUID .. ")([^%s]*)")
    if id then
        -- Other Gameslantern subdomains belong to other games.
        local before = text:sub(1, (text:find("gameslantern.com/builds/" .. id, 1, true) or 1) - 1)
        local host = before:match("([%w%.%-]*)$") or ""
        if not ({[""] = true, ["www."] = true, ["darktide."] = true, ["www.darktide."] = true})[host] then id = nil end
    else
        id = text:match("^%s*(" .. UUID .. ")%s*$")
        rest = ""
    end
    if not id then
        return nil, "That isn't a Gameslantern build link. Copy the address of a build page (darktide.gameslantern.com/builds/...)."
    end
    local slug = rest:match("^/([a-z0-9%-]+)")
    return "https://darktide.gameslantern.com/builds/" .. id .. (slug and "/" .. slug or ""), nil, id
end
function M.build_id(url) return type(url) == "string" and url:lower():match("/builds/(" .. UUID .. ")") or nil end
-- The path of a saved build page, typed or copied (Explorer's Ctrl+Shift+C adds quotes).
function M.saved_page_path(text)
    if type(text) ~= "string" or #text > 1024 then return nil end
    local path = text:gsub("^%s+", ""):gsub("%s+$", ""):gsub('^"(.*)"$', "%1")
    return path:match('^%a:[\\/][^\r\n"<>|?*]*%.[Hh][Tt][Mm][Ll]?$') and path or nil
end
-- Cloudflare's "Just a moment..." page: a browser check the mod can't (and won't) pass.
function M.is_bot_check(html)
    return type(html) == "string" and (html:find("challenges.cloudflare.com", 1, true) or html:find("<title>Just a moment...</title>", 1, true)) ~= nil
end
-- Darktide's fonts have no emoji glyphs; drop 4-byte UTF-8 sequences from titles.
function M.display_text(s)
    return (M.clean(s):gsub("[\240-\244][\128-\191][\128-\191][\128-\191]", ""):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", ""))
end
local function utf8_char(code)
    if code < 128 then return string.char(code) end
    if code < 2048 then return string.char(192 + math.floor(code / 64), 128 + code % 64) end
    return string.char(224 + math.floor(code / 4096), 128 + math.floor(code / 64) % 64, 128 + code % 64)
end
-- Reads one JSON string value without needing cjson (offline tests have none).
function M.json_string(block, key)
    local start = select(2, block:find('"' .. key .. '"%s*:%s*"'))
    if not start then return nil end
    local out, i = {}, start + 1
    while i <= #block do
        local ch = block:sub(i, i)
        if ch == '"' then return table.concat(out) end
        if ch == "\\" then
            local esc = block:sub(i + 1, i + 1)
            if esc == "u" then
                local code = tonumber(block:sub(i + 2, i + 5), 16)
                -- Surrogate pairs are emoji; skip them along with the escape.
                if code and (code < 0xD800 or code > 0xDFFF) then out[#out + 1] = utf8_char(code) end
                i = i + 6
            else
                out[#out + 1] = ({n = " ", t = " ", r = "", b = "", f = ""})[esc] or esc
                i = i + 2
            end
        else
            out[#out + 1] = ch; i = i + 1
        end
    end
    return nil
end
-- Selected nodes in one SVG tree. Old-patch pages link /abilities/<patch>/<slug>.
local function selected_talents(section)
    local out = {}
    for path, body in section:gmatch('<a[^>]+href="[^"]*/abilities/([^"]+)"[^>]*>(.-)</a>') do
        if body:find('class="ability%-active ability"') then
            local slug = path:match("([^/]+)/?$")
            local icon = body:match('/talents/[%a%-]+/[^/\"]+/([%w_]+)%.webp')
            local active = body:match('<image[^>]+class="ability%-active ability"[^>]*>') or ""
            local x, y = tonumber(active:match(' x="([%d%.]+)"')), tonumber(active:match(' y="([%d%.]+)"'))
            local width, height = tonumber(active:match(' width="([%d%.]+)"')), tonumber(active:match(' height="([%d%.]+)"'))
            out[#out + 1] = {slug = slug, id = icon, width = width,
                x = x and width and x + width / 2, y = y and height and y + height / 2}
        end
    end
    return out
end
M.class_names = {veteran = "Veteran", zealot = "Zealot", psyker = "Psyker", ogryn = "Ogryn",
    adamant = "Arbites", broker = "Hive Scum", cryptic = "Skitarii"}
-- Browse: Gameslantern's public build list API (the one its builds page uses).
-- Class ids are Gameslantern's, keyed by the game's archetype names.
M.browse_classes = {
    {key = "veteran", id = "914459f6-eb99-4e97-9106-0dd374107069"},
    {key = "zealot", id = "188bcdf8-6a48-4eb3-8fe3-d039b2865db0"},
    {key = "psyker", id = "2e785dba-f1bf-4b88-adf4-7e6b40592fca"},
    {key = "ogryn", id = "98f706b3-b156-4966-9174-fb9938458ce2"},
    {key = "adamant", id = "9efa67f3-972c-4f23-8792-234de6ef41ba"},
    {key = "broker", id = "a06367b5-5f6a-4385-bffa-b0d2e3db957d"},
    {key = "cryptic", id = "a1d5a0b6-f7ee-46ad-8098-c703e0e56111"},
}
M.browse_sorts = {"relevant", "likes", "views", "updated_at"}
function M.search_query(text)
    local q = tostring(text or ""):lower():gsub("[^%w ]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    q = q:sub(1, 40):gsub(" $", "")
    return q
end
-- Gameslantern's build list filters (from its builds page). Options tied to classes
-- list them; the others fit every class. Only these IDs ever reach a list URL.
M.browse_filters = {
    {key = "melee", param = "type_melee", label = "Melee"},
    {key = "ranged", param = "type_ranged", label = "Ranged"},
    {key = "keystone", param = "keystone", label = "Keystone"},
    {key = "ability", param = "ability", label = "Ability"},
    {key = "blitz", param = "blitz", label = "Blitz"},
    {key = "aura", param = "aura", label = "Aura"},
    {key = "role", param = "roles%5B%5D", label = "Role"},
    {key = "difficulty", param = "threat_level", label = "Difficulty"},
    {key = "content", param = "content%5B%5D", label = "Has"},
}
M.filter_options = {
    melee = {
        {id = "9f3192c7-0fa9-4021-8950-6b2f83c4e061", name = "Arbites Shock Maul", classes = {"adamant"}},
        {id = "a20fd30c-82d6-4957-a8c9-d34cacbaeb7b", name = "Arc Maul", classes = {"cryptic"}},
        {id = "9480e492-02cf-40e7-9e20-914a5ca8e2b0", name = "Assault Chainaxe", classes = {"zealot", "psyker", "veteran", "broker"}},
        {id = "86bb7cc2-f0c0-4804-ae96-526353b66367", name = "Assault Chainsword", classes = {"zealot", "psyker", "veteran", "adamant", "broker", "cryptic"}},
        {id = "8488a572-6472-462f-bb01-71d0e92d6090", name = "Battle Maul & Slab Shield", classes = {"ogryn"}},
        {id = "9da15560-c928-4b0e-be47-58d6ca5dce94", name = "Blaze Force Greatsword", classes = {"psyker"}},
        {id = "9849c97d-b4eb-47e5-bc8a-2f9c2a9df977", name = "Blaze Force Sword", classes = {"psyker"}},
        {id = "a0778b9d-91e7-47e2-ad79-68569cd8eb68", name = "Bone Saw", classes = {"broker"}},
        {id = "709d7f1e-c40f-4795-95ae-0c4f392bef0e", name = "Bully Club", classes = {"ogryn"}},
        {id = "f97a6b9d-7b5c-48e5-9bc7-108131c0837b", name = "Cleaver", classes = {"ogryn"}},
        {id = "8e816fec-8250-46cd-ac04-7437d87167a1", name = "Combat Axe", classes = {"zealot", "psyker", "veteran", "adamant", "broker"}},
        {id = "014f1e71-1bed-4480-a877-864488ed63e7", name = "Combat Blade", classes = {"zealot", "psyker", "veteran", "broker", "cryptic"}},
        {id = "a0778b9d-7ee9-4e32-b693-860da68ddb3b", name = "Crowbar", classes = {"broker"}},
        {id = "a2c69871-0926-488c-bf9b-55ff6417a706", name = "Cruncher", classes = {"ogryn"}},
        {id = "1495c8e8-106e-41b5-b543-22ad8804482a", name = "Crusher", classes = {"zealot", "adamant"}},
        {id = "9c5f2ed4-0e4f-4fe2-b8c9-c1362b61ba83", name = "Delver's Pickaxe", classes = {"ogryn"}},
        {id = "1767a960-aa8d-4582-9c41-f3f8ed4cb778", name = "\"Devil's Claw\" Sword", classes = {"zealot", "psyker", "veteran", "broker", "cryptic"}},
        {id = "0dc25d7a-e323-4151-b784-d968c041faa0", name = "Duelling Sword", classes = {"zealot", "psyker", "veteran"}},
        {id = "fe92f17a-8848-47a4-aa6f-ac152ef94878", name = "Heavy Eviscerator", classes = {"zealot"}},
        {id = "f5c5cceb-3038-4ffa-afba-1dcaa66228fd", name = "Heavy Sword", classes = {"zealot", "psyker", "veteran", "broker"}},
        {id = "9738cc34-e285-4045-b9d8-2fbc754fb0db", name = "Latrine Shovel", classes = {"ogryn"}},
        {id = "a20fd30b-e48a-4489-b1cf-b9e07a163f9d", name = "Mechanicus Power Sword", classes = {"cryptic"}},
        {id = "a20fd30c-7ced-44ec-8025-c24a947d7cf4", name = "Paired Transonic Blades", classes = {"cryptic"}},
        {id = "9ff205cd-bc90-49ff-8ed2-558a65c8e81c", name = "Power Falchion", classes = {"veteran", "cryptic"}},
        {id = "9ca98620-c923-4621-9fd1-b60c0a8f9cc1", name = "Power Maul", classes = {"ogryn"}},
        {id = "b068ae4f-e0b2-4890-a4c3-5a633734106a", name = "Power Sword", classes = {"veteran"}},
        {id = "9da15560-af42-473f-befd-25a576565fd9", name = "Relic Blade", classes = {"zealot"}},
        {id = "6b1c59e8-5a29-4abd-b67d-154278ab240a", name = "Sapper Shovel", classes = {"veteran"}},
        {id = "a0778b9d-9f12-4b8d-9b3c-c1304472a1de", name = "Shivs", classes = {"broker"}},
        {id = "9c5f2ed5-1cc6-42f2-882b-9ca33601fe23", name = "Shock Maul", classes = {"zealot", "psyker", "veteran", "adamant", "cryptic"}},
        {id = "9f3192c7-03d1-46e9-bd43-d1aada8e8113", name = "Shock Maul and Suppression Shield", classes = {"adamant"}},
        {id = "543c3c05-d26a-42e4-9454-2cfbb3f80501", name = "Tactical Axe", classes = {"zealot", "psyker", "veteran", "adamant", "broker"}},
        {id = "6776beb5-ae09-4776-95d8-0982c1099dcb", name = "Thunder Hammer", classes = {"zealot"}},
    },
    ranged = {
        {id = "a20fd30c-5029-42ce-bea7-1425ae1e5f7c", name = "Arc Rifle", classes = {"cryptic"}},
        {id = "9c5f2ed7-ed25-499e-a8a9-a20138efaf47", name = "Bolt Pistol", classes = {"zealot", "psyker", "veteran", "adamant", "broker"}},
        {id = "aec425b6-9c4e-44de-9e78-509aa56a2d45", name = "Braced Autogun", classes = {"zealot", "psyker", "veteran", "adamant", "broker", "cryptic"}},
        {id = "456287be-3ca6-4c0b-baf7-4afb836ae2b4", name = "Combat Shotgun", classes = {"zealot", "psyker", "veteran", "adamant", "broker"}},
        {id = "9c5f2ed6-f216-44ac-a7cd-966f41cef82d", name = "Double-Barrelled Shotgun", classes = {"zealot", "psyker", "veteran", "adamant", "broker"}},
        {id = "a0778b9d-0b90-4701-a285-193cfcaf2fc4", name = "Dual Autopistols", classes = {"broker"}},
        {id = "a0778b9c-e679-4a5c-a2a1-f0e8f6964ae7", name = "Dual Stub Pistols", classes = {"broker"}},
        {id = "39c43a1f-f951-4973-972b-fbffd5d29551", name = "Electrokinetic Force Staff", classes = {"psyker"}},
        {id = "9f3192c7-792f-460d-aa38-cd7723adc5b8", name = "Exterminator Shotgun", classes = {"adamant"}},
        {id = "a20fd30b-f0f6-4615-bcbd-8eb21233f046", name = "Galvanic Rifle", classes = {"cryptic"}},
        {id = "96df1aea-8c3f-4989-8fb0-78ddee71fe79", name = "Grenadier Gauntlet", classes = {"ogryn"}},
        {id = "f251a57c-2da2-4a16-9d44-98acaf4a1bab", name = "Heavy Laspistol", classes = {"zealot", "psyker", "veteran", "cryptic"}},
        {id = "9da15560-bef6-4411-933e-613a7bac8551", name = "Heavy Stubber", classes = {"ogryn"}},
        {id = "75897e12-4499-47ba-8f39-8794bb8bf313", name = "Helbore Lasgun", classes = {"veteran"}},
        {id = "a2c6986f-79ee-4095-98e0-9926012d8c35", name = "Huntsman's Shotgun", classes = {"zealot", "psyker", "veteran", "broker"}},
        {id = "a112d3ff-23ec-46da-88f3-b58009e6ccff", name = "Infantry Autogun", classes = {"zealot", "psyker", "veteran", "adamant", "broker", "cryptic"}},
        {id = "a72041a7-86c2-4240-b619-fa3a10238fa5", name = "Infantry Lasgun", classes = {"zealot", "psyker", "veteran"}},
        {id = "1fc17e1b-d68d-4e69-993b-5e9a018b77ab", name = "Inferno Force Staff", classes = {"psyker"}},
        {id = "37b512fa-7489-42d3-8ac3-c3aa88ebacea", name = "Kickback", classes = {"ogryn"}},
        {id = "a0778b9d-2506-4d26-9e36-bd870b8d3fb1", name = "Needle Pistol", classes = {"broker"}},
        {id = "a20fd30c-15ec-44cc-99e8-ff2dd7fe1bba", name = "Phosphor Blast Pistol", classes = {"cryptic"}},
        {id = "b296830b-0f5d-4677-ae24-4c066331cadd", name = "Plasma Gun", classes = {"veteran", "cryptic"}},
        {id = "261a8968-963f-4587-9453-b03c62ed8469", name = "Purgation Flamer", classes = {"zealot"}},
        {id = "d7b81113-a3df-4d1e-833e-b804844f3f02", name = "Quickdraw Stub Revolver", classes = {"zealot", "psyker", "veteran", "adamant", "broker", "cryptic"}},
        {id = "1f74911d-f6a1-4f35-9e91-bad4d13bd931", name = "Recon Lasgun", classes = {"zealot", "psyker", "veteran"}},
        {id = "7247752d-f2f1-4444-87eb-1d698c7d917e", name = "Ripper Gun", classes = {"ogryn"}},
        {id = "a2dce557-9bfa-4620-9d4f-4481528bef1e", name = "Rumbler", classes = {"ogryn"}},
        {id = "c436189f-7424-491c-b9c1-7ca532c38f8e", name = "Shredder Autopistol", classes = {"zealot", "psyker", "veteran", "adamant", "broker", "cryptic"}},
        {id = "733d8d42-e097-432f-b8f9-34ea02af31fc", name = "Spearhead Boltgun", classes = {"zealot", "veteran", "adamant"}},
        {id = "9f3192c7-0938-4f70-80b7-4852c4f85b8a", name = "Subductor Shotpistol and Riot Shield", classes = {"adamant"}},
        {id = "a2dce557-94bd-4d90-877a-ae5a34a16409", name = "Thugshot", classes = {"ogryn"}},
        {id = "844c122f-f780-4c78-a483-9b39da922142", name = "Twin-Linked Heavy Stubber", classes = {"ogryn"}},
        {id = "9190bc5c-0008-4220-b8de-ace9f721536e", name = "Vigilant Autogun", classes = {"zealot", "psyker", "veteran", "adamant", "broker", "cryptic"}},
        {id = "3654440b-d75a-4f8a-9c69-042a3d920aab", name = "Voidblast Force Staff", classes = {"psyker"}},
        {id = "d6675911-c4a6-44e8-a51b-f4b795e0bef5", name = "Voidstrike Force Staff", classes = {"psyker"}},
    },
    keystone = {
        {id = "a2c698db-5469-4258-9883-31046e22612b", name = "Adrenaline Frenzy", classes = {"broker"}},
        {id = "a2c698d5-f179-4882-a7f7-9764089eb1aa", name = "Blazing Piety", classes = {"zealot"}},
        {id = "a2c698d4-df54-40c8-9fd8-c4ebafcdc30b", name = "Burst Limiter Override", classes = {"ogryn"}},
        {id = "a2c698db-9e0c-47c8-a6ad-dc2b106eba74", name = "Chemical Dependency", classes = {"broker"}},
        {id = "a2c698d6-a0e5-49ce-81b0-6fbe3d5a69d8", name = "Disrupt Destiny", classes = {"psyker"}},
        {id = "a2c698d6-a24f-429e-bcec-f90a89924517", name = "Empowered Psionics", classes = {"psyker"}},
        {id = "a2c698d8-8ba1-4aef-97f4-e6102fe6ea29", name = "Execution Order", classes = {"adamant"}},
        {id = "a2c698d4-f2e6-4033-bb82-e320bad13132", name = "Feel No Pain", classes = {"ogryn"}},
        {id = "a2c698dd-633d-4eae-a8fc-2faea6f5f366", name = "Flensing Protocols", classes = {"cryptic"}},
        {id = "a2c698d7-db2a-42cd-b12a-fd92dc7fd577", name = "Focus Target!", classes = {"veteran"}},
        {id = "a2c698d8-8f46-4360-b5ff-d0c0d1032cf5", name = "Forceful", classes = {"adamant"}},
        {id = "a2c698da-15eb-4278-8a94-bdb8631ac1e8", name = "Go Get 'Em!", classes = {"adamant"}},
        {id = "a2c698d4-f81e-4de3-a528-53940e438d36", name = "Heavy Hitter", classes = {"ogryn"}},
        {id = "a2c698d5-e772-4d27-8eca-fc6fe10a2388", name = "Inexorable Judgement", classes = {"zealot"}},
        {id = "a2c698d8-e8f2-44d0-afb6-b5af0f58e904", name = "Lone Wolf", classes = {"adamant"}},
        {id = "a2c698d7-b65f-4f3d-9190-1fb816ace7d2", name = "Marksman's Focus", classes = {"veteran"}},
        {id = "a2c698d5-da36-4eb6-b184-b818b194a192", name = "Martyrdom", classes = {"zealot"}},
        {id = "a2c698dd-6ff0-4005-8b1a-1740c7ab616b", name = "Power Overload", classes = {"cryptic"}},
        {id = "a2c698dd-6b89-4c0d-8cad-8c956a008532", name = "Redline Capacitors", classes = {"cryptic"}},
        {id = "a2c698d8-8d67-4699-94ee-4e283b3da0ee", name = "Terminus Warrant", classes = {"adamant"}},
        {id = "a2c698da-1c97-46c8-8a7f-a9c9e319e404", name = "Unleashed Brutality", classes = {"adamant"}},
        {id = "a2c698d5-a753-41ed-a0ba-609ad5cc77c4", name = "Until Death", classes = {"zealot"}},
        {id = "a2c698db-56cc-42d9-a536-11919ebb3585", name = "Vulture's Mark", classes = {"broker"}},
        {id = "a2c698d6-9e31-4991-a945-1a4f89176224", name = "Warp Siphon", classes = {"psyker"}},
        {id = "a2c698d7-cd2a-420a-976d-edc8a1366537", name = "Weapons Specialist", classes = {"veteran"}},
    },
    ability = {
        {id = "a2c698df-24a1-4128-8538-f92a3c2670ae", name = "Advanced Combat Doctrines", classes = {"cryptic"}},
        {id = "a2c698d8-982d-40a2-b2ac-8a4c7c9395d3", name = "Break the Line", classes = {"adamant"}},
        {id = "a2c698d8-9c83-48d1-8358-69a4791a3cda", name = "Castigator's Stance", classes = {"adamant"}},
        {id = "a2c698dd-8a26-4f46-8aa1-f643550d0702", name = "Chordclaw Strike", classes = {"cryptic"}},
        {id = "a2c698d5-8e50-420b-8e1a-43381b6c0e3d", name = "Chorus of Spiritual Fortitude", classes = {"zealot"}},
        {id = "a2c698db-47d6-4ce9-b092-dcf3002b50e4", name = "Enhanced Desperado", classes = {"broker"}},
        {id = "a2c698d7-17cb-4a64-a0b0-1f534cd6f384", name = "Executioner's Stance", classes = {"veteran"}},
        {id = "a2c698d5-a12f-4e5e-88d0-09ee7f051915", name = "Fury of the Faithful", classes = {"zealot"}},
        {id = "a2c698d5-2118-4298-a2e5-1aa339c093ea", name = "Indomitable", classes = {"ogryn"}},
        {id = "a2c698d6-ee10-43c0-b761-83c79be30f9b", name = "Infiltrate", classes = {"veteran"}},
        {id = "a2c698d5-1dee-416c-89ef-0b5499f77a7e", name = "Loyal Protector", classes = {"ogryn"}},
        {id = "a2c698d8-9a9f-4be0-b80d-0fe98947a261", name = "Nuncio-Aquila", classes = {"adamant"}},
        {id = "a2c698d5-2d73-41ed-babb-e0cff257322e", name = "Point-Blank Barrage", classes = {"ogryn"}},
        {id = "a2c698db-602f-4abb-8ea8-ba6d1241dc1f", name = "Rampage!", classes = {"broker"}},
        {id = "a2c698d6-3d5e-4d65-93f8-d8c01c981f72", name = "Scrier's Gaze", classes = {"psyker"}},
        {id = "a2c698d5-ba36-41e3-9074-cb99d3ed5100", name = "Shroudfield", classes = {"zealot"}},
        {id = "a2c698db-5d0c-44e3-ab41-bfe4ce74d853", name = "Stimm Supply", classes = {"broker"}},
        {id = "a2c698d6-9494-45cc-bb18-f29b60af6b4b", name = "Telekine Shield", classes = {"psyker"}},
        {id = "a2c698d6-339f-41b8-9539-387bc39aa3cf", name = "Venting Shriek", classes = {"psyker"}},
        {id = "a2c698d7-3224-4504-80fd-644ca6032437", name = "Voice of Command", classes = {"veteran"}},
        {id = "a2c698df-1c7c-4d83-a52b-6a84e8de0938", name = "Voltaic Emitter", classes = {"cryptic"}},
    },
    blitz = {
        {id = "a2c698d8-9392-41b1-9db5-809785470911", name = "Arbites Grenade", classes = {"adamant"}},
        {id = "a2c698df-0956-419c-bd6b-2349c922f5f0", name = "Arc Grenades", classes = {"cryptic"}},
        {id = "a2c698df-1647-4e30-9941-ff159cd84022", name = "Artificer Servo-Skull", classes = {"cryptic"}},
        {id = "a2c698d6-1a74-4b0a-abff-879b5284b436", name = "Assail", classes = {"psyker"}},
        {id = "a2c698d5-4f0b-481f-a019-a1b2ce99fcf1", name = "Big Friendly Rock", classes = {"ogryn"}},
        {id = "a2c698db-2c27-4ef0-84aa-9bb03859d19e", name = "Blackout", classes = {"broker"}},
        {id = "a2c698d5-7442-47e2-a614-fcd4f9eb7e7c", name = "Blades of Faith", classes = {"zealot"}},
        {id = "a2c698d4-bb0e-43ec-a7fd-1bcf58366313", name = "Bombs Away!", classes = {"ogryn"}},
        {id = "a2c698db-2e29-4e80-8a81-92002bcb1075", name = "Boom Bringer", classes = {"broker"}},
        {id = "a2c698d6-17c9-440b-8a8d-5df15ac2a575", name = "Brain Rupture", classes = {"psyker"}},
        {id = "a2c698db-3010-456b-a37c-8c25fe1bd755", name = "Chem Grenade", classes = {"broker"}},
        {id = "a2c698d4-bd12-4a98-9ae0-2d4ae94a0b73", name = "Frag Bomb", classes = {"ogryn"}},
        {id = "a2c698d5-6756-458c-88f3-4fbbcee9f1b8", name = "Immolation Grenade", classes = {"zealot"}},
        {id = "a2c698dd-794f-44dc-974d-58f8b0988582", name = "Integrated Refraction Emitter", classes = {"cryptic"}},
        {id = "a2c698d7-2fb4-46ac-9eff-83c08864b847", name = "Krak Grenade", classes = {"veteran"}},
        {id = "a2c698d8-911f-4a8c-a80e-6ab2d887c2d0", name = "Remote Detonation", classes = {"adamant"}},
        {id = "a2c698d7-8476-47ec-b1ed-68d4e899dac6", name = "Shredder Frag Grenade", classes = {"veteran"}},
        {id = "a2c698d6-1dbd-4fcf-a4a8-24dbfd1b729d", name = "Smite", classes = {"psyker"}},
        {id = "a2c698d6-eaeb-416e-a78f-e101edbcbcb9", name = "Smoke Grenade", classes = {"veteran"}},
        {id = "a2c698d5-ff97-4626-beb2-272cdc053106", name = "Stunstorm Grenade", classes = {"zealot"}},
        {id = "a2c698d8-9e50-496d-9f9b-7d99e58bbc65", name = "Voltaic Shock Mine", classes = {"adamant"}},
    },
    aura = {
        {id = "a2c698dd-5fab-4a9d-9445-290392311ad3", name = "Ammunition Deposit", classes = {"cryptic"}},
        {id = "a2c698db-38cd-4569-935d-f9cfcdb8bc33", name = "Anarchist", classes = {"broker"}},
        {id = "a2c698d5-8bbb-45dc-bedd-06525f1559ea", name = "Beacon of Purity", classes = {"zealot"}},
        {id = "a2c698d5-88fc-4ff8-800c-bb14ea094876", name = "Benediction", classes = {"zealot"}},
        {id = "a2c698d4-a9a6-43fe-9660-772f3b83fefc", name = "Bonebreaker's Aura", classes = {"ogryn"}},
        {id = "a2c698d8-9526-46dd-87dd-f36969813556", name = "Breaking Dissent", classes = {"adamant"}},
        {id = "a2c698d6-fa33-45c4-9531-310a7aa4d3a3", name = "Close and Kill", classes = {"veteran"}},
        {id = "a2c698d4-b16a-4e1e-8151-32a46ee44370", name = "Coward Culling", classes = {"ogryn"}},
        {id = "a2c698d7-3bec-41b2-b484-3983ceee5d69", name = "Fire Team", classes = {"veteran"}},
        {id = "a2c698de-f9bc-4f68-94fc-0f58b97b41f8", name = "Foe-Render Creed", classes = {"cryptic"}},
        {id = "a2c698db-34e7-4f47-b294-81fb54affafb", name = "Gunslinger Improved", classes = {"broker"}},
        {id = "a2c698d6-2127-4c3b-ada5-edbcd3879089", name = "Kinetic Presence", classes = {"psyker"}},
        {id = "a2c698d8-87f6-4a2a-882d-a3931a19b185", name = "Part of the Squad", classes = {"adamant"}},
        {id = "a2c698d6-5f74-4891-b907-cb73bc8101f2", name = "Prescience", classes = {"psyker"}},
        {id = "a2c698dd-5a17-4bc7-a09f-8ff3d793aea1", name = "Resurgence", classes = {"cryptic"}},
        {id = "a2c698db-371b-44df-a82e-f7cc26aabaa6", name = "Ruffian", classes = {"broker"}},
        {id = "a2c698d8-8995-4446-819a-2a78d34e5e6e", name = "Ruthless Efficiency", classes = {"adamant"}},
        {id = "a2c698d6-2f35-4f84-8efc-2fb090c25ff3", name = "Seer's Presence", classes = {"psyker"}},
        {id = "a2c698d4-b398-4c3b-9a4f-50a773caee4c", name = "Stay Close!", classes = {"ogryn"}},
        {id = "a2c698d7-7857-46ba-97ea-fa0d159b8793", name = "Survivalist", classes = {"veteran"}},
        {id = "a2c698da-8a72-428f-bcee-5f2531209b50", name = "Zealous", classes = {"zealot"}},
    },
    role = {
        {id = "12", name = "Allrounder"},
        {id = "4", name = "Anti-Boss"},
        {id = "3", name = "Anti-Elite"},
        {id = "2", name = "Anti-Special"},
        {id = "5", name = "Crowd Control"},
        {id = "7", name = "Frontliner"},
        {id = "1", name = "Horde-Clear"},
        {id = "9", name = "Melee"},
        {id = "10", name = "Other"},
        {id = "8", name = "Ranged"},
        {id = "11", name = "Support"},
        {id = "6", name = "Tank"},
    },
    difficulty = {
        {id = "1", name = "Sedition and above", short = "Sedition+"},
        {id = "2", name = "Uprising and above", short = "Uprising+"},
        {id = "3", name = "Malice and above", short = "Malice+"},
        {id = "4", name = "Heresy and above", short = "Heresy+"},
        {id = "5", name = "Damnation"},
        {id = "6", name = "Auric"},
    },
    content = {
        {id = "guide", name = "Written Guide", short = "Guide"},
        {id = "youtube", name = "Youtube Video", short = "Video"},
        {id = "twitch", name = "Twitch Streamer", short = "Streamer"},
    },
}
M.weapon_types = {melee = M.filter_options.melee, ranged = M.filter_options.ranged}
function M.filter_option(key, id)
    for _, o in ipairs(M.filter_options[key] or {}) do if o.id == tostring(id) then return o end end
end
-- Options of one filter that fit a class (all of them for an unknown class).
function M.filter_options_for(key, class_key)
    local out = {}
    for _, o in ipairs(M.filter_options[key] or {}) do
        local fits = class_key == nil or o.classes == nil
        for _, c in ipairs(o.classes or {}) do if c == class_key then fits = true end end
        if fits then out[#out + 1] = o end
    end
    return out
end
function M.filter_fits(key, id, class_key)
    for _, o in ipairs(M.filter_options_for(key, class_key)) do if o.id == id then return true end end
    return false
end
M.weapon_type, M.weapon_types_for, M.weapon_fits = M.filter_option, M.filter_options_for, M.filter_fits
-- How many of a listed build's weapons you own, matched like the review does
-- (the same weapon, or the same family and pattern in another mark).
function M.owned_weapons(names, owned)
    local have, missing = 0, {}
    for _, name in ipairs(names or {}) do
        if name ~= "" then
            local found = false
            for _, item in ipairs(owned or {}) do if M.weapon_match_kind({name = name}, item) then found = true; break end end
            if found then have = have + 1 else missing[#missing + 1] = name end
        end
    end
    return have, missing
end
-- filters: {melee = id, keystone = id, role = id, ...}; (melee, ranged) also works.
function M.browse_url(class_key, sort, page, query, filters, ranged)
    if type(filters) ~= "table" then filters = {melee = filters, ranged = ranged} end
    local id
    for _, c in ipairs(M.browse_classes) do if c.key == class_key then id = c.id end end
    assert(id, "Unknown class for browsing.")
    local ok_sort = false
    for _, s in ipairs(M.browse_sorts) do if s == sort then ok_sort = true end end
    assert(ok_sort, "Unknown sort order.")
    page = math.floor(tonumber(page) or 1)
    assert(page >= 1 and page <= 999, "Invalid page.")
    local parts = {}
    for _, f in ipairs(M.browse_filters) do
        local value = filters[f.key]
        if value then
            assert(M.filter_option(f.key, value), "Unknown " .. f.label:lower() .. " filter.")
            parts[#parts + 1] = "&" .. f.param .. "=" .. tostring(value)
        end
    end
    local q = M.search_query(query)
    return "https://darktide.gameslantern.com/api/builds?page=" .. page .. "&sort=" .. sort .. "&class=" .. id .. (q ~= "" and ("&query=" .. q:gsub(" ", "+")) or "") ..
        table.concat(parts)
end
-- Only URLs built by browse_url may be fetched as lists.
function M.is_browse_url(url)
    if type(url) ~= "string" then return false end
    local page, sort, id, rest = url:match("^https://darktide%.gameslantern%.com/api/builds%?page=(%d+)&sort=([a-z_]+)&class=(" .. UUID .. ")(.*)$")
    if not page then return false end
    local q, after = rest:match("^&query=([a-z0-9+]+)(.*)$")
    if q then if #q > 40 then return false end; rest = after end
    for _, f in ipairs(M.browse_filters) do
        local value, tail = rest:match("^&" .. f.param:gsub("%%", "%%%%") .. "=([%w%-]+)(.*)$")
        if value then if not M.filter_option(f.key, value) then return false end; rest = tail end
    end
    if rest ~= "" then return false end
    local known = false
    for _, c in ipairs(M.browse_classes) do if c.id == id then known = true end end
    for _, s in ipairs(M.browse_sorts) do if s == sort and known then return true end end
    return false
end
-- Small JSON reader (the game's cjson isn't available to offline tests).
function M.json_decode(text)
    assert(type(text) == "string" and #text <= 1048576, "Invalid or oversized list.")
    local pos = 1
    local function fail(what) error("Unexpected list format (" .. what .. " at " .. pos .. ").", 0) end
    local function skip() pos = text:find("[^ \t\r\n]", pos) or #text + 1 end
    local value
    local function str()
        pos = pos + 1
        local out = {}
        while true do
            local c = text:sub(pos, pos)
            if c == "" then fail("string") end
            if c == '"' then pos = pos + 1; return table.concat(out) end
            if c == "\\" then
                local e = text:sub(pos + 1, pos + 1)
                local map = {['"'] = '"', ["\\"] = "\\", ["/"] = "/", b = "\b", f = "\f", n = "\n", r = "\r", t = "\t"}
                if map[e] then out[#out + 1] = map[e]; pos = pos + 2
                elseif e == "u" then
                    local code = tonumber(text:sub(pos + 2, pos + 5), 16) or fail("escape")
                    pos = pos + 6
                    if code >= 55296 and code <= 56319 and text:sub(pos, pos + 1) == "\\u" then
                        local low = tonumber(text:sub(pos + 2, pos + 5), 16) or 0
                        code, pos = 65536 + (code - 55296) * 1024 + (low - 56320), pos + 6
                    end
                    if code < 128 then out[#out + 1] = string.char(code)
                    elseif code < 2048 then out[#out + 1] = string.char(192 + math.floor(code / 64), 128 + code % 64)
                    elseif code < 65536 then out[#out + 1] = string.char(224 + math.floor(code / 4096), 128 + math.floor(code / 64) % 64, 128 + code % 64)
                    else out[#out + 1] = string.char(240 + math.floor(code / 262144), 128 + math.floor(code / 4096) % 64, 128 + math.floor(code / 64) % 64, 128 + code % 64) end
                else fail("escape") end
            else
                local stop = text:find('["\\]', pos) or #text + 1
                out[#out + 1] = text:sub(pos, stop - 1); pos = stop
            end
        end
    end
    value = function(depth)
        if depth > 32 then fail("depth") end
        skip()
        local c = text:sub(pos, pos)
        if c == "{" then
            local obj = {}; pos = pos + 1; skip()
            if text:sub(pos, pos) == "}" then pos = pos + 1; return obj end
            while true do
                skip(); if text:sub(pos, pos) ~= '"' then fail("key") end
                local k = str(); skip()
                if text:sub(pos, pos) ~= ":" then fail("colon") end
                pos = pos + 1; obj[k] = value(depth + 1); skip()
                local d = text:sub(pos, pos); pos = pos + 1
                if d == "}" then return obj elseif d ~= "," then fail("object") end
            end
        elseif c == "[" then
            local arr, n = {}, 0; pos = pos + 1; skip()
            if text:sub(pos, pos) == "]" then pos = pos + 1; return arr end
            while true do
                n = n + 1; arr[n] = value(depth + 1); skip()
                local d = text:sub(pos, pos); pos = pos + 1
                if d == "]" then return arr elseif d ~= "," then fail("array") end
            end
        elseif c == '"' then return str()
        elseif text:sub(pos, pos + 3) == "true" then pos = pos + 4; return true
        elseif text:sub(pos, pos + 4) == "false" then pos = pos + 5; return false
        elseif text:sub(pos, pos + 3) == "null" then pos = pos + 4; return nil
        else
            local num = text:match("^-?%d+%.?%d*[eE]?[-+]?%d*", pos)
            if not num or num == "" then fail("value") end
            pos = pos + #num; return tonumber(num)
        end
    end
    local result = value(0)
    return result
end
-- One page of the list: only checked, displayable fields are kept.
function M.parse_build_list(text)
    local ok, d = pcall(M.json_decode, text)
    if not ok then return nil, tostring(d) end
    if type(d) ~= "table" or type(d.data) ~= "table" then return nil, "Gameslantern sent an unexpected build list." end
    local list = {}
    for _, e in ipairs(d.data) do
        local url = type(e) == "table" and type(e.url) == "string" and M.url(e.url)
        if url then
            local function txt(v, n) return type(v) == "string" and M.display_text(v):sub(1, n) or "" end
            local patch = type(e.patch) == "table" and e.patch or {}
            list[#list + 1] = {url = url, id = M.build_id(url), name = txt(e.name, 80) ~= "" and txt(e.name, 80) or "Untitled build",
                author = txt(e.author, 40), likes = math.max(0, math.floor(tonumber(e.likes) or 0)), class = txt(e.class, 20),
                patch = txt(patch.name, 40), live = patch.state == "live", updated = txt(e.updated_at, 30),
                weapons = {txt(e.weapon_1, 60), txt(e.weapon_2, 60)}, guide = e.guide == true or e.youtube == true, skills = {}, roles = {}}
            local entry = list[#list]
            for _, skill in ipairs(type(e.skills) == "table" and e.skills or {}) do
                local kind = type(skill) == "table" and type(skill.icon) == "string" and skill.icon:match("/talents/[%w_%-]+/(%a+)/")
                if kind and ({ability = 1, tactical = 1, aura = 1, keystone = 1})[kind] then entry.skills[kind] = txt(skill.name, 40) end
            end
            for i, role in ipairs(type(e.roles) == "table" and e.roles or {}) do if i <= 4 then entry.roles[#entry.roles + 1] = txt(role, 20) end end
        end
    end
    return {entries = list, page = math.max(1, math.floor(tonumber(d.current_page) or 1)),
        total_pages = math.max(1, math.min(999, math.floor(tonumber(d.total_pages) or 1)))}
end

-- The author's description (the page's "darktide-description" block) as plain
-- text: paragraphs and list items on their own lines, tags removed, entities decoded.
local function decode_entities(s)
    s = s:gsub("&#x(%x+);", function(h) local n = tonumber(h, 16); return n and n < 1114112 and utf8_char(math.min(n, 65535)) or "" end)
    s = s:gsub("&#(%d+);", function(d) local n = tonumber(d); return n and n < 1114112 and utf8_char(math.min(n, 65535)) or "" end)
    return (s:gsub("&nbsp;", " "):gsub("&quot;", '"'):gsub("&apos;", "'"):gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&amp;", "&"))
end
function M.description(html)
    if type(html) ~= "string" then return nil end
    local start = html:find('class="darktide%-description', 1)
    if not start then return nil end
    local open_end = html:find(">", start, true)
    if not open_end then return nil end
    -- Walk to the matching </div> (the block may contain its own divs).
    local depth, pos, close = 1, open_end + 1, nil
    while depth > 0 do
        local a = html:find("<div[%s>]", pos)
        local b = html:find("</div>", pos, true)
        if not b then return nil end
        if a and a < b then depth, pos = depth + 1, a + 4
        else depth, pos, close = depth - 1, b + 6, b end
        if pos - open_end > 200000 then return nil end
    end
    local body = html:sub(open_end + 1, close - 1)
    body = body:gsub("<script.-</script>", ""):gsub("<style.-</style>", ""):gsub("<img[^>]*>", "")
    body = body:gsub("<br%s*/?>", "\n"):gsub("<li[^>]*>", "\n- "):gsub("</?p[^>]*>", "\n"):gsub("</?[ou]l[^>]*>", "\n"):gsub("</h%d>", "\n"):gsub("<h%d[^>]*>", "\n")
        :gsub("</li>", ""):gsub("</div>", "\n"):gsub("</tr>", "\n"):gsub("<[^>]*>", "")
    body = decode_entities(body)
    local lines, blank = {}, 0
    for line in (body .. "\n"):gmatch("([^\n]*)\n") do
        line = line:gsub("[\240-\244][\128-\191][\128-\191][\128-\191]", ""):gsub("[ \t\r]+", " "):gsub("^ ", ""):gsub(" $", "")
        if line == "" then
            blank = blank + 1
            if blank == 1 and #lines > 0 then lines[#lines + 1] = "" end
        else blank = 0; lines[#lines + 1] = line end
    end
    while lines[#lines] == "" do lines[#lines] = nil end
    local text = table.concat(lines, "\n")
    if text == "" then return nil end
    if #text > 20000 then text = text:sub(1, 20000):gsub("[\128-\191]*$", ""):gsub("[\192-\255]$", "") .. "\n..." end
    return text
end
function M.parse(html, source)
    if type(html) ~= "string" or #html > 4 * 1024 * 1024 then return nil, "Invalid or oversized response." end
    local b = {source = source, id = M.build_id(source), weapons = {}, talents = {}, stimm = {}, warnings = {}}
    b.name = M.display_text(html:match('<h1[^>]*>%s*<span[^>]*>(.-)</span>') or html:match('<h1[^>]*>(.-)</h1>') or "")
    for block in html:gmatch('<script[^>]+type="application/ld%+json"[^>]*>(.-)</script>') do
        local title = M.json_string(block, "headLine")
        if title and M.display_text(title) ~= "" then
            b.name = M.display_text(title)
            b.modified = M.json_string(block, "dateModified") or M.json_string(block, "datePublished")
            local author = block:match('"author"%s*:%s*(%b{})')
            b.author = author and M.json_string(author, "name") and M.display_text(M.json_string(author, "name")) or b.author
        end
    end
    if b.name == "" then b.name = "Untitled build" end
    local counts = {}
    for c in html:gmatch("/talents/([%a%-]+)/[^/\"]+/[%w_]+%.webp") do
        if c ~= "frames" then counts[c] = (counts[c] or 0) + 1 end
    end
    local highest = 0
    for c, n in pairs(counts) do if n > highest then b.class, highest = c, n end end
    local aliases = {arbites = "adamant", ["hive-scum"] = "broker", skitarii = "cryptic"}
    b.class = aliases[b.class] or b.class
    b.class_name = M.class_names[b.class] or b.class
    -- The main tree and the Hive Scum Stimm Lab are separate SVG sections. Mixing
    -- them would make every Stimm Lab pick an unresolvable main-tree talent.
    local tree, stimm = html, nil
    local tree_start = html:find('id="talents-talent-tree"', 1, true)
    if tree_start then
        local next_section = html:find('id="talents-', tree_start + 1, true)
        tree = html:sub(tree_start, (next_section or #html + 1) - 1)
        if next_section and html:find('id="talents-stimm-lab"', next_section, true) == next_section then
            stimm = html:sub(next_section, (html:find('id="talents-', next_section + 1, true) or #html + 1) - 1)
        end
    end
    b.talents = selected_talents(tree)
    if stimm then b.stimm = selected_talents(stimm) end
    local patch = html:match('>Patch</span>%s*([^<]-)%s*<')
    b.patch = patch and patch ~= "" and M.clean(patch) or nil
    b.outdated = html:find(">Old patch<", 1, true) ~= nil
    for block in html:gmatch('<div class="max%-w%-sm w%-full">(.-)weapon_box_bottom%.webp') do
        if block:find("/weapons/", 1, true) then
            local w = {stats = {}, perks = {}, blessings = {}}
            w.name = M.clean(block:match('<div class="text%-xl">(.-)</div>'))
            w.rarity = M.clean(block:match('<div class="text%-md"%s*>(.-)</div>'))
            w.family, w.slug = block:match('/weapons/([^/]+)/([^"/]+)"')
            for label, pct in block:gmatch('font%-semibold whitespace%-nowrap text%-sm text%-%[#D1FFC3%]">([^<]+)</div>%s*<div[^>]*>%s*<div[^>]*style="width:%s*(%d+)%%') do
                w.stats[#w.stats + 1] = {name = M.clean(label), value = tonumber(pct)}
            end
            for text in block:gmatch('rotate%-45"></div>%s*<div class="text%-%[#D1FFC3%] font%-bold text%-sm">([^<]+)</div>') do
                w.perks[#w.perks + 1] = {text = M.clean(text)}
            end
            for icon, inner in block:gmatch('weapon_trait_(%d+)%.webp.-/>%s*<div[^>]*>(.-)</div>') do
                w.blessings[#w.blessings + 1] = {icon = icon,
                    text = M.clean(inner:match('<h3[^>]*>(.-)</h3>')),
                    description = M.clean(inner:match('<p[^>]*>(.-)</p>'))}
            end
            if w.name == "" or not w.slug then return nil, "Weapon markup changed; import refused." end
            if #w.stats ~= 5 then b.warnings[#b.warnings + 1] = w.name .. ": incomplete stat data; stats will not be changed." end
            if #w.perks > 2 or #w.blessings > 2 then return nil, "Unexpected weapon properties; page format unsupported." end
            if #w.perks < 2 or #w.blessings < 2 then b.warnings[#b.warnings + 1] = w.name .. ": incomplete perk/blessing data; missing properties will not be changed." end
            b.weapons[#b.weapons + 1] = w
        end
    end
    -- Curios: cosmetic name, rarity, one blessing (h3) and up to three perks, all as ranges.
    b.curios = {}
    for block in html:gmatch('<div class="max%-w%-%[%d+px%] w%-full">(.-)weapon_box_bottom%.webp') do
        local blessing = block:match('<h3[^>]*>(.-)</h3>')
        if blessing and #b.curios < 3 then
            local c = {name = M.clean(block:match('<div class="text%-xl">(.-)</div>')),
                rarity = M.clean(block:match('<div class="text%-md"%s*>(.-)</div>')),
                blessings = {{text = M.clean(blessing)}}, perks = {}}
            for text in block:gmatch('rotate%-45"></div>%s*<div class="text%-%[#D1FFC3%] text%-sm leading%-4">([^<]+)</div>') do
                c.perks[#c.perks + 1] = {text = M.clean(text)}
            end
            b.curios[#b.curios + 1] = c
        end
    end
    if not b.class or #b.talents == 0 then
        return nil, "No talent selections found on this page. The build may be empty or private, or the site layout changed."
    end
    if #b.weapons > 2 then return nil, "Unexpected weapon count; import refused." end
    if #b.weapons < 2 then b.warnings[#b.warnings + 1] = "The build lists fewer than two weapons; the missing slot keeps its current weapon." end
    if b.outdated then
        b.warnings[#b.warnings + 1] = "Made for an older patch (" .. tostring(b.patch or "unknown") .. "). Talents are re-checked against your current tree; changed nodes block talent import instead of being guessed."
    end
    if #b.stimm > 0 then
        b.warnings[#b.warnings + 1] = "Stimm Lab: " .. #b.stimm .. " selections are imported together with the talents (checked against your current Stimm Lab tree)."
    end
    local desc_ok, desc = pcall(M.description, html)
    b.description = desc_ok and desc or nil
    b.warnings[#b.warnings + 1] = "Perk and blessing tiers are not on the page. Choose tiers explicitly if you use crafting."
    if #b.curios > 0 then
        b.warnings[#b.warnings + 1] = "Curios: " .. #b.curios .. " on the page, matched to curios you own during review (never bought or crafted)."
    end
    return b
end

-- Compact, saveable fingerprint of what a build asks for, to tell later what changed.
function M.digest(b)
    local function texts(list)
        local out = {}
        for _, e in ipairs(list or {}) do out[#out + 1] = M.shape(e.text or e.slug or "") end
        table.sort(out)
        return out
    end
    local d = {modified = b.modified, talents = {}, stimm = {}, weapons = {}, curios = {}}
    for _, t in ipairs(b.talents or {}) do d.talents[#d.talents + 1] = t.id or (t.slug or ""):gsub("%-%x%x%x%x%x%x%x%x$", "") end
    for _, t in ipairs(b.stimm or {}) do d.stimm[#d.stimm + 1] = t.id or t.slug end
    table.sort(d.talents); table.sort(d.stimm)
    for i, w in ipairs(b.weapons or {}) do
        d.weapons[i] = {name = w.name, perks = texts(w.perks), blessings = texts(w.blessings)}
    end
    for i, c in ipairs(b.curios or {}) do d.curios[i] = {blessing = texts(c.blessings)[1], perks = texts(c.perks)} end
    return d
end
-- Human-readable differences between two digests (empty when nothing changed).
function M.digest_changes(old, new)
    local changes = {}
    if type(old) ~= "table" or type(new) ~= "table" then return changes end
    local function count_diff(a, b)
        local seen, n = {}, 0
        for _, x in ipairs(a or {}) do seen[x] = (seen[x] or 0) + 1 end
        for _, x in ipairs(b or {}) do if (seen[x] or 0) > 0 then seen[x] = seen[x] - 1 else n = n + 1 end end
        return n
    end
    local talents = count_diff(old.talents, new.talents)
    if talents > 0 then changes[#changes + 1] = talents .. " talent(s)" end
    if count_diff(old.stimm, new.stimm) > 0 then changes[#changes + 1] = "Stimm Lab" end
    for i, slot in ipairs({"melee", "ranged"}) do
        local a, b = (old.weapons or {})[i] or {}, (new.weapons or {})[i] or {}
        if a.name ~= b.name then changes[#changes + 1] = slot .. " weapon"
        elseif not M.equal(a.perks, b.perks) or not M.equal(a.blessings, b.blessings) then changes[#changes + 1] = slot .. " perks/blessings" end
    end
    if not M.equal(old.curios or {}, new.curios or {}) then changes[#changes + 1] = "curios" end
    return changes
end

-- An unambiguous current node is required. No numbered-index/version shortcuts.
function M.resolve_talents(build, layout, definitions, title)
    local nodes, errors, wanted = {}, {}, {}
    local anchors, pending = {}, {}
    local function assign(t, n)
        if nodes[n.widget_name] then errors[#errors + 1] = t.slug .. ": duplicate current talent."; return end
        if n.max_points ~= n.cost then errors[#errors + 1] = t.slug .. ": multi-rank selection is not encoded by the page."; return end
        nodes[n.widget_name], wanted[n.widget_name] = 1, n
        if t.x and t.y and t.width == 80 then anchors[#anchors + 1] = {t = t, n = n} end
    end
    for _, t in ipairs(build.talents) do
        local candidates = {}
        for _, n in ipairs(layout.nodes) do
            if (n.cost or 0) > 0 then
                local def = definitions[n.talent] or {}
                local name = title(def)
                -- Saved builds name the exact node; Gameslantern builds go by talent id or title.
                if (t.widget_name and n.widget_name == t.widget_name) or (not t.widget_name and (n.talent == t.id or M.key(name) == M.key(t.slug))) then
                    candidates[#candidates + 1] = n
                end
            end
        end
        if #candidates == 1 then assign(t, candidates[1]) else pending[#pending + 1] = t end
    end
    -- Icon-less minor stat nodes have repeated titles. Infer the page's scale from
    -- independently identified nodes, then require BOTH exact title and position.
    -- No fixed Gameslantern coordinates or branch indices are assumed.
    local function median(values)
        table.sort(values); if #values == 0 then return nil end
        return values[math.floor((#values + 1) / 2)]
    end
    local function transform(axis)
        local scales, offsets = {}, {}
        for i, a in ipairs(anchors) do for j = i + 1, #anchors do
            local b = anchors[j]; local delta = a.t[axis] - b.t[axis]
            if math.abs(delta) > 40 then scales[#scales + 1] = (a.n[axis] - b.n[axis]) / delta end
        end end
        local scale = median(scales); if not scale or scale <= 0 then return nil end
        for _, a in ipairs(anchors) do offsets[#offsets + 1] = a.n[axis] - scale * a.t[axis] end
        return scale, median(offsets)
    end
    local sx, ox = transform("x"); local sy, oy = transform("y")
    local consistent = 0
    if sx and sy then
        for _, a in ipairs(anchors) do
            if math.abs(a.n.x - sx * a.t.x - ox) < 2 and math.abs(a.n.y - sy * a.t.y - oy) < 2 then consistent = consistent + 1 end
        end
    end
    local usable = #anchors >= 4 and consistent >= 4 and consistent / #anchors >= 0.8
    for _, t in ipairs(pending) do
        local candidates = {}
        -- Current pages suffix repeated names with a hash, old-patch pages with -N.
        local slug = t.slug:gsub("%-%x%x%x%x%x%x%x%x$", ""):gsub("%-%d+$", "")
        for _, n in ipairs(layout.nodes) do
            local name = title(definitions[n.talent] or {})
            if usable and t.x and t.y and (n.cost or 0) > 0 and M.key(name) == M.key(slug) and
                math.abs(n.x - sx * t.x - ox) < 2 and math.abs(n.y - sy * t.y - oy) < 2 then candidates[#candidates + 1] = n end
        end
        -- Titles come from the game's language; when they don't match (non-English
        -- client or a renamed node), the single free node at the validated position wins.
        if #candidates == 0 and usable and t.x and t.y then
            for _, n in ipairs(layout.nodes) do
                if (n.cost or 0) > 0 and not nodes[n.widget_name] and math.abs(n.x - sx * t.x - ox) < 2 and math.abs(n.y - sy * t.y - oy) < 2 then
                    candidates[#candidates + 1] = n
                end
            end
        end
        if #candidates == 1 then assign(t, candidates[1]) else errors[#errors + 1] = t.slug .. ": missing, duplicate, or ambiguous current talent." end
    end
    return nodes, errors, wanted
end

-- Replay selections through prerequisite rules in an attainable order.
-- Missing branch choices are reported rather than silently guessed.
-- Mirrors NodeBuilderViewBase._node_availability_status. target_slot is NOT an
-- exclusivity rule there: ability modifiers share their ability's slot.
function M.validate_tree(layout, nodes, budget)
    local index, pending, chosen, spent, errors = {}, M.copy(nodes), {}, 0, {}
    for _, n in ipairs(layout.nodes) do index[n.widget_name] = n end
    for name, tier in pairs(pending) do
        local n = index[name]
        if not n or type(tier) ~= "number" or tier < 1 or tier % 1 ~= 0 or
            tier * (n.cost or 0) > (n.max_points or 0) then
            errors[#errors + 1] = "Invalid/outdated node: " .. name; pending[name] = nil
        end
    end
    local function available(n)
        local r = n.requirements or {}
        local minimum = r.min_points_spent or 0
        local group_spent = 0
        for name, tier in pairs(chosen) do
            local other = index[name]; local req = other.requirements or {}
            if r.exclusive_group and r.exclusive_group ~= "" and req.exclusive_group == r.exclusive_group and name ~= n.widget_name then return false end
            if r.incompatible_talent == other.talent or req.incompatible_talent == n.talent then return false end
            if other.group_name == r.min_points_spent_in_group then group_spent = group_spent + tier * other.cost end
        end
        if r.min_points_spent_in_group and r.min_points_spent_in_group ~= "" then
            if group_spent < minimum then return false end
        elseif spent < minimum then return false end
        local parents = n.parents or {}
        if #parents == 0 then return true end
        local any, all = false, true
        for _, p in ipairs(parents) do
            local parent = index[p]
            local ok = parent and (parent.type == "start" or (chosen[p] and
                chosen[p] * parent.cost >= ((parent.requirements or {}).children_unlock_points or 0)))
            any, all = any or ok, all and ok
        end
        return any and (not r.all_parents_chosen or all)
    end
    local progress = true
    while progress do
        progress = false
        -- Layout order makes the replay deterministic.
        for _, n in ipairs(layout.nodes) do
            local tier = pending[n.widget_name]
            if tier and available(n) and spent + tier * n.cost <= budget then
                chosen[n.widget_name] = tier; spent = spent + tier * n.cost
                pending[n.widget_name] = nil; progress = true
            end
        end
    end
    for name in pairs(pending) do errors[#errors + 1] = "Blocked prerequisite, exclusive choice, or point budget: " .. name end
    return #errors == 0, errors, spent, chosen
end

-- How far an item's stat bars are from the build's (0 = identical; 100 per missing stat).
function M.stat_distance(target, item)
    local total = 0
    for _, s in ipairs(target.stats or {}) do
        local found
        for _, a in ipairs(item.stats or {}) do if M.key(a.name) == M.key(s.name) then found = a.value end end
        total = total + (found and math.abs(found - s.value) or 100)
    end
    return total
end
function M.score(target, item, weight)
    local score = 0
    for _, s in ipairs(target.stats) do
        local found
        for _, a in ipairs(item.stats or {}) do if M.key(a.name) == M.key(s.name) then found = a.value end end
        score = score + (found and math.abs(found - s.value) or 100) * weight
    end
    for _, field in ipairs({"perks", "blessings"}) do
        for _, requested in ipairs(target[field]) do
            local best = 50
            for _, actual in ipairs(item[field] or {}) do
                if M.same_property(field, requested, actual) then best = requested.tier and math.abs(requested.tier - (actual.tier or 0)) * 10 or 0 end
            end
            score = score + best
        end
    end
    return score
end
function M.cost_map(costs)
    if type(costs) ~= "table" then return nil end
    local map = {}
    for _, c in ipairs(costs) do
        if type(c.type) ~= "string" or type(c.amount) ~= "number" or c.amount < 0 or c.amount % 1 ~= 0 then return nil end
        -- Recipes list unused currencies as 0; they cost nothing and must not
        -- make a quote unaffordable when that wallet type is absent.
        if c.amount > 0 then map[c.type] = (map[c.type] or 0) + c.amount end
    end
    return map
end
-- Numbers in a description, in order, signs ignored: "-6% ... +4% for 3s" -> {6, 4, 3}.
function M.numbers(s)
    local out = {}
    for n in M.clean(s):gmatch("%d+%.?%d*") do out[#out + 1] = tonumber(n) end
    return out
end
-- Blessing icons are the game's own trait icons ("weapon_trait_239"); the page
-- shows the same file, so they identify a blessing in any game language.
function M.icon_id(entry)
    local icon = type(entry) == "table" and entry.icon
    if type(icon) == "number" then return tostring(icon) end
    if type(icon) ~= "string" then return nil end
    return icon:match("weapon_trait_(%d+)") or icon:match("^(%d+)$")
end
function M.same_property(field, want, have)
    if field == "perks" then return M.shape(want.text) == M.shape(have.text) end
    if M.key(want.text) == M.key(have.text) then return true end
    local a, b = M.icon_id(want), M.icon_id(have)
    return a ~= nil and a == b
end
-- Pairs each requested perk/blessing with an owned one of the same identity.
-- status: "match" (same property, tier at least the request), "tier" (same
-- property, lower tier) or "missing" (owned shows what that slot holds instead).
function M.compare_properties(field, requested, owned)
    local used, result = {}, {}
    for i, want in ipairs(requested or {}) do
        for j, have in ipairs(owned or {}) do
            if not used[j] and M.same_property(field, want, have) then
                used[j] = true
                result[i] = {status = (want.tier and (have.tier or 0) < want.tier) and "tier" or "match", owned = have}
                break
            end
        end
        result[i] = result[i] or {status = "missing"}
    end
    local spare = {}
    for j, have in ipairs(owned or {}) do if not used[j] then spare[#spare + 1] = have end end
    for _, r in ipairs(result) do if r.status == "missing" then r.owned = table.remove(spare, 1) end end
    return result
end
function M.affordable(costs, wallet)
    for c, n in pairs(costs) do if type(wallet[c]) ~= "number" or wallet[c] < n then return false end end
    return true
end
function M.cost_text(costs)
    local keys, out = {}, {}; for k in pairs(costs or {}) do keys[#keys + 1] = k end; table.sort(keys)
    for _, k in ipairs(keys) do out[#out + 1] = tostring(costs[k]) .. " " .. k end
    return #out > 0 and table.concat(out, ", ") or "0"
end

-- "vs your loadout: 12 new talents, 9 removed, 18 kept  |  melee same  |  ranged different"
-- picked/mine: node -> tier; wanted: the build's weapons; current: your weapons (described).
function M.compare_text(picked, mine, layout, wanted, current)
    local cost = {}
    for _, n in ipairs(layout and layout.nodes or {}) do cost[n.widget_name] = n.cost or 0 end
    local new, removed, kept = 0, 0, 0
    for name in pairs(picked or {}) do
        if (cost[name] or 0) > 0 then if (mine[name] or 0) > 0 then kept = kept + 1 else new = new + 1 end end
    end
    for name, tier in pairs(mine or {}) do
        if (tonumber(tier) or 0) > 0 and (cost[name] or 0) > 0 and not (picked or {})[name] then removed = removed + 1 end
    end
    local parts = {string.format("vs your loadout: %d new talent%s, %d removed, %d kept", new, new == 1 and "" or "s", removed, kept)}
    for i, label in ipairs({"melee", "ranged"}) do
        local w, have = (wanted or {})[i], (current or {})[i]
        if w and have then
            local kind = M.weapon_match_kind({name = w.name, slug = w.slug, family = w.family}, have)
            parts[#parts + 1] = label .. (kind == "exact" and " same" or kind == "family" and " same family" or " different")
        end
    end
    return table.concat(parts, "  |  ")
end

-- Browse filters that find builds like this one: its keystone and weapon types.
function M.similar_filters(b)
    local f = {}
    local function find(key, text)
        local best
        for _, o in ipairs(M.filter_options_for(key, b.class)) do
            local name = M.key(o.name)
            if name ~= "" and M.key(text):find(name, 1, true) and (not best or #name > #M.key(best.name)) then best = o end
        end
        return best and best.id or false
    end
    for _, t in ipairs(b.talents or {}) do
        local hit = find("keystone", t.slug or "")
        if hit and M.key(t.slug) == M.key(M.filter_option("keystone", hit).name) then f.keystone = hit end
    end
    f.melee = b.weapons and b.weapons[1] and find("melee", b.weapons[1].name) or false
    f.ranged = b.weapons and b.weapons[2] and find("ranged", b.weapons[2].name) or false
    for _, x in ipairs(M.browse_filters) do if f[x.key] == nil then f[x.key] = false end end
    return f
end

-- Share codes for saved builds: "LLB1." + base64 of a compact JSON. Codes come
-- from other players, so share_decode only keeps known fields of the right type
-- and size; everything else is dropped.
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function b64_encode(data)
    return ((data:gsub(".", function(x)
        local r, byte = "", x:byte()
        for i = 8, 1, -1 do r = r .. (byte % 2 ^ i - byte % 2 ^ (i - 1) > 0 and "1" or "0") end
        return r
    end) .. "0000"):gsub("%d%d%d?%d?%d?%d?", function(x)
        if #x < 6 then return "" end
        local c = 0
        for i = 1, 6 do c = c + (x:sub(i, i) == "1" and 2 ^ (6 - i) or 0) end
        return B64:sub(c + 1, c + 1)
    end) .. ({"", "==", "="})[#data % 3 + 1])
end
local function b64_decode(data)
    data = data:gsub("[^" .. B64 .. "=]", "")
    return (data:gsub(".", function(x)
        if x == "=" then return "" end
        local r, f = "", (B64:find(x, 1, true) - 1)
        for i = 6, 1, -1 do r = r .. (f % 2 ^ i - f % 2 ^ (i - 1) > 0 and "1" or "0") end
        return r
    end):gsub("%d%d%d?%d?%d?%d?%d?%d?", function(x)
        if #x ~= 8 then return "" end
        local c = 0
        for i = 1, 8 do c = c + (x:sub(i, i) == "1" and 2 ^ (8 - i) or 0) end
        return string.char(c)
    end))
end
local function json_encode(v)
    local t = type(v)
    if t == "string" then
        return '"' .. v:gsub('[%c"\\]', function(c) return string.format("\\u%04x", c:byte()) end) .. '"'
    elseif t == "number" then return tostring(v)
    elseif t == "boolean" then return tostring(v)
    elseif t == "table" then
        if #v > 0 or next(v) == nil then
            local out = {}
            for i = 1, #v do out[i] = json_encode(v[i]) end
            return "[" .. table.concat(out, ",") .. "]"
        end
        local keys, out = {}, {}
        for k in pairs(v) do keys[#keys + 1] = tostring(k) end
        table.sort(keys)
        for _, k in ipairs(keys) do out[#out + 1] = json_encode(k) .. ":" .. json_encode(v[k]) end
        return "{" .. table.concat(out, ",") .. "}"
    end
    return "null"
end
local function props(list, with_tier)
    local out = {}
    for i, p in ipairs(list or {}) do out[i] = {t = p.text, r = with_tier and p.tier or nil} end
    return out
end
function M.share_encode(b)
    local d = {v = 1, n = b.name, c = b.class, t = {}, s = {}, w = {}, k = {}}
    for i, t in ipairs(b.talents or {}) do d.t[i] = {w = t.widget_name, i = t.id, s = t.slug} end
    for i, t in ipairs(b.stimm or {}) do d.s[i] = {w = t.widget_name, i = t.id, s = t.slug} end
    for i, w in ipairs(b.weapons or {}) do
        local st = {}
        for j, x in ipairs(w.stats or {}) do st[j] = {n = x.name, v = x.value} end
        d.w[i] = {n = w.name, f = w.family, st = st, p = props(w.perks, true), b = props(w.blessings, true)}
    end
    for i, c in ipairs(b.curios or {}) do d.k[i] = {n = c.name, b = props(c.blessings), p = props(c.perks)} end
    return "LLB1." .. b64_encode(json_encode(d))
end
local function str(v, max) return type(v) == "string" and #v > 0 and #v <= max and v or nil end
local function list(v, max)
    if type(v) ~= "table" then return {} end
    local out = {}
    for i = 1, math.min(#v, max) do if type(v[i]) == "table" then out[#out + 1] = v[i] end end
    return out
end
local function clean_props(v, max)
    local out = {}
    for _, p in ipairs(list(v, max)) do
        local text = str(p.t, 120)
        local tier = tonumber(p.r)
        if text then out[#out + 1] = {text = M.clean(text), tier = tier and tier >= 1 and tier <= 4 and math.floor(tier) or nil} end
    end
    return out
end
local function clean_talents(v, max)
    local out = {}
    for _, t in ipairs(list(v, max)) do
        local widget = str(t.w, 64)
        if widget and widget:match("^[%w_%-]+$") then
            out[#out + 1] = {widget_name = widget, id = str(t.i, 80), slug = M.clean(str(t.s, 80) or widget)}
        end
    end
    return out
end
-- A build from a share code, or nil and a reason.
function M.share_decode(code)
    code = tostring(code or ""):match("LLB1%.([%w%+/=]+)")
    if not code or #code > 40000 then return nil, "That isn't a Lantern Loadout build code." end
    local ok, d = pcall(M.json_decode, b64_decode(code))
    if not ok or type(d) ~= "table" or d.v ~= 1 then return nil, "The build code is damaged or from a newer version." end
    local class = str(d.c, 20)
    if not class or not M.class_names[class] then return nil, "The build code names an unknown class." end
    local b = {name = M.clean(str(d.n, 80) or "Shared build"), class = class, class_name = M.class_names[class], weapons = {}, curios = {}, warnings = {},
        talents = clean_talents(d.t, 120), stimm = clean_talents(d.s, 60), shared = true}
    for _, w in ipairs(list(d.w, 2)) do
        local name = str(w.n, 80)
        if name then
            local stats = {}
            for _, x in ipairs(list(w.st, 5)) do
                local value = tonumber(x.v)
                if str(x.n, 40) and value then stats[#stats + 1] = {name = M.clean(x.n), value = math.max(0, math.min(100, value))} end
            end
            b.weapons[#b.weapons + 1] = {name = M.clean(name), family = str(w.f, 60), stats = stats, perks = clean_props(w.p, 2), blessings = clean_props(w.b, 2)}
        end
    end
    for _, c in ipairs(list(d.k, 3)) do
        local blessings = clean_props(c.b, 1)
        if #blessings == 1 then b.curios[#b.curios + 1] = {name = M.clean(str(c.n, 80) or "Curio"), blessings = blessings, perks = clean_props(c.p, 3)} end
    end
    if #b.talents == 0 and #b.weapons == 0 then return nil, "The build code is empty." end
    return b
end
return M
