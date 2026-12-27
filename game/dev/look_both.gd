extends Node
## How a helicopter answers both sticks (rotor.gd: _both_sticks), measured through the real Main: raw sticks in, the machine and the picture out. No
## picture needed: tools/run.sh 120 640 400 --headless res://dev/look_both.tscn -- --craft cobra
## Behind BF: what the same move does in Battlefield 6, read off its panel in players' films (one film each, so roughly).

const DT := 1.0 / 90.0


## The thumbs. Everything between them and the machine is the game's own.
class Thumbs extends RefCounted:
	var l := Vector2.ZERO
	var r := Vector2.ZERO
	var whole := true
	var m: Main

	func left_stick() -> Vector2:
		return l

	func right_stick() -> Vector2:                    # (main.gd takes the slack out of a real right stick itself, unless both sticks fly)
		if m.game.grip() == "both":
			return r
		return r * ((r.length() - 0.12) / 0.88 / r.length()) if r.length() > 0.12 else Vector2.ZERO

	func pace(_dt: float) -> float:
		return DT

	func times() -> int:
		return 1 if whole else 0

	func play(_g: Game, _dt: float) -> void:
		pass

	func after(dt: float) -> void:
		if not whole:
			m.game.clock += dt
			Snd.bladed = m.game.player.rotor != null
			m.game._fly(dt)
			m.game._camera(dt)


var m: Main
var g: Game
var p: Craft
var q: Rotor
var t := Thumbs.new()
var bad := 0


func _ready() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(m)
	m.set_process(false)
	Snd.deaf = true
	t.m = m
	m.bot = t
	Main.by_pad = true
	var a := OS.get_cmdline_user_args()
	var craft := a[a.find("--craft") + 1] if a.has("--craft") else "cobra"
	await get_tree().process_frame
	m.save.plane = craft
	m.game.plane = Planes.find(craft)
	m.fly(-1)
	for i in 200:
		m._process(DT)
	g = m.game
	p = g.player
	q = p.rotor
	t.whole = false
	g.safe = 99999.0
	g.skill = 0.0
	for help in [0, 1]:
		Snd.opt.heli = help
		print("AB ==== %s, %s" % [g.plane.name, "BOTH STICKS" if help == 0 else "BOTH STICKS, HELP"])
		if help == 0:
			_alone()
		_common()
		if help == 1:
			_helped()
	print("AB ==== %d not as they should be" % bad)
	get_tree().quit()


# ---------------------------------------------------------------- tools

func tick() -> void:
	m._process(DT)
	if g.state != "fly":
		print("AB !! state %s" % g.state)
		bad += 1
		g.state = "fly"


func run(secs: float, each := Callable()) -> void:
	for i in roundi(secs / DT):
		if each.is_valid():
			each.call()
		tick()


func put(kmh: float) -> void:
	t.l = Vector2.ZERO
	t.r = Vector2.ZERO
	hold(false)
	g.state = "fly"
	g.hull = g.plane.hull
	p.wheels = false
	p.position = g.field + Vector3(700, 900, 0)
	p.speed = kmh / 3.6
	p.rates = Vector3.ZERO
	p.face(Vector3.FORWARD)
	p.low = 800.0
	p.rudder = 0.0
	Snd.bladed = true
	q.ready_in_the_air()
	g.aim.tail_at = -9.0
	g.aim.zoom = 0.0
	g.head = Vector2.ZERO
	g.shake = 0.0
	tick()


func hold(on: bool) -> void:
	for a: String in ["left_bumper", "pad left_bumper"]:
		if on:
			Input.action_press(a)
		else:
			Input.action_release(a)


func kmh() -> float:
	return p.vel.length() * 3.6


func compass() -> float:
	var f := q.ahead()
	return rad_to_deg(atan2(f.x, -f.z))


func path() -> float:
	return rad_to_deg(atan2(p.vel.x, -p.vel.z))


func nose() -> float:
	return rad_to_deg(asin(clampf(-p.att.z.y, -1.0, 1.0)))


func lean() -> float:
	return rad_to_deg(q._tilt())


## How far the picture has turned to the right.
func picture() -> float:
	var z := -g.cam.basis.z
	return rad_to_deg(atan2(z.x, -z.z))


## One line, with a mark if it lies outside.
func say(what: String, v: float, unit: String, lo: float, hi: float, more := "") -> void:
	var ok := v >= lo and v <= hi
	if not ok:
		bad += 1
	print("AB %s %-58s %8.2f %-6s (%s to %s) %s" % ["  " if ok else "!!", what, v, unit, String.num(lo, 2), String.num(hi, 2), more])


## The thumb that holds an angle: how a player trims it.
func trim_nose(to: float) -> void:
	t.r.y = clampf(-(to - nose()) * 0.12, -1.0, 1.0)


func trim_lean(to: float) -> void:
	t.r.x = clampf((to - lean()) * 0.10, -1.0, 1.0)


# ---------------------------------------------------------------- nobody helps

