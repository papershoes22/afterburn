extends Kit
## HORNBILL, the crane. Under its belly a claw hangs on a cable. The trick button, or the trigger while nothing hangs there, sends it down: it goes for the nearest thing it can carry (MASS, `goal`) by
## itself, as far to the side as its cable lets it, and while nobody touches the sticks the crane's computer stands over that thing (Rotor.spot). It takes it where it stands, and winds itself up again.
## The trigger lets go. A load swings like anything on a rope, hits what it swings into, and when it falls it is a bomb as heavy as it is (`_smash`). From low down (WHOLE) it just stands there again,
## and touching the ground on the hook does nothing to it: before, the claw closed six metres above a boulder, that jumped up to it, fell with the crane and burst.
## It also fetches our pilots off the land (`men`): the claw beside him, he holds on, and up he goes. And in the island war it carries one of our own guns from one island to another
## (the order "move": orders.gd, supply.gd `carried`).
## The weight works through the blades' own numbers (`_weigh`), so in every way of steering the same.

const UP_L := 1.6                 # the cable, wound up and let out (metres)
const DOWN_L := 17.0
const LONGEST := 42.0             # ... to reach something
const WINCH := 13.0               # metres a second
const SIZE := 1.6                 # the claw's model
const GRIP := 3.3                 # from the cable's end to where the talons hold
const SEEKS := 75.0               # so far away (on the flat) the claw finds something by itself, once it goes down
const CONE := 0.62                # it gets so far to the side, in shares of its cable
const TOUCH := 2.0                # so near it has to come
const SOFTLY := 8.0               # falling slower than this, it hurts nobody
const WHOLE := 13.0               # ... and slower than this (from about 9 m) it stands there again
const ROCK := 34.0                # a boulder breaks only when it falls faster (from about 60 m)
const SURE_S := 1.2               # he pulls the trigger to grab, and it has it already: so long that doesn't let go
const AGAIN_S := 20.0             # so long nobody shoots from something that has just been set down
const HITS := 10.0                # swinging faster than this, it hurts what it meets
const SLACK := 1.2                # so much cable too long, for a moment: it stands, and the claw opens by itself
const PAYS := 800                 # for a pilot
const MOST := 3                   # so many of them in a sortie, besides those shot down while he flies
const BARE := 0.03                # what the claw itself weighs, in shares of the crane
## How heavy, in shares of the crane's own weight. Whatever isn't here is too heavy for it (or is no thing to lift).
const MASS := {"strider": 0.78, "parked": 0.62, "tank": 0.50, "marcher": 0.05, "crawler": 0.24, "lorry": 0.18, "tanker": 0.27, "gun_truck": 0.21, "panzer": 0.42, "guard": 0.42, "flak": 0.24, "sam": 0.30, "roof_gun": 0.16, "roof_sam": 0.18, "jet": 0.26,
	"stinger": 0.34, "gunboat": 0.46, "coast": 0.46, "gen": 0.44, "skimmer": 0.3, "boulder": 0.36}
const TOO_BIG: Array[String] = ["colossus", "hive", "mast", "destroyer", "cruiser", "bunker", "dock", "lander_x", "freighter_x", "rocket", "sub", "behemoth"]
const SHOOTS: Array[String] = ["flak", "sam", "gun_truck", "roof_gun", "roof_sam", "gunboat", "panzer", "guard", "strider"]
const NO_LIFT := "NOTHING TO LIFT UP THERE"
## The sorties it is no use in: everything where planes or whole ships have to go, or thick walls.
const NOT_THERE := {
	"first": NO_LIFT, "patrol": NO_LIFT, "bombers": NO_LIFT, "shepherd": NO_LIFT, "sable": NO_LIFT, "thunder": NO_LIFT, "leviathan": NO_LIFT, "fleet": "A DESTROYER IS TOO HEAVY FOR IT", "fjord": "A DESTROYER IS TOO HEAVY FOR IT",
	"colossus": "COLOSSUS IS TOO HEAVY FOR IT", "dam": "NOTHING IT CAN DROP BREAKS A DAM", "silos": "NOTHING IT CAN DROP BREAKS A SILO", "harbor": "NOTHING IT CAN DROP BREAKS THOSE PENS",
}

var long := UP_L                  # the cable now
var down := false                 # what he wants
var at := Vector3.INF             # the cable's end
var v := Vector3.ZERO
var was_at := Vector3.INF         # where it hung from a moment ago
var turn := 0.0                   # the claw, round the cable
var slack := 0.0                  # how long the cable has been loose
var held: Foe                     # what hangs there
var closed_t := 9.0               # so long it has had it
var goal: Foe                     # what the claw goes for, or ...
var goal_man := {}                # ... whom
var seek_t := 0.0
var guide := Vector3.INF          # how fast the claw should go over there
var lands := Vector3.INF          # where it would come down if he let go now, in so many seconds, and is somebody there?
var lands_t := 0.0
var lands_on: Foe
var look_n := 0
var pulled := false               # the button for missiles is still down
var held_y := 0.0                 # how high that is, from its foot to its top
var rider := {}                   # ... or who
var loose: Array = []             # what is falling: {f, v, spin, age, ours}
var rocks: Array = []             # boulders lying about: [the Foe or null, where, seconds until there is another]
var laid := false
var men: Array = []               # pilots of ours: {at, node, smoke, sea}
var coming: Array = []            # ... still under their parachutes: [seconds, where]
var known: Array[int] = []
var saved := 0
var sent := 0
var next_s := 7.0
var pressed := false
var hit_t := {}                   # whom it has just hit
var says_t := 0.0
var dip := 0.0                    # the camera looks down at the claw
var just: Foe                     # what it has just let go of: not again at once
var just_t := 0.0
var claw: MeshInstance3D
var shut_one: MeshInstance3D
var cable: MeshInstance3D
# ---- the island war: the order to carry a gun
var stock: Array = []             # [the gun, its number on the island it comes from, its kind]
var stands := {}                  # {"gun": Foe, "which": int, "at": Vector2} once it stands where it should


func _init(game: Game) -> void:
	super(game)
	claw = Models.make("claw", SIZE)
	shut_one = Models.make("claw_shut", SIZE)
	add_child(claw)
	add_child(shut_one)
	cable = MeshInstance3D.new()
	var rope := CylinderMesh.new()
	rope.top_radius = 0.10
	rope.bottom_radius = 0.10
	rope.height = 1.0
	rope.radial_segments = 5
	rope.rings = 1
	cable.mesh = rope
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.05, 0.05, 0.06)
	cable.material_override = mat
	add_child(cable)


static func no_use(about: Dictionary) -> String:
	if about.is_empty():                              # Endless
		return NO_LIFT
	if not about.has("isle"):
		return NOT_THERE.get(about.get("id", ""), "")
	match str(about.isle.plan):
		"hunt", "escort", "sea", "beach": return "SHIPS ARE TOO HEAVY FOR IT"
		"intercept": return NO_LIFT
	return ""


