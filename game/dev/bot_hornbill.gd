extends RefCounted
## The test pilot in HORNBILL (kit_hornbill.gd). He works the same sticks a person has, through the helicopters' pilot (bot_rotors.gd: drive, fly). Nothing on the hook: over the nearest thing he can lift,
## down with the claw, and up with it. Something on it: over whoever is worth it, and lets go so that it falls there. A pilot on the ground: the claw beside him. In the island war: one of our guns, and
## down with it where it can stand. --clumsy 6 = he lets go so many metres beside it.

var throttles := false
var b: RefCounted
var g: Game
var r: RefCounted                 # bot_rotors.gd
var me: Craft
var log_t := 0.0
var prey: Foe                     # what he is going to lift
var on: Foe                       # ... and what it is for
var spot := Vector3.INF           # where the gun goes
var tired := 0.0                  # how long he has been trying the same one
var bad := {}
var tap_t := 0.0
var rose := 0.0


func _init(bot: RefCounted) -> void:
	b = bot


func play(game: Game, dt: float) -> bool:
	g = game
	r = b.rotors
	me = g.player
	r.g = g
	r.p = g.pad
	r.me = me
	tap_t -= dt
	log_t -= dt
	var k := g.kit
	if b.o.has("log") and log_t <= 0.0:
		log_t = 3.0
		print("AB  t%4d %3d km/h %4d m up, claw %2d m%s, %d things, %s | for %s | %s | hull %d, %s %d left, %d kills, %d saved" % [int(b.clock), int(me.speed * 3.6), int(me.low), int(k.long), " (down)" if k.down else "", k.things().size(), k.held.type if k.held else ("a pilot" if not k.rider.is_empty() else "empty"),
			on.type if _is(on) else "-", prey.type + " %d m" % int(prey.position.distance_to(me.position)) if _is(prey) else "nobody", int(g.hull), g.goal_of, g.hostiles(), g.kills, k.saved])
	if me.wheels or g.goal_of == "trip" or (g.landing or b.home) and k.held == null and k.rider.is_empty():
		return false                                  # (like any other helicopter)
	for m in g.rockets:
		if not m.mine and not m.lost and m.target == me and m.position.distance_to(me.position) < 420.0 and randf() < 0.2:
			g.pad.roll = true
	if k.held:
		if k.held.side == 0 and k.held.type != "boulder":
			_carry(k, dt)
		else:
			_deliver(k, dt)
	elif not k.rider.is_empty():
		_stay(me.position, 0.0, maxf(r._least(30.0), me.position.y))
	else:
		_fetch(k, dt)
	return true


func _is(f: Variant) -> bool:
	return is_instance_valid(f) and (f as Foe).alive()


func _tap() -> void:
	if tap_t <= 0.0:
		tap_t = 0.8
		g.pad.trick = 1


## The trigger, once: whoever holds it down has pulled it only once.
func _pull() -> void:
	if tap_t <= 0.0:
		tap_t = 0.5
		g.pad.fire = true


## Over there, at this height, standing still in the end. How far off he is, on the flat.
func _stay(to: Vector3, v: float, high: float, along := Vector3.ZERO) -> float:
	var d := Vector3(to.x - me.position.x, 0, to.z - me.position.z)
	var far := d.length()
	if far > 160.0:
		if absf(r._turn_to(d)) > 0.6:                 # (with a load it turns wide: slower, or it goes round and round)
			v = 15.0
		r.fly(to, 70.0 if v <= 0.0 else v, maxf(high - maxf(World.floor_y(me.position.x, me.position.z), 0.0), 40.0))
		return far
	var f: Vector3 = me.rotor.ahead()
	var want := (d * 0.42).limit_length(14.0) + along
	r.drive(0.0 if far < 40.0 else r._turn_to(d), clampf(want.dot(f), -10.0, 16.0), clampf(want.dot(f.cross(Vector3.UP)), -10.0, 10.0), clampf((high - me.position.y) * 0.5, -6.0, 9.0))
	return far


