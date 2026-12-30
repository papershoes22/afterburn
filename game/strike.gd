class_name Strike
extends Node3D
## Bombs and what they do: letting them go, the fall, each kind's blast, buildings coming down, fires, craters. Also what an enemy base
## does while it still can (fighters taking off, a countdown, its electricity), and the camera that follows a bomb down.

const SCARS := 60                 # so many craters stay; then the oldest go
const TOWN := -7                  # the report's line about ordinary buildings

var g: Game
var drops: Array[Bomb] = []
var fires: Array = []             # [place, size, seconds left, until the next puff]
var flames: Array = []            # where fire bombs burn: [place, seconds until it starts, seconds left, bite, until the next bite]
var scars: Array[Node3D] = []
var going: Array = []             # buildings on their way down: see wreck()
var rising: Array = []            # rockets that got away: [node, speed]
var yards: Array[MeshInstance3D] = []
var launch := {}                  # fighters taking off: {type, most, every, t, spare, strip}
var clock_left := -1.0            # until the rockets go
var clock_of := ""
var dark := false                 # their electricity is out
var pick: Foe                     # what a guided bomb let go now would steer for
var gap_t := 0.0                  # until the next bomb can go
var stalk_at := Vector3.ZERO      # the big one's cloud is still growing here
var stalk_t := 9.0
var crowd := 0.0                  # how many buildings have gone up just now
var razed_now := 0                # how many of the town the last blast brought down

# ---- the bomb camera
var watching := false
var watch_t := 0.0
var eye: Bomb                     # the one it follows
var place := Vector3.ZERO         # where it is
var look := Vector3.ZERO          # and what it looks at
var turn := 0.0
var far := 150.0
var hit_at := Vector3.ZERO        # the last blast, and how long ago
var hit_age := 99.0
var hit_kind := "iron"
var high := 0.0                   # the plane holds this height meanwhile
var report: Array = []            # what the bombs did: [text, colour, who]
var by_hand := false              # the player moves this camera himself: round it (turn), up and down (lift), nearer (far)
var lift := 0.4
var focus := Vector3.ZERO
var left_free := false            # the left stick and the triggers have been let go since: what is still held from flying must not swing the camera
var near_free := false
var mouse_free := false           # ... and the mouse: a hand that was aiming a moment ago is still moving
var still_t := 0.0
var open_t := 0.0
# ... or that goes with a missile, or a rocket of a helicopter: the last one he has fired
var dart: Object                  # that one as long as it flies (Missile or Shot)
var dart_last := false            # he fired it after his last bomb
var dart_to: Foe                  # what it is after ...
var dart_aim := Vector3.INF       # ... or where it should come down
var with_dart := false            # the camera went out for it, not for a bomb
var head := Vector3.ZERO          # where it is, and how it flies
var speed := Vector3.ZERO
var hit_who: Foe                  # what it has hit, if that still flies on, or falls
var body: Node3D                  # the rocket itself: only this camera is ever near enough to see one

# ---- the bomb sight
var hold := 500.0                 # the height the plane keeps by itself
var aim_dir := Vector3.DOWN       # where the eyepiece looks, a little behind the real thing
var ready_was := false            # the sight was on something a moment ago


func _init(game: Game) -> void:
	g = game


# ---------------------------------------------------------------- letting go

## What the bomb button and the switch do. Only while we fly.
func hands(dt: float) -> void:
	gap_t -= dt
	g.drop_at = []
	pick = null
	if g.arm != "bomb" or g.player.wheels:
		return
	if g.kind == "fish" and int(g.load_now.get("fish", 0)) > 0:      # (a torpedo doesn't fall on anything: it has a sight of its own, fish_kit.gd)
		if g.pad.rocket and gap_t <= 0.0:
			g.kit.release()
		return
	g.drop_at = g.kit.falls(Bomb.aim(g.player.position + Vector3.DOWN * 2.0, g.player.vel))
	if g.kind == "smart":
		pick = _best_for_guided(g.drop_at[0])
	var is_on := on_target() == 2
	if is_on and not ready_was and g.view == "sight":
		Snd.play("locked", -11.0)
	ready_was = is_on
	if not g.pad.release or gap_t > 0.0 or g.pad.rocket and g.kit.release():
		return
	if int(g.load_now.get(g.kind, 0)) <= 0:
		if g.pad.rocket and g.bombs > 0:               # that kind is used up: take the next one that is left
			g.next_arm(1)
			gap_t = 0.35
		elif g.pad.rocket:
			Snd.play("empty", -8.0)
			g.say_feed("NO BOMBS. LAND AT %s FOR MORE" % Sorties.home_name(g.home_at), Pix.RED)
			if not g.used.has("nobombs"):
				g.used["nobombs"] = true
				g.say("nobombs" if g.home_at == "field" else "nobombs2")
		return
	gap_t = 0.45
	if g.kind == "iron" and g.big_plane():
		gap_t = g.plane.get("stick", 0.20)
	g.player.doors_t = maxf(g.player.doors_t, 2.6)      # they open for the bomb, and shut again
	g.load_now[g.kind] -= 1
	g.bombs_out += 1
	g.used["bomb"] = true
	var b := Bomb.new()
	b.kind = g.kind
	b.blast = g.plane.blast
	b.goal = pick
	b.vel = g.player.vel + Fx.anywhere() * 1.2
	add_child(b)
	b.position = g.player.position + g.player.att.y * -2.6 + g.player.att.x * (1.5 if g.bombs % 2 else -1.5)
	b.basis = g.player.att
	b.set_meta("tally", {"hit": false})
	drops.append(b)
	g.kit.dropped(b)
	dart_last = false
	Snd.play("release", -2.0, randf_range(0.95, 1.05) * (0.7 if g.kind == "giant" else 1.0))
	if not g.used.has("bombcam"):
		g.hint = "bombcam"
		g.hint_t = 5.0


## So far to either side a guided bomb can steer: further when it has a long way to fall.
func reach() -> float:
	return 620.0 + clampf(g.player.position.y - 2500.0, 0.0, 16000.0) * 0.09


## How far beside the picked target a plain bomb would come down now.
func drop_flat() -> float:
	return INF if g.drop_at.is_empty() or pick == null else Vector2(pick.position.x - (g.drop_at[0] as Vector3).x, pick.position.z - (g.drop_at[0] as Vector3).z).length()


