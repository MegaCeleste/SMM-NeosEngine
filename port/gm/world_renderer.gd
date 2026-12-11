class_name WorldRenderer
extends RefCounted
## Records tick-driven world and GUI drawing commands.

const APPLICATION_SURFACE: int = -100
const VIEW_W: float = CameraState.VIEW_W
const VIEW_H: float = CameraState.VIEW_H
const OUTPUT_SCALE: float = 2.0
const BM_NORMAL: int = 0
const BM_ADD: int = 1
const BM_MAX: int = 2
const BM_SUBTRACT: int = 3
const _BLENDREPLACE_CODE: String = """shader_type canvas_item;
varying vec4 v_col;
void vertex() {
	v_col = COLOR;
}
void fragment() {
	COLOR = vec4(v_col.rgb, v_col.a * texture(TEXTURE, UV).a);
}
"""
const _PALETTE_TINT_CODE: String = """shader_type canvas_item;
uniform vec4 target_primary = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 target_secondary = vec4(1.0, 1.0, 1.0, 1.0);
uniform float swap_strength = 0.0;
void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	if (swap_strength > 0.001 && tex.a > 0.01) {
		if (tex.r > 0.42 && tex.r > tex.g * 1.35 && tex.r > tex.b * 1.35) {
			float lum = clamp(tex.r, 0.25, 1.0);
			vec3 swapped = target_primary.rgb * lum;
			tex.rgb = mix(tex.rgb, swapped, swap_strength);
		} else if (tex.b > 0.40 && tex.b > tex.r * 1.35 && tex.b > tex.g * 1.2) {
			float lum = clamp(tex.b, 0.25, 1.0);
			vec3 swapped = target_secondary.rgb * lum;
			tex.rgb = mix(tex.rgb, swapped, swap_strength);
		}
	}
	COLOR = tex;
}
"""
const _SHOCKWAVE: Shader = preload("res://gm/shaders/shd_shockwave.gdshader")
const _BLUR: Shader = preload("res://gm/shaders/Shader3.gdshader")
const _SHOCK_UNIFORMS: Array[StringName] = [
	&"time",
	&"mouse_pos",
	&"resolution",
	&"shock_amplitude",
	&"shock_refraction",
	&"shock_width",
]

var fonts: Array = []
var camera: CameraState = CameraState.new()
var dynamic_sprites: DynamicSprites = DynamicSprites.new()
var application_viewport: SubViewport = null
var application_width: float = VIEW_W
var application_height: float = VIEW_H
var gui_width: float = VIEW_W
var gui_height: float = VIEW_H
var output_rect: Rect2 = Rect2(0.0, 0.0, VIEW_W * OUTPUT_SCALE, VIEW_H * OUTPUT_SCALE)
var _compatibility: GMCompatibility
var _sprites: Array[GMSprite]
var _surface_masks: SurfaceMaskPass
var _shadows: SpriteShadowPass
var _app_surface_draw: bool = true
var _blend_enable: bool = true
var _surface_previous_ci: RID
var _draw_colour: int = GMCompatibility.c_white
var _draw_alpha: float = 1.0
var _draw_font: int = -1
var _draw_halign: int = GMCompatibility.fa_left
var _draw_valign: int = GMCompatibility.fa_top
var _circle_precision: int = 24
var _world_node: Node2D = null
var _gui_layer: CanvasLayer = null
var _gui_node: Node2D = null
var _ci_world: RID = RID()
var _ci_gui: RID = RID()
var _ci: RID = RID()
var _xf_set: bool = false
var _draw_inst: GMObject = null
var _draw_sprite_shadows: bool = false
var _ordered_world: bool = false
var _capture_sprite_anchor: bool = false
var _has_sprite_anchor: bool = false
var _sprite_anchor: Vector2 = Vector2.ZERO
var _app_node: Node2D = null
var _ci_app: RID = RID()
var _blend_mode: int = BM_NORMAL
var _mat_blend: Dictionary = {}
var _seg_pool: Array[RID] = []
var _seg_used: int = 0
var _ci_root: RID = RID()
var _shader_on: bool = false
var _shader_id: int = -1
var _shader_materials: Dictionary[int, ShaderMaterial] = {}
var _palette_tint_on: bool = false
var _palette_tint_material: ShaderMaterial = null
var _world_draw_order: int = 0


