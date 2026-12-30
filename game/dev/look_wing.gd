extends Node
## Our planes that take orders (flight.gd, wingman.gd), without a picture: res://dev/look_wing.tscn [-- --only goshawk] [--fights] [--ground --trace]. Do they keep their place, also in hard turns and
## between hills? How long do they need for a fighter who defends himself, and how many of them does that cost? How long does a moment of thinking take?

const DT := 1.0 / 60.0

var g: Game


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var only: String = a[a.find("--only") + 1] if a.has("--only") else ""
	Snd.deaf = true
	Snd.opt.steer = 0
	add_child(Snd.new())
	for id: String in ["goshawk", "owl"]:
		if only in ["", id] and a.has("--ground"):
			_ground(id)
		elif only in ["", id] and a.has("--fights"):
			_fights(id)
			_melee(id)
		elif only in ["", id]:
			_flies(id)
			_place(id)
			_hills(id)
			_fights(id)
			_melee(id)
			_ground(id)
			_costs(id)
	get_tree().quit()


func _begin(id: String, at := Vector3(5920, 1500, 6992)) -> Flight:
	if g:
		g.queue_free()
	seed(4)
	g = Game.new()
	g.plane = Planes.find(id)
	add_child(g)
	g.begin(-1)
	g.steps = []
	g.sortie = 0
	g.safe = 1e9
	g.skill = 0.3
	g.player.position = at
	g.player.speed = g.player.cruise
	g.player.face(Vector3.FORWARD)
	return g.kit as Flight


## They are in the air, and beside him.
func _up(k: Flight) -> void:
	if g.plane.id == "goshawk":
		k.trick(false)
	k.tick(0.0)


func _go(secs: float, steer := Vector2.ZERO, each := Callable()) -> void:
	for i in int(secs / DT):
		g.pad.steer = steer
		g.tick(DT)
		if each.is_valid():
			each.call()


## The leader itself, beside MERLIN: how fast, how tight, how quick to roll. GOSHAWK with its drones aboard and without.
func _flies(id: String) -> void:
	for how: Array in ([["merlin", 0], [id, 0], [id, 2]] if id == "goshawk" else [["merlin", 0], [id, 0], ["pelican", 0], ["albatross", 0]]):
		var p := Planes.find(how[0])
		var line := ""
		for h: float in [50.0, 6000.0]:
			var c := _bare(p, how[1], h, 200.0)
			for i in 60 * 120:
				c.push = 1.0
				c.want = Vector2(0, clampf((h - c.position.y) * 0.002 - c.vel.y * 0.004, -0.3, 0.3))
				c.fly(DT)
			line += "%.0f km/h at %.0f m, " % [c.speed * 3.6, h]
			c.queue_free()
		var c := _bare(p, how[1], 1000.0, float(p.corner) * 1.1)
		var turned := 0.0
		var half := -1.0
		for i in 60 * 40:
			var was := c.ahead()
			c.push = 1.0
			c.want = Vector2(1.0, clampf((1000 - c.position.y) * 0.003 - c.vel.y * 0.006, -0.3, 0.3))
			c.fly(DT)
			turned += was.angle_to(c.ahead())
			if half < 0.0 and turned > PI:
				half = i * DT
				break
		line += "half circle %.1f s at %.0f km/h, " % [half, c.speed * 3.6]
		c.queue_free()
		c = _bare(p, how[1], 1000.0, float(p.cruise))
		c.auto = false
		var rolled := 0.0
		for i in 60:
			c.stick = Vector2(1, 0)
			c.fly(DT)
			rolled += absf(c.rates.z) * DT
		c.queue_free()
		c = _bare(p, how[1], 300.0, float(p.cruise))
		var up := -1.0
		for i in 60 * 200:
			c.push = 1.0
			c.aim_at(Vector3(0, 0.42, -0.9), 2.0)
			c.fly(DT)
			if c.position.y > 5000.0:
				up = i * DT
				break
		c.queue_free()
		print("AB %-9s %s: %srolls %.0f deg in the first second, 5 km up after %.0f s" % [p.name, "with both drones" if how[1] == 2 else "clean", line, rad_to_deg(rolled), up])


