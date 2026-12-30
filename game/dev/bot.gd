extends RefCounted
## Test pilot (--bot): flies a sortie by itself, takes pictures, prints what happened. Never part of a player's game.
##   --sortie N (0-12 air campaign, 13-33 the war (30 = the X-1B, 31 = the big rocket, 32 = the battleship, 33 = the small shuttle), 34 free fire, -1 endless; or its id: --sortie dam)  --place 0-3 (free fire: which town)  --kind iron|cluster|fire|deep|smart|giant  --bombcam  --camonly  --view chase|cockpit|top|sight|cycle  --shots DIR,EVERY_S
##   --climb 62 (the X-1B: how steep)  --seat 1 (into a gunner's seat)  --waves N (free fire: goes home after so many)  --fast N  --secs S  --lose  --god  --stick (assisted)  --easy  --full (full real); without one of those three it flies by the circle (AIM)  --tv (the gunship's picture in colour)
##   the island war: --isle airstrip,blind,0.5 (which place, which order, how strong it is; after that "f" = a factory, "h" = their headquarters, "x" = the runway is broken, or a number = so many ships come)
##   --sky storm | fog | clear, --with night, --dark (they come at night), --watch (to defend: no planes, and he only looks on, on the runway (beach) or at a flak gun (guns): what the coast guns' crews do alone)
##   at the guns: --shellcam (goes with every shell), --glass 2 (which step of the zoom; --posts coast:2:3 = two of level 3)
##   --war 5 (a whole war with this seed, order after order; --no 2: the second war; --hurry: skips the landings)  --walk (doesn't skip the way there)

var m: Main
var rotors: RefCounted = preload("res://dev/bot_rotors.gd").new(self)      # ... in a helicopter
var thief: RefCounted = preload("res://dev/bot_magpie.gd").new(self)      # ... in MAGPIE
var shuttle: RefCounted = preload("res://dev/bot_shuttle.gd").new(self)    # ... in the small shuttle
var trick: RefCounted = preload("res://dev/bot_dives.gd").new(self)      # ... in KITE and SWALLOW
var wing: RefCounted = preload("res://dev/bot_wing.gd").new(self)          # ... and leading others: GOSHAWK, OWL
var boats: RefCounted = preload("res://dev/bot_boats.gd").new(self)        # ... with torpedoes, and in a flying boat
var own: RefCounted               # ... and in a plane that is flown in a way of its own, or used for something else: bot_NAME.gd, if there is one
var started := false
var clock := 0.0
var last_shot := -99.0
var n := 0
var o := {}
var state := ""
var fast := 1
var frames := 0
var gpu := 0.0
var worst := 0.0
var cpu := 0.0
var cpu_top := 0.0
var view_t := 0.0
var step_was := -1
var ended := false
var end_t := 0.0
var dodge := 0.0
var out := 0.0
var away := 0.0
var diving := false
var dive_t := 0.0
var home := false
var empty := false                # it has said that the bombs are gone
var lane := 0.0
var final := false
var watch := 0.0
var swap_t := 0.0
var want_push := 0.0
var want_brake := false
var want_speed := 0.0
var flap_t := 0.0
var heading := Vector3.FORWARD
var shell_t := 0.0
var behind_t := 0.0                # so long a hill has stood before POTOO's sight
var hurt_t := 0.0
var block_t := 0.0
var idle_t := 0.0                  # so long nobody has been near enough for its guns
var hull_was := 0.0
var prey: Foe
var block: Town.Block
var stick_t := 0.0
var war: Isles
var counted: Game                 # the mission of the war whose result has been read


func _init(main: Main) -> void:
	m = main
	var a := Main.args
	for i in a.size():
		if a[i].begins_with("--"):
			o[a[i].substr(2)] = a[i + 1] if i + 1 < a.size() and not a[i + 1].begins_with("--") else "1"
	fast = int(o.get("fast", "1"))
	Snd.opt.steer = 0 if o.has("easy") else (2 if o.has("full") else (1 if o.has("stick") else 3))
	m.save.plane = o.get("plane", "merlin")
	if o.has("lane"):                                 # --lane blue|ice|rain  --deck cruiser,boats ...  --today 1 (which of its three skies)
		SeaFight.draw(o.lane)
		if o.has("today"):
			SeaFight.plan.sky = SeaFight.LANES[o.lane].sky[int(o.today)]
		if o.has("deck"):
			SeaFight.plan.deck = Array((o.deck as String).split(","))
	seed(int(o.get("seed", "7")))
	Sorties.place = int(o.get("place", str(Sorties.place)))
	for i in Sorties.LIST.size():
		if o.get("sortie", "") == Sorties.LIST[i].id:
			o.sortie = str(i)
	if ResourceLoader.exists("res://dev/bot_%s.gd" % m.save.plane) and not o.has("lose"):
		own = (load("res://dev/bot_%s.gd" % m.save.plane) as GDScript).new(self)
	var given: Array = Sorties.LIST[int(o.sortie)].get("only", []) if o.has("sortie") and int(o.sortie) >= 0 else []
	if not given.is_empty() and not m.save.plane in given:      # (what only one plane is made for can't be flown with another: the rocket's sortie even crashes)
		m.save.plane = given[0]
	if o.has("isle"):
		_one_isle((o.isle as String).replace("+", " ").split(","))
	elif o.has("war"):
		war = Isles.fresh(int(o.get("no", "1")), int(o.war))
		_next_order()
	if o.has("vol"):
		var v: PackedStringArray = (o.vol as String).split(",")
		Snd.opt.music = int(v[0])
		Snd.opt.sound = int(v[1])
		Snd.opt.voice = int(v[2])
		Snd.volumes()
	RenderingServer.viewport_set_measure_render_time(m.sv.get_viewport_rid(), true)


## One order against one island, however it lies in the war.
func _one_isle(a: PackedStringArray) -> void:
	war = Isles.fresh(1, int(o.get("seed", "7")))
	var at := 1
	for i in Isles.MANY:
		if war.d.isles[i].site == a[0]:
			at = i
	var q: Dictionary = war.d.isles[at]
	var hold: bool = a[1] in ["sea", "beach", "guns", "drill", "escort", "intercept"] + Supply.CARRIES + ["bring", "move"]
	q.merge({"site": a[0], "own": 0 if hold else 1, "guns": float(a[2]) if a.size() > 2 else 0.5, "works": 1 if a.has("f") else 0, "head": a.has("h"), "strip": 0.0 if a.has("x") else 1.0}, true)
	if hold:                                          # what command would have built with so much time, or what --posts flak:4,coast:2,power:1 says
		q["posts"] = []
		if o.has("posts"):
			for s: String in (o.posts as String).split(","):
				for n in int(s.get_slice(":", 1)):
					q.posts.append([s.get_slice(":", 0), 0, 0] + ([int(s.get_slice(":", 2))] if s.get_slice_count(":") > 2 else []))
		else:
			for k in Supply.WANTS:
				if Supply.strength(war, at) >= float(q.guns):
					break
				q.posts.append([k, 0, 0])
		q.guns = Supply.strength(war, at)
		q.fuel = 9
	if a[1] == "bring":                               # nobody of ours beside it, and eight crates at Haven
		war.d.links = war.d.links.filter(func(l: Array) -> bool: return not (0 in l and at in l))
		q.crates = 0
		war.d.isles[0].crates = 8
	if o.has("gives"):
		q["gives"] = o.gives
	if a[1] in ["escort", "hunt"]:                    # to or from an island beside it that is on the same side
		var k: int = war.beside(at)[0]
		if k == 0 and war.beside(at).size() > 1:
			k = war.beside(at)[1]
		war.d.isles[k].own = q.own
		q.route = k if hold else -1
		q.crates = 9
	if o.has("seen"):
		war.d.sky_ours = 2
	if o.has("theirs"):                               # --theirs: their satellite is up there (for the order "shuttle")
		war.d.sky_theirs = 2
	war.d.raid_in = 1
	war.d.raid = at if a[1] in ["sea", "beach", "guns"] else -1
	war.d.force = int(a[3]) if a.size() > 3 and a[3].is_valid_int() else 3
	if at != 0 and war.base_for(at) < 0:
		war.d.links.append([0, at])
	if a[0] == Isles.HOME and not hold:               # (somebody else's island has to be ours then)
		war.d.isles[war.beside(at)[0]].own = 0
	if o.has("sky"):                                  # --sky storm (or fog, clear); --dark: they come at night
		while war.sky(at) != o.sky:
			war.d.day = int(war.d.day) + 1
	war.d.dark = o.has("dark")
	_fly_order({"at": at, "plan": a[1], "with": Array((o.get("with", "") as String).split(",", false)), "auk": o.has("auk")})      # --auk: the escort is the battleship


func _next_order() -> void:
	var rules: GDScript = load("res://dev/look_isles.gd")
	if o.has("all"):                                  # --all: he builds himself, launches rockets, sits at guns, asks for support
		rules._build(war, {"built": 0, "better": 0})
	_fly_order(rules.choose_all(war) if o.has("all") else rules.choose(war))


func _fly_order(order: Dictionary) -> void:
	m.isles = war
	Orders.give(war, order)
	o.sortie = str(Sorties.ISLE)
	m.save.plane = o.get("plane", Orders.data.get("best", "merlin"))
	print("AB ORDER day %d %s %s guns %.2f from %s with %s, ours %d, raid %s" % [int(war.d.day), order.plan, war.title(int(order.at)), war.d.isles[int(order.at)].guns, Sorties.home_name(Orders.data.home), m.save.plane, war.count(0), war.title(int(war.d.raid)) if int(war.d.raid) >= 0 else "none"])


