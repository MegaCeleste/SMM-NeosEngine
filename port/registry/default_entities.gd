class_name DefaultEntities
extends RefCounted


static func register_all() -> void:
	PilotEntities.register_all()
	register_domain(EnemyEntities.definitions())
	register_domain(BlockEntities.definitions())
	register_domain(ItemEntities.definitions())
	register_domain(GimmickEntities.definitions())
	register_domain(LegacyPlacementEntities.definitions())


static func register_domain(definitions: Array[LegacyEntityDef]) -> void:
	for definition: LegacyEntityDef in definitions:
		var status: Error = EntityRegistry.register(definition)
		if status != OK:
			push_error("Could not register %s: %s" % [definition.id, error_string(status)])
