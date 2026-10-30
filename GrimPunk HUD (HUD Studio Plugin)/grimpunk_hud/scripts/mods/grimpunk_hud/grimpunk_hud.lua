local mod = get_mod("grimpunk_hud")

local find_buff = function(find_buff_name)
    local player = Managers.player and Managers.player:local_player(1)
    local unit = player and player.player_unit

    --"No player unit" and "No buff extension" warnings disabled, since those cases will return nil anyway and the difference is irrelevant in most cases.
    -- if not unit then 
    --     mod:echo("[UG]Error: No player unit")
    -- end
    local buff_ext = ScriptUnit.has_extension(unit, "buff_system")
    local found_buff = nil
    if buff_ext then
        local buffs = buff_ext:buffs()
        for i = 1, #buffs do
            local buff = buffs[i]
            local name = buff:template_name()
            if string.find(name, find_buff_name) then
                found_buff = buff
                --mod:echo("[GU]" ..find_buff_name .."found")
            end
        end
        -- if not found then
        --     mod:echo("[Grimpunk HUD]" ..find_buff_name .."not found")
        -- end
    else
        --mod:echo("[Grimpunk HUD]Error: No buff extension available")
    end
    return found_buff
end

--======= API - Public functions =======
mod.is_buff_active = function(find_buff_name)
    local found = false
    if find_buff(find_buff_name) then
        found = true
    end
    return found
end

mod.buff_stacks = function(find_buff_name)
    local stacks = 0
    local buff = find_buff(find_buff_name)
    if buff then
        stacks = buff:visual_stack_count()
    end
    return stacks
end


-- This mod's blocks, exported from HUD Studio. The list is regenerated on every export.
-- Keep this at the end of the script: it wraps the on_all_mods_loaded set above it.
local on_all_mods_loaded = mod.on_all_mods_loaded
mod.on_all_mods_loaded = function(...)
    if on_all_mods_loaded then
        on_all_mods_loaded(...)
    end
    local hud_studio = get_mod("hud_studio")
    local blocks = hud_studio and hud_studio.register_blocks and mod:io_dofile("grimpunk_hud/hud_studio_blocks/hud_studio_blocks")
    if blocks then
        hud_studio.register_blocks(mod, blocks)
    end
end
