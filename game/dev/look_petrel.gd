extends Node
## PETREL without a picture: where it can go, and what it does in all four ways of steering. tools/run.sh 200 640 400 --headless res://dev/look_petrel.tscn [-- --modes 0,3] [--wars 40]
## First the places: how far everything a sortie wants destroyed stands from the water it can use, against the list in kit_petrel.gd (NOT_THERE), where it lies at each of our
## airfields, and how many orders of a war it can take. Then the run on the water, speeds, turns, hops, the way back into the water, a sandbank, a cliff, and its missiles.

const DT := 1.0 / 60.0
const OURS := preload("res://kit_petrel.gd")
const WAYS := ["SIMPLE", "ASSISTED", "FULL REAL", "AIM"]

var m: Main
var g: Game
var p: Craft
var k: Kit
var sea := Vector3.ZERO
var a: PackedStringArray
var bad := 0


func _is(what: String, ok: bool) -> void:
	if not ok:
		bad += 1
	print("AB %s  %s" % ["ok  " if ok else "BAD ", what])


func _ready() -> void:
	a = OS.get_cmdline_user_args()
	if a.has("--heights"):
		_heights()
		return
	m = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(m)
	m.set_process(false)
	Snd.deaf = true
	await get_tree().process_frame
	_places()
	_wars(int(a[a.find("--wars") + 1]) if a.has("--wars") else 30)
	m.save.plane = "petrel"
	m.game.plane = Planes.find("petrel")
	m.fly(-1)
	for i in 120:
		m._process(DT)
	g = m.game
	p = g.player
	k = g.kit
	g.skill = 0.0
	sea = _open_sea()
	for how: String in (a[a.find("--modes") + 1] if a.has("--modes") else "0,1,2,3").split(","):
		Snd.opt.steer = int(how)
		print("AB ==== PETREL, %s" % WAYS[int(how)])
		_run()
		_fly()
		_hop()
		_stop()
		await get_tree().process_frame
	Snd.opt.steer = 1
	if not a.has("--arms"):
		_sand()
	_missiles()
	print("AB ==== %d not as they should be" % bad)
	get_tree().quit()


## How high the land is, all over the world: so much of it stands higher than ... (for CEIL).
func _heights() -> void:
	add_child(World.new())
	var all: Array[float] = []
	for i in 512:
		for j in 512:
			var y := World.solid_y(i * 64.0, j * 64.0)
			if y > 0.5:
				all.append(y)
	all.sort()
	for m_high: float in [50.0, 100.0, 200.0, 300.0, 340.0, 400.0, 450.0, 500.0, 600.0, 800.0]:
		print("AB    %.1f %% of the land is higher than %d m" % [100.0 * (all.size() - all.bsearch(m_high)) / all.size(), int(m_high)])
	print("AB    the highest: %d m" % int(all.back()))
	get_tree().quit()


# ---------------------------------------------------------------- places

func _places() -> void:
	for s: Dictionary in Sorties.LIST:
		if s.has("only") or s.id == "isle":
			continue
		var far := {}
		var needs := []
		for q: Dictionary in s.steps:
			if q.has("clear") or q.has("half"):
				needs.append(str(q.get("of", q.get("half", "everybody"))))
		for q: Dictionary in s.steps:
			for f: Array in q.get("targets", []):
				if f[0] in needs:
					var c := Stage.site_at(q.at)
					far[f[0]] = maxf(float(far.get(f[0], 0.0)), OURS.to_water(Vector3(c.x + f[1], 0, c.z + f[2])))
		var no: String = OURS.no_use(s)
		var most: float = far.values().max() if not far.is_empty() else 0.0
		print("AB    %-10s %-46s %s" % [s.id, no if no != "" else "yes", far])
		if no == "" and most > 0.0:
			_is("%s: its missiles get there from the water (%d m)" % [s.id, int(minf(most, 9999.0))], most < 9000.0 or s.id == "dam")
	for q: Dictionary in World.sites.grounds:
		var c := Vector3(q.x, q.height, q.z)
		var t := Time.get_ticks_msec()
		var b: Array = OURS._berth_at(c)
		_is("%s: it lies %d m off the runway, %d m of water ahead (%d ms)" % [q.name, int(Vector2(b[0].x - c.x, b[0].z - c.z).length()), int(OURS._open(b[0], b[1], 4000.0)), Time.get_ticks_msec() - t], OURS._open(b[0], b[1], 4000.0) >= 1900.0)


