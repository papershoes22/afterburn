extends "res://dev/look_petrel.gd"
## STORK without a picture: how short it starts and stops beside PELICAN and MERLIN, how slowly it flies, who gets down from which height and how far from the ring, what flak does
## to them, and how long they need for what they storm. tools/run.sh 300 640 400 --headless res://dev/look_stork.tscn


func _ready() -> void:
	a = OS.get_cmdline_user_args()
	m = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(m)
	m.set_process(false)
	Snd.deaf = true
	await get_tree().process_frame
	for id: String in ["stork", "pelican", "merlin"]:
		_strips(id)
	m.save.plane = "stork"
	m.game.plane = Planes.find("stork")
	m.fly(-1)
	for i in 120:
		m._process(DT)
	g = m.game
	p = g.player
	k = g.kit
	g.skill = 0.0
	Snd.opt.steer = 1
	_slow()
	_why()
	for high: float in [120.0, 200.0, 400.0, 1700.0]:
		_stick(high, false)
	_stick(200.0, true)
	_boxes()
	for q: Array in [[1, 130.0], [1, 400.0], [3, 130.0], [3, 400.0], [5, 130.0], [3, 1600.0]]:
		_under_fire(q[0], q[1])
	for q: Array in [["flak", 10], ["flak", 4], ["sam", 10], ["mast", 10], ["hq", 20], ["works", 10], ["radome", 10], ["parked", 10]]:
		_storms(q[0], q[1])
		await get_tree().process_frame
	print("AB ==== %d not as they should be" % bad)
	get_tree().quit()


# ---------------------------------------------------------------- runways

func _strips(id: String) -> void:
	var it := Planes.find(id)
	var c := Craft.new()
	add_child(c)
	c.set_wings(it)
	c.auto = false
	c.by_lever = true
	c.leg = 4.0
	c.wheels = true
	c.gear_out = true
	c.gear = 1.0
	c.notch = 2
	c.flap = Craft.NOTCH[2]
	c.face(Vector3.FORWARD)
	c.speed = 0.0
	c.vel = Vector3.ZERO
	c.lever = 1.1 if c.burner else 1.0
	var t := 0.0
	while c.wheels and t < 60.0:
		c.stick = Vector2(0, 1.0 if c.speed > c.off_at + 2.0 else 0.0)
		c.fly(DT)
		t += DT
	var off := Vector2(c.position.x, c.position.z).length()
	var at_v := c.speed
	c.notch = 3
	c.flap = 1.0
	var stall := c.stall_speed()
	c.wheels = true                                   # down again, a tenth faster than it has to be, brakes on
	c.speed = stall * 1.1
	c.face(Vector3.FORWARD)
	c.lever = 0.0
	c.brake = true
	var from := c.position
	var s := 0.0
	while c.speed > 0.5 and s < 60.0:
		c.stick = Vector2.ZERO
		c.fly(DT)
		s += DT
	print("AB    %-8s off the ground after %.0f m and %.1f s at %.0f km/h; stops %.0f m after touching down at %.0f km/h (%.1f s)" % [it.name, off, t, at_v * 3.6, from.distance_to(c.position), stall * 1.1 * 3.6, s])
	if id == "stork":
		_is("STORK starts in less than 200 m and stops in less than 100", off < 200.0 and from.distance_to(c.position) < 100.0)
	c.queue_free()


## Level over open sea at so many km/h.
func _up(v: float, high: float) -> void:
	for f in g.foes.duplicate():
		g.drop(f)
	g.state = "fly"
	g.safe = 9999.0
	g.hull = g.plane.hull
	g.load_now = (g.plane.load as Dictionary).duplicate()
	k.fresh()
	g.kind = "men"
	k.ones.clear()
	k.landed_box = 0
	k.lost = 0
	k.strikes = {}
	k.ramp = 0.0
	k.told = {}
	p.wheels = false
	p.position = sea + Vector3.UP * high
	p.speed = v
	p.face(Vector3.FORWARD)
	p.air_t = 99.0
	p.notch = 0
	p.flap = 0.0
	p.lever = p.lever_for(v)
	p.rpm = p.lever
	p.att = p.att * Basis(Vector3.RIGHT, Craft.G / (0.6125 * v * v * p.grip) * Craft.STALL)      # (the angle that carries it at this speed)
	p.aoa = 0.2
	g.set_view("chase")
	for w: String in g.pad:
		match typeof(g.pad[w]):
			TYPE_BOOL: g.pad[w] = false
			TYPE_INT: g.pad[w] = 0
			TYPE_FLOAT: g.pad[w] = 0.0
			TYPE_VECTOR2: g.pad[w] = Vector2.ZERO


func _slow() -> void:
	sea = _open_sea()
	print("AB ==== SLOW")
	for how in 4:
		Snd.opt.steer = how
		for v: float in [150.0, 200.0, 280.0]:
			_up(v / 3.6, 200.0)
			if how != 0 and v < 180.0:
				p.notch = 3
				p.flap = 1.0
				p.lever = p.lever_for(v / 3.6)
				p.rpm = p.lever
				p.face(Vector3.FORWARD)
				p.att = p.att * Basis(Vector3.RIGHT, Craft.G / (0.6125 * pow(v / 3.6, 2.0) * p.grip * p.more_lift()) * Craft.STALL)
			var low := 999.0
			var least := 999.0
			var most := 0.0
			for i in 60 * 15:
				g.foes.clear()
				g.step_t = 0.0
				if how == 0:                              # simple steering: the brake is as slow as it goes in the air
					g.pad.brake = true
				else:
					p.lever = clampf(p.lever_for(v / 3.6) + (v / 3.6 - p.speed) * 0.03, 0.0, 1.0)
				g.tick(DT)
				low = minf(low, p.position.y)
				if i > 300:
					least = minf(least, p.speed)
					most = maxf(most, p.speed)
			_is("%s, %d km/h hands off for 15 s: %.0f to %.0f km/h, sank to %.0f m from 200%s" % [WAYS[how], int(v), least * 3.6, most * 3.6, low, ", stalled" if p.stalled else ""], not p.stalled and low > 150.0 and most * 3.6 < 330.0)
	Snd.opt.steer = 1


