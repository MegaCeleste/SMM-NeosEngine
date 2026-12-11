# gdlint:ignore=max-public-methods
class_name RuntimeLoop
extends RefCounted
## Dispatches the fixed 60 Hz event pipeline and owns room and instance lifetime.

# Keep the phase guards together so the room-transition order stays visible.
# gdlint:disable=max-file-lines

## Optional provider of logical activation windows, independent of rendering cameras.
var activation_region_provider: Callable

var other: GMObject = null
var tick_count: int = 0
var current_time: float = 0.0
var room: int = -1
var room_persistent: bool = false
var room_code: Dictionary = {}
var room_inst_code: Dictionary = {}
var room_setup: Dictionary = {}
var instances: Array[GMObject] = []
var paths: PathStore = PathStore.new()
var _pools: Array = []
var _n_active: PackedInt32Array = PackedInt32Array()
var _dead: Array[GMObject] = []
var _movers: Array[GMObject] = []
var _inactive_nogrid: Dictionary = {}
var _tmp_cnt: PackedInt32Array = PackedInt32Array()
var _tmp_touched: Array[int] = []
var _next_uid: int = 1
var _create_counter: int = 0
var _inst_root: Node = null
var _shell_script: GDScript = null
var _shell_warned: Dictionary = {}
var _pending_room: int = -1
var _game_started: bool = false
var _quit_requested: bool = false
var _lists_dirty: bool = true
var _act: Array[GMObject] = []
var _l_step_begin: Array[GMObject] = []
var _l_step: Array[GMObject] = []
var _l_step_end: Array[GMObject] = []
var _l_alarm: Array[GMObject] = []
var _l_coll: Array[GMObject] = []
var _l_mouse: Array[GMObject] = []
var _l_key: Array[GMObject] = []
var _l_other: Array[GMObject] = []
var _l_anim_end: Array[GMObject] = []

var _compatibility: GMCompatibility
var _collision: CollisionWorld
var _input: InputRouter
var _particles: ParticleSystem
var _layer_manager: LayerManager
var _renderer: WorldRenderer
var _presentation: PresentationController
var _request_quit: Callable
var _load_object_script: Callable
var _configure_class: Callable


func initialize(
	parent: Node,
	compatibility: GMCompatibility,
	collision: CollisionWorld,
	input: InputRouter,
	particles: ParticleSystem,
	layers: LayerManager,
	renderer: WorldRenderer,
	presentation: PresentationController,
	request_quit: Callable
) -> void:
	_compatibility = compatibility
	_collision = collision
	_input = input
	_particles = particles
	_layer_manager = layers
	_renderer = renderer
	_presentation = presentation
	_request_quit = request_quit
	_pools.resize(compatibility.classes.size())
	for i: int in compatibility.classes.size():
		_pools[i] = []
	_n_active.resize(compatibility.classes.size())
	_tmp_cnt.resize(compatibility.classes.size())
	_shell_script = load("res://gm/gm_shell.gd") as GDScript
	_inst_root = Node.new()
	_inst_root.name = "GMInstances"
	parent.add_child(_inst_root)


func configure_objects(loader: Callable, configure_class: Callable) -> void:
	_load_object_script = loader
	_configure_class = configure_class


func mouse_x() -> float:
	var camera: CameraState = _renderer.camera
	return camera.camera_get_view_x(0) + _input.view_pointer().x * camera.camera_get_view_width(0) / CameraState.VIEW_W


func mouse_y() -> float:
	var camera: CameraState = _renderer.camera
	return camera.camera_get_view_y(0) + _input.view_pointer().y * camera.camera_get_view_height(0) / CameraState.VIEW_H


func register_mover(instance: GMObject) -> void:
	_movers.append(instance)


func depth_changed(instance: GMObject, old: float) -> void:
	if not instance._destroyed:
		_presentation.depth_changed(instance, old)


func draw_frame() -> void:
	update_view_follow()
	_presentation.draw_frame(tick_count, _set_event_other)


func _set_event_other(instance: GMObject) -> void:
	other = instance


func dispose() -> void:
	paths.dispose()
	if is_instance_valid(_inst_root):
		_inst_root.queue_free()
	_inst_root = null
	instances.clear()
	other = null
	_pools.clear()
	_dead.clear()
	_movers.clear()
	_inactive_nogrid.clear()
	_act.clear()
	_l_step_begin.clear()
	_l_step.clear()
	_l_step_end.clear()
	_l_alarm.clear()
	_l_coll.clear()
	_l_mouse.clear()
	_l_key.clear()
	_l_other.clear()
	_l_anim_end.clear()
	room_code.clear()
	room_inst_code.clear()
	room_setup.clear()
	_load_object_script = Callable()
	_configure_class = Callable()
	_request_quit = Callable()
	activation_region_provider = Callable()