# ---------------------------------------------------------------- the hands

func tricky() -> bool:
	return true


func trick(is_long: bool) -> void:
	if is_long:
		g.used["kit_hornbill_aft"] = true
		g.seats.swap()
		return
	if g.player.wheels:
		g.hands.say("FIRST OFF THE GROUND", Pix.GOLD)
		Snd.play("empty", -7.0)
		return
	down = not down
	goal = null
	goal_man = {}
	seek_t = 0.0
	g.used["kit_hornbill_grab"] = true
	Snd.play("detent", -2.0, 0.8)
	if down and held == null and rider.is_empty():
		just_t = 0.0                                  # (he says so: then also what it has just let go of. It went for another boulder instead)
		_seek()
		if goal == null and goal_man.is_empty():
			g.hands.say("NOTHING TO LIFT WITHIN %d M" % int(SEEKS), Pix.DIM)


## One button for both: with an empty claw it grabs, with a full one it lets go. Once for every pull.
func trigger(_dt: float) -> bool:
	if not pressed:
		pressed = true
		_grab_or_drop()
	return true


func release() -> bool:
	if not pulled:
		pulled = true
		_grab_or_drop()
	return true


func _grab_or_drop() -> void:
	if held and closed_t < SURE_S:
		g.hands.say("IT HAS IT.  %s AGAIN: LET GO" % Main.key("fire"), Pix.GREEN)
	elif held or not rider.is_empty():
		_let_go()
	elif not down:
		trick(false)


func _let_go() -> void:
	if held:
		g.used["kit_hornbill_ring"] = true
		_open()
		down = false
	elif not rider.is_empty():
		g.hands.say("HE IS HOLDING ON TO IT", Pix.GOLD)


## The man at the back window: not at what the claw is after, nor at what stands ready for it right here (unless it shoots).
func spares(f: Foe) -> bool:
	if is_same(f, goal):
		return true
	if held or not MASS.has(f.type):
		return false
	var off := f.position - g.player.position
	return Vector2(off.x, off.z).length() < SEEKS * 2.0 and (down or not f.type in SHOOTS and g.player.speed < 40.0)


func on_us(f: Foe) -> bool:
	return f == held or loose.any(func(q: Dictionary) -> bool: return is_same(q.f, f)) or \
			MASS.has(f.type) and g.player.position.y - 4.0 > _top_of(f).y      # (hanging right over it: a launcher counts 20 m taller than it is, so that shots find it)


func first_arm() -> String:
	return "CLAW"


func fresh() -> void:
	pass


## A new one: whatever hung there is gone with the old one.
func again() -> void:
	long = UP_L
	down = false
	goal = null
	goal_man = {}
	lands = Vector3.INF
	at = Vector3.INF
	was_at = Vector3.INF


func away() -> void:
	if held and is_instance_valid(held):
		held.shut = false
		held.mode = ""
	held = null


# ---------------------------------------------------------------- every moment

func anchor() -> Vector3:
	return g.player.position + g.player.att * Vector3(0, -0.36, 0) * float(g.plane.size)


## So heavy is what hangs there, in shares of the crane.
func weight() -> float:
	return BARE + (float(MASS.get(held.type, 0.3)) if held else 0.0) + (0.02 if not rider.is_empty() else 0.0)


func tick(dt: float) -> void:
	var p := g.player
	if not g.pad.fire:
		pressed = false
	if not g.pad.release:
		pulled = false
	closed_t += dt
	if g.seats.at == "aft" and g.pad.rocket:          # (the man at the back window has a button for it, too)
		g.pad.rocket = false
		_let_go()
	if held and (not is_instance_valid(held) or not held.alive()):
		held = null
	_weigh()
	var a := anchor()
	if at == Vector3.INF or was_at == Vector3.INF:
		at = a + Vector3.DOWN * long
		v = p.vel
	elif a.distance_to(was_at) > 60.0:                # (the way there has been skipped: it comes along)
		at += a - was_at
		v = p.vel
	was_at = a
	var eyes_on := lands if held else (_goal_at() if down and _wants() else Vector3.INF)      # the camera looks down until that is in the picture
	var dip_to := 0.0
	if eyes_on != Vector3.INF:
		dip_to = clampf(asin(clampf((g.cam.position.y - eyes_on.y) / maxf(g.cam.position.distance_to(eyes_on), 1.0), 0.0, 1.0)) - 0.26, 0.0, 0.58)      # (no further, or the crane itself is out of it)
	dip = lerpf(dip, dip_to, 1.0 - exp(-2.2 * dt))
	if p.wheels:
		down = false
	seek_t -= dt
	if down and held == null and rider.is_empty():
		if seek_t <= 0.0 or not _wants():
			seek_t = 0.25
			_seek()
	else:
		goal = null
		goal_man = {}
	_stand_over()
	_wind(dt)
	guide = Vector3.INF
	if down and _wants():
		var to := _goal_at() - (at + Vector3.DOWN * GRIP)
		var far := Vector2(to.x, to.z).length()
		if Vector2(_goal_at().x - a.x, _goal_at().z - a.z).length() < CONE * long + 4.0:
			guide = Vector3(to.x, 0, to.z) / maxf(far, 0.01) * minf(far * 2.6, 13.0) + (goal.vel if goal else Vector3.ZERO)
	var n := 4
	for i in n:
		_swing(dt / n, a - p.vel * dt * (1.0 - float(i + 1) / n), p.vel)
	if held and at.y > a.y - 0.4 and not p.wheels:    # it stands on its load, like on a leg
		var up := minf(at.y - a.y + 0.4, 6.0 * dt)
		p.position.y += up
		p.vel.y = maxf(p.vel.y, 0.0)
	turn += dt * clampf(v.length() * 0.02, 0.05, 0.5)
	_hang(a)
	if held:
		_batter(dt)
		_stands_now(dt)
	elif rider.is_empty() and long > UP_L + 0.5 and down:
		_feel()
	_look_where()
	if not rider.is_empty() and long <= UP_L + 0.6:
		_aboard()
	_somebody_down(dt)
	_lay(dt)


## The blades have to carry it all: less is left for climbing, for speed and for turning. (Half as much less as at first: with a tank on the hook it was no fun to fly.)
func _weigh() -> void:
	var r := g.player.rotor
	if r == null or not g.plane.has("rotors"):        # (the next plane is chosen, and this flight fades out)
		return
	var d: Dictionary = g.plane.rotors
	var m := weight()
	r.lift = float(d.lift) / (1.0 + m)
	r.fast = float(d.fast) * (1.0 - 0.22 * m)
	r.climb = float(d.climb) * (1.0 - 0.38 * m)
	r.heave = float(d.heave) * (1.0 - 0.38 * m)
	r.nose = float(d.nose) * (1.0 - 0.25 * m)
	r.lean = float(d.lean) * (1.0 - 0.25 * m)
	r.drag = Craft.G * tan(Rotor.NOSE) / (r.fast * r.fast)