func _why() -> void:
	for q: Array in [[260.0, 80.0, "TOO LOW"], [420.0, 200.0, "TOO FAST"], [260.0, 200.0, ""]]:
		_up(q[0] / 3.6, q[1])
		g.pad.rocket = true
		g.tick(DT)
		g.pad.rocket = false
		for i in 60 * 7:
			g.foes.clear()
			g.tick(DT)
		_is("%d km/h at %d m: %s (%d jumped)" % [int(q[0]), int(q[1]), k.why_not_now() if q[2] != "" else "they jump", 100 - int(g.load_now.men)], int(g.load_now.men) == (100 if q[2] != "" else 80))


# ---------------------------------------------------------------- jumping

## Level ground that is big enough: beside our runway.
func _ground() -> Vector3:
	return g.field + Vector3(0, 0, 0)


func _over(at: Vector3, high: float, v: float, back: float) -> void:
	_up(v, 0.0)
	p.position = at + Vector3(0, high, back)
	p.vel = Vector3(0, 0, -v)


func _stick(high: float, gusts: bool) -> void:
	if gusts:
		g.data["gusts"] = 1.0
	_over(_ground(), high, 75.0, 700.0)
	for i in 30:
		g.foes.clear()
		g.tick(DT)
	k._where()
	var ring: Vector3 = k.spot[0]
	var secs: float = k.spot[1]
	g.pad.rocket = true
	g.tick(DT)
	g.pad.rocket = false
	var t := 0.0
	while (k.hang > 0 or t < 6.0) and t < 150.0:
		g.foes.clear()
		p.lever = 0.5
		g.tick(DT)
		t += DT
	var mid := Vector3.ZERO
	var n := 0
	for o: RefCounted in k.ones:
		if o.down:
			mid += o.at
			n += 1
	mid /= maxi(n, 1)
	var far := 0.0
	for o: RefCounted in k.ones:
		far = maxf(far, Vector2(o.at.x - mid.x, o.at.z - mid.z).length())
	_is("%d m%s: %d of 20 stand there after %.0f s (the ring said %.0f), the middle %.0f m beside the ring, the outermost %.0f m from it" % [int(high), " in a storm" if gusts else "", n, t, secs, Vector2(mid.x - ring.x, mid.z - ring.z).length(), far], n >= 18 and Vector2(mid.x - ring.x, mid.z - ring.z).length() < 40.0)
	g.data.erase("gusts")


func _boxes() -> void:
	_over(_ground(), 160.0, 75.0, 500.0)
	g.kind = "crate"
	g.middle = g.field
	for i in 4:
		g.pad.rocket = true
		g.tick(DT)
		g.pad.rocket = false
		for n in 50:
			g.foes.clear()
			g.tick(DT)
	for i in 60 * 40:
		g.foes.clear()
		g.tick(DT)
	_is("four crates: %d down near the runway, %d left aboard" % [k.landed_box, int(g.load_now.crate)], k.landed_box == 4 and int(g.load_now.crate) == 4)


## Sticks from so high over so many guns that shoot.
func _under_fire(guns: int, high: float) -> void:
	var down := 0
	for n in 6:
		_over(_ground(), high, 75.0, 700.0)
		var all: Array[Foe] = []
		for i in guns:
			var f := g.spawn("flak", _ground() + Vector3(-150 + 90 * i, 0, 420), Vector3.FORWARD)
			f.settle()
			all.append(f)
		g.pad.rocket = true
		g.tick(DT)
		g.pad.rocket = false
		var t := 0.0
		while (k.hang > 0 or t < 6.0) and t < 120.0:
			for f in all:
				f.hp = f.full
			g.hull = g.plane.hull
			g.tick(DT)
			t += DT
		down += 20 - k.lost
	print("AB    %d gun%s, from %d m: %d of 120 get down" % [guns, "" if guns == 1 else "s", int(high), down])


## A stick that has come down beside one of these.
func _storms(type: String, men: int) -> void:
	_over(_ground() + Vector3(0, 0, -3000), 900.0, 75.0, 0.0)
	var f := g.spawn(type, _ground() + Vector3(0, 0, 300), Vector3.FORWARD)
	f.settle()
	for i in men:
		var o: RefCounted = k.One.new()
		o.at = _ground() + Vector3(-90 + (i % 10) * 18, 40, 420 + (i / 10) * 15)
		o.vel = Vector3.DOWN * 6.0
		o.age = 2.0
		o.open = 1.0
		k.ones.append(o)
	var t := 0.0
	while f.hp > 0.0 and t < 240.0:
		p.position = _ground() + Vector3(0, 900, -3000)
		g.hull = g.plane.hull
		g.tick(DT)
		t += DT
	_is("%d men and a %s: %s after %.0f s, %d of them lost" % [men, f.t.title if is_instance_valid(f) else type, "gone" if not is_instance_valid(f) or f.hp <= 0.0 else "%d left" % int(f.hp), t, k.lost], t < 240.0 and (men < 10 or k.lost < men * 0.7))      # (fewer than a stick: that may go either way)