func class_of(obj: int) -> GMClass:
	var c: GMClass = _compatibility.classes[obj]
	if c.gd == null:
		if _load_object_script.is_valid():
			c.gd = _load_object_script.call(c.script_path)
		if c.gd == null:
			if not _shell_warned.has(obj):
				_shell_warned[obj] = true
				push_warning("GM: Missing object script for %s; using the compatibility shell" % c.name)
			c.gd = _shell_script
		elif _configure_class.is_valid():
			_configure_class.call(c)
	return c


func register_object(
	obj_name: String, script: GDScript, parent: int = -1, sprite: int = -1, mask: int = -1, obj_depth: float = 0.0
) -> int:
	var c: GMClass = GMClass.new()
	c.id = _compatibility.classes.size()
	c.name = obj_name
	c.gd = script
	c.parent_id = parent
	c.sprite = sprite
	c.mask = mask
	c.depth = obj_depth
	_compatibility.classes.append(c)
	_compatibility.obj_name_to_id[obj_name] = c.id
	_pools.append([])
	_n_active.append(0)
	_tmp_cnt.append(0)
	_compatibility.rebuild_class_ancestry()
	for inst: GMObject in instances:
		inst._isa = inst._cls.is_a
	return c.id


func object_get_name(obj: int) -> String:
	return _compatibility.classes[obj].name if obj >= 0 and obj < _compatibility.classes.size() else "<undefined>"


func object_get_parent(obj: int) -> int:
	var p: int = _compatibility.classes[obj].parent_id
	return p if p >= 0 else -100


func object_is_ancestor(obj: int, par: int) -> bool:
	return obj != par and obj >= 0 and par >= 0 and _compatibility.classes[obj].is_a[par] != 0


func object_exists(obj: int) -> bool:
	return obj >= 0 and obj < _compatibility.classes.size()


func object_get_depth(obj: int) -> float:
	return _compatibility.classes[obj].depth if obj >= 0 and obj < _compatibility.classes.size() else 0.0


func asset_get_index(asset_name: String) -> int:
	if _compatibility.obj_name_to_id.has(asset_name):
		return _compatibility.obj_name_to_id[asset_name]
	if _compatibility.sprite_name_to_id.has(asset_name):
		return _compatibility.sprite_name_to_id[asset_name]
	if _compatibility.sound_name_to_id.has(asset_name):
		return _compatibility.sound_name_to_id[asset_name]
	if _compatibility.room_name_to_id.has(asset_name):
		return _compatibility.room_name_to_id[asset_name]
	return -1




func instance_create(px: float, py: float, obj: int) -> GMObject:
	if not object_exists(obj):
		push_error("GM.instance_create: invalid object %d" % obj)
		return null
	return _spawn(px, py, _compatibility.classes[obj].depth, obj, {})


func instance_create_depth(px: float, py: float, obj_depth: float, obj: int) -> GMObject:
	return _spawn(px, py, obj_depth, obj, {})


func instance_change_inst(inst: GMObject, obj: int, perform_events: bool) -> void:
	if inst._destroyed or not object_exists(obj):
		return
	if perform_events:
		if inst._cls.has_destroy:
			inst.call(&"_destroy")
		if inst._cls.has_cleanup:
			inst.call(&"_cleanup")
	var saved: Dictionary = {}
	var readonly: Array[String] = [
		"bbox_left",
		"bbox_top",
		"bbox_right",
		"bbox_bottom",
		"image_number",
		"sprite_width",
		"sprite_height",
		"sprite_xoffset",
		"sprite_yoffset"
	]
	_collision.remove(inst)
	_collision.remove_dirty(inst)
	inst._grid_dirty = false
	for prop: Dictionary in inst.get_property_list():
		var key: String = prop["name"]
		if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and not readonly.has(key):
			saved[key] = inst.get(key)
	var p: int = inst.object_index
	while p >= 0:
		(_pools[p] as Array).erase(inst)
		if inst._active:
			_n_active[p] -= 1
		p = _compatibility.classes[p].parent_id
	var c: GMClass = class_of(obj)
	inst.set_script(c.gd)
	var declared: Dictionary = {}
	for prop: Dictionary in inst.get_property_list():
		declared[prop["name"]] = true
	# Setters must not enqueue duplicate movers/depth buckets during restoration.
	inst._sp_lock = true
	for key: String in saved:
		if key in ["_uid", "_sp_lock", "_cls", "_isa", "object_index"]:
			continue
		if declared.has(key):
			inst.set(key, saved[key])
		else:
			inst._changed_fields[key] = saved[key]
	inst._sp_lock = bool(saved["_sp_lock"])
	inst._uid = int(saved["_uid"])
	inst._cls = c
	inst._isa = c.is_a
	inst.object_index = obj
	inst.sprite_index = c.sprite
	inst.mask_index = c.mask
	inst.visible = c.visible
	inst.persistent = c.persistent
	p = obj
	while p >= 0:
		var pool: Array = _pools[p]
		var at_index: int = 0
		while at_index < pool.size() and pool[at_index]._uid < inst._uid:
			at_index += 1
		pool.insert(at_index, inst)
		if inst._active:
			_n_active[p] += 1
		p = _compatibility.classes[p].parent_id
	if not c.scanned:
		c.scan(inst, _compatibility.obj_name_to_id)
	_lists_dirty = true
	inst._touch()
	if perform_events and c.has_create:
		inst.call(&"_create")


