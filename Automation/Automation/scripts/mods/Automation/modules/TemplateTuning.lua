local SpecialRulesSettings = require("scripts/settings/ability/special_rules_settings")
local FixedFrame = require("scripts/utilities/fixed_frame")

local TemplateTuning = {}
TemplateTuning.__index = TemplateTuning

local NATIVE_SPREAD_RADIUS = 5
local WARP_FIRE = "warp_fire"
local NIL_VALUE = {}
local CHAIN_SETTING_KEYS = {
	"max_angle",
	"close_max_angle",
	"vertical_max_angle",
	"max_jumps",
	"max_targets",
	"radius",
	"max_targets_at_time",
	"max_jumps_at_time",
}

local function copy_settings(settings)
	local original = {}

	for index = 1, #CHAIN_SETTING_KEYS do
		local key = CHAIN_SETTING_KEYS[index]
		local value = settings[key]

		original[key] = value == nil and NIL_VALUE or value
	end

	return original
end

local function restore_settings(settings, original)
	for index = 1, #CHAIN_SETTING_KEYS do
		local key = CHAIN_SETTING_KEYS[index]
		local value = original[key]

		if value == NIL_VALUE then
			settings[key] = nil
		else
			settings[key] = value
		end
	end
end

local function valid_warpfire_target(target_unit)
	if not target_unit or not HEALTH_ALIVE[target_unit] then
		return false
	end

	local unit_data = ScriptUnit.has_extension(target_unit, "unit_data_system")
	local ok, breed = pcall(function()
		return unit_data and unit_data:breed()
	end)

	if not ok or not breed or breed.is_untargetable then
		return false
	end

	if not breed.tags or not breed.tags.witch then
		return true
	end

	local blackboard = BLACKBOARDS and BLACKBOARDS[target_unit]
	local perception = blackboard and blackboard.perception

	return perception and perception.aggro_state == "aggroed"
end

function TemplateTuning:new(mod)
	return setmetatable({
		_mod = mod,
		_smite_template = nil,
		_smite_originals = setmetatable({}, { __mode = "k" }),
		_warp_fire_hooked = setmetatable({}, { __mode = "k" }),
		_talent_settings = nil,
		_talent_originals = setmetatable({}, { __mode = "k" }),
		_broadphase_results = {},
		_spread_targets = {},
        soulblaze_stats = {status="not_observed",eligible=0,requested=0,confirmed=0},
	}, self)
end

function TemplateTuning:_remember(settings)
	if settings and not self._smite_originals[settings] then
		self._smite_originals[settings] = copy_settings(settings)
	end
end

function TemplateTuning:_tune_chain_settings(settings)
	if not settings then
		return
	end

	self:_remember(settings)

	settings.max_angle = math.pi
	settings.close_max_angle = math.pi
	settings.vertical_max_angle = math.pi
	settings.radius = self._mod.settings.smite_radius
	settings.max_jumps = self._mod.settings.smite_jumps
	settings.max_targets = 3
	settings.max_targets_at_time = {
		{ num_targets = 3, t = 0 },
	}
	settings.max_jumps_at_time = {
		{ num_jumps = self._mod.settings.smite_jumps, t = 0 },
	}
end

function TemplateTuning:register_smite_template(template)
	self._smite_template = template
	self:apply_smite()
end

function TemplateTuning:apply_smite()
	local template = self._smite_template

	if not template then
		return
	end

	if not self._mod:is_operational() or not self._mod.settings.smite_enabled then
		for settings, original in pairs(self._smite_originals) do
			restore_settings(settings, original)
		end

		return
	end

	local actions = template.actions or template
	local action_names = {
		"action_spread",
		"action_spread_charged",
	}

	for index = 1, #action_names do
		local action = actions[action_names[index]]

		if action then
			self:_tune_chain_settings(action.chain_settings)
			self:_tune_chain_settings(action.chain_settings_targeting)
		end
	end
end

function TemplateTuning:register_talent_settings(settings)
	self._talent_settings = settings
	local spread = settings and settings.offensive_2_2

	if spread and self._talent_originals[spread] == nil then
		self._talent_originals[spread] = spread.stacks_to_share == nil and NIL_VALUE or spread.stacks_to_share
	end

	self:apply_soulblaze()
end

function TemplateTuning:_soulblaze_status(status)
    local stats=self.soulblaze_stats
    if stats.status~=status then
        stats.status=status
        self._mod.diagnostics:event("soulblaze_effect",status,"requested="..stats.requested.." confirmed="..stats.confirmed)
    end
end

