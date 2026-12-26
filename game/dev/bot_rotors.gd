extends RefCounted
## The test pilot in a helicopter, and in the OSPREY for all that a plane can't do: getting off the ground, standing in the air, coming down. He
## works the same sticks a person has, in all four ways of steering. (bot.gd calls play.)

var b: RefCounted                 # the test pilot himself
var g: Game
var p: Dictionary
var me: Craft
var way := 1.0                    # which way round he slides
var way_t := 0.0
var held := Vector2.ZERO          # where he hangs about when there is nobody
var log_t := 0.0
var away := 0.0                   # seconds left of flying away from him, to come back
var prey: Foe
var seen_from := 0.0              # the height he has seen him from


func _init(bot: RefCounted) -> void:
	b = bot


func play(game: Game, dt: float) -> void:
	g = game
	p = g.pad
	me = g.player
	log_t -= dt
	if b.o.has("log") and log_t <= 0.0:
		log_t = 3.0
		print("AB  t%4d %s %3d km/h climb %5.1f  %4d m up  pitch %.2f wash %.2f nose %3d bank %3d | rockets %d missiles %.1f hull %d | %s | %s" % [int(b.clock), "down" if me.wheels else "    ", int(me.speed * 3.6), me.vel.y, int(me.low), me.thrust, me.rotor.sunk if me.rotor else 0.0,
			int(rad_to_deg(asin(clampf(-me.att.z.y, -1.0, 1.0)))), int(rad_to_deg(me.bank)), g.pods.left(), g.rack, int(g.hull), prey.type + " %d m" % int(prey.position.distance_to(me.position)) if prey and is_instance_valid(prey) else "nobody", g.goal_text])
	for r in g.rockets:
		if not r.mine and not r.lost and r.target == me and r.position.distance_to(me.position) < 420.0 and randf() < 0.2:
			p.roll = true
	if g.landing or b.home:
		if g.landing and g.data.has("isle") and g.step_t > 240.0:
			p.look = fmod(g.step_t, 5.0) > 2.0
			return
		_come_down()
		return
	if me.wheels:
		p.more = 1.0
		return
	if g.goal_of == "trip":
		p.look = not b.o.has("walk") and me.air_t > 4.0
		fly(g.middle, 80.0, 90.0)
		return
	if b.o.has("seat") and (g.plane.seats as Array).has(b.o.seat):
		if g.seats.at != b.o.seat and g.seats.since > 1.5 and me.air_t > 5.0:
			p.seat = true
			return
		if g.seats.at == b.o.seat:
			_shoot_from_the_seat()
			return
	_fight(dt)


## Whom he goes for now.
func _pick() -> Foe:
	var best: Foe = null
	var least := 1e9
	for f in g.foes:
		if f.side != 1 or not f.alive() or f.shut or f.kind == "boss" or f.t.has("flat") or f.fled:
			continue
		var d := f.position.distance_to(me.position)
		if f.meant(g.goal_of):
			d *= 0.4
		elif g.goal_of != "" and f.kind != "air":
			d += 900.0
		if f == prey:
			d *= 0.75
		if f.kind == "air" and f.type != "heli":      # (they are much faster: only when they come close)
			d = d * 1.5 + 600.0
		if f.type in ["flak", "roof_gun"] and d < 1500.0:
			d *= 0.6
		if d < least:
			least = d
			best = f
	return best


func _fight(dt: float) -> void:
	prey = _pick()
	way_t -= dt
	if way_t <= 0.0:
		way_t = randf_range(4.0, 8.0)
		way = -way
	if prey == null:
		var to := g.beach.off(500.0) if g.beach.on != "" else g.middle
		if g.goal_of == "home":
			to = g.field
		fly(to, 70.0 if Vector2(to.x - me.position.x, to.z - me.position.z).length() > 500.0 else 0.0, 110.0)
		return
	var at := Choice.middle(prey)
	var to := at - me.position
	var flat := Vector2(to.x, to.z).length()
	var thick := float(prey.t.get("armor", 1.0)) < 0.5
	var stand := (780.0 if prey.kind != "bot" else 520.0) if not prey.kind in ["air", "drone", "path"] else 500.0
	if prey.kind in Foe.GROUND and g.pods.left() > 0 and not (prey.type == "marcher" and g.siege.on):
		_run_in(at, flat, dt)
	elif flat > stand + 350.0:
		fly(prey.position, 85.0, 75.0 if prey.kind in Foe.GROUND else maxf(prey.position.y - _ground(me.position), 60.0))
	else:
		_stand_and_fire(at, flat, stand)
	var off := me.ahead().angle_to(to)
	p.rocket = g.lock >= 1.0 and g.rack >= 1.0 and g.mark == prey and flat < 1750.0 and randf() < (0.05 if thick or prey.kind in ["air", "drone", "path"] else 0.012)
	if not g.pods.ring.is_empty():
		var near: float = prey.gap_to((g.pods.ring[0] as Vector3) - prey.vel * float(g.pods.ring[1])) if prey.kind in Foe.GROUND else 999.0
		p.fire = near < 18.0 or off < 0.05 and to.length() < (700.0 if prey.kind == "air" else 1250.0) and g.crew._free(me.position, at)


