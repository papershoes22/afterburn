extends RefCounted
## The control test's part about OWL (kit_owl.gd): the four fighters, every order in all four ways of steering, what it sees, who hunts it, what it can't do, and what the
## island war hears of it. --part flock --only owl. (k = the test itself: keys.gd.)

const WAYS: Array[String] = ["simple", "assisted", "full real", "AIM"]

var k: RefCounted
var g: Game


func run(test: RefCounted) -> void:
	k = test
	Snd.opt.heli = 1
	await _hangar()
	await _four()
	for way in 4:
		await _orders(way)
	await _bombs()
	await _sees()
	await _hunted()
	await _lost()
	await _views()
	await _home_again()
	await _war()
	Snd.opt.steer = 1
	k.alone = false


## In the air, and nobody comes but those the check brings.
func _take(id := "owl", way := 1, high := 1500.0) -> void:
	Snd.opt.steer = way
	await k._take(id, high)
	g = k.m.game
	k.alone = false
	g.sortie = 1
	g.steps = [{"wait": 99999.0}]
	g.step_i = 0
	g.goal_of = ""
	for f in g.foes.duplicate():
		if f.side == 1:
			g.drop(f)
	g.player.position.y = maxf(g.player.position.y, high)
	g.player.lever = 0.8
	await k.wait(0.2)


## One of theirs, so far ahead and to the side.
func _comes(what: String, ahead: float, side := 0.0) -> Foe:
	var at := g.player.position + g.player.ahead() * ahead + g.player.frame.x * side
	at.y = maxf(at.y, World.solid_y(at.x, at.z) + 350.0) if what != "sub" else 0.0
	var f: Foe = g.spawn(what, at, g.player.ahead())
	f.position = at
	return f


func _busy() -> int:
	return g.kit.team.filter(func(w: Wingman) -> bool: return w != null and w.job in ["strike", "bomb"]).size()


func _hangar() -> void:
	k.m.title()
	await k.wait(1.6)
	k.m.screens.show_hangar(-1)
	await k.wait(0.4)
	for i in k.m.screens.fleet.size():
		if k.m.game.plane.id == "owl":
			break
		await k.tap("right")
	k.check("OWL stands in the hangar, and its card says what it can: %s" % k.m.game.plane.get("card", ""), k.m.game.plane.id == "owl" and str(k.m.game.plane.get("card", "")).length() in range(8, 27))
	await k.wait(0.6)
	await k.shot("owl_hangar")
	k.check("in the hangar nobody flies beside it", k.m.game.kit.here() == 0)
	await k.tap("no")
	var stays := []
	for s: Dictionary in Sorties.LIST:
		if Planes.why_not(Planes.find("owl"), s) != "":
			stays.append(s.id)
	k.check("where its fighters are no use the hangar says so (%s)" % ", ".join(stays), stays.has("streets") and stays.has("colossus") and stays.has("leviathan") and not stays.has("patrol") and not stays.has("runway"))
	var hunts := []
	for air: bool in [false, true]:
		hunts.append(Planes.why_not(Planes.find("owl"), {"isle": {"run": {"air": air}}, "steps": [{"run": "theirs"}]}))
	k.check("supply ships are too much for them (%s), transports in the air are not" % hunts[0], hunts[0] != "" and hunts[1] == "" and Planes.why_not(Planes.find("owl"), {"isle": {"run": {"air": false}}, "steps": [{"run": "ours"}]}) == "")
	k.check("and other planes may go there", Planes.why_not(Planes.find("merlin"), Sorties.LIST.filter(func(s: Dictionary) -> bool: return s.id == "streets")[0]) == "")


func _four() -> void:
	await _take()
	var kit := g.kit
	k.check("four fighters of ours beside it, two pairs", kit.here() == 4 and kit.team[0].type == "wing_merlin" and kit.team[3].type == "wing_swift" and kit.team.all(func(w: Wingman) -> bool: return w.side == 0))
	await k.wait(13.0)
	var far := 0.0
	for w: Wingman in kit.team:
		far = maxf(far, w.position.distance_to(g.player.position + g.player.frame * w.at_side))
	k.check("in their places (%.0f m off at most)" % far, far < 40.0)
	await k.shot("owl_four")
	var disc: Dictionary = g.player.moving.filter(func(m: Dictionary) -> bool: return m.kind == "dome")[0]
	var was: float = disc.now
	await k.wait(1.0)
	k.check("the disc on its back turns (%.2f in a second)" % fposmod(disc.now - was, TAU), fposmod(disc.now - was, TAU) > 0.3)
	await k.tap("fire")
	k.check("no gun, no bombs: the trigger only says so", g.shots.is_empty() and _busy() == 0)
	await k.tap("rocket")
	k.check("and the other button, too", g.rockets.is_empty() and g.strike.drops.is_empty())
	await k.tap("roll")
	k.check("but flares", g.flare_t > 0.0)


