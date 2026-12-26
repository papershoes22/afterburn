extends Node
## Pictures of the commander's table: res://dev/look_table.tscn -- --out DIR [--only field] [--tilt 0,0.6]
## ... and of the whole page with it, Haven with a good many guns, a coast gun and a flak gun in his hand: --page

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var arg := func(k: String, d: String) -> String: return a[a.find(k) + 1] if a.has(k) else d
	if a.has("--try"):
		await _try(arg.call("--try", "field"), arg.call("--posts", "coast:3,power:1"))
		get_tree().quit()
		return
	if a.has("--page"):
		await _page(arg.call("--out", "."), int(arg.call("--isle", "0")))
		get_tree().quit()
		return
	add_child(World.new())
	await get_tree().process_frame
	var t := Table.new()
	t.size = Vector2i.ONE * int(arg.call("--px", "666"))
	add_child(t)
	t.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	RenderingServer.viewport_set_measure_render_time(t.get_viewport_rid(), true)
	for site: String in Isles.NAMES if not a.has("--only") else Array((arg.call("--only", "") as String).split(",")):
		var from := Time.get_ticks_msec()
		t.lay(site.replace("+", " "), true)
		var ms := Time.get_ticks_msec() - from
		for k: String in (arg.call("--tilt", "0,0.62") as String).split(","):
			t.tilt = float(k)
			t.turn = 0.35 * float(k)
			t.near = float(arg.call("--near", "1"))
			t.snap()
			for i in 6:
				await RenderingServer.frame_post_draw
			t.get_texture().get_image().save_png("%s/%s_%s.png" % [arg.call("--out", "."), site.replace(" ", "_").replace("+", "_"), k])
			print("AB TABLE %s tilt %s top %d lines %d tall %.1f, laid in %d ms, gpu %.2f ms" % [site, k, t.top, t.lines, t.tall, ms, RenderingServer.viewport_get_measured_render_time_gpu(t.get_viewport_rid())])
	get_tree().quit()


## What a rehearsal says about these guns where command puts them, side by side with what a real battle comes to (play.sh --isle SITE,guns,0.6 --posts ... --clumsy 1).
func _try(site: String, posts: String) -> void:
	add_child(World.new())
	await get_tree().process_frame
	var f := FortMap.new()
	add_child(f)
	var w := Isles.fresh(1, 7)
	w.d.isles[0].site = site.replace("+", " ")
	w.d.isles[0].posts = []
	for q in posts.split(","):
		for n in int(q.split(":")[1]):
			w.d.isles[0].posts.append([q.split(":")[0], 0, 0])
	f.open(w, 0)
	f._shading()
	while f.known.is_empty():
		await get_tree().process_frame
		f._shading()
	var show := Rehearsal.new(f)
	for i in 400:
		show._try_one()
	var hull := Models.make("lander_x", 1.0, 0.0).mesh.get_aabb().size * float(Foe.TYPES.lander_x.size)
	print("AB TRY the ship is %.0f m long and %.0f wide with what a shell may miss it by, takes %d (rehearsal.gd: %.0f, %.0f, %d)" % [hull.z + 8.0, hull.x + 8.0, Foe.TYPES.lander_x.hp, Rehearsal.SHIP.x * 2.0, Rehearsal.SHIP.y * 2.0, Rehearsal.SHIP_HP])
	print("AB TRY %s %s: ashore of %d: %s; the way they take: %d" % [site, posts, show.many, show.ends, Cover.way_taken(w, 0)])


var _dice := RandomNumberGenerator.new()


