local mod = get_mod and get_mod("what_loadout")
local require_loadout = mod and mod.what_loadout_load_module or require
local CommonI18n = require_loadout("what_common/i18n")
local Localization = require_loadout("what_loadout_localization")

return CommonI18n.new(function()
	return get_mod and get_mod("what_loadout")
end, Localization)
