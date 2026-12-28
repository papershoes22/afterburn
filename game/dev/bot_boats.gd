extends RefCounted
## The test pilot in CORMORANT and PUFFIN: low and slow at a ship with a torpedo, depth charges on a submarine, and with PUFFIN down on to the water where a sortie wants him to
## land (or when it needs repairs). Everything else he does as in any plane: these are asked first (bot.gd: _fly_it) and say true when they have the stick.

const LOW := 34.0

var bot: RefCounted
var prey: Foe
var out_t := 0.0                  # flying away from a ship, to come round again
var spot := Vector3.INF           # where on the water he wants to come down,
var way := Vector3.ZERO           # ... and which way,
var lined := false                # and whether he has been where that line begins
var said := ""


func _init(b: RefCounted) -> void:
	bot = b


## PUFFIN needs half a kilometer to turn round (bot.gd: _to asks): never point further round than one can see, or the circle pulls it over on its back and down, and never
## further down than there is room for.
func gentle(g: Game, to: Vector3) -> Vector3:
	var me := g.player
	var d := to.normalized()
	var f := Vector3(me.ahead().x, 0, me.ahead().z).normalized()
	var a := f.signed_angle_to(Vector3(d.x, 0, d.z), Vector3.UP) if Vector2(d.x, d.z).length() > 0.01 else 0.0
	var low := 0.0
	for i in 6:
		low = maxf(low, g.solid(me.position.x + me.vel.x * i * 0.8, me.position.z + me.vel.z * i * 0.8))
	var room := clampf((me.position.y - low) / (me.speed * 4.5), 0.03, 0.60)
	if absf(a) > 0.5:                                 # (round first, then down: in a steep bank the nose falls by itself)
		room = 0.03
	return f.rotated(Vector3.UP, clampf(a, -1.0, 1.0)) + Vector3.UP * clampf(d.y / maxf(Vector2(d.x, d.z).length(), 0.3), -room, 0.8)


func _say(what: String, g: Game) -> void:
	if what != said:
		said = what
		print("AB %6.1f boats: %s" % [g.clock, what])


func flies(g: Game, dt: float) -> bool:
	if not g.kit is FishKit or g.seats.at != "pilot":
		return false
	if g.kit.afloat():
		_afloat(g)
		return true
	if g.player.wheels:
		return false
	if g.plane.has("boat") and (g.landing or bot.home) and not g.kit.hull.rough() and not bot.o.has("strip"):      # --strip: PUFFIN lands on the runway all the same
		_to_the_water(g)
		return true
	spot = Vector3.INF
	if g.landing or bot.home:
		return false
	if g.plane.has("boat") and g.bombs <= 0 and g.foes.any(TinFish.can_hit) and not g.kit.hull.rough():      # nothing left for the ships: down, and reload
		_say("out of torpedoes: down on to the water for more", g)
		bot.home = true
	if g.load_now.has("depth"):
		return _hunts(g)
	return int(g.load_now.get("fish", 0)) > 0 and _runs_in(g, dt)


# ---------------------------------------------------------------- a torpedo