# ---------------------------------------------------------------- it goes for something by itself

func _wants() -> bool:
	return not goal_man.is_empty() and goal_man in men or goal != null and is_instance_valid(goal) and may_lift(goal)


## What to grip: the top of it.
func _goal_at() -> Vector3:
	return (goal_man.at as Vector3) + Vector3.UP * 3.0 if not goal_man.is_empty() else _top_of(goal)


## The nearest thing it can carry. What he has picked himself comes before others, and a pilot of ours before them all.
func _seek() -> void:
	var a := g.player.position + g.player.vel * 0.7
	var least := SEEKS
	var last := goal
	goal = null
	goal_man = {}
	for q: Dictionary in men:
		var d := Vector2(q.at.x - a.x, q.at.z - a.z).length()
		if d < least:
			least = d
			goal_man = q
	if not goal_man.is_empty():
		return
	for f in things():
		var d := Vector2(f.position.x - a.x, f.position.z - a.z).length()
		if d > SEEKS or not may_lift(f) or f.vel.length() > 24.0:
			continue
		if f == g.choice.who:
			d *= 0.3
		if g.goal_of == "stock" and f.type == "boulder":      # (he has come for a gun)
			d += SEEKS * 0.6
		if is_same(f, last):                          # (it doesn't change its mind over a metre)
			d -= 14.0
		if d < least:
			least = d
			goal = f


## While nobody touches the sticks the crane stands over it, no higher than its cable reaches and not down among the trees (rotor.gd).
func _stand_over() -> void:
	var r := g.player.rotor
	if r == null:
		return
	r.spot = Vector3.INF
	r.spot_y = INF
	if g.player.wheels or not _wants():
		return
	var to := _goal_at()
	r.spot = to
	r.spot_v = goal.vel if goal else Vector3.ZERO
	var y := g.player.position.y
	var under := maxf(World.solid_y(g.player.position.x, g.player.position.z), World.solid_y(lerpf(g.player.position.x, to.x, 0.5), lerpf(g.player.position.z, to.z, 0.5)))
	r.spot_y = maxf(clampf(y, to.y + 20.0, to.y + LONGEST - 9.0), under + 16.0)
	var low := to.y + 10.0 - y                        # so close above it there is no room left for the claw
	if low > 0.0 and Vector2(to.x - g.player.position.x, to.z - g.player.position.z).length() < 20.0:
		g.player.vel.y = maxf(g.player.vel.y, minf(low, 4.0))


func _wind(dt: float) -> void:
	var a := was_at
	var to := UP_L
	if down and (held or not rider.is_empty()):       # down with it, as far as it takes
		to = LONGEST
	elif down and _wants():
		var it := _goal_at() + Vector3.UP * GRIP
		to = clampf(a.distance_to(it) + 0.3, UP_L + 1.0, LONGEST)
		if Vector2(it.x - a.x, it.z - a.z).length() > CONE * to + 4.0:      # (not there yet: it would only drag through the trees)
			to = minf(to, DOWN_L)
	elif down:
		to = clampf(a.y - _floor(a, a.y) - GRIP - 2.0, UP_L + 1.0, DOWN_L)
	var loosely := at.distance_to(was_at) < long - SLACK
	if to > long and loosely:                         # (it lies on the ground: no more of it)
		return
	var before := long
	long = move_toward(long, to, WINCH * dt * (1.0 - 0.8 * minf(weight(), 0.7) if to < long else 1.0))
	if long != before:
		var fast := absf(long - before) / maxf(dt, 0.0001) / WINCH
		Snd.loop("move", -13.0, 0.75 + 0.35 * fast)
		if long == UP_L or long == DOWN_L:
			Snd.play("clunk", -8.0, 1.3)


## The lowest thing on the cable: so far below its end.
func _tall() -> float:
	return GRIP + (held_y if held else (3.2 if not rider.is_empty() else 0.0))


## The ground, the water or a roof below this place. Beside a house it is the street, not the roof.
func _floor(q: Vector3, low: float) -> float:
	var y := maxf(World.floor_y(q.x, q.z), 0.0)
	var roof := g.town.roof_at(q.x, q.z, 0.0) if g.town else 0.0
	return maxf(y, roof) if roof > 0.0 and low > roof - 3.5 else y


## A weight on a rope. a: what it hangs from, moving at va.
func _swing(dt: float, a: Vector3, va: Vector3) -> void:
	v += Vector3.DOWN * Craft.G * dt
	var wind := v - va * 0.35                         # (the wash of the blades goes along with it, and calms it)
	v -= (wind * wind.length() * 0.0030 + (v - va) * (0.45 if down else 1.6)) * dt
	if guide != Vector3.INF:                          # the winch man steers it there
		v += Vector3(guide.x - v.x, 0.0, guide.z - v.z) * minf(6.0 * dt, 1.0)
	at += v * dt
	var out := at - a
	var far := out.length()
	if far > long:
		var n := out / far
		at = a + n * long
		var away_v := (v - va).dot(n)
		if away_v > 0.0:
			v -= n * away_v
			if held and not g.player.wheels:          # what swings pulls the crane along
				var pull := n * away_v * weight() * 0.22
				g.player.vel += Vector3(pull.x, 0.0, pull.z)
	var tall := _tall()
	var low := at.y - tall
	var under := _floor(at, low)
	if low < under:
		var hard := -v.y
		at.y = under + tall
		v.y = maxf(v.y, 0.0)
		v = v.lerp(Vector3.ZERO, 1.0 - exp(-5.0 * dt))
		if hard > 3.0:
			_bumps(hard, Vector3(at.x, under, at.z))
	if (at - a).length() > long + 2.5 and at.y < a.y:                # it has got caught on something while he flew on: up over it
		at = a + (at - a).normalized() * (long + 2.5)


func _bumps(hard: float, where: Vector3) -> void:
	if World.wet(where.x, where.z):
		g.fx.splash(where + Vector3.UP * 0.5, 1.5 + (held_y if held else 0.0) * 0.5)
	else:
		g.fx.puff(where + Vector3.UP, Vector3(randf_range(-3, 3), 2.0, randf_range(-3, 3)), 2.0, 7.0, 1.2, Color(0.66, 0.60, 0.50), 0, 1.0, 1.4)
	if hard > 5.0 and says_t <= 0.0:
		says_t = 0.5
		Snd.play("clank", -6.0, 0.8 if held else 1.3)


