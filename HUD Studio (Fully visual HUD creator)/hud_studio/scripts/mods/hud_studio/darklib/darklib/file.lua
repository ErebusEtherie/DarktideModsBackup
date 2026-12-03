---@class DarkLib
---@field file DL_File

---@param mod mod
return function(mod)
	---@class DL_File
	local File = {}

	local _io = Mods.lua.io
	local _os = Mods.lua.os

	local _mod_directory = ".\\..\\mods\\"

	---@type table<string, boolean>
	local ensured = {}

	---@param path string?
	---@return string?
	function File.sanitize_path(path)
		if not path then
			return path
		end

		return (path:gsub("/+", "\\"):gsub("\\+$", ""))
	end

	---@param path string
	---@return boolean
	---@return string? err
	function File.exists(path)
		path = File.sanitize_path(path)
		local ok, err, code = _os.rename(path, path)
		if not ok then
			if code == 13 then
				return true
			end
			return false, err
		end
		return true
	end

	---@param path string
	---@return boolean
	function File.is_dir(path)
		return (File.exists(File.sanitize_path(path) .. "\\"))
	end

	---@param path string?
	---@return boolean
	function File.is_file_path(path)
		local last = tostring(path or ""):match("[^\\/]+$")
		return last ~= nil and last:find("%.[^%.]+$") ~= nil
	end

	---@param path string
	---@return string
	function File.dir_of(path)
		local sanitized = File.sanitize_path(path)
		if not File.is_file_path(sanitized) then
			return sanitized
		end
		return sanitized:match("^(.*)\\[^\\]*$") or sanitized
	end

	---@param path string
	---@return boolean
	function File.file_exists(path)
		local f = _io.open(File.sanitize_path(path), "r")
		if f == nil then
			return false
		end
		_io.close(f)
		return true
	end

	local _ffi = Mods.lua.ffi
	if _ffi then
		pcall(_ffi.cdef, "int CreateDirectoryA(const char* lpPathName, void* lpSecurityAttributes);")
	end

	---@param win_path string  sanitized
	---@return boolean created
	local function mkdir_native(win_path)
		if not _ffi then
			return false
		end
		local called = pcall(function()
			local prefix = ""
			for segment, separator in win_path:gmatch("([^\\]+)(\\?)") do
				prefix = prefix .. segment

				if not segment:match("^%a:$") and segment ~= "." and segment ~= ".." then
					_ffi.C.CreateDirectoryA(prefix, nil)
				end
				prefix = prefix .. separator
			end
		end)
		return called and File.exists(win_path)
	end

	---@param dir string
	function File.ensure_dir(dir)
		local win_path = File.sanitize_path(dir)
		if ensured[win_path] then
			return
		end
		if not File.exists(win_path) and not mkdir_native(win_path) then
			_os.execute('mkdir "' .. win_path .. '"')
		end
		ensured[win_path] = true
	end

	if _ffi then
		pcall(
			_ffi.cdef,
			"void* ShellExecuteA(void* hwnd, const char* lpOperation, const char* lpFile, const char* lpParameters, const char* lpDirectory, int nShowCmd);"
		)
	end

	---@param dir string
	function File.open_dir(dir)
		local win_path = File.sanitize_path(dir)
		File.ensure_dir(win_path)
		local opened = _ffi ~= nil
			and pcall(function()

				local status = _ffi.load("shell32").ShellExecuteA(nil, "open", win_path, nil, nil, 1)
				if tonumber(_ffi.cast("intptr_t", status)) <= 32 then
					error("ShellExecute refused")
				end
			end)
		if not opened then
			_os.execute('start "" "' .. win_path .. '"')
		end
	end

	---@param path string
	---@param binary boolean?
	---@return string? text
	---@return string? reason
	function File.read(path, binary)
		local f = _io.open(File.sanitize_path(path), binary and "rb" or "r")
		if not f then
			return nil, "no such file"
		end
		local text = f:read("*all")
		f:close()
		return text
	end

	---@param path string
	---@param text string
	---@param mode "w"|"a"|"wb"|nil
	---@return boolean ok
	---@return string? err
	function File.write(path, text, mode)
		path = File.sanitize_path(path)
		if path then

			File.ensure_dir(File.dir_of(path))
		end
		local f, err = _io.open(path, mode or "w")
		if not f then
			return false, err
		end
		f:write(text)
		f:close()
		return true
	end

	---@param path string
	---@return boolean removed
	function File.remove(path)
		return type(_os.remove) == "function" and _os.remove(File.sanitize_path(path)) ~= nil
	end

	---@param path string
	---@param text string
	---@return boolean ok
	---@return string? err
	function File.append(path, text)
		return File.write(path, text, "a")
	end

	if _ffi then

		pcall(
			_ffi.cdef,
			[[
			typedef struct {
				uint32_t attributes;
				uint32_t times[6];
				uint32_t size_high, size_low, reserved0, reserved1;
				char name[260];
				char alternate_name[14];
			} DL_FindData;
			void* FindFirstFileA(const char* lpFileName, DL_FindData* lpFindFileData);
			int FindNextFileA(void* hFindFile, DL_FindData* lpFindFileData);
			int FindClose(void* hFindFile);
		]]
		)
	end

	---@class DL_FoundEntry
	---@field name string
	---@field directory boolean
	---@field created number  FILETIME ticks
	---@field modified number  FILETIME ticks, last write

	---@param pattern string  sanitized
	---@return DL_FoundEntry[]? entries
	local function list_native(pattern)
		if not _ffi then
			return nil
		end
		local entries = {}
		local called = pcall(function()
			local found = _ffi.new("DL_FindData")
			local handle = _ffi.C.FindFirstFileA(pattern, found)

			if _ffi.cast("intptr_t", handle) == -1 then
				return
			end
			repeat
				entries[#entries + 1] = {
					name = _ffi.string(found.name),

					directory = math.floor(tonumber(found.attributes) / 16) % 2 == 1,

					created = tonumber(found.times[1]) * 4294967296 + tonumber(found.times[0]),

					modified = tonumber(found.times[5]) * 4294967296 + tonumber(found.times[4]),
				}
			until _ffi.C.FindNextFileA(handle, found) == 0
			_ffi.C.FindClose(handle)
		end)
		return called and entries or nil
	end

	---@param path string
	---@return number?
	function File.modified(path)
		local entries = list_native(File.sanitize_path(path))
		return entries and entries[1] and entries[1].modified
	end

	---@param command string
	---@return string[] lines
	local function shell_lines(command)
		local lines = {}
		local listing = type(_io.popen) == "function" and _io.popen(command)
		if listing then
			for line in listing:lines() do
				lines[#lines + 1] = line
			end
			listing:close()
		end
		return lines
	end

	---@param dir string
	---@param extension string  without the dot, e.g. "md"
	---@return string[] names
	function File.list(dir, extension)
		local pattern = File.sanitize_path(dir) .. "\\*." .. extension
		local entries = list_native(pattern)
		local names
		if entries then
			names = {}
			for i = 1, #entries do
				names[i] = entries[i].name
			end
		else

			names = shell_lines('dir /b "' .. pattern .. '" 2>nul')
		end
		table.sort(names)
		return names
	end

	---@param dir string
	---@return string[] names
	function File.list_dirs(dir)
		local win_path = File.sanitize_path(dir)
		local entries = list_native(win_path .. "\\*")
		if not entries then

			return shell_lines('dir /b /a:d /o:d /t:c "' .. win_path .. '" 2>nul')
		end
		---@type DL_FoundEntry[]
		local dirs = {}
		for i = 1, #entries do
			local entry = entries[i]
			if entry.directory and entry.name ~= "." and entry.name ~= ".." then
				dirs[#dirs + 1] = entry
			end
		end
		table.sort(dirs, function(a, b)
			if a.created ~= b.created then
				return a.created < b.created
			end
			return a.name < b.name
		end)
		local names = {}
		for i = 1, #dirs do
			names[i] = dirs[i].name
		end
		return names
	end

	---@param path string
	---@return integer?
	function File.size(path)
		local f = _io.open(File.sanitize_path(path), "rb")
		if not f then
			return nil
		end
		local size = f:seek("end")
		f:close()
		return size
	end

	---@param from string
	---@param to string
	---@return boolean ok
	---@return string? err
	function File.copy(from, to)
		local source, open_err = _io.open(File.sanitize_path(from), "rb")
		if not source then
			return false, open_err
		end
		local bytes = source:read("*all")
		source:close()

		to = File.sanitize_path(to)
		File.ensure_dir(File.dir_of(to))
		local target, write_err = _io.open(to, "wb")
		if not target then
			return false, write_err
		end
		target:write(bytes)
		target:close()
		return true
	end

	---@param base string  already ends in "\"
	---@param path string?
	---@return string
	local function resolved(base, path)
		if path == nil or path == "" then
			return base
		end

		local full = File.sanitize_path(base .. path)
		return File.is_file_path(full) and full or (full .. "\\")
	end

	---@param path string?
	---@return string
	function File.appdata(path)
		return resolved(_os.getenv("APPDATA") .. "\\Fatshark\\Darktide\\" .. mod:get_name() .. "\\", path)
	end

	---@param path string?
	---@return string
	function File.mods(path)
		return resolved(_mod_directory, path)
	end

	---@param path string?
	---@return string
	function File.user_mods(path)
		return resolved(_os.getenv("APPDATA") .. "\\Fatshark\\Darktide\\mods\\", path)
	end

	---@param format string?  defaults to "%Y-%m-%d_%H-%M-%S"
	---@param time number?  unix seconds; defaults to now
	---@return string?
	function File.stamp(format, time)
		if type(_os.date) ~= "function" then
			return nil
		end
		format = format or "%Y-%m-%d_%H-%M-%S"
		local ok, stamp
		if time then
			ok, stamp = pcall(_os.date, format, time)
		else
			ok, stamp = pcall(_os.date, format)
		end
		if ok and type(stamp) == "string" then
			return stamp
		end
		return nil
	end

	return File
end
