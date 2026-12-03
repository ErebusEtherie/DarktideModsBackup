-- Windows helper: HTTPS GET of one public build page. No game/backend
-- credentials leave the process, and fetched HTML is only ever parsed as data.
-- Primary path: Windows' bundled curl.exe, started detached so the game never
-- waits on it. Fallback: a hidden PowerShell .NET HttpClient helper.
local mod = get_mod("LanternLoadout")
local Core = mod:io_dofile("LanternLoadout/scripts/mods/LanternLoadout/core")
local Store = mod:io_dofile("LanternLoadout/scripts/mods/LanternLoadout/storage")
local M = {}
local MAX_BYTES = 4194304
local USER_AGENT = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) LanternLoadout/0.2 (Darktide mod)"
M.TIMEOUT = 45
local function os_api() return Mods.lua.os or os end
local function io_api() return Mods.lua.io or io end
local function exists(path)
    local f = io_api().open(path, "rb"); if f then f:close(); return true end
    return false
end
local function remove(...) for _, path in ipairs({...}) do pcall(os_api().remove, path) end end

-- Programs are started with Windows' CreateProcessW and CREATE_NO_WINDOW through
-- LuaJIT's FFI (the mod loader provides it as Mods.lua.ffi): no console window
-- appears, not even briefly, and the call returns as soon as the process
-- exists. Without the FFI, cmd's start is used as before.
local CREATE_NO_WINDOW, BELOW_NORMAL_PRIORITY, USE_SHOW_WINDOW = 0x08000000, 0x00004000, 0x00000001
local win
local function windows_api()
    if win ~= nil then return win or nil end
    win = false
    local ffi = Mods and Mods.lua and Mods.lua.ffi
    if not ffi or ffi.os ~= "Windows" then return nil end
    -- Own type names; functions one by one, as another mod may have declared some.
    pcall(ffi.cdef, [[
typedef struct { uint32_t cb; void *lpReserved, *lpDesktop, *lpTitle; uint32_t dwX, dwY, dwXSize, dwYSize, dwXCountChars, dwYCountChars,
    dwFillAttribute, dwFlags; uint16_t wShowWindow, cbReserved2; void *lpReserved2, *hStdInput, *hStdOutput, *hStdError; } LanternLoadout_STARTUPINFOW;
typedef struct { void *hProcess, *hThread; uint32_t dwProcessId, dwThreadId; } LanternLoadout_PROCESS_INFORMATION;
]])
    for _, decl in ipairs({
        "int CreateProcessW(const uint16_t *, uint16_t *, void *, void *, int, uint32_t, void *, const uint16_t *, void *, void *);",
        "int CloseHandle(void *);",
        "uint32_t GetLastError(void);",
    }) do pcall(ffi.cdef, decl) end
    local ok = pcall(function()
        assert(ffi.C.CreateProcessW and ffi.C.CloseHandle and ffi.C.GetLastError)
        assert(ffi.sizeof("LanternLoadout_STARTUPINFOW") == (ffi.abi("64bit") and 104 or 68))
    end)
    if ok then win = {ffi = ffi, C = ffi.C} end
    return win or nil
