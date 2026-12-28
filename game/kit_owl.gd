extends Flight
## OWL, the flying radar. It has no gun and no bomb: it sees everybody, through fog, night and clouds, and commands. Four fighters of ours come along with it (two
## pairs). The trick button sends the nearest of them after the one he points at, or has picked; held, all of them come back and protect him. What stands on the
## ground they hit with one guided bomb each. They hunt it, and its radar can be seen from far away: it has to run, and call for help in time.

const FOUR: Array[String] = ["wing_merlin", "wing_merlin", "wing_swift", "wing_swift"]
const PLACES: Array[Vector3] = [Vector3(44, 8, -40), Vector3(80, 14, -12), Vector3(-44, 8, -40), Vector3(-80, 14, -12)]
const WIDE := 15000.0             # so far it sees (m)
const MAP := 7000.0               # ... and so far the small map reaches
const POINTS := 14.0              # so near to where he points somebody has to be (degrees)
const FAR := 12000.0
const CLOSE := 1000.0             # who comes nearer than this has one of them behind him, also without an order: that drives him off, and no more
const SHIELD := 2800.0            # protecting him: so far out they go for whoever is after him, and for so many seconds
const SHIELD_S := 30.0
const SPARE := 4                  # so many come to take the place of lost ones, and after so many seconds
const FETCH_S := 35.0
const BOMB_S := 90.0              # a new bomb, a new missile. (They fetch them at home; nobody wants to watch that.)
const DART_S := 40.0
const LOUD := 0.25                # in the dark and in fog its radar shows it: so much more they see of it (Veil.share)
const RADARS: Array[String] = ["flak", "sam", "mast", "radome", "roof_gun", "roof_sam", "coast"]      # what of all that stands about it finds

var came := false
var spare := SPARE
var due: Array[float] = [-1.0, -1.0, -1.0, -1.0]      # until a new one is here
var sent: Array[bool] = [false, false, false, false]
var bomb_t: Array[float] = [0.0, 0.0, 0.0, 0.0]
var dart_t: Array[float] = [0.0, 0.0, 0.0, 0.0]
var shield := 0.0
var scan_t := 0.0
var seen_now: Array = []          # [who, how far, whom he is after, does it stand on the ground], the most urgent first
var known := {}                   # whom it has reported already
var word_t := 0.0


func _init(game: Game) -> void:
	super(game)
	team = [null, null, null, null]


## Landed and reloaded, or a new plane: four of them again, with everything they can carry.
func fresh() -> void:
	spare = SPARE
	for i in 4:
		if team[i]:
			team[i].stock_up()
		elif came and due[i] < 0.0:
			due[i] = 4.0 + 2.0 * i


func needs() -> bool:
	return came and (here() < 4 or team.any(func(w: Wingman) -> bool: return w != null and (not w.bomb or w.hp < w.full * 0.7)))


# ---------------------------------------------------------------- orders

func trick(held: bool) -> void:
	if g.player.wheels:
		say("ONLY IN THE AIR", Pix.DIM, "empty")
	elif here() == 0:
		say("NOBODY IS LEFT" if due.max() < 0.0 else "THEY ARE ON THEIR WAY", Pix.RED, "empty")
	elif held:
		shield = SHIELD_S
		for i in 4:
			sent[i] = false
			if team[i]:
				team[i].leave()
		say("ALL OF YOU: PROTECT ME", Pix.BLUE, "charge")
	else:
		_send()


func _send() -> void:
	var f := meant(POINTS, FAR)
	if f == null:
		say("POINT AT SOMEBODY, OR PICK HIM: %s" % Main.key("next"), Pix.DIM, "empty")
		return
	var hard := not hurtable(f) or f.kind in Foe.GROUND and f.hp > 160.0      # (a gun is no use against that)
	var best := -1
	var far := INF
	var free := 0
	for i in 4:
		var w := team[i]
		if w == null or sent[i]:
			continue
		free += 1
		var d := w.position.distance_to(f.position) + (0.0 if w.bomb or not f.kind in Foe.GROUND else 9000.0)
		if d < far and (w.bomb or not hard):
			far = d
			best = i
	if best < 0:
		say("ALL OF THEM ARE BUSY" if free == 0 else "NEW BOMBS IN %d S" % ceili(BOMB_S - bomb_t.max()), Pix.DIM, "empty")
		return
	team[best].strike(f)
	sent[best] = true
	say("%d: %s %s" % [best + 1, "BOMB" if team[best].job == "bomb" else "ATTACK", f.t.title], Pix.GOLD)


func _lost(i: int) -> void:
	sent[i] = false
	bomb_t[i] = 0.0
	say("WE LOST %d%s" % [i + 1, ". A NEW ONE COMES" if spare > 0 else ""], Pix.RED, "jam")
	if spare > 0:
		spare -= 1
		due[i] = FETCH_S


## Its trigger has nothing to fire.
func trigger(_dt: float) -> bool:
	return _no_arms()


func release() -> bool:
	return _no_arms()


func _no_arms() -> bool:
	if word_t <= 0.0:
		word_t = 3.0
		say("NO WEAPONS. %s: SEND A FIGHTER" % Main.key("seat"), Pix.GOLD, "empty")
	return true