## A guided bomb takes what he has picked (Choice), or else what is locked, or whatever stands nearest to where it would fall.
func _best_for_guided(at: Vector3) -> Foe:
	var best: Foe = null
	var off := reach()
	var his := g.choice.for_bombs()
	if his:                                           # what he has picked, and nothing else while we are flying up to it
		var to := Vector3(his.position.x - at.x, 0, his.position.z - at.z)
		if to.length() < off:
			return his
		if to.length() < 7000.0 and to.dot(g.player.vel) > 0.0:
			return null
	for f in g.foes:
		if f.side == 0 or not f.alive() or not f.kind in Foe.GROUND:
			continue
		var d := Vector2(f.position.x - at.x, f.position.z - at.z).length()
		if d < off and f == g.mark:
			d *= 0.2
		elif f.meant(g.goal_of):
			d *= 0.5
		if d < off:
			off = d
			best = f
	return best


# ---------------------------------------------------------------- every frame

func tick(dt: float) -> void:
	hit_age += dt
	crowd = maxf(crowd - dt * 3.0, 0.0)
	if stalk_t < 5.0:
		if int(stalk_t / 0.08) != int((stalk_t + dt) / 0.08):
			g.fx.stalk(stalk_at, stalk_t / 5.0)
		stalk_t += dt
	_fall(dt)
	_flames(dt)
	_smoke(dt)
	_come_down(dt)
	_take_offs(dt)
	_countdown(dt)
	_darts()
	_watch(dt)


func _fall(dt: float) -> void:
	for b: Bomb in drops.duplicate():
		var was := b.position
		var done := b.step(dt)
		if b.fuse > 0.0:
			continue
		if b.kind == "cluster" and b.age > 0.5 and b.position.y - World.floor_y(b.position.x, b.position.z) < Bomb.OPENS:
			_open(b)
			continue
		var at := b.position
		var house: Foe = null
		var roofed := false
		if b.fuse == -1.0:
			var wall := g.town.struck(was, at)
			if not wall.is_empty() and (wall[0] as Town.Block).kind != "c_trees":
				done = true
				roofed = true
				at = wall[1]
			for f in g.foes:                          # a roof in the way
				if f.side == 1 and f.alive() and f.kind in ["site", "sea", "part", "bot"] and not f.t.has("flat") and f.position.distance_squared_to(at) < 32000.0:
					var hit: Variant = f.struck(was, at)
					if hit != null:
						done = true
						house = f
						at = hit
						break
		if not done:
			continue
		if b.kind == "deep" and b.fuse == -1.0:       # in it goes; the bang comes a moment later
			b.fuse = 0.55
			b.visible = false
			b.roof = house != null or roofed
			b.position = at
			g.fx.puff(at + Vector3.UP * 2.0, Vector3.UP * 16.0, 2.0, 9.0, 0.7, Color(0.62, 0.58, 0.52), 0, -8.0, 1.2)
			g.fx.sparks(at, 8, 34.0)
			Snd.at("hit", at, g.cam, 4.0)
			continue
		if b.kind == "depth" and b.fuse == -1.0 and house == null and not roofed and World.wet(at.x, at.z):      # and this one sinks first
			b.fuse = Bomb.SINKS
			b.visible = false
			b.position = at
			g.fx.splash(Vector3(at.x, World.floor_y(at.x, at.z) + 1.0, at.z), 9.0)
			Snd.at("splash", at, g.cam, -2.0)
			continue
		drops.erase(b)
		_burst(b, at, house != null or roofed or b.roof)
		b.queue_free()


## A cluster bomb comes apart and lets the small ones out.
func _open(b: Bomb) -> void:
	drops.erase(b)
	g.fx.pop(b.position, b.vel)
	Snd.at("flak", b.position, g.cam, -2.0)
	var way := Vector3(b.vel.x, 0, b.vel.z).normalized()
	var side := way.cross(Vector3.UP)
	for i in 18:
		var s := Bomb.new()
		s.kind = "bomblet"
		s.blast = b.blast
		var a := i * 2.39996
		var r := sqrt(i / 18.0) * 20.0
		s.vel = b.vel * Vector3(0.80, 0.9, 0.80) + (side * cos(a) * r + way * sin(a) * r * 1.4) + Vector3.UP * randf_range(-6, 6)
		add_child(s)
		s.position = b.position
		s.basis = b.basis
		s.set_meta("tally", b.get_meta("tally"))
		drops.append(s)
		if i == 0 and eye == b:                       # the camera stays with the one in the middle
			eye = s
	b.queue_free()


