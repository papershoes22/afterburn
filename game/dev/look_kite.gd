extends Node
## KITE without a picture: how it dives in all four ways of steering, where the bombs fall, how it pulls out over all kinds of ground, and what the siren does to
## the crews: tools/run.sh 180 640 400 --headless res://dev/look_kite.tscn [-- --only numbers,dive,drops,big,out,crews]

const DT := 1.0 / 60.0
const WAYS: Array[String] = ["simple", "assisted", "full real", "circle"]

var g: Game
var p: Craft


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var only: PackedStringArray = a[a.find("--only") + 1].split(",") if a.has("--only") else PackedStringArray(["numbers", "dive", "drops", "big", "out", "crews"])
	Snd.deaf = true
	add_child(Snd.new())
	seed(5)
	for what in only:
		print("AB ---- %s" % what)
		call("_" + what)
	get_tree().quit()


func _game(high := 1500.0, at := Vector3(5920, 0, 6992)) -> void:
	if g:
		g.free()
	g = Game.new()
	g.plane = Planes.find("kite")
	add_child(g)
	g.begin(Sorties.FREE)
	g.steps = []
	for f in g.foes.duplicate():
		g.drop(f)
	p = g.player
	_put(at + Vector3.UP * high, Vector3.FORWARD, p.cruise)


func _put(at: Vector3, dir: Vector3, v: float) -> void:
	p.position = at
	p.speed = v
	p.face(dir)                                       # (that one lies on its back when it points straight down)
	p.frame = Basis(Vector3.UP, atan2(-dir.x, -dir.z)) * Basis(Vector3.RIGHT, asin(clampf(dir.normalized().y, -1.0, 1.0)))
	p.att = p.frame
	p.wheels = false
	g.kit.fresh()
	g.hands.fresh_in_the_air()
	g._like_new()
	g.safe = 1e9
	_let_go()


func _let_go() -> void:
	for k: String in g.pad:
		match typeof(g.pad[k]):
			TYPE_BOOL: g.pad[k] = false
			TYPE_INT: g.pad[k] = 0
			TYPE_FLOAT: g.pad[k] = 0.0
			TYPE_VECTOR2: g.pad[k] = Vector2.ZERO


func _go() -> void:
	g.tick(DT)
	g.pad.release = false
	g.pad.rocket = false
	g.pad.aim_mouse = Vector2.ZERO


## His hands: the nose goes down over there, the way each steering wants it.
func _aim_down(to: Vector3) -> void:
	var dir := (to - p.position).normalized()
	match int(Snd.opt.steer):
		0:
			p.aim_at(dir, 3.0)
			g.pad.steer = p.want
		3:
			g.pad.aim_mouse = Vector2(clampf(wrapf(g.aim.yaw - atan2(-dir.x, -dir.z), -PI, PI), -0.1, 0.1), clampf(asin(clampf(dir.y, -1, 1)) - g.aim.pitch, -0.1, 0.1)) / (0.35 + 0.13 * float(Snd.opt.aim_speed))
		_:
			var l := p.att.inverse() * dir
			var off := atan2(l.x, l.y) if absf(l.x) + absf(l.y) > 0.01 else 0.0
			var err := (-p.att.z).angle_to(dir)
			if err < 0.10:                        # near it: small corrections
				g.pad.steer = Vector2(clampf(l.x * 2.0, -0.3, 0.3), clampf(l.y * 4.0, -0.5, 0.5))
			else:                                 # on his back, and pull; or push over
				g.pad.steer = Vector2(clampf(off * 0.9, -1.0, 1.0), clampf(err * 1.4, 0.0, 1.0) * maxf(cos(off), 0.0))


func _numbers() -> void:
	_game()
	Snd.opt.steer = 1
	for lever: float in [1.0]:
		_put(p.position, Vector3.FORWARD, 92.0)
		for i in 60 * 60:
			p.auto = true
			p.by_lever = false
			p.push = lever
			p.want = Vector2(0, clampf((1500.0 - p.position.y) * 0.002 - p.vel.y * 0.004, -0.3, 0.3))
			p.fly(DT)
		print("AB level, everything it has: %.0f km/h, stall %.0f km/h" % [p.speed * 3.6, p.stall_speed() * 3.6])
	for brake: bool in [false, true]:
		for push: float in [0.0, 1.0]:
			_put(Vector3(5920, 5200, 6992), Vector3(0, -1, -0.12).normalized(), 92.0)
			var most := 0.0
			for i in 60 * 22:
				g.pad.brake = brake
				g.pad.more = push
				_go()
				most = maxf(most, p.speed)
			print("AB straight down for 22 s, brake %s, engine %.0f: at the end %.0f km/h, at most %.0f, nose %.0f deg, creaks from %.0f" % [brake, push, p.speed * 3.6, most * 3.6, rad_to_deg(asin(p.att.z.y)), float(g.plane.vne) * 1.1])


