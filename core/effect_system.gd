class_name EffectSystem
extends RefCounted
## Data-driven interpreter for card effects and triggers.
## Each effect is a dictionary from the card JSON, e.g.
## {"trigger":"play","action":"damage","target":"chosen","amount":2}


## Creates a creature Character from a card id (not yet placed on the board).
static func make_creature(state: GameState, card_id: String, owner: int) -> Character:
	var card := CardDB.get_card(card_id)
	var c := Character.new()
	c.uid = state.new_uid()
	c.owner = owner
	c.card_id = card_id
	c.attack = card.attack
	c.hp = card.hp
	c.max_hp = card.hp
	c.base_cost = card.cost
	c.spell_power = card.spell_power
	c.is_token = card["class"] == "token"
	for k in card.keywords:
		c.keywords[k] = true
	c.sleeping = true
	return c


## Places a new creature in a slot. Returns the creature or null if the slot is taken.
static func place_creature(state: GameState, card_id: String, owner: int, slot: int) -> Character:
	var p: PlayerState = state.players[owner]
	if slot < 0 or slot >= p.board.size() or p.board[slot] != null:
		return null
	var c := make_creature(state, card_id, owner)
	p.board[slot] = c
	state.emit("summon", {"target": c.uid, "card": card_id, "player": owner, "slot": slot})
	return c


## Runs every effect of a card for a trigger. `source` is the creature (null for spells).
static func run_card_effects(state: GameState, card_id: String, trigger: String, owner: int,
		source: Character, chosen_uid: int, is_spell: bool, ctx: Dictionary = {}) -> void:
	var card := CardDB.get_card(card_id)
	for eff in card.get("effects", []):
		if state.is_over():
			return
		if eff.get("trigger", "") != trigger:
			continue
		execute(state, eff, owner, source, chosen_uid, is_spell, ctx)


## Runs a single creature's effects for a trigger (e.g. its death or attack effects).
static func run_character_trigger(state: GameState, ch: Character, trigger: String, ctx: Dictionary = {}) -> void:
	if ch == null or ch.is_bearer or ch.silenced:
		return
	if state.trigger_depth >= GameConst.MAX_TRIGGER_DEPTH:
		return
	var card := CardDB.get_card(ch.card_id)
	var has := false
	for eff in card.get("effects", []):
		if eff.get("trigger", "") == trigger:
			has = true
			break
	if not has:
		return
	state.trigger_depth += 1
	state.emit("trigger", {"source": ch.uid, "trigger": trigger, "card": ch.card_id})
	run_card_effects(state, ch.card_id, trigger, ch.owner, ch, -1, false, ctx)
	state.trigger_depth -= 1


## Fires a trigger on every living creature a player controls (slot order).
static func fire_trigger(state: GameState, trigger: String, player: int, ctx: Dictionary = {}) -> void:
	if state.trigger_depth >= GameConst.MAX_TRIGGER_DEPTH:
		return
	var p: PlayerState = state.players[player]
	for c in p.creatures():
		if state.is_over():
			return
		if c.is_dead():
			continue
		if trigger == "friendly_healed" and ctx.get("healed_uid", -1) == c.uid:
			continue  # a creature does not react to its own healing (prevents loops)
		run_character_trigger(state, c, trigger, ctx)


static func check_condition(state: GameState, cond: String, owner: int) -> bool:
	var p: PlayerState = state.players[owner]
	var e: PlayerState = state.players[1 - owner]
	match cond:
		"":
			return true
		"spell_cast_this_turn":
			return p.spells_cast_this_turn > 0
		"bearer_damaged":
			return p.bearer.hp < p.bearer.max_hp
		"has_shield":
			return p.bearer.shield > 0
		"enemy_has_no_creatures":
			return e.creature_count() == 0
		"ability_used_this_turn":
			return p.ability_uses_this_turn > 0
		"low_hp":
			return p.bearer.hp <= 10
	return false


