class_name PeerSlot
extends RefCounted
## Metadata and connection health for one multiplayer room slot (0..3).

var peer_id: int = 0
var slot_index: int = -1
var player_name: String = ""
var character_id: int = 0
var is_host: bool = false
var is_ready: bool = false
var level_synced: bool = false
var level_progress: float = 0.0
var rtt_ms: float = 0.0
var packet_loss: float = 0.0
var reconnect_token: String = ""
var connected: bool = true
var last_heartbeat_msec: int = 0
var disconnected_at_msec: int = 0
var connection_warning: bool = false


func to_public_dict() -> Dictionary:
	return {
		"peer_id": peer_id,
		"slot_index": slot_index,
		"player_name": player_name,
		"character_id": character_id,
		"is_host": is_host,
		"is_ready": is_ready,
		"level_synced": level_synced,
		"level_progress": level_progress,
		"rtt_ms": rtt_ms,
		"packet_loss": packet_loss,
		"connected": connected,
		"connection_warning": connection_warning,
	}


static func from_public_dict(data: Dictionary) -> PeerSlot:
	var slot: PeerSlot = PeerSlot.new()
	slot.peer_id = int(data.get("peer_id", 0))
	slot.slot_index = int(data.get("slot_index", -1))
	slot.player_name = str(data.get("player_name", ""))
	slot.character_id = int(data.get("character_id", 0))
	slot.is_host = bool(data.get("is_host", false))
	slot.is_ready = bool(data.get("is_ready", false))
	slot.level_synced = bool(data.get("level_synced", false))
	slot.level_progress = float(data.get("level_progress", 0.0))
	slot.rtt_ms = float(data.get("rtt_ms", 0.0))
	slot.packet_loss = float(data.get("packet_loss", 0.0))
	slot.connected = bool(data.get("connected", true))
	slot.connection_warning = bool(data.get("connection_warning", false))
	return slot
