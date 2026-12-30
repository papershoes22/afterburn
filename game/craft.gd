class_name Craft
extends Node3D
## Anything that flies. Fighters fly on real forces: lift grows with speed, thick air and the angle to the wind; hard turns cost speed;
## too slow and the wing lets go; near the speed of sound the air pushes back. Bombers, drones and the ferry keep to simple paths (glide).
##
## The player's jet has more to hold on to: a throttle that stays where it is put (lever), flaps, a rudder, and on some planes swinging
## wings or nozzles that turn down. bare = nobody helps: no computer keeps the path, no limit on the pull, a stall can become a spin.
## guided = War Thunder's way: the player points (guide), and an instructor rolls and pulls the jet there (_instructor).
##
## att   = how the machine really lies in the air (nose = -z, right = x, up = y)
## frame = the same nose without the bank: "right" and "up" as a person on the ground would say it. For steering by direction and markers.

const G := 9.81
const FOOT: Array[float] = [14.0, 12.0, 7.0]      # the rudder: so many degrees a second at 340, 600 and 900 km/h
const STALL := 0.42               # the wing's best angle to the wind, in radians
const NOTCH: Array[float] = [0.0, 0.25, 0.6, 1.0]
const NOZZLE := 1.71              # radians from straight back to the braking stop, a little past straight down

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
var by_lever := false             # the engine follows the lever, not `push`
var lever := 0.0                  # the throttle: 0 idle .. 1 all of the engine .. 1.1 with the afterburner
var rpm := 0.0                    # how fast the engine really turns: it needs a while to follow
var rudder := 0.0                 # -1 left .. 1 right
var bare := false                 # full real: nobody helps
var guided := false               # an instructor flies to where `guide` points
var guide := Vector3.FORWARD
var pedal := 0.0                  # what the instructor does with the rudder
var near_by := 0.0                # AIM: the circle is so near (0 .. 1) that the tail brings the nose on to it, and holds it there,
var yaw_to := 0.0                 # turning so fast (rad/s, to the right); the path comes after it by leaning
var notch := 0                    # the flap lever: 0 up, 1 combat, 2 take-off, 3 landing
var nozzle_to := 0.0              # where the nozzles should point: 0 back .. 1 down
# ---- one button to the hover and one back (hands.gd: _hop_keys). A computer turns the nozzles, brakes, and keeps the height all the way
var hop := 0                      # 0 = nobody asked, 1 = to the hover, and stay there, 2 = off again, until the wing carries it
var hop_in := false               # it stands on its engine: the sticks mean something else now
var hop_h := 0.0                  # the height it keeps
var hop_up := 0.0                 # what his hand says: so fast up or down (m/s)
var hop_stop := false             # and the button that only says stop
var hop_by := Vector3.ZERO        # it stands still against this (a ship that sails)
var wing_now := 0.0               # what the wing carries at this moment (m/s2)
var hop_way := 0.0                # off again by the circle: how steeply he wants up or down (Aim.tick)
var hop_wish := 0.0               # ... in m/s. Sinking because he wants to is no reason to wait with the nozzles
var hop_free := false             # ... and whether he wants something else meanwhile (Game._fly)
var hop_t := 0.0                  # off again: how long it has been on its wing alone
var dry := 0.0                    # what the engine gives without water in it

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
var lag := 1.5                    # how slowly the engine follows
var rotor: Rotor                  # a helicopter: that flies it (rotor.gd)
var pods := false                 # OSPREY: its nozzles are whole engines with rotors on them
var stays := false                # KITE: its wheels never come up. (What that costs it is in its top speed already.)
var brakes := 7.0                 # how hard the air brake holds: so many times the clean plane's drag
var agile := false                # SWALLOW: pulled past the wing's best angle it goes on flying, on its nozzles,
var vane := Vector2.ZERO          # ... and so far a computer turns those, to look at: both down, and the right one against the left (radians)
var burner := true
var swings := false               # wings that sweep back
var jump := false                 # nozzles that turn down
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
var ias := 0.0                    # the speed the wing feels, m/s: less than the real one where the air is thin
var flap := 0.0                   # how far the flaps are out: 0..1
var swing := 0.0                  # the wings: 0 spread .. 1 swept back
var spread := 0.0                 # what folds out under water (kit_diver.gd): 0 folded .. 1
var nozzle := 0.0                 # the nozzles: 0 back .. 1 down (and a little forward)
var hover := 0.0                  # how much the jet stands on its engine instead of its wing
var para := false                 # the brake parachute
var stress := 0.0                 # how close the wings are to coming off: 1 = gone (full real only)
# ---- what is missing (wounds.gd, only the player's plane)
var torn := false
var torn_t := 0.0
var area := Vector2.ONE           # how much each wing still carries: left, right
var ail_k := 1.0                  # how much of its ailerons, tail, fins and engines is left
var tail_k := 1.0
var fin_k := 1.0
var eng_k := 1.0
var eng_side := 0.0               # -1: the left engine is dead, 1: the right one
var rough := 0.0                  # ... and what the torn edges cost
var lopsided := 0.0               # a shot-up wing pulls to one side (full real only)
var foot_off := 0.0               # his feet have put the nose so far off the path (like slip: minus = to the right),
var foot_was := 0.0               # and so fast it was turning a moment ago
var sag := 16.0                   # what lift costs: straight, long wings pay less for it than a jet's
var firm_at := 3000.0             # so much air (its pressure, Pa) and the tail holds it firmly; with less than two fifths of that nothing does
var lands := Vector2(82.0, 66.0)  # wheels down, hands off: so fast it goes by itself, and with the brake held
var off_at := 44.0                # rolling so fast (m/s) the nose begins to come up
var drop_side := 0.0              # a spin: which way, and how far into it
var doors := 0.0                  # the bomb bay: 0 shut .. 1 open, and how many seconds more it stays open
var doors_t := 0.0
var rocket := false               # an engine that needs no air: so many chambers (0..4) burn, for as long as there is fuel (xplane.gd)
var lit := 0
var fuel := 1.0
var gas := 1.0                    # what is left for the small jets that turn it where the air is too thin for a rudder
var firm := 1.0                   # how firmly the air holds the tail: 0 = there is none
var spun := 1.0                   # how fast the blades of a rotor go round: 0 .. 1, and where they are now
var spun_at := 0.0
var gun_yaw := 0.0                # the turret under the chin: to the left, and up
var gun_pitch := 0.0
var aims := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])      # where PUFFIN's five gunners point (ROC has seven): to the left, up, and which way they look at rest
var low := 999.0                  # the air under our wheels, in metres
var hold_now := 0.0               # what the wing could pull right now, in G