## The orders of so many wars, as they stand on some day of them.
func _wars(n: int) -> void:
	var all := {}
	var t := 0
	for i in n:
		var w := Isles.fresh(1, 2000 + i)
		for own: int in w.beside(0).slice(0, 1):
			w.d.isles[own].own = 0
			w.d.isles[own].strip = 1.0
		Supply.command_routes(w)
		w.d.isles[0].crates = 9
		for at in Isles.MANY:
			var plans: Array = w.plans(at)
			if w.ours(at):
				plans = ["sea", "beach"] + (["escort"] if not Supply.load_of(w, at, true).is_empty() else [])
				w.d.raid = at
			elif w.front(at) and Supply.feeds(w, at) >= 0:
				plans = plans + ["hunt"]
			for plan: String in plans:
				Orders.give(w, {"at": at, "plan": plan})
				var from := Time.get_ticks_usec()
				var no: String = OURS.no_use(Orders.data)
				t = maxi(t, Time.get_ticks_usec() - from)
				var key := "%-7s %s" % [plan, no if no != "" else "yes"]
				all[key] = int(all.get(key, 0)) + 1
	var keys := all.keys()
	keys.sort()
	for key: String in keys:
		print("AB    order %s: %d" % [key, all[key]])
	_is("the hangar has its answer in %d ms at most" % (t / 1000), t < 250000)


# ---------------------------------------------------------------- flying

func _open_sea() -> Vector3:
	for n in 4096:                                    # (3 km of water all round)
		var c := Vector3((n % 64) * 512.0, 0, (n / 64) * 512.0)
		if range(16).all(func(i: int) -> bool: return OURS._open(c, Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 16.0), 3200.0) >= 3200.0):
			return c
	print("AB no open sea found")
	return Vector3(World.sites.sea[0][0], 0, World.sites.sea[0][1])


func _put(v: float, up := true, yaw := 0.0, at := Vector3.INF) -> void:
	for f in g.foes.duplicate():
		g.drop(f)
	g.state = "fly"
	g.safe = 9999.0
	g.hull = g.plane.hull
	g.rack = 6.0
	k.fresh()
	p.position = sea if at == Vector3.INF else at
	k.at = p.position
	k.v = v
	k.up = up
	k.yaw = yaw
	k.path = yaw
	k.rise = 0.0
	k.spin = 0.0
	k.lean = 0.0
	k.lift = 0.0
	k.lifts = false
	k.leak = 0.0
	k.moved = 0.0
	k.at.y = k.KEEL + (k._rides() if up else -k.DRAFT)
	p.position = k.at
	k.flown = g.clock
	k._show(0.0, Vector2.ZERO)
	p.wheels = false
	p.lever = 0.0 if not up else 0.8
	p.rpm = p.lever
	p.hop = 0
	g.set_view("chase")
	g.aim.reset()
	for w: String in g.pad:
		match typeof(g.pad[w]):
			TYPE_BOOL: g.pad[w] = false
			TYPE_INT: g.pad[w] = 0
			TYPE_FLOAT: g.pad[w] = 0.0
			TYPE_VECTOR2: g.pad[w] = Vector2.ZERO


## The same wish in every way of steering. In AIM the circle is held so far to the side, or up.
func _ask(x: float, y: float, power := -1.0) -> void:
	g.pad.steer = Vector2(x, y)
	if Snd.aims():
		g.pad.steer = Vector2.ZERO
		g.aim.yaw = k.yaw - x * 0.9
		g.aim.pitch = y * 0.2
	if power >= 0.0:
		g.pad.more = 1.0 if (power > p.lever + 0.01 if not Snd.easy() else power > 0.3) else 0.0
		g.pad.less = 1.0 if not Snd.easy() and power < p.lever - 0.02 else 0.0
	else:
		g.pad.more = 0.0
		g.pad.less = 0.0


func _tick(x := 0.0, y := 0.0, power := -1.0) -> void:
	_ask(x, y, power)
	g.foes.clear()
	g.step_t = 0.0
	g.tick(DT)


