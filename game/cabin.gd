class_name Cabin
extends Node
## The cockpit: the real thing around the pilot's head, drawn in its own small space on top of the world. The screens in the panel
## are drawn flat every frame (_map, _ball, _state ...) and shown where the modeller left room for them (data/cabins.json).

const S := Vector2i(84, 78)      # one screen, in its own pixels
const LED := Color(0.42, 1.0, 0.55)
const CYAN := Color(0.45, 0.86, 1.0)

static var plans := {}

var sv: SubViewport
var cam: Camera3D
var room: Node3D
var hud: Hud
var g: Game
var plan := {}
var big := false                  # a flight deck: a room with a roof
var yoke := false
var mats: Array[ShaderMaterial] = []
var hand: MeshInstance3D          # stick or yoke
var power: MeshInstance3D
var board: SubViewport            # everything the instruments show
var pages: Array[Control] = []
var map: ColorRect
var head := Vector2.ZERO          # where the pilot looks: right, up (radians)
var sway := Vector3.ZERO          # how the turns push the head about
var tick_t := 0.0
var loose: Array = []             # the pencil and the card: they float up when nothing weighs anything: [node, place, speed, turn, way]


func _init(game: Game, h: Hud) -> void:
	g = game
	hud = h


func _ready() -> void:
	if plans.is_empty():
		plans = JSON.parse_string(FileAccess.get_file_as_string("res://data/cabins.json"))
		plans.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/rotors_cabins.json")) as Dictionary)
		plans.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/flock_cabins.json")) as Dictionary)
		plans.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/abyss_cabins.json")) as Dictionary)
	plan = plans[g.plane.get("cabin", g.plane.id)]          # (the big rocket has none: nobody ever sees this one)
	sv = SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(sv)
	cam = Camera3D.new()
	cam.near = 0.03
	cam.far = 12.0
	sv.add_child(cam)
	cam.current = true
	room = Node3D.new()
	sv.add_child(room)
	_part("cab_" + str(g.plane.get("cabin", g.plane.id)))
	big = plan.get("deck", false)
	yoke = g.plane.id in ["albatross", "vulture8", "pelican", "ac130"]      # (a helicopter has a stick between the knees, and so has the OSPREY)
	hand = _part("cab_yoke" if yoke else "cab_stick")
	power = _part("cab_throttle")
	if g.plane.has("rocket"):
		for q: Array in [["cab_pencil", Vector3(0.10, -0.33, -0.36)], ["cab_card", Vector3(-0.10, -0.33, -0.34)]]:
			loose.append([_part(q[0]), q[1], Vector3.ZERO, Basis.from_euler(Vector3(1.4, 0.4, 0.2)), Fx.anywhere() * 0.25, q[1]])
	board = SubViewport.new()
	board.disable_3d = true
	board.transparent_bg = true
	board.size = Vector2i(500, S.y + 48)
	board.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	board.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(board)
	var draws := [_map, _state, _ball, _engines, _bombs] if not g.plane.has("rocket") else [_chambers, _ball]
	var own := g.kit.pages()
	for i in own.size():
		if own[i] != null:
			draws[i] = own[i]
	for i in (plan.screens as Array).size():
		var q: Array = plan.screens[i]
		var c := _page(Rect2(i * S.x, 0, S.x, S.y), draws[i])
		if draws[i] == _map:
			map = ColorRect.new()
			var m := ShaderMaterial.new()
			m.shader = preload("res://radar.gdshader")
			m.set_shader_parameter("world_map", World.world_tex)
			m.set_shader_parameter("size", Vector2(S))
			m.set_shader_parameter("reach", 2300.0)
			map.material = m
			map.size = S
			map.show_behind_parent = true
			c.add_child(map)
		_pane(Vector3(q[0], q[1], q[2]), Vector2(q[3], q[4]), Rect2(i * S.x, 0, S.x, S.y), 1.0)
	for i in (plan.dials as Array).size():
		var q: Array = plan.dials[i]
		var r := Rect2(i * 48, S.y, 48, 48)
		_page(r, _dial.bind(i))
		_pane(Vector3(q[0], q[1], q[2]), Vector2(q[3], q[3]) * 2.0, r, 0.0)
	if plan.has("pad"):
		var q: Array = plan.pad
		var r := Rect2(6 * 48, S.y, 38, 28)
		_page(r, _pad)
		_pane(Vector3(q[0], q[1], q[2]), Vector2(q[3], q[4]), r, 1.0)
	var lamps := Rect2(7 * 48, S.y, 162, 9)
	_page(lamps, _lamps)
	_pane(Vector3(0, float(plan.dash) - 0.0065, -0.5830), Vector2(0.2925, 0.0165), lamps, 0.0)
	for m in mats:
		m.set_shader_parameter("frame_a", Vector4(plan.wide, plan.bow, plan.top, plan.sill))
		m.set_shader_parameter("frame_b", Vector4(-float(plan.rear), plan.dash, plan.thick, 1.0 if big else 0.0))


