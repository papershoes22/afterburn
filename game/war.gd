class_name War
extends Node3D
## What makes a sortie feel like part of something bigger: flak that bursts around us, shells flashing beyond the horizon, smoke standing
## over places that burn somewhere else, searchlights at night. None of it can hurt. Also the picture's last touch (grade.gdshader).

var g: Game
var grade: ColorRect
var rings: Array = []             # shock waves: [place in the world, age, how strong]
var fires: Array = []             # smoke on the horizon: [place, size]
var beams: Array[MeshInstance3D] = []
var flak_t := 3.0
var far_t := 1.0
var smoke_t := 0.0
var ash_t := 0.0
var hot := false                  # is there a war here at all?


func _init(game: Stage) -> void:
	g = game as Game
	grade = ColorRect.new()
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://grade.gdshader")
	grade.material = m


## Called when a sortie begins. A dogfight over the sea stays as it was.
func begin() -> void:
	hot = g.sortie >= Sorties.STRIKES
	if not hot:
		return
	var n := 0
	for i in 60:                                      # other places burn too: smoke on land, three to seven kilometres off
		var a := randf() * TAU
		var p := g.middle + Vector3(cos(a), 0, sin(a)) * randf_range(2600.0, 6500.0)
		if World.land(p.x, p.z) > 6.0:
			p.y = World.floor_y(p.x, p.z)
			fires.append([p, randf_range(4.0, 8.0), randf()])
			n += 1
			if n >= 7:
				break
	if World.DAYS[g.world.day].night > 0.5:
		for i in 4:
			_searchlight(i)


func _searchlight(i: int) -> void:
	var b := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 34.0
	c.bottom_radius = 2.0
	c.height = 1500.0
	c.radial_segments = 10
	c.rings = 0
	c.cap_top = false
	c.cap_bottom = false
	b.mesh = c
	var m := ShaderMaterial.new()
	m.shader = preload("res://beam.gdshader")
	b.material_override = m
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(b)
	var a := i * TAU / 4.0 + 0.6
	var at := g.middle + Vector3(cos(a), 0, sin(a)) * 780.0
	at.y = World.floor_y(at.x, at.z) + 2.0
	b.set_meta("at", at)
	b.set_meta("seed", randf() * 10.0)
	beams.append(b)


## A big bang bends the picture for a moment.
func ring(at: Vector3, strong: float) -> void:
	rings.push_front([at, 0.0, strong])
	if rings.size() > 3:
		rings.pop_back()


func tick(dt: float) -> void:
	_picture(dt)
	_volcano(dt)
	if not hot or g.state in ["demo"]:
		return
	var p := g.player.position
	smoke_t -= dt
	if smoke_t <= 0.0:
		smoke_t = 0.22
		var f: Array = fires.pick_random() if not fires.is_empty() else []
		if not f.is_empty():
			g.fx.column(f[0], f[1])
	flak_t -= dt
	var close := p.distance_to(g.middle) < 2600.0 and g.state == "fly" and not g.player.wheels and p.y > 160.0
	if flak_t <= 0.0:
		flak_t = randf_range(0.25, 1.3)
		var guns := 0
		for f in g.foes:
			if f.side == 1 and f.alive() and f.type in ["flak", "crawler", "strider", "dock", "destroyer", "roof_gun", "gun_truck", "panzer"]:
				guns += 1
		if close and guns > 0 and randf() < g.veil.now * 1.2:         # (at a stealth plane most of them do not even shoot)
			var at := p + g.player.vel * randf_range(0.5, 2.6) + Fx.anywhere() * randf_range(60.0, 260.0)
			_burst(at)
	far_t -= dt
	if far_t <= 0.0:
		far_t = randf_range(0.3, 2.2)
		var a := randf() * TAU
		var q := g.middle + Vector3(cos(a), 0, sin(a)) * randf_range(3500.0, 7500.0)
		q.y = World.floor_y(q.x, q.z) + 6.0
		g.fx.puff(q, Vector3.ZERO, 60.0, 90.0, 0.14, Color(1.0, 0.85, 0.6), 5)
		g.fx.light(q + Vector3.UP * 20.0, 160.0, 0.25)
		if randf() < 0.4:
			Snd.at("boom%d" % randi_range(1, 3), q, g.cam, 9.0)
	for b in beams:
		var t: float = g.clock * 0.16 + float(b.get_meta("seed"))
		var way := Vector3(sin(t * 1.3) * 0.55, 1.0, cos(t) * 0.55).normalized()
		var side := way.cross(Vector3.FORWARD).normalized()
		b.transform = Transform3D(Basis(side, way, side.cross(way)), (b.get_meta("at") as Vector3) + way * 750.0)
		b.visible = not g.seats.thermal() and not g.strike.dark


