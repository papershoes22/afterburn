class_name Aim
extends RefCounted
## Flying the way War Thunder does it: the right stick or the mouse moves a circle about the sky, and the jet flies to it by itself
## (Craft._instructor). The camera looks at the circle, not along the nose. Here: where the circle is, the zoom, and that camera.

const LEAD := 0.61                # the stick brings the circle no further ahead of the nose than this (35 degrees): more would only be a longer way back
const TURN := Vector2(2.0, 1.45)  # how fast the stick moves the circle, radians a second at the default speed

var g: Game
var yaw := 0.0
var pitch := 0.0
var zoom := 0.0                   # 0 .. 1 while the zoom button is held (all ways of flying)
var eye := Basis.IDENTITY         # the camera, a moment behind the circle
var lifted := 0.0                 # so much of its height is the wing's angle and not his wish (off from the hover)
var stuck := false                # the circle lies on something we could shoot at
var tail_yaw := 0.0               # the camera behind a helicopter with both sticks (behind): where it looks,
var tail_up := 0.0
var tail_was := 0.0               # where the nose pointed before,
var tail_over := false            # whether it is lying on its back in a loop,
var upright_t := 0.0              # how long it has been upright again,
var tail_at := -1.0               # and when this was last worked out


func _init(game: Game) -> void:
	g = game


## The circle back on the nose.
func reset() -> void:
	look_at_dir(-g.player.att.z)
	eye = _basis()
	g.player.guide = dir()


func look_at_dir(d: Vector3) -> void:
	yaw = atan2(-d.x, -d.z)
	pitch = asin(clampf(d.y, -0.995, 0.995))


func dir() -> Vector3:
	return -_basis().z


func _basis() -> Basis:
	return Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)


## Are we flying by the circle right now?
func on() -> bool:
	return Snd.aims() and g.view in ["chase", "cockpit"] and g.seats.at == "pilot" and not g.strike.watching and not g.hovers() and not g.by_itself()


func tick(dt: float) -> void:
	zoom = move_toward(zoom, 1.0 if g.pad.zoom and g.state == "fly" else 0.0, dt * 5.5)
	var p := g.player
	if g.spy.on:                                      # the stick moves the binoculars: the circle stays, and the jet flies on to it
		return
	if not on():
		look_at_dir(-p.att.z)                         # whoever flies meanwhile, and however: the circle waits on the nose
		eye = eye.slerp(_basis(), 1.0 - exp(-8.0 * dt)).orthonormalized()
		return
	var speed: float = 0.35 + 0.13 * float(Snd.opt.aim_speed)
	var fine := lerpf(1.0, 0.36, zoom) * speed
	var s: Vector2 = g.pad.aim
	if s != Vector2.ZERO and not g.pad.look:
		var was := Vector2(yaw, pitch)
		stuck = _over_a_target()
		var nose := p.att.inverse() * dir()
		var lead := Vector2(atan2(nose.x, -nose.z), asin(clampf(nose.y, -1.0, 1.0)))
		# the further the circle runs ahead of the nose, the slower it goes: letting go stops the turn soon
		var ahead_x := clampf(1.25 - absf(lead.x) / 0.95, 0.20, 1.0) if lead.x * s.x > 0.0 else 1.0
		var ahead_y := clampf(1.25 - absf(lead.y) / 0.95, 0.20, 1.0) if lead.y * s.y > 0.0 else 1.0
		var hold := 0.55 if stuck else 1.0
		yaw -= s.x * TURN.x * ahead_x * hold * fine * dt / maxf(cos(pitch), 0.35)
		pitch += s.y * TURN.y * ahead_y * hold * fine * dt
		var ahead := (-p.att.z).angle_to(dir())
		var before := acos(clampf(-nose.z, -1.0, 1.0))
		if ahead > LEAD and ahead > before:           # (never a mouse: that hand means what it does)
			var part := clampf((maxf(LEAD, before) - before) / (ahead - before), 0.0, 1.0)      # (as much of the step as still fits: all or nothing trembled)
			yaw = was.x + (yaw - was.x) * part
			pitch = was.y + (pitch - was.y) * part
	var m: Vector2 = g.pad.aim_mouse
	if p.hop == 2:                                    # off from the hover: the circle rises as far as the nose has to be above its path, or it would pull it down again
		var by := lerpf(lifted, clampf(p.aoa, 0.0, 0.35) if p.speed > 12.0 else 0.0, 1.0 - exp(-3.0 * dt))
		pitch += by - lifted
		lifted = by
		p.hop_way = sin(clampf(pitch - lifted, -0.5, 0.5))      # (what is left of it is his: up or down)
	if m != Vector2.ZERO and not g.pad.look:
		yaw -= m.x * fine / maxf(cos(pitch), 0.35)
		pitch += m.y * fine
	yaw = wrapf(yaw, -PI, PI)
	pitch = clampf(pitch, -1.45, 1.45)
	eye = eye.slerp(_basis(), 1.0 - exp(-13.0 * dt)).orthonormalized()
	p.guide = dir()


