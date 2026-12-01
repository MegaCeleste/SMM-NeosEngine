extends Node

var _failures: int = 0


func _ready() -> void:
	GM.auto_tick = false
	G.idioma = 3.0
	_check(G.config.language == 3.0, "Legacy language writes reach GameConfig")
	G.config.master_volume = 0.25
	_check(G.audiomaster == 0.25, "Typed volume writes reach the legacy getter")
	G.set(&"shadows", 1.0)
	_check(G.config.shadows == 1.0 and G.get(&"shadows") == 1.0, "ConfigFile-facing access uses the bridge")
	G.my1 = "Author"
	_check(G.config.profile_author == "Author" and not G.config.is_guest, "The author is stored as text")
	G.config.profile_author = "Editor"
	_check(G.my1 == "Editor", "Typed author writes reach the legacy getter")
	G.my1 = 0.0
	_check(G.config.is_guest and GM.veq(G.my1, 0.0), "The guest sentinel round-trips")

	G.bg_level = "underwater"
	_check(G.level.theme == "underwater", "Legacy theme writes reach LevelState")
	G.level.checkpoint_room = A.rm_template
	_check(G.checkpointroom == A.rm_template, "Checkpoint room IDs round-trip")
	var trigger: GMObject = GMObject.new()
	G.bonus_obj = trigger
	_check(G.level.bonus_trigger == trigger and G.bonus_obj == trigger, "Music triggers accept instances")
	G.bonus_obj = 0.0
	_check(G.level.bonus_trigger == null and G.bonus_obj == 0, "Music triggers preserve numeric reset tokens")
	G.bowser_obj = trigger
	trigger.free()
	_check(G.level.boss_trigger == null and G.bowser_obj == -1, "Freed music triggers expire without retaining nodes")
	G.bowser_obj = A.obj_lighting
	_check(G.level.boss_trigger_id == A.obj_lighting, "Music triggers preserve legacy object IDs")

	G.session.score = 100.0
	_check(GM.score == 100.0, "Typed score writes reach the runtime counter")
	GM.score += 50.0
	_check(G.session.score == 150.0, "Legacy score writes reach SessionState")
	G.coins = 17.0
	G.session.lives = 5.0
	_check(G.session.coins == 17.0 and G.lives == 5.0, "Session counters bridge both directions")
	G.played_levels.append("example.openwe.json")
	_check(G.session.played_levels.size() == 1, "Legacy arrays retain shared identity")

	G.select_resource = A.obj_resource_empty
	_check(G.editor.selected_resource == A.obj_resource_empty, "Editor selections use object IDs")
	G.editor.save_filename = "example.openwe.json"
	_check(G.save_changes == "example.openwe.json", "Legacy save controls read the typed filename")
	G.save_changes = 0.0
	_check(G.editor.save_filename.is_empty() and GM.veq(G.save_changes, 0.0), "The unsaved sentinel round-trips")
	var other_editor: EditorState = EditorState.new()
	_check(other_editor.selected_resource == 0, "A new container owns its own state")
	print("Global state tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", label)
