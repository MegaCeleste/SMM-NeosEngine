class_name LegacyFiles
extends RefCounted

var working_directory: String = "user://"


func _fix_path(p: String) -> String:
	var s: String = p.replace("\\", "/")
	if not (s.begins_with("user://") or s.begins_with("res://") or s.is_absolute_path()):
		s = working_directory + s
	return s


func file_exists(p: String) -> bool:
	return FileAccess.file_exists(_fix_path(p))


func directory_exists(p: String) -> bool:
	return DirAccess.dir_exists_absolute(_fix_path(p).trim_suffix("/"))


func directory_create(p: String) -> void:
	DirAccess.make_dir_recursive_absolute(_fix_path(p).trim_suffix("/"))


func file_delete(filename: String) -> bool:
	return DirAccess.remove_absolute(_fix_path(filename)) == OK
