local mod = get_mod("realms_loadout")
if mod._module_LocalFiles then return mod._module_LocalFiles end

local _io, _os = Mods.lua.io, Mods.lua.os
local Files = {}
local appdata, directory, native

function Files.base_dir()
  if not directory then
    appdata = _os.getenv("APPDATA")
    if not appdata or appdata == "" then error("RL local storage: APPDATA is missing or empty", 0) end
    directory = appdata .. "/Fatshark/Darktide/realms_loadout"
  end
  return directory
end

local function directory_api()
  if not native then
    local ffi = Mods.lua.ffi
    -- Declarations survive DMF reloads and share a VM with other mods.
    if not pcall(ffi.typeof, "rl_local_files_api_v1") then
      ffi.cdef[[
        typedef struct { int unused; } rl_local_files_api_v1;
        int __stdcall rl_local_files_CreateDirectoryW(const uint16_t*, void*) __asm__("CreateDirectoryW");
        uint32_t __stdcall rl_local_files_GetLastError(void) __asm__("GetLastError");
        uint32_t __stdcall rl_local_files_GetFileAttributesW(const uint16_t*) __asm__("GetFileAttributesW");
        int __stdcall rl_local_files_MultiByteToWideChar(uint32_t, uint32_t, const char*, int, uint16_t*, int) __asm__("MultiByteToWideChar");
      ]]
    end
    native = ffi.load("kernel32")
  end
  return native
end

function Files.ensure_dir()
  Files.base_dir()
  local win = directory_api()
  local path = appdata
  for _, name in ipairs({ "Fatshark", "Darktide", "realms_loadout" }) do
    path = path .. "/" .. name
    local wide = Mods.lua.ffi.new("uint16_t[?]", #path + 1)
    -- Match the process code page used by getenv and io.open, not the host OS.
    if win.rl_local_files_MultiByteToWideChar(0, 0, path, -1, wide, #path + 1) == 0 then
      return false, string.format("decode directory %s failed (Win32 error %s)", path, win.rl_local_files_GetLastError())
    end
    if win.rl_local_files_CreateDirectoryW(wide, nil) == 0 then
      local code = win.rl_local_files_GetLastError()
      local attributes = code == 183 and win.rl_local_files_GetFileAttributesW(wide) or 4294967295
      if attributes == 4294967295 or math.floor(attributes / 16) % 2 ~= 1 then
        return false, string.format("create directory %s failed (Win32 error %s)", path, code)
      end
    end
  end
  return true
end

function Files.open_write(path)
  local file = _io.open(path, "wb")
  if file then return file end
  local created, create_error = Files.ensure_dir()
  if not created then return nil, create_error end
  local open_error
  file, open_error = _io.open(path, "wb")
  if not file then return nil, string.format("open %s for writing failed: %s", path, tostring(open_error)) end
  return file
end

function Files.read_json(file_path)
  local file, open_error, error_code = _io.open(file_path, "rb")

  if not file then
    if error_code and error_code ~= 2 then error("read " .. file_path .. " failed: " .. tostring(open_error), 0) end
    return nil
  end

  local content, read_error = file:read("*all")

  file:close()

  if not content then error("read " .. file_path .. " failed: " .. tostring(read_error), 0) end

  local ok, decoded = pcall(cjson.decode, content)

  if not ok then
    error("parse " .. file_path .. " failed: " .. tostring(decoded), 0)
  end

  return decoded
end

local function replace_file(from, to)
  local ffi = Mods.lua.ffi
  if not pcall(ffi.typeof, "rl_local_files_replace_v1") then
    ffi.cdef[[
      typedef struct { int unused; } rl_local_files_replace_v1;
      int __stdcall rl_local_files_MoveFileExA(const char*, const char*, uint32_t) __asm__("MoveFileExA");
    ]]
  end
  local win = directory_api()
  if win.rl_local_files_MoveFileExA(from, to, 1) ~= 0 then return true end
  return false, "Win32 error " .. tostring(win.rl_local_files_GetLastError())
end

local function publish_json(path, data, initial)
  local ok, encoded = pcall(cjson.encode, data)
  if not ok then return false, tostring(encoded) end
  mod._persisted_json = mod._persisted_json or {}
  if not initial and mod._persisted_json[path] == encoded then return true end
  local temporary = path .. "." .. math.uuid() .. ".tmp"
  local file, reason = Files.open_write(temporary)
  if not file then return false, reason end
  local written, write_error = file:write(encoded)
  local closed, close_error = file:close()
  if written and closed then
    -- The Windows CRT rename protects a first import against a competing creator.
    local publish = initial and _os.rename or replace_file
    local renamed, rename_error = publish(temporary, path)
    if renamed then
      mod._persisted_json[path] = encoded
      return true, nil, true
    end
    reason = rename_error
  else
    reason = write_error or close_error
  end
  _os.remove(temporary)
  return false, "publish " .. path .. " failed: " .. tostring(reason)
end

function Files.write_json(path, data)
  return publish_json(path, data, false)
end

function Files.write_new_json(path, data)
  return publish_json(path, data, true)
end

mod._module_LocalFiles = Files
return Files
