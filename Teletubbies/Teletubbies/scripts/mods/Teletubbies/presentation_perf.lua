-- Public build does not query timers, retain samples or emit periodic reports.
local M = {}
function M.start() end
function M.finish() end
function M.update() end
return M