## Tapped: the nearest goes. Again: the next one. Held: all of them back, round him.
func _orders(way: int) -> void:
	await _take("owl", way)
	var kit := g.kit
	await k.tap("seat")
	k.check("%s: nobody there, nobody goes" % WAYS[way], _busy() == 0)
	var who := _comes("viper", 5000.0)
	who.hp = 4000.0                                   # (it is to last a while)
	who.full = 4000.0
	await k.wait(0.1)
	await k.tap("seat")
	var first: int = kit.sent.find(true)
	k.check("%s: tapped, number %d goes for the one he points at" % [WAYS[way], first + 1], _busy() == 1 and first >= 0 and kit.team[first].prey == who and kit.team[first].job == "strike")
	await k.tap("seat")
	k.check("%s: again, one more" % WAYS[way], _busy() == 2 and kit.sent.count(true) == 2)
	await k.wait(5.0)
	k.check("%s: he is under way to him (%.0f m, he himself %.0f)" % [WAYS[way], kit.team[first].position.distance_to(who.position), g.player.position.distance_to(who.position)], kit.team[first].position.distance_to(who.position) < g.player.position.distance_to(who.position) - 200.0)
	k.put("seat", true)
	await k.wait(0.6)
	k.put("seat", false)
	await k.wait(0.1)
	k.check("%s: held, all of them back to protect him" % WAYS[way], kit.sent.count(true) == 0 and kit.shield > 20.0 and kit.team.all(func(w: Wingman) -> bool: return w == null or not w.job == "strike" or w.guards))
	g.drop(who)
	var near := _comes("viper", 1500.0, 300.0)
	near.hunt = true
	var secs := 0.0
	while is_instance_valid(near) and near.alive() and secs < 40.0:
		await k.wait(0.25)
		secs += 0.25
	k.check("%s: and they get rid of the one who comes (%.0f s)" % [WAYS[way], secs], secs < 40.0)
	k.check("%s: he has flown it all the while (%.0f m/s, %.0f m up)" % [WAYS[way], g.player.speed, g.player.position.y], g.state == "fly" and g.player.speed > 80.0)


## What stands on the ground they can only bomb, and each has one.
func _bombs() -> void:
	await _take("owl", 1, 900.0)
	var kit := g.kit
	var at := g.field + Vector3(300, 0, -900)
	at.y = World.floor_y(at.x, at.z)
	var shed: Foe = g.spawn("shed", at, Vector3.FORWARD)
	g.player.position = at + Vector3(0, 1000, 3000)
	g.player.face(Vector3.FORWARD)
	g.choice.take(shed)
	await k.tap("seat")
	var n: int = kit.sent.find(true)
	k.check("picked, and tapped: number %d takes his bomb there" % (n + 1), n >= 0 and kit.team[n].job == "bomb" and kit.team[n].bomb)
	var secs := 0.0
	while n >= 0 and kit.team[n].bomb and secs < 40.0:
		await k.wait(0.25)
		secs += 0.25
	await k.wait(0.1)                                 # (its kit hears of the bomb one frame later)
	k.check("he lets go of it (%.0f s) and comes back" % secs, secs < 40.0 and g.strike.drops.size() == 1 and kit.team[n].job == "place" and not kit.sent[n])
	var fell := 0.0
	while not g.strike.drops.is_empty() and fell < 40.0:      # (from high up it falls for longer than from low down)
		await k.wait(0.25)
		fell += 0.25
	await k.wait(0.5)
	k.check("and it hits, %.0f s later (%.0f of %.0f left)" % [fell, shed.hp if is_instance_valid(shed) else 0.0, 420.0], not is_instance_valid(shed) or shed.hp < shed.full * 0.95)
	for w: Wingman in kit.team:
		w.bomb = false
	kit.bomb_t[0] = 30.0
	var hut: Foe = g.spawn("shed", at + Vector3(200, 0, 0), Vector3.FORWARD)
	g.choice.take(hut)
	await k.tap("seat")
	k.check("without bombs nobody goes, and he hears when", _busy() == 0)
	kit.bomb_t[0] = kit.BOMB_S - 0.2
	await k.wait(0.5)
	k.check("new ones come after a while", kit.team[0].bomb)
	await k.tap("seat")
	k.check("and off he goes again", kit.sent[0] and kit.team[0].job == "bomb")


