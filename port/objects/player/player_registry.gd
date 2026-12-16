class_name PlayerRegistry
extends RefCounted
## Multi-player instance query, spawning, and isolated respawn registry.

static var multi_player_mode: bool = false
static var respawn_handler: Callable = Callable()
static var damage_filter_handler: Callable = Callable()
static var player_stomp_handler: Callable = Callable()
static var player_death_handler: Callable = Callable()
static var warp_gate_handler: Callable = Callable()
static var warp_complete_handler: Callable = Callable()
static var goal_touch_handler: Callable = Callable()
static var checkpoint_handler: Callable = Callable()
static var pink_coin_handler: Callable = Callable()
static var key_pickup_handler: Callable = Callable()
static var onoff_state_query: Callable = Callable()
static var onoff_toggle_handler: Callable = Callable()
static var pswitch_active_query: Callable = Callable()
static var pswitch_trigger_handler: Callable = Callable()
static var tile_broken_handler: Callable = Callable()
static var block_dispense_handler: Callable = Callable()
static var powerup_collect_handler: Callable = Callable()
static var powerup_despawn_handler: Callable = Callable()
static var player_grab_handler: Callable = Callable()
static var player_throw_handler: Callable = Callable()
static var player_struggle_handler: Callable = Callable()
static var yoshi_swallow_handler: Callable = Callable()
static var yoshi_spit_handler: Callable = Callable()
static var mount_change_handler: Callable = Callable()


static func reset_multiplayer_state() -> void:
	multi_player_mode = false
	respawn_handler = Callable()
	damage_filter_handler = Callable()
	player_stomp_handler = Callable()
	player_death_handler = Callable()
	warp_gate_handler = Callable()
	warp_complete_handler = Callable()
	goal_touch_handler = Callable()
	checkpoint_handler = Callable()
	pink_coin_handler = Callable()
	key_pickup_handler = Callable()
	onoff_state_query = Callable()
	onoff_toggle_handler = Callable()
	pswitch_active_query = Callable()
	pswitch_trigger_handler = Callable()
	tile_broken_handler = Callable()
	block_dispense_handler = Callable()
	powerup_collect_handler = Callable()
	powerup_despawn_handler = Callable()
	player_grab_handler = Callable()
	player_throw_handler = Callable()
	player_struggle_handler = Callable()
	yoshi_swallow_handler = Callable()
	yoshi_spit_handler = Callable()
	mount_change_handler = Callable()
	G.session.clear_active_player_stack()


static func all_active_players() -> Array[PlayerBase]:
	var out: Array[PlayerBase] = []
	for inst: GMObject in GM.with_list(A.obj_mario):
		if inst is PlayerBase and not inst._destroyed and inst._active:
			out.append(inst as PlayerBase)
	return out


static func count() -> int:
	return all_active_players().size()


static func any_alive() -> bool:
	return count() > 0


static func by_slot(slot: int) -> PlayerBase:
	for player: PlayerBase in all_active_players():
		if player.player_slot == slot:
			return player
	return null


static func local_player(preferred_slot: int = 0) -> PlayerBase:
	var match_slot: PlayerBase = by_slot(preferred_slot)
	if match_slot != null:
		return match_slot
	var players: Array[PlayerBase] = all_active_players()
	return players[0] if not players.is_empty() else null


static func nearest_player(px: float, py: float) -> PlayerBase:
	var best: PlayerBase = null
	var best_dist_sq: float = INF
	for player: PlayerBase in all_active_players():
		var dx: float = player.x - px
		var dy: float = player.y - py
		var d2: float = dx * dx + dy * dy
		if best == null or d2 < best_dist_sq or (d2 == best_dist_sq and player._uid < best._uid):
			best = player
			best_dist_sq = d2
	return best


static func active_context_player() -> PlayerBase:
	var slot_player: PlayerBase = by_slot(G.session.active_player_slot)
	if slot_player != null:
		return slot_player
	var primary: PlayerBase = by_slot(0)
	if primary != null:
		return primary
	var players: Array[PlayerBase] = all_active_players()
	return players[0] if not players.is_empty() else null


static func is_multi_player_active() -> bool:
	if multi_player_mode:
		return true
	var players: Array[PlayerBase] = all_active_players()
	if players.size() > 1:
		return true
	for player: PlayerBase in players:
		if player.player_slot > 0:
			return true
	for cls_id: int in [A.obj_doormario, A.obj_doormario_exit, A.obj_player_warp, A.obj_deadmario]:
		for inst: GMObject in GM.with_list(cls_id):
			var p_slot: Variant = inst.get("player_slot")
			var o_slot: Variant = inst.get("owner_slot")
			if (p_slot is int and int(p_slot) > 0) or (o_slot is int and int(o_slot) > 0):
				return true
	return false


static func overlapping_players(left: float, top: float, right: float, bottom: float) -> Array[PlayerBase]:
	var hits: Array[PlayerBase] = []
	for player: PlayerBase in all_active_players():
		if player._bb_dirty:
			player._bb_update()
		if player._bl <= right and player._br >= left and player._bt <= bottom and player._bbm >= top:
			hits.append(player)
	return hits


static func activation_windows_for_players(base_window: Rect2) -> Array[Rect2]:
	var anchors: Array[Vector2] = []
	for player: PlayerBase in all_active_players():
		anchors.append(Vector2(player.x, player.y))
	if not multi_player_mode and anchors.size() <= 1:
		return [base_window]
	for cls_id: int in [
		A.obj_deadmario,
		A.obj_doormario,
		A.obj_doormario_exit,
		A.obj_player_warp,
		A.obj_player_goal_parent,
		A.obj_mario_pballon,
	]:
		for inst: GMObject in GM.with_list(cls_id):
			anchors.append(Vector2(inst.x, inst.y))
	if anchors.is_empty():
		return [base_window]
	var windows: Array[Rect2] = [base_window]
	var win_w: float = maxf(base_window.size.x, 768.0)
	var win_h: float = base_window.size.y
	var full_height_band: bool = win_h >= GM.room_height
	var half_vw: float = CameraState.VIEW_W * 0.5
	var half_vh: float = CameraState.VIEW_H * 0.5
	for pos: Vector2 in anchors:
		var cx: float = maxf(half_vw, pos.x)
		var cy: float = maxf(half_vh, pos.y)
		var wx: float = cx - win_w * 0.5
		var wy: float = base_window.position.y if full_height_band else (cy - win_h * 0.5)
		windows.append(Rect2(wx, wy, win_w, win_h))
	return windows


static func spawn_player(px: float, py: float, slot: int = 0, character_id: float = -1.0) -> PlayerBase:
	var obj_id: int = A.obj_marioU if G.apariencia == Scr.NSMBU else A.obj_mario
	var clamped_slot: int = clampi(slot, 0, SessionState.PLAYER_SLOT_COUNT - 1)
	if character_id >= 0.0:
		G.session.state_for_slot(clamped_slot).character = character_id
	G.session.push_active_player_slot(clamped_slot)
	var player: PlayerBase = GM.instance_create(px, py, obj_id) as PlayerBase
	if player != null:
		player.set_player_slot(clamped_slot)
	G.session.pop_active_player_slot()
	return player


static func handle_isolated_respawn(slot: int, fallback_x: float, fallback_y: float) -> void:
	if respawn_handler.is_valid():
		respawn_handler.call(slot, fallback_x, fallback_y)
		return
	var spawn_x: float = G.checkpoint_x if G.checkpointroom != -4.0 else fallback_x
	var spawn_y: float = G.checkpoint_y if G.checkpointroom != -4.0 else fallback_y
	spawn_player(spawn_x, spawn_y, slot)
