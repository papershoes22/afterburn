class_name Machines
extends Node3D
## The robots that have taken the city, and the enemy's columns of trucks: how they find their way, walk, shoot, knock down houses and fall.
## Small ones keep to the streets and need the bridges; the big ones walk straight through whatever stands there. (What each kind can take
## and does: Foe.TYPES, kind "bot".)

const MOST := 46                  # so many robots at once and no more
const WADE := 0.38                # in the river they are slow
const LET_THROUGH := 5            # so many trucks in the city, and the column has done its job

var g: Game
var hives := {}                   # Foe -> seconds until its next squad
var every := 26.0
var squad := 5
var goal := Vector3.INF           # where they are going
var tag := "machine"              # which group a hive's robots belong to
var beam: MeshInstance3D
var beam_mat: ShaderMaterial
var road: Array[Vector3] = []
var road_long := 0.0
var losses := 0
var through := 0                  # trucks that got away
var flak_t := 0.0
var spread := false


func _init(game: Game) -> void:
	g = game


# ---------------------------------------------------------------- getting them there

## Hives dropped into the city. s.hives: [metres east, metres south] each; every: seconds between squads.
func land_hives(s: Dictionary) -> void:
	var c := _middle()
	every = s.get("every", 26.0)
	squad = s.get("squad", 5)
	goal = g.town.shelter.at if g.town.shelter else c
	for q: Array in s.hives:
		var at := c + Vector3(q[0], 0, q[1])
		at.y = c.y + 0.6
		for b in g.town.around(at, 30.0):             # whatever stood there is under it now
			g.town.hurt(b, 9999.0, at, false)
		var f := g.spawn("hive", at, Vector3.BACK)
		f.tag = "machine"
		hives[f] = randf_range(2.0, 8.0) + hives.size() * 5.0
	g.town.down = 0
	g.town.total = g.town.blocks.filter(func(b: Town.Block) -> bool: return b.hp > 0.0 and b.kind != "c_trees" and not b.ours).size()


## A few of them at once. s.bots: {type: how many}, at: [east, south] in the city.
func send(s: Dictionary) -> void:
	var c := _middle()
	if goal == Vector3.INF:
		goal = g.town.shelter.at if g.town.shelter else c
	for type: String in s.bots:
		for i in int(s.bots[type]):
			var q: Array = (s.at as Array)[i % (s.at as Array).size()]
			var at := c + Vector3(float(q[0]) + (i / (s.at as Array).size()) * 9.0, 0, q[1])
			_walker(type, at)


## The middle of the town they are in, or of the sortie where there is none.
func _middle() -> Vector3:
	return g.town.centre if not g.town.here.is_empty() else g.middle


func _walker(type: String, at: Vector3) -> Foe:
	at.y = maxf(World.land(at.x, at.z), -2.0) + 0.6
	var to := (goal - at) * Vector3(1, 0, 1)
	var f := g.spawn(type, at, to.normalized() if to.length() > 1.0 else Vector3.BACK)
	f.tag = tag if not g.siege.on else "siege"
	f.position.y = at.y
	if type in ["strider", "colossus"]:
		f.route.append(Vector3(goal.x, 0, goal.z))
	else:
		f.route = _way(at, goal)
	f.beam_t = randf_range(4.0, 9.0)
	f.rest = randf_range(1.0, 5.0)
	f.rocket_t = randf_range(5.0, 12.0)
	return f


func _way(from: Vector3, to: Vector3) -> Array[Vector3]:
	return g.siege.way(from, to) if g.siege.on and not g.siege.streets else _streets(from, to)


