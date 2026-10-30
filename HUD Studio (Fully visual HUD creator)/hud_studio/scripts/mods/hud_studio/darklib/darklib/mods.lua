---@class DarkLib
---@field mods DL_Mods

---@param mod mod
return function(mod)
	---@class DL_Mods
	local Mods = {}

	---@return DMFMod[]
	function Mods.enabled()
		local dmf = get_mod("DMF")
		local found = {}
		for _, other in pairs(dmf and dmf.mods or {}) do
			if type(other) == "table" then

				local ok, enabled = pcall(other.is_enabled, other)
				if ok and enabled then
					found[#found + 1] = other
				end
			end
		end
		table.sort(found, function(a, b)
			return a:get_name() < b:get_name()
		end)
		return found
	end

	return Mods
end
