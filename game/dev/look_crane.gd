extends "res://dev/look_both.gd"
## HORNBILL in the hands of somebody who is no machine (kit_hornbill.gd): both sticks, his eyes a quarter of a second late, his thumbs unsteady, and how far off something is he only guesses. He flies to a
## boulder, takes it on the hook, carries it to a tank and drops it there. Counted: how long each takes, what he loses on the way and why, how often he hits the ground.
## tools/run.sh 600 640 400 --headless res://dev/look_crane.tscn -- [--heli 0] [--tries 20] [--seed 1] [--what boulder|lorry|panzer] [--grabs] [--log]
## --brisk = he comes down as fast as the lever lets him. --grabs = he pulls the trigger to grab with, as in a machine at the fair.

const LATE := 0.24                # his eyes and thumbs together (s)

var s: Kit
var past: Array = []              # what he saw: [clock, place, speed, att]
var tm := 0.0
var shaky := Vector3.ZERO         # how wrong he guesses the place
var shaky_t := 0.0
var tremble := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var held_was: Foe
var log_on := false
var log_t := 0.0
var last_v := Vector3.ZERO        # of the load
var last_low := 0.0
var pressed_at := -99.0
var struck := 0                   # how often what hangs there has met a building or a tree: each time that is a blast
var struck_was := false
var brisk := false                # he doesn't wait: down with the lever until he is there
var rough := false                # he has it and is off, low, with the cable still out
var free := false                 # he takes his thumbs off once the claw is on its way
var ring := false                 # he lets go when the ring turns red, without stopping
var real := false                 # a sortie as it is, with everybody in it: only he can't be shot down


func _ready() -> void:
	m = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(m)
	m.set_process(false)
	Snd.deaf = true
	t.m = m
	m.bot = t
	Main.by_pad = true
	var a := OS.get_cmdline_user_args()
	var tries := int(a[a.find("--tries") + 1]) if a.has("--tries") else 20
	var what := a[a.find("--what") + 1] if a.has("--what") else "boulder"
	rng.seed = int(a[a.find("--seed") + 1]) if a.has("--seed") else 1
	seed(rng.seed)
	log_on = a.has("--log")
	brisk = a.has("--brisk")
	rough = a.has("--rough")
	free = a.has("--free")
	ring = a.has("--ring")
	await get_tree().process_frame
	m.save.plane = "hornbill"
	m.game.plane = Planes.find("hornbill")
	Snd.opt.heli = int(a[a.find("--heli") + 1]) if a.has("--heli") else 0
	Snd.opt.steer = 2
	var where := a[a.find("--sortie") + 1] if a.has("--sortie") else ""
	real = where != ""
	var no := -1
	for i in Sorties.LIST.size():
		if real and Sorties.LIST[i].id == where:
			no = i
	m.fly(no)
	for i in 1500 if real else 200:                   # (until the story has put its people there)
		m._process(DT)
		m.game.hull = m.game.plane.hull
		m.game.safe = 9.0
	g = m.game
	p = g.player
	q = p.rotor
	s = g.kit
	t.whole = true
	g.skill = 0.0
	if a.has("--sizes"):                              # everything it can lift, and what it is too weak for: how big is that?
		for kind: String in (s.MASS as Dictionary).keys() + (s.TOO_BIG as Array):
			if Foe.TYPES.has(kind):
				var f := g.spawn(kind, _plain(g.field), Vector3.FORWARD)
				if f.kind == "site":
					f.settle()
				print("AB  %-12s %-18s %5.1f wide %5.1f long %5.1f tall, %5d hp, weight %.2f, stands %.1f" % [kind, f.t.title, f.foot.size.x, f.foot.size.z, f.foot.end.y, int(f.full), float(s.MASS.get(kind, 0.0)), f.position.y - World.floor_y(f.position.x, f.position.z)])
				g.drop(f)
		get_tree().quit()
		return
	if a.has("--probe"):
		_probe(what)
		_probe(what, 1.0)
		_probe(what, 1.0, true)
		get_tree().quit()
		return
	var sum := {}
	var times := [[], [], []]
	for i in tries:
		var r := _once(what, a.has("--grabs"))
		sum[r.how] = int(sum.get(r.how, 0)) + 1
		if r.has("got"):
			times[0].append(r.got)
		if r.has("done"):
			times[1].append(r.done)
			times[2].append(r.beside)
		print("AB  %2d: %s%s%s" % [i + 1, r.how, "  on the hook after %.0f s" % r.got if r.has("got") else "", "  dropped after %.0f s, %.0f m beside the tank, the tank is %s" % [r.done, r.beside, r.tank] if r.has("done") else ""])
		await get_tree().process_frame
	print("AB ==== it struck buildings or trees %d times" % struck)
	print("AB ==== HELI %d, %s: %s" % [int(Snd.opt.heli), what, str(sum)])
	print("AB ==== middle: hook after %s s, dropped after %s s, %s m beside it" % [_mid(times[0]), _mid(times[1]), _mid(times[2])])
	get_tree().quit()


