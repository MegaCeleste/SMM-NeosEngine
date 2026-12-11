# gdlint:ignore=max-public-methods
class_name PresentationController
extends RefCounted
## Captures Draw once per tick and updates canvas transforms between ticks.

const VIEW_W: float = CameraState.VIEW_W
const VIEW_H: float = CameraState.VIEW_H
const SPRITE_SHADOW_OFFSET: Vector2 = SpriteShadowPass.SPRITE_SHADOW_OFFSET
const MAX_PROFILE_SAMPLES: int = 3600

var interpolation_auto: bool = true
var interpolation_profile: bool = false
var interpolation_camera_smoothing: bool = true
var tracked_actor: GMObject = null
var presentation_draw_count: int = 0
var presentation_tick_ms: Array[float] = []
var presentation_draw_ms: Array[float] = []
var presentation_frame_ms: Array[float] = []

var _buckets: Dictionary = {}
var _depths: Array[float] = []
var _depths_dirty: bool = false
var _actor_canvas_item: RID = RID()
var _instance_canvas_items: Array[RID] = []
var _instance_offsets: Array[Vector2] = []
var _instance_subpixels: Array[Vector2] = []
var _instance_camera_fixed: Array[bool] = []
var _layer_canvas_items: Array[RID] = []
var _layer_offsets: Array[Vector2] = []
var _layer_camera_fixed: Array[bool] = []
var _layer_history: Dictionary = {}
var _actor_previous: Vector2 = Vector2.ZERO
var _actor_current: Vector2 = Vector2.ZERO
var _displayed_actor: Vector2 = Vector2.ZERO
var _actor_subpixel: Vector2 = Vector2.ZERO
var _camera_previous: Vector2 = Vector2.ZERO
var _camera_current: Vector2 = Vector2.ZERO
var _displayed_camera: Vector2 = Vector2.ZERO
var _tick_camera: Vector2 = Vector2.ZERO
var _presentation_camera_follow: Vector2 = Vector2.ZERO
var _presentation_camera_history: Array[Vector2] = []
var _presentation_camera_snap: bool = false
var _has_actor_sample: bool = false
var _renderer: WorldRenderer
var _layer_manager: LayerManager
var _particles: ParticleSystem
var _compatibility: GMCompatibility
var _tree: SceneTree
var _viewport: Viewport
var _tracked_actor_provider: Callable
var _shadows_provider: Callable
var _camera_smoothing_samples: int = 1
var _actor_tracks: Dictionary = {}
var _actor_track_offsets: Dictionary = {}
var _actor_track_overrides: Dictionary = {}


func initialize(
	tree: SceneTree,
	renderer: WorldRenderer,
	layers: LayerManager,
	particles: ParticleSystem,
	compatibility: GMCompatibility
) -> void:
	_tree = tree
	_viewport = tree.root
	_renderer = renderer
	_layer_manager = layers
	_particles = particles
	_compatibility = compatibility
	_viewport.size_changed.connect(refresh_output_layout)
	RenderingServer.frame_pre_draw.connect(_present_interpolation)
	refresh_output_layout()


func configure(actor_provider: Callable, shadows_provider: Callable, smoothing_samples: int) -> void:
	_tracked_actor_provider = actor_provider
	_shadows_provider = shadows_provider
	_camera_smoothing_samples = maxi(1, smoothing_samples)


func update_interpolation_target() -> void:
	var target: GMObject = _tracked_actor_provider.call() if _tracked_actor_provider.is_valid() else null
	var current: GMObject = tracked_actor if is_instance_valid(tracked_actor) else null
	if current != target or (current == null and tracked_actor != null):
		track_actor(target)


func sprite_shadows_enabled() -> bool:
	return _shadows_provider.is_valid() and bool(_shadows_provider.call())


func refresh_output_layout() -> void:
	var window_size: Vector2 = _viewport.get_visible_rect().size
	if window_size.x > 0.0 and window_size.y > 0.0:
		_renderer.apply_output_layout(output_rect_for_size(window_size, OS.has_feature("android")))


func output_to_view(position: Vector2) -> Vector2:
	var rect: Rect2 = _renderer.output_rect
	return (position - rect.position) * Vector2(VIEW_W / rect.size.x, VIEW_H / rect.size.y)


