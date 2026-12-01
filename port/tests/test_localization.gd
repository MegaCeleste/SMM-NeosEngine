extends Node

# Hashes of the pre-migration strings in ID order, including the port's shadow label.
const LEGACY_HASHES: Array[String] = [
	"2878f1c4670e9bf10b552bbadfc9a19dc71947361551ea5c23983f343d938db3",
	"73ea219fb5f74fa7638f150bd9c4315870dd9ea1cef812b67318dddd3d7447ee",
	"892ed6afdab2fdc1a8387e38bde3bd37decf7164da1c4ad28c9f8ddc2d705473",
	"cebef5469c4106c5aad6894d7bc7f5f35d7e25d74867d65343fb2e57bf693851",
	"b7bf2b35e6adbfc83f758a5ba98b5e93f130f215cca75a8c326c8e79421af72d",
]
const SHADOW_LABELS: Array[String] = ["Sombras", "Shadows", "Sombras", "Ombre", "阴影"]

var _failures: int = 0


func _ready() -> void:
	GM.auto_tick = false
	var english: Dictionary = _read_catalog("en")
	var keys: Array = english["text"].keys()
	keys.sort()
	_check(not keys.is_empty(), "English has semantic keys")
	for language: int in Locale.LANGUAGES.size():
		_check_catalog(language, keys)
	G.idioma = -1.0
	_check(Locale.tr_key(&"settings.title") == "Settings", "Unrecognized language falls back to English")
	_check(Locale.by_legacy_id(0) == "DISCLAIMER", "Legacy IDs fall back to English")
	_check(Locale.tr_key(&"missing.key") == "missing.key", "Absent English text falls back to the key")
	var fallback: String = Locale._resolve_key(&"settings.title", {}, {"settings.title": "Settings"})
	_check(fallback == "Settings", "A missing translation falls back to the English key")
	print("Localization tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _check_catalog(language: int, english_keys: Array) -> void:
	var code: String = Locale.LANGUAGES[language]
	var catalog: Dictionary = _read_catalog(code)
	var legacy: Array = catalog["legacy"]
	var strings: Dictionary = catalog["text"]
	var keys: Array = strings.keys()
	keys.sort()
	_check(keys == english_keys, "%s has the same keys as English" % code)
	_check(legacy.size() == Locale.LEGACY_COUNT, "%s defines 0 through 202" % code)
	G.idioma = float(language)
	for key: String in keys:
		var value: Variant = strings[key]
		_check(value is String and not value.is_empty(), "%s has a non-empty %s" % [code, key])
		_check(Locale.tr_key(StringName(key)) == value, "%s resolves %s by name" % [code, key])
	var values: PackedStringArray = PackedStringArray()
	for id: int in Locale.LEGACY_COUNT:
		var value: Variant = Locale.by_legacy_id(id)
		_check(value is String and value == Scr.scr_language(null, float(id)), "%s bridges ID %d" % [code, id])
		values.append(str(value))
	_check(String.chr(31).join(values).sha256_text() == LEGACY_HASHES[language], "%s preserves all legacy text" % code)
	_check(Locale.tr_key(&"settings.shadows") == SHADOW_LABELS[language], "%s preserves the shadow label" % code)
	_check(
		Locale.by_legacy_id(203) == null and Scr.scr_language(null, 203.0) == null,
		"%s leaves ID 203 undefined" % code,
	)
	_check(Scr.scr_language(null, 202.5) == null, "%s leaves fractional IDs undefined" % code)


func _read_catalog(code: String) -> Dictionary:
	var path: String = "res://localization/%s.json" % code
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", label)