func _spawn(px: float, py: float, obj_depth: float, obj: int, preset: Dictionary) -> GMObject:
	if not object_exists(obj):
		push_error("GM.instance_create_depth: invalid object %d" % obj)
		return null
	var c: GMClass = class_of(obj)
	var inst: GMObject = c.gd.new() as GMObject
	inst._cls = c
	inst._isa = c.is_a
	inst.object_index = obj
	inst._cc = _create_counter
	inst.x = px
	inst.y = py
	inst.xstart = px
	inst.ystart = py
	inst.xprevious = px
	inst.yprevious = py
	inst.sprite_index = c.sprite
	inst.mask_index = c.mask
	inst.visible = c.visible
	inst.persistent = c.persistent
	inst.depth = obj_depth
	if not preset.is_empty():
		inst.image_xscale = float(preset["scaleX"])
		inst.image_yscale = float(preset["scaleY"])
		inst.image_angle = float(preset["rotation"])
		inst.image_index = float(preset["imageIndex"])
		inst.image_speed = float(preset["imageSpeed"])
		var raw: int = int(preset["colour"])
		inst.image_blend = raw & 0xFFFFFF
		inst.image_alpha = float((raw >> 24) & 255) / 255.0
		inst._room_inst_name = preset["name"]
	inst._uid = _next_uid
	_next_uid += 1
	instances.append(inst)
	var p: int = obj
	while p >= 0:
		(_pools[p] as Array).append(inst)
		_n_active[p] += 1
		p = _compatibility.classes[p].parent_id
	if not c.scanned:
		c.scan(inst, _compatibility.obj_name_to_id)
	if not _lists_dirty:
		_list_add(inst)
	_presentation.add_instance(inst)
	inst._grid_dirty = true
	_collision.add_dirty(inst)
	_inst_root.add_child(inst)
	if c.has_create:
		inst.call(&"_create")
	return inst


func instance_destroy(target: Variant, execute_event: bool = true) -> void:
	if target is GMObject:
		_destroy_one(target, execute_event)
	elif target != null:
		for inst: GMObject in with_list(target):
			_destroy_one(inst, execute_event)


func _destroy_one(inst: GMObject, execute_event: bool) -> void:
	if not is_instance_valid(inst) or inst._destroyed or inst._dying:
		return
	inst._dying = true  # Destroy 事件里再销毁自己不会重入（runner 的 isBeingDestroyed）
	if execute_event and inst._cls.has_destroy:
		inst.call(&"_destroy")
	if inst._cls.has_cleanup:
		inst.call(&"_cleanup")
	_mark_dead(inst)


func _mark_dead(inst: GMObject) -> void:
	if inst._destroyed:
		return
	inst._destroyed = true
	if inst._active:
		var p: int = inst.object_index
		while p >= 0:
			_n_active[p] -= 1
			p = _compatibility.classes[p].parent_id
	_collision.remove(inst)
	if inst._grid_dirty:
		_collision.remove_dirty(inst)
		inst._grid_dirty = false
	_dead.append(inst)
	_lists_dirty = true


func _sweep() -> void:
	if _dead.is_empty():
		return
	var movers_dirty: bool = false
	for inst: GMObject in _dead:
		instances.erase(inst)
		var p: int = inst.object_index
		while p >= 0:
			(_pools[p] as Array).erase(inst)
			p = _compatibility.classes[p].parent_id
		_presentation.remove_instance(inst, inst.depth)
		if inst._mv:
			movers_dirty = true
		_inactive_nogrid.erase(inst)
		inst.queue_free()
	_dead.clear()
	if movers_dirty:
		var keep: Array[GMObject] = []
		for inst: GMObject in _movers:
			if not inst._destroyed:
				keep.append(inst)
		_movers = keep


func instance_exists(obj: Variant) -> bool:
	if typeof(obj) == TYPE_OBJECT:
		return (
			is_instance_valid(obj)
			and obj is GMObject
			and not (obj as GMObject)._destroyed
			and (obj as GMObject)._active
		)
	if obj == null:
		return false
	var id: int = int(obj)
	if id == GMCompatibility.all:
		return _count_active_all() > 0
	if id < 0 or id >= _compatibility.classes.size():
		return false
	return _n_active[id] > 0


func instance_number(obj: int) -> int:
	if obj == GMCompatibility.all:
		return _count_active_all()
	if obj < 0 or obj >= _compatibility.classes.size():
		return 0
	return _n_active[obj]


func _count_active_all() -> int:
	var n: int = 0
	for inst: GMObject in instances:
		if inst._active and not inst._destroyed:
			n += 1
	return n


