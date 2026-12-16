extends Node

var _failures: int = 0


func _ready() -> void:
	GM.auto_tick = false
	_test_dedicated_cli_parser()
	_test_lan_discovery_loopback()
	_test_dedicated_transfer_and_cache_hit()
	_test_listen_server_swe_and_protocol_rejection()
	_test_transfer_security_guards()
	print("M1 multiplayer transfer tests: %d failed" % _failures)
	await GM._quit_for_test(1 if _failures > 0 else 0)


func _test_dedicated_cli_parser() -> void:
	var defaults: DedicatedServer.Config = DedicatedServer.parse_cli_args(PackedStringArray(["--dedicated-server"]))
	_check(
		defaults.port == 7777 and defaults.max_players == 4 and defaults.snapshot_rate == DedicatedServer.DEFAULT_SNAPSHOT_RATE,
		"CLI defaults match architecture spec"
	)

	var custom: DedicatedServer.Config = DedicatedServer.parse_cli_args(PackedStringArray([
		"--dedicated-server", "--port", "8899", "--max-players", "9",
		"--level-dir", "user://custom_levels", "--snapshot-rate", "20",
		"--rules-profile", "smb1_versus", "--lan-beacon", "--max-ticks", "12",
	]))
	_check(custom.port == 8899, "CLI parses --port")
	_check(custom.max_players == 4, "CLI clamps --max-players to 4")
	_check(custom.level_dir == "user://custom_levels", "CLI parses --level-dir")
	_check(custom.snapshot_rate == 20, "CLI parses --snapshot-rate 20")
	_check(custom.enable_lan_beacon and custom.max_ticks == 12, "CLI parses --lan-beacon and --max-ticks")

	var invalid_rate: DedicatedServer.Config = DedicatedServer.parse_cli_args(
		PackedStringArray(["--snapshot-rate", "45"])
	)
	_check(
		invalid_rate.snapshot_rate == DedicatedServer.DEFAULT_SNAPSHOT_RATE and not invalid_rate.parse_errors.is_empty(),
		"CLI rejects unsupported snapshot rate with warning"
	)


func _test_lan_discovery_loopback() -> void:
	var broadcaster: LanDiscovery = LanDiscovery.new()
	var listener: LanDiscovery = LanDiscovery.new()
	var discovery_port: int = 19410
	var listen_err: Error = listener.start_listening(discovery_port, "127.0.0.1")
	_check(listen_err == OK, "LAN discovery listener binds on loopback port")
	var bcast_err: Error = broadcaster.start_broadcasting(
		{
			"room_id": "room-lan-1",
			"room_name": "Loopback Room",
			"player_count": 1,
			"max_players": 4,
			"game_mode": "smb1_versus",
			"level_title": "World 1-1",
			"game_port": 19200,
			"is_dedicated": false,
		},
		discovery_port,
		"127.0.0.1",
		0.1
	)
	_check(bcast_err == OK, "LAN discovery broadcaster starts on loopback")

	var found: bool = false
	for _i: int in 40:
		broadcaster.poll(0.05)
		listener.poll(0.05)
		if not listener.get_rooms().is_empty():
			found = true
			break
		OS.delay_msec(2)
	_check(found, "LAN discovery listener receives room beacon")
	if found:
		var room: Dictionary = listener.get_rooms()[0]
		_check(
			room["room_name"] == "Loopback Room" and int(room["game_port"]) == 19200,
			"LAN beacon preserves room metadata"
		)
	broadcaster.update_beacon({"player_count": 3, "level_title": "World 1-2"})
	var updated: bool = false
	for _i: int in 30:
		listener.poll(0.05)
		var rooms: Array[Dictionary] = listener.get_rooms()
		if not rooms.is_empty() and int(rooms[0]["player_count"]) == 3:
			updated = true
			break
		OS.delay_msec(2)
	_check(updated, "LAN discovery reflects updated player_count")
	broadcaster.dispose()
	listener.dispose()