var bank := 0.0
var spin := 0.0                   # what is left of a barrel roll, in radians
var spin_way := 1.0
var body: Node3D
var flames: Array[MeshInstance3D] = []
var mats: Array[ShaderMaterial] = []
var blink := 0.0
var moving: Array[Dictionary] = []
var tips_out := Vector3.ZERO
var tips_back := Vector3.ZERO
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
	dry = 0.0
	ram = d.ram
	pk = d.pk
	roll_rate = d.roll
	cruise = d.cruise
	lag = d.get("lag", 1.5)
	sag = d.get("sag", 16.0)
	off_at = d.get("off_at", 44.0)
	firm_at = d.get("firm_at", 3000.0)
	lands = d.get("lands", Vector2(82.0, 66.0))
	burner = d.get("burner", true)
	swings = d.get("swings", false)
	jump = d.get("jump", false)
	rocket = d.has("rocket") or d.has("shuttle")
	pods = d.get("pods", false)
	stays = d.get("fixed", false)
	agile = d.get("agile", false)
	rotor = Rotor.new(self, d.rotors) if d.has("rotors") else null
	var m: float = float(d.top) / 340.0
	cd0 = d.get("slim", burn * (1.0 + ram * m) / (0.6125 * float(d.top) * float(d.top) * wave(m, pk)))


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
	if rotor:
		rotor.step(dt)
		return
	var h := position.y
	var thick := air(h)
	speed = vel.length()
	var v := maxf(speed, 1.0)
	var way := vel / v
	mach = speed / sound(h)
	ias = speed * sqrt(thick)
	var q := 0.6125 * thick * speed * speed
	var wind := att.inverse() * vel
	aoa = atan2(-wind.y, maxf(-wind.z, 0.01) if speed > 25.0 else 25.0)
	slip = atan2(wind.x, maxf(absf(wind.z), 25.0))
	_surfaces(dt)
	if jump:
		_water()
	var hold := q * grip * (1.0 - 0.32 * smoothstep(0.95, 1.5, mach)) * more_lift()       # the most this air can push on the wing
	if wheels:
		foot_off = 0.0
		foot_was = 0.0
		_roll(dt, q, hold)
		return
	air_t += dt
	var x := aoa / STALL
	var lift := hold * _wing(x)
	var tilt := nozzle * NOZZLE                       # which way the engine pushes
	var held_up := thrust * burn * breath(thick) * sin(tilt)
	wing_now = lift
	gee = (lift + held_up) / G
	hover = smoothstep(0.30, 0.75, nozzle) * (1.0 - smoothstep(45.0, 95.0, speed)) * clampf(thrust * 1.8, 0.0, 1.0)
	if hops():                                        # (its small jets work as soon as the nozzles are a little down)
		hover = smoothstep(0.12, 0.35, nozzle) * (1.0 - smoothstep(45.0, 95.0, speed))
	firm = clampf(q / firm_at, 0.0, 1.0)              # how firmly the air holds the tail
	stalled = (absf(x) > (1.04 if not agile else 2.4) or q < firm_at * 13.0 / 30.0 and not (pods and held_up + hold > G)) and hover < 0.4 and not (rocket and h > 15000.0) and not hops()
	# ---- the hands
	var down := att.inverse() * Vector3.DOWN
	var by_foot := rudder if not auto else 0.0
	var cmd: Vector2
	var x_want: float
	if bare and not auto:
		cmd = _full_real(hold)
		x_want = cmd.y
		steer = steer.lerp(Vector2(cmd.x, stick.y), 1.0 - exp(-9.0 * dt))
	else:
		if auto:
			cmd = _autopilot(hold, way)
		elif guided:
			cmd = _instructor(hold, way, dt)
			by_foot = clampf(rudder + pedal, -1.0, 1.0)
		else:
			cmd = _by_hand()
		steer = steer.lerp(Vector2(cmd.x, clampf((cmd.y - 1.0) / (gmax - 1.0), -1.0, 1.0)), 1.0 - exp(-9.0 * dt))
		if hops():
			var tilts := atan2(att.x.y, att.y.y)
			if cmd.x * -tilts > 0.0:                      # no further than 40 degrees: more it couldn't carry
				cmd.x *= clampf((0.70 - absf(tilts)) / 0.25, 0.0, 1.0)
			if hop == 2:
				hop_h = maxf(hop_h, h - (5.0 if low > 25.0 else 0.0))      # (what the engine has gained the wing never takes back: they would pull against each other)
				var wish := want.y * 10.0 if auto and absf(want.y) > 0.12 else (speed * hop_way if guided and absf(hop_way) > 0.03 else 0.0)
				hop_wish = 0.0
				if wish > 0.0 or wish < 0.0 and low > 25.0:      # he, or whoever flies for him, wants up or down: so fast
					hop_h = h + wish * 3.0
					hop_wish = wish
			if not auto and not guided and absf(stick.y) > 0.02:      # he pulls: then that is the height from now on
				hop_h = h
			else:
				cmd.y = (G + clampf((hop_h - h) * 0.6 - vel.y * 1.8, -3.0, 5.0)) / G / maxf(att.y.y, 0.5)
		var pull := cmd.y - held_up / G                # what the engine carries the wing doesn't have to
		x_want = clampf(pull * G / maxf(hold, 1.0), -0.62, 1.0 if hold > pull * G * 0.92 or pull < gmax * 0.8 else _steepest())
		if hops() and hop == 2:                       # off again: the wing takes all it can already, and the engine what is left (the other way round neither began)
			var both := held_up if nozzle > nozzle_to + 0.04 and speed > 40.0 else 0.0      # (called off on the way there: both together would throw it up)
			x_want = clampf((cmd.y * G - both) / maxf(hold, 1.0), -0.3, _leads())
		if rocket and mach > 1.4 and hold < gmax * G * 1.5 and not (stick.y != 0.0 and not auto):       # so little air: the nose goes where it is pointed, not along the path
			var up_there := _steepest()
			if guided:
				var l := att.inverse() * guide
				x_want = clampf((aoa + atan2(l.y, maxf(-l.z, 0.05))) / STALL, -0.62, up_there)
			elif auto and want.y > 0.05:
				x_want = maxf(x_want, up_there * minf(want.y * 1.6, 1.0))
	if torn:
		x_want = _with_what_is_left(x_want)
	hold_now = hold / G
	# the nose follows the path; the tail holds the angle the hands ask for
	var turn_x := (lift + held_up + down.y * G) / v
	var turn_y := -(down.x * G) / v
	var slip_want := -by_foot * 0.17 * (1.0 - 0.6 * smoothstep(9000.0, 45000.0, q))
	var side_k := minf(q * grip * 1.6, 60.0)          # how hard the air pushes on its side (m/s2 for a radian)
	var foot_turn := 0.0
	if not auto and not guided and not rocket:        # his own feet
		side_k = minf(q * grip * 1.6, 100.0)
		foot_turn = _by_foot(dt, by_foot * (1.0 - hover), q, v, side_k) * firm
		slip_want = foot_off
	else:
		foot_off = 0.0
		foot_was = 0.0
	var ask := Vector3(
		clampf(turn_x * firm + (x_want * STALL - aoa) * (5.2 if not bare else 4.2) * firm, -1.9, 2.4),
		clampf(turn_y * firm - (slip - slip_want) * 4.0 * firm - foot_turn, -0.9, 0.9),
		-cmd.x * roll_rate * (1.0 - 0.25 * swing) * minf(1.0, 0.12 + 1.1 * firm))
	if guided and not auto and not rocket and near_by > 0.0:
		var far := lerpf(0.21, 0.06, smoothstep(2000.0, 30000.0, q))      # (so far off its path the tail can hold it)
		ask.y = lerpf(ask.y, clampf((turn_y - yaw_to - (slip - clampf(slip, -far, far)) * 6.0) * firm, -0.9, 0.9), near_by)
	if torn:
		ask = _torn(ask, by_foot, dt)
	if bare and not auto:                             # what a computer would hide from us
		ask.z += slip * 0.4 * firm                    # the wing that is ahead lifts more
		ask.y += cmd.x * clampf(x, 0.0, 1.0) * 0.30 * firm      # the wing that goes up drags
		_spin_step(dt, x, by_foot)
		ask += Vector3(-0.25 * absf(drop_side), drop_side * 1.1, drop_side * 2.9)
	else:
		drop_side = 0.0
	if rocket and firm < 1.0 and gas > 0.0:           # hardly any air: small jets of gas turn it
		ask = ask.lerp(_small_jets(), 1.0 - firm)
	elif firm < 1.0:                                  # hardly any air: the heavy nose drops
		var loose := (1.0 - firm) * (1.0 - hover)
		ask.x += clampf(down.y, -1.0, 1.0) * loose * 0.75
		ask.y += -clampf(down.x, -1.0, 1.0) * loose * 0.75
	if hover > 0.0:
		ask = ask.lerp(_on_the_jet(by_foot), hover)
	var brisk := 1.0 if not rocket else lerpf(0.22, 1.0, firm)
	rates.x = lerpf(rates.x, ask.x, 1.0 - exp(-11.0 * brisk * dt))
	rates.y = lerpf(rates.y, ask.y, 1.0 - exp(-8.0 * brisk * dt))
	rates.z = lerpf(rates.z, ask.z, 1.0 - exp(-10.0 * brisk * dt))
	att = (att * Basis(Vector3.RIGHT, rates.x * dt) * Basis(Vector3.UP, rates.y * dt) * Basis(Vector3.BACK, rates.z * dt)).orthonormalized()
	# ---- the engine
	var drag := q * cd0 * _draggy() * wave(mach, pk + (1.6 * (1.0 - swing) if swings else 0.0)) + sag * lift * lift / maxf(q, 900.0) + q * grip * 0.55 * maxf(absf(x) - 1.0, 0.0)
	drag += q * cd0 * absf(slip) * 7.0 + thrust * burn * speed * nozzle * 0.0042
	var most := burn * breath(thick) * eng_k
	_engine(dt, thick, drag, way, lift)
	# ---- add it all up
	var rise := (att.y - way * att.y.dot(way)).normalized()
	var push_all := rise * lift - way * drag + (att.y * sin(tilt) - att.z * cos(tilt)) * thrust * most - att.x * slip * side_k + Vector3.DOWN * G
	if hop == 1 and hops():                           # (and it brakes a little harder than the air alone would)
		push_all -= way * 4.0 * smoothstep(12.0, 30.0, (vel - hop_by).length())
	vel += push_all * dt
	position += vel * dt
	speed = vel.length()
	_level(dt)


