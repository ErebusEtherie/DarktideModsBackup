---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_signals_derived then
	return mod.hud_studio_signals_derived
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")

---@class DerivedSignal
---@field id string
---@field rising boolean    fires as the leaf goes up (false -> true, or a larger number); else down
---@field leaf string[]     { group, leaf } on the player source
---@field guard string[]?   { group, leaf } that must be true

---@type DerivedSignal[]
local SIGNALS = {
	{ id = "downed", rising = true, leaf = { "state", "downed" } },

	{ id = "died", rising = true, leaf = { "state", "dead" } },
	{ id = "disabled", rising = true, leaf = { "state", "disabled" } },

	{ id = "revived", rising = false, leaf = { "state", "downed" }, guard = { "state", "alive" } },
	{ id = "rescued", rising = false, leaf = { "state", "hogtied" }, guard = { "state", "alive" } },
	{ id = "freed", rising = false, leaf = { "state", "disabled" }, guard = { "state", "alive" } },
	{ id = "ability_used", rising = false, leaf = { "ability", "charges" }, guard = { "state", "alive" } },
	{ id = "blitz_used", rising = false, leaf = { "blitz", "count" }, guard = { "state", "alive" } },
}

---@type table<string, DerivedSignal>
local BY_ID = {}
for i = 1, #SIGNALS do
	BY_ID[SIGNALS[i].id] = SIGNALS[i]
end

---@type SignalFeed
local Derived = {
	fields = {
		ability = {
			ability_used = DataTypes.field("boolean", "once per combat ability charge spent"),
			blitz_used = DataTypes.field("boolean", "once per blitz charge spent"),
		},
		status = {
			downed = DataTypes.field("boolean", "once each time you are knocked down"),
			died = DataTypes.field("boolean", "once each time you die"),
			disabled = DataTypes.field("boolean", "once each time you are disabled (netted, pounced, grabbed...)"),
			revived = DataTypes.field("boolean", "once each time you are picked up from a knock down"),
			rescued = DataTypes.field("boolean", "once each time you are rescued from capture"),
			freed = DataTypes.field("boolean", "once each time a disabled state ends and you are alive"),
		},
	},
	field_meta = {
		["ability.ability_used"] = { label = "Ability Used" },
		["ability.blitz_used"] = { label = "Blitz Used" },
		["status.downed"] = { label = "Downed" },
		["status.died"] = { label = "Died" },
		["status.disabled"] = { label = "Disabled" },
		["status.revived"] = { label = "Revived" },
		["status.rescued"] = { label = "Rescued" },
		["status.freed"] = { label = "Freed" },
	},
}

---@param value boolean|number|nil
---@return number|nil
local function as_number(value)
	if value == true then
		return 1
	elseif value == false then
		return 0
	end
	return value
end

---@param slot SignalSlot
---@param signal_id string
function Derived.watch(slot, signal_id)
	local watched = slot.derived_watched
	watched[#watched + 1] = BY_ID[signal_id]
	slot.previous[signal_id] = nil
end

---@param slot SignalSlot
---@param clock number
---@param values table  the slot's resolved player source
function Derived.sample(slot, clock, values)
	local watched, previous, fired_at = slot.derived_watched, slot.previous, slot.fired_at
	for i = 1, #watched do
		local signal = watched[i]
		local id, leaf, guard = signal.id, signal.leaf, signal.guard
		if guard and not values[guard[1]][guard[2]] then
			previous[id] = nil
		else
			local value = as_number(values[leaf[1]][leaf[2]])
			local last = previous[id]
			previous[id] = value
			if last ~= nil and value ~= nil and value ~= last and (value > last) == signal.rising then
				fired_at[id] = clock
			end
		end
	end
end

mod.hud_studio_signals_derived = Derived
return Derived
