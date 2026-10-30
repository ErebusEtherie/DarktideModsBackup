-- Compatibility callbacks for normal rendering. No probe, material switching,
-- animation hold, package leases or command entry exists in the public build.
local M = {}
function M.setup() end
function M.update() end
function M.release() end
function M.before_pose() return true, nil, false end
function M.block_surface() return false end
function M.drop(record) record.fg_probe_basic = nil end
return M