func _mid(l: Array) -> String:
	if l.is_empty():
		return "-"
	l.sort()
	return "%.0f" % l[l.size() / 2]


## A level place far from everything.
func _plain(from: Vector3) -> Vector3:
	for n in 6000:
		var o := from + Vector3(200.0 + n * 0.6, 0, 0).rotated(Vector3.UP, n * 2.39996 + rng.randf())
		if s._open_land(o, 20.0) and not g.on_strip(o):
			return Vector3(o.x, World.floor_y(o.x, o.z), o.z)
	return from


func _once(what: String, grabs: bool) -> Dictionary:
	g.state = "fly"
	g.step_t = -99999.0
	g.jets = 3
	for f in g.foes.duplicate():
		if not real:
			g.drop(f)
	for f: Dictionary in s.loose.duplicate():
		s.loose.erase(f)
	s.held = null
	s.men.clear()
	s.next_s = 99999.0
	s.again()
	s.just = null
	var from := g.field + Vector3(rng.randf_range(-900, 900), 0, rng.randf_range(-900, 900))
	var it: Foe
	if what == "boulder":
		var lie: Array = s.rocks.filter(func(w: Array) -> bool: return w[0] != null and is_instance_valid(w[0]))
		it = (lie[rng.randi() % lie.size()] as Array)[0]
	else:
		it = g.spawn(what, _plain(from), Vector3.FORWARD)
		if it.kind == "site":
			it.settle()
		else:
			it.halt = 9999.0
	var place := it.position
	var way := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
	var tank := g.spawn("panzer", _plain(place + way.rotated(Vector3.UP, rng.randf_range(-0.6, 0.6)) * 600.0), Vector3.FORWARD)
	tank.halt = 9999.0
	tank.ducks = 9999.0
	it.ducks = 9999.0
	p.position = place - way * 320.0
	p.position.y = maxf(maxf(World.solid_y(p.position.x, p.position.z), place.y) + 45.0, _least(p.position, way, 320.0) + 25.0)
	p.wheels = false
	p.vel = way * 18.0
	p.speed = 18.0
	p.rates = Vector3.ZERO
	p.face(way)
	q.ready_in_the_air()
	g.aim.tail_at = -9.0
	g.hull = g.plane.hull
	g.safe = 0.0
	past.clear()
	tm = 0.0
	held_was = null
	pressed_at = -99.0
	hold(false)
	var out := {}
	var phase := "come"
	var why := ""
	var up_to := 0.0
	var let := -1.0
	var it_hp := it.hp
	var hurt_n := 0
	while tm < 150.0:
		var goal := place
		var high := 0.0
		match phase:
			"come":
				if is_instance_valid(it):
					goal = it.position
				var top := goal.y + (it.foot.end.y if is_instance_valid(it) else 3.0)
				var flat := Vector2(goal.x - p.position.x, goal.z - p.position.z).length()
				high = top + 17.0 + float(s.GRIP) + (1.2 if flat < 7.0 else (12.0 if not brisk else 40.0)) - (6.0 if brisk and flat < 7.0 else 0.0)
				if flat < 60.0 and not s.down and s.held == null:
					_press("flap_up")
				if grabs and s.down and s.held == null and flat < 6.0 and s.at.y - top < float(s.GRIP) + 5.0:
					_press("fire")
				if s.held != null:
					out["got"] = tm
					phase = "up" if not rough else "go"
					up_to = p.position.y + 25.0
					if grabs:
						_press("fire")
			"up":
				goal = Vector3(place.x, 0, place.z) + way * 30.0
				high = up_to + 4.0
				if p.position.y > up_to or tm - float(out.got) > 14.0:
					phase = "go"
					if s.down:
						_press("flap_up")
			"go":
				goal = tank.position
				high = maxf(p.position.y - p.low + 32.0, tank.position.y + 30.0) if rough else maxf(tank.position.y + 60.0, _least(p.position, p.vel.normalized(), 420.0) + 50.0)
				if (s.lands_on == tank if ring else Vector2(goal.x - p.position.x, goal.z - p.position.z).length() < 5.0 and p.vel.length() < 9.0) and let < 0.0:
					_press("fire")
					let = tm
		if free and phase == "come" and s.down:       # hands off: the crane's computer does it
			t.l = Vector2.ZERO
			t.r = Vector2.ZERO
		else:
			_fly_to(goal, high, 26.0 if phase == "go" else 20.0)
		var had: Foe = s.held
		if phase == "come" and is_instance_valid(it) and it.type != "boulder" and it.hp < it_hp:
			hurt_n += 1
			it_hp = it.hp
			if not it.alive():
				out["how"] = "SHOT TO PIECES BY HIS OWN GUNNER (%d rounds of ours in the air)" % mini(g.shots.filter(func(w: Shot) -> bool: return w.mine).size(), 1)
				break
		if had:
			last_v = s.v
			last_low = s.at.y - s._tall() - s._floor(s.at, s.at.y - s._tall())
		tick2()
		if had and s.held == null and g.state == "fly":
			var tilt: float = rad_to_deg(acos(clampf(had.att.y.y, -1.0, 1.0))) if is_instance_valid(had) else 0.0
			why = "%s at %.1f m/s down, %.1f m/s in all, %.1f m over the ground, tilted %.0f" % ["trigger" if g.used.has("kit_hornbill_ring") and tm - pressed_at < 0.3 else "by itself", -last_v.y, last_v.length(), last_low, tilt]
			if log_on:
				print("AB      %.1f s, phase %s: let go, %s" % [tm, phase, why])
			if phase != "go" or let < 0.0:
				for k in 500:                         # does it burst, or stand there?
					tick2()
					if s.loose.is_empty():
						break
				out["how"] = "LOST: %s, %s" % ["burst" if not is_instance_valid(had) or not had.alive() or had.gone else "stands again", "trigger" if "trigger" in why else "by itself"]
				print("AB      %s" % why)
				break
		if g.state != "fly":
			out["how"] = "CRASHED (%s) in phase %s" % [str(g.hurt_by), phase]
			for k in 1500:
				tick2()
				if g.state == "fly":
					break
				g.safe = 0.0
			break
		if let >= 0.0 and s.loose.is_empty() and s.held == null:
			out["done"] = tm
			out["beside"] = Vector2(p.position.x - tank.position.x, p.position.z - tank.position.z).length()
			for k in 60:
				tick2()
			out["tank"] = "gone" if not is_instance_valid(tank) or not tank.alive() else "still there"
			out["how"] = "DROPPED"
			break
	if not out.has("how") and log_on:
		print("AB      claw's tip %s from its middle, may lift %s (side %d, fled %s, alive %s, let go %.1f), shut %s, its type %s, mode %s, %.1f m tall" % [s.at + Vector3.DOWN * float(s.GRIP) - it.position, s.may_lift(it), it.side, it.fled, it.alive(), s.just_t, it.shut, it.type, it.mode, it.foot.end.y])
	if not out.has("how"):
		out["how"] = "NOT IN 150 S (%s)" % phase
	return out


