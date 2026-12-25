extends Node
## Watches a landing, or an invasion, from the outside: res://dev/look_landing.tscn -- --out DIR [--isle "airstrip,blind,0.5"] [--at 5,40,80,110,140] [--day noon] [--size 1920]
## Pictures at those seconds: over the ships, from the beach, over the runway. Prints how the ships fare, second by second (every 10).

var g: Game
var sv: SubViewport
var out := "/tmp"
var a: PackedStringArray


func _arg(k: String, d: String) -> String:
	return a[a.find(k) + 1] if a.has(k) else d


func _ready() -> void:
	a = OS.get_cmdline_user_args()
	out = _arg("--out", "/tmp")
	Look.begin(a)
	Snd.deaf = true
	add_child(Snd.new())
	seed(int(_arg("--seed", "3")))
	sv = SubViewport.new()
	var wide := int(_arg("--size", "960"))
	sv.size = Vector2i(wide, wide * 9 / 16)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	g = Game.new()
	g.tall_px = sv.size.y
	sv.add_child(g)
	var q: PackedStringArray = _arg("--isle", "airstrip,blind,0.5").replace("+", " ").split(",")
	var war := Isles.fresh(1, 7)
	war.d.isles[1].merge({"site": q[0], "own": 0 if q[1] in ["sea", "beach"] else 1, "guns": float(q[2]), "strip": 0.0 if q[1] == "cut" else 1.0}, true)
	war.d.force = 4
	Orders.give(war, {"at": 1, "plan": q[1]})
	var steps := []
	for s: Dictionary in Orders.data.steps:           # only what the scene is about
		if s.has("targets") or s.has("landing") or s.has("take") or s.has("ours") or s.has("invasion") or s.has("repelled"):
			steps.append(s)
	Orders.data.steps = steps
	if a.has("--day"):
		Orders.data.day = _arg("--day", "noon")
	g.begin(Sorties.ISLE)
	var times := Array(_arg("--at", "6,45,85,108,125,150").split(",")).map(func(t: String) -> float: return float(t))
	var t := 0.0
	var said := -1
	while not times.is_empty() and t < 400.0:
		for n in 4:
			t += 1.0 / 60.0
			g.safe = 9.0
			g.hull = 100.0
			g.player.position = g.middle + Vector3(0, 9000, 0)      # (out of everybody's way)
			g.tick(1.0 / 60.0)
			if g.state != "fly":
				break
		if int(t / 10.0) != said:
			said = int(t / 10.0)
			print("LANDING %3d s  %s  ships %s  transports %s  enemies %d" % [int(t), g.beach.on, range(g.beach.ships.size()).map(func(i: int) -> String: return g.beach.fate[i] if g.beach.fate[i] != "" else "%d%% %d m" % [int(g.beach.ships[i].hp / g.beach.ships[i].full * 100.0), int(g.beach.ships[i].position.distance_to(g.beach.ships[i].goal))]),
				g.beach.cargo.map(func(f: Foe) -> String: return ("%s %d m up" % [f.mode, int(f.position.y - g.middle.y)]) if is_instance_valid(f) else "gone"), g.hostiles()])
		if g.state != "fly":
			print("LANDING over: %s at %d s" % [g.state, int(t)])
			break
		if t >= float(times[0]):
			await _shots("%03d" % int(times.pop_front()))
		else:
			await get_tree().process_frame
	get_tree().quit()


func _shots(called: String) -> void:
	var b := g.beach
	var to := Vector3(b.way.x, 0, b.way.y)
	var ship: Vector3 = b.off(300.0)
	for i in b.ships.size():
		if b.fate[i] != "lost":
			ship = b.ships[i].position
			break
	var views := {"ships": [ship + to * 210.0 + Vector3(b.way.orthogonal().x, 0, b.way.orthogonal().y) * 190.0 + Vector3.UP * 95.0, ship + Vector3.UP * 5.0], "shore": [b.off(-170.0, 260.0) + Vector3.UP * 60.0, ship],
		"strip": [g.middle + Vector3(-330, 150, 520), g.middle + Vector3(-20, 0, 60)], "flag": [g.beach.pole.position + Vector3(-70, 34, 90), g.beach.pole.position + Vector3.UP * 10.0]}
	for f in b.cargo:
		if is_instance_valid(f) and f.mode == "cargo":
			views["cargo"] = [f.position + f.ahead() * 90.0 + Vector3(60, 26, 0), f.position]
	for v: String in views:
		var from: Vector3 = views[v][0]
		from.y = maxf(from.y, g.solid(from.x, from.z) + 12.0)
		for n in 3:
			g.cam.position = from
			g.cam.look_at(views[v][1])
			g.cam.fov = 55.0
			g.world.view(55.0, sv.size.y)
			g.sun_cam.tick()
			await get_tree().process_frame
		sv.get_texture().get_image().save_png("%s/%s_%s.png" % [out, called, v])
