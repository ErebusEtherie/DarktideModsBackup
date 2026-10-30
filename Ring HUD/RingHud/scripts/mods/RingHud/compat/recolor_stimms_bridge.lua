-- File: RingHud/scripts/mods/RingHud/compat/recolor_stimms_bridge.lua
local mod = get_mod("RingHud"); if not mod then return {} end

mod.recolor_stimms_bridge = mod.recolor_stimms_bridge or {}
local Bridge = mod.recolor_stimms_bridge

local _RS = nil
local function _rs()
    _RS = _RS or (get_mod and get_mod("RecolorStimms") or nil)
    return _RS
end

local function _rs_enabled(rs)
    return rs and (not rs.is_enabled or rs:is_enabled())
end

local _out_by_id = {}

function Bridge.refresh()
    _RS = get_mod and get_mod("RecolorStimms") or nil
    return Bridge.is_available()
end

function Bridge.is_available()
    local rs = _rs()
    return _rs_enabled(rs) and ((type(rs.get_stimm_argb_255) == "function") or (type(rs.get_stimm_color) == "function"))
end

function Bridge.stimm_argb255(stimm_id, fallback_argb255)
    local rs = _rs()
    if _rs_enabled(rs) and stimm_id then
        local fn255 = rs.get_stimm_argb_255
        if type(fn255) == "function" then
            local c = fn255(stimm_id) -- NOTE: dot call (no self)
            if c and c[1] then
                local out = _out_by_id[stimm_id] or {}
                _out_by_id[stimm_id] = out
                out[1], out[2], out[3], out[4] = c[1], c[2], c[3], c[4]
                return out
            end
        end
        local fn01 = rs.get_stimm_color
        if type(fn01) == "function" then
            local c01 = fn01(stimm_id) -- NOTE: dot call (no self)
            if c01 and c01[1] then
                local out = _out_by_id[stimm_id] or {}
                _out_by_id[stimm_id] = out
                out[1] = 255
                out[2] = math.floor((c01[1] or 0) * 255 + 0.5)
                out[3] = math.floor((c01[2] or 0) * 255 + 0.5)
                out[4] = math.floor((c01[3] or 0) * 255 + 0.5)
                return out
            end
        end
    end
    return fallback_argb255
end

return Bridge