func initialize(
	parent: Node, compatibility: GMCompatibility, surface_masks: SurfaceMaskPass, shadows: SpriteShadowPass
) -> void:
	_compatibility = compatibility
	_surface_masks = surface_masks
	_shadows = shadows
	_sprites = compatibility.sprites
	dynamic_sprites.initialize(_sprites)
	RenderingServer.set_default_clear_color(Color.BLACK)
	application_viewport = SubViewport.new()
	application_viewport.name = "GMApplicationSurface"
	application_viewport.size = Vector2i(int(application_width), int(application_height))
	application_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	application_viewport.transparent_bg = false
	application_viewport.disable_3d = true
	application_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	parent.add_child(application_viewport)
	_world_node = Node2D.new()
	_world_node.name = "GMWorld"
	application_viewport.add_child(_world_node)
	_app_node = Node2D.new()
	_app_node.name = "GMAppSurface"
	parent.add_child(_app_node)
	_ci_app = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_ci_app, _app_node.get_canvas_item())
	_update_app_surface_quad()
	_gui_layer = CanvasLayer.new()
	_gui_layer.name = "GMGui"
	_gui_layer.layer = 10
	parent.add_child(_gui_layer)
	_gui_node = Node2D.new()
	_gui_layer.add_child(_gui_node)
	_ci_world = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_ci_world, _world_node.get_canvas_item())
	_ci_gui = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_ci_gui, _gui_node.get_canvas_item())
	_ci = _ci_world


func dispose() -> void:
	for segment: RID in _seg_pool:
		RenderingServer.free_rid(segment)
	_seg_pool.clear()
	dynamic_sprites.dispose()
	for node: Node in [application_viewport, _app_node, _gui_layer]:
		if is_instance_valid(node):
			node.queue_free()
	fonts.clear()
	_shader_materials.clear()
	_palette_tint_material = null
	_palette_tint_on = false
	_mat_blend.clear()
	_compatibility = null
	if _ci_world.is_valid():
		RenderingServer.free_rid(_ci_world)
	if _ci_gui.is_valid():
		RenderingServer.free_rid(_ci_gui)
	if _ci_app.is_valid():
		RenderingServer.free_rid(_ci_app)


func _set_app_surface_size(w: float, h: float) -> void:
	application_width = maxf(1.0, floorf(w))
	application_height = maxf(1.0, floorf(h))
	_update_app_surface_quad()


func apply_output_layout(rect: Rect2) -> void:
	output_rect = rect
	var output_size: Vector2 = rect.size
	var offset: Vector2 = rect.position
	if application_viewport != null:
		application_viewport.size = Vector2i(int(output_size.x), int(output_size.y))
	if _ci_app.is_valid():
		RenderingServer.canvas_item_set_transform(
			_ci_app, Transform2D(0.0, output_size / Vector2(VIEW_W * OUTPUT_SCALE, VIEW_H * OUTPUT_SCALE), 0.0, offset)
		)
	if _ci_gui.is_valid():
		RenderingServer.canvas_item_set_transform(
			_ci_gui, Transform2D(0.0, output_size / Vector2(gui_width, gui_height), 0.0, offset)
		)
	if _ci_world.is_valid():
		apply_world_transform(Vector2(camera.camera_get_view_x(0), camera.camera_get_view_y(0)))


func apply_world_transform(display_position: Vector2) -> void:
	var scale: Vector2 = Vector2(
		float(application_viewport.size.x) / camera.camera_get_view_width(0),
		float(application_viewport.size.y) / camera.camera_get_view_height(0)
	)
	RenderingServer.canvas_item_set_transform(_ci_world, Transform2D(0.0, scale, 0.0, -display_position * scale))
	_surface_masks.apply_camera_offset(display_position - Vector2(camera.camera_get_view_x(0), camera.camera_get_view_y(0)))


func _update_app_surface_quad() -> void:
	if not _ci_app.is_valid():
		return
	RenderingServer.canvas_item_clear(_ci_app)
	if _app_surface_draw:
		RenderingServer.canvas_item_add_texture_rect(
			_ci_app,
			Rect2(0.0, 0.0, VIEW_W * OUTPUT_SCALE, VIEW_H * OUTPUT_SCALE),
			application_viewport.get_texture().get_rid()
		)


func begin_world_draw() -> void:
	_shadows.clear_frame()
	_surface_masks.clear_camera_fixed()
	RenderingServer.canvas_item_clear(_ci_world)
	RenderingServer.canvas_item_clear(_ci_gui)
	apply_world_transform(Vector2(camera.camera_get_view_x(0), camera.camera_get_view_y(0)))
	RenderingServer.canvas_item_set_transform(
		_ci_gui, Transform2D(0.0, output_rect.size / Vector2(gui_width, gui_height), 0.0, output_rect.position)
	)
	_ci = _ci_world
	_xf_set = false
	for i: int in _seg_used:
		RenderingServer.canvas_item_clear(_seg_pool[i])
	_seg_used = 0
	_world_draw_order = 0
	_ci_root = _ci_world
	_shader_on = false
	if _ordered_world or _blend_mode != BM_NORMAL:
		_new_segment(_current_material())


