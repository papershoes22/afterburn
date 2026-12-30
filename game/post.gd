class_name Post
extends Node3D
## The guns of our islands, once somebody sits at them: MAN THE GUNS in the island war. The player is the crew of one gun (a flak gun, a coast gun or a
## launcher) and changes to another whenever he likes; the rest shoot by themselves (foe.gd: _ours). To everybody else he is one more seat
## (seats.at = "post"), so sticks, triggers and camera do what they do for the other gunners. The big shells of all coast guns fly here, too.

## eye, back: where he looks from, above the gun's foot and behind it. low, high: how far it turns up and down. wide: field of view without zoom.
const GUNS := {
	"flak": {"name": "FLAK GUN", "eye": 9.5, "back": 11.0, "low": -0.35, "high": 1.35, "wide": 64.0},
	"coast": {"name": "COAST GUN", "eye": 9.5, "back": 7.0, "low": -0.45, "high": 0.60, "wide": 46.0},
	"sam": {"name": "LAUNCHER", "eye": 29.0, "back": 24.0, "low": -0.20, "high": 1.35, "wide": 60.0},
}
const ORDER: Array[String] = ["coast", "flak", "sam"]
## What each gun's sight can do, so many times nearer than the bare eye (Spy.WIDE): two steps for a new gun, one more for each step it is made better.
const POWER := {"flak": [2.15, 4.0, 6.0, 8.0], "coast": [5.0, 10.0, 15.0, 20.0], "sam": [2.15, 4.0, 6.0, 8.0]}
const FAST := 620.0               # m/s of a coast gun's shell
const LOAD_S := 3.4               # seconds between two of his ...
const CREW_S := 8.5               # ... and of the others' (foe.gd)
const HIS := 66.0                 # what one shell does to a ship, his and the others'
const THEIRS := 72.0
const BURST := 12.0               # so near a plane (from its hull) his shell goes off by itself: who has timed it well needn't hit it exactly
const NEAR_MISS := 15.0           # this close beside a ship it still tears holes
const CROSS_S := 14.0             # a ship that has been hit from another side (Cover.CROSS) so shortly before is in crossfire ...
const CROSS_MORE := 1.5           # ... and takes so much more
const LOCK_FAR := 2400.0
const SHELL_S := 9.0              # a shell that has come down nowhere by then is gone
const MISSILE_S := 4.5

var g: Game
var gun: Foe                      # the one he sits at; null: nobody mans anything
var yaw := 0.0
var pitch := 0.0
var wait := 0.0                   # until it is loaded again
var gap_t := 0.0
var kick := 0.0
var count := 0
var lost := 0                     # guns shot from under him
var loaded := {}                  # gun -> when it is ready again (each has its own crew: changing guns loads none of them faster)
var hot := {}                     # gun -> [how hot it was, whether it had jammed, when he left it]
var views := {}                   # gun -> how much of it all it sees
var struck := {}                  # ships: from which sides they have been hit, and when
var eye: ShellCam                 # the camera that follows what he has fired, and the spotter
var power := 5.0                  # what the sight does now, on its way to the step he has chosen
var hold_fire := false            # the trigger has moved that camera: it has to be let go first
var near_him: Foe                 # the ship he points at (pointed)
var look_at := 0.0
static var steps := {"flak": 0, "coast": 0, "sam": 0}      # the step he last used, for each kind
var shells: Array = []            # laid out like the gunship's: [place, speed, how it looks, seconds, not his, how bright, what it does]


func _init(game: Game) -> void:
	g = game
	eye = ShellCam.new(game, self)


func on() -> bool:
	return gun != null


# ---- what the shell camera asks (and asks the battleship as well)

func sits() -> bool:
	return gun != null


func falls() -> float:
	return Craft.G


func nothing_flies() -> bool:
	return gun.type == "flak"


func loaded_share() -> float:
	return -1.0 if gun.type == "flak" else clampf(1.0 - wait / load_s(), 0.0, 1.0)


## All he could sit at now: those that stand, and have power if they need any.
func usable() -> Array[Foe]:
	var out: Array[Foe] = []
	if g.beach.field_gun and g.beach.field_gun.alive():
		out.append(g.beach.field_gun)
	for k in ORDER:
		for f in g.beach.posts:
			if is_instance_valid(f) and f.alive() and f.type == k and not f.dark:
				out.append(f)
	return out


