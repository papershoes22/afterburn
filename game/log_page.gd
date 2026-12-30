class_name LogPage
extends SubViewport
## THE LOG: everything that lives in the sea, one line for each, and beside it the thing itself, swimming on the spot. What he hasn't found yet is only a shadow with a depth. (screens.gd: page "log";
## what is in it and what it says: Beasts.LOG.) As coarse as the lettering, like the planes' small pictures.

const W := 212
const H := 124
## what is shown: [part, its length in metres, how it swims (to the side, up and down, how fast, how many waves), how far off, how high up it hangs, which way it lies]
const SHOWS := {
	"shoal": ["fish", 1.0, [0.10, 0.0, 9.0, 0.8], 2.6, 0.0],
	"manta": ["manta", 9.0, [0.0, 0.3, 2.0, 0.6], 15.0, 0.0],
	"whale": ["whale", 31.0, [0.0, 1.5, 1.4, 0.7], 36.0, 0.0],
	"jelly": ["jelly", 16.0, [1.0, 0.8, 1.6, 0.9], 20.0, 2.6],
	"shark": ["shark", 26.0, [2.4, 0.0, 3.4, 0.8], 30.0, 0.0],
	"string": ["string", 130.0, [5.0, 3.0, 1.0, 2.2], 46.0, 0.0],
	"angler": ["angler", 24.0, [1.6, 0.0, 2.4, 0.6], 27.0, 2.0],
	"kraken": ["kraken", 32.7, [0.6, 0.8, 1.2, 0.5], 56.0, 0.0],
	"bones": ["bones", 28.0, [0.0, 0.0, 0.0, 0.0], 30.0, 0.0],
	"serpent": ["serpent", 260.0, [9.0, 3.0, 1.1, 3.4], 48.0, 0.0],
	"isopod": ["isopod", 10.0, [0.10, 0.05, 6.0, 1.0], 12.0, 0.0],
	"eye": ["eye_ball", 1.0, [0.0, 0.0, 0.0, 0.0], 92.0, 0.0],
}

var cam: Camera3D
var stand: Node3D
var what := ""
var turn := 0.6
var mats: Array[ShaderMaterial] = []
var others: Array[Node3D] = []


func _init() -> void:
	size = Vector2i(W, H)
	own_world_3d = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.far = 4000.0
	add_child(cam)
	stand = Node3D.new()
	add_child(stand)


func show_one(id: String) -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if id == what:
		return
	what = id
	for c in stand.get_children():
		c.queue_free()
	mats.clear()
	var q: Array = SHOWS[id]
	var known := Beasts.found(id)
	var long: float = q[1]
	var sway: Array = q[2]
	_part(q[0], long, Transform3D(Basis.IDENTITY, Vector3(0, 0, -minf(long * 0.42, 34.0))))
	match id:
		"shark": _part("shark_jaw", 1.0, Transform3D(Basis(Vector3.RIGHT, -0.40), Vector3(0, -0.9, 4.4 - long * 0.42)))
		"angler":
			_part("angler_jaw", 1.0, Transform3D(Basis(Vector3.RIGHT, -0.75), Vector3(0, -0.55, 4.9 - long * 0.42)))
			_part("angler_rod", 1.0, Transform3D(Basis(Vector3.RIGHT, 0.95) * Basis(Vector3.UP, PI), Vector3(0, 3.0, 3.6 - long * 0.42)))
		"serpent": _part("serpent_jaw", 1.0, Transform3D(Basis(Vector3.RIGHT, -0.34), Vector3(0, -0.35, 5.6 - 34.0)))
		"kraken":
			for i in 10:
				var a := TAU * (i + 0.5) / 10.0
				var out := Vector3(cos(a), sin(a), 0)
				var on := (Vector3(0, 0, -1) + out * (0.34 + 0.10 * sin(i * 2.0))).normalized()
				_part("kraken_arm", 38.0, Transform3D(Basis.looking_at(-on, out), out * 1.4 + Vector3(0, 0, -long * 0.42)))
		"eye":
			_part("eye_folds", 1.0, Transform3D.IDENTITY)
			for i in 2:
				var c := Vector3(0, -TheEye.R * 0.45, 0)
				_part("eye_lid", 1.0, Transform3D(Basis(Vector3.UP, PI * i), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, -0.85 if known else 0.0), c) * Transform3D(Basis.IDENTITY, -c))
		"shoal":
			for i in 34:
				_part("fish", 1.0, Transform3D(Basis(Vector3.UP, randf_range(-0.15, 0.15)), Vector3(randf_range(-1, 1), randf_range(-0.7, 0.7), randf_range(-1.3, 1.3)) * 1.1))
		"isopod", "bones", "manta", "whale", "jelly", "string": pass
	for m in mats:
		m.set_shader_parameter("plain", 1.0)
		m.set_shader_parameter("tint", Vector3.ONE if known else Vector3(0.05, 0.07, 0.12))
		m.set_shader_parameter("glow", 1.0 if known else 0.10)
		m.set_shader_parameter("wave", Vector2(sway[0], sway[1]))
		m.set_shader_parameter("beat", Vector3(sway[2], sway[3], 0.05 if id != "isopod" else 0.6))
		m.set_shader_parameter("puff", 0.16 if id == "jelly" else 0.0)
		m.set_shader_parameter("flap_from", {"manta": 1.0, "whale": 2.2}.get(id, 1000.0))
	turn = 0.55
	stand.position = Vector3(0, 0, {"kraken": 13.0, "serpent": 13.0}.get(id, 0.0))


func _part(part: String, long: float, at: Transform3D) -> void:
	var n := Beast.bent(part, long, 1.0, mats, false)
	n.transform = at
	stand.add_child(n)


func tick(dt: float) -> void:
	if what == "":
		return
	turn += dt * 0.22
	var q: Array = SHOWS[what]
	var up := 0.18 if what != "eye" else 0.75
	var a := -PI * 0.5 + 0.75 * sin(turn)             # it is seen from the side, and a little from before and behind
	if what in ["eye", "jelly", "bones", "isopod"]:
		a = turn
	var from := Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up)) * float(q[3])
	if what == "jelly":
		stand.basis = Basis(Vector3.RIGHT, PI * 0.42)
	else:
		stand.basis = Basis.IDENTITY
	cam.transform = Transform3D(Basis.looking_at(-from, Vector3.UP), from + Vector3(0, float(q[4]), 0))
	for m in mats:
		if what in ["manta", "whale"]:
			m.set_shader_parameter("flap", (0.34 if what == "manta" else 0.12) * sin(turn * 7.0))


func rest() -> void:
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	what = ""
