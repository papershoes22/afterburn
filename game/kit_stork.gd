extends Kit
## STORK, a transport: a hundred paratroopers in sticks of twenty, and eight crates. The bomb button opens the ramp under its tail and lets go of whatever is in hand (Bomb.KINDS
## "men", "crate"); the next-weapon buttons change over. Each falls freely, however high he jumps, opens his parachute close to the ground (OPEN_AT), drifts with the wind (the one that
## carries the smoke), and stands there afterwards. Too low, too fast or lying on its side nobody jumps.
## On the ground paratroopers go for whatever of theirs stands near (_fight): a gun, a mast, a headquarters. Flak shoots at them while they hang in the air (_flak). In the island war
## that takes an island without a ship: they go on by themselves from one gun to the next (_next_job), GUARD of them hold the runway, and while they do no fighter takes off from it (`sits_there`).
## `mission` writes the order anew, `step` counts who stands at the runway, `report` says it to the rules. And it brings crates to an island of ours that nobody else reaches (the order "bring").

const STICK := 20
const GAP := 0.14                 # seconds between two who jump ...
const GAP_BOX := 0.9              # ... and two crates
const FAST := 89.4                # faster than this nobody jumps (m/s: 200 mph)
const LEAST := 110.0              # ... nor lower (metres over the ground)
const RAMP := 1.4                 # seconds until it is open
const OPENS := 1.0                # until a parachute opens
const OPEN_AT := 150.0             # ... and no sooner than so high over the ground (m)
const SINKS := {"men": 8.0, "crate": 9.0}
const SIZE := {"men": 0.80, "crate": 1.25}
const WIND := Vector3(1.9, 0, 3.1)      # (as on the smoke over the chimneys: Foe._steam)
const RUNS := 7.5
const SEES := 260.0               # so far from where they land they look for something to storm
const MARCHES := 1700.0           # where an island has to be taken: so far they go for the next one
const GUARD := 12                 # so many of them stay at the runway
const BITES := 2.6                # what one of them does in a second to what they storm
const FLAK_FAR := 1300.0
const FLAK_BITES := 0.008         # the chance in a second that one gun hits one who hangs in the air ...
const STANDS := {"flak": 14.0, "hq": 12.0, "sam": 18.0}      # seconds in which such a place shoots down one of those who storm it; everything else: DEFENDS
const DEFENDS := 22.0
const STRIP := Vector2(300.0, 600.0)      # standing so near the middle of the runway they hold it
const SEIZE := 15                 # so many are enough to stop whoever wants to take off
const HOLD_S := 8.0               # ... for so long, and it is ours
const ROOM := 260                 # so many figures at the most
const NO_GUN := "NO GUN, AND THERE ARE FIGHTERS TO SHOOT DOWN"
const NO_SHIPS := "NOBODY JUMPS ON TO A SHIP"
## The sorties it is no use in: everything where planes, ships or a runway have to go.
const NOT_THERE := {
	"first": NO_GUN, "patrol": NO_GUN, "bombers": NO_GUN, "shepherd": NO_GUN, "sable": NO_GUN, "thunder": NO_GUN, "leviathan": NO_GUN, "depot": NO_GUN, "night": NO_GUN,
	"arsenal": NO_GUN, "rockets": NO_GUN, "fjord": NO_GUN, "silos": NO_GUN, "canyon": NO_GUN, "gunboats": NO_SHIPS, "fleet": NO_SHIPS, "runway": "THEY CAN'T BREAK A RUNWAY",
	"supply": "THE COLUMN DRIVES FASTER THAN THEY CAN RUN", "streets": "RIFLES AGAINST MACHINES: NO", "colossus": "RIFLES AGAINST MACHINES: NO", "free": "RIFLES AGAINST MACHINES: NO",
	"dam": "THEY CAN'T BREAK A DAM",
}


## Somebody, or a crate, that has left the ramp.
class One:
	var kind := "men"
	var at := Vector3.ZERO
	var vel := Vector3.ZERO
	var age := 0.0
	var open := 0.0               # the parachute: 0 .. 1
	var down := false
	var hit := false              # shot in the air: it falls
	var yaw := randf() * TAU
	var goal: Foe                 # what he storms ...
	var to := Vector3.INF         # ... or where he goes and stands
	var ask_t := 0.0
	var walk := 0.0               # so long he has been on his way to it
	var shuns := 0                # what he can't get to (water is in the way)
	var chute := Transform3D.IDENTITY


