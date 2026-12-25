class_name Flood
extends Node3D
## What happens when the dam goes: the lake runs out, and a wall of water comes down the valley to the sea, through the town on its way.
## One strip of water along the river's line (data/sites.json: lines.valley); flood.gdshader lets it rise where the front has passed.

const SIDES := 9                  # points across the strip
const STEP := 28.0                # metres from one row of them to the next
const CREST := 15.0               # how high the front stands over the ground ...
const RUN := 4.5                  # ... and the water behind it, before it falls
const LAKE := 34.0                # so many metres of the lake run out

var g: Game
var line: Array[Vector3] = []     # the middle of the valley, on its ground
var reach: Array[float] = []      # how far the water spreads to each side there
var long := 0.0
var front := 0.0                  # metres down the valley
var age := 0.0
var mat: ShaderMaterial
var roar_t := 0.0
var done := 0                     # up to which row everything has been swept away


func _init(game: Game) -> void:
	g = game


func _ready() -> void:
	var path := PackedVector2Array()
	for q: Array in World.sites.lines.valley:
		path.append(Vector2(q[0], q[1]))
	var left := 0.0
	for i in path.size() - 1:                         # even steps along it
		var l := path[i].distance_to(path[i + 1])
		while left < l:
			_row(path[i].lerp(path[i + 1], left / l), path, i)
			left += STEP
		left -= l
	var low := 99.0                                   # water never runs uphill
	for k in line.size():
		low = minf(low, line[k].y)
		line[k].y = low
	for n in 3:
		for k in range(1, line.size() - 1):
			line[k].y = (line[k - 1].y + line[k].y * 2.0 + line[k + 1].y) * 0.25
			reach[k] = (reach[k - 1] + reach[k] * 2.0 + reach[k + 1]) * 0.25
	long = (line.size() - 1) * STEP
	_mesh()
	g.say_feed("THE WATER IS COMING", Pix.BLUE)
	Snd.at("giant", line[0], g.cam, 8.0)
	g.world.flash = 0.3


## One more place on the way: how high the ground is there, and how wide the valley.
func _row(at: Vector2, path: PackedVector2Array, i: int) -> void:
	var way := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
	var side := Vector2(-way.y, way.x)
	var bed := 0.0                                    # the ground beside the river, whichever way that bends just here
	for k: float in [-75.0, -52.0, 52.0, 75.0]:
		bed = maxf(bed, minf(World.floor_y(at.x + side.x * k, at.y + side.y * k), 13.0))
	var wide := 40.0
	while wide < 260.0:
		var a := at + side * wide
		var b := at - side * wide
		if World.land(a.x, a.y) > bed + CREST and World.land(b.x, b.y) > bed + CREST:
			break
		wide += 12.0
	line.append(Vector3(at.x, bed, at.y))
	reach.append(wide)


func _mesh() -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for k in line.size():
		var way := line[mini(k + 1, line.size() - 1)] - line[maxi(k - 1, 0)]
		var side := Vector3(-way.z, 0, way.x).normalized()
		for s in SIDES:
			var u := (float(s) / (SIDES - 1)) * 2.0 - 1.0
			v.append(line[k] + side * u * reach[k])
			uv.append(Vector2(u, k * STEP))
	for k in line.size() - 1:
		for s in SIDES - 1:
			var a := k * SIDES + s
			ix.append_array([a, a + 1, a + SIDES, a + 1, a + SIDES + 1, a + SIDES])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mat = ShaderMaterial.new()
	mat.shader = preload("res://flood.gdshader")
	mat.set_shader_parameter("noise_map", World.noise_tex)
	mat.set_shader_parameter("crest", CREST)
	mat.set_shader_parameter("run", RUN)
	mi.material_override = mat
	mi.custom_aabb = m.get_aabb().grow(40.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## How much of the way to the sea it has come.
func share() -> float:
	return clampf(front / maxf(long, 1.0), 0.0, 1.0)


## Called by the game, so that it stands still when the game does.
func tick(dt: float) -> void:
	age += dt
	g.world.drain(LAKE * smoothstep(0.0, 70.0, age))
	front += lerpf(96.0, 62.0, smoothstep(0.0, 2600.0, front)) * dt
	mat.set_shader_parameter("front", front)
	mat.set_shader_parameter("low", smoothstep(long / 66.0 + 20.0, long / 66.0 + 80.0, age))
	while done < line.size() and done * STEP < front - 6.0:
		_sweep(done)
		done += 1
	if done >= line.size():
		return
	var k := clampi(done, 0, line.size() - 1)
	var way := (line[mini(k + 1, line.size() - 1)] - line[maxi(k - 1, 0)]).normalized()
	var side := Vector3(-way.z, 0, way.x)
	for n in 3:                                       # spray over the front
		var p := line[k] + side * randf_range(-0.9, 0.9) * reach[k] + Vector3.UP * randf_range(6.0, CREST)
		if World.land(p.x, p.z) < p.y:
			g.fx.puff(p, way * 30.0 + Vector3.UP * randf_range(4, 16), 5.0, randf_range(12, 22), randf_range(0.8, 1.7), Color(0.80, 0.80, 0.76), 0, -6.0, 0.8)
	roar_t -= dt
	if roar_t <= 0.0:
		roar_t = 0.8
		Snd.at("splash", line[k], g.cam, 9.0)
		g.shake = maxf(g.shake, clampf(1.0 - g.cam.position.distance_to(line[k]) / 700.0, 0.0, 0.35))


## Whatever stood there is gone, except the heaviest, which only gets its share.
func _sweep(k: int) -> void:
	var at := line[k] + Vector3.UP * 3.0
	var wide := reach[k]
	g.ground.burn(at, minf(wide, 90.0), 0.30)
	if k % 2 == 0:
		return
	var from := line[maxi(k - 2, 0)]
	for q in g.town.around(at, wide):
		if q.at.y > line[k].y + CREST * 0.8 or Vector2(q.at.x - at.x, q.at.z - at.z).length() > wide + 10.0:
			continue
		g.town.hurt(q, 240.0 + 330.0 * clampf(1.0 - Town.gap(q, at) / wide, 0.0, 1.0), from)
	for f in g.foes.duplicate():
		if f.side == 1 and f.kind in ["site", "bot"] and f.alive() and f.position.y < line[k].y + CREST and Vector2(f.position.x - at.x, f.position.z - at.z).length() < wide:
			g.harm(f, 2000.0, from)
	g.town.scorch(at, 400.0, minf(wide, 120.0))