func instance_find(obj: int, n: int) -> GMObject:
	var l: Array = with_list(obj)
	return l[n] if n >= 0 and n < l.size() else null


func with_list(obj: Variant) -> Array:
	if typeof(obj) == TYPE_OBJECT:
		if not is_instance_valid(obj) or not (obj is GMObject):
			return []
		var o: GMObject = obj
		return [o] if not o._destroyed and o._active else []
	if obj == null:
		return []
	var id: int = int(obj)
	var out: Array = []
	if id == GMCompatibility.all:
		for inst: GMObject in instances:
			if inst._active and not inst._destroyed:
				out.append(inst)
		return out
	if id < 0 or id >= _compatibility.classes.size():
		return out
	for inst: GMObject in _pools[id]:
		if inst._active and not inst._destroyed:
			out.append(inst)
	return out


func instance_furthest(px: float, py: float, obj: Variant) -> GMObject:
	var best: GMObject = null
	var bd: float = -1.0
	for inst: GMObject in with_list(obj):
		var d: float = (inst.x - px) * (inst.x - px) + (inst.y - py) * (inst.y - py)
		if d > bd:
			bd = d
			best = inst
	return best


func instance_nearest(px: float, py: float, obj: Variant) -> GMObject:
	var best: GMObject = null
	var bd: float = INF
	for inst: GMObject in with_list(obj):
		var d: float = (inst.x - px) * (inst.x - px) + (inst.y - py) * (inst.y - py)
		if d < bd:
			bd = d
			best = inst
	return best


func variable_instance_exists(inst: Variant, var_name: String) -> bool:
	if not (inst is Object) or not is_instance_valid(inst):
		return false
	return var_name in inst and (inst as Object).get(var_name) != null


func show_debug_message(v: Variant) -> void:
	print(_compatibility.string(v))




func _set_active(inst: GMObject, flag: bool) -> void:
	if inst._active == flag or inst._destroyed:
		return
	_flip(inst, flag)
	_flip_commit(flag)


func _flip(inst: GMObject, flag: bool) -> void:
	inst._active = flag
	var oi: int = inst.object_index
	if _tmp_cnt[oi] == 0:
		_tmp_touched.append(oi)
	_tmp_cnt[oi] += 1
	if flag:
		if not inst._in_grid:
			_inactive_nogrid.erase(inst)
	elif not inst._in_grid:
		_inactive_nogrid[inst] = true


func _flip_commit(flag: bool) -> void:
	if _tmp_touched.is_empty():
		return
	for oi: int in _tmp_touched:
		var n: int = _tmp_cnt[oi] if flag else -_tmp_cnt[oi]
		_tmp_cnt[oi] = 0
		var p: int = oi
		while p >= 0:
			_n_active[p] += n
			p = _compatibility.classes[p].parent_id
	_tmp_touched.clear()
	_lists_dirty = true


func instance_deactivate_object(obj: Variant) -> void:
	if typeof(obj) == TYPE_OBJECT and not is_instance_valid(obj):
		return
	_collision.flush()
	if obj is GMObject:
		_set_active(obj, false)
		return
	if obj == null:
		return
	var id: int = int(obj)
	if id == GMCompatibility.all:
		for inst: GMObject in instances:
			if inst._active and not inst._destroyed:
				_flip(inst, false)
	elif id >= 0 and id < _compatibility.classes.size():
		for inst: GMObject in _pools[id]:
			if inst._active and not inst._destroyed:
				_flip(inst, false)
	_flip_commit(false)


func instance_activate_object(obj: Variant) -> void:
	if typeof(obj) == TYPE_OBJECT and not is_instance_valid(obj):
		return
	if obj is GMObject:
		_set_active(obj, true)
		return
	if obj == null:
		return
	var id: int = int(obj)
	if id == GMCompatibility.all:
		for inst: GMObject in instances:
			if not inst._active and not inst._destroyed:
				_flip(inst, true)
	elif id >= 0 and id < _compatibility.classes.size():
		for inst: GMObject in _pools[id]:
			if not inst._active and not inst._destroyed:
				_flip(inst, true)
	_flip_commit(true)


func instance_deactivate_all(notme: bool, me: GMObject) -> void:
	_collision.flush()
	for inst: GMObject in instances:
		if not inst._active or inst._destroyed or (notme and inst == me):
			continue
		_flip(inst, false)
	_flip_commit(false)


func instance_activate_all() -> void:
	for inst: GMObject in instances:
		if not inst._active and not inst._destroyed:
			_flip(inst, true)
	_flip_commit(true)


func _in_region(inst: GMObject, left: float, top: float, w: float, h: float) -> bool:
	if inst._bb_dirty:
		inst._bb_update()
	return not (inst._br < left or inst._bl > left + w or inst._bbm < top or inst._bt > top + h)