func _page(out: String, i: int) -> void:
	var m := Main.new()
	add_child(m)
	Snd.deaf = true
	Snd.opt.asked = 2
	await _wait(1.0)
	m.isles = Isles.fresh(1, 1000)
	var w := m.isles
	for q: Dictionary in w.d.isles:
		q.crates = 12
	w.d.isles[i].own = Isles.OURS
	w.d.isles[i].posts = [["flak", 0, 0], ["flak", 0, 0], ["flak", 0, 0], ["flak", 0, 0], ["flak", 0, 0], ["flak", 0, 0], ["coast", 0, 0], ["coast", 0, 0, 2], ["power", 0, 0], ["power", 0, 0], ["radar", 0, 0], ["sam", 0, 0]]
	w.d.auto = false
	w.d.raid = i
	w.d.raid_in = 1
	w.d.sky_ours = 2
	m.screens.show_isles()
	m.screens.chart.sel = i
	await _wait(0.4)
	var from := Time.get_ticks_usec()
	m.screens._order("build")
	print("AB PAGE opened in %.1f ms" % ((Time.get_ticks_usec() - from) / 1000.0))
	var f := m.screens.fort
	from = Time.get_ticks_usec()
	f._look_again()
	print("AB PAGE something built: %.1f ms" % ((Time.get_ticks_usec() - from) / 1000.0))
	f.sel = 1
	for q: Array in [["list", 0.52, 0.0], ["list_map", 0.0, 0.0], ["list_side", 0.85, 0.7]]:
		f.table.tilt = q[1]
		f.table.turn = q[2]
		await _shot(out + "/page_" + q[0])
	f.table.tilt = 0.52
	f.table.turn = 0.0
	for kind: String in ["coast", "flak", "sam", "power"]:
		f.sel = f.rows().find(kind)
		w.d.isles[i].posts = w.d.isles[i].posts.filter(func(p: Array) -> bool: return p[0] != kind or kind == "coast")
		f._look_again()
		f._pick(kind)
		await _shot(out + "/page_place_" + kind, 1.6)
		print("AB PAGE %s: %s, %.0f ms beside the picture" % [kind, f.known.get("card", {}).get("what", "?"), f.paint_ms])
		f.mode = "list"
	w.d.isles[i].posts = [["flak", 0, 0], ["flak", 0, 0], ["flak", 0, 0], ["flak", 0, 0], ["power", 0, 0], ["power", 0, 0], ["radar", 0, 0], ["tanks", 0, 0]]
	for k in f.ways.size():                           # one good gun for each side, and a second one from another side for the first
		var others := Cover.posts(w, i)
		var at := Cover.best_for(w.d.isles[i].site, f.ways[k], others)
		w.d.isles[i].posts.append(["coast", int(at.x), int(at.y)])
		if k == 0:
			for n in 4000:                             # ... a second one for the first side, far off to the side: crossfire
				var p := Cover._beside(f.ways[0], _dice, 1.4)
				if Cover.why_not(w.d.isles[i].site, "coast", p, Cover.posts(w, i)) == "" and Cover.seconds(Cover.lane(w.d.isles[i].site, f.ways[0], [at, p]), f.ways[0])[1] > 60.0:
					w.d.isles[i].posts.append(["coast", int(p.x), int(p.y)])
					break
	f._look_again()
	f.sel = f.rows().find("coast")
	await _shot(out + "/page_list_good", 1.2)
	from = Time.get_ticks_usec()
	f._pick("try")
	print("AB PAGE rehearsal ready in %.1f ms" % ((Time.get_ticks_usec() - from) / 1000.0))
	var ends := f.show.ends
	for k in 3:
		await _shot(out + "/page_show_%d" % k, 4.6 if k == 0 else 3.4)
	f.steer(0.0, Vector2i.ZERO, Vector2.ZERO, false, true)
	for k in Isles.MANY:                              # one of theirs, as the satellite sees it
		if not w.ours(k) and k != i:
			m.screens.chart.sel = k
			m.screens._order("above")
			await _shot(out + "/page_above", 1.2)
			break
	print("AB PAGE rehearsal: ", ends, " ground ", w.d.isles[i].get("ground"))


func _wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func _shot(called: String, secs := 0.9) -> void:
	await _wait(secs)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(called + ".png")
