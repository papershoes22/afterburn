extends Node
## Pictures of SUNBIRD (or --plane cuckoo), big: from the front, shooting, from behind, from below. tools/run.sh 60 1280 800 res://dev/look_sunbird.tscn -- --out DIR [--look 1]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	Look.set_level(int(a[a.find("--look") + 1]) if a.has("--look") else 0)
	var sv := SubViewport.new()
	sv.size = Vector2i(1280, 800)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var w := World.new()
	sv.add_child(w)
	var c := Camera3D.new()
	c.far = 30000.0
	c.fov = 40
	sv.add_child(c)
	w.view(40, sv.size.y)
	var it: String = a[a.find("--plane") + 1] if a.has("--plane") else "sunbird"
	var p := Planes.find(it)
	var near := maxf(p.nose + p.tail, (p.tips as Vector3).x * 2.0) / 37.4
	var j := Craft.new()
	sv.add_child(j)
	j.set_wings(p)
	j.dress_plane(p)
	j.position = Vector3(9000, 900, 6500)
	var ray := Ray.new()
	sv.add_child(ray)
	var parts := j.moving.filter(func(m: Dictionary) -> bool: return m.kind == "young")
	var from := [Vector3(0.75, 0.30, -0.95), Vector3(1.0, 0.24, -0.80), Vector3(-0.75, 0.55, 1.0), Vector3(0.55, -0.55, -0.60), Vector3(0.10, 0.34, 1.0)]
	for k in from.size():
		w.set_day("noon" if k != 1 else "sunset")
		w.tick(0.1)
		var shoots := k in [1, 4] and it == "sunbird"
		j.doors = 1.0 if shoots else 0.0
		j.thrust = 0.6
		for i in 40:
			j.show_body(0.05, i * 0.05)
		for t: Array in j.trail_a:
			t.clear()
		for m: Dictionary in j.moving:
			if m.kind == "hot":
				(m.node as Node3D).visible = shoots
			if m.kind == "egg":
				(m.node as Node3D).visible = int(m.side) == [1, 3, 0, 2, 3][k]
		var far := (62.0 if k != 1 else 46.0) * near
		var look_at_it := j.position + (Vector3(0, 0, -9) * near if k == 1 else Vector3.ZERO)
		c.position = look_at_it + (from[k] as Vector3).normalized() * far + (Vector3.UP * 4.0 if k == 4 else Vector3.ZERO)
		c.look_at(look_at_it + (Vector3(0, 4, -60) if k == 4 else Vector3.ZERO))
		var throat := j.position + j.att * Vector3(0, 0, -13.1) * float(p.size)
		ray.show_from(throat, throat + j.att * Vector3(0.0, 0.0, -2600.0), 1.0 if shoots else 0.0, 0.1)
		for i in 4:
			await get_tree().process_frame
		sv.get_texture().get_image().save_png("%s/%s_%d.png" % [out, it, k])
	get_tree().quit()
