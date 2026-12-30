extends "res://dev/look_both.gd"
## How often do enemy fighters fly into somebody who stands in the air, or flies slowly, or fast? Three of them hunt him; he does nothing. Whoever comes nearer than 8.5 m has hit him (Game._touch).
## tools/run.sh 200 640 400 --headless res://dev/look_ram.tscn -- [--craft cobra] [--secs 600]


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
	var secs := float(a[a.find("--secs") + 1]) if a.has("--secs") else 600.0
	await get_tree().process_frame
	m.save.plane = craft
	m.game.plane = Planes.find(craft)
	m.fly(-1)
	for i in 200:
		m._process(DT)
	g = m.game
	p = g.player
	t.whole = true                                    # (the whole game goes on, not only his plane)
	Snd.opt.steer = 1
	for skill: float in [0.0, 0.5, 1.0]:
		for v: float in [0.0, 40.0, 150.0]:
			_wait_for_them(v, skill, secs)
			await get_tree().process_frame
	print("AB ==== done")
	get_tree().quit()


func _wait_for_them(v: float, skill: float, secs: float) -> void:
	g.skill = skill
	g.state = "fly"
	g.step_t = -99999.0
	for f in g.foes.duplicate():
		g.drop(f)
	var at := g.field + Vector3(3000, 500, 3000)
	at.y = maxf(World.floor_y(at.x, at.z), 0.0) + 500.0
	var way := Vector3.FORWARD
	var them: Array[Foe] = []
	for i in 3:
		them.append(g.spawn(["viper", "viper", "hornet"][i], at + Vector3(900.0 * (i - 1), 60.0, 1800.0), Vector3.FORWARD))
	var near := {}                                    # how near each one came on the pass it is flying
	var passes := []
	var rams := 0
	var tm := 0.0
	var seen := {}                                    # their rounds, counted once each
	while tm < secs:
		tm += DT
		if v > 0.0:                                   # a wide circle
			way = way.rotated(Vector3.UP, DT * v / 1200.0)
			at += way * v * DT
			at.y = maxf(at.y, World.solid_y(at.x, at.z) + 160.0)
		p.position = at
		p.vel = way * v
		p.speed = v
		p.wheels = false
		p.face(way)
		g.hull = g.plane.hull
		g.safe = 99.0
		var jets := g.jets
		m._process(DT)
		for s: Shot in g.shots:
			if not s.mine:
				seen[s.get_instance_id()] = true
		if g.state != "fly":
			rams += 1
			g.state = "fly"
			g.jets = maxi(jets, 3)
			p.visible = true
			for f in g.foes.duplicate():
				g.drop(f)
			near.clear()
		for n in them.size():
			if not is_instance_valid(them[n]) or not them[n].alive() or not them[n] in g.foes:
				near.clear()
				them[n] = g.spawn(["viper", "hornet"].pick_random(), at + Vector3(randf_range(-900, 900), 60.0, 1800.0), Vector3.FORWARD)
				continue
			var f := them[n]
			f.hunt = true
			f.hp = f.full
			var d := f.position.distance_to(at)
			var k := f.get_instance_id()
			if d < 300.0:
				near[k] = minf(float(near.get(k, 999.0)), d)
			elif near.has(k):
				passes.append(near[k])
				near.erase(k)
	if passes.is_empty():
		print("AB nobody came: page %s, paused %s, %s" % [m.screens.page, m.paused, str(them.map(func(q: Foe) -> String: return "%s %d m, %s, %s" % [q.type, int(q.position.distance_to(at)), q.mode, "sees him" if g.veil.sees(q) else "blind"]))])
	passes.sort()
	print("AB skill %.1f, he flies %3.0f km/h: %d passes in %d s, %d rammed him; the nearest %s, under 15 m %d, under 30 m %d, %d rounds fired at him" % [skill, v * 3.6, passes.size() + rams, int(secs), rams,
			str(passes.slice(0, 4).map(func(q: float) -> int: return int(q))), passes.filter(func(q: float) -> bool: return q < 15.0).size(), passes.filter(func(q: float) -> bool: return q < 30.0).size(), seen.size()])
