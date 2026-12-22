extends Node
## Run with APPDATA/LOCALAPPDATA redirected to a disposable test directory.

var checks: int = 0
var failures: int = 0

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: ", message)

func _ready() -> void:
	GM.auto_tick = false
	var path: String = "user://settings.cfg"
	if FileAccess.file_exists(path):
		printerr("Refusing to overwrite existing settings in test user directory")
		await GM._quit_for_test(1)
		return
	var p = GM.instance_create(0.0, 0.0, A.obj_persistent)
	p._game_start()
	check(p.fullscreen == 0.0 and p.filter == 1.0, "window defaults")
	check(G.shadows == 1.0, "gameplay shadows default to enabled")
	check(G.derecha == 68.0 and G.saltar == 38.0 and G.pause == 32.0, "key defaults")
	check(G.config.course_world_url == GameConfig.DEFAULT_COURSE_WORLD_URL, "course_world_url default")
	var url_changes: Array[int] = [0]
	var on_url_changed: Callable = func() -> void: url_changes[0] += 1
	G.config.course_world_url_changed.connect(on_url_changed)
	G.config.course_world_url = GameConfig.DEFAULT_COURSE_WORLD_URL + "/"
	check(url_changes[0] == 0, "equivalent course_world_url does not emit signal")
	G.config.course_world_url = "  http://course.example.com:9000/  "
	check(G.config.course_world_url == "http://course.example.com:9000", "course_world_url trimmed and stripped")
	check(url_changes[0] == 1, "course_world_url change emits signal")
	G.config.course_world_url = "   "
	check(G.config.course_world_url == GameConfig.DEFAULT_COURSE_WORLD_URL, "blank course_world_url falls back to default")
	check(url_changes[0] == 2, "blank fallback emits signal")
	G.config.course_world_url = "http://course.example.com:9000/"
	G.config.course_world_url_changed.disconnect(on_url_changed)
	p.fullscreen = 1.0
	p.filter = 0.0
	var n: float = 10.0
	for key: String in p.SETTINGS_NUMBERS:
		G.set(key, n)
		n += 1.0
	G.last_level = "关卡.swe"
	G.name_user = "玩家"
	G.my1 = "作者"
	p._user_7()
	check(FileAccess.file_exists(path), "settings saved")
	p.fullscreen = 0.0
	p.filter = 1.0
	for key: String in p.SETTINGS_NUMBERS:
		G.set(key, -1.0)
	G.last_level = ""
	G.name_user = ""
	G.name_users = ""
	G.my1 = 0.0
	G.config.course_world_url = GameConfig.DEFAULT_COURSE_WORLD_URL
	p._load_settings()
	check(p.fullscreen == 1.0 and p.filter == 0.0, "window settings restored")
	check(G.config.course_world_url == "http://course.example.com:9000", "course_world_url restored")
	n = 10.0
	for key: String in p.SETTINGS_NUMBERS:
		check(G.get(key) == n, "restored " + key)
		n += 1.0
	check(G.last_level == "关卡.swe", "level name restored")
	check(G.name_users == "玩家", "original name_user to name_users mapping")
	check(G.name_user == G.name_users, "Loading restores the profile name used by the next save")
	p._user_7()
	var persisted: ConfigFile = ConfigFile.new()
	check(persisted.load(path) == OK, "Resaved settings load")
	check(persisted.get_value("settings", "name_user") == "玩家", "Resaving retains the loaded profile name")
	persisted.erase_section_key("settings", "name_user")
	persisted.set_value("settings", "name_users", "Legacy profile")
	check(persisted.save(path) == OK, "Legacy spelling fixture saves")
	p._load_settings()
	check(G.name_user == "Legacy profile" and G.name_users == G.name_user, "The legacy spelling populates both fields")
	check(G.my1 == "作者", "author restored")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("settings tests: %d checks, %d failed" % [checks, failures])
	await GM._quit_for_test(1 if failures else 0)
