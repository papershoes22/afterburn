extends Node
## DIPPER (or --plane emperor) between air and sea, without a picture: how fast it turns down there with the stick, the rudder, and both, at every speed; and whole leaps in all four ways of steering, frame by
## frame: in, a bend under water, out, over the top, in again. What is torn on the way: speed, attitude, the camera. tools/run.sh 120 640 400 --headless res://dev/look_leap.tscn [-- --only turn,leap,arc --trace]

const DT := 1.0 / 90.0
const WAYS: Array[String] = ["simple", "assisted", "full real", "circle"]

var g: Game
var p: Craft
var s: Diver
var a: PackedStringArray
var sea := Vector3.ZERO
var id := "dipper"


func _ready() -> void:
	a = OS.get_cmdline_user_args()
	id = a[a.find("--plane") + 1] if a.has("--plane") else "dipper"
	var only: PackedStringArray = a[a.find("--only") + 1].split(",") if a.has("--only") else PackedStringArray(["turn", "leap", "arc", "rough", "hunt", "button"])
	Snd.deaf = true
	add_child(Snd.new())
	seed(5)
	for what in only:
		print("AB ---- %s, %s" % [id, what])
		call("_" + what)
	get_tree().quit()


func _game() -> void:
	if g:
		g.free()
	g = Game.new()
	g.plane = Planes.find(id)
	add_child(g)
	g.begin(Sorties.FREE)
	g.steps = []
	for f in g.foes.duplicate():
		g.drop(f)
	p = g.player
	s = g.kit
	g.view = "chase"
	if sea == Vector3.ZERO:
		for n in 9000:
			var q := g.field + Vector3(2000.0 + n * 1.6, 0, 0).rotated(Vector3.UP, n * 2.39996)
			var ok := true
			for i in 16:
				for r: float in [400.0, 900.0, 1500.0]:
					var o := q + Vector3(r, 0, 0).rotated(Vector3.UP, i * TAU / 16.0)
					ok = ok and World.land(o.x, o.z) < -40.0
			if ok:
				sea = q
				break
	g.safe = 1e9


func _let_go() -> void:
	for k: String in g.pad:
		match typeof(g.pad[k]):
			TYPE_BOOL: g.pad[k] = false
			TYPE_INT: g.pad[k] = 0
			TYPE_FLOAT: g.pad[k] = 0.0
			TYPE_VECTOR2: g.pad[k] = Vector2.ZERO


func _put(at: Vector3, dir: Vector3, v: float) -> void:
	p.position = at
	p.speed = v
	p.face(dir)
	p.vel = dir.normalized() * v
	p.wheels = false
	s.fresh()
	s.under = at.y < 0.0
	s.by_itself = 0
	s.since = 9.0
	s.fast = v
	s.yaw = atan2(-dir.x, -dir.z)
	s.pitch = asin(clampf(dir.normalized().y, -1.0, 1.0))
	g.hands.fresh_in_the_air()
	g._like_new()
	g.safe = 1e9
	p.lever = 0.8
	g.aim.look_at_dir(dir)
	_let_go()


## Stick, rudder, both: degrees a second once it turns evenly, creeping, at half speed and at full speed.
func _turn() -> void:
	for way in 4:
		_game()
		Snd.opt.steer = way
		var line := "%-9s" % WAYS[way]
		for lever: float in [0.0, 0.5, 1.0]:
			for what: String in ["stick", "rudder", "both"]:
				_put(Vector3(sea.x, -35, sea.z), Vector3.FORWARD, lerpf(s.pace.x, s.pace.y, lever))
				var was := 0.0
				var sum := 0.0
				var first := -1.0
				for i in 180:
					p.lever = lever
					g.pad.more = clampf((lever - 0.35) / 0.65, 0.0, 1.0) if way == 0 else 0.0
					g.pad.steer = Vector2(1.0 if what != "rudder" else 0.0, 0.0)
					g.pad.rudder = 1.0 if what != "stick" else 0.0
					if way == 3 and what != "rudder":     # (the circle, as far ahead as the stick can hold it)
						g.pad.steer = Vector2.ZERO
						g.aim.look_at_dir(Basis(Vector3.UP, s.yaw - 0.61) * Vector3.FORWARD)
					was = s.yaw
					g.tick(DT)
					var now := absf(wrapf(s.yaw - was, -PI, PI))
					if i >= 90:
						sum += now
					if first < 0.0 and now / DT > deg_to_rad(20.0):
						first = i * DT
				line += "  %s %3.0f" % [what.left(1), rad_to_deg(sum / (90.0 * DT))]
			line += "  (%2.0f m/s) |" % s.fast
		print("AB turn %s deg/s" % line)


