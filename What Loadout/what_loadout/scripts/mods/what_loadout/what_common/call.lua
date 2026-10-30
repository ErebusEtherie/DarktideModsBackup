-- Shared What-mod safe method invocation.
--
-- This deliberately covers only the repeated object-method case. Callers
-- that need multiple return values, custom error handling, or a plain function
-- call should keep their local pcall instead.
local Call = {
	API_VERSION = 1,
}

function Call.method(object, method, ...)
	local fn = object and object[method]

	if type(fn) ~= "function" then
		return nil
	end

	local ok, value = pcall(fn, object, ...)

	if ok then
		return value
	end

	return nil
end

return Call
