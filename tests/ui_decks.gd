extends SceneTree
## End-to-end UI test for custom decks: builds decks in the Deck Builder with simulated mouse
## clicks, saves them, selects them on the class screen and starts a battle with them.

var fails: Array = []


func _initialize() -> void:
	run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _click(pos: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = pos
	mv.global_position = pos
	root.push_input(mv, true)
	await _frames(2)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.position = pos
		ev.global_position = pos
		ev.button_index = button
		ev.pressed = pressed
		root.push_input(ev, true)
		await _frames(2)


func _center(c: Control) -> Vector2:
	return c.global_position + c.size / 2


func _check(cond: bool, msg: String) -> void:
	print(("PASS " if cond else "FAIL ") + msg)
	if not cond:
		fails.append(msg)


func _button(scene: Node, text: String) -> Button:
	for n in scene.find_children("*", "Button", true, false):
		if n.text == text:
			return n
	return null


func run() -> void:
	DeckStorage.path = "user://ui_test_decks.json"
	if FileAccess.file_exists(DeckStorage.path):
		DirAccess.remove_absolute(DeckStorage.path)
	var settings = root.get_node("Settings")
	settings.builder_class = "mage"
	change_scene_to_file("res://scenes/deck_builder.tscn")
	await _frames(10)
	var b = current_scene
	# 1) Standard-only player deck: Standard filter, click every visible tile twice.
	await _click(_center(b.filter_buttons["standard"]))
	await _frames(4)
	var clicks := 0
	for t in b.pool_views:
		if not Rect2(Vector2.ZERO, b.size).has_point(_center(t)):
			continue
		for i in 2:
			await _click(_center(t))
			clicks += 1
	_check(b.cards.size() > 0, "clicking pool tiles adds cards (%d added from %d clicks)" % [b.cards.size(), clicks])
	_check(DeckRules.class_card_count("mage", b.cards) == 0, "standard filter only added standard cards")
	# Right-click removes a copy.
	var first = b.pool_views[0]
	var before: int = b.cards.size()
	await _click(_center(first), MOUSE_BUTTON_RIGHT)
	_check(b.cards.size() == before - 1, "right-click removes a copy")
	# Save as a draft (whatever is visible may be < 50).
	await _click(_center(b.get_node("%SaveBtn") if b.has_node("%SaveBtn") else b.find_child("SaveBtn", true, false)))
	await _frames(4)
	var saved := DeckStorage.get_deck("player", "mage", 1)
	_check(not saved.is_empty(), "Save button stores the deck (draft=%s, %d cards)" % [str(not saved.get("complete", false)), saved.get("cards", []).size()])
	# Complete it programmatically through the builder's own add path (scrolled-off tiles).
	for id in CardDB.standard_ids():
		while b.cards.size() < 50 and DeckRules.can_add("mage", b.cards, id) == "":
			b.add_card(id)
	await _click(_center(b.find_child("SaveBtn", true, false)))
	await _frames(4)
	saved = DeckStorage.get_deck("player", "mage", 1)
	_check(saved.get("complete", false) and DeckRules.class_card_count("mage", saved.cards) == 0, "standard-only 50-card deck saved as complete")
	# Rename button: renames the saved deck, cards unchanged.
	var cards_before: Array = saved.cards.duplicate()
	b.name_edit.text = "Fire and Fury"
	await _click(_center(b.find_child("RenameBtn", true, false)))
	await _frames(4)
	saved = DeckStorage.get_deck("player", "mage", 1)
	_check(saved.name == "Fire and Fury" and saved.cards == cards_before, "Rename button renames the deck, cards unchanged")
	_check(not b.dirty, "nothing left unsaved after a plain rename")
	# Names must differ: another deck already called "Wall".
	DeckStorage.save_deck("player", "warrior", 1, "Wall", CardDB.deck_list("warrior"))
	b.name_edit.text = "wall"
	await _click(_center(b.find_child("RenameBtn", true, false)))
	await _frames(4)
	_check(DeckStorage.get_deck("player", "mage", 1).name == "Fire and Fury" and b.status_label.text.contains("already have a deck"), "duplicate name refused with a message: " + b.status_label.text)
	b.name_edit.text = "Fire and Fury"
	b.dirty = false

	# 2) The builder has no computer decks any more.
	_check(not ("owner_buttons" in b) or b.get("owner_buttons") == null, "no You/Computer toggle in the builder")
	await _frames(20)
	root.get_texture().get_image().save_png("/tmp/deckbuilder.png")

	# 3) Class select: choose the custom deck; the enemy deck picker is gone.
	settings.player_class = "mage"
	change_scene_to_file("res://scenes/class_select.tscn")
	await _frames(10)
	var cs = current_scene
	cs._select("mage")
	cs.opp_option.select(3)  # Warrior
	cs.opp_option.item_selected.emit(3)
	_check(not ("ai_deck_option" in cs), "enemy deck picker removed")
	cs.my_deck_option.select(0)
	cs.my_deck_option.item_selected.emit(0)
	_check(cs.deck_note.text.begins_with("Standard deck"), "note for standard deck: " + cs.deck_note.text)
	cs.my_deck_option.select(1)
	cs.my_deck_option.item_selected.emit(1)
	_check(cs.deck_note.text.contains("build its own"), "note for custom deck: " + cs.deck_note.text)
	_check(cs.my_deck_option.get_item_text(1).contains("Custom 1"), "your deck list shows the saved deck: " + cs.my_deck_option.get_item_text(1))
	await _frames(5)
	root.get_texture().get_image().save_png("/tmp/classselect_decks.png")
	await _click(_center(_button(cs, "BATTLE!")))
	await _frames(10)
	var bt = current_scene
	var guard := 0
	while bt.game == null and guard < 2000:
		await process_frame
		guard += 1
	_check(bt.game != null, "battle started")
	if bt.game != null:
		var p0: PlayerState = bt.game.state.players[0]
		var p1: PlayerState = bt.game.state.players[1]
		var a0: Array = p0.deck + p0.hand
		var a1: Array = p1.deck + p1.hand
		a0.sort()
		a1.sort()
		var w0: Array = DeckStorage.get_deck("player", "mage", 1).cards.duplicate()
		w0.sort()
		var std: Array = CardDB.deck_list("warrior")
		std.sort()
		var shown: Array = bt.ai_deck_cards.duplicate()
		shown.sort()
		_check(a0 == w0, "player plays the custom deck")
		_check(DeckRules.is_valid("warrior", a1), "computer built a legal deck")
		_check(a1 != std, "computer's deck is its own build, not the standard deck")
		_check(a1 == shown, "the deck revealed after the match is the one it played")
		_check(bt.log_box.get_parsed_text().contains("Computer-built custom deck"), "battle log mentions the computer-built deck")
		_check(not bt.log_box.get_parsed_text().contains(CardDB.get_card(a1[0]).name + " ×"), "deck list not revealed during play")
		# End the match and open the enemy deck.
		await _frames(60)
		bt.game.state.players[1].bearer.hp = 0
		CombatSystem.check_winner(bt.game.state)
		bt.game.state.take_events()
		bt._check_game_over()
		var g2 := 0
		while _button(bt, "View Enemy Deck") == null and g2 < 600:
			await process_frame
			g2 += 1
		var vb := _button(bt, "View Enemy Deck")
		_check(vb != null, "game-over screen offers View Enemy Deck")
		if vb:
			await _frames(30)
			await _click(_center(vb))
			await _frames(10)
			_check(bt.discard_popup != null, "enemy deck shown after the match")
			root.get_texture().get_image().save_png("/tmp/enemy_deck.png")
	DeckStorage.path = "user://decks.json"
	print("UI deck test: %d failure(s)" % fails.size())
	quit(0 if fails.is_empty() else 1)