func set_camera_follow(position: Vector2) -> void:
	_presentation_camera_follow = position


func clear_tracking() -> void:
	if _actor_canvas_item.is_valid():
		track_actor(null)


func clear_instances() -> void:
	_buckets.clear()
	_depths.clear()


func remove_instance(instance: GMObject, depth: float) -> void:
	var bucket: Variant = _buckets.get(depth)
	if bucket != null:
		(bucket as Array).erase(instance)


func begin_tick_profile() -> int:
	return Time.get_ticks_usec() if interpolation_profile and tracked_actor != null else 0


func end_tick_profile(start_us: int) -> void:
	if start_us != 0:
		if presentation_tick_ms.size() >= MAX_PROFILE_SAMPLES:
			presentation_tick_ms.clear()
		presentation_tick_ms.append(float(Time.get_ticks_usec() - start_us) / 1000.0)


func dispose() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_present_interpolation):
		RenderingServer.frame_pre_draw.disconnect(_present_interpolation)
	if is_instance_valid(_viewport) and _viewport.size_changed.is_connected(refresh_output_layout):
		_viewport.size_changed.disconnect(refresh_output_layout)
	for item: RID in _layer_canvas_items:
		RenderingServer.free_rid(item)
	_layer_canvas_items.clear()
	for item: RID in _instance_canvas_items:
		RenderingServer.free_rid(item)
	_instance_canvas_items.clear()
	if _actor_canvas_item.is_valid():
		RenderingServer.free_rid(_actor_canvas_item)
		_actor_canvas_item = RID()
	clear_instances()
	clear_actor_tracks()
	tracked_actor = null
	_tracked_actor_provider = Callable()
	_shadows_provider = Callable()
	_viewport = null
	_tree = null


func _present_interpolation() -> void:
	if not _has_actor_sample or not _actor_canvas_item.is_valid():
		return
	if _tree.paused:
		return
	var start_us: int = Time.get_ticks_usec() if interpolation_profile else 0
	var fraction: float = Engine.get_physics_interpolation_fraction()
	var actor_offset: Vector2 = _actor_previous.lerp(_actor_current, fraction) - _actor_current + _actor_subpixel
	_displayed_actor = _actor_previous.lerp(_actor_current, fraction)
	var cam: Vector2 = _camera_previous.lerp(_camera_current, fraction)
	_displayed_camera = cam
	var actor_transform: Transform2D = Transform2D(0.0, actor_offset)
	RenderingServer.canvas_item_set_transform(_actor_canvas_item, actor_transform)
	_renderer.set_sprite_shadow_offset(_actor_canvas_item, actor_transform)
	# Screen-anchored Draw events record positions relative to the tick camera.
	var camera_offset: Vector2 = cam - _tick_camera
	for i: int in _instance_offsets.size():
		var offset: Vector2 = (
			camera_offset
			if _instance_camera_fixed[i]
			else _instance_offsets[i] * (1.0 - fraction) + _instance_subpixels[i]
		)
		var transform: Transform2D = Transform2D(0.0, offset)
		RenderingServer.canvas_item_set_transform(_instance_canvas_items[i], transform)
		_renderer.set_sprite_shadow_offset(_instance_canvas_items[i], transform)
	for i: int in _layer_offsets.size():
		var offset: Vector2 = camera_offset if _layer_camera_fixed[i] else _layer_offsets[i] * (1.0 - fraction)
		RenderingServer.canvas_item_set_transform(_layer_canvas_items[i], Transform2D(0.0, offset))
	_renderer.apply_world_transform(cam)
	if start_us != 0:
		if presentation_frame_ms.size() >= MAX_PROFILE_SAMPLES:
			presentation_frame_ms.clear()
		presentation_frame_ms.append(float(Time.get_ticks_usec() - start_us) / 1000.0)


