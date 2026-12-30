class_name Beach
extends Node3D
## What only the missions of the island war have: our landing ships and the transports behind them, their landing ships, everything we have built
## on the island (and its electricity), the flight there, and the flag. orders.gd writes the steps, isles.gd gets the result (report).

const DEEP := -4.0                # a landing ship needs so much water
const LANES := [0.0, -90.0, 90.0, -180.0, 180.0, -270.0, 270.0, -360.0, 360.0]
const OUT := 2500.0               # so far off the beach our ships come into the story
const BUILT := {"flak": "flak", "coast": "coast", "sam": "sam", "radar": "mast", "power": "gen", "tanks": "guard", "depot": "store"}      # Supply.KINDS -> Foe.TYPES
const PARK := -56.0               # where a transport stops beside the runway

var g: Game
var on := ""                      # "landing" or "invasion" while there is one
var age := 0.0
var way := Vector2.UP             # from the island's middle out to sea
var edge := 0.0                   # so far out the beach lies
var open := 0.0                   # ... and so far out there is nothing but water
var found := false
var ships: Array[Foe] = []        # those that want to land, ours or theirs
var fate: Array[String] = []      # "", "ashore" or "lost", for each
var cargo: Array[Foe] = []        # transports still in the air
var came := 0                     # transports that got through
var due: Array = []               # [seconds, what comes then]: the enemy's answer, and the transports
var skip_t := 0.0
var hushed := false               # the line that says how to skip the flight: put away
var taken := false
var held := false
var pole: MeshInstance3D
var crates: Array = []            # under their parachutes: [node, chute]
var post: Post                    # the gun the player sits at, and the big shells
var posts: Array[Foe] = []        # what we have built, in the order of the island's list
var gear: Array[Foe] = []         # the oil field, the refinery, the launch site, the factory
var escort: Foe                   # the destroyer that came along
var out_of_power := false
var runways := {}                 # site -> the runway we have built there, to look at (the one we land on now is game.strip)
var look_t := 0.0
var field_gun: Foe                # a coast gun the crews have pulled to the beach, only for this battle


func _init(game: Game) -> void:
	g = game
	post = Post.new(game)
	add_child(post)


# ---------------------------------------------------------------- the place

## From which side ships can come: [the way out to sea (east, south), how far from the middle the water's edge is, how far out it is all water].
static func find(c: Vector3) -> Array:
	var best := [Vector2.UP, 1e9, 0.0]
	for free: float in [7200.0, 6000.0, 4900.0, 3900.0]:
		for i in 72:
			var to := Vector2.from_angle(i * TAU / 72.0)
			var at := edge_of(c, to, 0.0, free)
			if at < float(best[1]) - 200.0 * float(best[2] > free) and at < free - 2600.0 and maxf(edge_of(c, to, -200.0, free), edge_of(c, to, 200.0, free)) < at + 420.0:
				best = [to, at, free]
	return best


## Coming in from the open sea in this lane: how far from the middle there is no water any more.
static func edge_of(c: Vector3, to: Vector2, beside: float, free: float) -> float:
	var off := to.orthogonal() * beside
	var r := free
	while r > 60.0:
		if World.land(c.x + to.x * r + off.x, c.z + to.y * r + off.y) > DEEP:
			return r
		r -= 30.0
	return r


func look() -> void:
	if found:
		return
	found = true
	var b: Array = g.data.isle.way if g.data.has("isle") and g.data.isle.has("way") else find(g.middle)      # (they come where our guns see least: cover.gd)
	way = b[0]
	edge = b[1]
	open = b[2]


## So much water lies off the beach.
func room() -> float:
	look()
	return open - edge


## The lanes that are water all the way in, for so many ships that start so far out.
func _lanes(n: int, far: float) -> Array:
	look()
	var good: Array = LANES.filter(func(x: float) -> bool: return edge_of(g.middle, way, x, edge + far) < edge + 700.0)
	if good.is_empty():
		good = [0.0]
	var many := good.size()
	for i in range(many, n):                          # (narrow water: between the others)
		good.append(good[i % many] + 45.0)
	return good.slice(0, n)


## A place on the water: so far off the beach, so far beside the middle lane.
func off(far: float, beside := 0.0) -> Vector3:
	look()
	var p := way * (edge + far) + way.orthogonal() * beside
	return g.middle + Vector3(p.x, -g.middle.y, p.y)


