extends RefCounted
## Damage by parts (wounds.gd) by the buttons: --part wounds. What comes off, that each way of steering still flies it, a wing tip in a wall, landing mends it, a dead engine, enemies that lose a wing.

const WAYS: Array[String] = ["simple", "assisted", "full real", "circle"]

var k: RefCounted
var g: Game
var p: Craft
var round_by := 0.0               # how far it has turned to the right, all the way round if need be
var round_was := Vector3.FORWARD


func _round() -> void:
	round_by += Vector2(round_was.x, round_was.z).angle_to(Vector2(p.ahead().x, p.ahead().z))
	round_was = p.ahead()


func run(test: RefCounted) -> void:
	k = test
	if Main.args.has("--step"):                       # --step clips: only that piece
		await call("_" + Main.args[Main.args.find("--step") + 1])
		return
	await _shot_at()
	for steer in 4:
		await _flies(steer)
	await _clips()
	await _engine()
	await _strains()
	await _mended()
	await _both()
	await _enemy()
	await _spared()
	Snd.opt.steer = 1
	k.alone = false


func _take(id := "merlin", high := 1500.0) -> void:
	await k._take(id, high)
	g = k.m.game
	p = g.player
	g.hull = float(g.plane.hull)


func _names() -> Array:
	return g.wounds.parts.keys().filter(func(n: String) -> bool: return g.wounds.parts[n].gone)


## Rounds from one side, like a fighter's burst: something comes off before the hull is used up, on that side more often than on the other.
func _shot_at() -> void:
	Snd.opt.steer = 1
	await _take()
	k.check("whole: nothing is missing, and no picture of it on the panel", g.wounds.on and g.wounds.lost() == 0 and not g.wounds.hurt() and not p.torn)
	k.check("wing tips, wings, ailerons, tail, fin and engine each have a strength of their own (%s)" % ", ".join(g.wounds.parts.keys()), g.wounds.parts.size() >= 9)
	seed(4)
	var first := 0.0
	var tally := {-1: 0, 0: 0, 1: 0}
	for n in 40:
		g.wounds.heal()
		var took := 0.0
		while g.wounds.lost() == 0 and took < float(g.plane.hull) * 2.0:
			g.wounds.hit(5.0, p.position - p.att.x * 300.0 + p.att.z * 60.0)
			took += 5.0
		first += took / float(g.plane.hull) / 40.0
		for q: String in _names():
			tally[int(g.wounds.parts[q].side)] += 1
	k.check("under fire the first piece goes after %d of 100 of its hull, from the left mostly on the left (%d left, %d right)" % [int(first * 100.0), tally[-1], tally[1]], first > 0.25 and first < 0.9 and tally[-1] > tally[1])
	g.wounds.heal()
	g.safe = 0.0
	var was := g.hull
	for n in 60:
		g.safe = 0.0
		g.hull = maxf(g.hull, 40.0)
		g.hit_me(4.0, p.position - p.att.x * 300.0)
		if g.wounds.lost() > 0:
			break
	g.safe = 9999.0
	k.check("a real hit does it: %s, and the radio line says so (%s)" % [", ".join(_names()), g.feed.back()[0]], g.wounds.lost() > 0 and was > 0.0 and p.torn and ("GONE" in str(g.feed.back()[0]) or "DEAD" in str(g.feed.back()[0])))
	k.check("now the small picture of it is on the panel", g.wounds.hurt())
	await k.wait(0.5)
	await k.shot("wounds_hit")


## How far it leans to the right.
func _tilt() -> float:
	return -atan2(p.att.x.y, p.att.y.y)


