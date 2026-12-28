class_name TinFish
extends Node3D
## A torpedo that a plane has dropped. It falls, dives in, comes up to its depth and runs straight on where the plane pointed, until it meets one of their ships, the
## shore, or its engine stops. Dropped too fast, too high or too steeply it breaks up, over land anyway. Everything it does is worked out from the moment it was let go
## (`plan`), so that the sight shows exactly what will happen. Who drops them, and that sight: fish_kit.gd.

const FAST := 36.0                # as fast as theirs (Subs.FAST)
const RUNS_S := 50.0              # so long its engine turns
const UP_S := 2.6                 # so long it is on its way back up: it goes under whatever is there
const DEEP := 9.0                 # ... from down here
const DEPTH := 0.30               # and that is where it runs: its back is just awash, so that one can see it
const SLOWS := 0.5                # how soon the water has taken away what it had more than that
const TOO_FAST := 111.2           # what it stands when it goes in, m/s: over the water (400 km/h) ...
const TOO_HARD := 36.0            # ... and downwards (what 65 m of falling make of it)
const SHALLOW := -3.0             # it needs so much water
const HURT := 345.0               # a transport or a landing ship is gone
const WARSHIP := {"destroyer": 0.65, "dock": 0.65, "cruiser": 0.65}      # these are built to take one

var g: Game
var vel := Vector3.ZERO
var plan := {}                    # see plan_of
var t := 0.0
var in_it := false                # it is in the water
var puff_t := 0.0
var size := 1.6


func _init(game: Game, big: float) -> void:
	g = game
	size = big


func _ready() -> void:
	add_child(Models.make("tin_fish", size, 0.0))


## What would come of one let go here, at this speed, the nose pointing that way: {at: where it goes in, secs: until then, way, over: its speed there, start: where it runs
## at its depth, no: why it breaks up, or ""}.
static func plan_of(from: Vector3, v: Vector3, nose: Vector3) -> Dictionary:
	var down := sqrt(maxf(v.y * v.y + 2.0 * Craft.G * maxf(from.y, 0.0), 0.0))
	var secs := (v.y + down) / Craft.G
	var flat := Vector3(v.x, 0, v.z)
	var at := Vector3(from.x, 0, from.z) + flat * secs
	var way := Vector3(nose.x, 0, nose.z).normalized()
	var out := {"at": at, "secs": secs, "way": way, "over": flat.length(), "no": ""}
	out["start"] = at + way * along(out, UP_S)
	if not World.wet(at.x, at.z) or World.land(at.x, at.z) > SHALLOW:
		out.no = "NO WATER THERE" if World.land(at.x, at.z) > -0.5 else "TOO SHALLOW"
	elif flat.length() > TOO_FAST:
		out.no = "TOO FAST"
	elif down > TOO_HARD:
		out.no = "TOO HIGH" if from.y > 45.0 else "TOO STEEP"
	return out


## So far from where it went in, so many seconds later.
static func along(p: Dictionary, secs: float) -> float:
	return FAST * secs + (float(p.over) - FAST) * SLOWS * (1.0 - exp(-secs / SLOWS))


## Where it is then.
static func place(p: Dictionary, secs: float) -> Vector3:
	var deep := DEPTH + (DEEP - DEPTH) * sin(PI * clampf(secs / UP_S, 0.0, 1.0))
	return (p.at as Vector3) + (p.way as Vector3) * along(p, secs) + Vector3.DOWN * deep


## Is a ship there? (at: a place at the ship's side, wherever she is by then.)
static func under(f: Foe, off: Vector3) -> bool:
	var q := f.frame.inverse() * off
	return absf(q.x) < f.foot.size.x * 0.5 + 1.0 and absf(q.z) < f.foot.size.z * 0.5


## Can it hit this one at all? (A submarine under water lies too deep, and it goes under our own ships.)
static func can_hit(f: Foe) -> bool:
	return f.side == 1 and f.kind == "sea" and f.alive() and not f.shut