## One mission of a whole war is over: the rules have their turn, then the next one.
func _war_goes_on(r: Dictionary) -> void:
	print("AB ISLE %s %s %d s, kills %d, jets lost %d, %s" % ["WON" if r.won else "LOST", r.grade, int(r.time), int(r.kills), int(r.jets_lost), r.isle])
	for l: Array in r.news:                           # (Main has asked the rules already)
		print("AB NEWS %s: %s" % [l[1], l[0]])
	if war.over():
		print("AB WAR %s after %d days, %d flights, taken %d lost %d held %d" % [war.d.over, int(war.d.day), int(war.d.flown), int(war.d.taken), int(war.d.lost), int(war.d.held)])
		ended = true
		return
	_next_order()
	started = false


func pace(dt: float) -> float:
	return 1.0 / 60.0 if fast > 1 or o.has("shots") else dt


func times() -> int:
	return fast


func right_stick() -> Vector2:
	return Vector2.ZERO


func left_stick() -> Vector2:
	return Vector2.ZERO


## Everything he steers by goes through here: with the circle that is where it has to lie, otherwise it becomes the stick (_raw).
func _to(g: Game, dir: Vector3, sharp := 2.4) -> void:
	if g.plane.has("boat"):
		dir = boats.gentle(g, dir)
	heading = dir.normalized()
	g.player.aim_at(dir, sharp)


## Moves a sight like a mouse does, no faster than a hand can.
func _mouse(g: Game, now_yaw: float, now_pitch: float, want: Vector3, fine: float, quick := 0.16) -> void:
	var y := wrapf(now_yaw - atan2(-want.x, -want.z), -PI, PI)
	var p := asin(clampf(want.normalized().y, -1.0, 1.0)) - now_pitch
	g.pad.aim_mouse = Vector2(clampf(y, -quick, quick), clampf(p, -quick, quick)) / fine / fast      # (each picture counts for so many moments)


func play(g: Game, dt: float) -> void:
	want_push = 0.0
	want_brake = false
	_play(g, dt)
	if started and g.state == "fly" and not g.strike.watching and not g.seats.gunning() and not g.player.rocket and not g.player.rotor and not rotors.tilts and not (own and own.throttles):
		_give(g, dt * fast)


## Works the throttle and the flaps the way a person would.
func _give(g: Game, dt: float) -> void:
	var me := g.player
	var p := g.pad
	p.brake = want_brake
	if Snd.easy():
		p.more = want_push if not me.pods else maxf(want_push, 0.7)      # (OSPREY: let go means stop)
		return
	var to := 1.1 if want_push > 0.6 else (1.0 if want_push > 0.0 else 0.0)
	if want_push <= 0.0 and not me.wheels:            # hold a speed
		var hold := want_speed if want_speed > 0.0 else float(me.cruise)
		to = clampf(me.lever_for(hold) + (hold - me.speed) * 0.02 + me.vel.y / maxf(me.speed, 1.0) * 1.2, 0.0, 1.0)
	want_speed = 0.0
	if not me.burner:
		to = minf(to, 1.0)
	p.more = clampf((to - me.lever) * 9.0, 0.0, 1.0)
	p.less = 1.0 if me.lever > to + 0.04 else 0.0
	flap_t -= dt
	if me.jump or flap_t > 0.0 or g.hands.flaps_gone:
		return
	var limits: Array = g.plane.flaps
	var step := 0
	if g.landing or home:
		step = 3 if me.gear_out and me.ias * 3.6 < float(limits[2]) * 0.93 else (2 if me.ias * 3.6 < float(limits[1]) * 0.9 and me.gear_out else 0)
	elif me.wheels or me.air_t < 3.5:
		step = 2
	elif int(limits[0]) > 0 and me.gee > 5.0 and me.ias * 3.6 < float(limits[0]) * 0.85 and me.hold_now < me.gmax * 0.9:
		step = 1
	elif me.notch == 1 and me.ias * 3.6 < float(limits[0]) * 0.9 and me.gee > 3.0:
		step = 1
	if step != me.notch:
		p.flaps = signi(step - me.notch)
		flap_t = 0.5
	if me.gear_out and not me.stays and not me.wheels and me.air_t > 2.5 and not g.landing and not home:       # in full real nobody else pulls them up
		p.gear = true
		flap_t = 0.5


## --watch: he stays on the runway, no planes come, and it ends when every ship is ashore or sunk.
func _only_looks_on(g: Game, dt: float) -> bool:
	if g.beach.on != "invasion" or g.seats.at != "pilot" or g.state != "fly":
		return false
	g.beach.due.clear()
	if g.beach.fate.count("") == 0:
		print("AB WATCH %d of %d ashore after %d s" % [g.beach.fate.count("ashore"), g.beach.fate.size(), g.clock])
		m.get_tree().quit()
	clock += dt * fast
	return true


func _play(g: Game, dt: float) -> void:
	if not started:
		started = true
		if o.has("sortie"):
			m.fly(int(o.sortie))
		return
	if g.state == "demo" or o.has("watch") and _only_looks_on(g, dt):
		return
	clock += dt * fast
	if g.step_i != step_was:
		step_was = g.step_i
		if g.step_i < g.steps.size():
			print("AB %6.1f step %d %s hull %d jets %d foes %d" % [g.clock, g.step_i, str(g.steps[g.step_i]).left(90), int(g.hull), g.jets, g.hostiles()])
	if g.state != state:
		state = g.state
		print("AB %6.1f state %s" % [g.clock, state])
		if state == "crash":
			var at := g.wreck
			print("AB        at %d east, %d south of the runway, %d m up, the ground there %d, %d m/s, sinking %.1f, wheels %.1f" % [int(at.x - g.field.x), int(at.z - g.field.z), int(g.player.position.y - g.field.y), int(World.solid_y(at.x, at.z) - g.field.y), int(g.player.speed), -g.player.vel.y, g.player.gear])
	if o.has("log") and g.siege.on and int(clock / 20.0) != int((clock - dt * fast) / 20.0):
		print("AB  siege t%4d %s wave %d: %s | %s" % [int(clock), g.siege.state, g.siege.wave, g.siege.who(), g.foes.filter(func(f: Foe) -> bool: return f.tag == "siege").slice(0, 3).map(func(f: Foe) -> String: return "%s %d,%d,%d hp%d" % [f.type, int(f.position.x - g.middle.x), int(f.position.y), int(f.position.z - g.middle.z), int(f.hp)])])
	if o.has("god"):
		g.hull = 100.0
	var p := g.pad
	for k: String in p:
		match typeof(p[k]):
			TYPE_BOOL: p[k] = false
			TYPE_INT: p[k] = 0
			TYPE_FLOAT: p[k] = 0.0
			TYPE_VECTOR2: p[k] = Vector2.ZERO
			TYPE_VECTOR3: p[k] = Vector3.ZERO
	if g.ship.on and _at_sea(g, dt * fast):
		return
	view_t += dt * fast
	if o.has("head"):                                 # --head 0.4,0.1: look that way
		var hd: PackedStringArray = (o.head as String).split(",")
		p.head = Vector2(float(hd[0]), float(hd[1]))
	var want_view: String = o.get("view", "chase")
	if want_view == "cycle":
		if view_t > 9.0:
			view_t = 0.0
			p.view = true
	elif g.view != want_view and g.state == "fly" and g.view_t >= 1.0 and not (want_view == "sight" and (g.landing or home or not "sight" in g.views())):
		p.view = true
	if g.state == "fly" and g.player.rotor:
		if own == null or not own.play(g, dt * fast):
			rotors.play(g, dt * fast)
	elif g.state == "fly" and own and own.play(g, dt * fast):
		pass
	elif g.state == "fly" and not wing.play(g, dt * fast) and not rotors.tilting(g, dt * fast):
		_fly_it(g, dt)
		if g.plane.id == "magpie":
			thief.play(g, dt * fast)
		if g.player.pods and not g.seats.gunning():       # (its trigger is a word to the gunners)
			p.fire = false


