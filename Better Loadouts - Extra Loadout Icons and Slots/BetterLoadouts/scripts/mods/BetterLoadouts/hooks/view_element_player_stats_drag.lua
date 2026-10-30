-- File: scripts/mods/BetterLoadouts/hooks/view_element_player_stats_drag.lua
-- Drag the vanilla character statistics panel by its title/header.
-- Store only its displacement from the vanilla pivot, not screen pixels.

local mod = get_mod("BetterLoadouts")
local InputDevice = require("scripts/managers/input/input_device")

-- Scenegraph units. Each axis attracts independently to the vanilla pivot.
-- Wider release distance prevents jitter near the magnet while keeping
-- intentional movement away from the default position straightforward.
local SNAP_ENTER_DISTANCE = 18
local SNAP_RELEASE_DISTANCE = 32

local function _remember_stats_position(self)
    local base_x = self._bl_stats_base_x
    if not base_x then
        return
    end

    local pivot = self:scenegraph_position("entry_pivot")
    local offset = mod.stats_panel_offset
    local x = pivot[1] - base_x
    local y = pivot[2] - self._bl_stats_base_y
    if x ~= offset[1] or y ~= offset[2] then
        offset[1], offset[2] = x, y
        mod:set("stats_panel_offset", offset)
    end
end

local function _finish_drag(self)
    if not self._bl_stats_dragging then
        return false
    end

    self._bl_stats_dragging = false
    self._bl_stats_start_cursor_x = nil
    self._bl_stats_start_cursor_y = nil
    self._bl_stats_start_pivot_x = nil
    self._bl_stats_start_pivot_y = nil
    self._bl_stats_snapped_x = nil
    self._bl_stats_snapped_y = nil
    _remember_stats_position(self)
    return true
end

-- Both header bounds and cursor positions are in scenegraph-space UI units.
-- Use the instance's render scale (rather than an assumed 1080p scale).
local function _constrain_stats_header(self, delta_x, delta_y)
    local scenegraph = self._ui_scenegraph
    local header = scenegraph and scenegraph.header
    local pivot = scenegraph and scenegraph.entry_pivot
    if not header or not pivot then
        return
    end

    local world = header.world_position
    local size = header.size
    if not world or not size then
        return
    end

    local inverse_scale = 1 / (self._render_scale or RESOLUTION_LOOKUP.scale)
    local max_x = math.max(0, RESOLUTION_LOOKUP.width * inverse_scale - size[1])
    local max_y = math.max(0, RESOLUTION_LOOKUP.height * inverse_scale - size[2])
    local new_world_x = math.clamp(world[1] + delta_x, 0, max_x)
    local new_world_y = math.clamp(world[2] + delta_y, 0, max_y)
    local new_pivot_x = pivot.position[1] + new_world_x - world[1]
    local new_pivot_y = pivot.position[2] + new_world_y - world[2]

    if new_pivot_x ~= pivot.position[1] or new_pivot_y ~= pivot.position[2] then
        self:_set_scenegraph_position("entry_pivot", new_pivot_x, new_pivot_y)
    end
end

