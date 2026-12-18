extends SceneTree
## Renders a scene and saves screenshots (used for visual QA under a virtual display).
##   SCENE=res://scenes/battle.tscn OUT=/tmp/shot SCRIPT=demo godot --path . -s res://tests/screenshot.gd

var frames := 0
var out := ""
var scene_node: Node
var script_name := ""
var step := 0
var wait_until := 0.0


func _initialize() -> void:
	out = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/shot"
	script_name = OS.get_environment("SCRIPT")
	var settings = root.get_node_or_null("Settings")
	if settings:
		settings.match_seed = int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 7
		if OS.get_environment("PCLASS") != "":
			settings.player_class = OS.get_environment("PCLASS")
		if OS.get_environment("ACLASS") != "":
			settings.ai_class = OS.get_environment("ACLASS")
		settings.animation_speed = 3.0
	change_scene_to_file(OS.get_environment("SCENE"))


func shot(name: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png("%s_%s.png" % [out, name])
	print("saved ", out, "_", name)


func _process(_delta: float) -> bool:
	frames += 1
	var now := Time.get_ticks_msec() / 1000.0
	if now < wait_until:
		return false
	if script_name == "":
		if frames == 40:
			shot("0")
			quit()
		return false
	var b = current_scene
	if b == null:
		return false
	match script_name:
		"battle":
			_battle_script(b, now)
	return false


func _battle_script(b, now: float) -> void:
	match step:
		0:
			if frames > 30 and not b.busy:
				shot("start")
				step = 1
		1:
			# Let the human player act: give them mana and play some cards for the screenshot.
			if b.busy or b.game.state.active != 0:
				return
			var p = b.game.state.players[0]
			p.max_mana = 10
			p.mana = 10
			b._sync_all(false)
			# Hover a card in hand for the detail panel.
			if b.hand_views.size() > 0:
				b._on_hand_card_hovered(b.hand_views[0], true)
			wait_until = now + 0.5
			step = 2
		2:
			shot("hover")
			# Play every affordable card (first legal play each time).
			var played := 0
			for i in 6:
				var acts = b.game.legal_actions()
				var pa = null
				for a in acts:
					if a.type == "play":
						pa = a
						break
				if pa == null:
					break
				b.game.perform(pa)
				played += 1
			b.game.state.take_events()
			b._sync_all(false)
			wait_until = now + 0.6
			step = 3
		3:
			shot("played")
			# Enter attack targeting mode with a ready creature, if any.
			var p = b.game.state.players[0]
			for c in p.creatures():
				c.sleeping = false
			b._sync_all(false)
			for c in p.creatures():
				b._click_character(c.uid)
				break
			b.arrow_layer.target = b.bearer_views[1].position + Vector2(75, 75)
			b.arrow_layer.queue_redraw()
			wait_until = now + 0.5
			step = 4
		4:
			shot("targeting")
			b._cancel_mode()
			b._on_end_turn_pressed()
			step = 5
		5:
			if b.game.state.active == 0 and not b.busy:
				shot("after_ai")
				# Force a victory to capture the game-over screen.
				b.game.state.players[1].bearer.hp = 1
				CombatSystem.deal_damage(b.game.state, b.game.state.players[1].bearer, 5)
				CombatSystem.check_winner(b.game.state)
				b.game.state.take_events()
				b._sync_all(false)
				b._check_game_over()
				wait_until = now + 2.0
				step = 6
		6:
			shot("victory")
			quit()