## Before anything else happens: which islands lie around, and the flag over this one.
func begin() -> void:
	var isle: Dictionary = g.data.isle
	for q: Array in isle.others:
		var at := World.near(Stage.site_at(q[0]), g.middle)
		if at.distance_to(g.middle) < 15000.0:
			var m := Models.make("airfield" if int(q[1]) == Isles.OURS else "yard_strip", 1.0, 0.0, false)
			if int(q[1]) != Isles.OURS:
				(m.material_override as ShaderMaterial).set_shader_parameter("ground_k", 1.0)
			m.position = at + Vector3(0, 0.3, 0)
			add_child(m)
			if int(q[1]) == Isles.OURS:
				runways[q[0]] = m
	if isle.has("run"):                               # out at sea there is nothing to hoist one on
		return
	_flag("flag_x" if isle.plan in ["blind", "cut", "low", "raid"] else "flag")


func _flag(which: String) -> void:
	if pole:
		pole.queue_free()
	pole = Models.make(which, 2.4, 0.0)
	pole.position = g.middle + Vector3(-62, 0, -40)
	pole.position.y = World.floor_y(pole.position.x, pole.position.z)
	add_child(pole)


# ---------------------------------------------------------------- the steps

## Does one of the steps that only these missions have. True = go on.
func step(s: Dictionary) -> bool:
	if s.has("trip"):
		return _trip(float(s.trip))
	if s.has("run") or s.has("through"):              # a supply run
		return g.convoy.step(s)
	if s.has("airraid") or s.has("stopped"):
		return g.raiders.step(s)
	if s.has("ours"):
		_our_posts()
		return true
	if s.has("man"):
		_pull_a_gun()
		if not post.man():
			g.lose("i33")
		return true
	if s.has("bombed"):
		_bombers_were_here(float(s.bombed))
		return true
	if s.has("landing"):
		if on == "":
			_send_ours(int(s.landing), int(s.planes), int(s.force))
			if s.get("destroyer", false):
				_send_destroyer()
		return _landed()
	if s.has("take"):
		_take()
		return true
	if s.has("invasion"):
		_send_theirs(s)
		return true
	if s.has("repelled"):
		g.goal_of = "invader"
		if fate.count("") > 0 or (fate.count("ashore") >= lose_at() and not drill()) or g.state != "fly":
			return false
		held = true
		due.clear()
		_they_leave()
		g.goal_of = ""
		return true
	return true


## The way there. Holding the look button skips it, a tap puts the line away that says so (Hud._corner).
func _trip(far: float) -> bool:
	g.goal_of = "trip"
	var to := g.middle - g.player.position
	to.y = 0.0
	if to.length() < far:
		g.goal_of = ""
		return true
	if g.state != "fly" or g.player.wheels:
		return false
	var held_t := skip_t
	skip_t = skip_t + g.step_dt if g.pad.look and not g.strike.watching and not g.choice.takes_look() else 0.0      # (with a target picked the button shows that one)
	if held_t > 0.0 and skip_t == 0.0 and not g.strike.watching:
		hushed = true
	if skip_t < 0.8:
		return false
	var at := g.middle - to.normalized() * (far - 60.0)
	var low := 0.0
	for i in 6:                                       # not into a hill
		var q := at + to.normalized() * i * 240.0
		low = maxf(low, World.floor_y(q.x, q.z))
	at.y = maxf(low + 420.0, 900.0 if g.plane.has("gunship") else 620.0)
	var was := g.player.position
	g.player.position = at
	g.player.face(to.normalized())
	g.player.speed = maxf(g.player.speed, g.player.cruise)
	g.hands.fresh_in_the_air()
	g.aim.reset()
	g.a_lag = g.player.frame
	g.b_lag = g.player.frame
	g.cut = 1.0
	if is_instance_valid(g.wing):
		g.wing.position += at - was
		g.wing.face(to.normalized())
	g.goal_of = ""
	return true


# ---------------------------------------------------------------- what we have built

## Everything on an island of ours, where the map shows it.
func _our_posts() -> void:
	look()
	var sea := Vector3(way.x, 0, way.y)
	for p: Array in g.data.isle.posts:
		posts.append(_put(BUILT[p[0]], p[1], sea))
		posts.back().improve(int(p[2]))
	for q: Array in g.data.isle.gear:
		gear.append(_put(q[0], Vector2(q[1], q[2]), Vector3.FORWARD.rotated(Vector3.UP, float(q[3]) if q.size() > 3 else 0.0)))
	relight(true)


## MAN THE GUNS, but no big gun of ours sees the beach they are coming to: the crews pull one there. (It has its own power, and is no part of
## the island afterwards.)
func _pull_a_gun() -> void:
	var isle: Dictionary = g.data.isle
	var guns: Array = isle.posts.filter(func(p: Array) -> bool: return p[0] == "coast").map(func(p: Array) -> Vector2: return p[1])
	if not out_of_power and guns.any(func(p: Vector2) -> bool: return Cover.under_fire(g.data.near, isle.way, [p]) > 90.0):
		return
	field_gun = _put("coast", Cover.best_for(g.data.near, isle.way, isle.posts), Vector3(way.x, 0, way.y))
	_say_once("i44")


