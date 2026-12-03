local lua_io = Mods and Mods.lua and Mods.lua.io
local lua_os = Mods and Mods.lua and Mods.lua.os
local ffi = Mods and Mods.lua and Mods.lua.ffi

local FS = {}

FS.available = (lua_io ~= nil and lua_os ~= nil)

local native = nil

if ffi then
	ffi.cdef([[
		typedef struct {
			uint32_t dwFileAttributes;
			uint32_t ftCreationLow;
			uint32_t ftCreationHigh;
			uint32_t ftAccessLow;
			uint32_t ftAccessHigh;
			uint32_t ftWriteLow;
			uint32_t ftWriteHigh;
			uint32_t nFileSizeHigh;
			uint32_t nFileSizeLow;
			uint32_t dwReserved0;
			uint32_t dwReserved1;
			char cFileName[260];
			char cAlternateFileName[14];
		} RECOLL_FIND_DATA;
		void* replays_find_first(const char* lpFileName, RECOLL_FIND_DATA* lpFindFileData) __asm__("FindFirstFileA");
		int replays_find_next(void* hFindFile, RECOLL_FIND_DATA* lpFindFileData) __asm__("FindNextFileA");
		int replays_find_close(void* hFindFile) __asm__("FindClose");
		int replays_create_directory(const char* lpPathName, void* lpSecurityAttributes) __asm__("CreateDirectoryA");
		uint32_t replays_file_attributes(const char* lpFileName) __asm__("GetFileAttributesA");
	]])

	native = ffi
end

local INVALID_HANDLE = -1
local INVALID_ATTRS = 4294967295

local function normalize(path)
	return (string.gsub(path, "\\", "/"))
end

FS.normalize = normalize

function FS.join(a, b)
	if not a or a == "" then
		return b
	end

	if string.sub(a, -1) ~= "/" then
		a = a .. "/"
	end

	return a .. b
end

function FS.exists(path)
	if native then
		return tonumber(native.C.replays_file_attributes(path)) ~= INVALID_ATTRS
	end

	if not lua_io then
		return false
	end

	local f = lua_io.open(path, "rb")

	if f then
		f:close()

		return true
	end

	return false
end

function FS.is_dir(path)
	if native then
		local attrs = tonumber(native.C.replays_file_attributes(path))

		if attrs == INVALID_ATTRS then
			return false
		end

		return bit.band(attrs, 16) ~= 0
	end

	if not lua_os then
		return false
	end

	local ok, _, code = lua_os.rename(path, path)

	if not ok and code == 13 then
		return true
	end

	return ok and true or false
end

function FS.make_dir(path)
	if FS.is_dir(path) then
		return true
	end

	if native then
		native.C.replays_create_directory(path, nil)

		if FS.is_dir(path) then
			return true
		end
	end

	if lua_os then
		lua_os.execute('mkdir "' .. string.gsub(path, "/", "\\") .. '"')
	end

	return FS.is_dir(path)
end

function FS.make_dir_recursive(path)
	path = normalize(path)

	if FS.is_dir(path) then
		return true
	end

	local parts = {}

	for part in string.gmatch(path, "[^/]+") do
		parts[#parts + 1] = part
	end

	local acc = ""

	for i = 1, #parts do
		acc = i == 1 and parts[i] or (acc .. "/" .. parts[i])

		if i > 1 or string.find(parts[i], ":") == nil then
			FS.make_dir(acc)
		end
	end

	return FS.is_dir(path)
end

function FS.list(dir, extension)
	local out = {}

	if native then
		local data = native.new("RECOLL_FIND_DATA[1]")
		local pattern = string.gsub(dir, "/", "\\") .. "\\*." .. extension
		local handle = native.C.replays_find_first(pattern, data)

		if native.cast("intptr_t", handle) ~= INVALID_HANDLE then
			repeat
				local name = native.string(data[0].cFileName)

				if bit.band(data[0].dwFileAttributes, 16) == 0 then
					out[#out + 1] = {
						name = name,
						size = data[0].nFileSizeLow + data[0].nFileSizeHigh * 4294967296,
						write_high = data[0].ftWriteHigh,
						write_low = data[0].ftWriteLow,
					}
				end
			until native.C.replays_find_next(handle, data) == 0

			native.C.replays_find_close(handle)
		end

		return out
	end

	if lua_io and lua_io.popen then
		local cmd = 'dir /b /a-d "' .. string.gsub(dir, "/", "\\") .. '\\*.' .. extension .. '" 2>nul'
		local pipe = lua_io.popen(cmd, "r")

		if pipe then
			for line in pipe:lines() do
				line = string.gsub(line, "^%s*(.-)%s*$", "%1")

				if line ~= "" then
					out[#out + 1] = { name = line, size = 0 }
				end
			end

			pipe:close()
		end
	end

	return out
end

function FS.open_write(path)
	if not lua_io then
		return nil
	end

	return (lua_io.open(path, "wb"))
end

function FS.read_all(path)
	if not lua_io then
		return nil
	end

	local f = lua_io.open(path, "rb")

	if not f then
		return nil
	end

	local data = f:read("*a")

	f:close()

	return data
end

function FS.read_range(path, offset, length)
	if not lua_io then
		return nil
	end

	local f = lua_io.open(path, "rb")

	if not f then
		return nil
	end

	f:seek("set", offset)

	local data = f:read(length)

	f:close()

	return data
end

function FS.size(path)
	if not lua_io then
		return 0
	end

	local f = lua_io.open(path, "rb")

	if not f then
		return 0
	end

	local n = f:seek("end")

	f:close()

	return n
end

function FS.remove(path)
	if not lua_os then
		return false
	end

	return lua_os.remove(path) == true
end

function FS.rename(from, to)
	if not lua_os then
		return false
	end

	return lua_os.rename(from, to) == true
end

function FS.appdata_dir()
	if not lua_os or not lua_os.getenv then
		return nil
	end

	local appdata = lua_os.getenv("APPDATA")

	if type(appdata) ~= "string" or appdata == "" then
		return nil
	end

	return normalize(appdata) .. "/Fatshark/Darktide"
end

function FS.time()
	if lua_os and lua_os.time then
		return lua_os.time()
	end

	return 0
end

function FS.date(fmt, t)
	if lua_os and lua_os.date then
		return lua_os.date(fmt, t)
	end

	return ""
end

return FS