func _run() -> void:
	_put(0.0, false)
	var t := 0.0
	var from: Vector3 = k.at
	var hump := 99.0
	while not k.up and t < 90.0:
		_tick(0.0, 0.0, 1.0)
		t += DT
		if k.v > 20.0 and k.v < 36.0:
			hump = minf(hump, float(g.plane.mil) * p.thrust)
	var long: float = from.distance_to(k.at)
	_is("it comes up after %.0f s and %.0f m, at %.0f km/h" % [t, long, k.v * 3.6], k.up and t > 18.0 and t < 45.0 and long < 1700.0)
	if Snd.easy():
		return
	_put(0.0, false)
	for i in 60 * 50:
		_tick(0.0, 0.0, 0.7)
	_is("with 70%% of its engines it never does (%.0f km/h after 50 s)" % (k.v * 3.6), not k.up)


func _fly() -> void:
	for want: float in [70.0, 95.0, 125.0, 150.0]:
		_put(want)
		for i in 60 * 12:
			k.v = want
			_tick()
		_is("at %.0f km/h it rides %.1f m high" % [want * 3.6, k.clear], k.clear > 2.6 and k.clear < 12.4 and absf(k.rise) < 0.4)
	_put(125.0)
	k.v = 145.0
	for i in 60 * 18:
		_tick(0.0, 0.0, 1.0)
	_is("all engines: %.0f km/h" % (k.v * 3.6), absf(k.v - float(g.plane.top)) < 6.0)
	_put(125.0)
	var far := 0.0
	for i in 60 * 20:
		_tick(0.0, 0.0, -1.0)
		far = maxf(far, absf(wrapf(k.yaw, -PI, PI)))
	_is("hands off for 20 s: %.0f km/h, %.1f m high, turned %.1f deg" % [k.v * 3.6, k.clear, rad_to_deg(far)], far < 0.02 and k.up)
	for v: float in [80.0, 125.0]:
		for s: float in [1.0, -1.0]:
			_put(v)
			var turned := 0.0
			var t := 0.0
			var was: float = k.yaw
			var x0: Vector3 = k.at
			var wide := 0.0
			var least := 99.0
			while turned < PI and t < 90.0:
				_tick(s, 0.0, 0.62 if v < 100.0 else 0.88)
				turned += absf(wrapf(k.yaw - was, -PI, PI))
				was = k.yaw
				wide = maxf(wide, Vector2(k.at.x - x0.x, k.at.z - x0.z).length())
				least = minf(least, k.clear)
				t += DT
			_is("round to the %s from %.0f km/h: %.0f s, %.0f m across, leaning %.0f deg, %.0f km/h at the end, never below %.1f m" % ["right" if s > 0.0 else "left", v * 3.6, t, wide, rad_to_deg(absf(k.lean)), k.v * 3.6, least], t < 16.0 and wide < 1150.0 and absf(k.lean) < 0.6 and least > 0.2 and wrapf(k.yaw, -PI, PI) != 0.0)


func _hop() -> void:
	_put(130.0)
	var top := 0.0
	var over := 0.0
	var t := 0.0
	var low := 99.0
	for i in 60 * 14:
		_tick(0.0, 1.0 if i < 60 * 9 else 0.0, 1.0)
		t += DT
		if k.clear > 15.0:
			over += DT
		top = maxf(top, k.clear)
		if i > 60 * 6:
			low = minf(low, k.clear)
	_is("pulling for 9 s: up to %.0f m, and on its way down again (%.0f m, %.0f km/h)" % [top, k.clear, k.v * 3.6], top > 110.0 and k.clear < top - 5.0 and k.up)
	for i in 60 * 40:
		_tick(0.6, 0.0, -1.0)                         # (in a circle: there is land all round this sea)
	_is("... and back on its cushion, unhurt (%.1f m, %.0f km/h, hull %d)" % [k.clear, k.v * 3.6, int(g.hull)], k.clear < 13.0 and k.up and g.hull >= float(g.plane.hull))
	_put(130.0)
	top = 0.0
	for i in 60 * 60:
		_tick(0.6, 1.0, 1.0)
		top = maxf(top, k.clear)
	_is("pulling for a minute: %.0f m and no higher, %.0f km/h" % [top, k.v * 3.6], top > float(k.CEIL) * 0.85 and top < float(k.CEIL) + 10.0 and k.v > 75.0)
	if Snd.easy():                                    # (no lever there: pulled up, its engines help by themselves)
		return
	_put(130.0)
	top = 0.0
	for i in 60 * 20:
		_tick(0.0, 1.0, 0.0)
		top = maxf(top, k.clear)
	for i in 60 * 30:
		_tick(0.6, 0.0, 0.0)
	_is("pulling with the engines off: it gets nowhere (%.0f m), and comes down in one piece (hull %d)" % [top, int(g.hull)], top < 260.0 and g.hull >= float(g.plane.hull) * 0.8)
	_put(130.0)
	var least := 99.0
	for i in 60 * 8:
		_tick(0.0, -1.0, 1.0)
		least = minf(least, k.clear)
	_is("pushing for 8 s: %.1f m at least, hull %d" % [least, int(g.hull)], least > 0.3 and g.hull >= float(g.plane.hull))
	if p.bare:
		for i in 60 * 8:
			_tick()
		_is("full real: where he leaves it it stays (%.1f m)" % k.clear, k.clear < 3.5)