## A hand that isn't very good: only full stick or none. Leans it so far to the right and holds its height.
func _by_hand(secs: float, lean_to: float, high: float, sink := -1.0) -> void:
	var held := {"left": false, "right": false, "up": false, "down": false}
	var t := 0.0
	while t < secs and g.state == "fly":
		var off := _tilt() + -p.rates.z * 0.35 - lean_to
		var climb := (high - p.position.y) * 0.02 - p.vel.y * 0.06 + (0.5 if absf(lean_to) > 0.3 else 0.0)
		if sink >= 0.0:                               # (landing: down so many metres a second)
			climb = (-sink - p.vel.y) * 0.25
		var want := {"left": off > 0.10, "right": off < -0.10, "up": climb > 0.25 and absf(off) < 0.8, "down": climb < -0.45 and absf(off) < 0.8}
		for w: String in want:
			if want[w] != held[w]:
				held[w] = want[w]
				if not k.pad:
					k.lean(w, held[w])
		if k.pad:                                     # one stick: both at once
			k.left_now = Vector2(float(held.right) - float(held.left), float(held.up) - float(held.down))
		await k.m.get_tree().process_frame
		t += minf(k.m.get_process_delta_time(), 0.05)
	for w: String in held:
		if held[w] and not k.pad:
			k.lean(w, false)
	if k.pad:
		k.left_now = Vector2.ZERO


func _flies(steer: int) -> void:
	Snd.opt.steer = steer
	await _take()
	for case: Array in [["half a wing", ["wing_l"]], ["the other tip and half the tail", ["tip_r", "stab_l"]], ["no fin", ["fin", "fin_l", "fin_r"]], ["no tail", ["stab_l", "stab_r"]], ["no ailerons", ["ail_l", "ail_r"]]]:
		g.wounds.heal()
		k._put_up(p, p.cruise)
		await k.wait(0.3)
		for n: String in case[1]:
			if g.wounds.parts.has(n):
				g.wounds.lose(n)
		var how := "%s, %s" % [WAYS[steer], case[0]]
		var high := p.position.y
		if steer in [1, 2]:
			await _by_hand(8.0, 0.0, high)
		else:
			await k.wait(8.0)
		k.check("%s: it flies on (%d m %s, %d km/h, leans %d deg)" % [how, int(absf(p.position.y - high)), "higher" if p.position.y > high else "lower", int(p.speed * 3.6), int(rad_to_deg(_tilt()))], g.state == "fly" and absf(p.position.y - high) < 420.0)
		for side: int in [1, -1]:
			round_by = 0.0
			round_was = p.ahead()
			k.m.get_tree().process_frame.connect(_round)
			if steer in [1, 2]:
				await _by_hand(9.0, 0.8 * side, p.position.y)
			elif steer == 3:
				await k.sight("right" if side > 0 else "left", 0.8)
				await k.wait(5.0)
			else:
				k.lean("right" if side > 0 else "left", true)
				await k.wait(6.0)
				k.lean("right" if side > 0 else "left", false)
			k.m.get_tree().process_frame.disconnect(_round)
			var round := rad_to_deg(round_by) * side
			k.check("%s: it still turns to the %s (%d deg)" % [how, "right" if side > 0 else "left", int(round)], g.state == "fly" and round > 5.0)
			if g.state != "fly":
				await _take()
				break
	g.wounds.heal()