func begin_gui_draw() -> void:
	_ci = _ci_gui
	_xf_set = false
	_ci_root = _ci_gui
	_shader_on = false
	if _blend_mode != BM_NORMAL:
		_new_segment(_current_material())


func reset_draw_transform() -> void:
	if _xf_set:
		RenderingServer.canvas_item_add_set_transform(_ci, Transform2D.IDENTITY)
		_xf_set = false



func draw_set_colour(col: int) -> void:
	_draw_colour = col


func draw_set_color(col: int) -> void:
	_draw_colour = col


func draw_get_colour() -> int:
	return _draw_colour


func draw_set_alpha(a: float) -> void:
	_draw_alpha = a


func draw_get_alpha() -> float:
	return _draw_alpha


func draw_set_font(font: int) -> void:
	_draw_font = font


func draw_set_halign(h: int) -> void:
	_draw_halign = h


func draw_set_valign(v: int) -> void:
	_draw_valign = v


func draw_set_circle_precision(p: float) -> void:
	_circle_precision = clampi(int(p), 4, 64)



func sprite_frame(s: GMSprite, subimg: float) -> int:
	if subimg < 0.0 and _draw_inst != null:
		subimg = _draw_inst.image_index
	var f: int = int(floorf(subimg)) % s.frames
	if f < 0:
		f += s.frames
	return f


func draw_sprite(spr: int, subimg: float, px: float, py: float) -> void:
	draw_sprite_ext(spr, subimg, px, py, 1.0, 1.0, 0.0, GMCompatibility.c_white, _draw_alpha)


func _draw_sprite_region(
	texture: RID, dest: Rect2, source: Rect2, color: Color, transform: Transform2D = Transform2D.IDENTITY
) -> void:
	var transformed: bool = transform != Transform2D.IDENTITY
	if not transformed:
		reset_draw_transform()
	if _draw_sprite_shadows and color.a > 0.0 and _can_draw_shadow():
		_shadows.draw_sprite(_ci_root, _ci_world, texture, dest, source, color.a, transform)
	if transformed:
		RenderingServer.canvas_item_add_set_transform(_ci, transform)
		_xf_set = true
	RenderingServer.canvas_item_add_texture_rect_region(_ci, dest, texture, source, color)


func draw_sprite_ext(
	spr: int, subimg: float, px: float, py: float, xs: float, ys: float, rot: float, col: int, alpha: float
) -> void:
	if not sprite_exists(spr):
		return
	if (
		_capture_sprite_anchor
		and not _has_sprite_anchor
		and _draw_inst != null
		and spr == _draw_inst.sprite_index
	):
		_sprite_anchor = Vector2(px, py)
		_has_sprite_anchor = true
	var s: GMSprite = _sprites[spr]
	var tex: Texture2D = s.texture()
	if tex == null:
		return
	var f: int = sprite_frame(s, subimg)
	var src: Rect2 = Rect2(f * s.width, 0.0, s.width, s.height)
	if xs == 1.0 and ys == 1.0 and rot == 0.0:
		_draw_sprite_region(
			tex.get_rid(), Rect2(px - s.xo, py - s.yo, s.width, s.height), src, _compatibility.gm_color(col, alpha)
		)
	else:
		var transform: Transform2D = Transform2D(-deg_to_rad(rot), Vector2(xs, ys), 0.0, Vector2(px, py))
		_draw_sprite_region(
			tex.get_rid(), Rect2(-s.xo, -s.yo, s.width, s.height), src, _compatibility.gm_color(col, alpha), transform
		)


func draw_sprite_part(
	spr: int, subimg: float, left: float, top: float, w: float, h: float, px: float, py: float
) -> void:
	draw_sprite_part_ext(spr, subimg, left, top, w, h, px, py, 1.0, 1.0, GMCompatibility.c_white, _draw_alpha)