func _alone() -> void:
	put(0.0)
	t.r.x = 1.0
	run(1.0)
	say("lean, full stick for 1 s: how fast it turns", rad_to_deg(-p.rates.z), "deg/s", q.lean * 0.7, q.lean * 1.05, "BF 90")
	t.r.x = 0.0
	run(0.25)
	say("... and 0.25 s after letting go", rad_to_deg(-p.rates.z), "deg/s", 0, 14)
	put(0.0)
	run(0.05, func() -> void: t.r.x = 0.0)
	t.r = Vector2(0.75, 0.0)
	run(0.4)
	t.r = Vector2.ZERO
	run(0.4)
	var was := lean()
	run(8.0)
	say("a lean stays when he lets go: lost in 8 s", absf(lean() - was), "deg", 0, 2, "from %.0f" % was)
	put(76.0)
	t.l.y = 1.0
	var secs := 0.0
	var h := p.position.y
	while kmh() < 204.0 and secs < 20.0:
		trim_nose(-30.0)
		tick()
		secs += DT
	say("from 76 to 204 km/h, nose 30 deg down, lever up", secs, "s", 5.5, 9.0, "BF 7.0; height %+.0f m" % (p.position.y - h))
	put(223.0)
	h = p.position.y
	run(10.0)
	say("hands off at 223 km/h for 10 s: height", p.position.y - h, "m", -15, 15, "%.0f km/h, nose %.0f" % [kmh(), nose()])
	put(0.0)
	h = p.position.y
	run(10.0)
	say("hands off standing for 10 s: height", p.position.y - h, "m", -2, 2, "%.1f km/h" % kmh())
	put(100.0)
	h = p.position.y
	run(4.0, func() -> void: trim_nose(-30.0))
	say("nose 30 deg down without the lever, 4 s: height", p.position.y - h, "m", -60, -10)
	# the strafe: lean to the right, tail to the left, nose on the same spot
	put(0.0)
	for i in roundi(12.0 / DT):
		trim_lean(30.0)
		trim_nose(0.0)
		t.l = Vector2(clampf(-compass() * 0.06, -1.0, 1.0), 0.45)
		tick()
	say("strafe, 30 deg of lean, 12 s: sideways", p.vel.dot(q.ahead().cross(Vector3.UP)) * 3.6, "km/h", 55, 100, "BF 70 to 95; nose %.1f deg off, height %+.0f m/s" % [compass(), p.vel.y])
	# up and over
	put(200.0)
	t.l.y = 1.0
	var least := 1.0
	for i in roundi(7.0 / DT):
		t.r.y = -1.0
		tick()
		least = minf(least, p.att.y.y)
	say("a loop: how far over it went (up is 1)", least, "", -1.0, -0.8)


# ---------------------------------------------------------------- with and without