## Along the streets from here to there: the shortest way, but not always the same one; over a bridge if one still stands.
func _streets(from: Vector3, to: Vector3) -> Array[Vector3]:
	if g.town.here.is_empty():                        # no streets: straight there, not quite in one line
		return [from.lerp(to, 0.5) + Vector3(randf_range(-60, 60), 0, randf_range(-60, 60)), Vector3(to.x, 0, to.z)]
	var c := g.town.centre
	var ns: Array = g.town.here.ns
	var ew: Array = g.town.here.ew
	var w := ns.size()
	var near := func(p: Vector3) -> int:
		var i := 0
		var j := 0
		for k in ns.size():
			if absf(c.x + float(ns[k]) - p.x) < absf(c.x + float(ns[i]) - p.x):
				i = k
		for k in ew.size():
			if absf(c.z + float(ew[k]) - p.z) < absf(c.z + float(ew[j]) - p.z):
				j = k
		return j * w + i
	var a: int = near.call(from)
	var b: int = near.call(to)
	var river: Array = g.town.here.river if g.town.here.river is Array else []      # [north bank, south bank], or [west, east, "ns"]
	var down := river.size() > 2                      # it runs north and south
	var bank := -9                                    # the last street before the water
	for k in (ns if down else ew).size():
		if not river.is_empty() and float((ns if down else ew)[k]) < float(river[0]) + 1.0:
			bank = k
	var open := {}
	for q: Town.Block in g.town.blocks:
		if q.kind == "c_bridge" and q.hp > 0.0:
			for k in (ew if down else ns).size():
				if absf((c.z + float(ew[k]) - q.at.z) if down else (c.x + float(ns[k]) - q.at.x)) < 4.0:
					open[k] = true
	var cost := {a: 0.0}
	var back := {}
	var edge := [a]
	while not edge.is_empty():
		var best: int = edge[0]
		for q: int in edge:
			if cost[q] < cost[best]:
				best = q
		edge.erase(best)
		if best == b:
			break
		var i := best % w
		var j := best / w
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var x := i + d.x
			var y := j + d.y
			if x < 0 or y < 0 or x >= w or y >= ew.size():
				continue
			var long := absf(float(ns[x]) - float(ns[i])) + absf(float(ew[y]) - float(ew[j]))
			if (mini(i, x) == bank and maxi(i, x) == bank + 1 and not open.has(j)) if down else (mini(j, y) == bank and maxi(j, y) == bank + 1 and not open.has(i)):
				long *= 9.0                           # through the water
			var sum: float = float(cost[best]) + long * randf_range(1.0, 1.35)
			var n := y * w + x
			if not cost.has(n) or sum < float(cost[n]):
				cost[n] = sum
				back[n] = best
				if not n in edge:
					edge.append(n)
	var out: Array[Vector3] = []
	var at := b
	while back.has(at):
		out.push_front(Vector3(c.x + float(ns[at % w]), 0, c.z + float(ew[at / w])))
		at = back[at]
	return out


## A column of trucks on a road that was not there before. s.convoy: the types, first to last; from, to: places; away: how much of the way
## they have behind them when we get there.
func convoy(s: Dictionary) -> void:
	road = find_road(g.place_of(s.from), g.place_of(s.to))
	if road.size() < 2:
		return
	g.ground.road(road, 8.0)
	road_long = 0.0
	for i in road.size() - 1:
		road_long += road[i].distance_to(road[i + 1])
	var start: float = road_long * float(s.get("away", 0.2))
	for i in (s.convoy as Array).size():
		var type: String = s.convoy[i]
		var back := start - i * 26.0
		var at := _on_road(back)
		var f := g.spawn(type, at[0], at[1])
		f.tag = "column"
		f.position.y = World.floor_y(f.position.x, f.position.z)
		f.route = road.slice(at[2] + 1)
		f.rest = randf_range(2.0, 6.0)


## So many metres down the road: [place, direction, which piece of it].
func _on_road(d: float) -> Array:
	var left := maxf(d, 0.0)
	for i in road.size() - 1:
		var l := road[i].distance_to(road[i + 1])
		if left <= l:
			return [road[i].lerp(road[i + 1], left / maxf(l, 0.1)), (road[i + 1] - road[i]).normalized(), i]
		left -= l
	return [road[-1], (road[-1] - road[-2]).normalized(), road.size() - 2]