## The rudder under his own feet: so fast the nose turns, and where he leaves it, it stays; the path comes after it in a second or two. (It used to ask
## for an angle to the path, and let go the nose sprang back: nobody could lay a gun with it.) Only so far off the path. Returns how fast it should turn
## now, to the right; foot_off = the angle he has made himself.
func _by_foot(dt: float, by: float, q: float, v: float, side_k: float) -> float:
	var rate := lerpf(lerpf(FOOT[0], FOOT[1], clampf((v - 94.4) / 72.3, 0.0, 1.0)), FOOT[2], clampf((v - 166.7) / 83.3, 0.0, 1.0))
	rate = deg_to_rad(rate) * clampf(0.35 + 0.19 * roll_rate, 0.5, 1.0)      # (a big plane is slower)
	var far := deg_to_rad(lerpf(10.0, 5.0, smoothstep(3000.0, 34000.0, q)))
	var follow := side_k / v                          # how fast the path comes round, for every radian
	var room := clampf((far + foot_off * signf(by)) / (far * 0.4), 0.0, 1.0)
	var turns := clampf(absf(by) * rate, 0.0, lerpf(minf(rate, far * follow), rate, room)) * signf(by)
	var more := clampf((turns - foot_was) / dt / 8.0, -0.5, 0.5)      # (what the tail needs to get going, and to stop)
	foot_was = turns
	foot_off += (-turns - foot_off * follow) * dt
	if hover > 0.5:
		foot_off = 0.0
	return turns + more


## How much the engine makes of this air: less high up, more with the speed.
func breath(thick: float) -> float:
	return 1.0 if rocket else pow(thick, 0.72) * maxf(1.0 + ram * minf(mach, 3.0), 0.12)      # (big rotors bite less, the faster it goes)


## Out where no air holds the tail: how fast the small jets should turn us. Full real: they only push, and it is up to the pilot to stop
## the turn again. Otherwise a computer stops it.
func _small_jets() -> Vector3:
	var s := want if auto else stick
	var foot := rudder if not auto else 0.0
	if bare and not auto:
		return rates + Vector3(s.y, -foot, -s.x) * 0.30
	var flat := Vector3(-att.z.x, 0, -att.z.z).length()
	var tilt := atan2(att.x.y, att.y.y) if flat > 0.25 else 0.0
	if guided:
		var l := att.inverse() * guide
		var off := Vector2(l.x, l.y)
		var err := (-att.z).angle_to(guide)
		off = off.normalized() * err if off.length() > 0.0001 else Vector2(0, err)
		return Vector3(clampf(off.y * 1.5, -0.7, 0.7), clampf(-off.x * 1.5, -0.7, 0.7), -s.x * 1.2 if absf(s.x) > 0.06 else clampf(-tilt * 0.8, -0.5, 0.5))
	if auto:
		return Vector3(s.y * 0.6, -s.x * 0.6, clampf(-tilt * 0.8, -0.5, 0.5))
	return Vector3(s.y * 0.6, -foot * 0.6, -s.x * 1.2)


# ---------------------------------------------------------------- one button to the hover

const WATER := 1.15               # with its nozzles down and a computer along the engine gives so much more (the real Harrier sprays water into it)
const GOES := [30.0, 10.0, 12.5]  # standing on its engine: ahead, back, to the side (m/s)
const TURNS := 1.22               # ... and round (rad/s)
const STOPS := 3.8                # so hard it brakes there (m/s2)


func to_hover() -> void:
	hop = 1
	hop_h = position.y
	hop_up = 0.0


func to_wing() -> void:
	hop = 2
	hop_h = position.y
	hop_up = 0.0
	hop_t = 0.0
	hop_free = false
	hop_way = 0.0
	hop_wish = 0.0
	brake = false


## Is a computer working the nozzles?
func hops() -> bool:
	return hop > 0 and (auto or not bare)