func _runs_in(g: Game, dt: float) -> bool:
	var me := g.player
	if not is_instance_valid(prey) or not TinFish.can_hit(prey):
		prey = null
		var best := 5000.0
		for f in g.foes:
			if TinFish.can_hit(f) and f.type != "stinger":
				var d := f.position.distance_to(me.position) * (0.5 if f.meant(g.goal_of) else 1.0) * (0.6 if f.type != "gunboat" else 1.0)
				if d < best:
					best = d
					prey = f
	if prey == null:
		return false
	var kit: FishKit = g.kit
	if g.arm != "bomb" or g.kind != "fish":
		g.pad.swap = fmod(g.clock, 0.3) < dt
	var to := prey.position - me.position
	to.y = 0.0
	var d := to.length()
	var f := Vector3(me.ahead().x, 0, me.ahead().z).normalized()
	var dir := to.normalized()
	if out_t <= 0.0 and (d < 480.0 or d < 1100.0 and f.dot(dir) < 0.8):
		out_t = 11.0
	if out_t > 0.0:
		out_t -= dt
		dir = f
		if d > 1900.0:
			out_t = 0.0
	elif kit.ring != Vector3.INF and d < 2300.0:
		dir = Vector3(kit.ring.x - me.position.x, 0, kit.ring.z - me.position.z).normalized()
	var high := LOW if d < 2100.0 and out_t <= 0.0 else 220.0
	var least := 0.0
	for i in 9:
		least = maxf(least, World.solid_y(me.position.x + me.vel.x * i, me.position.z + me.vel.z * i))
	high = maxf(high, least + (60.0 if least > 1.0 else 0.0))
	bot._to(g, dir + Vector3.UP * clampf((high - me.position.y) / (me.speed * 2.6), -0.22, 0.35), 2.8)
	bot._raw(g)
	if bot.o.has("log") and int(g.clock / 3.0) != int((g.clock - dt) / 3.0):
		print("AB  fish t%4d %s d%5d off %4d h%4d %3d m/s sink %5.1f nose %4d out %.1f  %s" % [int(g.clock), prey.type, int(d), int(rad_to_deg(f.signed_angle_to(dir, Vector3.UP))), int(me.position.y), int(me.speed), -me.vel.y, int(rad_to_deg(asin(-me.att.z.y))), out_t, kit.words()])
	bot.want_speed = 94.0 if d < 2600.0 else float(me.cruise)
	bot.want_brake = me.speed > 106.0 and d < 2300.0
	if out_t <= 0.0 and kit.who != "" and kit.run.get("no", "x") == "" and d < 850.0 and f.dot(dir) > 0.98:
		_say("torpedo at %s, %d m away, %d m high, %d km/h: %s" % [prey.t.title, int(d), int(me.position.y), int(me.speed * 3.6), kit.words()], g)
		g.pad.rocket = true
		g.pad.release = true
		out_t = 9.0
		prey = null
	return true


# ---------------------------------------------------------------- depth charges

func _hunts(g: Game) -> bool:
	var me := g.player
	var it: Foe = null
	for f in g.convoy.subs.all:
		if is_instance_valid(f) and f.alive() and (it == null or f.position.distance_to(me.position) < it.position.distance_to(me.position)):
			it = f
	if it == null or g.bombs <= 0:
		return false
	if g.arm != "bomb":
		g.pad.swap = true
		return true
	var secs: float = float(g.drop_at[1]) if not g.drop_at.is_empty() else 4.0
	var to := it.position + it.vel * (secs + Bomb.SINKS) - me.position
	to.y = 0.0
	var f := Vector3(me.ahead().x, 0, me.ahead().z).normalized()
	out_t = 1.0 if to.length() < 700.0 and f.dot(to.normalized()) < 0.7 else (0.0 if to.length() > 1300.0 else out_t)
	bot._to(g, (f if out_t > 0.0 else to.normalized()) + Vector3.UP * clampf((110.0 - me.position.y) / 260.0, -0.22, 0.3), 2.8)
	bot._raw(g)
	if not g.drop_at.is_empty():
		var off: Vector3 = (g.drop_at[0] as Vector3) - it.position - it.vel * (secs + Bomb.SINKS)
		if Vector2(off.x, off.z).length() < 45.0:
			_say("depth charges on a submarine, %d left" % g.bombs, g)
			g.pad.release = true
			g.pad.rocket = true
	return true


# ---------------------------------------------------------------- the water