func _put(type: String, p: Vector2, to: Vector3) -> Foe:
	var f := g.spawn(type, g.middle + Vector3(p.x, 0, p.y), to)
	f.side = 0
	f.settle()
	f.show_body(0.0, g.fx.now)
	return f


func standing(what: String) -> int:
	var n := 0
	for f in posts:
		n += int(is_instance_valid(f) and f.alive() and f.type == BUILT[what])
	return n


## Is there still enough electricity? (Everything that needs some goes dark together.)
func relight(first := false) -> void:
	if posts.is_empty():
		return
	var makes := 0
	var needs := 0
	for k: String in BUILT:
		var each := int(Supply.KINDS[k].power)
		makes += maxi(each, 0) * standing(k)
		needs += maxi(-each, 0) * standing(k)
	var now := needs > makes
	if now == out_of_power and not first:
		return
	out_of_power = now
	for i in posts.size():
		var f := posts[i]
		if is_instance_valid(f) and f.alive() and int(Supply.KINDS[g.data.isle.posts[i][0]].power) < 0:
			f.dark = now
			for m in f.mats:
				m.set_shader_parameter("glow", -0.64 if now else 0.0)
	if now:
		g.say_feed("NO POWER: %s" % ("TOO MUCH HANGS ON THE GENERATORS" if first else "COAST GUNS, LAUNCHERS AND RADAR ARE DEAD"), Pix.RED)
		if not first:
			_say_once("i30")
			Snd.play("empty", -4.0, 0.6)
	elif not first:
		g.say_feed("THE POWER IS BACK", Pix.GREEN)


## Is there a radar for our launchers?
func eyes() -> bool:
	return standing("radar") > 0 and not out_of_power


## Can this coast gun see that ship? (Asked now and then for each gun, not at every frame.)
func in_sight(f: Foe, ship: Foe) -> bool:
	var c := g.middle
	return Cover.sees(c, Vector2(f.position.x - c.x, f.position.z - c.z), "coast", Vector2(ship.position.x - c.x, ship.position.z - c.z), Cover.SHIP)


func any_post() -> Foe:
	var all := posts.filter(func(f: Foe) -> bool: return is_instance_valid(f) and f.alive())
	return all.pick_random() if not all.is_empty() else null


## What their bombers want most: the generators, then what the island is good for; null = the runway.
func _dearest(i: int) -> Foe:
	if i % 3 == 0:
		for f in posts:
			if is_instance_valid(f) and f.alive() and f.type == "gen":
				return f
	if i % 3 != 2 and not gear.is_empty() and is_instance_valid(gear[0]) and gear[0].alive():
		return gear[0]
	return null


## One of their bombers has let go over this.
func bombed(f: Foe) -> void:
	var at := f.position
	g.say_feed("BOMBS ON THE %s" % f.t.title, Pix.RED)
	for i in 5:
		var q := at + Vector3(randf_range(-55, 55), 3, randf_range(-55, 55))
		var tw := create_tween()
		tw.tween_interval(0.22 * i + 1.0)
		tw.tween_callback(func() -> void:
			g.fx.boom(q, 24.0)
			g.bang(q, 1.0))
	var last := create_tween()
	last.tween_interval(1.5)
	last.tween_callback(func() -> void:
		for o: Foe in posts + gear:
			if is_instance_valid(o) and o.alive() and o.position.distance_to(at) < 60.0:
				g.harm(o, 9999.0, o.position, false))


## Our bombers have been here before us: some of the guns are gone, and maybe there is a hole in the runway.
func _bombers_were_here(share: float) -> void:
	for f in g.foes.duplicate():
		if f.side == 1 and f.alive() and (f.type in ["flak", "sam"] and randf() < share):
			g.harm(f, 9999.0, f.position, false)
	if randf() < 0.5:
		for f in g.foes.duplicate():
			if f.type == "runway" and f.alive() and randf() < 0.4:
				g.harm(f, 9999.0, f.position, false)


## So many of their ships ashore, and the island is gone: two, and one more for each group of tanks that still stands.
func lose_at() -> int:
	return 2 + standing("tanks")


# ---------------------------------------------------------------- ships

## One of our destroyers comes along and shoots at whatever goes for the landing ships.
func _send_destroyer() -> void:
	var f := g.spawn("destroyer", g._sea_spot(off(minf(OUT + 300.0, open - edge), 380.0), 30.0, 0), Vector3(-way.x, 0, -way.y))
	f.side = 0
	f.goal = _berth(700.0, 380.0)
	f.mode = "sail"
	f.cruise = 22.0
	f.speed = f.cruise
	escort = f
	g.say_feed("OUR DESTROYER IS WITH THE SHIPS", Pix.BLUE)
	_say_once("i35")


