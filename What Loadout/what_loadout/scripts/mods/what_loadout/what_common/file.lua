-- Stateless checked file primitives shared by What mod owners.
local File = {}

function File.file_not_found(err)
	if type(err) == "number" then return err == 2 end
	local message = string.lower(tostring(err or ""))
	return message == "missing"
		or message:find("no such file", 1, true) ~= nil
		or message:find("not found", 1, true) ~= nil
		or message:find("cannot find the file", 1, true) ~= nil
		or message:find("system cannot find", 1, true) ~= nil
		or message:find("file does not exist", 1, true) ~= nil
end

function File.open(io_lib, path, mode)
	if not io_lib or type(io_lib.open) ~= "function" then return nil, "file access is unavailable" end
	local ok, handle, err = pcall(io_lib.open, path, mode or "r")
	if not ok then return nil, handle end
	return handle, err
end

function File.close(handle)
	if not handle then return true end
	local ok, closed, err = pcall(handle.close, handle)
	if not ok then return false, closed end
	if closed == nil or closed == false then return false, err end
	return true
end

function File.read_all(path, io_lib, mode)
	if not io_lib or type(io_lib.open) ~= "function" then
		return nil, "io", "file access is unavailable"
	end
	local handle, open_error = File.open(io_lib, path, mode)
	if not handle then
		return nil, File.file_not_found(open_error) and "missing" or "open", open_error
	end
	local ok, text, read_error = pcall(handle.read, handle, "*a")
	local closed, close_error = File.close(handle)
	if not ok or type(text) ~= "string" then return nil, "read", read_error or text end
	if not closed then return nil, "read", close_error end
	return text
end

function File.path_exists(path, io_lib)
	local handle = File.open(io_lib, path, "r")
	if not handle then return false end
	File.close(handle)
	return true
end

function File.remove(path, os_lib)
	if not path then return true end
	if not os_lib or type(os_lib.remove) ~= "function" then return false, "remove is unavailable" end
	local ok, removed, err = pcall(os_lib.remove, path)
	if not ok then return false, removed end
	if removed == nil or removed == false then return false, err end
	return true
end

function File.rename(os_lib, source, target)
	if not os_lib or type(os_lib.rename) ~= "function" then return false end
	local ok, renamed = pcall(os_lib.rename, source, target)
	return ok and renamed == true
end

local function write_file(path, text, io_lib, os_lib, mode, require_flush)
	local handle, open_error = File.open(io_lib, path, mode or "w")
	if not handle then return false, open_error end
	local wrote_ok, wrote, write_error = pcall(handle.write, handle, text)
	local flush_ok, flushed, flush_error = true, true, nil
	if type(handle.flush) == "function" then
		flush_ok, flushed, flush_error = pcall(handle.flush, handle)
	elseif require_flush then
		flush_ok, flushed, flush_error = false, nil, "flush is unavailable"
	end
	local closed, close_error = File.close(handle)
	if not wrote_ok or wrote == nil or wrote == false then
		return false, write_error or wrote
	end
	if not flush_ok or flushed == nil or flushed == false then
		return false, flush_error or flushed
	end
	if not closed then return false, close_error end
	return true
end

function File.write_checked(path, text, io_lib, os_lib, mode, require_flush)
	return write_file(path, text, io_lib, os_lib, mode, require_flush)
end

local function backup_file(source, backup, io_lib, os_lib, read_mode, write_mode, require_flush)
	local data, status, read_error = File.read_all(source, io_lib, read_mode or "rb")
	if not data then return false, read_error or status end
	local staged = backup .. ".tmp"
	local wrote, write_error = write_file(staged, data, io_lib, os_lib,
		write_mode or "wb", require_flush)
	if not wrote then File.remove(staged, os_lib); return false, write_error end
	if File.rename(os_lib, staged, backup) then return true end
	-- The current destination is still intact, so replacing its older backup is safe.
	if File.path_exists(backup, io_lib) and not File.remove(backup, os_lib) then
		File.remove(staged, os_lib)
		return false, "could not rotate previous backup"
	end
	if File.rename(os_lib, staged, backup) then return true end
	File.remove(staged, os_lib)
	return false, "could not install backup"
