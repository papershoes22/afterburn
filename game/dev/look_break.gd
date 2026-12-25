extends Node
## How buildings break: res://dev/look_break.tscn -- --out DIR [--kinds c_flats3,c_tower] [--gun 0|1|2|bomb|rocket] [--hits 3] [--day noon] [--size 640]
## [--thermal] [--same]: that many hits on each kind (--same: all in one place), pictures at once, while it falls, and afterwards from near
## and far. --place 1: in another town (Sorties.PLACES), with --kinds d_palace,d_row. --proof: 25 mm shells and every plane's bullets at every kind of building for a long time; prints whether any fell.

var g: Game
var sv: SubViewport
var out := "/tmp"
var a: PackedStringArray


func _arg(k: String, d: String) -> String:
	return a[a.find(k) + 1] if a.has(k) else d


func _ready() -> void:
	a = OS.get_cmdline_user_args()
	out = _arg("--out", "/tmp")
	Snd.deaf = true
	add_child(Snd.new())
	seed(int(_arg("--seed", "3")))
	sv = SubViewport.new()
	var w := int(_arg("--size", "640"))
	sv.size = Vector2i(w, w * 10 / 16)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	g = Game.new()
	g.tall_px = w * 10 / 16
	sv.add_child(g)
	Sorties.place = int(_arg("--place", "0"))
	g.begin(Sorties.LIST.find_custom(func(s: Dictionary) -> bool: return s.id == "free"))
	g.world.set_day(_arg("--day", "afternoon"))
	g.world.raise_clouds(1500.0)
	g._step({"town": "here"})
	g.state = "demo"
	g.player.visible = false
	g.player.position = g.town.centre + Vector3(0, 900, 0)
	for n in 5:
		await get_tree().process_frame
	if a.has("--proof"):
		await _proof()
	elif a.has("--base"):
		await _base(_arg("--base", "command"))
	else:
		for kind: String in _arg("--kinds", "c_flats,c_flats3,c_office,c_tower,c_tower2,c_tower3,c_row,c_store,c_station").split(","):
			await _one(kind)
	get_tree().quit()


func _go(dt: float) -> void:
	g.world.tick(dt)
	g.world.flash = 0.0
	g.fx.now = g.world.clock
	g.strike.tick(dt)
	g.town.tick(dt)
	g.ground.tick(dt)
	g.fx.show_lights(dt, g.cam.position)


func _look(at: Vector3, from: Vector3, fov := 50.0) -> void:
	from.y = maxf(from.y, g.solid(from.x, from.z) + 3.0)
	g.cam.position = from
	g.cam.look_at(at)
	g.cam.fov = fov
	g.world.view(fov, sv.size.y)


func _shot(called: String) -> void:
	RenderingServer.global_shader_parameter_set("thermal", 1.0 if a.has("--thermal") else 0.0)
	for n in 5:
		_go(0.012)
		g.sun_cam.tick()
		await get_tree().process_frame
	sv.get_texture().get_image().save_png("%s/%s.png" % [out, called])


func _one(kind: String) -> void:
	var c := g.town.centre
	var q: Town.Block = null
	var best := INF
	for b in g.town.blocks:                           # one near the middle that has some air around it
		if b.kind == kind and b.hp > 0.0 and b.rooms == null:
			var d := b.at.distance_to(c) + g.town.around(b.at, b.half.length() + 26.0).size() * 60.0
			if d < best:
				best = d
				q = b
	if q == null:
		print("AB no ", kind)
		return
	# the side with the most room in front of it
	var way := Vector3.BACK
	var room := -1.0
	for d: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT]:
		var free := 0.0
		for i in range(1, 12):
			var p := q.at + d * (maxf(q.half.x, q.half.y) + i * 9.0) + Vector3.UP * 25.0
			if g.town.inside(p) != null:
				break
			free += 1.0
		if free > room:
			room = free
			way = d
	var far := maxf(q.half.length() * 1.6, q.tall * 0.75) + 26.0
	var from := q.at + way.rotated(Vector3.UP, 0.55) * far + Vector3.UP * (q.tall * 0.55 + 12.0)
	var mid := q.at + Vector3.UP * q.tall * 0.42
	var out_to := absf(way.x) * q.half.x + absf(way.z) * q.half.y
	var side := way.cross(Vector3.UP)
	var wide := absf(side.x) * q.half.x + absf(side.z) * q.half.y
	var gun := _arg("--gun", "2")
	var hits := int(_arg("--hits", "3"))
	var tons := g.town.tons
	_look(mid, from)
	for i in hits:
		var at := q.at + way * out_to + side * (randf_range(-0.7, 0.7) * wide if not a.has("--same") else -0.2 * wide) + Vector3.UP * q.tall * (randf_range(0.15, 0.85) if not a.has("--same") else 0.42)
		var dir := (-way + Vector3.DOWN * 0.7).normalized()
		var hit := g.town.struck(at - dir * 60.0, at + dir * 30.0)
		var here: Vector3 = hit[1] if not hit.is_empty() else at
		match gun:
			"bomb": g.strike.blast(here, 260.0, 260.0, 66.0)
			"rocket": g.strike.blast(here, 70.0, 20.0, 16.0, false, 0.4)
			_: g.seats._burst(int(gun), here, null, false, hit[0] if not hit.is_empty() else null, dir)
		for n in 6 if gun != "0" else 1:
			_go(0.02)
		if i == hits - 1:
			await _shot(kind + "_0")
	for n in 30:
		_go(0.03)
	await _shot(kind + "_1")
	for n in 400:
		_go(0.03)
		if n % 20 == 0:
			await get_tree().process_frame
	await _shot(kind + "_2")
	_look(mid, q.at + way.rotated(Vector3.UP, -0.7) * far * 0.5 + Vector3.UP * (q.tall * 0.42 + 4.0))
	await _shot(kind + "_3")
	_look(mid, q.at + way.rotated(Vector3.UP, 0.3) * 900.0 + Vector3.UP * 700.0, 14.0)
	await _shot(kind + "_4")
	print("AB %s: %s, hp %d of %d, rooms %s of %s, top %.0f of %.0f, %d tons" % [kind, "stands" if q.hp > 0.0 else "DOWN", int(q.hp), int(q.full), q.rooms.stands if q.rooms else -1, q.plan.total if q.plan else 0, q.top, q.tall, int(g.town.tons - tons)])


