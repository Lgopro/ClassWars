class_name AIDeckBuilder
extends RefCounted
## Builds the computer's custom deck when the player brings a custom deck.
## The deck obeys exactly the same DeckRules as the player's (50 cards, up to 20 class cards,
## 2 copies / 1 legendary), and the computer tries to make it as strong as it can:
##   * every card in its pool is rated by what it does relative to its mana cost
##   * cards are picked to fill a sensible mana curve, best-rated first
##   * Easy picks loosely (heavy randomness), Normal picks well, Hard builds several
##     candidates and keeps the one that wins most in quick simulated matches
## A new deck is built every match (randomness in the ratings).

const CURVE := {1: 5, 2: 8, 3: 8, 4: 7, 5: 6, 6: 5, 7: 4, 8: 7}   # 8 = cost 8+; sums to 50
const TRIGGER_WEIGHT := {"play": 1.0, "death": 0.8, "turn_start": 2.0, "turn_end": 2.0, "attack": 1.2,
	"own_ability": 1.8, "spell_cast": 1.4, "friendly_healed": 1.0, "transmuted": 0.4, "damaged": 1.1}
const TARGET_WEIGHT := {"chosen": 1.0, "self": 1.0, "own_bearer": 1.0, "enemy_bearer": 0.8, "adjacent": 1.4,
	"all_enemy_creatures": 2.0, "all_friendly_creatures": 2.0, "other_friendly_creatures": 1.8,
	"all_creatures": 0.6, "all_other_creatures": 0.6, "all_enemies": 2.4, "all_characters": 0.7,
	"random_enemy_creature": 0.8, "random_enemy": 0.75, "random_friendly_creature": 0.8, "player": 1.0}


## Static strength of a card: value it brings minus what its mana cost "should" buy.
static func rate(card_id: String, class_id: String) -> float:
	var c := CardDB.get_card(card_id)
	var v := 0.0
	if c.type == "creature":
		var a: int = c.attack
		var h: int = c.hp
		v += a * 1.0 + h * 0.9
		var kw: Array = c.get("keywords", [])
		if kw.has("charge"): v += a * 0.5
		if kw.has("guard"): v += 1.2 + h * 0.1
		if kw.has("barrier"): v += 1.0 + a * 0.3
		if kw.has("lifesteal"): v += a * 0.5
		if kw.has("marksman"): v += 1.0
		if kw.has("venom"): v += 2.0
		if kw.has("windfury"): v += a * 0.8
		if kw.has("elusive"): v += 1.0
		v += int(c.get("spell_power", 0)) * 1.5
	for e in c.get("effects", []):
		v += _effect_value(e, c) * TRIGGER_WEIGHT.get(e.get("trigger", "play"), 1.0) * (1.0 if e.get("condition", "") == "" else 0.6)
	var expected: float = 2.0 * c.cost + 1.0
	var score: float = v - expected
	if c["class"] == class_id:
		score += 1.5   # class cards carry the class's synergies with its ability
	return score


static func _effect_value(e: Dictionary, card: Dictionary) -> float:
	var n: float = float(e.get("amount", 0))
	if e.get("amount_from", "") != "":
		n += 2.5
	var tw: float = TARGET_WEIGHT.get(e.get("target", "player"), 1.0)
	match e.get("action", ""):
		"damage":
			return n * 0.9 * tw
		"heal":
			return n * 0.35 * tw
		"shield":
			return n * 0.7
		"draw":
			return n * 2.0
		"buff":
			return (int(e.get("attack", 0)) + int(e.get("hp", 0))) * 0.9 * tw
		"add_keyword":
			return 1.2 * tw
		"summon":
			var t := CardDB.get_card(e.get("card", ""))
			return (int(t.get("attack", 0)) + int(t.get("hp", 0))) * 0.9 * int(e.get("count", 1))
		"destroy":
			return 5.0 if e.get("target", "") == "chosen" else 3.0
		"gain_mana":
			return n
		"pay_hp":
			return -0.6 * n
		"stun":
			return 1.5 * tw
		"transform":
			return 4.0 if e.has("cost") else 1.5 * tw
		"return_to_hand":
			return 1.5
		"add_card_to_hand":
			return 2.0 * int(e.get("count", 1))
		"discard_random":
			return -1.8 * n
		"silence":
			return 2.0 * tw
		"take_control":
			return 9.0
	return 0.0


static func _bucket(cost: int) -> int:
	return clampi(cost, 1, 8)


