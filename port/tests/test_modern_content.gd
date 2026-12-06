extends Node

const Canary = preload("fixtures/modern_content/canary_definition.gd")
const Actor = preload("fixtures/modern_content/canary_enemy.gd")
const CELL: Vector2 = Vector2(224, 320)
const WALK_SPEED: float = 0.45
const TITLE: String = "modern-content-canary"

var _failures: int = 0


func _ready() -> void:
	var manual: bool = "--manual" in OS.get_cmdline_user_args()
	GM.auto_tick = manual
	NativeUI.enabled_for_tests = not manual
	_check(EntityRegistry.by_id(Canary.ID) == null, "Production bootstrap does not register the canary.")
	if not _check(Canary.register_fixture() == OK, "The canary registers with its imported PNG and WAV."):
		await GM._quit_for_test(1)
		return
	GM.game_start(A.rm_logo)
	GM.instance_find(A.obj_persistent, 0).alarm[4] = -1.0
	G.my1 = "Canary Test"
	_open_editor("")
	if manual:
		return
	var marker: RegisteredEditorMarker = _place_from_wheel()
	if marker != null:
		_edit_inspector(marker)
		_test_playtest(marker)
		_save_reload()
	print("Modern content canary: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _open_editor(filename: String) -> void:
	G.last_level = filename
	GM.room_goto(A.rm_editor)
	if GM.auto_tick:
		return
	_tick(100)
	var manager: EditorManager = GM.instance_find(A.obj_editormanager, 0) as EditorManager
	manager.x = 192.0
	manager.y = 324.0


func _place_from_wheel() -> RegisteredEditorMarker:
	GM.instance_find(A.obj_expand, 0)._mouse_4()
	_tick(15)
	GM.instance_find(A.obj_btn_header_3, 0)._mouse_4()
	for page: int in range(EditorPalettePages.header_start_page(2), EditorPalettePages.header_start_page(3) - 1):
		GM.instance_find(A.obj_next_before, 1)._mouse_4()
	var card: GMObject = GM.instance_find(A.obj_card_circle, 0)
	if not _check(card != null and card.custom_entity_id == Canary.ID, "The canary appears in the enemy wheel."):
		return null
	card._mouse_4()
	_tick(20)
	_click_cell()
	var marker: RegisteredEditorMarker = _find_marker()
	_check(marker != null and marker.visible, "Selecting the wheel card and clicking the canvas places the canary.")
	return marker


func _edit_inspector(marker: RegisteredEditorMarker) -> void:
	G.select_resource = A.obj_resource_empty
	_click_cell()
	GM.tick()
	var field: SpinBox = NativeUI.find_child("walk_speed", true, false) as SpinBox
	if _check(field != null, "The inspector exposes the typed walk speed."):
		field.value = WALK_SPEED
	NativeUI.close_panels()
	var props: Dictionary = EntityRegistry.by_editor_instance(marker).read_editor_props(marker)
	_check(is_equal_approx(float(props["walk_speed"]), WALK_SPEED), "The inspector applies the edited speed.")


func _test_playtest(marker: RegisteredEditorMarker) -> void:
	_toggle_play(true)
	_check(not marker.visible, "Playtest hides the editor marker.")
	var object_id: int = GM.asset_get_index(String(Canary.ID))
	var actor: Actor = GM.instance_find(object_id, 0) as Actor
	if _check(actor != null and actor.has_meta(EntityRegistry.PLAYTEST_INSTANCE), "Playtest spawns the modern enemy."):
		_check(GM.object_get_parent(object_id) == A.obj_enemyparent, "The runtime uses the legacy enemy hierarchy.")
		_check(actor.activation_count == 1, "The normal editor transition activates the enemy once.")
		var manager: EditorManager = GM.instance_find(A.obj_editormanager, 0) as EditorManager
		EditorPlaytest.activate_actors(manager)
		_check(actor.activation_count == 1, "Legacy reactivation does not repeat the typed hook.")
		_check(is_equal_approx(actor.walk_speed, WALK_SPEED), "The enemy receives the edited speed.")
		_check(is_equal_approx(absf(actor.velocity.x), WALK_SPEED), "The enemy starts at its configured speed.")
		_check(actor.image_speed == Actor.PLAYTEST_ANIMATION_RATE and actor.alarm[10] == -1.0,
			"Legacy reactivation preserves native animation and alarm settings.")
		var sprite: GMSprite = GM.sprites[actor.sprite_index]
		_check(sprite.frames == 2 and sprite.masks.size() == 2, "The canary uses both native frames and masks.")
		_stomp(actor)
	_toggle_play(false)
	_check(marker.visible, "Returning to edit restores the marker after the enemy is defeated.")


func _stomp(actor: Actor) -> void:
	var player: PlayerBase = GM.instance_find(A.obj_mario, 0) as PlayerBase
	if not _check(player != null, "Playtest creates the player."):
		return
	actor.vspeed = 0.0
	player.x = actor.x
	player.y += actor.bbox_top + 1.0 - player.bbox_bottom
	player.yprevious = player.y
	player.vspeed = 1.0
	player.stompstyle = 0.0
	player.invincible = 0.0
	var previous: GMObject = GM.other
	GM.other = player
	actor._collision_obj_mario(player)
	_check(GM.other == player, "The stomp preserves the collision's event context.")
	GM.other = previous
	_check(actor._destroyed and actor.stomped_by == player, "A regular stomp passes the player to the defeat hook.")
	_check(GM.audio_is_playing(actor.defeat_sound), "The defeat plays the registered WAV.")


func _save_reload() -> void:
	if not _check(EditorLevelFiles.save(TITLE, true).is_empty(), "The editor saves the canary as JSON v1."):
		return
	var filename: String = TITLE + LevelCodecV1.EXTENSION
	var saved: LevelCodecV1.Result = LevelCodecV1.read(GM._fix_path(G.directorio).path_join(filename))
	if _check(saved.succeeded(), "The saved JSON v1 file decodes."):
		var expected: Dictionary = EntityRegistry.serialize(Canary.ID, CELL, {"walk_speed": WALK_SPEED})
		_check(expected in saved.document["entities"], "The save contains the canonical canary record and edited speed.")
	GM.instance_find(A.obj_card_rocket, 0)._alarm_0()
	_check(_find_marker() == null, "Clearing the editor removes the canary.")
	_open_editor(filename)
	var marker: RegisteredEditorMarker = _find_marker()
	if _check(marker != null and marker.visible, "Reload restores the canary marker."):
		var props: Dictionary = EntityRegistry.by_editor_instance(marker).read_editor_props(marker)
		_check(Vector2(marker.x, marker.y) == CELL and is_equal_approx(float(props["walk_speed"]), WALK_SPEED),
			"Reload preserves the canary's grid cell and inspector value.")


func _find_marker() -> RegisteredEditorMarker:
	for marker: RegisteredEditorMarker in GM.with_list(EntityRegistry.editor_marker_object_id()):
		if marker.entity_id == Canary.ID:
			return marker
	return null


func _click_cell() -> void:
	var view: Vector2 = Vector2(0, 216)
	GM.camera_set_view_pos(0, view.x, view.y)
	GM.mouse_override = CELL + Vector2(8, 8) - view
	G.editor_activity = 1.0
	GM.tick()
	var size: Vector2 = Vector2(GM.camera_get_view_width(0), GM.camera_get_view_height(0))
	var output: Rect2 = GM.output_rect()
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.position = output.position + GM.mouse_override / size * output.size
		event.global_position = event.position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		get_viewport().push_input(event, true)
		GM.tick()


func _toggle_play(playing: bool) -> void:
	GM.instance_find(A.obj_creator_jugar_editar, 0).event_user(2)
	for frame: int in 180:
		GM.tick()
		var manager: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
		if playing:
			if manager.editor == 0.0 and GM.instance_exists(A.obj_mario):
				return
		elif manager.editor != 0.0:
			_tick(25)
			return
	_check(false, "The editor switches playtest mode.")


func _tick(count: int) -> void:
	for frame: int in count:
		GM.tick()


func _check(condition: bool, message: String) -> bool:
	if not condition:
		_failures += 1
		printerr("FAIL: ", message)
	return condition