## Fog and night, far away, under water: it finds them all, says what they are, how far, and whom they are after.
func _sees() -> void:
	await _take()
	var kit := g.kit
	g.veil.murk = 0.45
	g.veil.dark = true
	var far := _comes("hornet", 9000.0, 900.0)
	var deep := _comes("sub", 3000.0)
	deep.mode = "deep"
	deep.shut = true
	deep.position.y = Subs.DEEP
	var gun: Foe = g.spawn("flak", g.field + Vector3(300, 0, -900), Vector3.FORWARD)
	var hut: Foe = g.spawn("barracks", g.field + Vector3(400, 0, -900), Vector3.FORWARD)
	await k.wait(0.6)
	var all: Array = kit.seen_now.map(func(q: Array) -> Foe: return q[0])
	k.check("night and fog: a fighter 9 km away, a periscope, a flak gun; but no barracks (%d found)" % all.size(), all.has(far) and all.has(deep) and all.has(gun) and not all.has(hut))
	k.check("all of it on the big map, too", kit.finds(far) and kit.finds(deep) and kit.finds(gun))
	k.check("its small map reaches %.0f km, MERLIN's 1.7" % (kit.reach() / 1000.0), kit.reach() > 5000.0 and Kit.new(g).reach() == 1700.0)
	await k.wait(1.0)
	far.hunt = true
	far.prey = null
	k.check("whom he is after: %s" % kit.whom(far), kit.whom(far) == "YOU")
	far.hunt = false
	far.prey = kit.team[1]
	k.check("... or: %s" % kit.whom(far), kit.whom(far) == "2")
	far.prey = null
	far.position = g.player.position + g.player.ahead() * 2400.0
	await k.shot("owl_sees")
	k.check("but its radar gives it away: they see %d%% of it, not %d%%" % [int(g.veil.share() * 100.0), int(g.veil.murk * 100.0)], g.veil.share() > g.veil.murk + 0.2)
	far.position = g.player.position - g.player.ahead() * 1800.0
	await k.wait(0.6)
	k.check("and he is told so as soon as somebody has found him (%s)" % g.veil.why, g.veil.watched > 0 and g.veil.why == "RADAR")
	var at := g.field + Vector3(-300, 0, -2600)      # a whole crowd in front of him, over a base with guns: can he read it?
	g.player.position = at + Vector3(200, 800, 3400)
	g.player.face(Vector3(0, -0.10, -1).normalized())
	for q: Array in [["viper", 2600, -500], ["viper", 3300, 250], ["hornet", 2900, 600], ["bomber", 5200, -900], ["bomber", 5300, -700], ["gunboat", 4200, 900]]:
		var f := _comes(q[0], q[1], q[2])
		if f.kind == "sea":
			f.position.y = 0.0
	for i in 5:
		g.spawn(["flak", "sam", "mast", "flak", "sam"][i], at + Vector3(130.0 * i, 0, 90.0 * (i % 2)), Vector3.FORWARD).settle()
	g.aim.reset()
	await k.wait(0.6)
	await k.shot("owl_names")
	k.m.look_at_map()
	await k.wait(0.6)
	await k.shot("owl_map")
	await k.tap("no")
	await k.wait(0.3)


func _hunted() -> void:
	var n := []
	for id: String in ["merlin", "owl"]:
		await _take(id)
		g.skill = 0.5
		for i in 6:
			_comes("viper", 3000.0 + 100.0 * i, 200.0 * i - 500.0)
		await k.wait(1.2)
		n.append(g.foes.filter(func(f: Foe) -> bool: return f.side == 1 and f.hunt).size())
	k.check("more of them go for OWL than for MERLIN (%d and %d)" % [n[1], n[0]], n[1] > n[0])


