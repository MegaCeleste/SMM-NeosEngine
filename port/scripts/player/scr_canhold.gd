# from scripts/scr_canhold/scr_canhold.gml
# 第 3 批移植，已核对。
extends RefCounted


# from scripts/scr_canhold/scr_canhold.gml
static func scr_canhold(me: GMObject) -> Variant:
	return scr_canhold_for(me, PlayerRegistry.active_context_player())


static func scr_canhold_for(_me: GMObject, mario: PlayerBase) -> float:
	if mario == null or not PlayerHolding.can_hold_for(mario):
		return 0.0
	var holding_key: bool = mario.input_down(PlayerInputFrame.Action.RUN_GRAB) or mario.player_state.key_br == 1.0
	match G.apariencia:
		Scr.SMB:
			return 0.0
		Scr.SMW:
			if holding_key and mario.holding == 0.0 and mario.state < 3.0 and mario.disablecontrols == 0.0:
				return 1.0
			return 0.0
		Scr.SMB2:
			return 0.0
		_:
			if holding_key and mario.holding == 0.0 and mario.isduck == 0.0 and mario.walljump != 1.0 and mario.state < 3.0 and mario.disablecontrols == 0.0:
				return 1.0
			return 0.0