## A way over land from a to b that a truck can take: round the mountains, not through the water.
static func find_road(a: Vector3, b: Vector3) -> Array[Vector3]:
	const S := 32.0
	var lo := Vector2(minf(a.x, b.x) - 1400.0, minf(a.z, b.z) - 1400.0)
	var size := Vector2i(ceili((maxf(a.x, b.x) + 1400.0 - lo.x) / S), ceili((maxf(a.z, b.z) + 1400.0 - lo.y) / S))
	var net := AStarGrid2D.new()
	net.region = Rect2i(Vector2i.ZERO, size)
	net.cell_size = Vector2(S, S)
	net.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	net.update()
	for y in size.y:
		for x in size.x:
			var px := lo.x + x * S
			var pz := lo.y + y * S
			var h := World.land(px, pz)
			if h < 3.0:
				net.set_point_solid(Vector2i(x, y))
				continue
			var steep := (absf(World.land(px + 24.0, pz) - World.land(px - 24.0, pz)) + absf(World.land(px, pz + 24.0) - World.land(px, pz - 24.0))) / 48.0
			net.set_point_weight_scale(Vector2i(x, y), 1.0 + steep * steep * 60.0 + maxf(h - 70.0, 0.0) * 0.05)
	var cell := func(p: Vector3) -> Vector2i: return Vector2i(roundi((p.x - lo.x) / S), roundi((p.z - lo.y) / S))
	var out: Array[Vector3] = []
	var ids := net.get_id_path(cell.call(a), cell.call(b))
	for i in range(0, ids.size(), 2):                 # every other corner, then rounded off
		var p := Vector2(lo.x + ids[i].x * S, lo.y + ids[i].y * S)
		out.append(Vector3(p.x, World.floor_y(p.x, p.y), p.y))
	for n in 2:
		for i in range(1, out.size() - 1):
			var m := out[i] * 0.5 + (out[i - 1] + out[i + 1]) * 0.25
			out[i] = Vector3(m.x, World.floor_y(m.x, m.z), m.z)
	return out


# ---------------------------------------------------------------- every frame

func tick(dt: float) -> void:
	for f: Variant in hives.keys():
		if not is_instance_valid(f) or not (f as Foe).alive():
			hives.erase(f)
			continue
		hives[f] = float(hives[f]) - dt
		if float(hives[f]) <= 0.0 and g.state != "won" and g.state != "lost":
			hives[f] = every * randf_range(0.85, 1.15)
			_squad(f as Foe)


func _squad(h: Foe) -> void:
	var n := 0
	for f in g.foes:
		if f.kind == "bot":
			n += 1
	if n >= MOST:
		return
	var out := h.position + Vector3(0, 0, 18.0)
	var type := "marcher" if randf() < 0.78 else "crawler"
	for i in (squad if type == "marcher" else 1):
		_walker(type, out + Vector3((i % 3 - 1) * 5.0, 0, (i / 3) * 6.0))
	Snd.at("clank", out, g.cam, 2.0)
	for i in 6:
		g.fx.puff(out + Vector3(randf_range(-6, 6), 2, 0), Vector3(randf_range(-6, 6), 5, 8), 3.0, 11.0, randf_range(1.0, 2.0), Color(0.6, 0.55, 0.5), 0, 2.0, 1.2)


func think(f: Foe, dt: float) -> void:
	f.halt = maxf(f.halt - dt, 0.0)
	f.rest -= dt
	f.rocket_t -= dt
	match f.type:
		"marcher": _march(f, dt)
		"crawler", "lorry", "tanker", "panzer", "gun_truck": _drive(f, dt)
		"strider": _stride(f, dt)
		"colossus": _tower_over(f, dt)