## He takes his place, where there is something to shoot at. False: there is no gun left.
func man() -> bool:
	var best: Foe = null
	for k in ORDER:
		var f := _best(k)
		if f and (best == null or best.type == "coast" and _view(best) < 25.0):
			best = f
	if best == null:
		return false
	_sit(best)
	return true


## The best gun of this kind for what is coming.
func _best(kind: String) -> Foe:
	var best: Foe = null
	for f in usable():
		if f.type == kind and (best == null or _view(f) > _view(best)):
			best = f
	return best


## How good a place this is: for a coast gun the seconds it has a ship in its sights, for the others how near the beach they stand.
func _view(f: Foe) -> float:
	if not views.has(f):
		var p := f.position - g.middle
		views[f] = Cover.under_fire(g.data.near, g.data.isle.way, [Vector2(p.x, p.z)]) if f.type == "coast" else -f.position.distance_to(g.beach.off(0.0))
	return views[f]


func _sit(f: Foe) -> void:
	eye.shut()
	near_him = null
	if gun and gun != f and is_instance_valid(gun) and gun.alive():      # it keeps its holes and its heat
		gun.hp = gun.full * clampf(g.hull / float(g.plane.hull), 0.02, 1.0)
		hot[gun] = [g.heat, g.jammed, g.clock]
	gun = f
	g.seats.at = "post"
	g.seats.since = 0.0
	g.player.visible = false
	g.player.wheels = false
	g.player.vel = Vector3.ZERO
	g.player.speed = 0.0
	g.player.thrust = 0.0
	g.player.boost = false
	g.player.position = f.position + Vector3.UP * float(GUNS[f.type].eye)
	g.hull = float(g.plane.hull) * clampf(f.hp / f.full, 0.02, 1.0)
	var was: Array = hot.get(f, [0.0, false, 0.0])
	g.heat = maxf(float(was[0]) - 0.40 * (g.clock - float(was[2])), 0.0)
	g.jammed = was[1] and g.heat >= 0.35
	g.mark = null
	g.lock = 0.0
	g.cut = 0.8
	wait = maxf(float(loaded.get(f, 0.0)) - g.clock, 0.0)
	var to := g.beach.off(1600.0) - f.position       # out to sea: that is where they come from
	if f.type != "coast":
		to = Vector3(to.x, to.length() * 0.18, to.z)
	yaw = atan2(-to.x, -to.z)
	pitch = 0.0 if f.type == "coast" else 0.14
	g.say_feed(GUNS[f.type].name, Pix.PAPER)
	Snd.play("whoosh", -12.0, 1.2)


## The next gun: the best of the next kind, or the next of the same.
func change(same: bool) -> void:
	var all := usable()
	if not same:
		for n in range(1, ORDER.size()):
			var f := _best(ORDER[(ORDER.find(gun.type) + n) % ORDER.size()])
			if f:
				_sit(f)
				return
	var at := all.find(gun)
	for n in range(1, all.size() + 1):
		var f := all[posmod(at + n, all.size())]
		if same and f != gun and f.type == gun.type:
			_sit(f)
			return
	g.say_feed("NO OTHER GUN LIKE THIS" if same else "NO OTHER KIND OF GUN", Pix.DIM)
	Snd.play("empty", -8.0)


func dir() -> Vector3:
	return -(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)).z


# ---------------------------------------------------------------- every frame

