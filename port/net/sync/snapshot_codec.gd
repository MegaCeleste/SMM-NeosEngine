class_name SnapshotCodec
extends RefCounted
## Little-endian wire format. Positions use signed quarter-pixel 32-bit values.

const FIELDS: Array[String] = ["x", "y", "vx", "sprite", "sx", "flags", "extra"]
const ALL_FIELDS: int = 127
const SPAWN_DEFAULTS: Dictionary = {
	"vx": 0, "vy": 0, "sprite": -1, "frame": 0, "sx": 256, "sy": 256, "extra": 0,
}
const MAX_ENTITIES: int = 4096
const MAX_PACKET: int = 262144


static func encode(tick: int, base_tick: int, ack: int, clock: int, flags: int,
		current: Dictionary, baseline: Dictionary, world: Dictionary) -> PackedByteArray:
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.put_u32(tick)
	b.put_u32(base_tick)
	b.put_u32(ack)
	b.put_u16(clampi(clock, 0, 65535))
	b.put_u8(flags & 255)
	var spawns: Array[int] = []
	var updates: Dictionary[int, int] = {}
	var despawns: Array[int] = []
	for id: int in current:
		var state: Dictionary = current[id]
		var old: Dictionary = baseline.get(id, {})
		if old.is_empty():
			spawns.append(id)
			var spawn_mask: int = _spawn_mask(state)
			if spawn_mask != 0:
				updates[id] = spawn_mask
		else:
			var mask: int = _mask(state, old)
			if mask != 0:
				updates[id] = mask
	for id: int in baseline:
		if not current.has(id):
			despawns.append(id)
	if maxi(spawns.size(), maxi(updates.size(), despawns.size())) > MAX_ENTITIES:
		return PackedByteArray()
	b.put_u16(spawns.size())
	for id: int in spawns:
		var state: Dictionary = current[id]
		b.put_u32(id)
		b.put_u16(state.type)
		b.put_32(state.x)
		b.put_32(state.y)
		b.put_u16(state.flags)
	b.put_u16(updates.size())
	for id: int in updates:
		b.put_u32(id)
		b.put_u16(updates[id])
		_write_fields(b, current[id], updates[id])
	b.put_u16(despawns.size())
	for id: int in despawns:
		b.put_u32(id)
		b.put_u8(0 if world.has(id) else 1)
	return b.data_array


static func _mask(state: Dictionary, old: Dictionary) -> int:
	var mask: int = 0
	for bit: int in FIELDS.size():
		var field: String = FIELDS[bit]
		if state[field] != old[field]:
			mask |= 1 << bit
	if state.vy != old.vy:
		mask |= 4
	if state.frame != old.frame:
		mask |= 8
	if state.sy != old.sy:
		mask |= 16
	return mask


static func _spawn_mask(state: Dictionary) -> int:
	var mask: int = 0
	if state.vx != SPAWN_DEFAULTS.vx or state.vy != SPAWN_DEFAULTS.vy:
		mask |= 4
	if state.sprite != SPAWN_DEFAULTS.sprite or state.frame != SPAWN_DEFAULTS.frame:
		mask |= 8
	if state.sx != SPAWN_DEFAULTS.sx or state.sy != SPAWN_DEFAULTS.sy:
		mask |= 16
	if state.extra != SPAWN_DEFAULTS.extra:
		mask |= 64
	return mask


## Unpack the 32-bit player_extra bitfield written by PlayerBase.net_sync_extra().
static func decode_player_extra(extra: int) -> Dictionary:
	return {
		"slot": extra & 0x3,
		"powerup": (extra >> 2) & 0xFF,
		"character": (extra >> 10) & 0xF,
		"state": (extra >> 14) & 0xF,
		"facing": -1 if (extra & (1 << 18)) != 0 else 1,
		"has_star": (extra & (1 << 19)) != 0,
	}


static func _write_fields(b: StreamPeerBuffer, s: Dictionary, m: int) -> void:
	if m & 1:
		b.put_32(s.x)
	if m & 2:
		b.put_32(s.y)
	if m & 4:
		b.put_16(s.vx)
		b.put_16(s.vy)
	if m & 8:
		b.put_32(s.sprite)
		b.put_16(s.frame)
	if m & 16:
		b.put_16(s.sx)
		b.put_16(s.sy)
	if m & 32:
		b.put_u16(s.flags)
	if m & 64:
		b.put_u32(s.extra)


static func decode(packet: PackedByteArray, histories: Dictionary) -> Dictionary:
	if packet.size() < 21 or packet.size() > MAX_PACKET:
		return {}
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.data_array = packet
	var tick: int = b.get_u32()
	var base_tick: int = b.get_u32()
	var ack: int = b.get_u32()
	var clock: int = b.get_u16()
	var flags: int = b.get_u8()
	if tick == 0 or base_tick >= tick or (base_tick != 0 and not histories.has(base_tick)):
		return {}
	var states: Dictionary = {} if base_tick == 0 else histories[base_tick].duplicate(false)
	var spawned: int = b.get_u16()
	if spawned > MAX_ENTITIES or b.get_available_bytes() < spawned * 16 + 4:
		return {}
	for i: int in spawned:
		var id: int = b.get_u32()
		if id == 0 or states.has(id):
			return {}
		states[id] = {"type": b.get_u16(), "x": b.get_32(), "y": b.get_32(), "flags": b.get_u16(),
			"vx": 0, "vy": 0, "sprite": -1, "frame": 0, "sx": 256, "sy": 256, "extra": 0}
	var updated: int = b.get_u16()
	if updated > MAX_ENTITIES:
		return {}
	for i: int in updated:
		if b.get_available_bytes() < 8:
			return {}
		var id: int = b.get_u32()
		var mask: int = b.get_u16()
		if not states.has(id) or mask == 0 or mask & ~ALL_FIELDS:
			return {}
		var entity_state: Dictionary = (states[id] as Dictionary).duplicate(false)
		if not _read_fields(b, entity_state, mask):
			return {}
		states[id] = entity_state
	if b.get_available_bytes() < 2:
		return {}
	var removed: int = b.get_u16()
	if removed > MAX_ENTITIES or b.get_available_bytes() != removed * 5:
		return {}
	var reasons: Dictionary = {}
	for i: int in removed:
		var id: int = b.get_u32()
		var reason: int = b.get_u8()
		if not states.has(id) or reason > 1:
			return {}
		states.erase(id)
		reasons[id] = reason
	if states.size() > MAX_ENTITIES:
		return {}
	return {"tick": tick, "base": base_tick, "ack": ack, "clock": clock, "flags": flags,
		"states": states, "reasons": reasons}


static func _read_fields(b: StreamPeerBuffer, s: Dictionary, m: int) -> bool:
	var sizes: Array[int] = [4, 4, 4, 6, 4, 2, 4]
	var needed: int = 0
	for bit: int in sizes.size():
		if m & (1 << bit):
			needed += sizes[bit]
	if b.get_available_bytes() < needed + 2:
		return false
	if m & 1:
		s.x = b.get_32()
	if m & 2:
		s.y = b.get_32()
	if m & 4:
		s.vx = b.get_16()
		s.vy = b.get_16()
	if m & 8:
		s.sprite = b.get_32()
		s.frame = b.get_16()
	if m & 16:
		s.sx = b.get_16()
		s.sy = b.get_16()
	if m & 32:
		s.flags = b.get_u16()
	if m & 64:
		s.extra = b.get_u32()
	return true