## One step along the way. True = it is there.
func _go(f: Foe, dt: float, fast: float, near := 5.0) -> bool:
	if f.halt > 0.0 or f.route.is_empty():
		f.vel = Vector3.ZERO
		return f.route.is_empty()
	var to := (f.route[0] - f.position) * Vector3(1, 0, 1)
	if to.length() < near:
		f.route.pop_front()
		return f.route.is_empty()
	var way := to.normalized()
	var now := Vector3(-f.frame.z.x, 0, -f.frame.z.z).normalized()
	now = now.slerp(way, 1.0 - exp(-4.0 * float(f.t.turn) * dt)).normalized() if now.dot(way) > -0.98 else way.rotated(Vector3.UP, 0.1)
	var land := World.land(f.position.x, f.position.z)
	var wet := land < -0.5 and not _on_bridge(f.position)
	f.speed = lerpf(f.speed, fast * (WADE if wet else 1.0), 1.0 - exp(-3.0 * dt))
	f.vel = now * f.speed
	f.position += f.vel * dt
	f.frame = Basis.looking_at(now, Vector3.UP)
	f.att = f.frame
	f.position.y = lerpf(f.position.y, (g.town.centre.y + 2.0) if land < -0.5 and not wet else (maxf(land, -2.0 if f.type != "colossus" else -8.0) + (0.6 if not g.town.blocks.is_empty() else 0.1)), 1.0 - exp(-8.0 * dt))
	return false


func _on_bridge(p: Vector3) -> bool:
	var b := g.town.inside(p + Vector3.UP * 1.0)
	return b != null and b.kind == "c_bridge"


func _legs(f: Foe, dt: float, k: float) -> void:
	f.pace = fmod(f.pace + dt * float(f.t.step) * TAU * k, TAU)
	for m: ShaderMaterial in [f.mats[0], f.mats[0].next_pass]:
		m.set_shader_parameter("stride", f.pace)
		m.set_shader_parameter("haste", k)
	f.body.basis = f.frame.scaled_local(Vector3.ONE * float(f.t.size))


func _march(f: Foe, dt: float) -> void:
	var far := (goal - f.position) * Vector3(1, 0, 1)
	var there := far.length() < 125.0 and g.guard
	if not there:
		_go(f, dt, f.cruise, 4.0)
		if f.route.is_empty() and g.siege.on:
			f.route = g.siege.march_on(f)
		elif f.route.is_empty() and not g.guard:      # nobody to go for: they wander from street to street
			goal = (g.town.blocks.pick_random() as Town.Block).at
			f.route = _way(f.position, goal)
	else:
		f.vel = Vector3.ZERO
		f.frame = Basis.looking_at(far.normalized(), Vector3.UP)
	_legs(f, dt, 0.0 if there or f.halt > 0.0 else 1.0)
	if f.rest > 0.0:
		return
	f.rest = randf_range(1.6, 3.6)
	var from := f.position + Vector3.UP * 3.2 + f.frame.x * 1.2 - f.frame.z * 2.0
	if there and g.town.shelter and g.town.shelter.hp > 0.0:
		var to := goal + Vector3(randf_range(-40, 40), randf_range(4, 16), randf_range(-30, 30))
		_tracer(f, from, (to - from).normalized(), 260.0, far.length() / 260.0)
		g.town.hurt(g.town.shelter, 7.0, to, false)
		if randf() < 0.3:
			g.fx.sparks(to, 4, 24.0)
		return
	if not g.flying():
		return
	var me := g.player.position - from
	if me.length() < 1500.0 and randf() < 0.30 and g.veil.sees(f, 1500.0):       # up at us: it looks worse than it is
		var lead := me + g.player.vel * (me.length() / 520.0)
		for i in 3:
			g.foe_shoots(f, from, (lead.normalized() + Fx.anywhere() * 0.035).normalized(), 520.0)


func _tracer(f: Foe, from: Vector3, dir: Vector3, fast: float, secs: float) -> void:
	var s := Shot.new()
	s.pos = from
	s.vel = dir * fast
	s.mine = false
	s.credit = false
	s.by = f.type
	s.dmg = 0.0
	s.life = secs
	s.col = Color(1.0, 0.42, 0.24)
	s.fat = 0.45
	s.tall = 8.0
	g.shots.append(s)


