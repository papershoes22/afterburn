extends RefCounted
## The test pilot in PETREL: out of the water, round the islands (he looks for a way on a grid of what is water), at a ship or something near the shore from far
## enough out, away again before the land comes, one hop on the way, and back into the ring for more missiles. In all four ways of steering.

const CELL := 128.0
const WIDE := 230                 # so many of them each way

var throttles := true             # (bot.gd leaves engines and flaps alone)
var b: RefCounted
var g: Game
var p: Dictionary
var k: Kit
var grid: AStarGrid2D
var corner := Vector2.ZERO
var way: PackedVector2Array = []
var way_t := 0.0
var prey: Foe
var aside := 0.0                  # seconds left of getting away from the shore, or from what he has shot at
var hopped := false
var hop_t := 0.0
var log_t := 0.0
var empty := false
var run_for: Foe
var run_from := Vector3.ZERO
var runs := false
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
			"%s %d m" % [prey.type, int(prey.position.distance_to(k.at))] if is_instance_valid(prey) else "nobody", "%d" % int(k.wall) if k.wall < INF else "none", g.goal_text])
	way_t -= dt
	aside -= dt
	if g.rack < 1.0 and not empty:
		empty = true
		print("AB %6.1f no missiles left, going home" % g.clock)
	elif g.rack >= 6.0:
		empty = false
	if g.goal_of == "trip":
		p.look = not b.o.has("walk") and g.player.air_t > 4.0
	if g.landing and g.data.has("isle") and (g.step_t > 240.0 or b.o.has("hurry") and not g.player.wheels):
		p.look = fmod(g.step_t, 5.0) > 2.0
	if g.landing or empty or g.hull < float(g.plane.hull) * 0.22 or g.goal_of == "home":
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


## A water cell as near as it gets to there, on our side of it.
func _beside(to: Vector3) -> Vector2i:
	var c := _index(to)
	var best := c
	var least := INF
	for x in range(-12, 13):
		for y in range(-12, 13):
			var q := c + Vector2i(x, y)
			if grid.is_in_boundsv(q) and not grid.is_point_solid(q):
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
	var aim := Vector3(to.x, 0, to.z)
	if k._open(k.at, Vector3(to.x - k.at.x, 0, to.z - k.at.z).normalized(), far) < far - 60.0:      # not straight there: the furthest corner of the way that he can see
		for i in range(way.size() - 1, -1, -1):
			var q := Vector3(way[i].x, 0, way[i].y)
			var d := q.distance_to(Vector3(k.at.x, 0, k.at.z))
			if d < 2600.0 and d > 60.0 and (i <= 1 or k._open(k.at, Vector3(q.x - k.at.x, 0, q.z - k.at.z).normalized(), d) >= d - 50.0):
				aim = q
				break
	var f := Vector3.FORWARD.rotated(Vector3.UP, k.path)
	narrow = [-0.7, 0.0, 0.7].any(func(a: float) -> bool: return k._open(k.at, f.rotated(Vector3.UP, a), 1300.0) < 1250.0)
	if k.up and k.wall < k.v * 9.5 and k._open(k.at, ((aim - k.at) * Vector3(1, 0, 1)).normalized(), 900.0) < 850.0:      # (whatever the grid says)
		_turn_away()
	else:
		_steer(aim - k.at)
	return far


## Which way, with whatever he steers by. y: up.
func _steer(to: Vector3, y := 0.0) -> void:
	var dir := Vector3(to.x, 0, to.z).normalized()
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
	if Snd.easy():
		p.more = 1.0 if k.v < want - 2.0 else 0.0
		p.brake = k.v > want + 6.0
		return
	var to := clampf(pow(want / 153.0, 2.0) + (want - k.v) * 0.06, 0.0, 1.0) if want > 60.0 else (0.0 if want < 1.0 or k.v > want else 0.45)
	p.more = clampf((to - g.player.lever) * 9.0, 0.0, 1.0)
	p.less = 1.0 if g.player.lever > to + 0.04 else 0.0
	p.brake = k.v > want + 12.0 or want < 1.0 and k.v > 1.5


# ---------------------------------------------------------------- what he does

func _home() -> void:
	var to: Vector3 = k.berth()
	var far := _go_to(to)
	if far < 150.0 and k.v < 14.0 or k._home() and k.v < 3.0:
		_speed(0.0)
		return
	_speed(clampf(sqrt(maxf(far - 90.0, 0.0) * 5.0), 9.0, 125.0) if k.up or far < 1500.0 else 125.0)


func _pick() -> Foe:
	var best: Foe = null
	var least := INF
	for f in g.foes:
		if f.side == 0 or not f.alive() or f.shut or f.t.has("flat") or not k.hunts(f):
			continue
		var d := f.position.distance_to(k.at)
		if f.meant(g.goal_of):
			d *= 0.4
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
	if not k.up:                                      # the way with the most water before him, and everything the engines have
		_steer(k.berth() + k._berth_at(g.field)[1] * 4000.0 - k.at if k._home() else Vector3.FORWARD.rotated(Vector3.UP, k.yaw))
		p.more = 1.0
		p.less = 0.0
		return
	if not hopped and g.player.air_t > 14.0 and k.wall == INF:      # once, to see that it can
		hop_t += dt
		if hop_t > 4.0:
			hopped = true
			print("AB %6.1f a hop, %.0f m high" % [g.clock, k.clear])
		_steer(Vector3.FORWARD.rotated(Vector3.UP, k.yaw), 1.0)
		_speed(150.0)
		return
	prey = _pick()
	if _round_ships():
		_speed(105.0)
		return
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
	if g.lock >= 1.0 and g.mark == prey and far > 500.0 and k.next_t <= 0.0 and (k.away_ones.is_empty() or prey.type in ["hq", "works", "pens", "cruiser", "turbines"]):
		p.rocket = true
	elif far < 2300.0 and g.mark != prey and g.player.ahead().angle_to(to) < 0.7 and fmod(g.clock, 0.6) < dt:
		p.next = true
	if aside > 0.0:
		_turn_away()
		_speed(105.0 if k.wall == INF else 82.0)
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


func _turn_away() -> void:
	_steer(Vector3.FORWARD.rotated(Vector3.UP, k.yaw - k._by_itself().x * 0.8))


## Somebody's ship right in the way: past it.
func _round_ships() -> bool:
	for f in g.foes:
		if f.kind == "sea" and f.alive() and not f.shut:
			var to: Vector3 = f.position - k.at
			to.y = 0.0
			var off := g.player.ahead().signed_angle_to(to, Vector3.UP)
			if to.length() < 750.0 and absf(off) < 0.30:
				_steer(Vector3.FORWARD.rotated(Vector3.UP, k.yaw - (1.0 if off > 0.0 else -1.0) * 0.8))
				return true
	return false
