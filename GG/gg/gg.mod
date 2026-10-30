return {
    run=function()
        fassert(rawget(_G,'new_mod'),'`gg` requires the Darktide Mod Framework.')
        new_mod('gg',{
            mod_script='gg/scripts/mods/gg/gg',
            mod_data='gg/scripts/mods/gg/gg_data',
            mod_localization='gg/scripts/mods/gg/gg_localization',
        })
    end,
    packages={},
}
