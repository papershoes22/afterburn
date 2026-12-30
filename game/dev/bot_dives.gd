extends RefCounted
## The test pilot (bot.gd) in the two planes with a trick for the pilot himself: KITE dives at what it is sent for, SWALLOW flips when somebody sits behind it.

var b: RefCounted                 # bot.gd
var off := false                  # KITE: out of there first, and up, before it comes back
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
		off = true
		down = false
		return true
	for r in g.rockets:
		if not r.mine and not r.lost and r.target == me and r.position.distance_to(me.position) < 220.0 and randf() < 0.3:
			p.roll = true
	if g.arm != "bomb" or int(g.load_now.get(g.kind, 0)) <= 0:
		p.swap = b.swap_t <= 0.0
		b.swap_t = 0.2 if p.swap else b.swap_t - dt
	if off and flat.length() > 2200.0:
		off = false
	if not down and not off and high > 950.0 and flat.length() < high * 0.35:
		down = true
		run += 1
	if down:
		var ring := at - (g.drop_at[0] as Vector3) if not g.drop_at.is_empty() else Vector3(999, 0, 0)
		ring.y = 0.0
		var miss := ring.length()
		b._to(g, to + ring.limit_length(80.0) * 0.8, 3.5)
		b._raw(g)
		b.want_brake = true
		if int(b.clock) != int(b.clock - dt) and b.o.has("log"):
			print("AB  dive %d at %s: %d m high, %d km/h, %d deg, ring off by %d m, %d guns in cover, hull %d" % [run, who.type, int(high), int(me.speed * 3.6), int(rad_to_deg(asin(clampf(-me.vel.y / maxf(me.speed, 1.0), -1, 1)))), int(miss), kit.hidden, int(g.hull)])
		if kit.dives() and high < 950.0 and (miss < 7.0 or high < 620.0 and miss < 40.0):
			p.release = true
			p.rocket = true
			down = false
			print("AB %6.1f KITE lets go of %s at %s from %d m, ring off by %d m, %d guns in cover, hull %d" % [g.clock, g.kind, who.type, int(high), int(miss), kit.hidden, int(g.hull)])
		elif high < 480.0:
			down = false
			off = true
		return true
	if not off and high < 950.0 and flat.length() < 1700.0:      # not high enough yet: not over their guns
		off = true
	b._to(g, (flat.normalized() if not off else -flat.normalized()) + Vector3.UP * clampf((1350.0 - high) / 500.0, -0.15, 0.24), 2.2)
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
	if flips == 0 and g.clock > 30.0:                 # nobody has got behind him so far: once all the same
		held = 1.2
		rest = 14.0
		flips += 1
		g.pad.trick_on = true
		print("AB %6.1f SWALLOW flips, to have done it: %d km/h" % [g.clock, int(me.speed * 3.6)])
		return true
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
