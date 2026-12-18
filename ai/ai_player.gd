class_name AIPlayer
extends RefCounted
## Computer opponent. It contains no per-card logic: it simulates each legal action on a
## copy of the game (with hidden information re-randomized), scores the result with the
## Evaluator, and plays the best action while it improves the position.

const EPSILON := 0.05
const MAX_ACTIONS_PER_TURN := 60

var difficulty: String = "normal"
var seat: int = 1
var rng := RandomNumberGenerator.new()
var evaluator := Evaluator.new()
var actions_this_turn: int = 0


func _init(diff: String = "normal", seat_index: int = 1, seed_value: int = -1) -> void:
	difficulty = diff
	seat = seat_index
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	evaluator.threat_aware = difficulty == "hard"
	evaluator.aggression = 1.0 if difficulty == "easy" else 1.1


## Copy of the match the AI may look at: decks reshuffled and RNG reseeded so the
## simulation cannot reveal future draws or random outcomes.
func _blind_clone(m: Match) -> Match:
	var c := m.clone()
	c.state.rng.seed = rng.randi()
	for p in c.state.players:
		Match._shuffle(c.state, p.deck)
	return c


func _simulate(m: Match, action: Dictionary) -> Dictionary:
	var sim := _blind_clone(m)
	var r := sim.perform(action)
	if not r.ok:
		return {"ok": false}
	return {"ok": true, "score": evaluator.score(sim.state, seat), "match": sim}


## Chooses the next action for the AI's turn. Always returns a legal action.
func choose_action(m: Match) -> Dictionary:
	if m.state.is_over() or m.state.active != seat:
		return {"type": "end_turn"}
	if actions_this_turn >= MAX_ACTIONS_PER_TURN:
		return {"type": "end_turn"}
	var legal := m.legal_actions()
	var candidates: Array = []
	for a in legal:
		if a.type != "end_turn":
			candidates.append(a)
	if candidates.is_empty():
		return {"type": "end_turn"}
	var base := evaluator.score(m.state, seat)

	if difficulty == "easy" and rng.randf() < 0.3:
		# Occasional sub-optimal decision: a random legal move, or ending the turn early.
		if rng.randf() < 0.35:
			return {"type": "end_turn"}
		return candidates[rng.randi_range(0, candidates.size() - 1)]

	var scored: Array = []
	for a in candidates:
		var r := _simulate(m, a)
		if not r.ok:
			continue
		var s: float = r.score
		if difficulty == "easy":
			s += rng.randf_range(-3.0, 3.0)
		scored.append({"action": a, "score": s, "match": r.match})
	if scored.is_empty():
		return {"type": "end_turn"}
	scored.sort_custom(func(x, y): return x.score > y.score)

	# Lethal / winning move available: take it immediately.
	if scored[0].score >= Evaluator.WIN:
		return scored[0].action

	if difficulty == "hard":
		# Two-step lookahead over the most promising candidates.
		var best_val := -INF
		var best_action: Dictionary = {}
		for i in mini(4, scored.size()):
			var entry: Dictionary = scored[i]
			var val: float = entry.score
			var follow := _best_followup(entry.match)
			val = maxf(val, follow)
			if val > best_val:
				best_val = val
				best_action = entry.action
		if best_val > base + EPSILON:
			return best_action
		return {"type": "end_turn"}

	if scored[0].score > base + EPSILON:
		return scored[0].action
	return {"type": "end_turn"}


func _best_followup(sim: Match) -> float:
	if sim.state.is_over():
		return evaluator.score(sim.state, seat)
	var best := -INF
	var legal := sim.legal_actions()
	var n := 0
	for a in legal:
		if a.type == "end_turn":
			continue
		n += 1
		if n > 40:
			break
		var r := _simulate(sim, a)
		if r.ok:
			best = maxf(best, r.score)
	return best


func on_turn_start() -> void:
	actions_this_turn = 0


## Runs a whole AI turn synchronously (used by tests and simulations).
func play_turn(m: Match) -> Array:
	on_turn_start()
	var log: Array = []
	while not m.state.is_over() and m.state.active == seat:
		var a := choose_action(m)
		var r := m.perform(a)
		if not r.ok:
			push_error("AI produced an illegal action: %s (%s)" % [str(a), r.error])
			m.perform({"type": "end_turn"})
			log.append({"action": {"type": "end_turn"}, "forced": true})
			break
		log.append(a)
		actions_this_turn += 1
		if a.type == "end_turn":
			break
	return log