var ones: Array[One] = []
var packs := {}                   # what draws them, all of a kind in one go
var ramp := 0.0
var open_t := 0.0                 # so long it still stays open
var queue := 0                    # so many still jump in this stick
var gap_t := 0.0
var spot := []                    # where they would come down now: [the middle, seconds, on water]
var spot_t := 0.0
var strikes := {}                 # what is being stormed: [Foe, how many, seconds until one of them is hit]
var bite_t := 0.0
var flak_t := 0.0
var guard := 0                    # so many stand at the runway and have nothing else to do
var need := 0                     # so many have to stand at the runway, or so many crates come down there
var hold_t := 0.0
var landed_box := 0               # crates that came down where they should
var hang := 0                     # so many are in the air
var lost := 0
var told := {}
var looks := Vector3.DOWN         # where the bomb sight looks
var over := false                 # the ring lies on something good


func _init(game: Game) -> void:
	super(game)
	g.arm = "bomb"
	g.kind = "men"


# ---------------------------------------------------------------- where it is any use

static func no_use(about: Dictionary) -> String:
	if about.is_empty():                              # Endless
		return NO_GUN
	if not about.has("isle"):
		return NOT_THERE.get(about.get("id", ""), "")
	match str(about.isle.plan):
		"hunt", "escort", "sea", "beach": return NO_SHIPS
		"intercept": return NO_GUN
	return ""


## An order to take an island, the way it goes without a ship: the guns by hand, and then enough of them at the runway. Where the runway should be cut first they sit down on it.
func mission(data: Dictionary) -> Dictionary:
	if not data.has("isle") or not data.isle.plan in ["blind", "cut", "low"]:
		return data
	var out := data.duplicate()
	var steps := []
	for s: Dictionary in data.steps:
		if s.get("goal", "") == "CUT THE RUNWAY":
			steps.append_array([{"goal": "SEIZE THE RUNWAY"}, {"k": "hold", "men": SEIZE, "first": true}])
		elif s.get("of", "") == "runway" or s.get("hint", "") == "bomb":
			continue
		elif s.has("landing"):
			var men := 20 + roundi(float(data.isle.guns) * 12.0)
			steps.append_array([{"goal": "%d MEN TO THE RUNWAY" % men}, {"k": "hold", "men": men}])
		elif s.get("goal", "") == "COVER THE LANDING":
			continue
		elif s.get("goal", "") == "BOMB THE HEADQUARTERS":
			steps.append({"goal": "STORM THE HEADQUARTERS"})
		else:
			steps.append({"i7": {"say": "st1"}, "i8": {"say": "st2"}, "i9": {"say": "st3"}, "i5": {"say": "st8"}}.get(s.get("say", ""), s))
	out["steps"] = steps
	return out


# ---------------------------------------------------------------- the ramp, and who jumps

func tick(dt: float) -> void:
	var p := g.player
	g.strike.gap_t = 1.0                              # (nothing here is a bomb: strike.gd keeps its hands off)
	if g.pad.rocket and not p.wheels and g.arm == "bomb":
		g.pad.rocket = false
		_word()
	open_t = maxf(open_t - dt, 0.0)
	var was := ramp
	ramp = move_toward(ramp, 1.0 if open_t > 0.0 and not p.wheels else 0.0, dt / RAMP)
	if ramp >= 1.0 and was < 1.0 and queue > 0:
		Snd.play("bell", -9.0, 1.2)
	p.doors = ramp
	p.doors_t = 0.0
	gap_t -= dt
	if queue > 0:
		open_t = maxf(open_t, 2.5)
		if ramp >= 1.0 and gap_t <= 0.0:
			_next_one()
	spot_t -= dt
	if spot_t <= 0.0:
		spot_t = 0.08
		_where()
		var now: bool = not spot.is_empty() and not spot[2] and why_not_now() == "" and _any_good(spot[0])
		if now and not over and queue == 0:           # (from behind he can't see the ring: it lies under the nose)
			Snd.play("locked", -11.0)
		over = now


## The button: ten of them, or one crate. Held down, or pressed again, more follow.
func _word() -> void:
	g.used["bomb"] = true
	var left := int(g.load_now.get(g.kind, 0)) - queue
	if g.bombs <= 0 or left <= 0 and queue == 0:
		Snd.play("empty", -8.0)
		g.say_feed("%s. LAND AT %s FOR MORE" % ["NOBODY LEFT ABOARD" if g.kind == "men" else "NO CRATES LEFT", Sorties.home_name(g.home_at)], Pix.RED)
		return
	var why := why_not_now()
	if why != "":
		Snd.play("empty", -8.0)
		g.hands.say("NOBODY JUMPS: %s" % why if g.kind == "men" else "NOT YET: %s" % why, Pix.RED)
		return
	if ramp < 0.1:
		Snd.play("gear", -4.0, 0.8)
	queue += clampi(left, 0, STICK if g.kind == "men" else 1)
	open_t = 4.0