## A wing tip in a tree or a roof, the rest of it beside that, with the game's own flight: it costs the tip. The whole plane into it: that is the end.
func _clips() -> void:
	Snd.opt.steer = 0
	await _take()
	var size := float(g.plane.size)
	p.face(Vector3.FORWARD)
	var tip: Vector3 = p.pose() * (Vector3(-(g.plane.tips as Vector3).x, (g.plane.tips as Vector3).y, (g.plane.tips as Vector3).z) * 0.94 * size)
	var from := Vector3.INF
	for n in 60000:
		var x := fposmod(n * 137.13, 9000.0) - 1500.0
		var z := fposmod(n * 311.71, 9000.0) - 1500.0
		var top := World.roof_y(x, z)
		if World.floor_y(x, z) < 6.0 or top - World.floor_y(x, z) < 5.0:
			continue
		var at := Vector3(x, top - 1.2, z) - tip       # its middle, when its left tip is just in there
		var free := true
		for i in 14:                                  # nothing in the way of its body, nor of the other wing, before and after
			for side: float in [-2.5, 0.0, 2.5, -tip.x]:
				free = free and World.roof_y(at.x + side, at.z + 30.0 - i * 8.0) < at.y - 2.8 * size
		for i in 6:                                   # ... and the way to it is free for the left one
			free = free and World.roof_y(x, z + 8.0 + i * 5.0) < top - 2.0
		if free:
			from = at + Vector3(0, 0, 12.0)
			break
	k.check("there is a tree or a roof to try it with", from != Vector3.INF)
	if from != Vector3.INF:
		var was := g.hull
		p.position = from
		p.speed = p.cruise
		p.vel = Vector3.FORWARD * p.speed
		p.rates = Vector3.ZERO
		g.safe = 0.0
		for i in 30:
			await k.m.get_tree().process_frame
			if g.wounds.lost() > 0 or g.state != "fly":
				break
		k.check("the left wing tip goes through it: %s gone, the plane isn't (%s, hull %d of %d)" % [", ".join(_names()), g.state, int(g.hull), int(was)], "tip_l" in _names() and not "wing_l" in _names() and g.state == "fly" and g.hull < was and g.hull > was * 0.8)
		g.safe = 9999.0
		await k.wait(0.12)
		await k.shot("wounds_tip")
		p.position.y += 700.0
		await k.wait(1.5)
		k.check("and it flies on", g.state == "fly")
		await k.shot("wounds_tip_on")
	await _take()
	p.position = Vector3(5920, World.floor_y(5920, 6700) + 5.0, 6700)      # straight into the ground: no wing tip saves him there
	p.face(Vector3(0, -0.5, -1).normalized())
	p.vel = p.ahead() * p.speed
	await k.wait(0.4)
	k.check("the whole plane into the ground is still the end", g.state != "fly")


func _engine() -> void:
	Snd.opt.steer = 1
	for id: String in ["merlin", "nightjar"]:
		await _take(id)
		var engines: Array = g.wounds.parts.keys().filter(func(n: String) -> bool: return g.wounds.parts[n].kind == "eng")
		if engines.is_empty():
			k.check("%s has an engine to lose" % id, false)
			continue
		k._put_up(p, p.cruise)
		await k.wait(0.3)
		g.wounds.lose(engines[0])
		k.put("boost", true)
		await _by_hand(8.0, 0.0, p.position.y)
		k.put("boost", false)
		k.check("%s, one of %d engines dead: it flies on, with %d of 100 of its power (%d km/h)" % [id, engines.size(), int(p.eng_k * 100.0), int(p.speed * 3.6)], g.state == "fly" and absf(p.eng_k - (1.0 - 1.0 / engines.size())) < 0.01)


## Full real, much too fast and too hard: first the small things go, then the wings.
func _strains() -> void:
	Snd.opt.steer = 2
	await _take()
	p.stress = 0.7
	g.hands.strain_t = 0.0
	g.hands._strain(0.016)
	k.check("too hard on it: first something small breaks off (%s)" % ", ".join(_names()), g.wounds.lost() == 1 and p.stress < 0.6 and g.state == "fly")