func _burst(b: Bomb, at: Vector3, roof: bool) -> void:
	var k: Dictionary = Bomb.KINDS[b.kind]
	var ground := World.floor_y(at.x, at.z)
	var wet := World.wet(at.x, at.z) and not roof
	if not roof:
		at.y = ground
	var fx := g.fx
	if not with_dart:                                 # (he is out there with a missile: the picture stays with that one)
		hit_at = at
		hit_age = 0.0
		hit_kind = b.kind
	if not wet:
		g.ground.burn(at, {"iron": 24.0, "smart": 22.0, "bomblet": 9.0, "fire": 26.0, "deep": 20.0, "giant": 150.0, "depth": 18.0}[b.kind], 1.0 if b.kind != "bomblet" else 0.7)
		if b.kind != "bomblet":
			fx.debris(at + Vector3.UP * 2.0, 14 if b.kind != "giant" else 90, 40.0 if b.kind != "giant" else 95.0, 1.5 if b.kind != "giant" else 2.6, Color(0.40, 0.34, 0.27), Vector3(6, 2, 6))
	if wet and b.kind != "giant" and b.kind != "depth":
		fx.splash(Vector3(at.x, ground + 1.0, at.z), 10.0 if b.kind == "bomblet" else 26.0)
		Snd.at("splash", at, g.cam, 2.0)
	match b.kind:
		"iron", "smart":
			if not wet:
				fx.crater(at, 26.0)
			g.bang(at, 1.3)
			if not roof and not wet:
				fx.dust(at, 40.0)
				_scar("crater", at, 1.0)
		"bomblet":
			if not wet:
				fx.pop_small(at)
				if not roof and randf() < 0.55:
					_scar("crater_small", at, 1.0)
			g.bang(at, 0.42)
		"fire":
			_spread(b, at)
			g.bang(at, 0.8)
			Snd.at("whoomp", at, g.cam, 3.0)
		"deep":
			fx.deep(at, roof)
			g.bang(at, 1.6)
			Snd.at("boom3", at, g.cam, 4.0)
			if not roof and not wet:
				_scar("crater", at, 1.4)
		"depth":
			g.bang(at, 1.2)
			if wet:                                   # the sea jumps up
				g.ship.sea.column(at, 44.0, Color.WHITE)
				fx.puff(at + Vector3.UP, Vector3.ZERO, 20.0, 74.0, 1.3, Color(0.90, 0.97, 1.0), 2)
				Snd.at("splash", at, g.cam, 5.0)
			else:
				fx.crater(at, 18.0)
		"giant":
			fx.giant(at, wet)
			g.bang(at, 4.0)
			Snd.at("giant", at, g.cam, 8.0)
			g.world.flash = 1.0
			g.shake = maxf(g.shake, 0.8)
			stalk_at = at
			stalk_t = 0.0
			if not wet:
				_scar("crater_big", at, 1.0)
				for i in 7:
					var a := i * TAU / 7.0 + randf()
					var q := at + Vector3(cos(a), 0, sin(a)) * randf_range(40, 120)
					q.y = World.floor_y(q.x, q.z)
					if q.y > 0.05:
						fires.append([q, randf_range(5.0, 9.0), randf_range(30.0, 60.0), 0.0])
	var under := g.convoy.subs.shaken(at, b.blast, true) if b.kind == "depth" and wet else 0
	var hits := blast(at + (Vector3.DOWN * 12.0 if b.kind == "deep" and roof else Vector3.ZERO), b.blast * float(k.power), b.blast * float(k.hard), k.wide, b.kind == "giant")
	var tally: Dictionary = b.get_meta("tally")
	if (not hits.is_empty() or razed_now > 0 or under > 0) and not tally.hit:
		tally.hit = true
		g.bombs_in += 1
	if hits.is_empty() and razed_now == 0 and under == 0 and b.kind != "bomblet" and b.kind != "fire":
		_missed(at)
	var me := g.player.position.distance_to(at)
	var reach: float = float(k.wide) * 1.1
	if me < reach and g.state == "fly":
		g.hit_me((38.0 if b.kind != "giant" else 120.0) * (1.0 - me / reach) + 6.0, at, false, "own bomb")


## Everything of theirs near a blast gets its share: soft things one number, thick concrete the other. The town takes it as it comes
## (town: false = whoever calls has seen to that). small: a bullet's: no building falls from it.
func blast(at: Vector3, soft: float, hard: float, wide: float, sky := false, fire := 0.35, town := true, small := false) -> Array[Foe]:
	var out: Array[Foe] = []
	g.convoy.subs.shaken(at, soft)
	razed_now = g.town.blast(at, maxf(soft, hard * 0.6), wide, fire) if town else 0
	if razed_now > 0:
		_count_houses(razed_now)
	for f in g.foes.duplicate():
		if f.side == 0 or not f.alive() or f.shut or f.kind == "boss":
			continue
		var flies: bool = f.kind in ["air", "drone", "path"] and f.mode != "takeoff"
		if flies and not sky:
			continue
		var d: float = f.position.distance_to(at) if flies else f.gap_to(at)
		if d >= wide or (f.t.has("flat") and d > 6.0):    # (a runway has to be hit itself, or right at its edge)
			continue
		var armor := float(f.t.get("armor", 1.0))
		var dmg := (hard if armor <= 0.2 else soft * (armor if small else 1.0)) * (1.0 - 0.75 * d / wide)
		if dmg < (4.0 if not small else 1.0):
			continue
		out.append(f)
		if small:
			g.gun_harm(f, dmg, at)
		else:
			g.town.wound_foe(f, at if f.gap_to(at) < 1.0 else f.position + (at - f.position).limit_length(f.foot.size.length() * 0.5), 2.4 * pow(maxf(soft, hard), 0.3333), maxf(soft, hard) / 110.0, 0, 0.8)
			g.harm(f, dmg, at)
		_note(f)
	return out


func _note(f: Foe) -> void:
	var id := f.get_instance_id()
	var line := ["%s %s" % [f.t.title, f.t.get("gone", "DESTROYED")], Pix.GOLD, id] if not f.alive() else ["%s  %d%% LEFT" % [f.t.title, maxi(int(f.hp / f.full * 100.0), 1)], Pix.PAPER, id]
	for r: Array in report:
		if r[2] == id:
			r[0] = line[0]
			r[1] = line[1]
			return
	report.append(line)
	if report.size() > 6:
		report.pop_front()


## One line for all the buildings a run brings down.
func _count_houses(n: int) -> void:
	for r: Array in report:
		if r[2] == TOWN:
			r[3] += n
			r[0] = "%d BUILDINGS DESTROYED" % r[3]
			return
	report.append(["%d BUILDING%s DESTROYED" % [n, "S" if n > 1 else ""], Pix.GOLD, TOWN, n])
	if report.size() > 6:
		report.pop_front()


# ---------------------------------------------------------------- missiles and rockets, for the camera

const DARTS := {"missile": "MISSILE", "rocket": "ROCKET", "fish": "TORPEDO"}
const LETS_GO := 0.42             # so many seconds before the end the camera stays back


static func sort_of(o: Object) -> String:
	return "missile" if o is Missile else ("fish" if o is TinFish else "rocket")


## He has fired one: a missile at `to` (or at nobody), a rocket that should come down at `aim`, or a torpedo that runs wherever it runs.
func sent(o: Object, to: Foe, aim: Vector3) -> void:
	dart = o
	dart_to = to
	dart_aim = aim
	dart_last = true
	if drops.is_empty() and not watching:
		report.clear()
	_where_is_it()
	if not (Snd.opt.told as Dictionary).has("dartcam"):
		Snd.opt.told["dartcam"] = true
		g.hint = "dartcam"
		g.hint_t = 5.0


## It is over with it: it has hit somebody, or a house, or the ground, or it has burnt out (then nothing is reported yet).
func arrived(o: Object, at: Vector3, who: Foe) -> void:
	if o != dart:
		return
	if not dart_last and not with_dart:               # he has let go of a bomb since: that is what he wants to see
		dart = null
		return
	hit_kind = sort_of(o)
	dart = null
	hit_at = at
	hit_age = 0.0
	hit_who = who if who and who.kind in ["air", "path", "drone"] else null
	if who:
		_note(who)
	elif report.is_empty():
		if is_instance_valid(dart_to) and dart_to.alive():
			report.append(["MISSED THE %s" % dart_to.t.title, Pix.DIM, 0])
		else:
			_missed(at)


