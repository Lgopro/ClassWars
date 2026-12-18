class_name Character
extends RefCounted
## A bearer or a creature on the battlefield.

var uid: int = 0
var owner: int = 0
var card_id: String = ""
var is_bearer: bool = false
var attack: int = 0
var hp: int = 0
var max_hp: int = 0
var shield: int = 0
var base_cost: int = 0
var keywords: Dictionary = {}
var sleeping: bool = false
var attacks_this_turn: int = 0
var stunned: bool = false
var spell_power: int = 0
var pending_destroy: bool = false
var is_token: bool = false
var silenced: bool = false


func has_kw(k: String) -> bool:
	return keywords.has(k)


func is_dead() -> bool:
	return hp <= 0 or pending_destroy


func is_damaged() -> bool:
	return hp < max_hp


func can_attack_now() -> bool:
	if is_bearer or is_dead():
		return false
	if attack <= 0 or stunned or attacks_this_turn >= max_attacks():
		return false
	if sleeping and not has_kw("charge"):
		return false
	return true


func max_attacks() -> int:
	return 2 if has_kw("windfury") else 1


func clone() -> Character:
	var c := Character.new()
	c.uid = uid
	c.owner = owner
	c.card_id = card_id
	c.is_bearer = is_bearer
	c.attack = attack
	c.hp = hp
	c.max_hp = max_hp
	c.shield = shield
	c.base_cost = base_cost
	c.keywords = keywords.duplicate()
	c.sleeping = sleeping
	c.attacks_this_turn = attacks_this_turn
	c.stunned = stunned
	c.spell_power = spell_power
	c.pending_destroy = pending_destroy
	c.is_token = is_token
	c.silenced = silenced
	return c


func describe() -> String:
	if is_bearer:
		return "Bearer[%d] %d/%d hp +%d shield" % [owner, hp, max_hp, shield]
	return "%s#%d %d/%d" % [card_id, uid, attack, hp]