func _part(what: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Models.mesh(what)
	var m := ShaderMaterial.new()
	m.shader = preload("res://cabin.gdshader")
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3.ONE * -3, Vector3.ONE * 6)
	room.add_child(mi)
	mats.append(m)
	return mi


func _page(r: Rect2, how: Callable) -> Control:
	var c := Control.new()
	c.position = r.position
	c.size = r.size
	c.clip_contents = true
	c.draw.connect(how.bind(c) if how.get_bound_arguments_count() == 0 else func() -> void: how.call(c))
	board.add_child(c)
	pages.append(c)
	return c


func _pane(at: Vector3, size: Vector2, r: Rect2, lines: float, lean := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.position = at
	mi.rotation.x = lean
	var m := ShaderMaterial.new()
	m.shader = preload("res://screen.gdshader")
	m.set_shader_parameter("picture", board.get_texture())
	m.set_shader_parameter("part", Vector4(r.position.x / board.size.x, r.position.y / board.size.y, r.size.x / board.size.x, r.size.y / board.size.y))
	m.set_shader_parameter("lines", lines)
	mi.material_override = m
	room.add_child(mi)


## k: 0 outside, 1 seated.
func tick(dt: float, k: float) -> void:
	var on := k > 0.0
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	board.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on:
		return
	var p := g.player
	head = g.head
	# the body is heavy: pulling presses it down, rolling swings it
	var press := Vector3(-p.rates.z * 0.006 - p.slip * 0.05, clampf((1.0 - p.gee) * 0.0045, -0.05, 0.03), clampf(p.thrust * 0.012 - (0.012 if p.brake else 0.0), -0.02, 0.02))
	sway = sway.lerp(press, 1.0 - exp(-7.0 * dt))
	var jolt := g.shake * g.shake * 0.006
	var lean := sin(clampf(g.head.x, -2.4, 2.4) * 0.5)           # looking back, he leans to that side
	cam.position = sway + Vector3(lean * 0.13 * absf(lean), 0.02 * absf(lean), -0.07 * absf(lean)) + Vector3(randf_range(-jolt, jolt), randf_range(-jolt, jolt), 0)
	cam.basis = g.head_turn()
	cam.fov = g.cam.fov
	room.position.y = -(1.0 - k) * 0.8
	var b := p.pose().inverse()
	var sun := b * g.world.sun()
	var lit := g.sun_here
	var d: Dictionary = World.DAYS[g.world.day]
	var dark := clampf(1.0 - (d.sun_col as Color).get_luminance() * 1.6 * lit, 0.0, 1.0)
	var s := p.steer
	if yoke:
		hand.transform = Transform3D(Basis(Vector3.BACK, -s.x * 0.85), Vector3(0, -0.46, -0.50 + s.y * 0.06))
	else:
		hand.transform = Transform3D(Basis(Vector3.RIGHT, s.y * 0.20) * Basis(Vector3.BACK, -s.x * 0.24), Vector3(0.0, -0.80, -0.335))
	var push := clampf(p.lever / 1.1 if p.by_lever else p.thrust, 0.0, 1.0)
	power.transform = Transform3D(Basis(), Vector3(-float(plan.wide) + 0.085, -0.50, -0.10 - push * 0.20))
	for i in mats.size():
		var m := mats[i]
		m.set_shader_parameter("sun", sun)
		m.set_shader_parameter("up", b * Vector3.UP)
		m.set_shader_parameter("shade", lit * (1.0 - g.mist * 0.8))
		m.set_shader_parameter("mist", g.mist)
		m.set_shader_parameter("lamp", 0.55 * dark if g.world.day == "night" else 0.10 * dark)
	_float_about(dt)
	mats[1].set_shader_parameter("place", Projection(hand.transform))
	mats[2].set_shader_parameter("place", Projection(power.transform))
	if g.hull < float(g.plane.hull) * 0.25 and fmod(g.clock, 0.7) < 0.35:
		mats[0].set_shader_parameter("lamp", 0.5)
		mats[0].set_shader_parameter("lamp_col", Vector3(1.0, 0.12, 0.06))
	else:
		mats[0].set_shader_parameter("lamp_col", Vector3(0.35, 0.60, 0.50))
	if g.xplane.fire > 0.03:                           # the fire outside shines in
		var fire := g.xplane.fire * (0.7 + 0.3 * sin(tick_t * 31.0) * sin(tick_t * 17.0))
		for m in mats:
			m.set_shader_parameter("lamp", maxf(0.55 * fire, 0.10 * dark))
			m.set_shader_parameter("lamp_col", Vector3(1.0, 0.42, 0.14))
	if map:
		var mm := map.material as ShaderMaterial
		mm.set_shader_parameter("at", Vector2(p.position.x, p.position.z))
		var r := p.frame.x if p.frame.y.y > 0.0 else -p.frame.x
		mm.set_shader_parameter("right", Vector2(r.x, r.z).normalized())
	tick_t += dt
	for c in pages:
		c.queue_redraw()


## Things that lie about in the cockpit: with no weight they rise and wander, and they come down again when the pull is back.
func _float_about(dt: float) -> void:
	for i in loose.size():
		var q: Array = loose[i]
		var at: Vector3 = q[1]
		var v: Vector3 = q[2]
		var gee := g.player.gee
		if absf(gee) < 0.16 and not g.xplane.held and g.xplane.since > 3.0:
			v += Vector3(sin(tick_t * 0.31 + i * 2.0) * 0.012, 0.016 if at.y < -0.14 else -0.010, sin(tick_t * 0.23 + i) * 0.008) * dt
			v -= Vector3(g.player.rates.y, g.player.rates.x, 0) * 0.02 * dt      # the plane turns, they do not
			for a in 3:                               # the walls are soft
				var lo: float = [-0.20, -0.34, -0.44][a]
				var hi: float = [0.20, 0.06, -0.26][a]
				if at[a] < lo and v[a] < 0.0 or at[a] > hi and v[a] > 0.0:
					v[a] = -v[a] * 0.5
			q[3] = ((q[3] as Basis) * Basis((q[4] as Vector3).normalized(), (q[4] as Vector3).length() * dt)).orthonormalized()
		else:
			v = (((q[5] as Vector3) - at) * 5.0).limit_length(0.9 * maxf(absf(gee), 0.3))
			q[3] = (q[3] as Basis).slerp(Basis.from_euler(Vector3(1.4, 0.4 + i, 0.2)), 1.0 - exp(-3.0 * dt)).orthonormalized()
		q[1] = at + v * dt
		q[2] = v
		var n: MeshInstance3D = q[0]
		n.transform = Transform3D(q[3] as Basis, q[1] as Vector3)
		(n.material_override as ShaderMaterial).set_shader_parameter("place", Projection(n.transform))


# ---------------------------------------------------------------- what the screens show

func _back(c: Control, title: String) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.015, 0.05, 0.045))
	c.draw_rect(Rect2(0, 0, c.size.x, 9), Color(0.03, 0.16, 0.12))
	Pix.text(c, Vector2(3, 1), title, LED, 1, 0, false)