func _where_is_it() -> void:
	if dart is Missile:
		head = (dart as Missile).position
		speed = (dart as Missile).vel
	elif dart is Shot:
		head = (dart as Shot).pos
		speed = (dart as Shot).vel
	elif dart is TinFish:
		head = (dart as TinFish).position
		speed = (dart as TinFish).vel


## Metres to go. INF: nobody knows, it flies straight on.
func dart_left() -> float:
	if is_instance_valid(dart_to):
		return head.distance_to(dart_to.position)
	return head.distance_to(dart_aim) if dart_aim != Vector3.INF else INF


## Every moment, whether he looks or not.
func _darts() -> void:
	if dart != null and not is_instance_valid(dart):
		dart = null
	_where_is_it()
	if hit_who != null:                               # what he has hit up there goes on falling: the camera goes with it
		if is_instance_valid(hit_who) and hit_age < 9.0 and hit_who.position.distance_to(hit_at) < 700.0:
			hit_at = hit_who.position
		else:
			hit_who = null
	var near: bool = watching and with_dart and dart is Shot
	if body == null and near:
		body = Models.make("missile", 1.1, 0.0)
		g.add_child(body)
	if body:
		body.visible = near
		if near:
			body.transform = Transform3D(Basis.looking_at(speed.normalized(), Vector3.UP if absf(speed.normalized().y) < 0.98 else Vector3.BACK).scaled(body.scale), head)
	if dart is Shot:                                  # (from so near its own light would hide everything)
		(dart as Shot).fat = 0.22 if near else 1.0


func _beside_it() -> Vector3:
	var way := speed.normalized()
	if dart is TinFish:                               # (further off: one wants to see its wake, and where it is going)
		return head - way * 30.0 + Vector3.UP * 12.0 + way.cross(Vector3.UP).normalized() * 7.0
	return head - way * 15.0 + Vector3.UP * 4.2 + way.cross(Vector3.UP).normalized() * 4.0


func _missed(at: Vector3) -> void:
	var best := 420.0
	var who: Foe = null
	for f in g.foes:
		if f.side == 1 and f.alive() and f.kind in Foe.GROUND:
			var d := f.gap_to(at)
			if d < best:
				best = d
				who = f
	report.append(["MISSED THE %s BY %d M" % [who.t.title, int(best)] if who else "NOTHING HIT", Pix.DIM, 0])
	if report.size() > 6:
		report.pop_front()


# ---------------------------------------------------------------- fire, smoke, holes in the ground

## The fire bomb's flames run on the way it was going.
func _spread(b: Bomb, at: Vector3) -> void:
	var way := Vector3(b.vel.x, 0, b.vel.z).normalized()
	var side := way.cross(Vector3.UP)
	for i in 9:
		var q := at + way * (i * 13.0 - 14.0) + side * randf_range(-9, 9)
		q.y = World.floor_y(q.x, q.z)
		flames.append([q, i * 0.05, randf_range(7.0, 10.0), b.blast * 0.11, 0.0])
		if i % 3 == 1 and q.y > 0.05:
			_scar("scorch", q, 1.0)


func _flames(dt: float) -> void:
	for z: Array in flames.duplicate():
		if z[1] > 0.0:
			z[1] -= dt
			if z[1] <= 0.0:
				g.fx.flare_up(z[0])
			continue
		z[2] -= dt
		if z[2] <= 0.0:
			flames.erase(z)
			continue
		if randf() < dt * 15.0 * clampf(z[2] / 3.0, 0.3, 1.0):
			g.fx.flame(z[0], clampf(z[2] / 5.0, 0.35, 1.0))
		z[4] -= dt
		if z[4] <= 0.0:
			z[4] = 0.5
			g.fx.light((z[0] as Vector3) + Vector3.UP * 6.0, 75.0, 0.62, true)
			for q in g.town.around(z[0], 14.0):
				g.town.ignite(q, 30.0, g.town._near(q, z[0]))
				g.town.jobs.append([q, g.town._near(q, z[0]), 10.0, 0.22, 0, 1.0, true])
				g.town.hurt(q, float(z[3]) * 0.8, z[0])
			g.town.scorch(z[0], 30.0, 14.0)
			for f in g.foes.duplicate():
				if f.side == 1 and f.alive() and f.kind in Foe.GROUND and float(f.t.get("armor", 1.0)) > 0.2 and f.gap_to(z[0]) < 15.0:
					g.harm(f, z[3], z[0])
					_note(f)


## Whatever has been hit goes on burning for a while.
func _smoke(dt: float) -> void:
	var tall := 0                                     # so many of the biggest send up a whole column
	for s: Array in fires.duplicate():
		s[2] -= dt
		s[3] -= dt
		var climbs := float(s[1]) > 2.7 and tall < int(Look.of(Look.COLUMNS)) and float(s[2]) > 3.0
		if climbs:
			tall += 1
			if randf() < dt * (5.0 if Look.rich() else 2.3) and (s[0] as Vector3).distance_squared_to(g.cam.position) < 4.0e7:
				g.fx.column(s[0], float(s[1]) * clampf(float(s[2]) / 14.0, 0.45, 1.0))
		if s[2] <= 0.0:
			fires.erase(s)
		elif s[3] <= 0.0:
			var near: bool = (s[0] as Vector3).distance_squared_to(g.cam.position) < 4.0e7
			s[3] = randf_range(0.22, 0.38) * clampf(fires.size() / 30.0, 1.0, 5.0) if near else 1.0      # (a burning city: fewer puffs for each)
			if near:
				g.fx.burn(s[0], float(s[1]) * clampf(float(s[2]) / 12.0, 0.4, 1.0))
				if randf() < 0.22:
					g.fx.light((s[0] as Vector3) + Vector3.UP * 3.0, 26.0 * float(s[1]), 1.6, true)