func _mended() -> void:
	Snd.opt.steer = 1
	await _take()
	for n: String in ["wing_l", "stab_r"]:
		g.wounds.lose(n)
	p.speed = 125.0
	await _by_hand(0.3, 0.0, p.position.y)      # (its speed on the dial comes a moment later: too fast for the wheels until then)
	await k.tap("gear")
	for i in 60:
		await _by_hand(0.1, 0.0, p.position.y)
		if p.gear > 0.98:
			break
	k.check("its wheels come down (%.2f, %s, %d km/h, %s)" % [p.gear, p.gear_out, int(p.speed * 3.6), ", ".join(g.feed.map(func(f: Array) -> String: return f[0]))], p.gear > 0.98)
	var side := g.way_in if g.way_in != 0.0 else 1.0
	p.position = g.field + Vector3(0, p.leg + 0.8 + 16.0, side * 720.0)
	p.speed = maxf(p.lands.x if p.lands.x > 0.0 else 72.0, 72.0)
	p.face(Vector3(0, -0.055, -side).normalized())
	p.lever = 0.3
	p.rpm = 0.3
	p.rates = Vector3.ZERO
	k.put("boost", false)
	for i in 140:
		await _by_hand(0.1, 0.0, 0.0, 5.0)
		if p.wheels or g.state != "fly":
			break
	k.check("half a wing and half the tail missing: it can be landed (%.1f m/s down; %s, %d m up, %d km/h)" % [g.touch_v, g.state, int(p.position.y - g.field.y), int(p.speed * 3.6)], p.wheels and g.state == "fly")
	k.put("brake", true)
	for i in 160:
		await k.wait(0.1)
		if p.speed < 1.0 or g.state != "fly":
			break
	k.put("brake", false)
	p.position.z = g.field.z + side * 380.0
	p.lever = 0.0
	for i in 80:
		await k.wait(0.1)
		if g.service < 0.0 or g.wounds.lost() == 0:
			break
	k.check("and at home everything is put back on (%s, %d km/h, wheels %s, service %.1f, %d m from the middle)" % [g.state, int(p.speed * 3.6), p.wheels, g.service, int((p.position - g.field).length())], g.wounds.lost() == 0 and not p.torn and g.state == "fly")


func _both() -> void:
	Snd.opt.steer = 0
	await _take()
	g.wounds.lose("wing_l")
	await k.wait(0.2)
	k.check("one half wing: still in the air", g.state == "fly")
	g.wounds.lose("wing_r")
	await k.wait(0.3)
	k.check("both: that is the end of it", g.state != "fly")


func _enemy() -> void:
	Snd.opt.steer = 0
	await _take()
	seed(7)
	var torn := 0
	for n in 12:
		var f: Foe = g.spawn("viper", p.position + Vector3(0, 60, -700), Vector3.FORWARD)
		var bits := g.bits.size()
		g.harm(f, 999.0, f.position)
		if f.has_meta("torn") and g.bits.size() > bits:
			torn += 1
		await k.m.get_tree().process_frame
	k.check("fighters that go down leave a wing behind, most of them (%d of 12)" % torn, torn >= 6)
	await k.wait(0.4)
	await k.shot("wounds_enemy")


## Who has only a hull keeps it so.
func _spared() -> void:
	for id: String in ["cobra", "osprey"]:
		if Planes.SHOW.has(id):
			await _take(id)
			k.check("%s: no parts, only its hull" % id, not g.wounds.on and not g.wounds.hurt())


## Not part of the test, only by --step hitch: does the picture stand still when a piece comes off for the first time? The longest wait between two pictures, before and in the twelve after each thing.
## Start it with empty caches (its own data folder and MESA_SHADER_CACHE_DIR), or an earlier run has made everything ready.
func _hitch() -> void:
	Snd.opt.steer = 0
	await _take()
	await _longest(240)
	var line := "AB HITCH as usual %.1f ms" % await _longest(180)
	var f: Foe = g.spawn("viper", p.position + p.ahead() * 260.0 + Vector3.UP * 10.0, p.ahead())
	line += ", an enemy comes %.1f" % await _longest(12)
	await _longest(40)
	Wounds.rip(g, f, true)
	line += ", its wing tip goes %.1f" % await _longest(12)
	for n: String in ["tip_l", "stab_l", "fin", "fin_l", "eng", "eng_l", "wing_r"]:
		if g.wounds.parts.has(n):
			g.wounds.lose(n)
			line += ", mine: %s %.1f" % [n, await _longest(12)]
	print(line)


func _longest(frames: int) -> float:
	var most := 0
	var was := Time.get_ticks_usec()
	for i in frames:
		await k.m.get_tree().process_frame
		var now := Time.get_ticks_usec()
		most = maxi(most, now - was)
		was = now
	return most / 1000.0
