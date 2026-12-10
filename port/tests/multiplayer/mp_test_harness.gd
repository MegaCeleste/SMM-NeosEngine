class_name MpTestHarness
extends RefCounted
## In-process loopback test harness for Dedicated/Listen hosts and multiple ENet clients.

const BASE_TEST_PORT: int = 19200
const PORT_SEARCH_COUNT: int = 80

var host: NetSessionManager = null
var clients: Array[NetSessionManager] = []
var bound_port: int = 0

var _root_cache_dir: String = ""


func _init() -> void:
	_root_cache_dir = "user://mp_test_cache_%s" % Crypto.new().generate_random_bytes(6).hex_encode()
	DirAccess.make_dir_recursive_absolute(_root_cache_dir)


func start_dedicated_host(max_players: int = 4, overrides: Dictionary = {}) -> Error:
	dispose_sessions()
	return _start_host(true, max_players, overrides)


func start_listen_host(max_players: int = 4, overrides: Dictionary = {}) -> Error:
	dispose_sessions()
	return _start_host(false, max_players, overrides)


func add_client(player_name: String, character_id: int = 0, reconnect_token: String = "") -> NetSessionManager:
	var client: NetSessionManager = NetSessionManager.new()
	client.level_transfer.cache_dir = _root_cache_dir.path_join("client_%d" % clients.size())
	client.countdown_duration_sec = 0.05
	clients.append(client)
	var err: Error = client.connect_to_server("127.0.0.1", bound_port, player_name, character_id, reconnect_token)
	if err != OK:
		return client
	return client


func step_network(steps: int, delta: float = 1.0 / 60.0) -> void:
	for _i: int in steps:
		if host != null:
			host.poll(delta)
		for client: NetSessionManager in clients:
			if client != null:
				client.poll(delta)


func wait_until(predicate: Callable, max_steps: int = 400, delta: float = 1.0 / 60.0) -> bool:
	for _i: int in max_steps:
		step_network(1, delta)
		if bool(predicate.call()):
			return true
		OS.delay_msec(2)
	return bool(predicate.call())


func dispose_sessions() -> void:
	for client: NetSessionManager in clients:
		if client != null:
			client.dispose()
	clients.clear()
	if host != null:
		host.dispose()
		host = null
	bound_port = 0


func dispose() -> void:
	dispose_sessions()
	if not _root_cache_dir.is_empty():
		_remove_dir_recursive(_root_cache_dir)
		_root_cache_dir = ""


func _start_host(dedicated: bool, max_players: int, overrides: Dictionary) -> Error:
	for offset: int in PORT_SEARCH_COUNT:
		var candidate_port: int = BASE_TEST_PORT + offset
		var candidate: NetSessionManager = NetSessionManager.new()
		candidate.countdown_duration_sec = float(overrides.get("countdown_duration_sec", 0.05))
		candidate.level_transfer.cache_dir = _root_cache_dir.path_join("host")
		if overrides.has("chunk_size"):
			candidate.level_transfer.chunk_size = int(overrides["chunk_size"])
		var cfg: Dictionary = overrides.duplicate()
		cfg["port"] = candidate_port
		cfg["max_players"] = max_players
		var err: Error = candidate.start_dedicated_server(cfg) if dedicated else candidate.start_listen_server(cfg)
		if err == OK:
			host = candidate
			bound_port = candidate_port
			return OK
		candidate.dispose()
	return ERR_CANT_CREATE


static func _remove_dir_recursive(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for file_name: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file_name))
	for sub_dir: String in DirAccess.get_directories_at(path):
		_remove_dir_recursive(path.path_join(sub_dir))
	DirAccess.remove_absolute(path)
