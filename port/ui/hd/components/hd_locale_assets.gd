class_name HdLocaleAssets
extends RefCounted
## Resolves language-specific vector art. Spanish, English, Portuguese, Italian and Chinese match `Locale`.

const SUFFIXES: Array[String] = ["_es", "", "_pt", "_it", "_zh"]


static func texture(folder: String, base: String) -> Texture2D:
	return texture_with_ext(folder, base, "svg")


static func texture_with_ext(folder: String, base: String, ext: String = "svg") -> Texture2D:
	var suffix: String = SUFFIXES[Locale.language_index()]
	return load("res://ui/assets/%s/%s%s.%s" % [folder, base, suffix, ext]) as Texture2D
