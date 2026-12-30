extends RefCounted
## The test pilot in GOSHAWK and in OWL: he flies them and gives their orders like somebody who has understood them. (bot.gd calls play.) --idle: not one order, to see
## what they would do without him.

var b: RefCounted                 # the test pilot himself
var next_t := 3.0                 # until his next order
var step := 0
var said := {}                    # how often he has given which order
var log_t := 0.0
var hold_t := 0.0                 # STARLING's button is down that much longer
var had := 0
var lost := 0


func _init(bot: RefCounted) -> void:
	b = bot


## True = he has flown it all; otherwise bot.gd flies it like any other plane.
func play(g: Game, dt: float) -> bool:
	if not g.kit is Flight:
		return false
	next_t -= dt
	log_t -= dt
	var k := g.kit as Flight
	if g.plane.id == "starling":
		_flocks(g, k, dt)
		return false
	if k.here() < had and not g.player.wheels:
		lost += had - k.here()
		print("AB %6.1f LOST one of ours, that makes %d" % [g.clock, lost])
	had = k.here()
	if b.o.has("log") and log_t <= 0.0:
		log_t = 4.0
		print("AB  t%4d %s | %s" % [int(b.clock), g.plane.name, ", ".join(k.team.map(func(w: Wingman) -> String: return "-" if w == null else "%s %d hp%d" % [w.job if w.prey == null or not is_instance_valid(w.prey) else (w.prey as Foe).type, int(w.position.distance_to(g.player.position)), int(w.hp)]))])
	if g.player.wheels or b.o.has("idle") and g.plane.id == "goshawk":
		return false
	if g.plane.id == "goshawk":
		_leads(g, k)
		return false
	if g.landing or b.home or g.goal_of == "trip":
		return false
	_commands(g, k)
	return true


func _order(g: Game, how: int, what: String, wait: float) -> void:
	g.pad.trick = how
	next_t = wait
	said[what] = int(said.get(what, 0)) + 1
	print("AB %6.1f order: %s (%s)" % [g.clock, what, said])


## GOSHAWK: whoever is in front of him gets them as well; and off to the side with them when a missile comes.
func _leads(g: Game, k: Flight) -> void:
	if next_t > 0.0 or k.gone == [true, true]:
		return
	if g.rockets_at_me() > 0 and k.draw_t <= 0.0 and k.again_t <= 0.0:
		_order(g, 2, "draw", 6.0)
	elif not k.after_him and k.draw_t <= 0.0:
		var f := k.meant(10.0, 4000.0)
		if f and Flight.hurtable(f):
			_order(g, 1, "attack", 7.0)


## STARLING: the flock on whoever is before him, and round him as soon as a missile is near.
func _flocks(g: Game, k: Flight, dt: float) -> void:
	if b.o.has("log") and log_t <= 0.0:
		log_t = 4.0
		print("AB  t%4d STARLING: %d birds, %d out, %s, %d gone, %d caught | hull %d, %d kills" % [int(b.clock), k.count(), k.count(2), "wall" if k.walls else (k.after.type if k.on_it and is_instance_valid(k.after) else "-"), k.spent, k.caught, int(g.hull), g.kills])
	if g.player.wheels or b.o.has("idle"):
		return
	hold_t -= dt
	var near := false
	for m in g.rockets:
		near = near or not m.mine and not m.lost and m.target == g.player and m.position.distance_to(g.player.position) < 800.0
	if near and hold_t <= 0.0:
		hold_t = 2.0
		_order(g, 2, "wall", 1.0)
	g.pad.trick_on = hold_t > 0.0
	if hold_t > 0.0 or next_t > 0.0 or k.on_it:
		return
	var f := k.meant(10.0, 3800.0)
	if f and Flight.hurtable(f):
		_order(g, 1, "pour", 3.0)


## OWL: stays out of it, looks who is there, and gives everybody somebody to do.
func _commands(g: Game, k: Flight) -> void:
	var me := g.player
	var p := g.pad
	var near: Foe = null
	var after := 0
	for f in g.foes:
		if f.side == 1 and f.alive() and f.kind == "air" and f.hunt and f.position.distance_to(me.position) < 1900.0:
			after += 1
			if near == null or f.position.distance_to(me.position) < near.position.distance_to(me.position):
				near = f
	for r in g.rockets:
		if not r.mine and not r.lost and r.target == me and r.position.distance_to(me.position) < 500.0 and randf() < 0.2:
			p.roll = true
	# ---- where to
	var to := g.middle - me.position
	to.y = 0.0
	var out := 2300.0 if g.step_i < g.steps.size() and (g.steps[g.step_i] as Dictionary).has("near") else 3500.0      # (some stories only go on when he is near)
	var dir := to.normalized().rotated(Vector3.UP, 1.5 * clampf(2.0 - to.length() / out, 0.0, 1.6))      # round it, not over it
	if near:
		var off := (me.position - near.position) * Vector3(1, 0, 1)
		dir = (off.normalized() + dir * 0.5).normalized()
		b.want_push = 1.0
	b._to(g, dir + Vector3.UP * clampf((900.0 - me.position.y) / 1500.0, -0.15, 0.2), 1.8)
	b._hands(g)
	if b.o.has("idle") or next_t > 0.0:
		return
	if (after > 1 or after > 0 and g.hull < float(g.plane.hull) * 0.6) and k.shield <= 0.0:
		_order(g, 2, "protect", 4.0)
		return
	next_t = 0.8
	if step == 1:                                     # (picked a moment ago)
		step = 0
		if is_instance_valid(g.choice.who):
			_order(g, 1, "attack", 2.2)               # (a person has to look round first)
		return
	var taken := []
	for i in 4:
		if k.team[i] and k.sent[i]:
			taken.append(k.team[i].prey)
	if taken.size() >= k.here():
		return
	var best: Foe = null
	var far := INF
	for f in g.foes:
		if not k.can(f) or f.position.distance_to(me.position) > 9000.0 or taken.count(f) >= (1 if f.full < 260.0 else 2):
			continue
		if f.kind in Foe.GROUND and not (f.meant(g.goal_of) or g.goal_of == "" and g.beach.on == ""):
			continue
		var d := f.position.distance_to(me.position) - (4000.0 if f.hunt else 0.0) + (3000.0 if f.kind in Foe.GROUND else 0.0)
		if d < far:
			far = d
			best = f
	if best:
		g.choice.take(best)
		step = 1
