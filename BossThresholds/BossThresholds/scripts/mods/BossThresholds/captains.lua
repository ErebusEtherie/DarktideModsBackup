local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- The captain modifier's fill: the exact chance that the server's captain fill picked each captain spawn
-- point, given what the client has seen. The model is chain.lua's; this is the one instance for the
-- captain modifiers (mutator_more_captains, havoc_mutator_more_captains_01 and _02), with the log lines
-- the 0.3.0 captain model wrote: BT captains, BT captain_odds, BT captain_model_broken.
local Captains = modules.Chain.new({
	built = "captains",
	odds = "captain_odds",
	broken = "captain_model_broken",
})

modules.Captains = Captains
return Captains
