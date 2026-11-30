extends Node
## Real-renderer check for half-pixel detail through the application surface.


func _ready() -> void:
	GM.auto_tick = false
	GM.surface_resize(GM.application_surface, 768.0, 432.0)
	GM.display_set_gui_size(384.0, 216.0)
	if OS.get_cmdline_user_args().has("fullscreen"):
		await _check_fullscreen()
		return
	for i: int in 4:
		GM.renderer.begin_world_draw()
		GM.draw_set_color(GM.c_white)
		GM.draw_rectangle(0.5, 0.0, 1.0, 1.0, false)
		GM.renderer.begin_gui_draw()
		GM.draw_surface_stretched(GM.application_surface, 0.0, 0.0, 384.0, 216.0)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	var left: Color = image.get_pixel(0, 0)
	var next: Color = image.get_pixel(1, 0)
	var passed: bool = image.get_size() == Vector2i(768, 432) and left.r < 0.1 and next.r > 0.9
	print("OUTPUT_DETAIL size=%s left=%s next=%s pass=%s" % [image.get_size(), left, next, passed])
	get_tree().quit(0 if passed else 1)


func _check_fullscreen() -> void:
	GM.window_set_fullscreen(true)
	for frame: int in 4:
		await get_tree().process_frame
		GM.renderer.begin_world_draw()
		GM.draw_set_color(GM.c_white)
		GM.draw_rectangle(0.0, 0.0, GM.VIEW_W, GM.VIEW_H, false)
		GM.renderer.begin_gui_draw()
		GM.draw_surface_stretched(GM.application_surface, 0.0, 0.0, GM.VIEW_W, GM.VIEW_H)
		await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	var window_size: Vector2 = Vector2(image.get_size())
	var rect: Rect2 = GM.output_rect()
	var expected: Rect2 = GM.presentation.output_rect_for_size(window_size, false)
	var filled: bool = image.get_pixelv(Vector2i(rect.get_center())) == Color.WHITE
	var letterbox: bool = rect.position == Vector2.ZERO or image.get_pixel(0, 0) == Color.BLACK
	var passed: bool = GM.window_get_fullscreen() and rect == expected and filled and letterbox
	print("OUTPUT_FULLSCREEN size=%s rect=%s pass=%s" % [window_size, rect, passed])
	get_tree().quit(0 if passed else 1)
