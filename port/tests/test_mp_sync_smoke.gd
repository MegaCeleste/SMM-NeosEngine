extends Node
## M2 multiplayer synchronization smoke & SMB1 multi-peer loopback tests.

const Authority = preload("res://net/sync/world_sync_authority.gd")
const Client = preload("res://net/sync/world_sync_client.gd")
const Codec = preload("res://net/sync/snapshot_codec.gd")


class Actor extends GMObject:
	func net_sync_enabled() -> bool:
		return true


## Deterministic transport for protocol tests, including unreliably dropped snapshots.
class MemoryTransport extends TransportAdapter:
	var id: int = 1
	var routes: Dictionary = {}
	var received: int = 0
	var sent_snapshots: int = 0

	func get_local_peer_id() -> int:
		return id

	func get_connected_peers() -> PackedInt32Array:
		return PackedInt32Array(routes.keys())

	func get_bytes_received() -> int:
		return received

	func send_packet(peer_id: int, channel: int, payload: PackedByteArray, mode: TransferMode) -> Error:
		var target: MemoryTransport = routes.get(peer_id)
		if target == null:
			return ERR_CONNECTION_ERROR
		if channel == CHANNEL_SNAPSHOT:
			sent_snapshots += 1
			if sent_snapshots % 11 == 0 and mode == TransferMode.UNRELIABLE_SEQUENCED:
				return OK
		target.received += payload.size()
		target.packet_received.emit(id, channel, payload)
		return OK

	func dispose() -> void:
		routes.clear()


var failures: int = 0
var masks: Dictionary = {}
var events: int = 0
var _block_bumps: Dictionary = {}
var _sound_cues: Dictionary = {}


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _ready() -> void:
	GM.auto_tick = false
	call_deferred("_run")


func _run() -> void:
	_run_protocol_smoke()
	_run_smb1_multiplayer_loopback()
	print("M2 sync smoke: %d failures" % failures)
	await GM._quit_for_test(1 if failures else 0)