## Three ships of ours with everything an airfield needs, and the enemy's answer.
func _send_ours(n: int, planes: int, force: int) -> void:
	on = "landing"
	age = 0.0
	var lanes := _lanes(n, OUT)
	for i in n:
		_ship("lander", lanes[i], OUT + 60.0 * i)
	g.goal_of = "hunter"
	due = [[4.0, "boats", 1 + int(force / 2.0)], [26.0, "jets", mini(1 + int(force / 2.0), 3)], [44.0, "cargo", planes], [66.0, "jets", mini(int(force / 2.0), 2)]]
	if force > 3:
		due.append([44.0, "boats", 1])
	g.strike.launch = {}                              # nobody takes off from under our guns


func _send_theirs(s: Dictionary) -> void:
	on = "invasion"
	age = 0.0
	var far := minf(float(s.far), room() - 130.0)
	var lanes := _lanes(int(s.invasion), far)
	for i in int(s.invasion):
		_ship("lander_x", lanes[i], far + 130.0 * (i % 3) - 130.0)
		ships[i].cruise *= clampf(far / float(s.far), 0.5, 1.0)      # (where there is less water they take their time)
		if g.data.isle.plan in ["guns", "drill"]:     # one after another
			ships[i].cruise *= 1.0 - 0.45 * i / float(s.invasion)
		elif i >= 3:                                  # the fourth and those after it are a second wave: five at once were more than anybody could stop
			ships[i].cruise *= 0.62
	g.goal_of = "invader"
	due = [[2.0, "guard", int(s.escort)], [16.0, "jets", 1 + int(int(s.invasion) / 3.0)], [48.0, "bombers", int(s.bombers)], [95.0, "jets", 1 + int(int(s.invasion) / 4.0)]]
	if int(s.invasion) > 4:
		due.append([130.0, "bombers", 1])
	if posts.size() > 2:                              # they have seen that somebody has been building
		due.append([30.0, "raiders", 1 + int(posts.size() > 7)])
	if field_gun == null and standing("coast") > 0 and not out_of_power and Cover.under_fire(g.data.near, g.data.isle.way, g.data.isle.posts.filter(func(p: Array) -> bool: return p[0] == "coast").map(func(p: Array) -> Vector2: return p[1])) < 40.0:
		_say_once("i41")


## So near the beach, so far beside the middle lane, but still on the water.
func _berth(near: float, beside: float) -> Vector3:
	var at := edge_of(g.middle, way, beside, minf(edge + 3600.0, open))
	return off(maxf(near, at - edge + 140.0), beside)


func _ship(type: String, beside: float, far: float) -> void:
	var from := off(far, beside)
	var at := edge_of(g.middle, way, beside, edge + far)       # where this lane ends
	if at > edge + 700.0 or at < 100.0:
		at = edge
	var f := g.spawn(type, from, Vector3(-way.x, 0, -way.y))
	f.goal = off(at - edge + 26.0, beside)
	f.mode = "sail"
	f.side = 1 if type == "lander_x" else 0
	f.tag = "invader" if f.side == 1 else ""
	f.speed = f.cruise
	ships.append(f)
	fate.append("")


## The flag goes up. What guns they left shoot for us now, and nobody of theirs takes off any more.
func _take() -> void:
	taken = true
	on = ""
	g.strike.launch = {}
	for f in g.foes:
		if f.kind == "site" and f.side == 1:
			f.side = 0
			f.dark = f.type != "flak"
	_they_leave()
	_flag("flag")
	pole.position.y -= 38.0
	var tw := create_tween()
	tw.tween_property(pole, "position:y", pole.position.y + 38.0, 5.0)
	g.goal_of = ""
	g.say("i25" if g.data.isle.last else ("i16" if runway_gone() else "i15"))
	g.say_feed("%s IS OURS" % g.data.name, Pix.GREEN)
	g.banner = "%s IS OURS" % g.data.name
	g.banner_t = 4.5
	Snd.sting("win")
	if not no_strip() and not g.player.wheels:        # ours to land on, with their sheds still beside it. (Unless he stands on our old one.)
		g.settle_home(g.data.near, g.middle)
		g.strip.visible = false


## They have nothing left to look for here.
func _they_leave() -> void:
	for f in g.foes:
		if f.side == 1 and f.kind != "site":
			f.fled = true
			f.tag = ""
			if f.kind == "sea":
				f.goal = off(room())


