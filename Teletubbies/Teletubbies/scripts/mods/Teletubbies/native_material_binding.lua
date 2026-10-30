-- Historical material resets were retired. Public builds also omit the
-- read-only pose observer; material initialization remains in surface_blood.
local M = {}
function M.setup() end
function M.prepare() return true end
function M.stage(record) record.native_material_warming = nil end
function M.advance_frame() end
function M.release() end
function M.apply(record)
    if not record.native_link or not record.visual or not Unit.alive(record.visual) then
        return false, "owned live visual required"
    end
    return true
end
function M.after_pose() end
function M.after_scene() end
return M
