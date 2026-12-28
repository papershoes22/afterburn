extends "res://dev/keys_war.gd"
## The part of the control test (keys.gd) about the last battleship: the page where the way through is picked, every order she takes at every post, the jump
## jet on her stern, and her place in the island war.


## Nobody comes, nothing is asked: so that a check is about the button alone.
func _calm(g: Game) -> void:
	g.ship.sea.due.clear()
	g.ship.sea.card = {}
	g.hint_t = 0.0


func _ship() -> void:
	var s := m.screens
	var which := 0
	while Sorties.LIST[which].id != "auk":
		which += 1
	m.title(func() -> void: s.show_hangar(which))
	await wait(1.6)
	check("the battleship's mission asks for the way through", s.page == "hangar" and s.at_sea() and s.fleet.size() == 1 and m.game.plane.id == "auk" and SeaFight.plans.size() == 3)
	var first: String = SeaFight.plan.lane
	var seen := {first: true}
	for i in 2:
		await tap("right")
		seen[SeaFight.plan.lane] = true
	check("right goes to the other two", seen.size() == 3 and s.page == "hangar")
	await tap("right")
	check("and round", SeaFight.plan.lane == first)
	await tap("left")
	await wait(0.5)
	await shot("ship_ways")
	var lane: String = SeaFight.plan.lane
	await tap("ok")
	await wait(2.4)
	var g := m.game
	var q := g.ship
	check("he is on the bridge of GREAT AUK, on the way he picked", g.sortie == which and q.aboard() and q.seat == "bridge" and g.seats.at == "ship" and g.data.sea == lane)
	check("five transports sail with her", q.sea.ships.size() == 5 and q.sea.afloat().size() == 5)
	await shot("ship_bridge")
	g.step_i = 8                                      # (what is said and asked at the start would get in the way)
	g.step_t = 0.0
	_calm(g)
	await _ship_helm(g)
	await _ship_guns(g)
	await _ship_flak(g)
	await _ship_orders(g)
	await _ship_torpedo(g)
	await _ship_jet(g)
	await _ship_ends(g)
	await _ship_lost(which)
	await _ship_at_war()


func _ship_helm(g: Game) -> void:
	var q := g.ship
	var was := q.head
	q.rudder = 0.0
	lean("right", true)
	await wait(2.5)
	lean("right", false)
	check("right turns her to the right, and the helmsman lets go", q.rudder < -0.5 and angle_difference(was, q.head) < -0.02 and not q.keeps)
	q.lever = 2
	await wait(0.5)
	lean("up", true)
	await wait(0.25)
	lean("up", false)
	await wait(0.2)
	check("up: FULL AHEAD", q.lever == 3)
	for i in 2:
		lean("down", true)
		await wait(0.25)
		lean("down", false)
		await wait(0.2)
	check("down twice: STOP", q.lever == 1)
	q.lever = 2
	var o := q.orbit.x
	await sight("right", 0.4)
	check("on the bridge the right hand looks round", absf(angle_difference(o, q.orbit.x)) > 0.1)


## One of their ships, broadside on, that doesn't mind.
func _ship_mark(g: Game, far: float) -> Rival:
	var q := g.ship
	q.sea._rival("cruiser", Vector3.ZERO)
	var r: Rival = q.sea.rivals.back()
	r.f.position = q.foe.position + q.foe.att.x * far
	r.f.position.y = 0.0
	r.load_t = 9999.0
	r.f.hp = 90000.0
	r.f.full = 90000.0
	return r


