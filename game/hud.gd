class_name Hud
extends Control
## Everything flat: the cockpit with its live instruments, the sights, the markers, the radio.

const GLASSY := Color(0.50, 1.0, 0.62, 1.0)

var g: Game
var glass: Control                # drawn on the world's own picture: rain, cloud, scratches
var map: ColorRect
var scope: ColorRect              # the bomb sight's eyepiece
var front: Control
var k := 0.0
var typed := 0.0
var jet_icon: PackedVector2Array
var cracks: Array = []
var drops: Array = []
var seen := 0.0
var across := Callable()          # from the world's picture to ours (main.gd)
var faces := {}                    # kept here: a picture only draws while somebody holds on to it


func _init(game: Game) -> void:
	g = game
	glass = Control.new()
	glass.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	glass.mouse_filter = MOUSE_FILTER_IGNORE
	glass.draw.connect(_glass)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	map = ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://radar.gdshader")
	m.set_shader_parameter("world_map", World.world_tex)
	map.material = m
	scope = ColorRect.new()
	scope.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	scope.mouse_filter = MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://scope.gdshader")
	scope.material = sm
	add_child(scope)
	add_child(map)
	front = _layer()
	front.draw.connect(_front)
	for i in 9:
		var a := randf() * TAU
		var p := Vector2(randf_range(-0.55, 0.55), randf_range(-0.40, 0.10))
		var pts := [p]
		for j in randi_range(3, 7):
			a += randf_range(-0.6, 0.6)
			p += Vector2.from_angle(a) * randf_range(0.03, 0.09)
			pts.append(p)
		cracks.append(pts)


func _layer() -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func tick(dt: float) -> void:
	seen += dt
	k = g.seated()
	var h := size.y
	var tube := g.kit.tube
	map.visible = g.state == "fly" and k <= 0.0 and not g.strike.watching and not g.shell_eye().on
	if g.by_itself() or tube and g.spy.on:
		map.visible = false
	if g.seats.at == "guns":                          # his guns are listed there
		map.visible = false
	var open := maxf(g.scoped(), tube.iris() if tube else 0.0)
	scope.visible = open > 0.0
	(scope.material as ShaderMaterial).set_shader_parameter("on", open)
	(scope.material as ShaderMaterial).set_shader_parameter("size", size)
	map.size = Vector2(66, 44)
	map.position = Vector2(7, h - 51)
	var m := map.material as ShaderMaterial
	m.set_shader_parameter("size", map.size)
	m.set_shader_parameter("at", Vector2(g.player.position.x, g.player.position.z))
	var r := g.player.frame.x if g.player.frame.y.y > 0.0 else -g.player.frame.x
	if g.view == "top":
		r = Vector3.RIGHT
	m.set_shader_parameter("right", Vector2(r.x, r.z).normalized())
	m.set_shader_parameter("reach", g.kit.reach() if not g.ship.aboard() else 5200.0)
	if not g.saying.is_empty():
		typed = minf(g.said_t / maxf(g.saying.long * 0.85, 0.1), 1.0)
	glass.queue_redraw()
	front.queue_redraw()


## Where something is on the screen. z < 0 = behind us.
func _see(p: Vector3) -> Vector3:
	var behind := g.cam.is_position_behind(p)
	var q: Vector2 = across.call(g.cam.unproject_position(p))
	return Vector3(q.x, q.y, -1.0 if behind else 1.0)


# ---------------------------------------------------------------- on the world's picture: the air and the glass

func _glass() -> void:
	var c := glass
	var w := glass.size.x
	var h := glass.size.y
	if g.mist > 0.02:                                 # wisps of cloud rushing by
		var rng := RandomNumberGenerator.new()
		rng.seed = int(seen * 30.0)
		for i in 22:
			var a := rng.randf() * TAU
			var r := rng.randf_range(0.12, 0.8) * w * 0.6
			var p := Vector2(w * 0.5, h * 0.45) + Vector2.from_angle(a) * r
			Pix.line(c, p, p + Vector2.from_angle(a) * r * 0.30, Color(1, 1, 1, 0.20 * g.mist))
	if g.seats.gunning():
		if g.seats.dome() or g.ship.aboard():
			_weather(c, w, h)
		return
	if g.state in ["fly", "eject", "chute", "pickup", "crash"] and g.player.position.y < 3000.0:
		_weather(c, w, h)
	if g.player.boost and g.state == "fly" and g.view != "top" and not g.player.wheels and not g.spy.on:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(seen * 24.0)
		var strong := 0.16 + 0.22 * smoothstep(0.7, 1.4, g.player.mach)
		for i in 14:
			var a := rng.randf() * TAU
			var p := Vector2(w * 0.5, h * 0.45) + Vector2(cos(a) * w * 0.62, sin(a) * h * 0.62) * rng.randf_range(0.72, 1.0)
			Pix.line(c, p, p + (p - Vector2(w * 0.5, h * 0.45)) * rng.randf_range(0.06, 0.2), Color(1, 1, 1, strong))
	_flare(c, w, h)
	if g.kit is Diver:                                # (what runs down it when he has just come up)
		(g.kit as Diver).on_the_glass(c, w, h)
	if g.xplane.fire > 0.03 and k > 0.5:
		_fire(c, w, h, g.xplane.fire)
	if k > 0.5:
		_canopy(c, w, h)


## Coming back from space, seen from the seat: the air burns under the nose and runs up over the glass in streaks.
func _fire(c: Control, w: float, h: float, strong: float) -> void:
	var from := _see_glass(g.player.vel)
	for i in 7:                                       # the glow, from below
		var a := strong * (0.17 + 0.05 * sin(seen * 27.0 + i * 1.3))
		c.draw_rect(Rect2(0, h * (0.30 + i * 0.10), w, h), Color(1.0, 0.34 + 0.05 * i, 0.10, a))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(seen * 26.0)
	for i in int(130.0 * strong) + 20:
		var p := Vector2(rng.randf_range(-0.1, 1.1) * w, rng.randf_range(-0.1, 1.05) * h)
		var way := (p - from).normalized()
		var hot := rng.randf()
		Pix.line(c, p, p + way * rng.randf_range(14.0, 80.0), Color(1.0, 0.45 + 0.45 * hot, 0.15 + 0.4 * hot, minf(strong * rng.randf_range(0.6, 1.6), 1.0)))


## Where on the world's picture we are flying to (it may lie far outside).
func _see_glass(v: Vector3) -> Vector2:
	var l := g.cam.global_basis.inverse() * v.normalized()
	var per := glass.size.y * 0.5 / tan(deg_to_rad(g.cam.fov * 0.5))
	var z := maxf(-l.z, 0.12)
	return Vector2(glass.size.x * 0.5 + l.x / z * per, glass.size.y * 0.5 - l.y / z * per)


## The sun in the lens, when nothing stands before it.
func _flare(c: Control, w: float, h: float) -> void:
	if g.world.day in ["storm", "night", "burning", "ash", "whiteout", "rain", "mist", "sand", "monsoon"] or g.state == "demo":
		return
	var s := g.world.sun()
	var far := g.cam.position + s * 9000.0
	if g.cam.is_position_behind(far):
		return
	var p := g.cam.unproject_position(far)
	var on := g.world.sun_at(g.cam.position)
	var off := maxf(absf(p.x - w * 0.5) / (w * 0.5), absf(p.y - h * 0.5) / (h * 0.5))
	var a := on * (1.0 - smoothstep(0.85, 1.15, off)) * 0.6
	if a <= 0.01:
		return
	var mid := Vector2(w, h) * 0.5
	var col: Color = World.DAYS[g.world.day].sun_col
	for q: Array in [[0.55, 9.0, 0.10], [0.30, 5.0, 0.13], [-0.28, 14.0, 0.07], [-0.55, 7.0, 0.12], [-0.95, 24.0, 0.05]]:
		c.draw_circle(mid + (p - mid) * float(q[0]), float(q[1]) * h / 400.0, Color(col, a * float(q[2])))


func _weather(c: Control, w: float, h: float) -> void:
	var d: Dictionary = World.DAYS[g.world.day]
	if d.has("rain"):
		_rain(c, w, h)
	elif d.has("snow"):
		_snow(c, w, h)


## Flakes that rush past: the faster we fly, the longer their streaks.
func _snow(c: Control, w: float, h: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(seen * 40.0)
	var fast := clampf(g.player.speed / 200.0, 0.15, 1.6)
	var lean := clampf(-g.player.steer.x * 6.0, -6.0, 6.0)
	for i in 110:
		var p := Vector2(rng.randf() * w, rng.randf() * h)
		var away := (p - Vector2(w * 0.5, h * 0.42)) * 0.055 * fast
		Pix.line(c, p, p + away + Vector2(lean, 1.0), Color(0.97, 0.98, 1.0, 0.18 + 0.30 * rng.randf()))


func _rain(c: Control, w: float, h: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(seen * 40.0)
	var lean := clampf(-g.player.steer.x * 7.0, -7.0, 7.0)
	for i in 70:
		var p := Vector2(rng.randf() * w, rng.randf() * h)
		var away := (p - Vector2(w * 0.5, h * 0.40)) * 0.07
		Pix.line(c, p, p + away + Vector2(lean, 7.0), Color(0.80, 0.88, 1.0, 0.24))
	if k > 0.5:                                       # beads run up the canopy
		while drops.size() < 70:
			drops.append([Vector2(randf() * w, randf() * h), randf_range(12, 60)])
		for d: Array in drops:
			d[0] += Vector2((d[0].x - w * 0.5) * 0.012, -d[1] * 0.016)
			if d[0].y < 0.0 or d[0].x < 0.0 or d[0].x > w:
				d[0] = Vector2(randf() * w, h * randf_range(0.3, 0.9))
			c.draw_rect(Rect2((d[0] as Vector2).round(), Vector2(1 + int(d[1] > 44.0), 2 + int(d[1] > 30.0))), Color(0.86, 0.93, 1.0, 0.55))


func _canopy(c: Control, w: float, h: float) -> void:
	# light sliding over the glass as we turn or look about
	var turn := g.player.roll_now() * 60.0 + g.player.frame.get_euler().y * 90.0 + g.head.x * w * 0.6
	var a := 0.045 * (1.0 if not g.world.day in ["night", "burning"] else 0.4) * (0.4 + 0.6 * g.sun_here)
	for i in 3:
		var x := fposmod(turn + i * 0.35 * w, w * 1.4) - w * 0.2
		var t := w * (0.03 + i * 0.025)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + t, 0), Vector2(x + t - w * 0.16, h * 0.9), Vector2(x - w * 0.16, h * 0.9)]), Color(1, 1, 1, a))
	var per := h * 0.5 / tan(deg_to_rad(g.cam.fov * 0.5))
	var o := Vector2(w * 0.5 - tan(clampf(g.head.x, -1.3, 1.3)) * per, h * 0.5 + tan(clampf(g.head.y, -1.2, 1.2)) * per)
	var broken := int(clampf((0.6 - g.hull / float(g.plane.hull)) * 15.0, 0.0, 9.0))
	for i in broken:
		var pts: Array = cracks[i]
		for j in pts.size() - 1:
			Pix.line(c, o + (pts[j] as Vector2) * per, o + (pts[j + 1] as Vector2) * per, Color(1, 1, 1, 0.55))


# ---------------------------------------------------------------- the green light on the glass before the pilot

func _sights(c: Control) -> void:
	var p := g.player
	var eye := g.cam.position
	var b := p.pose()
	var n := _see(eye + b * Vector3(0, 0, -3000))
	if n.z < 0.0 or n.x < -60.0 or n.x > size.x + 60.0 or n.y < -60.0 or n.y > size.y + 60.0:
		return
	var m := Vector2(n.x, n.y).round()
	var col := Color(GLASSY, GLASSY.a * clampf((k - 0.5) * 2.0, 0.0, 1.0))
	var dim := Color(col, col.a * 0.8)
	# speed at the left, height at the right
	var x0 := m.x - 40.0
	var x1 := m.x + 40.0
	Pix.text(c, Vector2(x0, m.y - 4), "%d MPH" % Pix.mph(p.speed), col, 1, 2)
	Pix.text(c, Vector2(x1, m.y - 4), "%d M" % int(p.position.y), col, 1, 0)
	for s: Array in [[x0 + 3.0, p.speed * 2.23694, 50.0, -1.0], [x1 - 3.0, p.position.y, 50.0, 1.0]]:
		for i in range(-3, 4):
			var v := (floorf(s[1] / s[2]) + i) * float(s[2])
			var y: float = m.y + (s[1] - v) / float(s[2]) * 8.0
			if absf(y - m.y) <= 24.0:
				Pix.line(c, Vector2(s[0], y), Vector2(s[0] + float(s[3]) * -3.0, y), dim)
	Pix.text(c, Vector2(x0, m.y + 22), "M%.2f" % p.mach, Pix.GOLD if p.mach >= 1.0 else col, 1, 2)
	Pix.text(c, Vector2(x1, m.y + 22), "%.1fG" % p.gee, col, 1, 0)
	if p.by_lever:
		Pix.text(c, Vector2(x0, m.y + 32), _power_word(), col, 1, 2)
	_levers(c, Vector2(x1, m.y + 32), false, 0, col)
	# which way
	var nose := g.kit.nose()
	var yaw := rad_to_deg(atan2(nose.x, -nose.z))
	for i in range(-4, 5):
		var v := (roundf(yaw / 10.0) + i) * 10.0
		var x := m.x + (v - yaw) * 1.3
		if absf(x - m.x) < 34.0:
			var deg := posmod(int(v), 360)
			Pix.line(c, Vector2(x, m.y - 40), Vector2(x, m.y - (38 if deg % 30 else 36)), dim)
			if deg % 90 == 0:
				Pix.text(c, Vector2(x + 1, m.y - 50), ["N", "E", "S", "W"][deg / 90], col, 1, 1)
	# the ladder: true to the world outside
	var flat := Vector3(nose.x, 0, nose.z)
	if flat.length() > 0.05:
		flat = flat.normalized()
		for i in range(-8, 9):
			var a := deg_to_rad(i * 10.0)
			var q := _see(eye + (flat * cos(a) + Vector3.UP * sin(a)) * 3000.0)
			if q.z < 0.0 or absf(q.y - m.y) > 34.0 or absf(q.x - m.x) > 34.0:
				continue
			var e := _see(eye + (flat * cos(a) + Vector3.UP * sin(a)) * 3000.0 + flat.cross(Vector3.UP) * 200.0)
			var ax := (Vector2(e.x, e.y) - Vector2(q.x, q.y)).normalized()
			var mid := Vector2(q.x, q.y)
			for s: float in [-1.0, 1.0]:
				Pix.line(c, mid + ax * s * 9.0, mid + ax * s * (27.0 if i == 0 else 18.0), col if i == 0 else dim)
	_cross(c, m, col)
	_path_mark(c, col, m)


## Where we are really going: a small ring with wings.
func _path_mark(c: Control, col: Color, m: Vector2) -> void:
	if g.player.speed < 30.0 or g.player.wheels:
		return
	var q := _see(g.cam.position + g.player.vel.normalized() * 3000.0)
	if q.z < 0.0:
		return
	var v := Vector2(clampf(q.x, m.x - 46.0, m.x + 46.0), clampf(q.y, m.y - 44.0, m.y + 38.0)).round()
	if v.distance_to(Vector2(q.x, q.y)) > 2.0 and fmod(seen, 0.4) < 0.16:
		return
	for e: Vector2 in [Vector2(-1, -2), Vector2(0, -2), Vector2(1, -2), Vector2(-1, 2), Vector2(0, 2), Vector2(1, 2), Vector2(-2, -1), Vector2(-2, 0), Vector2(-2, 1), Vector2(2, -1), Vector2(2, 0), Vector2(2, 1)]:
		c.draw_rect(Rect2(v + e, Vector2.ONE), col)
	Pix.line(c, v + Vector2(-6, 0), v + Vector2(-3, 0), col)
	Pix.line(c, v + Vector2(3, 0), v + Vector2(6, 0), col)
	Pix.line(c, v + Vector2(0, -5), v + Vector2(0, -3), col)


func _cross(c: Control, m: Vector2, col: Color) -> void:
	for s: float in [-1.0, 1.0]:
		Pix.line(c, m + Vector2(s * 4, 0), m + Vector2(s * 8, 0), col)
		Pix.line(c, m + Vector2(0, s * 4), m + Vector2(0, s * 7), col)
	c.draw_rect(Rect2(m, Vector2.ONE), col)


# ---------------------------------------------------------------- in front

