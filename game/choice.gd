class_name Choice
extends RefCounted
## What the missiles and the guided bombs go for. Left alone, the sights take whatever lies nearest to the nose, as ever. But he can pick
## (the "next" button): what he points at, pressed again the next one after that, and so on through all he can see. What he has picked stays
## picked, also behind his back, until it is gone, he picks another, or holds the button.
##
## Looking closely (the binoculars, the bomb sight, the zoom) he can pick anything there is: a single house of the town, or a place on the
## ground. Those become a `spot`: a Foe nobody else knows of, so that a missile or a bomb can steer for it like for any other.

const LOCK := 1900.0              # so near it has to be for a missile

var g: Game
var looked := false               # he holds the look button for the one he has picked
var who: Foe                      # what he has picked (null: nothing, the sights choose)
var spot: Foe                     # ... if that is a house or a place on the ground
var house: Town.Block
var ready := false                # a missile could be locked on to the mark right now
var been: Array[int] = []         # whom he has been through since he began pressing
var since := 99.0
var held := 0.0
var aimed := Vector3.FORWARD


func _init(game: Game) -> void:
	g = game


# ---------------------------------------------------------------- picking

## Looking closely: then it is what lies under the cross that counts, and nothing else.
func close_up() -> bool:
	return g.spy.on or g.scoped() > 0.5 or g.aim.zoom > 0.5


## So far away over the ground he can pick something. The higher, the further: from 14 km up a bomb flies 17 km ahead before it is down.
func far() -> float:
	return 11000.0 + maxf(g.player.position.y, 0.0) * 0.9


## Where he points, from the camera: the middle of the glass, the circle (AIM), or the nose.
func way() -> Vector3:
	if g.spy.on or g.scoped() > 0.5 or (g.pad.head as Vector2).length() > 0.25:
		return -g.cam.global_basis.z
	if g.aim.on():
		return g.aim.dir()
	return (g.player.position + g.kit.nose() * 900.0 - g.cam.position).normalized()


func can(f: Foe) -> bool:
	return f.side == 1 and f.alive() and not f.shut and f.kind != "boss" and (g.arm == "bomb" or not f.t.has("flat") or g.kit.cuts_runways())


## AIM, from outside: the look button shows him whom he has picked, until he moves the stick or the mouse: then he looks round himself, as ever.
func shown() -> bool:
	return Snd.aims() and is_instance_valid(who) and g.pad.look and g.looks_free < 0.12 and g.state == "fly" and not g.player.wheels and not g.strike.watching and g.seats.at == "pilot" and not g.spy.on


## With a target picked the look button is for looking at it, so it can't skip anything as well; nor when that target has just gone and he still holds it.
func takes_look() -> bool:
	return looked or is_instance_valid(who) and not g.player.wheels and g.seats.at == "pilot" and g.view in ["chase", "cockpit"]


## Both of us in the picture.
func rig() -> Array:
	var p := g.player.position
	var there := (middle(who) - p).normalized()
	var from := p - there * 46.0 + Vector3.UP * 14.0
	return [from, Basis.looking_at(middle(who) - from, Vector3.UP if absf(there.y) < 0.95 else Vector3.BACK), 62.0]


static func middle(f: Foe) -> Vector3:
	return f.position + (Vector3.UP * f.box.size.y * 0.35 if f.kind in ["sea", "site"] else Vector3.ZERO)


func press() -> void:
	var to := way()
	var sharp := close_up()
	if since > 3.0 or aimed.angle_to(to) > deg_to_rad(g.cam.fov) * 0.12:
		been.clear()
	var first := been.is_empty()
	since = 0.0
	aimed = to
	var half := deg_to_rad(g.cam.fov) * 0.5
	var best := _next(to, half, sharp, first)
	if best == null and sharp:
		if who and first == false:                    # pressed again on the same thing: let it go
			release()
			return
		if _mark_the_spot(to):
			been.append(spot.get_instance_id())
			return
	if best == null and not first:                    # once round
		been.clear()
		best = _next(to, half, sharp, true)
	if best == null and not _mark_house(to):
		Snd.play("empty", -9.0)
		return
	if best:
		been.append(best.get_instance_id())
		take(best)


## The one nearest to where he points that he has not been through yet. first: he has only just begun: what the sights have found by
## themselves he wants to get away from, unless he points right at it.
func _next(to: Vector3, half: float, sharp: bool, first: bool) -> Foe:
	var best: Foe = null
	var least := half * 0.16 if sharp else 9.0
	var eye := g.cam.position
	for f in g.foes:
		if not can(f) or been.has(f.get_instance_id()) or (first and f == who):
			continue
		var at := middle(f)
		var off := eye.distance_to(at)
		if Vector2(at.x - eye.x, at.z - eye.z).length() > far() or not g.cam.is_position_in_frustum(at):
			continue
		var a := maxf(to.angle_to(at - eye) - atan(f.box.size.length() * 0.35 / maxf(off, 1.0)), 0.0)
		if first and f == g.mark and who == null and a > half * 0.10:
			continue
		a += off * 0.000004                           # (of two in a line the nearer one)
		if a < least:
			least = a
			best = f
	return best


func take(f: Foe) -> void:
	if f != spot:
		spot = null
		house = null
	who = f
	g.mark = f
	g.lock = 0.0
	Snd.play("tick", -7.0, 1.15)
	_say("TARGET: %s" % f.t.title, Color.WHITE)


## Back to what the sights find by themselves.
func release(aloud := true) -> void:
	who = null
	spot = null
	house = null
	g.mark = null
	g.lock = 0.0
	if aloud:
		Snd.play("tick", -7.0, 0.8)
		_say("TARGET: THE NEAREST", Pix.DIM)


