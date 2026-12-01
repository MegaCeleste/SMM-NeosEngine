class_name ClawSwing
extends RefCounted
## Integrates the claw chain once per gameplay tick using the legacy constraint order.


static func advance(claw: SwingingClaw) -> void:
	var segment_count: int = int(claw.segmenten)
	claw.knopen_xspeed[0] = (claw.base_x - claw.knopen_x[0]) * 0.3
	claw.knopen_yspeed[0] = (claw.base_y - claw.knopen_y[0]) * 0.3
	for index: int in segment_count + 1:
		claw.knopen_yspeed[index] += claw.zwaartekracht
	for iteration: int in int(claw.snelheiditeraties):
		for index: int in segment_count:
			_solve_link(claw, index, true)
		for index: int in segment_count + 1:
			_limit_velocity(claw, index)
	for index: int in segment_count + 1:
		claw.knopen_x[index] += claw.knopen_xspeed[index]
		claw.knopen_y[index] += claw.knopen_yspeed[index]
	for iteration: int in int(claw.positieiteraties):
		for index: int in segment_count:
			_solve_link(claw, index, false)
		for index: int in segment_count + 1:
			_limit_position(claw, index)
	claw.x = claw.knopen_x[segment_count]
	claw.y = claw.knopen_y[segment_count]


static func _solve_link(claw: SwingingClaw, head: int, velocity: bool) -> void:
	var tail: int = head + 1
	var dx: float = claw.knopen_x[tail] - claw.knopen_x[head]
	var dy: float = claw.knopen_y[tail] - claw.knopen_y[head]
	var length: float = sqrt(dx * dx + dy * dy)
	if length > 0.001:
		dx /= length
		dy /= length
	else:
		dx = 1.0
		dy = 0.0
	var inverse_head: float = claw.knopen_invmassa[head]
	var inverse_tail: float = claw.knopen_invmassa[tail]
	var coefficient: float = claw.snelheidbaumgartefactor if velocity else claw.positiebaumgartefactor
	var error: float = (length - claw.segmentlengte) * coefficient
	var horizontal: Array = claw.knopen_x
	var vertical: Array = claw.knopen_y
	if velocity:
		horizontal = claw.knopen_xspeed
		vertical = claw.knopen_yspeed
		claw.deltaxspeed = horizontal[tail] - horizontal[head]
		claw.deltayspeed = vertical[tail] - vertical[head]
		error = ((claw.deltaxspeed * dx) + (claw.deltayspeed * dy)) + error
	claw.snelheidsfout = error
	claw.f = error / (inverse_head + inverse_tail)
	horizontal[head] += dx * claw.f * inverse_head
	vertical[head] += dy * claw.f * inverse_head
	horizontal[tail] -= dx * claw.f * inverse_tail
	vertical[tail] -= dy * claw.f * inverse_tail


static func _limit_velocity(claw: SwingingClaw, index: int) -> void:
	var radius: float = claw.knopen_r[index]
	var left: float = radius - claw.knopen_x[index]
	var top: float = radius - claw.knopen_y[index]
	var right: float = radius - (GM.room_width - claw.knopen_x[index])
	var coefficient: float = claw.snelheidbaumgartefactor
	if left > -0.01:
		claw.knopen_xspeed[index] += maxf(0.0, -claw.knopen_xspeed[index] + left * coefficient)
	if top > -0.01:
		claw.knopen_yspeed[index] += maxf(0.0, -claw.knopen_yspeed[index] + top * coefficient)
	if right > -0.01:
		claw.knopen_xspeed[index] -= maxf(0.0, claw.knopen_xspeed[index] + right * coefficient)


static func _limit_position(claw: SwingingClaw, index: int) -> void:
	var radius: float = claw.knopen_r[index]
	var left: float = radius - claw.knopen_x[index]
	var top: float = radius - claw.knopen_y[index]
	var coefficient: float = claw.positiebaumgartefactor
	if left > 0.0:
		claw.knopen_x[index] += left * coefficient
	if top > 0.0:
		claw.knopen_y[index] += top * coefficient
	var right: float = radius - (GM.room_width - claw.knopen_x[index])
	if right > 0.0:
		claw.knopen_x[index] -= right * coefficient
