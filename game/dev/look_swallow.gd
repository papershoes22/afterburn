extends Node
## SWALLOW without a picture: what a flip takes and gives in all four ways of steering, whether it hits a chaser, whether the horizon stays in the picture, and how it
## flies where others have long stalled: tools/run.sh 180 640 400 --headless res://dev/look_swallow.tscn [-- --only flips,ways,chaser,view,steep,slow]

const DT := 1.0 / 60.0
const WAYS: Array[String] = ["simple", "assisted", "full real", "circle"]

var g: Game
var p: Craft


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var only: PackedStringArray = a[a.find("--only") + 1].split(",") if a.has("--only") else PackedStringArray(["flips", "ways", "chaser", "view", "steep", "slow"])
	Snd.deaf = true
	add_child(Snd.new())
	seed(5)
	for what in only:
		print("AB ---- %s" % what)
		call("_" + what)
	get_tree().quit()


func _game(id := "swallow") -> void:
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


func _put(at: Vector3, v: float, up := 0.0) -> void:
	p.position = at
	p.speed = v
	p.face(Vector3(0, sin(up), -cos(up)))
	p.wheels = false
	g.kit.fresh()
	g._like_new()
	g.hands.fresh_in_the_air()
	g.safe = 1e9
	for k: String in g.pad:
		match typeof(g.pad[k]):
			TYPE_BOOL: g.pad[k] = false
			TYPE_INT: g.pad[k] = 0
			TYPE_FLOAT: g.pad[k] = 0.0
			TYPE_VECTOR2: g.pad[k] = Vector2.ZERO
	for i in 20:
		g.tick(DT)


func _back() -> float:
	return rad_to_deg((-p.att.z).angle_to(-p.vel))


## One flip, held for so many seconds: how long until it looks back, how long all of it, the speed before and after, the height lost, and until it is fast again.
func _one(v: float, held: float, high: float) -> String:
	_put(Vector3(5920, high, 6992), v)
	var y := p.position.y
	var low := y
	var v0 := p.speed
	var looks := -1.0
	var over := -1.0
	var v1 := 0.0
	var again := -1.0
	var jump := 0.0
	var was := p.att
	for i in 60 * 40:
		g.pad.trick_on = i * DT < held
		g.pad.more = 1.0 if over >= 0.0 else 0.0
		if over >= 0.0 and Snd.easy():
			p.push = 1.0
		g.tick(DT)
		jump = maxf(jump, rad_to_deg((was.inverse() * p.att).get_rotation_quaternion().get_angle()))
		was = p.att
		low = minf(low, p.position.y)
		if looks < 0.0 and _back() < 6.0:
			looks = i * DT
		if i > 5 and over < 0.0 and g.kit.act == "":
			over = i * DT
			v1 = p.speed
			if v1 > v0 * 0.97:
				return "no flip: %s" % (g.feed.back()[0] if not g.feed.is_empty() else "")
		if over >= 0.0 and again < 0.0 and p.speed > v0 * 0.9:
			again = i * DT - over
			break
	return "looks back after %.2f s, all of it %.2f s, %4.0f -> %3.0f km/h (%.0f%%), %3.0f m lower, fast again after %.0f s, turns %.0f deg a picture at most" % [looks, over, v0 * 3.6, v1 * 3.6, v1 / v0 * 100.0, y - low, again, jump]


func _flips() -> void:
	Snd.opt.steer = 1
	_game()
	for q: Array in [[105.0, 1500.0], [130.0, 1500.0], [200.0, 1500.0], [300.0, 1500.0], [400.0, 1500.0], [200.0, 6000.0], [260.0, 11000.0], [170.0, 11000.0], [90.0, 1500.0]]:
		for held: float in [0.1, 3.0]:
			print("AB %4.0f km/h at %5.0f m, %s: %s" % [q[0] * 3.6, q[1], "tapped" if held < 1.0 else "held  ", _one(q[0], held, q[1])])


func _ways() -> void:
	for steer in 4:
		Snd.opt.steer = steer
		_game()
		for v: String in ["chase", "cockpit", "top"]:
			g.view = v
			print("AB %-9s %-7s %s" % [WAYS[steer], v, _one(200.0, 3.0, 1500.0)])
		g.view = "chase"