func _front() -> void:
	var c := front
	var w := size.x
	var h := size.y
	if g.state == "demo":
		return
	if g.strike.watching:
		_bomb_camera(c, w, h)
	elif g.seats.at == "guns" and g.state == "fly":
		_gunner_picture(c, w, h)
	elif g.seats.through_glass() and g.state == "fly":
		_marks(c)
		_turret_sight(c, w, h)
	elif g.seats.dome() and g.state == "fly":
		_marks(c)
		_tail_sight(c, w, h)
	elif g.shell_eye().on:
		_shell_camera(c, w, h)
	elif g.ship.aboard():
		if g.state == "fly":
			ShipPanel.draw(self, c, w, h)
			blips(c, map.position + map.size * 0.5, map.size, 5200.0)
			Pix.panel(c, Rect2(map.position - Vector2(2, 2), map.size + Vector2(4, 4)), Color(0, 0, 0, 0))
	elif g.seats.at == "post" and g.state == "fly":
		_marks(c)
		_post_sight(c, w, h)
	elif g.scoped() > 0.0:
		_eyepiece(c, w, h)
		g.kit.draw(c, w, h)
	elif g.spy.on:
		if g.kit.tube:
			g.kit.tube.draw(c, w, h)
		else:
			_marks(c)
			_binoculars(c, w, h)
	elif g.trident.has():
		if g.state == "fly":
			_trident(c, w, h)
	elif g.state == "fly":
		if k > 0.5:
			_sights(c)
		_marks(c)
		_way(c, w, h)
		_bomb_sight(c)
		_rocket_ring(c)
		if g.player.rotor or g.player.pods and g.player.nozzle_to > 0.3:
			_touch_down(c, h)
		elif g.kit.berth() == Vector3.INF:
			_glide(c, h)
		if k < 0.35:
			_plain(c, w, h)
		g.kit.draw(c, w, h)
		if g.aim.on() and not g.player.wheels:
			_aim_circle(c)
			if k < 0.35 and g.player.rotor == null:   # from outside: where it is really going (the nose says only where the gun points)
				var n := _see(g.cam.position - g.player.att.z * 3000.0)
				if n.z > 0.0:
					_path_mark(c, Color(1, 1, 1, 0.55), Vector2(n.x, n.y).round())
	_edges(c, w, h)
	_corner(c, w)
	_radio(c, w)
	if g.banner_t > 0.0:
		var a := clampf(g.banner_t * 1.6, 0.0, 1.0)
		var y := roundf(h * (0.40 if k < 0.5 else 0.34))
		c.draw_rect(Rect2(0, y - 7, w, 32), Color(0.03, 0.04, 0.09, 0.55 * a))
		c.draw_rect(Rect2(0, y - 7, w, 1), Color(Pix.FIRE, a))
		c.draw_rect(Rect2(0, y + 24, w, 1), Color(Pix.FIRE, a))
		Pix.text(c, Vector2(w * 0.5, y), g.banner, Color(Pix.PAPER, a), 2, 1)
	if g.hint_t > 0.0 and g.state == "fly" and not g.strike.watching and not g.shell_eye().on and not g.spy.on and not (g.used.has(g.hint) and g.hint_t < 7.5):
		_hint(c, w, h)
	if g.state == "chute" and g.state_t > 0.6:
		Pix.text(c, Vector2(w * 0.5, h - 22), "%s: CALL THE JET NOW" % Main.key("fire") if g.jets > 0 else "NO JETS LEFT", Color(Pix.PAPER, 0.85), 1, 1)
	if g.landing and g.state == "fly" and not g.strike.watching:
		if g.service > 0.0:
			Pix.text(c, Vector2(w * 0.5, h * 0.36), "REPAIRING AND RELOADING", Pix.GREEN, 1, 1)
			Pix.bar(c, Vector2(w * 0.5 - 50, h * 0.36 + 13), 20, g.service, Pix.GREEN)
		elif g.skip_t > 0.05:
			Pix.bar(c, Vector2(w * 0.5 - 50, h * 0.36 + 13), 20, g.skip_t / 1.1, Pix.GOLD)
			Pix.text(c, Vector2(w * 0.5, h * 0.36), "SKIPPING THE LANDING", Pix.GOLD, 1, 1)
		elif (k < 0.5 or g.player.wheels) and not g.choice.takes_look() and not g.kit.whole():
			Pix.text(c, Vector2(w * 0.5, h - 14), "HOLD %s TO SKIP THE LANDING" % Main.key("look"), Color(Pix.DIM, 0.9), 1, 1)
	elif g.service > 0.0:
		Pix.text(c, Vector2(w * 0.5, h * 0.36), "REPAIRING AND RELOADING", Pix.GREEN, 1, 1)
		Pix.bar(c, Vector2(w * 0.5 - 50, h * 0.36 + 13), 20, g.service, Pix.GREEN)
	if g.dim > 0.35 and g.state == "fly":             # a long hard turn: the edges go dark
		var a := (g.dim - 0.35) * 0.55
		for i in 9:
			var q := i * minf(w, h) * 0.028
			var col := Color(0.01, 0.01, 0.03, a * pow(1.0 - i / 9.0, 1.4))
			var z := minf(w, h) * 0.028
			c.draw_rect(Rect2(q, q, w - q * 2, z), col)
			c.draw_rect(Rect2(q, h - q - z, w - q * 2, z), col)
			c.draw_rect(Rect2(q, q + z, z, h - q * 2 - z * 2), col)
			c.draw_rect(Rect2(w - q - z, q + z, z, h - q * 2 - z * 2), col)
	if g.cut > 0.0:
		c.draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.02, 0.05, minf(g.cut * 1.6, 1.0)))
	if g.hurt > 0.01:
		var a := g.hurt * 0.50
		for i in 4:
			var q := i * 5.0
			var col := Color(0.92, 0.10, 0.08, a * (1.0 - i / 4.0))
			c.draw_rect(Rect2(q, q, w - q * 2, 5), col)
			c.draw_rect(Rect2(q, h - q - 5, w - q * 2, 5), col)
			c.draw_rect(Rect2(q, q + 5, 5, h - q * 2 - 10), col)
			c.draw_rect(Rect2(w - q - 5, q + 5, 5, h - q * 2 - 10), col)