## Back into the water, brakes and all, and still.
func _stop() -> void:
	_put(125.0)
	var from: Vector3 = k.at
	var t := 0.0
	while absf(k.v) > 0.6 and t < 120.0:
		_ask(0.0, 0.0, 0.0)
		g.pad.brake = k.v > 0.5
		g.foes.clear()
		g.tick(DT)
		t += DT
	g.pad.brake = false
	_is("from 450 km/h to a stop: %.0f s, %.0f m, hull %d" % [t, from.distance_to(k.at), int(g.hull)], t < 70.0 and g.hull >= float(g.plane.hull))
	for i in 60 * 10:
		_ask(0.0, 0.0, 0.0)
		g.foes.clear()
		g.tick(DT)
	_is("it lies still (%.1f m/s, lever %.2f, engines %.2f)" % [k.v, p.lever, p.rpm], absf(k.v) < 0.5)


## What its two turrets do on one way past somebody, 500 m to the side: by themselves, and with his finger on the trigger.
func _guns() -> void:
	for what: String in ["gunboat", "destroyer", "flak", "lorry", "viper"]:
		for his: bool in [false, true]:
			var left := 0.0
			for turn in 3:
				seed(turn)
				_put(125.0)
				var f := g.spawn(what, sea, Vector3.RIGHT)
				f.position = k.at + Vector3(500, 0 if what != "viper" else 250, -1500)
				g.choice.who = f if his else null
				var t := 0.0
				while is_instance_valid(f) and f.hp > 0.0 and t < 24.0:
					_ask(0.0, 0.0, -1.0)
					g.pad.fire = his
					g.step_t = 0.0
					g.tick(DT)
					t += DT
				g.pad.fire = false
				left += maxf(f.hp, 0.0) / f.full / 3.0 if is_instance_valid(f) else 0.0
				g.choice.release(false)
			print("AB       past a %s, %s: %.0f %% of it left" % [what, "his finger on the trigger" if his else "the crew alone", left * 100.0])
			if his and what != "destroyer":
				_is("... that is enough", left < 0.4)


## Low sand is passed, a coast is not, and by itself it keeps off the land.
func _sand() -> void:
	print("AB ==== LAND")
	var found := 0
	var over := 0
	var hit := 0
	for q: Array in World.sites.sea:                  # out from open water in every direction: narrow low land with water behind it
		for i in 24:
			var d := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 24.0)
			var c := Vector3(q[0], 0, q[1])
			var on: float = k._open(c, d, 3000.0)
			if on < 900.0 or on >= 3000.0 or found >= 12:
				continue
			var most := 0.0
			var wide := 0.0
			while wide < 400.0 and (wide < 60.0 or World.land(c.x + d.x * (on + wide), c.z + d.z * (on + wide)) > -1.0):
				most = maxf(most, World.solid_y(c.x + d.x * (on + wide), c.z + d.z * (on + wide)))
				wide += 20.0
			if wide >= 280.0 or most > 7.0 or most < 0.5 or k._open(c + d * (on + wide + 60.0), d, 900.0) < 900.0:
				continue
			found += 1
			_put(130.0, true, atan2(-d.x, -d.z), c + d * (on - 700.0))
			for n in 60 * 12:
				_tick(0.0, 0.0, 1.0)
				if g.state != "fly":
					break
			over += int(g.state == "fly")
	_is("sandbanks: over %d of %d, and nobody touched the stick" % [over, found], over == found)
	_islands()
	var tried := 0
	var back := 0
	var least := INF
	for q: Array in World.sites.sea.slice(0, 14):     # straight at the first coast there is, and hands off with the camera away: it turns away by itself
		var c := Vector3(q[0], 0, q[1])
		for i in 3:
			var yaw := i * TAU / 3.0
			_put(125.0, true, yaw, c)
			if [0.0, 0.5, -0.5, 1.0, -1.0].all(func(x: float) -> bool: return k._dry_after(x) < 14.0):      # (nobody could turn there)
				continue
			tried += 1
			for n in 60 * 60:
				g.strike.watching = true
				p.by_lever = false
				k._over(DT)
				k._ride(DT, k._by_itself(), maxf(k._power(), 1.0 if k.lifts else 0.0), false)
				k._show(DT, Vector2.ZERO)
				k._warn(DT)
				k.touch()
				g.clock += DT
				if g.state != "fly":
					hit += 1
					break
				if k.runs_out < k.GIVES_BACK and k.wall < INF:         # (then it is his again: _hands_back)
					back += 1
					least = minf(least, k.runs_out)
					break
	g.strike.watching = false
	print("AB       %d times it saw no way out and gave him the wheel, %.1f s before the land at the latest" % [back, least if back > 0 else 0.0])
	_is("nobody at the wheel for a minute: %d of %d runs end on land without a word" % [hit, tried], hit == 0)