## Where the claw and what it holds are in the picture.
func _hang(a: Vector3) -> void:
	var up := (a - at).normalized() if a.distance_to(at) > 0.3 else Vector3.UP
	up = up.slerp(Vector3.UP, maxf(clampf((long - at.distance_to(a)) / 3.0, 0.0, 1.0), 1.0 - smoothstep(0.0, 0.9, closed_t))).normalized() if up.y > 0.0 else Vector3.UP
	var side := up.cross(Vector3.FORWARD.rotated(Vector3.UP, turn)).normalized()
	var b := Basis(side, up, side.cross(up)).orthonormalized()
	var full := held != null or not rider.is_empty()
	for m: MeshInstance3D in [claw, shut_one]:
		m.visible = g.player.visible and (m == shut_one) == full
		m.global_transform = Transform3D(b.scaled(Vector3.ONE * SIZE), at)
	var way := at - a
	var far := maxf(way.length(), 0.05)
	cable.visible = g.player.visible
	var y := -way / far
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.BACK).normalized()
	cable.global_transform = Transform3D(Basis(x, y * far, x.cross(y)), a + way * 0.5)
	if held:
		var t := Basis(Vector3.UP, turn)
		held.frame = (Basis(side, up, side.cross(up)) if up.y < 0.999 else t).orthonormalized()
		held.att = held.frame
		held.vel = v
		held.speed = v.length()
		held.position = at - up * GRIP - held.att.y * held.foot.end.y
		held.body.basis = held.att.scaled_local(Vector3.ONE * float(held.t.size))
	elif not rider.is_empty():
		(rider.node as Node3D).global_transform = Transform3D(b.scaled(Vector3.ONE * 1.5), at - up * (GRIP + 2.6))


# ---------------------------------------------------------------- it closes

func may_lift(f: Foe) -> bool:
	if just_t > 0.0 and is_same(f, just) or not is_instance_valid(f) or not f.alive() or f.shut or f.fled or not MASS.has(f.type):
		return false
	return f.side == 1 or f.type == "boulder" or stock.any(func(q: Array) -> bool: return q[0] == f)


## Everything there is to grip: theirs, our own guns, and the rocks.
func things() -> Array[Foe]:
	var out := g.foes.duplicate()
	for q: Array in rocks:
		if q[0] != null and is_instance_valid(q[0]):
			out.append(q[0])
	return out


func _top_of(f: Foe) -> Vector3:
	return f.position + Vector3.UP * f.foot.end.y


## The talons on it: they close. It stays where it stands until the cable pulls.
func _feel() -> void:
	var tip := at + Vector3.DOWN * GRIP
	if _wants():
		var to := _goal_at() - tip
		var near := TOUCH + (1.5 if goal == null else minf(goal.vel.length() * 0.10, 1.5))
		if Vector2(to.x, to.z).length() < near and absf(to.y) < near:
			if goal:
				_close(goal)
				return
			rider = goal_man
			men.erase(goal_man)
			goal_man = {}
			down = false
			Snd.play("clunk", -3.0, 1.4)
			g.say_feed("HE IS HOLDING ON.  UP WITH HIM", Pix.GREEN)
			return
	if says_t > 0.0:
		return
	for f in g.foes:
		if TOO_BIG.has(f.type) and f.alive() and f.position.distance_squared_to(tip) < 6400.0 and f.gap_to(tip) < 1.5 and tip.y - _top_of(f).y < 3.0:
			says_t = 2.5
			g.hands.say("%s: TOO HEAVY FOR IT" % f.t.title, Pix.RED)
			Snd.play("clank", -5.0, 0.7)
			return


func _close(f: Foe) -> void:
	held = f
	held_y = clampf(f.foot.end.y + f.stands_at(), 1.0, 40.0)          # (from where it stands on the ground: what goes down into the ground comes along, but counts for nothing)
	down = false
	closed_t = 0.0
	goal = null
	f.mode = "led"
	f.shut = true
	turn = atan2(-f.att.z.x, -f.att.z.z) + PI
	at = _top_of(f) + Vector3.UP * GRIP
	long = maxf(long, at.distance_to(was_at))
	v = f.vel
	slack = 0.0
	g.used["kit_hornbill_grab"] = true
	if g.mark == f:
		g.mark = null
	g.say_feed("%s ON THE HOOK" % f.t.title, Pix.GREEN)
	Snd.play("clunk", 2.0, 0.7)
	Snd.play("clank", -3.0)
	Snd.rumble(0.7, 0.5, 0.25)
	g.shake = maxf(g.shake, 0.25)
	if f.kind == "site" and f.type != "boulder":      # torn off its feet
		g.fx.debris(f.position + Vector3.UP, 8, 16.0, 1.0, Color(0.5, 0.48, 0.44), Vector3(3, 2, 3))
	if f.side == 0:
		g.beach.relight()


## It lets go.
func _open() -> void:
	var f := held
	held = null
	slack = 0.0
	if not is_instance_valid(f):
		return
	just = f
	just_t = 4.0
	loose.append({"f": f, "v": v, "spin": Vector3(randf_range(-0.5, 0.5), 0.2, randf_range(-0.5, 0.5)) * clampf(v.length() / 20.0, 0.1, 1.2), "age": 0.0})
	Snd.play("release", 0.0, 0.8)
	Snd.rumble(0.4, 0.2, 0.15)
	g.player.vel.y += 1.5 * float(MASS.get(f.type, 0.3))      # (it jumps up, so much lighter)
	if f.side == 1 and lands != Vector3.INF and lands_t > 1.4:
		g.fired += 1


## He has let it down until it stands: the claw opens by itself, and comes up again.
func _stands_now(dt: float) -> void:
	var on := at.y - _tall() < _floor(at, at.y - _tall()) + 0.35
	slack = slack + dt if on and down and closed_t > 1.0 and v.length() < 6.0 else 0.0
	if slack > 0.2:
		_open()
		down = false


## Where it would come down if he let go now, and on whom.
func _look_where() -> void:
	look_n += 1
	if held == null:
		lands = Vector3.INF
		lands_on = null
		return
	if look_n % 3 > 0:
		return
	lands = Vector3.INF
	lands_on = null
	var q := held.position
	var w := v
	for i in 60:
		w += Vector3.DOWN * Craft.G * 0.12
		q += w * 0.12
		var under := _floor(q, q.y + 1.0)
		if q.y <= under + 0.3:
			lands = Vector3(q.x, under, q.z)
			lands_t = (i + 1) * 0.12
			break
	if lands == Vector3.INF or w.length() < WHOLE:
		return
	var least := 0.45 * _wide(held)
	for f in g.foes:
		if f == held or f.side == 0 or not f.alive() or f.shut or not f.kind in Foe.GROUND and f.kind != "sea" or f.position.distance_squared_to(lands) > 90000.0:
			continue
		var gap := f.gap_to(lands - f.vel * lands_t)
		if gap < (least if not f.t.has("flat") else minf(least, 4.0)):
			least = gap
			lands_on = f


## How far around a falling one hurts. (A boulder: 50 m. At first it was 34, less than one shell of the AC-130's big gun, and that fires every four seconds.)
func _wide(it: Foe) -> float:
	return 20.0 + 50.0 * sqrt(float(MASS.get(it.type, 0.3)))


