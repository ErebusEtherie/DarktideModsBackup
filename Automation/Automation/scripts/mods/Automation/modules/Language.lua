local Language = {}
local aliases = { ["br-pt"] = "pt-br", ["pt_BR"] = "pt-br", ["en-us"] = "en", ["en-gb"] = "en" }
local supported = {en=true, fr=true, de=true, es=true, it=true, pl=true, ru=true, ja=true, ko=true, ["pt-br"]=true, ["zh-cn"]=true, ["zh-tw"]=true}
function Language.current(mod)
    local code
    local selected = mod and mod:get("interface_language")
    if selected and supported[selected] then return selected end
    local manager = Managers and Managers.localization
    if manager and type(manager.language) == "function" then
        local ok, value = pcall(manager.language, manager)
        if ok then code = value end
    end
    if not code and Application and Application.user_setting then
        local ok, value = pcall(Application.user_setting, "language_id")
        if ok then code = value end
    end
    code = type(code) == "string" and code:lower():gsub("_", "-") or "en"
    code = aliases[code] or code
    if not supported[code] then
        local family=code:match("^([a-z]+)%-")
        if family=="pt" then code="pt-br"
        elseif family=="zh" then code=(code:find("hant",1,true) or code:find("hk",1,true) or code:find("tw",1,true)) and "zh-tw" or "zh-cn"
        elseif family and supported[family] then code=family end
    end
    return supported[code] and code or "en"
end
function Language.install(mod)
    if mod._automation_language then return end
    local entries = mod:io_dofile("Automation/scripts/mods/Automation/Automation_localization")
    if type(entries) ~= "table" then entries = {} end
    local original = mod.localize
    mod.localize = function(self, id, ...)
        local row = entries[id]
        local text = row and (row[Language.current(self)] or row.en)
        if text then
            local ok, value = pcall(string.format, text, ...)
            if ok then return value end
        end
        return original(self, id, ...)
    end
    mod._automation_language = true
end
return Language