end

function File.replace_temp(temp_path, destination, io_lib, os_lib, mode, require_flush)
	if File.rename(os_lib, temp_path, destination) then return true end
	if not File.path_exists(destination, io_lib) then
		if File.rename(os_lib, temp_path, destination) then return true end
		File.remove(temp_path, os_lib)
		return false, "could not replace destination"
	end
	local backup = destination .. ".bak"
	local backed, backup_error = backup_file(destination, backup, io_lib, os_lib,
		mode == "wb" and "rb" or "r", mode == "wb" and "wb" or "w", require_flush)
	if not backed then File.remove(temp_path, os_lib); return false, backup_error end
	if not File.remove(destination, os_lib) then
		File.remove(temp_path, os_lib)
		return false, "could not remove the backed-up destination"
	end
	if File.rename(os_lib, temp_path, destination) then return true end
	File.remove(temp_path, os_lib)
	return false, "could not replace destination; the previous file is in .bak"
end

function File.write_atomic(path, text, io_lib, os_lib, mode, require_flush)
	local temp_path = path .. ".tmp"
	local wrote, write_error = write_file(temp_path, text, io_lib, os_lib,
		mode or "w", require_flush)
	if not wrote then File.remove(temp_path, os_lib); return false, write_error end
	return File.replace_temp(temp_path, path, io_lib, os_lib, mode, require_flush)
end

function File.preserve_corrupt(path, io_lib, os_lib)
	local suffix = 0
	local candidate = path .. ".corrupt"
	while File.path_exists(candidate, io_lib) and suffix < 100 do
		suffix = suffix + 1
		candidate = path .. ".corrupt." .. tostring(suffix)
	end
	if File.path_exists(candidate, io_lib) then
		return false, "all 101 damaged-file preservation names are occupied"
	end
	if not File.rename(os_lib, path, candidate) then
		return false, "could not preserve damaged file as " .. candidate
	end
	return true, candidate
end

function File.restore_backup(path, contents, io_lib, os_lib, mode, require_flush)
	local staged = path .. ".restore.tmp"
	local wrote, write_error = write_file(staged, contents, io_lib, os_lib,
		mode or "w", require_flush)
	if not wrote then File.remove(staged, os_lib); return false, write_error end
	if File.path_exists(path, io_lib) then
		local preserved, preserve_error = File.preserve_corrupt(path, io_lib, os_lib)
		if not preserved then File.remove(staged, os_lib); return false, preserve_error end
	end
	if not File.rename(os_lib, staged, path) then
		return false, "could not install the verified backup; the damaged file remains preserved"
	end
	return true
end

function File.directory_exists(path, os_lib)
	if not os_lib or type(os_lib.rename) ~= "function" then return false end
	local ok, _, code = os_lib.rename(path, path)
	return ok == true or code == 13
end

function File.microsoft_store_client(application, override)
	if override ~= nil then return override == true end
	if application and type(application.xbox_live) == "function" then
		local ok, enabled = pcall(application.xbox_live)
		return ok and enabled == true
	end
	return false
end

function File.game_directory(appdata, microsoft_store, os_lib)
	if type(appdata) ~= "string" or appdata == "" then return nil end
	appdata = appdata:gsub("\\", "/"):gsub("/+$", "")
	local steam = appdata .. "/Fatshark/Darktide"
	local microsoft = appdata .. "/Fatshark/MicrosoftStore/Darktide"
	local preferred = microsoft_store == true and microsoft or steam
	local alternate = preferred == microsoft and steam or microsoft
	return File.directory_exists(preferred, os_lib) and preferred
		or File.directory_exists(alternate, os_lib) and alternate
		or preferred
end

return File
