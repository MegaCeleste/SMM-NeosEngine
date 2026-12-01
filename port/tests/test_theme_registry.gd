extends "res://tests/test_player.gd"

const EXPECTED: Array[String] = [
	"ground", "underground", "underwater", "castle", "desert", "sky", "airship",
	"forest", "ghost", "snow", "fall", "beach", "mountain",
]
const DAY_LIQUIDS: Array[ThemeDef.Liquid] = [
	ThemeDef.Liquid.NONE, ThemeDef.Liquid.NONE, ThemeDef.Liquid.WATER, ThemeDef.Liquid.LAVA,
	ThemeDef.Liquid.NONE, ThemeDef.Liquid.NONE, ThemeDef.Liquid.NONE, ThemeDef.Liquid.WATER,
	ThemeDef.Liquid.NONE, ThemeDef.Liquid.NONE, ThemeDef.Liquid.NONE, ThemeDef.Liquid.WATER, ThemeDef.Liquid.NONE,
]
const SMW_TRACKS: Array[Vector2i] = [
	Vector2i(A.snd_music_ground, A.snd_music_ground_night),
	Vector2i(A.snd_music_underground, A.snd_music_underground_night),
	Vector2i(A.snd_music_underwater, A.snd_music_underwater_night),
	Vector2i(A.snd_music_castle, A.snd_music_castle_night),
	Vector2i(A.snd_music_desert, A.snd_music_desert_night),
	Vector2i(A.snd_music_sky, A.snd_music_sky_night),
	Vector2i(A.snd_music_airship, A.snd_music_airship_night),
	Vector2i(A.snd_music_forest, A.snd_music_forest_night),
	Vector2i(A.snd_music_ghost, A.snd_music_ghost_night),
	Vector2i(A.snd_music_snow, A.snd_music_snow_night),
	Vector2i(A.snd_music_ground, A.snd_music_ground_night),
	Vector2i(A.snd_music_beach, A.snd_music_beach_night),
	Vector2i(A.snd_music_mountain, A.snd_music_volcano),
]


func _ready() -> void:
	GM.auto_tick = false
	_test_defaults()
	_test_custom_theme()
	print("Theme registry: %d checks, %d failed" % [_checks, _fails])
	await GM._quit_for_test(1 if _fails else 0)


func _test_defaults() -> void:
	G.apariencia = Scr.SMW
	for index: int in range(EXPECTED.size()):
		var id: String = EXPECTED[index]
		var theme: ThemeDef = ThemeRegistry.by_id(id)
		ok(theme != null and theme.id == StringName(id), "Canonical theme %s resolves" % id)
		if theme == null:
			continue
		ok(theme.music.is_valid() and theme.editor_music.is_valid(), "%s has music selectors" % id)
		ok(theme.background.is_valid(), "%s has a background" % id)
		G.modo_noche = 0.0
		ok(theme.music.call(null) == SMW_TRACKS[index].x, "%s preserves SMW daytime music" % id)
		G.modo_noche = 1.0
		ok(theme.music.call(null) == SMW_TRACKS[index].y, "%s preserves SMW nighttime music" % id)
		ok(theme.day_ambience == -1 and theme.night_ambience == -1, "%s preserves its ambient mix" % id)
		ok(theme.full_swim_at(false) == (id == "underwater"), "%s preserves daytime swim mode" % id)
		ok(theme.full_swim_at(true) == (id in ["underwater", "castle"]), "%s preserves night swim mode" % id)
		ok(theme.legacy_tileset == theme.id, "%s keeps its own terrain sprite set" % id)
		ok(theme.liquid_at(false) == DAY_LIQUIDS[index], "%s has the original daytime liquid" % id)
		var night: ThemeDef.Liquid = DAY_LIQUIDS[index]
		if id == "forest":
			night = ThemeDef.Liquid.POISON
		elif id == "mountain":
			night = ThemeDef.Liquid.LAVA
		ok(theme.liquid_at(true) == night, "%s has the original nighttime liquid" % id)
		ok(theme.night_low_gravity == (id == "sky"), "%s retains its player jump rules" % id)
		ok(theme.day_float_physics == (id == "underwater"), "%s retains daytime float physics" % id)
		ok(theme.night_float_physics == (id in ["underwater", "sky", "airship"]), "%s retains night float physics" % id)
		ok(theme.night_slippery == (id == "snow"), "%s retains traction" % id)
		ok(theme.day_darkness == 0.0, "%s has no daytime lighting overlay" % id)
		ok((theme.night_darkness > 0.0) == (id in ["ghost", "underwater"]), "%s retains lighting" % id)
	ok(ThemeRegistry.canonical_id("ghost_house") == "ghost", "Ghost House alias resolves")
	ok(ThemeRegistry.canonical_id("autumn") == "fall", "Autumn alias resolves")


func _test_custom_theme() -> void:
	var theme: ThemeDef = ThemeDef.new(&"test_cavern")
	theme.aliases = [&"old_cavern"]
	theme.music = _test_track
	theme.night_music = _test_night_track
	theme.editor_music = _test_track
	theme.background = _test_background
	theme.night_low_gravity = true
	theme.night_slippery = true
	theme.night_full_swim = true
	theme.night_liquid = ThemeDef.Liquid.WATER
	theme.night_darkness = 0.5
	ok(ThemeRegistry.register(theme), "Registers a new theme")
	ok(not ThemeRegistry.register(ThemeDef.new(&"old_cavern")), "Canonical IDs cannot shadow aliases")
	ok(ThemeRegistry.by_id("unknown") == null, "Unknown IDs do not resolve")
	var player: PlayerBase = _start(int(Scr.NSMBU)) as PlayerBase
	if player == null:
		ok(false, "Test level starts with a player")
		return
	var level: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
	ok(G.bg_level == "test_cavern", "The level loader uses the registered canonical ID")
	ok(level.levelmusic_original == A.snd_NSMBU_music_castle_night, "Level audio uses the night selector")
	ok(player.isswim == 1.0, "The player enters swimming in the custom biome")
	ok(player.snow == 1.0 and ThemeRegistry.low_gravity(), "The custom night physics are active")
	ok(GM.instance_exists(A.obj_lighting), "The level manager activates the custom night lighting")
	ok(Scr.__background_get(level, Scr.e__BG.Index, 0.0) == A.bg_ground, "The loader runs the background callback")


func _make_level(style: int) -> String:
	var filename: String = super._make_level(style)
	if filename.is_empty():
		return ""
	var path: String = GM._fix_path(G.directorio + filename)
	var loaded: LevelCodecV1.Result = LevelCodecV1.read(path)
	if not loaded.succeeded():
		ok(false, loaded.error)
		return ""
	var settings: Dictionary = loaded.document["settings"]
	settings["theme"] = "unknown"
	ok(not LevelCodecV1.validate(loaded.document).succeeded(), "V1 rejects unknown themes")
	settings["theme"] = "old_cavern"
	settings["night_mode"] = true
	var legacy: Dictionary = LegacyLevelData.to_settings(loaded.document)
	ok(legacy["entorno"] == "test_cavern", "The legacy bridge resolves custom aliases")
	ok(LevelCodecV1.write(path, loaded.document).is_empty(), "V1 saves a registered theme alias")
	return filename


func _test_background(owner: GMObject, _imported: bool) -> void:
	Scr.__background_set(owner, Scr.e__BG.Index, 0.0, A.bg_ground)


func _test_track(_owner: GMObject) -> int:
	return A.snd_music_ground


func _test_night_track(_owner: GMObject) -> int:
	return A.snd_NSMBU_music_castle_night