func _map(c: Control) -> void:
	hud.blips(c, Vector2(S) * 0.5, Vector2(S), 2300.0)
	Pix.text(c, Vector2(3, 2), "%03d" % int(fposmod(rad_to_deg(atan2(g.player.ahead().x, -g.player.ahead().z)), 360.0)), LED, 1, 0, false)
	if g.goal_of == "home" or g.player.gear_out:
		Pix.text(c, Vector2(3, S.y - 10), "HOME %.1f" % (Vector2(g.field.x - g.player.position.x, g.field.z - g.player.position.z).length() / 1000.0), CYAN, 1, 0, false)


func _state(c: Control) -> void:
	_back(c, Bomb.KINDS[g.kind].one if g.arm == "bomb" else g.kit.first_arm())
	var share: float = g.hull / float(g.plane.hull)
	var col := Color(0.18, 0.78, 0.42) if share > 0.6 else (Pix.GOLD if share > 0.3 else Pix.RED)
	# our own shape from above
	var o := Vector2(24, 42)
	var z: float = 27.0 / maxf(g.plane.nose, (g.plane.tips as Vector3).x)
	var w: Vector3 = g.plane.tips
	var pts := PackedVector2Array()
	if g.plane.has("rotors"):
		_from_above(c, o, z, col)
		_stores_left(c, share, col)
		return
	var half := [Vector2(0.15, -g.plane.nose), Vector2(1.0, -g.plane.nose * 0.55), Vector2(1.3, -g.plane.nose * 0.22), Vector2(w.x, w.z - 1.4), Vector2(w.x, w.z + 0.4), Vector2(1.7, w.z * 0.75 + 0.6), Vector2(1.5, g.plane.tail * 0.72), Vector2(w.x * 0.40, g.plane.tail * 0.98), Vector2(0.9, g.plane.tail)]
	for q: Vector2 in half:
		pts.append(o + q * z)
	half.reverse()
	for q: Vector2 in half:
		pts.append(o + Vector2(-q.x, q.y) * z)
	c.draw_colored_polygon(pts, Color(col, 0.35))
	pts.append(pts[0])
	c.draw_polyline(pts, col, 1.0)
	Pix.text(c, Vector2(4, 69), "%d%%" % int(ceilf(share * 100.0)), col, 1, 0, false)
	var x := 49.0
	for i in int(g.plane.rack):
		var full := clampf(g.rack - i, 0.0, 1.0)
		var q := Vector2(x + i * 6, 12)
		c.draw_rect(Rect2(q, Vector2(4, 16)), Color(0.05, 0.20, 0.14))
		c.draw_rect(Rect2(q + Vector2(0, roundf(16.0 * (1.0 - full))), Vector2(4, roundf(16.0 * full))), LED if full >= 1.0 else Color(0.2, 0.55, 0.32))
	var left: int = g.load_now.get(g.kind, 0) if g.arm == "bomb" else g.bombs
	if not (g.plane.has("laser") or g.plane.has("egg")):
		Pix.text(c, Vector2(x, 31), "B %d" % left, LED if left > 0 else Pix.RED, 1, 0, false)
	if not g.plane.gun.has("none"):
		Pix.text(c, Vector2(x, 42), "GUN", LED, 1, 0, false)
		c.draw_rect(Rect2(x, 52, 32, 4), Color(0.05, 0.20, 0.14))
		c.draw_rect(Rect2(x, 52, roundf(32.0 * g.heat), 4), Pix.RED if g.jammed else Pix.FIRE)
	var most := maxi(int(g.data.get("jets", 3)), 3)   # (up to five, from an island with bigger hangars)
	for i in most:
		c.draw_rect(Rect2(x + i * (9 if most == 3 else 6), 62, 6 if most == 3 else 4, 9), Pix.FIRE if i < g.jets else Color(0.05, 0.20, 0.14))