func _dive() -> void:
	for steer in 4:
		Snd.opt.steer = steer
		_game(1700.0)
		var mark := Vector3(5920, World.floor_y(5920, 6700), 6700)
		var t_down := -1.0
		var off := 0.0
		var off_n := 0
		var wob := 0.0
		var v0 := 999.0
		var v1 := 0.0
		var line := ""
		for i in 60 * 40:
			g.pad.brake = true
			_aim_down(mark)
			_go()
			var steep := asin(clampf(-p.vel.y / maxf(p.speed, 1.0), -1.0, 1.0))
			if t_down < 0.0 and steep > deg_to_rad(70.0) and (-p.att.z).angle_to(mark - p.position) < 0.03:
				t_down = i * DT
			if t_down >= 0.0 and i * DT > t_down + 1.0:
				var e := (-p.att.z).angle_to(mark - p.position)
				off += e
				wob = maxf(wob, e)
				off_n += 1
				v0 = minf(v0, p.speed)
				v1 = maxf(v1, p.speed)
			if i % 60 == 0:
				line += "%d/%d/%d " % [int(p.position.y), int(p.speed * 3.6), int(rad_to_deg(steep))]
			if p.position.y - World.floor_y(p.position.x, p.position.z) < 520.0:
				break
		print("AB %-9s on the mark after %.1f s, then off by %.1f mrad, %.1f at worst, %.0f to %.0f km/h, howl %.2f" % [WAYS[steer], t_down, off / maxf(off_n, 1) * 1000.0, wob * 1000.0, v0 * 3.6, v1 * 3.6, g.kit.howl])
		print("AB      height/speed/steep: ", line)


## Let go at so many metres: how far from where the nose points it comes down, and how it gets out.
func _drops() -> void:
	for steer in 4:
		Snd.opt.steer = steer
		for q: Array in [[86.0, "deep"], [80.0, "deep"], [72.0, "iron"], [62.0, "iron"], [50.0, "iron"]]:
			_game(1500.0)
			var a := deg_to_rad(float(q[0]))
			_put(Vector3(5920, 1100, 6992), Vector3(0, -sin(a), -cos(a)), 124.0)
			g.kind = q[1]
			var nose := Vector3.ZERO
			var end := Vector3.INF
			var ring := Vector3.ZERO
			var b: Bomb = null
			var low := 1e9
			var most := 0.0
			var t := 0.0
			var said := -1.0
			var y0 := 0.0
			for i in 60 * 16:
				g.pad.brake = i < 95
				if i == 90:
					ring = g.drop_at[0]
					var k := (p.position.y - World.floor_y(ring.x, ring.z)) / maxf(p.att.z.y, 0.01)
					nose = p.position - p.att.z * k
					y0 = p.position.y - World.floor_y(p.position.x, p.position.z)
					g.pad.release = true
					g.pad.rocket = true
				_go()
				if b == null and not g.strike.drops.is_empty():
					b = g.strike.drops[0]
				if b and is_instance_valid(b) and b.fuse < 0.0:
					end = b.position
				elif b and end != Vector3.INF and is_instance_valid(b) and b.fuse > 0.0:
					end = b.position
				if i > 90:
					low = minf(low, p.position.y - World.floor_y(p.position.x, p.position.z))
					most = maxf(most, p.gee)
					if said < 0.0 and not g.kit.pulls and i > 100:
						said = i * DT - 1.5
						t = p.speed
			print("AB %-9s %d deg, %s from %d m: %.1f m from the ring, %.1f m from the nose's line; out: %.1f G, lowest %d m, his again after %.1f s with %d km/h" % [WAYS[steer], int(q[0]), q[1], int(y0),
				Vector2(end.x - ring.x, end.z - ring.z).length(), Vector2(end.x - nose.x, end.z - nose.z).length(), most, int(low), said, int(t * 3.6)])


