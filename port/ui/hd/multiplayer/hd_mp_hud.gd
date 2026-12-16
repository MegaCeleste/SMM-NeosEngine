class_name HdMpHud
extends Control
## Layer-18 in-match multiplayer HUD: top player strip, shared timer, ping/loss, and off-screen pointers.

const TOUCH_TOP_RIGHT_CLEARANCE: int = 110
const POINTER_MARGIN: float = 24.0
const TOUCH_BOTTOM_CLEARANCE: float = 110.0

var _top_margin: MarginContainer
var _top_strip: HBoxContainer
var _slot_widgets: Array[Dictionary] = []
var _timer_lbl: Label
var _lives_banner: Label
var _net_badge: PanelContainer
var _net_icon: TextureRect
var _net_lbl: Label
var _pointers_layer: Control
var _pointers: Array[Dictionary] = []

var _last_session: NetSessionManager
var _last_hud_state: Dictionary = {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	G.config.language_changed.connect(_refresh_locale)
	_refresh_locale()


func _exit_tree() -> void:
	if G.config.language_changed.is_connected(_refresh_locale):
		G.config.language_changed.disconnect(_refresh_locale)


func update_hud(session: NetSessionManager, hud_state: Dictionary) -> void:
	_last_session = session
	_last_hud_state = hud_state
	if _top_margin != null:
		_top_margin.visible = NativeUI != null and NativeUI.enabled_for_tests
	if _top_strip == null:
		return
	var touch_on: bool = NativeUI != null and NativeUI.is_touch_controls_visible()
	_top_margin.add_theme_constant_override("margin_right", TOUCH_TOP_RIGHT_CLEARANCE if touch_on else 14)

	var remaining_ticks: int = int(hud_state.get("remaining_ticks", -1))
	if remaining_ticks < 0 and session != null and session.sync_client != null:
		_timer_lbl.text = Locale.tr_key(&"mp.hud.timer") % ceili(float(session.sync_client.clock_tenths) / 10.0)
	elif remaining_ticks >= 0:
		_timer_lbl.text = Locale.tr_key(&"mp.hud.timer") % ceili(float(remaining_ticks) / 60.0)
	else:
		_timer_lbl.text = Locale.tr_key(&"mp.hud.timer") % int(round(G.timer))

	var black_flag_slot: int = int(hud_state.get("black_flag_slot", -1))
	var slots_summary: Dictionary = hud_state.get("slots", {})
	var any_lives_active: bool = false
	for i: int in 4:
		var slot_obj: PeerSlot = session.get_slot(i) if session != null else null
		var s_info: Dictionary = slots_summary.get(str(i), {})
		var w: Dictionary = _slot_widgets[i]
		var card: PanelContainer = w["panel"] as PanelContainer
		if slot_obj == null and s_info.is_empty():
			card.hide()
			continue
		card.show()
		var pname: String = slot_obj.player_name if slot_obj != null else "P%d" % (i + 1)
		(w["name_lbl"] as Label).text = "P%d %s" % [i + 1, pname.left(8)]
		var keys: int = int(s_info.get("keys", 0))
		(w["key_box"] as Control).visible = keys > 0
		(w["key_lbl"] as Label).text = Locale.tr_key(&"mp.hud.keys") % keys
		(w["flag_badge"] as Control).visible = black_flag_slot == i
		var lives_on: bool = bool(s_info.get("lives_active", false))
		var lives_left: int = int(s_info.get("lives_remaining", -1))
		var forfeited: bool = bool(s_info.get("forfeited", false))
		if lives_on:
			any_lives_active = true
		var lives_lbl: Label = w["lives_lbl"] as Label
		if forfeited:
			lives_lbl.text = Locale.tr_key(&"mp.hud.forfeited")
			lives_lbl.show()
			card.modulate = Color(0.65, 0.65, 0.65, 0.75)
		elif lives_on and lives_left >= 0:
			lives_lbl.text = Locale.tr_key(&"mp.hud.lives_short") % lives_left
			lives_lbl.show()
			card.modulate = Color.WHITE
		else:
			lives_lbl.hide()
			card.modulate = Color.WHITE
	_lives_banner.visible = any_lives_active
	_update_network_badge(session)


func update_offscreen_pointers(
	actor_positions: Dictionary, camera_origin: Vector2, local_slot: int, hud_state: Dictionary
) -> void:
	if _pointers_layer == null:
		return
	var output: Rect2 = GM.output_rect()
	if not output.has_area():
		output = Rect2(Vector2.ZERO, size)
	var xform_inv: Transform2D = get_global_transform().affine_inverse()
	var local_min: Vector2 = xform_inv * output.position
	var local_max: Vector2 = xform_inv * output.end
	var touch_on: bool = NativeUI != null and NativeUI.is_touch_controls_visible()
	var bottom_pad: float = TOUCH_BOTTOM_CLEARANCE if touch_on else POINTER_MARGIN
	var bounds: Rect2 = Rect2(
		local_min + Vector2(POINTER_MARGIN, 68.0),
		(local_max - local_min) - Vector2(POINTER_MARGIN * 2.0, 68.0 + bottom_pad)
	)
	var view_size: Vector2 = Vector2(CameraState.VIEW_W, CameraState.VIEW_H)
	var slots_summary: Dictionary = hud_state.get("slots", {})
	var black_flag_slot: int = int(hud_state.get("black_flag_slot", -1))
	var local_pos: Variant = actor_positions.get(local_slot)

	for i: int in 4:
		var pw: Dictionary = _pointers[i]
		var node: PanelContainer = pw["panel"] as PanelContainer
		if i == local_slot or not actor_positions.has(i):
			node.hide()
			continue
		var s_info: Dictionary = slots_summary.get(str(i), {})
		if bool(s_info.get("forfeited", false)):
			node.hide()
			continue
		var world_pos: Vector2 = actor_positions[i] as Vector2
		var norm: Vector2 = (world_pos - camera_origin) / view_size
		if norm.x >= 0.0 and norm.x <= 1.0 and norm.y >= 0.0 and norm.y <= 1.0:
			node.hide()
			continue
		node.show()
		var raw_pos: Vector2 = local_min + norm * (local_max - local_min)
		var clamped: Vector2 = Vector2(
			clampf(raw_pos.x, bounds.position.x, bounds.end.x - node.size.x),
			clampf(raw_pos.y, bounds.position.y, bounds.end.y - node.size.y)
		)
		node.position = clamped
		var dir: Vector2 = (raw_pos - bounds.get_center()).normalized()
		(pw["arrow_lbl"] as Label).text = _arrow_for_dir(dir)
		var dist_tiles: int = maxi(1, int(round(
			(world_pos.distance_to(local_pos as Vector2) if local_pos is Vector2
			else world_pos.distance_to(camera_origin + view_size * 0.5)) / 16.0
		)))
		(pw["dist_lbl"] as Label).text = Locale.tr_key(&"mp.hud.offscreen_dist") % dist_tiles
		(pw["key_icon"] as Control).visible = int(s_info.get("keys", 0)) > 0
		(pw["flag_icon"] as Control).visible = black_flag_slot == i


func collect_actor_positions(session: NetSessionManager) -> Dictionary:
	var out: Dictionary = {}
	if session == null:
		return out
	if session.is_authority() or session.sync_client == null:
		for p: PlayerBase in PlayerRegistry.all_active_players():
			if p != null and not p._destroyed:
				out[p.player_slot] = Vector2(p.x, p.y)
		return out
	for id: int in session.sync_client.states:
		var st: Dictionary = session.sync_client.states[id]
		var obj_type: int = int(st.get("type", -1))
		if obj_type != A.obj_mario and obj_type != A.obj_marioU:
			continue
		var extra: Dictionary = SnapshotCodec.decode_player_extra(int(st.get("extra", 0)))
		var slot_idx: int = int(extra.get("slot", 0))
		out[slot_idx] = Vector2(float(st.get("x", 0.0)) / 4.0, float(st.get("y", 0.0)) / 4.0)
	return out


func collect_camera_origin(session: NetSessionManager) -> Vector2:
	if session != null and not session.is_authority() and session.sync_client != null:
		return session.sync_client.camera_position
	var cam: int = GM.view_get_camera(0)
	return Vector2(GM.camera_get_view_x(cam), GM.camera_get_view_y(cam))


func _build_ui() -> void:
	_top_margin = MarginContainer.new()
	_top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top_margin.add_theme_constant_override("margin_left", 14)
	_top_margin.add_theme_constant_override("margin_right", 14)
	_top_margin.add_theme_constant_override("margin_top", 10)
	_top_margin.visible = NativeUI != null and NativeUI.enabled_for_tests
	add_child(_top_margin)

	var top_vbox: VBoxContainer = VBoxContainer.new()
	top_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_vbox.add_theme_constant_override("separation", 4)
	_top_margin.add_child(top_vbox)

	_top_strip = HBoxContainer.new()
	_top_strip.name = "TopStrip"
	_top_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_strip.add_theme_constant_override("separation", 8)
	top_vbox.add_child(_top_strip)

	for i: int in 4:
		var slot_card: PanelContainer = _build_slot_chip(i)
		_top_strip.add_child(slot_card)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_strip.add_child(spacer)

	var timer_box: PanelContainer = PanelContainer.new()
	timer_box.name = "TimerBox"
	timer_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer_box.add_theme_stylebox_override(
		"panel", HdMpStyle.card_style(Color(0.08, 0.1, 0.16, 0.84), Color("#fdcb00"), 12, 2)
	)
	_top_strip.add_child(timer_box)
	var t_row: HBoxContainer = HBoxContainer.new()
	t_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t_row.add_theme_constant_override("separation", 6)
	timer_box.add_child(t_row)
	var t_icon: TextureRect = _mini_icon(HdMpStyle.TEX_TIMER, 20.0)
	t_row.add_child(t_icon)
	_timer_lbl = Label.new()
	_timer_lbl.name = "TimerLabel"
	_timer_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t_row.add_child(_timer_lbl)

	_net_badge = PanelContainer.new()
	_net_badge.name = "NetworkBadge"
	_net_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_net_badge.add_theme_stylebox_override(
		"panel", HdMpStyle.card_style(Color(0.08, 0.1, 0.16, 0.84), Color("#80cbc4"), 12, 1)
	)
	_top_strip.add_child(_net_badge)
	var n_row: HBoxContainer = HBoxContainer.new()
	n_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n_row.add_theme_constant_override("separation", 6)
	_net_badge.add_child(n_row)
	_net_icon = _mini_icon(HdMpStyle.TEX_ANTENNA, 18.0)
	n_row.add_child(_net_icon)
	_net_lbl = Label.new()
	_net_lbl.name = "PingLabel"
	_net_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n_row.add_child(_net_lbl)

	_lives_banner = Label.new()
	_lives_banner.name = "LivesActiveBanner"
	_lives_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lives_banner.hide()
	top_vbox.add_child(_lives_banner)

	_pointers_layer = Control.new()
	_pointers_layer.name = "PointersLayer"
	_pointers_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointers_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_pointers_layer)

	for i: int in 4:
		var ptr: PanelContainer = _build_pointer(i)
		_pointers_layer.add_child(ptr)