func _least(from: Vector3, way: Vector3, far: float) -> float:
	var y := 0.0
	for i in 12:
		var o := from + way * far * i / 11.0
		y = maxf(y, World.solid_y(o.x, o.z))
	return y


func tick2() -> void:
	tm += DT
	if real:
		g.hull = g.plane.hull
	m._process(DT)
	if s.hit_t.has(0) and not struck_was:
		struck += 1
		if s.held:
			var o := g.town.inside(s.at + Vector3.DOWN * (float(s.GRIP) + float(s.held_y) * 0.5) + s.v.normalized() * 2.0)
			print("AB      %.1f s: %s meets %s, %.0f m/s" % [tm, s.held.type, o.kind if o else "something", s.v.length()])
	struck_was = s.hit_t.has(0)
	if log_on:
		log_t -= DT
		if log_t <= 0.0:
			log_t = 1.0
			print("AB      %5.1f s  %4.0f m up, %4.1f m/s, sinks %4.1f, nose %3.0f lean %3.0f, claw %4.1f m %s %s" % [tm, p.position.y - World.floor_y(p.position.x, p.position.z), Vector2(p.vel.x, p.vel.z).length(), -p.vel.y, nose(), lean(), s.long, "down" if s.down else "up", s.held.type if s.held else ""])


