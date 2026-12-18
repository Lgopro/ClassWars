class_name StateCodec
extends RefCounted
## Converts a GameState to/from plain dictionaries for the network.
##
## to_view(state, viewer) produces what ONE player may know:
##   * the viewer is always seat 0 in the view (so the UI is identical to single-player)
##   * the opponent's hand is replaced by HIDDEN placeholders (only its size is known)
##   * both decks are replaced by HIDDEN placeholders (only their sizes are known)
##   * the RNG state is not sent
## Events are redacted the same way (an opponent's drawn card id is removed).

const HIDDEN := "HIDDEN"


static func ensure_hidden_card() -> void:
	if not CardDB.has_card(HIDDEN):
		CardDB.register_card({"id": HIDDEN, "name": "Hidden card", "type": "spell", "class": "token",
			"cost": 99, "rarity": "common", "description": "Unknown card.", "art": "star",
			"effects": [{"trigger": "play", "action": "draw", "amount": 0}]})


static func _seat(p: int, viewer: int) -> int:
	return 0 if p == viewer else 1


static func _char(c: Character, viewer: int) -> Dictionary:
	return {"uid": c.uid, "owner": _seat(c.owner, viewer), "card": c.card_id, "bearer": c.is_bearer,
		"atk": c.attack, "hp": c.hp, "max": c.max_hp, "sh": c.shield, "cost": c.base_cost,
		"kw": c.keywords.keys(), "sleep": c.sleeping, "att": c.attacks_this_turn, "stun": c.stunned,
		"sp": c.spell_power, "dead": c.pending_destroy, "tok": c.is_token, "sil": c.silenced}


static func to_view(state: GameState, viewer: int) -> Dictionary:
	var players: Array = []
	for i in [viewer, 1 - viewer]:
		var p: PlayerState = state.players[i]
		var board: Array = []
		for c in p.board:
			board.append(null if c == null else _char(c, viewer))
		var hand: Array = p.hand.duplicate() if i == viewer else _hidden(p.hand.size())
		players.append({"cls": p.class_id, "bearer": _char(p.bearer, viewer), "board": board,
			"hand": hand, "deck": p.deck.size(), "discard": p.discard.duplicate(),
			"mana": p.mana, "max_mana": p.max_mana, "fatigue": p.fatigue, "turns": p.turns_taken,
			"ab": p.ability_uses_this_turn, "spells": p.spells_cast_this_turn})
	var winner := state.winner
	if winner == 0 or winner == 1:
		winner = _seat(winner, viewer)
	return {"players": players, "active": _seat(state.active, viewer), "turn": state.turn_number,
		"winner": winner, "next_uid": state.next_uid}


static func _hidden(n: int) -> Array:
	var a: Array = []
	a.resize(n)
	a.fill(HIDDEN)
	return a


static func _char_from(d: Dictionary) -> Character:
	var c := Character.new()
	c.uid = int(d.uid)
	c.owner = int(d.owner)
	c.card_id = str(d.card)
	c.is_bearer = bool(d.bearer)
	c.attack = int(d.atk)
	c.hp = int(d.hp)
	c.max_hp = int(d.max)
	c.shield = int(d.sh)
	c.base_cost = int(d.cost)
	for k in d.kw:
		c.keywords[str(k)] = true
	c.sleeping = bool(d.sleep)
	c.attacks_this_turn = int(d.att)
	c.stunned = bool(d.stun)
	c.spell_power = int(d.sp)
	c.pending_destroy = bool(d.dead)
	c.is_token = bool(d.tok)
	c.silenced = bool(d.get("sil", false))
	return c


## Rebuilds a (redacted) GameState from a view. Decks are filled with HIDDEN placeholders.
static func from_view(v: Dictionary) -> GameState:
	ensure_hidden_card()
	var s := GameState.new()
	for i in 2:
		var d: Dictionary = v.players[i]
		var p := PlayerState.new()
		p.index = i
		p.class_id = str(d.cls)
		p.bearer = _char_from(d.bearer)
		for slot in d.board.size():
			p.board[slot] = null if d.board[slot] == null else _char_from(d.board[slot])
		for c in d.hand:
			p.hand.append(str(c))
		p.deck = _hidden(int(d.deck))
		for c in d.discard:
			p.discard.append(str(c))
		p.mana = int(d.mana)
		p.max_mana = int(d.max_mana)
		p.fatigue = int(d.fatigue)
		p.turns_taken = int(d.turns)
		p.ability_uses_this_turn = int(d.ab)
		p.spells_cast_this_turn = int(d.spells)
		s.players.append(p)
	s.active = int(v.active)
	s.turn_number = int(v.turn)
	s.winner = int(v.winner)
	s.next_uid = int(v.next_uid)
	return s


## Events for one viewer: seat numbers remapped, hidden information removed.
static func events_for(events: Array, viewer: int) -> Array:
	var out: Array = []
	for e in events:
		var x: Dictionary = e.duplicate()
		for key in ["player", "first"]:
			if x.has(key):
				x[key] = _seat(int(x[key]), viewer)
		if x.has("winner") and (int(x.winner) == 0 or int(x.winner) == 1):
			x.winner = _seat(int(x.winner), viewer)
		var theirs: bool = x.has("player") and int(x.player) == 1
		if theirs and x.type in ["draw", "add_to_hand"]:
			x.erase("card")
		out.append(x)
	return out