function TemplateTuning:_spread_warpfire(template_data, template_context)
	if
		type(template_data) ~= "table"
		or type(template_context) ~= "table"
		or not self._mod:is_operational()
		or not self._mod.settings.soulblaze_enabled
		or template_context._automation_spread
	then
		return
	end

	local stacks_on_death = tonumber(template_data.stacks_on_death)
	local owner_unit = template_context.owner_unit
	local victim_unit = template_context.unit

	local player_manager = Managers and Managers.player
	local local_player = player_manager and player_manager:local_player_safe(1)

	if
		not stacks_on_death
		or stacks_on_death ~= stacks_on_death
		or stacks_on_death == math.huge
		or stacks_on_death <= 0
		or not owner_unit
		or not victim_unit
		or not local_player
		or local_player.player_unit ~= owner_unit
	then
		return
	end

    self.soulblaze_stats.eligible=self.soulblaze_stats.eligible+1
    if not template_context.is_server then
        self:_soulblaze_status("client_no_authority")
        return
    end
	local talent_extension = ScriptUnit.has_extension(owner_unit, "talent_system")
	local special_rule = SpecialRulesSettings.special_rules.psyker_spread_warpfire_on_kill

	if not talent_extension or not special_rule or not talent_extension:has_special_rule(special_rule) then
        self:_soulblaze_status("talent_not_equipped")
		return
	end

	local extension_manager = Managers and Managers.state and Managers.state.extension
	local broadphase_system = extension_manager and extension_manager:system("broadphase_system")
	local side_system = extension_manager and extension_manager:system("side_system")
	local side = side_system and side_system.side_by_unit and side_system.side_by_unit[owner_unit]
	local enemy_side_names = side and side:relation_side_names("enemy")
	local broadphase = broadphase_system and broadphase_system.broadphase

	if not broadphase or not enemy_side_names then
        self:_soulblaze_status("world_unavailable")
		return
	end

	local victim_position = POSITION_LOOKUP and POSITION_LOOKUP[victim_unit]

	if not victim_position then
        self:_soulblaze_status("victim_position_unavailable")
		return
	end

	-- The context belongs to this buff instance, while template_data is shared by
	-- every Soulblaze instance. Marking the shared template made propagation work
	-- only once per session; this per-instance guard prevents duplicate stop calls
	-- without disabling later kills.
	template_context._automation_spread = true

	table.clear(self._broadphase_results)
	table.clear(self._spread_targets)

	local radius = self._mod.settings.soulblaze_radius
	local count = broadphase.query(broadphase, victim_position, radius, self._broadphase_results, enemy_side_names) or 0
	local max_targets = self._mod.settings.soulblaze_targets
	local inner_radius_squared = NATIVE_SPREAD_RADIUS * NATIVE_SPREAD_RADIUS

	for index = 1, count do
		local target_unit = self._broadphase_results[index]
		local target_position = target_unit and POSITION_LOOKUP[target_unit]

		if
			target_position
			and Vector3.distance_squared(victim_position, target_position) > inner_radius_squared
			and valid_warpfire_target(target_unit)
		then
			self._spread_targets[#self._spread_targets + 1] = target_unit

			if #self._spread_targets >= max_targets then
				break
			end
		end
	end

	local target_count = #self._spread_targets
	table.clear(self._broadphase_results)

	if target_count == 0 then
        self:_soulblaze_status("no_outer_targets")
		return
	end

	local stacks_to_share = math.min(stacks_on_death, self._mod.settings.soulblaze_stacks)
	local target_index = 1
	local stalled = 0
	local fixed_time = FixedFrame.get_latest_fixed_time()
    local confirmed_before=self.soulblaze_stats.confirmed

	while stacks_to_share > 0 and stalled < target_count do
		local target_unit = self._spread_targets[target_index]
		local buff_extension = ScriptUnit.has_extension(target_unit, "buff_system")
		local added = false

		local current_stacks = (buff_extension and tonumber(buff_extension:current_stacks(WARP_FIRE))) or 0

		if buff_extension and current_stacks < stacks_on_death then
            self.soulblaze_stats.requested=self.soulblaze_stats.requested+1
            buff_extension:add_internally_controlled_buff(WARP_FIRE, fixed_time, "owner_unit", owner_unit)
            local after=tonumber(buff_extension:current_stacks(WARP_FIRE)) or current_stacks
            if after>current_stacks then self.soulblaze_stats.confirmed=self.soulblaze_stats.confirmed+1 end
			stacks_to_share = stacks_to_share - 1
			added = true
		end

		stalled = added and 0 or stalled + 1
		target_index = target_index == target_count and 1 or target_index + 1
	end
    self:_soulblaze_status(self.soulblaze_stats.confirmed>confirmed_before and "applied" or "requested_unconfirmed")
	table.clear(self._spread_targets)
end

function TemplateTuning:_safe_spread_warpfire(template_data, template_context)
    local ok = self._mod.diagnostics:call("soulblaze", self._spread_warpfire, self, template_data, template_context)
    if not ok then
        table.clear(self._broadphase_results)
        table.clear(self._spread_targets)
    end
end

function TemplateTuning:register_weapon_buffs(templates)
	local warp_fire = templates and templates.warp_fire

	if not warp_fire then
		return
	end

	if not self._warp_fire_hooked[warp_fire] and type(warp_fire.stop_func) == "function" then
		self._warp_fire_hooked[warp_fire] = true
		self._mod:hook(warp_fire, "stop_func", function(func, template_data, template_context, ...)
			func(template_data, template_context, ...)
			self:_safe_spread_warpfire(template_data, template_context)
		end)
	end

	self:apply_soulblaze()
end

function TemplateTuning:apply_soulblaze()
	local enabled = self._mod:is_operational() and self._mod.settings.soulblaze_enabled
	local spread = self._talent_settings and self._talent_settings.offensive_2_2
	local original = spread and self._talent_originals[spread]

	if spread and original ~= nil then
		if enabled then
			spread.stacks_to_share = self._mod.settings.soulblaze_stacks
		elseif original == NIL_VALUE then
			spread.stacks_to_share = nil
		else
			spread.stacks_to_share = original
		end
	end
end

function TemplateTuning:reset_faults()
	table.clear(self._broadphase_results)
	table.clear(self._spread_targets)
end

function TemplateTuning:restore()
	for settings, original in pairs(self._smite_originals) do
		restore_settings(settings, original)
	end

	for spread, original in pairs(self._talent_originals) do
		if original == NIL_VALUE then
			spread.stacks_to_share = nil
		else
			spread.stacks_to_share = original
		end
	end
end

return TemplateTuning