func _fetch(k: Kit, dt: float) -> void:
	if not k.men.is_empty() and (not _is(prey) or (k.men[0].at as Vector3).distance_to(me.position) < 1500.0):
		var at: Vector3 = k.men[0].at
		var far := _stay(at, 0.0, at.y + (60.0 if Vector2(at.x - me.position.x, at.z - me.position.z).length() > 14.0 else 23.0))
		if far < 60.0 and not k.down:
			_tap()
		return
	if not _is(prey) or not k.may_lift(prey) or bad.has(prey.get_instance_id()) or g.goal_of == "stock" and prey.type == "boulder":
		prey = _pick(k)
		tired = 0.0
	if prey == null:
		bad.clear()
		on = null
		if k.down:
			_tap()
		r.fly(g.middle, 60.0, 110.0)
		return
	tired += dt
	var top := prey.position.y + prey.foot.end.y
	var flat := Vector2(prey.position.x - me.position.x, prey.position.z - me.position.z).length()
	if flat < 300.0 and tired > 45.0:
		bad[prey.get_instance_id()] = true
		return
	var high: float = top + 17.0 + k.GRIP + 1.6 + (0.0 if flat < 16.0 + prey.vel.length() else 22.0)
	_stay(prey.position + prey.vel * 0.9, 0.0, high, prey.vel)
	if flat < 55.0 and not k.down:
		_tap()


func _pick(k: Kit) -> Foe:
	var best: Foe = null
	var least := 1e9
	for f: Foe in k.things():
		if not k.may_lift(f) or bad.has(f.get_instance_id()):
			continue
		var d := f.position.distance_to(me.position) + (500.0 if f.type == "boulder" else 0.0)
		if f.side == 0 and g.goal_of != "stock" and f.type != "boulder" or f.type == "boulder" and g.goal_of == "stock":
			continue
		if f.meant(g.goal_of):
			d *= 0.6
		for o in g.foes:                              # (not in the middle of their guns, if there is another)
			if o != f and o.side == 1 and o.alive() and o.type in ["flak", "gun_truck", "crawler", "roof_gun"] and o.position.distance_to(f.position) < 500.0:
				d += 130.0
		if d < least:
			least = d
			best = f
	return best


## Somebody to drop it on.
func _aim_for(k: Kit) -> Foe:
	var best: Foe = null
	var least := 1e9
	for f in g.foes:
		if f == k.held or f.side == 0 or not f.alive() or f.shut or not f.kind in Foe.GROUND or f.t.has("flat") and not f.meant(g.goal_of):
			continue
		var d := f.position.distance_to(me.position)
		if f.meant(g.goal_of):
			d *= 0.4
		if f.type in ["flak", "sam"]:
			d *= 0.8
		if d < least:
			least = d
			best = f
	return best


func _deliver(k: Kit, _dt: float) -> void:
	if not _is(on) or on == k.held or on.shut:
		on = _aim_for(k)
	if on == null:                                    # nobody else: from high up, that is enough
		_stay(me.position, 0.0, World.floor_y(me.position.x, me.position.z) + 110.0)
		if me.low > 80.0:
			_pull()
		return
	var high: float = maxf(on.position.y + on.foot.end.y + 62.0, r._least(34.0))
	_stay(on.position + on.vel * 3.0, 34.0, high, on.vel)
	if k.down and me.low > 45.0 and k.long > 10.0 and Vector2(on.position.x - me.position.x, on.position.z - me.position.z).length() > 200.0:
		_tap()
	var h: float = maxf(k.held.position.y - on.position.y - on.foot.end.y * 0.5, 1.0)
	var t: float = (k.v.y + sqrt(maxf(k.v.y * k.v.y + 2.0 * Craft.G * h, 0.0))) / Craft.G
	var falls: Vector3 = k.held.position + Vector3(k.v.x, 0, k.v.z) * t
	if h > 20.0 and on.gap_to(falls - on.vel * t + Vector3(float(b.o.get("clumsy", "0")), 0, 0)) < (1.0 if on.t.has("flat") else 7.0):
		_pull()


## One of our own guns: up with it, over there, and down where it can stand.
func _carry(k: Kit, _dt: float) -> void:
	if g.goal_of != "place":
		if k.down and me.low > 40.0:
			_tap()
		r.fly(g.middle, 55.0, 90.0)
		return
	if spot == Vector3.INF:
		for q: Vector2 in Cover.slots(g.data.near, k._kind_of(k.held)):
			if k._why_not(k._kind_of(k.held), q) == "":
				spot = Vector3(g.middle.x + q.x, 0, g.middle.z + q.y)
				spot.y = World.floor_y(spot.x, spot.z)
				break
	if spot == Vector3.INF:
		return
	var flat := Vector2(spot.x - me.position.x, spot.z - me.position.z).length()
	_stay(spot, 0.0, spot.y + k._tall() + (32.0 if flat > 5.0 else 14.0))
	if flat < 3.0 and me.vel.length() < 3.0 and not k.down:      # (it lets it down until it stands, and lets go by itself)
		_tap()
