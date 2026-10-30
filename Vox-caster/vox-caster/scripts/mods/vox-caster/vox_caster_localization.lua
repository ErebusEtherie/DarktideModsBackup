local mod = get_mod("vox-caster")
local localization = mod:io_dofile("vox-caster/scripts/mods/vox-caster/vox_caster_localization_core")
local class_localization = mod:io_dofile("vox-caster/scripts/mods/vox-caster/vox_caster_localization_classes")

for key, value in pairs(class_localization) do
	localization[key] = value
end

return localization