# ---------------------------------------------------------------- it swings into something

func _batter(dt: float) -> void:
	for id: int in hit_t.keys():
		hit_t[id] = float(hit_t[id]) - dt
		if hit_t[id] <= 0.0:
			hit_t.erase(id)
	var mid := at + Vector3.DOWN * (GRIP + held_y * 0.5)
	var r := 1.5 + held.foot.size.length() * 0.22
	for f: Foe in g.foes.duplicate():
		if f == held or f.side == 0 or not f.alive() or f.shut or f.kind in ["boss", "part"] or f.t.has("flat") or hit_t.has(f.get_instance_id()):
			continue
		if f.position.distance_squared_to(mid) > 6400.0:
			continue
		var fast := (v - f.vel).length()
		if fast < HITS or not _meets(f, mid - (v - f.vel) * dt, mid, r):
			continue
		hit_t[f.get_instance_id()] = 0.6
		var m := weight()
		_hits(f, fast * (4.0 + 46.0 * m), mid)
		v = v.lerp(f.vel, 0.55 if f.big() else 0.2)
		if held:
			_dent(fast * 1.1, mid)
	if g.town and v.length() > HITS and not hit_t.has(0):
		var q := g.town.inside(mid + v.normalized() * r * 0.5)
		if q:
			hit_t[0] = 0.45
			g.strike.blast(mid + v.normalized() * r, v.length() * (3.0 + 22.0 * weight()), v.length() * 4.0, 9.0, false, 0.05)
			g.fx.debris(mid, 9, 20.0, 1.1, Color(0.6, 0.57, 0.52), Vector3(3, 3, 3))
			Snd.play("collapse", -9.0, 1.4)
			g.shake = maxf(g.shake, 0.3)
			v = v.bounce((mid - Vector3(q.at.x, mid.y, q.at.z)).normalized()) * 0.35
			if held:
				_dent(14.0, mid)


func _dent(dmg: float, where: Vector3) -> void:
	if held.type != "boulder":
		g.harm(held, minf(dmg, held.full * 0.3), where)


func _meets(f: Foe, a: Vector3, b: Vector3, r: float) -> bool:
	var inv := f.body.global_transform.orthonormalized().affine_inverse()
	var its := f.foot.grow(r)
	return its.has_point(inv * b) or its.intersects_segment(inv * a, inv * b) != null


func _hits(f: Foe, dmg: float, where: Vector3) -> void:
	g.fx.sparks(where, 8, 50.0, f.vel)
	Snd.play("clank", 0.0, 0.7)
	Snd.play("boom1", -9.0, 1.2)
	g.shake = maxf(g.shake, 0.35)
	g.harm(f, dmg * (0.6 + 0.4 * float(f.t.get("armor", 1.0))), where)
	if not f.alive():
		g.score += 150
		g.say_feed("SMASHED  +150", Pix.GOLD)


# ---------------------------------------------------------------- it falls

func always(dt: float) -> void:
	says_t -= dt
	just_t -= dt
	for q: Dictionary in loose.duplicate():
		_falls_on(q, dt)
	if g.state in ["crash", "eject", "chute", "lost"]:      # the crane is gone: what hung there falls, and whoever held on to it, too
		if held:
			_open()
		if not rider.is_empty():
			men.append(rider)
			rider.at = Vector3(at.x, maxf(World.floor_y(at.x, at.z), 0.0), at.z)
			_put_down(rider)
			rider = {}
	for m: MeshInstance3D in [claw, shut_one, cable]:
		if not g.player.visible or g.state in ["crash", "eject", "chute", "demo"]:
			m.visible = false
	_pilots(dt)


func _falls_on(q: Dictionary, dt: float) -> void:
	var f: Variant = q.f
	if not is_instance_valid(f) or not (f as Foe).alive():
		loose.erase(q)
		return
	var it := f as Foe
	var a := it.position
	q.age += dt
	q.v += Vector3.DOWN * Craft.G * dt
	it.position += q.v * dt
	it.vel = q.v
	var s: Vector3 = q.spin
	it.att = (it.att * Basis(Vector3.RIGHT, s.x * dt) * Basis(Vector3.UP, s.y * dt) * Basis(Vector3.BACK, s.z * dt)).orthonormalized()
	it.frame = it.att
	it.body.basis = it.att.scaled_local(Vector3.ONE * float(it.t.size))
	var r := it.foot.size.length() * 0.24
	for o in g.foes:
		if o == it or o.side == 0 or not o.alive() or o.shut or o.kind in ["boss", "part"] or o.t.has("flat") or o.position.distance_squared_to(it.position) > 6400.0:
			continue
		if q.v.length() > SOFTLY and _meets(o, a + Vector3.UP * r, it.position + Vector3.UP * r, r):
			loose.erase(q)
			_smash(it, q.v, it.position, o)
			return
	var under := _floor(it.position, it.position.y + 1.0) + it.stands_at()      # (a parked fighter's middle is high up over its wheels)
	var wall := g.town.inside(it.position + Vector3.UP * 1.0) if g.town and q.v.length() > SOFTLY else null
	if it.position.y > under + 0.05 and wall == null:
		return
	loose.erase(q)
	it.position.y = maxf(it.position.y, under)
	if q.v.length() > WHOLE or it.att.y.y < 0.6 and it.type != "boulder":
		_smash(it, q.v, it.position, null)
	else:
		_stand(it)