func _scar(what: String, at: Vector3, big: float) -> void:
	var m := Models.make(what, big * randf_range(0.9, 1.12), 0.0)
	add_child(m)
	var e := 9.0
	var up := Vector3(World.land(at.x - e, at.z) - World.land(at.x + e, at.z), 2.0 * e, World.land(at.x, at.z - e) - World.land(at.x, at.z + e)).normalized()
	m.position = Vector3(at.x, World.floor_y(at.x, at.z) + (0.55 if on_yard(at) else 0.05), at.z)
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	m.basis = Basis.looking_at((ahead - up * ahead.dot(up)).normalized(), up) * m.basis
	scars.append(m)
	if scars.size() > SCARS:
		scars.pop_front().queue_free()


func on_yard(at: Vector3) -> bool:
	for y in yards:
		var q := at - y.position
		if y.mesh.get_aabb().has_point(Vector3(q.x, 0.0, q.z)):
			return true
	return false


# ---------------------------------------------------------------- buildings come down

## The building falls in on itself, and its ruin (tools/buildings.py) is there when the dust clears.
func wreck(f: Foe) -> void:
	var size: Vector3 = f.foot.size
	var wide := Vector2(size.x, size.z).length() * 0.5
	var at := f.position
	var b := f.body.global_basis.orthonormalized()
	var many := clampi(int(wide / 9.0) + 2, 2, 7)
	if crowd > 3.0:                                   # many at once: fewer bangs for each
		many = 2
	crowd += 1.0
	var boom := float(f.t.boom) * 0.45                # (asked now: by the time of the last bang it may be gone)
	for i in many:                                    # one bang after another, all over it
		var q := at + b * Vector3(randf_range(-0.4, 0.4) * size.x, randf_range(0.1, 0.6) * size.y, randf_range(-0.4, 0.4) * size.z)
		_later(i * randf_range(0.06, 0.16), func() -> void:
			g.fx.boom(q, boom)
			g.bang(q, 0.8))
	var ruin: String = f.t.get("ruin", "")
	if ruin != "":
		var m := Models.make(ruin, float(f.t.get("ruin_size", f.t.size)), 0.0 if ruin != "ruin_plane" else 1.0)
		m.position = Vector3(at.x, World.floor_y(at.x, at.z) + (0.45 if f.type in ["jet", "parked"] else 0.2), at.z)
		if f.t.has("roof"):                           # it stays up there as long as the roof does
			if not g.siege.stands_on.has(f):
				m.free()
				f.body.visible = false
				return
			m.position = at
			var house: Town.Block = g.siege.stands_on[f]
			g.siege.stands_on.erase(f)
			_later(0.1, _with_the_roof.bind(m, house))
		m.basis = b * m.basis
		add_child(m)
	for i in 1 + clampi(int(size.x * size.z / 700.0), 0, 4):
		var q := at + b * Vector3(randf_range(-0.38, 0.38) * size.x, 0, randf_range(-0.38, 0.38) * size.z)
		q.y = World.floor_y(q.x, q.z) + 2.0 if not f.t.has("roof") else at.y + 1.0
		fires.append([q, clampf(wide * 0.16, 2.2, 6.5), randf_range(50.0, 110.0), 0.4 + i * 0.2])
	f.soot(0.6)
	if f.rooms:                                       # (it falls with its holes in it)
		var r := f.rooms
		f.rooms = null
		_later(9.0, func() -> void: r.give_back())
	if f.type == "dam" and g.flood == null:           # what stood behind it comes down the valley
		g.flood = Flood.new(g)
		g.add_child(g.flood)
	if f.t.has("flat") or f.type in ["jet", "parked"]:
		f.body.visible = false
		return
	if f.spin_part and f.type == "rocket":            # the rocket goes over like a tree
		var r := f.spin_part
		var keep := r.global_transform
		f.body.remove_child(r)
		add_child(r)
		r.global_transform = keep
		_tumble(r, 1.45, 2.3, 0.0, 12.0)
		_later(1.9, func() -> void:
			g.fx.boom(at + Vector3.UP * 4.0, 46.0)
			g.bang(at, 1.6))
	var tall: float = f.foot.size.y
	if f.t.get("fall", "") == "over":
		_tumble(f.body, 1.5, 1.7 + tall * 0.012, 0.0, wide)
	else:
		_tumble(f.body, 0.32 if tall > size.x else randf_range(0.03, 0.09), 0.9 + tall * 0.030, tall * 1.08, wide)
	Snd.at("collapse", at, g.cam, 2.0 + minf(wide * 0.06, 4.0))


## A wreck on a roof goes when the roof goes.
func _with_the_roof(m: Node3D, house: Town.Block) -> void:
	if not is_instance_valid(m):
		return
	if house.hp <= 0.0 or house.top < m.position.y - house.at.y - 5.0:
		m.queue_free()
	else:
		_later(0.7, _with_the_roof.bind(m, house))


## lean: how far it tips over, secs: how long that takes, sink: how deep it goes, about: the line it tips over.
func _tumble(n: Node3D, lean: float, secs: float, sink: float, wide: float, about := Vector3.ZERO) -> void:
	var a := randf() * TAU
	going.append([n, n.global_transform, Vector3(cos(a), 0, sin(a)) if about == Vector3.ZERO else about.normalized(), lean, secs, sink, 0.0, wide])


func _come_down(dt: float) -> void:
	for d: Array in going.duplicate():
		if not is_instance_valid(d[0]):
			going.erase(d)
			continue
		d[6] += dt
		var k := clampf(float(d[6]) / float(d[4]), 0.0, 1.0)
		var was: Transform3D = d[1]
		var n: Node3D = d[0]
		var shiver := Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)) * (1.0 - k)
		n.global_transform = Transform3D(Basis(d[2] as Vector3, float(d[3]) * k * k) * was.basis, was.origin + Vector3.DOWN * float(d[5]) * k * k + shiver)
		if randf() < dt * 26.0 / (1.0 + going.size() * 0.2):
			var a := randf() * TAU
			var o := Vector3(cos(a), 0, sin(a))
			g.fx.puff(was.origin + o * float(d[7]) * 0.8 + Vector3.UP * 2.0, o * randf_range(8, 22) + Vector3.UP * 5.0, 4.0, randf_range(12, 24), randf_range(1.8, 3.4), Color(0.58, 0.54, 0.48), 0, 1.5, 1.1)
		if k >= 1.0:
			going.erase(d)
			g.fx.dust(was.origin, float(d[7]) * 1.5)
			g.shake = maxf(g.shake, clampf(1.0 - was.origin.distance_to(g.cam.position) / 500.0, 0.0, 0.5))
			n.queue_free()