## Could it stand in this air at all? (Standing: big rotors bite less while it is still fast.)
func can_stand() -> bool:
	return (dry if dry > 0.0 else mil) * WATER * pow(air(position.y), 0.72) > G * (1.02 if not pods else 1.10)      # (higher up big rotors could stand, but never fly off again)


## The sticks of the hover. Simple steering, and whoever keeps it there for a gunner: the engine says how fast ahead, the stick turns it.
func _hop_hands() -> Vector2:
	if hop_stop and not auto:
		return Vector2.ZERO
	return Vector2(0.0, -push if hop == 1 else 0.0) if auto else stick


func _water() -> void:
	if dry == 0.0:
		dry = mil
	var now := dry * lerpf(1.0, WATER, smoothstep(0.30, 0.55, nozzle) if auto or not bare else 0.0)
	thrust *= burn / now
	mil = now
	burn = now


## Where the computer wants the nozzles. To the hover: brake out, and as soon as the air allows it straight down and a little past that. The engine
## carries, the wing is left nothing to do: that is what stops it. Off again: as far back as the wing can already carry, never further.
func _nozzles_by_button(dt: float) -> float:
	var v := (vel - hop_by).length()
	if hop == 1:
		lever = 0.0
		brake = v > 16.7
		if speed > (125.0 if not pods else 80.0):
			return 0.0
		if hop_in and _hop_hands().y < -0.05:         # he wants ahead: they push along a little, instead of braking
			return lerpf(0.918, 0.80, -_hop_hands().y)
		return lerpf(0.918, 1.0, smoothstep(1.0, 8.0, (vel - hop_by).dot(Vector3(-att.z.x, 0, -att.z.z).normalized())))
	lever = 1.0
	if nozzle < 0.02 and hold_now > 1.25:             # on its wing. He has it back as soon as he wants something, or as soon as it is fast enough to be left alone
		hop_t += dt
		if hop_free or hold_now > 3.0 or hop_t > 9.0:
			hop = 0
			lever = lever_for(maxf(speed, cruise))
		return 0.0
	var carries := clampf(wing_now * att.y.y, 0.0, G * 1.05)
	if hold_now * _leads() > 1.12 and (hop_free or (carries > G * 0.62 or hold_now * _leads() > 1.5) and vel.y > -1.5 + minf(hop_wish, 0.0) * 1.2):      # (it can, and its nose is up already: the last bit it takes over while they swing back)
		return 0.0
	var up := 2.0 if low < 25.0 or position.y < hop_h + 5.0 else 0.0
	if not auto and not guided and stick.y < -0.15 and low > 25.0:      # he holds the nose down: not up, then
		up = stick.y * 8.0
	var nose := asin(clampf(-att.z.y, -1.0, 1.0))     # (a nose that is up points the engine up, too)
	return clampf(asin(clampf((G + (up - vel.y) * 1.2 - carries) / (mil * breath(air(position.y))), 0.0, 1.0)) - nose, 0.0, 1.19) / NOZZLE


## Off again: how much of its angle the wing is given at this speed. Slowly at first, a nose high up would only brake.
func _leads() -> float:
	return lerpf(0.10, 0.70, smoothstep(12.0, 48.0, speed))


## Standing on its engine with a computer along: like a helicopter that levels itself (rotor.gd), but the stick is a speed, because no air would end it.
## Let go and it stops within a few metres. Small jets of air turn it: no tail that swings on. It never leans further than it can still carry itself.
func _stands(s: Vector2, by: float) -> Vector3:
	var f := Vector3(-att.z.x, 0, -att.z.z).normalized()
	var v := vel - hop_by
	var on := v.dot(f)
	var aside := v.dot(f.cross(Vector3.UP))
	var nose := asin(clampf(-att.z.y, -1.0, 1.0))
	var tilt := atan2(att.x.y, att.y.y)
	var most := minf(acos(clampf(G * 1.03 / (mil * breath(air(position.y))), 0.80, 1.0)), 0.35)
	var ahead_by := clampf((-s.y * (float(GOES[0]) if s.y < 0.0 else float(GOES[1])) - on) * 0.9, -STOPS, STOPS) if hop == 1 else 0.0      # (off again: nothing holds it back)
	var side_by := clampf((s.x * float(GOES[2]) - aside) * 0.9, -STOPS, STOPS)
	var backs := G * tan(clampf(nozzle * NOZZLE - PI * 0.5, 0.0, 0.2)) if hop == 1 else 0.0      # (what the nozzles brake)
	var leans := most * (1.0 - 0.65 * clampf(hop_up / 7.0, 0.0, 1.0))      # (he wants up as well: with its nose far down it sank instead)
	var nose_to := clampf(-atan((ahead_by + backs) / G), -leans, most)
	if hop == 2:                                      # (the wing's angle, over the way it flies)
		nose_to = asin(clampf(vel.y / maxf(speed, 25.0), -0.10, 0.10)) + minf(_leads(), 1.0 / maxf(hold_now, 0.05)) * STALL
	var bank_to := clampf(atan(side_by / G), -most, most)
	var turn := by * TURNS + G * tan(clampf(-tilt, -0.7, 0.7)) / maxf(on, 14.0) * smoothstep(14.0, 28.0, on)
	return Vector3(clampf((nose_to - nose) * 4.2, -1.1, 1.1), -clampf(turn, -1.4, 1.4), clampf((-bank_to - tilt) * 4.5, -1.7, 1.7))


## Wheels, flaps, wings and nozzles need time to get where the levers say.
func _surfaces(dt: float) -> void:
	gear = move_toward(gear, 1.0 if gear_out or stays else 0.0, dt * 0.6)
	if jump:                                          # its flaps come with the nozzles
		notch = 0
		if pods and (wheels or low < 14.0 and gear > 0.5):      # their blades would strike the ground
			nozzle_to = maxf(nozzle_to, 0.612)
		if hops() and not wheels:
			nozzle_to = _nozzles_by_button(dt)
		nozzle = move_toward(nozzle, nozzle_to, dt * (0.75 if not pods else 0.19))
		flap = clampf(nozzle * 1.6, 0.0, 1.0)
	else:
		flap = move_toward(flap, NOTCH[notch], dt * 0.38)
	doors_t = maxf(doors_t - dt, 0.0)
	doors = move_toward(doors, 1.0 if doors_t > 0.0 else 0.0, dt * (4.5 if doors_t > 0.0 else 1.4))
	if swings:                                        # a computer sweeps them with the speed; flaps and wheels only work with the wings spread
		var to := smoothstep(0.55, 0.92, mach) if flap < 0.3 and gear < 0.1 else 0.0
		swing = move_toward(swing, to, dt * 0.55)


## Flaps and spread wings: more lift at the same speed.
func more_lift() -> float:
	return (1.0 + 0.16 * minf(flap / 0.25, 1.0) + 0.30 * maxf(flap - 0.25, 0.0) / 0.75) * (lerpf(1.18, 0.86, swing) if swings else 1.0) * (area.x + area.y) * 0.5


