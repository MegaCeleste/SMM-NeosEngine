class_name LevelTransferManager
extends RefCounted
## Handles schema-v1 level normalization, compression, chunked transfer, and SHA-256 caching.

signal manifest_received(manifest: Dictionary)
signal progress_changed(peer_id: int, received_chunks: int, total_chunks: int)
signal peer_upload_progress(peer_id: int, sent_chunks: int, total_chunks: int)
signal level_ready(sha256: String, cache_path: String, document: Dictionary, from_cache: bool)
signal peer_level_ready(peer_id: int, sha256: String, from_cache: bool)
signal transfer_failed(peer_id: int, reason: String)

enum PacketType {
	MANIFEST = 1,
	CACHED_OK = 2,
	REQUEST_CHUNKS = 3,
	CHUNK = 4,
	TRANSFER_ACK = 5,
}

const DEFAULT_CACHE_DIR: String = "user://net_cache/levels"
const DEFAULT_CHUNK_SIZE: int = 16384
const MAX_COMPRESSED_BYTES: int = 2 * 1024 * 1024
const MAX_UNCOMPRESSED_BYTES: int = 8 * 1024 * 1024
const DEFAULT_COMPRESSION_MODE: int = FileAccess.COMPRESSION_ZSTD
const CHUNKS_PER_POLL: int = 4
const DEFAULT_LEGACY_SWE_KEY: String = "2559F35097-2021"
const SHA256_HEX_LENGTH: int = 64

var cache_dir: String = DEFAULT_CACHE_DIR
var chunk_size: int = DEFAULT_CHUNK_SIZE
var max_compressed_bytes: int = MAX_COMPRESSED_BYTES
var max_uncompressed_bytes: int = MAX_UNCOMPRESSED_BYTES
var compression_mode: int = DEFAULT_COMPRESSION_MODE

var total_chunks_sent: int = 0
var total_chunks_received: int = 0
var last_transfer_from_cache: bool = false

var _transport: TransportAdapter = null
var _hosted_manifest: Dictionary = {}
var _hosted_document: Dictionary = {}
var _hosted_compressed: PackedByteArray = PackedByteArray()
var _hosted_sha256: String = ""
var _peer_uploads: Dictionary[int, Dictionary] = {}
var _incoming: Dictionary = {}


func _init(transport: TransportAdapter = null) -> void:
	_transport = transport


func set_transport(transport: TransportAdapter) -> void:
	_transport = transport


func prepare_level_file(directory: String, filename: String, legacy_key: String = "") -> String:
	var effective_key: String = legacy_key
	if effective_key.is_empty():
		effective_key = G.editor.drez if not G.editor.drez.is_empty() else DEFAULT_LEGACY_SWE_KEY
	var loaded: LevelCodecV1.Result = LevelFiles.read(directory, filename, effective_key)
	if not loaded.succeeded():
		return loaded.error
	return prepare_level_document(loaded.document, LevelFiles.title_of(filename))


func prepare_level_document(document: Dictionary, title_fallback: String = "") -> String:
	var checked: LevelCodecV1.Result = LevelCodecV1.validate(document)
	if not checked.succeeded():
		return checked.error
	var normalized: Dictionary = checked.document.duplicate(true)
	normalized["schema_version"] = LevelMigrations.CURRENT_VERSION
	var meta: Dictionary = normalized.get("meta", {})
	if str(meta.get("title", "")).strip_edges().is_empty() and not title_fallback.is_empty():
		meta = meta.duplicate()
		meta["title"] = title_fallback
		normalized["meta"] = meta
	var canonical_json: String = JSON.stringify(normalized, "", true, true)
	var uncompressed: PackedByteArray = canonical_json.to_utf8_buffer()
	if uncompressed.is_empty() or uncompressed.size() > max_uncompressed_bytes:
		return "Level exceeds MAX_UNCOMPRESSED_BYTES (%d)." % max_uncompressed_bytes
	var compressed: PackedByteArray = uncompressed.compress(compression_mode)
	if compressed.is_empty() or compressed.size() > max_compressed_bytes:
		return "Compressed level exceeds MAX_COMPRESSED_BYTES (%d)." % max_compressed_bytes
	var digest: String = compute_sha256(uncompressed)
	var effective_chunk_size: int = maxi(256, chunk_size)
	var chunk_count: int = maxi(1, ceili(float(compressed.size()) / float(effective_chunk_size)))
	var settings: Dictionary = normalized.get("settings", {})
	_hosted_document = normalized
	_hosted_compressed = compressed
	_hosted_sha256 = digest
	_hosted_manifest = {
		"sha256": digest,
		"uncompressed_bytes": uncompressed.size(),
		"compressed_bytes": compressed.size(),
		"chunk_size": effective_chunk_size,
		"chunk_count": chunk_count,
		"compression_mode": compression_mode,
		"title": str(normalized["meta"].get("title", title_fallback)),
		"style": str(settings.get("game_style", "smb")),
	}
	_peer_uploads.clear()
	return ""


