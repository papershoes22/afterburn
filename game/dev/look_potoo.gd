extends "res://dev/look_both.gd"
## POTOO at its guns (kit_potoo.gd): how long does it take to stand where it wants to, how steeply does it look down, and who notices it? Below: a flak gun, a launcher, a gun truck and a tank. Silent for
## half a minute, then half a minute with each gun and with the missiles.
## tools/run.sh 200 640 400 --headless res://dev/look_potoo.tscn -- [--up 450] [--from 1200] [--plane ac130]


func _ready() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(m)
	m.set_process(false)
	Snd.deaf = true
	t.m = m
	m.bot = t
	Main.by_pad = true
	var a := OS.get_cmdline_user_args()
	var up := float(a[a.find("--up") + 1]) if a.has("--up") else 450.0
	var from := float(a[a.find("--from") + 1]) if a.has("--from") else 1200.0
	var craft := a[a.find("--plane") + 1] if a.has("--plane") else "potoo"
	seed(3)
	await get_tree().process_frame
	m.save.plane = craft
	m.game.plane = Planes.find(craft)
	m.fly(-1)
	for i in 200:
		m._process(DT)
	g = m.game
	p = g.player
	t.whole = true
	Snd.opt.steer = 1
	g.skill = 0.5
	g.step_t = -99999.0
	for f in g.foes.duplicate():
		g.drop(f)
	var here := g.field + Vector3(500, 0, 300)
	here.y = World.floor_y(here.x, here.z)
	p.position = here + Vector3(0, up, from)
	p.face(Vector3.FORWARD)
	p.speed = 100.0
	p.vel = Vector3.FORWARD * 100.0
	var bird: Node = g.kit
	var them: Array[Foe] = []
	var put := func() -> void:
		for f in them:
			if is_instance_valid(f) and f in g.foes:
				g.drop(f)
		them.clear()
		for i in 4:
			var f := g.spawn(["flak", "sam", "gun_truck", "panzer"][i], here + Vector3(60.0 * (i % 2) - 30.0, 0, 60.0 * int(i / 2.0) - 30.0), Vector3.FORWARD)
			if f.kind == "site":
				f.settle()
			else:
				f.halt = 9999.0
			them.append(f)
	put.call()
	g.seats.sit("guns")
	var secs := 0.0
	var stood := -1.0
	while secs < 60.0:
		m._process(DT)
		secs += DT
		g.hull = g.plane.hull
		if p.speed < 1.5 and stood < 0.0 and secs > 1.0:
			stood = secs
	var off := Vector2(p.position.x - here.x, p.position.z - here.z).length()
	print("AB  %s, %d m up, from %d m away: stands after %.0f s, %d m beside them, %d m up, looks %d degrees down" % [g.plane.name, int(up), int(from), stood, int(off), int(p.position.y - here.y), int(rad_to_deg(asin(clampf((p.position.y - g.seats.spot.y) / maxf(p.position.distance_to(g.seats.spot), 1.0), 0.0, 1.0))))])
	for what: String in ["silent", "25 MM", "40 MM", "105 MM", "missiles"]:
		put.call()
		for i in 900:                                 # (ten seconds to forget)
			g.pad.fire = false
			m._process(DT)
			for f in them:
				f.knows = 0.0
		g.hull = g.plane.hull
		var seen := 0.0
		var hurt := 0.0
		var shot := 0.0
		var shows := 0.0
		secs = 0.0
		while secs < 30.0:
			var n: int = {"25 MM": 0, "40 MM": 1, "105 MM": 2}.get(what, -1)
			if n >= 0:
				g.seats.gun = n
				g.seats.spot = here + Vector3(200, 0, 0)       # (beside them: they are to live)
				if g.seats.left[n] > 0 and g.seats.gap_t <= 0.0:
					g.seats._shoot(n, g.seats.spot)
					g.seats.gap_t = Seats.GUNS[n].gap
					bird.set("last", n)
					shot += 1.0
			elif what == "missiles" and fmod(secs, 5.0) < DT and g.plane.rack > 0:
				g.rack = 4.0
				g.seats.spot = here + Vector3(200, 0, 0)
				bird.call("_hell")
				shot += 1.0
			var was := g.hull
			g.safe = 0.0
			m._process(DT)
			secs += DT
			g.seats.gap_t -= DT
			hurt += maxf(was - g.hull, 0.0)
			g.hull = g.plane.hull
			g.state = "fly"
			for f in them:
				if is_instance_valid(f):
					f.hp = f.full
			if them.any(func(f: Foe) -> bool: return is_instance_valid(f) and f.knows > 0.0):
				seen += DT
			shows = maxf(shows, g.veil.now)
		print("AB  %-9s %3d shots in 30 s: somebody knows where it is for %4.1f s, it shows %.2f, hull lost %d of %d" % [what, int(shot), seen, shows, int(hurt), int(g.plane.hull)])
	get_tree().quit()
