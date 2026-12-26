extends Node
## The landing ships beside a gunboat and a destroyer, in the water; the crate under its parachute; the flags.
## res://dev/look_navy.tscn -- --out DIR [--day noon]

const SIZE := 1.6
const FLEET := [["lander", 0.0], ["lander_x", 46.0], ["gunboat", -42.0], ["destroyer", 98.0], ["freighter", 160.0], ["freighter_x", 215.0], ["sub", 275.0], ["sub", 330.0, -11.0]]
const GUNS := {"lander_x": [Vector3(-0.8, 4.6, 18.4), Vector3(-4.7, 3.9, 8.6)]}

var sv: SubViewport
var cam: Camera3D
var w: World
var out := "/tmp"


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[a.find("--out") + 1]
	sv = SubViewport.new()
	sv.size = Vector2i(960, 600)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	w = World.new()
	sv.add_child(w)
	w.set_day(a[a.find("--day") + 1] if a.has("--day") else "noon")
	w.tick(0.1)
	cam = Camera3D.new()
	cam.far = 20000.0
	sv.add_child(cam)
	var sea: Array = World.sites.sea[6]
	var at := Vector3(sea[0], 0, sea[1])
	for q: Array in FLEET:
		var s := Models.make(q[0], 1.7 if q[0] == "gunboat" else SIZE)
		sv.add_child(s)
		s.position = at + Vector3(q[1], q[2] if q.size() > 2 else 0.0, 0)
		for g: Vector3 in GUNS.get(q[0], []):
			var t := Models.make("turret", 0.7)
			t.position = g
			s.add_child(t)
	var x: Dictionary = {}
	for q: Array in FLEET:
		x[q[0]] = at + Vector3(q[1], 6, 0)
	await _shot("side", x.lander + Vector3(-120, 34, -30), x.lander, 40.0)
	await _shot("bow", x.lander + Vector3(-34, 26, -92), x.lander, 42.0)
	await _shot("stern", x.lander + Vector3(40, 46, 84), x.lander, 42.0)
	await _shot("x_side", x.lander_x + Vector3(-70, 60, -70), x.lander_x, 40.0)
	await _shot("x_bow", x.lander_x + Vector3(34, 26, -92), x.lander_x, 42.0)
	await _shot("x_stern", x.lander_x + Vector3(44, 46, 80), x.lander_x, 42.0)
	await _shot("sub_side", at + Vector3(275 - 60, 26, -60), at + Vector3(275, 2, 0), 40.0)
	await _shot("sub_under", at + Vector3(330 - 34, 12, -34), at + Vector3(330, 1, 0), 40.0)
	for k: String in ["freighter", "freighter_x"]:
		await _shot(k + "_side", x[k] + Vector3(-84, 44, -84), x[k], 44.0)
		await _shot(k + "_stern", x[k] + Vector3(52, 52, 84), x[k], 44.0)
	await _shot("above", (x.lander + x.lander_x) * 0.5 + Vector3(0, 150, 0.1), (x.lander + x.lander_x) * 0.5, 40.0)
	await _shot("row", x.lander + Vector3(20, 90, -230), x.lander + Vector3(28, 0, 0), 45.0)
	await _shot("far", x.lander + Vector3(-250, 430, 260), x.lander + Vector3(20, 0, 0), 60.0)
	await _shot("low", x.lander + Vector3(-500, 60, 380), x.lander + Vector3(20, 0, 0), 60.0)
	var f: Array = World.sites.field
	var land := Vector3(float(f[0]) - 180.0, float(f[2]), float(f[1]))
	land.y = World.floor_y(land.x, land.z)
	for i in 2:
		var m := Models.make(["flag", "flag_x"][i], 1.0, 0.0)
		sv.add_child(m)
		m.position = land + Vector3(i * 26.0 - 13.0, 0, 0)
		m.rotation.y = -PI * 0.5
	var c := Models.make("crate", 1.0, 0.0)
	sv.add_child(c)
	c.position = land + Vector3(0, 0, 14)
	var up := Models.make("chute", 1.0, 0.0)
	sv.add_child(up)
	up.position = land + Vector3(32, 14, 14)
	var c2 := Models.make("crate", 1.0, 0.0)
	sv.add_child(c2)
	c2.position = up.position + Vector3(0, -3.4 - 2.95, 0)
	await _shot("flags", land + Vector3(-6, 16, 52), land + Vector3(2, 8, 0), 48.0)
	await _shot("flags_up", land + Vector3(-60, 150, 90), land + Vector3(0, 8, 0), 40.0)
	await _shot("crate", land + Vector3(-6, 5, 24), land + Vector3(0, 1.4, 14), 34.0)
	await _shot("crate_air", up.position + Vector3(-10, 0, 26), up.position + Vector3(0, 1, 0), 40.0)
	get_tree().quit()


func _shot(what: String, from: Vector3, to: Vector3, fov: float) -> void:
	cam.position = from
	cam.fov = fov
	cam.look_at(to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.FORWARD)
	w.view(fov, sv.size.y)
	for i in 3:
		await get_tree().process_frame
	sv.get_texture().get_image().save_png("%s/%s.png" % [out, what])
