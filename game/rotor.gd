class_name Rotor
extends RefCounted
## How a helicopter flies (Craft hands every moment over to this one: craft.gd, `rotor`). The blades push along the mast, wherever that points: up
## to hold it, forward when the nose goes down. More air through them helps (from about 20 m/s on, and close to the ground), less air high up costs.
## Coming down fast on the spot it sinks into its own wash and the blades stop holding (settling): forward, out of it, is the way.
##
## Full real (bare): the lever is the pitch of the blades, the stick tilts the machine and leaves it tilted, the pedals stop it from turning when the
## blades work harder. In the three other ways a computer flies along: it keeps the height, stops the drift when the sticks are free, and never sinks
## into its own wash. The lever then says how fast up or down, and springs back to the middle (hands.gd).

const NOSE := 0.25                # the nose is so far down at top speed (radians): that is what its drag is worked out from
const REST := 0.52                # where the lever holds the height

var c: Craft
var lift := 1.4                   # full pitch, times its weight, at the sea and out of the ground's reach
var fast := 85.0
var climb := 13.0
var side := 22.0
var yaw := 1.2
var wash := 11.7                  # how far a blade reaches
var torque := 1.0
var drag := 0.0004

var pitch := 0.5                  # the blades' pitch now, 0 .. 1
var sunk := 0.0                   # how deep it sits in its own wash
var over := 0.0                   # too fast: the blade that runs back stops lifting
var most := 14.0                  # what full pitch would give here and now (m/s2)
var keep := 0.0                   # the speed it holds while nobody pushes the stick (assisted), or while he aims (zoom)
var was_free := false
var helped := true                # the computer had the blades a moment ago
var steady := false               # it keeps this speed, and the circle only turns it and aims
var go := INF                     # somebody at a gun: fly on at this speed (m/s ahead)
var rise := 0.0                   # what the computer would like: m/s up


func _init(craft: Craft, d: Dictionary) -> void:
	c = craft
	for k: String in ["lift", "fast", "climb", "side", "yaw", "wash", "torque"]:
		set(k, float(d[k]))
	drag = Craft.G * tan(NOSE) / (fast * fast)


## In the air: turning at full speed, blades set to hold it.
func ready_in_the_air() -> void:
	pitch = clampf(1.0 / lift, 0.0, 1.0)
	c.spun = 1.0
	c.lever = REST if not c.bare else level_lever()
	sunk = 0.0
	over = 0.0
	keep = flat_speed()
	go = INF
	steady = false


func ready_on_the_ground() -> void:
	pitch = 0.0
	c.spun = 0.35
	c.lever = REST if not c.bare else 0.0
	sunk = 0.0
	over = 0.0
	keep = 0.0
	go = INF
	steady = false


## Full real: where the lever holds it level right now.
func level_lever() -> float:
	return clampf(Craft.G / maxf(_push(Craft.air(c.position.y)) * maxf(c.att.y.y, 0.4), 1.0), 0.0, 1.0)


func ahead() -> Vector3:
	var f := Vector3(-c.att.z.x, 0, -c.att.z.z)
	return f.normalized() if f.length() > 0.05 else Vector3(-c.frame.z.x, 0, -c.frame.z.z).normalized()


func flat_speed() -> float:
	return c.vel.dot(ahead())


## What full pitch gives: more with air coming in from ahead and with the ground close below, less where the air is thin.
func _push(thick: float) -> float:
	var on := Vector2(c.vel.x, c.vel.z).length()
	var gain := 1.0 + 0.24 * smoothstep(6.0, 24.0, on) + 0.20 * exp(-maxf(c.low, 0.0) / (wash * 0.8))
	return lift * Craft.G * pow(thick, 0.95) * gain * c.spun * c.spun