## A helicopter from above, with its blades going round.
func _from_above(c: Control, o: Vector2, z: float, col: Color) -> void:
	var w: float = (g.plane.tips as Vector3).x
	var body := [Vector2(0.2, -g.plane.nose), Vector2(0.75, -g.plane.nose * 0.7), Vector2(0.95, -1.0), Vector2(0.8, 1.8), Vector2(0.28, 3.4), Vector2(0.18, g.plane.tail - 1.0), Vector2(1.6, g.plane.tail - 0.9), Vector2(1.6, g.plane.tail)]
	var pts := PackedVector2Array()
	for q: Vector2 in body:
		pts.append(o + q * z)
	body.reverse()
	for q: Vector2 in body:
		pts.append(o + Vector2(-q.x, q.y) * z)
	c.draw_colored_polygon(pts, Color(col, 0.45))
	for i in 2 if g.plane.id == "cobra" else 4:
		var e := Vector2.from_angle(tick_t * 9.0 + i * (PI if g.plane.id == "cobra" else PI * 0.5)) * w * z * 0.95
		c.draw_line(o, o + e, Color(col, 0.8), 1.0)
	c.draw_arc(o, w * z * 0.95, 0.0, TAU, 26, Color(col, 0.35), 1.0)


func _stores_left(c: Control, share: float, col: Color) -> void:
	Pix.text(c, Vector2(4, 69), "%d%%" % int(ceilf(share * 100.0)), col, 1, 0, false)
	var x := 49.0
	for i in int(g.plane.rack):
		var full := clampf(g.rack - i, 0.0, 1.0)
		var q := Vector2(x + (i % 4) * 8, 12 + (i / 4) * 13)
		c.draw_rect(Rect2(q, Vector2(5, 11)), Color(0.05, 0.20, 0.14))
		c.draw_rect(Rect2(q + Vector2(0, roundf(11.0 * (1.0 - full))), Vector2(5, roundf(11.0 * full))), LED if full >= 1.0 else Color(0.2, 0.55, 0.32))
	Pix.text(c, Vector2(x, 40), "R %d" % g.pods.left(), LED if g.pods.left() > 0 else Pix.RED, 1, 0, false)
	Pix.text(c, Vector2(x, 51), "HOLD" if g.crew.hold else "GUN", Pix.RED if g.crew.hold else (Pix.FIRE if g.crew.busy() else LED), 1, 0, false)
	for i in 3:
		c.draw_rect(Rect2(x + i * 9, 64, 6, 8), Pix.FIRE if i < g.jets else Color(0.05, 0.20, 0.14))