func track_actor(actor: GMObject) -> void:
	tracked_actor = actor
	_has_actor_sample = false
	presentation_draw_count = 0
	presentation_tick_ms.clear()
	presentation_draw_ms.clear()
	presentation_frame_ms.clear()
	if not _actor_canvas_item.is_valid():
		_actor_canvas_item = _renderer.create_world_item()
	else:
		RenderingServer.canvas_item_clear(_actor_canvas_item)
	for item: RID in _instance_canvas_items:
		RenderingServer.canvas_item_clear(item)
	_instance_offsets.clear()
	_instance_subpixels.clear()
	_instance_camera_fixed.clear()
	for item: RID in _layer_canvas_items:
		RenderingServer.canvas_item_clear(item)
	_layer_offsets.clear()
	_layer_camera_fixed.clear()
	_layer_history.clear()
	_presentation_camera_history.clear()
	if actor == null:
		_renderer.apply_world_transform(
			Vector2(_renderer.camera.camera_get_view_x(0), _renderer.camera.camera_get_view_y(0))
		)


func add_instance(inst: GMObject) -> void:
	var b: Variant = _buckets.get(inst.depth)
	if b == null:
		_buckets[inst.depth] = [inst]
		_depths_dirty = true
	else:
		(b as Array).append(inst)


func depth_changed(inst: GMObject, old: float) -> void:
	remove_instance(inst, old)
	add_instance(inst)


