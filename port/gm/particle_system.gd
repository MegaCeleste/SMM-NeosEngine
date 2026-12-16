class_name ParticleSystem
extends RefCounted
## Legacy particles persist across rooms and update after End Step.
## Draw order is oldest first, after instances at the same depth.

const PS_SHAPE_RECTANGLE: int = 0
const PS_SHAPE_ELLIPSE: int = 1
const PS_SHAPE_DIAMOND: int = 2
const PS_SHAPE_LINE: int = 3
const PS_DISTR_LINEAR: int = 0
const PS_DISTR_GAUSSIAN: int = 1
const PS_DISTR_INVGAUSSIAN: int = 2

const _WIGGLE_PERIOD: float = 16.0


class GMPartType:
	var sprite: int = -1
	var animat: bool = false
	var stretch: bool = false
	var random_frame: bool = false
	var size_min: float = 1.0
	var size_max: float = 1.0
	var size_incr: float = 0.0
	var size_wiggle: float = 0.0
	var life_min: float = 100.0
	var life_max: float = 100.0
	var alpha: float = 1.0
	var colour: int = 0xFFFFFF
	var speed_min: float = 0.0
	var speed_max: float = 0.0
	var speed_incr: float = 0.0
	var speed_wiggle: float = 0.0
	var dir_min: float = 0.0
	var dir_max: float = 0.0
	var dir_incr: float = 0.0
	var dir_wiggle: float = 0.0


class GMParticle:
	var ptype: int = -1
	var x: float = 0.0
	var y: float = 0.0
	var age: float = 0.0
	var life: float = 100.0
	var speed: float = 0.0
	var direction: float = 0.0
	var size: float = 1.0
	var frame: float = 0.0
	var ran: float = 0.0


class GMEmitter:
	var xmin: float = 0.0
	var xmax: float = 0.0
	var ymin: float = 0.0
	var ymax: float = 0.0
	var shape: int = 0
	var distr: int = 0
	var ptype: int = -1
	var number: float = 0.0


class GMPartSystem:
	var depth: float = 0.0
	var automatic_update: bool = true
	var automatic_draw: bool = true
	var emitters: Array = []
	var particles: Array[GMParticle] = []



var _compatibility: GMCompatibility
var _sprites: Array[GMSprite]
var _draw_sprite: Callable

var _part_types: Array = []
var _part_systems: Array = []
var _free_types: Array[int] = []
var _free_systems: Array[int] = []
var _part_dirty: bool = false


func initialize(compatibility: GMCompatibility, draw_sprite: Callable) -> void:
	_compatibility = compatibility
	_sprites = compatibility.sprites
	_draw_sprite = draw_sprite


func _psys(ind: float) -> GMPartSystem:
	var i: int = int(ind)
	if i < 0 or i >= _part_systems.size():
		return null
	return _part_systems[i]


func _ptype(ind: float) -> GMPartType:
	var i: int = int(ind)
	if i < 0 or i >= _part_types.size():
		return null
	return _part_types[i]



func part_system_create() -> int:
	var idx: int
	if _free_systems.is_empty():
		idx = _part_systems.size()
		_part_systems.append(GMPartSystem.new())
	else:
		idx = _free_systems.pop_back()
		_part_systems[idx] = GMPartSystem.new()
	_part_dirty = true
	return idx


func part_system_exists(ind: float) -> bool:
	return _psys(ind) != null


func part_system_destroy(ind: float) -> void:
	var i: int = int(ind)
	if _psys(ind) != null:
		_part_systems[i] = null
		_free_systems.append(i)
		_part_dirty = true


func part_system_depth(ind: float, d: float) -> void:
	var ps: GMPartSystem = _psys(ind)
	if ps != null:
		ps.depth = d
		_part_dirty = true


func part_system_automatic_update(ind: float, on: Variant) -> void:
	var ps: GMPartSystem = _psys(ind)
	if ps != null:
		ps.automatic_update = _compatibility.truthy(on)


func part_system_automatic_draw(ind: float, on: Variant) -> void:
	var ps: GMPartSystem = _psys(ind)
	if ps != null:
		ps.automatic_draw = _compatibility.truthy(on)


func part_system_clear(ind: float) -> void:
	var ps: GMPartSystem = _psys(ind)
	if ps != null:
		ps.particles.clear()
		ps.emitters.clear()


func part_particles_clear(ind: float) -> void:
	var ps: GMPartSystem = _psys(ind)
	if ps != null:
		ps.particles.clear()


func part_particles_count(ind: float) -> float:
	var ps: GMPartSystem = _psys(ind)
	return float(ps.particles.size()) if ps != null else 0.0


func part_system_update(ind: float) -> void:
	var ps: GMPartSystem = _psys(ind)
	if ps != null:
		_part_update(ps)



