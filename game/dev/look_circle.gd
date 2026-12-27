extends "res://dev/look_both.gd"
## AIM, measured through the real Main like look_both.gd: how long the nose needs to the circle, whether it gets there at all, and what the left stick does to
## that: tools/run.sh 200 640 400 --headless res://dev/look_circle.tscn -- --craft merlin [--speeds 350,650,1050]


func _ready() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(m)
	m.set_process(false)
	Snd.deaf = true
	t.m = m
	m.bot = t
	Main.by_pad = true
	var a := OS.get_cmdline_user_args()
	var craft := a[a.find("--craft") + 1] if a.has("--craft") else "merlin"
	var speeds := (a[a.find("--speeds") + 1] if a.has("--speeds") else "350,650,1050").split(",")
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
	Snd.opt.steer = 3
	print("AB ==== %s, AIM" % g.plane.name)
	for s in speeds:
		_at(float(s))
		await get_tree().process_frame
	get_tree().quit()


func up_there(v: float) -> void:
	t.l = Vector2.ZERO
	t.r = Vector2.ZERO
	g.state = "fly"
	g.hull = g.plane.hull
	p.wheels = false
	p.gear_out = false
	p.gear = 0.0
	p.position = g.field + Vector3(700, 1500, 0)
	p.speed = v / 3.6
	p.rates = Vector3.ZERO
	p.face(Vector3.FORWARD)
	p.low = 1400.0
	p.rudder = 0.0
	p.pedal = 0.0
	m.foot = 0.0
	g.hands.fresh_in_the_air()
	g.shake = 0.0
	run(0.5)


func off() -> float:
	return rad_to_deg((-p.att.z).angle_to(g.aim.dir()))


## The circle goes there at once (a mouse), and stays. Seconds until the nose is within so many degrees and stays there.
func _onto(v: float, x: float, y: float, near: float, secs := 12.0) -> String:
	up_there(v)
	g.aim.yaw -= deg_to_rad(x)
	g.aim.pitch += deg_to_rad(y)
	var t_in := 0.0
	var h := p.position.y
	for i in roundi(secs / DT):
		tick()
		if off() > near:
			t_in = (i + 1) * DT
	return "%s (at the end %.2f deg off, %+.0f m)" % ["%.2f s" % t_in if t_in < secs - 0.2 else "never", off(), p.position.y - h]


func _at(v: float) -> void:
	print("AB  %4d km/h  5 deg up, within 1: %s" % [int(v), _onto(v, 0, 5, 1.0)])
	print("AB             3 deg down, within 0.5: %s" % _onto(v, 0, -3, 0.5))
	print("AB             10 deg aside, within 0.5: %s" % _onto(v, 10, 0, 0.5))
	print("AB             90 deg aside, within 1: %s" % _onto(v, 90, 0, 1.0))
	print("AB             on the horizon, hands off for 10 s: %s" % _onto(v, 0, 0, 1.0, 10.0))
	up_there(v)
	t.l = Vector2(1.0, 0.0)
	var most := 0.0
	for i in roundi(2.0 / DT):
		tick()
		most = maxf(most, off())
	print("AB             rolling by hand for 2 s: the nose leaves the circle by %.1f deg" % most)
	for slant: float in [0.0, 10.0, 30.0, 60.0]:
		up_there(v)
		g.aim.yaw -= deg_to_rad(90.0)
		t.l = Vector2(sin(deg_to_rad(slant)), cos(deg_to_rad(slant)))
		var secs := 0.0
		while off() > 5.0 and secs < 12.0:
			tick()
			secs += DT
		print("AB             90 deg aside, and the left thumb pushes for power %2d deg slanted: there after %s, lever %.2f" % [int(slant), "%.1f s" % secs if secs < 11.9 else "never", p.lever])
	Main.by_pad = false                               # keys: D and the arrow for pulling together
	Press.pad_t = 99.0
	up_there(v)
	for i in roundi(1.5 / DT):
		p.stick = Vector2.ZERO
		_keys_held(true)
		tick()
		most = p.gee if i == 0 else maxf(most, p.gee)
	_keys_held(false)
	print("AB             by keys, rolling and pulling together: %.1f G" % most)
	Main.by_pad = true


func _keys_held(on: bool) -> void:
	for a: String in ["fly_right", "fly_up"]:
		if on:
			Input.action_press(a)
		else:
			Input.action_release(a)
