extends RefCounted
## The test pilot in PETREL: out of the water, round the islands (he looks for a way on a grid of what is water), a big missile from far off for whatever is strong, both turrets
## for the rest, small missiles for planes, once up and down again on the way. In all four ways of steering.

const CELL := 128.0
const WIDE := 230                 # so many of them each way

var throttles := true             # (bot.gd leaves engines and flaps alone)
var b: RefCounted
var g: Game
var p: Dictionary
var k: Kit
var grid: AStarGrid2D
var corner := Vector2.ZERO
var joined := {}
var way: PackedVector2Array = []
var way_t := 0.0
var prey: Foe
var aside := 0.0                  # seconds left of getting away from the shore, or from what he has shot at
var hopped := false
var hop_t := 0.0
var log_t := 0.0
var run_for: Foe
var run_from := Vector3.ZERO
var runs := false
var heed_t := 0.0
var stops := false
var turned := 0.0                 # how far round he has gone lately
var straight := 0.0
var follows := false              # it can fly the way he has looked for
var follow_t := 0.0
var heed_x := INF                 # what he has to do instead of what he wants (INF: nothing)
var narrow := false               # land all round: slower, or he can't get round the corners


func _init(bot: RefCounted) -> void:
	b = bot


func play(game: Game, dt: float) -> bool:
	g = game
	p = g.pad
	k = g.kit
	if g.strike.watching or g.seats.gunning():
		return true
	for r in g.rockets:
		if not r.mine and not r.lost and r.target == g.player and r.position.distance_to(g.player.position) < 420.0 and randf() < 0.2:
			p.roll = true
	log_t -= dt
	if b.o.has("log") and log_t <= 0.0:
		log_t = 4.0
		print("AB  t%4d %3d km/h %4.1f m %s | missiles %d hull %d seen by %d | %s | wall %s | %s" % [int(b.clock), int(k.v * 3.6), k.clear, "up" if k.up else "in the water", int(g.rack), int(g.hull), g.veil.watched,
			"%s %d m" % [prey.type, int(prey.position.distance_to(k.at))] if is_instance_valid(prey) else "nobody", "%d" % int(k.wall) if k.wall < INF else "none", g.goal_text],
			"| at %d %d, %s" % [int(k.at.x - g.field.x), int(k.at.z - g.field.z), "on the way" if follows else ("as he wants" if heed_x == INF else "has to turn %.1f" % heed_x)])
	way_t -= dt
	aside -= dt
	straight -= dt
	turned = turned * exp(-dt / 150.0) + float(k.spin) * dt if k.up else 0.0
	if absf(turned) > PI * 1.7:                       # (what he goes for lies inside the circle he turns in: round and round it for ever. A bit straight on, then he can reach it)
		turned = 0.0
		straight = 10.0
	if g.goal_of == "trip":
		p.look = not b.o.has("walk") and g.player.air_t > 4.0
	if g.landing and g.data.has("isle") and (g.step_t > 240.0 or b.o.has("hurry") and not g.player.wheels):
		p.look = fmod(g.step_t, 5.0) > 2.0
	if g.landing or g.hull < float(g.plane.hull) * 0.22 or g.goal_of == "home":
		_home()
		return true
	_hunt(dt)
	return true


# ---------------------------------------------------------------- the way

func _index(q: Vector3) -> Vector2i:
	return Vector2i(clampi(int((q.x - corner.x) / CELL), 0, WIDE - 1), clampi(int((q.z - corner.y) / CELL), 0, WIDE - 1))