## The tail holds the wing's angle. With half of it he gets half of what he asks for; with none the plane goes back to the one angle that carries it at an easy speed: faster and it climbs, slower and it
## sinks, and so he flies it with the throttle. A computer makes do with flaps and ailerons as well: it keeps a little more.
func _with_what_is_left(x: float) -> float:
	var k := maxf(tail_k, 0.22 if bare and not auto else 0.45)
	if k >= 1.0:
		return x
	var easy := cruise * 0.80
	return lerpf(clampf(G / maxf(0.6125 * grip * more_lift() * easy * easy, 1.0), 0.05, 0.62), x, k)


## What the missing pieces do to the way it turns: less roll, a pull towards the shorter wing, a nose that comes slowly, a tail that swings without its fin, a dead engine on one side.
func _torn(ask: Vector3, by_foot: float, dt: float) -> Vector3:
	var helped := auto or not bare                    # (somebody holds against it for him, most of the way)
	torn_t += dt
	var pull := (area.y - area.x) * clampf(gee / gmax, -0.2, 0.8) * roll_rate * (1.6 if not helped else 0.7)      # (half a wing: full real can hold it up to two thirds of its limit)
	ask.z = ask.z * maxf(ail_k, 0.14 if not helped else 0.26) + pull * firm
	ask.z -= by_foot * 0.75 * (1.0 - ail_k) * firm    # no ailerons: the rudder rolls it, slowly
	ask.x *= lerpf(0.45, 1.0, tail_k)
	if fin_k < 1.0:
		var loose := (1.0 - fin_k) * (1.0 if not helped else 0.5) * firm
		ask.y = lerpf(ask.y, ask.y * 0.25, 1.0 - fin_k) + sin(torn_t * 2.1) * 0.10 * loose
		ask.z += sin(torn_t * 2.1 + 1.2) * 0.045 * roll_rate * loose
	ask.y -= eng_side * thrust * (0.10 if not helped else 0.04) * firm
	return ask


## ... and more drag: how many times that of the clean plane.
func _draggy() -> float:
	return (brakes if brake else 1.0) + rough + (2.4 * gear if not stays else 0.0) + 1.1 * minf(flap / 0.25, 1.0) + 3.4 * maxf(flap - 0.25, 0.0) / 0.75 + (0.30 * (1.0 - swing) if swings else 0.0)


## What the engine gives now. thrust = its share of everything it has here.
func _engine(dt: float, thick: float, drag: float, way: Vector3, lift: float) -> void:
	if rocket:                                        # the emptier, the lighter, the harder it pushes
		boost = lit > 0
		thrust = move_toward(thrust, 0.25 * lit * (0.58 + 0.42 * (1.0 - fuel)), dt * 3.0)
		return
	var b := breath(thick)
	var give := 0.0
	if by_lever:
		rpm = move_toward(rpm, clampf(lever, 0.0, 1.0), dt / lag * (0.35 + 0.9 * rpm))
		boost = burner and lever > 1.0 and rpm > 0.92
		give = mil * (0.05 + 0.95 * pow(rpm, 1.25)) * b
		if boost:
			give = lerpf(mil, burn, 0.30 + 0.70 * clampf((lever - 1.0) / 0.1, 0.0, 1.0)) * b
	else:
		boost = push > 0.6 and burner
		if push > 0.0:
			give = (mil + (burn - mil) * clampf((push - 0.6) / 0.4, 0.0, 1.0)) * b * minf(push / 0.6, 1.0)
		if push < 0.6:                                # hands off: hold the cruising speed (with the brake out: a slow one)
			var keep := lerpf(slow if brake else cruise, lands.y if brake else lands.x, gear)      # wheels down: the speed to land at
			if stays:
				keep = slow if brake or gear_out else cruise
			if pods and nozzle_to > 0.3:              # (its rotors are on their way up: it wants to stand)
				keep = 0.0
			give = maxf(give, clampf(drag + G * way.y + (keep - speed) * 0.35, 0.0, mil * b))
		rpm = lerpf(rpm, clampf(give / maxf(mil * b, 0.01), 0.0, 1.0), 1.0 - exp(-3.0 * dt))
	var stands := smoothstep(0.15, 0.45, nozzle) * (1.0 - smoothstep(60.0, 110.0, speed) if not hops() or hop == 2 else 1.0)
	if hops() and hop == 2:                           # all it has: the nozzles see to it that it carries
		give = mil * b
		if nozzle > nozzle_to + 0.04:                 # (big rotors turn slowly: no leap into the air meanwhile)
			give = clampf((G + (2.0 - vel.y) * 1.2 - lift * att.y.y) / maxf(sin(nozzle * NOZZLE) * att.y.y, 0.3), give * 0.55, give)
	elif stands > 0.0 and not (bare and not auto):    # the computer keeps the height; the lever says up or down
		var up := climb_wish()
		var by_wing := lift * att.y.y
		if hops():
			by_wing = minf(by_wing, 0.0) + maxf(by_wing - 4.0, 0.0)
		var need := (G + (up - vel.y) * (1.2 if not hop_in else 2.2) - by_wing) / maxf(sin(nozzle * NOZZLE) * att.y.y, 0.3)
		if pods and auto and not by_lever:            # (tipped forward they have to pull it on as well, or it never gets fast enough for its wing)
			need = maxf(need, push * mil * b * (1.0 - smoothstep(0.70, 0.88, nozzle)))
		give = lerpf(give, clampf(need, 0.0, mil * b), stands)
		if hops() and by_lever and stands >= 1.0:     # (what one hears and reads on the panel is the engine that carries it, not the lever nobody holds)
			rpm = clampf(give / maxf(mil * b, 0.01), 0.0, 1.0)
	thrust = lerpf(thrust, give / maxf(burn * b, 0.01), 1.0 - exp((-3.5 if not by_lever else -6.0) * dt))


## Standing on the engine: how fast we want to go up, in m/s. The middle of the lever's way holds the height.
func climb_wish() -> float:
	if hops():
		var hand := want.y * 11.0 if auto else hop_up
		if absf(hand) > 0.15:
			hop_h = position.y + vel.y * (0.53 if hop_in else 0.8)      # (where it comes to rest when he lets go)
		else:
			hand = clampf((hop_h - position.y) * (0.8 if not hop_in else 1.1), -3.0, 4.0)
		return maxf(hand, -1.4 - maxf(low, 0.0) * 0.14)
	var up := want.y * 11.0 if auto else 0.0          # simple: the stick says up or down, the throttle is for getting on
	if pods and auto and not by_lever and push > 0.05 and low < 30.0:      # (first of all off the ground)
		up = maxf(up, 7.0 * push)
	if by_lever:
		up = remap(clampf(lever, 0.62, 1.0), 0.62, 1.0, 0.0, 14.0) - remap(clampf(lever, 0.0, 0.42), 0.0, 0.42, 9.0, 0.0)
	return maxf(up, -1.4 - maxf(low, 0.0) * 0.14)     # softly on to the ground


