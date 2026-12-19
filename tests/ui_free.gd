extends SceneTree
## Free version (CrazyGames) test. Run with CW_FREE=1.
## Main menu has no Deck Builder; class select offers only the Offensive and Defensive decks and no Edit Decks;
## a match starts with the chosen fixed deck and the computer uses one of its class's two fixed decks.

var fails := 0


func _initialize() -> void:
	run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _check(c: bool, msg: String) -> void:
	print(("PASS " if c else "FAIL ") + msg)
	if not c:
		fails += 1


func _visible_button(parent: Node, text: String) -> Button:
	for n in parent.find_children("*", "Button", true, false):
		if n.text == text and n.is_visible_in_tree():
			return n
	return null


func run() -> void:
	_check(GameConst.is_free_version(), "free version is on (CW_FREE=1)")
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames(20)
	var menu := current_scene
	_check(_visible_button(menu, "Play") != null, "main menu has Play")
	_check(_visible_button(menu, "Play Online") == null, "main menu has no Play Online")
	_check(_visible_button(menu, "Deck Builder") == null, "main menu has no Deck Builder")

	change_scene_to_file("res://scenes/class_select.tscn")
	await _frames(20)
	var cs := current_scene
	_check(_visible_button(cs, "Edit Decks") == null, "class select has no Edit Decks button")
	var opt: OptionButton = cs.my_deck_option
	_check(opt.item_count == 2, "exactly two deck choices (got %d)" % opt.item_count)
	if opt.item_count == 2:
		_check(opt.get_item_text(0) == "Offensive deck" and opt.get_item_id(0) == PresetDecks.OFFENSIVE, "first choice is the Offensive deck")
		_check(opt.get_item_text(1) == "Defensive deck" and opt.get_item_id(1) == PresetDecks.DEFENSIVE, "second choice is the Defensive deck")
	_check(not cs.info_text.text.contains("Edit Decks"), "class text does not mention Edit Decks")

	var settings = root.get_node("Settings")
	for choice in [PresetDecks.OFFENSIVE, PresetDecks.DEFENSIVE]:
		settings.player_class = "archer"
		settings.ai_class = "cleric"
		settings.difficulty = "easy"
		settings.online = false
		settings.match_seed = 5
		settings.player_deck_choice = choice
		change_scene_to_file("res://scenes/battle.tscn")
		await _frames(90)
		var b = current_scene
		_check(b.game != null, "%s: match started" % PresetDecks.label(choice))
		if b.game != null:
			var p0 = b.game.state.players[0]
			var total: int = p0.deck.size() + p0.hand.size()
			_check(total == 50, "%s: player has 50 cards in deck + hand (got %d)" % [PresetDecks.label(choice), total])
			var expected: Array = PresetDecks.get_deck("archer", choice).cards
			var all: Array = p0.deck + p0.hand
			var same := true
			for id in all:
				if not expected.has(id):
					same = false
			_check(same, "%s: player plays the chosen fixed deck" % PresetDecks.label(choice))
			var ai_ok: bool = b.ai_deck_cards == PresetDecks.get_deck("cleric", PresetDecks.OFFENSIVE).cards \
				or b.ai_deck_cards == PresetDecks.get_deck("cleric", PresetDecks.DEFENSIVE).cards
			_check(ai_ok, "%s: computer uses one of its class's fixed decks" % PresetDecks.label(choice))
	print("ui_free: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)
