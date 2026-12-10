extends Node
## Recursively load gameplay scripts so the test runner can detect compilation errors.
## Pass file basenames after -- to check a subset, for example -- obj_koopa obj_mario.

const MINIMUM_SCRIPT_COUNT: int = 1028
const EXTENSION_SCRIPTS: PackedStringArray = [
	"res://registry/themes/theme_def.gd", "res://registry/themes/theme_registry.gd",
	"res://registry/powerups/powerup_def.gd", "res://registry/powerups/powerup_registry.gd",
]


func _ready() -> void:
	var only: PackedStringArray = OS.get_cmdline_user_args()
	# Keep loaded scripts cached so shared bases are compiled once per suite.
	var scripts: Array[GDScript] = []
	var paths: PackedStringArray = PackedStringArray()
	for dir: String in [
		"res://objects", "res://scripts", "res://levels", "res://registry",
		"res://ui", "res://globals", "res://localization", "res://gameplay/legacy_objects",
	]:
		_collect_scripts(dir, paths)
	if DirAccess.dir_exists_absolute("res://content"):
		_collect_scripts("res://content", paths)
	if DirAccess.dir_exists_absolute("res://net"):
		_collect_scripts("res://net", paths)
	if DirAccess.dir_exists_absolute("res://tests/multiplayer"):
		_collect_scripts("res://tests/multiplayer", paths)
	if only.is_empty():
		for path: String in EXTENSION_SCRIPTS:
			if not paths.has(path):
				push_error("LOAD-FAILED " + path)
	var count: int = 0
	for path: String in paths:
		if not only.is_empty() and not only.has(path.get_file().get_basename()):
			continue
		print("LOAD ", path)
		var script: GDScript = load(path) as GDScript
		if script == null:
			push_error("LOAD-FAILED " + path)
		else:
			scripts.append(script)
		count += 1
	print("check_load: ", count, " files")
	var enough_scripts: bool = count >= MINIMUM_SCRIPT_COUNT if only.is_empty() else count == only.size()
	get_tree().quit(0 if enough_scripts and scripts.size() == count else 1)


func _collect_scripts(dir: String, paths: PackedStringArray) -> void:
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			paths.append(dir.path_join(file))
	for child: String in DirAccess.get_directories_at(dir):
		_collect_scripts(dir.path_join(child), paths)
