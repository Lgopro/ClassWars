class_name Match
extends RefCounted
## Public action API for a match. The UI, the AI and the tests all go through here.
## Every action is validated by the engine; nothing relies on disabled buttons.
##
## Actions are plain dictionaries so they can be logged, replayed or sent over a network:
##   {"type":"play",    "hand_index":int, "slot":int(-1 = first free), "target":uid(-1 = none)}
##   {"type":"attack",  "attacker":uid, "target":uid}
##   {"type":"ability", "target":uid(-1 = none)}
##   {"type":"end_turn"}

var state: GameState


func _init(s: GameState = null) -> void:
	state = s


## Creates a fresh match. first_player = -1 means coin flip.
## deck0 / deck1: optional custom deck lists. An empty or illegal list uses the standard deck.
static func create(class0: String, class1: String, seed_value: int = -1, first_player: int = -1,
		deck0: Array = [], deck1: Array = []) -> Match:
	CardDB.ensure_loaded()
	var s := GameState.new()
	if seed_value >= 0:
		s.rng.seed = seed_value
	else:
		s.rng.randomize()
	var classes := [class0, class1]
	var customs := [deck0, deck1]
	for i in 2:
		var p := PlayerState.new()
		p.index = i
		p.class_id = classes[i]
		var b := Character.new()
		b.uid = s.new_uid()
		b.owner = i
		b.is_bearer = true
		b.card_id = "BEARER_" + classes[i]
		b.hp = GameConst.BEARER_MAX_HP
		b.max_hp = GameConst.BEARER_MAX_HP
		p.bearer = b
		if not customs[i].is_empty() and DeckRules.is_valid(classes[i], customs[i]):
			p.deck = customs[i].duplicate()
		else:
			if not customs[i].is_empty():
				push_warning("Illegal custom deck for %s; using the standard deck." % classes[i])
			p.deck = CardDB.deck_list(classes[i])
		_shuffle(s, p.deck)
		s.players.append(p)
	for i in 2:
		for n in GameConst.OPENING_HAND:
			TurnManager.draw_card(s, i)
	var first := first_player if first_player >= 0 else s.rng.randi_range(0, 1)
	s.emit("match_start", {"first": first})
	TurnManager.start_turn(s, first)
	return Match.new(s)