## Why nobody can jump now, in as few words as possible; "" = they can.
func why_not_now() -> String:
	var p := g.player
	if _height_now() < LEAST:
		return "TOO LOW. %d M AT LEAST" % int(LEAST)
	if p.speed > FAST:
		return "TOO FAST. %d MPH AT MOST" % roundi(FAST * 2.23694) if not Snd.easy() else "TOO FAST. HOLD %s" % Main.key("less")
	return "LEVEL THE WINGS" if p.att.y.y < 0.70 else ""


func _next_one() -> void:
	var why := why_not_now()
	if why != "" or int(g.load_now.get(g.kind, 0)) <= 0:
		queue = 0
		if why != "":
			g.hands.say("THE REST STAYS ABOARD: %s" % why, Pix.GOLD)
		return
	queue -= 1
	gap_t = GAP if g.kind == "men" else GAP_BOX
	g.load_now[g.kind] = int(g.load_now[g.kind]) - 1
	var p := g.player
	var one := One.new()
	one.kind = g.kind
	one.at = p.position + p.att * (Vector3(0.45 if queue % 2 else -0.45, -1.9, 7.6) * float(g.plane.size))
	one.vel = p.vel * 0.94 + p.att * Vector3(randf_range(-1.0, 1.0), -2.5, 2.0)
	ones.append(one)
	if ones.size() > ROOM:
		ones.pop_front()
	Snd.play("zip" if g.kind == "men" else "clunk", -13.0, randf_range(0.62, 0.72))
	if queue <= 0:
		open_t = 2.5
		if int(g.load_now[g.kind]) > 0 and g.kind == "men":
			g.hands.say("STICK AWAY. %d MEN LEFT" % int(g.load_now.men), Pix.PAPER)


## One moment of its fall: at first as fast as the plane, then the parachute takes over.
func _falls(one: One, dt: float, low: float) -> void:
	one.age += dt
	if one.hit or one.age < OPENS or one.open <= 0.0 and one.at.y - low > OPEN_AT:
		one.vel += (Vector3.DOWN * Craft.G - one.vel * one.vel.length() * 0.0024) * dt
	else:
		one.open = minf(one.open + dt * 1.6, 1.0)
		one.vel = one.vel.lerp(_wind() + Vector3.DOWN * float(SINKS[one.kind]), 1.0 - exp(-2.3 * one.open * dt))
	one.at += one.vel * dt


func _wind() -> Vector3:
	return WIND * (1.0 + 1.3 * float(g.data.get("gusts", 0.0)))


## Where the middle of a stick would come down, if he said so now.
func _where() -> void:
	spot = []
	if g.player.wheels or g.arm != "bomb" or int(g.load_now.get(g.kind, 0)) <= 0:
		return
	var p := g.player
	var one := One.new()
	one.kind = g.kind
	var wait := (1.0 - ramp) * RAMP + (_long() * 0.5 / maxf(p.speed, 1.0))
	one.at = p.position + p.vel * wait
	one.vel = p.vel * 0.94
	var t := 0.0
	var low := World.floor_y(one.at.x, one.at.z)
	while t < 150.0:
		var step := 0.05 if t < 1.5 or one.open > 0.0 and one.open < 1.0 else 0.2
		_falls(one, step, low)
		t += step
		low = World.floor_y(one.at.x, one.at.z)
		if one.at.y < low:
			spot = [Vector3(one.at.x, low, one.at.z), t + wait, World.wet(one.at.x, one.at.z)]
			return


## How long a stick lies on the ground, in metres.
func _long() -> float:
	return g.player.speed * GAP * (STICK - 1) if g.kind == "men" else 0.0


# ---------------------------------------------------------------- in the air, and on the ground

func always(dt: float) -> void:
	hang = 0
	if ones.is_empty() or g.state == "demo":
		return
	for one in ones:
		if not one.down:
			_in_the_air(one, dt)
			hang += int(not one.down and not one.hit)
	if not g.state in ["won", "lost"]:
		_flak(dt)
		_fight(dt)
	ones = ones.filter(func(o: One) -> bool: return o.kind != "")      # (whoever is gone)
	_draw_them(dt)