func _bare(p: Dictionary, drones: int, h: float, v: float) -> Craft:
	var c := Craft.new()
	add_child(c)
	c.set_wings(p)
	c.cd0 *= 1.0 + 0.06 * drones                      # (kit_goshawk.gd: HEAVY, LAZY)
	c.roll_rate *= 1.0 - 0.07 * drones
	c.position = Vector3(0, h, 0)
	c.speed = v
	c.face(Vector3.FORWARD)
	return c


## How far from its place each of them is, straight on and in a hard turn, and the nearest any of them came to him.
func _place(id: String) -> void:
	var k := _begin(id)
	_up(k)
	_go(12.0)
	var worst := [0.0, 1e9]
	var see := func() -> void:
		for w in k.team:
			if w:
				worst[0] = maxf(worst[0], w.position.distance_to(g.player.position + g.player.frame * w.at_side))
				worst[1] = minf(worst[1], w.position.distance_to(g.player.position))
	_go(6.0, Vector2.ZERO, see)
	var line := "straight: %.0f m off at most, %.0f m from him" % worst
	worst[0] = 0.0
	_go(12.0, Vector2(1, 0.2), see)
	line += " | hard turn: %.0f, %.0f" % worst
	_go(8.0)
	worst[0] = 0.0
	_go(4.0, Vector2.ZERO, see)
	line += " | 8 s later: %.0f, %.0f" % worst
	print("AB %-8s place: %s, %d there" % [id, line, k.here()])


## Low over the highest land there is, for a minute and a half: does one of them fly into it?
func _hills(id: String) -> void:
	var k := _begin(id)
	_up(k)
	var least := [1e9]
	var way := 0
	for spot: Vector3 in [Stage.site_at("canyon_c"), Stage.site_at("pens"), Stage.site_at("dam"), Stage.site_at("works")]:
		way += 1
		g.player.position = Vector3(spot.x, World.solid_y(spot.x, spot.z) + 260.0, spot.z + 1500.0)
		g.player.face(Vector3.FORWARD.rotated(Vector3.UP, way))
		for w in k.team:
			if w:
				w.position = g.player.position + g.player.frame * w.at_side
				w.position.y = maxf(w.position.y, g.solid(w.position.x, w.position.z) + 100.0)
				w.face(g.player.ahead())
		_go(25.0, Vector2.ZERO, func() -> void:
			g.player.position.y = g.solid(g.player.position.x, g.player.position.z) + 150.0
			g.state = "fly"
			g.hull = 100.0
			for w in k.team:
				if w:
					least[0] = minf(least[0], w.position.y - g.solid(w.position.x, w.position.z)))
	print("AB %-8s hills: never lower than %.0f m over the ground, %d there" % [id, least[0], k.here()])


## Fighters that defend themselves, one after another: how long each takes, and who is lost.
func _fights(id: String) -> void:
	for what: String in ["viper", "hornet"]:
		var took := []
		var lost := 0
		for n in 8:
			var k := _begin(id)
			seed(100 + n)
			_up(k)
			_go(3.0)
			var f := g.spawn(what, g.player.position + g.player.ahead() * 2600.0 + Vector3(600, 100, 0), Vector3.BACK)
			g.choice.who = f
			k.trick(false)
			var t := 0.0
			while is_instance_valid(f) and f.alive() and t < 90.0:
				_go(0.5)
				t += 0.5
				g.player.position = Vector3(5920, 1500, 6992)
				g.hull = 100.0
			took.append(t)
			lost += k.team.size() - k.here()
		took.sort()
		print("AB %-8s against a %s: %.0f s in the middle (%.0f to %.0f), %d of ours lost in 8 fights" % [id, what, took[4], took[0], took[7], lost])