func has_hosted_level() -> bool:
	return not _hosted_sha256.is_empty() and not _hosted_compressed.is_empty()


func get_hosted_manifest() -> Dictionary:
	return _hosted_manifest.duplicate()


func get_hosted_document() -> Dictionary:
	return _hosted_document.duplicate(true)


func get_hosted_sha256() -> String:
	return _hosted_sha256


func send_manifest_to_peer(peer_id: int) -> Error:
	if _transport == null or not has_hosted_level():
		return ERR_UNCONFIGURED
	_peer_uploads.erase(peer_id)
	return _send_control_json(peer_id, PacketType.MANIFEST, _hosted_manifest)


func send_manifest_to_peers(peer_ids: PackedInt32Array) -> void:
	for peer_id: int in peer_ids:
		send_manifest_to_peer(peer_id)


func clear_peer_state(peer_id: int) -> void:
	_peer_uploads.erase(peer_id)


func get_peer_upload_progress(peer_id: int) -> float:
	if not _peer_uploads.has(peer_id):
		return 0.0
	var chunk_count: int = maxi(1, int(_hosted_manifest.get("chunk_count", 1)))
	var next_chunk: int = int(_peer_uploads[peer_id].get("next_chunk", 0))
	return clampf(float(next_chunk) / float(chunk_count), 0.0, 1.0)


func poll(_delta: float) -> void:
	if _transport == null or _peer_uploads.is_empty() or not has_hosted_level():
		return
	var chunk_sz: int = int(_hosted_manifest.get("chunk_size", DEFAULT_CHUNK_SIZE))
	var chunk_count: int = int(_hosted_manifest.get("chunk_count", 1))
	var finished_peers: Array[int] = []
	for peer_id: int in _peer_uploads.keys():
		var upload: Dictionary = _peer_uploads[peer_id]
		var next_chunk: int = int(upload.get("next_chunk", 0))
		var sent_this_poll: int = 0
		while next_chunk < chunk_count and sent_this_poll < CHUNKS_PER_POLL:
			var offset: int = next_chunk * chunk_sz
			var end_idx: int = mini(offset + chunk_sz, _hosted_compressed.size())
			var slice: PackedByteArray = _hosted_compressed.slice(offset, end_idx)
			var packet: PackedByteArray = _encode_chunk_packet(_hosted_sha256, next_chunk, chunk_count, slice)
			var err: Error = _transport.send_packet(
				peer_id,
				TransportAdapter.CHANNEL_LEVEL,
				packet,
				TransportAdapter.TransferMode.RELIABLE_ORDERED
			)
			if err != OK:
				break
			total_chunks_sent += 1
			next_chunk += 1
			sent_this_poll += 1
		upload["next_chunk"] = next_chunk
		if sent_this_poll > 0:
			peer_upload_progress.emit(peer_id, next_chunk, chunk_count)
		if next_chunk >= chunk_count:
			finished_peers.append(peer_id)
	for peer_id: int in finished_peers:
		_peer_uploads.erase(peer_id)


func handle_packet(peer_id: int, payload: PackedByteArray) -> void:
	if payload.is_empty():
		return
	var packet_type: int = int(payload[0])
	if packet_type == PacketType.CHUNK:
		_handle_chunk_packet(peer_id, payload)
		return
	var body_text: String = payload.slice(1).get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(body_text)
	if not parsed is Dictionary:
		_fail_transfer(peer_id, "Malformed level transfer control packet.")
		return
	var data: Dictionary = parsed
	match packet_type:
		PacketType.MANIFEST:
			_handle_manifest_packet(peer_id, data)
		PacketType.CACHED_OK:
			_handle_cached_ok(peer_id, data)
		PacketType.REQUEST_CHUNKS:
			_handle_request_chunks(peer_id, data)
		PacketType.TRANSFER_ACK:
			_handle_transfer_ack(peer_id, data)
		_:
			_fail_transfer(peer_id, "Unknown level transfer packet type: %d." % packet_type)


