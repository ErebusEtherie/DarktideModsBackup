local mod = get_mod("Input_Mod")

local choices = {
    "none", "disablers", "specialists", "elites", "gunners", "reapers", "shotgunners", "bosses",
    "monstrosities", "attacking_daemonhosts", "human_bosses", "crushers",
    "trappers", "hounds", "mutants", "flamers", "bombers", "snipers",
    "ragers", "maulers", "bulwarks", "pox_bursters",
}
local defaults = {
    "disablers", "gunners", "snipers", "reapers", "shotgunners",
    "specialists", "elites", "bosses", "none", "none",
}
local focus_defaults = {
    "monstrosities", "human_bosses", "crushers", "bulwarks",
    "maulers", "reapers", "disablers", "specialists",
    "snipers", "gunners", "shotgunners", "elites",
}
local function rank_rows(family, values)
    local rows = {}
    for i = 1, #values do
        local options = {}
        for _,choice in ipairs(choices) do
            options[#options+1] = {text="target_"..choice,value=choice}
        end
        rows[#rows+1] = {
            setting_id=family.."_rank_"..i,type="dropdown",
            default_value=values[i],options=options,
        }
    end
    return rows
end
local function focus_group()
    return {setting_id="focus_group",type="group",sub_widgets={
        {setting_id="focus_auto_target",type="checkbox",default_value=false},
        {setting_id="focus_manual_retry_enabled",type="checkbox",default_value=false},
        {setting_id="focus_priority_mode",type="checkbox",default_value=true,
            sub_widgets=rank_rows("focus",focus_defaults)},
    }}
end
local function companion_group(family)
    local widgets={
        {setting_id=family.."_auto_target",type="checkbox",default_value=false},
        {setting_id=family.."_priority_mode",type="checkbox",default_value=false,
            sub_widgets=rank_rows(family,defaults)},
        {setting_id=family.."_ignore_bursters",type="checkbox",default_value=family~="dog"},
    }
    table.insert(widgets,2,{setting_id=family.."_manual_retry_enabled",type="checkbox",default_value=family~="dog"})
    return {setting_id=family.."_companion_group",type="group",sub_widgets=widgets}
end

local data = {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
    options = { widgets = {
        {setting_id="startup_group",type="group",sub_widgets={
            {setting_id="auto_login_enabled",type="checkbox",default_value=false},
            {setting_id="auto_rejoin_enabled",type="checkbox",default_value=false},
        }},
        {setting_id="autojog_group",type="group",sub_widgets={
            {setting_id="autojog_enabled",type="checkbox",default_value=false},
            {setting_id="autojog_key",type="keybind",default_value={},keybind_global=false,
                keybind_trigger="pressed",keybind_type="function_call",function_name="toggle_autojog"},
        }},
        {setting_id="mourningstar_always_run_group",type="group",sub_widgets={
            {setting_id="mourningstar_always_run_enabled",type="checkbox",default_value=false},
        }},
        {setting_id="autorun_group",type="group",sub_widgets={
            {setting_id="autorun_enabled",type="checkbox",default_value=false},
            {setting_id="autorun_key",type="keybind",default_value={},keybind_global=false,
                keybind_trigger="pressed",keybind_type="function_call",function_name="toggle_autorun"},
        }},
        {setting_id="always_run_group",type="group",sub_widgets={
            {setting_id="always_run_enabled",type="checkbox",default_value=false},
            {setting_id="sprint_key_walks",type="checkbox",default_value=false},
            {setting_id="always_run_key",type="keybind",default_value={},keybind_global=false,
                keybind_trigger="pressed",keybind_type="function_call",function_name="toggle_always_run"},
        }},
        {setting_id="slide_group",type="group",sub_widgets={
            {setting_id="slide_enabled",type="checkbox",default_value=false},
            {setting_id="slide_require_sprint",type="checkbox",default_value=false},
            {setting_id="slide_keybind_only",type="checkbox",default_value=false},
            {setting_id="slide_hold_key",type="keybind",default_value={},keybind_global=false,
                keybind_trigger="held",keybind_type="function_call",function_name="hold_slide_movement"},
            {setting_id="slide_toggle_key",type="keybind",default_value={},keybind_global=false,
                keybind_trigger="pressed",keybind_type="function_call",function_name="toggle_slide_movement"},
            {setting_id="slide_sideways",type="checkbox",default_value=true,sub_widgets={
                {setting_id="slide_sideways_delay",type="numeric",default_value=0,range={0,0.4},step_size_value=.05,decimals_number=2,unit_text="seconds_unit"},
                {setting_id="slide_sideways_hold",type="numeric",default_value=0,range={0,1},step_size_value=.05,decimals_number=2,unit_text="seconds_unit"},
            }},
            {setting_id="slide_backwards",type="checkbox",default_value=true,sub_widgets={
                {setting_id="slide_backwards_delay",type="numeric",default_value=0,range={0,0.4},step_size_value=.05,decimals_number=2,unit_text="seconds_unit"},
                {setting_id="slide_backwards_hold",type="numeric",default_value=0,range={0,1},step_size_value=.05,decimals_number=2,unit_text="seconds_unit"},
            }},
            {setting_id="slide_repeat",type="checkbox",default_value=true,sub_widgets={
                {setting_id="slide_repeat_interval",type="numeric",default_value=0.15,range={0.15,2},step_size_value=.05,decimals_number=2,unit_text="seconds_unit"},
            }},
            {setting_id="slide_stop_obstruction",type="checkbox",default_value=true},
        }},
        {setting_id="swing_group",type="group",sub_widgets={
            {setting_id="auto_swing_enabled",type="checkbox",default_value=false},
            {setting_id="auto_swing_key",type="keybind",default_value={},keybind_global=false,
                keybind_trigger="pressed",keybind_type="function_call",function_name="toggle_auto_swing"},
            {setting_id="swing_gauntlet",type="checkbox",default_value=true},
            {setting_id="swing_stop_block",type="checkbox",default_value=true},
        }},
        {setting_id="shoot_group",type="group",sub_widgets={
            {setting_id="auto_fire_enabled",type="checkbox",default_value=false},
            {setting_id="auto_fire_key",type="keybind",default_value={},keybind_global=false,
                keybind_trigger="pressed",keybind_type="function_call",function_name="toggle_auto_fire"},
            {setting_id="shoot_guns",type="checkbox",default_value=true},
            {setting_id="shoot_staff_primary",type="checkbox",default_value=true},
            {setting_id="shoot_assail",type="checkbox",default_value=true},
            {setting_id="shoot_brain_burst",type="checkbox",default_value=true},
        }},
        {setting_id="plasma_group",type="group",sub_widgets={
            {setting_id="plasma_heat_protection",type="checkbox",default_value=true},
            {setting_id="plasma_auto_charge",type="checkbox",default_value=true},
            {setting_id="plasma_charge_percent",type="numeric",default_value=100,range={0,100},
                step_size_value=1,decimals_number=0,unit_text="percent_unit"},
        }},
        {setting_id="staff_group",type="group",sub_widgets={
            {setting_id="staff_auto_charge",type="checkbox",default_value=true},
            {setting_id="staff_charge_percent",type="numeric",default_value=100,range={0,100},
                step_size_value=1,decimals_number=0,unit_text="percent_unit"},
        }},
        {setting_id="peril_group",type="group",sub_widgets={
            {setting_id="staff_peril_protection",type="checkbox",default_value=true},
            {setting_id="peril_early_fire",type="checkbox",default_value=true},
            {setting_id="peril_auto_quell",type="checkbox",default_value=true},
            {setting_id="peril_extra_quell_seconds",type="numeric",default_value=0,range={0,3},
                step_size_value=.1,decimals_number=1,unit_text="seconds_unit"},
        }},
        {setting_id="auto_ability_group",type="group",sub_widgets={
            {setting_id="auto_ability_toggle_key",type="keybind",default_value={},keybind_global=false,
                keybind_trigger="pressed",keybind_type="function_call",function_name="toggle_auto_ability"},
            {setting_id="auto_ability_enabled",type="checkbox",default_value=false,sub_widgets={
                {setting_id="auto_ability_active",type="checkbox",default_value=false},
                {setting_id="auto_ability_delay_seconds",type="numeric",default_value=0,range={0,10},
                    step_size_value=.1,decimals_number=1,unit_text="seconds_unit"},
            }},
        }},
        {setting_id="auto_weapon_special_group",type="group",sub_widgets={
            {setting_id="auto_weapon_special_enabled",type="checkbox",default_value=false},
        }},
        {setting_id="priority_group",type="group",sub_widgets={
            {setting_id="priority_enabled",type="checkbox",default_value=true},
            {setting_id="priority_special",type="checkbox",default_value=true},
            {setting_id="priority_ability",type="checkbox",default_value=true},
            {setting_id="priority_blitz",type="checkbox",default_value=true},
            {setting_id="priority_swap",type="checkbox",default_value=true},
            {setting_id="priority_block_tap",type="checkbox",default_value=true},
        }},
        companion_group("dog"),
        {setting_id="daemonhost_look_group",type="group",sub_widgets={
            {setting_id="daemonhost_auto_look",type="checkbox",default_value=true},
        }},
        {setting_id="dog_remote_group",type="group",sub_widgets={
            {setting_id="dog_auto_remote",type="checkbox",default_value=false},
        }},
        companion_group("skull"),
        focus_group(),
        {setting_id="weapon_diagnostics_group",type="group",sub_widgets={
            {setting_id="weapon_diagnostics_enabled",type="checkbox",default_value=false},
            {setting_id="weapon_diagnostics_all",type="checkbox",default_value=false},
        }},
    } },
}

-- Native DMF parent controls hide their children without changing saved values.
local function find(rows, id)
    for i, row in ipairs(rows) do
        if row.setting_id == id then return row, i end
    end
end
local function collapse(rows, master_id, child_ids)
    local master = assert(find(rows, master_id), master_id)
    master.sub_widgets = master.sub_widgets or {}
    for _, id in ipairs(child_ids) do
        local child, index = find(rows, id)
        assert(child, id)
        table.remove(rows, index)
        master.sub_widgets[#master.sub_widgets + 1] = child
    end
end
local function collapse_group(group_id, master_id)
    local group = assert(find(data.options.widgets, group_id), group_id)
    local ids = {}
    for _, row in ipairs(group.sub_widgets) do
        if row.setting_id ~= master_id then ids[#ids + 1] = row.setting_id end
    end
    collapse(group.sub_widgets, master_id, ids)
end

local rows = data.options.widgets
local shoot = assert(find(rows, "shoot_group"))
local plasma = assert(find(rows, "plasma_group"))
local staff = assert(find(rows, "staff_group"))
local peril = assert(find(rows, "peril_group"))
for _, id in ipairs({"plasma_group", "staff_group", "peril_group"}) do
    local group, index = find(rows, id)
    table.remove(rows, index)
    shoot.sub_widgets[#shoot.sub_widgets + 1] = group
end
collapse_group("autojog_group", "autojog_enabled")
collapse_group("autorun_group", "autorun_enabled")
collapse_group("always_run_group", "always_run_enabled")
collapse_group("slide_group", "slide_enabled")
local slide = find(rows, "slide_group").sub_widgets[1].sub_widgets
collapse(slide, "slide_keybind_only", {"slide_hold_key", "slide_toggle_key"})
collapse_group("swing_group", "auto_swing_enabled")
collapse_group("shoot_group", "auto_fire_enabled")
collapse(plasma.sub_widgets,
    "plasma_auto_charge", {"plasma_charge_percent"})
collapse(staff.sub_widgets,
    "staff_auto_charge", {"staff_charge_percent"})
collapse(peril.sub_widgets,
    "staff_peril_protection", {"peril_early_fire", "peril_auto_quell", "peril_extra_quell_seconds"})
collapse_group("priority_group", "priority_enabled")
collapse_group("dog_companion_group", "dog_auto_target")
collapse_group("skull_companion_group", "skull_auto_target")
collapse_group("focus_group", "focus_auto_target")
collapse_group("weapon_diagnostics_group", "weapon_diagnostics_enabled")
local ability = find(rows, "auto_ability_group").sub_widgets
collapse(ability, "auto_ability_enabled", {"auto_ability_toggle_key"})
local ability_children = find(ability, "auto_ability_enabled").sub_widgets
collapse(ability_children, "auto_ability_active", {"auto_ability_delay_seconds"})
local protection = find(peril.sub_widgets, "staff_peril_protection")
collapse(protection.sub_widgets, "peril_auto_quell", {"peril_extra_quell_seconds"})
return data