func draw_sprite_part_ext(
	spr: int,
	subimg: float,
	left: float,
	top: float,
	w: float,
	h: float,
	px: float,
	py: float,
	xs: float,
	ys: float,
	col: int,
	alpha: float
) -> void:
	if not sprite_exists(spr):
		return
	var s: GMSprite = _sprites[spr]
	var tex: Texture2D = s.texture()
	if tex == null:
		return
	var f: int = sprite_frame(s, subimg)
	if left < 0.0:
		w += left
		px -= left * xs
		left = 0.0
	if top < 0.0:
		h += top
		py -= top * ys
		top = 0.0
	w = minf(w, s.width - left)
	h = minf(h, s.height - top)
	if w <= 0.0 or h <= 0.0:
		return
	var transform: Transform2D = Transform2D(0.0, Vector2(xs, ys), 0.0, Vector2(px, py))
	_draw_sprite_region(
		tex.get_rid(),
		Rect2(0.0, 0.0, w, h),
		Rect2(f * s.width + left, top, w, h),
		_compatibility.gm_color(col, alpha),
		transform
	)


func draw_sprite_stretched(spr: int, subimg: float, px: float, py: float, w: float, h: float) -> void:
	draw_sprite_stretched_ext(spr, subimg, px, py, w, h, GMCompatibility.c_white, _draw_alpha)


func draw_sprite_stretched_ext(
	spr: int, subimg: float, px: float, py: float, w: float, h: float, col: int, alpha: float
) -> void:
	if not sprite_exists(spr):
		return
	var s: GMSprite = _sprites[spr]
	var tex: Texture2D = s.texture()
	if tex == null:
		return
	var f: int = sprite_frame(s, subimg)
	_draw_sprite_region(
		tex.get_rid(),
		Rect2(px, py, w, h),
		Rect2(f * s.width, 0.0, s.width, s.height),
		_compatibility.gm_color(col, alpha)
	)


func sprite_get_width(spr: int) -> float:
	return float(_sprites[spr].width) if spr >= 0 else 0.0


func sprite_get_height(spr: int) -> float:
	return float(_sprites[spr].height) if spr >= 0 else 0.0


func sprite_get_xoffset(spr: int) -> float:
	return _sprites[spr].xo if spr >= 0 else 0.0


func sprite_get_yoffset(spr: int) -> float:
	return _sprites[spr].yo if spr >= 0 else 0.0


func sprite_get_number(spr: int) -> float:
	return float(_sprites[spr].frames) if spr >= 0 else 0.0


func sprite_get_bbox_left(spr: int) -> float:
	return float(_sprites[spr].bl) if spr >= 0 else 0.0


func sprite_get_bbox_right(spr: int) -> float:
	return float(_sprites[spr].br) if spr >= 0 else 0.0


func sprite_get_bbox_top(spr: int) -> float:
	return float(_sprites[spr].bt) if spr >= 0 else 0.0


func sprite_get_bbox_bottom(spr: int) -> float:
	return float(_sprites[spr].bb) if spr >= 0 else 0.0


func sprite_get_name(spr: int) -> String:
	return _sprites[spr].name if spr >= 0 and spr < _sprites.size() else "<undefined>"


func sprite_exists(spr: int) -> bool:
	return spr >= 0 and spr < _sprites.size() and _sprites[spr] != null



func draw_rectangle(x1: float, y1: float, x2: float, y2: float, outline: bool) -> void:
	draw_rectangle_colour(x1, y1, x2, y2, _draw_colour, _draw_colour, _draw_colour, _draw_colour, outline)


func draw_rectangle_colour(
	x1: float, y1: float, x2: float, y2: float, c1: int, _c2: int, _c3: int, _c4: int, outline: bool
) -> void:
	reset_draw_transform()
	var l: float = minf(x1, x2)
	var t: float = minf(y1, y2)
	var w: float = absf(x2 - x1) + 1.0
	var h: float = absf(y2 - y1) + 1.0
	var c: Color = _compatibility.gm_color(c1, _draw_alpha)
	if not outline:
		RenderingServer.canvas_item_add_rect(_ci, Rect2(l, t, w, h), c)
	else:
		RenderingServer.canvas_item_add_rect(_ci, Rect2(l, t, w, 1.0), c)
		RenderingServer.canvas_item_add_rect(_ci, Rect2(l, t + h - 1.0, w, 1.0), c)
		RenderingServer.canvas_item_add_rect(_ci, Rect2(l, t, 1.0, h), c)
		RenderingServer.canvas_item_add_rect(_ci, Rect2(l + w - 1.0, t, 1.0, h), c)


func draw_circle(px: float, py: float, r: float, outline: bool) -> void:
	draw_circle_colour(px, py, r, _draw_colour, _draw_colour, outline)


func draw_circle_colour(px: float, py: float, r: float, c1: int, _c2: int, outline: bool) -> void:
	if r == 0.0:
		return
	reset_draw_transform()
	var c: Color = _compatibility.gm_color(c1, _draw_alpha)
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in _circle_precision + 1:
		var a: float = TAU * float(i) / float(_circle_precision)
		pts.append(Vector2(px + cos(a) * r, py + sin(a) * r))
	if outline:
		RenderingServer.canvas_item_add_polyline(_ci, pts, PackedColorArray([c]), 1.0)
	else:
		pts.remove_at(pts.size() - 1)
		RenderingServer.canvas_item_add_polygon(_ci, pts, PackedColorArray([c]))


