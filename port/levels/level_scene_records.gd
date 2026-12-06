class_name LevelSceneRecords
extends RefCounted
## Converts between level rows and live editor instances.

const ResourceObject = preload("res://objects/ui/obj_parent_resource.gd")
const CONVEYORS: Array[int] = [A.obj_cinta_res, A.obj_cinta_on_res]
const DOORS: Array[int] = [A.obj_door_res, A.obj_door_switch_res, A.obj_door_lock_res]
const DOOR_EXITS: Array[int] = [A.obj_door_exit_res, A.obj_door_switch_exit_res, A.obj_door_lock_exit_res]
const CANNONS: Array[int] = [A.obj_cannon_res, A.obj_cannon_red_res]
const PLATFORMS: Array[int] = [
	A.obj_semisolid_platform1, A.obj_mushroom_platform_res, A.obj_vine_res, A.obj_platform_res,
	A.obj_platform_blue_res, A.obj_puente_res, A.obj_pokey_res, A.obj_bullebill_base_red_res,
	A.obj_bullebill_base_res, A.obj_firebar_res,
]
const PLACE_ORDER: Array[String] = ["SUELO", "NIVEL", "TUBERIAS", "DECORACION", "CANNON", "PLATAFORMAS", "PUERTAS"]


static func capture(settings: Dictionary) -> Dictionary:
	var sections: Dictionary = {"AJUSTES": [settings]}
	for section: String in PLACE_ORDER:
		sections[section] = []
	for inst: ResourceObject in GM.with_list(A.obj_parent_resource):
		if inst is RegisteredEditorMarker:
			var definition: EntityDef = EntityRegistry.by_editor_instance(inst)
			if definition != null:
				sections["NIVEL"].append({LegacyLevelData.ENTITY_RECORD: EntityRegistry.serialize(
					definition.id, Vector2(inst.x, inst.y), definition.read_editor_props(inst)
				)})
			continue
		var kind: String = _section(inst)
		if not kind.is_empty():
			sections[kind].append(_capture_row(inst, kind))
	for inst: GMObject in GM.with_list(A.obj_decoracion_parent):
		sections["DECORACION"].append(_capture_row(inst, "DECORACION"))
	return sections


static func _section(inst: ResourceObject) -> String:
	var object_id: int = inst.object_index
	if object_id == A.obj_ground or GM.object_is_ancestor(object_id, A.obj_ground):
		return "SUELO"
	if object_id == A.obj_tuberia_res:
		return "TUBERIAS" if inst.warp != 2.0 else ""
	if object_id in CANNONS:
		return "CANNON"
	if object_id in PLATFORMS:
		return "PLATAFORMAS"
	if object_id in DOORS:
		return "PUERTAS"
	return "" if object_id in DOOR_EXITS else "NIVEL"


static func _capture_row(inst: GMObject, section: String) -> Dictionary:
	var row: Dictionary = inst.get_meta(LegacyLevelData.RECORD_KEYS, {}).duplicate(true)
	var object_name: String = GM.object_get_name(inst.object_index)
	row.merge({"object": object_name, "x_pos": inst.x, "y_pos": inst.y}, true)
	var definition: EntityDef = EntityRegistry.by_editor_instance(inst)
	if definition != null and section != "PUERTAS":
		var props: Dictionary = row.get(LegacyLevelData.ENTITY_PROPS, {}).duplicate(true)
		props.merge(definition.read_editor_props(inst), true)
		if definition is LegacyEntityDef:
			var source: Dictionary = {}
			_capture_resource(source, inst as ResourceObject, section)
			for property: EntityPropDef in definition.property_definitions():
				source.erase(String(property.name))
				source.erase(String(property.legacy_key))
			props.merge(source, true)
		row[LegacyLevelData.ENTITY_ID] = String(definition.id)
		row[LegacyLevelData.ENTITY_PROPS] = definition.normalize_props(props)
		return row
	match section:
		"SUELO":
			row["index"] = inst.image_index
			if inst.object_index != A.obj_ground:
				var slope: ResourceObject = inst as ResourceObject
				row.merge({
					"s_scalex": slope.s_scalex, "s_scaley": slope.s_scaley, "rotacion": slope.rotacion,
					"direct_t": slope.direct_t, "sprite": GM.sprite_get_name(slope.sprite_index),
				}, true)
		"DECORACION":
			row.merge({"sprite": GM.sprite_get_name(inst.sprite_index), "index": inst.image_index}, true)
		_:
			_capture_resource(row, inst as ResourceObject, section)
	return row