func cache_path_for(sha256: String) -> String:
	return cache_dir.path_join(sha256 + LevelCodecV1.EXTENSION)


func try_load_cached_level(sha256: String) -> LevelCodecV1.Result:
	if not is_valid_sha256(sha256):
		return LevelCodecV1.Result.new({}, "Invalid level SHA-256.")
	var path: String = cache_path_for(sha256)
	if not FileAccess.file_exists(path):
		return LevelCodecV1.Result.new({}, "Cached level not found.")
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return LevelCodecV1.Result.new({}, "Could not open cached level.")
	var raw_bytes: PackedByteArray = file.get_buffer(file.get_length())
	file.close()
	if compute_sha256(raw_bytes) != sha256:
		return LevelCodecV1.Result.new({}, "Cached level SHA-256 mismatch.")
	return LevelCodecV1.decode(raw_bytes.get_string_from_utf8())


func reset_incoming() -> void:
	_incoming.clear()


func dispose() -> void:
	_peer_uploads.clear()
	_incoming.clear()
	_hosted_manifest.clear()
	_hosted_document.clear()
	_hosted_compressed = PackedByteArray()
	_hosted_sha256 = ""
	_transport = null


static func compute_sha256(bytes: PackedByteArray) -> String:
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish().hex_encode()


static func is_valid_sha256(value: String) -> bool:
	if value.length() != SHA256_HEX_LENGTH:
		return false
	for i: int in value.length():
		var code: int = value.unicode_at(i)
		var is_digit: bool = code >= 48 and code <= 57
		var is_lower_hex: bool = code >= 97 and code <= 102
		if not is_digit and not is_lower_hex:
			return false
	return true


func _handle_manifest_packet(peer_id: int, manifest: Dictionary) -> void:
	var validation_error: String = _validate_manifest(manifest)
	if not validation_error.is_empty():
		_incoming.clear()
		_send_transfer_ack(peer_id, str(manifest.get("sha256", "")), false, validation_error)
		transfer_failed.emit(peer_id, validation_error)
		return
	manifest_received.emit(manifest.duplicate())
	var sha256: String = str(manifest["sha256"])
	var cached: LevelCodecV1.Result = try_load_cached_level(sha256)
	if cached.succeeded():
		_incoming.clear()
		last_transfer_from_cache = true
		_send_control_json(peer_id, PacketType.CACHED_OK, {"sha256": sha256})
		progress_changed.emit(peer_id, int(manifest["chunk_count"]), int(manifest["chunk_count"]))
		level_ready.emit(sha256, cache_path_for(sha256), cached.document, true)
		return
	var chunk_count: int = int(manifest["chunk_count"])
	var chunks: Array[PackedByteArray] = []
	chunks.resize(chunk_count)
	_incoming = {
		"peer_id": peer_id,
		"manifest": manifest.duplicate(),
		"chunks": chunks,
		"received_count": 0,
		"received_bytes": 0,
	}
	last_transfer_from_cache = false
	progress_changed.emit(peer_id, 0, chunk_count)
	_send_control_json(peer_id, PacketType.REQUEST_CHUNKS, {"sha256": sha256, "start_chunk": 0})


func _handle_cached_ok(peer_id: int, data: Dictionary) -> void:
	var sha256: String = str(data.get("sha256", ""))
	if sha256 != _hosted_sha256:
		_fail_transfer(peer_id, "Peer reported CACHED_OK for unexpected level hash.")
		return
	_peer_uploads.erase(peer_id)
	peer_level_ready.emit(peer_id, sha256, true)


func _handle_request_chunks(peer_id: int, data: Dictionary) -> void:
	if not has_hosted_level():
		return
	var sha256: String = str(data.get("sha256", ""))
	if sha256 != _hosted_sha256:
		_fail_transfer(peer_id, "Peer requested chunks for unexpected level hash.")
		return
	var chunk_count: int = int(_hosted_manifest.get("chunk_count", 1))
	var start_chunk: int = clampi(int(data.get("start_chunk", 0)), 0, chunk_count)
	_peer_uploads[peer_id] = {"next_chunk": start_chunk}