func _run_protocol_smoke() -> void:
	var real_enet: bool = "--enet" in OS.get_cmdline_user_args()
	var server: TransportAdapter
	var clients: Array[TransportAdapter] = []
	if real_enet:
		server = EnetTransport.new()
		clients = [EnetTransport.new(), EnetTransport.new()]
		var port: int = 28764
		_check(server.host(port, 2) == OK, "Host binds")
		for adapter: TransportAdapter in clients:
			_check(adapter.connect_to("127.0.0.1", port) == OK, "Client connects")
		for _i: int in 600:
			server.poll()
			for adapter: TransportAdapter in clients:
				adapter.poll()
			if server.get_connected_peers().size() == 2:
				break
			OS.delay_msec(2)
		if server.get_connected_peers().size() != 2:
			for adapter: TransportAdapter in clients:
				adapter.dispose()
			server.dispose()
			_check(false, "ENet loopback connection unavailable")
			return
	else:
		var host: MemoryTransport = MemoryTransport.new()
		server = host
		for i: int in 2:
			var adapter: MemoryTransport = MemoryTransport.new()
			adapter.id = i + 2
			adapter.routes[1] = host
			host.routes[adapter.id] = adapter
			clients.append(adapter)
	var authority: Authority = Authority.new(server, _accept_input)
	var controllers: Array[PresentationController] = [
		PresentationController.new(), PresentationController.new()
	]
	var replicas: Array[Client] = [
		Client.new(clients[0], controllers[0]), Client.new(clients[1], controllers[1])
	]
	var centers: Dictionary = {}
	for i: int in clients.size():
		var peer: int = clients[i].get_local_peer_id()
		authority.add_peer(peer, i)
		centers[peer] = Vector2.ZERO
		replicas[i].authoritative_event.connect(_event)
	var actor: Actor = Actor.new()
	actor.object_index = 1
	var static_actor: GMObject = GMObject.new()
	static_actor.object_index = 3
	var far_actor: Actor = Actor.new()
	far_actor.object_index = 2
	far_actor.x = 5000.0
	var entities: Array[GMObject] = [actor, far_actor, static_actor]
	var frame: PlayerInputFrame = PlayerInputFrame.new()
	frame.submit(1 << PlayerInputFrame.Action.RIGHT)
	frame.latch()
	for tick: int in range(1, 607):
		for replica: Client in replicas:
			replica.send_input(frame, tick)
		server.poll()
		if masks.get(0, 0) != 0:
			actor.x += 0.25
		authority.after_tick(tick, entities, centers)
		for adapter: TransportAdapter in clients:
			adapter.poll()
		if real_enet:
			OS.delay_msec(1)
		if tick == 300:
			authority.broadcast_event(9, PackedByteArray([42]))
	for _i: int in 40:
		server.poll()
		for adapter: TransportAdapter in clients:
			adapter.poll()
		if real_enet:
			OS.delay_msec(1)
	_check(actor.net_id > 0 and far_actor.net_id > actor.net_id, "Monotonic identity")
	for i: int in replicas.size():
		var replica: Client = replicas[i]
		_check(replica.latest_tick >= 600, "Snapshots continue for 600 ticks")
		_check(replica.ack_input_seq > 0 and masks.get(i, 0) == frame.held, "Input and acknowledgment")
		_check(replica.states.has(actor.net_id) and not replica.states.has(far_actor.net_id), "AOI")
		if replica.states.has(actor.net_id):
			var state: Dictionary = replica.states[actor.net_id]
			_check(absf(float(state.x) / 4.0 - actor.x) < 3.0, "Coordinate tolerance")
			var sample: Dictionary = controllers[i].sample_actor_track(actor.net_id, replica.latest_tick - 2.0)
			_check(not sample.is_empty(), "Presentation track")
		_check(clients[i].get_bytes_received() < 150000, "Downlink budget")
	_check(static_actor.net_id == 0, "Static actor excluded")
	var router: InputRouter = InputRouter.new()
	router.initialize(get_viewport(), Callable())
	router.set_external_slot(0, true)
	router.submit_external_slot(0, frame.held)
	router.begin_step()
	router.set_ui_modal_blocked(true)
	_check(router.slot_input_down(0, PlayerInputFrame.Action.RIGHT, 0), "Remote slot zero bypasses local UI")
	router.set_external_slot(0, false)
	router.dispose()
	if not real_enet:
		var old_id: int = actor.net_id
		var nearby_id: int = far_actor.net_id
		var first_peer: int = clients[0].get_local_peer_id()
		centers[first_peer] = Vector2(5000, 0)
		for tick: int in range(607, 616):
			for replica: Client in replicas:
				replica.send_input(frame, tick)
			authority.after_tick(tick, entities, centers)
		_check(not replicas[0].states.has(old_id) and replicas[0].states.has(nearby_id), "AOI transition")
		_check(replicas[1].states.has(old_id), "Independent AOI")
		centers[first_peer] = Vector2.ZERO
		actor.object_index = 4
		for tick: int in range(616, 625):
			for replica: Client in replicas:
				replica.send_input(frame, tick)
			authority.after_tick(tick, entities, centers)
		_check(
			actor.net_id > nearby_id and replicas[0].states.has(actor.net_id),
			"Type replacement and AOI reentry"
		)
		_check(not replicas[0].states.has(old_id), "Retired identity absent")
		var destroyed_id: int = actor.net_id
		entities.erase(actor)
		for tick: int in range(625, 634):
			for replica: Client in replicas:
				replica.send_input(frame, tick)
			authority.after_tick(tick, entities, centers)
		_check(
			not replicas[0].states.has(destroyed_id) and actor.net_id == 0,
			"Despawn and registry release"
		)
	_check(events == 2, "Reliable event reaches both peers")
	_check(Codec.decode(PackedByteArray([1, 2]), {}).is_empty(), "Truncated packet rejected")
	for replica: Client in replicas:
		replica.dispose()
	authority.dispose()
	for adapter: TransportAdapter in clients:
		adapter.dispose()
	server.dispose()
	actor.free()
	far_actor.free()
	static_actor.free()