## Too slow for the tail to work: small jets of air at the nose, the tail and the wingtips turn us.
func _on_the_jet(by_foot: float) -> Vector3:
	var s := want if auto else stick
	if bare and not auto:
		return Vector3(s.y * 0.9, -by_foot * 0.9, -s.x * 1.4)
	if hop > 0:
		return _stands(_hop_hands(), by_foot if not auto else want.x)
	var f := Vector3(-att.z.x, 0, -att.z.z).normalized()
	var on := vel.dot(f)
	var aside := vel.dot(f.cross(Vector3.UP))
	var nose := asin(clampf(-att.z.y, -1.0, 1.0))
	var tilt := atan2(att.x.y, att.y.y)
	var free := 1.0 - minf(absf(s.y) * 3.0, 1.0)      # let go and it stops by itself
	if auto and not by_lever:
		free = 1.0 - minf(push * 2.0, 1.0)
		s.y = -0.75 * push * (smoothstep(0.74, 0.90, nozzle) if pods else 1.0) + (0.6 if brake else 0.0)      # (turning rotors pull it on by themselves)
	var nose_to := s.y * 0.30 + clampf(on * 0.014, -0.15, 0.20) * free
	var bank_to := clampf(s.x * 0.22 - aside * 0.020, -0.4, 0.4)
	return Vector3(clampf((nose_to - nose) * 2.6, -0.8, 0.8), -clampf(s.x * 0.75 + by_foot * 0.9, -1.0, 1.0), clampf((-bank_to - tilt) * 3.0, -1.4, 1.4))


## On the wheels: the stick turns the nose wheel, pulling lifts the nose, and when the wing carries us we are flying.
func _roll(dt: float, _q: float, hold: float) -> void:
	air_t = 0.0
	hover = 0.0
	drop_side = 0.0
	var side := want.x if auto else clampf(stick.x + rudder, -1.0, 1.0)
	var pull := clampf(want.y * 2.0 if auto else stick.y, 0.0, 1.0)
	if speed > 104.0 and not bare:                    # far too fast to stay down: it comes off by itself
		pull = maxf(pull, 0.8)
	steer = steer.lerp(Vector2(side, pull), 1.0 - exp(-7.0 * dt))
	var flat := Vector3(-att.z.x, 0, -att.z.z).normalized()
	flat = flat.rotated(Vector3.UP, -steer.x * 0.75 * clampf(speed / 9.0, 0.0, 1.0) / (1.0 + speed / 22.0) * dt)
	var nose := lerpf(asin(clampf(-att.z.y, -1.0, 1.0)), 0.21 * pull * clampf((speed - off_at) / (off_at * 9.0 / 22.0), 0.0, 1.0), 1.0 - exp(-3.2 * dt))
	aoa = nose + 0.02
	var lift := hold * _wing(aoa / STALL)
	gee = 1.0
	mach = speed / sound(position.y)
	ias = speed * sqrt(air(position.y))
	stalled = false
	slip = 0.0
	var b := (1.0 + ram * mach) * eng_k
	var idle := lever < 0.05 if by_lever else push <= 0.0
	if by_lever:
		_engine_on_the_ground(dt, b)
	else:
		boost = push > 0.6 and burner
		var give := (mil + (burn - mil) * clampf((push - 0.6) / 0.4, 0.0, 1.0)) * minf(push / 0.6, 1.0)
		thrust = lerpf(thrust, give / (burn * b), 1.0 - exp(-2.2 * dt))
		rpm = clampf(give / mil, 0.0, 1.0)
	var tilt := nozzle * NOZZLE
	var ahead_push := thrust * burn * b * cos(tilt)
	var stop := 0.25 + (10.5 if brake else (1.6 if idle else 0.0)) + (0.0017 * speed * speed if para else 0.0)
	speed = maxf(speed + (ahead_push * 1.15 - stop - 0.0004 * speed * speed) * dt, 0.0)
	att = Basis.looking_at((flat * cos(nose) + Vector3.UP * sin(nose)).normalized(), Vector3.UP)
	rates = Vector3.ZERO
	vel = flat * speed
	position += vel * dt
	position.y = ground + leg
	if lift + thrust * burn * b * sin(tilt) > G * 1.03:
		wheels = false
		para = false
		vel.y = 2.0
	_level(dt)


func _engine_on_the_ground(dt: float, b: float) -> void:
	if rocket:                                        # it is down: nothing burns any more
		boost = false
		thrust = 0.0
		return
	rpm = move_toward(rpm, clampf(lever, 0.0, 1.0), dt / lag * (0.35 + 0.9 * rpm))
	boost = burner and lever > 1.0 and rpm > 0.92
	var give := mil * (0.05 + 0.95 * pow(rpm, 1.25)) * b
	if boost:
		give = lerpf(mil, burn, 0.30 + 0.70 * clampf((lever - 1.0) / 0.1, 0.0, 1.0)) * b
	thrust = lerpf(thrust, give / (burn * b), 1.0 - exp(-5.0 * dt))


## How far past the wing's best angle the hands may pull. Coming back from space it falls belly first: that is what slows it down up there.
func _steepest() -> float:
	if agile:                                         # (with a computer along only a little: every bit of it costs speed)
		return 2.3 if bare and not auto else 1.35
	return 1.10 if not rocket else lerpf(1.10, 2.3, smoothstep(1.4, 2.4, mach))


## How well the wing works at x times its best angle.
func _wing(x: float) -> float:
	var a := absf(x)
	if agile and a > 1.04:                            # the small wings in front and the nozzles hold it: it gives way slowly, and never drops
		return maxf(1.0 - (a - 1.04) * 0.24, 0.6) * signf(x)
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
	var s := stick
	var y := s.y
	var g := lerpf(hold, gmax, pow(y, 1.25)) if y > 0.0 else lerpf(hold, gmin, pow(-y, 1.25))
	var r := signf(s.x) * pow(absf(s.x), 1.45)
	if absf(s.x) < 0.04 and absf(tilt) < 0.16 and absf(y) < 0.3:       # nearly level: settle level
		r = clampf(tilt * 1.6, -0.12, 0.12)
	return Vector2(r, g)


## Full real. The stick moves the tail, and the tail sets the wing's angle to the wind: how hard that pulls depends on the speed. Let go, and
## the jet carries itself at whatever speed it has, wings where you left them. (roll -1..1, the angle)
func _full_real(hold: float) -> Vector2:
	var span := reach_of(hold)
	var mid := middle_of(hold)
	var y := signf(stick.y) * pow(absf(stick.y), 1.45)
	var r := signf(stick.x) * pow(absf(stick.x), 1.4)
	return Vector2(clampf(r + lopsided * 0.10, -1.0, 1.0), mid + ((span.y - mid) * y if y > 0.0 else (mid - span.x) * y))


## How far the stick moves the wing's angle in full real: a little past what the wings are built for, and past the stall when slow.
func reach_of(hold: float) -> Vector2:
	var carry := maxf(hold, 1.0)
	return Vector2(maxf(-0.62, gmin * 1.25 * G / carry), minf(maxf(1.16, _steepest()), gmax * 1.25 * G / carry))