func _common() -> void:
	var help := int(Snd.opt.heli) == 1
	put(0.0)
	t.l.y = 1.0
	run(2.0)
	var two := p.vel.y
	run(8.0)
	say("lever up, standing: climbs", p.vel.y, "m/s", 12, 23, "BF 22; after 2 s %.0f %%" % (100.0 * two / p.vel.y))
	t.l.y = 0.0
	run(3.0)
	say("... 3 s after letting go", p.vel.y, "m/s", -1.5, 2.6)
	put(0.0)
	t.l.y = -1.0
	run(8.0)
	say("lever down: sinks", -p.vel.y, "m/s", 7, 13)
	# the tail
	for n: Array in [[0.0, 90, 180, "BF 170, Scout 105 to 130"], [81.0, 80, 135, "BF 120"], [215.0, 40, 85, "BF 60"]]:
		put(float(n[0]))
		t.l.x = 1.0
		var turned := 0.0
		var last := compass()
		var fastest := 0.0
		var said := ""
		for i in roundi(5.0 / DT):
			tick()
			var now := compass()
			turned += wrapf(now - last, -180.0, 180.0)
			last = now
			if i * DT < 2.0:
				fastest = maxf(fastest, rad_to_deg(-p.rates.y))
			if (i + 1) % 90 == 0:
				said += " %.0f" % turned
		say("tail, full stick at %.0f km/h: fastest in 2 s" % n[0], fastest, "deg/s", n[1] * q.tail / 130.0, n[2] * q.tail / 130.0, "%s; turned after 1..5 s:%s" % [n[3], said])
		t.l.x = 0.0
		run(0.45)
		if float(n[0]) == 0.0:
			say("... 0.45 s after letting go it still turns", rad_to_deg(-p.rates.y), "deg/s", 15, 75)
	put(120.0)
	t.l.x = 1.0
	run(1.0)
	say("tail at 120 km/h after 1 s: nose off the path", wrapf(compass() - path(), -180, 180), "deg", 30, 110, "path turned %.0f, lean %.0f" % [path(), lean()])
	# broadside
	put(200.0)
	t.l.x = 1.0
	while absf(wrapf(compass() - path(), -180, 180)) < 80.0:
		tick()
	var before := kmh()
	run(2.0, func() -> void: t.l.x = clampf((90.0 - wrapf(compass() - path(), -180, 180)) * 0.05, -1.0, 1.0))
	say("across at %.0f km/h: lost in 2 s" % before, before - kmh(), "km/h", 48, 135, "BF 120 from 200 km/h")
	# a thumb that slips
	put(0.0)
	t.l = Vector2.UP.rotated(deg_to_rad(10.0)) * Vector2(1, -1)
	run(1.5)
	say("lever pushed 10 deg slanted: the tail turns it", absf(rad_to_deg(p.rates.y)), "deg/s", 0, 1)
	# what he sees
	put(0.0)
	t.l.x = 1.0
	var a := -1.0
	var b := -1.0
	var gap := 0.0
	for i in roundi(1.5 / DT):
		tick()
		if a < 0.0 and compass() > 1.0:
			a = (i + 1) * DT
		if b < 0.0 and picture() > 1.0:
			b = (i + 1) * DT
		gap = maxf(gap, compass() - picture())
	say("the tail: 1 deg in the picture after", b * 1000.0, "ms", 0, 260, "the machine after %.0f ms; the tail stands out %.0f deg" % [a * 1000.0, gap])
	put(100.0)
	t.r.y = 1.0
	a = -1.0
	var up := g.cam.basis.z.y
	for i in roundi(1.0 / DT):
		tick()
		if a < 0.0 and rad_to_deg(absf(asin(g.cam.basis.z.y) - asin(up))) > 1.0:
			a = (i + 1) * DT
	say("the nose: 1 deg in the picture after", a * 1000.0, "ms", 0, 170)
	# the button that stops it
	put(200.0)
	hold(true)
	var secs := 0.0
	var h := p.position.y
	var top := 0.0
	while kmh() > 5.0 and secs < 30.0:
		tick()
		secs += DT
		top = maxf(top, p.position.y - h)
	say("L1 held from 200 km/h: stands after", secs, "s", 3, 12, "height %+.0f m, at most %+.0f" % [p.position.y - h, top])
	put(150.0)
	hold(false)
	if not help:
		t.r = Vector2(1.0, 0.0)
		run(1.9)
	else:
		t.r = Vector2(1.0, 0.5)
		run(2.0)
	t.r = Vector2.ZERO
	was_up = p.att.y.y
	h = p.position.y
	hold(true)
	run(10.0)
	say("L1 from any lean (up was %.1f): level after 10 s" % was_up, p.att.y.y, "", 0.985, 1.0, "%.0f km/h, height %+.0f m" % [kmh(), p.position.y - h])
	hold(false)


var was_up := 1.0


# ---------------------------------------------------------------- the computer along

func _helped() -> void:
	put(60.0)
	t.r.y = 1.0
	var secs := 0.0
	while nose() > -26.0 and secs < 3.0:
		tick()
		secs += DT
	say("nose, full stick: nine tenths of the way after", secs, "s", 0.3, 0.9)
	run(2.0)
	say("... and it ends at", nose(), "deg", -32, -28)
	put(60.0)
	t.r.x = 1.0
	run(2.0)
	say("lean, full stick: ends at", lean(), "deg", 42, 48)
	put(120.0)
	run(1.0)
	var h := p.position.y
	t.r.x = 1.0
	run(1.5)
	var c := compass()
	run(1.0)
	say("turn at 120 km/h, full lean", wrapf(compass() - c, -180, 180), "deg/s", 12, 26, "nose %.0f deg off the path, height %+.1f m, %.0f km/h" % [wrapf(compass() - path(), -180, 180), p.position.y - h, kmh()])
	t.r.x = 0.0
	run(6.0)
	say("let go: how fast it is 6 s later", kmh(), "km/h", 100, 135, "lean %.1f, height %+.1f m" % [lean(), p.position.y - h])
	put(223.0)
	h = p.position.y
	run(10.0)
	say("hands off at 223 km/h for 10 s: height", p.position.y - h, "m", -3, 3, "%.0f km/h" % kmh())
	for v: float in [36.0, 49.0]:
		put(v)
		t.r.y = 1.0
		run(0.1)
		t.r = Vector2.ZERO
		q.was_free = false
		secs = 0.0
		var from := p.position
		while kmh() > 3.0 and secs < 15.0:
			tick()
			secs += DT
		say("let go at %.0f km/h: stands after" % v, secs, "s", 1.0, 5.5, "%.0f m on, height %+.1f" % [from.distance_to(p.position), p.position.y - from.y])
	put(0.0)
	t.r.x = 1.0
	run(3.0)
	var side := p.vel.length() * 3.6
	t.r.x = 0.0
	secs = 0.0
	while kmh() > 3.0 and secs < 15.0:
		tick()
		secs += DT
	say("sideways 3 s, then let go: stands after", secs, "s", 0.5, 5.0, "had %.0f km/h" % side)
	put(0.0)
	h = p.position.y
	t.l.x = 1.0
	run(5.0)
	say("turning on the spot for 5 s: it has wandered", Vector2(p.position.x - g.field.x - 700.0, p.position.z - g.field.z).length(), "m", 0, 4, "height %+.1f" % (p.position.y - h))
