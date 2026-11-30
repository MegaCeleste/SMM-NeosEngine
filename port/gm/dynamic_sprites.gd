class_name DynamicSprites
extends RefCounted
## Owns dynamic sprite assets captured from the application viewport.

var _sprites: Array[GMSprite]
var _dynamic_sprites: Dictionary[int, bool] = {}
var _dyn_sprite_count: int = 0


func initialize(sprites: Array[GMSprite]) -> void:
	_sprites = sprites


func capture(viewport: SubViewport, size: Vector2i, region: Rect2i, xo: float, yo: float) -> int:
	var iw: int = maxi(region.size.x, 1)
	var ih: int = maxi(region.size.y, 1)
	var img: Image = null
	if DisplayServer.get_name() != "headless":
		img = viewport.get_texture().get_image()
	if img == null or img.is_empty():
		img = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		img.fill(Color.BLACK)
	if img.get_width() != size.x or img.get_height() != size.y:
		img.resize(size.x, size.y, Image.INTERPOLATE_NEAREST)
	var out: Image = Image.create_empty(iw, ih, false, img.get_format())
	out.blit_rect(img, Rect2i(region.position, Vector2i(iw, ih)), Vector2i.ZERO)
	return add_dynamic_sprite(out, xo, yo)


func add_dynamic_sprite(img: Image, xo: float, yo: float) -> int:
	var s: GMSprite = GMSprite.new()
	s.index = _sprites.size()
	_dyn_sprite_count += 1
	s.name = "__dynamic_%d" % _dyn_sprite_count
	s.frames = 1
	s.width = img.get_width()
	s.height = img.get_height()
	s.xo = xo
	s.yo = yo
	s.bl = 0
	s.bt = 0
	s.br = s.width - 1
	s.bb = s.height - 1
	s.kind = 1
	s.colcheck = GMSprite.COL_AABB
	s.tick_speed = 1.0
	s.set_texture(ImageTexture.create_from_image(img))
	var ex: float = maxf(s.xo, float(s.width) - s.xo)
	var ey: float = maxf(s.yo, float(s.height) - s.yo)
	s.cull_r = sqrt(ex * ex + ey * ey) + 1.0
	_sprites.append(s)
	_dynamic_sprites[s.index] = true
	return s.index


func sprite_delete(spr: float) -> void:
	var i: int = int(spr)
	if i < 0 or i >= _sprites.size() or _sprites[i] == null:
		return
	if not _sprites[i].name.begins_with("__dynamic_"):
		push_warning("GM.sprite_delete: %s is not a dynamic sprite" % _sprites[i].name)
		return
	_sprites[i] = null
	_dynamic_sprites.erase(i)


func dispose() -> void:
	for sprite_id: int in _dynamic_sprites:
		_sprites[sprite_id] = null
	_dynamic_sprites.clear()