## The enemy's own buildings: hit by a 105 mm shell or two and by bombs that don't quite finish them.
func _base(which: String) -> void:
	g._step({"targets": {"command": Bases.COMMAND, "power": Bases.POWER, "works": Bases.WORKS, "airbase": Bases.AIRBASE, "harbor": Bases.HARBOR}[which], "at": which, "yard": {"airbase": "strip"}.get(which, which)})
	g.town.jobs.clear()
	for f in g.foes:
		f.show_body(0.0, g.fx.now)
	var seen := {}
	for f: Foe in g.foes.duplicate():
		if not is_instance_valid(f) or not f.type in Foe.BUILDINGS or seen.has(f.type):
			continue
		seen[f.type] = true
		var size := f.foot.size
		var far := maxf(size.length() * 0.75, 40.0)
		var way := Vector3(0.62, 0, 0.78)
		for i in int(_arg("--hits", "4")):
			var to := f.position + Vector3(randf_range(-0.4, 0.4) * size.x, size.y * randf_range(0.3, 0.9), randf_range(-0.4, 0.4) * size.z)
			var hit: Variant = f.struck(to + way * 200.0 + Vector3.UP * 90.0, to)
			g.strike.blast(hit if hit != null else to, 300.0, 300.0, 50.0)
			f.hp = maxf(f.hp, f.full * 0.95)
		print("AB %s: hp %d of %d, rooms %s of %s, slot %s" % [f.type, int(f.hp), int(f.full), f.rooms.stands if f.rooms else -1, f.rooms.p.total if f.rooms else -1, f.rooms.slot() if f.rooms else -1.0])
		for n in 900:
			_go(0.03)
		_look(f.position + Vector3.UP * size.y * 0.4, f.position + way * far + Vector3.UP * (size.y * 0.5 + 14.0))
		await _shot("%s_%s" % [which, f.type])


## Nothing a bullet does may bring a building down, however long it goes on.
func _proof() -> void:
	var rounds := int(_arg("--rounds", "6000"))
	var bad := 0
	var n := 0
	for kind: String in Town.KINDS:
		var k: Dictionary = Town.KINDS[kind]
		if k.has("thing"):
			continue
		var t := g.town
		var at := Vector3(g.middle.x, World.floor_y(g.middle.x, g.middle.z), g.middle.z) + Vector3(3000 + n * 260.0, 0, 0)
		t.raise([[kind, 0.0, 0.0, 0.0]], at)
		var q: Town.Block = t.blocks.back()
		n += 1
		for i in rounds:
			var dir := (Vector3(randf_range(-1, 1), -randf_range(0.2, 1.0), randf_range(-1, 1))).normalized()
			var to := q.at + Vector3(randf_range(-0.95, 0.95) * q.half.x, randf_range(0.0, 0.98) * q.tall, randf_range(-0.95, 0.95) * q.half.y)
			var hit := t.struck(to - dir * 160.0, to + dir * 5.0)
			if hit.is_empty() or hit[0] != q:
				continue
			if i % 2 == 0:
				g.seats._burst(0, hit[1], null, false, q, dir)
			else:
				t.peck(q, hit[1], 9.0)
			if i % 40 == 0:
				_go(0.05)
		for i in 900:                                 # and whatever burns, burns out
			_go(0.05)
		var gone := (q.plan.total - q.rooms.stands) if q.rooms else 0
		var fell := q.hp <= 0.0 or gone > 0
		bad += int(fell)
		print("AB proof %-10s %s, strength %d of %d, rooms lost %d" % [kind, "FELL" if fell else "stands", int(q.hp), int(q.full), gone])
		await get_tree().process_frame
	for type: String in Foe.BUILDINGS:
		var f := g.spawn(type, Vector3(g.middle.x + 2500.0, 0, g.middle.z + 1500.0), Vector3.BACK)
		f.settle()
		f.show_body(0.0, g.fx.now)
		for i in rounds:
			g.gun_harm(f, 9.0, f.position + Vector3(randf_range(-0.5, 0.5) * f.foot.size.x, randf() * f.foot.size.y, randf_range(-0.5, 0.5) * f.foot.size.z))
		var fell := not f.alive()
		bad += int(fell)
		print("AB proof %-10s %s, strength %d of %d" % [type, "FELL" if fell else "stands", int(f.hp), int(f.full)])
		if not fell:
			g.drop(f)
		_go(0.05)
		await get_tree().process_frame
	# the villages' houses
	var before := g.town.houses_down
	for x in range(-60, 60):
		for z in range(-60, 60):
			var h := World.house(x, z)
			if not h.is_empty():
				for i in 200:
					g.town.hit_house((h[0] as Vector3) + Vector3.UP * 2.0, 9.0, true)
	bad += g.town.houses_down - before
	print("AB proof village houses fallen: %d" % (g.town.houses_down - before))
	print("AB PROOF %s: %d fell" % ["PASSED" if bad == 0 else "FAILED", bad])
