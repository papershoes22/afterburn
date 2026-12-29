extends "res://dev/flock_boats.gd"
## PUFFIN, checked by --part flock --only puffin: down on to the water and off again in every way of steering, what breaks it, storms, being at home afloat, what it carries and
## how he changes that, its five gunners, submarines, and pilots in the water.


func run(test: RefCounted) -> void:
	k = test
	if Main.args.has("--just"):                       # --just gunners: only that
		await call("_" + Main.args[Main.args.find("--just") + 1])
		return
	for steer in 4:
		await _down_and_off(steer)
	await _breaks()
	await _storm()
	await _home()
	await _loads()
	await _gunners()
	await _submarines()
	await _pilots()
	await _in_the_way()
	await _wheels_too()
	await _after()
	Snd.opt.steer = 1
	k.alone = false


## Slow, low, engine idling: let it sink on to the water the way a beginner does. Then full throttle, and pull.
func _down_and_off(steer: int) -> void:
	await _new("puffin", steer)
	var p := g.player
	var hull: Hull = g.kit.hull
	_put(0, 16, 52, -2.0, 3)
	g.safe = 0.0
	var said := ""
	if steer == 0:
		k.put("brake", true)                          # (simple: held, it slows down; the stick is up and down)
		_push(true, 0.25)
	elif steer == 3 and k.pad:
		k.lean("down", true)
	else:
		k.put("less", true)
	var t := 0.0
	while t < 14.0 and not hull.on and g.state == "fly":
		if t > 0.3 and hull.words() != "" and said == "":
			said = hull.words()
		if steer == 0:
			_push(p.vel.y > -2.5, 0.0)
		elif steer == 3:
			g.aim.pitch = clampf(p.aoa + (-2.6 - p.vel.y) * 0.02 - 0.05, -0.1, 0.25)      # (the nose has to be above the way it flies)
		else:                                         # a hand that holds the nose where it belongs
			_hold(clampf((-2.6 - p.vel.y) * 0.14 + 0.10, -0.4, 0.8))
		await k.wait(0.04)
		t += 0.04
	_hold(0.0)
	k.put("brake", false)
	k.put("less", false)
	k.lean("down", false)
	k.check("%s: down on the water after %.1f s, sinking %.1f m/s, hull %d of %d" % [WAYS[steer], t, g.touch_v, int(g.hull), int(g.plane.hull)], hull.on and p.wheels and g.state == "fly" and g.hull >= float(g.plane.hull) * (1.0 if steer != 2 or k.pad else 0.9))      # (nobody helps, and a key is all or nothing: that may cost a scratch)
	if steer == 1:
		await k.wait(0.7)
		await k.shot("on_the_water")
	var stopped: float = await _until(func() -> bool: return p.speed < 1.5, 25.0)
	k.check("%s: it runs out and floats (%.0f s, %.1f m up)" % [WAYS[steer], stopped, p.position.y], stopped > 1.0 and p.position.y > -0.5 and p.position.y < 1.6)
	var nose := p.ahead()
	_full(true)                                       # taxiing: a bit of engine, and round
	await k.wait(1.6)
	if steer == 3 and not k.pad:
		await k.shove(Vector2(420, 0), 0.4)
	else:
		k.lean("right", true)
	await k.wait(2.2)
	k.lean("right", false)
	k.check("%s: the engines take it along, and it turns (%.0f degrees)" % [WAYS[steer], rad_to_deg(nose.angle_to(p.ahead()))], nose.cross(p.ahead()).y < -0.05)
	p.position = at + way * 200.0
	p.face(way)
	g.a_lag = p.frame
	g.b_lag = p.frame
	g.aim.reset()
	if steer == 3:
		await k.sight("up", 0.4)
	else:
		_pull(true)
	var from := p.position
	if steer == 1:
		await _until(func() -> bool: return p.speed > 26.0, 12.0)
		await k.shot("on_its_step")
	var off: float = await _until(func() -> bool: return not p.wheels, 22.0)
	k.check("%s: off again after %.1f s and %d m, at %d km/h, flaps %d" % [WAYS[steer], off, int(from.distance_to(p.position)), int(p.speed * 3.6), p.notch], off > 3.0 and not hull.on and g.state == "fly")
	await k.wait(0.5)
	_pull(false)
	await k.wait(2.5)
	k.check("%s: and it stays up (%d m)" % [WAYS[steer], int(p.position.y)], p.position.y > 4.0 and g.state == "fly" and not hull.on)
	_full(false)