## Instead of flying. (game.gd calls this while he sits here.)
func work(dt: float) -> void:
	g.player.vel = Vector3.ZERO
	g.player.frame = Basis(Vector3.UP, yaw)
	g.player.att = g.player.frame
	g.player.position = gun.position + Vector3.UP * float(GUNS[gun.type].eye)
	if g.pad.seat:
		g.pad.seat = false
		g.used["post"] = true
		change(false)
	elif g.pad.swap or g.pad.next or g.pad.swap_back:
		g.pad.swap = false
		g.pad.next = false
		g.pad.swap_back = false
		g.used["post"] = true
		change(true)
	var k: Dictionary = GUNS[gun.type]
	g.aim.zoom = move_toward(g.aim.zoom, 1.0 if g.pad.zoom else 0.0, dt * 5.0)
	if eye.hold(dt):                                  # his hands are on that camera now, and nobody fires
		g.pad.fire = false
		g.pad.rocket = false
	else:
		hold_fire = hold_fire and g.pad.fire
		if hold_fire:
			g.pad.fire = false
		_glass(dt)
		var d := g.seats._turn(dt, Vector2(1.5, 1.05) if gun.type != "coast" else Vector2(0.85, 0.6), lerpf(1.0, 0.36 * steady(), g.aim.zoom))
		yaw = wrapf(yaw - d.x, -PI, PI)
		pitch = clampf(pitch + d.y, k.low, k.high)
	kick = maxf(kick - dt * 4.0, 0.0)
	if wait > 0.0:
		wait -= dt
		if wait <= 0.0:
			Snd.play("loaded", -8.0)
	gap_t -= dt
	if gun.type != "coast":
		g.choice.locks(dt)
	match gun.type:
		"flak": _flak(dt)
		"coast": _coast()
		"sam": _launcher()
	_turn_it()


## Its sight: while he zooms, up and down (or the wheel) change how near it brings everything.
func _glass(dt: float) -> void:
	var way := -int(g.pad.flaps) + int(signf(float(g.pad.wheel)))
	g.pad.flaps = 0
	g.pad.wheel = 0.0
	if way != 0 and g.pad.zoom:
		var to := clampi(step() + way, 0, many_steps() - 1)
		Snd.play("tick" if to != step() else "empty", -8.0, 1.2)
		steps[gun.type] = to
	var want: float = POWER[gun.type][step()]
	power = lerpf(power, want, 1.0 - exp(-10.0 * dt)) if g.aim.zoom > 0.0 else want


func many_steps() -> int:
	return mini(1 + gun.level, (POWER[gun.type] as Array).size())


func step() -> int:
	return mini(int(steps[gun.type]), many_steps() - 1)


## The nearer it brings everything, the slower the gun turns and the less it shakes the picture: 1 = as with the first step.
func steady() -> float:
	return minf(float(POWER[gun.type][0]) / power, 1.0)


## How much of a jolt gets through to the picture.
func jolt() -> float:
	return 1.0 if gun == null or eye.on else lerpf(1.0, steady(), g.aim.zoom)


## Good glass cuts through some of the haze. In fog, storm and darkness much less: there he sees little more than his crews (veil.gd).
func clear() -> float:
	if gun == null or eye.on:
		return 1.0
	return 1.0 + g.aim.zoom * 0.22 * (step() + 1) * (1.0 if not g.veil.dim() else 0.4 * g.veil.murk)


## The ship he is pointing at, or ahead of, if nothing stands before it: null = none. (A few times a second is enough.)
func pointed() -> Foe:
	if not is_instance_valid(near_him) or not near_him.alive() or g.clock > look_at:
		near_him = _pointed()
		look_at = g.clock + 0.12
	return near_him


func _pointed() -> Foe:
	var best: Foe = null
	var way := dir()
	var close := deg_to_rad(5.0) * lerpf(1.0, steady(), g.aim.zoom)
	for f in g.foes:
		if f.side == 1 and f.alive() and f.kind == "sea" and f.position.distance_to(g.player.position) < 5200.0 * g.veil.crews():      # (in fog and at night no further than his crews)
			var a := minf(way.angle_to(f.position - g.player.position), way.angle_to(lead(g.player.position, f) - g.player.position))
			if a < close and g.beach.in_sight(gun, f):
				close = a
				best = f
	return best


## The gun we see from outside looks where he looks.
func _turn_it() -> void:
	if gun.type == "sam":
		gun.spin_part.rotation.y = yaw - gun.body.rotation.y
		return
	for n in gun.guns:
		var s := n.scale.x
		n.global_basis = Basis.looking_at(dir(), Vector3.UP).scaled_local(Vector3.ONE * s * float(gun.t.size))


## How long this gun takes to load: a better one is quicker.
func load_s() -> float:
	return (LOAD_S if gun.type == "coast" else MISSILE_S) / Supply.RATE[gun.level]