func _ship_guns(g: Game) -> void:
	var q := g.ship
	await tap("seat")
	check("the seat button: to the main battery", q.seat == "guns" and g.seats.at == "ship")
	var y := q.yaw
	await sight("right", 0.5)
	check("the right hand turns the director", angle_difference(y, q.yaw) < -0.03)
	var p := q.pitch
	await sight("up", 0.4)
	check("and lifts it", absf(q.pitch - p) > 0.01)
	var r := _ship_mark(g, 2600.0)
	await tap("next")
	check("X takes the next ship as a target, and looks at it", q.mark == r.f and q.picked and q.dir().angle_to(r.f.position - q.eye_at()) < 0.06)
	q.head = atan2(-r.f.position.x + q.foe.position.x, -r.f.position.z + q.foe.position.z) + PI * 0.5
	var turrets := 0
	for i in 60:
		await wait(0.3)
		var to := q.lead_to(r.f) - q.eye_at()
		q.yaw = atan2(-to.x, -to.z)
		q.pitch = to.normalized().y
		turrets = q.set_up.count(true)
		if turrets == 3:
			break
	check("all three turrets come round to it", turrets == 3)
	await shot("ship_guns")
	for l: Array in q.loads:
		l.fill(0.0)
	var f := g.fired
	var fix := q.fix
	await tap("rocket")
	await wait(0.4)
	check("the missile button: one barrel", g.fired == f + 1)
	put("look", true)
	await wait(1.2)
	check("held, look follows the shell", q.eye.on and g.shell_eye() == q.eye)
	await shot("ship_shell")
	put("look", false)
	await wait(0.2)
	check("let go, he is back at the sight", not q.eye.on)
	await wait(8.0)
	check("where it fell is called out, and the range is known better", (q.eye.call != "" or q.hits > 0) and q.fix > fix + 0.1)
	f = g.fired
	for l: Array in q.loads:
		l.fill(0.0)
	await wait(0.3)
	await tap("fire")
	await wait(1.0)
	check("the trigger: everything that is loaded", g.fired >= f + 6)
	await shot("ship_broadside")
	put("zoom", true)
	await wait(0.5)
	var step := int(Flagship.steps.guns)
	await tap("flap_up" if step < 2 else "flap_down")
	check("zoomed in, up and down change how near", int(Flagship.steps.guns) != step and q.smokes == Flagship.SMOKES)
	put("zoom", false)
	r.f.hp = 0.0
	g.harm(r.f, 99999.0, r.f.position, false)
	await wait(0.6)


func _ship_flak(g: Game) -> void:
	var q := g.ship
	await tap("seat")
	check("the seat button again: the flak", q.seat == "flak")
	var n := g.shots.size()
	put("fire", true)
	await wait(1.2)
	check("held, all guns on this side fire, and get hot", g.shots.size() > n + 6 and q.heat > 0.1)
	await shot("ship_flak")
	put("fire", false)
	await tap("seat")
	check("and once more: back on the bridge", q.seat == "bridge")


func _ship_orders(g: Game) -> void:
	var q := g.ship
	_calm(g)
	await tap("flap_up")
	check("up: smoke, one of three", q.smokes == Flagship.SMOKES - 1 and q.smoke_left > 10.0)
	await tap("flap_down")
	check("down: the damage party, fires first", Flagship.PARTY[q.party] == "fires")
	var c := q.sea.course
	await tap("swap_back")
	check("left: the convoy turns away", q.sea.turned > 15.0 and c.angle_to(q.sea.course) > 0.4)
	await wait(1.0)
	await shot("ship_smoke")
	await tap("swap_back")
	check("left again: back on course", q.sea.turned <= 0.0)
	for way: String in ["swap_back", "swap"]:
		var got := [""]
		q.sea.ask("A QUESTION", ["LEFT", "This one."], ["RIGHT", "Or that one."], func(first: bool) -> void: got[0] = "swap_back" if first else "swap")
		await wait(0.3)
		if way == "swap":
			await shot("ship_card")
		await tap(way)
		check("a choice is open: %s takes %s" % [way, "the left one" if way == "swap_back" else "the right one, and nobody flies"], got[0] == way and q.sea.card.is_empty() and not q.away)