## As heavy as it is, as fast as it comes. on: whom it has met on its way.
func _smash(it: Foe, how: Vector3, where: Vector3, on: Foe) -> void:
	var m := float(MASS.get(it.type, 0.3))
	var k := clampf(how.length() / 27.0, 0.45, 1.6)
	var soft := (150.0 + 1700.0 * m) * k
	var wide := _wide(it) * lerpf(1.0, k, 0.5)
	it.shut = false
	it.mode = ""
	it.vel = Vector3.ZERO
	var title: String = it.t.title
	var wet := World.wet(where.x, where.z) and where.y < 2.0
	var rock := it.type == "boulder"
	if rock and (wet or how.length() > ROCK):
		_another(it)
	elif rock:                                        # it only goes into the ground a little, and can be used again
		_lies(it)
	else:
		if it.side == 0:                              # (one of our own)
			g.say_feed("THE %s IS IN PIECES" % title, Pix.RED)
		g.harm(it, 1.0e6, where)
	if wet:
		g.fx.splash(where + Vector3.UP, 9.0 + 14.0 * m)
	elif rock:                                        # stone doesn't burn: earth and dust fly, and pieces of it if it broke
		g.fx.crater(where, 15.0)
		g.fx.dust(where, 24.0)
		g.fx.debris(where + Vector3.UP * 2.0, 10 if how.length() < ROCK else 26, 26.0, 1.5, Color(0.46, 0.44, 0.41), Vector3(4, 3, 4))
	else:
		g.fx.boom(where + Vector3.UP * 2.0, 12.0 + 22.0 * m)
		g.fx.debris(where + Vector3.UP * 2.0, 12, 34.0, 1.4, Color(0.42, 0.40, 0.38), Vector3(4, 3, 4))
		g.ground.burn(where, 8.0 + 9.0 * m)
	if rock:
		Snd.at("collapse", where, g.cam, 3.0)
		Snd.at("boom2", where, g.cam, -7.0)
	else:
		g.bang(where, 1.0)
	g.shake = maxf(g.shake, 0.5 * clampf(1.0 - where.distance_to(g.player.position) / 500.0, 0.0, 1.0))
	if on and is_instance_valid(on) and on.alive():
		g.harm(on, soft * 1.4, where)
	var hits := g.strike.blast(where + Vector3.UP * 1.5, soft, soft * 0.72, wide, false, 0.35)
	if on and not hits.has(on):
		hits.append(on)
	for f: Foe in g.foes.duplicate():                 # a runway has to be hit itself: but then by something as heavy as this
		if f.t.has("flat") and f.side == 1 and f.alive() and f.gap_to(where) < 5.0:
			g.harm(f, 240.0 * k, where)
			hits.append(f)
	var gone := hits.filter(func(f: Foe) -> bool: return is_instance_valid(f) and not is_same(f, it) and not f.alive()).size()
	if gone > 0:
		g.score += 200 * gone
		g.say_feed("%s DROPPED ON %s  +%d" % [title, "ANOTHER ONE" if gone == 1 else "%d OTHERS" % gone, 200 * gone], Pix.GOLD)
		Snd.play("accept", -8.0)


## A boulder that has come down in one piece.
func _lies(it: Foe) -> void:
	it.settle()
	it.position.y = maxf(_floor(it.position, it.position.y + 4.0), it.position.y - 0.2) - 0.5
	it.show_body(0.0, g.fx.now)


## Put down gently: it goes on where it was. In the water nothing does.
func _stand(it: Foe) -> void:
	it.shut = false
	it.mode = ""
	it.vel = Vector3.ZERO
	it.speed = 0.0
	var on := Vector3(-it.att.z.x, 0, -it.att.z.z)
	it.face(on.normalized() if on.length() > 0.05 else Vector3.FORWARD)
	if World.wet(it.position.x, it.position.z) and it.kind != "sea" and it.position.y < 1.0:
		g.fx.splash(it.position + Vector3.UP, 7.0)
		if it.type == "boulder":
			_another(it)
			return
		g.say_feed("THE %s IS UNDER WATER" % it.t.title, Pix.GOLD if it.side == 1 else Pix.RED)
		g.harm(it, 1.0e6, it.position)
		return
	if it.kind == "sea" and not World.wet(it.position.x, it.position.z):
		g.say_feed("A BOAT ON LAND", Pix.GOLD)
		g.harm(it, 1.0e6, it.position)
		return
	if it.kind == "site" and not it.t.has("roof"):
		it.settle()
	it.show_body(0.0, g.fx.now)
	Snd.play("clunk", -4.0, 0.6)
	g.fx.puff(it.position + Vector3.UP, Vector3(0, 2, 0), 3.0, 9.0, 1.4, Color(0.66, 0.60, 0.50), 0, 1.0, 1.4)
	if it.type == "boulder":
		return
	if it.side == 0:
		_put_there(it)
	else:
		it.ducks = AGAIN_S                            # (its crew has to find its feet first: it stands right below him)
		it.rocket_t = maxf(it.rocket_t, AGAIN_S)
		g.say_feed("THE %s STANDS AGAIN" % it.t.title, Pix.DIM)


# ---------------------------------------------------------------- rocks

## Boulders in the fields round the target and beside our own runway: when everything else is used up there is still something to drop.
func _lay(dt: float) -> void:
	if not laid:
		laid = true
		var far := g.middle.distance_to(g.field) > 1500.0
		for k in 8 if far else 4:
			var home := k >= 4 or not far
			for i in 420:                             # (the nearer the better, but where there are only trees a little further out)
				var q := (g.field if home else g.middle) + Vector3(randf_range(110.0, 420.0) if home else randf_range(330.0, 760.0) + maxf(i - 150.0, 0.0) * 3.0, 0, 0).rotated(Vector3.UP, randf() * TAU)
				if _open_land(q, 20.0) and not g.on_strip(q) and absf(q.x - g.field.x) > 60.0:
					rocks.append([null, Vector3(q.x, World.floor_y(q.x, q.z), q.z), 0.0])
					break
	for q: Array in rocks:
		if q[0] != null and is_instance_valid(q[0]):
			continue
		q[2] -= dt
		if q[2] <= 0.0:
			var f := g.spawn("boulder", q[1], Vector3.FORWARD.rotated(Vector3.UP, (q[1] as Vector3).x))
			g.foes.erase(f)                           # (nobody shoots at it, nobody counts it)
			f.side = 0
			f.settle()
			f.position.y -= 0.5
			f.show_body(0.0, g.fx.now)
			q[0] = f


## It is in pieces: after a while there is another one where it lay.
func _another(f: Foe) -> void:
	for q: Array in rocks:
		if is_same(q[0], f):
			q[0] = null
			q[2] = 15.0
	g.drop(f)


# ---------------------------------------------------------------- pilots of ours on the ground

## Somebody of ours has been waiting out there since yesterday; and whoever is shot down while he flies gets out, too.
func _somebody_down(dt: float) -> void:
	for f in g.falling:
		if f.side == 0 and f.kind in ["air", "path"] and f.type != "bishop" and not f.get_instance_id() in known:
			known.append(f.get_instance_id())
			coming.append([4.0, f.position + Vector3(f.vel.x, 0, f.vel.z) * 1.5])
			g.say_feed("HE IS OUT, AND COMES DOWN", Pix.BLUE)
	if sent >= MOST or not men.is_empty() or not rider.is_empty() or g.landing:
		return
	next_s -= dt
	if next_s > 0.0:
		return
	next_s = 75.0
	var where := _place_for_him()
	if where != Vector3.INF:
		sent += 1
		_wait_there(where)
		g.say("hb1")


func _place_for_him() -> Vector3:
	var from := g.player.position
	var to := g.middle if g.middle.distance_to(from) < 9000.0 else from + g.player.ahead() * 1800.0
	for i in 160:
		var c := from.lerp(to, randf_range(0.35, 1.0))
		var q := c + Vector3(randf_range(350.0, 1100.0), 0, 0).rotated(Vector3.UP, randf() * TAU)
		if _good_for_him(q):
			q.y = World.floor_y(q.x, q.z)
			return q
	return Vector3.INF