## Activate the union of the supplied windows. Without a provider, retain the original window.
func activate_for_regions(left: float, top: float, width: float, height: float) -> void:
	if not activation_region_provider.is_valid():
		instance_activate_region(left, top, width, height, true)
		return
	var windows: Array[Rect2] = activation_region_provider.call(Rect2(left, top, width, height))
	for window: Rect2 in windows:
		instance_activate_region(window.position.x, window.position.y, window.size.x, window.size.y, true)


func instance_activate_region(left: float, top: float, w: float, h: float, inside: bool) -> void:
	_collision.flush()
	var x0: int = floori(left / CollisionWorld.CELL)
	var y0: int = floori(top / CollisionWorld.CELL)
	var x1: int = floori((left + w) / CollisionWorld.CELL)
	var y1: int = floori((top + h) / CollisionWorld.CELL)
	var right: float = left + w
	var bottom: float = top + h
	if inside and (x1 - x0 + 1) * (y1 - y0 + 1) < instances.size():
		var grid: Dictionary = _collision.grid
		for gy: int in range(y0, y1 + 1):
			var ky: int = ((gy + 32768) & 0xFFFF) << 16
			for gx: int in range(x0, x1 + 1):
				var c: Variant = grid.get(((gx + 32768) & 0xFFFF) | ky)
				if c == null:
					continue
				var cell: Array[GMObject] = c
				for inst: GMObject in cell:
					if inst._active or inst._destroyed:
						continue
					if not (inst._br < left or inst._bl > right or inst._bbm < top or inst._bt > bottom):
						_flip(inst, true)
		for inst: GMObject in _inactive_nogrid.keys():
			if _in_region(inst, left, top, w, h):
				_flip(inst, true)
		_flip_commit(true)
		return
	for inst: GMObject in instances:
		if inst._active or inst._destroyed:
			continue
		if _in_region(inst, left, top, w, h) == inside:
			_flip(inst, true)
	_flip_commit(true)


func instance_deactivate_region(
	left: float, top: float, w: float, h: float, inside: bool, notme: bool, me: GMObject
) -> void:
	_collision.flush()
	for inst: GMObject in instances:
		if not inst._active or inst._destroyed or (notme and inst == me):
			continue
		if _in_region(inst, left, top, w, h) == inside:
			_flip(inst, false)
	_flip_commit(false)




func _list_add(inst: GMObject) -> void:
	_act.append(inst)
	var m: int = inst._cls.list_mask
	if m == 0:
		return
	if m & 1:
		_l_step_begin.append(inst)
	if m & 2:
		_l_step.append(inst)
	if m & 4:
		_l_step_end.append(inst)
	if m & 8:
		_l_alarm.append(inst)
	if m & 16:
		_l_coll.append(inst)
	if m & 32:
		_l_mouse.append(inst)
	if m & 64:
		_l_key.append(inst)
	if m & 128:
		_l_other.append(inst)
	if m & 256:
		_l_anim_end.append(inst)


func _refresh_lists() -> void:
	if not _lists_dirty:
		return
	_lists_dirty = false
	_act = []
	_l_step_begin = []
	_l_step = []
	_l_step_end = []
	_l_alarm = []
	_l_coll = []
	_l_mouse = []
	_l_key = []
	_l_other = []
	_l_anim_end = []
	for inst: GMObject in instances:
		if inst._active and not inst._destroyed:
			if inst._cls.list_mask == 0:
				_act.append(inst)
			else:
				_list_add(inst)


func _phase_begin() -> int:
	_refresh_lists()
	var c: int = _create_counter
	_create_counter += 1
	return c


# tick


func tick(automatic_presentation: bool = false) -> void:
	var guard: int = 0
	while guard < 10:
		guard += 1
		step_once(automatic_presentation)
		if _pending_room < 0:
			break
		var r: int = _pending_room
		_pending_room = -1
		_switch_room(r)
	if _quit_requested:
		_request_quit.call()


## A queued room transition aborts the remaining phases (RC-01).
# gdlint:disable=max-returns
func step_once(automatic_presentation: bool = false) -> void:
	tick_count += 1
	current_time = float(tick_count) * 1000.0 / GMCompatibility.room_speed
	_input.begin_step()
	_phase_remember_and_animate()
	if _pending_room >= 0:
		_sweep()
		return
	_refresh_lists()
	_run_list(_l_step_begin, &"_step_begin")
	if _pending_room >= 0:
		_sweep()
		return
	_phase_alarm()
	if _pending_room >= 0:
		_sweep()
		return
	_phase_keyboard()
	_phase_mouse()
	if _pending_room >= 0:
		_sweep()
		return
	_refresh_lists()
	_run_list(_l_step, &"_step")
	if _pending_room >= 0:
		_sweep()
		return
	_phase_positions()
	_phase_other()
	if _pending_room >= 0:
		_sweep()
		return
	_phase_collision()
	if _pending_room >= 0:
		_sweep()
		return
	_refresh_lists()
	_run_list(_l_step_end, &"_step_end")
	if _pending_room >= 0:
		_sweep()
		return
	_particles.update_all()
	_sweep()
	# A play/edit transition or destroyed player can change the target during
	# this tick; resolve it again before capturing any presentation commands.
	if automatic_presentation and _presentation.interpolation_auto:
		_presentation.update_interpolation_target()
	draw_frame()