func _build_slot_chip(slot_index: int) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.name = "HudSlot%d" % slot_index
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override(
		"panel", HdMpStyle.card_style(Color(0.08, 0.1, 0.16, 0.84), HdMpStyle.slot_color(slot_index), 10, 2)
	)
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 5)
	card.add_child(row)

	var icon: TextureRect = _mini_icon(HdMpStyle.slot_icon(slot_index, true), 20.0)
	row.add_child(icon)
	var name_lbl: Label = Label.new()
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(name_lbl)

	var key_box: HBoxContainer = HBoxContainer.new()
	key_box.name = "KeyBox"
	key_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_box.hide()
	var key_icon: TextureRect = _mini_icon(HdMpStyle.TEX_KEY, 16.0)
	var key_lbl: Label = Label.new()
	key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_box.add_child(key_icon)
	key_box.add_child(key_lbl)
	row.add_child(key_box)

	var flag_badge: TextureRect = _mini_icon(HdMpStyle.TEX_FLAG_BADGE, 18.0)
	flag_badge.name = "BlackFlagBadge"
	flag_badge.hide()
	row.add_child(flag_badge)

	var lives_lbl: Label = Label.new()
	lives_lbl.name = "LivesLabel"
	lives_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lives_lbl.hide()
	row.add_child(lives_lbl)

	_slot_widgets.append({
		"panel": card, "name_lbl": name_lbl, "key_box": key_box,
		"key_lbl": key_lbl, "flag_badge": flag_badge, "lives_lbl": lives_lbl,
	})
	return card


