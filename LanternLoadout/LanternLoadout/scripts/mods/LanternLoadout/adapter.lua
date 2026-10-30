local mod = get_mod("LanternLoadout")
local Core = mod:io_dofile("LanternLoadout/scripts/mods/LanternLoadout/core")
local Items = require("scripts/utilities/items")
local MasterItems = require("scripts/backend/master_items")
local Mastery = require("scripts/utilities/mastery")
local WeaponStats = require("scripts/utilities/weapon_stats")
local ProfileUtils = require("scripts/utilities/profile_utils")
local Parser = require("scripts/ui/views/talent_builder_view/utilities/talent_layout_parser")
local Definitions = require("scripts/settings/ability/archetype_talents/archetype_talents")
local Recipes = require("scripts/settings/item/crafting_mechanicus_settings").recipes
local Promise = require("scripts/foundation/utilities/promise")
local A = {Core = Core, Items = Items, ProfileUtils = ProfileUtils, Parser = Parser, Promise = Promise}
local slots = {"slot_primary", "slot_secondary"}
A.slots = slots
local curio_slots = {"slot_attachment_1", "slot_attachment_2", "slot_attachment_3"}
A.curio_slots = curio_slots
function A.refresh_costs() return Managers.backend.interfaces.crafting:refresh_crafting_costs() end
function A.fetch_profile(character) return Managers.data_service.profiles:fetch_profile(character) end
local function contains(t, value)
    for _, x in ipairs(t or {}) do if x == value then return true end end
    return false
end
function A.context()
    local mode = Managers.state and Managers.state.game_mode
    assert(mode and mode:game_mode_name() == "hub", "Apply/review is available in the Mourningstar only.")
    assert(Managers.ui and not Managers.ui:view_active("inventory_background_view"), "Close Inventory first so its pending changes are saved.")
    assert(not Managers.ui:view_active("crafting_view") and not Managers.ui:view_active("mastery_view"), "Close Hadron and Mastery before using the importer.")
    local player = Managers.player and Managers.player:local_player(1)
    assert(player and player:profile(), "No local character is ready.")
    local id = ProfileUtils.get_active_profile_preset_id()
    assert(id and ProfileUtils.get_profile_preset(id), "Select an existing loadout in Inventory, then close Inventory. No new slots are created.")
    return {player = player, character = player:character_id(), slot = id, slot_label = A.slot_label(id), profile = player:profile()}
end
-- Preset ids are UUIDs; players know loadouts by their position in Inventory.
function A.slot_label(id)
    local ok, presets = pcall(ProfileUtils.get_profile_presets)
    for i, preset in ipairs(ok and presets or {}) do
        if preset.id == id then
            -- Shows a LoadoutNames name when one is set.
            local names = get_mod and get_mod("LoadoutNames")
            local named_ok, name = pcall(function() return names and names.get_loadout_name and names.get_loadout_name(id, nil) end)
            return "Loadout " .. i .. ((named_ok and type(name) == "string" and name ~= "") and (" (" .. name .. ")") or "")
        end
    end
    return "the selected loadout"
end
local presets_ok, PresetSettings = pcall(require, "scripts/ui/view_elements/view_element_profile_presets/view_element_profile_presets_settings")
function A.presets()
    local ok, presets = pcall(ProfileUtils.get_profile_presets)
    return ok and type(presets) == "table" and presets or {}
end
function A.max_loadouts() return presets_ok and type(PresetSettings) == "table" and PresetSettings.max_profile_presets or 8 end
function A.loadout_count()
    local ok, presets = pcall(ProfileUtils.get_profile_presets)
    return ok and type(presets) == "table" and #presets or 0
end
-- Like Inventory's "+": a new loadout that starts as a copy of the selected one,
-- then becomes the selected loadout. Only local save data changes here.
-- Selects another loadout, as the Inventory does (Apply always writes to the selected one).
function A.select_loadout(id)
    ProfileUtils.save_active_profile_preset_id(id)
    assert(ProfileUtils.get_active_profile_preset_id() == id, "The loadout could not be selected.")
end
function A.create_loadout()
    local c = A.context()
    assert(A.loadout_count() < A.max_loadouts(), "All " .. A.max_loadouts() .. " loadouts are in use. Delete one in Inventory first.")
    local source = ProfileUtils.get_profile_preset(c.slot) or {}
    local id, preset = ProfileUtils.add_profile_preset()
    assert(id and preset, "The game did not create a loadout.")
    preset.loadout = Core.copy(source.loadout or {})
    preset.talents = Core.copy(source.talents or {})
    preset.talents_version = source.talents_version
    ProfileUtils.save_active_profile_preset_id(id)
    Managers.save:queue_save()
    assert(ProfileUtils.get_active_profile_preset_id() == id, "The new loadout could not be selected.")
    return id, A.slot_label(id)
end
local wallet_ok, WalletSettings = pcall(require, "scripts/settings/wallet_settings")
function A.currency_name(currency)
    local settings = wallet_ok and type(WalletSettings) == "table" and WalletSettings[currency]
    local ok, name = pcall(Localize, settings and settings.display_name or "")
    return settings and ok and type(name) == "string" and name ~= "" and Core.clean(name) or currency
end
function A.class_mismatch(build, profile)
    local mine = profile and profile.archetype and profile.archetype.name
    return "This is a " .. tostring(Core.class_names[build.class] or build.class) .. " build, but your current character is a " ..
        tostring(Core.class_names[mine] or mine) .. ". Switch character, then press Review."
end
function A.guard(plan)
    assert(not (mod.state and mod.state.disabled), "Importer disabled; no further requests will be sent.")
    local c = A.context()
    assert(c.character == plan.character and c.slot == plan.slot, "Character/loadout changed; review again.")
    assert(Parser.talents_version(c.profile) == plan.version, "Talent layout version changed; review again.")
    assert(Core.equal(ProfileUtils.get_profile_preset(c.slot), plan.preset), "Loadout was edited since review; review again.")
    return c
end
function A.inventory(character, force)
    if force then Managers.data_service.gear:invalidate_gear_cache() end
    return Managers.data_service.gear:fetch_inventory(character, {"slot_primary", "slot_secondary", "slot_attachment_1",
        "slot_attachment_2", "slot_attachment_3"}, {"WEAPON_MELEE", "WEAPON_RANGED", "GADGET"}):next(function(inv)
        assert(type(inv) == "table", "Inventory fetch failed.")
        return inv
    end)