## Every runway of ours that is whole (or good enough for this plane): [site, where].
func our_runways() -> Array:
	var isle: Dictionary = g.data.get("isle", {})
	if isle.is_empty():
		return []
	var me := g.player.position
	var out := []
	if not isle.nowhere:
		out.append([g.data.home, World.near(Stage.site_at(g.data.home), me)])
	for q: Array in isle.others:
		if int(q[1]) == Isles.OURS and (q[2] or g.kit.any_strip()) and q[0] != g.data.home:
			out.append([q[0], World.near(Stage.site_at(q[0]), me)])
	if g.data.near != g.data.home and not no_strip() and (taken or not isle.plan in ["blind", "cut", "low", "raid", "hunt"]):
		out.append([g.data.near, g.middle])
	return out


## Home is wherever we are nearest to: every runway of ours has a crew, bombs and fuel. (Not while we stand on one.)
func _nearest_runway(dt: float) -> void:
	look_t -= dt
	if look_t > 0.0 or g.state != "fly" or g.player.wheels or g.seats.at == "post" or not g.data.has("isle") or rocket():
		return
	look_t = 0.6
	var best := []
	var least := Vector2(g.field.x - g.player.position.x, g.field.z - g.player.position.z).length() * 0.85      # (it does not change its mind halfway)
	for q: Array in our_runways():
		var off := Vector2((q[1] as Vector3).x - g.player.position.x, (q[1] as Vector3).z - g.player.position.z).length()
		if off < least and q[0] != g.home_at:
			least = off
			best = q
	if best.is_empty():
		return
	var was := g.home_at
	if g.strip.visible:                               # the old one stays where it is, only somebody else draws it
		if not runways.has(was):
			var m := Models.make("airfield", 1.0, 0.0, false)
			m.position = g.strip.position
			add_child(m)
			runways[was] = m
		runways[was].position = g.strip.position
		runways[was].visible = true
	g.settle_home(best[0], best[1])
	if runways.has(best[0]):
		runways[best[0]].visible = false
	if best[0] == g.data.near and taken:              # (their sheds still stand beside it)
		g.strip.visible = false
	if g.goal_of == "home":
		g.goal_text = "LAND AT %s" % Sorties.home_name(g.home_at)
	g.say_feed("NEAREST AIRFIELD: %s" % Sorties.home_name(g.home_at), Pix.BLUE)


func bombs_it_takes() -> int:
	return Supply.TARMAC_HOLDS + int(g.data.isle.get("tarmac", 0))


## Nobody can land here: they bombed it, or we did.
func runway_gone() -> bool:
	if not g.data.isle.plan in ["blind", "cut", "low", "raid"]:
		return not g.data.isle.strip or g.base_hits >= bombs_it_takes()
	return not g.data.isle.strip or g.count("runway") <= 2


## ... not even with this plane.
func no_strip() -> bool:
	return runway_gone() and not g.kit.any_strip()


# ---------------------------------------------------------------- every frame

func tick(dt: float) -> void:
	_crates(dt)
	post.tick(dt)
	_nearest_runway(dt)
	if on in ["", "convoy"]:                          # (convoy.gd counts its own)
		return
	var goes_on := not g.state in ["won", "lost", "demo"]
	age += dt
	for d: Array in due.duplicate() if goes_on else []:
		if age >= float(d[0]):
			due.erase(d)
			_comes(d[1], int(d[2]))
	for i in range(cargo.size() - 1, -1, -1):         # (in time: whoever is shot down is gone for good a few seconds later)
		if not cargo[i].alive() or cargo[i].mode in ["parked", "gone"]:
			cargo.remove_at(i)
	for i in ships.size():
		if fate[i] != "":
			continue
		var f := ships[i]
		if not is_instance_valid(f) or not f.alive():
			fate[i] = "lost"
			if on == "landing" and goes_on:
				g.say_feed("WE LOST A SHIP", Pix.RED)
				if fate.count("lost") < ships.size():
					_say_once("i13")
				else:
					g.lose("i17")
		elif f.mode == "ashore":
			fate[i] = "ashore"
			_ashore(f)
	if goes_on and on == "invasion" and not held and not drill() and fate.count("ashore") >= lose_at():
		g.lose("i24" if not g.data.isle.last else "i26")


func _ashore(f: Foe) -> void:
	var n := fate.count("ashore")
	var tint := Color(0.35, 0.95, 0.45) if f.side == 0 else Color(0.95, 0.25, 0.2)
	for i in 14:                                      # smoke that says: here
		g.fx.puff(f.position + f.ahead() * 44.0 + Vector3.UP * 4.0, Vector3(randf_range(-5, 5), randf_range(8, 20), randf_range(-5, 5)), 4.0, randf_range(18, 30), randf_range(5.0, 9.0), tint, 0, 4.0, 0.4)
	if on == "landing":
		g.say_feed("SHIP ASHORE  %d" % n, Pix.GREEN)
		_say_once("i14")
	else:
		f.side = 0                                    # it has done what it came for: nothing to shoot at any more
		f.tag = ""
		g.say_feed("THEY ARE ASHORE  %d OF %d" % [n, lose_at()], Pix.RED)
		if n < lose_at() and not drill():
			_say_once("i22")