func draw_frame(tick_count: int, set_event_other: Callable) -> void:
	var draw_start: int = Time.get_ticks_usec() if interpolation_profile and tracked_actor != null else 0
	var hold_camera: bool = tracked_actor != null and tracked_actor._holds_presentation_camera()
	if tracked_actor != null:
		_tick_camera = Vector2(_renderer.camera.camera_get_view_x(0), _renderer.camera.camera_get_view_y(0))
		if hold_camera and _has_actor_sample:
			_camera_current = _displayed_camera
			_camera_previous = _camera_current
			_presentation_camera_history.clear()
		else:
			var visual_camera: Vector2 = _smooth_presentation_camera(_presentation_camera_follow)
			_camera_previous = _camera_current if _has_actor_sample else visual_camera
			_camera_current = visual_camera
			if _presentation_camera_snap or _camera_current.distance_to(_camera_previous) >= 32.0:
				_camera_previous = _camera_current
	_layer_manager.update_layers()
	var particle_depths_changed: bool = _particles.take_depth_change()
	var layer_depths_changed: bool = _layer_manager.take_depth_change()
	if _depths_dirty or layer_depths_changed or particle_depths_changed:
		_depths_dirty = false
		_depths.assign(_buckets.keys())
		for ld: float in _layer_manager.depths():
			if not _depths.has(ld):
				_depths.append(ld)
		for pd: float in _particles.depths():
			if not _depths.has(pd):
				_depths.append(pd)
		_depths.sort()
		_depths.reverse()
	var sprite_shadows: bool = sprite_shadows_enabled()
	_renderer.set_ordered_world(tracked_actor != null or sprite_shadows)
	_renderer.begin_world_draw()
	var shadow_pass_pending: bool = sprite_shadows
	_renderer.set_sprite_shadows(false)
	if _actor_canvas_item.is_valid():
		RenderingServer.canvas_item_clear(_actor_canvas_item)
	for i: int in _instance_offsets.size():
		RenderingServer.canvas_item_clear(_instance_canvas_items[i])
	_instance_offsets.clear()
	_instance_subpixels.clear()
	_instance_camera_fixed.clear()
	for i: int in _layer_offsets.size():
		RenderingServer.canvas_item_clear(_layer_canvas_items[i])
	_layer_offsets.clear()
	_layer_camera_fixed.clear()
	var any_gui: bool = false
	var vx0: float = _renderer.camera.camera_get_view_x(0)
	var vy0: float = _renderer.camera.camera_get_view_y(0)
	var vx1: float = vx0 + _renderer.camera.camera_get_view_width(0)
	var vy1: float = vy0 + _renderer.camera.camera_get_view_height(0)
	# The displayed camera may lag the logic camera during interpolation.
	var cull_margin: float = 32.0 if tracked_actor != null else 0.0
	for d: float in _depths:
		for l: LayerManager.GMLayer in _layer_manager.layers_at(d):
			if tracked_actor != null:
				_begin_interpolated_layer(l, tick_count)
			_layer_manager.draw_layer(l)
			if tracked_actor != null:
				_end_interpolated_item()
		if shadow_pass_pending and (_buckets.has(d) or _particles.depths().has(d)):
			_renderer.begin_sprite_shadow_pass()
			shadow_pass_pending = false
		if not _buckets.has(d):
			_draw_parts_at(d, sprite_shadows)
			continue
		for inst: GMObject in _buckets[d]:
			if not inst._active or inst._destroyed or not inst.visible:
				continue
			var cls: GMClass = inst._cls
			var casts_shadow: bool = sprite_shadows and inst._casts_sprite_shadow()
			_renderer.set_sprite_shadows(casts_shadow)
			var is_tracked_actor: bool = inst == tracked_actor
			var camera_fixed: bool = (
				tracked_actor != null and inst._get_presentation_mode() == GMClass.PresentationMode.VIEW_ANCHORED
			)
			var delta: Vector2 = Vector2(inst.xprevious - inst.x, inst.yprevious - inst.y)
			if delta.length() >= 32.0:
				delta = Vector2.ZERO
			var rigid_actor: bool = (
				tracked_actor != null
				and cls.has_draw
				and inst._get_presentation_mode() == GMClass.PresentationMode.RIGID_ACTOR
			)
			var fractional: bool = (
				not _compatibility.eq(inst.x, _compatibility.gm_round(inst.x))
				or not _compatibility.eq(inst.y, _compatibility.gm_round(inst.y))
			)
			var interpolated_instance: bool = (
				tracked_actor != null
				and (
					not cls.has_draw and inst.sprite_index >= 0 and delta != Vector2.ZERO
					or rigid_actor and (delta != Vector2.ZERO or fractional)
				)
			)
			if is_tracked_actor or camera_fixed or interpolated_instance:
				var item: RID = _actor_canvas_item
				if not is_tracked_actor:
					var slot: int = _instance_offsets.size()
					if slot == _instance_canvas_items.size():
						_instance_canvas_items.append(_renderer.create_world_item())
					item = _instance_canvas_items[slot]
					_instance_offsets.append(delta)
					_instance_subpixels.append(Vector2.ZERO)
					_instance_camera_fixed.append(camera_fixed)
				_renderer.begin_world_item(item)
			if is_tracked_actor or rigid_actor:
				_renderer.begin_anchor_capture()
			if is_tracked_actor:
				presentation_draw_count += 1
			if cls.has_draw:
				if inst._has_actor_context:
					inst._enter_actor_context()
				_renderer.draw_instance(inst)
				if inst._has_actor_context:
					inst._exit_actor_context()
				set_event_other.call(inst)
				inst.call(&"_gm_draw")
				set_event_other.call(null)
			else:
				var si: int = inst.sprite_index
				if si >= 0:
					var ext: float = (
						_compatibility.sprites[si].cull_r * maxf(absf(inst.image_xscale), absf(inst.image_yscale))
					)
					if casts_shadow:
						ext += SPRITE_SHADOW_OFFSET.x
					var ix: float = inst.x
					var iy: float = inst.y
					if (
						ix + ext >= vx0 - cull_margin
						and ix - ext <= vx1 + cull_margin
						and iy + ext >= vy0 - cull_margin
						and iy - ext <= vy1 + cull_margin
					):
						_renderer.draw_sprite_ext(
							si,
							inst.image_index,
							ix,
							iy,
							inst.image_xscale,
							inst.image_yscale,
							inst.image_angle,
							inst.image_blend,
							inst.image_alpha
						)
			if is_tracked_actor or rigid_actor:
				_renderer.end_anchor_capture()
			if is_tracked_actor:
				var position: Vector2 = Vector2(inst.x, inst.y)
				_actor_previous = _actor_current if _has_actor_sample else position
				_actor_current = position
				_actor_subpixel = Vector2.ZERO

				if _renderer.captured_anchor() != null and not inst._uses_raw_presentation_position():
					_actor_subpixel = (
						position - Vector2(_compatibility.gm_round(position.x), _compatibility.gm_round(position.y))
					)
				if hold_camera or _actor_current.distance_to(_actor_previous) >= 32.0:
					_actor_previous = _actor_current
				_has_actor_sample = true
			elif rigid_actor and interpolated_instance and _renderer.captured_anchor() != null:
				var origin: Vector2 = Vector2(_compatibility.gm_round(inst.x), _compatibility.gm_round(inst.y))
				var relative: Vector2 = (_renderer.captured_anchor() as Vector2) - origin
				var correction: Vector2 = Vector2.ZERO
				if _compatibility.eq(relative.x, _compatibility.gm_round(relative.x)):
					correction.x = inst.x - origin.x
				if _compatibility.eq(relative.y, _compatibility.gm_round(relative.y)):
					correction.y = inst.y - origin.y
				_instance_subpixels[_instance_subpixels.size() - 1] = correction
			if is_tracked_actor or camera_fixed or interpolated_instance:
				_end_interpolated_item()
			if cls.has_draw_gui:
				any_gui = true
		_draw_parts_at(d, sprite_shadows)
	_renderer.reset_draw_transform()
	if any_gui:
		_renderer.begin_gui_draw()
		for d: float in _depths:
			if not _buckets.has(d):
				continue
			for inst: GMObject in _buckets[d]:
				if inst._active and not inst._destroyed and inst.visible and inst._cls.has_draw_gui:
					_renderer.draw_instance(inst)
					inst.call(&"_gm_draw_gui")
		_renderer.reset_draw_transform()
	_renderer.draw_instance(null)
	if draw_start != 0:
		if presentation_draw_ms.size() >= MAX_PROFILE_SAMPLES:
			presentation_draw_ms.clear()
		presentation_draw_ms.append(float(Time.get_ticks_usec() - draw_start) / 1000.0)