func _test_dedicated_transfer_and_cache_hit() -> void:
	var harness: MpTestHarness = MpTestHarness.new()
	var host_err: Error = harness.start_dedicated_host(4, {
		"room_name": "Dedicated Test",
		"chunk_size": 256,
		"countdown_duration_sec": 0.05,
	})
	_check(host_err == OK, "Dedicated host binds on loopback")
	if host_err != OK:
		harness.dispose()
		return

	var c1: NetSessionManager = harness.add_client("Mario", 0)
	var c2: NetSessionManager = harness.add_client("Luigi", 1)
	var c3: NetSessionManager = harness.add_client("Toad", 2)

	var all_joined: bool = harness.wait_until(func() -> bool:
		return (
			harness.host.get_connected_player_count() == 3
			and c1.state == NetSessionManager.State.LOBBY
			and c2.state == NetSessionManager.State.LOBBY
			and c3.state == NetSessionManager.State.LOBBY
		)
	)
	_check(all_joined, "3 clients connect to Dedicated Server and enter LOBBY")
	_check(
		c1.local_slot_index == 0 and c2.local_slot_index == 1 and c3.local_slot_index == 2,
		"Dedicated Server assigns unique sequential slots 0, 1, 2"
	)

	c2.update_local_profile("Luigi", 1, true)
	var lobby_synced: bool = harness.wait_until(func() -> bool:
		var slot_one: PeerSlot = c1.get_slot(1)
		return slot_one != null and slot_one.is_ready
	)
	_check(lobby_synced, "Lobby ready state replicates across clients")

	var level_doc: Dictionary = _build_large_v1_level("Multi-Chunk Course", 240)
	var prep_err: String = harness.host.select_level_document(level_doc)
	_check(prep_err.is_empty(), "Dedicated host prepares multi-chunk Schema v1 level")
	var expected_sha: String = harness.host.active_level_sha256
	_check(LevelTransferManager.is_valid_sha256(expected_sha), "Prepared level has valid SHA-256 digest")

	# Round 1: cold cache download
	var xfer_err: Error = harness.host.begin_level_transfer()
	_check(xfer_err == OK, "begin_level_transfer starts Round 1 transfer")
	var round1_in_match: bool = harness.wait_until(func() -> bool:
		return (
			harness.host.state == NetSessionManager.State.IN_MATCH
			and c1.state == NetSessionManager.State.IN_MATCH
			and c2.state == NetSessionManager.State.IN_MATCH
			and c3.state == NetSessionManager.State.IN_MATCH
		)
	, 600)
	_check(round1_in_match, "All 3 clients download level, finish countdown, and enter IN_MATCH")
	_check(
		not c1.level_transfer.last_transfer_from_cache
		and not c2.level_transfer.last_transfer_from_cache
		and not c3.level_transfer.last_transfer_from_cache,
		"Round 1 used chunked download rather than cache"
	)
	_check(
		c1.level_transfer.total_chunks_received >= 2
		and c2.level_transfer.total_chunks_received >= 2
		and c3.level_transfer.total_chunks_received >= 2,
		"Round 1 transferred multiple chunks to each client"
	)
	var cached_c1: LevelCodecV1.Result = c1.level_transfer.try_load_cached_level(expected_sha)
	_check(
		cached_c1.succeeded() and cached_c1.document["meta"]["title"] == "Multi-Chunk Course",
		"Client disk cache stores valid Schema v1 level under SHA-256"
	)

	# Round 2: warm cache hit (zero new chunks sent)
	var sent_before_round2: int = harness.host.level_transfer.total_chunks_sent
	harness.host.finish_match()
	harness.host.return_to_lobby()
	var back_in_lobby: bool = harness.wait_until(func() -> bool:
		return c1.state == NetSessionManager.State.LOBBY and c2.state == NetSessionManager.State.LOBBY
	)
	_check(back_in_lobby, "Host and clients return cleanly to LOBBY for Round 2")

	var xfer2_err: Error = harness.host.begin_level_transfer()
	_check(xfer2_err == OK, "begin_level_transfer starts Round 2 transfer")
	var round2_in_match: bool = harness.wait_until(func() -> bool:
		return (
			harness.host.state == NetSessionManager.State.IN_MATCH
			and c1.state == NetSessionManager.State.IN_MATCH
			and c2.state == NetSessionManager.State.IN_MATCH
			and c3.state == NetSessionManager.State.IN_MATCH
		)
	, 400)
	_check(round2_in_match, "Round 2 enters IN_MATCH after SHA-256 cache hit")
	_check(
		c1.level_transfer.last_transfer_from_cache
		and c2.level_transfer.last_transfer_from_cache
		and c3.level_transfer.last_transfer_from_cache,
		"Round 2 reports SHA-256 cache hit on all 3 clients"
	)
	_check(
		harness.host.level_transfer.total_chunks_sent == sent_before_round2,
		"Round 2 sends zero new level chunks on cache hit"
	)

	harness.dispose()