## Down in a straight line over the widest water near here, the nose a little up, until it sits.
func _to_the_water(g: Game) -> void:
	var me := g.player
	if spot == Vector3.INF:
		_looks_for_water(g)
		lined = false
		_say("comes down on the water, %d m from here" % int(spot.distance_to(me.position)), g)
	var along := (spot - me.position).dot(way)
	var aside := (spot - me.position).dot(way.cross(Vector3.UP))
	var in_line := lined and along > -900.0 and absf(aside) < 160.0 and me.ahead().dot(way) > 0.9
	bot.flap_t = 1.0                                  # (he works the flaps himself: _give thinks of runways)
	var step := 3 if in_line and me.ias * 3.6 < 225.0 else 0
	if step != me.notch and not Snd.easy() and fmod(g.clock, 0.4) < 0.05:
		g.pad.flaps = signi(step - me.notch)
	if me.gear_out:
		g.pad.gear = true
	if bot.o.has("log") and int(g.clock / 3.0) != int((g.clock - g.step_dt) / 3.0):
		print("AB  sea t%4d along %5d aside %5d %s h%4d %3d m/s sink %5.1f  %s" % [int(g.clock), int(along), int(aside), "in line" if in_line else "coming round", int(me.position.y), int(me.speed), -me.vel.y, g.kit.hull.words()])
	if not in_line:
		if lined and along < -900.0:                  # past it: look for another
			spot = Vector3.INF
			return
		var to := spot - way * 2100.0 - me.position
		to.y = 0.0
		lined = lined or to.length() < 450.0
		if lined:                                     # on to the line
			to = way * 700.0 + way.cross(Vector3.UP) * aside
		var least := 0.0
		for i in 9:
			least = maxf(least, World.solid_y(me.position.x + me.vel.x * i * 1.2, me.position.z + me.vel.z * i * 1.2))
		bot._to(g, to.normalized() + Vector3.UP * clampf((maxf(150.0, least + 110.0) - me.position.y) / 420.0, -0.15, 0.4), 2.4)
		bot._raw(g)
		bot.want_speed = 74.0
		return
	var high: float = me.position.y - Hull.KEEL
	var sink := clampf(high * 0.16, 1.3, 8.5)
	var dir := (way + way.cross(Vector3.UP) * clampf(aside * 0.003, -0.25, 0.25)).normalized() + Vector3.UP * (me.aoa * 0.97 - sink / maxf(me.speed, 40.0))
	bot._to(g, dir, 3.4)
	bot._raw(g)
	bot.want_speed = 60.0 if high > 25.0 else (52.0 if high > 6.0 else 44.0)
	bot.want_brake = me.speed > bot.want_speed + (8.0 if not Snd.easy() else 1.0)


func _looks_for_water(g: Game) -> void:
	var me := g.player.position
	var best := -1e9
	for ring in 5:
		for i in 16:
			var c := me + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 16.0 + ring) * (1200.0 + ring * 900.0)
			for n in 12:
				var d := Vector3.RIGHT.rotated(Vector3.UP, n * TAU / 12.0)
				var free := 0.0
				while free < 1500.0 and World.land(c.x + d.x * free, c.z + d.z * free) < -4.0:
					free += 100.0
				var low := 0.0
				for m in range(1, 9):
					low = maxf(low, World.floor_y(c.x - d.x * m * 240.0, c.z - d.z * m * 240.0))
				var worth := free * 2.0 - low * 12.0 - c.distance_to(me) * 0.2
				for f in g.foes:
					if f.alive() and f.side == 1 and f.kind in ["sea", "site"] and f.position.distance_to(c) < 1700.0:
						worth -= 900.0
				if free >= 1400.0 and worth > best:
					best = worth
					spot = Vector3(c.x, 0, c.z)
					way = d
	if spot == Vector3.INF:                           # none: then the runway
		spot = g.field
		way = Vector3.FORWARD


## It sits there until it has been seen to, and off again.
func _afloat(g: Game) -> void:
	var me := g.player
	bot.flap_t = 1.0
	var whole := me.speed < 1.0 and g.bombs >= Planes.bombs(g.plane) and g.hull >= float(g.plane.hull)
	if (g.landing or bot.home) and g.service >= 0.0 and (g.landing or not whole):
		_say("afloat, sank %.1f m/s, hull %d" % [g.touch_v, int(g.hull)], g)
		bot.want_brake = true
		return
	if bot.home:
		bot.home = false
		bot.empty = false
	if g.landing:
		return
	_say("off again", g)
	if me.notch < 2 and not Snd.easy() and fmod(g.clock, 0.4) < 0.05:
		g.pad.flaps = 1
	bot.want_push = 1.0
	if Snd.aims():
		bot._mouse(g, g.aim.yaw, g.aim.pitch, Vector3(me.ahead().x, 0.16 if me.speed > 22.0 else 0.0, me.ahead().z), 0.35 + 0.13 * float(Snd.opt.aim_speed), 0.3)
	else:
		g.pad.steer = Vector2(0.0, 0.7 if me.speed > 24.0 else 0.0)
