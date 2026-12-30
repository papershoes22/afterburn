extends "res://dev/look_both.gd"
## The one button to the hover and the one back (Craft.to_hover, to_wing), and how it stands: measured through the real Main like look_both.gd.
## tools/run.sh 200 640 400 --headless res://dev/look_hover.tscn -- --craft kingfisher [--modes 0,1,3]

var top := 0.0
var low := 0.0


func _ready() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(m)
	m.set_process(false)
	Snd.deaf = true
	t.m = m
	m.bot = t
	Main.by_pad = true
	var a := OS.get_cmdline_user_args()
	var craft := a[a.find("--craft") + 1] if a.has("--craft") else "kingfisher"
	var modes := (a[a.find("--modes") + 1] if a.has("--modes") else "1,3").split(",")
	await get_tree().process_frame
	m.save.plane = craft
	m.game.plane = Planes.find(craft)
	m.fly(-1)
	for i in 200:
		m._process(DT)
	g = m.game
	p = g.player
	t.whole = false
	g.safe = 99999.0
	g.skill = 0.0
	for how in modes:
		Snd.opt.steer = int(how)
		print("AB ==== %s, %s" % [g.plane.name, ["SIMPLE", "ASSISTED", "FULL REAL", "AIM"][int(how)]])
		for v: float in ([250.0, 600.0, 900.0] if not p.pods else [250.0, 450.0, 560.0]):
			_to_it(v, 600.0)
			await get_tree().process_frame
		_to_it(450.0, 3000.0)
		_away(600.0, 99.0)
		_away(15.0, 99.0)
		_away(600.0, 60.0)
		_away(600.0, 150.0)
		if int(how) == 3:
			for down: float in [0.02, 0.04, 0.08]:
				_away_down(down)
		if int(how) != 0:
			_hands()
		else:
			_simple()
		await get_tree().process_frame
	print("AB ==== %d not as they should be" % bad)
	get_tree().quit()


func up_there(v: float, h: float) -> void:
	t.l = Vector2.ZERO
	t.r = Vector2.ZERO
	hold(false)
	g.state = "fly"
	g.hull = g.plane.hull
	p.wheels = false
	p.gear_out = false
	p.gear = 0.0
	p.spun = 1.0
	p.position = g.field + Vector3(700, 0, 0)
	p.position.y = World.floor_y(p.position.x, p.position.z) + h + p.leg
	p.speed = v / 3.6
	p.rates = Vector3.ZERO
	p.face(Vector3.FORWARD)
	p.air_t = 99.0
	p.low = h
	p.rudder = 0.0
	p.push = 0.0
	m.foot = 0.0
	g.hands.fresh_in_the_air()
	g.aim.pitch = 0.0
	g.shake = 0.0
	run(0.3)
	top = 0.0
	low = 0.0


func watch(h: float) -> void:
	top = maxf(top, p.position.y - h)
	low = minf(low, p.position.y - h)


func rel() -> Vector2:
	var f := Vector3(-p.att.z.x, 0, -p.att.z.z).normalized()
	return Vector2(p.vel.dot(f.cross(Vector3.UP)), p.vel.dot(f)) * 3.6


func bearing() -> float:
	return rad_to_deg(atan2(-p.att.z.x, p.att.z.z))


## HOVER at this speed: seconds, metres, height.
func _to_it(v: float, h: float) -> void:
	up_there(v, h)
	var from := p.position
	g.hands._hop_key(1)
	var secs := 0.0
	while p.speed > 2.0 and secs < 60.0:
		tick()
		secs += DT
		watch(from.y)
	var far := Vector2(p.position.x - from.x, p.position.z - from.z).length()
	say("HOVER at %d km/h, %d m up: stands after" % [int(v), int(h)], secs, "s", 5, 24, "%d m on, height %+.0f to %+.0f" % [int(far), low, top])
	if low < -20.0:
		bad += 1
		print("AB !!    too low")
	var at := p.position
	run(20.0)
	say("... 20 s later it has moved", at.distance_to(p.position), "m", 0, 9 if h < 2000.0 else 20, "%.1f km/h" % (p.speed * 3.6))


## FLY: from standing (99), or on the way to it at this speed.
func _away(h: float, at: float) -> void:
	up_there(0.0 if at > 90.0 and at < 100.0 else 350.0, h)
	var from := p.position
	g.hands._hop_key(1)
	if at > 90.0 and at < 100.0:
		p.nozzle = 0.918
		p.thrust = 0.8
		run(3.0)
	else:
		while p.speed * 3.6 > at:
			tick()
	from = p.position
	top = 0.0
	low = 0.0
	g.hands._hop_key(-1)
	var secs := 0.0
	while p.hop == 2 and secs < 60.0:
		tick()
		secs += DT
		watch(from.y)
	say("FLY %s, %d m up: on its wing after" % ["standing" if at > 90.0 and at < 100.0 else "at %d km/h" % int(at), int(h)], secs, "s", 0.5, 16, "%d km/h, height %+.0f to %+.0f" % [int(p.speed * 3.6), low, top])
	if low < -20.0 or low < -h:
		bad += 1
		print("AB !!    too low")


