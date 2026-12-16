class_name DedicatedServer
extends Node
## Headless dedicated server entry node and CLI argument parser.

const DEFAULT_PORT: int = 7777
const DEFAULT_MAX_PLAYERS: int = 4
const DEFAULT_LEVEL_DIR: String = "user://levels"
const DEFAULT_SNAPSHOT_RATE: int = 30
const DEFAULT_RULES_PROFILE: String = "smb1_versus"


class Config extends RefCounted:
	var dedicated_server: bool = true
	var port: int = DEFAULT_PORT
	var max_players: int = DEFAULT_MAX_PLAYERS
	var level_dir: String = DEFAULT_LEVEL_DIR
	var snapshot_rate: int = DEFAULT_SNAPSHOT_RATE
	var rules_profile: String = DEFAULT_RULES_PROFILE
	var room_name: String = "SMMNE Dedicated Server"
	var level_filename: String = ""
	var enable_lan_beacon: bool = false
	var max_ticks: int = 0
	var parse_errors: PackedStringArray = PackedStringArray()


var config: Config = Config.new()
var session: NetSessionManager = null
var match_runtime: MultiplayerMatchRuntime = null

var _tick_count: int = 0
var _shutting_down: bool = false


func _ready() -> void:
	GM.auto_tick = false
	var native_ui: Node = get_tree().root.get_node_or_null("NativeUI")
	if native_ui != null:
		native_ui.process_mode = Node.PROCESS_MODE_DISABLED
		if native_ui is CanvasLayer:
			(native_ui as CanvasLayer).visible = false

	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		args = OS.get_cmdline_args()
	config = parse_cli_args(args)
	for parse_err: String in config.parse_errors:
		push_warning("[DedicatedServer] " + parse_err)

	DirAccess.make_dir_recursive_absolute(config.level_dir)
	session = NetSessionManager.new()
	session.lobby_updated.connect(_on_lobby_updated)
	match_runtime = MultiplayerMatchRuntime.new(session, true, config.snapshot_rate)
	var err: Error = session.start_dedicated_server({
		"port": config.port,
		"max_players": config.max_players,
		"room_name": config.room_name,
		"game_mode": config.rules_profile,
		"rules_profile": config.rules_profile,
		"enable_lan_beacon": config.enable_lan_beacon,
		"discovery_port": config.port + 1,
	})
	if err != OK:
		push_error("[DedicatedServer] Failed to start server: %s" % error_string(err))
		shutdown(1)
		return

	_load_initial_level()
	print(
		"[DedicatedServer] Listening on UDP port %d (max_players=%d, snapshot_rate=%d Hz, rules=%s)"
		% [config.port, config.max_players, config.snapshot_rate, config.rules_profile]
	)


func _physics_process(delta: float) -> void:
	if _shutting_down or session == null:
		return
	session.poll(delta)
	if match_runtime != null:
		match_runtime.step(delta)
	if config.max_ticks > 0:
		_tick_count += 1
		if _tick_count >= config.max_ticks:
			shutdown(0)


func _on_lobby_updated(_snapshot: Dictionary) -> void:
	if session == null or session.state != NetSessionManager.State.LOBBY:
		return
	if not session.level_transfer.has_hosted_level():
		return
	var slots: Array[PeerSlot] = session.get_slots()
	if slots.size() < 2:
		return
	for slot: PeerSlot in slots:
		if not slot.connected or not slot.is_ready:
			return
	session.begin_level_transfer()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		shutdown(0)


func _exit_tree() -> void:
	if match_runtime != null:
		match_runtime.dispose()
		match_runtime = null
	if session != null:
		session.dispose()
		session = null


func shutdown(exit_code: int = 0) -> void:
	if _shutting_down:
		return
	_shutting_down = true
	if match_runtime != null:
		match_runtime.dispose()
		match_runtime = null
	if session != null:
		session.dispose()
		session = null
	GM.quit_cleanly(exit_code)


func _load_initial_level() -> void:
	var target_file: String = config.level_filename
	if target_file.is_empty():
		var available: Array[String] = LevelFiles.list(config.level_dir)
		if not available.is_empty():
			target_file = available[0]
	if target_file.is_empty():
		return
	var load_err: String = session.select_level_file(config.level_dir, target_file)
	if load_err.is_empty():
		print("[DedicatedServer] Loaded level '%s' (sha256=%s)" % [target_file, session.active_level_sha256])
	else:
		push_warning("[DedicatedServer] Could not load level '%s': %s" % [target_file, load_err])


static func parse_cli_args(args: PackedStringArray) -> Config:
	var parsed: Config = Config.new()
	var i: int = 0
	while i < args.size():
		var flag: String = args[i]
		match flag:
			"--dedicated-server":
				parsed.dedicated_server = true
			"--lan-beacon":
				parsed.enable_lan_beacon = true
			"--no-lan-beacon":
				parsed.enable_lan_beacon = false
			"--port":
				i += 1
				if i < args.size() and args[i].is_valid_int():
					var raw_port: int = int(args[i])
					if raw_port >= 1 and raw_port <= 65535:
						parsed.port = raw_port
					else:
						parsed.parse_errors.append("Invalid --port '%s'; using %d." % [args[i], parsed.port])
				else:
					parsed.parse_errors.append("Missing integer value for --port.")
			"--max-players":
				i += 1
				if i < args.size() and args[i].is_valid_int():
					parsed.max_players = clampi(int(args[i]), 2, 4)
				else:
					parsed.parse_errors.append("Missing integer value for --max-players.")
			"--level-dir":
				i += 1
				if i < args.size() and not args[i].is_empty():
					parsed.level_dir = args[i]
				else:
					parsed.parse_errors.append("Missing value for --level-dir.")
			"--snapshot-rate":
				i += 1
				if i < args.size() and args[i].is_valid_int():
					var rate: int = int(args[i])
					if rate == 20 or rate == 30:
						parsed.snapshot_rate = rate
					else:
						parsed.parse_errors.append(
							"Unsupported --snapshot-rate '%s'; using %d." % [args[i], parsed.snapshot_rate]
						)
				else:
					parsed.parse_errors.append("Missing integer value for --snapshot-rate.")
			"--rules-profile":
				i += 1
				if i < args.size() and not args[i].is_empty():
					parsed.rules_profile = args[i]
				else:
					parsed.parse_errors.append("Missing value for --rules-profile.")
			"--room-name":
				i += 1
				if i < args.size() and not args[i].is_empty():
					parsed.room_name = args[i].left(48)
				else:
					parsed.parse_errors.append("Missing value for --room-name.")
			"--level":
				i += 1
				if i < args.size() and not args[i].is_empty():
					parsed.level_filename = args[i]
				else:
					parsed.parse_errors.append("Missing value for --level.")
			"--max-ticks":
				i += 1
				if i < args.size() and args[i].is_valid_int():
					parsed.max_ticks = maxi(0, int(args[i]))
				else:
					parsed.parse_errors.append("Missing integer value for --max-ticks.")
			_:
				pass
		i += 1
	return parsed
