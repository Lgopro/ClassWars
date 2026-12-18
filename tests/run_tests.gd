extends SceneTree
## Headless test runner:  godot --headless --path . -s res://tests/run_tests.gd
## Runs every method starting with "test_" in every tests/test_*.gd file.

const SUITES := ["test_mana.gd", "test_combat.gd", "test_turns.gd", "test_abilities.gd",
	"test_cards.gd", "test_keywords.gd", "test_ai.gd", "test_decks.gd", "test_codec.gd"]


func _init() -> void:
	CardDB.ensure_loaded()
	var total := 0
	var failed: Array = []
	var only := OS.get_environment("TEST_ONLY")
	for suite_file in SUITES:
		if only != "" and not suite_file.contains(only):
			continue
		var script: GDScript = load("res://tests/" + suite_file)
		if script == null:
			failed.append("Could not load " + suite_file)
			continue
		var suite = script.new()
		for m in script.get_script_method_list():
			var name: String = m.name
			if not name.begins_with("test_"):
				continue
			total += 1
			suite.current = suite_file.get_basename() + "." + name
			var before: int = suite.failures.size()
			suite.call(name)
			var status := "PASS" if suite.failures.size() == before else "FAIL"
			print("  [%s] %s" % [status, suite.current])
		failed.append_array(suite.failures)
	print("")
	for f in failed:
		print("FAILURE: ", f)
	print("\n%d tests run, %d assertion failures" % [total, failed.size()])
	quit(1 if failed.size() > 0 else 0)
