extends RefCounted
## Preserves the numeric lookup interface used by the classic UI.


static func scr_language(_me: GMObject, argument0: float = 0.0) -> Variant:
	if not is_finite(argument0) or argument0 != floorf(argument0) or argument0 < 0.0:
		return null
	if argument0 >= Locale.LEGACY_COUNT:
		return null
	return Locale.by_legacy_id(int(argument0))