## A viper sits so far behind it, a little to one side, and flies as it does. The trigger is down as soon as the nose is round.
func _chaser() -> void:
	for steer in 4:
		Snd.opt.steer = steer
		_game()
		for far: float in [300.0, 450.0, 600.0]:
			for aside: float in [0.0, 0.18, 0.35]:
				var line := ""
				var hits := 0.0
				var dead := 0
				var by := 0.0
				for run in 6:
					for f in g.foes.duplicate():
						g.drop(f)
					_put(Vector3(5920, 1500, 6992), 180.0)
					var f := g.spawn("viper", p.position + Vector3(sin(aside + run * 0.01) * far, 20.0 * (run - 3), cos(aside) * far), Vector3.FORWARD)
					f.speed = 185.0
					f.vel = Vector3.FORWARD * 185.0
					f.hunt = true
					var hp := f.hp
					by = 0.0
					for i in 60 * 3:
						g.pad.trick_on = i * DT < 2.2
						g.pad.fire = _back() < 40.0
						g.tick(DT)
						if not is_instance_valid(f) or not f.alive():
							dead += 1
							hits += hp
							by = i * DT
							break
						by = i * DT
						if i > 20 and g.kit.act == "":
							break
					if is_instance_valid(f) and f.alive():
						hits += hp - f.hp
				print("AB %-9s chaser %3.0f m behind, %2.0f deg aside: %d of 6 shot down, %.0f damage each (it has 44) %s" % [WAYS[steer], far, rad_to_deg(aside), dead, hits / 6.0, line])
	# ---- a missile that way
	Snd.opt.steer = 3
	_game()
	var hit := 0
	for run in 8:
		for f in g.foes.duplicate():
			g.drop(f)
		_put(Vector3(5920, 1500, 6992), 180.0)
		var f := g.spawn("hornet", p.position + Vector3(40, 10, 650), Vector3.FORWARD)
		f.speed = 180.0
		f.vel = Vector3.FORWARD * 180.0
		f.hunt = true
		var sent := false
		for i in 60 * 8:
			g.pad.trick_on = i * DT < 2.2
			g.pad.rocket = not sent and g.kit.act == "back" and g.lock >= 1.0
			sent = sent or g.pad.rocket
			g.tick(DT)
			if not is_instance_valid(f) or not f.alive() or f.hp < f.full:
				hit += 1
				break
	print("AB missiles let go backwards at a hornet 650 m behind: %d of 8 hit" % hit)


## Is the horizon in the picture, and how far over does it tilt? From outside and from the seat, for a flip out of level flight, out of a turn and out of a climb.
func _view() -> void:
	for steer: int in [1, 3]:
		Snd.opt.steer = steer
		_game()
		for v: String in ["chase", "cockpit"]:
			for how: String in ["level", "in a turn", "climbing"]:
				g.view = v
				_put(Vector3(5920, 1500, 6992), 200.0, 0.5 if how == "climbing" else 0.0)
				if how == "in a turn":
					for i in 60:
						g.pad.steer = Vector2(1.0 if i < 15 else 0.0, 0.8)
						if steer == 3:
							g.pad.aim_mouse = Vector2(0.03, 0.0)
							g.pad.steer = Vector2.ZERO
						g.tick(DT)
				g.pad.steer = Vector2.ZERO
				g.pad.aim_mouse = Vector2.ZERO
				var gone := 0
				var tilt := 0.0
				var quick := 0.0
				var step := 0.0
				var was := g.cam.global_basis
				var at := g.cam.position - p.position
				var n := 0
				for i in 60 * 4:
					g.pad.trick_on = i * DT < 1.2
					g.tick(DT)
					var b := g.cam.global_basis
					var half := deg_to_rad(g.cam.fov) * 0.5
					var up := absf(asin(clampf(-b.z.y, -1.0, 1.0)))
					if up > half * 0.96:
						gone += 1
					tilt = maxf(tilt, absf(rad_to_deg(atan2(b.x.y, b.y.y))))
					quick = maxf(quick, rad_to_deg((was.inverse() * b).get_rotation_quaternion().get_angle()) / DT)
					step = maxf(step, ((g.cam.position - p.position) - at).length())
					at = g.cam.position - p.position
					was = b
					n += 1
				print("AB %-9s %-7s %-9s: horizon out of the picture in %d of %d pictures, tilts %.0f deg at most, the picture turns %.0f deg/s at most, camera moves %.1f m a picture at most" % [WAYS[steer], v, how, gone, n, tilt, quick, step])