## The wing's angle with the stick in the middle: whatever carries the jet level at this speed.
func middle_of(hold: float) -> float:
	return clampf(clampf(att.y.y, -0.4, 1.0) * G / maxf(hold, 5.0), -0.3, 0.8)


## Pulled too far for too long, one wing lets go before the other and the jet turns round that one. Let go of the stick and it comes out;
## the other pedal makes that quicker.
func _spin_step(dt: float, x: float, by_foot: float) -> void:
	if absf(x) > 1.10 and speed > 20.0 and hover < 0.3 and not (rocket and mach > 1.2) and not agile:
		if drop_side == 0.0:
			drop_side = 0.02 * (signf(-by_foot) if absf(by_foot) > 0.1 else (signf(slip) if absf(slip) > 0.02 else [-1.0, 1.0].pick_random()))
		drop_side = move_toward(drop_side, signf(drop_side), dt * 0.32)
	elif drop_side != 0.0:
		drop_side = move_toward(drop_side, 0.0, dt * (0.42 + (0.60 if by_foot * drop_side > 0.05 else 0.0)))


## War Thunder's way of flying: the player points at a place in the sky (guide), and this rolls the jet over, pulls it round and stops
## there. It never pulls past what the wing holds. Close to the mark the rudder does the last bit, so the guns can be laid finely.
func _instructor(hold: float, way: Vector3, dt: float) -> Vector2:
	var nose := -att.z
	var l := att.inverse() * guide
	var err := nose.angle_to(guide)
	var most := minf(gmax * G * effort, hold)
	var tilt := atan2(att.x.y, att.y.y)
	var up := Vector3.UP - way * way.y
	var side := guide - nose * guide.dot(nose)
	if side.length() < (0.02 if err > 1.5 or rocket else 0.0003):      # dead ahead, or dead behind: keep pulling the way we lie
		side = att.y if err > 1.5 else Vector3.ZERO
	side = side.normalized()
	var near := 1.0 - smoothstep(0.02, 0.10, err)     # the last few degrees: flat, by foot
	var turn := side * minf(err * 2.1 * maxf(speed, 60.0), most)
	var flat := att.x * turn.dot(att.x)
	turn -= flat * near * (0.75 if rocket else 1.0)
	near_by = near
	yaw_to = clampf(l.x * 5.0, -0.6, 0.6) + rudder * 0.22
	if not rocket:                                    # the nose by the tail, at once; the path comes round by leaning
		turn += att.x * clampf((l.x - slip) * 1.6 * speed, -0.5 * most, 0.5 * most) * near
	pedal = lerpf(pedal, clampf(l.x * 9.0, -1.0, 1.0) * near, 1.0 - exp(-9.0 * dt))
	var b := att.inverse() * (turn + up * G)
	var r: float
	var pull: float
	var push_it := l.y < 0.0 and absf(l.x) < -l.y * 0.9 and err < 0.62 and l.z < 0.0
	if push_it and att.y.y > 0.3:                     # a little lower: push, wings level, nobody rolls on his back for that
		r = clampf(tilt * 1.8, -1.0, 1.0)
		pull = maxf(b.y / G, gmin)
	else:
		var off := atan2(b.x, b.y)
		var long := Vector2(b.x, b.y).length()
		r = off * 2.5 * minf(long / 7.0, 1.0)
		pull = long / G * maxf(cos(off), 0.0)
	if absf(stick.x) > 0.0:                           # he rolls by hand: over to him, and not with a jerk
		var his := smoothstep(0.0, 0.35, absf(stick.x))
		r = lerpf(r, signf(stick.x) * pow(absf(stick.x), 1.3), his)
		pedal *= 1.0 - his
		if absf(stick.y) <= 0.06 and not rocket:      # ... and the nose stays on the circle meanwhile
			var holds := 1.0 - smoothstep(0.12, 0.35, err)
			pull = lerpf(pull, lerpf(pull, b.y / G, holds), his)
			near_by = lerpf(near_by, holds, his)
		else:
			near_by *= 1.0 - his
	if absf(stick.y) > 0.06:                          # ... or pulls
		near_by = 0.0
		pull = lerpf(1.0, gmax if stick.y > 0.0 else gmin, absf(stick.y))
	return Vector2(clampf(r + rates.z * 0.16, -1.0, 1.0), clampf(pull, gmin, gmax))


## Where the lever has to stand to keep this speed in level flight.
func lever_for(v: float) -> float:
	var thick := air(position.y)
	var q := 0.6125 * thick * v * v
	mach = v / sound(position.y)
	var need := q * cd0 * _draggy() * wave(mach, pk) + sag * G * G / maxf(q, 900.0)
	return clampf(pow(maxf(need / (mil * breath(thick)) - 0.05, 0.0) / 0.95, 0.8), 0.0, 1.0)


## The slowest it still flies, wheels and flaps as they are now (m/s at the sea).
func stall_speed() -> float:
	return sqrt(G / (0.6125 * grip * more_lift()))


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
	if not moving.is_empty():
		_show_surfaces(dt)
	blink = maxf(blink - dt * 7.0, 0.0)
	for m in mats:
		m.set_shader_parameter("hurt", 0.75 if blink > 0.35 else 0.0)
	if rocket:
		_show_chambers(dt)
	for f in flames if not rocket else []:
		var k := (0.42 + 0.34 * thrust) if boost else (0.08 if brake and not by_lever else 0.11 + 0.24 * thrust)
		var wide: float = f.get_meta("wide")
		if by_lever and not boost:                    # without the afterburner only a glow, and that grows with the throttle
			k = 0.03 + 0.16 * thrust
			wide *= 0.30 + 0.45 * minf(thrust * burn / mil, 1.0)
		f.scale.x = lerpf(f.scale.x, wide, 1.0 - exp(-9.0 * dt))
		f.scale.y = f.scale.x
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


## Four small flames, one for each chamber. Where the air is thin nothing holds them together: they spread out.
func _show_chambers(dt: float) -> void:
	var loose := 1.0 - air(position.y)
	for i in flames.size():
		var f := flames[i]
		var on := 1.0 if i < lit and thrust > 0.01 else 0.0
		var wide: float = f.get_meta("wide")
		f.scale.x = lerpf(f.scale.x, maxf(wide * on * (1.0 + 2.6 * pow(loose, 3.0)), 0.001), 1.0 - exp(-12.0 * dt))
		f.scale.y = f.scale.x
		f.scale.z = lerpf(f.scale.z, maxf((0.42 + 0.30 * loose) * on, 0.001), 1.0 - exp(-12.0 * dt))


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


