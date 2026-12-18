class_name TurnManager
extends RefCounted
## Centralized turn sequence, card draw and fatigue.


## Draws the top card. Empty deck -> fatigue damage (1, then 2, 3 …).
## Full hand -> the drawn card is burned to the discard pile.
static func draw_card(state: GameState, player: int) -> String:
	var p: PlayerState = state.players[player]
	if p.deck.is_empty():
		p.fatigue += 1
		state.emit("fatigue", {"player": player, "amount": p.fatigue})
		CombatSystem.deal_damage(state, p.bearer, p.fatigue, null, false, "fatigue")
		return ""
	var card_id: String = p.deck.pop_back()
	if p.hand.size() >= GameConst.HAND_LIMIT:
		p.discard.append(card_id)
		state.emit("burn", {"player": player, "card": card_id})
		return ""
	p.hand.append(card_id)
	state.emit("draw", {"player": player, "card": card_id})
	return card_id


static func start_turn(state: GameState, player: int) -> void:
	state.active = player
	state.turn_number += 1
	var p: PlayerState = state.players[player]
	p.turns_taken += 1
	p.ability_uses_this_turn = 0
	p.spells_cast_this_turn = 0
	state.emit("turn_start", {"player": player, "turn": state.turn_number})
	ManaSystem.on_turn_start(state, p)
	for c in p.creatures():
		c.sleeping = false
		c.attacks_this_turn = 0
	draw_card(state, player)
	CombatSystem.resolve_deaths(state)
	if state.is_over():
		return
	EffectSystem.fire_trigger(state, "turn_start", player)
	CombatSystem.resolve_deaths(state)


static func end_turn(state: GameState) -> void:
	var player := state.active
	EffectSystem.fire_trigger(state, "turn_end", player)
	CombatSystem.resolve_deaths(state)
	for c in state.players[player].creatures():
		c.stunned = false
	state.emit("turn_end", {"player": player})
	if state.is_over():
		return
	start_turn(state, 1 - player)
