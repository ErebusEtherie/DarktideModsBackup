-- Store website talents in the game's normal local presets. Only an already
-- selected preset needs the same talent update used by the inventory screen.
return function(call, current_player, wake, sync_presets)
    local api = {}
    local wall = Mods.lua.os.time
    local results, completed, pending = {}, {}, nil
    local layout_keys = {"talent_layout_file_path", "specialization_talent_layout_file_path"}
    local slot_settings_path = "scripts/ui/view_elements/view_element_profile_presets/view_element_profile_presets_settings"
    local parser_path = "scripts/ui/views/talent_builder_view/utilities/talent_layout_parser"

    local function context()
        local player = current_player()
        local profile = call(player, "profile")
        local account = call(player, "account_id")
        local save = Managers.save
        if not profile or not profile.character_id or not account or call(save, "save_data_account_id") ~= account then return end
        if call(Managers.ui, "view_active", "inventory_background_view") ~= false then return end
        local saved = call(save, "character_data", profile.character_id)
        if type(saved) ~= "table" or type(saved.profile_presets) ~= "table" then return end
        return player, profile, save, saved, account
    end

    local function find_preset(presets, id)
        for _, preset in ipairs(presets) do
            if preset.id == id then return preset end
        end
    end

    local function initial_loadout(profile, saved)
        local active = find_preset(saved.profile_presets, saved.active_profile_preset_id)
        local loadout = {}
        if active and type(active.loadout) == "table" then
            for slot, id in pairs(active.loadout) do loadout[slot] = id end
        else
            for slot, item in pairs(profile.loadout or {}) do
                loadout[slot] = item.gear_id and math.is_uuid(item.gear_id) and item.gear_id or item.name
            end
        end
        return loadout
    end

    local function prepare_talents(command, profile, prior)
        local archetype = profile.archetype
        if type(archetype) ~= "table" or archetype.name ~= command.role then return nil, "class" end
        local parser = require(parser_path)
        local wanted = {}
        for _, tree in ipairs(command.trees or {}) do wanted[tree.name] = tree end
        local combined, infos, versions = {}, {}, {}
        local matched = 0
        for index, key in ipairs(layout_keys) do
            if archetype[key] then
                local layout = require(archetype[key])
                versions[#versions+1] = layout.version
                local request = wanted[layout.name]
                if request then
                    matched = matched + 1
                    if request.version ~= layout.version then return nil, "tree_version" end
                    local nodes, selected, exclusive = {}, {}, {}
                    for _, node in ipairs(layout.nodes) do nodes[node.widget_name] = node end
                    for id, selection in pairs(request.selected or {}) do
                        local node, points = nodes[id], selection.points
                        if not node or node.type == "start" or type(points) ~= "number"
                            or points % 1 ~= 0 or points < 1 or points > (node.max_points or 1) then
                            return nil, "talents"
                        end
                        local group = node.requirements and node.requirements.exclusive_group
                        if group and group ~= "" then
                            if exclusive[group] then return nil, "talents" end
                            exclusive[group] = true
                        end
                        selected[id] = points
                    end
                    local budget = index == 1 and profile.talent_points or profile.expertise_points
                    if parser.node_points_spent(layout, selected) > (budget or 0) then return nil, "points" end
                    if not parser.is_talent_selection_valid(profile, key, selected) then return nil, "talents" end
                    infos[index] = {layout=layout, node_tiers=selected}
                    for id, points in pairs(selected) do combined[id] = points end
                else
                    for _, node in ipairs(layout.nodes) do
                        combined[node.widget_name] = prior[node.widget_name]
                    end
                end
            end
        end
        if matched == 0 or matched ~= #(command.trees or {}) then return nil, "tree_version" end
        return {talents=combined, version=table.concat(versions, ":"), infos=infos}
    end

    local function finish(operation, status, reason)
        if pending ~= operation then return end
        local command = operation.command
        pending = nil
        completed[command.id] = wall()+120
        results[command.id] = {id=command.id, build=command.build, revision=command.revision, status=status, reason=reason}
        if status == "applied" then sync_presets() end
        wake()
    end

    local function apply(operation, player, profile, save, saved, account)
        local command = operation.command
        local presets = saved.profile_presets
        local preset = find_preset(presets, command.preset)
        local settings = require(slot_settings_path)
        if not preset then
            if not command.create then return finish(operation, "failed", "missing_preset") end
            if not math.is_uuid(command.preset) then return finish(operation, "failed", "game_error") end
            if #presets >= settings.max_profile_presets then return finish(operation, "failed", "slots_full") end
        end
        local prepared, reason = prepare_talents(command, profile, preset and preset.talents or profile.selected_nodes or {})
        if not prepared then return finish(operation, "failed", reason) end
        local loadout = not preset and initial_loadout(profile, saved)
        local function commit()
            if pending ~= operation then return end
            if Managers.save ~= save or call(save, "save_data_account_id") ~= account
                or call(save, "character_data", command.character) ~= saved
                or find_preset(presets, command.preset) ~= preset then
                return finish(operation, "failed", "missing_preset")
            end
            local old_talents, old_version
            if preset then
                old_talents, old_version = preset.talents, preset.talents_version
                preset.talents, preset.talents_version = prepared.talents, prepared.version
            else
                local icons = settings.optional_preset_icon_reference_keys
                presets[#presets+1] = {id=command.preset, loadout=loadout, talents=prepared.talents, talents_version=prepared.version,
                                       custom_icon_key=icons[#presets % #icons + 1]}
            end
            local ok = pcall(function() save:queue_save() end)
            if not ok then
                if preset then preset.talents, preset.talents_version = old_talents, old_version
                else table.remove(presets) end
                return finish(operation, "failed", "game_error")
            end
            finish(operation, "applied")
        end
        if preset and saved.active_profile_preset_id == command.preset then
            local talents = Managers.data_service and Managers.data_service.talents
            local promise = call(talents, "set_talents_v2", player, prepared.infos[1], prepared.infos[2])
            if not promise then return finish(operation, "failed", "game_error") end
            call(call(promise, "next", commit), "catch", function() finish(operation, "failed", "game_error") end)
        else
            commit()
        end
    end

    function api.payload()
        local now = wall()
        if pending and pending.deadline < now then finish(pending, "failed", "game_error") end
        local rows = {}
        for id, expires in pairs(completed) do
            if expires < now then completed[id], results[id] = nil, nil end
        end
        for _, row in pairs(results) do
            rows[#rows+1] = row
            if #rows == 8 then break end
        end
        local _, profile = context()
        return {ready=not pending and profile~=nil, character=profile and profile.character_id, results=rows}
    end

    function api.receive(value)
        for _, id in ipairs(value.acks or {}) do results[id] = nil end
        local command = (value.commands or {})[1]
        if pending or not command or completed[command.id] or (tonumber(command.expires) or 0) < wall() then return end
        local player, profile, save, saved, account = context()
        if not profile or profile.character_id ~= command.character then return end
        local operation = {command=command, deadline=wall()+20}
        pending = operation
        local ok = pcall(apply, operation, player, profile, save, saved, account)
        if not ok then finish(operation, "failed", "game_error") end
    end

    function api.reset()
        results, completed, pending = {}, {}, nil
    end
    return api
end
