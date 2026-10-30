-- File: RingHud/scripts/mods/RingHud/team/name_cache.lua
local mod = get_mod("RingHud"); if not mod then return {} end

-- Unified composer (WRU → TL parity, RingHud fallback)
local Name = mod:io_dofile("RingHud/scripts/mods/RingHud/team/team_names")
local U    = mod:io_dofile("RingHud/scripts/mods/RingHud/systems/utils")

----------------------------------------------------------------
-- Time helper (UI time preferred, then gameplay, then os.clock)
----------------------------------------------------------------
local function _now()
    local MT, TT = Managers and Managers.time, (Managers and Managers.time and Managers.time.time)
    if MT and TT then
        return (MT:time("ui") or MT:time("gameplay") or os.clock())
    end
    return os.clock()
end

----------------------------------------------------------------
-- Small utilities (no pcalls; guard by type checks)
----------------------------------------------------------------
local function _safe_profile(player)
    if not player or player.__deleted then return nil end
    if type(player.profile) == "function" then
        return player:profile()
    end
    return rawget(player, "profile")
end

----------------------------------------------------------------
-- Cache object (used only for refresh cadence + memoization)
--
-- _data[player][sub_key] = { text, first_seen_t, tint, profile }
--   • Outer table is weak-keyed by the player object, so departed players are collected.
--   • sub_key is the context string ("docked"/"floating"), or prefix .. "|" .. context when a prefix is given.
--   • Character/slot changes are caught by the profile-pointer and tint checks below.
----------------------------------------------------------------
mod.name_cache       = mod.name_cache or {}
mod.name_cache._data = setmetatable({}, { __mode = "k" })

----------------------------------------------------------------
-- Public: clear everything (e.g., on game mode init / roster change)
----------------------------------------------------------------
function mod.name_cache:invalidate_all()
    self._data = setmetatable({}, { __mode = "k" })
end

function mod.name_cache:invalidate_for_player(player)
    if not player then return end
    self._data[player] = nil
end

----------------------------------------------------------------
-- Build (or refresh) the composed text for a player.
-- Returns the composed WRU→TL string (or RingHud fallback). Never throws.
-- NOTE: Composition is delegated to Name.compose to ensure 1:1 parity.
----------------------------------------------------------------
function mod.name_cache:compose_team_name(player, slot_tint_argb255, optional_prefix, context_or_opts)
    if not player then
        return "?"
    end

    local now = _now()

    -- Context string for keying (docked vs floating create distinct entries)
    local ctx_str = ""
    if type(context_or_opts) == "string" then
        ctx_str = context_or_opts
    elseif type(context_or_opts) == "table" and context_or_opts.context then
        ctx_str = tostring(context_or_opts.context)
    end

    local sub_key = optional_prefix and (tostring(optional_prefix) .. "|" .. ctx_str) or ctx_str

    local by_ctx  = self._data[player]
    if not by_ctx then
        by_ctx = {}
        self._data[player] = by_ctx
    end

    local rec          = by_ctx[sub_key]
    local prof         = _safe_profile(player)

    -- Refresh only if missing, within the 2-second join window, tint changed, or profile pointer changed
    local need_refresh = false
    if not rec then
        need_refresh = true
    else
        -- Sync window: Keep updating for the first 2 seconds to catch late network data (True Level)
        if now < ((rec.first_seen_t or 0) + 2.0) then
            need_refresh = true
        elseif not U.colors_equal(rec.tint, slot_tint_argb255) then
            need_refresh = true
        elseif rec.profile ~= prof then
            need_refresh = true
            -- New character on the same player object: reopen the late-data window.
            rec.first_seen_t = now
        end
    end

    if not need_refresh and rec and rec.text then
        return rec.text
    end

    -- Delegate to the unified composer (no seeded_text here so it recomputes)
    local composed = Name and Name.compose and
        Name.compose(player, prof, slot_tint_argb255, nil, optional_prefix, context_or_opts) or "?"

    if not rec then
        -- Initial creation (allocates a new table once per player/context)
        rec = {
            text         = tostring(composed or "?"),
            first_seen_t = now,
            tint         = slot_tint_argb255 and
                { slot_tint_argb255[1], slot_tint_argb255[2], slot_tint_argb255[3], slot_tint_argb255[4] } or nil,
            profile      = prof,
        }
        by_ctx[sub_key] = rec
    else
        rec.text    = tostring(composed or "?")
        rec.profile = prof
        if slot_tint_argb255 then
            if not rec.tint then rec.tint = {} end
            rec.tint[1], rec.tint[2], rec.tint[3], rec.tint[4] = slot_tint_argb255[1], slot_tint_argb255[2],
                slot_tint_argb255[3], slot_tint_argb255[4]
        else
            rec.tint = nil
        end
    end

    return rec.text
end

return mod.name_cache
