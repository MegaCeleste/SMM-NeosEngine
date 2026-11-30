class_name LegacyFiles
extends RefCounted

const BUFFER_FIXED: int = 0
const BUFFER_U8: int = 1
const BUFFER_STRING: int = 11
const BUFFER_TEXT: int = 13
const BUFFER_SEEK_START: int = 0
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
	},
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

var working_directory: String = "user://"
var swe_last_was_351: bool = false
var _buffers: Dictionary = {}
var _buffer_next: int = 1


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


# Legacy saves use fixed byte buffers with alignment 1 and u8, text, or string values.


func buffer_create(size_bytes: float, _kind: float, _alignment: float) -> int:
	var bytes: PackedByteArray = []
	bytes.resize(int(size_bytes))
	bytes.fill(0)
	var handle: int = _buffer_next
	_buffer_next += 1
	_buffers[handle] = {"bytes": bytes, "pos": 0}
	return handle


func buffer_delete(handle: float) -> void:
	_buffers.erase(int(handle))


func buffer_seek(handle: float, _base: float, offset: float) -> void:
	_buffers[int(handle)]["pos"] = int(offset)


func buffer_peek(handle: float, offset: float, _kind: float) -> float:
	return float(_buffers[int(handle)]["bytes"][int(offset)])


func buffer_poke(handle: float, offset: float, _kind: float, value: float) -> void:
	var bytes: PackedByteArray = _buffers[int(handle)]["bytes"]
	bytes[int(offset)] = int(value) & 255
	_buffers[int(handle)]["bytes"] = bytes


func buffer_write(handle: float, kind: float, value: Variant) -> void:
	var b: Dictionary = _buffers[int(handle)]
	var bytes: PackedByteArray = b["bytes"]
	var pos: int = b["pos"]
	if int(kind) == BUFFER_U8:
		bytes[pos] = int(value) & 255
		pos += 1
	else:
		var text_bytes: PackedByteArray = str(value).to_utf8_buffer()
		if int(kind) == BUFFER_STRING:
			text_bytes.append(0)
		for byte: int in text_bytes:
			bytes[pos] = byte
			pos += 1
	b["bytes"] = bytes
	b["pos"] = pos


func buffer_save(handle: float, filename: String) -> void:
	var file: FileAccess = FileAccess.open(_fix_path(filename), FileAccess.WRITE)
	if file != null:
		file.store_buffer(_buffers[int(handle)]["bytes"])
	else:
		push_error("GM.buffer_save: %s (%s)" % [filename, FileAccess.get_open_error()])


func buffer_sha1(handle: float, offset: float, size_bytes: float) -> String:
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA1)
	var bytes: PackedByteArray = _buffers[int(handle)]["bytes"]
	ctx.update(bytes.slice(int(offset), int(offset + size_bytes)))
	return ctx.finish().hex_encode()


func sha1_string_utf8(value: String) -> String:
	return value.sha1_text()


func base64_encode(value: String) -> String:
	return Marshalls.utf8_to_base64(value)


func json_encode(value: Variant) -> String:
	return JSON.stringify(value, "", false, true)


func file_delete(filename: String) -> bool:
	return DirAccess.remove_absolute(_fix_path(filename)) == OK


func swe_load_json(p: String, key: String) -> Variant:
	swe_last_was_351 = false
	var path: String = _fix_path(p)
	if not FileAccess.file_exists(path):
		return 0.0
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(path)
	while not raw.is_empty() and raw[raw.size() - 1] == 0:
		raw.resize(raw.size() - 1)
	var s: String = raw.get_string_from_utf8()
	if s.length() <= 40:
		return 0.0
	var b64: String = s.substr(0, s.length() - 40)
	var expected: String = s.substr(s.length() - 40)
	var mac: String = (
		Crypto.new().hmac_digest(HashingContext.HASH_SHA1, key.to_utf8_buffer(), b64.to_utf8_buffer()).hex_encode()
	)
	if mac != expected:
		return 0.0
	var data: Variant = JSON.parse_string(Marshalls.base64_to_utf8(b64))
	if not (data is Dictionary):
		return 0.0
	return _swe_to_source_keys(data)


func _swe_to_source_keys(data: Dictionary) -> Dictionary:
	if not data.has("S0"):
		return data
	swe_last_was_351 = true
	var out: Dictionary = {}
	for top: String in data:
		var w: Variant = data[top]
		if top != "S0" or not (w is Dictionary):
			out["SUB1" if top == "SB1" else top] = w
			continue
		var main: Dictionary = {}
		for sec: String in w:
			var sec_name: String = SWE_SECTIONS.get(sec, sec)
			var keys: Dictionary = SWE_KEYS.get(sec_name, {})
			var list: Array = []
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
		out["MAIN"] = main
	return out


func open_buffer_count() -> int:
	return _buffers.size()
