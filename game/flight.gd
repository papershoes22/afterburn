class_name Flight
extends Kit
## Planes of ours that take orders (wingman.gd), and what their leaders have in common: who is still there, whom he means, who shoots at them, and the one line that
## says what they have been told. GOSHAWK's two drones: kit_goshawk.gd. The four fighters that come along with OWL: kit_owl.gd.

const HURTS := 4.5                # nobody rolls out of their fire for them: what hits, hits hard
const GUNS := 1500.0              # so far off a gun or a launcher of theirs takes one of them for its target

var team: Array[Wingman] = []     # null = lost, or not here (yet)
var line: Variant = null          # what was last said about them: one line, however often he presses
var guard_t := 0.0
var stir_t := 0.0


func tricky() -> bool:
	return true


func here() -> int:
	var n := 0
	for w in team:
		n += int(w != null)
	return n


func _join(i: int, w: Wingman, beside: Vector3) -> void:
	team[i] = w
	w.nr = i + 1
	w.at_side = beside
	w.mates = team
	w.t = w.t.duplicate()
	w.t.title = str(i + 1)


## One of them is gone. (Each leader says so in his own words.)
func _lost(_i: int) -> void:
	pass


func always(dt: float) -> void:
	for i in team.size():
		var w := team[i]
		if w and not w.alive():
			team[i] = null
			_forget(w)
			_lost(i)
	_under_fire(dt)
	_stir(dt)


## Those of theirs who only wait for their turn at him go for one of ours that is busy with somebody else. So nobody of ours fights undisturbed, and two against one is
## worth more than twice one.
func _stir(dt: float) -> void:
	stir_t -= dt
	if stir_t > 0.0:
		return
	stir_t = 1.1
	for f in g.foes:
		if f.kind != "air" or f.side != 1 or f.tag != "" or f.type in ["heli", "vulture"] or not f.alive():
			continue
		if is_instance_valid(f.prey):
			if not f.prey is Wingman or (f.prey as Wingman).job != "place" and f.prey.position.distance_to(f.position) < 2600.0:
				continue
			f.prey = null                             # (that one has gone home)
		var best: Wingman = null
		var far := 2300.0 if not f.hunt else minf(Wingman.FACES, f.position.distance_to(g.player.position))      # (whoever is after him already, only when one of us is right there)
		for w in team:
			if w and w.job != "place" and w.prey != f and w.position.distance_to(f.position) < far:
				far = w.position.distance_to(f.position)
				best = w
		if best:
			f.prey = best


## Whoever was after that one has to look for somebody else.
func _forget(w: Wingman) -> void:
	for f in g.foes:
		if is_instance_valid(f.prey) and f.prey == w:
			f.prey = null


## Their bullets. (Game._shots knows only him, our ships and our guns.)
func _under_fire(dt: float) -> void:
	if here() == 0:
		return
	for s in g.shots:
		if s.mine or s.life <= 0.0:
			continue
		for w in team:
			if w and w.position.distance_squared_to(s.pos) < 3600.0:
				var q := Geometry3D.get_closest_point_to_segment(w.position, s.pos - s.vel * dt, s.pos)
				if q.distance_to(w.position) < 7.5:
					s.life = 0.0
					g.fx.sparks(q, 3, 40.0, w.vel)
					g.harm(w, s.dmg * HURTS, q, false)
					break


## Guns and launchers take the nearest of those who come for them, if he himself is further away.
func bait(f: Foe) -> Craft:
	var best: Wingman = null
	var far := minf(GUNS, f.position.distance_to(g.player.position))
	for w in team:
		if w and w.job != "place":
			var d := f.position.distance_to(w.position)
			if d < far:
				far = d
				best = w
	return best


# ---------------------------------------------------------------- orders

func can(f: Foe) -> bool:
	return f.side == 1 and f.alive() and not f.fled and not f.shut and f.kind != "boss"


## Whom he means: the one he has picked, or whoever lies nearest to where he points. null = nobody. (wide: in degrees.)
func meant(wide: float, far: float, not_this: Foe = null) -> Foe:
	if is_instance_valid(g.choice.who) and can(g.choice.who):      # (picked, and they are after it already: then nobody new is meant)
		return g.choice.who if g.choice.who != not_this else null
	var way := g.choice.way()
	var eye := g.cam.position
	if g.view == "top" and not g.spy.on:              # (from above the nose points, not the camera)
		way = g.player.ahead()
		eye = g.player.position
	var least := deg_to_rad(wide)
	var best: Foe = null
	for f in g.foes:
		if not can(f):
			continue
		var at := Choice.middle(f)
		var d := eye.distance_to(at)
		if d > far:
			continue
		var a := maxf(way.angle_to(at - eye) - atan(f.box.size.length() * 0.4 / maxf(d, 1.0)), 0.0) + d * 0.000008
		if a < least:
			least = a
			best = f
	return best if best != not_this else null


## Can small guns do anything to that one?
static func hurtable(f: Foe) -> bool:
	return not f.kind in Foe.GROUND or f.type != "spot" and float(f.t.get("armor", 1.0)) >= 0.5 and not f.t.has("flat") and not f.type in Foe.BUILDINGS


## Those who are after him and near him, the nearest first: one of ours for each, and a second one if there are more of us than of them. most: so many of ours at once.
## gently: they only drive them off.
func _guard(dt: float, near: float, most: int, gently := false) -> void:
	guard_t -= dt
	if guard_t > 0.0:
		return
	guard_t = 0.4
	var me := g.player.position
	var taken := []
	var busy := 0
	for w in team:
		if w and w.job != "place" and is_instance_valid(w.prey):
			if w.guards and w.prey.position.distance_to(me) > near * 1.7:      # (chased off is enough)
				w.leave()
				continue
			taken.append(w.prey)
			busy += int(w.guards)
	for w in team:
		if busy >= most:
			return
		if w == null or w.job != "place":
			continue
		var best: Foe = null
		var far := near * 2.0
		for f in g.foes:
			if f.kind in ["air", "path"] and f.side == 1 and f.alive() and not f.fled and (f.hunt or f.kind == "path") and taken.count(f) < 2 and f.position.distance_to(me) < near:
				var d := f.position.distance_to(me) + near * taken.count(f)
				if d < far:
					far = d
					best = f
		if best == null:
			return
		w.strike(best, true, gently)
		taken.append(best)
		busy += 1


func say(t: String, col: Color, tone := "click") -> void:
	if line != null:
		g.feed.erase(line)
	g.say_feed(t, col)
	line = g.feed.back()
	Snd.play(tone, -7.0 if tone != "empty" else -9.0, 1.2)


## All of them away: he sits in another plane.
func away() -> void:
	for i in team.size():
		var w := team[i]
		team[i] = null
		if w and is_instance_valid(w):
			_forget(w)
			g.drop(w)


## The lettering's place on the picture for a place in the world. z < 0 = behind us.
static func see(c: Control, p: Vector3) -> Vector3:
	return (c.get_parent() as Hud)._see(p)