func _handle_transfer_ack(peer_id: int, data: Dictionary) -> void:
	var ok: bool = bool(data.get("ok", false))
	var sha256: String = str(data.get("sha256", ""))
	if not ok:
		_peer_uploads.erase(peer_id)
		transfer_failed.emit(peer_id, str(data.get("error", "Client rejected level transfer.")))
		return
	if sha256 != _hosted_sha256:
		_fail_transfer(peer_id, "Peer ACKed unexpected level hash.")
		return
	_peer_uploads.erase(peer_id)
	peer_level_ready.emit(peer_id, sha256, false)


func _handle_chunk_packet(peer_id: int, payload: PackedByteArray) -> void:
	if _incoming.is_empty():
		return
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = payload
	buffer.get_u8()
	if buffer.get_available_bytes() < 2:
		_reject_incoming(peer_id, "Truncated chunk header.")
		return
	var sha_len: int = buffer.get_u16()
	if sha_len != SHA256_HEX_LENGTH or buffer.get_available_bytes() < sha_len + 8:
		_reject_incoming(peer_id, "Invalid chunk SHA-256 header.")
		return
	var sha_bytes: PackedByteArray = buffer.get_data(sha_len)[1]
	var sha256: String = sha_bytes.get_string_from_utf8()
	var chunk_index: int = buffer.get_u32()
	var chunk_count: int = buffer.get_u32()
	var chunk_data: PackedByteArray = payload.slice(buffer.get_position())

	var manifest: Dictionary = _incoming["manifest"]
	var expected_sha: String = str(manifest["sha256"])
	var expected_count: int = int(manifest["chunk_count"])
	var expected_chunk_sz: int = int(manifest["chunk_size"])
	var expected_compressed_bytes: int = int(manifest["compressed_bytes"])
	if sha256 != expected_sha or chunk_count != expected_count:
		_reject_incoming(peer_id, "Chunk metadata mismatch.")
		return
	if chunk_index < 0 or chunk_index >= expected_count:
		_reject_incoming(peer_id, "Chunk index out of bounds.")
		return
	if chunk_data.is_empty() or chunk_data.size() > expected_chunk_sz:
		_reject_incoming(peer_id, "Chunk size out of bounds.")
		return
	var chunks: Array[PackedByteArray] = _incoming["chunks"]
	if not chunks[chunk_index].is_empty():
		return
	var next_bytes: int = int(_incoming["received_bytes"]) + chunk_data.size()
	if next_bytes > expected_compressed_bytes:
		_reject_incoming(peer_id, "Received chunks exceed declared compressed_bytes.")
		return
	chunks[chunk_index] = chunk_data
	_incoming["received_bytes"] = next_bytes
	var received_count: int = int(_incoming["received_count"]) + 1
	_incoming["received_count"] = received_count
	total_chunks_received += 1
	progress_changed.emit(peer_id, received_count, expected_count)

	if received_count == expected_count:
		_finalize_incoming(peer_id)


func _finalize_incoming(peer_id: int) -> void:
	var manifest: Dictionary = _incoming["manifest"]
	var expected_sha: String = str(manifest["sha256"])
	var expected_compressed: int = int(manifest["compressed_bytes"])
	var expected_uncompressed: int = int(manifest["uncompressed_bytes"])
	var mode: int = int(manifest["compression_mode"])
	var chunks: Array[PackedByteArray] = _incoming["chunks"]

	var compressed: PackedByteArray = PackedByteArray()
	for part: PackedByteArray in chunks:
		compressed.append_array(part)
	if compressed.size() != expected_compressed:
		_reject_incoming(peer_id, "Reassembled compressed size mismatch.")
		return
	var raw_bytes: PackedByteArray = compressed.decompress(expected_uncompressed, mode)
	if raw_bytes.size() != expected_uncompressed:
		_reject_incoming(peer_id, "Level decompression failed or size mismatch.")
		return
	if compute_sha256(raw_bytes) != expected_sha:
		_reject_incoming(peer_id, "Decompressed level SHA-256 verification failed.")
		return
	var decoded: LevelCodecV1.Result = LevelCodecV1.decode(raw_bytes.get_string_from_utf8())
	if not decoded.succeeded():
		_reject_incoming(peer_id, "Level Schema v1 validation failed: %s" % decoded.error)
		return
	var write_err: String = _write_cache_atomic(expected_sha, raw_bytes)
	if not write_err.is_empty():
		_reject_incoming(peer_id, "Failed to write level cache: %s" % write_err)
		return
	_incoming.clear()
	_send_transfer_ack(peer_id, expected_sha, true, "")
	level_ready.emit(expected_sha, cache_path_for(expected_sha), decoded.document, false)