func step(dt: float) -> void:
	var thick := Craft.air(c.position.y)
	c.speed = c.vel.length()
	c.mach = c.speed / Craft.sound(c.position.y)
	c.ias = c.speed * sqrt(thick)
	c.spun = move_toward(c.spun, 1.0, dt * 0.24)
	c.gear = 1.0                                      # (skids, or wheels that stay out)
	c.firm = 1.0
	c.doors_t = maxf(c.doors_t - dt, 0.0)
	most = _push(thick)
	c.hold_now = most / Craft.G
	if c.wheels:
		helped = false
		_stand(dt)
		return
	c.air_t += dt
	var f := ahead()
	var r := f.cross(Vector3.UP)
	var on := c.vel.dot(f)
	var aside := c.vel.dot(r)
	var flat := Vector2(on, aside).length()
	c.hover = 1.0 - smoothstep(18.0, 40.0, flat)
	c.aoa = 0.0
	c.slip = atan2(aside, maxf(absf(on), 12.0))
	# ---- its own wash, and the blade that runs back
	var down := -c.vel.dot(c.att.y)
	var into := smoothstep(8.0, 14.0, down) * (1.0 - smoothstep(9.0, 17.0, flat)) * smoothstep(0.25, 0.5, pitch)
	sunk = lerpf(sunk, into, 1.0 - exp(-(1.1 if into > sunk else 2.4) * dt))
	over = smoothstep(fast * 1.10, fast * 1.32, on) if c.bare and not c.auto else 0.0
	c.stalled = sunk > 0.45
	# ---- the hands
	var ask: Vector3
	var blades: float
	if c.bare and not c.auto:
		if helped:                                    # over to him, in balance
			c.lever = level_lever()
			helped = false
		ask = _by_hand(on)
		blades = clampf(c.lever, 0.0, 1.0)
	else:
		helped = true
		ask = _helped(on, aside, dt)
		blades = clampf((Craft.G + (rise - c.vel.y) * 1.7) / maxf(most * maxf(c.att.y.y, 0.45), 1.0), 0.0, 1.0)
	pitch = lerpf(pitch, blades, 1.0 - exp(-5.0 * dt))
	c.rpm = pitch
	c.thrust = pitch
	c.boost = false
	if sunk > 0.02:                                   # it wallows
		var t := Time.get_ticks_msec() * 0.001
		ask += Vector3(sin(t * 5.1), sin(t * 3.7) * 0.4, sin(t * 6.3)) * sunk * 0.35
	c.rates.x = lerpf(c.rates.x, ask.x, 1.0 - exp(-6.5 * dt))
	c.rates.y = lerpf(c.rates.y, ask.y, 1.0 - exp(-5.0 * dt))
	c.rates.z = lerpf(c.rates.z, ask.z, 1.0 - exp(-7.5 * dt))
	c.att = (c.att * Basis(Vector3.RIGHT, c.rates.x * dt) * Basis(Vector3.UP, c.rates.y * dt) * Basis(Vector3.BACK, c.rates.z * dt)).orthonormalized()
	# ---- add it all up
	var up := pitch * most * (1.0 - 0.38 * sunk) * (1.0 - 0.22 * over)
	c.gee = up / Craft.G
	var wind := c.att.inverse() * c.vel
	var slow := Vector3(wind.x * absf(wind.x) * drag * 3.2, wind.y * absf(wind.y) * (0.013 if wind.y < 0.0 else 0.0012), wind.z * absf(wind.z) * drag) * thick
	slow += Vector3(wind.x, 0.0, wind.z) * 0.012      # the blades themselves hold it back a little, also when it is slow
	c.vel += (c.att.y * up - c.att * slow + Vector3.DOWN * Craft.G) * dt
	c.position += c.vel * dt
	c.speed = c.vel.length()
	c._level(dt)


## Full real: the stick turns the machine and nothing turns it back. The blades' pull on the body has to be held with the pedals.
func _by_hand(on: float) -> Vector3:
	var s := c.stick
	var x := signf(s.x) * pow(absf(s.x), 1.35)
	var y := signf(s.y) * pow(absf(s.y), 1.35)
	c.steer = c.steer.lerp(Vector2(x, y), 0.15)
	var still := 1.0 - 0.55 * smoothstep(20.0, 65.0, absf(on))
	var pull := (pitch - 1.0 / lift) * 0.62 * torque * still
	var ask := Vector3(y * 1.05, -c.rudder * yaw * still - pull - c.slip * 1.5 * smoothstep(8.0, 45.0, absf(on)), -x * 1.75)
	ask.z += c.lopsided * 0.08
	if over > 0.0:                                    # nose up and over to the left, whatever he does
		ask += Vector3(0.42, 0.0, 0.75) * over
	return ask


