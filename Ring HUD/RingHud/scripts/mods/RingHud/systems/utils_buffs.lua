-- File: RingHud/scripts/mods/RingHud/systems/utils_buffs.lua
-- Buff helpers: template names, stack counts and proc cooldown fractions.
-- Part of mod.utils (see systems/utils.lua): writes into the same shared table, so every module's
-- `local U = mod:io_dofile(".../utils")` reaches these helpers unchanged. Loaded once, by RingHud.lua.
-- [Performance] Neutral: helpers moved unchanged from utils.lua; no per-frame cost added.
local mod = get_mod("RingHud"); if not mod then return {} end

local FixedFrame   = require("scripts/utilities/fixed_frame")
mod.utils          = mod.utils or {}
local RingHudUtils = mod.utils

--------------------------------------------------------------------------------
-- Buff helpers
--------------------------------------------------------------------------------

-- Safer than the common “tmpl.name or buff:template_name()” pattern, because some
-- buff instances expose `template_name` as a string field, not a callable method.
function mod.buff_template_name(buff_instance)
    if not buff_instance then
        return nil
    end

    local stored = type(buff_instance) == "table" and rawget(buff_instance, "_template")
    local stored_name = type(stored) == "table" and stored.name
    if stored_name then
        return stored_name
    end

    if buff_instance.template and type(buff_instance.template) == "function" then
        local tmpl = buff_instance:template()
        local name = tmpl and tmpl.name
        if name then
            return name
        end
    end

    if buff_instance.template_name and type(buff_instance.template_name) == "function" then
        return buff_instance:template_name()
    end

    return buff_instance._template_name or buff_instance.template_name
end

function mod.buff_stack_count(buff_instance)
    if not buff_instance then
        return 0
    end

    if buff_instance.stack_count and type(buff_instance.stack_count) == "function" then
        local sc = buff_instance:stack_count()
        return sc or 0
    end

    if buff_instance.visual_stack_count and type(buff_instance.visual_stack_count) == "function" then
        local sc = buff_instance:visual_stack_count()
        return sc or 0
    end

    local ctx = buff_instance._template_context
    if ctx then
        local sc = ctx.stack_count or ctx.visual_stack_count
        return sc or 0
    end

    return 0
end

function mod.get_buff_stack_count(buff_extension, buff_names)
    if not buff_extension or not buff_names then
        return 0, false
    end

    local buffs = (buff_extension.buffs and buff_extension:buffs()) or nil
    if buffs then
        for i = 1, #buffs do
            local buff = buffs[i]
            local template = (buff and buff.template and type(buff.template) == "function") and buff:template() or nil
            local name = (template and template.name) or mod.buff_template_name(buff)

            if name and buff_names[name] then
                return mod.buff_stack_count(buff), true
            end
        end
    end

    local by_index = buff_extension._buffs_by_index or buff_extension._buffs
    if by_index then
        for _, buff in pairs(by_index) do
            local name = mod.buff_template_name(buff)
            if name and buff_names[name] then
                return mod.buff_stack_count(buff), true
            end
        end
    end

    return 0, false
end

--------------------------------------------------------------------------------
-- Cached buff lookups (per-frame callers)
--------------------------------------------------------------------------------

-- Returns a finder for buff instances whose template name is a key of `names`.
--   finder(buff_ext, t) -> found_array, count
-- A full scan of the buff list runs at most once every `interval` seconds (default 0.1).
-- Between scans each cached match is re-validated with one table lookup, and a removed
-- match forces an immediate re-scan, so a cached instance is never read after it has gone.
-- A buff that newly appears is picked up by the next scan (at most `interval` seconds later).
-- The returned array is reused: read it before the next call to the same finder.
function mod.make_buff_finder(names, interval)
    interval                 = interval or 0.1

    local found, keys        = {}, {}
    local count              = 0
    local cached_ext         = nil
    local cached_list        = nil
    local next_t             = 0
    local buff_template_name = mod.buff_template_name

    local function clear()
        for i = 1, count do
            found[i], keys[i] = nil, nil
        end
        count = 0
    end

    return function(buff_ext, t)
        local list = buff_ext and (buff_ext._buffs_by_index or buff_ext._buffs)

        if not list then
            clear()
            cached_ext, cached_list = nil, nil
            return found, 0
        end

        t = t or 0

        -- Reuse the cached result while it is fresh, for the same extension and list,
        -- and while every cached match is still at its key. A clock that moved backwards
        -- (new mission) also forces a scan.
        local fresh = buff_ext == cached_ext and list == cached_list
            and t < next_t and t >= next_t - interval

        if fresh then
            for i = 1, count do
                if list[keys[i]] ~= found[i] then
                    fresh = false
                    break
                end
            end
        end

        if fresh then
            return found, count
        end

        clear()
        cached_ext, cached_list, next_t = buff_ext, list, t + interval

        for key, buff in pairs(list) do
            local name = buff_template_name(buff)
            if name and names[name] then
                count        = count + 1
                found[count] = buff
                keys[count]  = key
            end
        end

        return found, count
    end
end

-- Returns a reader for the stack count of the first buff whose template name is a key of `names`.
--   reader(buff_ext, t) -> stacks, has_buff
-- Stacking buffs are read straight from buff_ext._stacking_buffs (one lookup per name); other buffs
-- go through a cached finder, so stacks stay live every call and only discovery is throttled.
function mod.make_buff_stack_reader(names, interval)
    local finder     = mod.make_buff_finder(names, interval)
    local name_list  = {}
    local name_count = 0

    for name in pairs(names) do
        name_count            = name_count + 1
        name_list[name_count] = name
    end

    return function(buff_ext, t)
        if not buff_ext then
            return 0, false
        end

        local stacking = buff_ext._stacking_buffs
        if stacking then
            for i = 1, name_count do
                local buff = stacking[name_list[i]]
                if buff then
                    return mod.buff_stack_count(buff), true
                end
            end
        end

        local found, count = finder(buff_ext, t)
        if count > 0 then
            return mod.buff_stack_count(found[1]), true
        end

        return 0, false
    end