func _run_smb1_multiplayer_loopback() -> void:
	var harness: MpTestHarness = MpTestHarness.new()
	var host_err: Error = harness.start_dedicated_host(4, {
		"room_name": "M2 SMB1 Sync",
		"countdown_duration_sec": 0.0,
	})
	_check(host_err == OK, "SMB1 dedicated host binds")
	if host_err != OK:
		harness.dispose()
		return

	var sessions: Array[NetSessionManager] = [
		harness.add_client("Mario", 0),
		harness.add_client("Luigi", 1),
		harness.add_client("Toad", 2),
	]
	var connected: bool = harness.wait_until(func() -> bool:
		return (
			harness.host.get_connected_player_count() == 3
			and sessions[0].state == NetSessionManager.State.LOBBY
			and sessions[1].state == NetSessionManager.State.LOBBY
			and sessions[2].state == NetSessionManager.State.LOBBY
		)
	)
	_check(connected, "3 clients connect to Dedicated Server for SMB1 sync")
	if not connected:
		harness.dispose()
		return

	var level_doc: Dictionary = {
		"schema_version": 1,
		"meta": {"title": "M2 Sync Course", "author": "Test", "description": "SMB1 sync smoke"},
		"settings": {"theme": "ground", "game_style": "smb", "time_limit": 300},
		"tiles": [],
		"entities": [],
		"links": [],
	}
	_check(harness.host.select_level_document(level_doc).is_empty(), "Host prepares SMB1 schema v1 level")
	_check(harness.host.begin_level_transfer() == OK, "Host transfers level to 3 clients")
	var in_match: bool = harness.wait_until(func() -> bool:
		return (
			harness.host.state == NetSessionManager.State.IN_MATCH
			and sessions[0].state == NetSessionManager.State.IN_MATCH
			and sessions[1].state == NetSessionManager.State.IN_MATCH
			and sessions[2].state == NetSessionManager.State.IN_MATCH
		)
	, 400)
	_check(in_match, "All 3 clients enter IN_MATCH")

	_setup_smb1_authority_world()
	var grounds: Array[GMObject] = [GM.instance_create(0.0, 352.0, A.obj_ground2)]
	for gx: int in range(0, 2400, 16):
		grounds.append(GM.instance_create(float(gx), 352.0, A.obj_solid))
	# Pen the near enemy inside an elevated 16x16 solid box so it walks safely inside AOI.
	for px: int in range(448, 592, 16):
		grounds.append(GM.instance_create(float(px), 160.0, A.obj_solid))
	for wy: int in [128, 144]:
		grounds.append(GM.instance_create(448.0, float(wy), A.obj_solid))
		grounds.append(GM.instance_create(576.0, float(wy), A.obj_solid))
	var p0: PlayerBase = PlayerRegistry.spawn_player(96.0, 320.0, 0, 0.0)
	var p1: PlayerBase = PlayerRegistry.spawn_player(160.0, 320.0, 1, 1.0)
	var p2: PlayerBase = PlayerRegistry.spawn_player(224.0, 320.0, 2, 2.0)
	var players: Array[PlayerBase] = [p0, p1, p2]
	var near_enemy: GMObject = GM.instance_create(512.0, 144.0, A.obj_galoomba)
	var far_enemy: GMObject = GM.instance_create(2100.0, 320.0, A.obj_galoomba)
	var q_block: BlockBase = GM.instance_create(512.0, 272.0, A.obj_noteblock) as BlockBase
	GM.tick()

	_check(harness.host.start_authority_runtime_sync(20) == OK, "Authority starts 20 Hz world sync")
	var controllers: Array[PresentationController] = []
	var base_rx: Array[int] = []
	var base_tx: Array[int] = []
	_block_bumps.clear()
	_sound_cues.clear()
	for i: int in sessions.size():
		var ctrl: PresentationController = PresentationController.new()
		controllers.append(ctrl)
		_check(
			sessions[i].start_world_sync(Callable(), Callable(), ctrl, 20) == OK,
			"Client %d starts world sync" % i
		)
		var slot_idx: int = i
		sessions[i].sync_client.authoritative_event.connect(
			func(kind: int, payload: PackedByteArray) -> void:
				_on_smb1_event(slot_idx, kind, payload)
		)
		base_rx.append(sessions[i].transport.get_bytes_received())
		base_tx.append(sessions[i].transport.get_bytes_sent())

	var frame_right: PlayerInputFrame = PlayerInputFrame.new()
	frame_right.submit((1 << PlayerInputFrame.Action.RIGHT) | (1 << PlayerInputFrame.Action.RUN_GRAB))
	frame_right.latch()
	var frame_left: PlayerInputFrame = PlayerInputFrame.new()
	frame_left.submit(1 << PlayerInputFrame.Action.LEFT)
	frame_left.latch()
	var frame_idle: PlayerInputFrame = PlayerInputFrame.new()
	frame_idle.latch()

	var start_tick: int = GM.tick_count
	var start_xs: Array[float] = [p0.x, p1.x, p2.x]
	var max_dx: Array[float] = [0.0, 0.0, 0.0]
	var periods: Array[int] = [90, 110, 100]
	for step_i: int in 615:
		var client_tick: int = step_i + 1
		for i: int in sessions.size():
			var f: PlayerInputFrame = frame_idle
			if step_i < 580:
				f = frame_right if (step_i / periods[i]) % 2 == 0 else frame_left
			sessions[i].sync_client.send_input(f, client_tick)
		harness.step_network(1)
		GM.tick()
		for j: int in players.size():
			if is_instance_valid(players[j]) and not players[j]._destroyed:
				max_dx[j] = maxf(max_dx[j], absf(players[j].x - start_xs[j]))
		harness.host.step_authority_sync(GM.tick_count)
		harness.step_network(1)
		for session: NetSessionManager in sessions:
			session.sync_client.present(1.0 / 60.0)
		if step_i == 120 and is_instance_valid(q_block):
			var prev_other: GMObject = GM.other
			GM.other = p0
			q_block.bump_from_below()
			GM.other = prev_other
			harness.host.sync_authority.broadcast_sound_cue(A.snd_SMB_smalljump, Vector2(p0.x, p0.y))
		if step_i % 30 == 0:
			OS.delay_msec(1)
	for _i: int in 30:
		harness.step_network(1)
		OS.delay_msec(1)

	for ground: GMObject in grounds:
		_check(ground.net_id == 0, "Static ground excluded from net_id")
	for j: int in players.size():
		_check(is_instance_valid(players[j]) and not players[j]._destroyed, "Player %d survives match" % j)
		_check(max_dx[j] >= 30.0, "Remote input moves SMB1 player %d (dx=%.1f)" % [j, max_dx[j]])
	_check(is_instance_valid(near_enemy) and not near_enemy._destroyed, "Near SMB1 enemy remains active")

	for i: int in sessions.size():
		var client: Client = sessions[i].sync_client
		_check(client.latest_tick >= start_tick + 600, "Client %d receives 600+ ticks" % i)
		_check(client.ack_input_seq > 0, "Client %d input seq acknowledged" % i)
		_check(
			players[i].net_id > 0 and client.local_player_net_id == players[i].net_id,
			"Client %d identifies local player" % i
		)
		for ground: GMObject in grounds:
			_check(not client.states.has(ground.net_id), "Ground absent on client %d" % i)
		for j: int in players.size():
			var pj: PlayerBase = players[j]
			_check(client.states.has(pj.net_id), "Client %d sees player %d" % [i, j])
			if client.states.has(pj.net_id):
				var st: Dictionary = client.states[pj.net_id]
				_check(absf(float(st.x) / 4.0 - pj.x) < 4.0, "Player %d X tolerance on client %d" % [j, i])
				_check(absf(float(st.y) / 4.0 - pj.y) < 4.0, "Player %d Y tolerance on client %d" % [j, i])
				var decoded_extra: Dictionary = Codec.decode_player_extra(int(st.extra))
				_check(int(decoded_extra.slot) == j, "Player %d extra slot matches" % j)
				var sample: Dictionary = controllers[i].sample_actor_track(
					pj.net_id, float(client.latest_tick) - 2.0
				)
				_check(not sample.is_empty(), "Player %d presentation track populated" % j)
		_check(client.states.has(near_enemy.net_id), "Client %d receives near enemy" % i)
		if client.states.has(near_enemy.net_id):
			var es: Dictionary = client.states[near_enemy.net_id]
			_check(absf(float(es.x) / 4.0 - near_enemy.x) < 4.0, "Near enemy X tolerance on client %d" % i)
			_check(absf(float(es.y) / 4.0 - near_enemy.y) < 4.0, "Near enemy Y tolerance on client %d" % i)
			var enemy_sample: Dictionary = controllers[i].sample_actor_track(
				near_enemy.net_id, float(client.latest_tick) - 2.0
			)
			_check(not enemy_sample.is_empty(), "Near enemy presentation track on client %d" % i)
		_check(not client.states.has(far_enemy.net_id), "Client %d culls far enemy outside AOI" % i)
		_check(client.states.has(q_block.net_id), "Client %d receives block state" % i)
		_check(_block_bumps.get(i, 0) >= 1, "Client %d receives reliable block bump event" % i)
		_check(_sound_cues.get(i, 0) >= 1, "Client %d receives reliable sound cue event" % i)
		var rx_delta: int = sessions[i].transport.get_bytes_received() - base_rx[i]
		var tx_delta: int = sessions[i].transport.get_bytes_sent() - base_tx[i]
		_check(rx_delta < 153600, "Client %d downlink within 15 KB/s budget (%d bytes)" % [i, rx_delta])
		_check(tx_delta < 30720, "Client %d uplink within 3 KB/s budget (%d bytes)" % [i, tx_delta])

	for ctrl: PresentationController in controllers:
		ctrl.dispose()
	harness.dispose()
	PlayerRegistry.reset_multiplayer_state()
	G.session.reset_player_states()
	GM._reset_for_test()