func _smooth_presentation_camera(position: Vector2) -> Vector2:
	_presentation_camera_snap = false
	if not interpolation_camera_smoothing:
		_presentation_camera_history.clear()
		return position
	if (
		not _presentation_camera_history.is_empty()
		and position.distance_to(_presentation_camera_history.back()) >= 32.0
	):
		_presentation_camera_history.clear()
		_presentation_camera_snap = true
	_presentation_camera_history.append(position)
	if _presentation_camera_history.size() > _camera_smoothing_samples:
		_presentation_camera_history.pop_front()
	var total: Vector2 = Vector2.ZERO
	for sample: Vector2 in _presentation_camera_history:
		total += sample
	return total / float(_presentation_camera_history.size())


func _begin_interpolated_layer(layer: LayerManager.GMLayer, tick_count: int) -> void:
	_renderer.reset_draw_transform()
	var slot: int = _layer_offsets.size()
	if slot == _layer_canvas_items.size():
		var item: RID = _renderer.create_world_item()
		_layer_canvas_items.append(item)
	var position: Vector2 = Vector2(layer.x, layer.y)
	var previous: Vector2 = position
	var history: Dictionary = _layer_history.get(layer.id, {})
	if not history.is_empty() and int(history["tick"]) == tick_count - 1:
		previous = history["position"]
	var offset: Vector2 = previous - position
	if offset.length() >= 32.0:
		offset = Vector2.ZERO
	_layer_history[layer.id] = {"position": position, "tick": tick_count}
	var kinds: Vector2i = _layer_manager.background_draw_kinds(layer)
	var has_sprite: bool = kinds.x != 0
	var has_colour: bool = kinds.y != 0
	# A mixed colour/sprite layer cannot be moved safely as one item.
	if has_colour and has_sprite:
		offset = Vector2.ZERO
	_layer_offsets.append(offset)
	_layer_camera_fixed.append(has_colour and not has_sprite)
	_renderer.begin_world_item(_layer_canvas_items[slot])


func _end_interpolated_item() -> void:
	_renderer.end_world_item()


func _draw_parts_at(depth: float, sprite_shadows: bool) -> void:
	_renderer.set_sprite_shadows(sprite_shadows)
	_particles.draw_at(depth, _draw_particle_rect)
	_renderer.set_sprite_shadows(false)


func _draw_particle_rect(rect: Rect2, color: Color) -> void:
	_renderer.draw_solid_rect(rect, color)