static func compute_amount(state: GameState, eff: Dictionary, owner: int, is_spell: bool) -> int:
	var p: PlayerState = state.players[owner]
	var amount: int = eff.get("amount", 0)
	if eff.has("amount_from"):
		var v := 0
		match eff.amount_from:
			"own_shield":
				v = p.bearer.shield
			"friendly_creature_count":
				v = p.creature_count()
			"enemy_creature_count":
				v = state.players[1 - owner].creature_count()
			"cards_in_hand":
				v = p.hand.size()
			"missing_hp":
				v = p.bearer.max_hp - p.bearer.hp
		amount += v * int(eff.get("per", 1))
	if is_spell and eff.get("action", "") == "damage":
		amount += p.spell_power()
	return amount


static func resolve_targets(state: GameState, eff: Dictionary, owner: int, source: Character, chosen_uid: int,
		ctx: Dictionary = {}) -> Array:
	var me: PlayerState = state.players[owner]
	var foe: PlayerState = state.players[1 - owner]
	var out: Array = []
	match eff.get("target", "player"):
		"chosen":
			var c := state.get_character(chosen_uid)
			if c != null and not c.is_dead():
				out.append(c)
		"self":
			if source != null and not source.is_dead() and me.slot_of(source.uid) >= 0:
				out.append(source)
		"own_bearer":
			out.append(me.bearer)
		"enemy_bearer":
			out.append(foe.bearer)
		"adjacent":
			if source != null:
				var s := me.slot_of(source.uid)
				if s < 0:
					s = int(ctx.get("slot", -1))
				for i in [s - 1, s + 1]:
					if s >= 0 and i >= 0 and i < me.board.size() and me.board[i] != null:
						out.append(me.board[i])
		"all_enemy_creatures":
			out = foe.creatures()
		"all_friendly_creatures":
			out = me.creatures()
		"other_friendly_creatures":
			for c in me.creatures():
				if source == null or c.uid != source.uid:
					out.append(c)
		"all_creatures":
			out = me.creatures() + foe.creatures()
		"all_other_creatures":
			for c in me.creatures() + foe.creatures():
				if source == null or c.uid != source.uid:
					out.append(c)
		"all_enemies":
			out = [foe.bearer] + foe.creatures()
		"all_characters":
			out = [me.bearer, foe.bearer] + me.creatures() + foe.creatures()
		"random_enemy_creature":
			out = _pick_random(state, _alive(foe.creatures()))
		"random_enemy":
			out = _pick_random(state, _alive([foe.bearer] + foe.creatures()))
		"random_friendly_creature":
			var cands: Array = []
			for c in me.creatures():
				if source == null or c.uid != source.uid:
					cands.append(c)
			out = _pick_random(state, _alive(cands))
	return _alive(out)


static func _alive(arr: Array) -> Array:
	var out: Array = []
	for c in arr:
		if c != null and not c.is_dead():
			out.append(c)
	return out


static func _pick_random(state: GameState, arr: Array) -> Array:
	if arr.is_empty():
		return []
	return [arr[state.rng.randi_range(0, arr.size() - 1)]]