static func _capture_resource(row: Dictionary, inst: ResourceObject, section: String) -> void:
	match section:
		"NIVEL":
			row.merge({
				"sprout": inst.sprout, "progresivo": inst.progresivo, "wings": inst.wings, "rotacion": inst.rotacion,
				"direct_t": inst.direct_t, "paracaidas": inst.paracaidas, "key": inst.key, "inup": inst.inup,
				"modo_water": inst.modo_water, "s_scaley": inst.s_scaley,
			}, true)
			if inst.object_index in CONVEYORS:
				row.merge({"width": inst.size_x, "height": inst.size_y, "color": inst.color}, true)
		"TUBERIAS":
			row.merge({
				"size": inst.size, "rotacion": inst.rotacion, "direct_t": inst.direct_t, "scalex": inst.s_scalex,
				"color": inst.color, "mask": inst.plant, "xscale": inst.image_xscale, "yscale": inst.image_yscale,
				"warp": inst.warp, "t_x_pos": inst.t_x_pos, "t_y_pos": inst.t_y_pos, "t_size": inst.t_size,
				"t_rotacion": inst.t_rotacion, "t_direct_t": inst.t_direct_t, "t_s_scalex": inst.t_s_scalex,
				"t_color": inst.t_color, "t_xscale": inst.t_xscale, "t_yscale": inst.t_yscale,
			}, true)
		"CANNON":
			row.merge({"direct": inst.direct, "down": inst.d, "up": inst.u, "left": inst.l, "right": inst.r}, true)
		"PLATAFORMAS":
			row.merge({
				"sprite": GM.sprite_get_name(inst.sprite_index), "color": inst.color, "depth": inst.depth,
				"width": inst.size_x, "height": inst.size_y, "direct_t": inst.direct_t, "wings": inst.wings,
			}, true)
		"PUERTAS":
			row.merge({"door_x": inst.door_x, "door_y": inst.door_y}, true)


static func place(sections: Dictionary, play_mode: bool) -> Dictionary:
	var unplaced: Dictionary = {}
	var door_counts: Dictionary = {}
	for section: String in PLACE_ORDER:
		for row: Dictionary in sections[section]:
			if not _place_row(section, row, play_mode, door_counts):
				if not unplaced.has(section):
					unplaced[section] = []
				unplaced[section].append(row)
	return unplaced


static func retile_ground() -> void:
	# The community format has ground frames beyond the source tileset's range.
	for tile: GMObject in GM.with_list(A.obj_ground):
		if tile.object_index == A.obj_ground:
			tile.event_user(5)


static func _place_row(section: String, row: Dictionary, play_mode: bool, door_counts: Dictionary) -> bool:
	if section == "NIVEL" and not row.has("object") and row.get(LegacyLevelData.ENTITY_RECORD) is Dictionary:
		var record: Dictionary = row[LegacyLevelData.ENTITY_RECORD]
		var marker: RegisteredEditorMarker = EntityRegistry.place_editor_marker(
			StringName(record["id"]), Vector2(record["x"], record["y"]), record.get("props", {})
		)
		if marker == null:
			return false
		# Loading can restore overlapping records without triggering placement replacement.
		marker.pos_cal = 0.0
		return true
	var object_name: String = row["object"] if section != "TUBERIAS" else "obj_tuberia_res"
	var object_id: int = GM.asset_get_index(object_name)
	if not _can_place(object_id, object_name, section):
		return false
	if section == "PUERTAS" and play_mode:
		var count: int = door_counts.get(object_id, 0)
		if count >= 4:
			return false
		door_counts[object_id] = count + 1
	# Legacy create events run before placement coordinates and record properties are assigned.
	var inst: GMObject = GM.instance_create(0.0, 0.0, object_id)
	inst.set_meta(LegacyLevelData.RECORD_KEYS, row)
	inst.x = row["x_pos"]
	inst.y = row["y_pos"]
	if section == "DECORACION":
		_apply_sprite(inst, row)
		return true
	var resource: ResourceObject = inst as ResourceObject
	resource.x_draw = inst.x
	resource.y_draw = inst.y
	_apply_resource(resource, section, row)
	if row.has(LegacyLevelData.ENTITY_ID):
		EntityRegistry.apply_editor(inst, StringName(row[LegacyLevelData.ENTITY_ID]), row[LegacyLevelData.ENTITY_PROPS])
	return true


static func _can_place(object_id: int, object_name: String, section: String) -> bool:
	if object_name == String(EntityRegistry.EDITOR_MARKER):
		return false
	if not GM.object_exists(object_id) or GM.object_get_name(object_id) != object_name:
		return false
	match section:
		"SUELO":
			return object_id == A.obj_ground or GM.object_is_ancestor(object_id, A.obj_ground)
		"DECORACION":
			return GM.object_is_ancestor(object_id, A.obj_decoracion_parent)
		"PUERTAS":
			return object_id in DOORS
		"NIVEL":
			return (
				GM.object_is_ancestor(object_id, A.obj_parent_resource)
				and object_id not in DOOR_EXITS and object_id not in DOORS
				and object_id not in CANNONS and object_id not in PLATFORMS
				and object_id != A.obj_tuberia_res and object_id != A.obj_ground
			)
	return GM.object_is_ancestor(object_id, A.obj_parent_resource)