## Behind a helicopter flown with both sticks. The horizon stays level, up and down goes with the nose at once, and to the side the picture comes a
## moment later: that is when one sees the tail swing. Over the top of a loop it doesn't turn round.
func behind(dt: float) -> Basis:
	var n := -g.player.att.z
	var to := tail_was
	if Vector2(n.x, n.z).length() > 0.17:             # (pointing straight up or down it has no direction)
		to = atan2(-n.x, -n.z)
		if absf(wrapf(to - tail_was, -PI, PI)) > 2.0:
			tail_over = not tail_over
		tail_was = to
	if absf(g.clock - tail_at) > 0.2:                   # just got in
		tail_over = false
		tail_yaw = to
		tail_up = clampf(asin(clampf(n.y, -1.0, 1.0)), -1.2, 1.2)
	tail_at = g.clock
	upright_t = upright_t + dt if g.player.att.y.y > 0.1 else 0.0
	if upright_t > 0.3:
		tail_over = false
	if tail_over:
		to += PI
	var off := wrapf(to - tail_yaw, -PI, PI)
	tail_yaw += off * (1.0 - exp(-dt / lerpf(0.20, 0.07, zoom)))
	off = wrapf(to - tail_yaw, -PI, PI)
	var most := deg_to_rad(25.0) * lerpf(1.0, 0.3, zoom)
	if absf(off) > most:
		tail_yaw += signf(off) * minf(absf(off) - most, 8.0 * dt)
	tail_yaw = wrapf(tail_yaw, -PI, PI)
	tail_up = lerpf(tail_up, clampf(asin(clampf(n.y, -1.0, 1.0)), -1.2, 1.2), 1.0 - exp(-dt / 0.08))
	return Basis(Vector3.UP, tail_yaw) * Basis(Vector3.RIGHT, tail_up)


## A stick is coarser than a mouse: near a target the circle moves slower.
func _over_a_target() -> bool:
	var d := dir()
	for f in g.foes:
		if f.side == 1 and f.alive() and not f.shut and f.kind != "boss" and not f.t.has("flat"):
			var to := f.position - g.player.position
			var far := to.length()
			if far < 2400.0 and d.angle_to(to) < 0.035 + f.box.size.length() * 0.4 / maxf(far, 50.0):
				return true
	return false


## On the wheels: the circle steers the nose wheel, and raising it lifts the nose.
func on_the_wheels(s: Vector2) -> Vector2:
	var l := Basis(Vector3.UP, atan2(g.player.att.z.x, g.player.att.z.z)).inverse() * dir()
	var side := clampf(atan2(l.x, -l.z) * 1.6, -0.7, 0.7)
	return Vector2(clampf(s.x + side, -1.0, 1.0), maxf(s.y, clampf((pitch - 0.02) * 9.0, 0.0, 1.0)))
