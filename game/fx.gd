class_name Fx
extends Node3D
## Smoke, fire, sparks, spray, tracers and wingtip ribbons.

const PUFFS := 2600
const TRACERS := 260

static var _flame: ArrayMesh
static var _cone: ArrayMesh

var puffs: MultiMesh
var next := 0
var tracers: MultiMesh
var lines: ImmediateMesh
var now := 0.0


static func flame_mesh() -> ArrayMesh:
	if not _flame:
		_flame = _turned([[0.0, 0.92], [0.18, 1.08], [0.5, 0.72], [1.0, 0.06]], 11, 11.0)
	return _flame


## The white cone at Mach 1, one unit wide at its widest.
static func cone_mesh() -> ArrayMesh:
	if not _cone:
		_cone = _turned([[0.0, 0.16], [0.20, 0.48], [0.45, 0.78], [0.72, 0.96], [1.0, 1.0]], 30, 1.15)
	return _cone


## A shape turned on a lathe: rings of [how far along, how wide].
static func _turned(rings: Array, n: int, long: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	for r in rings.size() - 1:
		for i in n:
			for p: Array in [[r, i], [r + 1, i], [r + 1, i + 1], [r, i], [r + 1, i + 1], [r, i + 1]]:
				var a: float = TAU * float(p[1]) / n
				var ring: Array = rings[p[0]]
				v.append(Vector3(cos(a) * ring[1], sin(a) * ring[1], ring[0] * long))
				c.append(Color(ring[0], float(p[1]) / n, 0))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	puffs = MultiMesh.new()
	puffs.transform_format = MultiMesh.TRANSFORM_3D
	puffs.use_colors = true
	puffs.use_custom_data = true
	puffs.mesh = quad
	puffs.instance_count = PUFFS
	for i in PUFFS:
		puffs.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	var pm := ShaderMaterial.new()
	pm.shader = preload("res://puff.gdshader")
	_add_multi(puffs, pm)
	var rod := BoxMesh.new()
	rod.size = Vector3.ONE
	tracers = MultiMesh.new()
	tracers.transform_format = MultiMesh.TRANSFORM_3D
	tracers.use_colors = true
	tracers.mesh = rod
	tracers.instance_count = TRACERS
	tracers.visible_instance_count = 0
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.vertex_color_use_as_albedo = true
	sm.vertex_color_is_srgb = true
	sm.albedo_color = Color(1.35, 1.35, 1.35)         # just bright enough to glow
	_add_multi(tracers, sm)
	lines = ImmediateMesh.new()
	var lm := MeshInstance3D.new()
	lm.mesh = lines
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lm.material_override = m
	lm.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	add_child(lm)


func _add_multi(mm: MultiMesh, m: Material) -> void:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## kind: 0 smoke, 1 fire, 2 ring, 3 spark, 4 spray, 5 flash
func puff(at: Vector3, vel: Vector3, from: float, to: float, life: float, col: Color, kind := 0, rise := 0.0, drag := 1.0) -> void:
	puffs.set_instance_transform(next, Transform3D(Basis(vel, Vector3(from, to, life), Vector3(rise, drag, kind)), at))
	puffs.set_instance_color(next, col)
	puffs.set_instance_custom_data(next, Color(now, randf(), 0, 0))
	next = (next + 1) % PUFFS


static func anywhere() -> Vector3:
	return Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()


func boom(at: Vector3, size: float, vel := Vector3.ZERO) -> void:
	puff(at, vel, size * 1.6, size * 2.6, 0.10, Color.WHITE, 5)
	puff(at, vel * 0.5, size, size * 4.6, 0.42, Color(1, 0.93, 0.75), 2)
	for i in 12:
		var d := anywhere()
		puff(at + d * size * 0.25, vel * 0.7 + d * size * randf_range(0.5, 2.0), size * 0.5, size * randf_range(0.9, 1.5), randf_range(0.5, 1.15), Color.WHITE, 1, size * 0.2, 2.6)
	for i in 8:
		var d := anywhere()
		puff(at + d * size * 0.4, vel * 0.3 + d * size * randf_range(0.4, 1.3), size * 0.5, size * randf_range(1.1, 1.9), randf_range(1.3, 2.6), Color(0.34, 0.31, 0.34), 0, size * 0.22, 1.7)
	sparks(at, 14, size * 5.0, vel)


func sparks(at: Vector3, n: int, fast: float, vel := Vector3.ZERO, col := Color(1.0, 0.86, 0.42)) -> void:
	for i in n:
		puff(at, vel * 0.8 + anywhere() * fast * randf_range(0.4, 1.0), 0.9, 0.2, randf_range(0.25, 0.8), col, 3, -9.0, 1.2)


## Mach 1: the damp air around us turns white and is left behind.
func shock(at: Vector3, vel: Vector3, b: Basis) -> void:
	for ring in 3:
		for i in 22:
			var a := i * TAU / 22.0 + ring * 0.4
			var out := b.x * cos(a) + b.y * sin(a)
			puff(at + out * (5.0 + ring * 4.0) + b.z * (2.0 + ring * 5.0), vel * (0.82 - ring * 0.12) + out * (52.0 + ring * 22.0), 2.5, 13.0, randf_range(0.45, 0.9), Color(1.0, 1.0, 1.0), 0, 0.0, 2.2)
	puff(at, vel * 0.9, 12.0, 150.0, 0.6, Color(1, 1, 1), 2)


## A jet hits the ground or the sea.
func crash(at: Vector3, vel: Vector3, wet: bool) -> void:
	var on := Vector3(vel.x, 0, vel.z)
	if wet:
		splash(at + Vector3.UP, 24.0)
		splash(at + on * 0.05 + Vector3.UP, 34.0)
		for i in 26:
			var a := randf() * TAU
			puff(at + Vector3(cos(a), 0.2, sin(a)) * randf_range(1, 9), Vector3(cos(a) * 14.0, randf_range(40, 105), sin(a) * 14.0) + on * 0.18, 6.0, randf_range(14, 24), randf_range(1.6, 3.2), Color(0.95, 0.98, 1.0), 4, -26.0, 0.9)
		boom(at + Vector3.UP * 5.0, 13.0, on * 0.2)
		return
	boom(at + Vector3.UP * 4.0, 30.0, on * 0.12)
	for i in 5:
		boom(at + on * (0.06 + i * 0.07) + Vector3(randf_range(-9, 9), 4, randf_range(-9, 9)), 16.0 - i * 2.0, on * 0.25)
	for i in 22:                                      # earth thrown up
		var a := randf() * TAU
		puff(at + Vector3.UP * 2.0, Vector3(cos(a) * randf_range(8, 46), randf_range(20, 70), sin(a) * randf_range(8, 46)) + on * 0.3, 2.5, randf_range(7, 15), randf_range(1.2, 2.6), Color(0.42, 0.36, 0.28), 0, -24.0, 0.8)


## A bomb on land: fire, a ring, and a fountain of earth.
func crater(at: Vector3, size: float) -> void:
	boom(at + Vector3.UP * 3.0, size)
	puff(at + Vector3.UP * 2.0, Vector3.ZERO, size, size * 7.0, 0.55, Color(1, 0.95, 0.82), 2)
	for i in 16:
		var a := randf() * TAU
		puff(at + Vector3.UP * 2.0, Vector3(cos(a) * randf_range(4, 26), randf_range(28, 78), sin(a) * randf_range(4, 26)), 2.4, randf_range(8, 17), randf_range(1.3, 2.7), Color(0.40, 0.34, 0.27), 0, -26.0, 0.8)
	for i in 5:
		puff(at + Vector3(randf_range(-6, 6), 4, randf_range(-6, 6)), Vector3.UP * randf_range(9, 20), 9.0, randf_range(24, 38), randf_range(3.5, 5.5), Color(0.16, 0.15, 0.17), 0, 7.0, 0.5)


func splash(at: Vector3, size: float) -> void:
	puff(at, Vector3.ZERO, size, size * 3.2, 0.7, Color(0.9, 0.97, 1.0), 2)
	for i in 10:
		var a := randf() * TAU
		puff(at, Vector3(cos(a), 0, sin(a)) * size * randf_range(0.3, 1.1) + Vector3.UP * size * randf_range(1.0, 3.4), size * 0.4, size * randf_range(0.6, 1.1), randf_range(0.6, 1.4), Color(0.95, 0.98, 1.0), 4, -size * 0.8, 1.3)


func draw_tracers(shots: Array) -> void:
	var n := mini(shots.size(), TRACERS)
	for i in n:
		var s: Object = shots[i]
		var d: Vector3 = (s.vel as Vector3).normalized()
		var up := Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT
		tracers.set_instance_transform(i, Transform3D(Basis.looking_at(d, up).scaled_local(Vector3(s.fat, s.fat, s.tall)), s.pos))
		tracers.set_instance_color(i, s.col)
	tracers.visible_instance_count = n


func draw_trails(flyers: Array) -> void:
	lines.clear_surfaces()
	for c: Craft in flyers:
		for side: Array in c.trail_a:
			if side.size() < 3:
				continue
			var seen := false
			for p: Array in side:
				if p[2] > 0.06:
					seen = true
					break
			if not seen:
				continue
			lines.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
			for p: Array in side:
				var age: float = now - p[1]
				lines.surface_set_color(Color(1, 1, 1, clampf(1.0 - age / 1.6, 0.0, 1.0) * clampf(p[2] * 1.4, 0.0, 0.95)))
				lines.surface_add_vertex(p[0])
			lines.surface_end()
