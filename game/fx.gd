class_name Fx
extends Node3D
## Smoke, fire, sparks, spray, tracers and wingtip ribbons.

const TRACERS := Havoc.TRACERS

static var dice: ImageTexture
var most := 0                     # puffs of smoke, fire and sparks (look.gd)
var most_shards := 0

static var _flame: ArrayMesh
static var _cone: ArrayMesh

var puffs: MultiMesh
var next := 0
var tracers: MultiMesh
var lines: ImmediateMesh
var now := 0.0
var shards: MultiMesh
var next_s := 0
var lights: Array = []            # flashes and fires that light up what is near: [place, reach, seconds left, how long it lasts, steady]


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


## 256 x 256 random numbers for the smoke's lumps (puff.gdshader).
static func _dice() -> ImageTexture:
	if dice == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1226
		var all := PackedByteArray()
		all.resize(65536)
		for i in 65536:
			all[i] = rng.randi() & 255
		dice = ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_R8, all))
	return dice


static var wet := false            # the eye is under water (World.under): lights bring their colour along (sea_light in air.gdshaderinc)

func _ready() -> void:
	var arr := []                                     # one triangle round the circle: two would leave a seam across big clouds
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.875, -0.505, 0), Vector3(0, 1.01, 0), Vector3(0.875, -0.505, 0)])
	var quad := ArrayMesh.new()
	quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	puffs = MultiMesh.new()
	puffs.transform_format = MultiMesh.TRANSFORM_3D
	puffs.use_colors = true
	puffs.use_custom_data = true
	puffs.mesh = quad
	var pm := ShaderMaterial.new()
	pm.shader = preload("res://puff.gdshader")
	pm.set_shader_parameter("dice", _dice())
	_add_multi(puffs, pm)
	var strip := QuadMesh.new()
	strip.size = Vector2.ONE
	tracers = MultiMesh.new()
	tracers.transform_format = MultiMesh.TRANSFORM_3D
	tracers.use_colors = true
	tracers.use_custom_data = true
	tracers.mesh = strip
	tracers.instance_count = TRACERS
	tracers.visible_instance_count = 0
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://tracer.gdshader")
	_add_multi(tracers, sm)
	var brick := BoxMesh.new()
	brick.size = Vector3.ONE
	shards = MultiMesh.new()
	shards.transform_format = MultiMesh.TRANSFORM_3D
	shards.use_colors = true
	shards.use_custom_data = true
	shards.mesh = brick
	var bm := ShaderMaterial.new()
	bm.shader = preload("res://shard.gdshader")
	_add_multi(shards, bm)
	make_room()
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


## Room for as much smoke and as many pieces as this level allows. Whatever is in the air is gone.
func make_room() -> void:
	most = Look.of(Look.PUFFS)
	most_shards = Look.of(Look.SHARDS)
	next = 0
	next_s = 0
	for q: Array in [[puffs, most], [shards, most_shards]]:
		(q[0] as MultiMesh).instance_count = q[1]
		for i in int(q[1]):
			(q[0] as MultiMesh).set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	(get_child(0) as MultiMeshInstance3D).layers = 1 | (SunCam.LAYER if Look.heavy() else 0)      # smoke throws a shadow, on itself too


func _add_multi(mm: MultiMesh, m: Material) -> void:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mm.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)      # (or it is measured anew, all of them, whenever one appears)
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## kind: 0 smoke, 1 fire, 2 ring, 3 spark, 4 spray, 5 flash
func puff(at: Vector3, vel: Vector3, from: float, to: float, life: float, col: Color, kind := 0, rise := 0.0, drag := 1.0) -> void:
	if Look.rich() and kind == 0 and to > 5.0:        # one cloud out of several smaller ones
		for i in int(Look.of(Look.SMOKE_SPLIT)):
			var d := anywhere()
			_one(at + d * from * 0.45, vel + d * to * 0.42 / maxf(life, 0.8), from * 0.72, to * randf_range(0.62, 0.86), life * randf_range(0.85, 1.2), col.lightened(randf() * 0.05), kind, rise, drag)
		return
	_one(at, vel, from, to, life, col, kind, rise, drag)


