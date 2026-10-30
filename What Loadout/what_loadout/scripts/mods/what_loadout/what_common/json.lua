-- Shared JSON contract for both What mods. Each entrypoint configures this
-- adapter with its own loader before importing modules that use JSON.
local module_loader
local encoder, decoder
local Json = {null = {}}
local ARRAY_MT = {}

local function initialize()
	if encoder and decoder then return end
	local load = module_loader or require
	encoder = load("what_common/lunajson/encoder")()
	decoder = load("what_common/lunajson/decoder")()
end

function Json.configure(loader)
	if type(loader) ~= "function" then error("What JSON module loader is required") end
	module_loader = loader
	encoder, decoder = nil, nil
end

function Json.array(value)
	return setmetatable(value or {}, ARRAY_MT)
end

function Json.is_array(value)
	return type(value) == "table" and getmetatable(value) == ARRAY_MT
end

-- Only arrays need a copy, for the encoder's length marker; plain objects are encoded as they are.
local function copy_for_encode(value, seen)
	if value == Json.null then return value end
	if type(value) == "number" and (value ~= value or value == math.huge or value == -math.huge) then
		error("invalid number")
	end
	if type(value) ~= "table" then return value end
	if seen[value] then error("cannot encode a cyclic table") end
	seen[value] = true
	local array = Json.is_array(value)
	local count, max_index = 0, 0
	if not array then
		for key in pairs(value) do
			if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
				count = -1
				break
			end
			count = count + 1
			if key > max_index then max_index = key end
		end
		array = count > 0 and count == max_index
	end
	local copy = (array or getmetatable(value) ~= nil) and {} or nil
	for key, child in pairs(value) do
		local encoded = copy_for_encode(child, seen)
		if not copy and encoded ~= child then
			copy = {}
			for other, other_child in pairs(value) do copy[other] = other_child end
		end
		if copy then copy[key] = encoded end
	end
	if array then copy[0] = #value end
	seen[value] = nil
	return copy or value
end

local encode_seen = {}

function Json.encode(value)
	initialize()
	-- A rejected encode leaves its tables marked.
	if next(encode_seen) ~= nil then encode_seen = {} end
	return encoder(copy_for_encode(value, encode_seen), Json.null)
end

local function normalize_arrays(value, seen)
	if type(value) ~= "table" or seen[value] then return end
	seen[value] = true
	if type(rawget(value, 0)) == "number" then
		value[0] = nil
		setmetatable(value, ARRAY_MT)
	end
	for _, child in pairs(value) do normalize_arrays(child, seen) end
	seen[value] = nil
end

function Json.decode(text)
	initialize()
	local value = decoder(text, nil, Json.null, true)
	if type(value) == "table" then normalize_arrays(value, {}) end
	return value
end

return Json
