class_name Hulk
extends Node3D
## A battleship as one sees it: the hull, turrets that turn, barrels that rise and slide back when they fire, small mounts, a radar that goes round. What
## she does: flagship.gd (ours), capital.gd (theirs). The places are the ones in tools/dread.py, in the game's axes (x right, y up, bow -z).

## big: the turrets [place, which way they look at rest (0 = ahead, PI = astern), how far they turn from there], in the order A, B, C ...
const SHIPS := {
	"auk": {"turret": "auk_turret", "barrel": "auk_barrel", "bores": [-3.5, 0.0, 3.5], "axle": Vector3(0, 2.5, -9.0), "long": 18.0,
		"big": [[Vector3(0, 9.4, -84), 0.0, 2.5], [Vector3(0, 14.6, -62), 0.0, 2.5], [Vector3(0, 8.8, 72), PI, 2.5]],
		"fives": [Vector3(13.4, 8.0, -36), Vector3(10.6, 12.2, -21), Vector3(13.4, 8.0, -3), Vector3(10.6, 12.2, 13), Vector3(13.4, 8.0, 29)],
		"quads": [Vector3(10.2, 8.2, -48), Vector3(6.4, 16.2, -6), Vector3(6.4, 16.2, 22), Vector3(9.4, 7.9, 48)],
		"dish": Vector3(0, 46.4, -31.4), "size": Vector3(34, 30, 278)},
	"behemoth": {"turret": "beh_turret", "barrel": "", "bores": [-2.4, 2.4], "axle": Vector3(0, 2.8, -9.0), "long": 19.0,
		"big": [[Vector3(0, 11.6, -98), 0.0, 2.5], [Vector3(0, 17.6, -72), 0.0, 2.5], [Vector3(0, 17.0, 66), PI, 2.5], [Vector3(0, 11.0, 94), PI, 2.5]],
		"fives": [], "quads": [], "dish": Vector3.INF, "size": Vector3(42, 34, 290)},
}

var kind := ""
var k: Dictionary
var body: MeshInstance3D
var turrets: Array[Node3D] = []
var barrels: Array = []           # for each turret its barrels ...
var kick: Array = []              # ... and how far back each has slid
var faces: Array[float] = []      # where each turret looks, from the bow, to the right
var lifts: Array[float] = []
var fives: Array[Node3D] = []     # starboard and port in turn
var quads: Array[Node3D] = []
var dish: Node3D
var mats: Array[ShaderMaterial] = []


## with_hull: false when a Foe already wears it (then this hangs on its body).
func _init(what: String, with_hull := true) -> void:
	kind = what
	k = SHIPS[what]
	if with_hull:
		body = _put(what, Vector3.ZERO, self)
	for q: Array in k.big:
		var hub := Node3D.new()
		hub.position = q[0]
		hub.rotation.y = -float(q[1])
		add_child(hub)
		_put(k.turret, Vector3.ZERO, hub)
		var mine: Array[Node3D] = []
		var back: Array[float] = []
		for x: float in k.bores:
			var b := Node3D.new()
			b.position = (k.axle as Vector3) + Vector3(x, 0, 0)
			hub.add_child(b)
			if k.barrel != "":
				_put(k.barrel, Vector3.ZERO, b)
			mine.append(b)
			back.append(0.0)
		turrets.append(hub)
		barrels.append(mine)
		kick.append(back)
		faces.append(q[1])
		lifts.append(0.0)
	for p: Vector3 in k.fives:
		for s: float in [1.0, -1.0]:
			var n := _put("auk_five", Vector3(p.x * s, p.y, p.z), self)
			n.rotation.y = -s * PI * 0.5
			fives.append(n)
	for p: Vector3 in k.quads:
		for s: float in [1.0, -1.0]:
			var n := _put("auk_quad", Vector3(p.x * s, p.y, p.z), self)
			n.rotation.y = -s * PI * 0.5
			quads.append(n)
	if k.dish != Vector3.INF:
		dish = _put("auk_dish", k.dish, self)


func _put(part: String, at: Vector3, on: Node3D) -> MeshInstance3D:
	var m := Models.make(part, 1.0, 0.0)
	m.position = at
	on.add_child(m)
	mats.append(m.material_override as ShaderMaterial)
	return m


func soot(n: float) -> void:
	for m in mats:
		m.set_shader_parameter("burn", n)


func blink(n: float) -> void:
	for m in mats:
		m.set_shader_parameter("hurt", n)


## Turret i looks there: from the bow to the right, and so far up.
func train(i: int, face: float, lift: float) -> void:
	faces[i] = face
	lifts[i] = lift
	turrets[i].rotation.y = -face
	for b: Node3D in barrels[i]:
		b.rotation.x = lift


## Can this turret look there at all? (Its own ship is in the way behind it.)
func bears(i: int, face: float) -> bool:
	return absf(angle_difference(float(k.big[i][1]), face)) <= float(k.big[i][2])


## The mouth of a barrel, in the world.
func mouth(i: int, b: int) -> Vector3:
	var n: Node3D = barrels[i][b]
	return n.global_position - n.global_basis.z.normalized() * float(k.long)


func fired(i: int, b: int) -> void:
	kick[i][b] = 1.0


func tick(dt: float, now: float) -> void:
	for i in turrets.size():
		for b in barrels[i].size():
			var v: float = kick[i][b]
			if v > 0.0:
				kick[i][b] = maxf(v - dt * 0.8, 0.0)
				var n: Node3D = barrels[i][b]
				n.position = (k.axle as Vector3) + Vector3(float(k.bores[b]), 0, 0) + n.basis.z * 2.6 * smoothstep(0.0, 1.0, v)
	if dish:
		dish.rotation.y = now * 0.9