func draw_line(x1: float, y1: float, x2: float, y2: float) -> void:
	reset_draw_transform()
	RenderingServer.canvas_item_add_line(
		_ci, Vector2(x1, y1), Vector2(x2, y2), _compatibility.gm_color(_draw_colour, _draw_alpha), 1.0
	)


func draw_clear(col: int) -> void:
	draw_clear_alpha(col, 1.0)


func draw_clear_alpha(col: int, alpha: float) -> void:
	if _surface_masks.has_target():
		draw_solid_rect(Rect2(Vector2.ZERO, _surface_masks.target_size()), _compatibility.gm_color(col, alpha))
		return
	RenderingServer.canvas_item_add_set_transform(_ci, Transform2D.IDENTITY)
	_xf_set = false
	RenderingServer.canvas_item_add_rect(
		_ci, Rect2(-100000.0, -100000.0, 200000.0, 200000.0), _compatibility.gm_color(col, alpha)
	)



func font_add(
	file_name: String,
	size: float,
	_bold: Variant,
	_italic: Variant,
	_first: float,
	_last: float,
	latin_font: Font = null,
	latin_size: int = 0
) -> int:
	var path: String = "res://assets/fonts/" + file_name
	var font: Font = null
	if ResourceLoader.exists(path):
		font = load(path) as Font
	if font == null:
		push_warning("GM.font_add: 找不到字体 %s，用引擎默认字体" % path)
		font = ThemeDB.fallback_font
	fonts.append(
		{
			"kind": "ttf",
			"font": font,
			"size": int(roundf(size * 96.0 / 72.0)),
			"latin_font": latin_font,
			"latin_size": latin_size
		}
	)
	return fonts.size() - 1


func font_add_sprite_ext(spr: int, string_map: String, prop: Variant, sep: float) -> int:
	var m: Dictionary = {}
	for i: int in string_map.length():
		m[string_map[i]] = i
	fonts.append({"kind": "spr", "spr": spr, "map": m, "prop": bool(prop), "sep": sep})
	return fonts.size() - 1


func _font() -> Dictionary:
	if _draw_font >= 0 and _draw_font < fonts.size():
		return fonts[_draw_font]
	return {"kind": "ttf", "font": ThemeDB.fallback_font, "size": 12}


func _shape_latin_line(fd: Dictionary, line: String) -> TextLine:
	var latin_font: Font = fd.get("latin_font")
	if latin_font == null:
		return null
	var has_latin: bool = false
	for i: int in line.length():
		var code: int = line.unicode_at(i)
		if (code >= 65 and code <= 90) or (code >= 97 and code <= 122):
			has_latin = true
			break
	if not has_latin:
		return null
	var shaped: TextLine = TextLine.new()
	var start: int = 0
	var latin: bool = line.unicode_at(0) >= 32 and line.unicode_at(0) <= 126
	for i: int in range(1, line.length()):
		var code: int = line.unicode_at(i)
		var next_latin: bool = code >= 32 and code <= 126
		if next_latin != latin:
			shaped.add_string(
				line.substr(start, i - start),
				latin_font if latin else fd["font"],
				fd["latin_size"] if latin else fd["size"]
			)
			start = i
			latin = next_latin
	shaped.add_string(
		line.substr(start), latin_font if latin else fd["font"], fd["latin_size"] if latin else fd["size"]
	)
	return shaped


func _line_width(fd: Dictionary, line: String) -> float:
	if fd["kind"] == "ttf":
		return (fd["font"] as Font).get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fd["size"]).x
	var s: GMSprite = _sprites[fd["spr"]]
	return float(line.length()) * (float(s.width) + float(fd["sep"]))


func _line_height(fd: Dictionary) -> float:
	if fd["kind"] == "ttf":
		return (fd["font"] as Font).get_height(fd["size"])
	return float(_sprites[fd["spr"]].height)


func string_width(v: Variant) -> float:
	var fd: Dictionary = _font()
	var w: float = 0.0
	for line: String in _compatibility.string(v).split("\n"):
		var shaped: TextLine = _shape_latin_line(fd, line)
		w = maxf(w, shaped.get_size().x if shaped != null else _line_width(fd, line))
	return w


func string_height(v: Variant) -> float:
	return _line_height(_font()) * float(_compatibility.string(v).split("\n").size())


