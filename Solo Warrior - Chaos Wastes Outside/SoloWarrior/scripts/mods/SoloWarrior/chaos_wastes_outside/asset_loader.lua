local mod = get_mod("SoloWarrior")

local Loader = {}
local PACKAGE = "content/levels/horde/missions/mission_psykhanium"
local state = mod._mortis_asset_state or { package_id = nil, loading = false, failed = false, generation = 0 }
mod._mortis_asset_state = state
state.generation = state.generation or 0

function Loader.request()
	if state.package_id or state.loading or state.failed or not Managers.package then return end
	if Application and Application.can_get_resource then
		local ok, exists = pcall(Application.can_get_resource, "package", PACKAGE)
		if ok and not exists then
			state.failed = true
			mod:error("Mortis Trials asset package is unavailable; boon icons and effects may be missing")
			return
		end
	end
	state.loading = true
	local generation = state.generation
	local ok, err = pcall(Managers.package.load, Managers.package, PACKAGE, "ChaosWastesOutside", function (package_id)
		if state.generation ~= generation then
			pcall(Managers.package.release, Managers.package, package_id)
			return
		end
		state.package_id = package_id
		state.loading = false
	end)
	if not ok then
		state.loading = false
		state.failed = true
		mod:error("Could not load Mortis Trials assets: " .. tostring(err))
	end
end

function Loader.release()
	state.generation = state.generation + 1
	state.loading = false
	state.failed = false
	if not state.package_id or not Managers.package then return end
	local ok, err = pcall(Managers.package.release, Managers.package, state.package_id)
	if not ok then mod:error("Could not release Mortis Trials assets: " .. tostring(err)) end
	state.package_id = nil
end

return Loader