var line: Variant = null          # what was last said about it: one line, however often he presses


func _say(t: String, col: Color) -> void:
	if line != null:
		g.feed.erase(line)
	g.say_feed(t, col)
	line = g.feed.back()


# ---------------------------------------------------------------- houses, and places on the ground

## What the line of sight meets: [the building or null, where], or nothing (the sky, or too far away).
func _under(to: Vector3) -> Array:
	var eye := g.cam.position
	var reach := far() + eye.y * 0.6
	var end := eye + to * reach
	var last := eye
	var ground := false
	for i in range(1, 276):
		var q := eye + to * reach * i / 275.0
		if q.y < World.floor_y(q.x, q.z):
			for k in 7:                               # closer and closer
				var m := last.lerp(q, 0.5)
				if m.y < World.floor_y(m.x, m.z):
					q = m
				else:
					last = m
			end = q
			ground = true
			break
		last = q
	var hit := g.town.struck(eye, end)
	if not hit.is_empty() and not (hit[0] as Town.Block).kind == "c_trees":
		return hit
	return [null, end] if ground else []


func _mark_house(to: Vector3) -> bool:
	var it := _under(to)
	if it.is_empty() or it[0] == null or (it[0] as Town.Block).ours:
		return false
	_new_spot(it[0], it[1])
	return true


func _mark_the_spot(to: Vector3) -> bool:
	var it := _under(to)
	if it.is_empty() or (it[0] != null and (it[0] as Town.Block).ours):
		return false
	_new_spot(it[0], it[1])
	return true


## (Always a new one: a bomb already on its way keeps the one it was let go for.)
func _new_spot(q: Town.Block, at: Vector3) -> void:
	var f := Foe.new()
	f.type = "spot"
	f.kind = "site"
	var title := "MARKED PLACE"
	var size := Vector3(14, 6, 14)
	if q:
		title = q.k.title if str(q.k.title) != "" else title
		size = Vector3(q.half.x * 2.0, q.top, q.half.y * 2.0)
		at = Vector3(q.at.x, q.at.y, q.at.z)
	f.t = {"title": title, "armor": 1.0, "pts": 0, "size": 1.0}
	f.box = AABB(Vector3(-size.x * 0.5, 0, -size.z * 0.5), size)
	f.foot = f.box
	g.add_child(f)
	f.position = at
	spot = f
	house = q
	take(f)


# ---------------------------------------------------------------- every frame

func tick(dt: float) -> void:
	since += dt
	looked = g.pad.look and not g.strike.watching and takes_look()
	if g.seats.at == "pilot" and g.state == "fly" and not g.strike.watching:
		if g.pad.next:
			g.pad.next = false
			held = 0.0
			press()
		if g.pad.next_held:
			held += dt
			if held > 0.55 and held - dt <= 0.55 and who:
				release()
	if who == null:
		return
	if not is_instance_valid(who) or not who.alive() or (house and house.hp <= 0.0) or Vector2(who.position.x - g.player.position.x, who.position.z - g.player.position.z).length() > far() + 5000.0:
		release(false)


## Which target the missiles are being locked on to, and how far along that is.
func locks(dt: float) -> void:
	tick(dt)
	var nose := g.sight_dir()
	var wide := 0.955 if g.view != "top" else 0.80
	if g.player.rotor and g.seats.at == "pilot" and not g.aim.on():      # (no circle, and what it hunts lies far below its nose)
		wide = minf(wide, 0.88)
	wide = minf(wide, g.kit.lock_wide)
	var at_launcher := g.beach.post.gun != null and g.beach.post.gun.type == "sam"      # (its missiles are for planes)
	var reach := LOCK * (lerpf(1.0, g.veil.murk, 0.5) if not g.veil.dark else 1.0)      # (in fog and storm a missile has to be nearer, too)
	var by_himself: bool = who != null and g.seats.at == "pilot"
	var ok := func(f: Foe) -> bool:
		if not is_instance_valid(f) or f.side == 0 or not f.alive() or f.shut or f.kind == "boss" or f.t.has("flat") and not (g.kit.cuts_runways() and f.meant(g.goal_of)) or not g.kit.hunts(f):
			return false
		if at_launcher and not f.kind in ["air", "path", "drone"]:
			return false
		var to := f.position - g.player.position
		return to.length() < reach * g.kit.lock_reach(f) and (nose.dot(to.normalized()) > wide or by_himself and f == who and g.kit.lock_round)
	var choose := g.pad.next as bool                  # (a gunner: the next one near his sight)
	if by_himself:
		if g.mark != who:
			g.mark = who
			g.lock = 0.0
	elif choose or not ok.call(g.mark) or (g.seats.dome() and fmod(g.clock, 0.5) < dt):      # (the tail gunner's mark is whoever is nearest his sight)
		var best: Foe = null
		var far := 1e9
		for f in g.foes:
			if ok.call(f) and not (choose and f == g.mark):
				var to := f.position - g.player.position
				var d := (1.0 - nose.dot(to.normalized())) * 9000.0 + to.length() * 0.4
				if d < far:
					far = d
					best = f
		if best or not choose:
			if best != g.mark:
				g.lock = 0.0
			g.mark = best
			if choose and best:
				Snd.play("tick", -8.0)
	ready = g.mark != null and ok.call(g.mark)
	if ready:
		var was := g.lock
		g.lock = minf(g.lock + dt / 0.7, 1.0)
		if was < 1.0 and g.lock >= 1.0:
			Snd.play("locked", -9.0)
	else:
		g.lock = 0.0


## The one a guided bomb has to go for, if he has picked something on the ground.
func for_bombs() -> Foe:
	return who if who != null and is_instance_valid(who) and who.kind in Foe.GROUND else null