## The computer flies along. Works out how the machine should lie, and how fast it should climb (rise).
func _helped(on: float, aside: float, dt: float) -> Vector3:
	var quick := smoothstep(9.0, 21.0, absf(on))
	var s := c.want if c.auto else c.stick
	var foot := 0.0 if c.auto else c.rudder
	var speed_to := 0.0                               # metres a second ahead
	var nose_to := INF                                # or how high the nose should be
	var bank_to := 0.0
	var turn := 0.0
	if c.auto:
		speed_to = go if go != INF else (fast * c.push if c.push > 0.0 else 0.0)
		if c.brake:
			speed_to = -10.0 if go == INF and on < 8.0 else 0.0
		rise = s.y * climb * (1.0 if s.y > 0.0 else 0.8)
		if go == INF and c.push > 0.05 and c.low < 18.0:      # off the ground first
			rise = maxf(rise, 7.0 * c.push)
			speed_to *= smoothstep(1.0, 9.0, c.low)
		turn = s.x
	elif c.guided:
		rise = _lever_rise()
		var l := Basis(Vector3.UP, atan2(-ahead().x, -ahead().z)).inverse() * c.guide
		var err := atan2(l.x, -l.z)
		var p := asin(clampf(c.guide.y, -1.0, 1.0))
		turn = clampf(err * (2.3 if quick < 0.5 else 1.75), -1.0, 1.0)
		if absf(s.y) > 0.08:                          # W and S: how fast, whatever the circle does
			speed_to = s.y * fast if s.y > 0.0 else s.y * 12.0
			keep = on
		elif steady:
			speed_to = keep
		elif p < -0.05:                               # the circle below the horizon: nose down to it, and off it goes
			nose_to = maxf(p, -0.52) * smoothstep(0.05, 0.10, -p)
			if on > fast * 0.97 and p > -0.34:        # (fast enough)
				nose_to = maxf(nose_to, _trim(on) + (on - fast * 0.97) * 0.03)
		elif p > 0.10 and on < 30.0:
			nose_to = minf(p * 0.7, 0.20) if on > -10.0 else _trim(on)
		if absf(s.x) > 0.06 and quick > 0.5:
			turn = clampf(turn + s.x, -1.0, 1.0)
	else:
		rise = _lever_rise()
		turn = s.x
		var free := absf(s.y) < 0.06
		if free:
			if not was_free:
				keep = on if on > 14.0 else 0.0
			speed_to = keep if not c.brake else 0.0
			if c.brake:
				keep = maxf(on, 0.0) if on > 14.0 else 0.0
		else:
			nose_to = _trim(on) + (s.y * 0.36 if s.y > 0.0 else s.y * 0.40)
			if on > fast * 0.98:
				nose_to = maxf(nose_to, _trim(on) + (on - fast * 0.98) * 0.03)
			elif on < -11.0:
				nose_to = minf(nose_to, _trim(on))
		was_free = free
	c.steer = c.steer.lerp(Vector2(clampf(s.x + (turn if c.guided else 0.0), -1.0, 1.0), clampf(s.y, -1.0, 1.0)), 1.0 - exp(-9.0 * dt))
	if nose_to == INF:                                # the lean that gets it to this speed, and holds it there
		nose_to = -atan((clampf((speed_to - on) * 0.55, -5.6, 4.2) + _slowed(on)) / Craft.G)
	if c.brake and c.guided:
		nose_to = -atan((clampf(-on * 0.7, -6.4, 4.2) + _slowed(on)) / Craft.G)
	# ---- slow: it turns by its pedals and slides by leaning. Fast: it leans into the turn
	var slide := 0.0
	if not c.auto and quick < 0.95:
		slide = s.x * side
	var lean_slow := atan(clampf((slide - aside) * 0.6, -3.6, 3.6) / Craft.G)
	var lean_fast := turn * (0.95 if not c.auto else 0.85)
	# (no further than the blades can carry it: the height is promised, and so is how fast it sinks)
	var carries := acos(clampf((Craft.G + maxf(rise, 0.0) * 0.12) / maxf(most * sqrt(maxf(1.0 - c.att.z.y * c.att.z.y, 0.2)), 1.0), 0.45, 0.97))
	bank_to = lerpf(lean_slow, clampf(lean_fast, -carries, carries), quick)
	var spot := turn * yaw if c.guided or c.auto else 0.0      # (assisted: that is what the pedals are for)
	var round := Craft.G * tan(clampf(_tilt(), -1.1, 1.1)) / maxf(absf(on), 14.0) + aside * 0.022      # (and it turns its nose into its own way)
	var yaw_ask := lerpf(spot + foot * yaw, round + foot * 0.35, quick)
	if c.guided and quick > 0.5:                      # the last bit by foot, so that the rockets can be laid finely
		var l := c.att.inverse() * c.guide
		var e := atan2(l.x, -l.z)
		yaw_ask += clampf(e * 1.6, -0.35, 0.35) * (1.0 - smoothstep(0.03, 0.16, absf(e)))
	var nose := asin(clampf(-c.att.z.y, -1.0, 1.0))
	# (a turn at a lean needs some pull as well: the nose would drop out of it)
	var k := Vector3(clampf((nose_to - nose) * 3.2, -0.95, 0.95) + absf(sin(_tilt())) * absf(yaw_ask) * 0.9, -yaw_ask * maxf(cos(_tilt()), 0.35), clampf((-bank_to - atan2(c.att.x.y, c.att.y.y)) * 3.6, -1.9, 1.9))
	return k


