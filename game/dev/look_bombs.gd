extends Node
## Test pictures of each kind of bomb going off: res://dev/look_bombs.tscn -- --out DIR [--day noon] [--only iron,fire]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	var day: String = a[a.find("--day") + 1] if a.has("--day") else "noon"
	var only: PackedStringArray = a[a.find("--only") + 1].split(",") if a.has("--only") else PackedStringArray(["iron", "cluster", "fire", "deep", "smart", "giant"])
	Snd.deaf = true
	add_child(Snd.new())
	var row := 0
	var which := 0                                    # over the airstrip
	while Sorties.LIST[which].id != "runway":
		which += 1
	for kind: String in only:
		seed(5)
		var sv := SubViewport.new()
		sv.size = Vector2i(640, 400)
		sv.own_world_3d = true
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(sv)
		var g := Game.new()
		g.tall_px = 400
		sv.add_child(g)
		g.begin(which)
		g.world.set_day(day)
		var at: Dictionary = {}
		for q: Dictionary in Sorties.LIST[which].steps:
			if q.has("targets"):
				at = q
		g._step(at)
		g.state = "demo"
		g.player.visible = false
		g.player.position.y = 4000.0
		var c := g.place_of(at.at) + (Vector3(-98, 0, 60) if kind in ["deep", "smart"] else (Vector3(104, 0, 80) if kind in ["cluster", "fire"] else Vector3(60, 0, 40)))
		var b := Bomb.new()
		b.kind = kind
		b.blast = 380.0
		b.vel = Vector3(0, -40, -130)
		b.set_meta("tally", {"hit": false})
		g.strike.add_child(b)
		b.position = c + Vector3(0, 560, 0)
		for i in 30:                                  # so that it falls on the spot
			b.position += c - (Bomb.aim(b.position, b.vel)[0] as Vector3)
			b.position.y = c.y + 560.0
		b.basis = Basis.looking_at(b.vel)
		g.strike.drops.append(b)
		var far := 2.6 if kind == "giant" else 1.0
		g.cam.position = c + Vector3(150, 70, 170) * far
		g.cam.look_at(c + Vector3.UP * (18.0 if kind != "giant" else 120.0))
		g.cam.fov = 58.0
		g.world.view(58.0, 400)
		var t := 0.0
		var shots := [0.05, 0.35, 0.9, 2.0, 4.5, 8.0]
		var n := 0
		var first := -1.0
		while n < shots.size() and t < 40.0:
			t += 1.0 / 60.0
			g.fx.now = g.world.clock
			g.world.tick(1.0 / 60.0)
			g._foes(1.0 / 60.0)
			g.strike.tick(1.0 / 60.0)
			if first < 0.0 and g.strike.hit_age < 0.1:
				first = t
			await get_tree().process_frame
			if first >= 0.0 and t - first >= float(shots[n]):
				sv.get_texture().get_image().save_png("%s/%d_%s_%d.png" % [out, row, kind, n])
				n += 1
		row += 1
		sv.queue_free()
		await get_tree().process_frame
	get_tree().quit()