static func _apply_sprite(inst: GMObject, row: Dictionary) -> void:
	var sprite_name: Variant = row.get("sprite")
	if sprite_name is String:
		var sprite: int = GM.asset_get_index(sprite_name)
		if sprite >= 0:
			inst.sprite_index = sprite
	inst.image_index = _number(row, "index", inst.image_index)


static func _apply_resource(inst: ResourceObject, section: String, row: Dictionary) -> void:
	match section:
		"SUELO":
			_apply_sprite(inst, row)
			inst.s_scalex = _number(row, "s_scalex", inst.s_scalex)
			inst.s_scaley = _number(row, "s_scaley", inst.s_scaley)
			inst.rotacion = _number(row, "rotacion", inst.rotacion)
			inst.direct_t = _number(row, "direct_t", inst.direct_t)
		"NIVEL":
			_apply_standard(inst, row)
		"TUBERIAS":
			_apply_pipe(inst, row)
		"CANNON":
			inst.direct = _number(row, "direct", inst.direct)
			inst.d = _number(row, "down", inst.d)
			inst.u = _number(row, "up", inst.u)
			inst.l = _number(row, "left", inst.l)
			inst.r = _number(row, "right", inst.r)
		"PLATAFORMAS":
			_apply_sprite(inst, row)
			inst.depth = _number(row, "depth", inst.depth)
			inst.wings = _number(row, "wings", inst.wings)
			_apply_size_and_direction(inst, row)
		"PUERTAS":
			inst.door_x = _number(row, "door_x", inst.x)
			inst.door_y = _number(row, "door_y", inst.y)


static func _apply_standard(inst: ResourceObject, row: Dictionary) -> void:
	inst.sprout = _number(row, "sprout", inst.sprout)
	inst.progresivo = _number(row, "progresivo", inst.progresivo)
	inst.wings = _number(row, "wings", inst.wings)
	inst.rotacion = _number(row, "rotacion", inst.rotacion)
	inst.direct_t = _number(row, "direct_t", inst.direct_t)
	inst.paracaidas = _number(row, "paracaidas", inst.paracaidas)
	inst.key = _number(row, "key", inst.key)
	inst.inup = _number(row, "inup", inst.inup)
	inst.modo_water = _number(row, "modo_water", inst.modo_water)
	inst.s_scaley = _number(row, "s_scaley", inst.s_scaley)
	if inst.object_index in CONVEYORS:
		_apply_size_and_direction(inst, row)


static func _apply_size_and_direction(inst: ResourceObject, row: Dictionary) -> void:
	inst.size_x = _number(row, "width", inst.size_x)
	inst.size_y = _number(row, "height", inst.size_y)
	inst.color = _number(row, "color", inst.color)
	inst.direct_t = _number(row, "direct_t", inst.direct_t)


static func _apply_pipe(inst: ResourceObject, row: Dictionary) -> void:
	inst.size = _number(row, "size", inst.size)
	inst.rotacion = _number(row, "rotacion", inst.rotacion)
	inst.R = inst.rotacion
	inst.direct_t = _number(row, "direct_t", inst.direct_t)
	inst.s_scalex = _number(row, "scalex", inst.s_scalex)
	inst.color = _number(row, "color", inst.color)
	inst.plant = _number(row, "mask", inst.plant)
	inst.image_xscale = _number(row, "xscale", inst.image_xscale)
	inst.image_yscale = _number(row, "yscale", inst.image_yscale)
	if not row.has("warp"):
		return
	inst.warp = _number(row, "warp", inst.warp)
	inst.t_x_pos = _number(row, "t_x_pos", inst.t_x_pos)
	inst.t_y_pos = _number(row, "t_y_pos", inst.t_y_pos)
	inst.t_size = _number(row, "t_size", inst.t_size)
	inst.t_rotacion = _number(row, "t_rotacion", inst.t_rotacion)
	inst.t_direct_t = _number(row, "t_direct_t", inst.t_direct_t)
	inst.t_s_scalex = _number(row, "t_s_scalex", inst.t_s_scalex)
	inst.t_color = _number(row, "t_color", inst.t_color)
	inst.t_xscale = _number(row, "t_xscale", inst.t_xscale)
	inst.t_yscale = _number(row, "t_yscale", inst.t_yscale)


static func _number(row: Dictionary, field: String, fallback: Variant) -> Variant:
	var value: Variant = row.get(field)
	return value if LevelCodecV1.is_number(value) else fallback
