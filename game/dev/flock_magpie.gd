extends RefCounted
## The control test's part about MAGPIE (kit_magpie.gd): its noise, what that does to launchers, flak and fighters, a missile turned round, its own missiles,
## the bar, and what is left of it all after a crash, a landing and in every view.

var k: RefCounted                 # keys.gd
var g: Game
var s: Kit


func run(test: RefCounted) -> void:
	k = test
	for way in [1, 0, 2, 3]:
		Snd.opt.steer = way
		await _take()
		await _button(["simple", "assisted", "full real", "circle"][way])
	Snd.opt.steer = 1
	await _take()
	await _noise()
	await _missiles()
	await _turned()
	await _again()
	Snd.opt.steer = 1


func _take() -> void:
	await k._take("magpie", 700.0)
	g = k.m.game
	s = g.kit
	k.alone = false                                   # (whom we put there stays there)
	g.step_t = -9999.0                                # (no wave of Endless comes)
	for f in g.foes.duplicate():
		g.drop(f)
	var free: Vector3 = k._sea()                      # (open water ahead: no hill in the way of a missile)
	g.player.position = Vector3(free.x, 500.0, free.z)
	g.player.face(Vector3(free.y, 0, 0))
	g.player.vel = g.player.ahead() * g.player.speed
	g.aim.reset()


## One of theirs, so far ahead and to the side.
func _put(type: String, on: float, side := 0.0) -> Foe:
	var p := g.player
	var f := Vector3(p.ahead().x, 0, p.ahead().z).normalized()
	var at := p.position + f * on + f.cross(Vector3.UP) * side
	at.y = World.floor_y(at.x, at.z) if Foe.TYPES[type].kind != "air" else p.position.y
	return g.spawn(type, at, -f)


func _button(name_of: String) -> void:
	await k.tap("seat")
	k.check("%s: tapped, it jams" % name_of, s.on and g.seats.at == "pilot")
	await k.tap("seat")
	k.check("%s: again, and it is quiet" % name_of, not s.on)
	var was: float = s.power
	await k.tap("seat", 0.5)
	k.check("%s: held is another order: nothing to turn round, and nothing is switched on" % name_of, not s.on and s.power >= was - 0.001)


func _noise() -> void:
	var near := _put("sam", 1500.0)
	var away := _put("sam", 3600.0)
	var flak := _put("flak", 1100.0, 200.0)
	var jet := _put("viper", 3000.0, 1500.0)
	var mast := _put("mast", 1600.0, -300.0)
	k.check("without noise every launcher sees it", g.veil.sees(near, 2600.0) and g.veil.sees(away, 5000.0) and s.blur(flak) == 1.0)
	await k.tap("seat")
	await k.wait(0.3)
	k.check("jamming, the launcher near by is blind", not g.veil.sees(near, 2600.0))
	k.check("the one 3.6 km away is not", g.veil.sees(away, 5000.0))
	k.check("the flak aims badly (x%.0f)" % s.blur(flak), s.blur(flak) >= 4.0)
	k.check("every fighter comes", jet.hunt and g.veil.sees(jet))
	k.check("its missiles hear the mast and the far launcher, not the blind one", s._is_on(mast) and s._is_on(away) and not s._is_on(near))
	await k.shot("jamming")
	near.rocket_t = 0.0
	await k.wait(1.5)
	k.check("nobody launches", g.rockets.is_empty())
	var full: float = s.power
	await k.wait(2.0)
	k.check("it takes power (%d%% in 2 s)" % roundi((full - s.power) * 100.0), full - s.power > 0.05 and full - s.power < 0.12)
	s.power = 0.01
	await k.wait(0.6)
	k.check("empty: it goes off by itself", not s.on and s.dry)
	await k.tap("seat")
	k.check("and not on again at once", not s.on)
	s.power = 0.5
	await k.wait(0.2)
	await k.tap("seat")
	k.check("with some power back it does", s.on)
	await k.tap("seat")
	near.rocket_t = 0.0
	g.player.position = near.position + Vector3(0, 700, 1300)
	for i in 30:
		near.rocket_t = minf(near.rocket_t, 0.0)
		await k.wait(0.1)
		if not g.rockets.is_empty():
			break
	k.check("quiet again, the launcher fires", not g.rockets.is_empty())