## later: it only appears after so many seconds.
func _one(at: Vector3, vel: Vector3, from: float, to: float, life: float, col: Color, kind: int, rise: float, drag: float, later := 0.0) -> void:
	puffs.set_instance_transform(next, Transform3D(Basis(vel, Vector3(from, to, life), Vector3(rise, drag, kind)), at))
	puffs.set_instance_color(next, col)
	puffs.set_instance_custom_data(next, Color(now + later, randf(), 0, 0))
	next = (next + 1) % most


## Pieces of what just blew up: n of them, thrown out at `fast`, as big as `size`, until they lie on the ground.
func debris(at: Vector3, n: int, fast: float, size: float, col: Color, wide := Vector3.ONE, vel := Vector3.ZERO) -> void:
	var low := World.floor_y(at.x, at.z) + 0.4
	for i in roundi(n * Havoc.RUBBLE * float(Look.of(Look.DEBRIS))):
		var d := anywhere()
		d.y = absf(d.y) * 1.2 + 0.25
		var from := at + Vector3(randf_range(-0.5, 0.5) * wide.x, randf_range(-0.3, 0.5) * wide.y, randf_range(-0.5, 0.5) * wide.z)
		var v := d * fast * randf_range(0.35, 1.0) + vel
		shards.set_instance_transform(next_s, Transform3D(Basis(v, Vector3(size * randf_range(0.4, 1.5), randf_range(0.2, 0.8), randf_range(Havoc.SHARD_STAYS.x, Havoc.SHARD_STAYS.y)), Vector3(low, randf_range(3.0, 13.0), 0.0)), from))
		shards.set_instance_color(next_s, col.darkened(randf_range(0.0, 0.55)))
		shards.set_instance_custom_data(next_s, Color(now, randf(), 0, 0))
		next_s = (next_s + 1) % most_shards


## Something that lights up what is around it. reach: how far, in metres. steady: a fire, which flickers instead of dying down.
## hue: only under water, where the light of living things has other colours (0 fire, 1 green, 2 blue, 3 a lamp).
func light(at: Vector3, reach: float, secs: float, steady := false, hue := 0) -> void:
	if lights.size() > (120 if Look.heavy() else 60):
		lights.pop_front()
	lights.append([at, reach, secs, secs, steady, hue])


## The four that matter most from here go to the shaders.
func show_lights(dt: float, eye: Vector3) -> void:
	var best := []
	for l: Array in lights.duplicate():
		l[2] -= dt
		if l[2] <= 0.0:
			lights.erase(l)
			continue
		var k: float = float(l[2]) / float(l[3])
		var reach: float = float(l[1]) * (minf(k * 4.0, 1.0) * randf_range(0.82, 1.0) if l[4] else sqrt(k))
		best.append([reach / (300.0 + eye.distance_to(l[0])), l[0], reach if not wet else floorf(reach) + 0.01 + 0.25 * float(l[5])])
	best.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in int(Look.of(Look.LIGHTS)):
		var v := Vector4.ZERO
		if i < best.size():
			var p: Vector3 = best[i][1]
			v = Vector4(p.x, p.y, p.z, best[i][2])
		RenderingServer.global_shader_parameter_set("fire_%d" % i, v)


static func anywhere() -> Vector3:
	return Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()


func boom(at: Vector3, size: float, vel := Vector3.ZERO) -> void:
	if size > 5.0:
		light(at + Vector3.UP * size * 0.3, size * 5.5, 0.45 + size * 0.012)
	puff(at, vel, size * 1.6, size * 2.6, 0.10, Color.WHITE, 5)
	puff(at, vel * 0.5, size, size * 4.6, 0.42, Color(1, 0.93, 0.75), 2)
	for i in 12:
		var d := anywhere()
		puff(at + d * size * 0.25, vel * 0.7 + d * size * randf_range(0.5, 2.0), size * 0.5, size * randf_range(0.9, 1.5), randf_range(0.5, 1.15), Color.WHITE, 1, size * 0.2, 2.6)
	for i in 8:
		var d := anywhere()
		puff(at + d * size * 0.4, vel * 0.3 + d * size * randf_range(0.4, 1.3), size * 0.5, size * randf_range(1.1, 1.9), randf_range(1.3, 2.6), Color(0.34, 0.31, 0.34), 0, size * 0.22, 1.7)
	sparks(at, 14, size * 5.0, vel)
	if Look.rich() and size > Look.BLAST_FROM:
		var big := size * float(Look.of(Look.BLAST))
		fireball(at, big, vel)
		streamers(at, big, vel)
		embers(at, int(big * 2.5), big * 1.4)