## The jungle's volcano never sleeps: a column of smoke from its crater, and a glow under it at night.
func _volcano(dt: float) -> void:
	var b: Array = World.sites.volcano
	var at := World.near(Vector3(b[0], 512.0, b[1]), g.cam.position)
	if at.distance_squared_to(g.cam.position) > 8.0e7:
		return
	ash_t -= dt
	if ash_t > 0.0:
		return
	ash_t = 0.30
	g.fx.puff(at + Vector3(randf_range(-70, 70), 0, randf_range(-70, 70)), Vector3(randf_range(3, 9), randf_range(20, 32), randf_range(8, 18)), 26.0, randf_range(90, 150), randf_range(7.0, 11.0), Color(0.26, 0.23, 0.23), 0, 3.0, 0.5)
	if randf() < 0.3:
		g.fx.light(at + Vector3.UP * 10.0, 260.0, 1.2, true)


## A flak shell: a flash, a hard black puff that hangs there, sparks.
func _burst(at: Vector3) -> void:
	g.fx.puff(at, Vector3.ZERO, 7.0, 11.0, 0.07, Color(1.0, 0.9, 0.7), 5)
	g.fx.light(at, 46.0, 0.12)
	for i in 5:
		g.fx.puff(at + Fx.anywhere() * 2.5, Fx.anywhere() * 5.0, 3.0, randf_range(9.0, 14.0), randf_range(2.6, 4.6), Color(0.13, 0.12, 0.13), 0, -0.6, 0.8)
	g.fx.sparks(at, 5, 60.0)
	Snd.at("flak", at, g.cam, -3.0)
	var d := at.distance_to(g.player.position)
	if d < 130.0:
		g.shake = maxf(g.shake, 0.55 * (1.0 - d / 130.0) + 0.10)


func _picture(dt: float) -> void:
	var m := grade.material as ShaderMaterial
	var size := Vector2(g.cam.get_viewport().size) if g.cam.is_inside_tree() else Vector2(640, 400)
	m.set_shader_parameter("wide", size.x / maxf(size.y, 1.0))
	m.set_shader_parameter("grim", (1.0 if g.world.day == "ash" else 0.55) if hot else 0.0)
	if Look.rich():
		var s := g.world.sun()
		var q := Vector3.ZERO
		if World.DAYS[g.world.day].night < 0.5 and s.dot(-g.cam.global_basis.z) > 0.1:
			var at := g.cam.unproject_position(g.cam.position + s * 1000.0) / size
			var out := maxf(absf(at.x - 0.5), absf(at.y - 0.5))
			q = Vector3(at.x, at.y, 0.34 * clampf(1.6 - out * 1.6, 0.0, 1.0))
		m.set_shader_parameter("shaft", q)
	for i in 3:
		var v := Vector4.ZERO
		if i < rings.size():
			var r: Array = rings[i]
			r[1] = float(r[1]) + dt
			var far := g.cam.position.distance_to(r[0])
			if float(r[1]) < 1.1 and not g.cam.is_position_behind(r[0]):
				var q := g.cam.unproject_position(r[0]) / size
				var big := 340.0 * float(r[1]) / maxf(far * tan(deg_to_rad(g.cam.fov * 0.5)) * 2.0, 1.0)
				v = Vector4(q.x, q.y, big, 0.030 * float(r[2]) * (1.0 - float(r[1]) / 1.1) * clampf(700.0 / maxf(far, 100.0), 0.2, 1.5))
		m.set_shader_parameter("ring_%d" % i, v)
