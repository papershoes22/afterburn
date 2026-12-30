extends "res://dev/look_both.gd"
## Pictures in a row, through the real Main, of what KITE and SWALLOW can do: res://dev/look_tricks.tscn -- --out DIR --do flip|dive|gunner|hangar|ground|side [--view cockpit]
## [--way 0 to 3: how he steers] [--from turn|climb] [--every 6: a picture every so many ninetieths of a second] [--n 40: so many] [--alone] [--look 2]

var out := "/tmp"
var n := 0
var every := 6
var many := 40


func _arg(k: String, d: String) -> String:
	var a := OS.get_cmdline_user_args()
	return a[a.find(k) + 1] if a.has(k) else d


func _ready() -> void:
	out = _arg("--out", "/tmp")
	every = int(_arg("--every", "6"))
	many = int(_arg("--n", "40"))
	var what := _arg("--do", "flip")
	m = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(m)
	m.set_process(false)
	Snd.deaf = true
	t.m = m
	m.bot = t
	Main.by_pad = true
	Snd.opt.steer = int(_arg("--way", "3"))
	await get_tree().process_frame
	seed(3)
	var id := "swallow" if what == "flip" else "kite"
	id = _arg("--plane", id)
	m.save.plane = id
	m.game.plane = Planes.find(id)
	if what == "hangar":
		m.screens.show_hangar(-1)
		m.screens.sel = m.screens.fleet.find(Planes.find(id))
		m.game.show_plane(id)
		await _film(3, 60)
		get_tree().quit()
		return
	m.fly(-1)
	for i in 200:
		m._process(DT)
	g = m.game
	p = g.player
	g.safe = 99999.0
	g.skill = 0.3
	g.steps = []
	g.wave = 1
	for f in g.foes.duplicate():
		g.drop(f)
	if _arg("--view", "chase") != "chase":
		g.set_view(_arg("--view", "chase"))
	await call("_" + what)
	get_tree().quit()


## KITE from the side and from below, brakes shut and out: do its wheels, brakes and siren look right?
func _side() -> void:
	_up(900.0, 110.0, Vector3(0, -0.98, -0.2))
	for i in 4:
		for k in 40:
			_press("brake", i % 2 == 1)
			_press("left_bumper", i % 2 == 1)
			m._process(DT)
		var from := p.att * ((Vector3(-1.0, -0.35, -0.55) if i < 2 else Vector3(0.45, -1.0, -0.8)).normalized() * 30.0)
		g.cam.transform = Transform3D(Basis.looking_at(-from, p.att.y), p.position + from)
		g.cam.fov = 45.0
		g.world.view(g.cam.fov, g.tall_px, g.cam.position)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/s%03d.png" % [out, n])
		n += 1
	_press("brake", false)
	_press("left_bumper", false)


## So many pictures, one every `gap` ninetieths of a second.
func _film(pictures: int, gap: int, each := Callable()) -> void:
	for i in pictures * gap:
		if each.is_valid():
			each.call(i)
		m._process(DT)
		if i % gap == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/s%03d.png" % [out, n])
			n += 1
	print("AB %d pictures" % n)


func _press(what: String, on: bool) -> void:
	for a: String in [what, "pad " + what]:
		if on:
			Input.action_press(a)
		else:
			Input.action_release(a)


func _up(high: float, v: float, dir: Vector3) -> void:
	p.wheels = false
	p.position = Vector3(5920, World.floor_y(5920, 6700) + high, 7600)
	p.speed = v
	p.att = Basis(Vector3.UP, atan2(-dir.x, -dir.z)) * Basis(Vector3.RIGHT, asin(clampf(dir.normalized().y, -1.0, 1.0)))
	p.frame = p.att
	p.vel = -p.att.z * v
	p.rates = Vector3.ZERO
	g.hands.fresh_in_the_air()
	g._like_new()


func _flip() -> void:
	_up(700.0, 200.0, Vector3(0, 0.5 if _arg("--from", "") == "climb" else 0.0, -1.0))
	for i in 100:
		if _arg("--from", "") == "turn":
			if Snd.aims():
				g.aim.yaw -= 0.012
			else:
				t.l = Vector2(1.0 if i < 22 else 0.0, -0.6)
		m._process(DT)
	t.l = Vector2.ZERO
	if not OS.get_cmdline_user_args().has("--alone"):
		var f := g.spawn("viper", p.position - p.ahead() * 420.0 + p.att.x * 50.0 + Vector3.UP * 14.0, p.ahead())
		f.speed = p.speed
		f.vel = p.vel
		f.hunt = true
	var held := int(_arg("--held", "150"))
	await _film(many, every, func(i: int) -> void:
		_press("seat", i > 8 and i < 8 + held)
		_press("fire", i > 55 and i < 180))


func _dive() -> void:
	var at := Vector3(5920, 0, 7450)
	for q: Vector2 in [Vector2(0, 0), Vector2(120, -70), Vector2(-150, 40)]:
		var f := g.spawn("flak", at + Vector3(q.x, 0, q.y), Vector3.FORWARD)
		f.settle()
	_up(1450.0, 110.0, Vector3(0, -0.985, -0.17))
	p.position.z = 7450.0 + 1450.0 * 0.17
	g.aim.look_at_dir(-p.att.z)
	g.aim.eye = p.att
	await _film(many, every, func(i: int) -> void:
		_press("brake", true)
		_press("left_bumper", true)
		_press("rocket", i > 520 and i < 526))


func _gunner() -> void:
	_up(700.0, 100.0, Vector3(0, 0, -1))
	var f := g.spawn("viper", p.position - p.ahead() * 300.0 + Vector3.UP * 60.0, p.ahead())
	f.hunt = true
	f.speed = 110.0
	await _film(many, every, func(i: int) -> void:
		_press("seat", i > 5 and i < 10)
		if i == 120:
			g.seats.pitch = 0.5
		if i == 200:
			g.seats.yaw += 0.9
			g.seats.pitch = 0.0
		if i == 280:
			g.seats.yaw -= 1.8
			g.seats.pitch = -0.1)


func _ground() -> void:
	p.position = g.field + Vector3(0, 0.8 + p.leg, 380)
	p.face(Vector3.FORWARD)
	p.speed = 0.0
	p.vel = Vector3.ZERO
	p.wheels = true
	p.ground = g.field.y + 0.8
	g.hands.fresh_on_the_ground()
	await _film(many, every, func(i: int) -> void:
		t.l = Vector2(0, 1.0)
		if i > 60 and Snd.aims():
			g.aim.pitch = 0.12 if p.speed > 36.0 else 0.0)