# gdlint:enable=max-returns
func _run_list(list: Array[GMObject], method: StringName) -> void:
	var c: int = _create_counter
	_create_counter += 1
	for inst: GMObject in list:
		if inst._cc > c or inst._destroyed or not inst._active:
			continue
		# instance_change may replace a later instance's event table within this phase.
		if not inst.has_method(method):
			continue
		other = inst
		if inst._has_actor_context:
			inst._enter_actor_context()
		inst.call(method)
		if inst._has_actor_context:
			inst._exit_actor_context()
		other = null
		if _pending_room >= 0:
			return


func _phase_remember_and_animate() -> void:
	var c: int = _phase_begin()
	for inst: GMObject in _act:
		if inst._destroyed or not inst._active:
			continue
		inst.xprevious = inst.x
		inst.yprevious = inst.y
		if inst.sprite_index >= 0:
			var s: GMSprite = _compatibility.sprites[inst.sprite_index]
			inst.image_index += inst.image_speed * s.tick_speed
			var num: float = float(s.frames)
			if inst.image_index >= num:
				inst.image_index -= num
				if inst._cls.has_animation_end and inst._cc <= c:
					other = inst
					if inst._has_actor_context:
						inst._enter_actor_context()
					inst.call(&"_animation_end")
					if inst._has_actor_context:
						inst._exit_actor_context()
					other = null
			elif inst.image_index < 0.0:
				inst.image_index += num
				if inst._cls.has_animation_end and inst._cc <= c:
					other = inst
					if inst._has_actor_context:
						inst._enter_actor_context()
					inst.call(&"_animation_end")
					if inst._has_actor_context:
						inst._exit_actor_context()
					other = null
		else:
			inst.image_index += inst.image_speed
		if _pending_room >= 0:
			return


func _phase_alarm() -> void:
	var c: int = _phase_begin()
	for inst: GMObject in _l_alarm:
		if inst._cc > c or inst._destroyed or not inst._active:
			continue
		for a: int in inst._cls.alarms:
			var al: float = float(int(inst.alarm[a]))
			if al >= 0.0:
				al -= 1.0
				inst.alarm[a] = al
			if al == 0.0:
				other = inst
				if inst._has_actor_context:
					inst._enter_actor_context()
				inst.call(GMCompatibility.ALARM_NAMES[a])
				if inst._has_actor_context:
					inst._exit_actor_context()
				other = null
				if _pending_room >= 0:
					return


func _phase_keyboard() -> void:
	if not _input.keyboard_check_pressed(GMCompatibility.vk_anykey):
		return
	var c: int = _phase_begin()
	for inst: GMObject in _l_key:
		if _input.is_ui_modal_blocked():
			return
		if inst._cc > c or inst._destroyed or not inst._active:
			continue
		var kp: Dictionary = inst._cls.keypress
		for vk: int in kp:
			if vk == GMCompatibility.vk_anykey or _input.keyboard_check_pressed(vk):
				inst.call(kp[vk])
				if _input.is_ui_modal_blocked():
					return


func _phase_mouse() -> void:
	if _input.is_ui_modal_blocked():
		return
	if _l_mouse.is_empty() and not _lists_dirty:
		return
	var c: int = _phase_begin()
	var mx: float = mouse_x()
	var my: float = mouse_y()
	var none_down: bool = _input.mouse_check_button(GMCompatibility.mb_none)
	var list: Array[GMObject] = _l_mouse
	_collision.flush()
	for i: int in range(list.size() - 1, -1, -1):
		if _input.is_ui_modal_blocked():
			return
		var inst: GMObject = list[i]
		if inst._cc > c or inst._destroyed or not inst._active:
			continue
		var m: Dictionary = inst._cls.mouse_inst
		if m.is_empty():
			continue
		if inst._bb_dirty:
			inst._bb_update()
		if _collision.point_test(inst, mx, my, true):
			for b: int in range(1, 4):
				if _input.mouse_check_button(b) and m.has(b - 1):
					inst.call(m[b - 1])
				if _input.mouse_check_button_pressed(b) and m.has(b + 3):
					inst.call(m[b + 3])
				if _input.mouse_check_button_released(b) and m.has(b + 6):
					inst.call(m[b + 6])
			if _input.is_ui_modal_blocked():
				return
			if none_down and m.has(3):
				inst.call(m[3])
			if not inst._mouse_over:
				inst._mouse_over = true
				if m.has(10):
					inst.call(m[10])
		elif inst._mouse_over:
			inst._mouse_over = false
			if m.has(11):
				inst.call(m[11])
	for inst: GMObject in list:
		if _input.is_ui_modal_blocked():
			return
		if inst._cc > c or inst._destroyed or not inst._active:
			continue
		var g: Dictionary = inst._cls.mouse_global
		if g.is_empty():
			continue
		for b: int in range(1, 4):
			if _input.mouse_check_button(b) and g.has(49 + b):
				inst.call(g[49 + b])
			if _input.mouse_check_button_pressed(b) and g.has(52 + b):
				inst.call(g[52 + b])
			if _input.mouse_check_button_released(b) and g.has(55 + b):
				inst.call(g[55 + b])
		if _input.mouse_wheel_up() and g.has(60):
			inst.call(g[60])
		if _input.mouse_wheel_down() and g.has(61):
			inst.call(g[61])