func part_type_create() -> int:
	var idx: int
	if _free_types.is_empty():
		idx = _part_types.size()
		_part_types.append(GMPartType.new())
	else:
		idx = _free_types.pop_back()
		_part_types[idx] = GMPartType.new()
	return idx


func part_type_exists(ind: float) -> bool:
	return _ptype(ind) != null


func part_type_destroy(ind: float) -> void:
	var i: int = int(ind)
	if _ptype(ind) != null:
		_part_types[i] = null
		_free_types.append(i)


func part_type_sprite(ind: float, spr: int, animat: Variant, stretch: Variant, rand: Variant) -> void:
	var t: GMPartType = _ptype(ind)
	if t != null:
		t.sprite = spr
		t.animat = _compatibility.truthy(animat)
		t.stretch = _compatibility.truthy(stretch)
		t.random_frame = _compatibility.truthy(rand)


func part_type_size(ind: float, size_min: float, size_max: float, size_incr: float, size_wiggle: float) -> void:
	var t: GMPartType = _ptype(ind)
	if t != null:
		t.size_min = size_min
		t.size_max = size_max
		t.size_incr = size_incr
		t.size_wiggle = size_wiggle


func part_type_life(ind: float, life_min: float, life_max: float) -> void:
	var t: GMPartType = _ptype(ind)
	if t != null:
		t.life_min = life_min
		t.life_max = life_max


func part_type_alpha1(ind: float, a: float) -> void:
	var t: GMPartType = _ptype(ind)
	if t != null:
		t.alpha = a


func part_type_colour1(ind: float, col: int) -> void:
	var t: GMPartType = _ptype(ind)
	if t != null:
		t.colour = col


func part_type_color1(ind: float, col: int) -> void:
	part_type_colour1(ind, col)


func part_type_speed(ind: float, speed_min: float, speed_max: float, speed_incr: float, speed_wiggle: float) -> void:
	var t: GMPartType = _ptype(ind)
	if t != null:
		t.speed_min = speed_min
		t.speed_max = speed_max
		t.speed_incr = speed_incr
		t.speed_wiggle = speed_wiggle


func part_type_direction(ind: float, dir_min: float, dir_max: float, dir_incr: float, dir_wiggle: float) -> void:
	var t: GMPartType = _ptype(ind)
	if t != null:
		t.dir_min = dir_min
		t.dir_max = dir_max
		t.dir_incr = dir_incr
		t.dir_wiggle = dir_wiggle


# ---- emitter ----

func part_emitter_create(ps_ind: float) -> int:
	var ps: GMPartSystem = _psys(ps_ind)
	if ps == null:
		return -1
	ps.emitters.append(GMEmitter.new())
	return ps.emitters.size() - 1


func _emitter(ps_ind: float, ind: float) -> GMEmitter:
	var ps: GMPartSystem = _psys(ps_ind)
	if ps == null:
		return null
	var i: int = int(ind)
	if i < 0 or i >= ps.emitters.size():
		return null
	return ps.emitters[i]


func part_emitter_exists(ps_ind: float, ind: float) -> bool:
	return _emitter(ps_ind, ind) != null


func part_emitter_destroy(ps_ind: float, ind: float) -> void:
	if _emitter(ps_ind, ind) != null:
		_psys(ps_ind).emitters[int(ind)] = null


func part_emitter_destroy_all(ps_ind: float) -> void:
	var ps: GMPartSystem = _psys(ps_ind)
	if ps != null:
		ps.emitters.clear()


func part_emitter_region(ps_ind: float, ind: float, xmin: float, xmax: float, ymin: float, ymax: float, shape: int, distr: int) -> void:
	var em: GMEmitter = _emitter(ps_ind, ind)
	if em != null:
		em.xmin = xmin
		em.xmax = xmax
		em.ymin = ymin
		em.ymax = ymax
		em.shape = shape
		em.distr = distr


func part_emitter_stream(ps_ind: float, ind: float, ptype: float, number: float) -> void:
	var em: GMEmitter = _emitter(ps_ind, ind)
	if em != null:
		em.ptype = int(ptype)
		em.number = number


func part_emitter_burst(ps_ind: float, ind: float, ptype: float, number: float) -> void:
	var ps: GMPartSystem = _psys(ps_ind)
	var em: GMEmitter = _emitter(ps_ind, ind)
	if em != null:
		_part_burst(ps, em, int(ptype), number)


func part_particles_create(ps_ind: float, px: float, py: float, ptype: float, number: float) -> void:
	var ps: GMPartSystem = _psys(ps_ind)
	var t: GMPartType = _ptype(ptype)
	if ps == null or t == null:
		return
	for i: int in int(number):
		_part_spawn(ps, t, int(ptype), px, py)