func _in_the_air(one: One, dt: float) -> void:
	var shut := one.open <= 0.0
	var low := World.floor_y(one.at.x, one.at.z)
	_falls(one, dt, low)
	if shut and one.open > 0.0:
		Snd.at("chute", one.at, g.cam, -9.0)
	var roof := g.town.roof_at(one.at.x, one.at.z)
	low = maxf(low, roof if one.at.y > roof - 6.0 else 0.0)
	if one.at.y > low:
		return
	one.at.y = low
	one.down = true
	one.age = 0.0
	if one.hit or World.wet(one.at.x, one.at.z):      # into the sea, or not alive any more
		if World.wet(one.at.x, one.at.z):
			g.fx.splash(one.at + Vector3.UP * 0.5, 3.0 if one.kind == "men" else 6.0)
		lost += int(one.kind == "men")
		one.kind = ""
		return
	if one.kind == "crate":
		Snd.at("clunk", one.at, g.cam, -2.0)
		g.fx.puff(one.at + Vector3.UP, Vector3.UP * 3.0, 2.0, 7.0, 1.2, Color(0.66, 0.60, 0.48), 0, 1.0, 1.5)
		if at_the_runway(one.at):
			landed_box += 1


## Is that place near enough to the runway of the island this is about?
func at_the_runway(at: Vector3) -> bool:
	return absf(at.x - g.middle.x) < STRIP.x and absf(at.z - g.middle.z) < STRIP.y


func _height_now() -> float:
	return g.player.position.y - World.floor_y(g.player.position.x, g.player.position.z)


## Everybody of ours who stands there.
func at_hand() -> int:
	var n := 0
	for one in ones:
		n += int(one.down and one.kind == "men" and at_the_runway(one.at))
	return n


## Their guns see parachutes very well (whoever still falls freely they don't). In fog and at night not so well.
func _flak(dt: float) -> void:
	flak_t -= dt
	if flak_t > 0.0 or hang == 0:
		return
	flak_t = 0.4
	for f in g.foes:
		if f.side == 0 or not f.alive() or not f.type in ["flak", "roof_gun"]:
			continue
		var near: Array[One] = ones.filter(func(o: One) -> bool: return o.open > 0.0 and not o.down and not o.hit and o.kind == "men" and o.at.distance_to(f.position) < FLAK_FAR * g.veil.murk)
		if near.is_empty():
			continue
		var at_one: One = near.pick_random()
		g.foe_shoots(f, f.position + Vector3.UP * 5.0, (at_one.at - f.position).normalized(), 620.0, true)
		if randf() < 0.5:
			g.fx.puff(at_one.at + Fx.anywhere() * 22.0, Vector3.ZERO, 1.5, 7.0, 1.6, Color(0.16, 0.16, 0.18), 0, 0.5, 1.0)
		for o in near:
			if randf() < FLAK_BITES * 0.4 * (0.5 if f.dark else 1.0):
				o.hit = true
				o.open = 0.0
				g.say_feed("THEY SHOOT AT THE PARACHUTES", Pix.RED)


## Whoever is down looks for something of theirs close by, runs there, and works on it until it is gone. Everybody else goes to the runway, if that is what this is about.
func _fight(dt: float) -> void:
	bite_t -= dt
	var bites := bite_t <= 0.0
	if bites:
		bite_t = 0.5
		for id: int in strikes.keys():
			if not is_instance_valid(strikes[id][0]) or not (strikes[id][0] as Foe).alive():
				strikes.erase(id)
			else:
				strikes[id][1] = 0
		guard = 0
		for one in ones:
			guard += int(one.kind == "men" and one.down and one.goal == null and at_the_runway(one.at))
	for one in ones:
		if not one.down or one.kind != "men":
			continue
		one.age += dt
		if one.age < 2.0:                             # (out of the straps first)
			continue
		one.ask_t -= dt
		if one.goal != null and (not is_instance_valid(one.goal) or not one.goal.alive()):      # (it is gone)
			one.goal = null
			one.ask_t = 0.0
		if one.ask_t <= 0.0:
			one.ask_t = randf_range(1.0, 1.8)
			_orders(one)
		if one.goal:
			if one.goal.gap_to(one.at) > 9.0:
				_run(one, one.goal.position, dt)
			elif bites:
				_storm(one)
		elif one.to != Vector3.INF and Vector2(one.to.x - one.at.x, one.to.z - one.at.z).length() > 2.0:
			_run(one, one.to, dt)
	if bites:
		for id: int in strikes:
			_bite(strikes[id])