## Trucks and tanks. When the first of a column burns the others stop, and then drive on as fast as they can.
func _drive(f: Foe, dt: float) -> void:
	if f.tag == "column":
		var gap := 99.0
		for o in g.foes:
			if o != f and o.tag == "column":
				var to := o.position - f.position
				if to.length() < 19.0 and to.dot(-f.frame.z) > 0.0:
					gap = minf(gap, to.length())
		if gap < 15.0:
			f.halt = maxf(f.halt, 0.2)
		if _go(f, dt, f.fast if losses > 0 else f.cruise, 9.0):      # it got where it was going
			through += 1
			g.say_feed("%s GOT THROUGH  %d OF %d" % [f.t.title, through, LET_THROUGH], Pix.RED)
			g.drop(f)
			if through >= LET_THROUGH:
				g.lose("lostc")
			return
		if g.world.day != "storm" and f.speed > 6.0 and randf() < dt * 7.0:
			g.fx.puff(f.position + f.frame.z * 5.0 + Vector3.UP, Vector3.UP * 2.0, 2.0, 8.0, 1.6, Color(0.62, 0.54, 0.40), 0, 1.0, 1.0)
	else:
		if f.squad >= 0:                              # not into the one before him
			for o in g.foes:
				if o != f and o.squad == f.squad and o.type != "marcher" and o.vel.length() > 1.0:
					var to := o.position - f.position
					if to.length() < 14.0 and to.dot(-f.frame.z) > to.length() * 0.5:
						f.halt = maxf(f.halt, 0.2)
						break
		_go(f, dt, f.cruise, 5.0)
		if f.route.is_empty() and g.siege.on:         # on to the next corner
			f.route = g.siege.march_on(f)
	# it lies the way the ground does
	var p := f.position
	var up := Vector3(World.floor_y(p.x - 4, p.z) - World.floor_y(p.x + 4, p.z), 8.0, World.floor_y(p.x, p.z - 4) - World.floor_y(p.x, p.z + 4)).normalized() if f.tag == "column" else Vector3.UP
	var on := -f.frame.z
	f.att = Basis.looking_at((on - up * on.dot(up)).normalized(), up)
	f.body.basis = f.att.scaled_local(Vector3.ONE * float(f.t.size))
	if f.type == "crawler":
		f._gunner(g, dt, 1350.0, 4, 0.13, 3.4, 560.0)
	elif f.type == "gun_truck":
		f._gunner(g, dt, 1500.0, 7, 0.075, 2.8, 640.0)
	elif f.type == "panzer":
		_turret(f, dt)


## A tank: its machine gun is for us, its cannon for whatever still stands in the street.
func _turret(f: Foe, dt: float) -> void:
	var from := f.position + Vector3.UP * 3.2
	var want := Vector3.ZERO                          # (nobody to look at: it stays as it is)
	if f.beam_t < 3.0 and f.beam_at != Vector3.ZERO:
		want = Vector3(f.beam_at.x - f.position.x, 0, f.beam_at.z - f.position.z)
	elif g.veil.sees(f, 1250.0):
		want = (g.player.position - f.position) * Vector3(1, 0, 1)
	if want.length() > 1.0:
		var yaw := atan2(-want.x, -want.z) - f.body.global_rotation.y
		f.spin_part.rotation.y = lerp_angle(f.spin_part.rotation.y, yaw, 1.0 - exp(-2.2 * dt))
	f._gunner(g, dt, 1000.0, 5, 0.10, 3.6, 600.0)
	var was := f.beam_t
	f.beam_t -= dt
	if was >= 3.0 and f.beam_t < 3.0:                 # he looks for something
		f.beam_at = Vector3.ZERO
		var near := g.town.around(f.position, 170.0).filter(func(q: Town.Block) -> bool: return q.plan != null and not q.ours)
		if not near.is_empty():
			var q: Town.Block = near.pick_random()
			f.beam_at = q.at + Vector3.UP * minf(q.top * randf_range(0.2, 0.7), 26.0)
			f.halt = maxf(f.halt, 3.4)
	if f.beam_t <= 0.0:
		f.beam_t = randf_range(8.0, 16.0)
		if f.beam_at == Vector3.ZERO:
			return
		var dir := (f.beam_at - from).normalized()
		var hit := g.town.struck(from + dir * 9.0, f.beam_at + dir * 30.0)
		g.fx.puff(from + dir * 11.0, dir * 20.0, 4.0, 8.0, 0.07, Color(1.0, 0.86, 0.6), 5)
		g.fx.light(from + dir * 12.0, 40.0, 0.12)
		for i in 4:
			g.fx.puff(from + dir * 11.0, dir * randf_range(10, 30) + Fx.anywhere() * 5.0, 2.0, 7.0, randf_range(0.7, 1.4), Color(0.70, 0.68, 0.64), 0, 1.0, 1.8)
		Snd.at("gun105", from, g.cam, -4.0)
		if hit.is_empty():
			return
		var at: Vector3 = hit[1]
		var q: Town.Block = hit[0]
		_tracer(f, from + dir * 10.0, dir, 700.0, from.distance_to(at) / 700.0)
		g.strike._later(from.distance_to(at) / 700.0, func() -> void:
			g.fx.boom(at, 7.0)
			g.bang(at, 0.6)
			g.town.wound(q, at + dir * 1.5, 5.5, 2.2, 0, 0.5, false)
			g.town.hurt(q, 34.0, at, false))