func _fly_it(g: Game, dt: float) -> void:
	var p := g.pad
	if g.plane.has("fish") and boats.flies(g, dt * fast):
		return
	if g.player.wheels and not g.landing and not home:
		want_push = 1.0 if g.state_t > 1.0 else 0.0
		p.steer = Vector2(0, 0.6 if g.player.speed > 64.0 else 0.0)
		return
	if o.has("land") and g.player.air_t > 5.0 and not g.player.wheels and lane == 0.0 and not home:
		home = true
	if home and not o.has("land") and not g.player.wheels and g.bombs >= Planes.bombs(g.plane):      # a new jet came with new bombs
		home = false
	if o.has("at") and not shuttle.jumped and g.plane.has("shuttle"):
		shuttle._jump(g)
	if g.state == "fly" and g.trident.has():
		_trident(g, dt * fast)
		return
	if g.state == "fly" and g.plane.has("shuttle"):
		shuttle.play(g, dt * fast)
		return
	if g.state == "fly" and g.player.rocket:
		_space(g, dt * fast)
		return
	if g.landing and g.data.has("isle") and (g.step_t > 240.0 or o.has("hurry") and not g.player.wheels):       # (it has gone round often enough)
		p.look = fmod(g.step_t, 5.0) > 2.0            # (letting go now and then: right after a drop the same button is the bomb camera)
	elif g.state == "fly" and (g.landing or home):
		_land(g, dt * fast)
	if g.state != "fly" or g.landing or home or o.has("lose"):
		return
	if g.seats.at in ["guns", "post"]:
		_gunner(g, dt * fast)
		return
	if g.seats.dome():
		_tail(g)
		return
	if o.has("seat") and g.plane.has("seats") and not g.plane.has("gunship") and g.player.air_t > 6.0 and g.seats.since > 3.0 and not g.player.wheels:      # --seat top: into that one
		p.seat = true
		return
	if _to_the_guns(g):
		return
	if g.goal_of == "raze":
		_raze(g, dt * fast)
		return
	if o.has("up"):                                   # --up 20000: as fast and as high as it goes
		var want_h := float(o.up)
		want_push = 1.0
		var low := g.player.position.y < 900.0
		var y := 0.0 if g.player.mach < 0.93 and not low else (0.75 if g.player.position.y < want_h - 1500.0 else clampf((want_h - g.player.position.y) * 0.0004 - g.player.vel.y * 0.002, -0.3, 0.3))
		if low:
			y = 0.2
		_to(g, Vector3(g.player.ahead().x, 0, g.player.ahead().z).normalized() + Vector3.UP * y, 2.0)
		_raw(g)
		return
	if o.has("dive"):                                 # --dive: straight into the ground
		_to(g, Vector3(g.player.ahead().x, -0.5, g.player.ahead().z), 2.0)
		_raw(g)
		return
	if g.goal_of == "trip":                           # on the way to an island: skip it
		p.look = not o.has("walk") and g.player.air_t > 4.0
		_to(g, Vector3(g.middle.x - g.player.position.x, 0, g.middle.z - g.player.position.z).normalized() + Vector3.UP * clampf((700.0 - g.player.position.y) / 900.0, -0.2, 0.3), 1.6)
		_hands(g)
		want_push = 1.0
		return
	# pick somebody and go after them
	var who: Foe = null
	var far := 1e9
	for f in g.foes:
		if f.side == 1 and f.alive() and not f.shut and f.kind != "boss" and not (f.type == "marcher" and not f.meant(g.goal_of)):
			var d := f.position.distance_to(g.player.position)
			if f.meant(g.goal_of):
				d *= 0.45
			if f == g.mark:
				d *= 0.7
			if (g.plane.has("tail_gun") or g.player.gmax < 6.5) and f.kind == "air":      # (nobody dogfights in a bomber if there is something else to do)
				d += 6000.0
			if f.kind in Foe.GROUND and f.type != g.goal_of and g.goal_of != "":
				d += 1500.0
			if f.type == "lev_gun":
				d *= 1.3
			if d < far:
				far = d
				who = f
	var me := g.player
	if o.has("bombcam") and not g.strike.drops.is_empty() and g.strike.drops.back().kind != "bomblet" and g.strike.drops.back().age > 1.2 and not g.strike.watching:
		watch = 14.0
	if watch > 0.0:                                   # look at what it does, hands off
		watch -= dt * fast
		p.look = g.strike.drops.size() > 0 or g.strike.hit_age < 5.0
		if not p.look:
			watch = 0.0
		return
	if trick.flips_now(g, dt * fast) or not o.has("nobombs") and trick.dives(g, who, dt * fast):
		return
	var bombs_for: bool = who != null and (who.kind == "site" or who.type in ["dock", "lander_x", "strider", "colossus", "lorry", "tanker", "crawler", "panzer", "gun_truck"] or (who.type == "gunboat" and g.plane.gun.has("none")) or (who.type == "marcher" and g.siege.on))
	if who and who.type == "mast":
		bombs_for = g.data.has("isle") and g.bombs > 0
	if bombs_for and not o.has("nobombs") and not (who.kind == "bot" and (g.bombs <= 0 or g.data.has("low"))):      # (down in the canyon: with the gun)
		var drops := g.bombs - int(g.load_now.get("fish", 0))      # (a torpedo is no bomb: bot_boats.gd)
		if drops <= 0 and who.t.has("armor") and not g.plenty:
			if not empty:                             # (said once, not in every picture: a plane without bombs of its own never gets there)
				print("AB %6.1f out of bombs, going home" % g.clock)
			empty = true
			home = true
		elif drops > 0:
			if g.siege.on and not g.big_plane():
				_dive(g, who, dt * fast)
			else:
				_bomb(g, who, dt * fast)
			return
	if g.arm == "bomb":
		p.swap = true
	if who and (who.kind == "bot" or who.type == "mast") and g.data.has("low"):
		_strafe(g, who, dt * fast)
		return
	if who == null and g.beach.on != "":              # nobody there yet: round and round over the ships
		var at := g.beach.off(1300.0) - me.position
		at.y = 0.0
		_to(g, at.normalized().rotated(Vector3.UP, 1.35 if at.length() < 900.0 else 0.0) + Vector3.UP * clampf((520.0 - me.position.y) / 700.0, -0.2, 0.3), 1.8)
		_hands(g)
		return
	if who == null:
		_to(g, Vector3(me.ahead().x, 0.06 if me.position.y < 520 else -0.05, me.ahead().z), 1.5)
		_hands(g)
		return
	var lead := g.lead_to(who)
	if who.type == "lev_core" and lead.length() > 380.0:
		lead += Vector3.UP * 190.0                      # come at it from above
	var dist := lead.length()
	if (who.big() or who.kind == "bot") and dist < maxf(210.0, me.speed * (1.75 if who.kind != "bot" else 2.3)) and me.ahead().angle_to(lead) < 0.7:
		dodge = 1.8
	if g.boss and is_instance_valid(g.boss) and g.boss.alive():             # the airship itself is in the way more often than not
		var hull_at := g.boss.position - me.position
		if hull_at.length() < me.speed * 1.7 + 90.0 and me.ahead().angle_to(hull_at) < 0.6 and who.hull_part == null:
			dodge = 1.2
	dodge -= dt * fast
	out -= dt * fast
	var flat := who.kind in ["sea", "site", "part", "bot"]
	if me.ahead().angle_to(lead) > (0.9 if flat else 1.3) and dist < ((1200.0 if not g.plane.has("laser") else 2100.0) if flat else 240.0) and out < (-5.0 if flat else -4.0):
		out = (12.0 if g.plane.has("laser") and flat else 0.0) + (8.5 if who.type in ["mast", "destroyer"] else 5.5) if flat else 3.2                                     # too close to turn on: fly out and come back
	if out > 0.0:
		_to(g, Vector3(me.ahead().x, 0.10 if me.position.y < 420.0 else 0.0, me.ahead().z), 1.5)
	elif dodge > 0.0:
		_to(g, Vector3(me.ahead().x, 0.55, me.ahead().z).normalized() + me.frame.x * 0.6, 2.0)
	else:
		_to(g, lead, 3.2)
	if g.view == "top":
		p.steer = Vector2(lead.x, -lead.z).normalized()
	else:
		_hands(g)
	var nose := me.ahead().angle_to(lead)
	if o.has("log") and int(clock / 2.0) != int((clock - dt * fast) / 2.0):
		print("AB  t%4d %s d%5d nose %3d  me %3d m/s %4.1fG h%5d aoa %2d thr %.2f brk %s | he %3d m/s %4.1fG h%5d %s" % [int(clock), who.type, int(dist), int(rad_to_deg(nose)), int(me.speed), me.gee, int(me.position.y), int(rad_to_deg(me.aoa)), me.lever, me.brake, int(who.speed), who.gee, int(who.position.y), who.mode])
	p.fire = nose < 0.09 and dist < 950.0 and not g.jammed and g.heat < 0.9
	if g.plane.has("laser"):
		p.fire = g.kit.next != null and not g.kit.hot and g.kit.heat < 0.93
		p.trick = 1 if not g.kit.guard else 0
	p.rocket = g.lock >= 1.0 and g.rack >= 1.0 and nose < 0.35 and dist < 1300.0 and dist > 200.0 and randf() < 0.03
	if g.plane.has("egg") and not o.has("noegg"):
		p.release = g.kit.next != null and dist < 1100.0
		p.rocket = p.release and g.kit.wait <= 0.0 and g.kit.id != "" and (g.kit.id != "blunder" or dist < 600.0)
	want_push = 1.0 if dist > 1300.0 or me.speed < 170.0 else 0.0
	want_brake = dist < 450.0 and nose < 0.6 and (me.vel - who.vel).dot(lead.normalized()) > 45.0
	for r in g.rockets:
		if not r.mine and not r.lost and r.target == me and r.position.distance_to(me.position) < 200.0 and randf() < 0.25:
			p.roll = true


var swerve := 0.0                 # seconds left of a turn away from somebody's shells
var swerve_way := 1.0
var one_t := 0.0
var post_t := 0.0


## Aboard the battleship, or on the way home to her in the jump jet. (Out there he flies like everybody else.)
func _at_sea(g: Game, dt: float) -> bool:
	if g.ship.aboard():
		if g.state == "fly":
			_captain(g, dt)
		return true
	if g.state != "fly":
		return false
	if g.ship.jet.act == "out" and g.ship.jet.out_t < 45.0 and g.hull > 45.0:
		return false
	if g.ship.jet.act == "out":                       # enough: back to the ship
		var off := g.ship.foe.position - g.player.position
		g.pad.seat = off.length() < 1300.0
		_to(g, Vector3(off.x, 0, off.z).normalized() + Vector3.UP * clampf((380.0 - g.player.position.y) / 900.0, -0.25, 0.25), 2.0)
		_hands(g)
	return true