func _flak(dt: float) -> void:
	g.heat = maxf(g.heat - dt * (0.40 if not g.pad.fire or g.jammed else 0.0), 0.0)
	if g.jammed and g.heat < 0.35:
		g.jammed = false
	if not g.pad.fire or g.jammed or gap_t > 0.0:
		return
	gap_t = 0.055
	count += 1
	g.fired += 1
	g.used["postfire"] = true
	g.heat += 0.0078
	if g.heat >= 1.0:
		g.heat = 1.0
		g.jammed = true
		Snd.play("jam", -4.0)
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var way := dir()
	var close := deg_to_rad(3.0)                      # a little help, as for every other gunner
	for f in g.foes:
		if f.side == 1 and f.alive() and not f.shut:
			var to := g.lead_to(f)
			if to.length() < 1700.0 and way.angle_to(to) < close:
				close = way.angle_to(to)
				way = to.normalized()
	var s := Shot.new()
	s.pos = g.player.position + b * Vector3(1.5 if count % 2 else -1.5, -3.6, -7.0)
	s.vel = (way + Fx.anywhere() * 0.004).normalized() * Stage.GUN_FAST
	s.life = 2.0
	s.dmg = 6.5 * Supply.RATE[gun.level]
	s.by = "post"
	s.fat = 0.7
	s.tall = 12.0
	s.col = Color(1.0, 0.80, 0.42)
	g.shots.append(s)
	kick = 0.5
	Snd.play("gun", -8.0, randf_range(0.70, 0.78))
	g.shake = maxf(g.shake, 0.14)


func _coast() -> void:
	if not g.pad.fire:
		return
	if wait > 0.0:
		return
	wait = load_s()
	loaded[gun] = g.clock + wait
	g.fired += 1
	g.used["postfire"] = true
	var from := muzzle(gun, dir())
	var at := _aimed_at(g.player.position, dir())
	fire(from, (shot_at(from, at) if at != Vector3.INF else dir()) * FAST, HIS, true)
	kick = 1.0
	g.shake = maxf(g.shake, 0.75)
	Snd.play("gun105", 1.0, randf_range(0.92, 1.0))
	Snd.rumble(0.9, 1.0, 0.28)


func _launcher() -> void:
	if not g.pad.fire and not g.pad.rocket:
		return
	if wait > 0.0 or gap_t > 0.0:
		return
	if g.lock < 1.0 or not is_instance_valid(g.mark) or not g.mark.kind in ["air", "path", "drone"]:
		gap_t = 0.5
		Snd.play("empty", -10.0)
		return
	wait = load_s()
	loaded[gun] = g.clock + wait
	g.fired += 1
	g.landed += 1
	g.used["postfire"] = true
	launch(gun, g.mark, true)


## A missile from one of our launchers. his: he has fired it himself.
func launch(from: Foe, at: Foe, his := false) -> void:
	var m := Missile.new()
	m.credit = his
	m.position = from.position + Vector3.UP * 20.0
	var to := at.position - m.position
	m.vel = (Vector3(to.x, 0, to.z).normalized() + Vector3.UP * clampf(to.normalized().y + 0.35, 0.25, 1.4)).normalized() * 160.0
	m.speed = 190.0
	m.turn = 2.3
	m.life = 9.0
	m.target = at
	g.add_child(m)
	g.rockets.append(m)
	if his:
		eye.launched(m, at)
		_tell_him()
	Snd.at("missile", m.position, g.cam, 0.0)


## Once: there is a camera that goes with it.
func _tell_him() -> void:
	if not g.used.has("shellcam") and not g.used.has("shelltold"):
		g.used["shelltold"] = true
		g.hint = "shellcam"
		g.hint_t = 5.0


# ---------------------------------------------------------------- the big shells

static func muzzle(f: Foe, way: Vector3) -> Vector3:
	return f.position + Vector3.UP * 5.0 + way * 18.0


## In which direction a shell has to leave to come down there: it falls on its way.
static func shot_at(from: Vector3, to: Vector3) -> Vector3:
	var secs := from.distance_to(to) / FAST
	for n in 2:
		secs = from.distance_to(to + Vector3.UP * 0.5 * Craft.G * secs * secs) / FAST
	return (to + Vector3.UP * 0.5 * Craft.G * secs * secs - from).normalized()