## A run with rockets: from far out straight at him, low, nose on him; away before it gets too close, round, and again.
func _run_in(at: Vector3, flat: float, dt: float) -> void:
	var d := Vector3(at.x - me.position.x, 0, at.z - me.position.z)
	away -= dt
	if away > 0.0:
		var f := -d.normalized().rotated(Vector3.UP, 0.5 * way)
		if flat > 1250.0:
			away = 0.0
		fly(me.position + f * 900.0, 85.0, 45.0)
		return
	if flat < 300.0 + me.speed * 3.0 or flat < 700.0 and absf(_turn_to(d)) > 0.7:
		away = 12.0
		return
	var room := clampf(flat * 0.12, 45.0, 120.0)
	if flat > 1500.0 or absf(_turn_to(d)) > 0.5:
		fly(at, 80.0, room)
		return
	var up := (maxf(_least(38.0), _ground(at) + room) - me.position.y) * 0.3
	drive(_turn_to(d), 70.0 if Snd.easy() else INF, 0.0, clampf(up, -5.0, 9.0), at - me.position)


func _ground(q: Vector3) -> float:
	return maxf(World.solid_y(q.x, q.z), 0.0)


## The lowest he may fly over what lies ahead.
func _least(room: float) -> float:
	var top := maxf(_ground(me.position), g.town.roof_at(me.position.x, me.position.z, 14.0))
	for i in range(1, 10):
		var q := me.position + me.vel * i * 0.8
		top = maxf(top, maxf(World.solid_y(q.x, q.z), g.town.roof_at(q.x, q.z, 14.0)))
	return top + room


## On to there, so fast, so high over the ground.
func fly(to: Vector3, v: float, room: float) -> void:
	var d := Vector3(to.x - me.position.x, 0, to.z - me.position.z)
	var turn := _turn_to(d)
	var up := (_least(room) - me.position.y) * 0.35
	if absf(turn) > 1.2 and me.speed < 25.0:          # turn round first
		v = 0.0
	if up > 9.0 and me.speed > 30.0:                  # there is a hill in the way, and it is close
		v *= 0.55
	drive(turn, minf(v, 4.0 + d.length() * 0.09), 0.0, up)


func _wall() -> bool:
	var q := me.position
	var on := Vector3(me.vel.x, 0, me.vel.z)
	for i in range(1, 13):
		var s := i * 0.75
		q += on * 0.75
		on = on.rotated(Vector3.UP, clampf(me.rates.y, -0.6, 0.6) * 0.75)      # (round the bend he is flying)
		var top := maxf(World.solid_y(q.x, q.z), g.town.roof_at(q.x, q.z, 15.0)) + 20.0
		if (top - me.position.y) / s > 7.5:
			return true
	return false


func _turn_to(d: Vector3) -> float:
	var f := Vector2(me.ahead().x, me.ahead().z)
	return f.angle_to(Vector2(d.x, d.z)) if d.length() > 1.0 else 0.0


## In front of him: hold the distance, slide sideways, nose on it.
func _stand_and_fire(at: Vector3, flat: float, stand: float) -> void:
	var to := at - me.position
	var room := 48.0
	if prey.kind in ["air", "drone", "path"]:
		room = clampf(prey.position.y - _ground(me.position), 40.0, 400.0)
	var blocked := not g.crew._free(me.position, at) and me.low < 260.0      # a hill or a house between us: up, until we see it
	if not blocked:
		seen_from = me.position.y
	var up := (maxf(_least(room), seen_from) - me.position.y) * 0.35 if not blocked else 9.0
	var v := clampf((flat - stand) * 0.08, -9.0, 22.0)
	drive(_turn_to(to), v, way * 9.0, up, to)