## Simple steering: the stick is up or down.
func _push(down: bool, _wait: float) -> void:
	_pull(false)
	if down:
		k.lean("down" if not Snd.opt.invert else "up", true)
	else:
		k.lean("down" if not Snd.opt.invert else "up", false)


## The stick held a little way (a key can't do that: it is tapped instead).
func _hold(by: float) -> void:
	if k.pad:
		k.left_now = Vector2(0.0, by if not Snd.opt.invert else -by)
	else:
		_pull(by > 0.15)


func _breaks() -> void:
	await _new("puffin", 1)
	var hull: Hull = g.kit.hull
	for q: Array in [["down too hard", 60.0, -11.0, 0.0, "DOWN TOO HARD"], ["too fast", 104.0, -2.0, 0.0, "TOO FAST"], ["nose first", 60.0, -7.0, -0.3, "NOSE FIRST"], ["a wing low", 60.0, -2.0, 0.8, "A WING"]]:
		_put(0, 2.6, q[1], q[2])
		g.safe = 9999.0
		if q[4] == "NOSE FIRST":
			g.player.att = Basis.looking_at((way + Vector3.UP * float(q[3])).normalized(), Vector3.UP)
		elif q[4] == "A WING":
			g.player.att = g.player.att * Basis(Vector3.BACK, q[3])
		g.feed.clear()
		await _until(func() -> bool: return g.state == "crash", 1.5)
		k.check("%s: it breaks, and he is told why (%s)" % [q[0], ", ".join(g.feed.map(func(e: Array) -> String: return e[0]))], g.state == "crash" and _said(q[4]) and not hull.on)
		g.jets = 3
		await _until(func() -> bool: return g.state == "fly", 8.0)
	for q: Array in [["hard", 55.0, -7.4], ["fast", 80.0, -2.0]]:
		_put(0, 2.4, q[1], q[2])
		g.safe = 0.0
		g.hull = g.plane.hull
		await k.wait(0.25)
		k.check("%s, but not too %s: it slams, and holds (%d of %d)" % [q[0], q[0], int(g.hull), int(g.plane.hull)], g.state == "fly" and g.hull < float(g.plane.hull) and g.hull > float(g.plane.hull) * 0.5)
	_put(0, 20.0, 97.0, -4.0)
	k.check("far too fast, and going down: he is told in time (%s)" % hull.words(), g.kit.slow_over_water() and hull.words().begins_with("TOO FAST FOR"))
	_put(0, 30.0, 92.0)
	k.check("a torpedo's height, level: nobody talks of landing", not g.kit.slow_over_water())
	_put(0, 5.0, 55.0, -2.0)
	g.player.gear_out = true
	g.player.gear = 1.0
	g.safe = 0.0
	g.hull = g.plane.hull
	k.check("wheels out over the water: the line says so (%s)" % hull.words(), hull.words().begins_with("WHEELS UP"))
	await _until(func() -> bool: return g.hull < float(g.plane.hull), 3.0)
	k.check("... and it hurts, but he lives (%d)" % int(g.hull), g.state == "fly" and g.hull < float(g.plane.hull) * 0.95)


func _storm() -> void:
	await _new("puffin", 1)
	var hull: Hull = g.kit.hull
	k.check("a clear day: calm enough", not hull.rough())
	g.data["gusts"] = 1.0
	k.check("a storm: too rough", hull.rough())
	_put(0, 300, 90)
	g.player.air_t = 5.0
	g.kit.warned = false
	g.feed.clear()
	await k.wait(0.3)
	k.check("he is told at once", _said("TOO ROUGH TO LAND"))
	_put(0, 20, 50, -1.0, 3)
	await k.wait(0.1)
	k.check("and again on his way down (%s)" % hull.words(), g.kit.slow_over_water() and hull.words().begins_with("TOO ROUGH") and not g.kit.soft(g.player.position))
	await k.shot("storm")
	_put(0, 2.3, 50, -2.0, 3)
	await _until(func() -> bool: return g.state == "crash", 2.0)
	k.check("down all the same: it breaks", g.state == "crash" and _said("THE SEA IS TOO ROUGH"))
	g.data.erase("gusts")
	g.world.set_day("storm")
	k.check("a day that looks like a storm is one", hull.rough())
	g.world.set_day("noon")