func _build_pointer(slot_index: int) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.name = "OffscreenPointer%d" % slot_index
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override(
		"panel", HdMpStyle.card_style(Color(0.08, 0.1, 0.16, 0.88), HdMpStyle.slot_color(slot_index), 10, 2)
	)
	card.hide()
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 4)
	card.add_child(row)

	var arrow_lbl: Label = Label.new()
	arrow_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(arrow_lbl)
	var icon: TextureRect = _mini_icon(HdMpStyle.slot_icon(slot_index, true), 16.0)
	row.add_child(icon)
	var dist_lbl: Label = Label.new()
	dist_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(dist_lbl)
	var key_icon: TextureRect = _mini_icon(HdMpStyle.TEX_KEY, 14.0)
	key_icon.hide()
	row.add_child(key_icon)
	var flag_icon: TextureRect = _mini_icon(HdMpStyle.TEX_FLAG_BADGE, 14.0)
	flag_icon.hide()
	row.add_child(flag_icon)

	_pointers.append({
		"panel": card, "arrow_lbl": arrow_lbl, "dist_lbl": dist_lbl,
		"key_icon": key_icon, "flag_icon": flag_icon,
	})
	return card


func _mini_icon(tex: Texture2D, side: float) -> TextureRect:
	var r: TextureRect = TextureRect.new()
	r.texture = tex
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.custom_minimum_size = Vector2(side, side)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return r


