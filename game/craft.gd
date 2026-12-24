class_name Craft
extends Node3D
## Anything that flies. Fighters fly on real forces: lift grows with speed, thick air and the angle to the wind; hard turns cost speed;
## too slow and the wing lets go; near the speed of sound the air pushes back. Bombers, drones and the ferry keep to simple paths (glide).
##
## att   = how the machine really lies in the air (nose = -z, right = x, up = y)
## frame = the same nose without the bank: "right" and "up" as a person on the ground would say it. For steering by direction and markers.

const G := 9.81
const STALL := 0.42               # the wing's best angle to the wind, in radians

var att := Basis.IDENTITY
var frame := Basis.IDENTITY
var vel := Vector3.ZERO
var speed := 150.0

# what the hands do. auto: steer by `want` (x right, y up, as seen from outside); otherwise by `stick` (x rolls, y pulls)
var auto := true
var want := Vector2.ZERO
var stick := Vector2.ZERO
var steer := Vector2.ZERO         # the stick as it moves (for the cockpit)
var turn_side := 0.0
var effort := 1.0                 # how much of its best the autopilot asks for
var push := 0.0                   # the throttle past cruise, 0..1; above 0.6 the afterburner lights
var boost := false                # afterburner on
var brake := false

# what the machine can do (set_wings)
var gmax := 10.0
var gmin := -4.0
var grip := 0.006
var mil := 7.0
var burn := 12.0
var cd0 := 0.0001
var ram := 0.3
var pk := 1.3
var roll_rate := 3.4
var cruise := 150.0
var slow := 95.0                  # these three also for the simple ones
var fast := 265.0
var yaw_rate := 1.40
var pitch_rate := 1.45

# what the air says
var mach := 0.0
var aoa := 0.0
var slip := 0.0
var gee := 1.0                    # how hard we are pressed into the seat
var stalled := false
var gear_out := false             # wheels: down or up, and how far they are
var gear := 0.0
var wheels := false               # standing or rolling on them
var ground := 0.0                 # the height of the ground under them
var leg := 5.0                    # how high we stand
var air_t := 99.0                 # time since they left the ground
var thrust := 0.0                 # 0..1 of all it has
var rates := Vector3.ZERO         # pitch, yaw, roll in radians a second

var bank := 0.0
var spin := 0.0                   # what is left of a barrel roll, in radians
var spin_way := 1.0
var body: Node3D
var flames: Array[MeshInstance3D] = []
var mats: Array[ShaderMaterial] = []
var blink := 0.0
var tips := [Vector3(-10, 0, 9), Vector3(10, 0, 9)]
var trail_a: Array = [[], []]     # points: [place, born, strength]
var trail_on := 0.0
var trail_t := 0.0


static func air(h: float) -> float:
	## How thick the air is: 1 at the sea, a third at 9,400 m, a tenth at 19,600 m.
	return exp(-maxf(h, 0.0) / 8500.0)


static func sound(h: float) -> float:
	## The speed of sound: slower in cold air.
	return maxf(340.0 - 0.0041 * maxf(h, 0.0), 295.0)


static func wave(m: float, peak: float) -> float:
	## How much harder the air pushes back near and above the speed of sound.
	if m < 0.84:
		return 1.0
	return 1.0 + peak * smoothstep(0.84, 1.05, m) * (1.0 - 0.5 * smoothstep(1.1, 2.6, m))


func set_wings(d: Dictionary) -> void:
	gmax = d.gmax
	gmin = -minf(4.5, float(d.gmax) * 0.4)
	grip = gmax * G / (0.6125 * float(d.corner) * float(d.corner))
	mil = d.mil
	burn = d.burn
	ram = d.ram
	pk = d.pk
	roll_rate = d.roll
	cruise = d.cruise
	var m: float = float(d.top) / 340.0
	cd0 = burn * (1.0 + ram * m) / (0.6125 * float(d.top) * float(d.top) * wave(m, pk))


func ahead() -> Vector3:
	return -frame.z


func face(dir: Vector3) -> void:
	var up := Vector3.UP if absf(dir.normalized().y) < 0.98 else Vector3.BACK
	frame = Basis.looking_at(dir, up)
	att = frame
	bank = 0.0
	rates = Vector3.ZERO
	vel = -frame.z * speed


# ---------------------------------------------------------------- real forces

func fly(dt: float) -> void:
	var n := clampi(ceili(dt / 0.0125), 1, 5)
	for i in n:
		_air_step(dt / n)
	if spin > 0.0:                                    # the quick barrel roll slides us sideways
		var was := spin
		spin = maxf(spin - dt * 8.5, 0.0)
		position += frame.x * spin_way * 48.0 * dt * minf(was, 1.0)