## Straight at every coast there is: with nobody at the stick, and with somebody who turns hard to the side the warning says, once it is red.
func _islands() -> void:
	for turns: bool in [false, true]:
		var n := 0
		var gone := 0
		var up_there := 0.0
		var secs := 0.0
		for q: Array in World.sites.sea:
			for i in 8:
				var yaw := i * TAU / 8.0
				var c := Vector3(q[0], 0, q[1])
				var on: float = k._open(c, Vector3.FORWARD.rotated(Vector3.UP, yaw), 5000.0)
				if on >= 5000.0 or on < 1300.0:
					continue
				n += 1
				_put(125.0, true, yaw, c + Vector3.FORWARD.rotated(Vector3.UP, yaw) * (on - 1300.0))
				var way := 0.0
				for step in 60 * 40:
					if turns and k.wall < k.v * k.TURNS_IN:
						way = k.side
					elif k.wall == INF:
						way = 0.0
					_tick(way, 0.0, 1.0)
					secs += DT
					up_there += DT if k.at.y > 20.0 else 0.0
					if g.state != "fly":
						gone += 1
						if a.has("--lost"):
							print("AB       lost at %d %d, %.0f m over the sea, %.0f km/h, climbing %.0f of %.0f m/s, wall %.0f" % [int(k.at.x), int(k.at.z), k.at.y, k.v * 3.6, k.rise, k.lift, k.wall])
						break
		if turns:
			_is("%d times straight at a coast, and turning away when the warning is red: %d lost, %.0f %% of the time so high that they see it" % [n, gone, 100.0 * up_there / secs], gone <= n * 0.03)
		else:
			print("AB       %d times straight at a coast, and nobody at the stick for 40 s: %d lost" % [n, gone])