func _update_network_badge(session: NetSessionManager) -> void:
	var rtt: int = 0
	var loss_pct: int = 0
	var weak: bool = false
	if session != null and session.transport != null and session.transport.is_active():
		if session.is_authority():
			for sl: PeerSlot in session.get_slots():
				if sl != null and sl.connected and not sl.is_host:
					rtt = maxi(rtt, sl.rtt_ms)
					loss_pct = maxi(loss_pct, int(round(sl.packet_loss * 100.0)))
					weak = weak or sl.connection_warning
		else:
			rtt = session.transport.get_peer_rtt_ms(TransportAdapter.SERVER_PEER_ID)
			var loss_f: float = session.transport.get_peer_packet_loss(TransportAdapter.SERVER_PEER_ID)
			if session.sync_client != null and session.sync_client.jitter_buffer != null:
				loss_f = maxf(loss_f, session.sync_client.jitter_buffer.estimated_loss_rate)
			loss_pct = int(round(loss_f * 100.0))
	weak = weak or rtt >= 150 or loss_pct >= 5
	_net_icon.texture = HdMpStyle.TEX_WARNING if weak else HdMpStyle.TEX_ANTENNA
	_net_lbl.text = Locale.tr_key(&"mp.hud.ping_loss") % [rtt, loss_pct]
	_net_lbl.add_theme_color_override("font_color", Color("#ff8a80") if weak else Color.WHITE)


func _refresh_locale() -> void:
	if _timer_lbl == null:
		return
	var font: Font = HdUiFonts.for_locale()
	HdMpStyle.apply_font(_timer_lbl, font, 18, Color("#fdcb00"))
	HdMpStyle.apply_font(_net_lbl, font, 13, Color.WHITE)
	_lives_banner.text = Locale.tr_key(&"mp.hud.lives_active")
	HdMpStyle.apply_font(_lives_banner, font, 13, Color("#ffd54f"))
	for w: Dictionary in _slot_widgets:
		HdMpStyle.apply_font(w["name_lbl"] as Control, font, 13, Color.WHITE)
		HdMpStyle.apply_font(w["key_lbl"] as Control, font, 12, Color("#ffd54f"))
		HdMpStyle.apply_font(w["lives_lbl"] as Control, font, 12, Color("#ff8a80"))
	for pw: Dictionary in _pointers:
		HdMpStyle.apply_font(pw["arrow_lbl"] as Control, font, 14, Color("#fdcb00"))
		HdMpStyle.apply_font(pw["dist_lbl"] as Control, font, 12, Color.WHITE)
	if _last_session != null or not _last_hud_state.is_empty():
		update_hud(_last_session, _last_hud_state)


static func _arrow_for_dir(dir: Vector2) -> String:
	if absf(dir.x) >= absf(dir.y):
		return "◀" if dir.x < 0.0 else "▶"
	return "▲" if dir.y < 0.0 else "▼"
