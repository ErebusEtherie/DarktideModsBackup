local mod = get_mod("uptime"); if not mod then return end
local weapon_tracking = {}
local add_wielded
local finalize_weapon_tracking
local get_name
local init_slot

local function is_local_player_weapon_extension(extension)
    local player = Managers.player and Managers.player:local_player_safe(1)
    return player and extension._player == player
end

function mod:start_weapon_tracking()
    weapon_tracking = {}

    -- Manual tracking can begin after the initial wield event (e.g. Meat Grinder).
    local player = Managers.player and Managers.player:local_player_safe(1)
    local unit = player and player.player_unit
    local extension = unit and ALIVE[unit] and ScriptUnit.has_extension(unit, "weapon_system")
    local inventory = extension and extension._inventory_component
    if inventory then
        add_wielded(extension, inventory.wielded_slot, true)
    end
end

function mod:end_weapon_tracking(end_time)
    finalize_weapon_tracking(end_time)
    return weapon_tracking
end

mod:hook_safe(CLASS.PlayerUnitWeaponExtension, "on_slot_wielded", function(self, slot_name)
    if not mod:tracking_in_progress() or not is_local_player_weapon_extension(self) then
        return
    end
    add_wielded(self, slot_name, true)
end)

mod:hook_safe(CLASS.PlayerUnitWeaponExtension, "on_slot_unwielded", function(self, slot_name)
    if not mod:tracking_in_progress() or not is_local_player_weapon_extension(self) then
        return
    end
    add_wielded(self, slot_name, false)
end)

add_wielded = function(self, slot_name, equipped)
    local name = get_name(self, slot_name)
    if not name then
        return
    end
    if not weapon_tracking[name] then
        weapon_tracking[name] = init_slot(name)
    end
    local events = weapon_tracking[name].events
    local event_type = equipped and "equipped" or "unequipped"
    local last_event = events[#events]
    if not last_event or last_event.type ~= event_type then
        events[#events + 1] = {
            type = event_type,
            time = mod:now(),
        }
    end
end

finalize_weapon_tracking = function(tracking_end_time)
    for name, weapon_data in pairs(weapon_tracking) do
        local events = weapon_data.events
        if #events > 0 then
            local last_event = events[#events]
            if last_event.type == "equipped" then
                table.insert(events, {
                    type = "unequipped",
                    time = tracking_end_time
                })
            end
        end
    end
end

get_name = function(self, slot_name)
    local weapon = self._weapons and self._weapons[slot_name]
    local item = weapon and weapon.item
    if not item or not mod.items.is_weapon(item.item_type) then
        return nil
    end
    return mod.items.get_name(item)
end

init_slot = function(slot)
    return {
        name = slot,
        events = {}
    }
end
