extends RefCounted
## The control test's part about GOSHAWK (kit_goshawk.gd): its two drones on the wings and off them, every order, in all four ways of steering, what they are worth, and how they
## come back. --part flock --only goshawk. (k = the test itself: keys.gd.)

const WAYS: Array[String] = ["simple", "assisted", "full real", "AIM"]

var k: RefCounted
var g: Game


func run(test: RefCounted) -> void:
	k = test
	Snd.opt.heli = 1
	# (--bits missiles,views: only these; --times 8: so many times)
	var bits: PackedStringArray = Main.args[Main.args.find("--bits") + 1].split(",") if Main.args.has("--bits") else PackedStringArray()
	var orders := func() -> void:
		for way in 4:
			await _orders(way)
	for n in (int(Main.args[Main.args.find("--times") + 1]) if Main.args.has("--times") else 1):
		for bit: Array in [["hangar", _hangar], ["wings", _on_the_wings], ["orders", orders], ["missiles", _missiles], ["draws", _draws], ["hurt", _hurt], ["views", _views], ["home", _home_again], ["another", _another]]:
			if bits.is_empty() or bit[0] in bits:
				await (bit[1] as Callable).call()
	Snd.opt.steer = 1
	k.alone = false


## In the air, and nobody comes but those the check brings.
func _take(id := "goshawk", way := 1, high := 1500.0) -> void:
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
	g.player.lever = 0.8
	await k.wait(0.2)


func _parts() -> int:
	return g.player.moving.filter(func(m: Dictionary) -> bool: return m.kind == "chick" and (m.node as Node3D).visible).size()


func _hangar() -> void:
	k.m.title()
	await k.wait(1.6)
	k.m.screens.show_hangar(-1)
	await k.wait(0.4)
	for i in k.m.screens.fleet.size():
		if k.m.game.plane.id == "goshawk":
			break
		await k.tap("right")
	k.check("GOSHAWK stands in the hangar, and its card says what it can: %s" % k.m.game.plane.get("card", ""), k.m.game.plane.id == "goshawk" and str(k.m.game.plane.get("card", "")).length() in range(8, 27))
	await k.wait(0.6)
	await k.shot("goshawk_hangar")
	k.check("in the hangar nobody flies beside it", k.m.game.kit.here() == 0 and k.m.game.kit.wing == [true, true])
	await k.tap("no")


func _on_the_wings() -> void:
	await _take()
	var kit := g.kit
	k.check("two drones on the wings (%d parts of the model)" % _parts(), _parts() == 2 and kit.here() == 0 and not kit.needs())
	var heavy := g.player.cd0
	var lazy := g.player.roll_rate
	await k.tap("seat")
	k.check("the button with nobody about: they let go and stay with him", kit.here() == 2 and _parts() == 0 and kit.team[0].job == "place" and kit.team[1].job == "place")
	k.check("without them it is lighter (drag %.0f%%, roll %.2f instead of %.2f)" % [g.player.cd0 / heavy * 100.0, g.player.roll_rate, lazy], g.player.cd0 < heavy * 0.95 and g.player.roll_rate > lazy * 1.05)
	k.check("he stays the pilot", g.seats.at == "pilot")
	await k.wait(5.0)
	var far := 0.0
	var near := 1e9
	for w: Wingman in kit.team:
		far = maxf(far, w.position.distance_to(g.player.position + g.player.frame * w.at_side))
		near = minf(near, w.position.distance_to(g.player.position))
	k.check("beside him (%.0f m from their place at most, %.0f m from him)" % [far, near], far < 25.0 and near > 18.0)
	await k.shot("goshawk_beside")