## The nose up or down to this angle, wings level, the way each steering wants it.
func _nose(to: float) -> void:
	var now := asin(clampf(-p.att.z.y, -1.0, 1.0)) if not s.under else s.pitch
	var tilt := atan2(p.att.x.y, p.att.y.y)
	match int(Snd.opt.steer):
		3:
			g.aim.pitch = move_toward(g.aim.pitch, to, 2.0 * DT)      # (no faster than a hand)
			g.pad.steer = Vector2.ZERO
		_:
			g.pad.steer = Vector2(clampf(tilt * 1.6, -0.6, 0.6) if not s.under else 0.0, clampf((to - now) * 3.4, -1.0, 1.0))


## In at 20 degrees, a bend, out, over the top, in again, three times.
func _leap() -> void:
	for way in 4:
		_game()
		Snd.opt.steer = way
		_put(Vector3(sea.x, 45, sea.z + 600), Vector3(0, -0.36, -1).normalized(), 150.0)
		for i in 30:
			g.tick(DT)
		_put(Vector3(sea.x, 45, sea.z + 600), Vector3(0, -0.36, -1).normalized(), 150.0)
		g.a_lag = p.att
		g.b_lag = p.att
		g.tick(DT)
		var t := 0.0
		var since := 0.0
		var was_under := false
		var out := 0
		var top := 0.0
		var low := 0.0
		var cam := g.cam.position - p.position
		var att := p.att
		var v := p.vel
		var worst := {"cam": 0.0, "cam_turn": 0.0, "att": 0.0, "brake": 0.0}
		var fwd := -g.cam.global_basis.z
		var marks := []
		while t < 34.0 and out < 4 and g.state == "fly":
			t += DT
			since += DT
			p.lever = 0.9
			g.pad.more = 0.6 if way == 0 else 0.0
			if s.under:
				low = minf(low, p.position.y)
				_nose(-0.1 if since < 0.7 else 0.75)
			else:
				top = maxf(top, p.position.y)
				_nose(0.5 if out > 0 and since < 0.6 else -0.42)
			g.tick(DT)
			if s.under != was_under:
				marks.append("%s %.1f s, %.0f m/s" % ["IN" if s.under else "OUT", since, p.speed])
				was_under = s.under
				since = 0.0
				out += int(not s.under)
			var c := g.cam.position - p.position
			if a.has("--jumps") and c.distance_to(cam) > 2.0:
				print("AB   jump %.1f m: %s since %.3f, plane y %.1f, camera y %.1f (before, beside it: %.1f %.1f %.1f, now %.1f %.1f %.1f), view_t %.2f" % [c.distance_to(cam), "sea" if s.under else "air", s.since, p.position.y, g.cam.position.y, cam.x, cam.y, cam.z, c.x, c.y, c.z, g.view_t])
			worst.cam = maxf(worst.cam, c.distance_to(cam))
			cam = c
			var f := -g.cam.global_basis.z
			worst.cam_turn = maxf(worst.cam_turn, rad_to_deg(f.angle_to(fwd)))
			fwd = f
			var by := rad_to_deg(p.att.get_rotation_quaternion().angle_to(att.get_rotation_quaternion()))
			if a.has("--jumps") and by > 3.0:
				print("AB   the plane turns %.1f deg: %s since %.3f, nose %.1f (path %.1f), lean %.1f, before nose %.1f lean %.1f" % [by, "sea" if s.under else "air", s.since, rad_to_deg(asin(-p.att.z.y)), rad_to_deg(asin(p.vel.normalized().y)), rad_to_deg(atan2(p.att.x.y, p.att.y.y)), rad_to_deg(asin(-att.z.y)), rad_to_deg(atan2(att.x.y, att.y.y))])
			worst.att = maxf(worst.att, rad_to_deg(p.att.get_rotation_quaternion().angle_to(att.get_rotation_quaternion())))
			att = p.att
			worst.brake = maxf(worst.brake, (v.length() - p.vel.length()) / DT / 9.81)
			v = p.vel
			if a.has("--trace") and int(t / DT) % 9 == 0:
				print("AB   %5.2f %s y %6.1f  v %5.1f  nose %4.0f path %4.0f  cam y %6.1f  %.1f m off" % [t, "sea" if s.under else "air", p.position.y, p.speed, rad_to_deg(asin(-p.att.z.y)), rad_to_deg(asin(clampf(p.vel.normalized().y, -1, 1))), g.cam.position.y, c.length()])
		print("AB leap %-9s %s | top %.0f m, deepest %.0f m, hull %.0f | in one frame at worst: camera %.1f m and %.1f deg, plane %.1f deg, brakes with %.1f g | %s" % [WAYS[way], g.state, top, low, g.hull, worst.cam, worst.cam_turn, worst.att, worst.brake, ", ".join(marks)])