func _map() -> void:
	if grid and absf(k.at.x - corner.x - WIDE * CELL * 0.5) < WIDE * CELL * 0.3 and absf(k.at.z - corner.y - WIDE * CELL * 0.5) < WIDE * CELL * 0.3:
		return
	corner = Vector2(k.at.x, k.at.z) - Vector2.ONE * WIDE * CELL * 0.5
	grid = AStarGrid2D.new()
	grid.region = Rect2i(0, 0, WIDE, WIDE)
	grid.cell_size = Vector2.ONE * CELL
	grid.offset = corner + Vector2.ONE * CELL * 0.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var dry := {}
	for x in WIDE:
		for y in WIDE:
			var c := corner + Vector2(x + 0.5, y + 0.5) * CELL
			var land := false
			for e: Vector2 in [Vector2.ZERO, Vector2(50, 50), Vector2(-50, 50), Vector2(50, -50), Vector2(-50, -50)]:
				land = land or World.land(c.x + e.x, c.y + e.y) > -1.5
			if land:
				dry[Vector2i(x, y)] = true
				grid.set_point_solid(Vector2i(x, y))
	for c: Vector2i in dry:                           # (and keep off the shore)
		for x in range(-4, 5):
			for y in range(-4, 5):
				var q := c + Vector2i(x, y)
				if grid.is_in_boundsv(q) and not dry.has(q):
					grid.set_point_weight_scale(q, maxf(grid.get_point_weight_scale(q), 9.0 - maxi(absi(x), absi(y)) * 2.0))
	joined.clear()                                    # the water he is on, and no pond beside it (one lay next to his place at home, and there was no way into it)
	var here := _index(k.at)
	var ponds := {}
	for r in 16:
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var c := here + Vector2i(x, y)
				if maxi(absi(x), absi(y)) != r or not grid.is_in_boundsv(c) or grid.is_point_solid(c) or ponds.has(c):
					continue
				joined = _all_joined(c)
				if joined.size() > 2000:
					return
				ponds.merge(joined)
	joined.clear()


func _all_joined(from: Vector2i) -> Dictionary:
	var all := {from: true}
	var next: Array[Vector2i] = [from]
	while not next.is_empty():
		var c: Vector2i = next.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q := c + d
			if grid.is_in_boundsv(q) and not all.has(q) and not grid.is_point_solid(q):
				all[q] = true
				next.append(q)
	return all


## A water cell as near as it gets to there, on our side of it.
func _beside(to: Vector3) -> Vector2i:
	var c := _index(to)
	var best := c
	var least := INF
	for x in range(-12, 13):
		for y in range(-12, 13):
			var q := c + Vector2i(x, y)
			if grid.is_in_boundsv(q) and not grid.is_point_solid(q) and (joined.is_empty() or joined.has(q)):
				var at := grid.get_point_position(q)
				var d := at.distance_to(Vector2(to.x, to.z)) + at.distance_to(Vector2(k.at.x, k.at.z)) * 0.05
				if d < least:
					least = d
					best = q
	return best


## Round the islands to there. Returns how far it still is.
func _go_to(to: Vector3) -> float:
	_map()
	if way_t <= 0.0 or way.is_empty():
		way_t = 2.0
		way = grid.get_point_path(_beside(k.at), _beside(to))
	var far := Vector2(to.x - k.at.x, to.z - k.at.z).length()
	if k.up and k.at.y > 25.0:                        # (over land just now: straight on)
		_direct(to - k.at)
		return far
	var aim := Vector3(to.x, 0, to.z)
	if k._open(k.at, Vector3(to.x - k.at.x, 0, to.z - k.at.z).normalized(), far) < far - 60.0:
		aim = _next_on_way(k.at)
		follow_t -= 1.0
		if follow_t <= 0.0:
			follow_t = 4.0
			follows = k.up and _can_follow()
	else:
		follows = false
	var f := Vector3.FORWARD.rotated(Vector3.UP, k.path)
	if straight > 0.0:
		follows = false
		_steer(f)
		return far
	narrow = [-0.7, 0.0, 0.7].any(func(a: float) -> bool: return k._open(k.at, f.rotated(Vector3.UP, a), 1300.0) < 1250.0)
	_steer(aim - k.at, 0.0, follows)
	return far


## The point of the way that lies some 450 m ahead of there.
func _next_on_way(q: Vector3) -> Vector3:
	if way.is_empty():
		return q + Vector3.FORWARD.rotated(Vector3.UP, k.path) * 500.0
	var at := Vector2(q.x, q.z)
	var i := 0
	var least := INF
	for n in way.size():
		if way[n].distance_squared_to(at) < least:
			least = way[n].distance_squared_to(at)
			i = n
	while i < way.size() - 1 and way[i].distance_to(at) < 450.0:
		i += 1
	return Vector3(way[i].x, 0, way[i].y)


## Can it fly that way, turning no better than it does, for the next half minute or to its end?
func _can_follow() -> bool:
	if way.is_empty():
		return false
	var q := k.at as Vector3
	var path: float = k.path
	var turn: float = k.spin
	for n in 35:
		var d := _next_on_way(q) - q
		var a: Array = k._run_on(q, path, turn, clampf(wrapf(path - atan2(-d.x, -d.z), -PI, PI) * 2.6 - turn * 1.6, -1.0, 1.0), 0.8, n * 0.8)
		if float(a[0]) < 0.8:
			return false
		q = a[1]
		path = a[2]
		turn = a[3]
		if Vector2(q.x, q.z).distance_to(way[way.size() - 1]) < 350.0:
			return true
	return true