## Attack, back, attack again; and none of it lets go of the plane.
func _orders(way: int) -> void:
	await _take("goshawk", way)
	var kit := g.kit
	var who: Foe = g.spawn("viper", g.player.position + g.player.ahead() * 2600.0, g.player.ahead())
	who.position = g.player.position + g.player.ahead() * 2600.0
	await k.wait(0.1)
	await k.tap("seat")
	k.check("%s: tapped, they let go and go for the one in front of him" % WAYS[way], kit.here() == 2 and is_instance_valid(kit.target) and kit.target == who and kit.team[0].job == "strike" and kit.team[1].prey == who)
	var at: Vector3 = kit.team[0].position
	var off := at.distance_to(who.position) - g.player.position.distance_to(who.position)
	await k.wait(3.5)
	k.check("%s: and are ahead of him soon (%.0f m)" % [WAYS[way], g.player.position.distance_to(who.position) - kit.team[0].position.distance_to(who.position)], g.player.position.distance_to(who.position) - kit.team[0].position.distance_to(who.position) > off + 60.0)
	await k.tap("seat")
	k.check("%s: tapped again with nobody new: back to him" % WAYS[way], not kit.after_him and kit.team[0].job == "place" and kit.team[0].prey == null)
	await k.tap("seat")
	k.check("%s: and once more: off again" % WAYS[way], kit.after_him and kit.team[0].job == "strike")
	var secs := 0.0
	while is_instance_valid(who) and who.alive() and secs < 45.0:
		await k.wait(0.25)
		secs += 0.25
	k.check("%s: they shoot him down by themselves (%.0f s)" % [WAYS[way], secs], secs < 45.0)
	await k.wait(0.4)
	k.check("%s: and leave him alone while he falls" % WAYS[way], kit.team.all(func(w: Wingman) -> bool: return w == null or w.job == "place" and w.burst == 0 or w.prey == null))
	k.check("%s: he has flown it all the while (%.0f m/s, %.0f m up)" % [WAYS[way], g.player.speed, g.player.position.y], g.state == "fly" and g.player.speed > 80.0 and not g.used.has("seat"))
	if way == 1:
		var wall: Foe = g.spawn("shed", g.player.position, Vector3.FORWARD)
		wall.position = g.player.position + g.player.ahead() * 1500.0
		g.choice.take(wall)
		await k.tap("seat")
		k.check("a hangar is too much for them, and he is told", not kit.after_him and kit.team[0].job == "place")


## The small missiles, and what the panel says: whom the button would send them to, how many they have left, new ones beside him.
func _missiles() -> void:
	await _take("goshawk", 3)
	var kit := g.kit
	await k.wait(0.3)
	k.check("nobody about: the panel asks him to point at an enemy", kit._would()[0] == "POINT AT AN ENEMY" and kit.aimed == null)
	var who: Foe = g.spawn("hornet", g.player.position + g.player.ahead() * 1800.0, g.player.ahead())
	who.position = g.player.position + g.player.ahead() * 1800.0
	who.hp = 9000.0
	who.full = 9000.0
	await k.wait(0.4)
	k.check("somebody before his nose: it says what the button would do (%s)" % kit._would()[0], kit.aimed == who and kit._would()[0] == "%s: ATTACK HORNET" % Main.key("seat"))
	await k.shot("goshawk_points")
	await k.tap("seat")
	await k.wait(0.3)
	k.check("they are off, and it says how to call them back", kit.after_him and kit._would()[0] == "%s: BACK TO ME" % Main.key("seat"))
	var fired := {}                                   # (counted one by one: they load new ones meanwhile)
	var story := []
	for i in 300:
		await k.wait(0.1)
		if i % 10 == 0:
			story.append(_what_they_do(kit, who))
		if i % 70 == 69 and is_instance_valid(who) and kit.team[0] != null:      # (from close by they use their guns, and this one doesn't go down from them: away with him, 900 m ahead)
			who.position = kit.team[0].position + kit.team[0].ahead() * 900.0
		_up_here(who)
		for r: Missile in g.rockets:
			if r.by == "chick":
				if fired.is_empty():
					fired[r.get_instance_id()] = true
					await k.shot("goshawk_missile")
					break
				fired[r.get_instance_id()] = true
		if fired.size() >= 2 or not is_instance_valid(who):
			break
	k.check("they fire small missiles (%d so far)" % fired.size(), fired.size() >= 2)
	if fired.size() < 2:
		for line: String in story:
			print("AB      ", line)
	if is_instance_valid(who):
		g.drop(who)
	await k.wait(0.6)
	var left := 0
	for w: Wingman in kit.team:
		if w:
			w.darts = mini(w.darts, 2)
			left += w.darts
	for i in 140:
		await k.wait(0.1)
		_up_here(null)
	var now := 0
	for w: Wingman in kit.team:
		now += w.darts if w else 0
	k.check("beside him they get new ones (%d, then %d)" % [left, now], now > left)
	var one: Foe = g.spawn("viper", g.player.position + g.player.ahead() * 1500.0, g.player.ahead())
	var two: Foe = g.spawn("viper", g.player.position + g.player.ahead() * 2200.0 + g.player.att.x * 500.0, g.player.ahead())
	await k.wait(0.3)
	g.choice.take(one)
	await k.tap("seat")
	await k.wait(0.2)
	k.check("two of them: off to the one he has picked", kit.target == one)
	one.hp = 0.1
	g.harm(one, 5.0, one.position)
	await k.wait(0.4)
	k.check("that one down, they take the next one by themselves", kit.after_him and kit.target == two)
	await k.shot("goshawk_next")
	await k.tap("seat")
	await k.wait(0.2)
	k.check("and the button calls them back", not kit.after_him)
	if is_instance_valid(two):
		g.drop(two)


