extends RefCounted
## The test pilot in STORK. Taking off, the way there and landing the pilot of all planes does (bot.gd); here: slow and low over whatever has to go or be held, ten men or a
## crate when the ring lies on it, and round again. --high 300: drops from there. --wide 300: puts them down so far beside it (somebody who can't aim).

var throttles := false
var b: RefCounted
var g: Game
var p: Dictionary
var k: Kit
var out := 0.0                    # seconds left of flying straight on before he turns back
var log_t := 0.0
var sticks := 0
var prey: Foe                     # what the next stick is for
var way := Vector3.ZERO           # from which side he comes in: where the least stands in the way
var way_to := Vector3.INF         # ... to this place
var runs := false                 # he is on the last stretch


func _init(bot: RefCounted) -> void:
	b = bot


## What the next stick is for: [where, how near is good enough], or [] = nothing.
func _job() -> Array:
	if g.goal_of == "crates":
		return [g.middle, 150.0, "crate"]
	if g.goal_of == "men":
		return [g.middle, 200.0, "men"]
	if is_instance_valid(prey) and prey.alive() and prey.meant(g.goal_of):      # (this one, until ten of them are on their way to it)
		return [prey.position, 110.0, "men"]
	prey = null
	var best: Foe = null
	var least := INF
	for f in g.foes:
		if f.side == 1 and f.alive() and f.meant(g.goal_of) and (f.kind == "site" or f.type == "dock"):
			var d := f.position.distance_to(g.player.position)
			var busy: int = k.ones.filter(func(o: RefCounted) -> bool: return o.kind == "men" and not o.hit and Vector2(o.at.x - f.position.x, o.at.z - f.position.z).length() < 230.0).size()
			if busy >= 5:                                 # they are at it: somebody else first
				d += 20000.0
			if d < least:
				least = d
				best = f
	if best and least < 20000.0:
		prey = best
	return [best.position, 110.0, "men"] if best and least < 20000.0 else ([best.position, 0.0, "men"] if best else [])


func play(game: Game, dt: float) -> bool:
	g = game
	p = g.pad
	k = g.kit
	var me := g.player
	log_t -= dt
	if b.o.has("log") and log_t <= 0.0:
		log_t = 4.0
		if not k.spot.is_empty() and way_to != Vector3.INF:
			print("AB        %s, the ring %d m from it, %d m to go, heading %d, way in %d" % ["on the run" if runs else "to the start of it", int((k.spot[0] as Vector3).distance_to(way_to)), int(me.position.distance_to(way_to)), int(rad_to_deg(atan2(me.ahead().x, -me.ahead().z))), int(rad_to_deg(atan2(way.x, -way.z)))])
		print("AB  t%4d %3d km/h %4d m up | men %d crates %d, %d in the air, %d on the ground, %d at the runway, lost %d | hull %d | %s %d | %s" % [int(b.clock), int(me.speed * 3.6), int(me.position.y - World.floor_y(me.position.x, me.position.z)), int(g.load_now.men), int(g.load_now.crate),
			k.hang, k.ones.filter(func(o: RefCounted) -> bool: return o.down and o.kind == "men").size(), k.at_hand(), k.lost, int(g.hull), g.goal_of, g.count(g.goal_of), k.why_not_now()])
	for r in g.rockets:
		if not r.mine and not r.lost and r.target == me and r.position.distance_to(me.position) < 420.0 and randf() < 0.2:
			p.roll = true
	if me.wheels or g.landing or b.home or g.goal_of == "trip" or g.state != "fly":
		return false
	var job := _job()
	if job.is_empty():
		return false
	if b.o.has("wide"):
		job[0] += Vector3.FORWARD.rotated(Vector3.UP, sticks * 2.4) * float(b.o.wide)
	if int(g.load_now[job[2]]) <= 0:
		if k.hang == 0 and k.queue == 0:
			if g.goal_of == "men" and k.at_hand() >= k.need or g.goal_of == "crates":
				_round(g.middle, dt)
				return true
			b.home = true
			print("AB %6.1f nobody left aboard, going home" % g.clock)
			return false
		_round(job[0], dt)
		return true
	if g.kind != job[2]:
		p.swap = fmod(g.clock, 0.5) < dt
	var to: Vector3 = job[0] - me.position
	to.y = 0.0
	out -= dt
	if job[1] <= 0.0:                                 # they work on the last one: wait near by
		_round(job[0], dt)
		return true
	if k.queue > 0 or out > 0.0:
		_level(Vector3(me.ahead().x, 0, me.ahead().z).normalized(), 78.0)
		return true
	if way_to.distance_to(job[0]) > 60.0:
		way_to = job[0]
		way = _free_way(job[0])
		runs = false
	if not runs:                                      # first to where the last stretch begins
		var from: Vector3 = job[0] - way * 2300.0 - me.position
		from.y = 0.0
		_level(from.normalized(), 78.0 if from.length() < 1200.0 else 110.0)
		var f := Vector3(me.ahead().x, 0, me.ahead().z).normalized()
		runs = from.length() < 420.0 or to.length() < 2600.0 and to.length() > 1300.0 and f.dot(way) > 0.93 and to.normalized().dot(way) > 0.95
		return true
	var aim := to
	if not k.spot.is_empty():                         # not the plane has to come over it, but the ring
		var off: Vector3 = job[0] - k.spot[0]
		off.y = 0.0
		var f := Vector3(me.vel.x, 0, me.vel.z).normalized()
		var on := off.dot(f)
		var side := off.dot(f.cross(Vector3.UP))
		if absf(on) < 45.0 and absf(side) < float(job[1]) and k.why_not_now() == "":
			p.rocket = true
			out = 7.0
			runs = false
			way_to = Vector3.INF
			prey = null
			sticks += 1
			print("AB %6.1f stick %d for %s, %d m beside it" % [g.clock, sticks, g.goal_of, int(absf(side))])
			return true
		if on >= 45.0:
			aim = off
		elif to.length() < 1500.0:                        # past it: on for a while, then back
			out = 6.0
			runs = false
			return true
	_level(aim.normalized(), 78.0 if to.length() < 2600.0 else 120.0)
	return true