# ---------------------------------------------------------------- every moment

func tick(dt: float) -> void:
	word_t -= dt
	if not came:
		came = true
		for i in 4:
			_call(i, true)
	for i in 4:
		_look_after(i, dt)
	scan_t -= dt
	if scan_t <= 0.0:
		scan_t = 0.3
		_scan()
	if g.player.wheels:
		return
	if shield > 0.0:
		shield -= dt
		if shield <= 0.0:
			say("BACK IN FORMATION", Pix.BLUE)
	_guard(dt, SHIELD if shield > 0.0 else CLOSE, 4 if shield > 0.0 else 1, shield <= 0.0)


## Number i arrives: beside him, over the runway he starts from, or from behind.
func _call(i: int, first: bool) -> void:
	var p := g.player
	var at := p.position + p.frame * PLACES[i]
	if p.wheels:
		at = p.position + Vector3(PLACES[i].x * 8.0, 330.0, 500.0 + 60.0 * i)
	elif not first:
		at = p.position - Vector3(p.ahead().x, 0, p.ahead().z).normalized() * 3300.0 + Vector3(0, 160, 0)
	at.y = maxf(at.y, g.solid(at.x, at.z) + 130.0)
	_join(i, Wingman.call_in(g, FOUR[i], at, Vector3(p.ahead().x, 0, p.ahead().z).normalized(), maxf(p.speed, 160.0)), PLACES[i])
	due[i] = -1.0
	if not first:
		say("A NEW %d IS HERE" % (i + 1), Pix.GREEN)


func _look_after(i: int, dt: float) -> void:
	var w := team[i]
	if w == null:
		if due[i] > 0.0:
			due[i] -= dt
			if due[i] <= 0.0:
				_call(i, false)
		return
	if w.dropped:
		w.dropped = false
		sent[i] = false
		bomb_t[i] = 0.0
		say("%d: BOMB AWAY" % (i + 1), Pix.GOLD)
	if sent[i] and w.job == "place":
		sent[i] = false
		say("%d: DONE, COMING BACK" % (i + 1) if w.tries <= 3 else "%d: CAN'T GET AT IT, COMING BACK" % (i + 1), Pix.GREEN if w.tries <= 3 else Pix.DIM)
	if not w.bomb:
		bomb_t[i] += dt * (2.0 if g.plenty else 1.0)
		if bomb_t[i] > BOMB_S:
			bomb_t[i] = 0.0
			w.bomb = true
	if w.darts < int(w.t.darts):
		dart_t[i] += dt
		if dart_t[i] > DART_S:
			dart_t[i] = 0.0
			w.darts += 1


# ---------------------------------------------------------------- what it sees

## Whom he is after, in one word.
func whom(f: Foe) -> String:
	if is_instance_valid(f.prey) and not (f.hunt and f.kind == "air"):
		if f.prey is Wingman:
			return str((f.prey as Wingman).nr)
		var it := f.prey as Foe
		return "" if it == null else ("FERRY" if it == g.ferry else ("SHIPS" if it.kind == "sea" else ("GUNS" if it.kind == "site" else "US")))
	if f.kind == "air":
		return "YOU" if f.hunt and g.flying() else ""
	if f.type == "bomber" and f.goal != Vector3.ZERO:
		return "BASE"
	return "SHORE" if f.type == "lander_x" else ""


func finds(f: Foe) -> bool:
	return f.side == 1 and f.alive() and not f.fled and f.kind != "boss" and (not f.shut or f.type == "sub") and (f.kind != "site" or f.type in RADARS or f.meant(g.goal_of)) and f.position.distance_to(g.player.position) < WIDE


func _scan() -> void:
	var me := g.player.position
	seen_now.clear()
	var more := 0
	var near: Foe = null
	for f in g.foes:
		if not finds(f):
			continue
		var d := f.position.distance_to(me)
		var stands := f.kind == "site"
		seen_now.append([f, d, "" if stands else whom(f), stands])
		if not stands and not known.has(f.get_instance_id()):
			known[f.get_instance_id()] = true
			more += 1
			if near == null or d < near.position.distance_to(me):
				near = f
	seen_now.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) + (5000.0 if a[3] else 0.0) - (9000.0 if a[2] == "YOU" else 0.0) < float(b[1]) + (5000.0 if b[3] else 0.0) - (9000.0 if b[2] == "YOU" else 0.0))
	if near:                                          # somebody new: who, how far, which way
		var to := near.position - me
		g.say_feed("%s  %s %s" % [near.t.title if more == 1 else "%d CONTACTS" % more, AirMap.km(to.length()), AirMap.compass(Vector2(to.x, to.z))], Pix.GOLD)
		Snd.play("sonar", -13.0, 1.5)


func reach() -> float:
	return MAP


func hunted() -> int:
	return 1 + int(g.skill > 0.45)


func loud() -> float:
	return LOUD


func report() -> Dictionary:
	return {"owl": true}