## Four legs, a gun that reaches us, rockets, and no patience with houses.
func _stride(f: Foe, dt: float) -> void:
	var was := f.pace
	var far := ((goal - f.position) * Vector3(1, 0, 1)).length()
	var there := far < 190.0 and g.guard
	if not there and _go(f, dt, f.cruise, 40.0) and not g.town.blocks.is_empty():      # (HORNBILL can set one down where there is no town)
		f.route.append((g.town.blocks.pick_random() as Town.Block).at * Vector3(1, 0, 1))
	_legs(f, dt, 0.0 if there or f.halt > 0.0 else 1.0)
	if int(was / PI) != int(f.pace / PI):
		_foot(f, 2.0, 15.0, 260.0)
	if there and f.rest <= 0.0 and g.town.shelter.hp > 0.0:
		f.rest = 3.2
		g.fx.boom(goal + Vector3(randf_range(-50, 50), 10, randf_range(-40, 40)), 9.0)
		g.town.hurt(g.town.shelter, 60.0, goal, false)
	f.position.y += 0.0
	var keep := f.position
	f.position.y += 19.0
	f._gunner(g, dt, 1500.0, 6, 0.12, 2.8, 640.0)
	f.position = keep
	if g.flying() and f.rocket_t <= 0.0 and g.rockets_at_me() < 2:
		var to := g.player.position - f.position
		if to.length() < 2200.0 and to.length() > 300.0 and g.veil.sees(f, 2600.0):
			f.rocket_t = randf_range(22.0, 32.0) - g.skill * 4.0
			g.foe_rocket(f, g.player, f.position + Vector3.UP * 26.0, (Vector3(to.x, 0, to.z).normalized() + Vector3.UP * 1.1).normalized())


## A foot comes down: dust, a thud, and whatever stood there does not any more.
func _foot(f: Foe, deep: float, wide: float, power: float) -> void:
	var side := f.frame.x * (wide * 0.6 if fmod(f.pace, TAU) < PI else -wide * 0.6)
	var at := f.position + side - f.frame.z * wide * 0.5
	at.y = World.floor_y(at.x, at.z)
	for i in int(3 + deep):
		var a := randf() * TAU
		g.fx.puff(at + Vector3(cos(a), 0.2, sin(a)) * wide * 0.4, Vector3(cos(a) * 12.0, 4.0, sin(a) * 12.0), deep, deep * 5.0, randf_range(1.0, 1.9), Color(0.62, 0.58, 0.50), 0, 1.0, 1.4)
	Snd.at("stomp", at, g.cam, deep * 2.0 - 4.0)
	g.shake = maxf(g.shake, clampf(1.0 - at.distance_to(g.cam.position) / (260.0 * deep), 0.0, 0.4))
	g.town.blast(at, power, wide, 0.15, false)


# ---------------------------------------------------------------- the big one