## All of it, through the sticks. turn: radians to the right, v: ahead, slide: to the right, up (m/s). look: where the circle should lie.
func drive(turn: float, v: float, slide: float, up: float, look := Vector3.ZERO) -> void:
	if me.speed > 12.0 and not g.landing and not b.home and _wall():      # steeper than it can climb: stop, and up
		v = 0.0
		up = 14.0
		look = Vector3.ZERO
		slide = 0.0
	var climb: float = me.rotor.climb
	var on := me.rotor.flat_speed()
	var r := me.rotor.ahead().cross(Vector3.UP)
	var aside := me.vel.dot(r)
	if Snd.easy():
		p.steer = Vector2(clampf(turn * 1.8, -1.0, 1.0), clampf(up / climb, -1.0, 1.0))
		p.more = clampf(v / me.rotor.fast, 0.0, 1.0)
		p.brake = v < -2.0
		return
	if me.bare:
		_by_hand(turn, v, slide, up, look)
		return
	p.more = clampf(up / climb, 0.0, 1.0) if up > 0.6 else 0.0
	p.less = clampf(-up / 9.0, 0.0, 1.0) if up < -2.9 else (0.31 if up < -0.8 else 0.0)
	if Snd.aims() and v == INF:                       # only the circle, on him: the nose follows, and off it goes
		b._mouse(g, g.aim.yaw, g.aim.pitch, look.normalized(), 0.35 + 0.13 * float(Snd.opt.aim_speed), 0.12)
		return
	if Snd.aims():
		p.steer = Vector2(clampf(slide / me.rotor.side, -1.0, 1.0) if absf(on) < 14.0 else 0.0, clampf(v / me.rotor.fast, -1.0, 1.0) if v > 0.0 else clampf(v / 12.0, -1.0, 0.0))
		if absf((p.steer as Vector2).y) < 0.09:
			p.steer = Vector2((p.steer as Vector2).x, 0.0)
		var dir := look if look != Vector3.ZERO else me.rotor.ahead().rotated(Vector3.UP, -clampf(turn, -2.8, 2.8))
		b._mouse(g, g.aim.yaw, g.aim.pitch, dir.normalized(), 0.35 + 0.13 * float(Snd.opt.aim_speed), 0.12)
		if look != Vector3.ZERO and absf(v) < 6.0:    # careful: hold still and aim
			p.zoom = true
			p.steer = Vector2((p.steer as Vector2).x, 0.0)
		return
	if v == INF:                                      # the nose on him
		var nose := asin(clampf(-me.att.z.y, -1.0, 1.0))
		p.steer = Vector2(clampf(turn * 2.0, -1.0, 1.0), clampf((asin(clampf(look.normalized().y, -0.5, 0.2)) + 0.02 - nose) * 3.0, -1.0, 1.0))
		p.rudder = clampf(turn * 2.0, -1.0, 1.0)
		return
	p.rudder = clampf(turn * 1.6, -1.0, 1.0) if absf(on) < 18.0 else 0.0
	p.steer = Vector2(clampf(turn * 1.3, -1.0, 1.0) if absf(on) > 16.0 else clampf((slide - aside) * 0.05 + slide / me.rotor.side, -1.0, 1.0), clampf((on - v) * 0.07, -1.0, 1.0))
	if look != Vector3.ZERO and absf(on) < 9.0:       # the nose down to where the rockets should go, for a moment
		var want := asin(clampf(look.normalized().y, -0.5, 0.3))
		p.steer = Vector2((p.steer as Vector2).x, clampf((want - asin(clampf(-me.att.z.y, -1.0, 1.0))) * 2.5, -1.0, 1.0) if fmod(b.clock, 5.0) < 1.6 else (p.steer as Vector2).y)


