local Keybinds = {}
local mod = get_mod("smart_talent_tree_manager")

local STTM_ref = nil

function Keybinds.initialize(sttm)
    STTM_ref = sttm
    mod:info("[STTM] Keybinds: Initializing...")
    Keybinds._register_keybinds()
end

function Keybinds._register_keybinds()
    if not STTM_ref or not STTM_ref.settings then return end

    if mod.keybind then
        pcall(mod.keybind, mod, "keybind_toggle_ui", "Toggle STTM UI", function(trigger)
            Keybinds._on_toggle_ui()
        end, { "TalentTree" })

        pcall(mod.keybind, mod, "keybind_resize_increase", "Increase tree width [+]", function(trigger)
            Keybinds._on_resize(0.05)
        end, { "TalentTree" })

        pcall(mod.keybind, mod, "keybind_resize_decrease", "Decrease tree width [-]", function(trigger)
            Keybinds._on_resize(-0.05)
        end, { "TalentTree" })

        pcall(mod.keybind, mod, "keybind_resize_reset", "Reset tree width", function(trigger)
            Keybinds._on_reset_size()
        end, { "TalentTree" })
    end

    mod:info("[STTM] Keybinds: Registered keybinds")
end

function Keybinds._on_toggle_ui()
    if not STTM_ref then return end
    if STTM_ref.talent_tree_overlay and STTM_ref.talent_tree_overlay.toggle then
        STTM_ref.talent_tree_overlay.toggle()
    end
end

function Keybinds._on_resize(delta)
    if not STTM_ref or not STTM_ref.tree_resizer then return end
    local current = STTM_ref.tree_resizer.get_width_scale()
    local new = math.max(0.4, math.min(1.2, current + delta))
    STTM_ref.tree_resizer.set_width_scale(new)
    mod:echo(string.format("[STTM] Tree width: %.0f%%", new * 100))
end

function Keybinds._on_reset_size()
    if not STTM_ref or not STTM_ref.tree_resizer then return end
    STTM_ref.tree_resizer.restore()
    mod:echo("[STTM] Tree width: 100% (restored)")
end

function Keybinds._on_blitz_swap(blitz_name)
    if not STTM_ref then return end

    local build = nil
    local ok, result = pcall(STTM_ref.get_current_build, STTM_ref)
    if ok then build = result end
    if not build then
        mod:echo("[STTM] No current build loaded")
        return
    end

    local result = nil
    local ok2, r2 = pcall(STTM_ref.compute_blitz_swap, STTM_ref, build.talent_ids, blitz_name)
    if ok2 then result = r2 end
    if not result or not result.success then
        mod:echo("[STTM] Blitz swap failed: " .. tostring(result and result.error or "unknown"))
        return
    end

    local operations = {}
    for _, node_id in ipairs(result.nodes_to_remove or {}) do
        table.insert(operations, { type = "remove", node_id = node_id })
    end
    for _, node_id in ipairs(result.nodes_to_add or {}) do
        table.insert(operations, { type = "add", node_id = node_id })
    end

    local swap_result = nil
    local ok3, r3 = pcall(STTM_ref.blitz_swapper.apply_operations, STTM_ref.blitz_swapper, operations)
    if ok3 then swap_result = r3 end
    if swap_result and swap_result.success then
        mod:echo("[STTM] Blitz swapped to: " .. blitz_name)
    else
        mod:echo("[STTM] Blitz swap partially failed")
    end
end

return Keybinds