end
-- One entry per kind of weapon you own (names only), for Browse's "do I own
-- this build's weapons" marks. Uses the game's cached inventory when it has one.
function A.owned_weapons(character)
    return A.inventory(character):next(function(inv)
        local seen, list = {}, {}
        for _, item in pairs(inv) do
            if (item.item_type == "WEAPON_MELEE" or item.item_type == "WEAPON_RANGED") and not seen[item.name] then
                seen[item.name] = true
                local ok, d = pcall(A.describe_name, item)
                if ok then list[#list + 1] = d end
            end
        end
        return list
    end)
end
-- Your loadout as a build, in the shape of an imported Gameslantern build, so review
-- and Apply treat it the same. Talents name their exact node; weapons and curios
-- are described like the ones you own.
function A.capture_build(character)
    return A.fetch_profile(character):next(function(profile)
        assert(profile and profile.archetype, "Your character's profile is unavailable; try again in the Mourningstar.")
        return A.build_from_profile(profile)
    end)
end
-- The same from any profile: yours from the server, or a teammate's (the game sends
-- every player's talents, weapons and curios to everyone in the session).
function A.build_from_profile(profile)
    do
        assert(profile and profile.archetype, "That profile is unavailable.")
        local class = profile.archetype.name
        local definitions = Definitions[class] or {}
        local function talents(path_key)
            local path = profile.archetype[path_key]
            if not path then return {} end
            local layout, out = require(path), {}
            local picked = Parser.filter_layout_talents(profile, path_key, profile.selected_nodes or {})
            for _, n in ipairs(layout.nodes) do
                if (n.cost or 0) > 0 and (picked[n.widget_name] or 0) > 0 then
                    local def = definitions[n.talent]
                    local ok, title = pcall(Localize, def and def.display_name or "")
                    out[#out + 1] = {widget_name = n.widget_name, id = n.talent, slug = ok and type(title) == "string" and title ~= "" and Core.clean(title) or n.talent}
                end
            end
            return out
        end
        local b = {class = class, class_name = Core.class_names[class] or class, weapons = {}, curios = {}, warnings = {},
            talents = talents("talent_layout_file_path"), stimm = talents("specialization_talent_layout_file_path")}
        for _, slot in ipairs(slots) do
            local item = profile.loadout[slot]
            if item then
                local d = A.describe(item)
                b.weapons[#b.weapons + 1] = {name = d.name, family = d.family_name, stats = Core.copy(d.stats or {}),
                    perks = Core.copy(d.perks or {}), blessings = Core.copy(d.blessings or {})}
            end
        end
        for _, slot in ipairs(curio_slots) do
            local item = profile.loadout[slot]
            local ok, d = pcall(A.describe_curio, item)
            if item and ok then b.curios[#b.curios + 1] = {name = d.name, blessings = Core.copy(d.blessings or {}), perks = Core.copy(d.perks or {})} end
        end
        return b
    end
end
-- Other human players in your session (no bots), by name.
function A.teammates()
    local me, out = Managers.player:local_player_safe(1), {}
    for _, p in pairs(Managers.player:players()) do
        if p ~= me and p:is_human_controlled() and p:profile() then out[#out + 1] = p end
    end
    table.sort(out, function(a, b) return tostring(a:name()) < tostring(b:name()) end)
    return out
end
function A.wallet(force)
    if force then Managers.data_service.store:invalidate_wallets_cache() end
    return Managers.data_service.store:combined_wallets():next(function(data)
        local out = {}
        assert(data and data.wallets, "Resource balances unavailable.")
        -- Same rule as the game's wallet display (wallets:by_type): the first
        -- wallet of a type wins. Account wallets come first; since currencies
        -- became account-wide, later per-character entries can be stale zeros.
        for _, w in ipairs(data.wallets) do
            local balance = w.balance
            if balance and balance.type and out[balance.type] == nil then out[balance.type] = balance.amount end
        end
        return out
    end)
end
function A.fingerprint(item)
    return {id = item.name, gear_id = item.gear_id, rarity = item.rarity,
        expertise = Items.expertise_level(item, true), base_stats = Core.copy(item.base_stats),
        perks = Core.copy(item.perks), traits = Core.copy(item.traits)}
end
-- Perk and blessing texts go through the game's localisation and number
-- formatting; thousands of items share the same few hundred values.
local trait_texts, trait_text_count = {}, 0
local function trait_text(p, fallback_name)
    local key = tostring(p.id) .. "|" .. tostring(p.rarity) .. "|" .. tostring(p.value or 1) .. (fallback_name and "|n" or "")
    local hit = trait_texts[key]
    if hit then return hit end
    local master = MasterItems.get_item(p.id)
    if not master then hit = p.id
    elseif fallback_name then hit = Core.clean(Items.display_name(master))
    else
        local ok, value = pcall(Items.trait_description, master, p.rarity, p.value or 1)
        hit = Core.clean(ok and value or Items.display_name(master))
    end
    if trait_text_count > 5000 then trait_texts, trait_text_count = {}, 0 end
    trait_texts[key], trait_text_count = hit, trait_text_count + 1
    return hit
end
-- Name and lore parts only: enough to decide whether a weapon is the build's.
function A.describe_name(item)
    local d = {gear_id = item.gear_id, name = Core.clean(Items.display_name(item))}
    local family, pattern, mark = Items.weapon_lore_family_name(item), Items.weapon_lore_pattern_name(item), Items.weapon_lore_mark_name(item)
    if family and family ~= "n/a" then d.family_name = Core.clean(family) end
    if pattern and pattern ~= "n/a" then d.pattern_name = Core.clean(pattern) end
    if mark and mark ~= "n/a" then d.mark_name = Core.clean(mark) end
    if family ~= "n/a" and pattern ~= "n/a" and mark ~= "n/a" then d.name_parts = {family, pattern, mark} end
    return d
end
local function describe_uncached(item)
    local d = A.describe_name(item)
    d.stats, d.perks, d.blessings, d.rarity, d.expertise = {}, {}, {}, item.rarity, Items.expertise_level(item, true)
    local stats = WeaponStats:new(item):get_comparing_stats()
    for _, s in ipairs(stats) do
        d.stats[#d.stats + 1] = {name = Core.clean(Localize(s.display_name)), value = math.floor(s.fraction * 100 + 0.5)}
    end
    for _, p in ipairs(item.perks or {}) do
        d.perks[#d.perks + 1] = {id = p.id, tier = p.rarity, text = trait_text(p)}
    end
    for _, p in ipairs(item.traits or {}) do
        local master = MasterItems.get_item(p.id)
        d.blessings[#d.blessings + 1] = {id = p.id, tier = p.rarity, text = trait_text(p, true), icon = master and master.icon}
    end
    return d
end
-- Stat bars and perk texts take the game real work per weapon, and a review
-- looks at the whole inventory. Unchanged weapons are described once.
local describe_cache, describe_cached = {}, 0
local function item_signature(item)
    local parts = {tostring(item.gear_id), tostring(item.name), tostring(item.rarity), tostring(Items.expertise_level(item, true))}
    for _, list in ipairs({item.perks or {}, item.traits or {}, item.base_stats or {}}) do
        for _, p in ipairs(list) do parts[#parts + 1] = tostring(p.id or p.name) .. "=" .. tostring(p.rarity or p.value) .. "/" .. tostring(p.value) end
        parts[#parts + 1] = "|"
    end
    return table.concat(parts, ";")
end
function A.describe(item)
    if not item.gear_id then return describe_uncached(item) end
    local ok, key = pcall(item_signature, item)
    if not ok then return describe_uncached(item) end
    local hit = describe_cache[key]
    if not hit then
        if describe_cached > 800 then describe_cache, describe_cached = {}, 0 end
        hit = describe_uncached(item)
        describe_cache[key], describe_cached = hit, describe_cached + 1
    end
    return Core.copy(hit)
end
-- Curios: the blessing and perks are all descriptions ("+17% Toughness").
function A.describe_curio(item)
    local d = {gear_id = item.gear_id, name = Core.clean(Items.display_name(item)), rarity = item.rarity, stats = {}, perks = {}, blessings = {}}
    local function text(p) return trait_text(p) end
    for _, p in ipairs(item.traits or {}) do d.blessings[#d.blessings + 1] = {id = p.id, tier = p.rarity, text = text(p)} end
    for _, p in ipairs(item.perks or {}) do d.perks[#d.perks + 1] = {id = p.id, tier = p.rarity, text = text(p)} end
    return d
end
local function allowed(item, profile, slot)
    return contains(item.slots, slot) and (not item.archetypes or #item.archetypes == 0 or contains(item.archetypes, profile.archetype.name))
        and (not item.breeds or #item.breeds == 0 or contains(item.breeds, profile.archetype.breed))
end
function A.operation(recipe_name, item, index, id, tier, context, extra)
    local recipe = assert(Recipes[recipe_name], "Current game recipe is unavailable.")
    local ingredients = {item = item, tiers = {tier}}
    if recipe_name == "replace_perk" then
        ingredients.existing_perk_index = index; ingredients.perk_ids = {id}; ingredients.perk_master_ids = {id}
    elseif recipe_name == "replace_trait" then
        ingredients.existing_trait_index = index; ingredients.trait_ids = {id}; ingredients.trait_master_ids = {id}
    end
    if recipe.validation_function then assert(recipe.validation_function(item), "Item is not craftable.") end
    local valid, reason = recipe.can_craft(ingredients, context)
    assert(valid, Core.clean(reason or "Crafting prerequisite/slot is unavailable."))
    -- Reject unknown pricing rather than accepting the recipes' empty-table fallback.
    local cost_data = Managers.backend.interfaces.crafting:crafting_costs()
    local operation_key = ({replace_perk = "perkReplace", replace_trait = "traitReplace", upgrade_item = "rarityUpgrade", upgrade_expertise = "addExpertise"})[recipe_name]
    local config = cost_data and cost_data.weapon and cost_data.weapon[operation_key]
    assert(config and config.startCost and next(config.startCost), "Crafting price table unavailable.")
    if recipe_name ~= "upgrade_expertise" then
        local key = tostring(recipe_name == "upgrade_item" and item.rarity or tier)
        assert(config.startCost[key] ~= nil, "No authoritative price for this rank.")
    else
        local e = assert(context.expertise_data)
        for level = e.start / Items.get_expertise_multiplier() + 1, e.current / Items.get_expertise_multiplier() do
            local band = math.max(1, math.floor(level / 10) * 10)
            assert(config.startCost[tostring(band)] ~= nil, "No authoritative empowerment price for this level.")
        end
    end
    local costs = recipe.get_costs(ingredients, context)
    local map = assert(Core.cost_map(costs), "Invalid/unknown crafting quote.")
    return {recipe = recipe_name, gear_id = item.gear_id, index = index, id = id, tier = tier,
        costs = map, context = context, ingredients = ingredients, extra = extra,
        before = A.fingerprint(item), enabled = true}
end
function A.resource_data(item)
    return Promise.all(
        Managers.data_service.crafting:get_item_crafting_metadata(item.name),
        Managers.data_service.mastery:get_mastery_by_pattern(item.parent_pattern),
        Managers.data_service.crafting:trait_sticker_book(Items.trait_category(item))
    ):next(function(r)
        assert(r[1] and r[1].perks and type(r[2]) == "table" and type(r[3]) == "table", "Crafting metadata/mastery/blessings unavailable.")
        assert(next(r[2]) and r[2].milestones, "Mastery lookup is empty/incomplete; crafting omitted until a fresh review succeeds.")
        return {metadata = r[1], mastery = r[2], book = r[3]}
    end)
end
local function resolve_perk(request, data)
    local candidates = {}
    local tier = request.tier
    local rank = data.metadata.perks[tier] or data.metadata.perks[tostring(tier)]
    assert(rank and rank.perks, "Perk tier is unsupported by this weapon.")
    for _, id in ipairs(rank.perks) do
        local master = MasterItems.get_item(id)
        if master and Core.shape(Items.trait_description(master, tier, 1)) == Core.shape(request.text) then
            candidates[#candidates + 1] = id
        end
    end
    assert(#candidates == 1, "Perk name is missing/ambiguous in the current English catalog.")
    return candidates[1]
end
-- Blessing Library status of one tier. Like Hadron, only "unseen" (not bought
-- with mastery points yet) blocks a blessing; a missing entry does not.
local function blessing_status(data, id, tier)
    local s = data.book and data.book[id]
    return type(s) == "table" and (s[tier] or s[tostring(tier)]) or nil
end
function A.blessing_usable(data, id, tier) return blessing_status(data, id, tier) ~= "unseen" end
local ROMAN_TIERS = {"I", "II", "III", "IV"}
-- Tiers of a blessing still to buy with the weapon's mastery points, their point
-- cost, or why they can't be bought yet. Lower tiers are bought first.
function A.blessing_unlock(data, id, tier)
    local missing = {}
    for t = 1, tier do if blessing_status(data, id, t) == "unseen" then missing[#missing + 1] = t end end
    if #missing == 0 then return {tiers = missing, points = 0} end
    local traits = data.mastery and data.mastery.traits
    local available = Mastery.get_available_points(data.mastery, traits)
    local costs = Mastery.get_trait_costs()
    local spent, points = Mastery.get_spent_points(traits), 0
    for _, t in ipairs(missing) do
        local threshold = tonumber(costs.trait_unlock_threshold and costs.trait_unlock_threshold[tostring(t)]) or 0
        if t > 1 and spent < threshold then
            return nil, "tier " .. (ROMAN_TIERS[t] or t) .. " opens once " .. threshold .. " mastery points are spent on this weapon's blessings (" .. spent .. " so far)"
        end
        local cost = tonumber(Mastery.get_trait_cost(t)) or 0
        points, spent = points + cost, spent + cost
    end
    if points > available then return nil, "needs " .. points .. " mastery points, " .. available .. " unspent" end
    return {tiers = missing, points = points}
end
local function resolve_blessing(request, data)
    local ids = {}
    for id in pairs(data.book) do
        local master = MasterItems.get_item(id)
        if master and Core.same_property("blessings", request, {text = Items.display_name(master), icon = master.icon}) then ids[#ids + 1] = id end
    end
    assert(#ids == 1, #ids == 0 and "Blessing is not available for this weapon." or "Blessing name is ambiguous for this weapon.")
    -- Unlock status only matters when the blessing actually has to be applied.
    return ids[1], A.blessing_usable(data, ids[1], request.tier)
end
-- The page shows a blessing's description with its tier's numbers. Find the one
-- tier whose game description has the same numbers.
local function detect_blessing_tier(request, data)
    local wanted = Core.numbers(request.description)
    if #wanted == 0 then return nil end
    local ok, id = pcall(resolve_blessing, {text = request.text, icon = request.icon, tier = 1}, data)
    local master = ok and MasterItems.get_item(id)
    if not master then return nil end
    local found
    for tier = 1, 4 do
        local described, text = pcall(Items.trait_description, master, tier, 1)
        if described and Core.equal(Core.numbers(text), wanted) then
            if found then return nil end
            found = tier
        end
    end
    return found
end
-- Records something only weapon mastery can unlock, per weapon family, so the
-- UI can offer Auto Max Mastery for exactly that family.
function A.mastery_need(plan, item, name, reason)
    local pattern = item and item.parent_pattern
    if not pattern then return end
    plan.mastery_needs = plan.mastery_needs or {}
    local need = plan.mastery_needs[pattern] or {pattern = pattern, name = name, gear_id = item.gear_id, reasons = {}}
    need.reasons[#need.reasons + 1] = reason
    plan.mastery_needs[pattern] = need
end
-- Highest perk/blessing tier the weapon's mastery allows crafting.
local function unlocked_tier(field, mastery)
    local getter = field == "perks" and Mastery.get_max_perk_rarity_unlocked_level or Mastery.get_max_blessing_rarity_unlocked_level
    local ok, tier = pcall(getter or error, mastery)
    return ok and tonumber(tier) or 4
end
local function plan_weapon(plan, target, item, data, original)
    local rarity = ({Profane = 1, Redeemed = 2, Anointed = 3, Exalted = 4, Transcendant = 5})[target.rarity]
    if rarity and item.rarity < rarity then
        local ok, op = pcall(A.operation, "upgrade_item", item, nil, nil, nil, {})
        if ok then
            op.label = target.name .. ": consecrate rarity " .. item.rarity .. " -> " .. (item.rarity + 1); op.kind = "consecrate"
            -- Consecration adds random properties, so matching never ticks it by itself.
            if plan.match_build then op.enabled, op.optional = false, true end
            plan.operations[#plan.operations + 1] = op
        else plan.warnings[#plan.warnings + 1] = target.name .. ": consecration unavailable: " .. tostring(op) end
        plan.warnings[#plan.warnings + 1] = target.name .. ": rarity is below the build's. Consecrate one step (random new properties), then review again before perks and blessings can be matched."
        return
    end
    if not rarity then plan.warnings[#plan.warnings + 1] = target.name .. ": unrecognized rarity." end
    for _, field in ipairs({"perks", "blessings"}) do
        local actual = field == "perks" and (item.perks or {}) or (item.traits or {})
        local reserved = {}
        -- Preserve already matching entries before allocating replacement slots.
        local resolved, unlocked = {}, {}
        for i, request in ipairs(target[field]) do
            if not request.tier and plan.match_build then
                -- Build pages are written for maxed perks; blessings show their tier's numbers.
                local tier = field == "blessings" and detect_blessing_tier(request, data)
                if field == "blessings" and not tier then
                    plan.warnings[#plan.warnings + 1] = target.name .. ": " .. request.text .. ": tier not readable from the page; using IV."
                end
                request.tier = tier or 4
                if original and original[field][i] then original[field][i].tier = request.tier end
            end
            if request.tier then
                local ok, id, seen = pcall(field == "perks" and resolve_perk or resolve_blessing, request, data)
                if ok then resolved[i], unlocked[i] = id, field == "perks" or seen
                else plan.warnings[#plan.warnings + 1] = target.name .. ": " .. request.text .. ": " .. tostring(id) end
            else plan.warnings[#plan.warnings + 1] = target.name .. ": choose a tier for " .. request.text .. " or apply without it." end
        end
        local complete = {}
        for i, id in pairs(resolved) do
            for j, p in ipairs(actual) do
                if not reserved[j] and p.id == id and p.rarity >= target[field][i].tier then reserved[j], complete[i] = true, true; break end
            end
        end
        for i, request in ipairs(target[field]) do
            local id = resolved[i]
            -- Hadron gates blessing tiers only by what was bought with mastery points
            -- (handled below); the milestone rule applies to perks only. It reports
            -- low tiers for Skitarii weapons even at maximum mastery.
            local locked = id and not complete[i] and field == "perks" and unlocked_tier(field, data.mastery) < request.tier
            if id and not complete[i] and not unlocked[i] and not locked then
                local ok, unlock, why = pcall(A.blessing_unlock, data, id, request.tier)
                if ok and unlock and #unlock.tiers > 0 then
                    local names = {}
                    for _, t in ipairs(unlock.tiers) do names[#names + 1] = ROMAN_TIERS[t] or tostring(t) end
                    plan.operations[#plan.operations + 1] = {recipe = "unlock_blessing", gear_id = item.gear_id, id = id, tier = request.tier,
                        costs = {}, points = unlock.points, extra = {pattern = item.parent_pattern, tiers = unlock.tiers}, enabled = true, kind = "unlock",
                        before = A.fingerprint(item), label = target.name .. ": unlock " .. request.text .. " tier " .. table.concat(names, ", ") ..
                            " with " .. unlock.points .. " mastery points (Mastery > Blessings)"}
                    unlocked[i] = true
                else
                    plan.warnings[#plan.warnings + 1] = target.name .. ": " .. request.text .. " tier " .. request.tier ..
                        " isn't bought in this weapon's Mastery > Blessings yet" .. ((ok and why) and (" and " .. why) or (not ok and (" (" .. tostring(unlock) .. ")") or "")) .. "."
                end
            end
            if id and not complete[i] and not unlocked[i] and not locked then
                -- reported above
            elseif locked then
                local kind = field == "perks" and "perk" or "blessing"
                A.mastery_need(plan, item, target.name, kind .. " tier " .. request.tier)
                plan.warnings[#plan.warnings + 1] = target.name .. ": " .. request.text .. " tier " .. request.tier ..
                    " needs more weapon mastery. Max mastery for this weapon, then review again."
            elseif id and not complete[i] then
                local index
                for j, p in ipairs(actual) do if not reserved[j] and p.id == id then index = j; break end end
                if not index then for j in ipairs(actual) do if not reserved[j] then index = j; break end end end
                if index then
                    reserved[index] = true
                    local master = Core.copy(assert(MasterItems.get_item(id)))
                    master.rarity = request.tier
                    local ctx = field == "perks" and {perk_items = {master}, max_rank = Mastery.get_max_perk_rarity_unlocked_level(data.mastery)} or {trait_items = {master}}
                    local ok, op = pcall(A.operation, field == "perks" and "replace_perk" or "replace_trait", item, index, id, request.tier, ctx)
                    if ok then
                        op.kind = field == "perks" and "perk" or "blessing"
                        op.label = target.name .. ": " .. (field == "perks" and "refine perk" or "replace blessing") .. " #" .. index .. " -> " .. request.text .. " (tier " .. request.tier .. ")"
                        plan.operations[#plan.operations + 1] = op
                    else plan.warnings[#plan.warnings + 1] = target.name .. ": " .. request.text .. ": " .. tostring(op) end
                else plan.warnings[#plan.warnings + 1] = target.name .. ": no available " .. field .. " slot for " .. request.text end
            end
        end
    end
    -- Empowerment follows the game's fixed allocation, never redistributes bars.
    local stats = WeaponStats:new(item):get_comparing_stats()
    local start = tonumber(Items.expertise_level(item, true))
    local cap = Mastery.get_current_expertise_cap(data.mastery)
    if #target.stats == 5 and start and cap and cap > start then
        local function error_at(power)
            local values = Items.preview_stats_change(item, power - start, stats)
            local error, out = 0, {}
            for _, stat in ipairs(stats) do
                local name = Core.clean(Localize(stat.display_name))
                local value = values[stat.display_name] and values[stat.display_name].value
                if not value then return math.huge end
                out[#out + 1] = {name = name, value = value}
            end
            for _, requested in ipairs(target.stats) do
                local found
                for _, actual in ipairs(out) do if Core.key(actual.name) == Core.key(requested.name) then found = actual.value end end
                if not found then return math.huge end
                error = error + math.abs(found - requested.value)
            end
            return error, out
        end
        local best, best_error, predicted = start, error_at(start), nil
        local step = Items.get_expertise_multiplier()
        for power = start + step, cap, step do
            local diff, values = error_at(power)
            if diff < best_error then best, best_error, predicted = power, diff, values end
        end
        if best > start then
            local ctx = {expertise_data = {start = start, current = best, max_available = cap, max = Mastery.get_max_expertise_cap(data.mastery)}}
            local ok, op = pcall(A.operation, "upgrade_expertise", item, nil, nil, nil, ctx, {target = best, predicted = predicted})
            if ok then
                op.label = target.name .. ": empower " .. start .. " -> " .. best .. " (fixed allocation; remaining stat difference " .. best_error .. ")"
                op.kind = "empower"
                -- Matching targets perks and blessings; empowering stays an opt-in extra.
                if plan.match_build then op.enabled, op.optional = false, true end
                plan.operations[#plan.operations + 1] = op
            else plan.warnings[#plan.warnings + 1] = target.name .. ": empowerment unavailable: " .. tostring(op) end
        end
    elseif start and cap and cap <= start then
        plan.warnings[#plan.warnings + 1] = target.name .. ": no further empowerment unlocked by current mastery."
    end
    local max_cap = Mastery.get_max_expertise_cap(data.mastery)
    if #target.stats == 5 and cap and max_cap and cap < max_cap then
        A.mastery_need(plan, item, target.name, "power cap " .. cap .. "/" .. max_cap)
    end
end
-- opts.match_build plans crafting to the build's exact perks and blessings
-- (perks at IV, blessings at the tier the page describes) even when crafting
-- planning is off in Mod Options. Spending still needs its own approval.
function A.review(build, choices, apply_talents, opts)
    opts = opts or {}
    local c = A.context()
    assert(build.class == c.profile.archetype.name, A.class_mismatch(build, c.profile))
    local plan = {character = c.character, slot = c.slot, slot_label = c.slot_label, preset = Core.copy(ProfileUtils.get_profile_preset(c.slot)),
        version = Parser.talents_version(c.profile), build = build, apply_talents = apply_talents, match_build = opts.match_build or nil,
        warnings = Core.copy(build.warnings), operations = {}, selections = {}, candidates = {}, items = {}, currency_names = {}, marks = {},
        mastery_needs = {}}
    local crafting = mod:get("crafting_enabled") or opts.match_build
    plan.crafting = crafting and true or false
    plan.wallet_available, plan.prices_available = true, true
    local lang_ok, language = pcall(function() return Managers.localization:language() end)
    plan.language = lang_ok and type(language) == "string" and language or nil
    local wallet_request = A.wallet(true):catch(function(err)
        plan.wallet_available = false
        plan.warnings[#plan.warnings + 1] = "Resource balances unavailable; spending blocked: " .. tostring(err)
        return {}
    end)
    local prices_request = Promise.resolved()
    if crafting then
        prices_request = A.refresh_costs():catch(function(err)
            plan.prices_available = false
            plan.warnings[#plan.warnings + 1] = "Current crafting prices unavailable; crafting omitted: " .. tostring(err)
        end)
    end
    local last = A.last_inventory
    local inventory_request = (opts.reuse_inventory and last and last.character == c.character) and Promise.resolved(last.inv)
        or A.inventory(c.character, true):next(function(inv) A.last_inventory = {character = c.character, inv = inv}; return inv end)
    return Promise.all(inventory_request, wallet_request,
        prices_request, Managers.data_service.profiles:fetch_profile(c.character)):next(function(r)
        A.guard(plan)
        local inv, profile = r[1], r[4]
        assert(profile and profile.archetype.name == build.class, "Backend character class mismatch.")
        plan.wallet, plan.original, plan.current = r[2], {loadout = {}, nodes = Core.copy(profile.selected_nodes or {})}, {}
        for _, slot in ipairs(slots) do
            local equipped = profile.loadout[slot]; assert(equipped and equipped.gear_id, "Equipped weapon identity is unavailable.")
            plan.original.loadout[slot] = equipped.gear_id
            plan.current[slot] = A.describe(equipped)
        end
        for _, slot in ipairs(curio_slots) do
            local equipped = profile.loadout[slot]
            if equipped and equipped.gear_id then
                plan.original.loadout[slot] = equipped.gear_id
                local ok, d = pcall(A.describe_curio, equipped)
                plan.current[slot] = ok and d or {name = "Current curio"}
            end
        end
        local layout = require(profile.archetype.talent_layout_file_path)
        plan.layout = layout
        plan.nodes, plan.talent_errors, plan.talent_preview = Core.resolve_talents(build, layout, Definitions[build.class], function(def)
            return def.display_name and Localize(def.display_name) or ""
        end)
        local valid, errors, spent = Core.validate_tree(layout, plan.nodes, profile.talent_points or 0)
        for _, err in ipairs(errors) do plan.talent_errors[#plan.talent_errors + 1] = err end
        plan.talent_valid = valid and #plan.talent_errors == 0
        plan.points, plan.budget = spent, profile.talent_points or 0
        plan.talent_titles = {}
        local definitions = Definitions[build.class] or {}
        for _, n in ipairs(layout.nodes) do
            local def = definitions[n.talent]
            local ok, title = pcall(Localize, def and def.display_name or "")
            plan.talent_titles[n.widget_name] = ok and type(title) == "string" and title ~= "" and Core.clean(title) or n.talent
        end
        -- Error lines name nodes by widget id; show the player-facing title instead.
        for i, err in ipairs(plan.talent_errors) do
            plan.talent_errors[i] = err:gsub("(node_[%x%-]+)", function(name) return plan.talent_titles[name] or name end)
        end
        if not plan.talent_valid then plan.warnings[#plan.warnings + 1] = "Talent import blocked: some talents do not fit your current tree. Choose Weapons only on Overview to keep your talents." end
        -- Hive Scum Stimm Lab: its own tree and point budget (expertise points).
        local spec_path = profile.archetype.specialization_talent_layout_file_path
        if apply_talents and spec_path and #(build.stimm or {}) > 0 then
            local spec_layout = require(spec_path)
            local spec_nodes, spec_errors = Core.resolve_talents({talents = build.stimm}, spec_layout, Definitions[build.class] or {}, function(def)
                return def.display_name and Localize(def.display_name) or ""
            end)
            local spec_ok, spec_invalid, spec_spent = Core.validate_tree(spec_layout, spec_nodes, profile.expertise_points or 0)
            for _, err in ipairs(spec_invalid) do spec_errors[#spec_errors + 1] = err end
            plan.stimm_errors, plan.stimm_points, plan.stimm_budget = spec_errors, spec_spent, profile.expertise_points or 0
            if spec_ok and #spec_errors == 0 then
                plan.specialization = {layout = spec_layout, node_tiers = spec_nodes}
            else
                plan.warnings[#plan.warnings + 1] = "Stimm Lab picks don't fit your current Stimm Lab (" .. #spec_errors .. " problem(s)); your current Stimm Lab is kept."
            end
        end
        local tasks = {}
        local described = {}
        local named = {}
        local function candidates(target, slot)
            local list = {}
            for id, item in pairs(inv) do
                if allowed(item, profile, slot) then
                    named[id] = named[id] or A.describe_name(item)
                    local kind = Core.weapon_match_kind(target, named[id])
                    local d = kind and Core.copy(described[id] or A.describe(item))
                    if kind then described[id] = described[id] or Core.copy(d) end
                    if kind then
                        d.match_kind = kind
                        list[#list + 1] = {id = id, item = item, display = d, match_kind = kind,
                            score = Core.score(target, d, mod:get("stats_weight") or 1)}
                    end
                end
            end
            return list
        end
        -- Pages list melee first, but a build with a single weapon would put a
        -- ranged weapon at index 1. Use the slot where owned matches exist.
        local assigned = {}
        for i, target in ipairs(build.weapons) do
            local preferred, other = slots[i], slots[3 - i]
            assigned[i] = preferred
            if #candidates(target, preferred) == 0 and #candidates(target, other) > 0 then assigned[i] = other end
        end
        if assigned[1] and assigned[1] == assigned[2] then assigned = {slots[1], slots[2]} end
        plan.targets = {}
        for i, target in ipairs(build.weapons) do
            local slot = assigned[i]
            plan.targets[slot] = target
            local list = candidates(target, slot)
            local matched = #list > 0
            if not matched then
                -- No name match (e.g. a non-English client, or a family you don't own):
                -- every owned weapon for this slot becomes a manual choice, never automatic.
                for id, item in pairs(inv) do
                    if allowed(item, profile, slot) then
                        named[id] = named[id] or A.describe_name(item)
                        local d = Core.copy(named[id]); d.match_kind, d.stats, d.perks, d.blessings = "other", {}, {}, {}
                        -- Described in full only when picked or shown (hundreds of weapons otherwise).
                        list[#list + 1] = {id = id, item = item, display = d, match_kind = "other", lazy = true, score = 0}
                    end
                end
            end
            table.sort(list, function(x, y)
                if x.match_kind ~= y.match_kind then return x.match_kind == "exact" end
                return x.score == y.score and tostring(x.id) < tostring(y.id) or x.score < y.score
            end)
            plan.candidates[slot] = list
            local selected = matched and list[1] or nil
            local shop_choice = type(choices[slot]) == "string" and choices[slot]:match("^shop:") and choices[slot]
            if choices[slot] == false or shop_choice then selected = nil
            elseif choices[slot] then
                selected = nil; for _, entry in ipairs(list) do if entry.id == choices[slot] then selected = entry end end
                assert(selected, "Selected weapon is no longer owned, usable, or in the requested weapon family.")
            end
            if selected and selected.lazy then
                selected.display = Core.copy(A.describe(selected.item)); selected.display.match_kind = selected.match_kind; selected.lazy = nil
            end
            if selected then
                plan.selections[slot], plan.items[slot] = selected.id, selected
                local item, target_copy = selected.item, Core.copy(target)
                if selected.match_kind == "family" and opts.match_build then
                    -- Matching also switches the owned weapon to the build's mark when
                    -- its weapon mastery has unlocked it (free, like Inventory's Marks).
                    local owned_name, owned_mark = selected.display.name, selected.display.mark_name
                    tasks[#tasks + 1] = A.marks(item):next(function(marks)
                        local mark, mark_name = A.mark_for(target, marks)
                        if not mark then
                            plan.warnings[#plan.warnings + 1] = target.name .. " is not one of the marks of your " .. owned_name ..
                                " (different pattern). The owned weapon keeps its mark; pick another owned weapon with < > if you have one."
                        elseif not mark.unlocked then
                            A.mastery_need(plan, item, owned_name, tostring(mark_name) .. " (mastery level " .. tostring(mark.level) .. ")")
                            plan.warnings[#plan.warnings + 1] = owned_name .. ": " .. tostring(mark_name) .. " unlocks at weapon mastery level " ..
                                tostring(mark.level) .. ". The owned mark is kept until then."
                        elseif mark.item.name ~= item.name then
                            plan.marks[slot] = {gear_id = selected.id, id = mark.item.name, from = owned_mark, to = mark_name,
                                label = owned_name .. ": change mark to " .. tostring(mark_name)}
                        end
                    end):catch(function(err)
                        plan.warnings[#plan.warnings + 1] = owned_name .. ": mark change unavailable: " .. tostring(err)
                    end)
                elseif selected.match_kind == "family" then
                    plan.warnings[#plan.warnings + 1] = "Same-family substitute: " .. target.name .. " -> " .. selected.display.name ..
                        " (..." .. tostring(selected.id):sub(-8) .. "). The owned mark is kept; Match perks & blessings can switch it to the build's mark if mastery has unlocked it."
                end
                if not plan.stat_note then
                    plan.stat_note = true
                    plan.warnings[#plan.warnings + 1] = "Stat bars are compared, not changed: Darktide does not let mods redistribute individual stats."
                end
                -- Quotes must name the actual owned weapon that will be modified.
                target_copy.name = selected.display.name
                if crafting and plan.prices_available and plan.wallet_available then
                    tasks[#tasks + 1] = A.resource_data(item):next(function(data)
                        plan_weapon(plan, target_copy, item, data, target)
                    end):catch(function(err)
                        plan.warnings[#plan.warnings + 1] = target_copy.name .. ": crafting unavailable: " .. tostring(err)
                    end)
                end
            elseif shop_choice then
                -- planned with the shop offers below
            elseif opts.match_build and not matched and choices[slot] ~= false then
                -- Nothing of this family is owned: offer the exact weapon from Brunt's Armoury.
                local wanted = target
                tasks[#tasks + 1] = A.brunt_offers():next(function(offers)
                    local offer, master, price = A.offer_for(wanted, offers, profile, slot)
                    if not offer then
                        plan.warnings[#plan.warnings + 1] = wanted.name .. ": not owned and not sold at Brunt's Armoury for this character (check unlock level). Current weapon kept."
                        return
                    end
                    plan.operations[#plan.operations + 1] = {recipe = "purchase", kind = "buy", id = master.name, tier = 1,
                        costs = {credits = price}, extra = {slot = slot, offer_id = offer.offerId}, enabled = true,
                        label = "Buy " .. wanted.name .. " at Brunt's Armoury (grey; upgrade it with Match afterwards)"}
                    plan.purchases = plan.purchases or {}
                    plan.purchases[slot] = {name = wanted.name, price = price}
                end):catch(function(err)
                    plan.warnings[#plan.warnings + 1] = target.name .. ": Brunt's Armoury unavailable: " .. tostring(err)
                end)
            else
                plan.warnings[#plan.warnings + 1] = target.name .. ": no owned weapon matches by name; current weapon kept." ..
                    (#list > 0 and " You can pick one of your weapons with < > on the Equipment tab." or "")
            end
        end
        -- Shop copies with stat bars closer to the build than what you'd equip.
        local shop_promise
        for slot, target in pairs(plan.targets) do
            local wanted, owned = target, plan.items[slot]
            local shop_choice = type(choices[slot]) == "string" and choices[slot]:match("^shop:") and choices[slot]
            if choices[slot] ~= false and opts.shops ~= false and target.stats and #target.stats > 0 then
                shop_promise = shop_promise or A.shop_offers()
                tasks[#tasks + 1] = shop_promise:next(function(offers)
                    local owned_distance = owned and Core.stat_distance(wanted, owned.display) or math.huge
                    local best
                    for _, o in ipairs(offers) do
                        if o.described == nil then
                            local ok_d, value = pcall(A.describe, o.item)
                            o.described = ok_d and value or false
                        end
                        local ok, d = o.described ~= false, o.described and Core.copy(o.described)
                        if ok and allowed(o.item, profile, slot) and A.unlocked_for(o.item, profile) and Core.weapon_match_kind(wanted, d) then
                            local id = "shop:" .. o.shop .. ":" .. tostring(o.offer_id)
                            local distance = Core.stat_distance(wanted, d)
                            if distance + 4 <= owned_distance or id == shop_choice then
                                d.match_kind, d.shop, d.price, d.currency = "shop", o.where, o.price, o.currency
                                local list = plan.candidates[slot] or {}
                                plan.candidates[slot] = list
                                list[#list + 1] = {id = id, display = d, match_kind = "shop", shop = o, score = distance}
                                if not best or distance < best.distance then best = {o = o, d = d, distance = distance} end
                                if id == shop_choice then
                                    plan.operations[#plan.operations + 1] = {recipe = "purchase", kind = "buy", id = o.item.name, tier = 1,
                                        costs = {[o.currency] = o.price}, extra = {slot = slot, offer_id = o.offer_id, store = o.shop}, enabled = true,
                                        label = "Buy " .. d.name .. " at " .. o.where .. " (stat bars closer to the build)"}
                                    plan.purchases = plan.purchases or {}
                                    plan.purchases[slot] = {name = d.name, price = o.price, currency = o.currency, where = o.where, display = d}
                                end
                            end
                        end
                    end
                    if best and not shop_choice then
                        plan.warnings[#plan.warnings + 1] = best.o.where .. " sells " .. best.d.name .. " with stat bars closer to the build (" ..
                            best.distance .. " off" .. (owned and (", yours: " .. owned_distance) or "") .. ") for " .. best.o.price .. " " ..
                            A.currency_name(best.o.currency) .. ". Pick it with < > on the Equipment tab to buy it with this apply."
                    end
                    if shop_choice and not (plan.purchases and plan.purchases[slot]) then
                        plan.warnings[#plan.warnings + 1] = wanted.name .. ": the shop offer you picked is gone (shops rotate). Pick another weapon."
                    end
                end):catch(function(err)
                    plan.warnings[#plan.warnings + 1] = wanted.name .. ": shops unavailable: " .. tostring(err)
                end)
            end
        end
        if opts.curios ~= false then A.plan_curios(plan, build, inv, profile, choices) end
        return Promise.all(unpack(tasks))
    end):next(function()
        A.guard(plan)
        local order = {purchase = 0, unlock_blessing = 0.5, replace_perk = 1, replace_trait = 2, upgrade_item = 3, upgrade_expertise = 4}
        table.sort(plan.operations, function(a,b)
            -- Purchases come first: the bought weapon is equipped by this same apply.
            if (a.recipe == "purchase") ~= (b.recipe == "purchase") then return a.recipe == "purchase" end
            if a.gear_id ~= b.gear_id then return tostring(a.gear_id) < tostring(b.gear_id) end
            if a.recipe ~= b.recipe then return order[a.recipe] < order[b.recipe] end
            return (a.index or 0) < (b.index or 0)
        end)
        local available = Core.copy(plan.wallet)
        for _, op in ipairs(plan.operations) do
            if not Core.affordable(op.costs, available) then
                op.unavailable = "Insufficient resources for this operation."
                if op.enabled then
                    plan.warnings[#plan.warnings + 1] = op.label .. ": insufficient resources; cost " .. Core.cost_text(op.costs) .. "; remaining " .. Core.cost_text(available) .. ". It has been unchecked."
                end
                op.enabled = false
            end
            if op.enabled then for currency, cost in pairs(op.costs) do available[currency] = available[currency] - cost end end
        end
        for currency in pairs(plan.wallet or {}) do plan.currency_names[currency] = A.currency_name(currency) end
        for _, op in ipairs(plan.operations) do
            for currency in pairs(op.costs) do plan.currency_names[currency] = plan.currency_names[currency] or A.currency_name(currency) end
        end
        return plan
    end)
end
-- Brunt's Armoury catalogue: grey copies of every weapon unlocked for the
-- character. Used to buy a build weapon you don't own at all.
local unlocks_ok, Unlocks = pcall(require, "scripts/settings/weapon_unlock/weapon_unlock_settings")
local function unlocked_for(master, profile)
    if not unlocks_ok or type(Unlocks) ~= "table" then return true end
    for level, names in ipairs(Unlocks[profile.archetype.name] or {}) do
        if level <= (profile.current_level or 0) then
            for _, name in ipairs(names) do if name == master.name then return true end end
        end
    end
    return false
end
-- Shops that sell finished weapons whose rolls you can see before buying.
A.SHOPS = {{key = "brunt", where = "Brunt's Armoury", fetch = "get_credits_store"},
    {key = "melk", where = "Melk's Requisitorium", fetch = "get_marks_store"}}
local SHOP_FETCH = {goods = "get_credits_goods_store", brunt = "get_credits_store", melk = "get_marks_store"}
function A.shop_offers()
    local store = Managers.data_service.store
    local tasks = {}
    for _, shop in ipairs(A.SHOPS) do
        local s = shop
        local ok, promise = pcall(function() return store[s.fetch](store, true) end)
        if ok and type(promise) == "table" and promise.next then
            tasks[#tasks + 1] = promise:next(function(r) return {shop = s, offers = r and r.offers or {}} end)
                :catch(function() return {shop = s, offers = {}} end)
        end
    end
    if #tasks == 0 then return Promise.resolved({}) end
    return Promise.all(unpack(tasks)):next(function(results)
        local list = {}
        for _, r in ipairs(results) do
            for _, offer in ipairs(r.offers) do
                local amount = offer.price and offer.price.amount
                local price = amount and (amount.discounted_price or amount.amount)
                local choices = offer.description and offer.description.lootChoices
                local master_id = offer.description and (offer.description.id or offer.description.master_id) or (type(choices) == "table" and choices[1])
                local random = (type(choices) == "table" and #choices ~= 1) or tostring(master_id or ""):find("random", 1, true)
                    or (type(choices) == "table" and tostring(choices[1]):find("random", 1, true))
                if offer.state == "active" and offer.sku and offer.sku.category == "item_instance" and type(price) == "number" and price > 0 and amount.type and not random then
                    local ok, item = pcall(MasterItems.get_store_item_instance, offer.description)
                    if ok and item and (item.item_type == "WEAPON_MELEE" or item.item_type == "WEAPON_RANGED") then
                        list[#list + 1] = {shop = r.shop.key, where = r.shop.where, offer_id = offer.offerId, item = item, price = price, currency = amount.type}
                    end
                end
            end
        end
        return list
    end)
end
function A.brunt_offers()
    return Managers.data_service.store:get_credits_goods_store(true):next(function(store)
        assert(type(store) == "table" and type(store.offers) == "table", "Brunt's Armoury catalogue unavailable.")
        return store.offers
    end)
end
A.unlocked_for = unlocked_for
-- The active Brunt offer for exactly the build's weapon, with its Docket price.
function A.offer_for(target, offers, profile, slot)
    for _, offer in ipairs(offers or {}) do
        local choices = offer.description and offer.description.lootChoices
        local amount = offer.price and offer.price.amount
        local master = choices and #choices == 1 and MasterItems.get_item(choices[1])
        local price = amount and (amount.discounted_price or amount.amount)
        if offer.state == "active" and offer.sku and offer.sku.category == "item_instance" and master
            and amount and amount.type == "credits" and type(price) == "number" and price > 0
            and allowed(master, profile, slot) and unlocked_for(master, profile) then
            local d = {name = Core.clean(Items.display_name(master)),
                name_parts = {Items.weapon_lore_family_name(master), Items.weapon_lore_pattern_name(master), Items.weapon_lore_mark_name(master)}}
            if Core.weapon_name_matches(target, d) then return offer, master, price end
        end
    end
end
-- Buys the confirmed offer after checking it is still listed at the confirmed price.
-- Returns the new weapon's gear id from the purchase receipt.
function A.purchase(plan, op)
    A.guard(plan)
    local kind = op.extra.store or "goods"
    local store = Managers.data_service.store
    local listing = kind == "goods" and A.brunt_offers() or store[assert(SHOP_FETCH[kind], "Unknown shop.")](store, true):next(function(r)
        assert(type(r) == "table" and type(r.offers) == "table", "The shop is unavailable; nothing was bought.")
        return r.offers
    end)
    return listing:next(function(offers)
        A.guard(plan)
        local found
        for _, offer in ipairs(offers) do if offer.offerId == op.extra.offer_id and offer.state == "active" then found = offer end end
        assert(found, "The shop no longer lists this weapon (shops rotate); nothing was bought.")
        local amount = found.price and found.price.amount
        local price = amount and (amount.discounted_price or amount.amount)
        local currency, cost = next(op.costs)
        assert(amount and amount.type == currency and price == cost, "The price changed; review and approve again.")
        return Managers.data_service.store:purchase_item(found)
    end):next(function(result)
        local raw = result and result.items and result.items[1]
        assert(raw and #result.items == 1 and (raw.uuid or raw.gear_id), "The purchase receipt has no weapon; check your inventory.")
        return raw.uuid or raw.gear_id
    end)
end
-- Marks of the owned weapon's pattern, as the Inventory mark screen lists them
-- (master item + unlocked from claimed mastery level).
-- Talent tree of a build's class for the Browse preview (any class, read only).
function A.preview_tree(build)
    local Archetypes = require("scripts/settings/archetype/archetypes")
    local archetype = Archetypes and Archetypes[build.class]
    local path = archetype and archetype.talent_layout_file_path
    assert(path, "No talent tree for this class.")
    local layout = require(path)
    local definitions = Definitions[build.class] or {}
    local function title(def)
        local ok, text = pcall(Localize, def and def.display_name or "")
        return ok and type(text) == "string" and text or ""
    end
    local nodes = Core.resolve_talents(build, layout, definitions, title)
    local titles = {}
    for _, n in ipairs(layout.nodes or {}) do
        local t = title(definitions[n.talent])
        titles[n.widget_name] = t ~= "" and Core.clean(t) or n.talent
    end
    -- Your current talents (the selected loadout's), so the preview can compare.
    local mine
    local ok, c = pcall(A.context)
    if ok and c.profile.archetype.name == build.class then
        local preset = ProfileUtils.get_profile_preset(c.slot)
        mine = Core.copy(preset and preset.talents or {})
    end
    return {layout = layout, nodes = nodes, original = {nodes = mine or {}}, talent_titles = titles, mine = mine ~= nil}
end
-- A talent's in-game description (as on the talent screen), plain text; cached.
local descriptions = {}
function A.talent_description(class, talent_name)
    local key = tostring(class) .. "|" .. tostring(talent_name)
    if descriptions[key] == nil then
        local ok, text = pcall(function()
            local talent = require("scripts/settings/archetype/archetypes")[class].talents[talent_name]
            return Parser.talent_description(talent, 1, Color.ui_terminal(255, true))
        end)
        descriptions[key] = ok and type(text) == "string" and Core.clean(text) or false
    end
    return descriptions[key] or nil
end
-- Your equipped weapons, described by name (melee, ranged).
function A.current_weapons()
    local c, out = A.context(), {}
    for i, slot in ipairs(slots) do
        local item = c.profile.loadout and c.profile.loadout[slot]
        if item then out[i] = A.describe_name(item) end
    end
    return out
end
-- Weapon families this character can use, with mastery progress (read only).
function A.mastery_families()
    local UISettings = require("scripts/settings/ui/ui_settings")
    return Managers.data_service.mastery:get_all_masteries():next(function(all)
        assert(type(all) == "table", "Weapon mastery is unavailable.")
        local list = {}
        for pattern, data in pairs(Mastery.get_masteries_by_archetype(all) or {}) do
            if type(data) == "table" and data.milestones then
                local info = UISettings.weapon_patterns and UISettings.weapon_patterns[pattern] or {}
                local mark = info.marks and info.marks[1]
                local master = mark and MasterItems.get_item(mark.item)
                local name_ok, name = pcall(Localize, info.display_name)
                local unlock_ok, unlocked, level_needed = pcall(Mastery.is_mastery_unlocked, data)
                list[#list + 1] = {pattern = pattern,
                    name = (info.display_name and name_ok and type(name) == "string" and name ~= "") and name
                        or (master and Items.weapon_card_display_name(master)) or pattern,
                    kind = master and master.item_type == "WEAPON_RANGED" and "Ranged" or "Melee",
                    level = data.mastery_level or 0, max_level = Mastery.get_mastery_max_level(data),
                    remaining = Mastery.get_xp_for_max_level(data),
                    unlocked = not unlock_ok or unlocked ~= false, unlock_level = unlock_ok and level_needed or nil}
            end
        end
        table.sort(list, function(a, b) if a.kind ~= b.kind then return a.kind == "Melee" end return a.name < b.name end)
        return list
    end)
end
function A.marks(item)
    return Managers.data_service.mastery:get_mastery_by_pattern(item.parent_pattern):next(function(mastery)
        assert(type(mastery) == "table" and next(mastery), "Weapon mastery unavailable.")
        return Mastery.get_all_mastery_marks(mastery)
    end)
end
-- The mark whose full family/pattern/mark name is the build's weapon.
function A.mark_for(target, marks)
    for _, mark in ipairs(marks or {}) do
        local m = mark.item
        if m then
            local d = {name = Core.clean(Items.display_name(m)),
                name_parts = {Items.weapon_lore_family_name(m), Items.weapon_lore_pattern_name(m), Items.weapon_lore_mark_name(m)}}
            if Core.weapon_name_matches(target, d) then return mark, Core.clean(Items.weapon_lore_mark_name(m)) end
        end
    end
end
-- Same request the Inventory mark screen makes. The data service turns errors
-- into a resolved value, so success is the presence of the updated gear.
function A.switch_mark(plan, change)
    A.guard(plan)
    return Managers.data_service.mastery:switch_mark(change.gear_id, change.id):next(function(data)
        assert(type(data) == "table" and data.body and data.body.gear, "The server rejected the mark change: " .. tostring(data))
        Managers.data_service.gear:invalidate_gear_cache()
        return data
    end)
end
-- Each requested curio gets a distinct owned curio with the same blessing,
-- preferring the most matching perks, then higher rarity.
function A.plan_curios(plan, build, inv, profile, choices)
    plan.curio_targets = {}
    local used = {}
    -- A curio you chose to keep in its slot can't also go into another slot.
    for _, slot in ipairs(curio_slots) do
        local current = plan.original and plan.original.loadout[slot]
        if choices[slot] == false and current then used[current] = true end
    end
    local curio_descriptions = {}
    for i, target in ipairs(build.curios or {}) do
        local slot = curio_slots[i]
        if not slot then break end
        plan.curio_targets[slot] = target
        local list = {}
        for id, item in pairs(inv) do
            if item.item_type == "GADGET" and allowed(item, profile, slot) then
                if curio_descriptions[id] == nil then
                    local ok_d, value = pcall(A.describe_curio, item)
                    curio_descriptions[id] = ok_d and value or false
                end
                local ok, d = curio_descriptions[id] ~= false, curio_descriptions[id]
                if ok then
                    local blessing = Core.compare_properties("perks", target.blessings, d.blessings)[1]
                    if blessing and blessing.status ~= "missing" then
                        local perks = 0
                        for _, r in ipairs(Core.compare_properties("perks", target.perks, d.perks)) do
                            if r.status ~= "missing" then perks = perks + 1 end
                        end
                        d.match_kind = "curio"
                        list[#list + 1] = {id = id, item = item, display = d, match_kind = "curio", perks = perks,
                            score = perks * 10 + (item.rarity or 0)}
                    end
                end
            end
        end
        table.sort(list, function(x, y)
            if x.score ~= y.score then return x.score > y.score end
            return tostring(x.id) < tostring(y.id)
        end)
        plan.candidates[slot] = list
        local selected
        if choices[slot] == false then selected = nil
        elseif choices[slot] then
            for _, entry in ipairs(list) do if entry.id == choices[slot] and not used[entry.id] then selected = entry end end
        else
            for _, entry in ipairs(list) do if not used[entry.id] then selected = entry; break end end
        end
        if selected then
            used[selected.id] = true
            plan.selections[slot], plan.items[slot] = selected.id, selected
        elseif choices[slot] ~= false then
            plan.warnings[#plan.warnings + 1] = "Curio " .. i .. ": you own no unused curio with " .. tostring(target.blessings[1] and target.blessings[1].text) .. "; the current one stays."
        end
    end
    A.untangle_curios(plan, inv, profile)
end
-- The server refuses a loadout with one curio in two slots ("The same item
-- cannot be equipped in more than one slot"). When the build's pick is the
-- curio of a slot that keeps its curio (nothing matched there), that slot gets
-- the curio the pick replaces; without one, the pick stays where it is.
function A.untangle_curios(plan, inv, profile)
    local original = plan.original and plan.original.loadout or {}
    local index = {}
    for i, slot in ipairs(curio_slots) do index[slot] = i end
    for _ = 1, 2 * #curio_slots do
        local placed, kept, to = {}, nil, nil
        for _, slot in ipairs(curio_slots) do if plan.selections[slot] then placed[plan.selections[slot]] = slot end end
        for _, slot in ipairs(curio_slots) do
            local current = original[slot]
            if current and not plan.selections[slot] and placed[current] and placed[current] ~= slot then kept, to = slot, placed[current]; break end
        end
        if not kept then return true end
        local displaced = original[to]
        local item = displaced and not placed[displaced] and inv[displaced]
        if item and (not profile or allowed(item, profile, kept)) then
            local ok, d = pcall(A.describe_curio, item)
            local display = ok and Core.copy(d) or {name = "Curio", blessings = {}, perks = {}}
            display.match_kind = "swap"
            plan.selections[kept] = displaced
            plan.items[kept] = {id = displaced, item = item, display = display, match_kind = "swap", from = "Curio " .. index[to]}
            plan.warnings[#plan.warnings + 1] = "Curio " .. index[kept] .. ": its curio is the build's pick for curio slot " .. index[to] ..
                ", so the curio from slot " .. index[to] .. " goes here (one curio can't be equipped twice)."
        else
            plan.selections[to], plan.items[to] = nil, nil
            plan.warnings[#plan.warnings + 1] = "Curio " .. index[to] .. ": the matching curio is already equipped in curio slot " .. index[kept] .. ", so it stays there."
        end
    end
    -- Still tangled: leave every curio where it is.
    for _, slot in ipairs(curio_slots) do plan.selections[slot], plan.items[slot] = nil, nil end
    plan.warnings[#plan.warnings + 1] = "Curios: could not place the build's curios without equipping one twice; your current curios stay."
    return false
end
function A.quote_again(op, item)
    local current = A.operation(op.recipe, item, op.index, op.id, op.tier, op.context, op.extra)
    assert(Core.equal(current.costs, op.costs), "Crafting costs changed; new review and spending consent required.")
    return current
end
function A.recheck_unlock(op, data)
    if op.recipe == "replace_trait" then
        assert(A.blessing_usable(data, op.id, op.tier), "Blessing is no longer unlocked in this weapon's Mastery > Blessings.")
    elseif op.recipe == "replace_perk" then
        assert(data.mastery and data.mastery.milestones, "Current mastery unlocks unavailable.")
        local max_rank = Mastery.get_max_perk_rarity_unlocked_level(data.mastery)
        assert(op.tier <= max_rank, "Perk tier is mastery locked.")
        local rank = data.metadata.perks[op.tier] or data.metadata.perks[tostring(op.tier)]
        assert(rank and contains(rank.perks, op.id), "Perk is not available for this weapon.")
        op.context.max_rank = max_rank
    elseif op.recipe == "upgrade_expertise" then
        assert(Mastery.get_current_expertise_cap(data.mastery) >= op.extra.target, "Empowerment target is mastery locked.")
    end
end
-- Buys blessing tiers with the weapon's mastery points, the way Mastery > Blessings does.
function A.unlock_blessing(op, data)
    local check = assert(A.blessing_unlock(data, op.id, op.tier))
    if #check.tiers == 0 then return Promise.resolved() end
    assert(check.points == op.points, "Mastery point cost changed since the review; review again.")
    local list = {}
    for _, t in ipairs(check.tiers) do list[#list + 1] = {trait_name = op.id, rarity = t} end
    return Managers.data_service.mastery:purchase_traits(op.extra.pattern, list):next(function(failed)
        assert(type(failed) ~= "table" or #failed == 0, "The game refused to unlock the blessing; nothing else was changed.")
    end)
end
function A.craft(op, item)
    local current = A.quote_again(op, item)
    return Recipes[op.recipe].craft(current.ingredients, current.context)
end
-- What sits at the crafted position now: {id, tier} for perks and blessings.
function A.operation_result(op, item)
    local entries = op.recipe == "replace_perk" and item.perks or (op.recipe == "replace_trait" and item.traits)
    local p = entries and entries[op.index]
    return p and {id = p.id, tier = p.rarity} or nil
end
function A.verify_operation(op, item)
    if op.recipe == "upgrade_item" then return item.rarity == op.before.rarity + 1 end
    if op.recipe == "upgrade_expertise" then return tonumber(Items.expertise_level(item, true)) == op.extra.target end
    local entries = op.recipe == "replace_perk" and item.perks or item.traits
    local p = entries and entries[op.index]
    return p and p.id == op.id and p.rarity == op.tier
end
function A.equip(plan)
    return Managers.data_service.profiles:equip_items_in_slots(plan.character, plan.selections, {}):next(function(r)
        Items.refresh_equipped_items(); return r
    end)
end
function A.talents(plan)
    if not plan.apply_talents then return Promise.resolved() end
    return Managers.data_service.talents:set_talents_v2(A.guard(plan).player, {layout = plan.layout, node_tiers = plan.nodes}, plan.specialization)
end
function A.verify_loadout(plan)
    return Managers.data_service.profiles:fetch_profile(plan.character):next(function(profile)
        assert(profile, "Backend profile verification unavailable.")
        local expected = Core.copy(plan.original and plan.original.loadout or {})
        for slot, id in pairs(plan.selections) do expected[slot] = id end
        for slot, id in pairs(expected) do assert(profile.loadout[slot] and profile.loadout[slot].gear_id == id, "Backend equipment does not match for " .. slot) end
        if not plan.apply_talents and plan.original then
            assert(Core.equal(profile.selected_nodes or {}, plan.original.nodes), "Backend talents changed during equipment-only application.")
        end
        if plan.apply_talents then
            local actual = Parser.filter_layout_talents(profile, "talent_layout_file_path", profile.selected_nodes or {})
            for name, tier in pairs(plan.nodes) do assert(actual[name] == tier, "Backend talent verification mismatch: " .. name) end
            for name, tier in pairs(actual) do
                if tier > 0 and not plan.nodes[name] then
                    local free = false
                    for _, n in ipairs(plan.layout.nodes) do if n.widget_name == name and n.cost == 0 then free = true end end
                    assert(free, "Backend retained an unexpected paid talent: " .. name)
                end
            end
            if plan.specialization then
                local actual_spec = Parser.filter_layout_talents(profile, "specialization_talent_layout_file_path", profile.selected_nodes or {})
                assert(Core.equal(actual_spec, plan.specialization.node_tiers), "Backend specialization restoration mismatch.")
            end
        end
        return profile
    end)
end
function A.save_preset(plan, profile)
    A.guard(plan)
    for slot, id in pairs(plan.selections) do ProfileUtils.save_item_id_for_profile_preset(plan.slot, slot, id) end
    if plan.apply_talents then
        -- Merge untouched specialization nodes from the verified backend profile.
        ProfileUtils.save_talent_nodes_for_profile_preset(plan.slot, Core.copy(profile.selected_nodes), plan.version)
    end
    local saved = assert(ProfileUtils.get_profile_preset(plan.slot), "Target preset disappeared while saving.")
    for slot, id in pairs(plan.selections) do assert(saved.loadout and saved.loadout[slot] == id, "Game did not update the selected preset's equipment.") end
    if plan.apply_talents then
        local expected = {}
        for name, tier in pairs(profile.selected_nodes) do if tier > 0 then expected[name] = tier end end
        assert(Core.equal(saved.talents, expected) and saved.talents_version == plan.version, "Game did not update the selected preset's talents.")
    end
    Managers.save:queue_save()
    Items.refresh_equipped_items()
end
return A
