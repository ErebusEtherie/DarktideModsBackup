---@class DarkLib
---@field screenshot DL_Screenshot

---@class DL_Capture
---@field available boolean  every API the capture needs loaded
---@field reason string?     why not, when not
---@field png fun(path: string, x: integer, y: integer, width: integer, height: integer): boolean, string?

local gdiplus_token

local function declare(ffi, guard, source)
	return pcall(ffi.typeof, guard) or pcall(ffi.cdef, source)
end

---@return DL_Capture
local function capture(File, ffi)
	local Capture = { available = false }

	local function unavailable(reason)
		Capture.reason = reason
		function Capture.png()
			return false, reason
		end
		return Capture
	end

	if not ffi then
		return unavailable("FFI unavailable")
	end

	local declared = declare(
		ffi,
		"DL_Capture_RECT",
		[[
        typedef struct {
            long left, top, right, bottom;
        } DL_Capture_RECT;

        typedef struct {
            uint32_t size;
            int32_t width, height;
            uint16_t planes, bit_count;
            uint32_t compression, image_size;
            int32_t x_pixels, y_pixels;
            uint32_t colours_used, colours_important;
        } DL_Capture_BITMAPINFOHEADER;

        typedef struct {
            DL_Capture_BITMAPINFOHEADER header;
            uint32_t colours[1];
        } DL_Capture_BITMAPINFO;

		void* GetDC(void* window);
		int ReleaseDC(void* window, void* dc);
		int GetSystemMetrics(int nIndex);

        void* CreateCompatibleDC(void* dc);
        void* CreateCompatibleBitmap(void* dc, int width, int height);
        void* SelectObject(void* dc, void* object);
        int DeleteObject(void* object);
        int DeleteDC(void* dc);

        int BitBlt(void* dst, int x, int y, int width, int height,
                   void* src, int src_x, int src_y, uint32_t rop);

        int GetDIBits(void* dc, void* bitmap, uint32_t start,
                      uint32_t lines, void* pixels,
                      DL_Capture_BITMAPINFO* info, uint32_t usage);
    ]]
	)

	declared = declared
		and declare(
			ffi,
			"DL_Capture_GUID",
			[[
        typedef struct {
            uint32_t data1;
            uint16_t data2, data3;
            uint8_t data4[8];
        } DL_Capture_GUID;

        typedef struct {
            uint32_t version;
            void* debug_callback;
            int suppress_background_thread;
            int suppress_external_codecs;
        } DL_Capture_GdiplusStartupInput;

        int GdiplusStartup(uintptr_t* token, const DL_Capture_GdiplusStartupInput* input, void* output);
        int GdipCreateBitmapFromScan0(int width, int height, int stride, int format,
                                      uint8_t* scan0, void** bitmap);
        int GdipSaveImageToFile(void* image, const uint16_t* filename,
                                const DL_Capture_GUID* encoder, const void* params);
        int GdipDisposeImage(void* image);

        int MultiByteToWideChar(uint32_t code_page, uint32_t flags, const char* str, int len,
                                uint16_t* wide, int wide_len);
    ]]
		)

	declared = declared
		and declare(
			ffi,
			"DL_Capture_POINT",
			[[
        typedef struct {
            long x, y;
        } DL_Capture_POINT;

        void* GetForegroundWindow();
        int GetClientRect(void* window, DL_Capture_RECT* rect);
        int ClientToScreen(void* window, DL_Capture_POINT* point);
    ]]
		)
	if not declared then
		return unavailable("FFI declarations failed")
	end

	local loaded, libs = pcall(function()
		return {
			user32 = ffi.load("user32"),
			gdi32 = ffi.load("gdi32"),
			gdiplus = ffi.load("gdiplus"),
			kernel32 = ffi.load("kernel32"),
		}
	end)
	if not loaded then
		return unavailable("system libraries unavailable: " .. tostring(libs))
	end
	local user32, gdi32, gdiplus, kernel32 = libs.user32, libs.gdi32, libs.gdiplus, libs.kernel32

	local CP_UTF8 = 65001
	local PIXEL_FORMAT_32BPP_RGB = 0x00022009

	local PNG_ENCODER = ffi.new("DL_Capture_GUID", {
		0x557CF406,
		0x1A04,
		0x11D3,
		{ 0x9A, 0x73, 0x00, 0x00, 0xF8, 0x1E, 0xF3, 0x2E },
	})

	local function wide(str)
		local len = kernel32.MultiByteToWideChar(CP_UTF8, 0, str, -1, nil, 0)
		assert(len > 0, "MultiByteToWideChar failed")
		local buf = ffi.new("uint16_t[?]", len)
		kernel32.MultiByteToWideChar(CP_UTF8, 0, str, -1, buf, len)
		return buf
	end

	local function start_gdiplus()
		if gdiplus_token then
			return
		end
		local token = ffi.new("uintptr_t[1]")
		local input = ffi.new("DL_Capture_GdiplusStartupInput", { 1 })
		local status = gdiplus.GdiplusStartup(token, input, nil)
		assert(status == 0, "GdiplusStartup failed: " .. tostring(status))
		gdiplus_token = token[0]
	end

	local function to_desktop(x, y, width, height)
		local window = user32.GetForegroundWindow()
		local lookup = rawget(_G, "RESOLUTION_LOOKUP")
		if window == nil or not lookup or not lookup.width or lookup.width <= 0 then
			return x, y, width, height
		end
		local client = ffi.new("DL_Capture_RECT")
		local origin = ffi.new("DL_Capture_POINT")
		if user32.GetClientRect(window, client) == 0 or user32.ClientToScreen(window, origin) == 0 then
			return x, y, width, height
		end
		local scale_x = tonumber(client.right - client.left) / lookup.width
		local scale_y = tonumber(client.bottom - client.top) / lookup.height
		return math.floor(tonumber(origin.x) + x * scale_x + 0.5),
			math.floor(tonumber(origin.y) + y * scale_y + 0.5),
			math.floor(width * scale_x + 0.5),
			math.floor(height * scale_y + 0.5)
	end

	function Capture.png(path, x, y, width, height)
		local screen, memdc, bitmap, previous
		local temp_path = path .. ".tmp"

		local ok, err = pcall(function()
			x, y, width, height = to_desktop(x, y, width, height)
			assert(width > 0 and height > 0, "Invalid capture dimensions")
			assert(width <= 16384 and height <= 16384, "Capture too large")

			screen = user32.GetDC(ffi.NULL)
			assert(screen ~= nil and screen ~= ffi.NULL, "GetDC failed")

			memdc = gdi32.CreateCompatibleDC(screen)
			assert(memdc ~= nil and memdc ~= ffi.NULL, "CreateCompatibleDC failed")

			bitmap = gdi32.CreateCompatibleBitmap(screen, width, height)
			assert(bitmap ~= nil and bitmap ~= ffi.NULL, "CreateCompatibleBitmap failed")

			previous = gdi32.SelectObject(memdc, bitmap)
			assert(previous ~= nil and previous ~= ffi.NULL, "SelectObject failed")

			assert(gdi32.BitBlt(memdc, 0, 0, width, height, screen, x, y, 0x00CC0020) ~= 0, "BitBlt failed")

			gdi32.SelectObject(memdc, previous)
			previous = nil

			local bytes = width * height * 4
			local pixels = ffi.new("uint8_t[?]", bytes)
			local info = ffi.new("DL_Capture_BITMAPINFO")

			info.header.size = ffi.sizeof("DL_Capture_BITMAPINFOHEADER")
			info.header.width = width
			info.header.height = -height
			info.header.planes = 1
			info.header.bit_count = 32
			info.header.compression = 0
			info.header.image_size = bytes

			assert(gdi32.GetDIBits(screen, bitmap, 0, height, pixels, info, 0) == height, "GetDIBits failed")

			start_gdiplus()
			File.ensure_dir(File.dir_of(path))
			local image = ffi.new("void*[1]")
			local status =
				gdiplus.GdipCreateBitmapFromScan0(width, height, width * 4, PIXEL_FORMAT_32BPP_RGB, pixels, image)
			assert(status == 0, "GdipCreateBitmapFromScan0 failed: " .. tostring(status))
			status = gdiplus.GdipSaveImageToFile(image[0], wide(temp_path), PNG_ENCODER, nil)
			gdiplus.GdipDisposeImage(image[0])
			assert(status == 0, "GdipSaveImageToFile failed: " .. tostring(status))

			Mods.lua.os.remove(path)
			assert(Mods.lua.os.rename(temp_path, path), "could not move the image into place")
		end)

		if previous ~= nil then
			pcall(function()
				gdi32.SelectObject(memdc, previous)
			end)
		end
		if bitmap ~= nil then
			pcall(function()
				gdi32.DeleteObject(bitmap)
			end)
		end
		if memdc ~= nil then
			pcall(function()
				gdi32.DeleteDC(memdc)
			end)
		end
		if screen ~= nil then
			pcall(function()
				user32.ReleaseDC(ffi.NULL, screen)
			end)
		end

		if not ok then
			return false, tostring(err)
		end

		return true
	end

	Capture.available = true
	return Capture