func _corner(c: Control, w: float) -> void:
	if g.state == "fly" and not g.beach.post.gun and not g.ship.aboard():
		g.wounds.draw(c, Vector2(100, 4 if not g.kit.on_top() else 19) if k < 0.5 else Vector2(4, 4))
	if g.trident.has():
		Pix.panel(c, Rect2(4, 4, 72, 14), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
		Pix.text(c, Vector2(8, 7), "TRIES", Pix.DIM)
		for i in 3:
			c.draw_rect(Rect2(42 + i * 10, 7, 4, 8), Pix.FIRE if i < g.jets else Color(0.22, 0.24, 0.31))
	elif g.ship.aboard():
		pass                                          # (ship_panel.gd says it all)
	elif g.beach.post.gun:
		Pix.panel(c, Rect2(4, 4, 92, 14), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
		Pix.text(c, Vector2(8, 7), "GUN", Pix.DIM)
		Pix.bar(c, Vector2(36, 8), 11, g.hull / float(g.plane.hull), Pix.RED if g.hull < g.plane.hull * 0.35 else Pix.PAPER)
	elif k < 0.5:                                       # in the cockpit the right-hand screen says all this
		Pix.panel(c, Rect2(4, 4, 92, 24), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
		Pix.text(c, Vector2(8, 7), "HULL", Pix.DIM)
		var low: bool = g.hull < g.plane.hull * 0.35
		Pix.bar(c, Vector2(36, 8), 11, g.hull / float(g.plane.hull), Pix.RED if low and fmod(seen, 0.4) < 0.25 else (Pix.FIRE if low else Pix.PAPER))
		Pix.text(c, Vector2(8, 17), "JETS", Pix.DIM)
		if int(g.data.get("jets", 3)) > 3:            # (from an island with bigger hangars)
			_mini_jet(c, Vector2(39, 20), Pix.FIRE if g.jets > 0 else Color(0.22, 0.24, 0.31))
			Pix.text(c, Vector2(47, 17), "%d/%d" % [g.jets, int(g.data.jets)], Pix.PAPER)
		else:
			for i in 3:
				_mini_jet(c, Vector2(39 + i * 11, 20), Pix.FIRE if i < g.jets else Color(0.22, 0.24, 0.31))
		Pix.text(c, Vector2(93, 17), "K%d" % g.kills, Pix.PAPER, 1, 2)
	var t := g.goal_text
	var right := w - 5
	Pix.text(c, Vector2(right, 5), "%06d" % g.score, Pix.GOLD, 1, 2)
	if t != "":
		Pix.text(c, Vector2(right, 15), t, Pix.PAPER, 1, 2)
		var n := g.count(g.goal_of) - g.goal_spare
		if g.goal_of == "raze":
			n = 0
			Pix.text(c, Vector2(right, 25), "%d OF %d PERCENT" % [int(g.town.share() * 100.0), int(g.goal_share * 100.0)], Pix.GOLD, 1, 2)
		elif g.goal_of == "":                         # everybody who flies or sails (a base's buildings are not meant)
			for f in g.foes:
				if f.side == 1 and f.alive() and not f.kind in ["part", "boss", "site", "beast"] and f.type != "dock":
					n += 1
		if n > 0:
			Pix.text(c, Vector2(right, 25), "%d %s" % [n, "LEFT" if g.goal_spare == 0 else ("MORE HITS" if n > 1 else "MORE HIT")], Pix.DIM, 1, 2)
		elif g.goal_of == "trip" and g.state == "fly" and not g.beach.hushed and not g.choice.takes_look():      # small and out of the way: it stays for the whole flight
			Pix.text(c, Vector2(right, 25), "HOLD %s: SKIP" % Main.key("look"), Pix.DIM, 1, 2)
	if g.strike.clock_left >= 0.0:
		var secs := int(ceilf(g.strike.clock_left))
		var late := secs <= 60
		Pix.text(c, Vector2(right, 36), "LAUNCH IN %d:%02d" % [secs / 60, secs % 60], Pix.RED if late and fmod(seen, 0.6) < 0.35 else (Pix.FIRE if late else Pix.GOLD), 1, 2)
	elif g.hold_left >= 0.0:
		var secs := int(ceilf(g.hold_left))
		Pix.text(c, Vector2(right, 36), "%s %d:%02d" % [g.hold_word, secs / 60, secs % 60], Pix.GOLD if secs > 20 else Pix.FIRE, 1, 2)
	var under := 46.0
	if g.siege.on and g.siege.state == "fight":       # who is still there
		under = 36.0
		for e: Array in g.siege.who().slice(0, 4):
			Pix.text(c, Vector2(right, under), "%d %s" % [e[1], e[0]], Pix.GOLD, 1, 2)
			under += 10.0
	if g.razed > 0 and not g.seats.thermal():
		Pix.text(c, Vector2(right, under), "%d BUILDINGS" % g.razed, Pix.DIM, 1, 2)
	var y := 38.0
	if (g.veil.hides() or g.veil.dim()) and k < 0.5 and not g.seats.at in ["post", "ship"]:
		_seen(c, Vector2(4, 30))
		y += 10.0
	if not g.saying.is_empty() and w < 560.0:         # the radio box is there: go under it
		y = maxf(y, 86.0)
	if g.guard and g.town.shelter and g.town.shelter.hp > 0.0:
		var share := g.town.shelter.hp / g.town.shelter.full
		Pix.text(c, Vector2(8, y), "SHELTER" if g.town.shelter.kind == "c_stadium" else "PLANES", Pix.BLUE if share > 0.3 or fmod(seen, 0.5) < 0.3 else Pix.RED)
		Pix.bar(c, Vector2(54, y + 1), 10, share, Pix.BLUE if share > 0.3 else Pix.RED)
		y += 11
	if is_instance_valid(g.ferry) and g.ferry.alive():
		Pix.text(c, Vector2(8, y), "FERRY", Pix.BLUE)
		Pix.bar(c, Vector2(42, y + 1), 10, g.ferry.hp / g.ferry.full, Pix.BLUE)
		y += 11
	y = _landing(c, y)
	if g.beach.out_of_power and g.state == "fly":
		Pix.text(c, Vector2(8, y), "NO POWER", Pix.RED if fmod(seen, 0.8) < 0.5 else Pix.DIM)
		y += 10.0
	for f in g.foes:
		if (f.type in ["vulture", "cruiser", "lev_core", "colossus"] or (f.type in ["hq", "pens", "dam"] and f.meant(g.goal_of))) and f.alive() and not f.shut and f.position.distance_to(g.player.position) < 3000.0:
			var top := 0.0 if g.scoped() <= 0.0 else 12.0
			Pix.text(c, Vector2(w * 0.5, 6 + top), f.t.title, Pix.RED if f.type != "vulture" else Color(0.80, 0.52, 1.0), 1, 1)
			c.draw_rect(Rect2(w * 0.5 - 61, 16 + top, 122, 5), Pix.INK)
			c.draw_rect(Rect2(w * 0.5 - 60, 17 + top, 120.0 * clampf(f.hp / f.full, 0, 1), 3), Pix.RED if f.type != "vulture" else Color(0.72, 0.40, 1.0))
			break
	if _too_high(c, y):
		y += 11
	for e: Array in g.feed:
		var a := clampf((3.0 - e[2]) * 1.5, 0.0, 1.0)
		for l: String in (Pix.wrap(e[0], 13) if g.spy.on and g.kit.tube else [e[0]]):      # (beside the round glass there is little room)
			Pix.text(c, Vector2(8, y), l, Color(e[1] as Color, a))
			y += 10


## Our landing ships and transports, or how many of theirs have got through. Returns where the next line goes.
func _landing(c: Control, y: float) -> float:
	var b := g.beach
	if g.ship.on:                                     # (ship_panel.gd has them)
		return y if g.ship.aboard() else ShipPanel.from_the_air(self, c, y)
	if b.on in ["landing", "convoy"]:
		for i in b.ships.size():
			Pix.text(c, Vector2(8, y), "SHIP %d" % (i + 1), Pix.BLUE if b.fate[i] != "lost" else Pix.DIM)
			if b.fate[i] == "":
				Pix.bar(c, Vector2(48, y + 1), 10, b.ships[i].hp / b.ships[i].full, Pix.BLUE)
			else:
				Pix.text(c, Vector2(48, y), "ASHORE" if b.fate[i] == "ashore" else ("THROUGH" if b.fate[i] == "through" else "LOST"), Pix.GREEN if b.fate[i] != "lost" else Pix.RED)
			y += 10.0
	elif b.on == "invasion" and b.fate.count("ashore") > 0:
		Pix.text(c, Vector2(8, y), "ASHORE  %d OF %d" % [b.fate.count("ashore"), b.lose_at()], Pix.RED)
		y += 10.0
	return y


func _mini_jet(c: Control, p: Vector2, col: Color) -> void:
	c.draw_rect(Rect2(p.x, p.y - 3, 1, 7), col)
	c.draw_rect(Rect2(p.x - 1, p.y - 1, 3, 4), col)
	c.draw_rect(Rect2(p.x - 3, p.y + 1, 7, 1), col)
	c.draw_rect(Rect2(p.x - 4, p.y + 2, 9, 1), col)


func _plain(c: Control, w: float, h: float) -> void:
	## Outside the cockpit: a small map, speed, height, what is loaded.
	if map.visible:
		Pix.panel(c, Rect2(map.position - Vector2(2, 2), map.size + Vector2(4, 4)), Color(0, 0, 0, 0))
		blips(c, map.position + map.size * 0.5, map.size, g.kit.reach())
		_levers(c, map.position + Vector2(0, -13), true)
	if g.kit.panel():
		return
	if g.player.rocket:
		_rocket(c, w, h)
		return
	if g.player.rotor and (g.pods.has() or g.plane.has("lifts")):      # (between two planes the panel can be a moment ahead)
		_helicopter(c, w, h)
		return
	var x := w - 78.0
	var y := h - 46.0
	y -= 11.0
	Pix.panel(c, Rect2(x - 5, y - 4, 79, 55), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
	Pix.text(c, Vector2(x, y), "SPD", Pix.DIM)
	Pix.text(c, Vector2(x + 69, y), "%d MPH" % Pix.mph(g.player.speed), Pix.PAPER, 1, 2)
	if g.player.mach > 0.8:
		Pix.text(c, Vector2(x + 69, y - 14), "MACH %.2f" % g.player.mach, Pix.GOLD if g.player.mach >= 1.0 else Pix.PAPER, 1, 2)
	if g.player.hop_in and not g.player.wheels:       # standing in the air: over the ground, and up or down
		var low := maxf(g.player.low, 0.0)
		var v := g.player.vel.y
		Pix.text(c, Vector2(x, y + 9), "UP", Pix.DIM)
		Pix.text(c, Vector2(x + 69, y + 9), "%d M" % int(low), Pix.PAPER if low > 12.0 else Pix.GOLD, 1, 2)
		Pix.text(c, Vector2(x + 69, y - 14), ("CLIMB %.0f M/S" if v > 0.0 else "SINK %.0f M/S") % absf(v) if absf(v) > 0.4 else "", Pix.PAPER, 1, 2)
	else:
		Pix.text(c, Vector2(x, y + 9), "ALT" if not g.kit.deep() else "DEPTH", Pix.DIM)
		Pix.text(c, Vector2(x + 69, y + 9), ("%d M" if g.player.position.y > -9999.5 else "%d") % absi(int(g.player.position.y)), Pix.PAPER, 1, 2)
	if g.plane.has("crew") and g.plane.gun.has("none"):
		Pix.text(c, Vector2(x, y + 18), "GUNNERS", Pix.DIM)
		Pix.text(c, Vector2(x + 69, y + 18), "HOLD" if g.crew.hold else ("FIRE" if g.crew.busy() else "LOOK"), Pix.RED if g.crew.hold else (Pix.GOLD if g.crew.busy() else Pix.PAPER), 1, 2)
	elif g.plane.gun.has("none"):
		Pix.text(c, Vector2(x, y + 18), "NO GUN" if not g.plane.has("laser") else "LASER", Pix.DIM if not g.plane.has("laser") else Pix.PAPER)
	elif not g.plane.has("gunship"):
		Pix.text(c, Vector2(x, y + 18), "GUN", Pix.DIM)
		Pix.bar(c, Vector2(x + 24, y + 19), 9, g.heat, Pix.RED if g.jammed else Pix.GOLD)
	Pix.text(c, Vector2(x, y + 27), "THR", Pix.DIM)
	_throttle(c, Vector2(x + 24, y + 28))
	if g.plane.has("gunship"):
		Pix.text(c, Vector2(x, y + 38), "GUNS: %s" % Main.key("seat"), Pix.GOLD)
		return
	if g.plane.has("laser") and "guard" in g.kit:     # (nothing hangs under it; while a flight fades out, the next plane may be chosen already)
		var guards: bool = g.kit.guard
		Pix.text(c, Vector2(x, y + 35), "GUARD", Pix.PAPER if guards else Pix.DIM)
		Pix.text(c, Vector2(x + 69, y + 35), ("ON" if not g.kit.back_on else "TAIL") if guards else "OFF", (Pix.BLUE if not g.kit.back_on else Pix.GOLD) if guards else Pix.DIM, 1, 2)
		Pix.text(c, Vector2(x, y + 44), "FLARES", Pix.DIM)
		Pix.text(c, Vector2(x + 69, y + 44), "READY" if g.flare_t <= 0.0 else "%d S" % ceili(g.flare_t), Pix.PAPER if g.flare_t <= 0.0 else Pix.GOLD, 1, 2)
		_nose_cross(c)
		return
	for i in int(g.plane.rack):
		_mini_rocket(c, Vector2(x + 25 + (i % 4) * 12, y + 37 + (i / 4) * 4), clampf(g.rack - i, 0.0, 1.0))
	if g.plane.has("carries") and "young" in g.kit:   # (kit_roc.gd: the small ones in its claws)
		var r := g.kit
		Pix.text(c, Vector2(x, y + 35), "WREN", Pix.PAPER if r.young > 0 else Pix.DIM)
		Pix.text(c, Vector2(x + 69, y + 35), "GONE" if r.young <= 0 else ("READY" if r.wait <= 0.0 else "%d S" % ceili(r.wait)), Pix.RED if r.young <= 0 else (Pix.GREEN if r.wait <= 0.0 else Pix.GOLD), 1, 2)
		Pix.text(c, Vector2(x, y + 44), "LEFT", Pix.DIM)
		Pix.text(c, Vector2(x + 69, y + 44), str(r.young), Pix.PAPER, 1, 2)
		_nose_cross(c)
		return
	if g.plane.has("egg"):                            # (kit_cuckoo.gd: nothing else hangs under it)
		var full: bool = g.kit.id != ""
		Pix.text(c, Vector2(x, y + 35), "EGG", Pix.PAPER if full else Pix.DIM)
		Pix.text(c, Vector2(x + 69, y + 35), (g.kit.WORDS[int(g.kit.EGGS[g.kit.id].rare)] as String).replace("VERY RARE", "GOLD") if full else "EMPTY", g.kit.COLS[int(g.kit.EGGS[g.kit.id].rare)] if full else Pix.DIM, 1, 2)
		Pix.text(c, Vector2(x, y + 44), "LEFT", Pix.DIM)
		Pix.text(c, Vector2(x + 69, y + 44), "-" if not full else (str(g.kit.left) if g.kit.left >= 0 else "1"), Pix.PAPER, 1, 2)
		c.draw_rect(Rect2(x - 4, y + 36, 2, 6), Pix.FIRE)
		_nose_cross(c)
		return
	Pix.text(c, Vector2(x, y + 35), "MSL" if g.kit.first_arm() == "MISSILES" else "GUNS", Pix.PAPER if g.arm == "missile" else Pix.DIM)
	if g.arm == "bomb":                               # which kind, and how many of those
		var left: int = g.load_now.get(g.kind, 0)
		Pix.text(c, Vector2(x, y + 44), Bomb.KINDS[g.kind].one, Bomb.KINDS[g.kind].col)
		Pix.text(c, Vector2(x + 69, y + 44), str(left), Pix.PAPER if left > 0 else Pix.RED, 1, 2)
	elif not (g.plane.load as Dictionary).is_empty():
		Pix.text(c, Vector2(x, y + 44), "BMB", Pix.DIM)
		Pix.text(c, Vector2(x + 69, y + 44), str(g.bombs), Pix.PAPER if g.bombs > 0 else Pix.RED, 1, 2)
	c.draw_rect(Rect2(x - 4, y + (36 if g.arm == "missile" else 45), 2, 6), Pix.FIRE)
	_nose_cross(c)


## Where the nose points.
func _nose_cross(c: Control) -> void:
	var n := _see(g.player.position + g.kit.nose() * 900.0)
	if n.z > 0.0 and g.view != "top":
		_cross(c, Vector2(roundf(n.x), roundf(n.y)), Color(1, 1, 1, 0.85))
	elif g.view == "top":
		var p := _see(g.player.position)
		var f := Vector2(g.kit.nose().x, g.kit.nose().z).normalized()
		for i in range(2, 9):
			var q := Vector2(p.x, p.y) + f * (16.0 + i * 9.0)
			c.draw_rect(Rect2(q.round(), Vector2(2, 2)), Color(1, 1, 1, 0.75 - i * 0.07))


## A helicopter's panel: how fast, how high over the ground, up or down, the blades, rockets, missiles, and what the gunners are told.
func _helicopter(c: Control, w: float, h: float) -> void:
	var p := g.player
	var x := w - 78.0
	var more := 10.0 if g.plane.has("lifts") else 0.0
	var y := h - 67.0 - more - (18.0 if g.hint_t > 0.0 and g.hint != "" else 0.0)      # (a tip needs the lowest line)
	Pix.panel(c, Rect2(x - 5, y - 4, 79, 65 + more), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
	Pix.text(c, Vector2(x, y), "SPD", Pix.DIM)
	Pix.text(c, Vector2(x + 69, y), "%d MPH" % Pix.mph(p.speed), Pix.PAPER, 1, 2)
	Pix.text(c, Vector2(x, y + 9), "UP", Pix.DIM)     # (over the ground: that is what counts here)
	Pix.text(c, Vector2(x + 69, y + 9), "%d M" % int(maxf(p.low, 0.0)), Pix.PAPER if p.low > 12.0 else Pix.GOLD, 1, 2)
	var v := p.vel.y
	Pix.text(c, Vector2(x, y + 18), "LIFT" if p.bare else ("CLIMB" if v >= -0.4 else "SINK"), Pix.DIM)
	if p.bare:
		_throttle(c, Vector2(x + 26, y + 19))
	else:
		Pix.text(c, Vector2(x + 69, y + 18), "%.0f M/S" % (absf(v) if absf(v) > 0.4 else 0.0), Pix.RED if p.stalled else (Pix.GREEN if absf(v) < 0.5 else Pix.PAPER), 1, 2)
	if g.plane.has("lifts"):                          # (kit_hornbill.gd: what hangs on the cable)
		var row := 28.0
		for q: Array in g.kit.rows():
			Pix.text(c, Vector2(x, y + row), q[0], q[2] if q[1] is String else Pix.DIM)
			if q[1] is String:
				Pix.text(c, Vector2(x + 69, y + row), q[1], q[2], 1, 2)
			else:
				Pix.bar(c, Vector2(x + 40, y + row + 1.0), 6, q[1], q[2])
			row += 10.0
	else:
		var rockets := g.pods.left()
		Pix.text(c, Vector2(x, y + 28), "RKT", Pix.PAPER)
		Pix.bar(c, Vector2(x + 24, y + 29), 6, float(rockets) / maxf(float(g.plane.load.rocket), 1.0), Pix.GOLD)
		Pix.text(c, Vector2(x + 69, y + 28), str(rockets), Pix.PAPER if rockets > 0 else Pix.RED, 1, 2)
		for i in int(g.plane.rack):
			_mini_rocket(c, Vector2(x + 25 + (i % 4) * 12, y + 40 + (i / 4) * 5), clampf(g.rack - i, 0.0, 1.0))
		Pix.text(c, Vector2(x, y + 38), "MSL", Pix.PAPER)
	var one: bool = (g.plane.crew as Dictionary).size() == 1
	Pix.text(c, Vector2(x, y + 51 + more), "GUNNER" if one else "GUNS", Pix.DIM)
	Pix.text(c, Vector2(x + 69, y + 51 + more), "HOLD" if g.crew.hold else ("FIRES" if g.crew.busy() else "LOOKS"), Pix.RED if g.crew.hold else (Pix.GOLD if g.crew.busy() else Pix.PAPER), 1, 2)
	if g.view == "top":
		return
	var n := _see(p.position + p.ahead() * 900.0)
	if n.z > 0.0:
		_cross(c, Vector2(roundf(n.x), roundf(n.y)), Color(1, 1, 1, 0.55))


## Where the rockets would come down, and where our gunners are pointing.
func _rocket_ring(c: Control) -> void:
	if not g.pods.has() or g.player.wheels:
		return
	if not g.pods.ring.is_empty() and g.pods.left() > 0:
		var q := _see(g.pods.ring[0])
		if q.z > 0.0:
			var o := Vector2(q.x, q.y).round()
			var col := Pix.RED if g.pods.ring[2] else Pix.GOLD
			var r := clampf(absf(_see((g.pods.ring[0] as Vector3) + g.cam.global_basis.x * 14.0).x - q.x), 5.0, 26.0)
			for i in 20:
				var e := Vector2.from_angle(i * TAU / 20.0) * r
				c.draw_rect(Rect2((o + Vector2(e.x, e.y * 0.55)).round(), Vector2.ONE), col)
			c.draw_rect(Rect2(o - Vector2(1, 0), Vector2(3, 1)), col)
			c.draw_rect(Rect2(o - Vector2(0, 1), Vector2(1, 3)), col)
	for seat: String in g.crew.men:
		var m: Dictionary = g.crew.men[seat]
		if m.who == null or not is_instance_valid(m.who) or g.crew.hold:
			continue
		var a: Vector2 = m.at
		var q := _see(Crew.eye_of(g, seat) + g.player.att * -(Basis(Vector3.UP, a.x) * Basis(Vector3.RIGHT, a.y)).z * (m.who as Foe).position.distance_to(g.player.position))
		if q.z > 0.0:
			var o := Vector2(q.x, q.y).round()
			for i in 4:
				var e := Vector2.from_angle(i * PI * 0.5) * 4.0
				Pix.line(c, o + e, o + e * 1.7, Color(Pix.BLUE, 0.9))


## The gunner's sight under the nose: a cross with marks, how far it is, how far he can still turn, and what he has.
func _turret_sight(c: Control, w: float, h: float) -> void:
	var o := (Vector2(w, h) * 0.5).round()
	var s := g.seats
	var ink := Color(0.90, 0.97, 0.90, 0.95) if not g.jammed else Pix.RED
	for y in range(0, int(h), 3):
		c.draw_rect(Rect2(0, y, w, 1), Color(0, 0, 0, 0.07))
	for q: Vector2 in [o + Vector2.ONE, o]:
		var col := ink if q == o else Color(0.03, 0.04, 0.05, 0.7)
		for sx: float in [-1.0, 1.0]:
			Pix.line(c, q + Vector2(sx * 7, 0), q + Vector2(sx * 46, 0), col)
			Pix.line(c, q + Vector2(0, sx * 7), q + Vector2(0, sx * 30), col)
			for i in 3:
				Pix.line(c, q + Vector2(sx * (16 + i * 12), -2), q + Vector2(sx * (16 + i * 12), 2), col)
		c.draw_rect(Rect2(q, Vector2.ONE), col)
		_bracket(c, q, 62.0, Color(col, col.a * 0.8), 10.0)
	var far := _how_far(Crew.eye_of(g, s.at), s.tail_dir())
	Pix.text(c, o + Vector2(66, -4), "%d M" % int(far) if far > 0.0 else "- - -", ink)
	Pix.text(c, o + Vector2(-66, -4), "%.0f X" % (60.0 / maxf(g.cam.fov, 1.0)) if g.cam.fov < 40.0 else "1 X", Color(ink, 0.7), 1, 2)
	var k: Dictionary = Seats.DOMES[s.at]                     # a bar over it: how far to the side the turret is turned
	var a := Crew.angles(g.player, s.tail_dir())
	var bar := Rect2(o.x - 40, 26, 80, 3)
	c.draw_rect(bar, Color(0.05, 0.06, 0.08, 0.6))
	c.draw_rect(Rect2(o.x, 25, 1, 5), Color(ink, 0.7))
	c.draw_rect(Rect2(roundf(o.x - a.x / minf(float(k.side), PI) * 39.0) - 1.0, 24, 3, 7), Pix.GOLD)
	blips(c, map.position + map.size * 0.5, map.size)
	Pix.panel(c, Rect2(map.position - Vector2(2, 2), map.size + Vector2(4, 4)), Color(0, 0, 0, 0))
	var x := w - 78.0
	var y := h - 49.0
	Pix.panel(c, Rect2(x - 5, y - 4, 79, 47), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
	Pix.text(c, Vector2(x, y), "SPD", Pix.DIM)
	Pix.text(c, Vector2(x + 69, y), "%d MPH" % Pix.mph(g.player.speed), Pix.PAPER, 1, 2)
	Pix.text(c, Vector2(x, y + 9), "UP", Pix.DIM)
	var p := g.player.position
	Pix.text(c, Vector2(x + 69, y + 9), "%d M" % int(maxf(p.y - World.floor_y(p.x, p.z), 0.0)), Pix.PAPER, 1, 2)
	var gun: Dictionary = (g.plane.crew as Dictionary)[s.at]
	if gun.has("shell"):                              # one shell at a time
		Pix.text(c, Vector2(x, y + 18), Seats.GUNS[gun.shell].name, Pix.DIM)
		Pix.text(c, Vector2(x, y + 28), "LOADED" if s.gap_t <= 0.0 else "LOADING", Pix.GREEN if s.gap_t <= 0.0 else Pix.GOLD)
		Pix.text(c, Vector2(x + 69, y + 28), "" if s.gap_t <= 0.0 else "%d S" % ceili(s.gap_t), Pix.GOLD, 1, 2)
		var list := s.all()
		var after: String = list[(list.find(s.at) + 1) % list.size()]
		_seat_line(c, w, h, "%s: %s  %s: ZOOM" % [Main.key("seat"), Seats.DOMES[after].name if after != "pilot" else "PILOT", Main.key("zoom")])
		return
	Pix.text(c, Vector2(x, y + 18), "20 MM", Pix.DIM)
	Pix.bar(c, Vector2(x + 34, y + 19), 7, g.heat, Pix.RED if g.jammed else Pix.GOLD)
	Pix.text(c, Vector2(x, y + 28), "MSL", Pix.DIM)
	for i in int(g.plane.rack):
		_mini_rocket(c, Vector2(x + 25 + (i % 4) * 12, y + 30 + (i / 4) * 5), clampf(g.rack - i, 0.0, 1.0))
	_seat_line(c, w, h, "%s: PILOT  %s: TURN  %s: MISSILE" % [Main.key("seat"), Main.key("steer"), Main.key("rocket")])


## What the keys do in this seat: between the map and the panel if there is room, above them if not.
func _seat_line(c: Control, w: float, h: float, t: String) -> void:
	var left := map.position.x + map.size.x + 6.0
	var room := w - 86.0 - left
	if Pix.wide(t) < room:
		Pix.text(c, Vector2(roundf(left + room * 0.5), h - 13), t, Color(Pix.DIM, 0.95), 1, 1)
	else:
		Pix.text(c, Vector2(w * 0.5, minf(map.position.y, h - 60.0) - 12.0), t, Color(Pix.DIM, 0.95), 1, 1)


## How far away is what lies there: water, land or a wall. 0: only sky.
func _how_far(from: Vector3, way: Vector3) -> float:
	var t := 20.0
	for i in 90:
		var q := from + way * t
		var y := World.solid_y(q.x, q.z)
		if q.y < g.town.roofs:
			y = maxf(y, g.town.roof_at(q.x, q.z, 1.0))
		if q.y <= y:
			return t
		t += clampf((q.y - y) * 0.5, 5.0, 120.0)
		if t > 4500.0:
			break
	return 0.0


## The way home for a helicopter: no gates, it comes down anywhere beside the runway.
func _touch_down(c: Control, h: float) -> void:
	var p := g.player
	if p.wheels or not g.landing:
		return
	var to := Vector3(clampf(p.position.x, g.field.x - 45.0, g.field.x + 45.0), g.field.y + 1.0, clampf(p.position.z, g.field.z - 430.0, g.field.z + 430.0))
	var far := Vector2(to.x - p.position.x, to.z - p.position.z).length()
	if far > 4000.0:
		return
	if far > 60.0:
		var q := _see(to)
		if q.z > 0.0:
			var o := Vector2(q.x, q.y).round()
			_ring(c, o, 8.0, Pix.GREEN)
			Pix.text(c, o + Vector2(1, -4), "H", Pix.GREEN, 1, 1)
		Pix.text(c, Vector2(size.x * 0.5, h * 0.34), "SET IT DOWN BESIDE THE RUNWAY", Pix.GREEN, 1, 1)
	elif p.pods and p.nozzle < 0.55:
		Pix.text(c, Vector2(size.x * 0.5, h * 0.34), "ROTORS UP FIRST.  %s" % Main.key("flap_down"), Pix.RED if fmod(seen, 0.5) < 0.3 else Pix.GOLD, 1, 1)
	elif p.pods and not p.gear_out:
		Pix.text(c, Vector2(size.x * 0.5, h * 0.34), "WHEELS DOWN FIRST.  %s" % Main.key("gear"), Pix.RED if fmod(seen, 0.5) < 0.3 else Pix.GOLD, 1, 1)
	else:
		var say := "NOW DOWN" if p.speed < 8.0 else "STOP FIRST"
		if p.vel.y < -6.5:
			say = "TOO FAST DOWN"
		Pix.text(c, Vector2(size.x * 0.5, h * 0.34), say, Pix.GREEN if say == "NOW DOWN" else Pix.GOLD, 1, 1)


## The X-1B's panel: height, where the climb would end, chambers, fuel, gas and the skin.
func _rocket(c: Control, w: float, h: float) -> void:
	var p := g.player
	var xp := g.xplane
	var x := w - 92.0
	var y := h - 77.0
	Pix.panel(c, Rect2(x - 5, y - 4, 93, 75), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
	Pix.text(c, Vector2(x, y), "SPD", Pix.DIM)
	Pix.text(c, Vector2(x + 83, y), "%d MPH" % Pix.mph(p.speed), Pix.PAPER, 1, 2)
	Pix.text(c, Vector2(x, y + 9), "ALT", Pix.DIM)
	Pix.text(c, Vector2(x + 83, y + 9), "%.1f KM" % (p.position.y / 1000.0), Pix.GOLD if p.position.y > XPlane.SPACE else Pix.PAPER, 1, 2)
	Pix.text(c, Vector2(x, y + 18), "TOP", Pix.DIM)
	Pix.text(c, Vector2(x + 83, y + 18), "%.0f KM" % (maxf(xp.apex(), xp.peak) / 1000.0), Pix.GREEN if maxf(xp.apex(), xp.peak) > XPlane.SPACE else Pix.PAPER, 1, 2)
	Pix.text(c, Vector2(x, y + 28), "ROCKET", Pix.DIM)
	for i in 4:
		c.draw_rect(Rect2(x + 40 + i * 11, y + 28, 9, 6), Color(0.10, 0.11, 0.16, 0.9))
		if i < p.lit:
			c.draw_rect(Rect2(x + 41 + i * 11, y + 29, 7, 4), Pix.FIRE if fmod(seen * 9.0 + i, 1.0) < 0.7 else Pix.GOLD)
	if xp.quick and fmod(seen, 0.6) < 0.4:
		Pix.text(c, Vector2(x + 41, y - 16), "TIME x4", Pix.GOLD, 1, 1)
	var hot := xp.skin > XPlane.HOT * 0.85
	for q: Array in [["FUEL", p.fuel, Pix.GREEN if p.fuel > 0.15 else Pix.RED, 38], ["GAS", p.gas, Pix.BLUE if p.gas > 0.2 else Pix.RED, 48], ["SKIN", xp.skin / 800.0, Pix.RED if hot else Pix.GOLD, 58]]:
		Pix.text(c, Vector2(x, y + float(q[3])), q[0], Pix.RED if q[0] == "SKIN" and hot and fmod(seen, 0.4) < 0.24 else Pix.DIM)
		Pix.bar(c, Vector2(x + 33, y + float(q[3]) + 1), 4 if q[0] == "SKIN" else 10, clampf(q[1], 0.0, 1.0), q[2])
	Pix.text(c, Vector2(x + 83, y + 58), "%d C" % int(xp.skin), Pix.RED if hot else Pix.PAPER, 1, 2)
	var n := _see(p.position + p.ahead() * 900.0)
	if n.z > 0.0:
		_cross(c, Vector2(roundf(n.x), roundf(n.y)), Color(1, 1, 1, 0.85))


## The rocket's picture: a scope with a ring to keep the dot in, height, speed and fuel, and what to do with the engine now.
func _trident(c: Control, w: float, h: float) -> void:
	var r := g.trident
	var p := g.player
	var mid := roundf(w * 0.5)
	if r.act == "base":
		if r.count() >= 0:
			Pix.text(c, Vector2(mid, h * 0.30), str(r.count()) if r.count() > 0 else "GO", Pix.GOLD, 4, 1)
		return
	if not r.act in ["climb", "apart", "home"]:
		return
	var home: bool = r.act == "home"
	var x := w - 104.0
	var y := h - 48.0
	Pix.panel(c, Rect2(x - 5, y - 4, 105, 46), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
	Pix.text(c, Vector2(x, y), "HEIGHT", Pix.DIM)
	var high := r.height() if home else p.position.y
	Pix.text(c, Vector2(x + 95, y), "%.1f KM" % (high / 1000.0) if high >= 3000.0 else "%d M" % int(maxf(high, 0.0)), Pix.PAPER, 1, 2)
	Pix.text(c, Vector2(x, y + 11), "FALLING" if home else "SPEED", Pix.DIM)
	var soft := home and r.sink < Trident.HARD
	Pix.text(c, Vector2(x + 95, y + 11), "%d M/S" % int(r.sink) if home else "%d MPH" % Pix.mph(p.speed), Pix.GREEN if soft else Pix.PAPER, 1, 2)
	Pix.text(c, Vector2(x, y + 24), "FUEL", Pix.DIM)
	Pix.bar(c, Vector2(x + 45, y + 25), 10, r.fuel, Pix.GREEN if r.fuel > 0.25 else Pix.RED)
	if r.act == "apart":
		return
	var q: Array = r.scope()
	dot_in_ring(c, h, q[0], Vector2.ZERO, q[1], home)
	if not home:
		if r.lost_t > 0.6 and fmod(seen, 0.4) < 0.26:
			_call_out(c, mid, h * 0.62, "BRING IT BACK", Color(0.75, 0.08, 0.06, 0.88))
		return
	var o := _see(r.at(Trident.PADS[0]) + Vector3.UP * Trident.DECK)
	if o.z > 0.0 and r.height() > 90.0:
		_bracket(c, Vector2(o.x, o.y).round(), clampf(9000.0 / maxf(r.height(), 200.0), 7.0, 24.0), Pix.GREEN, 4.0)
	match r.cue():
		"now":
			if fmod(seen, 0.4) < 0.28:
				_call_out(c, mid, h * 0.56, "ENGINE: HOLD %s" % Main.key("rocket"), Color(0.95, 0.46, 0.10, 0.92))
		"hold": _call_out(c, mid, h * 0.56, "GOOD.  HOLD IT", Color(0.10, 0.45, 0.20, 0.88))
		"late":
			if fmod(seen, 0.3) < 0.2:
				_call_out(c, mid, h * 0.56, "TOO LOW!  HOLD %s" % Main.key("rocket"), Color(0.75, 0.08, 0.06, 0.88))
		"empty": _call_out(c, mid, h * 0.56, "NO FUEL", Color(0.75, 0.08, 0.06, 0.88))
		"wait": _call_out(c, mid, h * 0.56, "ENGINE: WAIT", Color(0.04, 0.05, 0.10, 0.62))


## A dot that he has to hold inside a ring, both -1..1 each way, up is up. calm: being outside is no danger yet.
func dot_in_ring(c: Control, h: float, spot: Vector2, mid: Vector2, wide: float, calm: bool) -> void:
	var half := 32.0
	var at := Vector2(half + 8.0, h - half - 8.0)
	var to := at + mid * Vector2(1, -1) * (half - 2.0)
	var ring := clampf(wide, 0.07, 1.0) * half
	var dot := at + spot * Vector2(1, -1) * (half - 2.0)
	var inside: bool = (dot - to).length() < ring
	var col := Pix.GREEN if inside else (Pix.GOLD if (dot - to).length() < half * 0.8 or calm or fmod(seen, 0.4) < 0.22 else Pix.RED)
	Pix.panel(c, Rect2(at - Vector2.ONE * (half + 2.0), Vector2.ONE * (half * 2.0 + 4.0)), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
	for i in 32:
		c.draw_rect(Rect2((to + Vector2.from_angle(i * TAU / 32.0) * ring).round(), Vector2.ONE), col)
	if not inside:
		Pix.line(c, dot, dot.move_toward(to, minf((dot - to).length() - ring, 12.0)), Color(col, 0.6))
	c.draw_rect(Rect2(dot.round() - Vector2.ONE * 2.0, Vector2.ONE * 5.0), Pix.INK)
	c.draw_rect(Rect2(dot.round() - Vector2.ONE, Vector2.ONE * 3.0), Color.WHITE)


func _call_out(c: Control, mid: float, y: float, t: String, back: Color) -> void:
	var wide := Pix.wide(t) + 14.0
	c.draw_rect(Rect2(roundf(mid - wide * 0.5), roundf(y), wide, 13), back)
	Pix.text(c, Vector2(mid, roundf(y) + 3), t, Color.WHITE, 1, 1)


## How much of a stealth plane they see right now, and how many of them know where it is.
func _seen(c: Control, at: Vector2) -> void:
	var v := g.veil
	var col := Pix.GREEN if v.share() < 0.35 and v.watched == 0 else (Pix.GOLD if v.share() < 0.7 else Pix.RED)
	Pix.panel(c, Rect2(at, Vector2(75, 13)), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
	Pix.text(c, at + Vector2(4, 3), "SEEN", Pix.DIM)
	Pix.bar(c, at + Vector2(30, 4), 4, v.share(), col, Color(0.2, 0.22, 0.28, 0.8), Vector2(3, 5))
	Pix.text(c, at + Vector2(73, 3), veil_word(), col, 1, 2)


func veil_word() -> String:
	var v := g.veil
	if v.watched > 0:
		return "BY %d" % v.watched
	return "NO" if v.share() < 0.35 else "%d%%" % int(v.share() * 100.0)


## The throttle: how far the lever is open, a mark where the engine really is, and the afterburner's stretch at the end.
func _throttle(c: Control, at: Vector2) -> void:
	var p := g.player
	var col := Pix.FIRE if p.boost else Pix.GREEN
	if not p.by_lever:
		Pix.bar(c, at, 9, p.thrust, col)
		return
	c.draw_rect(Rect2(at, Vector2(22, 5)), Color(0.10, 0.11, 0.16, 0.9))
	c.draw_rect(Rect2(at, Vector2(roundf(20.0 * minf(p.rpm, 1.0)), 5)), Color(col, 0.55))
	if p.boost:
		c.draw_rect(Rect2(at + Vector2(20, 0), Vector2(2, 5)), Pix.FIRE)
	var lever := p.lever if p.hop != 1 or p.wheels else p.rpm      # (in the hover a computer has it)
	c.draw_rect(Rect2(at + Vector2(roundf(20.0 * lever), -1), Vector2(1, 7)), Color.WHITE)
	Pix.text(c, at + Vector2(45, -1), _power_word(), col if lever > 0.0 else Pix.DIM, 1, 2)


func _power_word() -> String:
	var p := g.player
	if p.lever > 1.0:
		return "AB"
	return "%d%%" % int(roundf((p.lever if p.hop != 1 or p.wheels else p.rpm) * 100.0))


## What is out, down or set by hand: [text, colour]. Nothing at all when everything is put away.
func levers() -> Array:
	var p := g.player
	var out := []
	var blink := fmod(seen, 0.3) < 0.18
	if p.jump:
		if p.hop == 1 and not p.wheels:
			out.append(["HOVER" if p.speed < 8.0 else ("HOVER  %d MPH" % Pix.mph(p.speed)), Pix.PAPER if p.hop_in else Pix.GOLD])
		elif p.hop == 2:
			out.append(["OFF AGAIN", Pix.GOLD])
		elif p.nozzle_to > 0.0 or p.nozzle > 0.02:
			if p.pods:
				out.append(["ROTORS %d UP" % int(roundf(rad_to_deg(p.nozzle * Craft.NOZZLE))), Pix.PAPER if absf(p.nozzle - p.nozzle_to) < 0.01 else Pix.GOLD])
			else:
				out.append(["NOZZLES %d" % int(roundf(rad_to_deg(p.nozzle * Craft.NOZZLE))), Pix.PAPER])
	elif p.rotor:
		if p.spun < 0.93:
			out.append(["BLADES %d%%" % int(p.spun * 100.0), Pix.GOLD])
		if p.rotor.steady and p.guided:
			out.append(["HOLDS STILL" if p.rotor.keep == 0.0 else "HOLDS %d MPH" % Pix.mph(p.rotor.keep), Pix.GREEN])
		if p.brake and (not p.bare or p.wheels):      # (full real: nothing up there stops it but he)
			out.append(["STOPS", Pix.FIRE])
		return out
	elif g.hands.flaps_gone:
		out.append(["NO FLAPS", Pix.RED])
	elif p.notch > 0 or p.flap > 0.02:
		var moving := absf(p.flap - Craft.NOTCH[p.notch]) > 0.01
		var hot: bool = g.hands.over_t > 0.0 and blink
		out.append(["FLAPS %s" % Hands.STEPS[p.notch], Pix.RED if hot else (Pix.GOLD if moving else Pix.PAPER)])
	if g.hands.wheels_gone:
		out.append(["NO WHEELS", Pix.RED])
	elif (p.gear_out or p.gear > 0.02) and not p.stays:
		var hot: bool = g.hands.wheel_t > 0.0 and blink
		out.append(["WHEELS DOWN" if p.gear_out else "WHEELS UP", Pix.RED if hot else (Pix.GREEN if p.gear > 0.98 else Pix.GOLD)])
	if p.brake:
		out.append(["BRAKES" if p.wheels else "AIR BRAKE", Pix.FIRE])
	if p.para:
		out.append(["PARACHUTE", Pix.FIRE])
	if g.veil.hides() or g.veil.dim():
		var v := g.veil
		if k >= 0.5:
			out.append(["SEEN: %s" % veil_word(), Pix.GREEN if v.share() < 0.35 and v.watched == 0 else (Pix.GOLD if v.share() < 0.7 else Pix.RED)])
		if v.why != "":
			out.append(["%s GIVE YOU AWAY" % v.why if v.why in ["DOORS", "WHEELS"] else "%s GIVES YOU AWAY" % v.why, Pix.GOLD])
	if p.swings and p.swing < 0.98:
		out.append(["WINGS %d" % int(roundf(lerpf(20.0, 68.0, p.swing))), Pix.PAPER])

	if absf(g.pad.rudder) > 0.05 and not p.wheels:
		out.append(["RUDDER %s" % ("RIGHT" if g.pad.rudder > 0.0 else "LEFT"), Pix.DIM])
	if p.stress > 0.02:
		out.append(["OVERSTRESS %d%%" % int(p.stress * 100.0), Pix.RED if p.stress > 0.4 and blink else Pix.FIRE])
	return out


func _levers(c: Control, at: Vector2, up: bool, align := 0, col := Color.TRANSPARENT) -> void:
	var y := at.y
	for e: Array in levers():
		Pix.text(c, Vector2(at.x, y), e[0], (e[1] as Color) if col.a == 0.0 else (col if e[1] != Pix.RED else e[1] as Color), 1, align)
		y += -10.0 if up else 10.0


func _mini_rocket(c: Control, p: Vector2, full: float) -> void:
	var col := Pix.PAPER if full >= 1.0 else Color(0.28, 0.30, 0.38)
	c.draw_rect(Rect2(p.x, p.y, 8, 2), col)
	c.draw_rect(Rect2(p.x + 8, p.y, 1, 1), Pix.FIRE if full >= 1.0 else col)
	c.draw_rect(Rect2(p.x, p.y - 1, 2, 4), col)
	if full < 1.0:
		c.draw_rect(Rect2(p.x, p.y, roundf(8 * full), 2), Pix.DIM)


func blips(c: Control, o: Vector2, s: Vector2, reach := 1700.0) -> void:
	var r := g.player.frame.x if g.player.frame.y.y > 0.0 else -g.player.frame.x
	if g.view == "top" and k < 0.5:
		r = Vector3.RIGHT
	var right := Vector2(r.x, r.z).normalized()
	var aft := Vector2(-right.y, right.x)
	var per := s.y * 0.5 / reach
	for f in g.foes:
		if not f.alive() or f.kind == "part" and f.type != "lev_engine" and f.type != "lev_core" or f.kind == "beast" and f.shut:
			continue
		var d := Vector2(f.position.x - g.player.position.x, f.position.z - g.player.position.z)
		var q := Vector2(d.dot(right), d.dot(aft)) * per
		var out := absf(q.x) > s.x * 0.5 - 3.0 or absf(q.y) > s.y * 0.5 - 3.0
		q = Vector2(clampf(q.x, -s.x * 0.5 + 2, s.x * 0.5 - 4), clampf(q.y, -s.y * 0.5 + 2, s.y * 0.5 - 4))
		var col := Pix.BLUE if f.side == 0 else (Color.WHITE if f == g.choice.who else (Pix.GOLD if f.meant(g.goal_of) else Pix.RED))
		if out and fmod(seen, 0.5) < 0.2:
			continue
		var z := 3.0 if f.big() and not out else 2.0
		c.draw_rect(Rect2((o + q).round(), Vector2(z, z)), col)
	for m in g.rockets:
		if not m.mine and not m.lost:
			var d := Vector2(m.position.x - g.player.position.x, m.position.z - g.player.position.z)
			var q := Vector2(d.dot(right), d.dot(aft)) * per
			if absf(q.x) < s.x * 0.5 - 2 and absf(q.y) < s.y * 0.5 - 2:
				c.draw_rect(Rect2((o + q).round(), Vector2.ONE), Color.WHITE)
	if g.view == "top" and k < 0.5:
		var f := Vector2(g.player.ahead().x, g.player.ahead().z).normalized()
		Pix.line(c, o, o + f * 5.0, Color.WHITE)
	else:
		Pix.line(c, o + Vector2(0, -3), o + Vector2(0, 2), Color.WHITE)
		Pix.line(c, o + Vector2(-2, 0), o + Vector2(2, 0), Color.WHITE)


## AIM: the circle the jet flies to. When the nose is on it, it closes up.
func _aim_circle(c: Control) -> void:
	var q := _see(g.cam.position + g.aim.dir() * 3000.0)
	if q.z < 0.0:
		return
	var o := Vector2(q.x, q.y)
	var off := (-g.player.att.z).angle_to(g.aim.dir())
	var col := Color(1, 1, 1, 0.9) if not g.aim.stuck else Color(1.0, 0.55, 0.35, 0.95)
	var r := lerpf(9.0, 15.0, clampf(off * 5.0, 0.0, 1.0)) * lerpf(1.0, 1.5, g.aim.zoom)
	var n := 40
	for i in n:
		c.draw_rect(Rect2((o + Vector2.from_angle(i * TAU / n) * r).round(), Vector2.ONE), col)
	c.draw_rect(Rect2(o.round(), Vector2.ONE), col)


## The tail gunner's ring sight, and what he needs to know about his guns and the plane.
func _tail_sight(c: Control, w: float, h: float) -> void:
	var o := Vector2(w, h) * 0.5
	var col := Color(1.0, 0.72, 0.35, 0.95)
	for r: float in [13.0, 30.0]:
		var n := int(r * 2.6)
		for i in n:
			c.draw_rect(Rect2((o + Vector2.from_angle(i * TAU / n) * r).round(), Vector2.ONE), Color(col, 0.55 if r > 20.0 else 0.95))
	_cross(c, o.round(), col)
	blips(c, map.position + map.size * 0.5, map.size)
	Pix.panel(c, Rect2(map.position - Vector2(2, 2), map.size + Vector2(4, 4)), Color(0, 0, 0, 0))
	var x := w - 78.0
	var y := h - 37.0
	Pix.panel(c, Rect2(x - 5, y - 4, 79, 35), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
	Pix.text(c, Vector2(x, y), "SPD", Pix.DIM)
	Pix.text(c, Vector2(x + 69, y), "%d MPH" % Pix.mph(g.player.speed), Pix.PAPER, 1, 2)
	Pix.text(c, Vector2(x, y + 9), "ALT", Pix.DIM)
	Pix.text(c, Vector2(x + 69, y + 9), "%d M" % int(g.player.position.y), Pix.PAPER, 1, 2)
	Pix.text(c, Vector2(x, y + 18), "GUN", Pix.DIM)
	Pix.bar(c, Vector2(x + 24, y + 19), 9, g.heat, Pix.RED if g.jammed else Pix.GOLD)
	var all := g.seats.all()
	var after: String = all[(all.find(g.seats.at) + 1) % all.size()]
	_seat_line(c, w, h, "%s: %s" % [Main.key("seat"), "PILOT" if after == "pilot" else Seats.DOMES[after].name] + ("  %s: TURN, CLIMB" % Main.key("steer") if not g.player.wheels else ""))


## One of the guns on our own island: its sight, how it is loaded, and what stands beside it. (post.gd)
func _post_sight(c: Control, w: float, h: float) -> void:
	var p := g.beach.post
	if p.gun == null:
		return
	var mid := (Vector2(w, h) * 0.5).round()
	var ready := p.wait <= 0.0 and not g.jammed
	var tint := Color(1.0, 0.78, 0.38) if ready else Color(1.0, 0.50, 0.34, 0.85)
	for o: Vector2 in [mid + Vector2.ONE, mid]:       # (a dark one behind it: it has to be seen before a bright sky, too)
		_gun_sight(c, p.gun.type, o, tint if o == mid else Color(0.03, 0.03, 0.06, 0.75))
	if p.gun.type == "coast":
		for f in g.foes:                              # where the shell and the ship meet
			if f.side == 1 and f.alive() and f.kind == "sea" and f.position.distance_to(g.player.position) < 4200.0:
				var q := _see(Post.lead(g.player.position, f))
				if q.z > 0.0:
					_ring(c, Vector2(q.x + 1, q.y + 1).round(), 5.0, Color(0.03, 0.03, 0.06, 0.75))
					_ring(c, Vector2(q.x, q.y).round(), 5.0, Pix.GOLD)
			elif f.side == 1 and f.alive() and f.kind in ["air", "path", "drone"] and f.position.distance_to(g.player.position) < 2600.0:      # ... and a plane, if it flies straight on
				var q := _see(Post.lead(g.player.position, f))
				if q.z > 0.0:
					_ring(c, Vector2(q.x, q.y).round(), 3.0, Color(Pix.PAPER, 0.8))
		_range(c, p, mid)
	elif p.gun.type == "sam" and g.lock >= 1.0 and ready:
		Pix.text(c, mid + Vector2(0, 40), "LOCKED", Pix.RED, 1, 1)
	_spotted(c, p.eye, mid, p.gun.type != "flak")
	if g.aim.zoom > 0.5:                              # how near, and how much nearer it can go
		var x := mid.x - (76.0 if p.gun.type == "coast" else 44.0)
		Pix.text(c, Vector2(x, mid.y + 7), "%dX" % roundi(p.power), tint, 1, 2)
		for i in p.many_steps():
			c.draw_rect(Rect2(x - 5 - i * 5, mid.y + 18, 3, 3), tint if p.many_steps() - 1 - i <= p.step() else Color(tint, 0.28))
	blips(c, map.position + map.size * 0.5, map.size)
	Pix.panel(c, Rect2(map.position - Vector2(2, 2), map.size + Vector2(4, 4)), Color(0, 0, 0, 0))
	var y := h - 37.0
	Pix.panel(c, Rect2(w - 97, y - 4, 93, 35), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
	Pix.text(c, Vector2(w - 92, y), Post.GUNS[p.gun.type].name, Pix.PAPER)
	for i in p.gun.level - 1:
		c.draw_rect(Rect2(w - 11 - i * 5, y + 2, 3, 3), Pix.GOLD)
	if p.gun.type == "flak":
		Pix.text(c, Vector2(w - 92, y + 10), "HEAT", Pix.DIM)
		Pix.bar(c, Vector2(w - 62, y + 11), 10, g.heat, Pix.RED if g.jammed else Pix.GOLD)
	else:
		var all := p.load_s()
		Pix.text(c, Vector2(w - 92, y + 10), "LOAD", Pix.DIM)
		Pix.bar(c, Vector2(w - 62, y + 11), 10, clampf(1.0 - p.wait / all, 0.0, 1.0), Pix.GREEN if ready else Pix.GOLD)
	Pix.text(c, Vector2(w - 92, y + 20), "%d GUNS LEFT" % p.usable().size() if p.usable().size() > 1 else "THE LAST GUN", Pix.DIM if p.usable().size() > 1 else Pix.RED)
	var also := "%s: OTHER KIND   %s: NEXT GUN" % [Main.key("seat"), Main.key("swap")]
	if g.aim.zoom > 0.5:
		also = "%s: ZOOM" % ("DPAD UP DOWN" if Main.by_pad else "WHEEL")
	elif p.gun.type != "flak" and (p.eye.flies() or p.eye.hit_age < ShellCam.FRESH):
		also = "HOLD %s: FOLLOW THE %s" % [Main.key("look"), p.eye.what]
	Pix.text(c, Vector2(w * 0.5, h - 13), also, Color(Pix.DIM, 0.9), 1, 1)


## The rangefinder, to the right of the big gun's sight: how far the ship is that he points at, and how long a shell needs there.
func _range(c: Control, p: Post, mid: Vector2) -> void:
	var ship := p.pointed()
	var x := mid.x + 78.0
	if ship == null:
		Pix.text(c, Vector2(x, mid.y + 7), "- - -", Color(Pix.DIM, 0.8))
		return
	var far := ship.position.distance_to(g.player.position)
	Pix.text(c, Vector2(x, mid.y + 7), "%d M" % (roundi(far / 10.0) * 10), Pix.PAPER)
	Pix.text(c, Vector2(x, mid.y + 17), "%.1f S" % (Post.lead(g.player.position, ship).distance_to(g.player.position) / Post.FAST), Pix.GOLD)


## Where his last shells came down, and what the spotter says about the last one.
func _spotted(c: Control, eye: ShellCam, mid: Vector2, talks: bool) -> void:
	for q: Array in eye.marks:
		var e := _see(q[0])
		if e.z > 0.0:
			var o := Vector2(e.x, e.y).round()
			var a := clampf(ShellCam.MARK_S - float(q[1]), 0.0, 1.0)
			for s: Vector2 in [Vector2.ONE, Vector2.ZERO]:
				var col := Color(0.03, 0.03, 0.06, 0.7 * a) if s == Vector2.ONE else Color(Pix.PAPER, a)
				Pix.line(c, o + s + Vector2(-3, -3), o + s + Vector2(3, 3), col)
				Pix.line(c, o + s + Vector2(-3, 3), o + s + Vector2(3, -3), col)
	if eye.call_t > 0.0 and talks:
		var a := clampf(eye.call_t * 2.0, 0.0, 1.0)
		var wide := Pix.wide(eye.call) + 8.0
		c.draw_rect(Rect2(roundf(mid.x - wide * 0.5), mid.y + 42, wide, 12), Color(0.03, 0.04, 0.08, 0.6 * a))
		Pix.text(c, mid + Vector2(0, 44), eye.call, Color(eye.call_col, a), 1, 1)


func _gun_sight(c: Control, kind: String, o: Vector2, col: Color) -> void:
	match kind:
		"flak":
			for r: float in [13.0, 34.0]:
				var n := int(r * 2.6)
				for i in n:
					c.draw_rect(Rect2((o + Vector2.from_angle(i * TAU / n) * r).round(), Vector2.ONE), Color(col, col.a * (0.6 if r > 20.0 else 1.0)))
			_cross(c, o, col)
		"coast":                                      # a line with marks for how far to aim ahead
			for s: float in [-1.0, 1.0]:
				if g.aim.zoom < 0.5:                  # (zoomed in, the ships lie right behind this line)
					Pix.line(c, o + Vector2(s * 6, 0), o + Vector2(s * 74, 0), col)
				for i in 5:
					Pix.line(c, o + Vector2(s * (14 + i * 14), -3 if i % 2 else -2), o + Vector2(s * (14 + i * 14), 3 if i % 2 else 2), col)
			Pix.line(c, o + Vector2(0, 6), o + Vector2(0, 34), col)
			c.draw_rect(Rect2(o, Vector2.ONE), col)
		"sam":
			_bracket(c, o, 30.0, col, 8.0)
			_cross(c, o, col)


## The gunship's picture: white hot, black hot or plain, three sights, three guns.
func _gunner_picture(c: Control, w: float, h: float) -> void:
	var s := g.seats
	var ink := Color(0.95, 1.0, 0.95, 0.95) if s.white else Color(0.75, 1.0, 0.70, 0.95)
	var o := (Vector2(w, h) * 0.5).round()
	if s.white:                                       # the lines of an old screen
		for y in range(0, int(h), 2):
			c.draw_rect(Rect2(0, y, w, 1), Color(0, 0, 0, 0.13))
	for sx: float in [-1.0, 1.0]:                     # the frame
		for sy: float in [-1.0, 1.0]:
			var e := o + Vector2(sx * 120.0, sy * 78.0)
			Pix.line(c, e, e - Vector2(sx * 18.0, 0), ink)
			Pix.line(c, e, e - Vector2(0, sy * 12.0), ink)
	var ready: bool = s.left[s.gun] > 0
	var col := ink if ready or fmod(seen, 0.3) < 0.18 else Color(ink, 0.35)
	match s.gun:
		0:
			_cross(c, o, col)
			for i in 4:
				var e := Vector2.from_angle(i * PI * 0.5) * 16.0
				Pix.line(c, o + e, o + e * 1.35, col)
		1:
			for sx: float in [-1.0, 1.0]:
				Pix.line(c, o + Vector2(sx * 7, 0), o + Vector2(sx * 34, 0), col)
				Pix.line(c, o + Vector2(0, sx * 7), o + Vector2(0, sx * 26), col)
				for i in 3:
					Pix.line(c, o + Vector2(sx * (14 + i * 8), -2), o + Vector2(sx * (14 + i * 8), 2), col)
			c.draw_rect(Rect2(o, Vector2.ONE), col)
		2:
			_bracket(c, o, 24.0, col, 9.0)
			for sx: float in [-1.0, 1.0]:
				Pix.line(c, o + Vector2(sx * 12, 0), o + Vector2(sx * 62, 0), col)
				Pix.line(c, o + Vector2(0, sx * 12), o + Vector2(0, sx * 46), col)
			c.draw_rect(Rect2(o - Vector2.ONE, Vector2(3, 3)), col)
	# ---- where the robots are, and the people
	var shown := 0
	var packs: Array[Vector2] = []                    # robots walk in packs: one bracket for those that stand close together
	for f in g.foes:
		if not f.alive() or f.side != 1 or f.t.has("flat") or shown > 40:
			continue
		var p := _see(f.position + Vector3.UP * f.box.size.y * 0.4)
		if p.z > 0.0 and p.x > 4 and p.x < w - 4 and p.y > 4 and p.y < h - 14:
			if f.type == "marcher":
				var near := false
				for q in packs:
					near = near or absf(q.x - p.x) + absf(q.y - p.y) < 11.0
				if near:
					continue
				packs.append(Vector2(p.x, p.y))
			shown += 1
			var from := g.cam.position.distance_to(f.position)
			var r := clampf(f.box.size.length() * 0.42 / maxf(from * tan(deg_to_rad(g.cam.fov * 0.5)), 1.0) * h * 0.5, 3.0, 60.0) + 2.0
			_bracket(c, Vector2(p.x, p.y).round(), r, Color(1.0, 0.36, 0.26, 0.85) if f.meant(g.goal_of) or g.goal_of == "" else Color(1.0, 0.75, 0.35, 0.6), 2.0 if r < 8.0 else 4.0)
		elif f.meant(g.goal_of) and f.big():
			_edge(c, p, Pix.GOLD, w, h, 4.0)
	if g.guard and g.town.shelter and g.town.shelter.hp > 0.0:
		var p := _see(g.town.shelter.at + Vector3.UP * 12.0)
		if p.z > 0.0 and p.x > 20 and p.x < w - 20 and p.y > 10 and p.y < h - 20:
			_bracket(c, Vector2(p.x, p.y).round(), 20.0, Pix.BLUE, 5.0)
			Pix.text(c, Vector2(p.x, p.y + 23), "SHELTER. HOLD FIRE" if g.town.shelter.kind == "c_stadium" else "OUR PLANES. HOLD FIRE", Pix.BLUE, 1, 1)
		else:
			_edge(c, p, Pix.BLUE, w, h, 5.0)
	# ---- the three guns
	var back := Color(0.0, 0.0, 0.0, 0.50)
	c.draw_rect(Rect2(4, h - 51, 108, 36), back)
	var below := g.plane.has("below")
	c.draw_rect(Rect2(w - (74 if not below else 88), h - (51 if not below else 62), 70 if not below else 84, 36 if not below else 47), back)
	if below:                                         # (how high it hangs is his to say)
		Pix.text(c, Vector2(w - 8, h - 58), Main.key("flaps"), Color(ink, 0.7), 1, 2)
	c.draw_rect(Rect2(0, h - 15, w, 13), back)
	c.draw_rect(Rect2(w * 0.5 - 26, 24, 52, 12), back)
	var wide := maxf(122.0, Pix.wide(g.goal_text) + 8.0)
	c.draw_rect(Rect2(w - wide - 4, 3, wide, (32 if g.hold_left < 0.0 else 43) + (mini(g.siege.who().size(), 4) * 10 if g.siege.on and g.siege.state == "fight" else 0)), back)
	for i in 3:
		var y := h - 47.0 + i * 11.0
		var mine := i == s.gun
		var k2: Dictionary = Seats.GUNS[i]
		if mine:
			c.draw_rect(Rect2(6, y - 2, 104, 11), Color(ink, 0.85))
		var tint := Color(0.03, 0.05, 0.04) if mine else Color(ink, 0.8)
		Pix.text(c, Vector2(9, y), k2.name, tint, 1, 0, not mine)
		if s.wait[i] > 0.0:
			c.draw_rect(Rect2(58, y + 1, 48.0 * (1.0 - float(s.wait[i]) / float(k2.reload)), 5), tint)
			c.draw_rect(Rect2(58, y + 6, 48, 1), tint)
		else:
			Pix.text(c, Vector2(106, y), str(int(s.left[i])), tint, 1, 2, not mine)
	var far := g.cam.position.distance_to(s.spot)
	Pix.text(c, Vector2(w - 8, h - 47), "RNG %d M" % int(far), ink, 1, 2)
	Pix.text(c, Vector2(w - 8, h - 36), "ALT %d M" % int(g.player.position.y) if not below else "UP %d M" % int(g.player.position.y - World.floor_y(g.player.position.x, g.player.position.z)), ink, 1, 2)
	Pix.text(c, Vector2(w - 8, h - 25), "HULL %d%%" % int(ceilf(g.hull / float(g.plane.hull) * 100.0)), ink if g.hull > float(g.plane.hull) * 0.35 else Pix.RED, 1, 2)
	if int(g.plane.rack) > 0:                         # POTOO has missiles, too (kit_potoo.gd)
		c.draw_rect(Rect2(4, h - 64, 108, 12), back)
		Pix.text(c, Vector2(9, h - 61), "MISSILES", Color(ink, 0.8))
		for i in int(g.plane.rack):
			c.draw_rect(Rect2(62 + i * 6, h - 60, 4, 6), Color(ink, 0.9) if g.rack >= i + 1 else Color(ink, 0.2))
	if g.veil.hides():
		_seen(c, Vector2(4, 30))
	Pix.text(c, Vector2(w * 0.5, 26), "WHT HOT" if s.white else "TV", Color(ink, 0.8), 1, 1)
	var says := "%s: GUN   " % Main.key("guns") + ("%s: MISSILE   " % Main.key("rocket") if int(g.plane.rack) > 0 else "") + "%s: ZOOM   %s: PICTURE   %s: PILOT" % [Main.key("zoom"), Main.key("view"), Main.key("seat")]
	if Pix.wide(says) > w - 12.0:                     # (one more button, and names as long as they are on a keyboard)
		says = says.replace("   ", "  ").replace("PICTURE", "TV")
	Pix.text(c, Vector2(w * 0.5, h - 13), says, Color(ink, 0.8), 1, 1)


func _marks(c: Control) -> void:
	var w := size.x
	var base_y := size.y * (0.80 if k > 0.5 else 1.0)
	var next: Foe = null                              # of all the targets on a base only the nearest gets a mark at the edge
	for f in g.foes:
		if f.kind == "site" and f.alive() and f.meant(g.goal_of) and (next == null or f.position.distance_squared_to(g.player.position) < next.position.distance_squared_to(g.player.position)):
			next = f
	var many := g.goal_of != "" and g.count(g.goal_of) > 7      # robots by the dozen: no pointer for each
	var his := g.choice.who
	var all: Array = g.foes if his == null or his != g.choice.spot else g.foes + [his]
	for f: Foe in all:
		if not f.alive() or f.shut or f.kind == "boss":
			continue
		var centre := f.position + (Vector3.UP * f.box.size.y * 0.35 if f.kind in ["sea", "site"] else Vector3.ZERO)
		var p := _see(centre)
		var d := centre.distance_to(g.player.position)
		var col := Pix.BLUE if f.side == 0 else (Pix.GOLD if f.meant(g.goal_of) or (g.goal_of == "" and f.type == "vulture") else Pix.RED)
		var is_gun := f.type == "lev_gun"
		var aim_here: bool = f.meant(g.goal_of) or f == g.mark or f == g.strike.pick
		var known: bool = f.side == 1 and f.type in ["flak", "sam", "mast"] and g.data.get("seen", false)      # our satellite has found it
		if f.kind == "site" and not known and (f.side == 0 or not aim_here) and (f.side == 0 or d > 1500.0 or f.type in ["runway", "barracks", "store", "crane"]):      # a base has too many to frame them all
			continue
		if p.z > 0.0 and p.x > 5 and p.x < w - 5 and p.y > 5 and p.y < base_y - 5:
			if is_gun and d > 900.0:
				continue
			var from_cam := g.cam.position.distance_to(centre)
			if f.type == "marcher" and d > 1100.0 and many:
				continue
			var r := clampf(f.box.get_longest_axis_size() * 0.5 / maxf(from_cam * tan(deg_to_rad(g.cam.fov * 0.5)), 1.0) * size.y * 0.5, 4.0, 46.0) + 2.0
			var q := Vector2(roundf(p.x), roundf(p.y))
			if f == g.mark:
				_bracket(c, q, r + 2.0, Color.WHITE if g.lock < 1.0 else Pix.RED, 4.0)
				if f == his:                          # he has picked this one himself: its name, and an arrow over it
					Pix.text(c, q + Vector2(0, r + 6), f.t.title, Color.WHITE, 1, 1)
					for i in 4:
						c.draw_rect(Rect2(q.x - 3 + i, q.y - r - 15 + i, 7 - i * 2, 1), Pix.GOLD)
				if g.lock >= 1.0:
					var z := r + 6.0 + absf(sin(seen * 9.0)) * 2.0
					for a in 4:
						var e := Vector2.from_angle(a * PI * 0.5) * z
						c.draw_rect(Rect2((q + e).round() - Vector2(1, 1), Vector2(3, 3)), Pix.RED)
				Pix.text(c, q + Vector2(r + 6, -4), "%d" % int(d), Color.WHITE if g.lock < 1.0 else Pix.RED)
				if f.hp < f.full:
					c.draw_rect(Rect2(q.x - 10, q.y - r - 8, 20, 2), Pix.INK)
					c.draw_rect(Rect2(q.x - 10, q.y - r - 8, 20.0 * f.hp / f.full, 2), Pix.RED)
				if d < 1050.0 and g.view != "top" and g.arm != "bomb" and not g.kit.deep():
					var l := _see(g.player.position + g.lead_to(f))
					if l.z > 0.0:
						_ring(c, Vector2(l.x, l.y), 4.0, Pix.GOLD)
			elif f.side == 1:
				_bracket(c, q, r, Color(col, 0.85 if d < 2600.0 else 0.45), 2.0)
			elif d > 60.0 and not f.mode in ["parked", "ashore"] and not g.ship.aboard():
				Pix.text(c, q + Vector2(0, -r - 9), f.t.title if not f.type in ["lander", "freighter", "airlift"] else (g.ship.sea.named[g.beach.ships.find(f)] if g.ship.on else "SHIP %d" % (g.beach.ships.find(f) + 1)), Color(col, 0.8), 1, 1)      # (the number of its bar)
		elif f == his:
			_edge(c, p, Color.WHITE, w, base_y, 8.0)
		elif not is_gun and (f.side == 1 or f.type in ["ferry", "lander", "freighter", "airlift"] and not g.ship.aboard()) and (f.kind != "site" or f == next) and not (f.type == "marcher" and many):
			_edge(c, p, col, w, base_y, 5.0 if f.hunt or f.meant(g.goal_of) else 4.0)
	for m in g.rockets:
		if not m.mine and not m.lost and m.target == g.player and fmod(seen, 0.2) < 0.13:
			var p := _see(m.position)
			if p.z > 0.0 and p.x > 5 and p.x < w - 5 and p.y > 5 and p.y < base_y - 5:
				_ring(c, Vector2(p.x, p.y), 5.0, Pix.RED)
				Pix.text(c, Vector2(p.x + 8, p.y - 4), "%d" % int(m.position.distance_to(g.player.position)), Pix.RED)
			else:
				_edge(c, p, Color.WHITE, w, base_y, 7.0)


## In sorties where their launchers only see what flies high: are we too high? Returns whether it said anything.
func _too_high(c: Control, y: float) -> bool:
	if not g.data.has("low") or g.state != "fly" or not g.foes.any(func(f: Foe) -> bool: return f.type == "sam" and f.alive() and not f.dark):
		return false
	if g.low_enough():
		Pix.text(c, Vector2(8, y), "TOO LOW FOR THEIR RADAR", Pix.GREEN)
	elif fmod(seen, 0.6) < 0.45:
		Pix.text(c, Vector2(8, y), "RADAR SEES YOU. GET LOWER", Pix.RED)
	return true


## A pointer to where the sortie wants us, when that is far away.
func _way(c: Control, w: float, h: float) -> void:
	var to := Vector3.INF
	var what := ""
	if g.goal_of == "home":
		to = g.field + Vector3.UP * 20.0
		if g.way_in != 0.0 and (g.player.position.z - g.field.z) * g.way_in < 900.0 and g.landing:      # round the mountain first
			to = g.field + Vector3(0, 320, g.way_in * 3600.0)
		if g.kit.berth() != Vector3.INF:
			to = g.kit.berth()
		what = Sorties.home_name(g.home_at)
	elif g.goal_of == "trip":
		to = g.middle + Vector3.UP * 40.0
		what = g.data.name
	elif g.goal_of == "raze":
		to = g.town.centre if not g.town.here.is_empty() else g.middle
		if g.player.position.distance_to(to) < 1800.0:
			return
		what = "CITY" if g.town.here.get("plots", []).size() > 600 else "TOWN"
	elif g.goal_of != "":
		var far := 2500.0
		for f in g.foes:
			if f.meant(g.goal_of) and f.alive():
				var d := f.position.distance_to(g.player.position)
				if to == Vector3.INF or d < far:
					far = d
					to = f.position
		if far < 2500.0:
			return
		what = "TARGET"
	if to == Vector3.INF or g.player.wheels:
		return
	var d := to.distance_to(g.player.position)
	if g.goal_of == "home" and d < 900.0:
		return
	var p := _see(to + Vector3.UP * d * 0.02)
	var edge := h * (0.78 if k > 0.5 else 0.94)
	var q := Vector2(p.x, p.y)
	if p.z < 0.0 or p.x < 14.0 or p.x > w - 14.0 or p.y < 34.0 or p.y > edge:
		var mid := Vector2(w * 0.5, h * 0.46)
		var out := (q - mid) * (1.0 if p.z > 0.0 else -1.0)
		if out.length() < 0.01:
			out = Vector2.DOWN
		q = mid + out * minf((w * 0.5 - 30.0) / maxf(absf(out.x), 0.01), (h * 0.30) / maxf(absf(out.y), 0.01))
	q = q.round()
	for i in 5:
		c.draw_rect(Rect2(q.x - i, q.y - 5 + i, i * 2 + 1, 1), Pix.GOLD)
		c.draw_rect(Rect2(q.x - i, q.y + 4 - i, i * 2 + 1, 1), Pix.GOLD)
	Pix.text(c, q + Vector2(0, -17), "%s %.1f KM" % [what, d / 1000.0], Pix.GOLD, 1, 1)


## Where a bomb would land if we let go now.
func _bomb_sight(c: Control) -> void:
	if g.arm != "bomb" or g.drop_at.is_empty() or g.player.wheels:
		return
	var at: Vector3 = g.drop_at[0]
	var secs: float = g.drop_at[1]
	if secs > 90.0:
		return
	var p := _see(at)
	var kind: Dictionary = Bomb.KINDS[g.kind]
	var col := Pix.GOLD if g.load_now.get(g.kind, 0) > 0 else Pix.DIM
	if g.strike.on_target() > 0:                      # red: that would hit
		col = Pix.RED
	if g.strike.pick:                                 # a guided one finds its own way to this
		var a := _see(g.strike.pick.position + Vector3.UP * 8.0)
		if a.z > 0.0:
			var o := Vector2(a.x, a.y).round()
			var z := 9.0 + absf(sin(seen * 6.0)) * 2.0
			for i in 4:
				var e := Vector2.from_angle(PI * 0.25 + i * PI * 0.5) * z
				Pix.line(c, o + e, o + e * 0.5, kind.col)
			Pix.text(c, o + Vector2(0, z + 1), "GUIDED TO %s" % g.strike.pick.t.title, kind.col, 1, 1)
	if p.z < 0.0:
		return
	var q := Vector2(p.x, p.y)
	var low := size.y * (0.76 if k > 0.5 else 0.97)
	if q.y > low:                                     # under our own nose: an arrow says so
		Pix.text(c, Vector2(clampf(q.x, 40.0, size.x - 40.0), low - 12.0), "V  %.0f S" % secs, col, 1, 1)
		return
	var per := absf(_see(at + g.cam.global_basis.x * float(kind.ring)).x - q.x)
	var r := clampf(per, 6.0, 90.0)
	var squash := clampf(absf(g.cam.global_basis.z.y) + 0.25, 0.3, 1.0)
	var dots := 28 if r < 45.0 else 52
	for i in dots:
		var e := Vector2.from_angle(i * TAU / dots + seen * 0.4) * r
		c.draw_rect(Rect2((q + Vector2(e.x, e.y * squash)).round(), Vector2.ONE), col)
	_cross(c, q.round(), col)
	Pix.text(c, q + Vector2(r + 5, -4), "%.0f S" % secs, col)
	var n := _see(g.player.position + g.player.vel.normalized() * 1500.0)
	if n.z > 0.0 and g.view != "top":
		var from := Vector2(n.x, n.y)
		var way := q - from
		for i in 12:
			if i % 2 == 0:
				Pix.line(c, from + way * (0.10 + i * 0.065), from + way * (0.10 + (i + 1) * 0.065), Color(col, 0.55))


## Through the bomb sight: the cross lies where a bomb let go now would land. Beside the eyepiece: what the bombardier needs to know.
func _eyepiece(c: Control, w: float, h: float) -> void:
	var s := g.strike
	var mid := Vector2(w, h) * 0.5
	var big := h * 0.485 * lerpf(0.15, 1.0, g.scoped())
	var ink := Color(0.05, 0.05, 0.05, 0.9) if not g.world.day in ["night", "burning"] else Color(1.0, 0.45, 0.25, 0.9)
	var on := s.on_target()
	var hit := on > 0
	var blink := fmod(seen, 0.3) < 0.18
	if not g.drop_at.is_empty():
		var q := _see(g.drop_at[0])
		var o := Vector2(clampf(q.x, mid.x - big, mid.x + big), clampf(q.y, mid.y - big, mid.y + big)).round()
		var col := Pix.RED if hit else ink
		for f in g.foes:                              # the targets, in small brackets
			if f.side == 1 and f.alive() and f.kind in Foe.GROUND and (f.meant(g.goal_of) or f == s.pick) and f != g.choice.who:
				var t := _see(f.position + Vector3.UP * f.foot.size.y * 0.3)
				if t.z > 0.0 and Vector2(t.x, t.y).distance_to(mid) < big - 8.0:
					_bracket(c, Vector2(t.x, t.y).round(), 7.0, Pix.GOLD if f != s.pick else Bomb.KINDS.smart.col, 3.0)
		var his := g.choice.for_bombs()
		if his:                                       # what he has picked
			var t := _see(Choice.middle(his))
			if t.z > 0.0 and Vector2(t.x, t.y).distance_to(mid) < big - 8.0:
				var z := 9.0 + absf(sin(seen * 6.0)) * 2.0
				_bracket(c, Vector2(t.x, t.y).round(), z, Color.WHITE if his != s.pick else Bomb.KINDS.smart.col, 4.0)
				Pix.text(c, Vector2(t.x, t.y + z + 3.0), his.t.title, Color.WHITE, 1, 1)
		_chord(c, mid, big, o, true, 7.0, col)
		_chord(c, mid, big, o, false, 7.0, col)
		for i in range(1, 9):                         # marks along the line of flight: a second of flight each
			var ahead := _see((g.drop_at[0] as Vector3) + Vector3(g.player.vel.x, 0, g.player.vel.z) * i)
			if ahead.z > 0.0 and Vector2(ahead.x, ahead.y).distance_to(mid) < big - 3.0:
				var z := 5.0 if i % 5 else 9.0
				Pix.line(c, Vector2(ahead.x - z, ahead.y).round(), Vector2(ahead.x + z, ahead.y).round(), col)
		var r := absf(_see((g.drop_at[0] as Vector3) + g.cam.global_basis.x * float(Bomb.KINDS[g.kind].ring)).x - q.x)
		for i in 60:                                  # how far it reaches
			var e := o + Vector2.from_angle(i * TAU / 60.0) * Vector2(r, r * clampf(absf(g.cam.global_basis.z.y), 0.25, 1.0))
			if i % 2 == 0 and e.distance_to(mid) < big - 2.0:
				c.draw_rect(Rect2(e.round(), Vector2.ONE), col)
		if on == 2 and blink:
			c.draw_rect(Rect2(o.x - 17, o.y + 14, 34, 12), Color(0.75, 0.08, 0.06, 0.88))
			Pix.text(c, o + Vector2(0, 16), "DROP", Color.WHITE, 1, 1, false)
		var up := s.line_up()
		if not up.is_empty() and on < 2:              # which way, and how long
			var secs: float = float(up[1]) / maxf(g.player.speed, 1.0)
			var off: float = up[2]
			var line := "DROP IN %d S" % int(ceilf(secs)) if secs < 40.0 else "%.1f KM" % (float(up[1]) / 1000.0)
			var y := mid.y + big * 0.62
			c.draw_rect(Rect2(mid.x - 48, y - 3, 96, 22 if absf(off) > 12.0 else 12), Color(0.02, 0.03, 0.05, 0.55))
			Pix.text(c, Vector2(mid.x, y), line, Pix.GOLD, 1, 1)
			if absf(off) > 12.0:
				Pix.text(c, Vector2(mid.x, y + 10), "%d M %s" % [int(absf(off)), "RIGHT >" if off > 0.0 else "LEFT"] if off > 0.0 else "< %d M LEFT" % int(absf(off)), Pix.PAPER, 1, 1)
	# ---- beside it
	Pix.panel(c, Rect2(map.position - Vector2(2, 2), map.size + Vector2(4, 4)), Color(0, 0, 0, 0))
	blips(c, map.position + map.size * 0.5, map.size)
	var x := 8.0
	var y := h - 98.0
	if g.player.by_lever:
		Pix.text(c, Vector2(x, y + 30), "THR", Pix.DIM)
		Pix.text(c, Vector2(x + 24, y + 30), _power_word(), Pix.PAPER)
	_levers(c, Vector2(x, y - 12), true)
	Pix.text(c, Vector2(x, y), "ALT", Pix.DIM)
	Pix.text(c, Vector2(x + 24, y), "%d M" % int(g.player.position.y), Pix.PAPER)
	Pix.text(c, Vector2(x, y + 10), "SPD", Pix.DIM)
	Pix.text(c, Vector2(x + 24, y + 10), "%d MPH" % Pix.mph(g.player.speed), Pix.PAPER)
	Pix.text(c, Vector2(x, y + 20), "HDG", Pix.DIM)
	Pix.text(c, Vector2(x + 24, y + 20), "%03d" % int(fposmod(rad_to_deg(atan2(g.player.ahead().x, -g.player.ahead().z)), 360.0)), Pix.PAPER)
	var n: int = g.load_now.size()
	y = h - 14.0 - n * 11.0
	for k2: String in g.load_now:                     # the bomb bay
		var mine: bool = k2 == g.kind and g.arm == "bomb"
		var left: int = g.load_now[k2]
		if mine:
			c.draw_rect(Rect2(w - 68, y - 2, 63, 11), Color(Pix.FIRE, 0.9))
		Pix.text(c, Vector2(w - 65, y), Bomb.KINDS[k2].one, Color.WHITE if mine else (Bomb.KINDS[k2].col if left > 0 else Color(0.35, 0.37, 0.44)))
		Pix.text(c, Vector2(w - 8, y), str(left), Color.WHITE if mine else (Pix.PAPER if left > 0 else Pix.RED), 1, 2)
		y += 11.0


## Binoculars: how near, which way, and every runway there is to see, by its name. One that is out of the picture gets a word at the edge.
func _binoculars(c: Control, w: float, h: float) -> void:
	var s := g.spy
	var o := (Vector2(w, h) * 0.5).round()
	var ink := Color(1, 1, 1, 0.8)
	for q: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		Pix.line(c, o + q * 5.0, o + q * 13.0, ink)
	c.draw_rect(Rect2(o, Vector2.ONE), ink)
	for sx: float in [-1.0, 1.0]:                     # the corners of the glass
		for sy: float in [-1.0, 1.0]:
			var e := o + Vector2(sx * minf(w * 0.5 - 88.0, h * 0.66), sy * (h * 0.5 - 62.0))
			Pix.line(c, e, e - Vector2(sx * 16.0, 0), Color(ink, 0.55))
			Pix.line(c, e, e - Vector2(0, sy * 11.0), Color(ink, 0.55))
	var d := -g.cam.global_basis.z
	Pix.text(c, Vector2(o.x, h - 57), "ZOOM %d   %s %03d" % [roundi(s.power), AirMap.compass(Vector2(d.x, d.z)), posmod(roundi(rad_to_deg(atan2(d.x, -d.z))), 360)], Pix.PAPER, 1, 1)
	if s.since < 6.0:
		Pix.text(c, Vector2(o.x, h - 14), "R STICK: LOOK   DPAD UP DOWN: ZOOM   Y: BACK" if Main.by_pad else "MOUSE: LOOK   WHEEL: ZOOM   V: BACK", Color(Pix.DIM, 0.95), 1, 1)
	var pointed := false
	for q: Dictionary in AirMap.airfields(g):
		if float(q.far) > 16000.0:
			continue
		var at: Vector3 = q.at + Vector3.UP * (14.0 - float(q.far) * float(q.far) / 5200000.0)      # (the world curves away)
		var p := _see(at)
		var col: Color = AirMap.BLUE if q.ours else AirMap.RED
		if p.z > 0.0 and p.x > 8 and p.x < w - 8 and p.y > 30 and p.y < h - 62.0:
			var say: String = AirMap.km(q.far) + ("" if q.ours else "  THEIRS")
			var half := maxf(Pix.wide(q.name), Pix.wide(say)) * 0.5 + 4.0
			var up := maxf(p.y - 38.0, 38.0 if g.saying.is_empty() else 84.0)      # (clear of the radio)
			var x := clampf(p.x, half, w - half)
			Pix.text(c, Vector2(x, up), q.name, Pix.PAPER, 1, 1)
			Pix.text(c, Vector2(x, up + 10.0), say, col.lightened(0.25), 1, 1)
			for i in 5:                               # an arrow down to it
				c.draw_rect(Rect2(roundf(p.x) - 4.0 + i, maxf(p.y - 13.0, up + 21.0) + i, 9.0 - i * 2.0, 1), col.lightened(0.25))
		elif q.home and not pointed:                  # (only to the nearest)
			pointed = true
			var l := (g.cam.global_basis.inverse() * (at - g.cam.position)).normalized()
			var left := l.x < 0.0
			Pix.text(c, Vector2(12.0 if left else w - 12.0, h * 0.44), ("< %s %s" if left else "%s %s >") % [q.name, AirMap.km(q.far)], col.lightened(0.25), 1, 0 if left else 2)


## A straight line through o across the round glass, with a gap round o.
func _chord(c: Control, mid: Vector2, big: float, o: Vector2, flat: bool, gap: float, col: Color) -> void:
	var d := (o - mid).y if flat else (o - mid).x
	var half := sqrt(maxf(big * big - d * d, 0.0))
	var a := (mid.x if flat else mid.y) - half
	var b := (mid.x if flat else mid.y) + half
	var at := o.x if flat else o.y
	for e: Array in [[a, at - gap], [at + gap, b]]:
		if e[1] > e[0]:
			Pix.line(c, Vector2(e[0], o.y) if flat else Vector2(o.x, e[0]), Vector2(e[1], o.y) if flat else Vector2(o.x, e[1]), col)
	c.draw_rect(Rect2(o, Vector2.ONE), col)


## What the pictures from the bomb camera and the shell camera have in common: how they jump in, lines, corners, a red lamp.
func _far_picture(c: Control, w: float, h: float, since: float, ink: Color) -> void:
	if since < 0.22:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(seen * 60.0)
		for i in 26:
			c.draw_rect(Rect2(0, rng.randf() * h, w, rng.randf_range(1, 7)), Color(0.8, 0.9, 0.86, rng.randf_range(0.10, 0.45)))
	for y in range(0, int(h), 3):
		c.draw_rect(Rect2(0, y, w, 1), Color(0, 0, 0, 0.09))
	var m := Vector2(18, 34)
	for sx: float in [0.0, 1.0]:
		for sy: float in [0.0, 1.0]:
			var e := Vector2(lerpf(m.x, w - m.x - 1.0, sx), lerpf(m.y, h - 17.0, sy)).round()
			Pix.line(c, e, e + Vector2(16.0 * (1.0 - 2.0 * sx), 0), ink)
			Pix.line(c, e, e + Vector2(0, 11.0 * (1.0 - 2.0 * sy)), ink)
	if fmod(seen, 1.0) < 0.6:
		c.draw_rect(Rect2(24, h - 29, 5, 5), Pix.RED)


func _round_it(c: Control, w: float, h: float, ink: Color) -> void:
	Pix.text(c, Vector2(w * 0.5, h - 13), "LEFT STICK: ROUND IT   L2: NEARER   R2: FURTHER" if Main.by_pad else "MOUSE: ROUND IT   WHEEL: NEARER, FURTHER   RIGHT MOUSE: ZOOM", Color(ink, 0.8), 1, 1)


## The picture that goes with his shell or his missile (shell_cam.gd): how far it still has to go, then what it did; and how the gun is doing meanwhile.
func _shell_camera(c: Control, w: float, h: float) -> void:
	var s := g.shell_eye()
	var ink := Color(0.90, 0.96, 0.92, 0.92)
	_far_picture(c, w, h, s.since, ink)
	Pix.text(c, Vector2(33, h - 31), s.what + " CAMERA", ink)
	var full: float = s.post.loaded_share()           # (less than nothing: a gun that has nothing to load)
	if full >= 0.0:
		Pix.text(c, Vector2(w - 72, h - 31), "LOAD", Color(ink, 0.7), 1, 2)
		Pix.bar(c, Vector2(w - 67, h - 30), 8, full, Pix.GREEN if full >= 1.0 else Pix.GOLD)
	if s.since < 5.0 or not s.by_hand:
		_round_it(c, w, h, ink)
	if s.flies():
		var q := _see(s.head)
		if q.z > 0.0:
			var o := Vector2(q.x, q.y).round()
			_bracket(c, o, 9.0, ink, 4.0)
			Pix.text(c, o + Vector2(14, -9), "%.1f S" % s.left, Pix.GOLD if s.left > 1.0 else Pix.RED)
			Pix.text(c, o + Vector2(14, 1), "%d M" % (roundi(s.away / 10.0) * 10), ink)
	elif s.hit_age < 90.0 and s.call != "":
		var wide := Pix.wide(s.call, 2) + 14.0
		var ship: bool = is_instance_valid(s.hit_ship)
		c.draw_rect(Rect2(roundf(w * 0.5 - wide * 0.5), h - 74, wide, 33 if ship else 24), Color(0.02, 0.03, 0.05, 0.62))
		Pix.text(c, Vector2(w * 0.5, h - 71), s.call, s.call_col, 2, 1)
		if ship:                                      # what it has left
			var cells := int((wide - 10.0) / 5.0)
			Pix.bar(c, Vector2(roundf(w * 0.5 - cells * 2.5), h - 50), cells, clampf(s.hit_ship.hp / s.hit_ship.full, 0.0, 1.0), Pix.RED)


## The picture from the bomb camera: a frame, how far it still has to fall, and afterwards what it did.
func _bomb_camera(c: Control, w: float, h: float) -> void:
	var s := g.strike
	var ink := Color(0.90, 0.96, 0.92, 0.92)
	_far_picture(c, w, h, s.watch_t, ink)
	var falls: bool = s.eye != null and is_instance_valid(s.eye) and not s.with_dart
	if s.with_dart:
		Pix.text(c, Vector2(33, h - 31), Strike.DARTS[s.hit_kind if s.dart == null else Strike.sort_of(s.dart)] + " CAMERA", ink)
	else:
		var what: String = Bomb.KINDS[s.eye.kind if falls else s.hit_kind].one
		Pix.text(c, Vector2(33, h - 31), "BOMB CAMERA" + ("  " + what if what != "" else ""), ink)
	Pix.text(c, Vector2(w - 24, h - 31), "ON AUTOPILOT  %d M" % int(g.player.position.y), Color(ink, 0.7), 1, 2)
	if s.watch_t < 5.0 or not s.by_hand:
		_round_it(c, w, h, ink)
	if falls:
		var b := s.eye
		var secs := b.left()
		var q := _see(b.position + b.vel.normalized() * 3.0)
		if q.z > 0.0:
			var o := Vector2(q.x, q.y).round()
			_bracket(c, o, 11.0, ink, 4.0)
			Pix.text(c, o + Vector2(16, -9), "%.1f S" % secs, Pix.GOLD if secs > 2.0 else Pix.RED)
			Pix.text(c, o + Vector2(16, 1), "%d M" % maxi(int(b.position.y - World.floor_y(b.position.x, b.position.z)), 0), ink)
		if b.goal and is_instance_valid(b.goal) and b.goal.alive():
			var a := _see(b.goal.position + Vector3.UP * 6.0)
			if a.z > 0.0:
				_ring(c, Vector2(a.x, a.y), 9.0, Bomb.KINDS.smart.col)
	if s.with_dart and s.dart != null:
		var q := _see(s.head)
		var to := s.dart_left()
		if q.z > 0.0:
			var o := Vector2(q.x, q.y).round()
			_bracket(c, o, 9.0, ink, 4.0)
			if to < 90000.0:
				var secs := to / maxf(s.speed.length(), 1.0)
				Pix.text(c, o + Vector2(14, -9), "%.1f S" % secs, Pix.GOLD if secs > 1.0 else Pix.RED)
				Pix.text(c, o + Vector2(14, 1), "%d M" % (roundi(to / 10.0) * 10), ink)
		if is_instance_valid(s.dart_to) and s.dart_to.alive():
			var a := _see(s.dart_to.position)
			if a.z > 0.0:
				_ring(c, Vector2(a.x, a.y), 9.0, Pix.RED)
	var y := h - 44.0 - s.report.size() * 11.0
	for r: Array in s.report:
		c.draw_rect(Rect2(21, y - 2, Pix.wide(r[0]) + 7.0, 11), Color(0.02, 0.03, 0.05, 0.62))
		Pix.text(c, Vector2(24, y), r[0], r[1])
		y += 11.0


## The way down: gates in the air to the runway's near end, and two lamps that say high or low.
func _glide(c: Control, h: float) -> void:
	var p := g.player
	if p.wheels or not (p.gear_out or g.landing) or g.kit.soft(p.position):      # (or he is coming down on the water)
		return
	var dz := p.position.z - g.field.z
	var side := signf(dz)
	if g.way_in != 0.0 and side != g.way_in:          # there is a mountain on this side
		if g.landing and dz * side > 300.0:
			Pix.text(c, Vector2(size.x * 0.5, h * 0.34), "MOUNTAIN AHEAD.  COME IN FROM THE %s" % ("SOUTH" if g.way_in > 0.0 else "NORTH"), Pix.GOLD, 1, 1)
		return
	var out := absf(dz) - 470.0
	if out < -200.0 or out > 9000.0 or absf(p.position.x - g.field.x) > 4000.0:
		return
	var up := g.field.y + 5.0
	var slope := g.slope()
	var glides := g.player.rocket                     # no engine: a steeper way down, wheels late, flaps last
	if g.view != "top":
		for i in 9 if not glides else 12:
			var d := 200.0 + i * 420.0
			if d > out - 60.0:
				break
			gate(c, Vector3(g.field.x, up + d * slope, g.field.z + side * (470.0 + d)), Vector3(26.0, 0, 0), 15.0, 0.85 - i * 0.07)
	if out < 5000.0 and p.ahead().z * side < -0.5:
		var off := (rad_to_deg(atan2(p.position.y - p.leg - up, maxf(out + 150.0, 60.0))) - rad_to_deg(atan(slope))) * (1.0 if not glides else 0.55)
		var say := "ON THE PATH"
		var col := Pix.GREEN
		if off > 1.0:
			say = "TOO HIGH" if not glides else "TOO HIGH.  %s: AIR BRAKE" % Main.key("brake")
			col = Pix.GOLD
		elif off < -0.9 and out > 0.0:
			say = "TOO LOW"
			col = Pix.RED
		var least := p.stall_speed()
		if g.hands.wheels_gone:
			say = "NO WHEELS LEFT." + ("  HOLD %s TO SKIP" % Main.key("look") if not g.choice.takes_look() else "")
			col = Pix.RED
		elif not p.gear_out and glides and out > 2200.0:
			pass
		elif not p.gear_out:
			say = "WHEELS UP!  %s" % Main.key("gear")
			col = Pix.RED if fmod(seen, 0.5) < 0.3 else Pix.GOLD
		elif p.speed < least * 1.12 and p.hover < 0.1 and p.nozzle < 0.2:
			say = "TOO SLOW.  MORE POWER" if not glides else "TOO SLOW.  NOSE DOWN"
			col = Pix.RED if fmod(seen, 0.5) < 0.3 else Pix.GOLD
		elif p.notch < 3 and not p.jump and not Snd.easy() and not g.hands.flaps_gone and out < (3600.0 if not glides else 300.0) and p.ias * 3.6 < float(g.plane.flaps[2]) * 0.97:
			say = "FLAPS TO LANDING  %s" % Main.key("flap_down")
			col = Pix.GOLD
		elif p.speed > 105.0 and not glides:
			say = "TOO FAST"
			col = Pix.GOLD
		Pix.text(c, Vector2(size.x * 0.5, h * 0.34), say, col, 1, 1)


## One gate in the air, its four corners. across: from its middle to one side, tall: half as high as it is.
func gate(c: Control, mid: Vector3, across: Vector3, tall: float, strong: float) -> void:
	var pts := []
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var q := _see(mid + across * e.x + Vector3.UP * tall * e.y)
		if q.z < 0.0:
			return
		pts.append(Vector2(q.x, q.y))
	if (pts[0] as Vector2).distance_to(pts[1]) > 3.0:
		for j in 4:
			Pix.line(c, pts[j], (pts[j] as Vector2).lerp(pts[(j + 1) % 4], 0.28), Color(0.45, 1.0, 0.65, strong))
			Pix.line(c, pts[j], (pts[j] as Vector2).lerp(pts[(j + 3) % 4], 0.28), Color(0.45, 1.0, 0.65, strong))


func _bracket(c: Control, q: Vector2, r: float, col: Color, leg: float) -> void:
	r = roundf(r)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var e := q + Vector2(sx * r, sy * r)
			Pix.line(c, e, e - Vector2(sx * leg, 0), col)
			Pix.line(c, e, e - Vector2(0, sy * leg), col)


func _ring(c: Control, q: Vector2, r: float, col: Color) -> void:
	for i in 16:
		c.draw_rect(Rect2((q + Vector2.from_angle(i * TAU / 16.0) * r).round(), Vector2.ONE), col)


func _edge(c: Control, p: Vector3, col: Color, w: float, h: float, z: float) -> void:
	var mid := Vector2(w * 0.5, h * 0.5)
	var d := Vector2(p.x, p.y) - mid
	if p.z < 0.0:
		d = -d
	if d.length() < 0.01:
		d = Vector2.DOWN
	var s := minf((mid.x - 6.0) / maxf(absf(d.x), 0.01), (mid.y - 6.0) / maxf(absf(d.y), 0.01))
	var q := (mid + d * s).round()
	c.draw_rect(Rect2(q - Vector2(z, z) * 0.5 - Vector2.ONE, Vector2(z + 2, z + 2)), Pix.INK)
	c.draw_rect(Rect2(q - Vector2(z, z) * 0.5, Vector2(z, z)), col)


## A missile is on its way to him: what helps against it. At a gun on the ground, on the ship and on the runway nothing does, and then it says whom it is after.
func against_it() -> String:
	if g.seats.at == "post":
		return "IT IS LOCKED ON TO YOUR GUN"
	if g.ship.aboard():
		return "IT IS LOCKED ON TO YOUR SHIP"
	if g.plane.has("flares"):
		return "%s: FLARES" % Main.key("roll")
	return "%s: ROLL" % Main.key("roll") if not g.player.wheels else "IT IS LOCKED ON TO YOU"


func _edges(c: Control, w: float, h: float) -> void:
	if g.state != "fly":
		return
	var y := h * 0.36
	if g.rockets_at_me() > 0 and fmod(seen, 0.32) < 0.2:
		c.draw_rect(Rect2(w * 0.5 - 38, y - 15, 76, 12), Color(0.75, 0.08, 0.06, 0.88))
		Pix.text(c, Vector2(w * 0.5, y - 13), "MISSILE", Color.WHITE, 1, 1, false)
		Pix.text(c, Vector2(w * 0.5, y - 1), against_it(), Pix.PAPER, 1, 1)
	elif g.pull_up and not g.player.wheels and fmod(seen, 0.32) < 0.2:
		c.draw_rect(Rect2(w * 0.5 - 38, y - 15, 76, 12), Color(0.75, 0.08, 0.06, 0.88))
		Pix.text(c, Vector2(w * 0.5, y - 13), "PULL UP", Color.WHITE, 1, 1, false)
	elif g.player.stalled and not g.seats.gunning() and not g.player.wheels and g.player.position.y < 14000.0 and fmod(seen, 0.4) < 0.26:
		c.draw_rect(Rect2(w * 0.5 - 38, y - 15, 76, 12), Color(0.75, 0.08, 0.06, 0.88))
		Pix.text(c, Vector2(w * 0.5, y - 13), "STALL" if g.player.rotor == null else "SETTLING", Color.WHITE, 1, 1, false)
		if g.player.rotor:
			Pix.text(c, Vector2(w * 0.5, y - 1), "FLY FORWARD, OUT OF YOUR OWN WASH", Pix.PAPER, 1, 1)
	elif g.jammed and k < 0.5:
		Pix.text(c, Vector2(w * 0.5, y - 13), "GUN TOO HOT", Color(Pix.FIRE, 0.9), 1, 1)


func _radio(c: Control, w: float) -> void:
	if g.saying.is_empty():
		return
	var full: String = g.saying.text
	var face := "res://art/face_%s.png" % (g.saying.who as String).to_lower()
	var lines := Pix.wrap(full, 36)
	var wide := 262.0
	var tall := maxf(17.0 + lines.size() * 9.0, 34.0)
	var x := roundf(w * 0.5 - wide * 0.5)
	var y := 37.0
	var pop := clampf(g.said_t * 7.0, 0.0, 1.0)
	Pix.panel(c, Rect2(x, y + (1.0 - pop) * 5.0, wide, tall), Color(0.04, 0.06, 0.11, 0.84 * pop), Color(0.34, 0.42, 0.54, pop))
	var who: String = g.saying.who
	var col: Color = {"HAVEN": Pix.GOLD, "BISHOP": Pix.BLUE, "SABLE": Color(0.80, 0.52, 1.0), "FERRY": Color(0.6, 1.0, 0.8), "HAMMER": Color(1.0, 0.62, 0.34), "MARLOW": Color(0.98, 0.82, 0.52), "LIMPET": Color(0.45, 0.92, 1.0), "CHIEF": Color(1.0, 0.56, 0.40)}[who]
	var tx := x + 7.0
	if not faces.has(who):
		faces[who] = load(face) if ResourceLoader.exists(face) else null
	if faces[who]:
		c.draw_texture_rect(faces[who], Rect2(x + 4, y + 4, 26, 26), false, Color(1, 1, 1, pop))
		tx = x + 35.0
	Pix.text(c, Vector2(tx, y + 4), who, Color(col, pop))
	for i in 14:                                      # the voice, moving
		var t := absf(sin(g.said_t * (9.0 + i * 1.7) + i * 2.1)) * (1.0 if g.said_t < g.saying.long else 0.0)
		var b := 1.0 + roundf(t * 5.0)
		c.draw_rect(Rect2(x + wide - 36 + i * 2, y + 8 - floorf(b * 0.5), 1, b), Color(col, 0.8 * pop))
	var left := int(full.length() * typed) + 1
	for i in lines.size():
		Pix.text(c, Vector2(tx, y + 14 + i * 9), lines[i].left(maxi(left, 0)), Color(Pix.PAPER, pop))
		left -= lines[i].length() + 1


func _hint(c: Control, w: float, h: float) -> void:
	if g.player.rotor and g.hint in ["bomb", "gun", "missile", "roll", "boost", "steer", "view"]:      # (what a sortie tells a jet)
		g.hint = "podfire" if g.hint in ["bomb", "gun", "missile"] else ("blades" if not Snd.both() else "bothup")
	elif g.player.pods and g.hint == "gun":
		g.hint = "crew"
	if g.seats.dome() and g.hint in ["podfire", "blades", "crew", "steady", "lift", "bothup", "bothtail", "bothstop", "hop", "hopin"]:
		g.hint = "tail"
	var t: String = {
		"boost": "HOLD %s: FULL THROTTLE" % Main.key("boost"),
		"kit_roc_home": "%s: BACK INTO THE CLAW" % Main.key("seat"),
		"power": "%s: MORE ENGINE  %s: LESS.  IT STAYS" % [Main.key("boost"), Main.key("less")],
		"post": "%s: AIM  %s: FIRE  %s: ZOOM.  AHEAD OF THEM: THE GOLD RING" % [Main.key("aim"), Main.key("fire"), Main.key("zoom")],
		"shiphelm": "%s: STEER HER.  UP AND DOWN: FASTER, SLOWER" % Main.key("steer"),
		"shipturns": "TORPEDO!  %s: TURN THE BOW TOWARDS IT" % Main.key("steer"),
		"shipseat": "%s: TO THE BIG GUNS, THE FLAK, BACK TO THE BRIDGE" % Main.key("seat"),
		"shipfire": "%s: AIM AT THE GOLD RING  %s: ALL THAT ARE LOADED" % [Main.key("aim"), Main.key("fire")],
		"shipone": "%s: ONE BARREL, TO FIND THE RANGE" % Main.key("rocket"),
		"shipflak": "HOLD %s: ALL GUNS ON THIS SIDE.  THE GOLD RINGS" % Main.key("fire"),
		"shipsmoke": "THEY FIND THE RANGE.  TURN, OR %s: SMOKE" % Main.key("flap_up"),
		"shipparty": "%s: FIRES, PUMPS OR GUNS FIRST" % Main.key("flap_down"),
		"shipjet": "%s: TAKE THE JUMP JET ON THE STERN" % Main.key("swap"),
		"jethome": "NEAR THE SHIP, %s: LAND ON HER" % Main.key("seat"),
		"shipcard": "%s OR %s: YOUR CHOICE" % [Main.key("swap_back"), Main.key("swap")],
		"seat": "%s: %s" % [Main.key("seat"), "TO THE GUNS" if g.plane.has("gunship") else "TAIL GUNNER'S SEAT"],
		"gunship": "%s: AIM  %s: FIRE  %s: OTHER GUN" % [Main.key("aim"), Main.key("fire"), Main.key("guns")],
		"tail": "%s: AIM  %s: FIRE.  LEAD THEM: THE GOLD RING" % [Main.key("aim"), Main.key("fire")],
		"lift": ("HOLD %s: UP" % Main.key("boost")) if not Snd.easy() else "HOLD %s: OFF THE GROUND AND FORWARD" % Main.key("boost"),
		"blades": ("%s: HOW FAST.  %s: TURN, UP AND DOWN" % [Main.key("boost"), Main.key("steer")]) if Snd.easy() else ("%s: UP  %s: DOWN.  LET GO: IT KEEPS ITS HEIGHT" % [Main.key("boost"), Main.key("less")] if not g.player.bare else "%s %s: THE BLADES.  %s: PEDALS" % [Main.key("boost"), Main.key("less"), "RIGHT STICK" if Main.by_pad else Main.key("rudder")]),
		"bothup": "%s: UP, DOWN.  RIGHT STICK AWAY: FORWARD" % ("LEFT STICK" if not Snd.opt.pull else "R2  L2"),
		"bothtail": "LEFT STICK < >: THE TAIL.  RIGHT STICK < >: LEAN",
		"bothstop": "HOLD %s: IT STOPS AND STANDS" % Main.key("brake") + (".  MORE HELP: PAUSE, OPTIONS" if int(Snd.opt.heli) == 0 else ".  NO HELP: PAUSE, OPTIONS"),
		"podfire": "HOLD %s: ROCKETS, WHERE THE RING IS.  %s: MISSILE" % [Main.key("fire"), Main.key("rocket")],
		"crew": "%s: HOLD FIRE, FIRE AT WILL.  %s: TAKE A GUN YOURSELF" % [Main.key("swap" if g.player.rotor else "fire"), Main.key("seat")],
		"steady": "CIRCLE LOW: FORWARD.  HOLD %s: ZOOM, AND IT STAYS" % Main.key("zoom"),
		"flaps": "TIGHT TURN?  %s: COMBAT FLAPS" % Main.key("flap_down"),

		"ignite": "%s: LIGHT THE ENGINES" % Main.key("rocket"),
		"nose": "%s: BRING THE DOT BACK INTO THE RING" % Main.key("steer"),
		"stage": "%s: DROP THE SIDE BOOSTERS" % Main.key("rocket"),
		"fins": "%s: MOVE OVER THE PLATFORM" % Main.key("steer"),
		"burn": "HOLD %s: ENGINE.  KEEP HOLDING TILL IT STANDS" % Main.key("rocket"),
		"drop": "%s: LET GO" % Main.key("rocket"),
		"quick": "SEEN ENOUGH?  %s: TIME RUNS FASTER" % Main.key("roll"),
		"chamber": "%s: ONE MORE CHAMBER  %s: ONE LESS" % [Main.key("rocket"), Main.key("less")],
		"smalljets": "NO AIR LEFT.  %s: THE SMALL JETS TURN YOU" % (Main.key("aim") if Snd.aims() else Main.key("steer")),
		"rudder": "PRESS THE RIGHT STICK IN: RUDDER",
		"hop": "%s: HOVER.  %s: FLY ON" % [Main.key("flap_down"), Main.key("flap_up")],
		"hopin": (("L STICK: UP, DOWN, TURN.  R STICK: MOVE" if not Snd.opt.pull else "R2 L2: UP, DOWN.  L STICK: TURN.  R: MOVE")) if g.hovers() else ("%s: HOW FAST.  %s: TURN, UP AND DOWN" % [Main.key("boost"), Main.key("steer")] if Snd.easy() else "%s: UP  %s: DOWN.  LET GO: IT STANDS" % [Main.key("boost"), Main.key("less")]),
		"jump": ("%s: NOZZLES DOWN.  HALF THROTTLE: IT HOVERS" if not g.player.pods else "%s: ROTORS UP.  HALF THROTTLE: IT HOVERS") % Main.key("flap_down"),
		"pull": "%s: PULL UP AND FLY" % Main.key("climb") if not Snd.aims() else "%s: RAISE THE CIRCLE" % Main.key("aim"),
		"steer": ("%s: POINT.  THE JET FLIES TO THE CIRCLE" % Main.key("aim")) if Snd.aims() else ("%s: STEER" % Main.key("steer")) if Snd.easy() else ("%s: LEFT AND RIGHT ROLL.  THEN PULL: %s" % [Main.key("steer"), Main.key("climb")]),
		"bomb": "%s: BOMBS.  THEN %s WHEN THE RING IS RED" % [Main.key("swap"), Main.key("rocket")] if g.arm != "bomb" else ("%s DROPS A BOMB WHERE THE RING IS.  %s: OTHER BOMBS" % [Main.key("rocket"), Main.key("swap")] if g.view != "chase" or not g.big_plane() else "%s: BOMB SIGHT.  %s DROPS.  %s: OTHER BOMBS" % [Main.key("view"), Main.key("rocket"), Main.key("swap")]),
		"shellcam": "HOLD %s: FOLLOW THE %s.  %s: LOOK ROUND IT" % [Main.key("look"), g.shell_eye().what, "LEFT STICK" if Main.by_pad else "MOUSE"],
		"dartcam": "HOLD %s: GO WITH IT.  %s: LOOK ROUND IT" % [Main.key("look"), "LEFT STICK" if Main.by_pad else "MOUSE"],
		"bombcam": "HOLD %s: FOLLOW THE BOMB.  %s: LOOK ROUND IT" % [Main.key("look"), "LEFT STICK" if Main.by_pad else "MOUSE"],
		"gear": "%s: WHEELS.  FOLLOW THE GREEN GATES" % Main.key("gear") if g.kit.berth() == Vector3.INF else "GO TO THE GREEN RING, AND LIE STILL THERE",      # (PETREL and ROC have no wheels)
		"gun": "HOLD %s: GUN.  AIM AT THE GOLD RING" % Main.key("fire"),
		"missile": "WAIT FOR THE LOCK, THEN %s: MISSILE" % Main.key("rocket"),
		"view": ("%s: COCKPIT, OVERHEAD OR CHASE VIEW" if not g.big_plane() else "%s: BOMB SIGHT, COCKPIT, OVERHEAD OR CHASE VIEW") % Main.key("view"),
		"roll": ("%s: BARREL ROLL.  THROWS OFF GUNS AND MISSILES" if not g.plane.has("flares") else "%s: FLARES.  THEY FOOL MISSILES") % Main.key("roll"),
	}.get(g.hint, "")
	for q: Array in g.kit.tips():
		if q[0] == g.hint:
			t = q[2]
	if t == "" or g.ship.aboard() and g.hint != "shipcard" and not g.ship.sea.card.is_empty():
		return
	var y := (h - 62.0 if (not g.aim.on() or g.player.wheels) and g.player.rotor == null else h - 22.0) if k < 0.35 else h - 89.0
	if g.seats.gunning():
		y = h - 34.0 if not g.seats.at in ["post", "ship"] else (h - 66.0 if g.seats.at == "post" else (h - 31.0 if g.ship.sea.card.is_empty() else h - 124.0))
	if g.by_itself():
		y = h - 92.0
	if g.scoped() > 0.0:                              # inside the eyepiece, clear of its numbers
		y = h * 0.62
		if g.hint == "bomb":
			t = "%s: DROP   %s: OTHER BOMBS" % [Main.key("rocket"), Main.key("swap")]
	var x := Pix.wide(t) + 14.0
	c.draw_rect(Rect2(roundf(w * 0.5 - x * 0.5), y, x, 15), Color(0.95, 0.46, 0.10, 0.92))
	c.draw_rect(Rect2(roundf(w * 0.5 - x * 0.5), y + 14, x, 1), Color(0.55, 0.20, 0.05))
	Pix.text(c, Vector2(w * 0.5, y + 4), t, Color.WHITE, 1, 1)