func _reject_incoming(peer_id: int, reason: String) -> void:
	var sha256: String = ""
	if not _incoming.is_empty():
		var manifest: Dictionary = _incoming.get("manifest", {})
		sha256 = str(manifest.get("sha256", ""))
	_incoming.clear()
	_send_transfer_ack(peer_id, sha256, false, reason)
	transfer_failed.emit(peer_id, reason)


func _fail_transfer(peer_id: int, reason: String) -> void:
	transfer_failed.emit(peer_id, reason)


func _validate_manifest(manifest: Dictionary) -> String:
	var sha256: String = str(manifest.get("sha256", ""))
	if not is_valid_sha256(sha256):
		return "Invalid manifest sha256."
	var uncompressed_bytes: int = int(manifest.get("uncompressed_bytes", 0))
	if uncompressed_bytes <= 0 or uncompressed_bytes > max_uncompressed_bytes:
		return "Manifest uncompressed_bytes out of allowed range."
	var compressed_bytes: int = int(manifest.get("compressed_bytes", 0))
	if compressed_bytes <= 0 or compressed_bytes > max_compressed_bytes:
		return "Manifest compressed_bytes out of allowed range."
	var mode: int = int(manifest.get("compression_mode", -1))
	if mode != FileAccess.COMPRESSION_DEFLATE and mode != FileAccess.COMPRESSION_ZSTD:
		return "Unsupported level compression mode."
	var manifest_chunk_size: int = int(manifest.get("chunk_size", 0))
	if manifest_chunk_size <= 0 or manifest_chunk_size > 65536:
		return "Invalid manifest chunk_size."
	var chunk_count: int = int(manifest.get("chunk_count", 0))
	var expected_count: int = ceili(float(compressed_bytes) / float(manifest_chunk_size))
	if chunk_count <= 0 or chunk_count != expected_count:
		return "Invalid manifest chunk_count."
	return ""


func _write_cache_atomic(sha256: String, raw_bytes: PackedByteArray) -> String:
	var dir_err: Error = DirAccess.make_dir_recursive_absolute(cache_dir)
	if dir_err != OK and dir_err != ERR_ALREADY_EXISTS:
		return error_string(dir_err)
	var final_path: String = cache_path_for(sha256)
	var temp_path: String = "%s.%s.tmp" % [final_path, Crypto.new().generate_random_bytes(6).hex_encode()]
	var file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return error_string(FileAccess.get_open_error())
	file.store_buffer(raw_bytes)
	file.flush()
	var status: Error = file.get_error()
	file.close()
	if status == OK:
		status = DirAccess.rename_absolute(temp_path, final_path)
	if status != OK:
		DirAccess.remove_absolute(temp_path)
		return error_string(status)
	return ""


func _send_transfer_ack(peer_id: int, sha256: String, ok: bool, error: String) -> void:
	_send_control_json(peer_id, PacketType.TRANSFER_ACK, {"sha256": sha256, "ok": ok, "error": error})


func _send_control_json(peer_id: int, packet_type: int, data: Dictionary) -> Error:
	if _transport == null:
		return ERR_UNCONFIGURED
	var payload: PackedByteArray = PackedByteArray([packet_type])
	payload.append_array(JSON.stringify(data).to_utf8_buffer())
	return _transport.send_packet(
		peer_id,
		TransportAdapter.CHANNEL_LEVEL,
		payload,
		TransportAdapter.TransferMode.RELIABLE_ORDERED
	)


static func _encode_chunk_packet(
	sha256: String,
	chunk_index: int,
	chunk_count: int,
	slice: PackedByteArray
) -> PackedByteArray:
	var sha_bytes: PackedByteArray = sha256.to_utf8_buffer()
	var header: StreamPeerBuffer = StreamPeerBuffer.new()
	header.put_u8(PacketType.CHUNK)
	header.put_u16(sha_bytes.size())
	header.put_data(sha_bytes)
	header.put_u32(chunk_index)
	header.put_u32(chunk_count)
	var out: PackedByteArray = header.data_array
	out.append_array(slice)
	return out