## Level, dry, no trees, no walls: so far round it.
func _open_land(q: Vector3, wide: float) -> bool:
	var y := World.land(q.x, q.z)
	if y < 3.0 or World.treetops(q.x, q.z) > 0.0 or World.village(q.x, q.z) or g.town and g.town.roof_at(q.x, q.z, wide) > 0.0:
		return false
	for i in 6:
		var o := q + Vector3(wide, 0, 0).rotated(Vector3.UP, TAU * i / 6.0)
		if absf(World.solid_y(o.x, o.z) - y) > 0.3 * wide:
			return false
	return true


func _good_for_him(q: Vector3) -> bool:
	if not _open_land(q, 24.0):
		return false
	if g.player.position.distance_to(q) < 260.0 or g.field.distance_to(q) < 300.0:
		return false
	for i in 8:                                       # (no wall of rock right beside him: somebody has to hover there)
		var o := q + Vector3(75.0, 0, 0).rotated(Vector3.UP, TAU * i / 8.0)
		if World.solid_y(o.x, o.z) > World.land(q.x, q.z) + 22.0:
			return false
	return g.foes.all(func(f: Foe) -> bool: return f.side == 0 or not f.kind in Foe.GROUND or Vector2(f.position.x - q.x, f.position.z - q.z).length() > 420.0)


func _wait_there(where: Vector3) -> void:
	var sea := World.wet(where.x, where.z)
	var n := Node3D.new()
	add_child(n)
	if sea:
		n.add_child(Models.make("raft", 1.7, 0.0))
	else:
		n.add_child(Models.make("pilot", 1.5))
	var q := {"at": where, "node": n, "smoke": 0.0, "sea": sea}
	_put_down(q)
	men.append(q)
	g.say_feed("PILOT ON THE GROUND" if not sea else "PILOT IN THE WATER", Pix.GOLD)


func _put_down(q: Dictionary) -> void:
	var w: Vector3 = q.at
	var n: Node3D = q.node
	n.global_transform = Transform3D(Basis(Vector3.UP, w.x), Vector3(w.x, maxf(World.floor_y(w.x, w.z), 0.0) + (0.25 if q.sea else 3.1), w.z))


func _pilots(dt: float) -> void:
	for q: Array in coming.duplicate():
		q[0] -= dt
		if q[0] <= 0.0:
			coming.erase(q)
			var w: Vector3 = q[1]
			_wait_there(Vector3(w.x, maxf(World.floor_y(w.x, w.z), 0.0), w.z))
	for q: Dictionary in men:
		q.smoke -= dt
		if q.smoke <= 0.0 and (q.at as Vector3).distance_squared_to(g.cam.position) < 4.0e7:
			q.smoke = 0.28
			g.fx.puff((q.at as Vector3) + Vector3(2.5, 1.0, 1.5), Vector3(2.6, 7.0, 1.4), 1.2, randf_range(7.0, 11.0), 6.5, Color(1.0, 0.46, 0.10), 0, 4.5, 0.35)


func _aboard() -> void:
	(rider.node as Node3D).queue_free()
	rider = {}
	saved += 1
	g.score += PAYS
	g.say_feed("PILOT ABOARD  +%d" % PAYS, Pix.GOLD)
	g.say("hb2")
	Snd.play("clunk", -2.0)
	Snd.play("accept", -6.0)


func tally(out: Dictionary) -> void:
	if saved > 0:
		out["saved"] = saved


# ---------------------------------------------------------------- the island war: a gun from one island to another

## {"k": "stand"}: the guns of the island he starts from. {"k": "hang"}: one of them is on the hook. {"k": "stands"}: it stands where it should.
func step(s: Dictionary) -> bool:
	match str(s.k):
		"stand":
			for q: Array in g.data.isle.stock:
				var f := g.spawn(g.beach.BUILT[q[0]], g.field + Vector3((q[1] as Vector2).x, 0, (q[1] as Vector2).y), Vector3(g.beach.way.x, 0, g.beach.way.y))
				f.side = 0
				f.settle()
				f.improve(int(q[2]))
				f.show_body(0.0, g.fx.now)
				stock.append([f, int(q[3]), q[0]])
		"hang":
			g.goal_of = "stock"
			if held and _kind_of(held) != "":         # (a boulder is on nobody's side, and no gun)
				g.goal_of = ""
				return true
			return _all_lost()
		"stands":
			g.goal_of = "place"
			if not stands.is_empty():
				g.goal_of = ""
				return true
			return _all_lost()
	return true


## The gun is in pieces, and with it the order. (Which one: the first that is gone. Those still at home stay there.)
func _all_lost() -> bool:
	var gone := stock.filter(func(q: Array) -> bool: return not is_instance_valid(q[0]) or not (q[0] as Foe).alive())
	if not gone.is_empty() and g.state == "fly":
		g.goal_of = ""
		g.lose("hb5")
	return false


func _place_of(f: Foe) -> Vector2:
	return Vector2(f.position.x - g.middle.x, f.position.z - g.middle.z)


## Why it can't stand here, or "".
func _why_not(kind: String, p: Vector2) -> String:
	return Cover.why_not(g.data.near, kind, p.round(), g.data.isle.posts)


func _kind_of(f: Foe) -> String:
	for q: Array in stock:
		if q[0] == f:
			return q[2]
	return ""


func _put_there(f: Foe) -> void:
	if not g.data.has("isle") or g.data.isle.plan != "move":
		return
	var p := _place_of(f)
	if p.length() > Cover.FAR_OUT * 1.5:              # (still at home, or on the way)
		return
	var why := _why_not(_kind_of(f), p)
	if why != "":
		g.say_feed("NOT HERE: %s" % why, Pix.RED)
		Snd.play("empty", -5.0)
		return
	for q: Array in stock:
		if q[0] == f:
			stands = {"which": q[1], "at": p.round()}
	g.say_feed("THE %s STANDS" % f.t.title, Pix.GREEN)
	Snd.play("accept", -4.0)


func reached() -> bool:
	return not stands.is_empty()


func report() -> Dictionary:
	if g.data.isle.plan != "move":
		return {}
	if not stands.is_empty():
		return {"moved": stands.which, "to": [int(stands.at.x), int(stands.at.y)]}
	for q: Array in stock:
		if not is_instance_valid(q[0]) or not (q[0] as Foe).alive():
			return {"moved": q[1]}
	return {}


# ---------------------------------------------------------------- what he sees and hears

func tips() -> Array:
	return [["kit_hornbill_grab", 5.0, "NEAR SOMETHING, %s: IT STOPS THERE AND GRABS IT" % Main.key("fire")],
		["kit_hornbill_ring", 16.0, "%s AGAIN: LET GO.  THE RING SAYS WHERE IT FALLS" % Main.key("fire")],
		["kit_hornbill_aft", 40.0, "HOLD %s: LOOK DOWN AT THE LOAD" % Main.key("seat")]]


func reach() -> float:
	return 1500.0


func dips() -> float:
	return dip