## Out of a steep climb or dive, also flying exactly south (where a compass jumps from one side to the other): does the camera go round once, and gently?
func _steep() -> void:
	for steer: int in [1, 3]:
		Snd.opt.steer = steer
		_game()
		for south: bool in [false, true]:
			for up: float in [0.0, 45.0, 80.0, -45.0, -80.0]:
				_put(Vector3(5920, 3000, 6992), 220.0)
				var a := deg_to_rad(up)
				p.vel = Vector3(0, sin(a), cos(a) * (1.0 if south else -1.0)) * 220.0
				p.att = Basis(Vector3.UP, PI if south else 0.0) * Basis(Vector3.RIGHT, a)
				p.frame = p.att
				g.a_lag = p.att
				g.b_lag = p.att
				g.aim.look_at_dir(-p.att.z)
				g.aim.eye = p.att
				var all := 0.0
				var quick := 0.0
				var looks := 0.0
				var was := g.cam.global_basis
				var t := 0.0
				for i in 60 * 4:
					g.pad.trick_on = i * DT < 1.3
					g.tick(DT)
					var turn := rad_to_deg(was.orthonormalized().get_rotation_quaternion().angle_to(g.cam.global_basis.orthonormalized().get_rotation_quaternion()))
					was = g.cam.global_basis
					if i > 3:
						all += turn
						quick = maxf(quick, turn / DT)
					if g.kit.act == "back" and g.kit.t > 0.3:
						looks = maxf(looks, _back())
					t = i * DT
					if i > 20 and g.kit.act == "":
						break
				print("AB %-9s %s, %3.0f deg up: over after %.2f s, looks back within %.1f deg, the picture turns by %.0f deg in all, %.0f deg/s at most, %.0f km/h left" % [WAYS[steer], "south" if south else "north", up, t, looks, all, quick, p.speed * 3.6])


## Full real, the stick all the way back, slower and slower: SWALLOW beside two others.
func _slow() -> void:
	Snd.opt.steer = 2
	for id: String in ["merlin", "sable8", "swallow"]:
		_game(id)
		_put(Vector3(5920, 3000, 6992), 130.0)
		p.lever = 1.0
		var most := 0.0
		var spun := 0.0
		var y := p.position.y
		var line := ""
		for i in 60 * 12:
			g.pad.steer = Vector2(0, 1.0 if i < 60 * 8 else 0.0)
			g.pad.more = 1.0
			g.tick(DT)
			most = maxf(most, rad_to_deg(p.aoa))
			spun = maxf(spun, absf(p.drop_side))
			if i % 60 == 0:
				line += "%d/%d/%d " % [int(p.speed * 3.6), int(rad_to_deg(p.aoa)), int(p.position.y - y)]
		print("AB %-8s stick back for 8 s: angle up to %.0f deg, spin %.2f, speed/angle/height every second: %s" % [id, most, spun, line])
	for steer in 4:
		Snd.opt.steer = steer
		for id: String in ["merlin", "sable8", "swallow"]:
			_game(id)
			_put(Vector3(5920, 2000, 6992), 85.0)
			var turned := 0.0
			var was := p.ahead()
			for i in 60 * 6:
				g.pad.steer = Vector2(1.0, 0.0) if steer == 0 else Vector2(0.0, 1.0)
				g.pad.more = 1.0
				if steer in [1, 2] and absf(p.bank) < 1.1:
					g.pad.steer = Vector2(1.0, 0.3)
				if steer == 3:
					g.pad.steer = Vector2.ZERO
					g.aim.yaw = atan2(p.att.z.x, p.att.z.z) - 1.2
					g.aim.pitch = 0.0
				g.tick(DT)
				turned += was.angle_to(p.ahead())
				was = p.ahead()
			print("AB %-9s %-8s turns at 300 km/h for 6 s: %.0f deg, ends at %.0f km/h, %.0f m lower" % [WAYS[steer], id, rad_to_deg(turned), p.speed * 3.6, 2000.0 - p.position.y])