## Runs the battleship the way somebody would who has understood her: into torpedoes, out of a salvo's way, one barrel before all nine. --clumsy 0.02: a bad shot,
## who doesn't turn either.
func _captain(g: Game, dt: float) -> void:
	var s := g.ship
	var p := g.pad
	var bad := o.has("clumsy")
	if o.has("idle"):                                 # --idle: he only watches, and her crews do what they can
		return
	if not s.sea.card.is_empty() and float(s.sea.card.left) < 9.0:
		if randf() < 0.5:
			p.swap = true
		else:
			p.swap_back = true
	var fish := s.sea.danger()
	var turn := 0.0
	if not fish.is_empty() and not bad:
		var way := Vector3.ZERO
		for q: Array in s.sea.fish:
			if q[0] == fish[0]:
				way = q[1]
		var a := s.ahead().signed_angle_to(-way, Vector3.UP)
		var b := s.ahead().signed_angle_to(way, Vector3.UP)
		turn = -clampf((a if absf(a) < absf(b) + 0.4 else b) * 3.0, -1.0, 1.0)
	else:
		var hot := s.sea.rivals.any(func(r: Rival) -> bool: return r.it == s.foe and r.fix > 0.74 and r.kind != "destroyer")
		if hot and swerve <= 0.0 and not bad:
			swerve = 9.0
			swerve_way = -swerve_way
			if s.smokes > 0 and s.hull < 75.0 and s.smoke_left <= 0.0:
				p.flaps = -1
		if swerve > 0.0:
			swerve -= dt
			turn = swerve_way
	p.steer = Vector2(turn, 0.0)
	# ---- which post
	post_t -= dt
	var air := g.foes.filter(func(f: Foe) -> bool: return f.side == 1 and f.alive() and not f.fled and f.kind in ["air", "path"] and f.position.distance_to(s.foe.position) < 2700.0)
	var boats := g.foes.filter(func(f: Foe) -> bool: return f.type == "stinger" and f.alive() and not f.fled and f.position.distance_to(s.foe.position) < 1900.0)
	var big := g.foes.filter(func(f: Foe) -> bool: return f.side == 1 and f.alive() and f.kind == "sea" and not f.shut and f.type != "stinger")
	var want := "flak" if not air.is_empty() or not boats.is_empty() else ("guns" if not big.is_empty() else "bridge")
	if o.has("jet") and s.sea.age > float(o.jet) and s.jet.ready_now() and s.jet.trips < 2 and s.sea.card.is_empty() and s.sea.afloat().size() > 0:      # --jet 40: he flies himself after so many seconds
		p.swap = true
		return
	if o.has("bridge"):                               # --bridge: he stays out there and gives the crews the word
		want = "bridge"
		g.hint_t = 0.0                                # (no big hints in the pictures)
		s.orbit = s.orbit.lerp(Vector2(float((o.bridge as String).get_slice(",", 0)), float((o.bridge as String).get_slice(",", 1))), 0.1) if "," in str(o.bridge) else s.orbit
		p.fire = s.set_up.count(true) == 3 and s.loads.all(func(l: Array) -> bool: return l.all(func(t: float) -> bool: return t <= 0.0))
	if s.seat != want and post_t <= 0.0:
		post_t = 0.6
		p.seat = true
		return
	var rate := 0.35 + 0.13 * float(Snd.opt.aim_speed)
	if bad and int(clock * 0.4) != int((clock - dt) * 0.4):
		amiss = Vector2(randfn(0.0, float(o.clumsy)), randfn(0.0, float(o.clumsy) * 0.4))
	match s.seat:
		"flak":
			var all := air if not air.is_empty() else boats
			if all.is_empty():
				return
			all.sort_custom(func(a: Foe, b: Foe) -> bool: return a.position.distance_squared_to(s.foe.position) < b.position.distance_squared_to(s.foe.position))
			var to := (g.lead_to(all[0]) + g.player.position - g.cam.position).rotated(Vector3.UP, amiss.x * 2.0)
			_mouse(g, s.yaw, s.pitch, to, rate, 0.035 if not bad else 0.02)
			p.fire = s.dir().angle_to(to) < 0.07 and s.heat < 0.9
		"guns":
			if big.is_empty():
				return
			var who: Foe = s.mark if is_instance_valid(s.mark) and s.mark in big else big[0]
			for f: Foe in big:
				if f.position.distance_to(s.foe.position) < who.position.distance_to(s.foe.position) - 900.0:
					who = f
			var to := (s.lead_to(who) - s.eye_at()).rotated(Vector3.UP, amiss.x)
			p.zoom = to.length() > 1500.0
			_mouse(g, s.yaw, s.pitch, to, rate * lerpf(1.0, 0.30 * s.steady(), g.aim.zoom), 0.03 if not bad else 0.012)
			one_t -= dt
			if s.dir().angle_to(to) > 0.010 + absf(amiss.x) or s.mark != who:
				return
			var full := 0
			for i in 3:
				for k in 3:
					full += int(s.set_up[i] and float(s.loads[i][k]) <= 0.0)
			if s.fix > 0.5 or bad:
				p.fire = full >= (6 if absf(turn) < 0.5 else 3)
			elif one_t <= 0.0 and full > 0:
				one_t = 3.0
				p.rocket = true


var amiss := Vector2.ZERO
var shots_was := -1
var gun_t := 0.0                  # how long he has had nothing to shoot at with this one


## A gun on one of our islands: ships with the big one, planes with the others, and on to another kind when there is nothing for this one.
func _man_the_gun(g: Game, dt: float) -> void:
	var q := g.beach.post
	var p := g.pad
	if o.has("watch"):
		g.beach.due.clear()
		for f in g.beach.post.usable() if q.gun.type != "flak" else []:
			if f.type == "flak":
				q._sit(f)
				break
		return
	if o.has("glass"):                                # --glass 2: the third step of every gun's zoom
		for kind: String in Post.steps:
			Post.steps[kind] = int(o.glass)
	if o.has("shellcam"):                             # he goes with every shell and missile, and stays a moment
		p.look = q.eye.flies() or q.eye.hit_age < 2.6
		if p.look:
			return
	var from := g.player.position
	var ships := q.gun.type == "coast"
	var who: Foe = null
	var far := 3000.0 if ships else (1500.0 if q.gun.type == "flak" else 2100.0)
	for f in g.foes:
		if f.side == 1 and f.alive() and not f.fled and (f.kind == "sea") == ships and f.kind in ["sea", "air", "path"]:
			var d := f.position.distance_to(from) * (0.6 if f.type == "lander_x" else 1.0)
			if d < far and (not ships or g.beach.in_sight(q.gun, f)):
				far = d
				who = f
	if who == null and q.gun.type == "flak":          # nothing in the air: ships that come close
		for f in g.foes:
			if f.type == "lander_x" and f.alive() and f.side == 1 and f.position.distance_to(from) < 1500.0:
				who = f
	gun_t = gun_t + dt if who == null else 0.0
	if gun_t > 3.0:
		gun_t = 0.0
		p.seat = true
		return
	if who == null:
		return
	var to := Post.lead(from, who) - from if ships else (g.lead_to(who) if q.gun.type == "flak" else who.position - from)
	if o.has("clumsy"):                               # --clumsy 0.012: he misses by so much (radians, on average), another way with every shot
		if g.fired != shots_was:
			shots_was = g.fired
			amiss = Vector2(randfn(0.0, float(o.clumsy)), randfn(0.0, float(o.clumsy) * 0.4))
		to = to.rotated(Vector3.UP, amiss.x).rotated(to.cross(Vector3.UP).normalized(), amiss.y)
	_mouse(g, q.yaw, q.pitch, to, (0.35 + 0.13 * float(Snd.opt.aim_speed)), 0.03 if not o.has("clumsy") else 0.008)
	p.zoom = ships and to.length() > 900.0
	var off := q.dir().angle_to(to)
	p.fire = off < (0.006 if ships else 0.05) and (q.gun.type != "sam" or g.lock >= 1.0) and g.heat < 0.9


## Trucks between high walls: down at them steeply, a burst, and up again before the ground comes.
func _strafe(g: Game, who: Foe, dt: float) -> void:
	var me := g.player
	var p := g.pad
	var lead := g.lead_to(who)
	var flat := Vector3(lead.x, 0, lead.z)
	var f := Vector3(me.ahead().x, 0, me.ahead().z).normalized()
	var up := me.position.y - who.position.y
	dive_t += dt
	if diving:
		_to(g, lead, 3.2)
		_raw(g)
		want_brake = me.speed > 190.0
		p.fire = me.ahead().angle_to(lead) < 0.05 and lead.length() < 950.0 and not g.jammed and g.heat < 0.9
		if up < 260.0 or lead.length() < 380.0 or me.ahead().angle_to(lead) > 0.9 or dive_t > 9.0:
			diving = false
			away = 1.0
		return
	if away <= 0.0 and flat.length() < 1000.0 and (up < 430.0 or f.dot(flat.normalized()) < 0.93):
		away = 1.0
	elif away > 0.0 and flat.length() > 2000.0 and up > 500.0:
		away = 0.0
	var dir := f if away > 0.0 else flat.normalized()
	_to(g, (dir * 900.0 + Vector3.UP * clampf(who.position.y + 640.0 - me.position.y, -260.0, 420.0)).normalized(), 3.0)
	_hands(g)
	want_push = 1.0 if me.speed < 170.0 or up < 400.0 else 0.0
	if away <= 0.0 and flat.length() < 1050.0 and up > 430.0 and f.dot(flat.normalized()) > 0.93:
		diving = true
		dive_t = 0.0