## How long he stays on the water if he turns like this for four seconds. A whole circle after it, to one side or the other, is as good as for ever: a channel that ends
## half a minute further on is not, and he flew into one.
func _room_after(x: float) -> float:
	var bump := _rams(x)
	if bump < INF:
		return bump
	var a: Array = k._run_on(k.at, k.path, k.spin, x, 4.0, 0.0)
	if float(a[0]) >= 4.0:
		for round_to: float in [1.0, -1.0]:
			if float(k._run_on(a[1], a[2], a[3], round_to, 48.0, 4.0)[0]) >= 48.0:
				return 100.0
	return k._way_out(x)


## What he may turn: as near as it gets to what he wants and still leaves him a way out. (Looking only at what lies ahead he got into bays he could not turn round in.)
func _heed(want: float) -> float:
	heed_t -= 1.0
	if heed_t > 0.0:
		return want if heed_x == INF else heed_x
	heed_t = 4.0
	var ways: Array = [want, 0.0, 1.0, -1.0]
	ways.sort_custom(func(u: float, w: float) -> bool: return absf(u - want) < absf(w - want))
	var best := want
	var most := -1.0
	for x: float in ways:
		var secs: float = _room_after(x) + (2.0 if x == heed_x else 0.0)      # (rather what he is doing already: left, right and left again is straight on)
		if secs > most + 0.5:
			most = secs
			best = x
		if most >= 100.0:
			break
	heed_x = INF if best == want else best
	return best


## Which way, with whatever he steers by. y: up.
func _steer(to: Vector3, y := 0.0, sure := false) -> void:
	var dir := Vector3(to.x, 0, to.z).normalized()
	var want := 0.0
	if k.up:
		want = clampf(wrapf(k.yaw - atan2(-dir.x, -dir.z), -PI, PI) * 2.6 - k.spin * 1.6, -1.0, 1.0)
	if not k.up or (sure or stops) and _rams(want) == INF:      # (he has looked where it leads)
		heed_x = INF
	else:
		var may := _heed(want)
		if may != want:
			dir = Vector3.FORWARD.rotated(Vector3.UP, k.yaw - may * 1.2)      # (well to the side: by the circle he only gets a turn as sharp as the circle is far off)
	if g.from_above():
		p.steer = Vector2(dir.x, -dir.z)
	elif Snd.aims():
		b._mouse(g, g.aim.yaw, g.aim.pitch, (dir + Vector3.UP * y * 0.25).normalized(), 0.35 + 0.13 * float(Snd.opt.aim_speed), 0.3)
	else:
		var off := wrapf(k.yaw - atan2(-dir.x, -dir.z), -PI, PI)
		p.steer = Vector2(clampf(off * 2.6 - k.spin * 1.6, -1.0, 1.0), y)


func _speed(want: float) -> void:
	if narrow and want > 82.0:
		want = 82.0
	if k.up and heed_x != INF and not stops and want > 66.0:      # (he can't turn as he wants: slower, and he needs much less room for it)
		want = 66.0
	if Snd.easy():
		p.more = 1.0 if k.v < want - 2.0 else 0.0
		p.brake = k.v > want + (6.0 if want > 20.0 else 1.5)
		return
	var to := clampf(pow(want / 153.0, 2.0) + (want - k.v) * 0.06, 0.0, 1.0) if want > 60.0 else (0.0 if want < 1.0 or k.v > want else 0.45)
	p.more = clampf((to - g.player.lever) * 9.0, 0.0, 1.0)
	p.less = 1.0 if g.player.lever > to + 0.04 else 0.0
	p.brake = k.v > want + 12.0 or want < 1.0 and k.v > 1.5


# ---------------------------------------------------------------- what he does

## Home like to a runway: first to the outer end of the open water before his place, then straight in. Anywhere in its ring is good enough.
func _home() -> void:
	var to: Vector3 = k.berth()
	var out: Vector3 = to + k._berth_at(g.field)[1] * 1800.0
	var off: Vector3 = (to - k.at) * Vector3(1, 0, 1)
	var far := off.length()
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, k.path)
	stops = far < 380.0 or far < 2700.0 and ahead.angle_to(off) < 0.6 and k._open(k.at, off.normalized(), far) >= far - 60.0
	if stops:                                         # (straight to the place where he stops: no way out needed)
		_steer(off if far > 150.0 else ahead)
		_speed(0.0 if far < 380.0 else clampf(sqrt((far - 300.0) * 4.4), 7.0, 120.0))
	elif Vector2(out.x - k.at.x, out.z - k.at.z).length() < 700.0:
		_steer(off)
		_speed(66.0)
	elif k.up and far > 2600.0:                       # (right over the islands: that is what it can do now)
		_direct(out - k.at)
		_speed(135.0)
	else:
		_go_to(out)
		_speed(105.0)


