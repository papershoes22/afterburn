class_name Bomb
extends Node3D
## A bomb on its way down, and what kinds there are.

const DRAG := 0.00006

## part, size: what it looks like. power: its blast against ordinary things, hard: against thick concrete (both times the plane's own number).
## wide: how far the blast reaches (m). ring: how big the sight draws it.
const KINDS := {
	"iron": {"name": "IRON BOMBS", "one": "IRON", "part": "bomb", "size": 1.7, "power": 1.0, "hard": 1.0, "wide": 66.0, "ring": 40.0, "col": Color(0.62, 0.70, 0.50),
		"text": "A blast that wrecks whatever is near"},
	"cluster": {"name": "CLUSTER BOMBS", "one": "CLUSTER", "part": "bomb_cluster", "size": 1.7, "power": 0.45, "hard": 0.0, "wide": 34.0, "ring": 95.0, "col": Color(0.95, 0.90, 0.72),
		"text": "Opens in the air. For planes, guns and trucks"},
	"fire": {"name": "FIRE BOMBS", "one": "FIRE", "part": "bomb_fire", "size": 1.7, "power": 0.35, "hard": 0.15, "wide": 44.0, "ring": 60.0, "col": Color(1.0, 0.55, 0.20),
		"text": "A wall of flame that keeps burning"},
	"deep": {"name": "BUNKER BUSTERS", "one": "BUSTER", "part": "bomb_deep", "size": 1.8, "power": 0.9, "hard": 3.2, "wide": 30.0, "ring": 18.0, "col": Color(0.62, 0.68, 0.80),
		"text": "Digs in, then goes off. Must hit the roof"},
	"smart": {"name": "GUIDED BOMBS", "one": "GUIDED", "part": "bomb_smart", "size": 1.7, "power": 1.2, "hard": 1.2, "wide": 54.0, "ring": 30.0, "col": Color(0.55, 0.85, 1.0),
		"text": "Steers itself to the target you have locked"},
	"giant": {"name": "THE BIG ONE", "one": "BIG ONE", "part": "bomb_giant", "size": 2.0, "power": 3.2, "hard": 3.4, "wide": 180.0, "ring": 160.0, "col": Color(1.0, 0.80, 0.34),
		"text": "There is only one. Drop it from high up"},
	"rocket": {"name": "ROCKETS", "one": "ROCKETS", "part": "missile", "size": 1.0, "power": 0.0, "hard": 0.0, "wide": 20.0, "ring": 14.0, "col": Color(1.0, 0.76, 0.40),
		"text": "Off with the trigger, one after another (pods.gd)"},
	"men": {"name": "PARATROOPERS", "one": "MEN", "part": "pilot", "size": 0.7, "power": 0.0, "hard": 1.0, "wide": 300.0, "ring": 110.0, "col": Color(0.60, 0.86, 1.0),
		"text": "They jump by tens, and storm what stands near (kit_stork.gd)"},
	"crate": {"name": "CRATES", "one": "CRATES", "part": "crate", "size": 1.25, "power": 0.0, "hard": 0.0, "wide": 40.0, "ring": 16.0, "col": Color(1.0, 0.82, 0.48),
		"text": "Supplies on a parachute (kit_stork.gd)"},
	"bomblet": {"name": "", "one": "", "part": "bomblet", "size": 1.8, "power": 0.45, "hard": 0.0, "wide": 34.0, "ring": 30.0, "col": Color.WHITE, "text": ""},
	"fish": {"name": "TORPEDO", "one": "TORPEDO", "part": "tin_fish", "size": 1.6, "power": 0.0, "hard": 0.0, "wide": 20.0, "ring": 14.0, "col": Color(0.72, 0.86, 0.80),
		"text": "Runs through the water by itself (tin_fish.gd)"},
	"depth": {"name": "DEPTH CHARGES", "one": "DEPTH", "part": "depth_charge", "size": 1.6, "power": 0.6, "hard": 0.0, "wide": 40.0, "ring": 105.0, "col": Color(0.98, 0.80, 0.30),
		"text": "Sinks, and then goes off. For submarines"},
}

const OPENS := 175.0              # how high above the ground a cluster bomb comes apart
const NEAR := 45.0                # so near the target a hillside does no harm any more
const SINKS := 1.5                # so long a depth charge sinks before it goes off

var kind := "iron"
var vel := Vector3.ZERO
var blast := 260.0                # the plane's number; the kind's own factors come on top
var life := 140.0                 # (from 25 km up it falls for more than a minute)
var fuse := -1.0                  # a bunker buster has gone in and counts down
var goal: Foe                     # what a guided one steers for
var roof := false                 # it went through a roof, not into the ground
var age := 0.0


func _ready() -> void:
	add_child(Models.make(KINDS[kind].part, KINDS[kind].size, 0.0))


## Moves it. Returns true when it arrives.
func step(dt: float) -> bool:
	life -= dt
	age += dt
	if fuse > 0.0:
		fuse -= dt
		return fuse <= 0.0
	vel = fall(vel, dt)
	if goal != null and is_instance_valid(goal) and goal.alive() and age > 0.5:
		_steer(dt)
	position += vel * dt
	var way := vel.normalized()
	basis = basis.slerp(Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.97 else Vector3.FORWARD), 1.0 - exp(-2.5 * dt)).orthonormalized()
	return life <= 0.0 or position.y < World.solid_y(position.x, position.z)


## Bends the fall so that it ends on the target.
func _steer(dt: float) -> void:
	var end := aim(position, vel)
	var left := maxf(float(end[1]), 0.25)
	var off := goal.position + goal.vel * left - (end[0] as Vector3)
	off.y = 0.0
	vel += (off * 2.0 / (left * left)).limit_length(26.0) * dt


## How long until it lands.
func left() -> float:
	return fuse if fuse > 0.0 else float(aim(position, vel)[1])


static func fall(v: Vector3, dt: float) -> Vector3:
	return v + (Vector3.DOWN * Craft.G - v * v.length() * DRAG) * dt


## Is the way free for a guided one let go now? It bends to the target all the way down (_steer), so it comes down somewhere else than one that only falls: `end` = where that would be (aim).
static func way_free(at: Vector3, v: Vector3, end: Array, to: Vector3) -> bool:
	var whole := maxf(float(end[1]), 0.25)
	var off := to - (end[0] as Vector3)
	off.y = 0.0
	var t := 0.0
	while t < whole + 2.0:
		v = fall(v, 0.12)
		at += v * 0.12
		t += 0.12
		var p := at + off * (t / whole) * (t / whole)
		if Vector2(p.x - to.x, p.z - to.z).length() < NEAR:
			return true
		if p.y < World.solid_y(p.x, p.z) + 6.0:
			return false
	return true


## Where a bomb let go now would land: [place, seconds].
static func aim(at: Vector3, v: Vector3) -> Array:
	var t := 0.0
	var dt := 0.12
	for i in 260:
		var was := at
		v = fall(v, dt)
		at += v * dt
		t += dt
		var low := World.solid_y(at.x, at.z)
		if at.y < low:
			var k := clampf((was.y - low) / maxf(was.y - at.y, 0.01), 0.0, 1.0)
			at = was.lerp(at, k)
			at.y = World.floor_y(at.x, at.z)
			return [at, t]
		if at.y > 3000.0:
			dt = 0.3
	return [at, 99.0]
