class_name AbilitySystem
extends RefCounted
## The six class abilities. Kept separate from card effects on purpose.
## Costs, names and per-turn limits come from data/classes.json.


static func info(class_id: String) -> Dictionary:
	return CardDB.get_class_info(class_id).get("ability", {})


static func target_rule(class_id: String) -> String:
	return info(class_id).get("target", "")


static func needs_target(class_id: String) -> bool:
	return target_rule(class_id) != ""


## Characters this player's ability could legally target right now.
static func valid_targets(state: GameState, player: int) -> Array:
	var p: PlayerState = state.players[player]
	var out: Array = []
	match info(p.class_id).get("id", ""):
		"transmutation":
			for c in p.creatures():
				if _can_transmute(p, c):
					out.append(c.uid)
		"divine_healing":
			for c in [p.bearer] + p.creatures():
				if c.is_damaged() and not c.is_dead():
					out.append(c.uid)
		"arcane_spark":
			# Any living character. Ignores Guard; enemy Elusive creatures can't be chosen.
			var e: PlayerState = state.players[1 - player]
			for c in [p.bearer] + p.creatures():
				if not c.is_dead():
					out.append(c.uid)
			for c in [e.bearer] + e.creatures():
				if not c.is_dead() and (c.is_bearer or not c.has_kw("elusive")):
					out.append(c.uid)
	return out


static func _can_transmute(p: PlayerState, c: Character) -> bool:
	if c.base_cost >= GameConst.MANA_CAP:
		return false
	return not CardDB.pool_with_cost(p.class_id, c.base_cost + 1).is_empty()


## Returns "" if the ability may be used now, otherwise the reason it may not.
static func validate(state: GameState, player: int, target_uid: int = -1) -> String:
	if state.is_over():
		return "The match is over."
	if state.active != player:
		return "It is not your turn."
	var p: PlayerState = state.players[player]
	var a := info(p.class_id)
	if a.is_empty():
		return "This class has no ability."
	var uses: int = int(a.get("uses_per_turn", 1))
	if uses > 0 and p.ability_uses_this_turn >= uses:
		return "%s can only be used %d time(s) per turn." % [a.name, uses]
	var mana_cost: int = int(a.get("mana_cost", 0))
	if not ManaSystem.can_afford(p, mana_cost):
		return "Not enough mana (%d needed)." % mana_cost
	var hp_cost: int = int(a.get("hp_cost", 0))
	if hp_cost > 0 and p.bearer.hp <= hp_cost:
		return "Not enough HP — using %s now would be fatal." % a.name
	if needs_target(p.class_id):
		if target_uid < 0:
			if valid_targets(state, player).is_empty():
				return "No valid target for %s." % a.name
			return "Choose a target."
		if not valid_targets(state, player).has(target_uid):
			match a.id:
				"transmutation":
					return "Choose a friendly creature that costs 9 or less."
				"divine_healing":
					return "Choose a damaged friendly character."
				"arcane_spark":
					return "Elusive creatures can't be chosen by enemy abilities."
			return "Invalid target."
	return ""


static func activate(state: GameState, player: int, target_uid: int = -1) -> String:
	var err := validate(state, player, target_uid)
	if err != "":
		return err
	var p: PlayerState = state.players[player]
	var e: PlayerState = state.players[1 - player]
	var a := info(p.class_id)
	ManaSystem.spend(state, p, int(a.get("mana_cost", 0)))
	var hp_cost: int = int(a.get("hp_cost", 0))
	if hp_cost > 0:
		CombatSystem.pay_hp(state, player, hp_cost)
	p.ability_uses_this_turn += 1
	state.emit("ability", {"player": player, "ability": a.id, "target": target_uid})
	match a.id:
		"precision_shot":
			# Exactly 2 damage to the enemy bearer; ignores creatures and shields.
			CombatSystem.deal_damage(state, e.bearer, 2, p.bearer, true, "precision_shot")
		"arcane_spark":
			# Enemy target: 1 ordinary damage (shields/Barrier absorb it). Friendly target: +1 shield.
			var t := state.get_character(target_uid)
			if t.owner == player:
				CombatSystem.add_shield(state, t, 1)
			else:
				CombatSystem.deal_damage(state, t, 1, p.bearer, false, "arcane_spark")
		"iron_defense":
			CombatSystem.add_shield(state, p.bearer, 1)
		"dark_knowledge":
			TurnManager.draw_card(state, player)
		"transmutation":
			var c := state.get_character(target_uid)
			var options := CardDB.pool_with_cost(p.class_id, c.base_cost + 1)
			var pick: String = options[state.rng.randi_range(0, options.size() - 1)]
			EffectSystem.transform_creature(state, c, pick)
		"divine_healing":
			CombatSystem.heal(state, state.get_character(target_uid), 2)
	CombatSystem.resolve_deaths(state)
	if not state.is_over():
		EffectSystem.fire_trigger(state, "own_ability", player)
		CombatSystem.resolve_deaths(state)
	return ""