## Nobody flies it here for half a minute, and nobody has to: neither of them comes down.
func _what_they_do(kit: Kit, who: Variant) -> String:
	var out := "after him %s" % kit.after_him
	for w: Wingman in kit.team:
		if w == null:
			out += " | lost"
			continue
		out += " | %s %s, %d m/s, darts %d, ready in %.1f" % [w.job, w.mode if w.mode_t > 0.0 else "", int(w.speed), w.darts, w.rocket_t]
		if is_instance_valid(who):
			var to: Vector3 = (who as Foe).position - w.position
			out += ", %d m, nose %.2f" % [int(to.length()), w.ahead().dot(to.normalized())]
	return out + (" | he: %d m/s, %d m up, fled %s" % [int((who as Foe).speed), int((who as Foe).position.y), (who as Foe).fled] if is_instance_valid(who) else " | he is gone")


func _up_here(who: Variant) -> void:
	var p := g.player
	if p.position.y < 1300.0:
		p.position.y = 1500.0
		p.face(Vector3(p.ahead().x, 0, p.ahead().z).normalized())
	g.hull = float(g.plane.hull)
	if is_instance_valid(who) and (who as Foe).position.y < 1200.0:
		(who as Foe).position.y = 1500.0


func _hold() -> void:
	k.put("seat", true)
	await k.wait(0.6)
	k.put("seat", false)
	await k.wait(0.1)


## Held: out to the side, and the missiles that were after him go after them.
func _draws() -> void:
	await _take("goshawk", 3)
	var kit := g.kit
	await _hold()
	k.check("held: they let go and draw", kit.here() == 2 and kit.draw_t > 0.0 and kit.team[0].job == "draw")
	await k.wait(4.0)
	k.check("far out to both sides (%.0f and %.0f m)" % [kit.team[0].position.distance_to(g.player.position), kit.team[1].position.distance_to(g.player.position)], kit.team[0].position.distance_to(g.player.position) > 200.0 and kit.team[1].position.distance_to(g.player.position) > 200.0)
	await k.shot("goshawk_draws")
	g.safe = 0.0
	var hull := g.hull
	var from: Foe = g.spawn("hornet", g.player.position - g.player.ahead() * 1500.0, g.player.ahead())
	g.foe_rocket(from, g.player)
	var m: Missile = g.rockets.back()
	await k.wait(0.15)
	k.check("a missile at him goes for one of them", is_instance_valid(m) and m.target is Wingman and g.rockets_at_me() == 0)
	g.drop(from)
	await k.wait(6.0)
	k.check("and he has not been hit (hull %.0f of %.0f)" % [g.hull, hull], g.hull >= hull - 0.01)
	await _hold()
	k.check("held again meanwhile: no second time at once", kit.draw_t <= kit.DRAW_S - 6.0)
	await k.wait(5.5)
	k.check("then they come back, and need a while (%.0f s)" % kit.again_t, kit.draw_t <= 0.0 and kit.again_t > 0.0 and kit.team.all(func(w: Wingman) -> bool: return w == null or w.job != "draw"))
	g.safe = 9999.0