## Four of theirs at once, how good they are, and nobody else to help: who is left after a minute?
func _melee(id: String) -> void:
	for skill: float in [0.2, 0.45, 0.7]:
		var shot := 0
		var lost := 0
		var hurt := 0.0
		for n in 6:
			var k := _begin(id)
			g.skill = skill
			seed(300 + n)
			_up(k)
			_go(2.0)
			var all: Array[Foe] = []
			for i in 4:
				all.append(g.spawn("viper" if i < 3 else "hornet", Vector3(5920 + 300 * i, 1500, 3500), Vector3.BACK))
			for i in 120:
				var left := all.filter(func(f: Variant) -> bool: return is_instance_valid(f) and (f as Foe).alive())
				if left.is_empty():
					break
				if id == "goshawk":
					if not k.after_him and k.here() > 0:
						g.choice.who = left[0]
						k.trick(false)
				elif i % 4 == 0:
					var free := left.filter(func(f: Foe) -> bool: return k.team.all(func(w: Wingman) -> bool: return w == null or w.prey != f))
					if not free.is_empty():
						g.choice.who = free[0]
						k.trick(false)
				_go(0.5)
				g.player.position = Vector3(5920, 1500, 6992)
				g.hull = 1e6
				lost += k.team.size() - k.here() if i == 119 else 0
			for w in k.team:
				hurt += w.full - w.hp if w else 100.0
			shot += all.filter(func(f: Variant) -> bool: return not is_instance_valid(f) or not (f as Foe).alive()).size()
			lost += k.team.size() - k.here() if all.all(func(f: Variant) -> bool: return not is_instance_valid(f) or not (f as Foe).alive()) else 0
		print("AB %-8s four at once, skill %.2f: %.1f of 4 shot down in a minute, %.1f of ours lost, %.0f of their hull gone" % [id, skill, shot / 6.0, lost / 6.0, hurt / 6.0])


## A flak gun and a hangar.
func _ground(id: String) -> void:
	for what: String in ["flak", "shed", "gunboat"]:
		var k := _begin(id)
		_up(k)
		_go(2.0)
		var at := g.field + Vector3(300, 0, -900) if what != "gunboat" else g._sea_spot(g.middle + Vector3(3000, 0, 3000), 100.0, 0)
		at.y = World.floor_y(at.x, at.z)
		var f := g.spawn(what, at, Vector3.FORWARD)
		g.player.position = at + Vector3(0, 900, 3000)
		var t := 0.0
		while is_instance_valid(f) and f.alive() and t < 120.0:
			if k.team.all(func(w: Wingman) -> bool: return w == null or w.job == "place"):
				g.choice.who = f
				k.trick(false)
			_go(0.5)
			t += 0.5
			g.player.position = at + Vector3(0, 900, 3000)
			g.hull = 100.0
			if OS.get_cmdline_user_args().has("--trace"):
				_trace(k, t, at)
		print("AB %-8s against a %s: %.0f s, %s, %d of ours left" % [id, what, t, "gone" if t < 120.0 else "still there", k.here()])


## --ground --trace: where each of them is on the way there, and how far their bombs still have to go.
func _trace(k: Flight, t: float, at: Vector3) -> void:
	var line := ""
	for w in k.team:
		if w:
			var off := w.position - at
			line += "%s%s %d m off, %d up, %d m/s, try %d | " % [w.job, "" if not w.bomb else " with a bomb", int(Vector2(off.x, off.z).length()), int(off.y), int(w.speed), w.tries]
	print("AB    %5.1f s: %sbombs %s" % [t, line, g.strike.drops.map(func(b: Bomb) -> int: return int(b.position.distance_to(at)))])


## What they cost: the same moments with them and without them.
func _costs(id: String) -> void:
	var k := _begin(id)
	_up(k)
	for i in 8:
		g.spawn("viper", g.player.position + Vector3(400.0 * i - 1600.0, 100, -2500), Vector3.BACK)
	for i in 60:
		g.spawn("flak", g.field + Vector3(100.0 * i - 3000.0, 0, 5000), Vector3.BACK).settle()
	_go(3.0)
	var all := 0
	for i in 900:
		for w in k.team:
			if w:
				w.stock_up()
		g.hull = 100.0
		var t0 := Time.get_ticks_usec()
		for w in k.team:
			if w:
				w.think(g, DT)
		k.tick(DT)
		k.always(DT)
		all += Time.get_ticks_usec() - t0
		_go(DT)
	print("AB %-8s costs %.3f ms a moment, with 68 of theirs about" % [id, all / 900000.0])