end
-- Command lines here are ASCII (paths go through %TEMP%, URLs are rebuilt from IDs).
local function wide(ffi, text)
    local buffer = ffi.new("uint16_t[?]", #text + 1)
    for i = 1, #text do buffer[i - 1] = text:byte(i) end
    return buffer
end
-- Starts command_line with no window. Returns true, or false and a reason.
function M.spawn_hidden(command_line)
    local api = windows_api()
    if not api then return false, "no FFI" end
    assert(not command_line:find("[\128-\255%z]"), "Command line must be ASCII.")
    local ffi, C = api.ffi, api.C
    local info, process = ffi.new("LanternLoadout_STARTUPINFOW[1]"), ffi.new("LanternLoadout_PROCESS_INFORMATION[1]")
    info[0].cb, info[0].dwFlags, info[0].wShowWindow = ffi.sizeof("LanternLoadout_STARTUPINFOW"), USE_SHOW_WINDOW, 0
    if C.CreateProcessW(nil, wide(ffi, command_line), nil, nil, 0, CREATE_NO_WINDOW + BELOW_NORMAL_PRIORITY, nil, nil, info, process) == 0 then
        return false, "CreateProcessW error " .. tostring(tonumber(C.GetLastError()))
    end
    C.CloseHandle(process[0].hThread); C.CloseHandle(process[0].hProcess)
    return true
end
local function cmd_exe()
    local root = os_api().getenv("SystemRoot")
    return root and not root:find("[\128-\255\"%%]") and ('"' .. root .. '\\System32\\cmd.exe"') or "cmd.exe"
end

-- Turns transport results into something a player can act on.
function M.explain(status, detail, bot_check, list)
    status = tonumber(status)
    if bot_check then
        return list and "Gameslantern only lets web browsers in right now. Press Open website (top right), open a build there and press Ctrl+S (save as \"Webpage, HTML only\" for an instant save); it loads here by itself."
            or "Gameslantern only lets web browsers in right now. Open the build in your browser and press Ctrl+S (save as \"Webpage, HTML only\" for an instant save); it loads here by itself while this window is open."
    end
    if status == 404 or status == 410 then return "Build not found. It may have been deleted, or set to private by its author." end
    if status == 401 or status == 403 then return "Gameslantern refused access (" .. status .. "). Private builds can't be imported; if the build is public, wait a minute and retry." end
    if status == 429 then return "Gameslantern is rate-limiting requests. Wait a minute, then import again." end
    if status and status >= 500 then return "Gameslantern is having trouble (HTTP " .. status .. "). Try again shortly." end
    if status and status ~= 200 then return "Gameslantern answered HTTP " .. status .. "; nothing was imported." end
    return detail or "Download failed; nothing was imported."
end
local curl_errors = {
    [6] = "Couldn't resolve gameslantern.com. Check your internet connection.",
    [7] = "Couldn't connect to Gameslantern. Check your connection or firewall.",
    [28] = "Gameslantern took too long to respond. Try again.",
    [35] = "Secure connection to Gameslantern failed (TLS). Check antivirus HTTPS scanning, or retry.",
    [47] = "Too many redirects from Gameslantern.",
    [52] = "Gameslantern sent an empty reply. Try again.",
    [56] = "The connection dropped while downloading. Try again.",
    [60] = "Gameslantern's certificate couldn't be verified. Check your system clock or antivirus.",
    [63] = "The page is larger than 4 MB; import refused.",
}

local function stem()
    local temp = assert(os_api().getenv("TEMP") or os_api().getenv("TMP"), "Windows TEMP folder unavailable.")
    local name = "LanternLoadout_q_" .. tostring(os_api().time()) .. "_" .. tostring(math.random(100000, 999999))
    return temp .. "\\" .. name, name
end

M.curl_path = function()
    return (os_api().getenv("SystemRoot") or "C:\\Windows") .. "\\System32\\curl.exe"
end
-- Starting a process from inside Darktide stalls the game for seconds, so one
-- helper is started (at startup / on loading screens) and handles every
-- download from a queue of request files in %TEMP%. It exits after an hour
-- without requests, or when the mod unloads. Files are named through %TEMP% so
-- cmd resolves them itself (non-ASCII user names keep working). URLs only ever
-- contain [a-z0-9-/:.?=&+] because Core rebuilds them from IDs.
M.HELPER_IDLE_SECONDS = 3600
local function temp_dir() return assert(os_api().getenv("TEMP") or os_api().getenv("TMP"), "Windows TEMP folder unavailable.") end
local function helper_script()
    local function curl(list)
        return '"' .. M.curl_path() .. '" --silent --show-error --location --max-redirs ' .. (list and 0 or 5) .. ' --proto =https --proto-redir =https' ..
            " --connect-timeout 10 --max-time 30 --max-filesize " .. MAX_BYTES ..
            ' --user-agent "' .. USER_AGENT .. '" --header "Accept: ' .. (list and 'application/json' or 'text/html,application/xhtml+xml') .. '"' ..
            (list and ' --header "X-Requested-With: XMLHttpRequest"' or '') ..
            ' --output "%TEMP%\\%~1.html" --write-out "%%{http_code} %%{url_effective}" "%URL%" > "%TEMP%\\%~1.meta" 2> "%TEMP%\\%~1.err"'
    end
    return table.concat({
        "@echo off",
        "setlocal EnableExtensions DisableDelayedExpansion",
        -- Where browsers save pages: the Downloads folder (LL_DOWNLOADS overrides it for tests).
        [[set "DL=%LL_DOWNLOADS%"]],
        [[if not defined DL for /f "tokens=2,*" %%a in ('reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders" /v "{374DE290-123F-4565-9164-39C4925E467B}" 2^>nul ^| findstr "REG_"') do call set "DL=%%b"]],
        [[if not defined DL set "DL=%USERPROFILE%\Downloads"]],
        -- Pages already there count as seen; only pages saved from now on are picked up.
        [[call :listdl > "%TEMP%\LanternLoadout_dl_seen.txt"]],
        "set /a IDLE=0",
        ":loop",
        'if exist "%TEMP%\\LanternLoadout_q_stop" goto end',
        'set "FOUND="',
        'for %%f in ("%TEMP%\\LanternLoadout_q_*.req") do call :one "%%~nf"',
        '>"%TEMP%\\LanternLoadout_q_alive" echo %RANDOM% %TIME%',
        "if defined FOUND (set /a IDLE=0) else (set /a IDLE+=1)",
        "if %IDLE% GEQ " .. M.HELPER_IDLE_SECONDS .. " goto end",
        "ping -n 2 127.0.0.1 >nul",
        "goto loop",
        ":one",
        "set FOUND=1",
        -- Claim the request first, so a second helper never runs it too.
        'ren "%TEMP%\\%~1.req" "%~1.work" 2>nul || exit /b',
        'set "KIND=" & set "URL="',
        '<"%TEMP%\\%~1.work" (set /p "KIND=" & set /p "URL=")',
        'if "%KIND%"=="scan" goto scan',
        'if "%KIND%"=="open" goto open',
        'if "%KIND%"=="list" (',
        "  " .. curl(true),
        ") else (",
        "  " .. curl(false),
        ")",
        '>"%TEMP%\\%~1.done" echo %ERRORLEVEL%',
        'del "%TEMP%\\%~1.work" 2>nul',
        "exit /b",
        -- A build page saved since the last look (new or changed file, by date and size).
        -- Names are only ever expanded inside quotes, never re-parsed.
        ":scan",
        [[call :listdl > "%TEMP%\%~1.lst"]],
        [[set "HIT="]],
        [[for /f "usebackq tokens=1,2,* delims=|" %%a in (`findstr /v /x /l /i /g:"%TEMP%\LanternLoadout_dl_seen.txt" "%TEMP%\%~1.lst"`) do if not defined HIT findstr /m /l /c:"talents-talent-tree" "%DL%\%%c" >nul 2>nul && set "HIT=%%c"]],
        [[copy /y "%TEMP%\%~1.lst" "%TEMP%\LanternLoadout_dl_seen.txt" >nul]],
        [[del "%TEMP%\%~1.lst" 2>nul]],
        "if not defined HIT goto scan_none",
        [[copy /y "%DL%\%HIT%" "%TEMP%\%~1.html" >nul]],
        [[>"%TEMP%\%~1.meta" echo 200 saved]],
        "goto scan_done",
        ":scan_none",
        [[>"%TEMP%\%~1.meta" echo 204 none]],
        ":scan_done",
        [[>"%TEMP%\%~1.done" echo 0]],
        [[del "%TEMP%\%~1.work" 2>nul]],
        "exit /b",
        -- Opens a Gameslantern page in the default browser (URLs are checked by M.open).
        ":open",
        [[start "" "%URL%"]],
        [[del "%TEMP%\%~1.work" 2>nul]],
        "exit /b",
        ":listdl",
        "echo LanternLoadout^|0^|seen",
        -- Only finished pages: "*.htm*" also matches downloads in progress (.html.crdownload, .html.part).
        [[for %%f in ("%DL%\*.htm*") do if /i "%%~xf"==".html" echo %%~tf^|%%~zf^|%%~nxf]],
        [[for %%f in ("%DL%\*.htm*") do if /i "%%~xf"==".htm" echo %%~tf^|%%~zf^|%%~nxf]],
        "exit /b",
        ":end",
        'del "%TEMP%\\LanternLoadout_q_alive" 2>nul',
        "exit",
    }, "\r\n") .. "\r\n"
end
local helper = {}
local function now() return Application.time_since_launch() end
-- Alive = its heartbeat file changed recently (it writes one every second,
-- and a download takes at most 30 s).
function M.helper_alive()
    local beat = Store.read(temp_dir() .. "\\LanternLoadout_q_alive", 256)
    if helper.spawned_at and now() - helper.spawned_at < 10 then return true end
    if not beat then return false end
    if beat ~= helper.beat then helper.beat, helper.beat_seen = beat, now() end
    return helper.beat_seen ~= nil and now() - helper.beat_seen < 35
end
local function spawn_helper()
    local temp = temp_dir()
    remove(temp .. "\\LanternLoadout_q_stop")
    Store.write(temp .. "\\LanternLoadout_helper.bat", helper_script())
    -- cmd expands %TEMP% itself, so user names with any characters work.
    if not M.spawn_hidden(cmd_exe() .. ' /d /s /c ""%TEMP%\\LanternLoadout_helper.bat""') then
        -- NUL handles: the detached helper must not inherit the pipe closed below.
        local handle = assert(io_api().popen('cmd /c start "" /B "%TEMP%\\LanternLoadout_helper.bat" <nul >nul 2>&1'), "Unable to start the download helper.")
        handle:close()
    end
    helper.spawned_at, helper.beat_seen = now(), nil
    helper.beat = Store.read(temp .. "\\LanternLoadout_q_alive", 256)
end
-- Starts the helper if it isn't running. Called while the game is loading.
function M.warm()
    if Application.wine_version and Application.wine_version() then return false end
    if not exists(M.curl_path()) or M.helper_alive() then return false end
    spawn_helper()
    return true
end
function M.stop()
    pcall(Store.write, temp_dir() .. "\\LanternLoadout_q_stop", "stop")
    helper.spawned_at, helper.beat_seen = nil, nil
end
local function queue(job, kind, url)
    if not M.helper_alive() then spawn_helper() end
    -- Written under another name first, so the helper never reads half a request.
    Store.write(job.stem .. ".tmp", kind .. "\r\n" .. url .. "\r\n")
    assert(os_api().rename(job.stem .. ".tmp", job.stem .. ".req"), "Could not queue the download.")
    job.method = "curl"
end
local function start_curl(url, job) queue(job, job.list and "list" or "html", url) end
local function windows_only()
    assert(not (Application.wine_version and Application.wine_version()), "This needs Windows.")
end
-- Looks once for a build page saved in Downloads since the last look.
function M.start_scan()
    windows_only()
    local path, name = stem()
    local job = {stem = path, name = name, path = path .. ".html", done = path .. ".done", scan = true, started = Application.time_since_launch()}
    queue(job, "scan", "-")
    return job
end
-- Opens a Gameslantern page in the default browser, through the helper (no stall).
function M.open(url)
    windows_only()
    assert(type(url) == "string" and url:match("^https://darktide%.gameslantern%.com/[%w%-/]*$"), "Invalid Gameslantern address.")
    queue({stem = stem()}, "open", url)
end

local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function base64(bytes)
    local out = {}
    for i = 1, #bytes, 3 do
        local a, b, c = bytes:byte(i, i + 2); b, c = b or 0, c or 0
        local v = a * 65536 + b * 256 + c
        out[#out + 1] = alphabet:sub(math.floor(v / 262144) % 64 + 1, math.floor(v / 262144) % 64 + 1)
        out[#out + 1] = alphabet:sub(math.floor(v / 4096) % 64 + 1, math.floor(v / 4096) % 64 + 1)
        out[#out + 1] = i + 1 <= #bytes and alphabet:sub(math.floor(v / 64) % 64 + 1, math.floor(v / 64) % 64 + 1) or "="
        out[#out + 1] = i + 2 <= #bytes and alphabet:sub(v % 64 + 1, v % 64 + 1) or "="
    end
    return table.concat(out)
end
local function encoded(script)
    local bytes, i = {}, 1
    while i <= #script do
        local a = script:byte(i); local code, n = a, 1
        if a >= 240 then code, n = a % 8, 4 elseif a >= 224 then code, n = a % 16, 3 elseif a >= 192 then code, n = a % 32, 2 end
        for j = 1, n - 1 do code = code * 64 + script:byte(i + j) % 64 end
        local function word(w) bytes[#bytes + 1] = string.char(w % 256, math.floor(w / 256)) end
        if code > 65535 then code = code - 65536; word(55296 + math.floor(code / 1024)); word(56320 + code % 1024) else word(code) end
        i = i + n
    end
    return base64(table.concat(bytes))
end
local function quote(s) return "'" .. s:gsub("'", "''") .. "'" end
local function start_powershell(url, job)
    local script = [[
$ErrorActionPreference='Stop'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch {}
Add-Type -AssemblyName System.Net.Http
$handler=New-Object System.Net.Http.HttpClientHandler
$handler.AllowAutoRedirect=$false
$client=New-Object System.Net.Http.HttpClient($handler)
$client.Timeout=[TimeSpan]::FromSeconds(25)
$client.DefaultRequestHeaders.TryAddWithoutValidation('User-Agent',AGENT) | Out-Null
$client.DefaultRequestHeaders.TryAddWithoutValidation('Accept',ACCEPT) | Out-Null
XHR
$cancel=New-Object System.Threading.CancellationTokenSource
$cancel.CancelAfter(35000)
try {
  $uri=[Uri]URL
  for($hop=0;$hop -le 5;$hop++) {
    if($uri.Scheme -ne 'https' -or $uri.Host -ne 'darktide.gameslantern.com' -or -not $uri.IsDefaultPort -or $uri.UserInfo -ne '' -or $uri.AbsolutePath -notmatch PATHRE -or ($hop -gt 0 -and LISTJOB)) { throw 'Redirected away from the build page.' }
    $response=$client.GetAsync($uri,[System.Net.Http.HttpCompletionOption]::ResponseHeadersRead,$cancel.Token).GetAwaiter().GetResult()
    $code=[int]$response.StatusCode
    if($code -ge 300 -and $code -lt 400) {
      $uri=New-Object Uri($uri,$response.Headers.Location)
      $response.Dispose(); continue
    }
    if($code -ne 200) { $cf=''; if($response.Headers.Contains('cf-mitigated')) { $cf=' bot-check' }; [IO.File]::WriteAllText(DONE,'HTTP '+$code+$cf); return }
    $stream=$response.Content.ReadAsStreamAsync().GetAwaiter().GetResult()
    $file=[IO.File]::OpenWrite(OUT)
    try { $buffer=New-Object byte[] 16384; $total=0
      while($true) {
        $read=$stream.ReadAsync($buffer,0,$buffer.Length,$cancel.Token)
        if(-not $read.Wait(25000)) { throw 'Page read timed out.' }
        $n=$read.GetAwaiter().GetResult(); if($n -le 0) { break }
        $total+=$n; if($total -gt LIMIT) { throw 'Page exceeds 4 MB.' }; $file.Write($buffer,0,$n)
      }
    } finally { $file.Dispose(); $stream.Dispose() }
    [IO.File]::WriteAllText(DONE,'OK'); return
  }
  throw 'Too many redirects.'
} catch { [IO.File]::WriteAllText(DONE,'ERROR: '+$_.Exception.Message) }
finally { $client.Dispose(); $handler.Dispose(); $cancel.Dispose(); [IO.File]::Delete(CODE) }
]]
    local done, code_path = job.stem .. ".done", job.stem .. ".ps1"
    script = script:gsub("AGENT", function() return quote(USER_AGENT) end):gsub("LIMIT", tostring(MAX_BYTES))
        :gsub("ACCEPT", function() return quote(job.list and "application/json" or "text/html,application/xhtml+xml") end)
        :gsub("XHR", function() return job.list and "$client.DefaultRequestHeaders.TryAddWithoutValidation('X-Requested-With','XMLHttpRequest') | Out-Null" or "" end)
        :gsub("PATHRE", function() return quote(job.list and "^/api/builds$" or "^/builds/[a-fA-F0-9-]{36}(?:/[^/]*)?/?$") end)
        :gsub("LISTJOB", function() return job.list and "$true" or "$false" end)
        :gsub("URL", function() return quote(url) end):gsub("OUT", function() return quote(job.stem .. ".html") end)
        :gsub("DONE", function() return quote(done) end):gsub("CODE", function() return quote(code_path) end)
    -- Keep the command shorter than Windows cmd.exe's 8191-character limit.
    Store.write(code_path, script)
    local bootstrap = "$ProgressPreference='SilentlyContinue'; & ([ScriptBlock]::Create([IO.File]::ReadAllText(" .. quote(code_path) .. ")))"
    job.method = "powershell"
    if M.spawn_hidden("powershell.exe -NoProfile -NonInteractive -WindowStyle Hidden -EncodedCommand " .. encoded(bootstrap)) then return end
    local launch = "$ProgressPreference='SilentlyContinue'; Start-Process -WindowStyle Hidden -FilePath powershell.exe -ArgumentList '-NoProfile -NonInteractive -EncodedCommand " .. encoded(bootstrap) .. "'"
    local handle = assert(io_api().popen("powershell.exe -WindowStyle Hidden -NoProfile -NonInteractive -EncodedCommand " .. encoded(launch)), "Unable to start the download helper.")
    local closed, close_err = handle:close()
    assert(closed, "Unable to launch the download helper: " .. tostring(close_err))
    job.method = "powershell"
end

function M.start(input)
    local url, err, id = Core.url(input); assert(url, err)
    assert(not (Application.wine_version and Application.wine_version()),
        "Automatic download needs Windows. On Proton, save the build page as HTML and use /ll_file <path>.")
    local path, name = stem()
    local job = {stem = path, name = name, path = path .. ".html", done = path .. ".done", source = url, id = id,
        started = Application.time_since_launch()}
    if exists(M.curl_path()) then start_curl(url, job) else start_powershell(url, job) end
    return job
end
-- One page of Gameslantern's build list (JSON). Only URLs from Core.browse_url.
function M.start_list(url)
    assert(Core.is_browse_url(url), "Invalid build list address.")
    assert(not (Application.wine_version and Application.wine_version()), "Browsing builds needs Windows.")
    local path, name = stem()
    local job = {stem = path, name = name, path = path .. ".html", done = path .. ".done", source = url, list = true,
        started = Application.time_since_launch()}
    if exists(M.curl_path()) then start_curl(url, job) else start_powershell(url, job) end
    return job
end
function M.cleanup(job)
    remove(job.stem .. ".html", job.stem .. ".done", job.stem .. ".meta", job.stem .. ".err", job.stem .. ".bat", job.stem .. ".ps1",
        job.stem .. ".req", job.stem .. ".tmp", job.stem .. ".work")
end
-- Returns nil while pending, false + message on failure, true + HTML on success.
function M.poll(job)
    local done = Store.read(job.done, 4096)
    if not done or done:match("^%s*$") then
        if Application.time_since_launch() - job.started > M.TIMEOUT then
            M.cleanup(job)
            return false, "Download timed out after " .. M.TIMEOUT .. " seconds. Check your connection and try again."
        end
        return nil
    end
    if job.method == "curl" then
        local code = tonumber(done:match("%-?%d+"))
        if not code then return nil end
        local meta = Store.read(job.stem .. ".meta", 4096) or ""
        if job.scan then
            -- true + page when one was saved, false when there's nothing new.
            local ok, html = pcall(Store.read, job.path, MAX_BYTES)
            M.cleanup(job)
            html = ok and meta:match("^%s*200") and html or nil
            return html ~= nil and html ~= "", html
        end
        local status, effective = meta:match("^%s*(%d+)%s+(%S+)")
        if code == 9009 or (code ~= 0 and not exists(M.curl_path())) then
            -- curl.exe missing or blocked; retry once through PowerShell.
            M.cleanup(job)
            job.started = Application.time_since_launch()
            start_powershell(job.source, job)
            return nil
        end
        local err_text = Core.clean(Store.read(job.stem .. ".err", 4096) or "")
        local html = code == 0 and Store.read(job.path, MAX_BYTES)
        M.cleanup(job)
        if code ~= 0 then return false, curl_errors[code] or ("Download failed (curl " .. code .. (err_text ~= "" and ": " .. err_text or "") .. ").") end
        if tonumber(status) ~= 200 then
            local bot = Core.is_bot_check(html)
            return false, M.explain(status, nil, bot, job.list), bot and "bot_check" or nil
        end
        if job.list then
            if effective ~= job.source then return false, "Gameslantern redirected the build list; nothing was loaded." end
        elseif Core.build_id(effective) ~= job.id or not tostring(effective):lower():match("^https://darktide%.gameslantern%.com/builds/") then
            return false, "Gameslantern redirected away from the build page (login or consent page?). Nothing was imported."
        end
        if not html or html == "" then return false, "Gameslantern sent an empty page. Try again." end
        return true, html
    end
    if done ~= "OK" then
        M.cleanup(job)
        local status, bot = done:match("^HTTP (%d+)"), done:find("bot-check", 1, true) ~= nil
        return false, status and M.explain(status, nil, bot, job.list) or M.explain(nil, Core.clean(done:gsub("^ERROR:%s*", "Download failed: "))),
            bot and "bot_check" or nil
    end
    local html = Store.read(job.path, MAX_BYTES)
    M.cleanup(job)
    return true, html
end
return M