func _say_once(id: String) -> void:
	if not g.used.has(id):
		g.used[id] = true
		g.say(id)


## Ships and transports have all arrived, or never will.
func _landed() -> bool:
	return fate.count("") == 0 and fate.count("ashore") > 0 and due.is_empty() and cargo.is_empty() and g.state == "fly"


## Whatever of ours their rounds can hit now.
func exposed() -> Array[Foe]:
	if on in ["landing", "convoy"]:
		var some := afloat()
		if is_instance_valid(escort) and escort.alive():
			some.append(escort)
		if g.ship.afloat():
			some.append(g.ship.foe)
		return some
	var out: Array[Foe] = []
	for f in posts:
		if is_instance_valid(f) and f.alive():
			out.append(f)
	if field_gun and field_gun.alive():
		out.append(field_gun)
	return out


## Everything of ours that is on its way.
func afloat() -> Array[Foe]:
	var out: Array[Foe] = []
	for i in ships.size():
		if fate[i] == "" and is_instance_valid(ships[i]) and ships[i].side == 0 and ships[i].alive():
			out.append(ships[i])
	for f in cargo:
		if f.alive() and f.mode == "cargo":
			out.append(f)
	return out


func _comes(what: String, n: int) -> void:
	if n <= 0:
		return
	match what:
		"boats":
			for i in n:
				var side := -1.0 if (i + int(age)) % 2 == 0 else 1.0
				var f := g.spawn("gunboat", g._sea_spot(off(1500.0 + 260.0 * i, side * 1150.0), 60.0, i), Vector3(-way.orthogonal().x * side, 0, -way.orthogonal().y * side))
				f.mode = "stalk"
				f.tag = "hunter"
			_say_once("i10" if g.data.wing else "i28")
		"guard":                                      # gunboats beside their landing ships
			for i in n:
				var f := g.spawn("gunboat", g._sea_spot(off(minf(3200.0, open - edge - 300.0), 330.0 * (1.0 if i % 2 == 0 else -1.0)), 40.0, i), Vector3(-way.x, 0, -way.y))
				f.goal = _berth(500.0, 420.0 * (1.0 if i % 2 == 0 else -1.0))
				f.mode = "sail"
		"jets":
			if g.data.has("gusts"):                   # (in a storm half of them stay on the ground)
				n = n / 2
			var from := off(minf(3600.0, open - edge)) + Vector3(randf_range(-700, 700), 620, randf_range(-700, 700))
			for i in n:
				var f := g.spawn("viper" if g.skill < 0.5 or i > 0 else "hornet", from + Vector3(way.orthogonal().x, 0, way.orthogonal().y) * 80.0 * i, Vector3(-way.x, 0, -way.y))
				if on == "landing":
					f.tag = "hunter"
					f.prey = any_of_ours(true)
			if on == "landing":
				_say_once("i11" if g.data.wing else "i29")
		"bombers":
			for i in n:
				var f := g.spawn("bomber", off(minf(5200.0, open - edge)) + Vector3(way.orthogonal().x * 160.0 * i, 560.0, way.orthogonal().y * 160.0 * i), Vector3(-way.x, 0, -way.y))
				f.goal = g.field + Vector3(0, 520, 0)
				f.tag = "invader"
				f.prey = _dearest(i + int(age > 100.0))
				if f.prey:
					f.goal = f.prey.position + Vector3(0, 520, 0)
			_say_once("i32" if posts.any(func(f: Foe) -> bool: return is_instance_valid(f) and f.alive() and f.type == "gen") else "i21")
		"raiders":                                    # fighters that go for the guns
			var from := off(minf(3900.0, open - edge)) + Vector3(randf_range(-900, 900), 560, randf_range(-900, 900))
			for i in n:
				var f := g.spawn("viper", from + Vector3(way.orthogonal().x, 0, way.orthogonal().y) * 90.0 * i, Vector3(-way.x, 0, -way.y))
				f.tag = "raider"
				f.prey = any_post()
		"cargo":
			for i in n:
				_send_cargo(i)
			_say_once("i12")


## One of our ships or transports that is still on its way. For whoever is looking for one.
func any_of_ours(planes := false) -> Foe:
	var all := afloat()
	if not planes:
		all = all.filter(func(f: Foe) -> bool: return f.kind == "sea")
	return all.pick_random() if not all.is_empty() else null


# ---------------------------------------------------------------- the transports