func _missiles() -> void:
	await _take()
	var p := g.player
	var mast := _put("mast", 3300.0, 900.0)
	var flak := _put("flak", 1700.0, -600.0)
	var sam := _put("sam", 1900.0, 300.0)
	g.safe = 9999.0
	await k.wait(0.3)
	k.check("a launcher comes first, also with a gun nearer to it", s.next == sam and s._is_on(flak))
	await k.tap("seat")
	await k.wait(0.3)
	k.check("jamming, that one is switched off: the mast behind it", s.next == mast)
	var rack := g.rack
	await k.tap("rocket")
	k.check("without a lock and far to the side, a missile leaves", g.rack < rack - 0.5 and s.out.size() == 1 and s.out[0].target == mast)
	await k.wait(2.0)
	await k.shot("on_its_way")
	var was := Vector3.ZERO
	var went := 0.0
	for i in 160:
		if not is_instance_valid(mast) or not mast.alive() or s.out.is_empty():
			break
		was = s.out[0].position
		went += 0.1
		await k.wait(0.1)
	k.check("and brings the mast down, 3.4 km away (after %.1f s, last seen %s from it)" % [went, (was - mast.position).round() if is_instance_valid(mast) else "right"], not is_instance_valid(mast) or not mast.alive())
	rack = g.rack
	p.position = (flak.position + sam.position) * 0.5 + Vector3(0, 800, 0)
	await k.wait(0.3)
	k.check("the gun has switched off as well", s.on and not s._is_on(flak) and s.next == null)
	await k.tap("rocket")
	k.check("no radar left that is switched on: the missile stays", g.rack >= rack and s.out.is_empty())
	g.drop(flak)
	await k.tap("seat")
	await k.wait(0.3)
	await k.tap("rocket")
	k.check("quiet: the launcher is on again, and gets one", s.out.size() == 1)
	await k.wait(0.5)
	await _take()
	p = g.player
	var jet := _put("viper", 700.0)
	jet.hp = 9999.0
	for i in 40:
		jet.position = p.position + p.ahead() * 700.0
		await k.wait(0.1)
		if g.lock >= 1.0:
			break
	rack = g.rack
	await k.tap("rocket")
	k.check("a fighter in the lock gets one like from any plane (lock %.1f, %d missiles before, %.1f now, %d on their way to a radar)" % [g.lock, int(rack), g.rack, s.out.size()], g.rack < rack - 0.5 and s.out.is_empty())
	_put_away()


func _put_away() -> void:
	for f in g.foes.duplicate():
		g.drop(f)
	for m in g.rockets.duplicate():
		g.rockets.erase(m)
		m.queue_free()
	g.strike.dart = null


func _turned() -> void:
	g.safe = 9999.0
	for type: String in ["sam", "hornet"]:
		await _take()
		var who := _put(type, 1300.0, 300.0)
		var hp := who.hp
		g.foe_rocket(who, g.player, who.position + Vector3.UP * 20.0, (g.player.position - who.position).normalized())
		await k.wait(0.5)
		k.check("%s: a missile is coming" % type, g.rockets_at_me() == 1 and s._nearest() != null)
		await k.shot("missile_comes")
		await k.tap("seat", 0.5)
		k.check("held, it turns round and is ours", g.rockets_at_me() == 0 and g.rockets.size() == 1 and g.rockets[0].mine and g.rockets[0].target == who)
		k.check("and nothing is switched on by that", not s.on and s.power < 0.85)
		var m := g.rockets[0]
		var way := PackedInt32Array()                 # (how far it still had to go, five times a second)
		for i in 60:
			if not is_instance_valid(who) or who.hp < hp or not is_instance_valid(m):
				break
			if i % 2 == 0:
				way.append(int(m.position.distance_to(who.position)))
			await k.wait(0.1)
		k.check("it hits whoever has fired it (%s m)" % way, not is_instance_valid(who) or who.hp < hp)
		s.turn_t = 3.0
		if is_instance_valid(who):
			g.foe_rocket(who, g.player, g.player.position + Vector3(900, 100, 0), Vector3.LEFT)
		else:
			g.foe_rocket(_put(type, 1500.0), g.player, g.player.position + Vector3(900, 100, 0), Vector3.LEFT)
		await k.wait(0.1)
		await k.tap("seat", 0.5)
		k.check("the next one has to wait some seconds", g.rockets_at_me() == 1)
	_put_away()


func _again() -> void:
	s.power = 0.3
	await k.tap("seat")
	k.check("on, with little left", s.on)
	for v in 3:
		await k.tap("view")
		await k.wait(1.0)
		await k.shot("magpie_%s" % g.view)
	k.check("through every view it stays on", s.on or s.dry)
	g.safe = 0.0
	g.jets = 3
	g._smash(g.player.position, false, "test")
	await k.wait(5.4)
	k.check("a new jet: quiet, and full", g.state == "fly" and not g.kit.on and g.kit.power >= 0.99)
	k.m.pause(true)
	await k.wait(0.5)
	k.m.pause(false)
	await k.wait(0.3)
	k.check("nothing of that by a pause", not g.kit.on)
	var w := Isles.fresh(1, 5)
	Orders.give(w, {"at": w.beside(0)[0], "plan": "blind", "with": []})
	k.check("command suggests it for blinding launchers", Orders.data.best == "magpie")