## FLY with the circle a little under the horizon: it sinks as he wants it to, and the nozzles go all the way nevertheless.
func _away_down(by: float) -> void:
	up_there(0.0, 1500.0)
	g.hands._hop_key(1)
	p.nozzle = 0.918
	p.thrust = 0.8
	run(3.0)
	g.hands._hop_key(-1)
	var secs := 0.0
	while p.hop == 2 and secs < 60.0:
		g.aim.pitch = g.aim.lifted - by
		tick()
		secs += DT
	say("FLY, the circle %.1f degrees down: on its wing after" % rad_to_deg(by), secs, "s", 0.5, 24, "%d km/h, %.1f m/s" % [int(p.speed * 3.6), p.vel.y])
	g.aim.pitch = 0.0


## Simple steering: the left stick turns it, and up is up; the trigger is how fast ahead.
func _simple() -> void:
	up_there(0.0, 300.0)
	g.hands._hop_key(1)
	p.nozzle = 0.918
	p.thrust = 0.8
	run(4.0)
	t.l.y = 1.0
	for i in 6:
		run(0.5)
		print("AB      up held %.1f s: %.1f m/s, want %.2f, thrust %.2f, stands %s" % [(i + 1) * 0.5, p.vel.y, p.want.y, p.thrust, p.hop_in])
	say("left stick up, 3 s: climbs", p.vel.y, "m/s", 6, 12)
	t.l.y = 0.0
	run(5.0)
	say("... let go", absf(p.vel.y), "m/s", 0, 0.6)
	var b := bearing()
	t.l.x = 1.0
	run(1.0)
	t.l.x = 0.0
	say("left stick right, 1 s: turned", wrapf(bearing() - b, -180, 180), "deg", 40, 75)


## Standing: what each stick does.
func _hands() -> void:
	up_there(0.0, 300.0)
	g.hands._hop_key(1)
	p.nozzle = 0.918
	p.thrust = 0.8
	run(4.0)
	say("standing: both sticks are a helicopter's", 1.0 if g.grip() == "hover" else 0.0, "", 1, 1)
	var b := bearing()
	t.r.y = 1.0
	run(9.0)
	say("right stick away, 9 s", rel().y, "km/h", 85, 125, "aside %.0f, turned %.0f, height %+.1f" % [rel().x, wrapf(bearing() - b, -180, 180), p.vel.y])
	t.l.y = 0.6
	run(6.0)
	say("... and the left one up as well, 6 s: climbs", p.vel.y, "m/s", 1.0, 11, "%.0f km/h ahead" % rel().y)
	t.l.y = 0.0
	run(3.0)
	t.r.y = 0.0
	run(8.0)
	say("... let go, 8 s later", p.speed * 3.6, "km/h", 0, 6)
	t.r.x = 1.0
	run(5.0)
	say("right stick right, 5 s", rel().x, "km/h", 35, 55, "ahead %.0f, turned %.0f" % [rel().y, wrapf(bearing() - b, -180, 180)])
	t.r.x = 0.0
	var secs := 0.0
	while p.speed > 1.0 and secs < 20.0:
		tick()
		secs += DT
	say("... let go: stands after", secs, "s", 1, 5)
	b = bearing()
	t.l.x = 1.0
	run(1.0)
	say("left stick right, 1 s: turned", wrapf(bearing() - b, -180, 180), "deg", 40, 75, "%.1f km/h" % (p.speed * 3.6))
	t.l.x = 0.0
	run(1.5)
	var h := p.position.y
	t.l.y = 1.0
	run(3.0)
	say("left stick up, 3 s: climbs", p.vel.y, "m/s", 7, 11)
	t.l.y = 0.0
	var there := p.position.y
	run(2.0)
	say("... let go: 2 s later it is higher by", p.position.y - there, "m", 0, 7)
	there = p.position.y
	run(4.0)
	say("... and then that is its height", p.position.y - there, "m", -0.7, 0.7, "%+.0f m up" % (p.position.y - h))
	t.l.y = -1.0
	run(3.0)
	say("left stick down, 3 s: sinks", -p.vel.y, "m/s", 4, 7)
	t.l.y = 0.0
	run(3.0)
	# still held from flying
	up_there(300.0, 600.0)
	t.r = Vector2(0.0, 1.0)
	g.hands._hop_key(1)
	secs = 0.0
	while not p.hop_in and secs < 30.0:
		tick()
		secs += DT
	run(6.0)
	say("a stick still held from flying counts for nothing", absf(rel().y), "km/h", 0, 25)
	t.r = Vector2.ZERO
	run(0.3)
	t.r = Vector2(0.0, 1.0)
	run(4.0)
	say("... until he has let go of it once", rel().y, "km/h", 25, 120)
	t.r = Vector2.ZERO