func _ball(c: Control) -> void:
	var o := Vector2(S) * 0.5
	var p := g.player
	var roll := p.roll_now() + atan2(p.frame.x.y, p.frame.y.y)
	var pitch := asin(clampf(p.ahead().y, -1, 1))
	var ax := Vector2.from_angle(roll)
	var ay := Vector2(-ax.y, ax.x)
	var mid := o + ay * pitch * 54.0
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.18, 0.46, 0.80))
	c.draw_colored_polygon(PackedVector2Array([mid - ax * 200, mid + ax * 200, mid + ax * 200 + ay * 300, mid - ax * 200 + ay * 300]), Color(0.42, 0.26, 0.12))
	c.draw_line(mid - ax * 200, mid + ax * 200, Color.WHITE, 1.0)
	for i in range(-8, 9):
		if i != 0:
			var q := mid - ay * i * deg_to_rad(10.0) * 54.0
			if absf(q.x - o.x) < 60 and absf(q.y - o.y) < 60:
				var l := 16.0 if i % 3 == 0 else 8.0
				c.draw_line(q - ax * l, q + ax * l, Color(1, 1, 1, 0.8), 1.0)
	c.draw_rect(Rect2(o + Vector2(-26, -1), Vector2(16, 2)), Pix.GOLD)
	c.draw_rect(Rect2(o + Vector2(10, -1), Vector2(16, 2)), Pix.GOLD)
	c.draw_rect(Rect2(o - Vector2(1, 1), Vector2(3, 3)), Pix.GOLD)
	c.draw_rect(Rect2(0, 0, c.size.x, 10), Color(0, 0, 0, 0.55))
	Pix.text(c, Vector2(3, 1), "%d MPH" % Pix.mph(p.speed), Color.WHITE, 1, 0, false)
	c.draw_rect(Rect2(0, S.y - 10, c.size.x, 10), Color(0, 0, 0, 0.55))      # (both in one line have no room with their units)
	Pix.text(c, Vector2(S.x - 3, S.y - 9), "%d M" % int(p.position.y), Color.WHITE, 1, 2, false)


