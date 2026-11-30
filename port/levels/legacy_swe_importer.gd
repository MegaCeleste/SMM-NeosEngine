class_name LegacySweImporter
extends RefCounted
## Reads authenticated legacy levels and returns a normalized v1 document.

const EXTENSION: String = ".swe"
const MAC_LENGTH: int = 40
const SWE_SECTIONS: Dictionary = {
	"S1": "AJUSTES",
	"S2": "SUELO",
	"S3": "DECORACION",
	"S4": "NIVEL",
	"S5": "TUBERIAS",
	"S6": "CANNON",
	"S7": "PLATAFORMAS",
	"S8": "PUERTAS",
}
const SWE_KEYS_COMMON: Dictionary = {"xx": "x_pos", "yy": "y_pos", "ID": "object", "i": "index", "spr": "sprite"}
const SWE_KEYS: Dictionary = {
	"AJUSTES":
	{
		"label_1": "etiqueta1",
		"label_2": "etiqueta2",
		"gamestyle": "apariencia",
		"gametheme": "entorno",
		"timer": "cronometro",
		"autoscroll": "autoavance",
		"nightmode": "modo_noche",
		"start_y": "ground2",
		"goal_x": "ground3_x",
		"goal_y": "ground3_y",
		"wl": "water_level",
		"wl_limit": "water_level_limit",
		"wl_speed": "water_level_speed",
		"conditions": "condiciones",
		"t_conditions": "condiciones_type",
		"o_conditions": "condiciones_object",
		"c_conditions": "condiciones_count",
		"mtrs": "meteorites",
		"desc": "description",
	},
	"NIVEL":
	{
		"progress": "progresivo",
		"rot": "rotacion",
		"dir": "direct_t",
		"parachute": "paracaidas",
		"w_mode": "modo_water",
		"scl": "s_scaley",
		"wth": "width",
		"hht": "height",
		"clr": "color",
	},
	"SUELO": {"rot": "rotacion", "dir": "direct_t", "sclx": "s_scalex", "scl": "s_scaley"},
	"TUBERIAS":
	{
		"sz": "size",
		"rot": "rotacion",
		"dir": "direct_t",
		"sclx": "scalex",
		"clr": "color",
		"msk": "mask",
		"xscl": "xscale",
		"yscl": "yscale",
		"wrp": "warp",
		"t_sz": "t_size",
		"t_rot": "t_rotacion",
		"t_dir": "t_direct_t",
		"t_s_sclx": "t_s_scalex",
		"t_clr": "t_color",
		"t_xscl": "t_xscale",
		"t_yscl": "t_yscale",
	},
	"PLATAFORMAS": {"clr": "color", "dph": "depth", "wth": "width", "hht": "height", "dir": "direct_t"},
	"PUERTAS": {"dr_x": "door_x", "dr_y": "door_y"},
}

static func read(path: String, key: String) -> LevelCodecV1.Result:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return LevelCodecV1.Result.new({}, "Could not open legacy level.")
	return decode(file.get_buffer(file.get_length()), key)


static func decode(raw: PackedByteArray, key: String) -> LevelCodecV1.Result:
	while not raw.is_empty() and raw[-1] == 0:
		raw.resize(raw.size() - 1)
	var source: String = raw.get_string_from_ascii()
	if source.length() <= MAC_LENGTH:
		return LevelCodecV1.Result.new({}, "Invalid legacy level envelope.")
	var payload: String = source.left(-MAC_LENGTH)
	var expected: String = source.right(MAC_LENGTH)
	var mac: PackedByteArray = Crypto.new().hmac_digest(
		HashingContext.HASH_SHA1, key.to_utf8_buffer(), payload.to_utf8_buffer()
	)
	if mac.hex_encode() != expected:
		return LevelCodecV1.Result.new({}, "Legacy level authentication failed.")
	var data: Variant = JSON.parse_string(Marshalls.base64_to_utf8(payload))
	if not data is Dictionary:
		return LevelCodecV1.Result.new({}, "Invalid legacy level JSON.")
	var short_keys: bool = data.has("S0")
	var document: Dictionary = LegacyLevelData.from_sections(_swe_to_source_keys(data))
	if short_keys and not document.is_empty():
		document["settings"]["retile_ground"] = true
	return LevelCodecV1.validate(document)


static func _swe_to_source_keys(data: Dictionary) -> Dictionary:
	if not data.has("S0"):
		return data
	var out: Dictionary = {}
	for top: String in data:
		var w: Variant = data[top]
		if top not in ["S0", "SB1"] or not w is Dictionary:
			out[top] = w
			continue
		var main: Dictionary = {}
		for sec: String in w:
			var sec_name: String = SWE_SECTIONS.get(sec, sec)
			var keys: Dictionary = SWE_KEYS.get(sec_name, {})
			var list: Array = []
			if not w[sec] is Array:
				main[sec_name] = w[sec]
				continue
			for e: Variant in w[sec]:
				if not (e is Dictionary):
					list.append(e)
					continue
				var m: Dictionary = {}
				for k: String in e:
					var nk: String = keys.get(k, SWE_KEYS_COMMON.get(k, k))
					m[nk] = e[k]
				list.append(m)
			main[sec_name] = list
		out["MAIN" if top == "S0" else "SUB1"] = main
	return out
