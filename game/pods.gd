class_name Pods
extends RefCounted
## The rockets of the helicopters: no guidance, plenty of them, one after another as long as the trigger is held. They leave slowly, burn for a second,
## and go where the pod pointed; the pods give a little, so that they meet what lies near the nose. The ring on the ground shows where they come down.

## What one does (like the gunship's guns: seats.gd), how fast they follow each other, how long the motor burns, and how hard (m/s2).
const HEAD := {"soft": 145.0, "hard": 62.0, "wide": 20.0, "bite": 4.6, "tear": 2.5, "wall": 56.0, "fire": 0.35}
const GAP := 0.15
const BURNS := 0.85
const PUSH := 640.0
const LIFE := 5.0
const GIVES := 0.24               # so far the pods can point away from the nose (radians)

var g: Game
var out: Array = []               # on their way: [Shot (for the picture), age, smoke]
var gap_t := 0.0
var count := 0
var ring := []                    # where one fired now would come down: [place, seconds, is something there]
var ring_t := 0.0


func _init(game: Game) -> void:
	g = game


func has() -> bool:
	return (g.plane.load as Dictionary).has("rocket")


func left() -> int:
	return int(g.load_now.get("rocket", 0))


func glow() -> Array[Shot]:
	var all: Array[Shot] = []
	for r: Array in out:
		if float(r[1]) < BURNS + 0.1:
			all.append(r[0])
	return all


## How long one takes to get that far. v: the speed it leaves with.
static func secs(far: float, v: float) -> float:
	var burnt := v * BURNS + 0.5 * PUSH * BURNS * BURNS
	if far < burnt:
		return (-v + sqrt(v * v + 2.0 * PUSH * far)) / PUSH
	return BURNS + (far - burnt) / (v + PUSH * BURNS)


## Where they go: to the circle or along the nose, and a little ahead of whoever is close to that line.
func way() -> Vector3:
	var p := g.player
	var nose := -p.att.z
	var to := nose
	if g.aim.on() and nose.angle_to(g.aim.dir()) < GIVES:
		to = g.aim.dir()
	elif not g.aim.on() and not p.bare and g.mark and is_instance_valid(g.mark):      # no circle: they tip towards what is marked
		var there := (Choice.middle(g.mark) - p.position).normalized()
		if nose.angle_to(there) < GIVES:
			to = there
	var v := maxf(p.vel.dot(to), 0.0) + 55.0
	var close := deg_to_rad(1.6)                      # (28 m to the side at a kilometre: a nudge, never another target)
	var best := Vector3.ZERO
	for f in g.foes:
		var his: bool = f == g.choice.who             # (what he has picked himself comes first)
		if f.side == 0 or not f.alive() or f.shut or f.kind == "boss" or f.t.has("flat") and not his:
			continue
		var at := Choice.middle(f) - p.position
		if at.length() > 2600.0 or at.length() < 60.0:
			continue
		var t := secs(at.length(), v)
		var lead := at + f.vel * t + Vector3.UP * 0.5 * Craft.G * t * t
		var off := to.angle_to(lead) * (0.35 if his else 1.0)
		if off < close:
			close = off
			best = lead.normalized()
	if best != Vector3.ZERO and nose.angle_to(best) < GIVES + 0.05:
		return best
	var far := 900.0
	if not ring.is_empty():
		far = p.position.distance_to(ring[0])
	var t := secs(far, v)
	return (to * far + Vector3.UP * 0.5 * Craft.G * t * t).normalized() if best == Vector3.ZERO else to


func tick(dt: float) -> void:
	gap_t -= dt
	ring_t -= dt
	if has() and g.state == "fly" and not g.player.wheels and g.seats.at == "pilot":
		if ring_t <= 0.0:
			ring_t = 0.05
			_where()
	else:
		ring = []
	_fly_on(dt)


## The trigger. False: there are none left.
func fire() -> bool:
	if gap_t > 0.0:
		return true
	if left() <= 0:
		gap_t = 0.6
		Snd.play("empty", -8.0)
		return false
	gap_t = GAP
	g.load_now["rocket"] = left() - 1
	g.used["rockets"] = true
	g.fired += 1
	count += 1
	var p := g.player
	var at: Vector3 = g.plane.pod_at
	at.x *= -1.0 if count % 2 else 1.0
	var from := p.position + p.att * at * float(g.plane.size)
	var dir := (way() + Fx.anywhere() * 0.0045).normalized()
	var s := Shot.new()
	s.pos = from
	s.vel = p.vel + dir * 55.0
	s.fat = 1.0
	s.tall = 10.0
	s.col = Color(1.0, 0.74, 0.36)
	s.set_meta("way", dir)
	out.append([s, 0.0, 0.0])
	g.strike.sent(s, null, ring[0] if not ring.is_empty() else Vector3.INF)
	g.veil.noise(1.5)
	g.shake = maxf(g.shake, 0.10)
	g.fx.puff(from - dir * 2.0, p.vel * 0.6 - dir * 22.0, 1.6, 5.0, 0.5, Color(0.86, 0.86, 0.88), 0, 0.5, 1.2)
	g.fx.puff(from, p.vel + dir * 30.0, 1.8, 3.0, 0.07, Color(1.0, 0.86, 0.5), 5, 0.0, 0.01)
	Snd.play("missile", -9.0, randf_range(1.45, 1.65))
	Snd.rumble(0.25, 0.3, 0.06)
	return true