## Whom he goes for: what they were sent for first, then whatever shoots. Where an island has to be taken nobody bothers with sheds: they go on to the next gun, or to the runway.
func _orders(one: One) -> void:
	if one.goal:
		return
	var least := SEES
	var isle := g.data.has("isle")
	for f in g.foes:
		if f.side == 0 or not f.alive() or f.shut or f.t.has("flat") or not (f.kind == "site" or f.type == "dock"):
			continue
		var its: bool = f.meant(g.goal_of)
		if isle and not its and f.type != "flak" or f.get_instance_id() == one.shuns:
			continue
		var d := f.gap_to(one.at) * (0.4 if its else (1.0 if f.type in ["flak", "sam"] else 1.9))
		if d < least:
			least = d
			one.goal = f
	if one.goal == null and isle and need == 0 and (guard > GUARD or not at_the_runway(one.at)):
		one.goal = _next_job(one)
		one.walk = 0.0
		guard -= int(one.goal != null and at_the_runway(one.at))
	if one.goal == null and one.to == Vector3.INF and isle and one.at.distance_to(g.middle) < MARCHES:
		one.to = g.middle + Vector3(randf_range(18.0, 34.0) * [-1.0, 1.0].pick_random(), 0, clampf(one.at.z - g.middle.z, -380.0, 380.0) + randf_range(-20.0, 20.0))


## Nothing near him: what they were sent for, or the next gun, however far (MARCHES). Those with few on their way to them come first.
func _next_job(one: One) -> Foe:
	var best: Foe = null
	var least := MARCHES
	for f in g.foes:
		if f.side == 0 or not f.alive() or f.shut or f.t.has("flat") or f.kind != "site" or not (f.meant(g.goal_of) or f.type in ["flak", "sam"]) or f.get_instance_id() == one.shuns:
			continue
		var there := 0
		for o in ones:
			there += int(o.goal == f)
		var d := f.gap_to(one.at) * (0.6 if f.meant(g.goal_of) else 1.0) + there * 25.0
		if d < least:
			least = d
			best = f
	if best and not told.has(best.get_instance_id()):
		told[best.get_instance_id()] = true
		g.say_feed("OUR MEN GO FOR THE %s" % best.t.title, Pix.BLUE)
	return best


func _run(one: One, to: Vector3, dt: float) -> void:
	var way := Vector3(to.x - one.at.x, 0, to.z - one.at.z).normalized()
	var on := one.at + way * RUNS * dt
	if World.wet(on.x, on.z):                         # along the shore, if that is possible
		for side: float in [0.7, -0.7, 1.4, -1.4]:
			on = one.at + way.rotated(Vector3.UP, side) * RUNS * dt
			if not World.wet(on.x, on.z):
				break
	one.walk += dt
	if World.wet(on.x, on.z) or one.goal and one.walk > MARCHES / RUNS * 1.4:
		if one.goal:
			one.shuns = one.goal.get_instance_id()
			one.goal = null
		else:
			one.to = one.at
		return
	one.at = Vector3(on.x, World.floor_y(on.x, on.z) + absf(sin(one.age * 9.0)) * 0.25, on.z)
	one.yaw = atan2(-way.x, -way.z)


## He is there: he shoots, or lays something against the wall.
func _storm(one: One) -> void:
	var id := one.goal.get_instance_id()
	if not strikes.has(id):
		strikes[id] = [one.goal, 0, randf_range(1.0, 3.0)]
		g.say_feed("THEY STORM THE %s" % one.goal.t.title, Pix.BLUE)
	strikes[id][1] += 1
	var to := one.goal.position - one.at
	one.yaw = atan2(-to.x, -to.z)
	if randf() < 0.45:
		var from := one.at + Vector3.UP * 1.6
		g.fx.puff(from + to.normalized() * 1.2, Vector3.ZERO, 0.5, 1.2, 0.06, Color(1.0, 0.86, 0.5), 5, 0.0, 0.01)
		g.fx.sparks(one.goal.position + Vector3(randf_range(-4, 4), randf_range(1, 6), randf_range(-4, 4)), 2, 20.0)
		Snd.at("gun", from, g.cam, -9.0)