## Level over the target, and let go when the sight is on it.
func _bomb(g: Game, who: Foe, dt: float) -> void:
	var me := g.player
	var p := g.pad
	var kind := _kind_for(g, who)
	if (g.arm != "bomb" or g.kind != kind) and swap_t <= 0.0:
		p.swap = true
		swap_t = 0.2
	swap_t -= dt
	var secs: float = float(g.drop_at[1]) if not g.drop_at.is_empty() else 9.0
	var to := who.position + (who.vel * secs if g.siege.on or who.kind == "sea" else Vector3.ZERO) - me.position
	var flat := Vector3(to.x, 0, to.z)
	var f := Vector3(me.ahead().x, 0, me.ahead().z).normalized()
	var dir := flat.normalized()
	if away <= 0.0 and flat.length() < 1500.0 and f.dot(dir) < 0.90:       # past it, or too close to turn: fly on, then come round
		away = 1.0
	elif away > 0.0 and flat.length() > (2700.0 if not g.siege.on else 2100.0):
		away = 0.0
	if away > 0.0:
		dir = f
	if o.has("log") and int(clock / 3.0) != int((clock - dt) / 3.0):
		var miss_by := -1
		if not g.drop_at.is_empty():
			miss_by = int(Vector2(g.drop_at[0].x - who.position.x, g.drop_at[0].z - who.position.z).length())
		print("AB  bomb t%4d %s d%5d turn %4d h%4d %3d m/s away %d bombs %d in %d of %d hull %d miss %d" % [int(clock), who.type, int(flat.length()),
			int(rad_to_deg(f.signed_angle_to(flat.normalized(), Vector3.UP))), int(me.position.y), int(me.speed), int(away), g.bombs, g.bombs_in, g.bombs_out, int(g.hull), miss_by])
	var high := 460.0 + World.floor_y(me.position.x + f.x * 900.0, me.position.z + f.z * 900.0)
	_to(g, (dir * 900.0 + Vector3.UP * clampf(high - me.position.y, -260.0, 330.0)).normalized(), 3.0)
	_hands(g)
	if g.view == "sight":                             # through the sight the stick only nudges
		p.steer = Vector2(clampf(-f.signed_angle_to(dir, Vector3.UP) * 9.0, -1.0, 1.0), clampf((high - g.strike.hold) / 80.0, -1.0, 1.0))
	want_push = 1.0 if me.speed < 150.0 else 0.0
	if not g.drop_at.is_empty() and g.arm == "bomb" and g.kind == kind:
		var hit: Vector3 = g.drop_at[0]
		var on := false
		for f2 in g.foes:                             # whichever of them the sight is on
			if f2.side == 1 and f2.alive() and f2.kind in Foe.GROUND and (f2.type == g.goal_of or f2 == who):
				var room := 1.0 if f2.t.has("flat") or kind == "deep" else (90.0 if kind == "smart" else 14.0)
				on = on or f2.gap_to(hit - (f2.vel * secs if f2.kind == "sea" else Vector3.ZERO)) < room
			elif f2.side == 1 and f2.alive() and f2.tag == "siege" and f2.kind in Foe.GROUND:
				on = on or f2.gap_to(hit - f2.vel * secs) < 30.0
		for b in g.strike.drops:                      # one is on its way there already: see what it does first
			if b.kind in ["deep", "giant", "smart", "cluster", "fire"] and (Bomb.aim(b.position, b.vel)[0] as Vector3).distance_to(hit) < 60.0:
				on = false
		stick_t = 0.75 if on and kind == "iron" and g.siege.on else stick_t - dt
		p.release = on or (stick_t > 0.0 and kind == "iron")
		p.rocket = on


## A small jet over a town: from 800 m down at it, let go when the ring is on it, and up again.
func _dive(g: Game, who: Foe, dt: float) -> void:
	var me := g.player
	var p := g.pad
	if not is_instance_valid(prey) or not prey.alive() or away > 0.0:
		prey = who
	who = prey
	var kind := _kind_for(g, who)
	if (g.arm != "bomb" or g.kind != kind) and swap_t <= 0.0:
		p.swap = true
		swap_t = 0.2
	swap_t -= dt
	var at := who.position + who.vel * 3.0
	var to := at - me.position
	var flat := Vector3(to.x, 0, to.z)
	var f := Vector3(me.ahead().x, 0, me.ahead().z).normalized()
	var high := me.position.y - who.position.y
	if away <= 0.0 and (high < 260.0 and flat.length() < 1100.0 or flat.length() < 1000.0 and f.dot(flat.normalized()) < 0.8):
		away = 1.0
	elif away > 0.0 and flat.length() > 1450.0 and high > 520.0:
		away = 0.0
	if away > 0.0:                                    # out and up
		_to(g, f + Vector3.UP * clampf((820.0 - high) / 500.0, -0.2, 0.55), 2.5)
	elif flat.length() > 1700.0:
		_to(g, flat.normalized() + Vector3.UP * clampf((820.0 - high) / 700.0, -0.3, 0.4), 2.5)
	else:
		var secs := to.length() / maxf(me.speed, 80.0)
		var off := at - (g.drop_at[0] as Vector3) if not g.drop_at.is_empty() else Vector3.ZERO
		off.y = 0.0
		_to(g, to + Vector3.UP * 0.5 * Craft.G * secs * secs + off.limit_length(260.0) * 0.8, 3.5)
	_raw(g)
	for r in g.rockets:
		if not r.mine and not r.lost and r.target == me and r.position.distance_to(me.position) < 220.0 and randf() < 0.3:
			p.roll = true
	if o.has("log") and int(clock / 2.0) != int((clock - dt) / 2.0):
		print("AB  dive t%4d %s d%5d turn %4d h%4d %3d m/s away %d kind %s/%s bombs %d miss %d" % [int(clock), who.type, int(flat.length()), int(rad_to_deg(f.signed_angle_to(flat.normalized(), Vector3.UP))), int(high), int(me.speed), int(away), g.kind if g.arm == "bomb" else g.arm, kind, g.bombs,
			int(Vector2(g.drop_at[0].x - at.x, g.drop_at[0].z - at.z).length()) if not g.drop_at.is_empty() else -1])
	want_push = 1.0 if away > 0.0 else 0.0
	want_speed = 210.0
	if away <= 0.0 and not g.drop_at.is_empty() and g.arm == "bomb" and g.kind == kind and to.length() < 1500.0:
		var on := Vector2(g.drop_at[0].x - at.x, g.drop_at[0].z - at.z).length() < (55.0 if kind in ["iron", "giant"] else (42.0 if kind != "smart" else 90.0))
		for b in g.strike.drops:
			on = on and b.age > 1.0
		p.release = on
		p.rocket = on


## The gunship: up from the sticks and to its guns. POTOO flies there first: it hangs where it stops.
func _to_the_guns(g: Game) -> bool:
	if not g.plane.has("gunship") or g.player.wheels or o.has("pilot"):
		return false
	if g.plane.id != "potoo":
		g.pad.seat = g.player.air_t > 6.0 and g.seats.since > 3.0
		return g.pad.seat
	var it := _worth_it(g, g.player.position)
	if it == null and g.goal_of != "raze" or g.goal_of == "trip":
		return false
	var at: Vector3 = it.position if it else g.town.centre      # (or the houses)
	var to := (at - g.player.position) * Vector3(1, 0, 1)
	g.pad.seat = to.length() < 1250.0 and g.seats.since > 3.0
	var low := at.y
	for i in range(1, 12):
		var q := g.player.position + to.normalized() * i * 160.0
		low = maxf(low, World.solid_y(q.x, q.z))
	_to(g, to.normalized() + Vector3.UP * clampf((low + 420.0 - g.player.position.y) / 700.0, -0.22, 0.32), 1.8)
	_hands(g)
	return true


## The nearest thing on the ground for POTOO's guns, what the mission is about first.
func _worth_it(g: Game, from: Vector3) -> Foe:
	var best := 1e9
	var it: Foe = null
	for f in g.foes:
		if f.side == 1 and f.alive() and not f.shut and f.kind in Foe.GROUND and (not f.t.has("flat") or f.meant(g.goal_of)):
			var d := f.position.distance_to(from) * (0.4 if f.meant(g.goal_of) else 1.0)
			if d < best:
				best = d
				it = f
	return it