## The heart of a big blast: a ball of fire that rolls up into itself, turns to black smoke and leaves a cloud that hangs for a while.
func fireball(at: Vector3, size: float, vel: Vector3) -> void:
	light(at + Vector3.UP * size * 0.8, size * 11.0, 1.1 + size * 0.02)
	light(at + Vector3.UP * size * 0.5, size * 4.0, 3.5, true)
	for i in int(size * 2.2):
		var d := anywhere()
		d.y = absf(d.y) * 0.9 + 0.1
		var out := size * randf_range(0.7, 2.6)
		var t := randf() * 0.22
		_one(at + d * size * 0.35, vel * 0.3 + d * out + Vector3.UP * size * randf_range(0.2, 1.0), size * 0.30, size * randf_range(0.55, 1.05), randf_range(0.8, 2.1), Color.WHITE, 1, size * 0.32, 2.2, t)
	for i in int(size * 2.6):                         # the same places a moment later: what it burns to
		var d := anywhere()
		d.y = absf(d.y)
		var dark := randf_range(0.09, 0.22)
		_one(at + d * size * 0.6 + Vector3.UP * size * 0.4, vel * 0.2 + d * size * randf_range(0.5, 1.7) + Vector3.UP * size * randf_range(0.3, 1.1), size * 0.45, size * randf_range(1.0, 2.1), randf_range(3.0, 8.5), Color(dark * 1.05, dark, dark), 0, size * 0.16, 1.5, randf_range(0.10, 0.75))
	for i in 26:                                      # dust that runs out along the ground
		var a := i * TAU / 26.0 + randf() * 0.2
		var o := Vector3(cos(a), 0, sin(a))
		_one(at + o * size * 0.5, o * size * randf_range(2.2, 3.6) + Vector3.UP * size * 0.12, size * 0.25, size * randf_range(0.7, 1.25), randf_range(2.0, 4.5), Color(0.62, 0.56, 0.47).darkened(randf() * 0.25), 0, 1.0, 1.9, randf() * 0.1)


## Burning pieces fly out of a blast in arcs and draw smoke behind them. Every puff of the whole arc is written now and appears in its turn.
func streamers(at: Vector3, size: float, vel: Vector3) -> void:
	for i in randi_range(5, 9):
		var d := anywhere()
		d.y = absf(d.y) + 0.35
		var v := d.normalized() * size * randf_range(1.6, 3.6) + vel * 0.4
		var n := randi_range(14, 24)
		for k in n:
			var t := k * 0.055
			var p := at + v * t + Vector3.DOWN * 9.0 * t * t
			var s := size * 0.20 * (1.0 - 0.7 * k / n)
			_one(p, v * 0.05, s * 0.7, s * 2.6, randf_range(1.2, 2.4), Color(0.30, 0.27, 0.27), 0, 1.2, 1.4, t)
			if k < n * 0.6:
				_one(p, v * 0.12, s * 0.9, s * 0.5, 0.22, Color.WHITE, 1, 0.0, 1.0, t)


## Glowing specks that rise with the hot air.
func embers(at: Vector3, n: int, wide: float) -> void:
	for i in n:
		_one(at + anywhere() * wide * 0.5, anywhere() * wide * 0.5 + Vector3.UP * randf_range(4.0, 16.0), 0.45, 0.2, randf_range(1.5, 4.5), Color(1.0, randf_range(0.42, 0.72), 0.16), 3, randf_range(2.0, 7.0), 0.5, randf() * 0.5)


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
	for i in 9:                                       # and smoke that hangs over it for a while
		puff(at + Vector3(randf_range(-7, 7), 4.0 + i, randf_range(-7, 7)), Vector3(1.5, randf_range(8, 24), 0.8), 10.0, randf_range(26, 44), randf_range(5.5, 10.0), Color(0.17, 0.16, 0.18), 0, 4.5, 0.45)