func _setup_smb1_authority_world() -> void:
	G.session.reset_player_states()
	PlayerRegistry.reset_multiplayer_state()
	PlayerRegistry.multi_player_mode = true
	GM.room_goto(A.rm_template)
	GM.tick()
	GM.room_width = 2560.0
	GM.room_height = 432.0
	if not GM.instance_exists(A.obj_persistent):
		GM.instance_create(0.0, 0.0, A.obj_persistent)
	for start_inst: GMObject in GM.with_list(A.obj_mariostart):
		start_inst.instance_destroy()
	G.apariencia = Scr.SMB
	G.bg_level = "ground"
	G.config.character = 0.0
	var lm: LevelManager = GM.instance_find(A.obj_levelmanager, 0) as LevelManager
	if lm == null:
		lm = GM.instance_create(0.0, 0.0, A.obj_levelmanager) as LevelManager
	lm.editor = 0.0
	G.timer = 300.0
	lm.alarm[2] = 60.0


func _on_smb1_event(slot_idx: int, kind: int, payload: PackedByteArray) -> void:
	if kind == Authority.EVENT_BLOCK_BUMP:
		var decoded: Dictionary = Authority.decode_block_bump(payload)
		if not decoded.is_empty():
			_block_bumps[slot_idx] = int(_block_bumps.get(slot_idx, 0)) + 1
	elif kind == Authority.EVENT_SOUND_CUE:
		var decoded: Dictionary = Authority.decode_sound_cue(payload)
		if not decoded.is_empty():
			_sound_cues[slot_idx] = int(_sound_cues.get(slot_idx, 0)) + 1


func _accept_input(slot: int, mask: int) -> void:
	masks[slot] = mask


func _event(kind: int, payload: PackedByteArray) -> void:
	if kind == 9 and payload == PackedByteArray([42]):
		events += 1