func _engines(c: Control) -> void:
	_back(c, "ENGINES")
	var n := maxi((g.plane.flames as Array).size(), 4) if not g.plane.has("pods") else 2
	var wide := 13.0 if n <= 4 else 7.0
	for i in n:
		var x := roundf(6.0 + i * 76.0 / n)
		var v := clampf(g.player.thrust + 0.012 * sin(tick_t * 7.0 + i * 2.0), 0.0, 1.0)
		c.draw_rect(Rect2(x, 14, wide, 48), Color(0.05, 0.20, 0.14))
		c.draw_rect(Rect2(x, 14 + 48.0 * (1.0 - v), wide, 48.0 * v), Pix.FIRE if v > 0.85 else LED)
		if n <= 4:
			Pix.text(c, Vector2(x + 7, 66), str(int(v * 100.0)), LED, 1, 1, false)
	if n > 4:
		Pix.text(c, Vector2(42, 66), "ALL %d: %d" % [n, int(g.player.thrust * 100.0)], LED, 1, 1, false)


## The rocket: which of the four chambers burn, the fuel, the gas for the small jets, how hot the skin is.
func _chambers(c: Control) -> void:
	_back(c, "ROCKET")
	var p := g.player
	for i in 4:
		var on := i < p.lit
		var q := Vector2(16 + (i % 2) * 20, 13 + (i / 2) * 14)
		c.draw_rect(Rect2(q, Vector2(16, 11)), Color(0.05, 0.20, 0.14))
		if on:
			c.draw_rect(Rect2(q + Vector2(2, 2), Vector2(12, 7)), Pix.FIRE if fmod(tick_t * 9.0 + i, 1.0) < 0.7 else Pix.GOLD)
	var rows := [["FUEL", p.fuel, LED if p.fuel > 0.15 else Pix.RED], ["GAS", p.gas, CYAN if p.gas > 0.2 else Pix.RED], ["SKIN", g.xplane.skin / 800.0, Pix.RED if g.xplane.skin > XPlane.HOT * 0.85 else Pix.GOLD]]
	for i in rows.size():
		var y := 43.0 + i * 11.0
		Pix.text(c, Vector2(3, y), rows[i][0], Pix.DIM, 1, 0, false)
		c.draw_rect(Rect2(30, y + 1, 50, 5), Color(0.05, 0.20, 0.14))
		c.draw_rect(Rect2(30, y + 1, roundf(50.0 * clampf(rows[i][1], 0.0, 1.0)), 5), rows[i][2])


func _bombs(c: Control) -> void:
	_back(c, "BOMB BAY")
	var i := 0
	var all := Planes.bombs(g.plane)
	var row := 12 if all <= 24 else (18 if all <= 36 else 20)           # many bombs: smaller, in more rows
	var tall := 17.0 if all <= 24 else (17.0 if all <= 36 else 12.0)
	var wide := 4.0 if all <= 24 else 3.0
	for k: String in g.plane.load:                    # each kind in its own colour, the one in hand framed
		for n in int(g.plane.load[k]):
			var q := Vector2(4 + (i % row) * (79.0 / row), 14 + (i / row) * (tall + (8.0 if all <= 24 else 5.0))).round()
			if k == g.kind and g.arm == "bomb":
				c.draw_rect(Rect2(q + Vector2(0, tall + 2.0), Vector2(wide, 1)), Color.WHITE)
			c.draw_rect(Rect2(q, Vector2(wide, tall)), (Bomb.KINDS[k].col as Color) if n < int(g.load_now[k]) else Color(0.05, 0.20, 0.14))
			i += 1
	var open := g.player.doors > 0.5 if g.veil.hides() else g.arm == "bomb"
	Pix.text(c, Vector2(42, 67), "OPEN" if open else "SHUT", Pix.GOLD if open else LED, 1, 1, false)