## A lost one is replaced, but not for ever.
func _lost() -> void:
	await _take()
	var kit := g.kit
	var had: int = kit.spare
	g.harm(kit.team[2], 999.0, kit.team[2].position)
	await k.wait(0.3)
	k.check("one is lost: a new one is on his way (%.0f s)" % kit.due[2], kit.team[2] == null and kit.here() == 3 and kit.due[2] > 20.0 and kit.spare == had - 1)
	await k.shot("owl_one_lost")
	kit.due[2] = 0.2
	await k.wait(0.5)
	k.check("he comes from behind (%.0f m)" % kit.team[2].position.distance_to(g.player.position), kit.here() == 4 and kit.team[2].position.distance_to(g.player.position) > 2000.0)
	await k.wait(12.0)
	k.check("and takes his place (%.0f m away)" % kit.team[2].position.distance_to(g.player.position), kit.team[2].position.distance_to(g.player.position) < 1500.0)
	for n in had + 2:
		if kit.team[0]:
			g.harm(kit.team[0], 999.0, kit.team[0].position)
		await k.wait(0.15)
		if kit.due[0] > 0.0:
			kit.due[0] = 0.05
		await k.wait(0.25)
	k.check("after %d nobody comes any more" % had, kit.spare == 0 and kit.team[0] == null and kit.due[0] < 0.0 and kit.needs())
	for i in 4:
		if kit.team[i]:
			g.harm(kit.team[i], 999.0, kit.team[i].position)
	await k.wait(0.3)
	await k.tap("seat")
	k.check("with nobody left the button only says so", kit.here() == 0 and g.state == "fly")


func _views() -> void:
	await _take()
	var kit := g.kit
	for v: String in g.views():
		g.set_view(v)
		await k.wait(1.0)
		var who := _comes("viper", 3000.0)
		await k.wait(0.4)
		await k.tap("seat")
		k.check("from %s: one goes" % v, kit.sent.count(true) == 1 and _busy() >= 1)
		await k.shot("owl_%s" % v)
		g.drop(who)
		await k.wait(0.4)
		k.check("he is gone: he comes back", kit.sent.count(true) == 0 and _busy() == 0)
	g.set_view("chase")
	var far := _comes("viper", 6000.0)
	g.choice.take(far)
	await k.tap("seat")
	k.m.pause(true)
	await k.wait(0.3)
	var at: Vector3 = kit.team[0].position
	await k.wait(0.8)
	k.check("paused, they wait, too", kit.team[0].position.distance_to(at) < 0.01)
	k.m.pause(false)
	await k.wait(0.6)
	k.check("and go on with what they were told", kit.sent.count(true) == 1 and _busy() == 1)
	g.drop(far)


func _home_again() -> void:
	await _take()
	var kit := g.kit
	g.harm(kit.team[1], 999.0, kit.team[1].position)
	await k.wait(0.2)
	kit.due[1] = -1.0
	kit.spare = 0
	kit.team[0].bomb = false
	var p := g.player
	p.position = g.field + Vector3(0, 0.8 + p.leg, 200.0)
	p.face(Vector3.FORWARD)
	p.speed = 0.0
	p.vel = Vector3.ZERO
	p.ground = g.field.y + 0.8
	p.wheels = true
	p.gear_out = true
	p.gear = 1.0
	p.lever = 0.0
	await k.wait(6.0)
	k.check("landed and reloaded: bombs for all, and the lost one comes back (%.0f s, %d in reserve)" % [kit.due[1], kit.spare], kit.team[0].bomb and (kit.due[1] > 0.0 or kit.team[1] != null) and kit.spare == kit.SPARE)
	k.check("the others circle over him (%.0f m up)" % (kit.team[0].position.y - p.position.y), kit.team[0].position.y > p.position.y + 60.0)
	p.wheels = false
	k._put_up(p, 170.0)
	await k.wait(0.5)
	g.safe = 0.0
	g._smash(p.position, false)
	for i in 100:
		await k.wait(0.1)
		if g.state == "fly":
			break
	await k.wait(8.0)
	k.check("a new one after a crash: four fighters are with it (%d)" % kit.here(), g.state == "fly" and kit.here() == 4)
	g.safe = 9999.0


## Flown with OWL, the war knows where they come next, and the map says so.
func _war() -> void:
	k.m.new_isles(1)
	var w: Isles = k.m.isles
	for i: int in w.beside(0):
		w.d.isles[i].own = Isles.OURS
		break
	k.check("the flight tells the war that it was OWL", g.kit.report().get("owl", false) and not Kit.new(g).report().has("owl"))
	var told: Array = k.m.next_day({"at": 0, "plan": "wait"}, {"owl": true})
	k.check("then we know where they come next: %s, in %d days, %d ships" % [w.title(w.next_hit()), w.next_in(), w.next_force()], w.next_hit() >= 0 and told.any(func(l: Array) -> bool: return (l[0] as String).begins_with("OWL")))
	k.m.news = told
	k.m.screens.show_isles()
	k.m.screens.chart.sel = w.next_hit()
	await k.wait(0.5)
	k.check("and it stands beside the map", k.m.screens.chart._notes(w.d.isles[w.next_hit()], true).any(func(l: Array) -> bool: return (l[0] as String).begins_with("OWL")))
	await k.shot("owl_war")
	await k.tap("no")
	k.m.new_isles(1)