func tips() -> Array:
	return [["kit_owl_go", 3.0, "%s: ONE OF THE FOUR GETS WHOM I POINT AT" % Main.key("seat")], ["kit_owl_all", 14.0, "HOLD %s: ALL OF THEM PROTECT ME" % Main.key("seat")],
		["kit_owl_pick", 26.0, "%s: PICK ONE.  THEY BOMB GROUND TARGETS" % Main.key("next")]]


# ---------------------------------------------------------------- what he sees of it

## The big map: everybody it has found, the most urgent first.
func chart(c: Control, at: Vector2, w: float, low: float) -> void:
	if seen_now.is_empty() or at.y > low - 22.0:
		return
	Pix.text(c, at, "WHO IS THERE", Pix.FIRE)
	var y := at.y + 13.0
	for q: Array in seen_now:
		if y > low - 8.0:
			return
		if not is_instance_valid(q[0]) or not (q[0] as Foe).alive():
			continue
		var f: Foe = q[0]
		var to := f.position - g.player.position
		var col := Pix.RED if q[2] == "YOU" else (Pix.GOLD if q[2] != "" or f.meant(g.goal_of) else Pix.PAPER)
		Pix.text(c, Vector2(at.x, y), f.t.title + (" >" + str(q[2]) if q[2] != "" else ""), col)
		Pix.text(c, Vector2(at.x + w, y), "%s %s" % [AirMap.km(to.length()), AirMap.compass(Vector2(to.x, to.z))], Pix.DIM, 1, 2)
		y += 10.0


func draw(c: Control, w: float, h: float) -> void:
	_names(c, w, h)
	var inside := g.seated() >= 0.35
	var at := Vector2(w - 9.0, h - 74.0) if not inside else Vector2(w - 9.0, 40.0)
	for i: int in [3, 2, 1, 0]:
		var it := team[i]
		var col := Pix.DIM if it == null else (Pix.GOLD if sent[i] else (Pix.GREEN if it.job != "place" else Pix.BLUE))
		if it != null or fmod(g.clock, 1.0) < 0.5 and due[i] > 0.0:
			Pix.text(c, at + Vector2((i - 3) * 9.0, 0.0), str(i + 1), col, 1, 2)
	Pix.text(c, at + Vector2(-38.0, 0.0), "FIGHTERS", Pix.DIM if shield <= 0.0 else Pix.GREEN, 1, 2)
	if seen_now.is_empty() or seen_now[0][2] != "YOU" or float(seen_now[0][1]) > 4000.0 or not is_instance_valid(seen_now[0][0]):
		return
	var close := float(seen_now[0][1]) < 1500.0
	Pix.text(c, at + Vector2(0.0, -10.0 if not inside else 10.0), "%s AFTER YOU  %s" % [(seen_now[0][0] as Foe).t.title, AirMap.km(seen_now[0][1])], Pix.RED if close and fmod(g.clock, 0.6) < 0.4 else Pix.FIRE, 1, 2)


## Beside each of them: what it is, how far, whom it is after. The most urgent first, and never one over the other. Guns and launchers get a dot, and a name where he
## points.
func _names(c: Control, w: float, h: float) -> void:
	var taken: Array[Rect2] = [Rect2(w - 152.0, h - 88.0, 152.0, 88.0), Rect2(0.0, h - 66.0, 132.0, 66.0)]      # (the panel, and the small map)
	var low := h * (0.76 if g.seated() > 0.5 else 0.97)
	var way := see(c, g.cam.position + g.choice.way() * 3000.0)
	for q: Array in seen_now:
		if not is_instance_valid(q[0]) or not (q[0] as Foe).alive():
			continue
		var f: Foe = q[0]
		var p := see(c, Choice.middle(f))
		if p.z < 0.0 or p.x < 4.0 or p.x > w - 4.0 or p.y < 30.0 or p.y > low:
			continue
		var at := Vector2(p.x, p.y).round()
		if q[3]:
			c.draw_rect(Rect2(at - Vector2(2, 2), Vector2(5, 5)), Pix.INK)
			c.draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 3)), Pix.GOLD if f.meant(g.goal_of) else Pix.RED)
			if at.distance_to(Vector2(way.x, way.y)) > 26.0:
				continue
		elif f.shut:                                  # (a periscope: nobody else sees that one)
			c.draw_rect(Rect2(at - Vector2(3, 0), Vector2(7, 1)), Pix.RED)
			c.draw_rect(Rect2(at - Vector2(0, 3), Vector2(1, 4)), Pix.RED)
		var t := ("%s %.1f" % [f.t.title, float(q[1]) / 1000.0]) if f != g.mark else ""
		var after: String = q[2]
		if after != "":
			t += (" " if t != "" else "") + ">" + after
		if t == "" or taken.size() >= 10:
			continue
		var r := Rect2(at + Vector2(-Pix.wide(t) * 0.5, 7.0 if f != g.mark else 16.0), Vector2(Pix.wide(t), 9))
		if taken.any(func(o: Rect2) -> bool: return o.intersects(r)):
			continue
		taken.append(r)
		Pix.text(c, r.position, t, Pix.RED.lightened(0.15) if after == "YOU" else (Pix.GOLD if after != "" else Pix.PAPER))