## They come in along the runway from the side that is free of hills, or drop what they have if it can't be used.
func _send_cargo(i: int) -> void:
	var name_of := "Haven" if g.data.near == "field" else str(g.data.near)
	var sides: Array = []
	for q: Dictionary in World.sites.grounds:
		if q.name == name_of:
			sides = q.free
	var s := 1.0 if sides.has("south") else -1.0
	var lands := not sides.is_empty() and not runway_gone()
	var from := g.middle + Vector3(0, 0, s * (3900.0 + 620.0 * i))
	if not lands:                                     # over the beach, the way the ships came
		from = off(2600.0 + 500.0 * i, 60.0 * i)
	from.y = g.middle.y + (330.0 if lands else 300.0)
	var to := g.middle + (Vector3(0, 0, s * 400.0) if lands else Vector3.ZERO) - from
	var f := g.spawn("cargo", from, Vector3(to.x, 0, to.z).normalized())
	f.side = 0
	f.position = from
	f.mode = "cargo"
	f.goal = g.middle + Vector3(0, 0, s * 400.0) if lands else Vector3.INF
	f.speed = 92.0
	f.lane = Vector3(PARK, 0, -s * (250.0 - 130.0 * i))      # where it stops
	cargo.append(f)


## Flies one transport: down to the runway and off to its side, or straight over the island and home again.
func bring_in(f: Foe, dt: float) -> void:
	f.twirl += dt
	if f.goal == Vector3.INF:
		var low := 0.0
		for i in 5:
			var q := f.position + f.vel * i * 1.5
			low = maxf(low, World.floor_y(q.x, q.z))
		f.vel = f.ahead() * f.speed + Vector3.UP * clampf((low + 190.0 - f.position.y) * 0.25, -9.0, 16.0)
		f.position += f.vel * dt
		f.bank = 0.0
		f.att = f.frame
		var d := Vector2(f.position.x - g.middle.x, f.position.z - g.middle.z).length()
		if d < 190.0 and not f.flip:                  # (flip: it has dropped its load)
			f.flip = true
			came += 1
			g.say_feed("SUPPLIES DROPPED", Pix.GREEN)
			for i in 3:
				_drop(f.position - f.ahead() * 45.0 * i + Vector3.DOWN * 8.0)
		if f.flip and d > 2600.0:
			f.mode = "gone"
			f.fled = true
		return
	var s := signf(f.goal.z - g.middle.z)             # it comes from this side
	var z := (f.position.z - g.middle.z) * s          # so far along the runway's line, its middle = 0
	var ground := g.middle.y + 0.8 + 3.1
	if z > 330.0:                                     # still in the air: down a slope that ends on the runway
		var y := ground + maxf(z - 330.0, 0.0) * 0.088
		f.speed = maxf(f.speed - 3.0 * dt, 66.0)
		f.vel = Vector3(0, (y - f.position.y) / maxf(dt, 0.001) * 0.05, -s * f.speed)
		f.position += Vector3(0, 0, f.vel.z) * dt
		f.position.y = lerpf(f.position.y, y, 1.0 - exp(-3.0 * dt))
		f.position.x = lerpf(f.position.x, g.middle.x, 1.0 - exp(-1.2 * dt))
		f.frame = Basis.looking_at(Vector3(0, -0.02 if z > 520.0 else 0.05, -s).normalized(), Vector3.UP)
	else:
		var left := z - f.lane.z * s                  # to where it stops
		f.speed = move_toward(f.speed, clampf(left * 0.22, 0.0, 66.0), 13.0 * dt)
		if left < 2.0 or f.speed < 0.6:
			f.speed = 0.0
			f.vel = Vector3.ZERO
			f.mode = "parked"
			came += 1
			g.say_feed("TRANSPORT LANDED", Pix.GREEN)
			return
		var aside := smoothstep(260.0, 40.0, left) * f.lane.x      # off the runway while it still rolls
		var was := f.position.x
		f.position.z -= s * f.speed * dt
		f.position.x = lerpf(f.position.x, g.middle.x + aside, 1.0 - exp(-2.5 * dt))
		f.position.y = lerpf(f.position.y, World.floor_y(f.position.x, f.position.z) + 3.1 + 0.8 * smoothstep(40.0, 20.0, absf(f.position.x - g.middle.x)), 1.0 - exp(-6.0 * dt))
		f.vel = Vector3((f.position.x - was) / maxf(dt, 0.001), 0, -s * f.speed)
		f.frame = Basis.looking_at(Vector3(clampf(f.vel.x / maxf(f.speed, 8.0), -0.5, 0.5), 0, -s).normalized(), Vector3.UP)
	f.att = f.frame
	f.bank = 0.0


func _drop(at: Vector3) -> void:
	var box := Models.make("crate", 1.6, 0.0)
	var chute := Models.make("chute", 1.5, 0.0)
	box.position = at
	chute.position = Vector3(0, (3.4 * 1.5 + 3.0 * 1.6) / 1.6, 0)
	chute.scale = Vector3.ONE * 1.5 / 1.6
	box.add_child(chute)
	add_child(box)
	crates.append([box, chute])