func _later(secs: float, what: Callable) -> void:
	var tw := create_tween()
	tw.tween_interval(maxf(secs, 0.01))
	tw.tween_callback(what)


# ---------------------------------------------------------------- what the base still does

## Sets up a base: its ground, and everything that stands on it.
func build(s: Dictionary) -> void:
	var c := g.place_of(s.at)
	if s.has("yard"):
		var y := Models.make("yard_" + str(s.yard), 1.0, 0.0, false)
		(y.material_override as ShaderMaterial).set_shader_parameter("ground_k", 1.0)
		y.position = c
		add_child(y)
		yards.append(y)
	g.shaded.push_front([c, 520.0 if s.get("yard", "") == "strip" else 420.0])
	g.town.raise(Bases.around(str(s.at), c, s.targets), c)
	for q: Array in s.targets:
		var way: float = q[3] if q.size() > 3 else 0.0
		var f := g.spawn(q[0], c + Vector3(q[1], 0, q[2]), Vector3.FORWARD.rotated(Vector3.UP, way))
		f.settle()
		if q[0] == "dam":                             # it stands across its gorge, whatever the ground under its middle does
			f.position.y = c.y
			f.face(Vector3.FORWARD.rotated(Vector3.UP, float(World.sites.dam[3])))
		f.show_body(0.0, g.fx.now)


## The lights go out all over the base; its launchers are dead and its guns have to aim by hand.
func power_cut() -> void:
	if dark:
		return
	dark = true
	for f in g.foes:
		if f.kind == "site":
			f.dark = true
			for m in f.mats:
				m.set_shader_parameter("glow", -0.64)
	for y in yards:
		(y.material_override as ShaderMaterial).set_shader_parameter("glow", -0.64)
	g.say_feed("POWER CUT. THEIR LAUNCHERS ARE DEAD", Pix.GREEN)
	Snd.play("empty", -4.0, 0.6)


func _take_offs(dt: float) -> void:
	if launch.is_empty() or g.state in ["won", "lost"]:
		return
	launch.t -= dt
	if g.count("runway") <= int(launch.spare):
		launch = {}
		g.say_feed("THE RUNWAY IS CUT", Pix.GREEN)
		return
	if g.kit.sits_there():                            # (our men stand on it)
		launch.t = maxf(launch.t, 6.0)
	if launch.t > 0.0:
		return
	launch.t = float(launch.every)
	var n := 0
	for f in g.foes:
		if f.side == 1 and f.kind == "air" and f.alive():
			n += 1
	if n >= int(launch.most):
		return
	var c := g.place_of(launch.at)
	var end := 1.0 if randf() < 0.5 else -1.0
	var free := Stage.free_end(c)                     # not into the mountain
	if free != 0.0:
		end = -free
	var f := g.spawn(launch.type, c, Vector3(0, 0, -end))
	f.position = Vector3(c.x, World.floor_y(c.x, c.z + end * 410.0) + 4.2, c.z + end * 410.0)
	f.start_roll()
	g.say_feed("%s TAKING OFF" % f.t.title, Pix.RED)


func _countdown(dt: float) -> void:
	for r: Array in rising.duplicate():
		r[1] += 11.0 * dt
		var n: Node3D = r[0]
		n.position.y += float(r[1]) * dt
		for i in 2:
			g.fx.puff(n.position + Vector3(randf_range(-2, 2), 1, randf_range(-2, 2)), Vector3(randf_range(-9, 9), -26, randf_range(-9, 9)), 4.0, 17.0, 2.6, Color(0.93, 0.92, 0.90), 0, 4.0, 1.2)
			g.fx.puff(n.position, Vector3(0, -30, 0), 5.0, 2.0, 0.28, Color.WHITE, 1, 0.0, 1.0)
	if clock_left < 0.0 or g.state in ["won", "lost"]:
		return
	if g.count(clock_of) == 0:
		clock_left = -1.0
		return
	var was := clock_left
	clock_left = maxf(clock_left - dt, 0.0)
	if was > 60.0 and clock_left <= 60.0:
		g.say("s5b")
	if clock_left > 0.0:
		return
	clock_left = -1.0
	for f in g.foes:
		if f.type == clock_of and f.alive():
			var r := f.spin_part
			var keep := r.global_transform
			f.body.remove_child(r)
			add_child(r)
			r.global_transform = keep
			f.spin_part = null
			rising.append([r, 1.0])
			Snd.at("missile", f.position, g.cam, 6.0)
			Snd.at("boom3", f.position, g.cam, 2.0)
	_later(3.5, func() -> void: g.lose("lostr"))


# ---------------------------------------------------------------- the camera that follows a bomb