func _pick() -> Foe:
	var best: Foe = null
	var least := INF
	for f in g.foes:
		if f.side == 0 or not f.alive() or f.shut or f.t.has("flat") and not f.meant(g.goal_of) or not k.hunts(f):
			continue
		var d := f.position.distance_to(k.at)
		if f.meant(g.goal_of):
			d *= 0.4
		elif f.kind in k.FLYING:
			d += 1500.0 if f.hunt else 6000.0
		elif f.kind != "sea":
			d += 9000.0
		if f == prey:
			d *= 0.8
		if d < least:
			least = d
			best = f
	return best


func _hunt(dt: float) -> void:
	narrow = false
	stops = false
	if not k.up:                                      # the way with the most water before him, and everything the engines have
		if k._home() and k.v < 1.5 and k.tow_to != INF and absf(wrapf(k.tow_to - k.yaw, -PI, PI)) > 0.06:      # (the tug is still at it)
			_speed(0.0)
			return
		_steer(Vector3.FORWARD.rotated(Vector3.UP, k.yaw))
		p.more = 1.0
		p.less = 0.0
		return
	if not hopped and g.player.air_t > 14.0 and k.wall == INF:      # once, to see that it can
		hop_t += dt
		if hop_t > 4.0:
			hopped = true
			print("AB %6.1f up, %.0f m high" % [g.clock, k.clear])
		_steer(Vector3.FORWARD.rotated(Vector3.UP, k.yaw), 1.0)
		_speed(150.0)
		return
	prey = _pick()
	if g.goal_of == "trip" or prey == null:
		var to := g.middle if g.beach.on == "" else g.beach.off(900.0)
		if g.goal_of != "trip" and Vector2(to.x - k.at.x, to.z - k.at.z).length() < 1900.0:
			_turn_away()
		else:
			_go_to(to)
		_speed(125.0)
		return
	var to: Vector3 = prey.position - k.at
	to.y = 0.0
	var far := to.length()
	if far < 7500.0 and g.choice.who != prey:
		g.choice.take(prey)
	if prey.kind in k.FLYING:
		_fight(to, far)
		return
	if not _strong(prey):
		_strafe(to, far)
		return
	if g.choice.who == prey and g.rack >= 1.0 and k.next_t <= 0.0 and far > 450.0 and (k.away_ones.is_empty() or prey.type in ["hq", "works", "pens", "cruiser", "turbines", "dam", "hive"] and k.away_ones.size() < 4):
		p.rocket = true
	if aside > 0.0:
		_turn_away()
		_speed(105.0 if k.wall == INF else 82.0)
		return
	p.fire = far < 1250.0
	if far < 5500.0:                                  # (near enough: round and round out here, while the missiles do it)
		if aside <= 0.0 and k.wall == INF and heed_x == INF:
			_steer(to.rotated(Vector3.UP, 1.45))
			_speed(105.0)
		else:
			_turn_away()
			_speed(100.0)
		return
	if prey.kind != "sea":                            # something on land: straight in from far out, where the water reaches nearest to it, one shot, and away again
		if run_for != prey:
			run_for = prey
			run_from = _way_in(prey.position)
			runs = false
		var start := Vector2(run_from.x - k.at.x, run_from.z - k.at.z).length()
		runs = runs or start < 500.0 or far > 2500.0 and far < 4500.0 and k._open(k.at, to.normalized(), 1300.0) >= 1300.0 and to.normalized().dot((prey.position - run_from).normalized()) > 0.95
		if runs and (k.wall < k.v * 9.0 or not k.away_ones.is_empty()):
			runs = false
			aside = 9.0
		elif runs:
			_steer(to)
			_speed(90.0)
		else:
			_go_to(run_from)
			_speed(120.0)
		return
	if far < 900.0 or k.wall < k.v * 10.5:            # too near to turn on, or the shore: out, and round again
		aside = 11.0
		return
	var clear_way: float = k._open(k.at, to.normalized(), far)
	if far < 4200.0 and clear_way > 1000.0 and clear_way > minf(far - 1200.0, 1500.0):
		_steer(to)
		_speed(100.0)
		if far < 1100.0:
			aside = 9.0
		return
	_go_to(prey.position)
	_speed(120.0)