## Follows one that is not fired: where would it come down?
func _where() -> void:
	var p := g.player
	var dir := way() if not ring.is_empty() else (-p.att.z)
	var v := p.vel + dir * 55.0
	var at := p.position
	var t := 0.0
	ring = []
	while t < LIFE:
		var h := 0.05 if t < 1.0 else 0.11
		if t < BURNS:
			v += dir * PUSH * h
		v += Vector3.DOWN * Craft.G * h
		at += v * h
		t += h
		if at.y < 700.0 and at.y < maxf(World.solid_y(at.x, at.z), g.town.roof_at(at.x, at.z, 2.0) if at.y < g.town.roofs else 0.0):
			ring = [at, t, false]
			for f in g.foes:
				if f.side == 1 and f.alive() and f.kind in Foe.GROUND and not f.shut and f.gap_to(at - f.vel * t) < 13.0:      # (where he will be by then)
					ring[2] = true
			return


func _fly_on(dt: float) -> void:
	var keep := []
	for r: Array in out:
		var s: Shot = r[0]
		r[1] = float(r[1]) + dt
		var dir: Vector3 = s.get_meta("way")
		var a := s.pos
		if float(r[1]) < BURNS:
			s.vel += dir * PUSH * dt
		s.vel += Vector3.DOWN * Craft.G * dt
		s.pos = a + s.vel * dt
		r[2] = float(r[2]) - dt
		if float(r[2]) <= 0.0:
			r[2] = 0.026
			if float(r[1]) < BURNS + 0.25:
				g.fx.puff(a.lerp(s.pos, randf()), s.vel * 0.03 + Fx.anywhere() * 1.5, 0.9, 3.4, randf_range(0.7, 1.3), Color(0.88, 0.88, 0.90), 0, 0.4, 1.0)
		if float(r[1]) >= LIFE:
			g.strike.arrived(s, s.pos, null)
		elif not _lands(s, a, s.pos):
			keep.append(r)
	out = keep


func _lands(s: Shot, a: Vector3, b: Vector3) -> bool:
	var hit := Vector3.INF
	var on: Foe = null
	var house: Town.Block = null
	var wall := g.town.struck(a, b)
	if not wall.is_empty():
		hit = wall[1]
		house = wall[0]
	for f in g.foes:
		if f.side == 1 and f.alive() and not f.shut and f.position.distance_squared_to(b) < 40000.0:
			var q: Variant = f.struck(a, b)
			if q == null and not f.big() and f.kind in ["air", "drone", "path"] and Geometry3D.get_closest_point_to_segment(f.position, a, b).distance_to(f.position) < 8.0:
				q = f.position
			if q != null and (hit == Vector3.INF or a.distance_squared_to(q) < a.distance_squared_to(hit)):
				hit = q
				on = f
				house = null
	if hit == Vector3.INF and b.y < 700.0 and b.y <= World.roof_y(b.x, b.z):
		hit = Vector3(b.x, World.floor_y(b.x, b.z), b.z)
	if hit == Vector3.INF:
		return false
	_bang(hit, on, house, s.vel.normalized())
	g.strike.arrived(s, hit, on)
	return true


func _bang(at: Vector3, on: Foe, house: Town.Block, dir: Vector3) -> void:
	var wet := World.wet(at.x, at.z) and at.y < World.floor_y(at.x, at.z) + 2.0
	var razed := g.razed
	var hits := g.strike.blast(at, HEAD.soft, HEAD.hard, HEAD.wide, false, 0.0, false)
	if on and on.kind in ["air", "drone", "path"]:
		g.harm(on, 130.0, at)
		hits.append(on)
	g.seats._on_the_town(HEAD, at, house, dir)
	if house and randf() < float(HEAD.fire):
		g.town.ignite(house, 30.0, at)
	var fell := g.razed - razed
	if fell > 0:
		g.strike._count_houses(fell)
	if not hits.is_empty() or fell > 0 or on or house:
		g.landed += 1
	if wet:
		g.fx.splash(Vector3(at.x, World.floor_y(at.x, at.z) + 1.0, at.z), 13.0)
		return
	g.fx.boom(at + Vector3.UP, 6.5)
	g.fx.light(at + Vector3.UP * 4.0, 80.0, 0.35)
	g.fx.debris(at + Vector3.UP, 7, 30.0, 1.0, Color(0.42, 0.38, 0.32), Vector3(3, 1, 3))
	if house == null:
		g.fx.dust(at, 14.0)
		g.ground.burn(at, 9.0, 0.8)
	g.bang(at, 0.8)