local function _handle_stats_drag(self, input_service)
    if not self._draw_stats or not self._stat_widgets or InputDevice.gamepad_active or not input_service
        or input_service:is_null_service() then
        return _finish_drag(self)
    end

    if self._bl_stats_dragging and not input_service:get("left_hold") then
        return _finish_drag(self)
    end

    local cursor = input_service:get("cursor")
    if not cursor then
        return _finish_drag(self)
    end

    local inverse_scale = 1 / (self._render_scale or RESOLUTION_LOOKUP.scale)
    local cursor_x = cursor[1] * inverse_scale
    local cursor_y = cursor[2] * inverse_scale

    if self._bl_stats_dragging then
        -- Track the *unsnapped* position from the initial cursor/pivot pair.
        -- Critically, never integrate deltas from the snapped pivot: doing so
        -- would require the mouse to jump >18 units in a single frame to escape.
        local free_x = self._bl_stats_start_pivot_x + cursor_x - self._bl_stats_start_cursor_x
        local free_y = self._bl_stats_start_pivot_y + cursor_y - self._bl_stats_start_cursor_y
        local base_x = self._bl_stats_base_x
        local base_y = self._bl_stats_base_y
        local distance_x = math.abs(free_x - base_x)
        local distance_y = math.abs(free_y - base_y)

        if self._bl_stats_snapped_x then
            if distance_x > SNAP_RELEASE_DISTANCE then
                self._bl_stats_snapped_x = false
            end
        elseif distance_x <= SNAP_ENTER_DISTANCE then
            self._bl_stats_snapped_x = true
        end

        if self._bl_stats_snapped_y then
            if distance_y > SNAP_RELEASE_DISTANCE then
                self._bl_stats_snapped_y = false
            end
        elseif distance_y <= SNAP_ENTER_DISTANCE then
            self._bl_stats_snapped_y = true
        end

        local target_x = self._bl_stats_snapped_x and base_x or free_x
        local target_y = self._bl_stats_snapped_y and base_y or free_y
        local pivot = self._ui_scenegraph and self._ui_scenegraph.entry_pivot
        if pivot then
            local current_x = pivot.position[1]
            local current_y = pivot.position[2]
            if target_x ~= current_x or target_y ~= current_y then
                _constrain_stats_header(self, target_x - current_x, target_y - current_y)
            end
        end
        return true
    end

    if not input_service:get("left_pressed") then
        return false
    end

    local header = self._ui_scenegraph and self._ui_scenegraph.header
    local world = header and header.world_position
    local size = header and header.size
    if world and size and cursor_x >= world[1] and cursor_x <= world[1] + size[1]
        and cursor_y >= world[2] and cursor_y <= world[2] + size[2] then
        local pivot = self._ui_scenegraph.entry_pivot
        if not pivot then
            return false
        end

        local pivot_x = pivot.position[1]
        local pivot_y = pivot.position[2]
        self._bl_stats_dragging = true
        self._bl_stats_start_cursor_x = cursor_x
        self._bl_stats_start_cursor_y = cursor_y
        self._bl_stats_start_pivot_x = pivot_x
        self._bl_stats_start_pivot_y = pivot_y
        self._bl_stats_snapped_x = math.abs(pivot_x - self._bl_stats_base_x) <= SNAP_ENTER_DISTANCE
        self._bl_stats_snapped_y = math.abs(pivot_y - self._bl_stats_base_y) <= SNAP_ENTER_DISTANCE
        return true
    end

    return false
end

-- The stats element is ephemeral; hooks are installed on its permanent class.
-- This avoids retaining destroyed inventory-view objects in DMF's hook registry.
mod:hook_safe(CLASS.ViewElementPlayerStats, "init", function(self)
    local pivot = self:scenegraph_position("entry_pivot")
    self._bl_stats_base_x = pivot[1]
    self._bl_stats_base_y = pivot[2]
    mod.active_stats_element = self

    local offset = mod.stats_panel_offset
    if offset[1] ~= 0 or offset[2] ~= 0 then
        self:_set_scenegraph_position("entry_pivot", pivot[1] + offset[1], pivot[2] + offset[2])
        self:_force_update_scenegraph()
        _constrain_stats_header(self, 0, 0)
    end
end)

mod:hook(CLASS.ViewElementPlayerStats, "update", function(func, self, dt, t, input_service, ...)
    -- Process movement before the vanilla update so the scenegraph is recalculated
    -- in the same frame. The header is non-interactive in vanilla, so its title
    -- is a safe drag handle without interfering with stat-category hotspots.
    local captured = _handle_stats_drag(self, input_service)
    local result = func(self, dt, t, input_service, ...)
    if captured then
        self._is_using_input = true
    end
    return result
end)

mod:hook_safe(CLASS.ViewElementPlayerStats, "show", function(self, visible)
    if visible == false then
        _finish_drag(self)
    end
end)

mod:hook(CLASS.ViewElementPlayerStats, "destroy", function(func, self, ...)
    -- Persist before vanilla destruction releases the view resources.
    _finish_drag(self)
    if mod.active_stats_element == self then
        mod.active_stats_element = nil
    end
    return func(self, ...)
end)
