class_name Evaluator
extends RefCounted
## Scores a game state from one player's perspective. Higher = better for `me`.
## Uses only information that player could know (it never inspects the enemy hand's contents).

const WIN := 100000.0
const CARD_IN_HAND := 2.2

var threat_aware: bool = false     # Hard: considers enemy damage next turn
var aggression: float = 1.1        # weight of enemy HP relative to own HP


func score(state: GameState, me: int) -> float:
	if state.winner == me:
		return WIN
	if state.winner == 1 - me:
		return -WIN
	if state.winner == GameConst.Winner.DRAW:
		return -WIN * 0.5
	var my: PlayerState = state.players[me]
	var op: PlayerState = state.players[1 - me]
	var s := 0.0
	s += _hp_value(my.bearer.hp + my.bearer.shield)
	s -= _hp_value(op.bearer.hp + op.bearer.shield) * aggression
	for c in my.creatures():
		s += creature_value(c)
	for c in op.creatures():
		s -= creature_value(c) * 1.05
	s += mini(my.hand.size(), GameConst.HAND_LIMIT - 1) * CARD_IN_HAND
	s -= op.hand.size() * 1.0
	if my.deck.is_empty():
		s -= 3.0 + my.fatigue
	if threat_aware:
		s += _threat_terms(state, me)
	return s


func _hp_value(h: int) -> float:
	# HP matters more when it is low.
	var v := float(h)
	if h < 15:
		v -= (15 - h) * 0.6
	if h < 6:
		v -= (6 - h) * 1.5
	return v


static func creature_value(c: Character) -> float:
	var v := c.attack * 1.2 + c.hp * 1.0 + c.shield * 0.8
	if c.attack == 0:
		v -= 0.5
	if c.has_kw("guard"):
		v += 1.0 + c.hp * 0.15
	if c.has_kw("barrier"):
		v += 1.0 + c.attack * 0.3
	if c.has_kw("lifesteal"):
		v += c.attack * 0.5
	if c.has_kw("venom"):
		v += 2.0
	if c.has_kw("marksman"):
		v += 1.0
	if c.has_kw("windfury"):
		v += c.attack * 0.8
	if c.has_kw("elusive"):
		v += 1.0
	v += c.spell_power * 1.5
	var card := CardDB.get_card(c.card_id)
	if not c.silenced:
		for e in card.get("effects", []):
			if e.get("trigger", "play") in ["turn_start", "turn_end", "own_ability", "spell_cast", "friendly_healed", "death", "damaged"]:
				v += 1.5
	if c.stunned:
		v -= c.attack * 0.5
	return v


## Hard AI: penalize positions where the enemy can kill us next turn,
## reward positions where we threaten lethal.
func _threat_terms(state: GameState, me: int) -> float:
	var my: PlayerState = state.players[me]
	var op: PlayerState = state.players[1 - me]
	var my_ehp := my.bearer.hp + my.bearer.shield
	var incoming := 0
	for c in op.creatures():
		if c.attack <= 0:
			continue
		if not my.has_guard():
			incoming += c.attack + (GameConst.MARKSMAN_BEARER_BONUS if c.has_kw("marksman") else 0)
	if op.class_id == "archer":
		incoming += 2
	var t := 0.0
	if incoming >= my_ehp:
		t -= 60.0
	elif incoming >= my_ehp - 4:
		t -= 15.0
	var my_reach := 0
	for c in my.creatures():
		if not op.has_guard():
			my_reach += c.attack + (GameConst.MARKSMAN_BEARER_BONUS if c.has_kw("marksman") else 0)
	if my_reach >= op.bearer.hp + op.bearer.shield:
		t += 20.0
	return t