## Hit, lost, and nothing left to send.
func _hurt() -> void:
	await _take()
	var kit := g.kit
	await k.tap("seat")
	await k.wait(2.5)
	var w: Wingman = kit.team[0]
	var s := Shot.new()
	s.mine = false
	s.by = "viper"
	s.pos = w.position - w.ahead() * 60.0
	s.vel = w.vel + w.ahead() * 600.0
	s.dmg = 5.0
	g.shots.append(s)
	await k.wait(0.4)
	k.check("their bullets hit a drone (hull %.0f of %.0f)" % [w.hp, w.full], w.hp < w.full)
	g.harm(w, 200.0, w.position)
	await k.wait(0.3)
	k.check("hit hard it is lost, and the other stays", kit.here() == 1 and kit.gone == [true, false] and kit.needs())
	await k.shot("goshawk_one_lost")
	g.harm(kit.team[1], 200.0, kit.team[1].position)
	await k.wait(0.3)
	await k.tap("seat")
	k.check("with none left the button only says so", kit.here() == 0 and kit.gone == [true, true] and not kit.after_him)
	k.check("and it flies on as an ordinary jet", g.state == "fly" and g.player.cd0 <= kit.clean * 1.001)


## Every view, and a pause in the middle of it.
func _views() -> void:
	await _take()
	var kit := g.kit
	for v: String in g.views():
		g.set_view(v)
		await k.wait(1.0)
		var who: Foe = g.spawn("viper", g.player.position + g.player.ahead() * 1500.0, g.player.ahead())
		who.position = g.player.position + g.player.ahead() * 1500.0
		await k.wait(0.1)
		await k.tap("seat")
		k.check("from %s: off they go" % v, kit.after_him and is_instance_valid(kit.target) and kit.target == who)
		await k.shot("goshawk_%s" % v)
		g.drop(who)
		await k.wait(0.3)
		k.check("he is gone: they come back", not kit.after_him and kit.team[0] != null and kit.team[0].job == "place")
	g.set_view("chase")
	var far: Foe = g.spawn("viper", g.player.position + g.player.ahead() * 4000.0, g.player.ahead())
	far.position.y = maxf(far.position.y, 2900.0)     # (four kilometres on there may be a mountain)
	g.choice.take(far)
	await k.tap("seat")
	k.m.pause(true)
	await k.wait(0.3)
	var at: Vector3 = kit.team[0].position
	await k.wait(0.8)
	k.check("paused, they wait, too", kit.team[0].position.distance_to(at) < 0.01)
	k.m.pause(false)
	await k.wait(0.6)
	var goes: bool = kit.after_him and kit.team[0].job == "strike" and kit.team[0].position.distance_to(at) > 20.0
	k.check("and go on with what they were told", goes)
	if not goes:
		print("AB      %s, moved %.0f m, picked %s, %s" % [_what_they_do(kit, far), kit.team[0].position.distance_to(at), g.choice.who, str(g.feed.map(func(e: Array) -> String: return e[0]))])
	g.drop(far)


## Landed and reloaded: on the wings again. The same with a new jet after a crash.
func _home_again() -> void:
	await _take()
	var kit := g.kit
	await k.tap("seat")
	await k.wait(1.0)
	g.harm(kit.team[1], 200.0, kit.team[1].position)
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
	await k.wait(1.0)
	k.check("on the ground the other one circles over him (%.0f m up)" % (kit.team[0].position.y - p.position.y), kit.here() == 1 and kit.team[0].position.y > p.position.y + 60.0)
	await k.tap("seat")
	k.check("orders only in the air", not kit.after_him)
	await k.wait(4.5)
	k.check("repaired and reloaded: both are on the wings again", kit.wing == [true, true] and kit.gone == [false, false] and _parts() == 2 and kit.here() == 0 and not kit.needs())
	p.wheels = false
	k._put_up(p, 200.0)
	await k.wait(0.3)
	await k.tap("seat")
	k.check("and they let go again", kit.here() == 2 and _parts() == 0)
	await k.wait(1.0)
	g.safe = 0.0
	g._smash(p.position, false)
	for i in 100:
		await k.wait(0.1)
		if g.state == "fly":
			break
	await k.wait(0.5)
	k.check("a new jet after a crash brings two new ones", g.state == "fly" and kit.wing == [true, true] and _parts() == 2 and kit.here() == 0)
	k.check("and it is as heavy as before", g.player.cd0 > kit.clean * 1.05)
	g.safe = 9999.0


## Other planes know nothing of all this.
func _another() -> void:
	await _take("merlin")
	await k.tap("seat")
	k.check("MERLIN has no such button", not g.kit.tricky() and g.foes.all(func(f: Foe) -> bool: return not f is Wingman))