## Executes one effect.
static func execute(state: GameState, eff: Dictionary, owner: int, source: Character, chosen_uid: int,
		is_spell: bool, ctx: Dictionary = {}) -> void:
	if not check_condition(state, eff.get("condition", ""), owner):
		return
	var action: String = eff.get("action", "")
	var amount := compute_amount(state, eff, owner, is_spell)
	var target_player: int = owner if eff.get("player", "self") == "self" else 1 - owner
	var tp: PlayerState = state.players[target_player]
	match action:
		"draw":
			for i in amount:
				TurnManager.draw_card(state, target_player)
			return
		"gain_mana":
			ManaSystem.gain(state, tp, amount)
			return
		"pay_hp":
			CombatSystem.pay_hp(state, owner, amount)
			return
		"summon":
			var count: int = eff.get("count", 1)
			for i in count:
				var slot := tp.free_slot()
				var pref: int = int(ctx.get("slot", -1))
				if target_player == owner and pref >= 0 and tp.board[pref] == null:
					slot = pref
				if slot < 0:
					break
				place_creature(state, eff.card, target_player, slot)
			return
		"add_card_to_hand":
			var count2: int = eff.get("count", 1)
			for i in count2:
				if tp.hand.size() < GameConst.HAND_LIMIT:
					tp.hand.append(eff.card)
					state.emit("add_to_hand", {"player": target_player, "card": eff.card})
			return
		"discard_random":
			for i in amount:
				if tp.hand.is_empty():
					break
				var idx := state.rng.randi_range(0, tp.hand.size() - 1)
				var cid: String = tp.hand[idx]
				tp.hand.remove_at(idx)
				tp.discard.append(cid)
				state.emit("discard", {"player": target_player, "card": cid})
			return
	# Character-targeted actions.
	var targets := resolve_targets(state, eff, owner, source, chosen_uid, ctx)
	if action == "damage":
		# Damage to multiple targets is simultaneous: all hits land before deaths resolve.
		for t in targets:
			CombatSystem.deal_damage(state, t, amount, source, false, "spell" if is_spell else "effect")
		return
	for t in targets:
		match action:
			"heal":
				CombatSystem.heal(state, t, amount)
			"shield":
				CombatSystem.add_shield(state, t, amount)
			"buff":
				var a: int = eff.get("attack", 0)
				var h: int = eff.get("hp", 0)
				t.attack = maxi(0, t.attack + a)
				t.max_hp += h
				t.hp += h
				state.emit("buff", {"target": t.uid, "attack": a, "hp": h})
			"add_keyword":
				t.keywords[eff.keyword] = true
				state.emit("keyword", {"target": t.uid, "keyword": eff.keyword})
			"destroy":
				CombatSystem.destroy(state, t)
			"stun":
				if not t.is_bearer:
					t.stunned = true
					state.emit("stun", {"target": t.uid})
			"transform":
				if not t.is_bearer:
					var pool_class: String = state.players[owner].class_id
					var cost: int
					if eff.has("cost"):
						cost = int(eff.cost)
					else:
						cost = t.base_cost + int(eff.get("cost_delta", 1))
					var options := CardDB.pool_with_cost(pool_class, cost)
					if not options.is_empty():
						transform_creature(state, t, options[state.rng.randi_range(0, options.size() - 1)])
			"return_to_hand":
				return_to_hand(state, t)
			"silence":
				if not t.is_bearer:
					t.silenced = true
					t.keywords.clear()
					t.spell_power = 0
					t.stunned = false
					state.emit("silence", {"target": t.uid})
			"take_control":
				take_control(state, t, owner)


## Replaces a creature with a brand-new creature of another card (Assumption A8).
static func transform_creature(state: GameState, ch: Character, new_card_id: String) -> Character:
	var p: PlayerState = state.players[ch.owner]
	var slot := p.slot_of(ch.uid)
	if slot < 0:
		return null
	var nc := make_creature(state, new_card_id, ch.owner)
	p.board[slot] = nc
	if not ch.is_token:
		p.discard.append(ch.card_id)
	state.emit("transform", {"from": ch.uid, "from_card": ch.card_id, "target": nc.uid,
		"card": new_card_id, "player": ch.owner, "slot": slot})
	run_character_trigger(state, nc, "transmuted")
	return nc


## Moves an enemy creature to `new_owner`'s battlefield. No effect if that side is full.
static func take_control(state: GameState, ch: Character, new_owner: int) -> void:
	if ch.is_bearer or ch.owner == new_owner:
		return
	var from: PlayerState = state.players[ch.owner]
	var to: PlayerState = state.players[new_owner]
	var dest := to.free_slot()
	var src := from.slot_of(ch.uid)
	if dest < 0 or src < 0:
		return
	from.board[src] = null
	to.board[dest] = ch
	ch.owner = new_owner
	ch.sleeping = true
	ch.attacks_this_turn = 0
	state.emit("take_control", {"target": ch.uid, "card": ch.card_id, "player": new_owner, "slot": dest, "from_slot": src})


static func return_to_hand(state: GameState, ch: Character) -> void:
	if ch.is_bearer:
		return
	var p: PlayerState = state.players[ch.owner]
	var slot := p.slot_of(ch.uid)
	if slot < 0:
		return
	p.board[slot] = null
	if not ch.is_token:
		if p.hand.size() < GameConst.HAND_LIMIT:
			p.hand.append(ch.card_id)
		else:
			p.discard.append(ch.card_id)
	state.emit("bounce", {"target": ch.uid, "card": ch.card_id, "player": ch.owner, "slot": slot})