## Floating quietly in the middle of nowhere.
func _float() -> void:
	_put(0, 2.2, 50, -1.5, 3)
	await _until(func() -> bool: return g.kit.hull.on, 2.0)
	g.player.speed = 0.0
	g.player.lever = 0.0
	g.player.rpm = 0.0
	await k.wait(0.2)


func _home() -> void:
	await _new("puffin", 1)
	await _float()
	g.safe = 0.0
	g.hull = 60.0
	g.load_now["fish"] = 0
	g.landing = true
	g.landed_ok = false
	g.goal_of = "home"
	g.goal_text = "LAND AT HAVEN"
	var secs: float = await _until(func() -> bool: return g.hull == float(g.plane.hull), 14.0)
	k.check("afloat and standing still: repaired and reloaded after %.1f s (3.2 on a runway)" % secs, secs > 5.0 and int(g.load_now.fish) == 2)
	k.check("it counts where a sortie asks him to land (%s)" % g.goal_text, g.landed_ok and g.goal_text.ends_with("OR ON THE WATER"))
	g.landing = false
	g.goal_of = ""
	k.check("whoever sees him there can shoot at him", g.flying() and g.player.wheels)
	var y := 0.0
	var low := 99.0
	for i in 60:
		y = maxf(y, g.player.position.y)
		low = minf(low, g.player.position.y)
		await k.wait(0.05)
	k.check("it lies on the waves (%.2f to %.2f m)" % [low, y], y - low > 0.05 and y - low < 1.2)
	k.m.pause(true)
	await k.wait(0.4)
	k.m.pause(false)
	k.m.screens.off()
	await k.wait(0.3)
	k.check("paused and on: it still floats", g.kit.hull.on and g.state == "fly" and g.player.speed < 1.5)
	for v: String in ["cockpit", "chase"]:
		g.set_view(v)
		await k.wait(1.0)
		await k.shot("afloat_" + v)
	await k.tap("gear")
	k.check("the wheels' button: they stay up, and nobody talks of parachutes", not g.player.gear_out and not _said("PARACHUTE"))


func _loads() -> void:
	await _new("puffin", 1)
	k.check("in the air: two torpedoes", int(g.load_now.get("fish", 0)) == 2)
	g.load_now["fish"] = 1
	await _float()
	g.clock = 0.5                                     # (nobody mends anything meanwhile)
	await _held_down()
	k.check("afloat, held: depth charges, and only as many as were left of the others (%d)" % int(g.load_now.get("depth", 0)), g.kind == "depth" and int(g.load_now.get("depth", 0)) == 4 and not g.load_now.has("fish"))
	var drums: Array = g.player.moving.filter(func(q: Dictionary) -> bool: return q.kind == "drum" and (q.node as Node3D).visible)
	var tins: Array = g.player.moving.filter(func(q: Dictionary) -> bool: return q.kind == "store" and (q.node as Node3D).visible)
	k.check("one sees them hanging there (%d drums, %d torpedoes)" % [drums.size(), tins.size()], drums.size() == 4 and tins.is_empty())
	k.check("no bomb sight for it", not "sight" in g.views())
	await _until(func() -> bool: return int(g.load_now.get("depth", 0)) == 8, 12.0)
	k.check("a while later all eight", int(g.load_now.get("depth", 0)) == 8)
	await _held_down()
	k.check("and back: two torpedoes", g.kind == "fish" and int(g.load_now.get("fish", 0)) == 2)
	for q: Array in [["escort", "depth"], ["sea", "fish"]]:      # what a mission gives it
		var d: Dictionary = g.kit.mission({"isle": {"plan": q[0], "run": {"air": false}}})
		k.check("a mission \"%s\" begins with %s" % q, d.size() == 1 and g.kind == q[1])


func _held_down() -> void:
	k.put("seat", true)
	await k.wait(0.6)
	k.put("seat", false)
	await k.wait(0.1)