func splash(at: Vector3, size: float) -> void:
	puff(at, Vector3.ZERO, size, size * 3.2, 0.7, Color(0.9, 0.97, 1.0), 2)
	for i in 10:
		var a := randf() * TAU
		puff(at, Vector3(cos(a), 0, sin(a)) * size * randf_range(0.3, 1.1) + Vector3.UP * size * randf_range(1.0, 3.4), size * 0.4, size * randf_range(0.6, 1.1), randf_range(0.6, 1.4), Color(0.95, 0.98, 1.0), 4, -size * 0.8, 1.3)


## Every round in the air: bullets, the gunship's shells (Seats.shells), and what glanced off (Seats.bounces).
func draw_tracers(shots: Array, shells: Array = [], bounces: Array = []) -> void:
	var n := 0
	for s: Array in shells:
		if n >= TRACERS:
			break
		var k: Dictionary = Seats.GUNS[s[2]]
		_streak(n, s[0], s[1], k.long, k.thick, [1.9, 3.4, 5.5][s[2]], (k.glow as Color) * float(s[5]))
		n += 1
	for s: Array in bounces:
		if n >= TRACERS:
			break
		_streak(n, s[0], s[1], 9.0, 0.35, 1.7, (Seats.GUNS[s[3]].glow as Color) * clampf(float(s[2]) * 1.6, 0.0, 1.0))
		n += 1
	for s: Shot in shots:
		if n >= TRACERS:
			break
		_streak(n, s.pos, s.vel, s.tall, s.fat, 1.2, s.col)
		n += 1
	tracers.visible_instance_count = n


func _streak(i: int, head: Vector3, vel: Vector3, long: float, thick: float, px: float, col: Color) -> void:
	tracers.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, Vector3.UP, vel.normalized() * -long), head))
	tracers.set_instance_color(i, col)
	tracers.set_instance_custom_data(i, Color(thick, px, 0, 0))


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


# ---------------------------------------------------------------- bombs, each kind its own way

## Dust running out over the ground.
func dust(at: Vector3, wide: float) -> void:
	var n := 18
	for i in n:
		var a := i * TAU / n + randf() * 0.2
		var o := Vector3(cos(a), 0, sin(a))
		puff(at + o * wide * 0.35 + Vector3.UP * 2.0, o * wide * randf_range(0.9, 1.5) + Vector3.UP * 3.0, 4.0, wide * randf_range(0.28, 0.46), randf_range(1.4, 2.6), Color(0.66, 0.59, 0.47), 0, 1.0, 1.7)


## A cluster bomb opens.
func pop(at: Vector3, vel: Vector3) -> void:
	puff(at, vel, 3.0, 13.0, 0.10, Color.WHITE, 5)
	puff(at, vel * 0.6, 4.0, 30.0, 0.4, Color(1, 0.95, 0.85), 2)
	for i in 9:
		puff(at, vel * 0.55 + anywhere() * 22.0, 2.0, 6.0, randf_range(0.7, 1.3), Color(0.85, 0.85, 0.86), 0, 0.0, 1.8)
	sparks(at, 12, 40.0, vel)


func pop_small(at: Vector3) -> void:
	puff(at + Vector3.UP * 2.0, Vector3.ZERO, 9.0, 15.0, 0.08, Color.WHITE, 5)
	puff(at + Vector3.UP, Vector3.ZERO, 4.0, 24.0, 0.34, Color(1, 0.93, 0.78), 2)
	for i in 4:
		var d := anywhere()
		d.y = absf(d.y)
		puff(at + Vector3.UP * 2.0, d * randf_range(8, 22), 3.0, randf_range(6, 10), randf_range(0.35, 0.7), Color.WHITE, 1, 4.0, 2.4)
	for i in 3:
		puff(at + Vector3.UP * 2.0, Vector3(randf_range(-9, 9), randf_range(16, 38), randf_range(-9, 9)), 1.8, randf_range(6, 11), randf_range(1.0, 1.9), Color(0.42, 0.37, 0.31), 0, -14.0, 0.9)
	sparks(at + Vector3.UP * 2.0, 7, 46.0)