end

local function _read_proc_next_allowed_t(buff_instance)
    if not buff_instance then
        return nil
    end

    -- Common direct fields (varies by buff class)
    local v =
        buff_instance._next_allowed_proc_t
        or buff_instance._next_proc_allowed_t
        or buff_instance._next_proc_t
        or buff_instance._cooldown_end_t
        or buff_instance._cooldown_end_time
        or buff_instance._cooldown_t

    if type(v) == "number" then
        return v
    end

    -- Many proc setups stash timing in template_data.
    local td = buff_instance._template_data or buff_instance.template_data
    if td then
        v =
            td.next_proc_allowed_t
            or td.next_allowed_proc_t
            or td.next_proc_t
            or td.next_proc_time
            or td.cooldown_end_t
            or td.cooldown_end_time

        if type(v) == "number" then
            return v
        end
    end

    return nil
end

local function _read_cooldown_duration(template, buff_instance)
    local cd = 0

    if template then
        cd =
            template.cooldown_duration
            or template.cooldown
            or template.cooldown_time
            or template.proc_cooldown_duration
    end

    -- Some implementations may mirror these onto template_data.
    if (tonumber(cd) or 0) <= 0 and buff_instance then
        local td = buff_instance._template_data or buff_instance.template_data
        if td then
            cd =
                td.cooldown_duration
                or td.cooldown
                or td.cooldown_time
                or td.proc_cooldown_duration
        end
    end

    cd = tonumber(cd) or 0
    if cd < 0 then cd = 0 end
    return cd
end

local function _now_time_pair()
    local t_fixed = (FixedFrame and FixedFrame.get_latest_fixed_time and FixedFrame.get_latest_fixed_time()) or 0
    local t_game  = (Managers.time and Managers.time.time and Managers.time:time("gameplay")) or t_fixed
    return t_fixed or 0, t_game or 0
end

local function _pick_remaining(next_allowed_t, cd_dur, t_fixed, t_game)
    if not next_allowed_t or next_allowed_t <= 0 or cd_dur <= 0 then
        return 0
    end

    local rem_fixed = next_allowed_t - t_fixed
    local rem_game  = next_allowed_t - t_game

    -- Prefer whichever looks like a real “remaining cooldown” value.
    local function ok(r)
        return type(r) == "number" and r > 0 and r <= (cd_dur + 0.25)
    end

    if ok(rem_fixed) then
        return rem_fixed
    end
    if ok(rem_game) then
        return rem_game
    end

    -- Fallback: pick the smallest positive remainder (least wrong).
    local best = nil
    if rem_fixed > 0 then best = rem_fixed end
    if rem_game > 0 then
        best = (best == nil) and rem_game or math.min(best, rem_game)
    end

    return best or 0
end

function mod.get_buff_cooldown_fraction(buff_extension, buff_names)
    if not buff_extension or not buff_names then
        return 0, false
    end

    -- Collect from both public + internal lists (zealot/broker procs can land in either).
    local candidates = {}

    local buffs = (buff_extension.buffs and buff_extension:buffs()) or nil
    if buffs then
        for i = 1, #buffs do
            candidates[#candidates + 1] = buffs[i]
        end
    end

    local by_index = buff_extension._buffs_by_index or buff_extension._buffs
    if by_index then
        for _, b in pairs(by_index) do
            candidates[#candidates + 1] = b
        end
    end

    if #candidates == 0 then
        return 0, false
    end

    local t_fixed, t_game = _now_time_pair()

    -- IMPORTANT: don’t early-return on a match that lacks client-side timing;
    -- duplicates across lists can exist, and one may contain the fields we need.
    local any_match = false
    local best_frac = 0

    for i = 1, #candidates do
        local buff = candidates[i]
        if buff then
            local template = (buff.template and type(buff.template) == "function") and buff:template() or nil
            local name = (template and template.name) or mod.buff_template_name(buff)

            if name and buff_names[name] then
                any_match = true

                local cd_dur = _read_cooldown_duration(template, buff)
                if cd_dur > 0 then
                    local next_allowed = _read_proc_next_allowed_t(buff)
                    if next_allowed and next_allowed > 0 then
                        local remaining = _pick_remaining(next_allowed, cd_dur, t_fixed, t_game)
                        if remaining > 0 then
                            local frac = math.clamp(remaining / cd_dur, 0, 1)
                            if frac > best_frac then
                                best_frac = frac
                            end
                        end
                    end
                end
            end
        end
    end

    if best_frac > 0 then
        return best_frac, true
    end

    -- If we matched the buff but can’t read a positive remaining cooldown,
    -- treat as “not active” (either ready, or client doesn’t expose timing).
    if any_match then
        return 0, false
    end

    return 0, false
end

-- Convenience aliases (so callers using `local U = io_dofile(utils)` can still access them)
RingHudUtils.buff_template_name         = mod.buff_template_name
RingHudUtils.buff_stack_count           = mod.buff_stack_count
RingHudUtils.get_buff_stack_count       = mod.get_buff_stack_count
RingHudUtils.get_buff_cooldown_fraction = mod.get_buff_cooldown_fraction
RingHudUtils.make_buff_finder           = mod.make_buff_finder
RingHudUtils.make_buff_stack_reader     = mod.make_buff_stack_reader

return RingHudUtils