## (Straight to the crane: many moments of the game pass within one picture here, and a button that has just been pressed would count in all of them.)
func _press(a: String) -> void:
	if tm - pressed_at > 1.2:
		pressed_at = tm
		if a == "fire":
			g.used.erase("kit_hornbill_ring")
			s._let_go()
		else:
			s.trick(false)


## A pilot's thumbs: where he wants to be -> how fast -> how it should lie -> the sticks. All of it by what he saw a moment ago.
func _fly_to(goal: Vector3, high: float, most: float) -> void:
	past.append([tm, p.position, p.vel, p.att, p.rates])
	while past.size() > 2 and float(past[1][0]) < tm - LATE:
		past.pop_front()
	shaky_t -= DT
	if shaky_t <= 0.0:
		shaky_t = rng.randf_range(0.5, 1.2)
		var far := goal.distance_to(p.position)
		shaky = Vector3(rng.randfn(0, 1), rng.randfn(0, 1) * 0.6, rng.randfn(0, 1)) * clampf(far * 0.05, 1.2, 8.0)
		tremble = Vector2(rng.randfn(0, 0.05), rng.randfn(0, 0.05))
	var at: Vector3 = past[0][1]
	var v: Vector3 = past[0][2]
	var att: Basis = past[0][3]
	var to := goal + shaky - at
	var flat := Vector3(to.x, 0, to.z)
	var f := Vector3(-att.z.x, 0, -att.z.z).normalized()
	var r := f.cross(Vector3.UP)
	var want := flat * 0.30
	want = want.limit_length(most)
	var turn := 0.0
	if flat.length() > 45.0:                          # nose to it first
		turn = f.signed_angle_to(flat.normalized(), Vector3.UP)
		want *= clampf(1.2 - absf(turn), 0.15, 1.0)
	var pull := (want - Vector3(v.x, 0, v.z)) * 0.55
	var nose_to := -clampf(pull.dot(f) / 9.8, -0.28, 0.28)
	var lean_to := clampf(pull.dot(r) / 9.8, -0.28, 0.28)
	var now_n := asin(clampf(-att.z.y, -1.0, 1.0))
	var now_l := -atan2(att.x.y, att.y.y)
	var rn: float = (past[0][4] as Vector3).x
	var rl: float = -(past[0][4] as Vector3).z
	var sy: float
	var sx: float
	if int(Snd.opt.heli) == 1:                        # the stick is an angle
		sy = nose_to / deg_to_rad(30.0)
		sx = lean_to / deg_to_rad(45.0)
	else:                                             # ... or how fast it turns
		sy = ((nose_to - now_n) * 2.4 - rn * 0.5) / deg_to_rad(q.nose)
		sx = ((lean_to - now_l) * 2.4 - rl * 0.5) / deg_to_rad(q.lean)
	var lift_to := clampf((high + shaky.y * 0.5 - at.y) * (0.45 if not brisk else 1.1), -7.0 if not brisk else -14.0, 7.0 if not brisk else 12.0)
	var lever := clampf((lift_to - v.y) * (0.22 if not brisk else 0.5), -1.0, 1.0)
	t.r = Vector2(_thumb(sx, 1.7) + tremble.x * 0.6, -_thumb(sy, 1.7) + tremble.y * 0.6)      # (pushed ahead: nose down)
	t.l = Vector2(_thumb(clampf(-turn * 0.9, -1.0, 1.0), 1.7), _thumb(lever, 1.3))
	t.l = t.l.limit_length(1.0)
	t.r = t.r.limit_length(1.0)