func _phase_positions() -> void:
	for inst: GMObject in _movers:
		if inst._destroyed or not inst._active:
			continue
		if inst.friction != 0.0 or inst.gravity != 0.0:
			inst._adapt_speed()
		if inst.hspeed != 0.0 or inst.vspeed != 0.0:
			inst.x += inst.hspeed
			inst.y += inst.vspeed
		if inst.path_index >= 0:
			if paths.step(inst) and inst._cls.has_path_end and not inst._destroyed:
				inst.call(&"_path_end")


func _phase_other() -> void:
	_refresh_lists()
	if _l_other.is_empty():
		return
	var c: int = _phase_begin()
	for inst: GMObject in _l_other:
		if inst._cc > c or inst._destroyed or not inst._active:
			continue
		if inst._bb_dirty:
			inst._bb_update()
		var cls: GMClass = inst._cls
		if cls.has_outside_room:
			var outside: bool = (
				inst._br < 0.0
				or inst._bl > _renderer.camera.room_width
				or inst._bbm < 0.0
				or inst._bt > _renderer.camera.room_height
			)
			if outside and not inst._was_outside:
				inst._was_outside = true
				if inst._has_actor_context:
					inst._enter_actor_context()
				inst.call(&"_outside_room")
				if inst._has_actor_context:
					inst._exit_actor_context()
			else:
				inst._was_outside = outside
		if (
			cls.has_outside_view0
			and _renderer.camera.view_enabled
			and _renderer.camera.view_visible[0]
			and not inst._destroyed
		):
			if inst._bb_dirty:
				inst._bb_update()
			if (
				inst._br < _renderer.camera.camera_get_view_x(0)
				or inst._bl > _renderer.camera.camera_get_view_x(0) + _renderer.camera.camera_get_view_width(0)
				or inst._bbm < _renderer.camera.camera_get_view_y(0)
				or inst._bt > _renderer.camera.camera_get_view_y(0) + _renderer.camera.camera_get_view_height(0)
			):
				if inst._has_actor_context:
					inst._enter_actor_context()
				inst.call(&"_outside_view_0")
				if inst._has_actor_context:
					inst._exit_actor_context()


func _coll_most_specific(cls: GMClass, other_cls: GMClass, target: int) -> bool:
	if cls.collisions.size() < 2:
		return true
	for h: Array in cls.collisions:
		var t2: int = h[0]
		if t2 != target and other_cls.is_a[t2] != 0 and _compatibility.classes[t2].is_a[target] != 0:
			return false
	return true


func _phase_collision() -> void:
	_refresh_lists()
	if _l_coll.is_empty():
		return
	var c: int = _phase_begin()
	var fired: Dictionary = {}
	for a: GMObject in _l_coll:
		if a._cc > c or a._destroyed or not a._active:
			continue
		for h: Array in a._cls.collisions:
			var target: int = h[0]
			if _n_active[target] == 0:
				continue
			if a._destroyed or not a._active:
				break
			_collision.flush()
			if a._bb_dirty:
				a._bb_update()
			if a._mask_spr == null:
				break
			var cands: Array = []
			for b: GMObject in _collision.overlapping(a):
				if b != a and b._active and not b._destroyed and b._cc <= c and b._cls.is_a[target] != 0:
					cands.append(b)
			if cands.is_empty():
				continue
			if cands.size() > 1:
				cands.sort_custom(func(p: GMObject, q: GMObject) -> bool: return p._uid < q._uid)
			for b: GMObject in cands:
				if a._bb_dirty:
					a._bb_update()
				if b._bb_dirty:
					b._bb_update()
				if not _collision.pair_test(a, b):
					continue
				if not _coll_most_specific(a._cls, b._cls, target):
					continue
				var key: Vector3i = Vector3i(a._uid, b._uid, target)
				if fired.has(key):
					continue
				fired[key] = true
				other = b
				var ctx_a: GMObject = a if a._has_actor_context else (b if b._has_actor_context else null)
				if ctx_a != null:
					ctx_a._enter_actor_context()
				a.call(h[1], b)
				if ctx_a != null:
					ctx_a._exit_actor_context()
				for hb: Array in b._cls.collisions:
					if a._cls.is_a[hb[0]] != 0 and _coll_most_specific(b._cls, a._cls, hb[0]):
						var key2: Vector3i = Vector3i(b._uid, a._uid, hb[0])
						if not fired.has(key2):
							fired[key2] = true
							other = a
							var ctx_b: GMObject = b if b._has_actor_context else (a if a._has_actor_context else null)
							if ctx_b != null:
								ctx_b._enter_actor_context()
							b.call(hb[1], a)
							if ctx_b != null:
								ctx_b._exit_actor_context()
				other = null
				if _pending_room >= 0:
					return