## Hold the look button after a drop: the picture jumps to the last bomb, follows it down and stays to see what it did. On a pad the right thumb
## holds that button, so the left stick takes the camera round it (the right one does, too), the triggers nearer and further. On a PC the
## mouse, its wheel, and its right button to zoom.
func _watch(dt: float) -> void:
	watch_t += dt
	var gunner: bool = g.player.rotor != null and g.seats.dome()      # (he fires those, too)
	var on: bool = g.state == "fly" and g.pad.look and not g.pad.release and not g.player.wheels and (g.seats.at == "pilot" or gunner)
	if watching and not on:
		watching = false
		with_dart = false
		if not gunner:
			g.seats.take_over()
		g.view_t = 1.0
		Snd.play("click", -12.0, 0.8)
		return
	if not watching:
		var goes := dart_last and dart != null
		if not on or (drops.is_empty() and not goes and hit_age > (6.0 if not DARTS.has(hit_kind) else 3.0)):      # (then the button shows him the target again)
			if hit_age > 10.0 and drops.is_empty() and not goes:
				report.clear()
			return
		watching = true
		with_dart = goes or drops.is_empty() and DARTS.has(hit_kind)
		if not gunner:
			g.seats.let_go()
		watch_t = 0.0
		by_hand = false
		left_free = false
		near_free = false
		mouse_free = false
		still_t = 0.0
		open_t = 0.0
		g.used["bombcam" if not with_dart else "dartcam"] = true
		high = g.player.position.y
		Snd.play("click", -8.0)
		eye = drops.back() if not drops.is_empty() and not goes else null
		if goes:
			place = _beside_it()
			look = head + speed * 0.3
			far = 80.0
		elif eye:
			report.clear()
			place = _behind(eye)
			look = eye.position + eye.vel * 0.4
		else:
			var from := g.player.position - hit_at
			turn = atan2(from.z, from.x)
			place = _round(hit_at)
			look = hit_at + Vector3.UP * 10.0
	if _move_by_hand(dt):
		return
	if with_dart:
		_go_with_it(dt)
	elif eye and is_instance_valid(eye) and drops.has(eye):
		var way := eye.vel.normalized()
		if eye.left() > (2.3 if eye.kind == "giant" else 0.95) and eye.fuse < 0.0:
			place = place.lerp(_behind(eye), 1.0 - exp(-14.0 * dt)) + eye.vel * dt * exp(-14.0 * dt)
			look = look.lerp(eye.position + eye.vel * 0.4, 1.0 - exp(-10.0 * dt))
		else:                                         # near the ground it lets the bomb go and stays back
			place += way * eye.vel.length() * 0.12 * dt
			look = look.lerp(eye.position, 1.0 - exp(-10.0 * dt))
		var off := place - eye.position
		turn = atan2(off.z, off.x)
		far = clampf(Vector2(off.x, off.z).length(), 90.0, 420.0)
	else:
		eye = null
		turn += dt * 0.12
		far = lerpf(far, 430.0 if hit_kind == "giant" else 165.0, 1.0 - exp(-0.8 * dt))
		place = place.lerp(_round(hit_at), 1.0 - exp(-1.3 * dt))
		look = look.lerp(hit_at + Vector3.UP * (60.0 if hit_kind == "giant" else 9.0), 1.0 - exp(-2.5 * dt))
	place.y = maxf(place.y, World.solid_y(place.x, place.z) + 7.0)


## Behind it and a little to the side, until just before the end; then round what it has done.
func _go_with_it(dt: float) -> void:
	if dart != null:
		if dart_left() > LETS_GO * speed.length():
			var late := exp(-14.0 * dt)
			place = place.lerp(_beside_it(), 1.0 - late) + speed * dt * late
			look = look.lerp(head + speed * 0.3, 1.0 - exp(-10.0 * dt))
		else:
			place += speed * 0.10 * dt
			look = look.lerp(head, 1.0 - exp(-12.0 * dt))
		var off := place - head
		turn = atan2(off.z, off.x)
		far = clampf(Vector2(off.x, off.z).length(), 45.0, 260.0)
		return
	turn += dt * 0.12
	far = lerpf(far, 85.0, 1.0 - exp(-1.0 * dt))
	place = place.lerp(_round(hit_at), 1.0 - exp(-1.7 * dt))
	look = look.lerp(hit_at + Vector3.UP * 5.0, 1.0 - exp((-3.0 if hit_who == null else -9.0) * dt))


## True = the player has taken the camera into his own hands.
func _move_by_hand(dt: float) -> bool:
	var falls: bool = eye != null and is_instance_valid(eye) and drops.has(eye) or with_dart and dart != null
	if not falls:
		eye = null
	still_t = still_t + dt if g.pad.aim_mouse == Vector2.ZERO else 0.0
	open_t += dt
	mouse_free = mouse_free or still_t > 0.15 or open_t > 0.6
	var s: Vector2 = g.pad.aim * dt * 2.2 + (g.pad.aim_mouse * 1.3 if mouse_free else Vector2.ZERO)
	var near := 0.0                                   # (nothing he still holds from flying counts, neither stick nor key, until he has let go of it once)
	if Main.by_pad:
		var l: Vector2 = g.pad.left
		left_free = left_free or l.length() < 0.15
		near_free = near_free or absf(g.pad.near) < 0.15
		if left_free:                                 # up and down the way the right stick has it
			s += Vector2(l.x, -l.y if Snd.opt.aim_invert else l.y) * pow(l.length(), 0.4) * dt * 2.2
		if near_free:
			near += float(g.pad.near)
	else:
		var held: float = float(g.pad.more) - float(g.pad.less) + float(g.pad.steer.y) * (-1.0 if Snd.opt.invert else 1.0)
		near_free = near_free or float(g.pad.more) < 0.15 and float(g.pad.less) < 0.15 and absf(g.pad.steer.y) < 0.15
		if near_free:
			near += held
	var goal := (head if with_dart else eye.position) if falls else hit_at + Vector3.UP * (60.0 if hit_kind == "giant" else 9.0)
	if not by_hand:
		if s.length() < 0.004 and absf(near) < 0.25 and g.pad.wheel == 0.0:
			return false
		by_hand = true                                # from exactly where it is now
		focus = goal
		var off := place - focus
		far = maxf(off.length(), 14.0)
		turn = atan2(off.z, off.x)
		lift = asin(clampf(off.y / far, -0.9, 0.999))
	turn += s.x
	lift = clampf(lift - s.y, -0.25, 1.5)
	far = clampf(far * exp(-near * 1.5 * dt - float(g.pad.wheel) * 0.14), 9.0, 900.0)
	if falls:
		focus = goal
	else:                                             # after the bang: gently over to where it hit
		focus = focus.lerp(goal, 1.0 - exp(-2.2 * dt))
		far = maxf(far, 24.0)
	place = focus + Vector3(cos(turn) * cos(lift), sin(lift), sin(turn) * cos(lift)) * far
	place.y = maxf(place.y, World.solid_y(place.x, place.z) + 5.0)
	var wall := g.town.inside(place)                  # (never inside a house)
	if wall != null and wall.kind != "c_trees":
		place.y = wall.at.y + wall.tall + 4.0
	look = focus
	return true


## A place for the camera from which nothing stands before `what`: higher and higher until it can see it.
func _in_sight(from: Vector3, what: Vector3) -> Vector3:
	for i in 9:
		var wall := g.town.struck(what, from)
		if wall.is_empty() or (wall[0] as Town.Block).kind == "c_trees" or what.distance_to(wall[1]) < 14.0:
			break
		from.y += 26.0
	return from


func _behind(b: Bomb) -> Vector3:
	var way := b.vel.normalized()
	var size: float = Bomb.KINDS[b.kind].size
	return b.position - way * 11.0 * size + Vector3.UP * 3.6 * size + way.cross(Vector3.UP).normalized() * 2.6