## Full real: he looks after everything himself.
func _by_hand(turn: float, v: float, slide: float, up: float, look: Vector3) -> void:
	var on := me.rotor.flat_speed()
	var aside := me.vel.dot(me.rotor.ahead().cross(Vector3.UP))
	var nose := asin(clampf(-me.att.z.y, -1.0, 1.0))
	var tilt := -atan2(me.att.x.y, me.att.y.y)
	var nose_to := me.rotor._trim(on) - clampf((v - on) * 0.035, -0.34, 0.26) if v != INF else asin(clampf(look.normalized().y, -0.5, 0.2)) + 0.02
	if look != Vector3.ZERO and absf(on) < 9.0 and fmod(b.clock, 5.0) < 1.6:
		nose_to = asin(clampf(look.normalized().y, -0.4, 0.3))
	var fast := smoothstep(14.0, 26.0, absf(on))
	var bank_to := lerpf(clampf((slide - aside) * 0.05, -0.3, 0.3), clampf(turn * 1.1, -0.75, 0.75), fast)
	var s := Vector2(clampf((bank_to - tilt) * 1.9, -1.0, 1.0), clampf((nose_to - nose) * 2.2, -1.0, 1.0))
	p.steer = Vector2(signf(s.x) * pow(absf(s.x), 0.74), signf(s.y) * pow(absf(s.y), 0.74))
	var turning := -me.rates.y
	var ask := lerpf(clampf(turn * 1.4, -0.8, 0.8), Craft.G * tan(clampf(tilt, -1.0, 1.0)) / maxf(absf(on), 14.0), fast)
	p.rudder = clampf((ask - turning) * 1.6 + aside * 0.01 * fast, -1.0, 1.0)
	up = clampf(up, -5.0 if absf(on) < 16.0 else -9.0, 10.0)
	var lever := clampf(me.rotor.level_lever() + (up - me.vel.y) * 0.055, 0.0, 1.0)
	p.more = clampf((lever - me.lever) * 12.0, 0.0, 1.0)
	p.less = 1.0 if me.lever > lever + 0.02 else 0.0


## Beside the runway, stop, and down.
func _come_down() -> void:
	prey = null
	if me.wheels:
		p.less = 1.0 if me.bare else 0.0
		if b.home and (g.service < 0.0 or me.speed < 1.0 and g.bombs >= Planes.bombs(g.plane) and g.hull >= float(g.plane.hull)):
			b.home = false
			print("AB %6.1f loaded up again, rockets %d" % [g.clock, g.pods.left()])
		return
	var to := Vector3(clampf(me.position.x, g.field.x - 38.0, g.field.x + 38.0), g.field.y, clampf(me.position.z, g.field.z - 380.0, g.field.z + 380.0))
	var d := Vector2(to.x - me.position.x, to.z - me.position.z)
	if d.length() > 160.0:
		fly(to, 80.0, 70.0)
	elif d.length() > 14.0 or me.speed > 5.0:
		var f := me.rotor.ahead()
		var on := Vector3(d.x, 0, d.y)
		drive(_turn_to(on) if d.length() > 30.0 else 0.0, clampf(on.dot(f) * 0.16, -7.0, 14.0), clampf(on.dot(f.cross(Vector3.UP)) * 0.16, -7.0, 7.0), clampf((g.field.y + 34.0 - me.position.y) * 0.3, -5.0, 5.0))
	else:
		drive(0.0, 0.0, 0.0, -4.5 if me.low > 12.0 else -1.6)


## At one of the guns.
func _shoot_from_the_seat() -> void:
	var s := g.seats
	var best: Foe = null
	var least := 1e9
	for f in g.foes:
		if f.side == 1 and f.alive() and not f.shut and not f.t.has("flat") and f.kind != "boss":
			var d := f.position.distance_to(s.eye)
			if d < 1500.0 and d < least and Crew.in_arc(s.at, Crew.angles(me, f.position - s.eye)):
				least = d
				best = f
	prey = best
	if best == null:                                  # turn, until somebody comes into the arc
		var near := _pick()
		if near:
			p.steer = Vector2(clampf(_turn_to(near.position - me.position) - (0.0 if s.at == "chin" else (PI * 0.5 if s.at == "right" else -PI * 0.5)), -1.0, 1.0), 0.0)
		return
	var lead := g.lead_to(best)
	b._mouse(g, s.yaw, s.pitch, lead, (0.35 + 0.13 * float(Snd.opt.aim_speed)) * lerpf(1.0, 0.45 if s.at != "chin" else 0.17, g.aim.zoom), 0.05)
	p.zoom = lead.length() > 600.0
	p.fire = s.tail_dir().angle_to(lead) < 0.03 and not g.jammed and g.heat < 0.88
	p.rocket = s.at == "chin" and g.lock >= 1.0 and g.rack >= 1.0 and randf() < 0.02