## The direction in which the land before and behind this place is lowest; of two like that the one he has nearly already.
func _free_way(at: Vector3) -> Vector3:
	var best := Vector3.FORWARD
	var least := INF
	for i in 16:
		var d := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 16.0)
		var top := 0.0
		for n in range(-24, 25):
			var q := at + d * n * 100.0
			top = maxf(top, World.solid_y(q.x, q.z) - (0.0 if n < 6 else (n - 6) * 6.0))
		top += (at - g.player.position).normalized().distance_to(d) * 25.0
		if top < least:
			least = top
			best = d
	return best


func _passes(d: Vector3) -> bool:
	for n in range(1, 17):
		var q := g.player.position + d * n * 120.0
		if World.solid_y(q.x, q.z) + 45.0 > g.player.position.y + n * 120.0 * 0.16:
			return false
	return true


## So high over everything that comes, and so fast.
func _level(to: Vector3, fast: float) -> void:
	var me := g.player
	var low := 0.0
	for i in 12:
		var q := me.position + me.vel * i * 0.9
		low = maxf(low, World.solid_y(q.x, q.z))
	for off: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.6, -1.6, 2.3, -2.3]:      # round what it can't climb over
		if _passes(to.rotated(Vector3.UP, off)):
			to = to.rotated(Vector3.UP, off)
			break
	var high := low + float(b.o.get("high", "150"))
	var f := Vector3(me.ahead().x, 0, me.ahead().z).normalized()
	to = f.rotated(Vector3.UP, clampf(f.signed_angle_to(to, Vector3.UP), -0.55, 0.55))      # (a transport doesn't throw itself round)
	b._to(g, to + Vector3.UP * clampf((high - me.position.y) / 260.0, -0.22, 0.30), 2.4)
	b._raw(g)
	b.want_speed = fast
	b.want_brake = me.speed > fast + 25.0 or Snd.easy() and fast < float(me.cruise) - 10.0      # (simple steering: slow only as long as he holds it)


func _round(at: Vector3, _dt: float) -> void:
	var to := at - g.player.position
	to.y = 0.0
	_level(to.normalized().rotated(Vector3.UP, 1.3 if to.length() < 1300.0 else 0.0), 95.0)