func _air_step(dt: float) -> void:
	var h := position.y
	var thick := air(h)
	speed = vel.length()
	var v := maxf(speed, 1.0)
	var way := vel / v
	mach = speed / sound(h)
	var q := 0.6125 * thick * speed * speed
	var wind := att.inverse() * vel
	aoa = atan2(-wind.y, maxf(-wind.z, 0.01) if speed > 25.0 else 25.0)
	slip = atan2(wind.x, maxf(absf(wind.z), 25.0))
	gear = move_toward(gear, 1.0 if gear_out else 0.0, dt * 0.6)
	var hold := q * grip * (1.0 - 0.32 * smoothstep(0.95, 1.5, mach)) * (1.0 + 0.32 * gear)     # the most this air can push on the wing; flaps come with the wheels
	if wheels:
		_roll(dt, q, hold)
		return
	air_t += dt
	var x := aoa / STALL
	var lift := hold * _wing(x)
	gee = lift / G
	var firm := clampf(q / 3000.0, 0.0, 1.0)          # how firmly the air holds the tail
	stalled = absf(x) > 1.04 or q < 1300.0
	# ---- the hands
	var down := att.inverse() * Vector3.DOWN
	var cmd := _autopilot(hold, way) if auto else _by_hand()
	steer = steer.lerp(Vector2(cmd.x, clampf((cmd.y - 1.0) / (gmax - 1.0), -1.0, 1.0)), 1.0 - exp(-9.0 * dt))
	var x_want := clampf(cmd.y * G / maxf(hold, 1.0), -0.62, 1.0 if hold > cmd.y * G * 0.92 or cmd.y < gmax * 0.8 else 1.10)
	# the nose follows the path; the tail holds the angle the hands ask for
	var turn_x := (lift + down.y * G) / v
	var turn_y := -(down.x * G) / v
	var ask := Vector3(
		clampf(turn_x * firm + (x_want * STALL - aoa) * 5.2 * firm, -1.9, 2.4),
		clampf(turn_y * firm - slip * 4.0 * firm, -0.9, 0.9),
		-cmd.x * roll_rate * minf(1.0, 0.12 + 1.1 * firm))
	if firm < 1.0:                                    # hardly any air: the heavy nose drops
		ask.x += clampf(down.y, -1.0, 1.0) * (1.0 - firm) * 0.75
		ask.y += -clampf(down.x, -1.0, 1.0) * (1.0 - firm) * 0.75
	rates.x = lerpf(rates.x, ask.x, 1.0 - exp(-11.0 * dt))
	rates.y = lerpf(rates.y, ask.y, 1.0 - exp(-8.0 * dt))
	rates.z = lerpf(rates.z, ask.z, 1.0 - exp(-10.0 * dt))
	att = (att * Basis(Vector3.RIGHT, rates.x * dt) * Basis(Vector3.UP, rates.y * dt) * Basis(Vector3.BACK, rates.z * dt)).orthonormalized()
	# ---- the engine
	var breath := pow(thick, 0.72) * (1.0 + ram * minf(mach, 3.0))
	var drag := q * cd0 * wave(mach, pk) * ((7.0 if brake else 1.0) + 2.6 * gear) + 16.0 * lift * lift / maxf(q, 900.0) + q * grip * 0.55 * maxf(absf(x) - 1.0, 0.0)
	var most := burn * breath
	var give := 0.0
	boost = push > 0.6
	if push > 0.0:
		give = (mil + (burn - mil) * clampf((push - 0.6) / 0.4, 0.0, 1.0)) * breath * minf(push / 0.6, 1.0)
	if push < 0.6:                                    # hands off: hold the cruising speed (with the brake out: a slow one)
		var keep := lerpf(slow if brake else cruise, 66.0 if brake else 82.0, gear)      # wheels down: the speed to land at
		give = maxf(give, clampf(drag + G * way.y + (keep - speed) * 0.35, 0.0, mil * breath))
	thrust = lerpf(thrust, give / maxf(most, 0.01), 1.0 - exp(-3.5 * dt))
	# ---- add it all up
	var rise := (att.y - way * att.y.dot(way)).normalized()
	var push_all := rise * lift - way * drag - att.z * thrust * most - att.x * slip * minf(q * grip * 1.6, 60.0) + Vector3.DOWN * G
	vel += push_all * dt
	position += vel * dt
	speed = vel.length()
	_level(dt)