func _crates(dt: float) -> void:
	for q: Array in crates.duplicate():
		var b: Node3D = q[0]
		b.position += Vector3(2.0, -11.0, 1.0) * dt
		b.rotation.z = sin(b.position.y * 0.08) * 0.10
		var low := World.floor_y(b.position.x, b.position.z)
		if b.position.y <= low:
			b.position.y = low
			b.rotation.z = 0.0
			(q[1] as Node3D).queue_free()
			crates.erase(q)


# ---------------------------------------------------------------- how it went

## Has the day been won, whatever happens to the player afterwards?
func reached() -> bool:
	if rocket():
		return g.trident.land_v > 0.0 if g.data.isle.plan != "shuttle" else g.kit.home
	if g.ship.on:
		return g.ship.sea.over() and g.ship.sea.won()
	if g.data.isle.has("run"):
		return not g.convoy.ships.is_empty() and g.convoy.many("") == 0 and g.convoy.won()
	if g.data.isle.plan == "intercept":
		return g.raiders.won()
	if on != "" and fate.count("") == 0 and (fate.count("ashore") < lose_at() if on == "invasion" else fate.count("ashore") > 0):
		return true
	return taken or held or g.data.isle.plan == "raid" and bool(g.data.isle.works) and g.count("works") == 0 or g.kit.reached()


## Only practice?
func drill() -> bool:
	return g.data.isle.plan == "drill"


## Is this day about the big rocket?
func rocket() -> bool:
	return g.data.isle.plan in Supply.CARRIES


## Is what the rocket was for done, whatever comes home?
func up_there() -> bool:
	return g.trident.dropped if g.data.isle.plan != "shuttle" else g.kit.sent


func _in_ruins(type: String) -> bool:
	return gear.any(func(f: Foe) -> bool: return is_instance_valid(f) and f.type == type and not f.alive())


func outcome() -> String:
	if g.data.isle.plan == "shuttle":
		return ("THEIR SATELLITE IS GONE" if g.data.isle.theirs else "OUR SATELLITE LASTS LONGER") + (", THE SHUTTLE IS LOST" if not g.kit.home else "") if g.kit.sent else "THE SHUTTLE IS HOME"
	if rocket():
		return ("THE SATELLITE IS UP" if g.data.isle.plan == "sat" else "THE CRATES ARE ON THEIR WAY") + (", THE BOOSTER IS LOST" if g.trident.land_v <= 0.0 else "")
	if g.data.isle.has("run"):
		return "THE CONVOY IS THROUGH" if g.data.isle.plan == "escort" else "THEIR CONVOY IS GONE"
	if g.data.isle.plan == "intercept":
		return "THEIR BOMBERS ARE GONE"
	return "PRACTICE IS OVER" if drill() else ("%s HOLDS" if on == "invasion" else ("%s IS OURS" if taken or on == "landing" else "%s: ORDER CARRIED OUT")) % g.data.name


## For Isles.after.
func report(won: bool) -> Dictionary:
	won = won or reached()
	var isle: Dictionary = g.data.isle
	var out := {"won": won, "ships": 0, "of": 0, "planes": came, "guns": 0.0, "works": false, "cut": false}
	if rocket():
		out["up"] = g.trident.dropped
		out["did"] = up_there()
		return out
	if g.ship.on:
		return g.ship.sea.report(won)
	if isle.has("run"):
		return g.convoy.report(won)
	if isle.plan == "intercept":
		return g.raiders.report(won)
	if not isle.plan in ["blind", "cut", "low", "raid"]:
		out.cut = g.base_hits >= bombs_it_takes()
		out["through"] = fate.count("ashore")
		out.of = ships.size()
		out["site"] = isle.gives != "" and _in_ruins(Cover.GEAR[isle.gives][0][0])
		out["works"] = bool(isle.works) and _in_ruins("works")
		var gone := []
		for i in posts.size():
			if not is_instance_valid(posts[i]) or not posts[i].alive():
				gone.append(i)
		out["posts"] = gone
		out.merge(g.kit.report(), true)
		return out
	if ships.size() > 0:
		out.ships = fate.count("ashore")
		out.of = ships.size()
	var left := 0
	for f in g.foes:
		if f.alive() and f.type in ["flak", "sam"]:
			left += 1
	out.guns = 1.0 - float(left) / maxf(float(isle.defences), 1.0)
	out.works = bool(isle.works) and g.count("works") == 0
	out.cut = bool(isle.strip) and g.count("runway") <= 2
	out["site"] = isle.gives != "" and g.count(Cover.GEAR[isle.gives][0][0]) == 0
	out.merge(g.kit.report(), true)
	return out