## q: strikes[...]. So many of them for half a second; and now and then the others hit one.
func _bite(q: Array) -> void:
	var n: int = q[1]
	if n <= 0 or not is_instance_valid(q[0]):
		return
	var f: Foe = q[0]
	q[2] = float(q[2]) - 0.5
	if float(q[2]) <= 0.0:
		q[2] = float(STANDS.get(f.type, DEFENDS)) * randf_range(0.7, 1.3)
		for one in ones:
			if one.goal == f and one.down and f.gap_to(one.at) < 12.0:
				one.kind = ""
				lost += 1
				break
	if randf() < 0.12 and not f.type in ["flak", "sam"]:      # a charge against a thick wall
		var at := f.position + Vector3(randf_range(-0.4, 0.4) * f.foot.size.x, 3.0, randf_range(-0.4, 0.4) * f.foot.size.z)
		g.fx.boom(at, 9.0)
		g.bang(at, 0.5)
	g.harm(f, BITES * 0.5 * n * (1.0 if float(f.t.get("armor", 1.0)) > 0.2 else 1.6), f.position)


# ---------------------------------------------------------------- the story's own steps

## {"k": "hold", "men": n}: so many of them at the runway, for a moment. {"k": "crates", "of": n}: those crates down there, or landed with.
func step(s: Dictionary) -> bool:
	if s.k == "hold":
		return _hold(int(s.men), s.has("first"))
	return _bring(int(s.of))


func _hold(men: int, seize := false) -> bool:
	need = men
	g.goal_of = "men"
	var n := at_hand()
	var quiet: bool = seize or g.count("flak") <= int(int(g.data.isle.defences) * 0.25)
	hold_t = hold_t + g.step_dt if n >= men and quiet else 0.0
	if n < men and g.load_now.get("men", 0) == 0 and hang == 0 and queue == 0:
		_once("st4")
	if hold_t < HOLD_S or g.state != "fly":
		return false
	g.goal_of = ""
	need = 0
	hold_t = 0.0
	if seize:
		g.say_feed("THE RUNWAY IS OURS. NOBODY TAKES OFF", Pix.GREEN)
	return true


## Do enough of them stand on their runway? Then no fighter takes off from it (Strike._take_offs).
func sits_there() -> bool:
	return guard >= GUARD - 4


func _bring(of: int) -> bool:
	if need == 0:
		need = of
		g.load_now["crate"] = of
		g.kind = "crate"
	g.goal_of = "crates"
	var p := g.player
	if p.wheels and p.speed < 4.0 and at_the_runway(p.position) and int(g.load_now.crate) > 0:      # he has brought them himself
		landed_box += int(g.load_now.crate)
		g.load_now["crate"] = 0
		g.say_feed("CRATES UNLOADED", Pix.GREEN)
		Snd.play("clunk", 0.0)
	if int(g.load_now.crate) > 0 and landed_box < of or ones.any(func(o: One) -> bool: return o.kind == "crate" and not o.down) or g.state != "fly":
		return false
	g.goal_of = ""
	need = 0
	landed_box = mini(landed_box, of)
	if landed_box == 0:
		g.lose("st7")
		return false
	return true


func _once(id: String) -> void:
	if not told.has(id):
		told[id] = true
		g.say(id)


## Has it done what it was sent for, whatever happens to the plane afterwards?
func reached() -> bool:
	return g.data.has("isle") and g.data.isle.plan == "bring" and landed_box > 0 and int(g.load_now.get("crate", 0)) == 0


## For the rules (Isles.after), beside what beach.gd reports.
func report() -> Dictionary:
	match str(g.data.isle.plan):
		"bring": return {"crates": landed_box}
		"blind", "cut", "low": return {"men": at_hand(), "crates": landed_box}
	return {}


# ---------------------------------------------------------------- everything else the game asks

func fresh() -> void:
	queue = 0
	open_t = 0.0
	g.arm = "bomb"
	if int(g.load_now.get(g.kind, 0)) <= 0 or not SINKS.has(g.kind):
		g.kind = "men"


func trigger(_dt: float) -> bool:
	if g.gun_t <= 0.0:
		g.gun_t = 3.0
		g.say_feed("NO GUN.  %s: OPEN THE RAMP" % Main.key("rocket"), Pix.GOLD)
	return true


## (Everybody is out, and the button is the one for missiles then.)
func release() -> bool:
	_word()
	return true


## The place a bomb would hit is of no interest: the sight and draw show where they land.
func touch() -> bool:
	g.drop_at = [spot[0], spot[1]] if g.view == "sight" and not spot.is_empty() else []
	return false