func _tower_over(f: Foe, dt: float) -> void:
	var was := f.pace
	var busy := f.beam_t < 0.0
	var far := ((goal - f.position) * Vector3(1, 0, 1)).length()
	var there := far < 260.0 and g.guard
	if not busy and not there and _go(f, dt, f.cruise, 60.0):
		f.route.append((g.town.blocks.pick_random() as Town.Block).at * Vector3(1, 0, 1))
	_legs(f, dt, 0.0 if busy or there else 1.0)
	if int(was / PI) != int(f.pace / PI):
		_foot(f, 5.0, 26.0, 1400.0)
	if g.flying() and f.rocket_t <= 0.0 and g.rockets_at_me() < 2 and g.veil.sees(f, 3000.0):
		f.rocket_t = randf_range(9.0, 14.0)
		for s: float in [-1.0, 1.0]:
			g.foe_rocket(f, g.player, f.position + Vector3.UP * 66.0 + f.frame.x * s * 17.0, (f.frame.x * s * 0.5 + Vector3.UP).normalized())
	_beam(f, dt)
	if randf() < dt * 7.0:
		g.fx.puff(f.position + Vector3.UP * 70.0 + f.frame.z * 8.0 + f.frame.x * [-6.0, 6.0].pick_random(), Vector3.UP * 9.0, 4.0, 15.0, 2.6, Color(0.20, 0.19, 0.21), 0, 6.0, 0.7)


## Its eye: a second to charge, then a line of light that walks through the streets, or after us if we come too near.
func _beam(f: Foe, dt: float) -> void:
	f.beam_t -= dt
	var eye := f.position + Vector3.UP * 71.0 - f.frame.z * 7.0
	if f.beam_t > 0.0:
		if f.beam_t < 1.5:
			g.fx.puff(eye + Fx.anywhere() * 7.0, -Fx.anywhere() * 4.0, 1.4, 0.3, 0.4, Color(1.0, 0.45, 0.25), 3)
			g.fx.light(eye, 120.0 * (1.5 - f.beam_t), 0.12, true)
			if f.beam_t + dt >= 1.5:
				Snd.at("charge", eye, g.cam, 8.0)
		if beam:
			beam.visible = false
		return
	if f.beam_t + dt >= 0.0:                          # it begins: from where to where
		var me := g.player.position - f.position
		var at_us: bool = g.flying() and me.length() < 1500.0 and randf() < 0.45 and g.veil.sees(f, 1500.0)
		var side: Vector3 = f.frame.x * [-1.0, 1.0].pick_random()
		if at_us:
			f.beam_at = g.player.position + g.player.vel * 0.9 - side * 240.0
			f.beam_way = side * 230.0 + g.player.vel * 0.55
		else:
			var to: Vector3 = (g.town.blocks.pick_random() as Town.Block).at
			var way := (to - f.position) * Vector3(1, 0, 1)
			f.beam_at = f.position + way.limit_length(520.0) - side * 150.0
			f.beam_at.y = World.floor_y(f.beam_at.x, f.beam_at.z)
			f.beam_way = side * 140.0
		Snd.at("beam", eye, g.cam, 12.0)
	f.beam_at += f.beam_way * dt
	var end := f.beam_at
	var far := (end - eye).length() + 900.0
	var dir := (end - eye).normalized()
	var hit := eye + dir * far
	for i in 60:                                      # where it meets the ground
		var q := eye + dir * far * (i + 1) / 60.0
		if q.y < World.floor_y(q.x, q.z):
			hit = q
			break
	var wall := g.town.struck(eye, hit)
	if not wall.is_empty():
		hit = wall[1]
	_draw_beam(eye, hit)
	if fmod(f.beam_t, 0.09) + dt >= 0.09 or f.beam_t + dt >= 0.0:
		g.town.blast(hit, 330.0, 15.0, 0.8, false)
		g.fx.boom(hit, 7.0)
		g.ground.burn(hit, 9.0)
		g.fx.light(hit + Vector3.UP * 5.0, 130.0, 0.2, true)
	if g.state == "fly" and Geometry3D.get_closest_point_to_segment(g.player.position, eye, hit).distance_to(g.player.position) < 13.0:
		g.hit_me(95.0 * dt, eye, false, "beam")
	if f.beam_t < -2.4:
		f.beam_t = randf_range(6.0, 10.0)
		beam.visible = false


