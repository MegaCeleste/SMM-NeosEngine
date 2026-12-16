class_name AudioManager
extends RefCounted
## Owns playback handles, players and cached audio streams.

const FIRST_HANDLE: int = 100000

var _sound_defs: Array = []
var _audio_root: Node = null
var _streams: Dictionary = {}  ## [sound, loop] → AudioStream
var _players: Dictionary = {}  ## Handle to player
var _handle_sound: Dictionary = {}  ## Handle to sound ID
var _handle_gain: Dictionary = {}  ## Handle to linear gain
var _handles_by_sound: Dictionary = {}  ## Sound ID to Array[int] of handles
var _looping_handles: Dictionary = {}  ## Handle to true for looping sounds
var _asset_gain: Dictionary = {}  ## Sound ID to linear gain override
var _asset_pitch: Dictionary = {}
var _next_handle: int = FIRST_HANDLE
var _master_gain: float = 1.0


func initialize(parent: Node, definitions: Array) -> void:
	_sound_defs = definitions
	_audio_root = Node.new()
	_audio_root.name = "GMAudio"
	parent.add_child(_audio_root)


func _stream_for(snd: int, loop: bool) -> AudioStream:
	var key: int = snd * 2 + (1 if loop else 0)
	if _streams.has(key):
		return _streams[key]
	var path: String = "res://" + String(_sound_defs[snd][1]).trim_prefix("res://")
	var st: AudioStream = null
	if ResourceLoader.exists(path):
		st = load(path) as AudioStream
	if st == null:
		push_warning("GM.audio: Missing audio stream %s" % path)
		_streams[key] = null
		return null
	if loop:
		st = st.duplicate() as AudioStream
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = true
		elif st is AudioStreamMP3:
			(st as AudioStreamMP3).loop = true
		elif st is AudioStreamWAV:
			var w: AudioStreamWAV = st
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			var bytes_per_frame: int = (2 if w.format == AudioStreamWAV.FORMAT_16_BITS else 1) * (2 if w.stereo else 1)
			w.loop_end = w.data.size() / bytes_per_frame
	_streams[key] = st
	return st


func _handles_of(id: int) -> Array:
	if id >= FIRST_HANDLE:
		return [id] if _players.has(id) else []
	var handles: Array = _handles_by_sound.get(id, [])
	return handles.duplicate()


func _apply_volume(h: int) -> void:
	var p: AudioStreamPlayer = _players[h]
	var snd: int = _handle_sound[h]
	var g: float = float(_handle_gain[h]) * float(_asset_gain.get(snd, _sound_defs[snd][2])) * _master_gain
	p.volume_db = linear_to_db(maxf(g, 0.00001))


func _on_player_finished(h: int) -> void:
	if _players.has(h):
		var player: AudioStreamPlayer = _players[h]
		player.stream = null
		player.queue_free()
		var snd: int = int(_handle_sound[h])
		_players.erase(h)
		_handle_sound.erase(h)
		_handle_gain.erase(h)
		_looping_handles.erase(h)
		var handles: Array = _handles_by_sound.get(snd, [])
		handles.erase(h)
		if handles.is_empty():
			_handles_by_sound.erase(snd)


func audio_play_sound(snd: int, _priority: float, loop: Variant) -> int:
	if not is_instance_valid(_audio_root) or snd < 0 or snd >= _sound_defs.size():
		return -1
	var loops: bool = bool(loop)
	var st: AudioStream = _stream_for(snd, loops)
	var h: int = _next_handle
	_next_handle += 1
	if st == null:
		return h
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.stream = st
	p.pitch_scale = float(_asset_pitch.get(snd, 1.0))
	_audio_root.add_child(p)
	_players[h] = p
	_handle_sound[h] = snd
	_handle_gain[h] = 1.0
	if loops:
		_looping_handles[h] = true
	var handles: Array = _handles_by_sound.get(snd, [])
	if handles.is_empty() and not _handles_by_sound.has(snd):
		handles = []
		_handles_by_sound[snd] = handles
	handles.append(h)
	_apply_volume(h)
	p.finished.connect(_on_player_finished.bind(h))
	p.play()
	return h


func audio_stop_sound(id: int) -> void:
	for h: int in _handles_of(id):
		if not _players.has(h):
			continue
		var p: AudioStreamPlayer = _players[h]
		p.stop()
		_on_player_finished(h)


func audio_stop_loops() -> void:
	for h: int in _looping_handles.keys():
		if not _players.has(h):
			continue
		(_players[h] as AudioStreamPlayer).stop()
		_on_player_finished(h)


func audio_stop_all() -> void:
	for h: int in _players.keys():
		(_players[h] as AudioStreamPlayer).stop()
		_on_player_finished(h)


func dispose() -> void:
	audio_stop_all()
	_streams.clear()
	if is_instance_valid(_audio_root):
		_audio_root.queue_free()
		_audio_root = null


## Paused sounds still count as playing.
func audio_is_playing(id: int) -> bool:
	if id >= FIRST_HANDLE:
		return _players.has(id)
	var handles: Array = _handles_by_sound.get(id, [])
	return not handles.is_empty()


func audio_is_paused(id: int) -> bool:
	for h: int in _handles_of(id):
		if (_players[h] as AudioStreamPlayer).stream_paused:
			return true
	return false


func audio_pause_sound(id: int) -> void:
	for h: int in _handles_of(id):
		(_players[h] as AudioStreamPlayer).stream_paused = true


func audio_resume_sound(id: int) -> void:
	for h: int in _handles_of(id):
		(_players[h] as AudioStreamPlayer).stream_paused = false


func audio_sound_pitch(id: int, pitch: float) -> void:
	if id < FIRST_HANDLE:
		_asset_pitch[id] = pitch
	for h: int in _handles_of(id):
		(_players[h] as AudioStreamPlayer).pitch_scale = maxf(pitch, 0.01)


## Apply the target gain immediately, regardless of the requested fade duration.
func audio_sound_gain(id: int, gain: float, _time_ms: float) -> void:
	if id < FIRST_HANDLE:
		_asset_gain[id] = gain
		var handles: Array = _handles_by_sound.get(id, [])
		for h: int in handles:
			_apply_volume(h)
	else:
		_handle_gain[id] = gain
		if _players.has(id):
			_apply_volume(id)


func audio_master_gain(gain: float) -> void:
	_master_gain = gain
	for h: int in _players:
		_apply_volume(h)


func audio_sound_set_track_position(id: int, seconds: float) -> void:
	for h: int in _handles_of(id):
		(_players[h] as AudioStreamPlayer).seek(seconds)