func _round(at: Vector3) -> Vector3:
	var up := 210.0 if hit_kind == "giant" else (78.0 if not DARTS.has(hit_kind) else 30.0)
	var q := at + Vector3(cos(turn) * far, up, sin(turn) * far)
	q.y = maxf(q.y, World.solid_y(q.x, q.z) + (40.0 if not DARTS.has(hit_kind) else 12.0))
	return _in_sight(q, at + Vector3.UP * 14.0)


func rig() -> Array:
	var to := look - place
	if to.length() < 0.5:
		to = Vector3.DOWN
	return [place, Basis.looking_at(to, Vector3.UP if absf(to.normalized().y) < 0.985 else Vector3.FORWARD), lerpf(58.0, 22.0, g.aim.zoom)]


# ---------------------------------------------------------------- the bomb sight: a view for the planes that carry many bombs

## The bombardier lies in the nose and looks at the place where a bomb let go now would land. His stick only nudges the plane: it keeps
## level and holds its height by itself, the way the old bomb sights flew the plane on the last stretch.
func open_sight() -> void:
	hold = g.player.position.y
	aim_dir = g.player.ahead()
	if g.arm != "bomb" and g.bombs > 0:
		g.next_arm(1)


func sight_stick(s: Vector2, dt: float) -> void:
	var p := g.player
	var low := 0.0
	for i in 10:
		var q := p.position + p.vel * i * 0.7
		low = maxf(low, World.solid_y(q.x, q.z))
	hold = clampf(hold + s.y * absf(s.y) * 60.0 * dt, low + 140.0, 16000.0)
	hold = clampf(hold, p.position.y - 260.0, p.position.y + 260.0)
	var f := Vector3(p.ahead().x, 0, p.ahead().z).normalized()
	p.auto = true
	p.aim_at((f + Vector3.UP * clampf((hold - p.position.y) / 380.0, -0.30, 0.55)).normalized(), 2.2)
	p.want.x = s.x * (0.11 + 0.28 * s.x * s.x)        # a touch is a nudge, all the way over is a real turn


func sight_rig() -> Array:
	var p := g.player
	var at := p.position + p.att * Vector3(0, -2.5, -float(g.plane.nose) * float(g.plane.size))      # in the nose, ahead of the falling bombs
	var end: Vector3 = Bomb.aim(p.position + Vector3.DOWN * 2.0, p.vel)[0]
	var to := end - at
	var f := Vector3(p.ahead().x, 0, p.ahead().z).normalized()
	aim_dir = aim_dir.slerp(to.normalized(), 0.16).normalized()
	var peek := Basis(Vector3.UP, -g.head.x * 0.22) * Basis(f.cross(Vector3.UP), g.head.y * 0.22)      # the right stick looks a little ahead or aside
	var dir := (peek * aim_dir).normalized()
	return [at, Basis.looking_at(dir, (Vector3.UP + f * 1.5).normalized()), clampf(rad_to_deg(2.0 * atan(400.0 / maxf(to.length(), 1.0))), 11.0, 52.0)]


## Would a bomb of the chosen kind, let go now, hurt anything? 0 = no, 1 = something of theirs, 2 = what we were sent for.
func on_target() -> int:
	if g.drop_at.is_empty() or int(g.load_now.get(g.kind, 0)) <= 0:
		return 0
	var k: Dictionary = Bomb.KINDS[g.kind]
	if pick:
		return 2 if pick.meant(g.goal_of) else 1
	var best := 0
	for f in g.foes:
		if f.side == 1 and f.alive() and f.kind in Foe.GROUND:
			if float(f.t.get("armor", 1.0)) <= 0.2 and float(k.hard) < 0.5:       # it would only scratch that one
				continue
			if f.gap_to(g.drop_at[0]) < (1.0 if f.t.has("flat") or g.kind == "deep" else float(k.wide) * 0.45):
				best = maxi(best, 2 if f.meant(g.goal_of) else 1)
	return best


## The target we are flying up to: [who, metres until a bomb would fall on it, metres to the right of our line]. Empty = none ahead.
func line_up() -> Array:
	if g.drop_at.is_empty():
		return []
	var f := Vector3(g.player.vel.x, 0, g.player.vel.z).normalized()
	var side := f.cross(Vector3.UP)
	var best := []
	var least := 7000.0
	var his := g.choice.for_bombs()
	if his:
		var to: Vector3 = his.position - (g.drop_at[0] as Vector3)
		if to.dot(f) > -30.0:
			return [his, to.dot(f), to.dot(side)]
	for t in g.foes:
		if t.side == 1 and t.alive() and t.kind in Foe.GROUND and (t.meant(g.goal_of) or g.goal_of in ["", "home"] or not t.kind in Foe.GROUND):
			var to: Vector3 = t.position - (g.drop_at[0] as Vector3)
			var on := to.dot(f)
			var off := to.dot(side)
			if on > -30.0 and on + absf(off) * 2.5 < least:
				least = on + absf(off) * 2.5
				best = [t, on, off]
	return best


## Meanwhile nobody holds the stick: the plane flies on level, over whatever is ahead, and once the bomb is down it circles the place.
func fly_on() -> void:
	var p := g.player
	if p.rotor:                                       # it stands where it is, or keeps to its course
		p.auto = true
		p.brake = false
		g.seats.stand_by(0.0, Vector2.ZERO)
		return
	if p.hover > 0.2:                                 # standing still in the air: stay there
		p.auto = true
		p.want = Vector2.ZERO
		p.push = 0.0
		p.brake = false
		return
	var low := 0.0
	for i in 9:
		var q := p.position + p.vel * i * 0.7
		low = maxf(low, World.solid_y(q.x, q.z))
	var f := Vector3(p.ahead().x, 0, p.ahead().z).normalized()
	if eye == null and (dart == null or dart is TinFish):      # (a torpedo takes its time: he waits near it)
		var to := (hit_at if dart == null else head) - p.position
		to.y = 0.0
		if to.length() > 1300.0:
			f = to.normalized().rotated(Vector3.UP, 1.0 if to.cross(f).y > 0.0 else -1.0)
	var up := clampf((maxf(high, low + 170.0) - p.position.y) / 260.0, -0.35, 1.2)
	p.auto = true
	p.effort = 0.7
	p.aim_at((f + Vector3.UP * up).normalized(), 2.2)
	p.push = 0.7 if up > 0.5 or p.speed < p.cruise * 0.8 else 0.0
	p.brake = false