## On its wheels: every seat, every gun, and it stays where it stands.
func _on_the_runway() -> void:
	var p := g.player
	g.kit.hull.on = false
	p.position = g.field + Vector3(0, 0.8 + p.leg, 200)
	p.ground = g.field.y + 0.8
	p.speed = 12.0
	p.vel = Vector3.ZERO
	p.rates = Vector3.ZERO
	p.face(Vector3.FORWARD)
	p.wheels = true
	p.gear_out = true
	p.gear = 1.0
	p.lever = 0.0
	await k.wait(0.3)
	var from := p.position
	for id: String in g.plane.seats:
		await k.tap("seat")
		await k.wait(0.3)
		var yaw := g.seats.yaw
		await k.sight("left", 0.3)
		var f := g.fired
		k.put("fire", true)
		await k.wait(0.5)
		await k.shot("landed_" + id)
		k.put("fire", false)
		k.check("on the runway, %s: he sits there, turns the gun and fires (%d)" % [Seats.DOMES[id].name, g.fired - f], g.seats.at == id and absf(wrapf(g.seats.yaw - yaw, -PI, PI)) > 0.05 and g.fired > f + 4 and p.wheels)
	await k.tap("seat")
	k.check("it has stopped, and stands (%.1f m/s, %d m further)" % [p.speed, int(p.position.distance_to(from))], g.seats.at == "pilot" and p.wheels and p.speed < 1.0 and p.position.distance_to(from) < 60.0)
	await _held_down()
	k.check("held: the other load, there too", g.plane.load.has("depth"))
	await k.shot("landed_pilot")
	await _held_down()
	k.check("and back", g.plane.load.has("fish"))


## In the air the button goes from gun to gun; afloat and on its wheels, too. By themselves they shoot at whoever comes, only not at one far below.
func _gunners() -> void:
	await _new("puffin", 1)
	_clear()
	_put(-900, 300, 95)
	await k.wait(0.4)
	var p := g.player
	for id: String in g.plane.seats:
		await k.tap("seat")
		await k.wait(0.7)
		var mid := float(Seats.DOMES[id].mid)
		var out := p.att * -(Basis(Vector3.UP, mid)).z
		k.check("%s: he sits there, and looks out that way (%.2f)" % [Seats.DOMES[id].name, g.seats.tail_dir().dot(out)], g.seats.at == id and g.seats.tail_dir().dot(out) > 0.8 and int(g.load_now.get("fish", 0)) == 2)
		var y := g.seats.yaw
		var n: int = g.plane.seats.find(id)
		var barrel: Vector3 = p.aims[n]
		await k.sight("left", 0.3)
		k.check("... the gun turns, and one sees it from outside", absf(wrapf(g.seats.yaw - y, -PI, PI)) > 0.08 and absf(wrapf(p.aims[n].x - barrel.x, -PI, PI)) > 0.05)
		var f := g.fired
		k.put("fire", true)
		await k.wait(0.5)
		await k.shot("gunner_" + id)
		k.put("fire", false)
		k.check("... and fires (%d)" % (g.fired - f), g.fired > f + 4)
	await k.tap("seat")
	await k.wait(0.4)
	k.check("after the fifth: the pilot again", g.seats.at == "pilot" and g.state == "fly")
	k.alone = false                                   # (otherwise the test keeps everybody far away)
	for q: Array in [["behind and above", Vector3(60, 90, 420), true], ["ahead", Vector3(-40, 30, -430), true], ["on the left", Vector3(-400, 40, 30), true], ["far below", Vector3(30, -260, 60), false]]:
		_clear()
		_put(-900, 420, 95)
		await k.wait(0.3)
		var f := g.spawn("viper", p.position + p.att * (q[1] as Vector3), p.ahead())
		f.mode = "led"                                # (it stays where a check puts it)
		var busy := false
		for i in 24:
			f.position = p.position + p.att * (q[1] as Vector3)
			f.hp = f.full
			await k.wait(0.05)
			busy = busy or g.crew.busy()
		k.check("a fighter %s: %s" % [q[0], "they shoot" if busy else "nobody can get at it"], busy == bool(q[2]))
	_clear()
	k.alone = true
	_put(0, 60, 95)
	await k.tap("seat")
	var low := 1e9
	var high := 0.0
	for i in 60:
		await k.wait(0.1)
		low = minf(low, p.position.y)
		high = maxf(high, p.position.y)
	k.check("at a gun, over open water: it stays low by itself (%d to %d m)" % [int(low), int(high)], low > 20.0 and high < 95.0 and g.state == "fly")
	for i in g.plane.seats.size():
		await k.tap("seat")
	k.check("round to the pilot", g.seats.at == "pilot")
	await _float()
	g.hull = g.plane.hull * 0.5
	await k.tap("seat")
	k.check("afloat: to the guns with one tap, and the torpedoes stay what they are", g.seats.at == "bow" and g.plane.load.has("fish"))
	await _until(func() -> bool: return g.hull >= float(g.plane.hull), 14.0)
	k.check("... it is mended meanwhile, and doesn't drive off (%d of %d, %.1f m/s)" % [int(g.hull), int(g.plane.hull), p.speed], g.hull >= float(g.plane.hull) and p.speed < 1.5 and g.kit.hull.on)
	await k.tap("seat")
	for id: String in (g.plane.seats as Array).slice(1):
		var f := g.fired
		k.put("fire", true)
		await k.wait(0.5)
		await k.shot("afloat_" + id)
		k.put("fire", false)
		k.check("afloat, %s: he sits there and fires (%d)" % [Seats.DOMES[id].name, g.fired - f], g.seats.at == id and g.fired > f + 4)
		await k.tap("seat")
	k.check("... and back to the wheel", g.seats.at == "pilot" and g.kit.hull.on)
	await _on_the_runway()
	await _float()
	p = g.player
	k.alone = false
	var f := g.spawn("viper", p.position + p.att * Vector3(-300, 120, -260), -p.ahead())
	await k.wait(1.6)
	k.check("afloat they shoot, too", g.crew.busy() or not is_instance_valid(f) or f.hp < f.full)
	_clear()


