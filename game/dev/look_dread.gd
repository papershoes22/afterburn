extends Node
## The two battleships from all sides, beside the destroyer; the torpedo boat and the torpedo plane from close up.
## res://dev/look_dread.tscn -- --out DIR [--day noon] [--look 1] [--only auk_side,auk_bow] [--list 8] [--hurt 0.6]

var sv: SubViewport
var cam: Camera3D
var w: World
var out := "/tmp"
var only := []


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var arg := func(k: String, d: String) -> String: return a[a.find(k) + 1] if a.has(k) else d
	out = arg.call("--out", "/tmp")
	only = Array((arg.call("--only", "") as String).split(",", false))
	Look.begin(a)
	sv = SubViewport.new()
	sv.size = Vector2i(960, 600)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	w = World.new()
	sv.add_child(w)
	w.set_day(arg.call("--day", "noon"))
	w.tick(0.1)
	cam = Camera3D.new()
	cam.far = 20000.0
	sv.add_child(cam)
	var sea: Array = World.sites.sea[6]
	var at := Vector3(sea[0], 0, sea[1])
	var lean := deg_to_rad(float(arg.call("--list", "0")))
	var auk := Hulk.new("auk")
	sv.add_child(auk)
	auk.position = at
	auk.rotation.z = lean
	auk.train(0, 0.5, 0.12)
	auk.train(1, 0.5, 0.12)
	auk.train(2, 2.6, 0.12)
	auk.soot(float(arg.call("--hurt", "0")))
	var beh := Hulk.new("behemoth")
	sv.add_child(beh)
	beh.position = at + Vector3(260, 0, 0)
	for i in 4:
		beh.train(i, -0.9 if i < 2 else -2.2, 0.0)
	var d := Models.make("destroyer", 1.6)
	d.position = at + Vector3(-70, 0, 20)
	sv.add_child(d)
	for q: Array in [["stinger", Vector3(-150, 0, 0), 1.3], ["skimmer", Vector3(-150, 26, 60), 1.5]]:
		var s := Models.make(q[0], q[2])
		s.position = at + q[1]
		sv.add_child(s)
	var up := Vector3(0, 14, 0)
	await _shot("auk_side", at + Vector3(330, 46, 0), at + up, 48.0)
	await _shot("auk_other", at + Vector3(-300, 60, -60), at + up, 50.0)
	await _shot("auk_bow", at + Vector3(110, 34, -230), at + up, 48.0)
	await _shot("auk_stern", at + Vector3(120, 70, 220), at + up, 48.0)
	await _shot("auk_mid", at + Vector3(110, 48, -70), at + Vector3(0, 18, -14), 46.0)
	await _shot("auk_guns", at + Vector3(44, 34, -140), at + Vector3(0, 12, -62), 46.0)
	await _shot("auk_top", at + Vector3(0.1, 330, 0), at, 50.0)
	await _shot("auk_low", at + Vector3(190, 7, -190), at + Vector3(0, 20, 0), 60.0)
	await _shot("beh_side", beh.position + Vector3(340, 50, 0), beh.position + up, 50.0)
	await _shot("beh_bow", beh.position + Vector3(-120, 36, -250), beh.position + up, 48.0)
	await _shot("beh_mid", beh.position + Vector3(-120, 52, -70), beh.position + Vector3(0, 22, -14), 46.0)
	await _shot("boat", at + Vector3(-150 + 26, 12, -28), at + Vector3(-150, 2, 0), 44.0)
	await _shot("plane", at + Vector3(-150 + 20, 34, 38), at + Vector3(-150, 26, 60), 44.0)
	await _shot("far", at + Vector3(-900, 40, -500), at + Vector3(0, 20, 0), 20.0)
	get_tree().quit()


func _shot(what: String, from: Vector3, to: Vector3, fov: float) -> void:
	if not only.is_empty() and not what in only:
		return
	cam.position = from
	cam.look_at(to, Vector3.UP if absf((to - from).normalized().y) < 0.98 else Vector3.FORWARD)
	cam.fov = fov
	w.view(fov, sv.size.y)
	w.breathe(from, 0.0)
	for i in 4:
		await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png("%s/%s.png" % [out, what])
	print("AB SHOT ", what)