## Where this ship, or this plane if it flies straight on, will be when a shell gets there.
static func lead(from: Vector3, f: Foe) -> Vector3:
	return f.position + f.vel * (from.distance_to(f.position) / FAST) + Vector3.UP * (5.0 if f.kind == "sea" else 0.0)


## Where his shell should come down: as far away as the ship or the plane that he aims ahead of (the crew measures it), else where he points.
func _aimed_at(from: Vector3, way: Vector3) -> Vector3:
	var close := deg_to_rad(1.6)
	var far := 0.0
	for f in g.foes:
		if f.side == 1 and f.alive() and f.kind in ["sea", "air", "path", "drone"]:
			var to := lead(from, f) - from
			if way.angle_to(to) < close:
				close = way.angle_to(to)
				far = to.length()
	return from + way * far if far > 0.0 else _seen(from, way)


## What his line of sight meets: water or land. INF: only sky.
func _seen(from: Vector3, way: Vector3) -> Vector3:
	var t := 60.0
	for i in 220:
		var q := from + way * t
		var y := World.floor_y(q.x, q.z)
		if q.y <= y + 0.5:
			return Vector3(q.x, y + 2.0, q.z)
		t += clampf((q.y - y) * 0.6, 6.0, 90.0)
		if t > 5200.0:
			break
	return Vector3.INF


func fire(from: Vector3, vel: Vector3, dmg: float, his: bool) -> void:
	var s := [from, vel, 2, SHELL_S, not his, 1.0, dmg]
	shells.append(s)
	if his:
		eye.sent(s)
		_tell_him()
	var way := vel.normalized()
	g.fx.light(from, 110.0, 0.2)
	if his:                                           # right before his eyes: a wisp, no more
		for n in 3:
			g.fx.puff(from + way * (16.0 + n * 9.0) + Vector3.DOWN * 4.0, way * randf_range(20, 60) + Fx.anywhere() * 5.0, 1.5, 6.0, randf_range(0.25, 0.5), Color(0.72, 0.70, 0.68), 0, 1.0, 1.0)
		return
	g.fx.puff(from, way * 20.0, 11.0, 19.0, 0.11, Color(1.0, 0.86, 0.6), 5)
	for n in 11:
		g.fx.puff(from + way * (n * 2.2), way * randf_range(18, 50) + Fx.anywhere() * 7.0, 3.0, 15.0, randf_range(0.6, 1.5), Color(0.72, 0.70, 0.68), 0, 1.0, 1.5)
	Snd.at("gun105", from, g.cam, 0.0)


func tick(dt: float) -> void:
	if gun and g.state == "fly" and not (is_instance_valid(gun) and gun.alive() and not gun.dark):
		gone()
	var keep := []
	for s: Array in shells:
		var a: Vector3 = s[0]
		s[1] = (s[1] as Vector3) + Vector3.DOWN * Craft.G * dt
		var b: Vector3 = a + (s[1] as Vector3) * dt
		s[0] = b
		s[3] -= dt
		if s[3] <= 0.0:
			eye.gone(s)
			continue
		if _lands(s, a, b):
			continue
		keep.append(s)
	shells = keep
	eye.tick(dt)


## Has it hit something between a and b?
func _lands(s: Array, a: Vector3, b: Vector3) -> bool:
	for f in g.foes:
		if f.side != 1 or not f.alive() or f.kind not in ["sea", "air", "path", "drone"] or f.position.distance_squared_to(b) > 40000.0:
			continue
		var q: Variant = f.struck(a, b)
		if q != null:
			g.fx.boom(q, 15.0)
			g.fx.light(q, 120.0, 0.4)
			g.bang(q, 1.2)
			if not s[4]:
				g.landed += 1
			g.harm(f, float(s[6]) * _crossed(f, s), q, not s[4])
			if not s[4]:
				eye.landed(s, q, f, true)
			return true
	if not s[4] and _bursts(s, a, b):
		return true
	var y := World.floor_y(b.x, b.z)
	if b.y > y:
		return false
	var at := Vector3(b.x, y, b.z)
	if World.wet(at.x, at.z):
		g.fx.splash(at + Vector3.UP, 24.0)
		Snd.at("splash", at, g.cam, 2.0)
	else:
		g.fx.boom(at + Vector3.UP * 2.0, 13.0)
		g.fx.dust(at, 26.0)
		g.bang(at, 1.0)
	var near := false
	for f in g.foes.duplicate():
		if f.side == 1 and f.alive() and f.kind == "sea" and f.gap_to(at) < NEAR_MISS:
			near = true
			g.harm(f, float(s[6]) * 0.35 * _crossed(f, s), at, not s[4])
	if not s[4]:
		eye.landed(s, at, null, near)
	return true