func _submarines() -> void:
	await _new("puffin", 1)
	k.m.game.kit.carry("depth")
	var subs: Subs = g.convoy.subs
	for q: Array in [["depth", 80.0, false], ["iron", 80.0, true], ["depth", 150.0, true]]:
		_clear()
		subs.all.clear()
		subs.send(at + way * 300.0, way, 1.0)
		var f: Foe = subs.all[0]
		f.position = at + Vector3(0, Subs.DEEP, 0)
		_put(-600, 400, 90)
		var b := Bomb.new()
		b.kind = q[0]
		b.blast = g.plane.blast if q[0] == "depth" else 220.0
		b.vel = Vector3.DOWN * 40.0
		g.strike.add_child(b)
		b.position = at + way * float(q[1]) + Vector3.UP * 30.0
		b.set_meta("tally", {"hit": false})
		g.strike.drops.append(b)
		await _until(func() -> bool: return g.strike.drops.is_empty(), 6.0)
		await k.wait(0.1)
		var lives := is_instance_valid(f) and f.alive()
		k.check("%s %d m beside a submarine under water: %s" % [Bomb.KINDS[q[0]].one, int(q[1]), "%d of %d left, and it has to come up" % [int(f.hp), int(f.full)] if lives else "gone"], lives == bool(q[2]) and (not lives or f.hp < f.full))
	_clear()
	subs.all.clear()
	subs.send(at + way * 300.0, way, 1.0)
	var it: Foe = subs.all[0]
	var id := it.get_instance_id()
	it.position = at + way * 620.0 + Vector3(0, Subs.DEEP, 0)
	_put(0, 90, 90)
	g.arm = "bomb"
	g.kind = "depth"
	k.put("rocket", true)                             # held: one after another
	var n := 0.0
	n = await _until(func() -> bool: return not is_instance_id_valid(id) or not (instance_from_id(id) as Foe).alive(), 14.0)
	k.put("rocket", false)
	k.check("flown over it with the button held: sunk after %.1f s, %d of 8 left" % [n, int(g.load_now.depth)], n > 0.0 and int(g.load_now.depth) < 8)
	await k.shot("depth_charges")
	_clear()