func draw_text(px: float, py: float, v: Variant) -> void:
	_draw_text_impl(px, py, _compatibility.string(v), 1.0, 1.0, 0.0, _draw_colour, _draw_alpha, -1.0)


func draw_text_colour(px: float, py: float, v: Variant, c1: int, _c2: int, _c3: int, _c4: int, alpha: float) -> void:
	_draw_text_impl(px, py, _compatibility.string(v), 1.0, 1.0, 0.0, c1, alpha, -1.0)


func draw_text_color(px: float, py: float, v: Variant, c1: int, c2: int, c3: int, c4: int, alpha: float) -> void:
	draw_text_colour(px, py, v, c1, c2, c3, c4, alpha)


func draw_text_transformed(px: float, py: float, v: Variant, xs: float, ys: float, angle: float) -> void:
	_draw_text_impl(px, py, _compatibility.string(v), xs, ys, angle, _draw_colour, _draw_alpha, -1.0)


func draw_text_ext_transformed_colour(
	px: float,
	py: float,
	v: Variant,
	sep: float,
	_w: float,
	xs: float,
	ys: float,
	angle: float,
	c1: int,
	_c2: int,
	_c3: int,
	_c4: int,
	alpha: float
) -> void:
	_draw_text_impl(px, py, _compatibility.string(v), xs, ys, angle, c1, alpha, sep)


func _draw_text_impl(
	px: float, py: float, text: String, xs: float, ys: float, angle: float, col: int, alpha: float, sep: float
) -> void:
	var fd: Dictionary = _font()
	var lines: PackedStringArray = text.split("\n")
	var lh: float = _line_height(fd) if sep < 0.0 else sep
	var total_h: float = lh * float(lines.size())
	var oy: float = 0.0
	if _draw_valign == GMCompatibility.fa_middle:
		oy = -total_h / 2.0
	elif _draw_valign == GMCompatibility.fa_bottom:
		oy = -total_h
	RenderingServer.canvas_item_add_set_transform(
		_ci, Transform2D(-deg_to_rad(angle), Vector2(xs, ys), 0.0, Vector2(px, py))
	)
	_xf_set = true
	var c: Color = _compatibility.gm_color(col, alpha)
	for li: int in lines.size():
		var line: String = lines[li]
		var shaped: TextLine = _shape_latin_line(fd, line)
		var lw: float = shaped.get_size().x if shaped != null else _line_width(fd, line)
		var ox: float = 0.0
		if _draw_halign == GMCompatibility.fa_center:
			ox = -lw / 2.0
		elif _draw_halign == GMCompatibility.fa_right:
			ox = -lw
		var ly: float = oy + lh * float(li)
		if fd["kind"] == "ttf":
			var font: Font = fd["font"]
			var baseline: float = ly + font.get_ascent(fd["size"])
			if shaped != null:
				shaped.draw(_ci, Vector2(ox, baseline - shaped.get_line_ascent()), c)
			else:
				font.draw_string(_ci, Vector2(ox, baseline), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fd["size"], c)
		else:
			var s: GMSprite = _sprites[fd["spr"]]
			var tex: Texture2D = s.texture()
			if tex == null:
				continue
			var adv: float = float(s.width) + float(fd["sep"])
			var m: Dictionary = fd["map"]
			for ci: int in line.length():
				var fr: Variant = m.get(line[ci])
				if fr != null:
					RenderingServer.canvas_item_add_texture_rect_region(
						_ci,
						Rect2(ox + adv * float(ci), ly, s.width, s.height),
						tex.get_rid(),
						Rect2(int(fr) * s.width, 0.0, s.width, s.height),
						c
					)



func display_set_gui_size(w: float, h: float) -> void:
	gui_width = w
	gui_height = h


func display_get_gui_width() -> float:
	return gui_width


func display_get_gui_height() -> float:
	return gui_height


func application_surface_draw_enable(on: Variant) -> void:
	_app_surface_draw = _compatibility.truthy(on)
	_update_app_surface_quad()


func surface_resize(surf: float, w: float, h: float) -> void:
	if int(surf) != APPLICATION_SURFACE:
		push_warning("GM.surface_resize：only supports the application surface")
		return
	_set_app_surface_size(w, h)


func gpu_set_blendenable(on: Variant) -> void:
	_blend_enable = _compatibility.truthy(on)


func gpu_get_blendenable() -> bool:
	return _blend_enable


func gpu_set_blendmode(mode: float) -> void:
	var m: int = int(mode)
	if m == _blend_mode:
		return
	_blend_mode = m
	if _surface_masks.has_target():
		_bind_mask_segment()
	else:
		_new_segment(_current_material())


