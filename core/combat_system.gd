class_name CombatSystem
extends RefCounted
## Centralized damage, healing, shields, deaths and victory checks.
## Nothing else in the game changes HP directly.


## Deals damage to a character. Order: Barrier (creatures) -> shield -> HP.
## Returns total damage dealt (shield absorbed + HP lost).
static func deal_damage(state: GameState, target: Character, amount: int, source: Character = null,
		bypass_shield: bool = false, kind: String = "damage") -> int:
	if target == null or amount <= 0 or target.hp <= 0:
		return 0
	if not target.is_bearer and target.has_kw("barrier"):
		target.keywords.erase("barrier")
		state.emit("barrier_pop", {"target": target.uid})
		return 0
	var absorbed := 0
	if not bypass_shield and target.shield > 0:
		absorbed = mini(target.shield, amount)
		target.shield -= absorbed
	var hp_loss := amount - absorbed
	target.hp -= hp_loss
	state.emit("damage", {"target": target.uid, "amount": amount, "absorbed": absorbed,
		"hp_loss": hp_loss, "source": source.uid if source != null else -1, "kind": kind,
		"hp": target.hp, "shield": target.shield})
	if source != null and not source.is_bearer:
		if source.has_kw("lifesteal"):
			heal(state, state.players[source.owner].bearer, amount)
		if source.has_kw("venom") and not target.is_bearer and target.hp > 0:
			target.pending_destroy = true
			state.emit("venom", {"target": target.uid})
	if hp_loss > 0 and not target.is_bearer and not target.is_dead():
		EffectSystem.run_character_trigger(state, target, "damaged", {"amount": hp_loss})
	return amount


## Heals up to max HP. Returns HP actually restored. Fires friendly_healed triggers.
static func heal(state: GameState, target: Character, amount: int) -> int:
	if target == null or amount <= 0 or target.is_dead():
		return 0
	var healed := mini(amount, target.max_hp - target.hp)
	if healed <= 0:
		return 0
	target.hp += healed
	state.emit("heal", {"target": target.uid, "amount": healed, "hp": target.hp})
	EffectSystem.fire_trigger(state, "friendly_healed", target.owner, {"healed_uid": target.uid})
	return healed


static func add_shield(state: GameState, target: Character, amount: int) -> void:
	if target == null or amount <= 0 or target.is_dead():
		return
	target.shield += amount
	state.emit("shield", {"target": target.uid, "amount": amount, "shield": target.shield})


## Life payment (a cost, not damage): ignores shields.
static func pay_hp(state: GameState, player: int, amount: int) -> void:
	var b: Character = state.players[player].bearer
	b.hp -= amount
	state.emit("pay_hp", {"target": b.uid, "amount": amount, "hp": b.hp})


static func destroy(state: GameState, target: Character) -> void:
	if target == null or target.is_bearer or target.is_dead():
		return
	target.pending_destroy = true
	state.emit("destroy", {"target": target.uid})


## Creature-vs-creature or creature-vs-bearer combat. Assumes the attack was validated.
static func resolve_attack(state: GameState, attacker: Character, defender: Character) -> void:
	attacker.attacks_this_turn += 1
	state.emit("attack", {"attacker": attacker.uid, "target": defender.uid})
	EffectSystem.run_character_trigger(state, attacker, "attack", {"attack_target": defender.uid})
	if attacker.is_dead() or defender.is_dead() or state.is_over():
		resolve_deaths(state)
		return
	var atk_dmg := attacker.attack
	if defender.is_bearer and attacker.has_kw("marksman"):
		atk_dmg += GameConst.MARKSMAN_BEARER_BONUS
	var def_dmg := 0 if defender.is_bearer else defender.attack
	deal_damage(state, defender, atk_dmg, attacker)
	if def_dmg > 0:
		deal_damage(state, attacker, def_dmg, defender)
	resolve_deaths(state)


## Removes dead creatures (repeatedly, since death triggers can kill more), then checks victory.
static func resolve_deaths(state: GameState) -> void:
	var guard := 0
	while guard < 50:
		guard += 1
		var dead: Array = []
		for p in state.players:
			for i in p.board.size():
				var c: Character = p.board[i]
				if c != null and c.is_dead():
					dead.append({"c": c, "slot": i})
		if dead.is_empty():
			break
		for d in dead:
			var c: Character = d.c
			var owner: PlayerState = state.players[c.owner]
			owner.board[d.slot] = null
			if not c.is_token:
				owner.discard.append(c.card_id)
			state.emit("death", {"target": c.uid, "card": c.card_id, "player": c.owner, "slot": d.slot})
		for d in dead:
			EffectSystem.run_character_trigger(state, d.c, "death", {"slot": d.slot})
	check_winner(state)


static func check_winner(state: GameState) -> void:
	if state.is_over():
		return
	var dead0: bool = state.players[0].bearer.hp <= 0
	var dead1: bool = state.players[1].bearer.hp <= 0
	if dead0 and dead1:
		state.winner = GameConst.Winner.DRAW
	elif dead0:
		state.winner = GameConst.Winner.PLAYER1
	elif dead1:
		state.winner = GameConst.Winner.PLAYER0
	if state.is_over():
		state.emit("game_over", {"winner": state.winner})