func _dial(c: Control, which: int) -> void:
	var o := Vector2(24, 24)
	var p := g.player
	c.draw_circle(o, 23.5, Color(0.02, 0.02, 0.025))
	var quick := g.plane.has("looks")                 # (Mach 3 has to fit on its dials)
	var name_of: String = ["MPH", "KM", "MACH", "G", "M/S", "THR" if not p.rocket else "SKIN"][which]
	if g.plane.has("rotors"):                         # slow and low: its dials end sooner
		name_of = ["MPH", "M UP", "PITCH", "G", "M/S", "BLADE"][which]
	var most: Array = [6000.0, 150000.0, 6.0, 3000.0] if p.rocket else ([4000.0, 32000.0, 4.0, 500.0] if quick else [2600.0, 24000.0, 3.0, 500.0])
	var share: float = clampf([p.speed * 3.6 / most[0], p.position.y / most[1], p.mach / most[2], (p.gee + 4.0) / 20.0, 0.5 + p.vel.y / most[3], p.thrust if not p.rocket else g.xplane.skin / 800.0][which], 0.0, 1.0)
	if g.plane.has("rotors"):
		share = clampf([p.speed * 3.6 / 400.0, p.low / 500.0, p.thrust, (p.gee + 1.0) / 5.0, 0.5 + p.vel.y / 40.0, p.spun * 0.86][which], 0.0, 1.0)
	for t in 11:
		var a := deg_to_rad(-225.0 + 27.0 * t)
		var e := Vector2.from_angle(a)
		var hot := which == 2 and t in [3, 4] or which == 3 and t > 8
		c.draw_line(o + e * (17.0 if t % 2 == 0 else 19.0), o + e * 22.0, Pix.FIRE if hot else Pix.PAPER, 1.0)
	Pix.text(c, Vector2(24, 31), name_of, Pix.DIM, 1, 1, false)
	var e2 := Vector2.from_angle(deg_to_rad(-225.0 + 270.0 * share))
	c.draw_line(o - e2 * 5.0, o + e2 * 17.0, Pix.FIRE, 2.0)
	c.draw_circle(o, 2.5, Pix.PAPER)


func _pad(c: Control) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.02, 0.10, 0.06))
	Pix.text(c, Vector2(19, 4), "%.2f" % g.player.mach, LED, 1, 1, false)
	Pix.text(c, Vector2(19, 16), "%.1fG" % g.player.gee, LED, 1, 1, false)


func _lamps(c: Control) -> void:
	var p := g.player
	var on := fmod(tick_t, 0.36) < 0.22
	var share: float = g.hull / float(g.plane.hull)
	var rows := [["MSL", g.rockets_at_me() > 0 and on, Pix.RED], ["PULL", g.pull_up and on, Pix.RED], ["STALL", p.stalled and not p.wheels and on, Pix.RED], ["FIRE", share < 0.45, Pix.RED],
		["HOT", g.jammed, Pix.FIRE], ["FLAP", p.flap > 0.02, Pix.GREEN], ["GEAR", p.gear_out, Pix.GREEN if p.gear > 0.98 else Pix.GOLD], ["AB", p.boost, Pix.FIRE], ["LOCK", g.lock >= 1.0, Pix.GREEN]]
	for i in rows.size():
		var r := Rect2(i * 18, 0, 17, 9)
		c.draw_rect(r, (rows[i][2] as Color) if rows[i][1] else Color(0.10, 0.09, 0.08))
		c.draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(11, 1)), Color(0, 0, 0, 0.7))
		c.draw_rect(Rect2(r.position + Vector2(3, 5), Vector2(8, 1)), Color(0, 0, 0, 0.7))