## At the gunship's guns: the sight on the worst of them, the gun that fits.
func _gunner(g: Game, dt: float) -> void:
	if g.seats.at == "post":
		_man_the_gun(g, dt)
		return
	var s := g.seats
	var p := g.pad
	shell_t -= dt
	if o.has("tv") and s.white:
		p.view = true
	if not is_instance_valid(prey) or not prey.alive() or shell_t <= 0.0:
		shell_t = 4.0
		prey = null
		var best := 1e9
		for f in g.foes:
			if f.side == 1 and f.alive() and (f.kind in Foe.GROUND or f.type == "heli") and (not f.t.has("flat") or f.meant(g.goal_of)):
				var d: float = f.position.distance_to(s.spot) * (0.5 if f.meant(g.goal_of) else 1.0) * (0.6 if f.type in ["strider", "hive"] else 1.0)
				if d < best:
					best = d
					prey = f
	if g.rockets_at_me() > 0 and randf() < 0.05:
		p.roll = true
	if g.plane.id == "potoo":                         # nobody near: back to the sticks, and on
		var at: Vector3 = prey.position if prey else (g.town.centre if g.goal_of == "raze" else Vector3(1e6, 0, 0))
		var off := ((at - g.player.position) * Vector3(1, 0, 1)).length()
		idle_t = idle_t + dt if off > 5000.0 else 0.0
		if idle_t > 4.0 and s.since > 3.0:
			idle_t = 0.0
			p.seat = true
			return
	if prey == null:
		if g.goal_of == "raze":                       # houses, then: the tallest near the sight
			block_t += dt
			if block == null or block.hp <= 0.0 or block_t > 20.0:      # (it may stand behind another one, and POTOO hangs still)
				var last := block if block and block.hp > 0.0 else null
				block_t = 0.0
				block = null
				var best := INF
				for q in g.town.around(s.spot, 420.0):  # small ones first: the 40 mm is enough for those
					var d := q.at.distance_to(s.spot) + (0.0 if q.full <= 200.0 else 900.0)
					if d < best and not q.ours and q.kind != "c_trees" and q != last and q.hp > 0.0:
						best = d
						block = q
				if block == null or block.hp <= 0.0:
					block = g.town.blocks.pick_random()
			_lay(g, block.at + Vector3.UP * minf(block.tall * 0.3, 20.0), 2 if s.left[2] > 0 else 1)
		return
	var gun := 1
	if prey.type in ["hive", "strider", "colossus", "crawler"] or prey.t.has("flat") or prey.kind == "sea" or float(prey.t.get("armor", 1.0)) < 0.5:
		gun = 2 if s.left[2] > 0 or s.wait[2] < 0.8 else 1
	elif prey.type == "heli" or (prey.type == "marcher" and s.left[1] == 0):
		gun = 0
	var far := prey.position.distance_to(s.eye)
	_lay(g, prey.position + prey.vel * (far / float(Seats.GUNS[gun].fast)) + Vector3.UP * minf(prey.box.size.y * 0.25, 8.0), gun)
	if g.plane.id == "potoo":
		_hangs_there(g, dt)


## POTOO hangs where it stopped: is there a hill in the way, up and round it. And away to the side when somebody hits it.
func _hangs_there(g: Game, dt: float) -> void:
	var s := g.seats
	var angle := (s.spot - s.eye).angle_to(prey.position - s.eye)
	var short := prey.position.distance_to(s.eye) - s.spot.distance_to(s.eye)
	behind_t = behind_t + dt if short > 60.0 and angle < 0.08 else maxf(behind_t - dt * 0.5, 0.0)
	hurt_t = 7.0 if g.hull < hull_was - 1.0 else hurt_t - dt
	hull_was = g.hull
	g.pad.steer = Vector2(1.0 if hurt_t > 0.0 or behind_t > 14.0 else 0.0, 0.0)
	g.pad.lift = 1.0 if behind_t > 1.0 else 0.0
	if s.gun == 1 and g.rack >= 1.0 and prey.hp > 60.0 and s.spot.distance_to(prey.position) < 30.0 and randf() < dt * 0.3:
		g.pad.rocket = true
	if o.has("log") and int(clock / 3.0) != int((clock - dt) / 3.0):
		print("AB  t%4d GUNS %d  %s %4d m off (hp %d), sight %4d m from it, %.3f beside, %4d m short, sees it %.2f, hull %d, missiles %.0f, up %d" % [int(clock), s.gun, prey.type, int(prey.position.distance_to(s.eye)), int(prey.hp),
			int(s.spot.distance_to(prey.position)), angle, int(short), g.veil.now, int(g.hull), g.rack, int(g.player.position.y)])


func _lay(g: Game, at: Vector3, gun: int) -> void:
	var s := g.seats
	if s.gun != gun:
		g.pad["gun_%d" % (gun + 1)] = true
	var to := at - s.eye
	var now := s.spot - s.eye
	var fine: float = lerpf(1.0, 0.34, g.aim.zoom) * (0.35 + 0.13 * float(Snd.opt.aim_speed))
	if g.plane.has("below"):                          # (it looks straight down: across the picture and up in it, no compass)
		var l := s.look.inverse() * to.normalized()
		g.pad.aim_mouse = Vector2(clampf(atan2(l.x, -l.z), -0.05, 0.05), clampf(atan2(l.y, -l.z), -0.05, 0.05)) / fine / fast
	else:
		_mouse(g, atan2(-now.x, -now.z), asin(clampf(now.normalized().y, -1.0, 1.0)), to, fine, 0.05)
	g.pad.zoom = now.angle_to(to) < 0.05
	g.pad.fire = now.angle_to(to) < (0.006 if gun != 0 else 0.009)


func _tail(g: Game) -> void:
	var s := g.seats
	var best: Foe = null
	var far := 1500.0
	for f in g.foes:
		if f.side == 1 and f.alive() and f.kind == "air":
			var to := f.position - s.eye
			if to.length() < far and to.normalized().dot(g.player.att.z) > 0.35:
				far = to.length()
				best = f
	for r in g.rockets:
		if not r.mine and not r.lost and r.target == g.player and r.position.distance_to(g.player.position) < 700.0:
			g.pad.roll = true
	if best == null:
		return
	var lead := g.lead_to(best)
	_mouse(g, s.yaw, s.pitch, lead, 0.35 + 0.13 * float(Snd.opt.aim_speed), 0.06)
	g.pad.fire = s.tail_dir().angle_to(lead) < 0.05 and far < 1100.0 and not g.jammed and g.heat < 0.85


## Level over the city, a bomb on whatever still stands under the sight.
func _raze(g: Game, dt: float) -> void:
	var me := g.player
	var p := g.pad
	if g.bombs <= 0 and not g.plenty:
		home = true
		return
	if g.arm != "bomb" and swap_t <= 0.0 or (int(g.load_now.get(g.kind, 0)) == 0 and g.bombs > 0 and swap_t <= 0.0):
		p.swap = true
		swap_t = 0.3
	swap_t -= dt
	if block == null or block.hp <= 0.0 or block.ours:
		block = g.town.blocks.pick_random()
	var to := (block.at - me.position) * Vector3(1, 0, 1)
	var f := Vector3(me.ahead().x, 0, me.ahead().z).normalized()
	var dir := to.normalized()
	if away <= 0.0 and to.length() < 1500.0 and f.dot(dir) < 0.90:
		away = 1.0
	elif away > 0.0 and to.length() > 2400.0:
		away = 0.0
	if away > 0.0:
		dir = f
	_to(g, (dir * 900.0 + Vector3.UP * clampf(560.0 - me.position.y, -260.0, 330.0)).normalized(), 3.0)
	_hands(g)
	want_push = 1.0 if me.speed < 150.0 else 0.0
	if not g.drop_at.is_empty() and g.arm == "bomb":
		var under := g.town.around(g.drop_at[0], 25.0).filter(func(q: Town.Block) -> bool: return q.kind != "c_trees" and not q.ours)
		p.release = not under.is_empty() and (g.kind != "giant" or under.size() > 0)
		p.rocket = p.release


## Which bomb for which target.
func _kind_for(g: Game, who: Foe) -> String:
	if o.has("kind") and int(g.load_now.get(o.kind, 0)) > 0:
		return o.kind
	var order := ["iron", "smart", "fire", "cluster", "deep", "giant"]
	if who.type in ["jet", "parked", "flak", "sam", "barracks", "marcher", "gun_truck", "roof_gun", "roof_sam"]:
		order = ["cluster", "fire", "iron", "smart", "deep", "giant"]
	elif who.t.has("flat"):
		order = ["iron", "smart", "deep", "giant"]
	elif float(who.t.get("armor", 1.0)) <= 0.2:
		order = ["deep", "giant", "iron", "smart"] if who.hp > 500.0 else ["iron", "smart", "deep"]
	for k: String in order:
		if int(g.load_now.get(k, 0)) > 0:
			return k
	return g.kind