## On the wheels: the stick turns the nose wheel, pulling lifts the nose, and when the wing carries us we are flying.
func _roll(dt: float, _q: float, hold: float) -> void:
	air_t = 0.0
	var side := want.x if auto else stick.x
	var pull := clampf(want.y * 2.0 if auto else stick.y, 0.0, 1.0)
	if speed > 104.0:                                 # far too fast to stay down: it comes off by itself
		pull = maxf(pull, 0.8)
	steer = steer.lerp(Vector2(side, pull), 1.0 - exp(-7.0 * dt))
	var flat := Vector3(-att.z.x, 0, -att.z.z).normalized()
	flat = flat.rotated(Vector3.UP, -steer.x * 0.75 * clampf(speed / 9.0, 0.0, 1.0) / (1.0 + speed / 22.0) * dt)
	var nose := lerpf(asin(clampf(-att.z.y, -1.0, 1.0)), 0.21 * pull * clampf((speed - 44.0) / 18.0, 0.0, 1.0), 1.0 - exp(-3.2 * dt))
	aoa = nose + 0.02
	var lift := hold * _wing(aoa / STALL)
	gee = 1.0
	mach = speed / sound(position.y)
	stalled = false
	slip = 0.0
	boost = push > 0.6
	var most := burn * (1.0 + ram * mach)
	var give := (mil + (burn - mil) * clampf((push - 0.6) / 0.4, 0.0, 1.0)) * minf(push / 0.6, 1.0)
	thrust = lerpf(thrust, give / most, 1.0 - exp(-2.2 * dt))
	var stop := 0.25 + (10.5 if brake else (1.6 if push <= 0.0 else 0.0))
	speed = maxf(speed + (thrust * most * 1.15 - stop - 0.0004 * speed * speed) * dt, 0.0)
	att = Basis.looking_at((flat * cos(nose) + Vector3.UP * sin(nose)).normalized(), Vector3.UP)
	rates = Vector3.ZERO
	vel = flat * speed
	position += vel * dt
	position.y = ground + leg
	if lift > G * 1.03:
		wheels = false
		vel.y = 2.0
	_level(dt)


## How well the wing works at x times its best angle.
func _wing(x: float) -> float:
	var a := absf(x)
	var k := a if a < 0.9 else (0.9 + (a - 0.9) * 0.7 if a < 1.04 else maxf(1.0 - (a - 1.04) * 0.75, 0.25))
	return k * signf(x)


## Rolling and pulling: what the player's stick asks for: (roll -1..1, G).
func _by_hand() -> Vector2:
	var tilt := atan2(att.x.y, att.y.y)               # against the real horizon
	var c := cos(tilt)
	var flat := sqrt(maxf(1.0 - att.z.y * att.z.y, 0.0))
	# hands off, the jet keeps its path: a little pull in a bank, so a banked jet turns by itself
	var ease_in := 1.0 - smoothstep(1.15, 1.5, absf(tilt))
	var hold := lerpf(c, 1.0 / maxf(c, 0.26), ease_in) * flat
	var y := stick.y
	var g := lerpf(hold, gmax, pow(y, 1.25)) if y > 0.0 else lerpf(hold, gmin, pow(-y, 1.25))
	var r := signf(stick.x) * pow(absf(stick.x), 1.45)
	if absf(stick.x) < 0.04 and absf(tilt) < 0.16 and absf(y) < 0.3:       # nearly level: settle level
		r = clampf(tilt * 1.6, -0.12, 0.12)
	return Vector2(r, g)


## Steering by direction: rolls the lift to where we want to go, and pulls.
func _autopilot(hold: float, way: Vector3) -> Vector2:
	var most := minf(gmax * G * effort, hold)
	var nose := -frame.z
	var up := Vector3.UP - way * way.y
	var a := (frame.x * want.x + frame.y * want.y) * most + up * G
	a -= nose * a.dot(nose)
	var b := att.inverse() * a
	var side := absf(want.x)
	var r: float
	var pull: float
	if want.y < -0.02 and side < -want.y * 0.7:       # nose down: push, wings level
		r = clampf(-bank * -1.0, -1.0, 1.0) * 1.6
		pull = maxf(b.y / G, gmin)
	else:
		var off := atan2(b.x, b.y)
		var l := Vector2(b.x, b.y).length()
		r = off * 2.3 * minf(l / 7.0, 1.0)
		pull = l / G * maxf(cos(off), 0.0)
	return Vector2(clampf(r + rates.z * 0.16, -1.0, 1.0), clampf(pull, gmin, gmax))


## Keeps `frame` (our nose, without the bank) in step, and lets it settle upright.
func _level(dt: float) -> void:
	var was := -frame.z
	var now := -att.z
	var axis := was.cross(now)
	var l := axis.length()
	if l > 0.000001:
		frame = Basis(axis / l, atan2(l, was.dot(now))) * frame
	var flat := sqrt(maxf(1.0 - att.z.y * att.z.y, 0.0))
	var off := atan2(frame.x.y, frame.y.y)
	var calm := clampf(1.0 - absf(want.y if auto else 0.0) * 1.25, 0.0, 1.0) if absf(off) > 1.2 else 1.0
	frame = Basis(frame.z.normalized(), -off * minf(1.0, (0.5 + 2.4 * calm) * calm * flat * dt)) * frame
	frame = Basis.looking_at(now, frame.y)
	var rel := frame.inverse() * att
	bank = atan2(rel.x.y, rel.x.x)