## Is that worth one of the big ones, or do the turrets do it?
func _strong(f: Foe) -> bool:
	if f.kind == "bot":
		return float(f.t.get("armor", 1.0)) < 0.4 or f.full > 250.0
	return f.kind in Foe.GROUND and (float(f.t.get("armor", 1.0)) < 0.5 or f.full > 210.0 or f.type in Foe.BUILDINGS or f.t.has("flat"))


## Straight there, over low land too; round what is too high.
func _direct(to: Vector3, high := 0.0) -> void:
	heed_x = INF
	stops = true                                      # (no looking for water: he flies)
	if k.wall < k.v * float(k.TURNS_IN) * 1.2 and k.side != 0.0:
		_steer(Vector3.FORWARD.rotated(Vector3.UP, k.yaw - k.side * 1.2), 1.0 if k.wall < k.v * 5.0 else high)
	else:
		_steer(to, high)
	stops = false


## A plane: a small missile as soon as it is near enough, both turrets when it is nearer still, and always towards it.
func _fight(to: Vector3, far3: float) -> void:
	var far := prey.position.distance_to(k.at)
	var on_its_way := g.rockets.any(func(m: Missile) -> bool: return m.mine and m.target == prey)
	if g.choice.who == prey and far < float(k.DART_FAR) * 0.92 and k.darts >= 1.0 and k.next_t <= 0.0 and not on_its_way:
		p.rocket = true
	p.fire = far < 1300.0
	if far3 < 900.0 and prey.kind != "path":
		_direct(Vector3.FORWARD.rotated(Vector3.UP, k.yaw))
	else:
		_direct(to + prey.vel * Vector3(1, 0, 1) * minf(far3 / 200.0, 8.0))
	_speed(150.0 if far > 2500.0 else 115.0)


## Something soft: past it with both turrets, away, and past it again.
func _strafe(to: Vector3, far: float) -> void:
	p.fire = far < 1300.0
	if far < 420.0 or aside > 0.0 and far < 2200.0:
		aside = maxf(aside, 0.5) if far >= 420.0 else 9.0
		_direct(Vector3.FORWARD.rotated(Vector3.UP, k.yaw))
	else:
		aside = 0.0
		_direct(to)
	_speed(120.0 if far > 2000.0 else 92.0)
	if g.rack >= 1.0 and k.next_t <= 0.0 and far > 900.0 and far < 3500.0 and k.away_ones.is_empty() and g.foes.filter(func(f: Foe) -> bool: return f.side == 1 and f.alive() and _strong(f)).is_empty():
		p.rocket = true                               # (nobody left who needs a big one)


## Where a run at something on land begins: 3.4 km out, in the direction from which the water comes nearest to it.
func _way_in(at: Vector3) -> Vector3:
	var best := Vector3.FORWARD
	var least := INF
	for i in 32:
		var d := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 32.0)
		var from := at + d * 3400.0
		if not k._wet(from.x, from.z):
			continue
		var shore: float = 3400.0 - k._open(from, -d, 3400.0) + k.at.distance_to(from) * 0.05
		if shore < least:
			least = shore
			best = d
	return at + best * 3400.0


## Away from what he has shot at (or on, if there is nobody); _heed sees to it that there is water.
func _turn_away() -> void:
	_steer(k.at - prey.position if is_instance_valid(prey) else Vector3.FORWARD.rotated(Vector3.UP, k.yaw))


## So many seconds until it runs into somebody's ship if he turns like this (INF: not in the next five; further ahead he need not care, and beside a convoy he would never get to shoot).
func _rams(x: float) -> float:
	var ships := g.foes.filter(func(f: Foe) -> bool: return f.kind == "sea" and f.alive() and not f.shut and f.position.distance_squared_to(k.at) < 6.4e5)
	if ships.is_empty():
		return INF
	var q := k.at as Vector3
	var path: float = k.path
	var turn: float = k.spin
	for n in range(1, 11):
		turn = lerpf(turn, x * k._most(k.v), 0.55)
		path -= turn * 0.5
		q += Vector3.FORWARD.rotated(Vector3.UP, path) * float(k.v) * 0.5
		for f: Foe in ships:
			var there := f.position + f.vel * n * 0.5
			if Vector2(there.x - q.x, there.z - q.z).length() < 80.0:
				return n * 0.5
	return INF
