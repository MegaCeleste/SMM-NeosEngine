extends GMObject

const QuickCard = preload("res://objects/editor/obj_card_item.gd")
const QUICK_BAR_SIZE: int = 12

var obj = null
var value: float = 0.0
var disabled: float = 0.0
var active: float = 0.0
var draw_hover: float = 0.0
var custom_entity_id: StringName = &""
var custom_sprite: int = -1


# from objects/obj_card_circle/Create_0.gml
func _create() -> void:
	match G.apariencia:
		Scr.SMB:
			sprite_index = A.spr_cards_SMB
		Scr.SMB3:
			sprite_index = A.spr_cards_SMB3
		Scr.SMW:
			sprite_index = A.spr_cards_SMW
		Scr.NSMBU:
			sprite_index = A.spr_cards_NSMBU
		Scr.SMB2:
			sprite_index = A.spr_cards_SMB2
	image_speed = 0.0
	image_index = 0.0
	obj = A.obj_ground
	value = 0.0
	disabled = 0.0
	active = 0.0
	if GM.instance_find(A.obj_panel_circle, 0).type == 0.0:
		draw_hover = A.spr_panel_circle_superfiies
	elif GM.instance_find(A.obj_panel_circle, 0).type == 1.0:
		draw_hover = A.spr_panel_circle_objetos
	elif GM.instance_find(A.obj_panel_circle, 0).type == 2.0:
		if GM.instance_find(A.obj_panel_circle, 0).sprite_index == A.spr_panel_circle_7:
			draw_hover = A.spr_panel_circle_enemigos2
		else:
			draw_hover = A.spr_panel_circle_enemigos
	elif GM.instance_find(A.obj_panel_circle, 0).type == 3.0:
		if GM.instance_find(A.obj_panel_circle, 0).sprite_index == A.spr_panel_circle_7:
			draw_hover = A.spr_panel_circle_artilugios2
		else:
			draw_hover = A.spr_panel_circle_artilugios


# from objects/obj_card_circle/Other_10.gml
func _user_0() -> void:
	GM.audio_stop_sound(A.snd_circle_1)
	GM.audio_stop_sound(A.snd_circle_2)
	GM.audio_stop_sound(A.snd_circle_3)
	GM.audio_stop_sound(A.snd_circle_4)
	GM.audio_stop_sound(A.snd_circle_5)
	GM.audio_stop_sound(A.snd_circle_6)
	GM.audio_stop_sound(A.snd_circle_7)
	GM.audio_stop_sound(A.snd_circle_8)
	if value == 0.0:
		GM.audio_play_sound(A.snd_circle_1, 0.0, false)
	elif value == 1.0:
		GM.audio_play_sound(A.snd_circle_2, 0.0, false)
	elif value == 2.0:
		GM.audio_play_sound(A.snd_circle_3, 0.0, false)
	elif value == 3.0:
		GM.audio_play_sound(A.snd_circle_4, 0.0, false)
	elif value == 4.0:
		GM.audio_play_sound(A.snd_circle_5, 0.0, false)
	elif value == 5.0:
		GM.audio_play_sound(A.snd_circle_6, 0.0, false)
	elif value == 6.0:
		GM.audio_play_sound(A.snd_circle_7, 0.0, false)
	elif value == 7.0 or value == 8.0 or value == 9.0:
		GM.audio_play_sound(A.snd_circle_8, 0.0, false)


# from objects/obj_card_circle/Draw_0.gml
func _gm_draw() -> void:
	if NativeUI.has_hd_room_overlay(A.rm_editor):
		return
	if active == 1.0 and disabled == 0.0:
		GM.draw_sprite(draw_hover, value, GM.instance_find(A.obj_panel_circle, 0).x, GM.instance_find(A.obj_panel_circle, 0).y)
	if custom_entity_id.is_empty():
		draw_self()
	else:
		EditorPalettePages.draw_card_icon(custom_sprite, x, y)
	if disabled == 1.0:
		GM.draw_sprite(A.spr_card_circle_disabled, 0.0, x, (y + 6.0))


# from objects/obj_card_circle/Mouse_4.gml
func _mouse_4() -> void:
	var level: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
	if level == null or level.editor != 1.0 or disabled != 0.0:
		GM.audio_play_sound(A.snd_wrong, 0.0, false)
		return
	var quick_bar: Array[QuickCard] = []
	quick_bar.resize(QUICK_BAR_SIZE)
	var existing: QuickCard = null
	for instance: GMObject in GM.with_list(A.obj_card_item):
		var card: QuickCard = instance as QuickCard
		quick_bar[int(card.value)] = card
		if card.obj == obj and card.custom_entity_id == custom_entity_id:
			existing = card
	if existing != null and custom_entity_id.is_empty():
		GM.audio_play_sound(A.snd_wrong, 0.0, false)
		return
	var selected: QuickCard = existing
	if selected == null:
		for index: int in QUICK_BAR_SIZE - 1:
			var target: QuickCard = quick_bar[index]
			var next: QuickCard = quick_bar[index + 1]
			target.obj = next.obj
			target.obj_draw = next.obj_draw
			target.bg_color = next.bg_color
			target.custom_entity_id = next.custom_entity_id
			target.custom_sprite = next.custom_sprite
		selected = quick_bar.back()
		selected.obj = obj
		selected.obj_draw = image_index
		selected.bg_color = GM.instance_find(A.obj_panel_circle, 0).type
		selected.custom_entity_id = custom_entity_id
		selected.custom_sprite = custom_sprite
	for card: QuickCard in quick_bar:
		card.active = 0.0
	var pink_coin_limit: bool = obj == A.obj_pink_coin and GM.instance_number(A.obj_pink_coin) == 5
	if not pink_coin_limit and obj != A.obj_angrysun:
		selected.active = 1.0
	if not custom_entity_id.is_empty():
		selected.select_brush()
	elif not G.editor.selected_entity_id.is_empty():
		G.select_resource = A.obj_resource_empty
	GM.audio_play_sound(A.snd_select_tile, 0.0, false)
	for instance: GMObject in GM.with_list(A.obj_cursor):
		var cursor: EditorCursor = instance as EditorCursor
		cursor.item_add_temp = int(obj) if custom_entity_id.is_empty() else -1
		cursor.alarm[0] = 15.0
		if cursor.cont_panel_right == 3.0:
			cursor.cont_panel_right = 2.0
		if cursor.cont_panel_left == 3.0:
			cursor.cont_panel_left = 2.0
		if cursor.cont_panel_top == 3.0:
			cursor.cont_panel_top = 2.0
		cursor.cont_panel_creator = 2.0
	for instance: GMObject in GM.with_list(A.obj_expand):
		instance.visible = true
	for instance: GMObject in GM.with_list(A.obj_panel_expand):
		instance.instance_destroy()


# from objects/obj_card_circle/Mouse_10.gml
func _mouse_10() -> void:
	if active == 0.0 and disabled == 0.0:
		_user_0()
		active = 1.0
		for inst in GM.with_list(A.obj_panel_circle):
			inst.image_selected = image_index
			inst.custom_preview_sprite = custom_sprite


# from objects/obj_card_circle/Mouse_11.gml
func _mouse_11() -> void:
	active = 0.0