## The bomb sight: whoever lies there looks at the place where they come down, and that is steeply below.
func rig(which: String) -> Array:
	if which != "sight":
		return []
	var p := g.player
	var at := p.position + p.att * Vector3(0, -2.5, -float(g.plane.nose) * float(g.plane.size))
	var f := Vector3(p.ahead().x, 0, p.ahead().z).normalized()
	var to: Vector3 = (spot[0] - at).normalized() if not spot.is_empty() else (f * 0.6 + Vector3.DOWN).normalized()
	looks = looks.slerp(to, 0.12).normalized() if looks.angle_to(to) < 1.5 else to
	return [at, Basis.looking_at(looks, (Vector3.UP + f * 1.5).normalized()), 72.0]


func hunts(_f: Foe) -> bool:
	return false


func tips() -> Array:
	var jump := "BELOW %d MPH, THEN %s: TWENTY JUMP" % [roundi(FAST * 2.23694), Main.key("rocket")]
	if Snd.easy():                                    # (let go of, it goes back to its cruising speed)
		jump = "HOLD %s: SLOWER.  THEN %s: 20 JUMP" % [Main.key("less"), Main.key("rocket")]
	return [["kit_stork_jump", 6.0, jump],
		["kit_stork_box", 18.0, "%s: MEN OR CRATES" % Main.key("swap")],
		["kit_stork_storm", 30.0, "FROM 1500 M UP NO FLAK REACHES YOU"],
		["bomb", 1e9, jump],
		["gun", 1e9, "NO GUN. %s: FLARES" % Main.key("roll")], ["missile", 1e9, "NO MISSILES. %s: FLARES" % Main.key("roll")]]


func draw(c: Control, w: float, h: float) -> void:
	var hud := c.get_parent() as Hud
	if need > 0:                                      # how far it is, under the goal, and where
		var men := g.goal_of == "men"
		var n := at_hand() if men else landed_box
		Pix.text(c, Vector2(w - 5.0, 25), "%d OF %d%s" % [n, need, "" if hold_t <= 0.0 else "  HOLD ON"], Pix.GREEN if n >= need else Pix.GOLD, 1, 2)
		_mark_runway(hud, c, w, h)
	if hang > 0:
		Pix.text(c, Vector2(w - 5.0, 35), "%d IN THE AIR" % hang, Pix.PAPER, 1, 2)
	if spot.is_empty() or g.player.wheels or g.scoped() > 0.0 or not _near_something(spot[0]):
		return
	var at: Vector3 = spot[0]
	var why := why_not_now()
	if why.begins_with("LEVEL"):                      # (in a turn: then he isn't aiming at anything)
		return
	why = {"TOO L": "HIGHER", "TOO F": "SLOWER"}.get(why.left(5), why)      # (one word: the whole of it he reads when he presses)
	var good: bool = why == "" and not spot[2]
	var col := Pix.RED if spot[2] else (Pix.DIM if why != "" else (Pix.GREEN if _any_good(at) else Pix.GOLD))
	var way := Vector3(g.player.vel.x, 0, g.player.vel.z).normalized()
	var wide := Vector2(_long() * 0.5 + 14.0, 22.0) if g.kind == "men" else Vector2(16.0, 16.0)
	for i in 44:
		var a := i * TAU / 44.0
		var q := hud._see(at + way * cos(a) * wide.x + way.cross(Vector3.UP) * sin(a) * wide.y + Vector3.UP * 2.0)
		if q.z > 0.0 and q.y < h * (0.76 if hud.k > 0.5 else 0.97):
			c.draw_rect(Rect2(Vector2(q.x, q.y).round(), Vector2.ONE * (2.0 if good else 1.0)), col)
	var m := hud._see(at)
	var low := h * (0.74 if hud.k > 0.5 else 0.95) - (20.0 if hud.k <= 0.5 and g.hint_t > 0.0 and g.hint != "" else 0.0)      # (a tip needs the lowest line, and he both of them)
	var say := "%.0f S" % float(spot[1]) if good else ("WATER" if spot[2] and why == "" else why)
	if m.z > 0.0 and m.y < low and m.x > 20.0 and m.x < w - 40.0:
		Pix.text(c, Vector2(m.x, m.y + 8.0).round(), say, col if why == "" else Pix.GOLD, 1, 1)
	elif g.view != "top":                             # under his own nose
		Pix.text(c, Vector2(clampf(m.x, w * 0.3, w * 0.7) if m.z > 0.0 else w * 0.5, low - 12.0).round(), "V  NOW  V" if over else "V  " + say, col if why == "" else Pix.GOLD, 1, 1)