static func _shuffle(s: GameState, arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := s.rng.randi_range(0, i)
		var t = arr[i]
		arr[i] = arr[j]
		arr[j] = t


# ---------------------------------------------------------------- queries

func active_player() -> PlayerState:
	return state.players[state.active]


## Valid target uids for a card/target rule from a player's perspective.
func targets_for_rule(player: int, rule: String) -> Array:
	var me: PlayerState = state.players[player]
	var foe: PlayerState = state.players[1 - player]
	var out: Array = []
	var pool: Array = []
	match rule:
		"any":
			pool = [me.bearer, foe.bearer] + me.creatures() + foe.creatures()
		"enemy_any":
			pool = [foe.bearer] + foe.creatures()
		"enemy_creature":
			pool = foe.creatures()
		"friendly_creature":
			pool = me.creatures()
		"friendly_any":
			pool = [me.bearer] + me.creatures()
		"any_creature":
			pool = me.creatures() + foe.creatures()
	for c in pool:
		if c.is_dead():
			continue
		# Elusive creatures can't be chosen by their enemies.
		if c.owner != player and not c.is_bearer and c.has_kw("elusive"):
			continue
		out.append(c.uid)
	return out


func card_targets(player: int, card_id: String) -> Array:
	var card := CardDB.get_card(card_id)
	if card.target == "":
		return []
	return targets_for_rule(player, card.target)


func _play_hp_cost(card: Dictionary) -> int:
	var n := 0
	for e in card.effects:
		if e.get("trigger", "") == "play" and e.get("action", "") == "pay_hp":
			n += int(e.get("amount", 0))
	return n


func validate_play(hand_index: int, slot: int = -1, target: int = -1) -> String:
	if state.is_over():
		return "The match is over."
	var p := active_player()
	if hand_index < 0 or hand_index >= p.hand.size():
		return "No such card in hand."
	var card := CardDB.get_card(p.hand[hand_index])
	if card.is_empty():
		return "Unknown card."
	if not ManaSystem.can_afford(p, card.cost):
		return "Not enough mana (%d needed, %d available)." % [card.cost, p.mana]
	var hp_cost := _play_hp_cost(card)
	if hp_cost > 0 and p.bearer.hp <= hp_cost:
		return "Not enough HP to pay for %s." % card.name
	if card.type == "creature":
		if slot < 0:
			if p.free_slot() < 0:
				return "Your battlefield is full."
		elif slot >= GameConst.BOARD_SLOTS or p.board[slot] != null:
			return "That slot is not available."
	var valid := card_targets(state.active, p.hand[hand_index])
	if card.target != "":
		if target >= 0:
			if not valid.has(target):
				return "Invalid target for %s." % card.name
		elif card.type == "spell":
			return "No valid target." if valid.is_empty() else "Choose a target."
		elif not valid.is_empty():
			return "Choose a target."
	elif target >= 0:
		return "%s does not take a target." % card.name
	return ""


func validate_attack(attacker_uid: int, target_uid: int) -> String:
	if state.is_over():
		return "The match is over."
	var foe: PlayerState = state.players[1 - state.active]
	var a := state.get_character(attacker_uid)
	if a == null or a.is_bearer or a.owner != state.active:
		return "Select one of your creatures to attack."
	if a.stunned:
		return "This creature is stunned."
	if a.attack <= 0:
		return "This creature has no attack."
	if a.attacks_this_turn >= a.max_attacks():
		return "This creature has already attacked this turn." if a.max_attacks() == 1 else "This creature has already attacked twice this turn."
	if a.sleeping and not a.has_kw("charge"):
		return "Creatures cannot attack the turn they are summoned."
	var t := state.get_character(target_uid)
	if t == null or t.owner == state.active or t.is_dead():
		return "Choose an enemy target."
	if t.is_bearer:
		# Only Guard creatures protect the bearer. Nothing bypasses Guard (v2.2: not even Marksman).
		if foe.has_guard():
			return "The enemy bearer is protected by a Guard creature."
	else:
		if foe.has_guard() and not t.has_kw("guard"):
			return "You must attack a Guard creature first."
	return ""


## Reads a whole number from an action field. Anything else (text, lists, null, true/false, 2.5, NaN)
## becomes -1, so a malformed action (e.g. from a broken or hostile online client) is simply refused.
static func num(v) -> int:
	if v is int:
		return v
	if v is float:
		if is_nan(v) or is_inf(v) or v != floorf(v) or absf(v) > 1e9:
			return -1
		return int(v)
	if v is String and v.is_valid_int():
		return v.to_int()
	return -1


func validate(action: Dictionary) -> String:
	var t = action.get("type", "")
	if not t is String:
		return "Unknown action."
	match t:
		"play":
			return validate_play(num(action.get("hand_index", -1)), num(action.get("slot", -1)), num(action.get("target", -1)))
		"attack":
			return validate_attack(num(action.get("attacker", -1)), num(action.get("target", -1)))
		"ability":
			return AbilitySystem.validate(state, state.active, num(action.get("target", -1)))
		"end_turn":
			return "The match is over." if state.is_over() else ""
	return "Unknown action."


# ---------------------------------------------------------------- actions

## Performs an action for the active player. Returns {"ok":bool, "error":String}.
func perform(action: Dictionary) -> Dictionary:
	var err := validate(action)
	if err != "":
		return {"ok": false, "error": err}
	match action.type:
		"play":
			_do_play(num(action.hand_index), num(action.get("slot", -1)), num(action.get("target", -1)))
		"attack":
			var a := state.get_character(num(action.attacker))
			var t := state.get_character(num(action.target))
			CombatSystem.resolve_attack(state, a, t)
		"ability":
			AbilitySystem.activate(state, state.active, num(action.get("target", -1)))
		"end_turn":
			TurnManager.end_turn(state)
	return {"ok": true, "error": ""}


func play_card(hand_index: int, slot: int = -1, target: int = -1) -> Dictionary:
	return perform({"type": "play", "hand_index": hand_index, "slot": slot, "target": target})


func attack(attacker_uid: int, target_uid: int) -> Dictionary:
	return perform({"type": "attack", "attacker": attacker_uid, "target": target_uid})


func use_ability(target_uid: int = -1) -> Dictionary:
	return perform({"type": "ability", "target": target_uid})


func end_turn() -> Dictionary:
	return perform({"type": "end_turn"})


## The given player concedes: the opponent wins at once. Allowed on either player's turn.
## Returns false if the match was already over.
func concede(player: int) -> bool:
	if state.is_over() or player < 0 or player > 1:
		return false
	state.winner = 1 - player
	state.emit("concede", {"player": player})
	return true


func _do_play(hand_index: int, slot: int, target: int) -> void:
	var player := state.active
	var p := active_player()
	var card_id: String = p.hand[hand_index]
	var card := CardDB.get_card(card_id)
	ManaSystem.spend(state, p, card.cost)
	p.hand.remove_at(hand_index)
	state.emit("play", {"player": player, "card": card_id, "target": target})
	if card.type == "creature":
		var s := slot if slot >= 0 else p.free_slot()
		var c := EffectSystem.place_creature(state, card_id, player, s)
		EffectSystem.run_card_effects(state, card_id, "play", player, c, target, false, {"slot": s})
	else:
		EffectSystem.run_card_effects(state, card_id, "play", player, null, target, true)
		p.discard.append(card_id)
		p.spells_cast_this_turn += 1
		CombatSystem.resolve_deaths(state)
		if not state.is_over():
			EffectSystem.fire_trigger(state, "spell_cast", player, {"card": card_id})
	CombatSystem.resolve_deaths(state)


# ---------------------------------------------------------------- legal actions

## Enumerates every legal action for the active player (used by AI and UI hints).
func legal_actions() -> Array:
	var out: Array = []
	if state.is_over():
		return out
	var player := state.active
	var p := active_player()
	var foe: PlayerState = state.players[1 - player]
	var seen := {}
	for i in p.hand.size():
		var cid: String = p.hand[i]
		if seen.has(cid):
			continue
		seen[cid] = true
		var card := CardDB.get_card(cid)
		if card.cost > p.mana:
			continue
		var slots := [-1]
		if card.type == "creature":
			if p.free_slot() < 0:
				continue
			slots = [p.free_slot()]
			if _card_uses_adjacency(card):
				slots = p.free_slots()
		var targets := [-1]
		if card.target != "":
			var v := card_targets(player, cid)
			if not v.is_empty():
				targets = v
		for s in slots:
			for t in targets:
				var act := {"type": "play", "hand_index": i, "slot": s, "target": t}
				if validate(act) == "":
					out.append(act)
	for a in p.creatures():
		if not a.can_attack_now():
			continue
		for t in [foe.bearer] + foe.creatures():
			if validate_attack(a.uid, t.uid) == "":
				out.append({"type": "attack", "attacker": a.uid, "target": t.uid})
	if AbilitySystem.needs_target(p.class_id):
		for t in AbilitySystem.valid_targets(state, player):
			if AbilitySystem.validate(state, player, t) == "":
				out.append({"type": "ability", "target": t})
	elif AbilitySystem.validate(state, player, -1) == "":
		out.append({"type": "ability", "target": -1})
	out.append({"type": "end_turn"})
	return out


func _card_uses_adjacency(card: Dictionary) -> bool:
	for e in card.effects:
		if e.get("target", "") == "adjacent":
			return true
	return false


func clone() -> Match:
	return Match.new(state.clone())