## What one of each does to what it falls on.
func _big() -> void:
	Snd.opt.steer = 3
	for kind: String in ["deep", "iron"]:
		var line := ""
		for type: String in ["flak", "sam", "gunboat", "lander_x", "freighter_x", "destroyer", "cruiser", "bunker", "runway", "ammo", "hq", "pens", "bridge"]:
			_game(900.0)
			g.kind = kind
			var at := p.position * Vector3(1, 0, 1)
			var left := 0.0
			var f: Foe = null
			var q: Town.Block = null
			if type == "bridge":
				g.town.raise([["c_bridge", 0.0, 0.0, 0.0]], at)
				q = g.town.blocks.back()
			else:
				f = g.spawn(type, at, Vector3.FORWARD)
				f.settle()
				f.cruise = 0.0
			var b := Bomb.new()
			b.kind = kind
			b.blast = g.plane.blast
			g.strike.add_child(b)
			b.position = at + Vector3.UP * 400.0
			b.vel = Vector3.DOWN * 124.0
			b.set_meta("tally", {"hit": false})
			g.kit.dropped(b)
			g.strike.drops.append(b)
			for i in 60 * 6:
				g.strike.tick(DT)
			if q:
				left = maxf(q.hp, 0.0) / q.full
			elif is_instance_valid(f):
				left = maxf(f.hp, 0.0) / f.full
			line += "%s %s  " % [type, "gone" if left <= 0.0 else "%d%% left" % int(left * 100.0)]
		print("AB one %s: %s" % [kind, line])


## From 200 places all over the islands, steep dives let go 400 to 700 m above the ground: who comes out, and how near to it.
func _out() -> void:
	for steer: int in [0, 1, 3]:
		Snd.opt.steer = steer
		_game()
		var lost := 0
		var lost_low := 0
		var least := 1e9
		var under := 0
		var all := 0
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		for n in 200:
			var c := Vector3(rng.randf_range(0, 16384), 0, rng.randf_range(0, 16384)) + Vector3(World.LEFT, 0, World.TOP)
			var ground := World.solid_y(c.x, c.z)
			var high := rng.randf_range(400.0, 700.0)
			var a := deg_to_rad(rng.randf_range(55.0, 88.0))
			var h := rng.randf() * TAU
			var dir := Vector3(sin(h) * cos(a), -sin(a), cos(h) * cos(a))
			_put(Vector3(c.x, ground + high, c.z), dir, 124.0)
			p.att = p.att * Basis(Vector3.BACK, rng.randf_range(-PI, PI))
			g.state = "fly"
			g.jets = 3
			g.kit.drop_t = 0.0
			all += 1
			var low := 1e9
			for i in 60 * 9:
				g._fly(DT)
				if g.state != "fly":
					break
				low = minf(low, p.position.y - p.leg - World.solid_y(p.position.x, p.position.z))
				if i > 5 and not g.kit.pulls:
					break
			if g.state != "fly":
				lost += 1
				lost_low += int(high < 480.0)
				p.visible = true
				g.radio.clear()
			else:
				least = minf(least, low)
				under += int(low < 25.0)
		print("AB %-9s %d dives let go 400 to 700 m over all kinds of ground: %d hit it (%d of them let go below 480 m), %d came nearer than 25 m, the nearest %.0f m" % [WAYS[steer], all, lost, lost_low, under, least])


func _crews() -> void:
	Snd.opt.steer = 3
	for siren: bool in [false, true]:
		_game(1500.0)
		g.skill = 0.5
		var c := Vector3(5920, 0, 6700)
		for q: Vector2 in [Vector2(0, 0), Vector2(160, 40), Vector2(-150, 90), Vector2(60, -190)]:
			var f := g.spawn("flak", c + Vector3(q.x, 0, q.y), Vector3.FORWARD)
			f.settle()
		var ship := g.spawn("destroyer", c + Vector3(260, 0, 60), Vector3.FORWARD)
		ship.cruise = 0.0
		var a := deg_to_rad(82.0)
		var hits := 0.0
		var fired := 0
		var secs := 0.0
		for run in 6:
			_put(Vector3(5920, 1450, 6700 + 1450 * cos(a)), Vector3(0, -sin(a), -cos(a)), 124.0)
			g.safe = 0.0
			g.hurt_by.clear()
			g.kit.brave.clear()
			for f in g.foes:
				f.ducks = 0.0
				f.burst = 0
				f.rest = randf_range(0.2, 2.0)
			for i in 60 * 7:
				g.pad.brake = true
				if not siren:
					g.kit.howl = 0.0
				g.shots = g.shots.filter(func(s: Shot) -> bool: return not s.mine)
				var n := g.shots.size()
				g.hull = 1e6
				g.tick(DT)
				secs += DT
				fired += maxi(g.shots.size() - n, 0)
			for k: String in g.hurt_by:
				hits += float(g.hurt_by[k])
		print("AB six dives from 1450 m at four flak guns and a destroyer, siren %s: %d rounds came up, %.0f damage a dive (its hull is %d)" % [siren, fired, hits / 6.0, int(g.plane.hull)])