## The button: from the leap back under water, as soon as he presses it (one second after coming out).
func _arc() -> void:
	for way in 4:
		_game()
		Snd.opt.steer = way
		_put(Vector3(sea.x, -20, sea.z + 600), Vector3.FORWARD, 45.0)
		if id == "emperor":                           # (its button is the sonar down there)
			s.by_itself = 1
		else:
			g.pad.trick = 1
		var t := 0.0
		var out := -1.0
		var back := -1.0
		var top := 0.0
		var pressed := false
		while t < 30.0 and back < 0.0 and g.state == "fly":
			t += DT
			if out >= 0.0 and t > out + 1.0 and not pressed:
				pressed = true
				g.pad.trick = 1
			g.tick(DT)
			top = maxf(top, p.position.y)
			if out < 0.0 and not s.under:
				out = t
			elif out >= 0.0 and s.under:
				back = t
		print("AB arc %-9s out after %.1f s, the button a second later, in again %.1f s after that; top %.0f m, %s, hull %.0f" % [WAYS[way], out, back - out - 1.0, top, g.state, g.hull])


## What a hand really does: into the water steeply, fast, leaning, or almost flat; and out of it with the stick held back far too long.
func _rough() -> void:
	for way in 4:
		var line := ""
		for q: Array in [["flat", -3.0, 110.0, 0.0], ["steep", -50.0, 150.0, 0.0], ["steep and fast", -45.0, 200.0, 0.0], ["leaning", -20.0, 140.0, 65.0], ["on its back", -25.0, 140.0, 175.0]]:
			_game()
			Snd.opt.steer = way
			var dir := Vector3(0, sin(deg_to_rad(q[1])), -cos(deg_to_rad(q[1])))
			_put(Vector3(sea.x, 0, sea.z) - dir * float(q[2]) * 0.35, dir, q[2])
			p.att = p.att * Basis(Vector3.BACK, deg_to_rad(q[3]))
			var low := 0.0
			var least := 99.0
			var slow := 999.0
			var t := 0.0
			var went := -1.0
			while t < 3.5 and g.state == "fly":
				t += DT
				p.lever = 0.8
				g.tick(DT)
				if s.under:
					went = t if went < 0.0 else went
					low = minf(low, p.position.y)
					least = minf(least, p.position.y - World.land(p.position.x, p.position.z))
					if t < went + 1.0:
						slow = minf(slow, p.speed)
			line += " | %s: %s, %.0f m deep, %.0f m over the ground, after 1 s %.0f m/s, hull %.0f, then level (%.0f deg, leans %.0f)" % [q[0], ("in" if went > 0.0 else "NOT IN") if g.state == "fly" else g.state, low, least, slow, g.hull, rad_to_deg(s.pitch), rad_to_deg(atan2(p.att.x.y, p.att.y.y))]
		print("AB rough %-9s%s" % [WAYS[way], line])
		line = ""
		for held: float in [0.5, 1.5, 3.0]:
			_game()
			Snd.opt.steer = way
			_put(Vector3(sea.x, -15, sea.z), Vector3.FORWARD, 60.0)
			var t := 0.0
			var out := -1.0
			var most := 0.0
			var spun := false
			var top := 0.0
			while t < 7.0 and g.state == "fly":
				t += DT
				p.lever = 0.9
				g.pad.steer = Vector2(0, 1) if out < 0.0 or t < out + held else Vector2.ZERO
				if way == 3:
					g.aim.pitch = move_toward(g.aim.pitch, 1.2 if out < 0.0 or t < out + held else 0.2, 2.0 * DT)
					g.pad.steer = Vector2.ZERO
				g.tick(DT)
				if out < 0.0 and not s.under:
					out = t
				if out > 0.0:
					most = maxf(most, rad_to_deg(asin(clampf(-p.att.z.y, -1, 1))))
					spun = spun or p.stalled or absf(p.drop_side) > 0.25
					top = maxf(top, p.position.y)
			line += " | stick back for %.1f s more: %s, nose up to %.0f deg, %s, top %.0f m, at the end %.0f m/s at %.0f m" % [held, g.state, most, "STALLS" if spun else "no stall", top, p.speed, p.position.y]
		print("AB held  %-9s%s" % [WAYS[way], line])


