class_name Subs
extends Node
## Submarines that hunt a convoy of ours (convoy.gd). Under water nothing but a periscope and its white streak gives one away, and only a bomb close
## by hurts it. It has to come up to fire: then it is a ship like any other, for a while. Torpedoes run straight; a hit costs a freighter 40 percent.

const DEEP := -11.0               # its keel's depth: only the periscope looks out
const CREEP := 15.0               # m/s
const CLOSE := 820.0              # from here it fires
const UP_S := 17.0                # so long it stays up
const DOWN_S := 26.0              # ... and at least so long under water again
const FAST := 36.0                # a torpedo
const HURT := 215.0
const CRACKS := 115.0             # a depth charge as near as this breaks its hull (a bomb has to come down within 50 m for that)

var g: Game
var all: Array[Foe] = []
var fish: Array = []              # torpedoes: [place, way, seconds left]
var foam := 0.0
var told := {}


func _init(game: Game) -> void:
	g = game


## One comes, ahead of the ships and to one side.
func send(mid: Vector3, way: Vector3, side: float) -> void:
	var at := g._sea_spot(mid + way * 1500.0 + way.cross(Vector3.UP) * side * 1150.0, 30.0, all.size())
	var f := g.spawn("sub", at, way.cross(Vector3.UP) * -side)
	f.mode = "deep"
	f.tag = "hunter"
	f.shut = true
	f.position.y = DEEP
	f.mode_t = 0.0
	f.rest = DOWN_S * 0.4                             # until it may come up
	all.append(f)
	_once("i60")
	g.say_feed("PERISCOPE", Pix.RED)


func _once(id: String) -> void:
	if not told.has(id):
		told[id] = true
		g.say(id)


## A bomb has gone off: under water that is worse than above. deep: a depth charge, which goes off beside them. Near enough (CRACKS) that is the end of one, and further
## out it still does more than a bomb. Returns how many have felt it.
func shaken(at: Vector3, reach: float, deep := false) -> int:
	var n := 0
	for f in all.duplicate():
		if not is_instance_valid(f) or not f.alive() or not f.shut:
			continue
		var off := Vector2(f.position.x - at.x, f.position.z - at.z).length()
		if off < maxf(reach * 0.7, 55.0):
			n += 1
			f.shut = false
			g.harm(f, 95.0 if not deep else (400.0 if off < CRACKS else 130.0), f.position)
			if f.alive():
				f.rest = 0.0                          # it has to come up
			if deep:
				g.strike._note(f)
	return n


func tick(dt: float) -> void:
	foam -= dt
	var puff := foam <= 0.0
	if puff:
		foam = 0.16
	for i in range(all.size() - 1, -1, -1):
		var f := all[i]
		if not is_instance_valid(f) or not f.alive():
			all.remove_at(i)
			continue
		_steer(f, dt)
		if puff and f.position.y < -4.0:              # the streak behind the periscope
			g.fx.puff(Vector3(f.position.x, 0.6, f.position.z) + f.ahead() * 4.0, f.ahead() * -3.0, 1.0, 3.4, 2.6, Color(0.94, 0.98, 1.0), 4, 0.0, 0.5)
	_run(dt, puff)


func _steer(f: Foe, dt: float) -> void:
	var up: bool = f.mode_t > 0.0
	if not is_instance_valid(f.prey) or not (f.prey as Foe).alive():
		f.prey = g.beach.any_of_ours()
	f.rest -= dt
	f.mode_t -= dt
	var to := Vector3.ZERO
	if f.prey:
		var it := f.prey as Foe
		to = it.position + it.vel * 22.0 - f.position      # to where the ship will be
		to.y = 0.0
	if f.fled or f.prey == null:
		to = f.ahead() * 900.0
	var ahead := Vector3(f.ahead().x, 0, f.ahead().z).normalized()
	var on := to.normalized() if to.length() > CLOSE * 0.55 else ahead
	for i in 4:
		var q := f.position + on * 160.0
		if World.land(q.x, q.z) > -14.0:
			on = on.rotated(Vector3.UP, 0.8)
	ahead = ahead.rotated(Vector3.UP, ahead.signed_angle_to(on, Vector3.UP) * (1.0 - exp(-0.35 * dt))).normalized()
	f.speed = CREEP if not up else CREEP * 0.45
	f.frame = Basis.looking_at(ahead, Vector3.UP)
	f.att = f.frame
	f.vel = ahead * f.speed
	f.position += f.vel * dt
	if not up and f.rest <= 0.0 and f.prey and to.length() < CLOSE * 1.5 and not f.fled:
		f.mode_t = UP_S
		f.twirl = 0.0
		up = true
		g.fx.splash(Vector3(f.position.x, 1, f.position.z), 26.0)
		g.say_feed("SUBMARINE UP", Pix.GOLD)
	f.position.y = move_toward(f.position.y, 0.0 if up else DEEP, dt * 4.2)
	f.shut = f.position.y < -5.0
	if up:
		var was := f.twirl
		f.twirl += dt
		for at: float in [4.0, 10.0]:
			if was < at and f.twirl >= at and f.prey:
				_fire(f)
		if f.mode_t < dt:
			f.rest = DOWN_S


func _fire(f: Foe) -> void:
	var it := f.prey as Foe
	var off := it.position - f.position
	var lead := off + it.vel * (off.length() / (FAST if not g.ship.on else SeaFight.FAST))
	lead.y = 0.0
	var way := lead.normalized().rotated(Vector3.UP, randf_range(-0.05, 0.05))
	if g.ship.on:                                     # the battleship is there: one of those she is warned of, and that tear a hole in her
		g.ship.sea.send_fish(f.position + way * 25.0, way)
	else:
		fish.append([Vector3(f.position.x, 0, f.position.z) + way * 45.0, way, 48.0])
		_once("i61")
	Snd.at("splash", f.position, g.cam, 0.0)
	g.say_feed("TORPEDO", Pix.RED)


func _run(dt: float, puff: bool) -> void:
	for i in range(fish.size() - 1, -1, -1):
		var q: Array = fish[i]
		q[0] += (q[1] as Vector3) * FAST * dt
		q[2] -= dt
		var at: Vector3 = q[0]
		if puff:
			g.fx.puff(at + Vector3.UP * 0.5, Vector3.ZERO, 0.9, 3.0, 5.0, Color(0.93, 0.98, 1.0), 4, 0.0, 0.3)
		var gone: bool = q[2] <= 0.0 or World.land(at.x, at.z) > -2.0
		for f in g.convoy.ships:
			if is_instance_valid(f) and f.alive() and f.kind == "sea":
				var off: Vector3 = f.frame.inverse() * (at - f.position)
				if absf(off.x) < 13.0 and absf(off.z) < 48.0:
					g.fx.splash(Vector3(at.x, 1, at.z), 44.0)
					g.fx.boom(Vector3(at.x, 4, at.z), 20.0)
					g.bang(at, 1.0)
					g.harm(f, HURT, at, false)
					gone = true
					break
		if gone:
			fish.remove_at(i)