## A fire bomb's flames catch in one more place.
func flare_up(at: Vector3) -> void:
	puff(at + Vector3.UP * 4.0, Vector3.ZERO, 12.0, 22.0, 0.10, Color(1.0, 0.85, 0.5), 5)
	for i in 5:
		puff(at + Vector3(randf_range(-6, 6), 3, randf_range(-6, 6)), Vector3(randf_range(-8, 8), randf_range(12, 30), randf_range(-8, 8)), 7.0, randf_range(13, 21), randf_range(0.7, 1.3), Color.WHITE, 1, 13.0, 1.6)
	for i in 2:
		puff(at + Vector3.UP * 9.0, Vector3(randf_range(-4, 4), randf_range(14, 24), randf_range(-4, 4)), 9.0, randf_range(24, 34), randf_range(2.6, 4.4), Color(0.10, 0.09, 0.10), 0, 9.0, 0.6)


func flame(at: Vector3, k: float) -> void:
	var o := Vector3(randf_range(-7, 7), 1.5, randf_range(-7, 7))
	puff(at + o, Vector3.UP * randf_range(9, 17) * k, 5.5 * k, randf_range(8, 13) * k, randf_range(0.55, 0.95), Color.WHITE, 1, 9.0, 1.0)
	if randf() < 0.35:
		puff(at + o + Vector3.UP * 11.0, Vector3(2.5, randf_range(11, 18), 1.0), 7.0 * k, randf_range(20, 32) * k, randf_range(2.6, 4.4), Color(0.11, 0.10, 0.11), 0, 8.0, 0.5)


## Something burns, quietly: one flame, and now and then smoke.
func burn(at: Vector3, size: float) -> void:
	if Look.rich():
		embers(at, 2, size * 2.0)
	puff(at + Vector3(randf_range(-1, 1) * size * 0.5, 0, randf_range(-1, 1) * size * 0.5), Vector3.UP * size * 1.7, size * 0.75, size * 1.25, randf_range(0.5, 0.8), Color.WHITE, 1, size, 1.0)
	if randf() < 0.55:
		puff(at + Vector3.UP * size * 1.6, Vector3(2.6, 6.0 + size * 1.3, 1.2) + anywhere() * 1.5, size * 0.9, size * randf_range(3.6, 5.2), randf_range(3.4, 5.2), Color(0.15, 0.14, 0.16), 0, 5.0, 0.5)


## A big fire's smoke: a column that climbs, leans with the wind and is seen for miles. One puff of it.
func column(at: Vector3, size: float) -> void:
	if Look.rich():
		embers(at + Vector3.UP * size, 5, size * 3.0)
	var o := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * size * 1.2
	var dark := randf_range(0.10, 0.19)
	puff(at + o + Vector3.UP * size, Vector3(4.6, randf_range(13.0, 19.0), 2.4) + anywhere() * 1.6, size * 1.6, size * randf_range(9.0, 13.0), randf_range(9.0, 14.0), Color(dark, dark * 0.95, dark * 0.97), 0, 3.0, 0.10)
	puff(at + o * 0.8, Vector3.UP * size * 2.2 + anywhere() * 2.0, size * 1.0, size * 2.0, randf_range(0.6, 1.0), Color.WHITE, 1, size * 1.2, 1.0)


## A bunker buster: nothing, then the ground stands up.
func deep(at: Vector3, roof: bool) -> void:
	puff(at + Vector3.UP * 3.0, Vector3.ZERO, 14.0, 30.0, 0.10, Color.WHITE, 5)
	puff(at + Vector3.UP * 2.0, Vector3.ZERO, 12.0, 120.0, 0.5, Color(1, 0.95, 0.86), 2)
	for i in 30:                                      # a tall, narrow fountain
		var a := randf() * TAU
		var out := randf_range(1, 13)
		var col := Color(0.44, 0.38, 0.31) if not roof else Color(0.50, 0.48, 0.45)
		puff(at + Vector3.UP * 2.0, Vector3(cos(a) * out, randf_range(45, 125), sin(a) * out), 3.5, randf_range(9, 19), randf_range(1.6, 3.4), col, 0, -30.0, 0.7)
	for i in 10:
		puff(at + Vector3.UP * randf_range(2, 16), anywhere() * 14.0 + Vector3.UP * 26.0, 7.0, randf_range(13, 20), randf_range(0.5, 1.0), Color.WHITE, 1, 6.0, 1.6)
	dust(at, 46.0)
	sparks(at + Vector3.UP * 3.0, 20, 110.0)


