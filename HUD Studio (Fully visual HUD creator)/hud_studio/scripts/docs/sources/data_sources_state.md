Sources: `player_1`, `player_2`, `player_3`, `player_4`, `player_spectated`

## Identity

### Bot?
`state.bot` · boolean · **true | false**

whether this player slot is occupied by a bot

### You?
`state.local_player` · boolean · **true | false**

whether this player slot is occupied by a human

## Vitals

### Alive?
`state.alive` · boolean · **true | false**

Is this Player `alive`?

### Being Revived?
`state.being_revived` · boolean · **true | false**

Is Player currently being revived?

True for the length of any assist: revive (downed), rescue (hogtied), pull up (ledge) or freeing from a net

### Dead?
`state.dead` · boolean · **true | false**

Is this Player `dead`?

### Downed?
`state.downed` · boolean · **true | false**

Is Player knocked down, awaiting a `revive`?

### Exists?
`state.exists` · boolean · **true | false**

Part slot is occupied

					In the hub, some slots may not be filled until a party is full. 

					In missions, slots are always filled either by Players or bots (who count as 'existing').

					Every state leaf will become `0` or `nil`, as they are statements about an existing Player.
				

```lua
if not sources.player_2.state.exists then
	return false
end
return sources.player_2.state.alive
```

### In Play (Alive, Not Hogtied)?
`state.in_play` · boolean · **true | false**

Is this Player `alive` and not `hogtied`?

Alive and able to act: a hogtied player (_who IS considered alive_) has to be rescued, so is out of play.

### Is Reviving?
`state.reviving` · boolean · **true | false** · **local player only**

Is Player currently reviving/rescuing an Ally?

The other side of `being_revived`. The game only sends this for (You).

### Seconds until rescuable
`state.seconds_until_rescuable` · number · **0.0 .. n**

Seconds until this Player is rescuable

Counts down while dead and not in limbo. 0 once the Player can be rescued or while `in-play`.

```lua
local seconds = sources.player_2.state.seconds_until_rescuable
if seconds > 0 then
	return string.format("Seconds until rescuable: %d", math.ceil(seconds))
end
return "Rescuable"
```

## Danger

### Carrying Luggable?
`state.carrying_luggable` · boolean · **true | false**

Is Player carrying a luggable objective (battery, canister, vacuum capsule)?

### Disabled?
`state.disabled` · boolean · **true | false**

Is Player in _any_ `disabled` state?

True for any of the disabled states, including ones that end on their own. Use `requires_help` for only the ones an Ally has to deal with.

### Hogtied (Awaiting Rescue)?
`state.hogtied` · boolean · **true | false**

Is Player captured, awaiting a `rescue`?

### Ledge Hanging?
`state.ledge_hanging` · boolean · **true | false**

Is Player hanging from a ledge?

### Mutant Charged?
`state.mutant_charged` · boolean · **true | false**

Is a Mutant `disabling` (pinning, slamming, throwing) Player?

### Netted?
`state.netted` · boolean · **true | false**

Is a Trapper Net holding Player?

### Pounced?
`state.pounced` · boolean · **true | false**

Is a Hound pinning Player?

### Requires Help?
`state.requires_help` · boolean · **true | false**

Is Player in a `disabled` state requiring Ally intervention?

A subset of `disabled` that does not end without an Ally: what vanilla's assistance marker shows for.

### Status Colour
`state.status_color` · rgba · **{ a, r, g, b }**

Vanilla status icon color, matching Player's current status

The tint vanilla gives `status_icon`, as { a, r, g, b }. nil whenever `status_icon` is not applicable.

### Status Icon
`state.status_icon` · material · **string | nil**

Vanilla status icon (for portraits), matching Player's current status

The icon vanilla draws over a portrait, picked by priority (dead, hogtied, disabled)

### [Beast of Nurgle] Consumed?
`state.consumed` · boolean · **true | false**

Is a Beast of Nurgle (BoN) `disabling` (eating, swallowing, spitting out) Player?

### [Chaos Spawn] Grabbed?
`state.grabbed` · boolean · **true | false**

Is a Chaos Spawn `disabling` (holding, eating) Player?

### [Daemonhost] Grabbed?
`state.warp_grabbed` · boolean · **true | false**

Is a Daemonhost `disabling` (holding) Player?

### [Vortex] Grabbed?
`state.vortex_grabbed` · boolean · **true | false**

Is a Sand Vortex (Expeditions) `disabling` Player?

## Combat

### Aiming? (ADS)
`state.aiming` · boolean · **true | false**

whether player is aiming

### Attacking?
`state.attacking` · boolean · **true | false**

whether player is mid-attack, melee or ranged

### Blocking?
`state.blocking` · boolean · **true | false**

whether player is blocking

### Invisible?
`state.invisible` · boolean · **true | false**

whether enemies cannot see this player (works for teammates)

## Movement

### Airborne?
`state.airborne` · boolean · **true | false**

whether player is off the ground, jumping or falling

### Crouching?
`state.crouching` · boolean · **true | false** · **local player only**

whether player is crouching

### Dodging?
`state.dodging` · boolean · **true | false**

whether player is mid-dodge

### Sliding?
`state.sliding` · boolean · **true | false**

whether player is sliding

### Sprinting?
`state.sprinting` · boolean · **true | false**

whether player is sprinting

### Vaulting?
`state.vaulting` · boolean · **true | false**

whether player is vaulting over an obstacle

### moving
`state.moving` · boolean · **true | false**

whether player is moving

## Team

### Coherency Count
`state.coherency_count` · number · **0.0 .. n**

the game's own coherency count. NOTE: the player counts themselves, so being alone reads 1

### Coherency Count (Excl. self)
`state.coherency_others` · number · **0.0 .. n**

how many OTHER players are in coherency with this one

### In Coherency With You?
`state.in_your_coherency` · boolean · **true | false**

whether this player is in coherency with YOU. Always false on your own slot

### In Coherency?
`state.in_coherency` · boolean · **true | false**

whether this player is in coherency of at least 1 other player

### In Party?
`state.in_party` · boolean · **true | false**

whether this player slot is occupied and in your party

### Is Spectated?
`state.spectated` · boolean · **true | false**

whether this player is the one you are currently watching

### Is Spectating?
`state.spectating` · boolean · **true | false** · **local player only**

whether you are spectating

### Talking?
`state.talking` · boolean · **true | false**

whether this player is speaking on voice chat