func finds(f: Foe) -> bool:
	return stock.any(func(q: Array) -> bool: return q[0] == f)


## What the panel says in its lines (hud.gd: _helicopter).
func rows() -> Array:
	var what := "UP" if long <= UP_L + 0.1 else ("GRABS" if down and _wants() else "%d M" % int(long))
	var load_is: String = held.t.title if held else ("PILOT" if not rider.is_empty() else "NOTHING")
	return [["CLAW", what, Pix.PAPER if down else Pix.DIM], [load_is, "", Pix.GREEN if held or not rider.is_empty() else Pix.DIM], ["WEIGHT", clampf(weight() / 0.5, 0.0, 1.0), Pix.GOLD if weight() < 0.4 else Pix.FIRE]]


func draw(c: Control, w: float, h: float) -> void:
	var hud := c.get_parent() as Hud
	_mark_men(hud, c, w, h)
	if at == Vector3.INF or g.player.wheels:
		return
	if held:
		_mark_fall(hud, c)
	elif rider.is_empty():
		_mark_loads(hud, c)
	_mark_place(hud, c, w, h)


## Where it comes down if he lets go now: a ring as wide as it hurts. Red: somebody is in it. One of our own guns: whether it can stand right below him.
func _mark_fall(hud: Hud, c: Control) -> void:
	var low := at + Vector3.DOWN * _tall()
	var spot := lands
	var col := Pix.GOLD
	var words := ""
	if _kind_of(held) != "" and _place_of(held).length() < Cover.FAR_OUT * 1.5:
		var why := _why_not(_kind_of(held), Vector2(at.x - g.middle.x, at.z - g.middle.z))
		spot = Vector3(at.x, _floor(at, low.y), at.z)
		col = Pix.GREEN if why == "" else Pix.RED
		words = "HERE IT CAN STAND  %d M" % int(maxf(low.y - spot.y, 0.0)) if why == "" else why
	elif spot == Vector3.INF:
		return
	elif lands_on != null and is_instance_valid(lands_on):
		col = Pix.FIRE
		words = "%s: LET GO" % Main.key("fire")
	else:
		words = "%d M" % int(maxf(low.y - spot.y, 0.0))
	var q := hud._see(spot + Vector3.UP * 0.4)
	if q.z <= 0.0:
		return
	var o := Vector2(q.x, q.y).round()
	var wide := (_wide(held) * 0.45 if col != Pix.GREEN else 2.0 + held.foot.size.x * 0.5)
	var flat := clampf((g.cam.position.y - spot.y) / maxf(g.cam.position.distance_to(spot), 1.0), 0.15, 1.0)
	var r := clampf(absf(hud._see(spot + g.cam.global_basis.x * wide).x - q.x), 5.0, 90.0)
	for i in 36:
		var e := Vector2.from_angle(i * TAU / 36.0) * r
		c.draw_rect(Rect2((o + Vector2(e.x, e.y * flat)).round(), Vector2.ONE * (2.0 if col == Pix.FIRE else 1.0)), col)
	c.draw_rect(Rect2(o, Vector2.ONE), col)
	Pix.text(c, o + Vector2(0, r * flat + 5.0), words, col, 1, 1)
	var top := hud._see(low)
	if top.z > 0.0:                                   # the way it falls
		for i in range(1, 7):
			c.draw_rect(Rect2(Vector2(top.x, top.y).lerp(o, i / 7.0).round(), Vector2.ONE), Color(col, 0.8))


## What it could lift, near enough to think about it.
func _mark_loads(hud: Hud, c: Control) -> void:
	var n := 0
	for f in things():
		var far := f.position.distance_to(g.player.position)
		if far > (600.0 if f.side == 1 else (1200.0 if f.type == "boulder" else 3000.0)) or not may_lift(f) or n > 11:
			continue
		var top := _top_of(f) + Vector3.UP * 1.5
		var q := hud._see(top)
		if q.z <= 0.0:
			continue
		n += 1
		var o := Vector2(q.x, q.y).round()
		var close := Vector2(f.position.x - g.player.position.x, f.position.z - g.player.position.z).length() < SEEKS      # (from here the claw finds it)
		var his := down and is_same(f, goal)
		var col := (Pix.GOLD if fmod(g.clock, 0.3) < 0.2 else Pix.GREEN) if his else (Pix.GREEN if close else Color(Pix.GREEN, 0.75))
		for s: float in [-1.0, 1.0]:                  # two talons over it
			Pix.line(c, o + Vector2(s * 5.0, -7.0), o + Vector2(s * 6.0, -3.0), col)
			Pix.line(c, o + Vector2(s * 6.0, -3.0), o + Vector2(s * 3.0, 0.0), col)
		if close or f.side == 0 and f.type != "boulder" or far < 160.0:
			Pix.text(c, o + Vector2(0, -17), f.t.title + ("" if far < 400.0 else "  %.1f KM" % (far / 1000.0)), col, 1, 1)
		if his:
			hud._bracket(c, o + Vector2(0, 5), 11.0, col, 3.0)


func _mark_men(hud: Hud, c: Control, w: float, h: float) -> void:
	for q: Dictionary in men:
		var top := (q.at as Vector3) + Vector3.UP * 5.0
		var far := top.distance_to(g.player.position)
		var p := hud._see(top)
		if p.z > 0.0 and p.x > 6.0 and p.x < w - 6.0 and p.y > 6.0 and p.y < h * (0.78 if hud.k > 0.5 else 0.95):
			var o := Vector2(p.x, p.y).round()
			hud._bracket(c, o, 6.0, Pix.FIRE, 3.0)
			Pix.text(c, o + Vector2(0, -17), "PILOT %.1f KM" % (far / 1000.0) if far > 400.0 else "PILOT %d M" % int(far), Pix.FIRE, 1, 1)
		else:
			hud._edge(c, p, Pix.FIRE, w, h * (0.80 if hud.k > 0.5 else 1.0), 5.0)


## Where the gun has to go, or where the guns are.
func _mark_place(hud: Hud, c: Control, w: float, h: float) -> void:
	if g.goal_of != "place" or held == null:
		return
	var to := Vector3(g.middle.x, World.floor_y(g.middle.x, g.middle.z) + 20.0, g.middle.z)
	if to.distance_to(g.player.position) < 900.0:
		return
	var p := hud._see(to)
	if p.z > 0.0 and p.x > 6.0 and p.x < w - 6.0 and p.y > 6.0 and p.y < h * 0.9:
		hud._bracket(c, Vector2(p.x, p.y).round(), 7.0, Pix.GOLD, 3.0)
		Pix.text(c, Vector2(p.x, p.y - 18).round(), "%s %.1f KM" % [g.data.name, to.distance_to(g.player.position) / 1000.0], Pix.GOLD, 1, 1)
	else:
		hud._edge(c, p, Pix.GOLD, w, h, 5.0)
