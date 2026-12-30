extends RefCounted
## The test pilot in DIPPER (kit_dipper.gd): as soon as there is a ship to sink and deep water before him he goes down, creeps up to her, sends his torpedoes, and swims away from whoever hears him.
## Nobody left at sea: up again, and he flies it like any other plane (bot.gd).

const DIVES_FROM := 4200.0        # so near a ship he goes under
const FIRES_AT := 1050.0

var throttles := false
var b: RefCounted
var log_t := 0.0
var wait := 0.0
var away_t := 0.0
var side := 1.0
var deep: RefCounted


func _init(bot: RefCounted) -> void:
	b = bot


func _ship(g: Game) -> Foe:
	var best: Foe = null
	var least := 1e9
	for f in g.foes:
		if f.kind == "sea" and g.kit.can_hit(f):
			var d := f.position.distance_to(g.player.position) * (0.5 if f.meant(g.goal_of) else 1.0)
			if d < least:
				least = d
				best = f
	return best


func play(g: Game, dt: float) -> bool:
	var k := g.kit
	var me := g.player
	if g.data.get("id", "") == "dive":                # (the trench has a pilot of its own)
		if deep == null:
			deep = preload("res://dev/bot_emperor.gd").new(b)
		return deep.play(g, dt)
	if not k.has_method("hears_at"):
		return false
	wait -= dt
	log_t -= dt
	away_t -= dt
	var f := _ship(g)
	if b.o.has("log") and log_t <= 0.0:
		log_t = 3.0
		print("AB  t%4d DIPPER %s %.0f m, %d m/s, %s %d m | tubes %.1f, heard %s, %d barrels, %d sunk | hull %d, %d kills" % [int(b.clock), "under" if k.under else "above", me.position.y, int(me.speed), f.type if f else "no ship", int(f.position.distance_to(me.position)) if f else 0, k.tubes,
			k.hears.type if k.hears else "-", k.charges.size(), k.sunk, int(g.hull), g.kills])
	if me.wheels or g.goal_of == "trip":
		return false
	if not k.under:
		if f == null or g.landing or b.home:
			return false
		var off := (f.position - me.position) * Vector3(1, 0, 1)
		if off.length() < DIVES_FROM and wait <= 0.0 and k.by_itself == 0 and me.ahead().dot(off.normalized()) > 0.7:
			wait = 2.0
			g.pad.trick = 1
		if k.by_itself == -1:
			g.pad.steer = Vector2.ZERO
			return true
		if off.length() > DIVES_FROM * 0.8:           # over there, not too high
			b._to(g, off.normalized() + Vector3.UP * clampf((maxf(g.solid(me.position.x, me.position.z), 0.0) + 420.0 - me.position.y) / 900.0, -0.25, 0.3), 1.8)
			b._hands(g)
			return true
		return false
	# ---- under water
	if f == null or g.landing or b.home:
		if wait <= 0.0 and k.by_itself != 1:
			wait = 3.0
			g.pad.trick = 1
		_steer(g, Vector3(me.ahead().x, 0.4, me.ahead().z), 1.0)
		return true
	var to := (f.position - me.position) * Vector3(1, 0, 1)
	var on := to.normalized()
	var fast := 0.8 if to.length() > 1500.0 else 0.35
	if k.hears != null and k.charges.size() > 0 and away_t <= 0.0:      # out of the way of what comes down
		away_t = 7.0
		side = -side
	if away_t > 0.0:
		on = on.rotated(Vector3.UP, side * 1.5)
		fast = 1.0
	elif k.tubes < 1.0:                               # nothing in the tubes: round her, slowly
		on = on.rotated(Vector3.UP, side * (1.35 if to.length() < 1400.0 else 0.7))
		fast = 0.25
	for i in 5:                                       # not on to the beach
		var q := me.position + on * 260.0
		if World.land(q.x, q.z) > -16.0:
			on = on.rotated(Vector3.UP, 0.55 * side)
	var deep := -minf(26.0, -World.land(me.position.x, me.position.z) - 12.0)
	_steer(g, on + Vector3.UP * clampf((deep - me.position.y) / 60.0, -0.4, 0.3), fast)
	if k.prey == f and to.length() < FIRES_AT and k.tubes >= 1.0 and wait <= 0.0 and me.ahead().dot(to.normalized()) > 0.8 and not k.eels.any(func(q: Dictionary) -> bool: return is_same(q.f, f)):
		wait = 1.5
		g.pad.rocket = true
	return true


func _steer(g: Game, to: Vector3, fast: float) -> void:
	var me := g.player
	me.lever = fast
	g.pad.more = fast if Snd.easy() else 0.0
	if Snd.aims():
		g.aim.look_at_dir(to.normalized())
		g.pad.steer = Vector2.ZERO
		return
	var a := Vector3(me.ahead().x, 0, me.ahead().z).signed_angle_to(Vector3(to.x, 0, to.z), Vector3.UP)
	g.pad.steer = Vector2(clampf(-a * 1.8, -1.0, 1.0), clampf((asin(clampf(to.normalized().y, -1.0, 1.0)) - asin(clampf(me.ahead().y, -1.0, 1.0))) * 2.0, -1.0, 1.0))