## How far he has to push for that much (he knows his sticks: main.gd, apart).
func _thumb(x: float, bend: float) -> float:
	x = clampf(x, -1.0, 1.0)
	return 0.0 if absf(x) < 0.03 else signf(x) * (0.06 + 0.90 * pow(absf(x), 1.0 / bend))


## One moment of it, over and over: the claw is down and he comes down on the thing so fast, and across it so fast. What is left of it?
func _probe(what: String, slow := 0.0, pulls := false) -> void:
	print("AB  ---- he pulls up %.1f s after it is on the hook%s" % [slow, ", and pulls the trigger to grab it" if pulls else ""])
	for down: float in ([0.0, 4.0, 8.0, 10.0, 12.0, 15.0] if not log_on else [12.0]):
		var row := []
		for on: float in ([0.0, 6.0, 12.0, 20.0] if not log_on else [0.0]):
			for f in g.foes.duplicate():
				g.drop(f)
			s.held = null
			s.loose.clear()
			s.just = null
			s.next_s = 99999.0
			var at := _plain(g.field)
			var it: Foe
			if what == "boulder":
				var lie: Array = s.rocks.filter(func(w: Array) -> bool: return w[0] != null and is_instance_valid(w[0]))
				for i in 3000:                        # (the last one has burst: in a while there is another)
					if not lie.is_empty():
						break
					p.position = at + Vector3.UP * 300.0
					p.vel = Vector3.ZERO
					g.state = "fly"
					m._process(DT)
					lie = s.rocks.filter(func(w: Array) -> bool: return w[0] != null and is_instance_valid(w[0]))
				it = (lie[0] as Array)[0]
				it.shut = false
				it.mode = ""
				it.position = Vector3(at.x, World.floor_y(at.x, at.z), at.z)
				it.att = Basis.IDENTITY
				it.frame = it.att
				it.settle()
				it.position.y -= 0.5              # (as the kit lays it there)
			else:
				it = g.spawn(what, at, Vector3.FORWARD)
				if it.kind == "site":
					it.settle()
				else:
					it.halt = 9999.0
			g.state = "fly"
			g.hull = g.plane.hull
			p.wheels = false
			p.position = it.position + Vector3.UP * (it.foot.end.y + 17.0 + float(s.GRIP) + 5.5 + down * 0.6) - Vector3.FORWARD * on * 0.6
			p.rates = Vector3.ZERO
			p.face(Vector3.FORWARD)
			q.ready_in_the_air()
			p.vel = Vector3.FORWARD * on + Vector3.DOWN * down
			s.again()
			s.down = true
			s.long = 17.0
			t.r = Vector2.ZERO
			t.l = Vector2(0, -1.0 if down > 0.0 else 0.0)
			var got := ""
			var said := "not taken"
			var n_log := 0
			var got_at := -1
			for i in 540:
				if log_on and s.held != null and n_log < 60:
					n_log += 1
					if n_log % 3 == 1:
						print("AB      %3d: load falls %5.1f m/s, its foot %5.2f m over the ground, cable %4.1f of %4.1f m, crane sinks %5.1f, %.0f m up" % [n_log, -s.v.y, s.at.y - s._tall() - s._floor(s.at, s.at.y - s._tall()), s.at.distance_to(s.anchor()), s.long, -p.vel.y, p.low])
				if s.held != null and got == "":
					got = "taken at %.0f" % -s.v.y
					said = "whole"
					got_at = i
				if got_at >= 0 and i == got_at + roundi(slow / DT):
					t.l = Vector2(0, 0.8)             # (and up again)
				if got_at >= 0 and i == got_at + roundi(0.4 / DT) and pulls:
					s._let_go()
				m._process(DT)
				if got != "" and s.held == null:
					said = "let go"
				if not is_instance_valid(it) or it.gone or not it.alive():
					said = "BURST" if it.gone or is_instance_valid(it) and it.type == "boulder" else "GONE %.1f s, hp %d" % [i * DT, int(it.hp) if is_instance_valid(it) else -1]
					break
				if g.state != "fly":
					said += ", CRASHED"
					break
			row.append("%s %s" % [got, said])
		print("AB  %s, down with %2.0f m/s, across with 0 / 6 / 12 / 20:   %s" % [what, down, "  |  ".join(row)])