func output_rect_for_size(window_size: Vector2, fill_screen: bool) -> Rect2:
	if fill_screen:
		return Rect2(Vector2.ZERO, window_size)
	var scale: float = minf(window_size.x / VIEW_W, window_size.y / VIEW_H)
	var output_size: Vector2 = (Vector2(VIEW_W, VIEW_H) * scale).floor().max(Vector2.ONE)
	return Rect2(((window_size - output_size) / 2.0).floor(), output_size)

# Generic multi-actor tracks; no simulation or network dependency.
func push_actor_sample(
	track_id: int,
	tick: int,
	position: Vector2,
	sprite: int,
	frame: float,
	scale: Vector2 = Vector2.ONE,
	is_visible: bool = true,
	tint_primary: Color = Color.WHITE,
	tint_secondary: Color = Color.WHITE,
	tint_strength: float = 0.0,
	badge_color: Color = Color.TRANSPARENT
) -> void:
	var samples: Array = _actor_tracks.get(track_id, [])
	if not samples.is_empty() and tick <= int(samples[-1].tick):
		return
	samples.append({
		"tick": tick,
		"position": position,
		"sprite": sprite,
		"frame": frame,
		"scale": scale,
		"visible": is_visible,
		"tint_primary": tint_primary,
		"tint_secondary": tint_secondary,
		"tint_strength": tint_strength,
		"badge_color": badge_color,
	})
	if samples.size() > 8:
		samples.pop_front()
	_actor_tracks[track_id] = samples


func sample_actor_track(track_id: int, render_tick: float) -> Dictionary:
	var sample: Dictionary = {}
	if _actor_track_overrides.has(track_id):
		sample = (_actor_track_overrides[track_id] as Dictionary).duplicate()
		sample["tick"] = render_tick
	else:
		var samples: Array = _actor_tracks.get(track_id, [])
		if samples.is_empty():
			return {}
		var previous: Dictionary = samples[0]
		var found: bool = false
		for current: Dictionary in samples:
			if float(current.tick) >= render_tick:
				if current.tick == previous.tick:
					sample = current.duplicate()
				else:
					var prev_pos: Vector2 = previous.position as Vector2
					var curr_pos: Vector2 = current.position as Vector2
					if prev_pos.distance_to(curr_pos) >= 64.0:
						sample = current.duplicate()
					else:
						var fraction: float = clampf(
							(render_tick - float(previous.tick)) / float(current.tick - previous.tick), 0.0, 1.0
						)
						var prev_scale: Vector2 = previous.get("scale", Vector2.ONE) as Vector2
						var curr_scale: Vector2 = current.get("scale", Vector2.ONE) as Vector2
						sample = {
							"tick": render_tick,
							"position": prev_pos.lerp(curr_pos, fraction),
							"sprite": previous.sprite if fraction < 1.0 else current.sprite,
							"frame": previous.frame if fraction < 1.0 else current.frame,
							"scale": prev_scale if fraction < 1.0 else curr_scale,
							"visible": previous.get("visible", true) if fraction < 1.0 else current.get("visible", true),
							"tint_primary": current.get("tint_primary", Color.WHITE),
							"tint_secondary": current.get("tint_secondary", Color.WHITE),
							"tint_strength": current.get("tint_strength", 0.0),
							"badge_color": current.get("badge_color", Color.TRANSPARENT),
						}
				found = true
				break
			previous = current
		if not found:
			sample = previous.duplicate()
	if not sample.is_empty() and _actor_track_offsets.has(track_id):
		var offset_entry: Dictionary = _actor_track_offsets[track_id]
		sample["position"] = (sample["position"] as Vector2) + (offset_entry["offset"] as Vector2)
	return sample