## Builds one legal deck. `noise` adds randomness to ratings; `random_share` is the
## fraction of picks made at random (Easy).
static func build_one(class_id: String, rng: RandomNumberGenerator, noise: float, random_share: float) -> Array:
	var pool := DeckRules.pool(class_id)
	var scored: Array = []
	for id in pool:
		scored.append({"id": id, "s": rate(id, class_id) + rng.randfn(0.0, noise)})
	scored.sort_custom(func(x, y): return x.s > y.s)
	var deck: Array = []
	var filled := {}
	# 1) Fill the curve bucket by bucket with the best cards of each cost.
	for entry in scored:
		if deck.size() >= DeckRules.DECK_SIZE:
			break
		var id: String = entry.id
		var b := _bucket(CardDB.get_card(id).cost)
		if filled.get(b, 0) >= CURVE[b]:
			continue
		if rng.randf() < random_share:
			continue
		for k in DeckRules.max_copies(id):
			if filled.get(b, 0) >= CURVE[b] or DeckRules.can_add(class_id, deck, id) != "":
				break
			deck.append(id)
			filled[b] = filled.get(b, 0) + 1
	# 2) Easy: random picks for part of the deck.
	var guard := 0
	while deck.size() < DeckRules.DECK_SIZE and random_share > 0.0 and guard < 2000:
		guard += 1
		var id: String = pool[rng.randi() % pool.size()]
		if DeckRules.can_add(class_id, deck, id) == "":
			deck.append(id)
		if rng.randf() > random_share * 1.5:
			break
	# 3) Top up with the best remaining cards regardless of curve.
	for entry in scored:
		while deck.size() < DeckRules.DECK_SIZE and DeckRules.can_add(class_id, deck, entry.id) == "":
			deck.append(entry.id)
		if deck.size() >= DeckRules.DECK_SIZE:
			break
	return deck


## Plays a few quick AI-vs-AI games of `deck` against the class's standard deck.
static func _trial_score(class_id: String, deck: Array, rng: RandomNumberGenerator, games: int) -> float:
	var wins := 0.0
	for g in games:
		var opp: String = GameConst.CLASSES[rng.randi() % GameConst.CLASSES.size()]
		var m := Match.create(class_id, opp, rng.randi() % 1000000, g % 2, deck, [])
		var ais := [AIPlayer.new("normal", 0, rng.randi()), AIPlayer.new("normal", 1, rng.randi())]
		var turns := 0
		while not m.state.is_over() and turns < 120:
			ais[m.state.active].play_turn(m)
			turns += 1
		if m.state.winner == 0:
			wins += 1.0
		elif m.state.winner == GameConst.Winner.DRAW:
			wins += 0.5
	return wins / maxf(1, games)


## Same as build(), but spreads Hard's test games over several frames so the window stays
## responsive. No threads are used (a thread left running when a scene closes can crash Godot).
static func build_stepwise(tree: SceneTree, class_id: String, difficulty: String, seed_value: int = -1) -> Array:
	if difficulty != "hard":
		return build(class_id, difficulty, seed_value)
	var rng := RandomNumberGenerator.new()
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	var best: Array = []
	var best_score := -1.0
	for i in 3:
		var cand := build_one(class_id, rng, 0.6, 0.0)
		var wins := 0.0
		for g in 6:
			wins += _trial_score(class_id, cand, rng, 1)
			await tree.process_frame
		if wins > best_score:
			best_score = wins
			best = cand
	if not DeckRules.is_valid(class_id, best):
		return CardDB.deck_list(class_id)
	return best


## The computer's deck for this match. Always returns a legal deck.
static func build(class_id: String, difficulty: String, seed_value: int = -1) -> Array:
	var rng := RandomNumberGenerator.new()
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	var deck: Array
	match difficulty:
		"easy":
			deck = build_one(class_id, rng, 4.0, 0.35)
		"hard":
			var best: Array = []
			var best_score := -1.0
			for i in 3:
				var cand := build_one(class_id, rng, 0.6, 0.0)
				var sc := _trial_score(class_id, cand, rng, 6)
				if sc > best_score:
					best_score = sc
					best = cand
			deck = best
		_:
			deck = build_one(class_id, rng, 1.5, 0.0)
	if not DeckRules.is_valid(class_id, deck):
		push_warning("AI deck builder produced an illegal deck; using the standard deck.")
		return CardDB.deck_list(class_id)
	return deck