## Positive: leaning to the right.
func _tilt() -> float:
	return -atan2(c.att.x.y, c.att.y.y)


## What the air holds back at this speed (m/s2).
func _slowed(on: float) -> float:
	return on * absf(on) * drag * Craft.air(c.position.y) + on * 0.012


## How the nose lies when it flies on at this speed.
func _trim(on: float) -> float:
	return -atan(_slowed(on) / Craft.G)


## The lever, for whoever has a computer along: its middle holds the height. Near the ground it comes down softly, on the spot never so fast that it
## would sink into its own wash.
func _lever_rise() -> float:
	var up := (c.lever - REST) / (1.0 - REST) * climb if c.lever > REST else (c.lever - REST) / REST * 11.0
	if absf(c.lever - REST) < 0.03:
		up = 0.0
	if c.speed < 14.0:
		up = maxf(up, -6.0)
	return maxf(up, -1.3 - maxf(c.low, 0.0) * 0.20) if up < 0.0 else up


## On its skids. The blades have to come up to speed first; more than its weight, and it is off.
func _stand(dt: float) -> void:
	c.air_t = 0.0
	c.hover = 0.0
	c.stalled = false
	c.gee = 1.0
	c.slip = 0.0
	sunk = 0.0
	over = 0.0
	keep = 0.0
	was_free = false
	var blades := clampf(c.lever, 0.0, 1.0)
	if not c.bare or c.auto:
		var up := maxf(c.want.y, c.push) if c.auto else (_lever_rise() / climb)
		if go != INF:
			up = 0.0
		blades = clampf(1.12 * Craft.G / maxf(most, 1.0), 0.0, 1.0) if up > 0.08 and c.spun > 0.93 else (0.12 if up <= 0.0 else 0.35)
	pitch = lerpf(pitch, blades, 1.0 - exp(-2.2 * dt))
	c.rpm = pitch
	c.thrust = pitch
	c.boost = false
	var foot := c.want.x if c.auto else c.rudder
	c.steer = c.steer.lerp(c.want if c.auto else c.stick, 1.0 - exp(-7.0 * dt))
	c.speed = maxf(c.speed - (9.0 if not c.brake else 14.0) * dt, 0.0)
	var f := ahead()
	f = f.rotated(Vector3.UP, -foot * 0.5 * smoothstep(0.45, 0.85, pitch) * dt)
	c.att = c.att.slerp(Basis.looking_at(f, Vector3.UP), 1.0 - exp(-5.0 * dt)).orthonormalized()
	c.rates = Vector3.ZERO
	c.vel = Vector3(c.vel.x, 0, c.vel.z).limit_length(c.speed)
	c.position += c.vel * dt
	c.position.y = c.ground + c.leg
	if pitch * most > Craft.G * 1.03 and c.spun > 0.93:
		c.wheels = false
		c.vel.y = 0.5
	c._level(dt)