func present_actor_tracks(render_tick: float, camera_position: Vector2 = Vector2.INF) -> int:
	var track_ids: Dictionary = {}
	for track_id: int in _actor_tracks:
		track_ids[track_id] = true
	for track_id: int in _actor_track_overrides:
		track_ids[track_id] = true
	var drawn: int = 0
	if _renderer == null:
		for track_id: int in track_ids:
			if not sample_actor_track(track_id, render_tick).is_empty():
				drawn += 1
		return drawn
	_renderer.set_ordered_world(false)
	_renderer.begin_world_draw()
	if camera_position != Vector2.INF:
		_renderer.apply_world_transform(camera_position)
	for track_id: int in track_ids:
		var sample: Dictionary = sample_actor_track(track_id, render_tick)
		if sample.is_empty() or not bool(sample.get("visible", true)):
			continue
		var sprite: int = int(sample.get("sprite", -1))
		if sprite < 0:
			continue
		var pos: Vector2 = sample.position as Vector2
		var scale: Vector2 = sample.get("scale", Vector2.ONE) as Vector2
		var tint_strength: float = float(sample.get("tint_strength", 0.0))
		if tint_strength > 0.001:
			_renderer.set_palette_tint(
				sample.get("tint_primary", Color.WHITE) as Color,
				sample.get("tint_secondary", Color.WHITE) as Color,
				tint_strength
			)
		_renderer.draw_sprite_ext(
			sprite, float(sample.get("frame", 0.0)), pos.x, pos.y,
			scale.x, scale.y, 0.0, GMCompatibility.c_white, 1.0
		)
		if tint_strength > 0.001:
			_renderer.reset_palette_tint()
		var badge_color: Color = sample.get("badge_color", Color.TRANSPARENT) as Color
		if badge_color.a > 0.0:
			var bx: float = roundf(pos.x) - 5.0
			var by: float = roundf(pos.y) - 36.0
			_renderer.draw_solid_rect(Rect2(bx - 1.0, by - 1.0, 12.0, 6.0), Color(0.06, 0.08, 0.12, 0.9))
			_renderer.draw_solid_rect(Rect2(bx, by, 10.0, 4.0), badge_color)
		drawn += 1
	_renderer.reset_draw_transform()
	return drawn


func set_actor_track_offset(track_id: int, offset: Vector2, decay_frames: int = 5) -> void:
	if offset.length_squared() <= 0.0001:
		_actor_track_offsets.erase(track_id)
		return
	var frames: int = clampi(decay_frames, 1, 12)
	_actor_track_offsets[track_id] = {
		"offset": offset,
		"step": offset / float(frames),
		"remaining": frames,
	}


func step_actor_track_offsets(steps: float = 1.0) -> void:
	if _actor_track_offsets.is_empty() or steps <= 0.0:
		return
	for track_id: int in _actor_track_offsets.keys():
		var entry: Dictionary = _actor_track_offsets[track_id]
		var next_offset: Vector2 = (entry["offset"] as Vector2) - (entry["step"] as Vector2) * steps
		var remaining: float = float(entry["remaining"]) - steps
		if remaining <= 0.0 or next_offset.dot(entry["offset"] as Vector2) <= 0.0:
			_actor_track_offsets.erase(track_id)
		else:
			entry["offset"] = next_offset
			entry["remaining"] = ceili(remaining)


func get_actor_track_offset(track_id: int) -> Vector2:
	if not _actor_track_offsets.has(track_id):
		return Vector2.ZERO
	return (_actor_track_offsets[track_id] as Dictionary)["offset"] as Vector2


func set_actor_track_override(
	track_id: int,
	position: Vector2,
	sprite: int,
	frame: float,
	scale: Vector2 = Vector2.ONE,
	is_visible: bool = true,
	tint_primary: Color = Color.WHITE,
	tint_secondary: Color = Color.WHITE,
	tint_strength: float = 0.0,
	badge_color: Color = Color.TRANSPARENT
) -> void:
	_actor_track_overrides[track_id] = {
		"position": position,
		"sprite": sprite,
		"frame": frame,
		"scale": scale,
		"visible": is_visible,
		"tint_primary": tint_primary,
		"tint_secondary": tint_secondary,
		"tint_strength": tint_strength,
		"badge_color": badge_color,
	}


func clear_actor_track_override(track_id: int) -> void:
	_actor_track_overrides.erase(track_id)


func remove_actor_track(track_id: int) -> void:
	_actor_tracks.erase(track_id)
	_actor_track_offsets.erase(track_id)
	_actor_track_overrides.erase(track_id)


func clear_actor_tracks() -> void:
	_actor_tracks.clear()
	_actor_track_offsets.clear()
	_actor_track_overrides.clear()