func _missiles() -> void:
	print("AB ==== MISSILES")
	for type: String in ["gunboat", "destroyer", "cruiser", "freighter_x", "lander_x"]:
		for far: float in [700.0, 1700.0]:
			_put(125.0)
			var n := 0
			var t := 0.0
			var f := g.spawn(type, sea + Vector3(60, 0, -far), Vector3.RIGHT)
			f.position.y = 0.0
			while f.hp > 0.0 and t < 60.0 and n < 6:
				if n == 0 or g.rockets.is_empty():
					g.mark = f
					g.lock = 1.0
					k.next_t = 0.0
					k.release()
					n += 1
				while not g.rockets.is_empty() and t < 60.0:
					_put_back(125.0)
					g.tick(DT)
					t += DT
			_is("%s, %d m away: gone after %d missile%s, %.1f s" % [type, int(far), n, "" if n == 1 else "s", t], f.hp <= 0.0 and n <= (3 if type == "cruiser" else 1))
	for q: Array in [["destroyer", 200.0, -2200.0, "ahead of it, nothing picked and no lock", false], ["destroyer", 0.0, 0.0, "far away, picked", true], ["gunboat", 1800.0, 1500.0, "behind it, picked", true], ["gunboat", 2600.0, 0.0, "right beside it, picked", true],
			["flak", 5200.0, -200.0, "a flak gun on land, picked", true], ["lorry", 700.0, -2500.0, "a truck, picked", true]]:
		_put(125.0)
		var there := sea + Vector3(q[1], 0, q[2])
		if q[1] == 0.0:                               # (on some other sea, with islands between)
			for s: Array in World.sites.sea:
				var d := sea.distance_to(Vector3(s[0], 0, s[1]))
				if d > 5500.0 and d < 9000.0 and World.land(s[0], s[1]) < -3.0:
					there = Vector3(s[0], 0, s[1])
					q[3] = "%.1f km away, picked" % (d / 1000.0)
		var f := g.spawn(q[0], there, Vector3.RIGHT)
		f.position = there
		f.position.y = maxf(World.floor_y(f.position.x, f.position.z), 0.0)
		var other: Foe = g.spawn("gunboat", sea + Vector3(0, 0, -1500), Vector3.RIGHT) if q[4] else null      # (somebody else right before its nose: it must not go for him)
		if other:
			other.position = sea + Vector3(0, 0, -1500)
		g.mark = null
		g.lock = 0.0
		g.choice.who = f if q[4] else null
		k.next_t = 0.0
		k.release()
		var t := 0.0
		while not g.rockets.is_empty() and t < 40.0:
			_put_back(125.0)
			g.tick(DT)
			t += DT
			if a.has("--trace") and fmod(t, 1.0) < DT and not g.rockets.is_empty():
				var r: Missile = g.rockets[0]
				print("AB       t %.0f  %.0f m from it, %.0f m high, for %s, %.0f m/s" % [t, r.position.distance_to(f.position), r.position.y, "it" if r.target == f else str(r.target), r.speed])
		_is("%s: hit after %.1f s%s" % [q[3], t, "" if not is_instance_valid(f) or f.hp <= 0.0 else " (%d left)" % int(f.hp)], (not is_instance_valid(f) or f.hp <= 0.0) and (other == null or other.hp >= other.full))
		g.choice.release(false)
	var small := 0
	var downed := 0
	for far: float in [900.0, 1700.0, 2300.0]:      # planes: the same button, a small one
		for high: float in [200.0, 1200.0]:
			_put(125.0)
			var f := g.spawn("viper", sea, Vector3.RIGHT)
			f.position = sea + Vector3(far * 0.5, high, -far * 0.8)
			f.hp = 30.0
			g.choice.who = f
			k.next_t = 0.0
			var had := int(g.rack)
			k.release()
			small += int(int(g.rack) == had and k.darts < float(k.DARTS))
			var t := 0.0
			while not g.rockets.is_empty() and t < 12.0:
				_put_back(125.0)
				f.speed = 170.0
				g.tick(DT)
				t += DT
			downed += int(not is_instance_valid(f) or f.hp <= 0.0)
			g.choice.release(false)
	_is("6 fighters, 900 to 2300 m away: %d times a small one, %d of them hit" % [small, downed], small == 6 and downed >= 4)
	for q: Array in [[40.0, 2200.0, "viper", true], [50.0, 5000.0, "gunboat", true], [75.0, 1200.0, "gunboat", false]]:      # its sights
		_put(125.0)
		var w := g.spawn(q[2], sea, Vector3.RIGHT)
		g.lock = 0.0
		g.mark = null
		for i in 90:
			w.position = k.at + Vector3(0, 0, -float(q[1])).rotated(Vector3.UP, deg_to_rad(q[0]))
			w.kind = Foe.TYPES[q[2]].kind
			_put_back(125.0)
			g.choice.locks(DT)
		_is("%s %d degrees to the side, %d m away: %s" % [q[2], int(q[0]), int(q[1]), "locked" if q[3] else "no lock"], (g.lock >= 1.0) == bool(q[3]))
		g.drop(w)
	_guns()
	# who sees it
	_put(125.0)
	for q: Array in [["viper", 900.0, false], ["viper", 380.0, true], ["flak", 900.0, false], ["destroyer", 900.0, false], ["destroyer", 500.0, true]]:
		var w := g.spawn(q[0], sea, Vector3.RIGHT)
		w.position = k.at + Vector3(0, 0, -float(q[1]))
		w.knows = 0.0
		_is("%s %d m away: %s" % [q[0], int(q[1]), "sees it" if q[2] else "sees nothing"], g.veil.sees(w, 1800.0) == bool(q[2]))
		k.shows = 1.0
		w.knows = 0.0
		_is("... and when a missile has just left: sees it", g.veil.sees(w, 1800.0))
		k.shows = 0.0
		g.drop(w)


## Keeps it where it is while its missile is on its way.
func _put_back(v: float) -> void:
	k.v = v
	k.at = sea + Vector3(0, k.at.y, 0)
	p.position = k.at
	k.yaw = 0.0
	k.path = 0.0
	_ask(0.0, 0.0, 0.8)