## The big one: a white flash, two rings, and a cloud with a stalk.
func giant(at: Vector3, wet: bool) -> void:
	puff(at + Vector3.UP * 30.0, Vector3.ZERO, 150.0, 330.0, 0.22, Color.WHITE, 5)
	puff(at + Vector3.UP * 6.0, Vector3.ZERO, 30.0, 560.0, 1.1, Color(1, 0.97, 0.9), 2)
	puff(at + Vector3.UP * 40.0, Vector3.ZERO, 20.0, 330.0, 0.8, Color(1, 0.90, 0.72), 2)
	var earth := Color(0.55, 0.49, 0.40) if not wet else Color(0.93, 0.97, 1.0)
	for i in 44:                                      # the wall of dust
		var a := i * TAU / 44.0
		var o := Vector3(cos(a), 0, sin(a))
		puff(at + o * 45.0 + Vector3.UP * 5.0, o * randf_range(120, 165) + Vector3.UP * 5.0, 14.0, randf_range(48, 74), randf_range(3.2, 5.4), earth, 0, 1.0, 0.95)
	for i in 34:                                      # fire in the middle
		var d := anywhere()
		d.y = absf(d.y)
		puff(at + d * 18.0 + Vector3.UP * 10.0, d * randf_range(24, 70) + Vector3.UP * 26.0, 22.0, randf_range(38, 62), randf_range(1.0, 2.3), Color.WHITE, 1, 16.0, 1.2)
	for i in 54:                                      # and the cap, rolling outwards (the stalk under it: stalk())
		var a := i * TAU / 54.0 * 5.0
		var o := Vector3(cos(a), 0, sin(a))
		var out := randf_range(4, 42)
		var up := randf_range(96, 122) - out * 0.35
		puff(at + o * 14.0 + Vector3.UP * 40.0, o * out + Vector3.UP * up, 30.0, randf_range(84, 124), randf_range(10.0, 15.0), Color(0.46, 0.40, 0.36), 0, 1.0, 0.45)
		if i % 2 == 0:
			puff(at + o * 10.0 + Vector3.UP * 42.0, o * out * 0.7 + Vector3.UP * up, 30.0, randf_range(60, 84), randf_range(2.6, 4.6), Color.WHITE, 1, 0.0, 0.47)
	sparks(at + Vector3.UP * 10.0, 50, 230.0)


## The stalk under that cloud grows for a few seconds. k: 0 at the start, 1 at the end.
func stalk(at: Vector3, k: float) -> void:
	for i in 2:
		var a := randf() * TAU
		puff(at + Vector3(cos(a) * 9.0, 6.0, sin(a) * 9.0), Vector3(cos(a) * -2.0, randf_range(74, 104) * (1.0 - 0.45 * k), sin(a) * -2.0), 20.0, randf_range(38, 56), randf_range(7.0, 10.0), Color(0.36, 0.32, 0.30), 0, 0.5, 0.45)
	if randf() < 0.6 * (1.0 - k):
		puff(at + Vector3(randf_range(-9, 9), 8.0, randf_range(-9, 9)), Vector3.UP * randf_range(60, 90), 18.0, randf_range(28, 40), randf_range(1.4, 2.4), Color.WHITE, 1, 0.0, 0.45)
	if randf() < 0.5:
		var b := randf() * TAU
		puff(at + Vector3(cos(b) * 60.0, 4.0, sin(b) * 60.0), Vector3(cos(b) * -26.0, 6.0, sin(b) * -26.0), 16.0, randf_range(34, 50), randf_range(3.0, 5.0), Color(0.55, 0.49, 0.40), 0, 2.0, 0.7)