func gpu_get_blendmode() -> int:
	return _blend_mode


func _current_material() -> RID:
	if _blend_mode != BM_NORMAL:
		if not _mat_blend.has(_blend_mode):
			var cm: CanvasItemMaterial = CanvasItemMaterial.new()
			cm.blend_mode = (
				CanvasItemMaterial.BLEND_MODE_SUB if _blend_mode == BM_SUBTRACT else CanvasItemMaterial.BLEND_MODE_ADD
			)
			_mat_blend[_blend_mode] = cm
		return (_mat_blend[_blend_mode] as CanvasItemMaterial).get_rid()
	if _shader_on:
		return _shader_materials[_shader_id].get_rid()
	if _palette_tint_on and _palette_tint_material != null:
		return _palette_tint_material.get_rid()
	return RID()


func _new_segment(material: RID) -> void:
	if not _ci_root.is_valid():
		return
	if _seg_used == _seg_pool.size():
		_seg_pool.append(RenderingServer.canvas_item_create())
	var seg: RID = _seg_pool[_seg_used]
	_seg_used += 1
	RenderingServer.canvas_item_set_parent(seg, _ci_root)
	RenderingServer.canvas_item_set_draw_index(
		seg, _next_world_draw_order() if _ordered_world and _ci_root == _ci_world else _seg_used
	)
	RenderingServer.canvas_item_set_material(seg, material)
	_ci = seg
	_xf_set = false


func _next_world_draw_order() -> int:
	_world_draw_order += 1
	return _world_draw_order


func shader_get_uniform(sh: float, uniform: String) -> int:
	return _SHOCK_UNIFORMS.find(StringName(uniform)) if int(sh) == A.shd_shockwave else -1


func shader_set(sh: float) -> void:
	var id: int = int(sh)
	if not shader_is_compiled(sh):
		return
	if not _shader_materials.has(id):
		var material: ShaderMaterial = ShaderMaterial.new()
		match id:
			A.sha_blendreplace:
				var shader: Shader = Shader.new()
				shader.code = _BLENDREPLACE_CODE
				material.shader = shader
			A.shd_shockwave:
				material.shader = _SHOCKWAVE
			A.Shader3:
				material.shader = _BLUR
		_shader_materials[id] = material
	_shader_id = id
	_shader_on = true
	_new_segment(_current_material())


func shader_reset() -> void:
	if _shader_on:
		_shader_on = false
		_new_segment(_current_material())


func set_palette_tint(primary: Color, secondary: Color, strength: float) -> void:
	if strength <= 0.001:
		reset_palette_tint()
		return
	if _palette_tint_material == null:
		var shader: Shader = Shader.new()
		shader.code = _PALETTE_TINT_CODE
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = shader
		_palette_tint_material = material
	_palette_tint_material.set_shader_parameter(&"target_primary", primary)
	_palette_tint_material.set_shader_parameter(&"target_secondary", secondary)
	_palette_tint_material.set_shader_parameter(&"swap_strength", clampf(strength, 0.0, 1.0))
	_palette_tint_on = true
	_new_segment(_current_material())


func reset_palette_tint() -> void:
	if _palette_tint_on:
		_palette_tint_on = false
		_new_segment(_current_material())


func shader_set_uniform_f(handle: float, values: Array) -> void:
	var index: int = int(handle)
	if not _shader_on or _shader_id != A.shd_shockwave or index < 0 or index >= _SHOCK_UNIFORMS.size():
		return
	var uniform: StringName = _SHOCK_UNIFORMS[index]
	if values.size() == 2:
		_shader_materials[_shader_id].set_shader_parameter(uniform, Vector2(float(values[0]), float(values[1])))
	elif values.size() == 1:
		_shader_materials[_shader_id].set_shader_parameter(uniform, float(values[0]))


func shader_is_compiled(sh: float) -> bool:
	return int(sh) in [A.sha_blendreplace, A.shd_shockwave, A.Shader3]


func draw_solid_rect(rect: Rect2, color: Color) -> void:
	reset_draw_transform()
	RenderingServer.canvas_item_add_rect(_ci, rect, color)


func draw_texture_region(texture: RID, destination: Rect2, source: Rect2, color: Color) -> void:
	reset_draw_transform()
	RenderingServer.canvas_item_add_texture_rect_region(_ci, destination, texture, source, color)


func draw_instance(instance: GMObject) -> void:
	_draw_inst = instance


func set_sprite_shadows(enabled: bool) -> void:
	_draw_sprite_shadows = enabled


func set_ordered_world(enabled: bool) -> void:
	_ordered_world = enabled