## Is a leap an attack? Three fighters that fight back; he waits under water, picks one that is near, leaps, fires as soon as the missile knows it, and is gone again. Two minutes.
func _hunt() -> void:
	for way in ([1] if a.has("--trace") else range(4)):
		for back: bool in ([false] if a.has("--trace") else [true, false]):              # (the leap that comes back by itself, and one where he sends it back by the button)
			_game()
			Snd.opt.steer = way
			_put(Vector3(sea.x, -14, sea.z), Vector3.FORWARD, 45.0)
			g.safe = 0.0
			for i in 3:
				var f := g.spawn("viper", Vector3(sea.x, 260 + i * 60, sea.z) + Vector3(0, 0, 900).rotated(Vector3.UP, i * 2.1), Vector3.FORWARD.rotated(Vector3.UP, i))
				f.position = Vector3(sea.x, 260 + i * 60, sea.z) + Vector3(0, 0, 900).rotated(Vector3.UP, i * 2.1)
			var t := 0.0
			var out_t := -1.0
			var leaps := 0
			var fired := 0
			var locked := []
			var in_air := 0.0
			var done := 0.0
			var kills := g.kills
			while t < 120.0 and g.state == "fly":
				t += DT
				p.lever = 0.6
				g.pad.trick = 0
				g.pad.fire = false
				var best: Foe = null
				for f in g.foes:
					if f.kind == "air" and f.side == 1 and f.alive() and (best == null or f.position.distance_to(p.position) < best.position.distance_to(p.position)):
						best = f
				if best == null:
					done = t if done == 0.0 else done
					break
				if s.under:
					if out_t >= 0.0:
						in_air += out_t
						out_t = -1.0
					if s.since > 1.5 and s.by_itself == 0:            # (the fight stays where the water is deep)
						if Vector2(p.position.x - sea.x, p.position.z - sea.z).length() > 900.0:
							var shift := Vector3(sea.x - p.position.x, 0, sea.z - p.position.z)
							p.position += shift
							for f in g.foes:
								f.position += shift
						if best.position.distance_to(p.position) > 1500.0:
							best.position = p.position + Vector3(randf_range(-500, 500), 270, 0) + s._way() * Vector3(1, 0, 1) * 1100.0
					if g.choice.who != best and s.by_itself == 0:
						g.choice.take(best)
					var to := best.position - p.position
					var off := wrapf(atan2(-to.x, -to.z) - s.yaw, -PI, PI)
					g.pad.steer = Vector2(clampf(-off * 1.5, -1, 1), 0.0) if way != 3 else Vector2.ZERO
					if way == 3 and not s.levels and s.by_itself == 0:
						g.aim.yaw = lerp_angle(g.aim.yaw, atan2(-to.x, -to.z), 0.04)
						g.aim.pitch = lerpf(g.aim.pitch, clampf((-14.0 - p.position.y) * 0.03, -0.3, 0.2), 0.05)
					if s.by_itself == 0 and s.since > 2.5 and Vector2(to.x, to.z).length() < 1100.0 and absf(off) < 0.5 and g.rack >= 1.0:
						g.pad.trick = 2 if back else 1
						leaps += 1
				else:
					if out_t < 0.0:
						out_t = 0.0
						locked.append(-1.0)
					out_t += DT
					var to := best.position - p.position
					g.pad.steer = Vector2.ZERO
					if g.lock >= 1.0 and locked.back() < 0.0:
						locked[-1] = out_t
					if g.lock >= 1.0 and g.rack >= 1.0 and fmod(out_t, 0.5) < DT and fired < 99:
						g.pad.rocket = true
						fired += 1
					if not back and out_t > 1.5 and s.by_itself == 0:
						g.pad.trick = 1
				g.tick(DT)
				g.pad.rocket = false
				if a.has("--trace") and int(t / DT) % 45 == 0 and t < 24.0:
					print("AB   %5.1f %s by itself %d bends %s y %.0f v %.0f nose %.0f path %.0f | way in %s, hull %.0f, %s | %s" % [t, "sea" if s.under else "air", s.by_itself, s.bends, p.position.y, p.speed, rad_to_deg(asin(-p.att.z.y)), rad_to_deg(asin(clampf(p.vel.normalized().y, -1, 1))), "none" if s._way_in() == Vector3.INF else "yes", g.hull, str(g.hurt_by), str(g.feed.back()[0]) if not g.feed.is_empty() else ""])
			var first := locked.filter(func(x: float) -> bool: return x >= 0.0)
			print("AB hunt %-9s %s: %d of 3 shot down%s, %d leaps, %.1f s in the air each, locked in %d of them after %.1f s, %d missiles | hull %.0f of %.0f, %s" % [WAYS[way], "comes back by itself" if back else "sent back by the button", g.kills - kills, " in %.0f s" % done if done > 0.0 else "", leaps,
				in_air / maxf(leaps, 1.0), first.size(), first.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / maxf(first.size(), 1.0), fired, g.hull, float(g.plane.hull), g.state])


## The button from any height and speed: in, and whole?
func _button() -> void:
	for way: int in [1, 3]:
		var line := ""
		for q: Array in [[30.0, 130.0], [120.0, 200.0], [290.0, 260.0], [310.0, 260.0], [900.0, 300.0], [60.0, 280.0]]:
			_game()
			Snd.opt.steer = way
			_put(Vector3(sea.x, q[0], sea.z + 900), Vector3.FORWARD, q[1])
			g.safe = 0.0
			g.pad.trick = 1
			var t := 0.0
			var v := 0.0
			while t < 30.0 and not s.under and g.state == "fly":
				t += DT
				v = p.speed
				g.tick(DT)
			line += " | from %.0f m with %.0f m/s: %s after %.1f s with %.0f m/s, hull %.0f" % [q[0], q[1], "in" if s.under else "NOT IN (%s)" % g.state, t, v, g.hull]
		print("AB button %-9s%s" % [WAYS[way], line])
