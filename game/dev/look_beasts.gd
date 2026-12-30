extends Node
## What lives in the sea, one after another: each once in an even light (its model), once in the dark with a lamp on it. And EMPEROR, folded and spread.
## tools/run.sh 90 1280 800 res://dev/look_beasts.tscn -- --out DIR [--only shark] [--look 1]

const ALL: Array = [["whale", 31.0, 1.0], ["manta", 9.0, 1.0], ["shark", 26.0, 1.35], ["angler", 24.0, 1.35], ["kraken", 32.7, 1.15], ["serpent", 260.0, 1.0], ["string", 130.0, 1.0], ["jelly", 16.0, 1.0], ["isopod", 10.0, 1.0], ["bones", 28.0, 1.0], ["vent", 10.0, 1.0], ["worms", 5.0, 1.0],
	["limpet", 6.0, 1.0], ["eye", 60.0, 1.0], ["fish", 1.0, 1.0], ["kelp", 14.0, 1.0], ["buoy", 6.0, 1.0]]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	Look.set_level(int(a[a.find("--look") + 1]) if a.has("--look") else 0)
	var only: String = a[a.find("--only") + 1] if a.has("--only") else ""
	var main: Main = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(3.0).timeout
	main.screens.off()
	main.game.plane = Planes.find("emperor")
	main.fly(1)
	await get_tree().create_timer(1.0).timeout
	var g: Game = main.game
	g.set_process(false)
	g.steps = [{"wait": 1e9}]
	g.step_i = 0
	for f in g.foes.duplicate():
		g.drop(f)
	main.set_process(false)
	main.screens.visible = false
	main.hud.visible = false
	var w := g.world
	var me := Vector3(Trench.AT.x, 0, Trench.AT.y)
	w.ready_to_dive()
	await get_tree().create_timer(0.6).timeout
	var c := g.cam
	# ---- EMPEROR
	if only == "" or only == "emperor":
		for k in 6:
			var at := Vector3(me.x + 3000.0, 700.0, me.z)
			var p := g.player
			p.position = at
			p.face(Vector3.FORWARD)
			p.spread = 1.0 if k in [1, 3, 5] else 0.0
			p.swing = p.spread
			p.show_body(0.1, 1.0)
			for f in p.flames:
				f.visible = false
			var from: Vector3 = [Vector3(-22, 7, -26), Vector3(-22, 7, -26), Vector3(20, 6, 30), Vector3(20, 6, 30), Vector3(0, 30, 6), Vector3(6, -14, -30)][k]
			c.fov = 50.0
			c.transform = Transform3D(Basis.looking_at(-from, Vector3.UP), at + from)
			w.set_day("noon")
			w.view(50, g.tall_px, c.position)
			w.under(c.position)
			await _snap(main, "%s/emperor_%d.png" % [out, k])
	g.player.visible = false
	for q: Array in ALL:
		if only != "" and only != q[0]:
			continue
		var long: float = float(q[1]) * float(q[2])
		for mode in 2:
			var at := Vector3(me.x + 3000.0, 900.0, me.z) if mode == 0 else me + Vector3(Trench.mid(0.0, 3300.0), -3300.0, 0.0)
			var n: Node3D
			var b: Beast
			if Beast.KINDS.has(q[0]):
				b = Beast.new()
				g.add_child(b)
				b.hatch(g, q[0], at, Vector3(-1, 0, 0.25).normalized())
				for i in Beast.JOINTS:                # not a straight line
					var k := i / 23.0
					b.line[i] = at + Vector3(1, 0, -0.25).normalized() * long * k + Vector3(0, sin(k * 5.0) * long * 0.05, sin(k * 4.0) * long * 0.08)
				b.gape = 0.8
				b.position = at
				c.position = at
				if q[0] == "kraken":
					for i in 60:
						b.wave_arms(0.1)
						b.phase += 0.05
				b.show_foe(0.05, 1.0)
				for i in 30:
					if q[0] == "angler":
						b._dangle(0.1)
				b.show_foe(0.05, 1.0)
				n = b
				for m in b.skins:
					m.set_shader_parameter("plain", 1.0 - mode)
				for r in b.arms:
					for m: ShaderMaterial in r.mats:
						m.set_shader_parameter("plain", 1.0 - mode)
				for m: ShaderMaterial in b.rod.get("mats", []):
					m.set_shader_parameter("plain", 1.0 - mode)
			else:
				n = Node3D.new()
				g.add_child(n)
				n.position = at
				var list: Array[ShaderMaterial] = []
				for part: String in ([q[0]] if q[0] != "eye" else ["eye_ball", "eye_folds", "eye_lid"]):
					var mi := Beast.bent(part, float(q[1]), 1.0, list, false)
					n.add_child(mi)
					if part == "eye_lid":
						mi.transform = Transform3D(Basis(Vector3.RIGHT, -0.7), Vector3(0, -10.35, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, 10.35, 0))
				for m in list:
					m.set_shader_parameter("plain", 1.0 - mode)
					m.set_shader_parameter("flap_from", 1000.0)
				if q[0] == "kelp" or q[0] == "jelly":
					n.basis = Basis(Vector3.RIGHT, PI * 0.5)
			var far := clampf(long * 0.95, 3.5, 150.0) if q[0] != "serpent" else 62.0
			var mid := at + (Vector3(1, 0, -0.25).normalized() * minf(long * 0.45, 24.0) if b else Vector3.ZERO)
			if q[0] in ["isopod", "bones"]:
				mid += Vector3(0, 0, long * 0.4)
			if q[0] == "vent":
				far = 38.0
				mid += Vector3(0, 9, 0)
			var from := Vector3(-0.55, 0.30, -0.80).normalized() * far if not q[0] in ["eye"] else Vector3(0.5, 0.75, 0.6) * 90.0
			c.fov = 50.0
			c.transform = Transform3D(Basis.looking_at(-from, Vector3.UP), mid + from)
			w.set_day("noon")
			w.view(50, g.tall_px, c.position)
			w.under(c.position)
			if mode == 1:
				w.lamps(mid + from * 1.1 + Vector3(0, 3, 0), -from.normalized(), 1.7, 0.006)
			else:
				w.lamps(Vector3.ZERO, Vector3.FORWARD, 0.0)
			await _snap(main, "%s/%s_%d.png" % [out, q[0], mode])
			n.queue_free()
			await get_tree().process_frame
	get_tree().quit()


func _snap(main: Main, to: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	main.get_viewport().get_texture().get_image().save_png(to)
