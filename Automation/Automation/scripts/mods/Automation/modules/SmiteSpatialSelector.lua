local SmiteSpatialSelector = {}
SmiteSpatialSelector.__index = SmiteSpatialSelector

local WIDE_SPREAD_COSINE = 0.25

local function clear_array(array)
	for index = #array, 1, -1 do
		array[index] = nil
	end
end

local function contains(array, value)
	for index = 1, #array do
		if array[index] == value then
			return true
		end
	end

	return false
end

function SmiteSpatialSelector:new()
	return setmetatable({ _order = {} }, self)
end

function SmiteSpatialSelector:clear()
	clear_array(self._order)
end

function SmiteSpatialSelector:_widely_distributed(directions, count, forward)
	if forward then
		local all_in_front = true

		for index = 1, count do
			if Vector3.dot(directions[index], forward) < 0 then
				all_in_front = false
				break
			end
		end

		if all_in_front then
			return false
		end
	end

	for first = 1, count - 1 do
		for second = first + 1, count do
			if Vector3.dot(directions[first], directions[second]) <= WIDE_SPREAD_COSINE then
				return true
			end
		end
	end

	return false
end

function SmiteSpatialSelector:select(directions, count, forward)
	local order = self._order

	clear_array(order)
	count = math.max(0, math.min(tonumber(count) or 0, #directions))

	if count <= 1 or not self:_widely_distributed(directions, count, forward) then
		for index = 1, count do
			order[index] = index
		end

		return order, count, false
	end

	-- The candidate list is already ordered by distance. Keep the nearest root,
	-- then choose the direction farthest from it and a third direction that is
	-- farthest from both. Remaining candidates preserve distance order as LOS
	-- fallbacks.
	order[1] = 1
	local second_index = 2
	local second_score = Vector3.dot(directions[1], directions[2])

	for index = 3, count do
		local score = Vector3.dot(directions[1], directions[index])

		if score < second_score then
			second_index = index
			second_score = score
		end
	end

	order[2] = second_index

	if count >= 3 then
		local third_index
		local third_score = math.huge

		for index = 2, count do
			if index ~= second_index then
				local score = math.max(
					Vector3.dot(directions[1], directions[index]),
					Vector3.dot(directions[second_index], directions[index])
				)

				if score < third_score then
					third_index = index
					third_score = score
				end
			end
		end

		order[3] = third_index
	end

	for index = 2, count do
		if not contains(order, index) then
			order[#order + 1] = index
		end
	end

	return order, count, true
end

return SmiteSpatialSelector
