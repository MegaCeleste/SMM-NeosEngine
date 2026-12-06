class_name ModernItem
extends "res://objects/core/obj_powerupparent.gd"
## Retains classic item motion and exposes a typed player contact hook.


func _create() -> void:
	super._create()
	_on_spawn()


func _step() -> void:
	super._step()
	if not _destroyed:
		_on_tick()


func _gm_draw() -> void:
	_on_draw()


func _destroy() -> void:
	super._destroy()
	_on_destroy()


func _collision_obj_mario(other: GMObject) -> void:
	var player: PlayerBase = other as PlayerBase
	if player != null:
		_on_player_contact(player)


func _on_spawn() -> void:
	pass


func _on_tick() -> void:
	pass


func _on_draw() -> void:
	super._gm_draw()


func _on_destroy() -> void:
	pass


## Override to implement a custom pickup. The default uses the classic power-up interaction.
func _on_player_contact(player: PlayerBase) -> void:
	super._collision_obj_mario(player)