## A submarine's torpedo is one like all the others: she is warned of it, and it tears a hole in her.
func _ship_torpedo(g: Game) -> void:
	var q := g.ship
	_calm(g)
	var side := q.foe.att.x.normalized() * 700.0
	g.convoy.subs.send(q.sea.heart, g.convoy.way, 1.0)
	var f: Foe = g.convoy.subs.all.back()
	f.position = q.foe.position + side + q.ahead() * 250.0
	f.prey = q.foe
	g.convoy.subs._fire(f)
	check("a submarine's torpedo: she is warned of it", not q.sea.danger().is_empty() and g.convoy.subs.fish.is_empty())
	f.fled = true
	var wet := float(q.water[0]) + float(q.water[1]) + float(q.water[2])
	var most := wet
	for i in 300:
		await wait(0.1)
		most = maxf(most, float(q.water[0]) + float(q.water[1]) + float(q.water[2]))
		if q.sea.fish.is_empty():
			break
	check("and it lets the water in (%.2f, then %.2f)" % [wet, most], most > wet + 0.05)
	q.hull = 100.0
	q.water = [0.0, 0.0, 0.0]
	q.fire = [0.0, 0.0, 0.0]


func _ship_jet(g: Game) -> void:
	var q := g.ship
	_calm(g)
	await tap("swap")
	await wait(0.6)
	check("right, with nothing to choose: he takes the jump jet", q.away and q.jet.act == "up" and not q.aboard() and g.seats.at == "pilot" and g.player.visible)
	await shot("ship_jet_up")
	await wait(4.0)
	check("up from the pad, and it is his", q.jet.act == "out" and g.state == "fly" and g.player.speed > 80.0 and g.player.position.y > 25.0)
	await wait(1.0)
	await tap("fire", 0.3)
	check("its gun fires", g.fired > 0)
	await tap("seat")
	check("the seat button near the ship: they talk him down", q.jet.act in ["in", "down"])
	await wait(14.0)
	check("and he stands on her stern", q.aboard() and q.seat == "bridge" and q.jet.act == "" and not g.player.visible and q.jet.wait > 5.0)
	await tap("swap")
	check("it has to be made ready first", q.aboard())
	q.jet.wait = 0.0
	await tap("swap")
	await wait(6.0)
	check("then it flies again", q.jet.act == "out")
	g.player.position = q.foe.position + q.foe.att * (DeckJet.PAD + Vector3(1.5, 9.0, 2.0))      # by hand: slowly, over the pad
	g.player.vel = q.foe.vel
	g.player.speed = q.fast
	var p := g.score
	q.jet.out_t = 10.0                                # (right after the start it is still on its way up)
	await wait(0.1)
	check("slowly over the pad: that is a landing by hand", q.jet.by_hand or q.jet.act == "")
	await wait(3.0)
	check("worth 500 points", q.aboard() and g.score == p + 500)
	q.jet.wait = 0.0
	await tap("swap")
	await wait(5.0)
	g.safe = 0.0
	g.hit_me(9999.0, g.player.position, false, "test")
	await wait(1.0)
	check("shot down, he gets out", g.state in ["eject", "chute"])
	await wait(6.5)
	check("they fish him out: the ship goes on, the jet is gone", g.state == "fly" and q.aboard() and not q.jet.there)
	await tap("swap")
	check("and there is no other", q.aboard())


func _ship_ends(g: Game) -> void:
	var q := g.ship
	var s := m.screens
	q.sea._comes("behemoth")
	await wait(0.4)
	check("BEHEMOTH there and not sunk: she got away", q.tally()[5] == "away" and q.sea.last_word == "")
	var with_her := q.grade()
	q.sea.big = false
	check("BEHEMOTH sunk long ago costs nothing", absf(q.grade() - with_her - 9.0) < 0.5)
	q.sea.big = true
	q.sea.last_word = "sunk"
	for i in 5:
		q.sea.fate[i] = "through" if i < 4 else "lost"
	await wait(1.0)
	await shot("ship_through")
	var ends := [0]
	g.over.connect(func(_r: Dictionary) -> void: ends[0] += 1)
	for i in 240:
		await wait(0.1)
		if g.state == "won" and g.state_t > 1.0:      # nearly gone, and burning: but it is over
			q.hull = 0.4
			q.fire[1] = 1.0
	check("won and still burning: she stays afloat, and it is counted once", q.sinking < 0.0 and ends[0] == 1)
	check("they are through: won", s.up and s.page == "debrief" and s.res.won and s.res.sortie == g.sortie)
	await shot("ship_won")