end

---@param mod mod
return function(mod)
	---@class DL_Screenshot
	local Screenshot = {}

	local File = mod.dl.file
	local _io = Mods.lua.io
	local _os = Mods.lua.os

	---@type DL_Capture?
	local capture_module

	---@return DL_Capture
	local function capturer()
		capture_module = capture_module or capture(mod.dl.file, Mods.lua.ffi)
		return capture_module
	end

	---@return boolean available
	---@return string? reason  why not
	function Screenshot.can_gdi_screenshot()
		local module = capturer()
		return module.available, module.reason
	end

	---@param path string
	---@return boolean ok
	---@return string? err
	function Screenshot.take_gdi_screenshot(path, x, y, w, h)
		return capturer().png(path, x, y, w, h)
	end

	---@return boolean
	function Screenshot.can_native_screenshot()
		return rawget(_G, "Application") ~= nil and Application.save_render_target ~= nil
	end

	local DDS_HEADER = 128
	local DDS_DX10_HEADER = 148
	local DDSD_PITCH = 0x8
	local DDSD_MIPMAPCOUNT = 0x20000
	local DDSD_LINEARSIZE = 0x80000
	local DDPF_RGB = 0x40

	local DXGI_BYTES = {
		[2] = 16, 
		[10] = 8, 
		[11] = 8, 
		[24] = 4, 
		[26] = 4, 
		[28] = 4, 
		[29] = 4, 
		[87] = 4, 
		[88] = 4, 
		[91] = 4, 
		[93] = 4, 
	}

	local DXGI_RGBA8 = { [28] = 87, [29] = 91, [87] = 28, [88] = 28, [91] = 29, [93] = 29 }

	local function u32(data, offset)
		local b1, b2, b3, b4 = data:byte(offset + 1, offset + 4)
		return b1 + b2 * 0x100 + b3 * 0x10000 + b4 * 0x1000000
	end

	local function u32_bytes(value)
		return string.char(value % 0x100, math.floor(value / 0x100) % 0x100, math.floor(value / 0x10000) % 0x100,
			math.floor(value / 0x1000000) % 0x100)
	end

	---@param data string
	---@return table? layout  { width, height, bytes_per_pixel, stride, pixels_at (0-based), format }
	---@return string? err
	function Screenshot.dds_layout(data)
		if #data < DDS_HEADER or data:sub(1, 4) ~= "DDS " then
			return nil, "not a DDS file"
		end
		local layout = { height = u32(data, 12), width = u32(data, 16), pixels_at = DDS_HEADER }
		local pixel_flags = u32(data, 80)
		local four_cc = data:sub(85, 88)
		if four_cc == "DX10" then
			local format = u32(data, 128)
			layout.format = "DXGI " .. format
			layout.bytes_per_pixel = DXGI_BYTES[format]
			layout.rgba8 = DXGI_RGBA8[format] ~= nil
			layout.dxgi_format = format
			layout.pixels_at = DDS_DX10_HEADER
		elseif bit.band(pixel_flags, DDPF_RGB) ~= 0 then
			layout.format = "RGB " .. u32(data, 88) .. "bpp"
			layout.bytes_per_pixel = u32(data, 88) / 8
			layout.rgba8 = layout.bytes_per_pixel == 4
		else
			layout.format = "fourCC " .. four_cc
		end
		if not layout.bytes_per_pixel then
			return nil, "unsupported pixel format: " .. layout.format
		end
		local flags, pitch = u32(data, 8), u32(data, 20)
		layout.stride = (bit.band(flags, DDSD_PITCH) ~= 0 and pitch > 0) and pitch
			or layout.width * layout.bytes_per_pixel
		return layout
	end

	---@param data string
	---@param swap_red_blue boolean?
	---@param file file*?
	---@return string? cropped
	---@return string? err
	function Screenshot.dds_crop(data, x, y, w, h, swap_red_blue, file)
		local layout, err = Screenshot.dds_layout(data)
		if not layout then
			return nil, err
		end
		if x < 0 or y < 0 or w <= 0 or h <= 0 or x + w > layout.width or y + h > layout.height then
			return nil, string.format("box %d,%d %dx%d outside the %dx%d image", x, y, w, h, layout.width, layout.height)
		end
		local bpp, stride = layout.bytes_per_pixel, layout.stride
		local size = file and file:seek("end") or #data
		if size < layout.pixels_at + stride * (y + h) then
			return nil, "file shorter than its header says"
		end
		local flags = u32(data, 8)
		flags = bit.bor(bit.band(flags, bit.bnot(DDSD_LINEARSIZE + DDSD_MIPMAPCOUNT)), DDSD_PITCH)
		local swap = swap_red_blue and layout.rgba8

		local tail = data:sub(93, layout.pixels_at)
		if swap and layout.dxgi_format then
			tail = tail:sub(1, 128 - 92) .. u32_bytes(DXGI_RGBA8[layout.dxgi_format]) .. tail:sub(128 - 92 + 5)
		elseif swap then

			tail = tail:sub(9, 12) .. tail:sub(5, 8) .. tail:sub(1, 4) .. tail:sub(13)
		end
		local parts = {
			data:sub(1, 8),
			u32_bytes(flags),
			u32_bytes(h),
			u32_bytes(w),
			u32_bytes(w * bpp),
			data:sub(25, 28), 
			u32_bytes(0), 
			data:sub(33, 92),
			tail,
		}
		local row_bytes = w * bpp
		for row = y, y + h - 1 do
			local from = layout.pixels_at + row * stride + x * bpp + 1
			local bytes
			if file then
				file:seek("set", from - 1)
				bytes = file:read(row_bytes) or ""
			else
				bytes = data:sub(from, from + row_bytes - 1)
			end
			if swap then
				bytes = bytes:gsub("(.)(.)(.)(.)", "%3%2%1%4")
			end
			parts[#parts + 1] = bytes
		end
		return table.concat(parts)
	end

	---@class DL_NativeScreenshot
	---@field full_path string  the whole frame, removed once cropped
	---@field path string
	---@field x integer
	---@field y integer
	---@field w integer
	---@field h integer

	---@param path string
	---@return DL_NativeScreenshot? capture
	---@return string? err
	function Screenshot.take_native_screenshot(path, x, y, w, h)
		if w <= 0 or h <= 0 then
			return nil, "Invalid capture dimensions"
		end
		path = File.sanitize_path(path)
		local full_path = path .. ".frame.dds"
		File.ensure_dir(File.dir_of(path))
		_os.remove(path)
		_os.remove(full_path)

		local saved, save_err = pcall(Application.save_render_target, "back_buffer", full_path)
		if not saved then
			return nil, "save_render_target failed: " .. tostring(save_err)
		end
		return { full_path = full_path, path = path, x = x, y = y, w = w, h = h }
	end

	---@param capture DL_NativeScreenshot
	---@return boolean ok
	---@return string? err
	---@return boolean? pending
	function Screenshot.poll_native_screenshot(capture)
		local file = _io.open(capture.full_path, "rb")
		if not file then
			return false, "no frame written at " .. capture.full_path, true
		end

		local header = file:read(DDS_DX10_HEADER) or ""
		if #header < DDS_DX10_HEADER then
			file:close()
			return false, "frame still being written", true
		end
		local layout, err = Screenshot.dds_layout(header)
		if not layout then
			file:close()

			return false, err, err == "not a DDS file"
		end
		if file:seek("end") < layout.pixels_at + layout.stride * layout.height then
			file:close()
			return false, "frame still being written", true
		end

		local lookup = rawget(_G, "RESOLUTION_LOOKUP")
		local scale_x = (lookup and lookup.width and lookup.width > 0) and layout.width / lookup.width or 1
		local scale_y = (lookup and lookup.height and lookup.height > 0) and layout.height / lookup.height or 1
		local x, y = math.floor(capture.x * scale_x + 0.5), math.floor(capture.y * scale_y + 0.5)
		local w, h = math.floor(capture.w * scale_x + 0.5), math.floor(capture.h * scale_y + 0.5)
		w, h = math.min(w, layout.width - x), math.min(h, layout.height - y)

		local cropped, crop_err = Screenshot.dds_crop(header, x, y, w, h, true, file)
		file:close()
		_os.remove(capture.full_path)
		if not cropped then
			return false, crop_err
		end
		if not cropped:find("[^%z]", layout.pixels_at + 1) then
			return false, "captured image is blank"
		end
		local written, write_err = File.write(capture.path, cropped, "wb")
		if not written then
			return false, "could not write " .. capture.path .. ": " .. tostring(write_err)
		end
		return true
	end

	return Screenshot
end
