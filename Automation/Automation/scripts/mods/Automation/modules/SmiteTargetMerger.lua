local SmiteTargetMerger = {}
SmiteTargetMerger.__index = SmiteTargetMerger

local MAX_TARGETS = 3

local function clear_array(array)
	for index = #array, 1, -1 do
		array[index] = nil
	end
end

function SmiteTargetMerger:new(targeting)
	return setmetatable({
		_targeting = targeting,
		_units = {},
	}, self)
end

function SmiteTargetMerger:clear()
	clear_array(self._units)
end

function SmiteTargetMerger:_append(player_unit, target_unit, range, smart_targeting)
	local units = self._units

	if #units >= MAX_TARGETS or not self._targeting:is_valid_target_in_range(player_unit, target_unit, range) then
		return
	end
	if
		smart_targeting
		and not self._targeting:is_visible_target_in_range(player_unit, smart_targeting, target_unit, range)
	then
		return
	end

	for index = 1, #units do
		if units[index] == target_unit then
			return
		end
	end

	units[#units + 1] = target_unit
end

function SmiteTargetMerger:merge(player_unit, component, custom_units, custom_count, range, smart_targeting)
	if not component then
		self:clear()

		return self._units, 0
	end

	local native_target_1 = component.target_unit_1
	local native_target_2 = component.target_unit_2
	local native_target_3 = component.target_unit_3

	clear_array(self._units)

	for index = 1, math.min(tonumber(custom_count) or 0, MAX_TARGETS) do
		self:_append(player_unit, custom_units and custom_units[index], range, smart_targeting)
	end

	-- Keep valid native targets when the custom scan is empty, but recheck LOS:
	-- the native module does not clear every unfilled slot on every update.
	self:_append(player_unit, native_target_1, range, smart_targeting)
	self:_append(player_unit, native_target_2, range, smart_targeting)
	self:_append(player_unit, native_target_3, range, smart_targeting)

	local units = self._units

	component.target_unit_1 = units[1]
	component.target_unit_2 = units[2]
	component.target_unit_3 = units[3]

	return units, #units
end

return SmiteTargetMerger