func _draw_beam(a: Vector3, b: Vector3) -> void:
	if beam == null:
		beam = MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 1.0
		c.bottom_radius = 1.0
		c.height = 1.0
		c.radial_segments = 8
		c.rings = 0
		beam.mesh = c
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(3.4, 1.1, 0.55)
		beam.material_override = m
		beam.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
		add_child(beam)
	beam.visible = true
	var long := a.distance_to(b)
	var way := (b - a) / maxf(long, 0.1)
	var side := way.cross(Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT).normalized()
	var wide := randf_range(1.3, 2.2)
	beam.global_transform = Transform3D(Basis(side * wide, way * long, side.cross(way) * wide), (a + b) * 0.5)


# ---------------------------------------------------------------- the end of one

func falls(f: Foe) -> void:
	losses += 1
	var at := f.position
	var low := World.floor_y(at.x, at.z)
	if f.tag == "column":
		for o in g.foes:
			if o.tag == "column":
				o.halt = maxf(o.halt, randf_range(1.0, 4.0))
	if f.type == "marcher":
		g.fx.debris(at + Vector3.UP * 2.0, 5, 18.0, 0.7, Color(0.45, 0.45, 0.48), Vector3(1, 2, 1))
	else:
		g.fx.debris(at + Vector3.UP * 3.0, 12, 34.0, 1.3, Color(0.35, 0.36, 0.40), Vector3(4, 3, 4))
		g.ground.burn(at, 9.0)
	if low > 0.05:
		var m := Models.make(f.t.ruin, float(f.t.size), 0.0)
		m.position = Vector3(at.x, low + (0.55 if not g.town.blocks.is_empty() else 0.05), at.z)
		m.basis = Basis(Vector3.UP, randf() * TAU) * m.basis if f.type == "marcher" else f.frame * m.basis
		(m.material_override as ShaderMaterial).set_shader_parameter("heat", 0.55)
		add_child(m)
	if f.t.has("chain"):
		var hot: float = f.t.chain
		var reach: float = f.t.spread
		g.strike._later(0.12, func() -> void: g.strike.blast(at + Vector3.UP * 2.0, hot, hot * 0.4, reach, false, 0.6))
		g.strike.fires.append([at + Vector3.UP * 1.0, 3.0, randf_range(30.0, 60.0), 0.3])
	if f.type == "strider":
		g.strike.fires.append([at + Vector3.UP * 2.0, 5.0, 70.0, 0.2])
		for i in 4:
			var p := at + Vector3(randf_range(-9, 9), randf_range(4, 22), randf_range(-9, 9))
			g.strike._later(i * 0.12, func() -> void:
				g.fx.boom(p, 16.0)
				g.bang(p, 1.0))
	elif f.type == "colossus":
		if beam:
			beam.visible = false
		_giant_falls(f)



## 78 metres of it come down along the street it was walking.
func _giant_falls(f: Foe) -> void:
	var like := Models.make("colossus", 1.0, 0.0)
	add_child(like)
	like.transform = Transform3D(f.frame, f.position)
	var way := -f.frame.z
	var at := f.position
	g.strike._tumble(like, 1.5, 3.4, 0.0, 26.0, Vector3.UP.cross(way))
	g.slowmo = 1.6
	for i in 14:
		var p := at + Vector3(randf_range(-14, 14), randf_range(12, 72), randf_range(-10, 10))
		g.strike._later(i * 0.22, func() -> void:
			g.fx.boom(p, randf_range(14, 26))
			g.bang(p, 1.2))
	g.strike._later(3.2, func() -> void:
		for i in 6:
			var q := at + way * (8.0 + i * 13.0)
			q.y = World.floor_y(q.x, q.z)
			g.fx.boom(q + Vector3.UP * 4.0, 30.0)
			g.fx.dust(q, 46.0)
			g.town.blast(q, 700.0, 30.0, 0.5, true)
			g.crush(q, 24.0)
			g.ground.burn(q, 26.0)
		g.bang(at + way * 40.0, 4.0)
		Snd.at("giant", at, g.cam, 8.0)
		g.world.flash = 0.7
		g.shake = 1.0)
