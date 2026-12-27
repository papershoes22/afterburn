extends "res://dev/look_both.gd"
## What the rudder does to a plane, assisted and full real, measured through the real Main like look_both.gd: raw sticks in, the plane out. No picture needed:
## tools/run.sh 200 640 400 --headless res://dev/look_rudder.tscn -- --craft merlin [--modes 1,2] [--speeds 340,600,900]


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
	var modes := (a[a.find("--modes") + 1] if a.has("--modes") else "1,2").split(",")
	var speeds := (a[a.find("--speeds") + 1] if a.has("--speeds") else "340,600,900").split(",")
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
	Snd.opt.rudder = true
	for how in modes:
		Snd.opt.steer = int(how)
		print("AB ==== %s, %s" % [g.plane.name, ["SIMPLE", "ASSISTED", "FULL REAL", "AIM"][int(how)]])
		for v in speeds:
			_foot(float(v))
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
	p.drop_side = 0.0
	p.lopsided = 0.0
	p.stress = 0.0
	p.face(Vector3.FORWARD)
	p.low = 1400.0
	p.rudder = 0.0
	m.foot = 0.0
	g.hands.fresh_in_the_air()
	g.shake = 0.0
	run(0.3)


func bearing() -> float:
	return rad_to_deg(atan2(-p.att.z.x, p.att.z.z))


func tilt() -> float:
	return rad_to_deg(-atan2(p.att.x.y, p.att.y.y))


## Full real leans by itself: the left thumb keeps the wings level, as his would.
func wings() -> void:
	if p.bare:
		t.l.x = clampf(-tilt() * 0.05, -0.4, 0.4)
		t.l.x += signf(t.l.x) * 0.13 if absf(t.l.x) > 0.01 else 0.0


func pedal(x: float) -> void:
	t.r = Vector2(signf(x) * (0.12 + 0.88 * pow(absf(x), 1.0 / 1.3)) if absf(x) > 0.01 else 0.0, 0.0)


func _foot(v: float) -> void:
	up_there(v)
	var b0 := bearing()
	var h := p.position.y
	pedal(1.0)
	var said := ""
	var leans := 0.0
	for i in roundi(4.0 / DT):
		tick()
		leans = maxf(leans, absf(tilt()))
		if (i + 1) % 45 == 0 and i < 270:
			said += " %.1f/%.1f" % [wrapf(bearing() - b0, -180, 180), wrapf(path() - b0, -180, 180)]
	print("AB   %4d km/h  full pedal: nose/path after every half second:%s | leans %.0f deg, height %+.1f m in 4 s" % [int(v), said, leans, p.position.y - h])
	up_there(v)
	b0 = bearing()
	var secs := 0.0
	pedal(1.0)
	while wrapf(bearing() - b0, -180, 180) < 5.0 and secs < 4.0:
		tick()
		secs += DT
	pedal(0.0)
	var at := wrapf(bearing() - b0, -180, 180)
	var top := at
	for i in roundi(2.0 / DT):
		tick()
		top = maxf(top, wrapf(bearing() - b0, -180, 180))
	print("AB              5 deg after %.2f s; let go: at most %.1f, 2 s later %.1f (path %.1f), leans %.0f" % [secs, top, wrapf(bearing() - b0, -180, 180), wrapf(path() - b0, -180, 180), tilt()])
	for d: float in [1.0, 2.0, 4.0]:
		var best := 9.0
		var good := 0
		for gain: float in [0.06, 0.1, 0.15, 0.22, 0.32, 0.5, 0.8]:
			for keeps: float in [0.0, 0.4, 1.0, 2.0]:
				var s := _brings(v, d, gain, keeps)
				best = minf(best, s)
				good += 1 if s < 2.0 else 0
		print("AB              %d deg aside: the nose holds it within 0.3 deg after %s (%d of 28 ways of using the foot do it within 2 s)" % [int(d), "%.2f s" % best if best < 5.9 else "never", good])


## Somebody who sees everything 0.2 s late brings the nose d degrees to the side by foot. Seconds until it stays there.
func _brings(v: float, d: float, gain: float, keeps: float) -> float:
	up_there(v)
	var b0 := bearing()
	var late: Array[float] = []
	var hand := 0.0
	var sum := 0.0
	var t_in := 0.0
	for i in roundi(6.0 / DT):
		var off := d - wrapf(bearing() - b0, -180, 180)
		sum = clampf(sum + off * DT * gain * keeps, -1.0, 1.0)
		late.append(off * gain + sum)
		hand = move_toward(hand, clampf(late[i - 18] if i > 18 else 0.0, -1.0, 1.0), DT / 0.15)
		pedal(hand)
		wings()
		tick()
		if absf(d - wrapf(bearing() - b0, -180, 180)) > 0.3:
			t_in = (i + 1) * DT
	return t_in
