extends Node
## Supplies the legacy room and gameplay presentation policies at startup.

const EditorRoom = preload("res://rooms/rm_editor.gd")

const RIGID_DRAW_SCRIPTS: Array[String] = [
	"obj_physicsparent",
	"obj_1up",
	"obj_banzaibill",
	"obj_beachkoopa",
	"obj_big_pplant",
	"obj_billbanzai_red",
	"obj_blooper",
	"obj_bobomb",
	"obj_bonybeetle",
	"obj_boo",
	"obj_bulletbill",
	"obj_bulletbull_red",
	"obj_buzzy_ceiling",
	"obj_buzzybeetle",
	"obj_buzzybeetle_b",
	"obj_charginchuck",
	"obj_cheepcheep",
	"obj_coin",
	"obj_cooligan",
	"obj_crumblebones",
	"obj_drybones",
	"obj_egg",
	"obj_egg_blue",
	"obj_egg_red",
	"obj_fishbone",
	"obj_floruga",
	"obj_floruga_body",
	"obj_foo",
	"obj_galoomba",
	"obj_galoomba_b",
	"obj_grinder",
	"obj_grrrol",
	"obj_grrrol_b",
	"obj_grrrol_new",
	"obj_hammerbro",
	"obj_jumppiranha",
	"obj_koopa_b",
	"obj_koopa_red",
	"obj_koopa_red_b",
	"obj_lakitu",
	"obj_magikoopa",
	"obj_mechakoopa",
	"obj_monty_chase",
	"obj_ninji",
	"obj_NSMBU_ninji",
	"obj_piranhaplant",
	"obj_plant_fire",
	"obj_podoboo",
	"obj_pokey",
	"obj_powerupparent",
	"obj_rocangrejo",
	"obj_rocky",
	"obj_sledgebro",
	"obj_spike",
	"obj_spiny",
	"obj_superarcon",
	"obj_thwomp",
	"obj_waddlewing",
]


func _ready() -> void:
	PilotEntities.register_all()
	GM.runtime.configure_objects(_load_object_script, _configure_presentation)
	GM.presentation.configure(_select_tracked_actor, _sprite_shadows_enabled, 3)
	EditorRoom.install()


static func _load_object_script(script_path: String) -> GDScript:
	if script_path.is_empty():
		return null
	var path: String = "res://" + script_path
	return load(path) as GDScript if ResourceLoader.exists(path) else null


static func _configure_presentation(cls: GMClass) -> void:
	var definition: EntityDef = EntityRegistry.by_runtime_class(cls)
	if definition != null:
		EntityRegistry.apply_presentation(cls, definition)
		return
	match cls.id:
		A.obj_levelmanager, A.obj_creator_jugar_editar, A.obj_cursor, A.obj_alert_condicion, A.obj_persistent:
			cls.presentation_mode = GMClass.PresentationMode.VIEW_ANCHORED
		A.obj_mario:
			cls.presentation_mode = GMClass.PresentationMode.INTERPOLATED_ACTOR
		_:
			if _is_rigid_draw(cls):
				cls.presentation_mode = GMClass.PresentationMode.RIGID_ACTOR


static func _select_tracked_actor() -> GMObject:
	var manager: GMObject = GM.instance_find(A.obj_levelmanager, 0)
	if manager != null and manager._allows_auto_presentation():
		return GM.instance_find(A.obj_mario, 0)
	return null


static func _sprite_shadows_enabled() -> bool:
	if G.shadows <= 0.5:
		return false
	if GM.room == A.rm_editor:
		var manager: GMObject = GM.instance_find(A.obj_levelmanager, 0)
		return manager != null and manager._allows_auto_presentation()
	return GM.room == A.rm_guardabot_play or GM.room == A.rm_template


static func _is_rigid_draw(cls: GMClass) -> bool:
	if (
		cls.is_a[A.obj_angrysun] != 0 or cls.is_a[A.obj_chain_chomp_free] != 0
		or cls.is_a[A.obj_enemyparent_held] != 0
	):
		return false
	if cls.name.contains("_held"):
		return false
	if cls.is_a[A.obj_enemyparent] == 0 and cls.is_a[A.obj_powerupparent] == 0 and cls.is_a[A.obj_coin] == 0:
		return false
	var script: Script = cls.gd
	var owner: String = ""
	while script != null:
		var base: Script = script.get_base_script()
		if _draw_method_count(script) > _draw_method_count(base):
			owner = script.resource_path.get_file().get_basename()
			break
		script = base
	return owner in RIGID_DRAW_SCRIPTS


static func _draw_method_count(script: Script) -> int:
	if script == null:
		return 0
	var count: int = 0
	for method: Dictionary in script.get_script_method_list():
		if method.name == "_gm_draw":
			count += 1
	return count


## The original controller rounds its position on every logic tick. Averaging
## completed camera samples reduces that quantization's alternating velocity;
## this is presentation-only and keeps the logical camera untouched.