## His shell passes close by a plane: where it is nearest, it goes off. The nearer, the more it does, and to everybody who is that near.
func _bursts(s: Array, a: Vector3, b: Vector3) -> bool:
	var at := Vector3.INF
	for f in g.foes:
		if f.side != 1 or not f.alive() or f.kind not in ["air", "path", "drone"] or f.position.distance_squared_to(b) > 40000.0:
			continue
		var q := Geometry3D.get_closest_point_to_segment(f.position, a, b)
		if q.distance_to(f.position) < _wide(f) + BURST and q.distance_squared_to(b) > 0.01:      # (else it is still getting nearer)
			at = q
			break
	if at == Vector3.INF:
		return false
	g.fx.boom(at, 17.0)
	g.fx.light(at, 140.0, 0.4)
	g.bang(at, 1.2)
	g.landed += 1
	var best: Foe = null
	for f in g.foes.duplicate():
		if f.side == 1 and f.alive() and f.kind in ["air", "path", "drone"]:
			var gap := maxf(at.distance_to(f.position) - _wide(f), 0.0)
			if gap < BURST:
				best = f
				g.harm(f, float(s[6]) * lerpf(1.0, 0.7, gap / BURST), at, true)
	eye.landed(s, at, best, true)
	return true


## Half of what one can hit of it, about.
func _wide(f: Foe) -> float:
	return minf(f.box.size.x, f.box.size.z) * 0.35


## Crossfire: a ship can turn its strong side to one gun, not to two. How much more this shell does because another one came from a different side just before.
func _crossed(f: Foe, s: Array) -> float:
	if f.kind != "sea":
		return 1.0
	var v: Vector3 = s[1]
	var side := Vector2(v.x, v.z).normalized()
	var all: Array = (struck.get(f.get_instance_id(), []) as Array).filter(func(o: Array) -> bool: return g.clock - float(o[1]) < CROSS_S)
	var cross := all.any(func(o: Array) -> bool: return absf((o[0] as Vector2).angle_to(side)) >= Cover.CROSS)
	all.append([side, g.clock])
	struck[f.get_instance_id()] = all
	if cross and gun:
		g.say_feed("CROSSFIRE", Pix.GOLD)
	return CROSS_MORE if cross else 1.0


# ---------------------------------------------------------------- when it is hit

## The gun is gone, or its power: on to another one.
func gone() -> void:
	if is_instance_valid(gun) and gun.alive() and not gun.dark:      # he has been shot out of it
		g.harm(gun, 9999.0, gun.position, false)
	lost += 1
	g.shake = 1.0
	Snd.rumble(1.0, 1.0, 0.5)
	eye.shut()
	if man():
		g.say_feed("YOUR GUN IS GONE. ON TO THE NEXT", Pix.RED)
		return
	gun = null
	g.seats.at = "pilot"
	g.lose("i33" if not g.beach.drill() else "i46")


## [place, basis, field of view]
func rig() -> Array:
	var k: Dictionary = GUNS[gun.type]
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var back := (float(k.back) + kick * 0.8) * (1.0 if gun.type == "sam" else 1.0 - g.aim.zoom)      # (zoomed in, he looks over it)
	var close := rad_to_deg(2.0 * atan(tan(deg_to_rad(Spy.WIDE) * 0.5) / power))
	return [g.player.position + Basis(Vector3.UP, yaw) * Vector3(0, 0, back), b, lerpf(k.wide, close, g.aim.zoom)]