# ---------------------------------------------------------------- simple paths

func glide(dt: float) -> void:
	steer = steer.lerp(want, 1.0 - exp(-7.0 * dt))
	frame = Basis(frame.y, -steer.x * yaw_rate * dt) * frame
	frame = Basis(frame.x, steer.y * pitch_rate * dt) * frame
	var off := atan2(frame.x.y, frame.y.y)
	frame = (Basis(frame.z, -off * minf(1.0, 2.9 * dt)) * frame).orthonormalized()
	speed = lerpf(speed, fast if boost else (slow if brake else cruise), 1.0 - exp(-0.9 * dt))
	vel = ahead() * speed
	bank = lerpf(bank, -steer.x * 1.22, 1.0 - exp(-6.0 * dt))
	att = frame * Basis(Vector3.BACK, bank)
	position += vel * dt


func roll_now() -> float:
	return bank - spin_way * (TAU - spin if spin > 0.0 else 0.0)


## The machine as it looks right now, barrel roll and all.
func pose() -> Basis:
	return att if spin <= 0.0 else att * Basis(Vector3.BACK, -spin_way * (TAU - spin))


func roll_over(way: float) -> void:
	if spin <= 0.0:
		spin = TAU
		spin_way = way


func show_body(dt: float, now: float) -> void:
	body.basis = pose().scaled_local(Vector3.ONE * body.get_meta("size", 1.0))
	blink = maxf(blink - dt * 7.0, 0.0)
	for m in mats:
		m.set_shader_parameter("hurt", 0.75 if blink > 0.35 else 0.0)
	for f in flames:
		var k := (0.42 + 0.34 * thrust) if boost else (0.08 if brake else 0.11 + 0.24 * thrust)
		f.scale.z = lerpf(f.scale.z, k, 1.0 - exp(-9.0 * dt))
	# white ribbons off the wingtips when the air is squeezed hard
	var hard := maxf(absf(gee) - 4.0, 0.0) * 0.28 + (0.8 if spin > 0.0 else 0.0)
	if position.y > 9000.0:
		hard = 0.0
	trail_on = lerpf(trail_on, minf(hard, 1.0), 1.0 - exp(-6.0 * dt))
	trail_t -= dt
	if trail_t <= 0.0:
		trail_t = 0.028
		for i in 2:
			trail_a[i].append([body.global_transform * (tips[i] as Vector3), now, trail_on])
			while trail_a[i].size() > 58:
				trail_a[i].pop_front()


## Steer towards a direction. sharp: how eagerly.
func aim_at(dir: Vector3, sharp := 2.4) -> void:
	var l := frame.inverse() * dir.normalized()
	if l.z > 0.25:                                    # behind: keep pulling the way we are already banked
		var lift := Vector2(frame.x.dot(att.y), frame.y.dot(att.y))
		if turn_side == 0.0:                          # and stay with it until it is in front again
			turn_side = signf(l.x * 1.4 + lift.x)
		want = Vector2(turn_side, clampf(l.y * 0.8 - ahead().y * 1.3, -0.45, 0.45))
		return
	if l.z < -0.1:
		turn_side = 0.0
	want = Vector2(clampf(atan2(l.x, -l.z) * sharp, -1, 1), clampf(asin(clampf(l.y, -1, 1)) * sharp, -1, 1))


func dress(part: String, size: float, camo := 1.0) -> MeshInstance3D:
	body = Node3D.new()
	body.set_meta("size", size)
	add_child(body)
	return wear(part, Vector3.ZERO, 1.0, camo)


func wear(part: String, at: Vector3, size := 1.0, camo := 1.0, on: Node3D = null) -> MeshInstance3D:
	var m := Models.make(part, size, camo)
	m.position = at
	(on if on else body).add_child(m)
	mats.append(m.material_override as ShaderMaterial)
	return m


func light_up(places: Array, wide: float, colour := Vector3(1.0, 0.55, 0.12)) -> void:
	for p: Vector3 in places:
		var f := MeshInstance3D.new()
		f.mesh = Fx.flame_mesh()
		var m := ShaderMaterial.new()
		m.shader = preload("res://flame.gdshader")
		m.set_shader_parameter("hot", colour)
		f.material_override = m
		f.position = p
		f.scale = Vector3(wide, wide, 0.8)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(f)
		flames.append(f)


func soot(k: float) -> void:
	for m in mats:
		m.set_shader_parameter("burn", k)