## A plane with everything on it that moves: flaps, ailerons, tails, rudders, air brakes, swinging wings, nozzles.
func dress_plane(p: Dictionary) -> void:
	var list := Models.moving(p.id)
	dress(str(p.id) + ("_b" if not list.is_empty() else ""), p.size)
	for i in list.size():
		var m: Dictionary = list[i]
		var n := wear("%s_m%d" % [p.id, i + 1], Vector3.ZERO)
		if m.kind == "prop":                          # (a dark edge round its disc would fill it)
			(n.material_override as ShaderMaterial).next_pass = null
		moving.append({"node": n, "kind": m.kind, "side": float(m.side), "way": float(m.way), "on": int(m.on), "at": Vector3(m.at[0], m.at[1], m.at[2]), "axis": Vector3(m.axis[0], m.axis[1], m.axis[2]).normalized(), "now": 0.0})
		if m.kind == "disc":
			_veil_of_blades(n, moving.back(), int(m.n))
		n.visible = m.kind != "hot" and not (m.kind == "egg" and int(m.side) > 0)      # (kit_sunbird.gd shows it when it is, kit_cuckoo.gd which egg it has)
	var w: Vector3 = p.tips
	tips_out = w
	tips_back = p.get("tips_back", w)
	tips = [Vector3(-w.x, w.y, w.z), w]


## Puts them where the hands, or the air, have them now.
func _show_surfaces(dt: float) -> void:
	var quick := 1.0 - exp(-14.0 * dt)
	for m: Dictionary in moving:
		var to := 0.0
		match m.kind:
			"flap": to = 0.72 * pow(flap, 0.7)
			"ail": to = -steer.x * 0.42 * m.side + 0.12 * flap
			"elev": to = -steer.y * 0.30 - steer.x * 0.10 * m.side
			"canard": to = steer.y * 0.30
			"rud": to = clampf(rudder + (pedal if guided else 0.0) + steer.x * 0.18, -1.0, 1.0) * 0.45
			"brake": to = m.way * (0.95 if brake else 0.0)
			"brake_side": to = m.side * (0.95 if brake else 0.0)
			"sweep": to = -m.side * swing * 0.84
			"fold": to = m.side * (1.0 - spread) * 1.25   # (EMPEROR's screws and feet: drawn spread, folded in the air)
			"door": to = -m.side * 1.42 * doors
			"noz": to = nozzle * NOZZLE + vane.x + vane.y * m.side
			"pod": to = nozzle * NOZZLE
			"turret": to = gun_yaw
			"barrel": to = gun_pitch
			"dome":                                   # the disc on a flying radar: once round in ten seconds
				m.now = fmod(float(m.now) + dt * 0.63, TAU)
				to = m.now
			"bay": to = -m.side * 1.9 * (1.0 - doors)      # (drawn open)
			"lip": to = m.side * 1.35 * doors             # (POTOO's mouth; drawn shut)
			"sail", "hot", "egg", "young": to = 0.0
			"bill": to = (maxf(0.27 + gun_pitch, 0.0) if m.side > 0.0 else -0.50 + minf(gun_pitch, 0.0)) * doors      # (kit_sunbird.gd: it opens to shoot, the upper half only as far as the ray needs: the pilot looks over it)
			"ramp": to = -0.54 * (1.0 - doors)            # (under a transport's tail; drawn open)
			"hub", "rotor", "disc":
				_show_rotor(m, dt)
				continue
			"mount":
				var a := aims[int(m.way) - 1]
				var b := Basis(Vector3.UP, a.x) * Basis(Vector3.RIGHT, a.y) * Basis(Vector3.UP, -a.z)
				(m.node as Node3D).transform = Transform3D(b, (m.at as Vector3) - b * (m.at as Vector3))
				continue
			"prop":                                   # they never stand quite still in the air
				m.now = fmod(float(m.now) + dt * (3.0 + (34.0 * rpm + 14.0 * thrust if not m.get("dead", false) else 0.0)) * float(m.way), TAU)
				to = m.now
		m.now = to if m.kind in ["sweep", "noz", "flap", "prop", "door", "pod", "turret", "barrel", "dome", "ramp", "bill", "fold"] else lerpf(m.now, to, quick)
		var t := Transform3D(Basis(m.axis as Vector3, m.now), Vector3.ZERO)
		t.origin = (m.at as Vector3) - t.basis * (m.at as Vector3)
		if m.on > 0:                                  # it sits on another part that has moved
			t = (moving[m.on - 1].node as Node3D).transform * t
		(m.node as Node3D).transform = t
	if swings:
		var w := tips_out.lerp(tips_back, swing)
		tips = [Vector3(-w.x, w.y, w.z), w]


## What one sees of blades that turn too fast to see: a disc of its own (rotor.gdshader).
func _veil_of_blades(n: MeshInstance3D, m: Dictionary, blades: int) -> void:
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://rotor.gdshader")
	var a: Vector3 = m.axis
	var u := a.cross(Vector3.UP if absf(a.y) < 0.8 else Vector3.RIGHT).normalized()
	var reach := 0.0
	for p in n.mesh.get_faces():
		reach = maxf(reach, (p - (m.at as Vector3)).length())
	sm.set_shader_parameter("hub", m.at)
	sm.set_shader_parameter("along", u)
	sm.set_shader_parameter("across", a.cross(u))
	sm.set_shader_parameter("wide", reach)
	sm.set_shader_parameter("blades", float(blades))
	mats.erase(n.material_override as ShaderMaterial)
	mats.append(sm)
	n.material_override = sm
	n.layers = 1                                      # (it throws no shadow of its own: the blades do)
	m["quick"] = 226.0 / reach                        # all blade tips run at about the same speed
	for q in moving:                                  # hub and blades of the same rotor turn with it
		if q.at == m.at:
			q["quick"] = m.quick


## A rotor: its hub, its blades while they are slow, the veil when they are quick. The big one leans the way the stick is held.
func _show_rotor(m: Dictionary, dt: float) -> void:
	var node: MeshInstance3D = m.node
	var quick: float = m.get("quick", 30.0)
	m.now = fmod(float(m.now) + dt * quick * spun * float(m.way), TAU)
	var veil := smoothstep(0.30, 0.72, spun)
	var spin_it := Basis(m.axis as Vector3, m.now)
	if m.kind == "disc":
		node.visible = veil > 0.02
		var sm := node.material_override as ShaderMaterial
		sm.set_shader_parameter("turned", float(m.now) * float(m.way))
		sm.set_shader_parameter("smear", maxf(quick * spun * 0.0167, 0.06))
		sm.set_shader_parameter("k", veil)
		spin_it = Basis.IDENTITY
	elif m.kind == "rotor":
		node.visible = veil < 0.98
	if (m.axis as Vector3).y > 0.9:
		spin_it = Basis(Vector3.RIGHT, steer.y * 0.055) * Basis(Vector3.BACK, -steer.x * 0.055) * spin_it
	var t := Transform3D(spin_it, Vector3.ZERO)
	t.origin = (m.at as Vector3) - t.basis * (m.at as Vector3)
	if int(m.on) > 0:
		t = (moving[int(m.on) - 1].node as Node3D).transform * t
	node.transform = t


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
		f.set_meta("wide", wide)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(f)
		flames.append(f)


func soot(k: float) -> void:
	for m in mats:
		m.set_shader_parameter("burn", k)
