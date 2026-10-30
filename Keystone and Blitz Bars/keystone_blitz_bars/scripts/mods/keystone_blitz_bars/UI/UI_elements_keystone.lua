local mod = get_mod("keystone_blitz_bars")

-- Ensure the shared base class is defined first
require("keystone_blitz_bars/scripts/mods/keystone_blitz_bars/UI/UI_elements")

local HudElementKbbKeystone = class("HudElementKbbKeystone", "HudElementKbb")

HudElementKbbKeystone.init = function (self, parent, draw_layer, start_scale)
	self._bar_kind = "keystone"

	HudElementKbbKeystone.super.init(self, parent, draw_layer, start_scale)
end

return HudElementKbbKeystone
