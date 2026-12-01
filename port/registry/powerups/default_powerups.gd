extends RefCounted


static func definitions() -> Array[PowerupDef]:
	return [
		_small(), _big(), _link(), _smb2(), _hero(), _mega(), _penguin(), _raccoon(), _superball(), _balloon(),
		_with_attack(&"fire", Scr.cs_fire, PowerupDef.Attack.FIREBALL),
		_with_attack(&"propeller", Scr.cs_helice, PowerupDef.Attack.FLIGHT),
		_with_attack(&"super_acorn", Scr.cs_arcon, PowerupDef.Attack.FLIGHT),
		_with_attack(&"hammer", Scr.cs_hammer, PowerupDef.Attack.HAMMER),
		PowerupDef.new(&"frog", Scr.cs_frog),
		PowerupDef.new(&"hen", Scr.cs_hen),
		PowerupDef.new(&"turnip", Scr.cs_turnip),
		PowerupDef.new(&"boomerang", Scr.cs_boomerang),
		PowerupDef.new(&"legacy_pit_escape", PowerupDef.PIT_ESCAPE_CODE),
		PowerupDef.new(&"legacy_slide", PowerupDef.LEGACY_SLIDE_CODE),
	]


static func _with_attack(id: StringName, code: float, attack: PowerupDef.Attack) -> PowerupDef:
	var definition: PowerupDef = PowerupDef.new(id, code)
	definition.attack = attack
	return definition


static func _small() -> PowerupDef:
	var definition: PowerupDef = PowerupDef.new(&"small", Scr.cs_small)
	definition.classic_mask = PowerupDef.Mask.SMALL
	definition.nsmbu_mask = PowerupDef.Mask.SMALL
	definition.crouch_sprite = A.spr_smallduckmask
	definition.nsmbu_crouch_sprite = A.spr_smallduckmask
	definition.blue_yoshi_mask = true
	definition.break_bricks = false
	definition.classic_flip_blocks = false
	definition.damage = PowerupDef.Damage.FATAL
	return definition


static func _big() -> PowerupDef:
	var definition: PowerupDef = PowerupDef.new(&"big", Scr.cs_big)
	definition.downgrade_code = Scr.cs_small
	return definition


static func _link() -> PowerupDef:
	var definition: PowerupDef = _with_attack(&"link", Scr.cs_link, PowerupDef.Attack.SWORD)
	definition.classic_mask = PowerupDef.Mask.SMALL
	definition.crouch_sprite = A.spr_smallduckmask
	definition.classic_flip_blocks = false
	definition.damage = PowerupDef.Damage.LINK
	definition.downgrade_code = Scr.cs_small
	return definition


static func _smb2() -> PowerupDef:
	var definition: PowerupDef = PowerupDef.new(&"smb2", PowerupDef.SMB2_CODE)
	definition.can_pull = true
	definition.damage = PowerupDef.Damage.SMB2
	definition.downgrade_code = Scr.cs_small
	return definition


static func _hero() -> PowerupDef:
	var definition: PowerupDef = _with_attack(&"hero", Scr.cs_hero, PowerupDef.Attack.CAP)
	definition.damage = PowerupDef.Damage.CAP
	return definition


static func _mega() -> PowerupDef:
	var definition: PowerupDef = PowerupDef.new(&"mega", Scr.cs_mega)
	definition.classic_mask = PowerupDef.Mask.MEGA
	definition.crouch_sprite = A.spr_mega_mask_duck
	definition.break_on_contact = true
	return definition


static func _penguin() -> PowerupDef:
	var definition: PowerupDef = _with_attack(&"penguin", Scr.cs_penguin, PowerupDef.Attack.ICEBALL)
	definition.ignores_ice = true
	return definition


static func _raccoon() -> PowerupDef:
	var definition: PowerupDef = _with_attack(&"raccoon", Scr.cs_racoon, PowerupDef.Attack.TAIL)
	definition.downgrade_sprite = A.spr_SMB3_mushroom
	return definition


static func _superball() -> PowerupDef:
	var definition: PowerupDef = _with_attack(&"superball", Scr.cs_superball, PowerupDef.Attack.SUPERBALL)
	definition.reset_music_on_damage = true
	return definition


static func _balloon() -> PowerupDef:
	var definition: PowerupDef = PowerupDef.new(&"p_balloon", Scr.cs_pballoon)
	definition.classic_mask = PowerupDef.Mask.SMALL
	return definition
