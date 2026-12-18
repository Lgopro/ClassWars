class_name ManaSystem
extends RefCounted
## Centralized mana rules.


static func can_afford(p: PlayerState, cost: int) -> bool:
	return cost <= p.mana


static func spend(state: GameState, p: PlayerState, cost: int) -> bool:
	if cost < 0 or cost > p.mana:
		return false
	p.mana -= cost
	state.emit("mana", {"player": p.index, "mana": p.mana, "max": p.max_mana})
	return true


## Turn-start mana: the first turn keeps the starting max (1); every later
## turn grows max mana by 1 up to the cap. Mana is then fully restored.
static func on_turn_start(state: GameState, p: PlayerState) -> void:
	if p.turns_taken > 1:
		p.max_mana = mini(GameConst.MANA_CAP, p.max_mana + 1)
	p.mana = p.max_mana
	state.emit("mana", {"player": p.index, "mana": p.mana, "max": p.max_mana})


## Temporary mana from card effects (cannot exceed the cap).
static func gain(state: GameState, p: PlayerState, amount: int) -> void:
	p.mana = mini(GameConst.MANA_CAP, p.mana + amount)
	state.emit("mana", {"player": p.index, "mana": p.mana, "max": p.max_mana})