func _pilots() -> void:
	await _new("puffin", 1)
	_clear()
	var rafts: Rafts = g.kit.rafts
	_put(-300, 300, 90)
	var f := g.spawn("airlift", at + way * 400.0 + Vector3.UP * 300.0, way)
	f.side = 0
	f.mode = "led"
	g.harm(f, 9999.0, f.position, false)
	await k.wait(0.2)
	k.check("one of ours is shot down over the water: he is out", rafts.coming.size() == 1 and _said("HE IS OUT"))
	await _until(func() -> bool: return rafts.all.size() == 1, 6.0)
	k.check("a boat with him in it, and he is told", rafts.all.size() == 1 and _said("PILOT IN THE WATER"))
	var boat: Node3D = rafts.all[0][0]
	g.world.set_day("noon")
	_put(0, 2.2, 50, -1.5, 3)
	await _until(func() -> bool: return g.kit.hull.on, 2.0)
	g.player.position = Vector3(boat.position.x, g.player.position.y, boat.position.z) - way * 32.0
	g.player.speed = 0.0
	g.player.lever = 0.0
	g.player.rpm = 0.0
	await k.wait(1.0)
	k.check("beside him he climbs in (%.0f%%)" % (rafts.aboard * 100.0), rafts.aboard > 0.1)
	await k.shot("raft")
	var score := g.score
	await _until(func() -> bool: return rafts.saved == 1, 5.0)
	k.check("aboard, and it pays (%d points)" % (g.score - score), g.score - score == Rafts.PAYS and rafts.all.is_empty())
	var old := g.spawn("bishop", at + Vector3.UP * 300.0, way)      # our own last jet falls under that name: nobody sits in that any more
	g.foes.erase(old)
	old.side = 0
	old.dying = 3.0
	g.falling.append(old)
	await k.wait(0.2)
	k.check("nobody gets out of our own old jet twice", rafts.coming.is_empty())
	_clear()


## The shore, and ships.
func _in_the_way() -> void:
	await _new("puffin", 1)
	var d := way
	var far := 0.0
	for i in 24:
		var to := way.rotated(Vector3.UP, i * TAU / 24.0)
		for m in range(300, 2600, 20):
			if not World.wet((at + to * m).x, (at + to * m).z):
				if far == 0.0 or m < far:
					far = m
					d = to
				break
	await _float()
	g.player.position = at + d * (far - 60.0)
	g.player.face(d)
	g.player.speed = 5.0
	g.feed.clear()
	await _until(func() -> bool: return g.kit.hull.aground > 0.0, 14.0)
	k.check("slowly up to the shore: it stops (%s)" % ("told" if _said("NO WATER AHEAD") else "nothing said"), g.state == "fly" and g.kit.hull.on and _said("NO WATER AHEAD"))
	g.player.position = at + d * (far - 70.0)
	g.player.speed = 38.0
	await _until(func() -> bool: return g.state == "crash", 8.0)
	k.check("fast into the shore: that was it", g.state == "crash" and not g.kit.hull.on)


## On a runway it is a plane like the others.
func _wheels_too() -> void:
	await _new("puffin", 1)
	var p := g.player
	g.load_now["fish"] = 1
	var stood: Vector3 = await _comes_in(50.0)
	k.check("on a runway, on its wheels: it stands after %d m (hull %d)" % [int(480.0 - (stood.z - g.field.z)), int(g.hull)], p.wheels and not g.kit.hull.on and g.state == "fly" and g.on_strip(stood))
	var secs: float = await _until(func() -> bool: return int(g.load_now.fish) == 2, 7.0)
	k.check("home there, too, and quicker (%.1f s)" % secs, secs > 0.0 and secs < 4.5)
	g.used["gear"] = true
	await _held_down()
	k.check("and there he can change what it carries", int(g.load_now.get("depth", 0)) == 8)
	p.notch = 2
	p.flap = 0.6
	var from := p.position
	_full(true)
	await _until(func() -> bool: return p.speed > 34.0, 14.0)
	_pull(true)
	await _until(func() -> bool: return not p.wheels, 8.0)
	await k.wait(0.6)
	_pull(false)
	await k.wait(2.0)
	k.check("and off again after %d m" % int(from.distance_to(p.position)), not p.wheels and g.state == "fly" and p.position.y > g.field.y + 8.0)
	_full(false)


func _after() -> void:
	await _new("puffin", 1)
	await _float()
	g.safe = 0.0
	g.hit_me(9999.0, g.player.position + Vector3.UP * 50.0)
	await k.wait(0.3)
	k.check("shot to pieces afloat: he gets out", g.state == "eject" and not g.kit.hull.on and not g.player.wheels)
	await _until(func() -> bool: return g.state == "fly", 14.0)
	await k.wait(1.0)
	k.check("and flies on with a new one (%d m up, %d torpedoes)" % [int(g.player.position.y), int(g.load_now.get("fish", 0))], g.state == "fly" and not g.player.wheels and int(g.load_now.get("fish", 0)) == 2)