func _part_spawn(ps: GMPartSystem, t: GMPartType, ti: int, px: float, py: float) -> void:
	var p: GMParticle = GMParticle.new()
	p.ptype = ti
	p.x = px
	p.y = py
	p.life = floorf(_compatibility.random_range(t.life_min, t.life_max))
	p.speed = _compatibility.random_range(t.speed_min, t.speed_max)
	p.direction = _compatibility.random_range(t.dir_min, t.dir_max)
	p.size = _compatibility.random_range(t.size_min, t.size_max)
	p.ran = _compatibility.random(1.0)
	if t.sprite >= 0 and t.random_frame:
		p.frame = floorf(_compatibility.random(float(_sprites[t.sprite].frames)))
	ps.particles.append(p)


func _part_burst(ps: GMPartSystem, em: GMEmitter, ti: int, number: float) -> void:
	var t: GMPartType = _ptype(ti)
	if ps == null or t == null:
		return
	var n: int = int(number)
	if number < 0.0:
		n = 1 if _compatibility.random(-number) < 1.0 else 0
	for i: int in n:
		var px: float = 0.0
		var py: float = 0.0
		match em.shape:
			PS_SHAPE_LINE:
				var r: float = _compatibility.random(1.0)
				px = em.xmin + r * (em.xmax - em.xmin)
				py = em.ymin + r * (em.ymax - em.ymin)
			PS_SHAPE_ELLIPSE:
				var a: float = _compatibility.random(TAU)
				var d: float = sqrt(_compatibility.random(1.0))
				px = (em.xmin + em.xmax) * 0.5 + cos(a) * d * (em.xmax - em.xmin) * 0.5
				py = (em.ymin + em.ymax) * 0.5 + sin(a) * d * (em.ymax - em.ymin) * 0.5
			_:
				px = em.xmin + _compatibility.random(1.0) * (em.xmax - em.xmin)
				py = em.ymin + _compatibility.random(1.0) * (em.ymax - em.ymin)
		_part_spawn(ps, t, ti, px, py)


func _wiggle(p: GMParticle, amount: float) -> float:
	if amount == 0.0:
		return 0.0
	return amount * sin(TAU * (p.age / _WIGGLE_PERIOD + p.ran))


func _part_update(ps: GMPartSystem) -> void:
	for em: Variant in ps.emitters:
		var e: GMEmitter = em
		if e != null and e.number != 0.0:
			_part_burst(ps, e, e.ptype, e.number)
	var keep: Array[GMParticle] = []
	for p: GMParticle in ps.particles:
		p.age += 1.0
		if p.age >= p.life:
			continue
		var t: GMPartType = _ptype(p.ptype)
		if t == null:
			continue
		p.speed = maxf(0.0, p.speed + t.speed_incr)
		p.direction += t.dir_incr
		var spd: float = p.speed + _wiggle(p, t.speed_wiggle)
		var dir: float = p.direction + _wiggle(p, t.dir_wiggle)
		p.x += _compatibility.lengthdir_x(spd, dir)
		p.y += _compatibility.lengthdir_y(spd, dir)
		p.size = maxf(0.0, p.size + t.size_incr)
		if t.animat and not t.stretch:
			p.frame += 1.0
		keep.append(p)
	ps.particles = keep


func update_all() -> void:
	for s: Variant in _part_systems:
		var ps: GMPartSystem = s
		if ps != null and ps.automatic_update:
			_part_update(ps)


func depths() -> Array[float]:
	var out: Array[float] = []
	for s: Variant in _part_systems:
		var ps: GMPartSystem = s
		if ps != null and not out.has(ps.depth):
			out.append(ps.depth)
	return out


func draw_at(d: float, draw_pixel: Callable) -> void:
	for s: Variant in _part_systems:
		var ps: GMPartSystem = s
		if ps == null or not ps.automatic_draw or ps.depth != d:
			continue
		for p: GMParticle in ps.particles:
			var t: GMPartType = _ptype(p.ptype)
			if t == null:
				continue
			var sz: float = p.size + _wiggle(p, t.size_wiggle)
			if t.sprite >= 0:
				var fr: float = p.frame
				if t.animat and t.stretch:
					fr = floorf(p.age / p.life * float(_sprites[t.sprite].frames))
				_draw_sprite.call(t.sprite, fr, p.x, p.y, sz, sz, 0.0, t.colour, t.alpha)
			else:
				var c: Color = _compatibility.gm_color(t.colour, t.alpha)
				draw_pixel.call(Rect2(floorf(p.x), floorf(p.y), maxf(1.0, sz), maxf(1.0, sz)), c)


func reset() -> void:
	_part_systems.clear()
	_part_types.clear()
	_free_systems.clear()
	_free_types.clear()
	_part_dirty = true


func take_depth_change() -> bool:
	var changed: bool = _part_dirty
	_part_dirty = false
	return changed


func dispose() -> void:
	reset()
	_compatibility = null
	_draw_sprite = Callable()
