class_name LevelHud
extends RefCounted
## Draws the classic and NSMBU HUD against the logical camera.


static func draw_classic(level: LevelManager) -> void:
	var view: Vector2 = _view_origin()
	level.s_pink_coins = Scr.scr_pink_coins(level)
	match G.apariencia:
		Scr.SMB:
			GM.draw_set_font(G.wdigits_SMB)
		Scr.SMB3:
			GM.draw_set_font(G.wdigits_SMB3)
		Scr.SMW:
			GM.draw_set_font(G.wdigits)
		Scr.SMB2:
			GM.draw_set_font(G.session.smb2_digits_font)
	GM.draw_set_colour(GM.c_white)
	GM.draw_set_alpha(1.0)
	if G.dsm == 0.0:
		GM.draw_sprite_ext(A.spr_coinhud, G.apariencia, view.x + 15.0, view.y + 11.0, 1.0, 1.0, 0.0, GM.c_white, 1.0)
		GM.draw_text(view.x + 32.0, view.y + 11.0, _digits(level, G.coins, 2.0))
		if G.apariencia == Scr.SMB3:
			GM.draw_sprite(A.spr_pmeter, level.pmeter, view.x + 15.0, view.y + 26.0)
	else:
		GM.draw_text(view.x + 36.0, view.y + 11.0, _digits(level, G.lives, 2.0))
		GM.draw_sprite_ext(
			Scr.scr_cont_lives(level), G.liveleves, view.x + 53.0, view.y + 4.0, 1.0, 1.0, 0.0, GM.c_white, 1.0
		)
		GM.draw_text(view.x + 36.0, view.y + 25.0, _digits(level, G.coins, 2.0))
		if G.apariencia == Scr.SMB3:
			GM.draw_sprite(A.spr_pmeter, level.pmeter, view.x + 15.0, view.y + 40.0)
	if G.condiciones == 1.0 and level.editor == 0.0:
		if G.dsm == 0.0:
			GM.draw_sprite(A.spr_cond_hud, G.condiciones_count, view.x + 58.0, view.y + 6.0)
		else:
			GM.draw_sprite(A.spr_cond_hud, G.condiciones_count, view.x + 108.0, view.y + 6.0)
	GM.draw_text(view.x + 257.0, view.y + 11.0, _digits(level, G.session.score, 9.0))
	GM.draw_sprite_ext(A.spr_timehud, G.apariencia, view.x + 337.0, view.y + 11.0, 1.0, 1.0, 0.0, GM.c_white, 1.0)
	GM.draw_text(view.x + 346.0, view.y + 11.0, _digits(level, G.timer, 3.0))
	if G.pink_coins_total != 0.0 and level.pink_coins_draw == 1.0:
		GM.draw_sprite_ext(
			level.s_pink_coins, G.pink_coins, view.x + 235.0, view.y + 22.0, 1.0, 1.0, 0.0, GM.c_white, 1.0
		)
	GM.draw_set_alpha(1.0)


static func draw_nsmbu(level: LevelManager) -> void:
	var view: Vector2 = _view_origin()
	level.s_pink_coins = Scr.scr_pink_coins(level)
	GM.draw_set_font(G.wdigits_NSMBU)
	GM.draw_set_colour(GM.c_white)
	GM.draw_set_alpha(1.0)
	if G.dsm == 0.0:
		GM.draw_sprite_ext(A.spr_NSMBU_coinhud, 0.0, view.x + 13.0, view.y + 10.0, 0.5, 0.5, 0.0, GM.c_white, 1.0)
		GM.draw_text_transformed(
			view.x + 29.0, view.y + 12.0, _digits(level, G.coins, 2.0), 0.5, 0.5, 0.0
		)
	else:
		GM.draw_text_transformed(
			view.x + 29.0, view.y + 9.0, _digits(level, G.lives, 2.0), 0.5, 0.5, 0.0
		)
		GM.draw_sprite_ext(
			A.spr_NSMBU_cont_lives, G.liveleves, view.x + 47.0, view.y + 7.5, 0.5, 0.5, 0.0, GM.c_white, 1.0
		)
		GM.draw_sprite_ext(A.spr_NSMBU_coinhud, 0.0, view.x + 13.0, view.y + 22.0, 0.5, 0.5, 0.0, GM.c_white, 1.0)
		GM.draw_text_transformed(
			view.x + 29.0, view.y + 25.0, _digits(level, G.coins, 2.0), 0.5, 0.5, 0.0
		)
	if G.condiciones == 1.0 and level.editor == 0.0:
		if G.dsm == 0.0:
			GM.draw_sprite(A.spr_cond_hud, G.condiciones_count, view.x + 58.0, view.y + 6.0)
		else:
			GM.draw_sprite(A.spr_cond_hud, G.condiciones_count, view.x + 108.0, view.y + 6.0)
	GM.draw_set_font(G.wdigits_NSMBU_points)
	GM.draw_text_transformed(
		view.x + 266.0, view.y + 10.0, _digits(level, G.session.score, 9.0), 0.5, 0.5, 0.0
	)
	GM.draw_set_font(G.wdigits_NSMBU)
	GM.draw_sprite_ext(A.spr_NSMBU_timehud, G.apariencia, view.x + 338.0, view.y + 10.0, 0.5, 0.5, 0.0, GM.c_white, 1.0)
	GM.draw_text_transformed(
		view.x + 348.0, view.y + 10.0, _digits(level, G.timer, 3.0), 0.5, 0.5, 0.0
	)
	if G.pink_coins_total != 0.0 and level.pink_coins_draw == 1.0:
		GM.draw_sprite_ext(
			level.s_pink_coins, G.pink_coins, view.x + 240.0, view.y + 24.0, 0.5, 0.5, 0.0, GM.c_white, 1.0
		)
	GM.draw_set_alpha(1.0)


static func _view_origin() -> Vector2:
	var camera: int = GM.view_get_camera(0)
	return Vector2(GM.camera_get_view_x(camera), GM.camera_get_view_y(camera))


static func _digits(level: LevelManager, number: float, count: float) -> String:
	return GM.string_hash_to_newline(Scr.string_add_zeros(level, number, count))