func _test_listen_server_swe_and_protocol_rejection() -> void:
	var harness: MpTestHarness = MpTestHarness.new()
	var host_err: Error = harness.start_listen_host(4, {
		"room_name": "Listen Test",
		"host_name": "HostMario",
		"host_character": 0,
	})
	_check(host_err == OK, "Listen host starts cleanly")
	if host_err != OK:
		harness.dispose()
		return

	_check(
		harness.host.local_slot_index == 0 and harness.host.get_slot(0).is_host,
		"Listen host occupies slot 0"
	)

	var c1: NetSessionManager = harness.add_client("ClientLuigi", 1)
	var c2: NetSessionManager = harness.add_client("ClientToad", 2)
	var joined: bool = harness.wait_until(func() -> bool:
		return (
			harness.host.get_connected_player_count() == 3
			and c1.state == NetSessionManager.State.LOBBY
			and c2.state == NetSessionManager.State.LOBBY
		)
	)
	_check(joined, "2 remote clients join Listen Server")
	_check(c1.local_slot_index == 1 and c2.local_slot_index == 2, "Listen Server assigns slots 1 and 2 to remotes")

	# Prepare a legacy .swe file and verify normalization + transfer
	var swe_dir: String = "user://mp_swe_test_%s" % Crypto.new().generate_random_bytes(4).hex_encode()
	DirAccess.make_dir_recursive_absolute(swe_dir)
	var swe_path: String = swe_dir.path_join("LegacyCourse.swe")
	var swe_bytes: PackedByteArray = _encode_legacy_swe({
		"MAIN": {
			"AJUSTES": [{"user": "Retro", "apariencia": 0, "entorno": "ground", "cronometro": 300}],
			"SUELO": [{"x_pos": 16, "y_pos": 352, "index": 0}],
			"NIVEL": [],
			"DECORACION": [],
			"TUBERIAS": [],
			"CANNON": [],
			"PLATAFORMAS": [],
			"PUERTAS": [],
		}
	}, LevelTransferManager.DEFAULT_LEGACY_SWE_KEY)
	var file: FileAccess = FileAccess.open(swe_path, FileAccess.WRITE)
	file.store_buffer(swe_bytes)
	file.close()

	var swe_err: String = harness.host.select_level_file(swe_dir, "LegacyCourse.swe")
	_check(swe_err.is_empty(), "Listen Server imports .swe level to canonical Schema v1")
	_check(
		int(harness.host.active_level_document.get("schema_version", 0)) == 1,
		"Normalized .swe level has schema_version == 1"
	)

	harness.host.begin_level_transfer()
	var synced: bool = harness.wait_until(func() -> bool:
		return c1.state == NetSessionManager.State.IN_MATCH and c2.state == NetSessionManager.State.IN_MATCH
	, 400)
	_check(synced, "Clients receive normalized .swe level as Schema v1 and enter IN_MATCH")
	_check(
		c1.active_level_document.get("meta", {}).get("title", "") == "LegacyCourse",
		"Client receives .swe course title"
	)

	# Protocol version mismatch rejection check
	harness.host.finish_match()
	harness.host.return_to_lobby()
	var bad_client: NetSessionManager = NetSessionManager.new()
	bad_client.protocol_version_override = 999
	var reject_reason: Array[String] = [""]
	bad_client.connection_rejected.connect(func(reason: String) -> void: reject_reason[0] = reason)
	bad_client.connect_to_server("127.0.0.1", harness.bound_port, "BadProto", 3)
	harness.clients.append(bad_client)
	var rejected: bool = harness.wait_until(func() -> bool:
		return not reject_reason[0].is_empty() and bad_client.state == NetSessionManager.State.IDLE
	, 200)
	_check(
		rejected and reject_reason[0] == "protocol_version_mismatch",
		"Mismatched protocol version is rejected with explicit reason"
	)

	DirAccess.remove_absolute(swe_path)
	DirAccess.remove_absolute(swe_dir)
	harness.dispose()


