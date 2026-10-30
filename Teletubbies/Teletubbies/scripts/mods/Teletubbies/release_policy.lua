-- Public build: quiet routine events, no developer commands, bounded warnings.
-- Scope is this mod instance only; framework errors and other mods are untouched.
local M = {}
function M.install(mod)
    if mod._teletubbies_public_runtime then return end
    mod._teletubbies_public_runtime = true
    local warning = mod.warning
    local total, seen = 0, {}
    mod.info = function() end
    mod.command = function() end
    mod.warning = function(self, format, ...)
        if total >= 20 then return end
        local key = tostring(format)
        local count = seen[key] or 0
        if count >= 2 then return end
        seen[key], total = count + 1, total + 1
        return warning(self, format, ...)
    end
end
return M