## Comes round to the end of the runway, down the glide path, and stops.
func _land(g: Game, dt: float) -> void:
	var me := g.player
	var p := g.pad
	if g.seats.at == "guns":                          # (up from the guns first, or it goes on flying its circle)
		p.seat = g.seats.since > 1.0
		return
	if me.wheels:
		want_brake = true
		p.steer = Vector2(clampf((g.field.x - me.position.x) * 0.05 * -signf(me.ahead().z) - me.ahead().x * -signf(me.ahead().z) * 2.0, -0.5, 0.5), 0)
		if home and (g.service < 0.0 or me.speed < 1.0 and g.bombs >= Planes.bombs(g.plane) and g.hull >= float(g.plane.hull)):
			home = false
			empty = false
			lane = 0.0
			print("AB %6.1f loaded up again, bombs %d" % [g.clock, g.bombs])
		return
	if lane == 0.0:
		lane = g.way_in if g.way_in != 0.0 else (1.0 if me.position.z > g.field.z else -1.0)
		final = false
	var d := (me.position.z - g.field.z) * lane - 470.0          # how far to the runway's end
	var x := me.position.x - g.field.x
	if o.has("log") and int(clock / 3.0) != int((clock - dt) / 3.0):
		print("AB  land final %s lane %d d %6d x %5d h %4d  %3d m/s sink %.1f aoa %2d gear %.1f bank %3d" % [final, int(lane), int(d), int(x), int(me.position.y - g.field.y), int(me.speed), -me.vel.y, int(rad_to_deg(me.aoa)), me.gear, int(rad_to_deg(me.bank))])
	if not final:
		if me.gear_out and not me.stays and me.ias * 3.6 > float(g.plane.wheels) * 0.85:       # going round again: put them away
			p.gear = true
		var start := g.field + Vector3(0, 330, lane * (470.0 + 4300.0))
		var to := start - me.position
		to.y = clampf(to.y, -350.0, 350.0)
		_to(g, to, 2.5)
		want_brake = to.length() < 2500.0 and me.position.y > start.y - 70.0
		want_push = 0.8 if me.position.y < start.y - 70.0 else 0.0
		want_speed = 150.0
		_hands(g)
		if Vector2(to.x, to.z).length() < 700.0 and me.position.y > start.y - 70.0:        # (there is a hill under the way in from the south)
			final = true
		return
	if not me.gear_out and me.ias * 3.6 < float(g.plane.wheels) * 0.96:
		p.gear = true
	want_speed = clampf(me.stall_speed() * 1.75, 66.0, maxf(84.0, me.stall_speed() * 1.45))
	if d < 150.0:                                     # over the threshold: let it slow down, or it floats along the whole runway
		want_speed = maxf(me.stall_speed() * 1.22, 58.0)
	want_brake = me.speed > 100.0
	var look := 650.0
	var goal := Vector3(g.field.x, g.field.y + 5.0 + maxf(d - look + 180.0, 0.0) * 0.0612, me.position.z - lane * look)
	if d < 120.0:
		goal.y = g.field.y - 1.0 + (me.position.y - g.field.y) * 0.5
	if d > 900.0 and Vector2(me.ahead().x, me.ahead().z).dot(Vector2(0, -lane)) < 0.6:      # still flying away from it: turn round first, and not downwards
		goal.y = maxf(goal.y, me.position.y + 60.0)
	var dir := (goal - me.position).normalized() + Vector3.UP * me.aoa
	if d < 700.0:                                     # over the last trees: by how fast we sink
		var high := me.position.y - me.leg - g.field.y - 0.8
		var path := maxf(d + 60.0, 0.0) * 0.0612
		var sink := clampf(minf(5.0, me.speed * 0.0612) + (high - path) * 0.35, 1.5, 8.0) if d > 60.0 else clampf(high * 0.42, 1.6, 6.0)
		dir = Vector3(goal.x - me.position.x, 0, goal.z - me.position.z).normalized() + Vector3.UP * (me.aoa * 0.97 - sink / maxf(me.speed, 50.0))
	_to(g, dir, 4.0)
	if d < -700.0 or (d < 900.0 and absf(x) > 90.0):            # missed it: round again
		final = false
		lane = 0.0
	_raw(g)


## TRIDENT: lights it, keeps the dot in the ring, drops the boosters, steers over the platform and burns when it is told to. --lose: never burns.
func _trident(g: Game, dt: float) -> void:
	var me := g.player
	var p := g.pad
	var r := g.trident
	if o.has("log") and int(clock / 3.0) != int((clock - dt) / 3.0):
		print("AB  t%4d %-6s h %6d m  %5d m/s  fuel %.2f  off %5.2f %5.2f  sink %5.1f  %4d m from the middle  %s  %s" % [int(clock), r.act, int(me.position.y), int(me.speed), r.fuel, r.off.x, r.off.y, r.sink,
			int(Vector2(me.position.x - r.at(Trident.PADS[0]).x, me.position.z - r.at(Trident.PADS[0]).z).length()), r.cue() if r.act == "home" else "", g.goal_text])
	match r.act:
		"base": p.rocket = r.ready_to and g.step_t > 1.5
		"climb":
			p.steer = (r.off * -3.0 - r.turning * 0.8).limit_length(1.0) if not o.has("lose") else Vector2.ZERO
			p.release = r.t > Trident.CLIMB_S + 3.0
		"home":
			var to := r.at(Trident.PADS[0]) - me.position
			var most := clampf(4.0 + r.height() * 0.045, 4.0, 60.0)
			p.steer = (Vector2(to.x, -to.z) * 0.22 / most).limit_length(1.0)
			p.release = (r.on or r.cue() in ["now", "late"]) and not o.has("lose")


## The X-1B: lets go, lights all four, climbs, turns where the story asks, keeps the nose up on the way back and glides in.
func _space(g: Game, dt: float) -> void:
	var me := g.player
	var p := g.pad
	var x := g.xplane
	if o.has("log") and int(clock / 4.0) != int((clock - dt) / 4.0):
		print("AB  t%4d h %6d m  %5d m/s up %5d  nose %3d  lit %d fuel %.2f gas %.2f skin %4d  gee %4.1f firm %.2f  %6d m from home  hull %d  %s" % [int(clock), int(me.position.y), int(me.speed), int(me.vel.y), int(rad_to_deg(asin(clampf(-me.att.z.y, -1.0, 1.0)))),
			me.lit, me.fuel, me.gas, int(x.skin), me.gee, me.firm, int(Vector2(me.position.x - g.field.x, me.position.z - g.field.z).length()), int(g.hull), g.goal_text])
	if x.held:
		p.rocket = g.used.has("ready") and randf() < 0.1
		return
	if me.wheels:
		want_brake = true
		p.brake = true
		p.steer = Vector2(clampf((g.field.x - me.position.x) * 0.05 * -signf(me.ahead().z) - me.ahead().x * -signf(me.ahead().z) * 2.0, -0.5, 0.5), 0)
		return
	var on := Vector3(me.vel.x, 0, me.vel.z)
	on = on.normalized() if on.length() > 5.0 else Vector3(-me.frame.z.x, 0, -me.frame.z.z).normalized()
	if g.landing:
		_glide_in(g)
		return
	p.more = 1.0 if me.fuel > 0.0 and (me.lit < 4 or Snd.easy()) and x.since > 1.0 else 0.0
	var steep: float = float(o.get("climb", "62"))
	var way := (on * cos(deg_to_rad(steep)) + Vector3.UP * sin(deg_to_rad(steep)))
	if me.fuel <= 0.0:
		way = (on + Vector3.UP * 0.20).normalized()
	var s: Dictionary = g.steps[g.step_i] if g.step_i >= 0 and g.step_i < g.steps.size() else {}
	if s.get("x", "") == "face":
		match String(s.to):
			"earth": way = (on * 0.12 + Vector3.DOWN).normalized()
			"sun": way = g.world.sun()
			_: way = on
	if me.vel.y < 0.0 and me.position.y < 60000.0:    # belly first
		way = (on + Vector3.UP * float(o.get("flare", "0.30"))).normalized()
	_point(g, way)


## Points the nose, with air or without.
func _point(g: Game, way: Vector3) -> void:
	var me := g.player
	_to(g, way, 2.6)
	if (me.firm > 0.6 and me.mach < 1.6) or Snd.easy() and me.firm > 0.6 or (Snd.aims() and g.view in ["chase", "cockpit"]):
		_raw(g)
		return
	if Snd.easy():
		g.pad.steer = me.want
		return
	var l := me.att.inverse() * way.normalized()      # by hand and by foot: pitch and yaw towards it, wings level
	var err := Vector2(l.x, l.y)
	err = err.normalized() * (-me.att.z).angle_to(way) if err.length() > 0.001 else Vector2(0.0, (-me.att.z).angle_to(way))
	var flat := Vector3(-me.att.z.x, 0, -me.att.z.z).length()
	var tilt := atan2(me.att.x.y, me.att.y.y) if flat > 0.3 else 0.0
	var k := Vector3(err.y * 1.3, -err.x * 1.3, -tilt * 0.8)            # the turn he wants
	if me.firm > 0.6:                                 # fast, in real air: roll by hand, and pull as hard as it takes to lift the nose there
		g.pad.steer = Vector2(clampf(tilt * 0.8 + me.rates.z * 0.2, -1.0, 1.0), clampf(err.y * 2.5, -1.0, 1.0))
		return
	if me.bare:                                       # nobody stops the turn for him
		k = (k.limit_length(0.5) - me.rates) * 2.5
		g.pad.steer = Vector2(clampf(-k.z, -1.0, 1.0), clampf(k.x, -1.0, 1.0))
		g.pad.rudder = clampf(-k.y, -1.0, 1.0)
	else:
		g.pad.steer = Vector2(clampf(-k.z / 1.2, -1.0, 1.0), clampf(k.x / 0.6, -1.0, 1.0))
		g.pad.rudder = clampf(-k.y / 0.6, -1.0, 1.0)