func update_view_follow() -> void:
	_presentation.set_camera_follow(
		Vector2(_renderer.camera.camera_get_view_x(0), _renderer.camera.camera_get_view_y(0))
	)
	var t: Variant = _renderer.camera.camera_get_view_target(_renderer.camera.view_camera[0])
	var inst: GMObject = null
	if typeof(t) == TYPE_OBJECT and not is_instance_valid(t):
		return
	if t is GMObject:
		if instance_exists(t):
			inst = t
	elif t != null and int(t) >= 0:
		var l: Array = with_list(int(t))
		if not l.is_empty():
			inst = l[0]
	if inst != null:
		var cam: int = _renderer.camera.view_camera[0]
		var visual_target: Vector2 = Vector2(inst.x, inst.y)
		if _presentation.tracked_actor != null:
			visual_target += inst._presentation_camera_bias(tick_count)
		var follow: Vector2 = _renderer.camera.camera_follow_position(cam, visual_target.x, visual_target.y)
		_presentation.set_camera_follow(follow)
		_renderer.camera.camera_follow(cam, inst.x, inst.y)


func room_goto(r: int) -> void:
	if r < 0 or r >= _compatibility.room_defs.size():
		push_error("GM.room_goto: invalid room %d" % r)
		return
	_pending_room = r


func room_goto_next() -> void:
	room_goto(room + 1)


func room_restart() -> void:
	room_goto(room)


func room_exists(r: int) -> bool:
	return r >= 0 and r < _compatibility.room_defs.size()


func room_get_name(r: int) -> String:
	return _compatibility.room_defs[r]["name"] if room_exists(r) else "<undefined>"


func game_end() -> void:
	if _quit_requested:
		return
	_quit_requested = true
	for inst: GMObject in with_list(GMCompatibility.all):
		if inst._cls.has_game_end:
			inst.call(&"_game_end")
	_quit_requested = true


func game_start(first_room: int) -> void:
	_switch_room(first_room)


func _switch_room(r: int) -> void:
	_presentation.clear_tracking()
	if room >= 0:
		for inst: GMObject in with_list(GMCompatibility.all):
			if inst._cls.has_room_end:
				inst.call(&"_room_end")
		for inst: GMObject in instances.duplicate():
			if not inst.persistent and not inst._destroyed:
				if inst._cls.has_cleanup:
					inst.call(&"_cleanup")
				_mark_dead(inst)
		_sweep()
	room = r
	var def: Dictionary = _compatibility.room_defs[r]
	_renderer.camera.room_width = float(def["width"])
	_renderer.camera.room_height = float(def["height"])
	room_persistent = bool(def["persistent"])
	_layer_manager.load_room_layers(def.get("layers", []))
	var setup: Variant = room_setup.get(def["name"])
	if setup != null:
		(setup as Callable).call()
	for it: Dictionary in def["instances"]:
		var inst: GMObject = _spawn(float(it["x"]), float(it["y"]), float(it["depth"]), int(it["object"]), it)
		var code: Variant = room_inst_code.get(it["name"])
		if code != null and not inst._destroyed:
			(code as Callable).call(inst)
	var rc: Variant = room_code.get(def["name"])
	if rc != null:
		(rc as Callable).call()
	if not _game_started:
		_game_started = true
		for inst: GMObject in with_list(GMCompatibility.all):
			if inst._cls.has_game_start:
				inst.call(&"_game_start")
	var room_start_index: int = 0
	while room_start_index < instances.size():
		var inst: GMObject = instances[room_start_index]
		room_start_index += 1
		if not inst._destroyed and inst._active and inst._cls.has_room_start:
			other = inst
			inst.call(&"_room_start")
			other = null


## Clear instances and room state between test cases.
func reset_for_test() -> void:
	_presentation.clear_tracking()
	for inst: GMObject in instances.duplicate():
		_mark_dead(inst)
	_sweep()
	_renderer.clear_surfaces()
	_renderer.dynamic_sprites.dispose()
	_collision.clear()
	_presentation.clear_instances()
	_particles.reset()
	_movers.clear()
	_inactive_nogrid.clear()
	_lists_dirty = true
	_pending_room = -1
	room = -1
	_game_started = false
	tick_count = 0
	_create_counter = 0
	_renderer.camera.camera_set_view_pos(0, 0.0, 0.0)
	_renderer.camera.camera_set_view_target(0, GMCompatibility.noone)
