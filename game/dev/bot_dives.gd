extends RefCounted
## The test pilot (bot.gd) in the two planes with a trick for the pilot himself: KITE dives at what it is sent for, SWALLOW flips when somebody sits behind it.

var b: RefCounted                 # bot.gd
var away := 0.0
var down := false
var run := 0                      # KITE: which dive this is
var rest := 6.0                   # SWALLOW: until it may flip again
var held := 0.0
var flips := 0


func _init(bot: RefCounted) -> void:
	b = bot


## Something to bomb: true = he sees to it.
func dives(g: Game, who: Foe, dt: float) -> bool:
	if g.plane.id != "kite" or who == null or not who.kind in Foe.GROUND or g.bombs <= 0 and (who.kind != "sea" and not who.t.has("armor") or g.plenty):
		return false
	if g.bombs <= 0:
		b.home = true
		return true
	var me := g.player
	var p := g.pad
	var kit := g.kit
	var secs: float = float(g.drop_at[1]) if not g.drop_at.is_empty() else 6.0
	var at := who.position + who.vel * minf(secs, 9.0)
	var to := at - me.position
	var flat := Vector3(to.x, 0, to.z)
	var high := -to.y
	if kit.pulls:                                     # it does that by itself
		away = 14.0
		down = false
		return true
	if g.arm != "bomb":
		p.swap = b.swap_t <= 0.0
		b.swap_t = 0.2 if p.swap else b.swap_t - dt
	away -= dt
	if not down and high > 950.0 and flat.length() < high * 0.35 and away <= 0.0:
		down = true
		run += 1
	if down:
		b._to(g, to, 3.5)
		b._raw(g)
		b.want_brake = true
		var off := Vector2(g.drop_at[0].x - at.x, g.drop_at[0].z - at.z).length() if not g.drop_at.is_empty() else 999.0
		if int(b.clock) != int(b.clock - dt) and b.o.has("log"):
			print("AB  dive %d at %s: %d m high, %d km/h, %d deg, ring off by %d m, %d guns in cover, hull %d" % [run, who.type, int(high), int(me.speed * 3.6), int(rad_to_deg(asin(clampf(-me.vel.y / maxf(me.speed, 1.0), -1, 1)))), int(off), kit.hidden, int(g.hull)])
		if kit.dives() and high < 950.0 and (off < 9.0 or high < 620.0 and off < 60.0):
			p.release = true
			p.rocket = true
			print("AB %6.1f KITE lets go of %s at %s from %d m, ring off by %d m" % [g.clock, g.kind, who.type, int(high), int(off)])
		elif high < 480.0:
			down = false
			away = 9.0
		return true
	var round_it := flat.normalized() if flat.length() > 900.0 or away <= 0.0 and high > 950.0 else flat.normalized().rotated(Vector3.UP, 1.45)      # up in circles beside it
	b._to(g, round_it + Vector3.UP * clampf((1350.0 - high) / 500.0, -0.15, 0.24), 2.2)
	b._hands(g)
	b.want_push = 1.0 if high < 1250.0 else 0.0
	return true


## Somebody behind him: round, shoot, and home again. True = nothing else for his hands meanwhile.
func flips_now(g: Game, dt: float) -> bool:
	if g.plane.id != "swallow":
		return false
	var me := g.player
	if g.kit.act != "":
		held -= dt
		g.pad.trick_on = held > 0.0
		g.pad.fire = g.kit.who != null and g.kit.nose().angle_to(g.lead_to(g.kit.who)) < 0.09 and not g.jammed
		if g.kit.who and g.lock >= 1.0 and g.rack >= 1.0 and randf() < 0.1:
			g.pad.rocket = g.arm == "missile"
		return true
	rest -= dt
	if rest > 0.0 or me.speed < 130.0:
		return false
	for f in g.foes:
		if f.kind == "air" and f.side == 1 and f.alive() and f.type != "heli":
			var to := f.position - me.position
			if to.length() > 200.0 and to.length() < 900.0 and me.ahead().angle_to(to) > 2.55 and f.ahead().dot(-to.normalized()) > 0.8:
				held = 1.9
				rest = 14.0
				flips += 1
				g.pad.trick_on = true
				print("AB %6.1f SWALLOW flips: %s %d m behind, %d km/h" % [g.clock, f.type, int(to.length()), int(me.speed * 3.6)])
				return true
	return false