## No engine: round to a place far out before the runway, then down the steep path. The air brake is the only throttle there is.
func _glide_in(g: Game) -> void:
	var me := g.player
	var p := g.pad
	if lane == 0.0:
		lane = 1.0 if me.position.z > g.field.z else -1.0
		final = false
	var d := (me.position.z - g.field.z) * lane - 470.0
	var x := me.position.x - g.field.x
	var up := me.position.y - me.leg - g.field.y - 0.8
	if not final:
		const OUT := 6500.0
		var start := g.field + Vector3(0, OUT * g.slope() + 260.0, lane * (470.0 + OUT))
		var to := start - me.position
		var flat := Vector2(to.x, to.z).length()
		var drop := clampf(to.y / maxf(flat, 300.0), -0.75, 0.02)
		_to(g, Vector3(to.x, 0, to.z).normalized() + Vector3.UP * (drop + me.aoa * 0.8), 2.5)
		p.brake = me.speed > (190.0 if me.position.y < 6000.0 else 420.0)
		if flat < 1500.0 and to.y > -500.0:
			final = true
		_hands(g)
		return
	var look := 800.0
	var path := maxf(d + 150.0, 0.0) * g.slope()
	var goal := Vector3(g.field.x, 0, me.position.z - lane * look)
	var sink := me.speed * g.slope() * 0.98 + (up - path) * 0.16
	if up < 70.0:                                     # catch it before the ground does
		sink = clampf(up * 0.20, 1.5, 13.0)
	var dir := Vector3(goal.x - me.position.x, 0, goal.z - me.position.z).normalized() + Vector3.UP * (me.aoa * 0.97 - clampf(sink, 1.0, me.speed * 0.5) / maxf(me.speed, 50.0))
	_to(g, dir, 4.0)
	var fastest := clampf(100.0 + d * 0.022, 100.0, 180.0)
	p.brake = me.speed > fastest and up > 25.0
	if not me.gear_out and me.ias * 3.6 < float(g.plane.wheels) * 0.98 and d < 1900.0:
		p.gear = true
	flap_t -= 1.0 / 60.0
	if d < 150.0 and me.notch < 2 and me.ias * 3.6 < float(g.plane.flaps[1]) and flap_t <= 0.0:
		p.flaps = 1
		flap_t = 0.4
	if d < -700.0 or (d < 700.0 and absf(x) > 120.0):
		print("AB        missed the runway: d %d x %d up %d" % [int(d), int(x), int(up)])
	_raw(g)


## Flies by the same stick a person has: roll and pull (or the easy steering with --easy). Looks where it is going.
func _hands(g: Game) -> void:
	var me := g.player
	var low := 0.0
	var heavy := clampf(8.0 / me.gmax, 1.0, 2.2) * clampf(2.6 / me.roll_rate, 1.0, 1.5)      # a bomber needs longer to get out of the way: look further ahead
	for i in range(0, 7):
		var q := me.position + me.vel * i * 0.6 * heavy
		low = maxf(low, g.solid(q.x, q.z))
	var soon := me.position + me.vel * 1.3 * heavy
	var danger := low + 85.0 * heavy - minf(me.position.y, soon.y)
	if danger > 0.0:
		var f := Vector3(me.ahead().x, 0, me.ahead().z).normalized() + Vector3.UP * clampf(0.3 + danger / 110.0, 0.3, 2.2)
		_to(g, f, 3.2)
	_raw(g)


func _raw(g: Game) -> void:
	var me := g.player
	if Snd.aims() and g.view in ["chase", "cockpit"]:
		if me.wheels:
			return
		_mouse(g, g.aim.yaw, g.aim.pitch, heading, 0.35 + 0.13 * float(Snd.opt.aim_speed), 0.3)
		return
	if is_instance_valid(g.boss) and g.boss.alive():             # not through the airship
		var b := g.boss.body.global_transform.orthonormalized()
		for i in range(1, 9):
			var q := b.affine_inverse() * (me.position + me.vel * i * 0.28)
			if Vector2(q.x, q.y).length() < 62.0 and absf(q.z) < 165.0:
				var out_dir := b.basis * (Vector3(q.x, q.y + 12.0, 0).normalized())
				_to(g, me.ahead() * 0.5 + out_dir, 3.2)
				break
	var w := me.want.limit_length(1.0)
	if Snd.easy():
		g.pad.steer = w
		return
	me.want = w
	var most := 0.6125 * Craft.air(me.position.y) * me.speed * me.speed * me.grip * me.more_lift()
	var c := me._autopilot(most, me.vel.normalized())
	if me.bare:                                       # by hand: the wing's angle that gives this pull at this speed
		var carry := maxf(most, 1.0)
		var span := me.reach_of(most)
		var mid := me.middle_of(most)
		var x := clampf(c.y * Craft.G / carry, -0.5, 0.92)
		var k := (x - mid) / maxf(span.y - mid, 0.01) if x > mid else (x - mid) / maxf(mid - span.x, 0.01)
		var r := c.x - me.lopsided * 0.10
		g.pad.steer = Vector2(signf(r) * pow(minf(absf(r), 1.0), 1.0 / 1.4), signf(k) * pow(clampf(absf(k), 0.0, 1.0), 1.0 / 1.45))
		return
	var tilt := atan2(me.att.x.y, me.att.y.y)
	var flat := sqrt(maxf(1.0 - me.att.z.y * me.att.z.y, 0.0))
	var hold := lerpf(cos(tilt), 1.0 / maxf(cos(tilt), 0.26), 1.0 - smoothstep(1.15, 1.5, absf(tilt))) * flat
	var y := inverse_lerp(hold, me.gmax, c.y) if c.y > hold else -inverse_lerp(hold, me.gmin, c.y)
	g.pad.steer = Vector2(signf(c.x) * pow(absf(c.x), 0.69), signf(y) * pow(clampf(absf(y), 0.0, 1.0), 0.8))


## The same moment with other sizes of pixels: --sizes 420,720,1440 (about so many lines).
func _each_size(where: String, nth: int) -> void:
	m.set_process(false)
	for l in (o.sizes as String).split(","):
		Look.lines = float(l)
		m._fit()
		m.game.world.view(m.game.cam.fov, m.sv.size.y)
		for i in 3:
			await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png("%s/s%03d_%s.png" % [where, nth, l])
	Look.lines = float((o.sizes as String).split(",")[0])
	m._fit()
	m.set_process(true)


func after(dt: float) -> void:
	frames += 1
	if m.screens.up and m.screens.page == "wave" and m.screens.t > 0.6:
		print("AB %6.1f WAVE %d BEATEN: %s, buildings %d, tons %d, hull %d, jets %d" % [m.game.clock, m.game.siege.beaten, m.game.siege.title, m.game.razed, int(m.game.town.tons), int(m.game.hull), m.game.jets])
		m.screens.sel = 0 if m.game.siege.beaten < int(o.get("waves", "99")) else 2
		m.screens._ok()
	var t := RenderingServer.viewport_get_measured_render_time_gpu(m.sv.get_viewport_rid())
	gpu += t
	if o.has("log") and t > maxf(worst, 2.0):        # (which moment was it?)
		print("AB  %6.1f dearest picture so far: %.1f ms, seat %s" % [clock, t, m.game.ship.seat if m.game.ship.aboard() else m.game.seats.at])
	worst = maxf(worst, t)
	cpu += m.think_ms
	cpu_top = maxf(cpu_top, m.think_ms) if frames > 60 else 0.0
	if o.has("shots"):
		var s: PackedStringArray = (o.shots as String).split(",")
		var every := float(s[1]) if s.size() > 1 else 2.0
		var c := clock if m.game.state != "demo" else float(frames) * dt
		if (o.has("from") and c < float(o.from)) or (o.has("camonly") and not (m.game.strike and m.game.strike.watching)):
			c = last_shot
		if c - last_shot >= every:
			last_shot = c
			if o.has("sizes"):
				_each_size(s[0], n)
			else:
				m.get_viewport().get_texture().get_image().save_png("%s/s%03d.png" % [s[0], n])
			n += 1
	if o.has("war") and m.screens.up and m.screens.res.has("isle") and m.game != counted and not ended and m.game.state in ["won", "lost"]:
		counted = m.game
		_war_goes_on(m.screens.res)
	elif m.screens.up and (m.screens.page == "debrief" or m.screens.res.has("isle")) and not ended and not o.has("war"):
		ended = true
		m.screens.res["hurt"] = m.game.hurt_by
		print("AB RESULT ", JSON.stringify(m.screens.res))
		if m.game.ship.on:
			var s := m.game.ship
			print("AB SEA %s hull %d water %.1f %s, through %d lost %d of %d, big one %s, deck %s, help %s, salvos %d hits %d of %d, hurt by %s" % ["WON" if m.screens.res.won else "LOST", int(s.hull), s.water[0] + s.water[1] + s.water[2], "SUNK" if s.sinking >= 0.0 else "afloat",
				s.sea.many("through"), s.sea.many("lost"), s.sea.ships.size(), s.sea.last_word, ",".join(SeaFight.plan.deck), s.sea.help, s.salvos, s.hits, m.game.fired, str(m.game.hurt_by)])
	if ended:
		end_t += dt
	if (ended and end_t > (2.5 if o.has("shots") else 0.1)) or clock > float(o.get("secs", "400")) or float(frames) * dt > float(o.get("secs", "400")) * 2.0 + 60.0:
		print("AB END clock %.0f frames %d gpu avg %.2f ms worst %.2f ms, thinking avg %.2f ms worst %.2f ms, puffs %d, nodes %d" % [clock, frames, gpu / frames, worst, cpu / frames, cpu_top, m.game.fx.next, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
		m.get_tree().quit()