## She goes down while he is out in the jump jet: he flies on.
func _ship_lost(which: int) -> void:
	m.game.plane = Planes.find("auk")
	m.fly(which)
	await wait(2.6)
	var g := m.game
	var q := g.ship
	g.step_i = 8
	g.step_t = 0.0
	_calm(g)
	await tap("swap")
	for i in 100:
		await wait(0.1)
		if q.jet.act == "out" and g.player.position.distance_to(q.foe.position) > 500.0:
			break
	q.hull = 0.05
	q.fire[1] = 1.2
	await wait(3.0)
	check("she sinks, and his jet flies on (%.0f m from her)" % g.player.position.distance_to(q.foe.position), q.sinking >= 0.0 and g.state == "lost" and g.player.position.distance_to(q.foe.position) > 400.0)


## ESCORT OUR SUPPLIES asks who goes with them; what became of her counts; and a war from before goes on.
func _ship_at_war() -> void:
	var s := m.screens
	m.title()
	await wait(1.4)
	m.new_isles(1)
	var w := m.isles
	var home: Dictionary = w.d.isles[0]
	home.crates = 12
	home.fuel = 2
	w.d.isles[w.beside(0)[0]].own = Isles.OURS
	home.route = w.beside(0)[0]
	w.d.auto_routes = false
	s.show_isles(0)
	await wait(0.4)
	await tap("ok")
	await _row("escort")
	await tap("ok")
	check("ESCORT OUR SUPPLIES asks who goes with them", s.page == "beside" and s.items == ["plane", "auk"])
	await tap("down")
	await wait(0.3)
	await shot("ship_no_fuel")
	check("the words stay inside the frame", s.chart.left_over >= 0.0)
	await tap("ok")
	check("two fuel are not enough", s.page == "beside" and Supply.why_no_auk(w) != "")
	home.fuel = 5
	await wait(0.2)
	await shot("ship_beside")
	await tap("no")
	check("back: the orders again", s.page == "orders" and s.items[s.sel] == "escort")
	await tap("ok")
	await tap("down")
	await tap("ok")
	await wait(0.8)
	check("GREAT AUK goes to her own page, where the way is given", s.page == "hangar" and s._sails() and not s.at_sea() and m.game.plane.id == "auk")
	await shot("ship_isle_page")
	await tap("ok")
	await wait(2.4)
	var g := m.game
	check("she sails", g.sortie == Sorties.ISLE and g.ship.aboard() and g.ship.sea.ships.size() == 5)
	g.step_i = 7
	g.step_t = 0.0
	_calm(g)
	g.ship.hull = 55.0
	g.ship.sea.last_word = "sunk"
	for i in 5:
		g.ship.sea.fate[i] = "through" if i < 4 else "lost"
	var crates := int(w.d.isles[w.beside(0)[0]].crates)
	await wait(21.0)
	check("the results: the war goes on, the day is still his", s.page == "isle_debrief" and int(w.d.day) == 1 and int(w.d.ran) == 1)
	await shot("ship_isle_over")
	check("three fuel are burnt and two sent, she is hurt, BEHEMOTH is gone, and the crates have arrived", int(home.fuel) == 0 and int(w.d.isles[w.beside(0)[0]].fuel) >= 2 and absf(float(w.d.auk) - 0.55) < 0.03 and not w.d.big and int(w.d.isles[w.beside(0)[0]].crates) > crates + 3)
	var old: Dictionary = w.d.duplicate(true)
	old.erase("auk")
	old.erase("big")
	var again := Isles.from_save(old)
	check("a war from before there was a battleship gets one", again != null and float(again.d.auk) == 1.0 and again.d.big)
	await tap("ok")
	await wait(1.4)
	await tap("no")
