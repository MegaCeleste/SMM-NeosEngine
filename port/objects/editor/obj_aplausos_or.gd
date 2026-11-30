extends "res://objects/editor/obj_parent_sound_o.gd"


# from objects/obj_aplausos_or/Create_0.gml
func _create() -> void:
	super._create()
	sprite = A.spr_es_aplausos
	sonido = A.snd_es_aplausos
	velocidad = 0.3
	object = A.obj_efecto_sonido


# from objects/obj_aplausos_or/Other_10.gml
func _user_0() -> void:
	my_object = GM.instance_create(x, (y - 8.0), object)
	for inst in GM.with_list(my_object):
		inst.sprite_index = self.sprite
		inst.image_speed = self.velocidad
		inst.sonido = self.sonido
	can_active = 1.0