func _test_transfer_security_guards() -> void:
	var sender: LevelTransferManager = LevelTransferManager.new()
	var receiver: LevelTransferManager = LevelTransferManager.new()
	var test_cache: String = "user://mp_sec_test_%s" % Crypto.new().generate_random_bytes(4).hex_encode()
	receiver.cache_dir = test_cache

	var failures: Array[String] = []
	receiver.transfer_failed.connect(func(_peer: int, reason: String) -> void: failures.append(reason))

	# 1. Path traversal SHA-256 rejected
	var bad_sha_manifest: PackedByteArray = PackedByteArray([LevelTransferManager.PacketType.MANIFEST])
	bad_sha_manifest.append_array(JSON.stringify({
		"sha256": "../evil_path",
		"uncompressed_bytes": 128,
		"compressed_bytes": 64,
		"chunk_size": 1024,
		"chunk_count": 1,
		"compression_mode": FileAccess.COMPRESSION_ZSTD,
	}).to_utf8_buffer())
	receiver.handle_packet(1, bad_sha_manifest)
	_check(failures.size() == 1, "Path traversal sha256 manifest is rejected")

	# 2. Oversized manifest rejected
	var huge_manifest: PackedByteArray = PackedByteArray([LevelTransferManager.PacketType.MANIFEST])
	huge_manifest.append_array(JSON.stringify({
		"sha256": "a".repeat(64),
		"uncompressed_bytes": LevelTransferManager.MAX_UNCOMPRESSED_BYTES + 1,
		"compressed_bytes": 1024,
		"chunk_size": 1024,
		"chunk_count": 1,
		"compression_mode": FileAccess.COMPRESSION_ZSTD,
	}).to_utf8_buffer())
	receiver.handle_packet(1, huge_manifest)
	_check(failures.size() == 2, "Oversized manifest exceeding MAX_UNCOMPRESSED_BYTES is rejected")

	# 3. Corrupted chunk fails SHA-256 verification and does not write cache
	var valid_doc: Dictionary = _build_large_v1_level("Integrity Check", 10)
	sender.chunk_size = 16384
	_check(sender.prepare_level_document(valid_doc).is_empty(), "Sender prepares valid doc for integrity check")
	var manifest: Dictionary = sender.get_hosted_manifest()
	var manifest_pkt: PackedByteArray = PackedByteArray([LevelTransferManager.PacketType.MANIFEST])
	manifest_pkt.append_array(JSON.stringify(manifest).to_utf8_buffer())
	receiver.handle_packet(1, manifest_pkt)

	var tampered_bytes: PackedByteArray = "{\"schema_version\": 1}".to_utf8_buffer()
	var tampered_compressed: PackedByteArray = tampered_bytes.compress(int(manifest["compression_mode"]))
	var bad_chunk: PackedByteArray = LevelTransferManager._encode_chunk_packet(
		str(manifest["sha256"]), 0, int(manifest["chunk_count"]), tampered_compressed
	)
	receiver.handle_packet(1, bad_chunk)
	_check(failures.size() == 3, "Tampered chunk payload fails size/SHA-256 validation")
	_check(
		not FileAccess.file_exists(receiver.cache_path_for(str(manifest["sha256"]))),
		"Rejected transfer never writes partial or tampered file to cache"
	)

	sender.dispose()
	receiver.dispose()
	MpTestHarness._remove_dir_recursive(test_cache)


func _build_large_v1_level(title: String, tile_count: int) -> Dictionary:
	var tiles: Array[Dictionary] = []
	for i: int in tile_count:
		var hash_val: int = (i * 2654435761) & 0x7fffffff
		tiles.append({
			"x": (i % 60) * 16 + (hash_val % 3),
			"y": 352 - int(i / 60.0) * 16,
			"variant": hash_val % 17,
			"props": {"tag": "t_%d_%d" % [i, hash_val]},
		})
	return {
		"schema_version": 1,
		"meta": {"title": title, "author": "TestAuthor", "description": "Loopback test level"},
		"settings": {"theme": "ground", "game_style": "smb", "time_limit": 300},
		"tiles": tiles,
		"entities": [],
		"links": [],
	}


func _encode_legacy_swe(source: Dictionary, key: String) -> PackedByteArray:
	var b64: String = Marshalls.utf8_to_base64(JSON.stringify(source))
	var mac: PackedByteArray = Crypto.new().hmac_digest(
		HashingContext.HASH_SHA1, key.to_utf8_buffer(), b64.to_utf8_buffer()
	)
	var bytes: PackedByteArray = (b64 + mac.hex_encode()).to_utf8_buffer()
	bytes.append(0)
	return bytes


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", label)
