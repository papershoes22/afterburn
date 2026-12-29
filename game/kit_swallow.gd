extends Kit
## SWALLOW, the acrobat. One button throws its nose round while it flies on the way it went, tail first: whoever sat behind it has it in front of him now, and
## it shoots. Tapped it is one figure, round and round again; held it goes on looking back, for a second and a half at the most. Then it catches itself, with
## two fifths of its speed. player.ahead() stays the way it flies all the while (nobody else is fooled by it); where the nose is, nose() says.

const ROUND := 0.67               # seconds from ahead to astern,
const LOOKS := 0.32               # ... to look back when the button was only tapped,
const MOST := 1.5                 # ... and when it is held,
const HOME := 0.62                # ... and on round, until it looks where it flies
const COSTS := {"round": 0.68, "back": 0.10, "home": 0.62}      # what that takes of its speed (the logarithm of it, a second)
const LEAST := 104.0              # m/s, as the wing feels them: slower, and there would be nothing left to fly on
const REARS := {"cockpit": 0.15, "": 0.85}      # how high the nose goes up on the way round. (From his seat only so far that the horizon stays in the picture)
const LEANS := 0.50               # ... and how far it leans into it
const HELPS := 0.52               # so near to straight behind (radians) the nose finds somebody by itself,
const HELPS_LESS := 0.20          # ... and so near when he moves it himself
const REACH := 1300.0

var act := ""                     # "", "round", "back", "home"
var t := 0.0
var all_t := 0.0
var was_on := false
var asked := 0.0                  # he has pressed, and it can't just yet (a barrel roll has to end first)
var side := 1.0                   # round to the left, or to the right (-1)
var yaw := 0.0                    # the way it flies: yaw and pitch
var pitch := 0.0
var turned := Quaternion.IDENTITY # how it lay when it began
var rears := 0.85
var aimed := Vector3.BACK         # where the nose wants to be, looking back,
var nudge := Vector2.ZERO         # ... and how far he has moved it from straight behind
var calm := false                 # he has let go of the stick since
var who: Foe                      # whoever it is after, looking back (only while it does: he may be gone a moment later),
var who_id := 0
var who_t := 0.0                  # ... and for how long already
var fast := 0.0                   # its speed before
var eye := Vector2.ZERO           # the camera: yaw (counted on, never wrapped) and pitch
var eye_lean := Quaternion.IDENTITY
var eye_from := Vector3.ZERO
var say_t := 0.0                  # (one line for every press is too much)
var said := ""


func tricky() -> bool:
	return true


## (It listens to the button itself, in flies(): a flip that waits until the button is let go would come too late.)
func trick(_held: bool) -> void:
	pass


func fresh() -> void:
	act = ""
	asked = 0.0
	g.player.vane = Vector2.ZERO


func nose() -> Vector3:
	return -g.player.att.z if act != "" else g.player.ahead()


# ---------------------------------------------------------------- the figure

func flies(dt: float) -> bool:
	var on: bool = g.pad.trick_on
	say_t -= dt
	if act == "":
		if on and not was_on:
			asked = 0.8
		was_on = on
		asked -= dt
		if asked > 0.0 and g.player.spin <= 0.0 and g.state == "fly" and not g.strike.watching and not g.spy.on:
			asked = 0.0
			_ask()
		if act == "":
			_nozzles(dt)
			return false
	was_on = on
	_go_round(dt, on)
	return true


func _ask() -> void:
	var p := g.player
	var no := ""
	if p.wheels:
		no = "FIRST OFF THE GROUND"
	else:
		var least := LEAST / sqrt(Craft.air(p.position.y))
		if p.speed < least:
			no = "TOO SLOW TO FLIP: %d MPH" % (ceili(least * 2.23694 / 5.0) * 5) if least < p.cruise * 0.9 else "THE AIR IS TOO THIN TO FLIP"
	if no == "":
		_begin()
	elif say_t <= 0.0 or no != said:
		said = no
		say_t = 1.0
		g.hands.say(no, Pix.GOLD)
		Snd.play("empty", -8.0)


