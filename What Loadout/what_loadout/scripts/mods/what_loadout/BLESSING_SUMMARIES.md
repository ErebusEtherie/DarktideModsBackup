# Contributing blessing summaries

Summaries are short reminders written by people. Choose the details that help a player understand the blessing: effect, trigger, and relevant cap or duration. The full localized tooltip remains available for the complete explanation.

Edit the adjacent `what_loadout_blessing_summaries_data.lua`. Both that file and this guide are included in the installed mod; no development tools are needed to contribute wording or translations. Each entry uses the exact internal `item.trait` identifier from the game's MasterItems data, then a language code:

```lua
weapon_trait_bespoke_forcesword_2h_p1_chained_hits_increases_crit_chance = {
    en = "{crit_chance} crit/chained hit ×{stacks}",
},
```

This entry covers Shred on the force greatsword only. Do not match by display name or automatically copy entries to other weapons: identically named blessings can have different values or mechanics. Add each verified trait ID explicitly.

## Values and translations

- Placeholder names must exist in the corresponding game trait definition's `format_values`. Here, `crit_chance` already includes the sign and percent symbol; `stacks` is a number. Do not hardcode balance values in the sentence.
- Add another language alongside `en`, using the game's exact language code, such as `de`, `fr`, `ru`, `pt-br`, or `zh-cn`. Translate the wording and abbreviations; preserve placeholder names. Languages may reorder placeholders or omit less useful details.
- Use one concise line. The card includes the blessing's localized name and Roman rank separately. Avoid repeating them in the summary.
- Check every supported rank, decimals, trigger wording, and stack cap against the current game. Include the game version and verification details when submitting a contribution.
- Test in the full card at its normal width. Long translations use the existing single-row ellipsis, so put the most useful information first.

There is deliberately no English fallback for missing translations. Unsupported blessing/language pairs display rank and name, with the full tooltip. The selected language follows Enhanced Descriptions' language override when that mod is enabled; otherwise it follows the game.

The resolver supports numeric `format_values` with `number` or `percentage` formatting, including the game's prefixes, suffixes, decimal precision and value manipulation. Value sources can be `buff_template`, rank-specific `trait_override`, `rarity_value`, or a constant defined by the game. Other schemas need explicit resolver support and tests. Missing placeholders, unavailable data or unsupported schemas omit the whole summary rather than displaying partial or invented values.

## Maintenance and checks

Game or Enhanced Descriptions wording changes do not affect summaries. Numeric changes follow the current trait data. Changes to mechanics, IDs or schemas still require review; a valid numeric field cannot prove the authored explanation remains correct.

Contributors can edit an existing translation and check it in-game after restarting. New blessing IDs or numeric placeholders need verification against game data; include the weapon, blessing rank, game version, and an explanation of the intended short wording with the contribution.

Full tooltip descriptions continue through the game's native formatter. Enhanced Descriptions remains optional and its enabled replacements apply through localization. Summary contributions must work without it.