func let_go(from: Vector3, v: Vector3, att: Basis) -> void:
	position = from
	vel = v
	basis = att
	plan = plan_of(from, v, -att.z)


## Moves it. Returns true when there is nothing left of it.
func step(dt: float) -> bool:
	t += dt
	if not in_it:
		vel += Vector3.DOWN * Craft.G * dt
		position += vel * dt
		var way := vel.normalized()
		basis = basis.slerp(Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.97 else Vector3.FORWARD), 1.0 - exp(-2.0 * dt)).orthonormalized()
		return _goes_in() if position.y <= World.floor_y(position.x, position.z) else false
	position = place(plan, t)
	vel = (plan.way as Vector3) * FAST
	basis = Basis.looking_at(plan.way as Vector3, Vector3.UP)
	puff_t -= dt
	if puff_t <= 0.0 and t > UP_S * 0.5:              # its wake: a white street that stays behind it
		puff_t = 0.045
		var aside := (plan.way as Vector3).cross(Vector3.UP)
		g.fx.puff(Vector3(position.x, 0.4, position.z) - vel * 0.12 + aside * randf_range(-0.6, 0.6), aside * randf_range(-0.35, 0.35), 0.9, randf_range(4.2, 6.4), 12.0, Color(0.94, 0.99, 1.0), 4, 0.0, 0.3)
	if t < UP_S:
		return false
	for f in g.foes.duplicate():
		if can_hit(f) and under(f, position - f.position):
			_strikes(f)
			return true
	if World.land(position.x, position.z) > -2.0:
		_ashore()
		return true
	if t > RUNS_S:
		g.fx.puff(Vector3(position.x, 0.6, position.z), Vector3.UP * 2.0, 2.0, 9.0, 1.6, Color(0.94, 0.98, 1.0), 4, -1.0, 1.0)
		g.strike.arrived(self, Vector3(position.x, 0.0, position.z), null)
		return true
	return false


## The water, or whatever else is there. True = that was all.
func _goes_in() -> bool:
	var at := Vector3(position.x, World.floor_y(position.x, position.z), position.z)
	var no: String = plan.no if World.wet(at.x, at.z) else "NO WATER THERE"
	if World.wet(at.x, at.z):
		g.fx.splash(at + Vector3.UP, 13.0 if no == "" else 20.0)
		Snd.at("splash", at, g.cam, 2.0)
	if no == "":
		in_it = true
		t = 0.0
		return false
	g.fx.debris(at + Vector3.UP, 9, 26.0, 0.9, Color(0.30, 0.36, 0.32), Vector3.ONE, vel * 0.3)
	Snd.at("clank", at, g.cam, 4.0)
	g.say_feed("TORPEDO BROKE UP: %s" % no, Pix.RED)
	g.strike.arrived(self, at, null)
	return true


## A pillar of water at a ship's side.
func _strikes(f: Foe) -> void:
	var at := Vector3(position.x, 1.0, position.z)
	g.fx.splash(at, 46.0)
	g.ship.sea.column(at, 58.0, Color.WHITE)
	g.fx.boom(at + Vector3.UP * 5.0, 26.0)
	g.fx.debris(at + Vector3.UP * 6.0, 10, 44.0, 1.5, Color(0.30, 0.30, 0.34))
	g.bang(at, 1.7)
	g.bombs_in += 1
	g.harm(f, HURT * float(WARSHIP.get(f.type, 1.0)), at)
	if f.alive():
		g.say_feed("%s HIT: %d%% LEFT" % [f.t.title, maxi(int(f.hp / f.full * 100.0), 1)], Pix.GOLD)
	g.strike.arrived(self, at, f)


## On to the beach, or against a quay: it goes off, and whatever stands right there gets its share.
func _ashore() -> void:
	var at := Vector3(position.x, 1.0, position.z)
	g.fx.splash(at, 34.0)
	g.fx.boom(at + Vector3.UP * 3.0, 16.0)
	g.bang(at, 1.2)
	g.strike.blast(at, 150.0, 150.0, 24.0)
	g.strike.arrived(self, at, null)