func _begin() -> void:
	var p := g.player
	var seen := g.rig("chase")                        # (where the camera is now: from there it goes on)
	act = "round"
	t = 0.0
	all_t = 0.0
	fast = p.speed
	nudge = Vector2.ZERO
	calm = false
	who = null
	rears = REARS.get(g.view, REARS[""])
	_where_it_goes()
	var s: Vector2 = g.pad.steer
	side = -side
	if absf(s.x) > 0.3:
		side = -signf(s.x)
	turned = (_lies(yaw, pitch, 0.0).inverse() * p.att).orthonormalized().get_rotation_quaternion()
	aimed = -p.vel.normalized()
	var b: Basis = (seen[1] as Basis).orthonormalized()
	eye = Vector2(yaw + wrapf(atan2(b.z.x, b.z.z) - yaw, -PI, PI), asin(clampf(-b.z.y, -1.0, 1.0)))
	eye_lean = (_lies(eye.x, eye.y, 0.0).inverse() * b).orthonormalized().get_rotation_quaternion()
	eye_from = b.inverse() * ((seen[0] as Vector3) - p.position)
	for f: String in ["kit_swallow_flip", "kit_swallow_hold"]:
		g.used[f] = true
	p.doors_t = 0.0
	Snd.play("whoosh", -2.0, 0.78)
	Snd.play("roll", -6.0, 0.72)
	Snd.play("light", -7.0, 1.2)
	Snd.rumble(0.5, 0.8, 0.35)
	for i in 10:                                      # the air tears off its wings
		g.fx.puff(p.position + p.att * Vector3(randf_range(-10, 10), 0.5, randf_range(0, 9)), p.vel * 0.7 + Fx.anywhere() * 9.0, 2.0, 6.5, randf_range(0.35, 0.7), Color(1, 1, 1), 0, 0.0, 1.4)


static func _lies(y: float, up: float, lean: float) -> Basis:
	return Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, up) * Basis(Vector3.BACK, lean)


func _where_it_goes() -> void:
	var d := g.player.vel.normalized()
	if absf(d.y) < 0.97 or act == "round" and all_t == 0.0:      # (counted on, never wrapped: the camera follows it)
		yaw += wrapf((atan2(-d.x, -d.z) if absf(d.y) < 0.9999 else atan2(g.player.att.y.x, g.player.att.y.z)) - yaw, -PI, PI)
	pitch = asin(clampf(d.y, -1.0, 1.0))


func _go_round(dt: float, on: bool) -> void:
	var p := g.player
	t += dt
	all_t += dt
	match act:
		"round":
			if t >= ROUND:
				act = "back"
				t -= ROUND
		"back":
			if t >= (MOST if on else LOOKS):
				act = "home"
				t = 0.0
				Snd.play("whoosh", -6.0, 0.95)
		"home":
			if t >= HOME:
				_catch()
				return
	# ---- it flies on the way it went, tail first, and that is what costs so much
	p.vel *= exp(-float(COSTS[act]) * dt)
	p.vel.y -= Craft.G * 0.7 * dt
	p.position += p.vel * dt
	p.speed = p.vel.length()
	_air(dt)
	_where_it_goes()
	# ---- how far round it is: 0 ahead, 1 astern, 2 ahead again
	var q := clampf(t / (ROUND if act == "round" else HOME), 0.0, 1.0)
	var part := smoothstep(0.0, 1.0, q) if act != "back" else 0.0
	var k: float = {"round": part, "back": 1.0, "home": 1.0 + part}[act]
	var swing := sin(PI * part)
	var looks := smoothstep(0.70, 1.0, k) if k <= 1.0 else 1.0 - smoothstep(1.0, 1.35, k)      # how far the nose is after somebody
	_look_for(dt)
	var up := pitch * cos(PI * k) + rears * swing * (1.0 if act == "round" else 0.6) + _carries() * smoothstep(1.6, 2.0, k)
	var b := _lies(yaw + PI * k * side, up, side * LEANS * swing)
	b = b * Basis(turned.slerp(Quaternion.IDENTITY, smoothstep(0.0, 0.7, k)))
	var back := -p.vel.normalized()
	var axis := back.cross(aimed)
	if looks > 0.0 and axis.length() > 0.0001:
		b = Basis(axis.normalized(), back.angle_to(aimed) * looks) * b
	p.att = b.orthonormalized()
	p.frame = Basis.looking_at(p.vel.normalized(), Vector3.UP if absf(p.vel.normalized().y) < 0.98 else p.frame.y)
	p.bank = 0.0
	# ---- the camera swings after it, and keeps the horizon level
	var there := Vector2(yaw + PI * k * side, pitch * cos(PI * k))
	there.x += wrapf(atan2(-aimed.x, -aimed.z) - (yaw + PI), -PI, PI) * looks
	there.y = lerpf(there.y, asin(clampf(aimed.y, -1.0, 1.0)), looks)
	eye = eye.lerp(there, 1.0 - exp(-11.0 * dt))
	g.aim.look_at_dir(-p.att.z)
	p.guide = -p.att.z
	# ---- what one sees and feels
	p.steer = p.steer.lerp(Vector2(-side, 1.0) * swing, 1.0 - exp(-12.0 * dt))
	p.vane = p.vane.lerp(Vector2(-0.62 * cos(PI * q), 0.36 * side * cos(PI * q)) if act != "back" else Vector2(0.10 * sin(all_t * 21.0), 0.10 * sin(all_t * 16.0)), 1.0 - exp(-16.0 * dt))
	_flames_follow()
	p.gee = 1.0 + 5.5 * swing
	g.shake = maxf(g.shake, 0.10 + 0.14 * swing)