func is_ordered_world() -> bool:
	return _ordered_world


func begin_sprite_shadow_pass() -> void:
	reset_draw_transform()
	_shadows.begin_pass(_ci_world, _next_world_draw_order())
	_new_segment(_current_material())


func set_sprite_shadow_offset(source: RID, transform: Transform2D) -> void:
	_shadows.set_offset(source, transform)


func _can_draw_shadow() -> bool:
	return (
		not _surface_masks.has_target()
		and _blend_enable
		and _blend_mode == BM_NORMAL
		and (not _shader_on or _shader_id == A.sha_blendreplace)
	)


func create_world_item() -> RID:
	var item: RID = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(item, _ci_world)
	return item


func begin_world_item(item: RID) -> void:
	reset_draw_transform()
	_ci = item
	RenderingServer.canvas_item_set_draw_index(item, _next_world_draw_order())
	_ci_root = item
	if _shader_on or _blend_mode != BM_NORMAL:
		_new_segment(_current_material())


func end_world_item() -> void:
	reset_draw_transform()
	_ci_root = _ci_world
	_new_segment(_current_material())


func begin_anchor_capture() -> void:
	_capture_sprite_anchor = true
	_has_sprite_anchor = false


func end_anchor_capture() -> void:
	_capture_sprite_anchor = false


func captured_anchor() -> Variant:
	return _sprite_anchor if _has_sprite_anchor else null


func surface_create(w: float, h: float) -> int:
	return _surface_masks.create_surface(application_viewport, w, h)


func surface_get_width(surf: float) -> float:
	return application_width if int(surf) == APPLICATION_SURFACE else _surface_masks.size_of(int(surf)).x


func surface_get_height(surf: float) -> float:
	return application_height if int(surf) == APPLICATION_SURFACE else _surface_masks.size_of(int(surf)).y


func surface_exists(surf: float) -> bool:
	return int(surf) == APPLICATION_SURFACE or _surface_masks.has_surface(int(surf))


func surface_free(surf: float) -> void:
	if _surface_masks.is_current(int(surf)):
		surface_reset_target()
	_surface_masks.free_surface(int(surf))


func clear_surfaces() -> void:
	surface_reset_target()
	_surface_masks.clear_surfaces()


func surface_set_target(surf: float) -> void:
	if not _surface_masks.begin_target(int(surf)):
		return
	reset_draw_transform()
	_surface_previous_ci = _ci
	_bind_mask_segment()


func surface_reset_target() -> void:
	if not _surface_masks.has_target():
		return
	_surface_masks.end_target()
	_ci = _surface_previous_ci
	_xf_set = false


func has_surface_target() -> bool:
	return _surface_masks.has_target()


func _bind_mask_segment() -> void:
	_ci = _surface_masks.next_segment(_blend_mode == BM_SUBTRACT)
	_xf_set = false


func draw_surface_stretched(surf: float, px: float, py: float, w: float, h: float) -> void:
	draw_surface_stretched_ext(surf, px, py, w, h, GMCompatibility.c_white, _draw_alpha)


func draw_surface_stretched_ext(surf: float, px: float, py: float, w: float, h: float, col: int, alpha: float) -> void:
	var rect: Rect2 = Rect2(px, py, w, h)
	if _surface_masks.has_target():
		return
	var color: Color = _compatibility.gm_color(col, alpha)
	if int(surf) == APPLICATION_SURFACE:
		if _ci_root == _ci_gui:
			reset_draw_transform()
			RenderingServer.canvas_item_add_texture_rect(
				_ci, rect, application_viewport.get_texture().get_rid(), false, color
			)
		return
	if not _surface_masks.has_surface(int(surf)):
		return
	_new_segment(_surface_masks.composite_material(_blend_mode == BM_SUBTRACT))
	_surface_masks.draw_surface(int(surf), _ci, rect, color, _ci_root == _ci_world)
	_new_segment(_current_material())


func draw_surface(surf: float, px: float, py: float) -> void:
	draw_surface_stretched(surf, px, py, surface_get_width(surf), surface_get_height(surf))


func sprite_create_from_surface(
	surf: float, px: float, py: float, w: float, h: float, _removeback: Variant, _smooth: Variant, xo: float, yo: float
) -> int:
	if int(surf) != APPLICATION_SURFACE:
		push_warning("GM.sprite_create_from_surface only supports the application surface")
		return -1
	var size: Vector2i = Vector2i(int(application_width), int(application_height))
	return dynamic_sprites.capture(application_viewport, size, Rect2i(int(px), int(py), int(w), int(h)), xo, yo)
