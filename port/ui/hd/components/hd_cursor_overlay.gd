class_name HdCursorOverlay
extends CanvasLayer
## Renders the editor/menu pointer strictly above all HD and modal UI layers.
## Currently renders the original pixel glove/eraser GMSprites; custom SVG textures can be swapped in here later.

const PLAYER_SPRITES: Array[int] = [
	A.spr_cursor_mario,
	A.spr_cursor_luigi,
	A.spr_cursor_toad,
	A.spr_cursor_toadette,
]

var _view: _CursorCanvas
var _active: bool = false
var _is_eraser: bool = false
var _is_pressed_pose: bool = false
var _sprite_id: int = A.spr_cursor_mario
var _frame_index: int = 0
var _pointer_pos: Vector2 = Vector2.ZERO
var _had_cursor_in_editor: bool = false


func _ready() -> void:
	layer = 100
	_view = _CursorCanvas.new()
	_view.name = "CursorCanvas"
	_view.owner_overlay = self
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.hide()
	add_child(_view)


func is_cursor_active() -> bool:
	return _active


func cursor_mode() -> String:
	if _is_eraser:
		return "eraser"
	if _is_pressed_pose:
		return "grab"
	return "hand"


func _process(_delta: float) -> void:
	var desktop_hd: bool = NativeUI.uses_native_ui() and not OS.has_feature("android")
	var legacy: GMObject = GM.instance_find(A.obj_cursor, 0) if GM.instance_exists(A.obj_cursor) else null
	if GM.room != A.rm_editor:
		_had_cursor_in_editor = false
	elif legacy != null:
		_had_cursor_in_editor = true

	_active = desktop_hd and (legacy != null or (_had_cursor_in_editor and GM.room == A.rm_editor))
	_view.visible = _active
	if not _active:
		return

	if legacy != null:
		_sprite_id = int(legacy.cursor)
		_frame_index = int(floor(legacy.i_index))
		_is_eraser = G.cursor == 2.0
		_is_pressed_pose = legacy.i_index >= 0.5 or G.cursor == 1.0
	else:
		_sprite_id = PLAYER_SPRITES[clampi(int(G.jugador), 0, PLAYER_SPRITES.size() - 1)]
		_frame_index = 0
		_is_eraser = false
		_is_pressed_pose = false

	var vp: Viewport = get_viewport()
	if vp != null:
		_pointer_pos = vp.get_mouse_position()
	_view.queue_redraw()


class _CursorCanvas extends Control:
	var owner_overlay: HdCursorOverlay = null

	func _draw() -> void:
		if owner_overlay == null or not owner_overlay._active:
			return
		var sprite_id: int = owner_overlay._sprite_id
		if not GM.sprite_exists(sprite_id):
			return
		var sprite: GMSprite = GM.sprites[sprite_id]
		if sprite == null or sprite.width <= 0 or sprite.height <= 0:
			return
		var tex: Texture2D = sprite.texture()
		if tex == null:
			return

		var canvas: Rect2 = HdUiFonts.canvas_rect(self)
		var pixel_scale: float = minf(canvas.size.x / 384.0, canvas.size.y / 216.0)
		var frame_idx: int = clampi(owner_overlay._frame_index, 0, maxi(0, sprite.frames - 1))
		var src_rect: Rect2 = Rect2(
			float(frame_idx * sprite.width), 0.0, float(sprite.width), float(sprite.height)
		)
		var dst_pos: Vector2 = owner_overlay._pointer_pos - Vector2(sprite.xo + 1.0, sprite.yo + 1.0) * pixel_scale
		var dst_size: Vector2 = Vector2(float(sprite.width), float(sprite.height)) * pixel_scale
		draw_texture_rect_region(tex, Rect2(dst_pos, dst_size), src_rect)