## What the instruments and everybody else need to know of the air, while nobody else works it out.
func _air(dt: float) -> void:
	var p := g.player
	p._surfaces(dt)
	p.air_t += dt
	p.mach = p.speed / Craft.sound(p.position.y)
	p.ias = p.speed * sqrt(Craft.air(p.position.y))
	p.aoa = 0.0
	p.slip = 0.0
	p.stalled = false
	p.rates = Vector3.ZERO
	p.boost = p.burner and act != "back"
	p.thrust = lerpf(p.thrust, 0.95 if p.boost else 0.6, 1.0 - exp(-9.0 * dt))


## The wing's angle that will carry it at the speed it comes out with.
func _carries() -> float:
	var p := g.player
	return clampf(Craft.G / maxf(0.6125 * p.ias * p.ias * p.grip, 1.0), 0.0, 0.8) * Craft.STALL


## It has the wind from ahead again. Nothing is left of the figure: not a turn, not a rudder, and the circle lies on the nose.
func _catch() -> void:
	var p := g.player
	act = ""
	_where_it_goes()
	p.att = _lies(yaw, pitch + _carries(), 0.0)
	p.frame = p.att
	p.bank = 0.0
	p.rates = Vector3.ZERO
	p.steer = Vector2.ZERO
	p.foot_off = 0.0
	p.foot_was = 0.0
	p.pedal = 0.0
	p.drop_side = 0.0
	p.gee = 1.0
	g.aim.look_at_dir(-p.att.z)
	p.guide = -p.att.z
	var b := _eye()
	g.a_lag = b
	g.b_lag = b
	g.aim.eye = b
	Snd.play("detent", -8.0, 0.8)


## Looking back: straight behind, unless somebody is there. Then the nose goes to him by itself, a little ahead of him; the stick, or the circle, moves it on.
func _look_for(dt: float) -> void:
	var p := g.player
	who = null
	if act == "home":
		return
	var s := Vector2.ZERO
	if Snd.aims() and g.view != "top":
		var speed: float = 0.35 + 0.13 * float(Snd.opt.aim_speed)
		s = (g.pad.aim as Vector2) * Vector2(1.6, 1.2) * speed * dt + (g.pad.aim_mouse as Vector2) * speed
	elif g.view != "top":
		calm = calm or (g.pad.steer as Vector2).length() < 0.25      # (what he still holds from the turn before is not meant)
		if calm:
			s = (g.pad.steer as Vector2) * Vector2(1.1, 0.9) * dt
	if act == "back" or t > ROUND * 0.6:
		nudge = (nudge + Vector2(-s.x, s.y)).clamp(Vector2(-0.55, -0.45), Vector2(0.55, 0.45))
	var back := -p.vel.normalized()
	var from := -_lies(atan2(-back.x, -back.z) + nudge.x, asin(clampf(back.y, -1.0, 1.0)) + nudge.y, 0.0).z if absf(back.y) < 0.97 else back
	var to := from
	var least := lerpf(HELPS, HELPS_LESS, clampf(nudge.length() * 5.0, 0.0, 1.0))
	for f in g.foes:
		if f.side == 1 and f.alive() and not f.shut and f.kind in ["air", "path", "drone", "part"]:
			var lead := g.lead_to(f)
			var a := from.angle_to(lead) + lead.length() * 0.00008
			if lead.length() < REACH and a < least:
				least = a
				who = f
				to = lead.normalized()
	var id := who.get_instance_id() if who else 0
	who_t = who_t + dt if id != 0 and id == who_id and act == "back" else 0.0
	who_id = id
	aimed = aimed.slerp(to, 1.0 - exp(-14.0 * dt)).normalized() if aimed.dot(to) > -0.9 else to


