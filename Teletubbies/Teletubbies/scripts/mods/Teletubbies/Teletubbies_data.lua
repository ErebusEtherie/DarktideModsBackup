local mod = get_mod("Teletubbies")
return {
    name = mod:localize("mod_name"),
    description = mod:localize("mod_description"),
    is_togglable = true,
    allow_rehooking = true,
    options = { widgets = {
        {
            setting_id = "variant",
            type = "dropdown",
            default_value = "random",
            options = {
                { text = "variant_random", value = "random" },
                { text = "variant_po", value = "po" },
                { text = "variant_dipsy", value = "dipsy" },
                { text = "variant_laalaa", value = "laalaa" },
                { text = "variant_tinkywinky", value = "tinkywinky" },
            },
        },
    } },
}