## Only then the ring is of any interest: somebody of theirs, or the runway he has to go for, is not far ahead. And while he is letting go of them.
func _near_something(at: Vector3) -> bool:
	if queue > 0 or open_t > 0.0 or need > 0 and Vector2(at.x - g.middle.x, at.z - g.middle.z).length() < 2600.0:
		return true
	return need == 0 and g.foes.any(func(f: Foe) -> bool: return f.side == 1 and f.alive() and (f.kind == "site" or f.type == "dock") and f.position.distance_squared_to(at) < 5.0e6)


## Would they find something to do there?
func _any_good(at: Vector3) -> bool:
	if need > 0:
		return at_the_runway(at)
	return g.foes.any(func(f: Foe) -> bool: return f.side == 1 and f.alive() and f.kind == "site" and not f.t.has("flat") and f.gap_to(at) < SEES * 0.7)


func _mark_runway(hud: Hud, c: Control, w: float, h: float) -> void:
	var to := g.middle + Vector3.UP * 12.0
	var far := to.distance_to(g.player.position)
	var q := hud._see(to)
	if q.z < 0.0 or q.x < 12.0 or q.x > w - 12.0 or q.y < 40.0 or q.y > h * 0.94:
		hud._edge(c, q, Pix.GOLD, w, h * (0.80 if hud.k > 0.5 else 1.0), 6.0)
	elif far > 700.0:
		var o := Vector2(q.x, q.y).round()
		for i in 5:
			c.draw_rect(Rect2(o.x - i, o.y - 5 + i, i * 2 + 1, 1), Pix.GOLD)
			c.draw_rect(Rect2(o.x - i, o.y + 4 - i, i * 2 + 1, 1), Pix.GOLD)
		Pix.text(c, o + Vector2(0, -17), "RUNWAY %.1f KM" % (far / 1000.0), Pix.GOLD, 1, 1)


# ---------------------------------------------------------------- how they look

func _draw_them(dt: float) -> void:
	if packs.is_empty():
		for part: String in ["pilot", "chute", "crate"]:
			var like := Models.make(part, 1.0, 0.0)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = like.mesh
			mm.instance_count = ROOM
			mm.visible_instance_count = 0
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = like.material_override
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.layers = like.layers
			mi.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
			add_child(mi)
			like.free()
			packs[part] = mm
			for i in ROOM:
				mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	var n := {"pilot": 0, "chute": 0, "crate": 0}
	for one in ones:
		var big: float = SIZE[one.kind]
		var part := "pilot" if one.kind == "men" else "crate"
		var sway := Basis(Vector3.BACK, 0.10 * sin(one.at.y * 0.11 + one.yaw)) if one.open > 0.0 and not one.down else (Basis(Vector3.RIGHT, one.age * 4.0) if not one.down else Basis.IDENTITY)
		var turned := Basis(Vector3.UP, one.yaw) * sway
		var feet := 2.1 * big if part == "pilot" else 0.0
		_put(part, n, Transform3D(turned.scaled(Vector3.ONE * big), one.at + Vector3.UP * (feet if one.down else 0.0)))
		if one.open <= 0.0:
			continue
		var hung := big if part == "pilot" else big * 1.05
		var up := 0.0 if part == "pilot" else (3.0 + 3.4) * big
		if not one.down:
			var wide := lerpf(0.15, 1.0, one.open) * (1.0 if part == "pilot" else 1.25) * hung
			one.chute = Transform3D(turned.scaled(Vector3(wide, hung * lerpf(1.3, 1.0, one.open), wide)), one.at + turned.y * up)
		else:                                         # it comes down beside him, flat, and is gone after a while
			one.open = maxf(one.open - dt * (0.9 if one.open > 0.35 else 0.022), 0.0)
			var flat := smoothstep(0.35, 1.0, one.open)
			var size := smoothstep(0.0, 0.05, one.open)
			var b := Basis(Vector3.UP, one.yaw)
			one.chute = Transform3D(b.scaled(Vector3(hung * 0.8, hung * lerpf(0.10, 1.0, flat), hung * 0.8) * maxf(size, 0.01)), one.at + b * Vector3(lerpf(4.5, 0.0, flat), lerpf(-0.35, up, flat), 0.0) if part == "pilot" else one.at + b * Vector3(lerpf(5.0, 0.0, flat), lerpf(-0.35, up, flat), 0.0))
		_put("chute", n, one.chute)
	for part: String in packs:
		(packs[part] as MultiMesh).visible_instance_count = n[part]


func _put(part: String, n: Dictionary, t: Transform3D) -> void:
	if n[part] < ROOM:
		(packs[part] as MultiMesh).set_instance_transform(n[part], t)
		n[part] += 1