# ---------------------------------------------------------------- its missiles

## Looking back it can let one go that way, too. (It has to stop first: it leaves with the speed of the plane, the wrong way.)
func release() -> bool:
	if act == "" or g.arm != "missile" or g.rack < 1.0 or nose().dot(g.player.ahead()) > 0.2:
		return false
	var p := g.player
	g.used["missile"] = true
	g.rack -= 1.0
	var m := Missile.new()
	m.position = p.position + p.att * Vector3(4.0 * (1.0 if int(g.rack) % 2 else -1.0), -1.4, -6.0)
	m.vel = nose() * 30.0
	m.speed = 30.0
	m.turn = 2.7
	if g.lock >= 1.0 and is_instance_valid(g.mark):
		m.target = g.mark
	elif who and who_t > 0.7:                         # (he has picked somebody else, somewhere ahead: back there it is this one)
		m.target = who
	g.add_child(m)
	g.rockets.append(m)
	g.strike.sent(m, m.target as Foe, Vector3.INF)
	g.veil.noise(1.6)
	Snd.play("missile", -3.0)
	return true


# ---------------------------------------------------------------- nozzles, flames, the camera

## In ordinary flight they work with the tail: one sees them when he pulls or rolls.
func _nozzles(dt: float) -> void:
	var p := g.player
	var to := Vector2(-p.steer.y * 0.34, -p.steer.x * 0.16) if not p.wheels else Vector2.ZERO
	p.vane = p.vane.lerp(to, 1.0 - exp(-9.0 * dt))
	_flames_follow()


## (The flames hang on the body, not on the nozzles.)
func _flames_follow() -> void:
	var p := g.player
	for m: Dictionary in p.moving:
		if m.kind == "noz":
			var i := 0 if float(m.side) < 0.0 else 1
			var turn := Basis(Vector3.RIGHT, p.vane.x + p.vane.y * float(m.side))
			var at := (g.plane.flames as Array)[i] as Vector3
			p.flames[i].position = Vector3(at.x, (m.at as Vector3).y, (m.at as Vector3).z) + turn * Vector3(0, at.y - (m.at as Vector3).y, at.z - (m.at as Vector3).z)
			p.flames[i].rotation = Vector3(p.vane.x + p.vane.y * float(m.side), 0, 0)


func _eye() -> Basis:
	return (_lies(eye.x, eye.y, 0.0) * Basis(eye_lean.slerp(Quaternion.IDENTITY, smoothstep(0.0, 0.35, all_t)))).orthonormalized()


func rig(which: String) -> Array:
	if act == "" or which != "chase":
		return []
	var p := g.player
	var circle := Snd.aims()                          # (each of the two cameras of Game.rig has its own numbers: where it ends it has to fit)
	var b := _eye()
	var far_k: float = float(g.plane.nose) / 9.6
	var at := Vector3(0, (11.0 + 9.0 * g.over_k if circle else 11.5 + 11.0 * g.over_k) * far_k, (41.0 + 10.0 * p.thrust + 6.0 * smoothstep(0.9, 1.1, p.mach)) * far_k)
	at = eye_from.lerp(at, smoothstep(0.0, 0.35, all_t))
	return [p.position + b * at, b * Basis(Vector3.RIGHT, (-0.13 if circle else -0.20) * g.over_k * smoothstep(0.0, 0.35, all_t)), 60.0 + clampf((p.speed - 150.0) * 0.045, 0.0, 14.0)]


func tips() -> Array:
	return [["kit_swallow_flip", 6.0, "SOMEBODY BEHIND YOU?  %s: FLIP, AND SHOOT" % Main.key("seat")],
		["kit_swallow_hold", 22.0, "HOLD %s: IT LOOKS BACK LONGER" % Main.key("seat")],
		["kit_swallow_slow", 36.0, "EVERY FLIP COSTS MORE THAN HALF ITS SPEED"]]


## How long it can still look back.
func draw(c: Control, w: float, h: float) -> void:
	if act == "back":
		var full := 1.0 - t / (MOST if was_on else LOOKS)
		var wide := 40.0
		c.draw_rect(Rect2(roundf(w * 0.5 - wide * 0.5) - 1.0, roundf(h * 0.30) - 1.0, wide + 2.0, 4.0), Pix.INK)
		c.draw_rect(Rect2(roundf(w * 0.5 - wide * 0.5), roundf(h * 0.30), roundf(wide * clampf(full, 0.0, 1.0)), 2.0), Pix.GOLD)
