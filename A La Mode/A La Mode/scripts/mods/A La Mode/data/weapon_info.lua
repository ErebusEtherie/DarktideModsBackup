local valid_weapons = {
    -- Saws & Shovels (Mode Switch)
    ["content/items/weapons/player/melee/saw_p1_m1"] =              {"loc_weapon_family_saw_p1_m1", "yellow", "magenta"},
    ["content/items/weapons/player/melee/crowbar_p1_m1"] =          {"loc_weapon_family_crowbar_p1_m1", "terminal_text_body", "magenta"},
    ["content/items/weapons/player/melee/combataxe_p3_m3"] =        {"loc_weapon_family_combataxe_p3_m1", "terminal_text_body", "magenta"},
    ["content/items/weapons/player/melee/combataxe_p3_m2"] =        {"loc_weapon_family_combataxe_p3_m1", "terminal_text_body", "magenta"},
    ["content/items/weapons/player/melee/ogryn_club_p1_m2"] =       {"loc_weapon_family_ogryn_club_p1_m1", "terminal_text_body", "magenta"},
    ["content/items/weapons/player/melee/ogryn_club_p1_m3"] =       {"loc_weapon_family_ogryn_club_p1_m1", "terminal_text_body", "magenta"},
    
    -- Chainswords (Activation)
    ["content/items/weapons/player/melee/chainsword_p1_m1"] =       {"loc_weapon_family_chainsword_p1_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/melee/chainsword_p1_m2"] =       {"loc_weapon_family_chainsword_p1_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/melee/chainsword_2h_p1_m1"] =    {"loc_weapon_family_chainsword_2h_p1_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/melee/chainsword_2h_p1_m2"] =    {"loc_weapon_family_chainsword_2h_p1_m1", "terminal_text_body", "cyan"},
    
    -- Chainaxes (Activation)
    ["content/items/weapons/player/melee/chainaxe_p1_m1"] =         {"loc_weapon_family_chainaxe_p1_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/melee/chainaxe_p1_m2"] =         {"loc_weapon_family_chainaxe_p1_m1", "terminal_text_body", "cyan"},
    
    -- Power Swords (Activation/Charging)
    ["content/items/weapons/player/melee/powersword_p1_m1"] =       {"loc_weapon_family_powersword_p1_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/melee/powersword_p1_m2"] =       {"loc_weapon_family_powersword_p1_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/melee/powersword_p2_m1"] =       {"loc_weapon_family_powersword_p2_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/melee/powersword_p2_m2"] =       {"loc_weapon_family_powersword_p2_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/melee/powersword_2h_p1_m1"] =    {"loc_weapon_family_powersword_2h_p1_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/melee/powersword_2h_p1_m2"] =    {"loc_weapon_family_powersword_2h_p1_m1", "terminal_text_body", "cyan"},
    
    -- Force Swords (Warp Charge/Kill Count)
    ["content/items/weapons/player/melee/forcesword_p1_m1"] =       {"loc_weapon_family_forcesword_p1_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/melee/forcesword_p1_m2"] =       {"loc_weapon_family_forcesword_p1_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/melee/forcesword_p1_m3"] =       {"loc_weapon_family_forcesword_p1_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/melee/forcesword_2h_p1_m1"] =    {"loc_weapon_family_forcesword_2h_p1_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/melee/forcesword_2h_p1_m2"] =    {"loc_weapon_family_forcesword_2h_p1_m1", "terminal_text_body", "cyan"},
    
    -- Thunder Hammers (Disorientation Charge)
    ["content/items/weapons/player/melee/thunderhammer_2h_p1_m1"] = {"loc_weapon_family_thunderhammer_2h_p1_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/melee/thunderhammer_2h_p1_m2"] = {"loc_weapon_family_thunderhammer_2h_p1_m1", "terminal_text_body", "cyan"},
    
    -- Power Mauls (Explode on Impact)
    ["content/items/weapons/player/melee/powermaul_2h_p1_m1"] =     {"loc_weapon_family_powermaul_2h_p1_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/melee/powermaul_2h_p1_m2"] =     {"loc_weapon_family_powermaul_2h_p1_m1", "terminal_text_body", "cyan", "red"},
    ["content/items/weapons/player/melee/ogryn_powermaul_p1_m1"] ={"loc_weapon_family_ogryn_powermaul_p1_m1", "terminal_text_body", "cyan", "red"},
        
    -- Needle Pistols (Toggle Mode)
    ["content/items/weapons/player/ranged/needlepistol_p1_m1"] =    {"loc_weapon_family_needlepistol_p1_m1", "yellow", "cyan"},
    ["content/items/weapons/player/ranged/needlepistol_p1_m2"] =    {"loc_weapon_family_needlepistol_p1_m1", "yellow", "cyan"},    
    
    -- Shotguns (Special Ammo)
    ["content/items/weapons/player/ranged/shotgun_p1_m1"] =         {"loc_weapon_family_shotgun_p1_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/ranged/shotgun_p1_m2"] =         {"loc_weapon_family_shotgun_p1_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/ranged/shotgun_p1_m3"] =         {"loc_weapon_family_shotgun_p1_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/ranged/shotgun_p4_m1"] =         {"loc_weapon_family_shotgun_p4_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/ranged/shotgun_p4_m2"] =         {"loc_weapon_family_shotgun_p4_m1", "terminal_text_body", "cyan"},

    -- Cryptek / Skitarii (Mechanicus) weapons
    ["content/items/weapons/player/melee/transonic_sword_transonic_knife_p1_m1"] = {"loc_weapon_family_transonic_sword_transonic_knife_p1_m1", "terminal_text_body", "magenta"},
    ["content/items/weapons/player/melee/powersword_p3_m1"] =                       {"loc_weapon_family_powersword_p3_m1", "terminal_text_body", "cyan"},
    ["content/items/weapons/player/melee/powermaul_p3_m1"] =                        {"loc_weapon_family_powermaul_p3_m1", "terminal_text_body", "cyan"},
}

return valid_weapons