extends Kit
## KITE, the dive bomber. With its brakes out it goes nearly straight down at a speed it can bear, and a bomb let go in a steep dive falls where the nose points.
## The siren on its legs howls meanwhile, and the crews of the guns below go into cover for some seconds. After the drop it pulls out by itself, clear of
## the ground if that can be done at all, and gives the stick back when it is level, or as soon as he takes hold of it. Its wheels never come up.

const STEEP := 0.72               # so much of its speed goes down (its sine): from here on it is a dive
const NOSE := Vector2(0.84, 0.93) # ... and between these two the ring moves from where a bomb would fall by itself on to where the nose points
const STEADY := 124.0             # m/s: so fast it dives with its brakes out
const HEAVY := 2.4                # the big bomb is so much stronger than the four small ones: a destroyer, a bridge or a bunker needs one, no more
const EARS := 0.62                # the crews hear it within this cone below it (its half, in radians),
const FAR := 1500.0               # ... and so far away
const COVER := 6.5                # seconds they stay down,
const BRAVE := 20.0               # ... and so long after that nothing frightens them
const HOWLS := Vector2(42.0, 105.0) # m/s: from here on one hears it, and here it is as loud as it gets
const BEARS := 5.4                # the pull that brings it out, in G
const CLIMBS := 0.16              # ... until it goes up a little
const CREWS: Array[String] = ["flak", "roof_gun", "gun_truck", "coast", "gunboat", "destroyer", "cruiser", "dock", "lander_x", "freighter_x", "behemoth", "stinger"]      # (robots, launchers and bombers have nobody who could be afraid)

var howl := 0.0                   # the siren: 0 .. 1
var ear_t := 0.0
var brave := {}                   # a gun -> until when its crew stays where it is
var hidden := 0                   # guns that are silent right now
var pulls := false                # it is pulling out by itself
var pull_t := 0.0
var way := Vector3.FORWARD        # over that ground
var look_t := 0.0
var hard := BEARS
var held := Vector2.ZERO          # what his hands were doing when it began: the stick,
var held_aim := Vector2.ZERO      # ... and the circle's
var grip_t := 0.0
var mouse_s := 0.0
var brake_held := false           # the button is still down from the dive
var drop_t := 99.0
var by_nose := false              # it is so steep that the ring lies where the nose points


func _ready() -> void:
	fresh()


## It carries no missiles: the big bomb is in his hand from the start.
func fresh() -> void:
	g.arm = "bomb"
	g.kind = "deep"
	pulls = false
	brake_held = false
	drop_t = 99.0
	howl = 0.0


## 1 = straight down.
func _down() -> float:
	return -g.player.vel.y / maxf(g.player.speed, 1.0)


func dives() -> bool:
	return _down() > STEEP and not g.player.wheels and g.player.speed > 45.0


# ---------------------------------------------------------------- flying

func flies(dt: float) -> bool:
	var p := g.player
	p.slow = 62.0
	p.gear_out = p.wheels or p.air_t < 6.0 or _comes_home()
	_brakes()
	drop_t += dt
	if pulls:
		_pull_out(dt)
	elif brake_held:                                  # (what he still holds from the dive would stop it in the air)
		brake_held = g.pad.brake or g.pad.less > 0.3
		p.brake = p.brake and not brake_held
		if brake_held and p.by_lever:                 # (on a pad that button is less engine, too)
			p.lever = 1.0
	return false


## Its wheels are always down, so nobody can see by them that he wants to land: near the runway, low, towards it and without asking for more engine, he does.
func _comes_home() -> bool:
	var p := g.player.position
	var side := signf(p.z - g.field.z)
	return g.landing or absf(p.z - g.field.z) < 4500.0 and absf(p.x - g.field.x) < 700.0 and p.y < g.field.y + 340.0 and g.player.ahead().z * side < -0.7 and absf(g.player.vel.y + 8.0) < 12.0 and g.pad.more <= 0.0


## The brakes open just as far as it takes to hold that speed: steady, whatever the engine does. In level flight they are brakes like all others.
func _brakes() -> void:
	var p := g.player
	var down := _down()
	var air := 0.6125 * Craft.air(p.position.y) * p.speed * p.speed
	var takes := Craft.G * down + p.thrust * p.burn * p.breath(Craft.air(p.position.y)) + (p.speed - STEADY) * 0.9
	p.brakes = lerpf(7.0, clampf(takes / maxf(air * p.cd0, 0.1), 1.0, 9.0), smoothstep(0.50, STEEP, down))


## The nose comes up over the best ground there is; nothing he is still holding counts, until he takes hold anew.
func _pull_out(dt: float) -> void:
	var p := g.player
	pull_t += dt
	look_t -= dt
	if look_t <= 0.0:
		look_t = 0.2
		_find_a_way()
	p.auto = true
	p.guided = false
	p.brake = false
	p.effort = hard / p.gmax
	p.push = 1.0
	if p.by_lever:
		p.lever = 1.0
	p.want = _towards(way)
	if g.aim.on():                                    # the circle comes along on the nose: it must not call it back down
		g.aim.look_at_dir(-p.att.z)
	if _takes_hold(dt):
		_yours("YOU HAVE IT")
	elif pull_t > 0.6 and _down() < -0.03 and _room(way, BEARS, 3.0) > 25.0:
		_yours("LEVEL.  YOU HAVE IT")
	elif pull_t > 14.0:
		_yours("YOU HAVE IT")


## Which way to pull, as the autopilot wants to hear it: straight round to there, whatever way it lies in the air, and gently at the end.
func _towards(to: Vector3) -> Vector2:
	var p := g.player
	var dir := p.vel.normalized()
	var end := (to + Vector3.UP * CLIMBS).normalized()
	var axis := dir.cross(end)
	if axis.length() < 0.001:
		return Vector2.ZERO
	var lift := axis.normalized().cross(dir) * clampf(dir.angle_to(end) * 3.0, 0.0, 1.0)
	return Vector2(lift.dot(p.frame.x), lift.dot(p.frame.y)).limit_length(1.0)


func _begin() -> void:
	pulls = true
	pull_t = 0.0
	look_t = 0.0
	held = g.pad.steer
	held_aim = g.pad.aim
	grip_t = 0.0
	mouse_s = 0.0
	brake_held = true
	var p := g.player
	way = Vector3(p.vel.x, 0, p.vel.z)
	if way.length() < 24.0 and not g.aim.on() or way.length() < 1.0:      # (nearly straight down there is no ahead: then the way its back points, without rolling first)
		var top := p.att.y if not Snd.easy() else p.frame.y
		way = Vector3(top.x, 0, top.z)
	way = way.normalized() if way.length() > 0.05 else Vector3.FORWARD
	g.used["kit_kite_out"] = true
	Snd.play("creak", -9.0, 1.15)


func _yours(what: String) -> void:
	pulls = false
	g.seats.let_go()                                  # (whoever flies on while he shoots or watches the bomb keeps this height and this way)
	g.strike.high = maxf(g.strike.high, g.player.position.y)
	Snd.play("tick", -7.0, 1.1)
	g.hands.say(what, Pix.GREEN)
	if int(g.load_now.get(g.kind, 0)) <= 0 and g.bombs > 0:      # the big one is gone: the small ones are next, and no dive is wasted on finding that out
		g.next_arm(1)


## Has he taken the stick again? What he was holding when he let go of the bomb is not it.
func _takes_hold(dt: float) -> bool:
	if g.strike.watching or g.seats.gunning():
		return false
	var s: Vector2 = g.pad.steer
	if s.length() < 0.2:
		held = Vector2.ZERO
	var firm := s.length() > 0.6 and s.distance_to(held) > 0.6
	if g.aim.on():
		var a: Vector2 = g.pad.aim
		if a.length() < 0.2:
			held_aim = Vector2.ZERO
		firm = firm or a.length() > 0.55 and a.distance_to(held_aim) > 0.5
		mouse_s = mouse_s * exp(-3.0 * dt) + (g.pad.aim_mouse as Vector2).length() if pull_t > 0.25 else 0.0      # (a hand that was aiming a moment ago is still moving)
		firm = firm or mouse_s > 0.22
	grip_t = grip_t + dt if firm else 0.0
	return grip_t > 0.12 and pull_t > 0.25


## The least air under it on the way out over there (to: level, where to), pulled with so many G. secs: how far it looks.
func _room(to: Vector3, pull: float, secs := 7.0) -> float:
	var p := g.player
	var v := maxf(p.speed, 40.0)
	var dir := p.vel.normalized()
	var at := p.position
	var end := (to + Vector3.UP * CLIMBS).normalized()
	var axis := dir.cross(end)
	if axis.length() < 0.001:
		axis = to.cross(Vector3.UP)
	axis = axis.normalized()
	var lift := axis.cross(dir)                       # which way it has to pull, and how long it takes to roll there
	var late := p.att.y.angle_to(lift) / maxf(p.roll_rate * 0.8, 0.5) + 0.12
	var least := 1e9
	var t := 0.0
	const DT := 0.15
	while t < secs:
		var left := dir.angle_to(end)
		if t > late and left > 0.01:
			var turn := (pull - 0.6 * maxf(dir.y + 1.0, 0.0)) * Craft.G / v
			dir = dir.rotated(axis, minf(turn * DT, left)).normalized()
		at += dir * v * DT
		t += DT
		least = minf(least, at.y - p.leg - g.solid(at.x, at.z))
		if least < -60.0:
			break
	return least


## Straight on if there is room. Otherwise wherever there is most of it; and if that is little, with all the wing can give.
func _find_a_way() -> void:
	var best := way
	var most := _room(way, BEARS)
	hard = BEARS
	if most < 45.0:
		for k in [BEARS, g.player.gmax * 1.02]:
			hard = k
			most = _room(best, k)
			var worth := minf(most, 70.0)
			for i in range(1, 8):
				for side: float in [-1.0, 1.0]:
					var to := way.rotated(Vector3.UP, side * i * PI / 8.0)
					var air := _room(to, k)
					var w := minf(air, 70.0) - i * 2.0
					if w > worth:
						worth = w
						most = air
						best = to
			if most > 22.0:
				break
	way = best


# ---------------------------------------------------------------- the bomb

## In a steep dive the ring lies where the nose points.
func falls(at: Array) -> Array:
	var p := g.player
	var k := smoothstep(NOSE.x, NOSE.y, _down())
	by_nose = k > 0.5 and not p.wheels
	if k <= 0.0 or p.wheels or float(at[1]) > 60.0:
		return at
	var from := p.position
	var dir := (-p.att.z).slerp(p.vel.normalized(), 0.35).normalized()      # (the nose trembles a little: the path is calmer)
	var end := from
	var step := 14.0
	for i in 300:
		var q := end + dir * step
		if q.y < World.solid_y(q.x, q.z):
			for n in 5:
				var mid := end.lerp(q, 0.5)
				if mid.y < World.solid_y(mid.x, mid.z):
					q = mid
				else:
					end = mid
			break
		end = q
	var to := (at[0] as Vector3).lerp(end, k)
	to.y = World.floor_y(to.x, to.z)
	return [to, at[1]]


## It goes exactly there: the fork that swings it clear of the propeller gives it the little push that takes.
func dropped(b: Bomb) -> void:
	if b.kind == "deep":
		b.blast *= HEAVY
	if not dives():
		return
	drop_t = 0.0
	g.used["kit_kite_drop"] = true
	if by_nose and not g.drop_at.is_empty():
		for i in 3:
			var end := Bomb.aim(b.position, b.vel)
			var off: Vector3 = (g.drop_at[0] as Vector3) - (end[0] as Vector3)
			off.y = 0.0
			b.vel += (off / maxf(float(end[1]), 0.5)).limit_length(14.0)


# ---------------------------------------------------------------- the siren

func tick(dt: float) -> void:
	var p := g.player
	var to := 0.0
	if not p.wheels and not pulls:
		to = smoothstep(0.62, 0.86, _down()) * smoothstep(HOWLS.x, HOWLS.y, p.speed)
	howl = move_toward(howl, to, dt * (1.3 if to > howl else 2.2))
	if p.brake and dives():
		g.used["kit_kite_dive"] = true
	if drop_t < 90.0 and dives() and (not g.pad.release or g.pull_up or int(g.load_now.get(g.kind, 0)) <= 0 and drop_t > 0.4):
		_begin()                                      # (he may hold the button for a row of small ones: with the last of them it pulls)
		drop_t = 99.0
	ear_t -= dt
	if ear_t <= 0.0:
		ear_t = 0.2
		_frighten()


## Whoever stands at a gun below it, and hears it coming.
func _frighten() -> void:
	hidden = 0
	var p := g.player
	for f in g.foes:
		if f.ducks > 0.0:
			hidden += 1
		if howl < 0.4 or f.side == 0 or not f.alive() or f.shut or f.ducks > 0.0 or not f.type in CREWS:
			continue
		var to := f.position - p.position
		var id := f.get_instance_id()
		if to.length() > FAR or to.angle_to(Vector3.DOWN) > EARS or float(brave.get(id, -1.0)) > g.clock:
			continue
		f.ducks = COVER * randf_range(0.9, 1.15)
		brave[id] = g.clock + f.ducks + BRAVE
		hidden += 1


func sounds(_dt: float) -> void:
	var near: bool = g.player.visible and g.state == "fly"
	Snd.loop("siren", -4.0 + 4.0 * howl if near and howl > 0.02 else -60.0, 0.52 + 0.45 * howl + 0.20 * clampf(g.player.speed / STEADY, 0.0, 1.2) * howl)


## Whoever comes from below, or from the front, his gunner can't reach.
func covers(to: Vector3) -> bool:
	return Crew.in_arc("rear", Crew.angles(g.player, to))


# ---------------------------------------------------------------- what he sees of it

func tips() -> Array:
	return [["kit_kite_dive", 4.0, "NOSE STRAIGHT DOWN, HOLD %s: IT DIVES STEADILY" % Main.key("brake")],
		["kit_kite_drop", 16.0, "THE BOMB FALLS WHERE THE NOSE POINTS.  %s" % Main.key("rocket")],
		["kit_kite_out", 28.0, "AFTER THE DROP IT PULLS OUT BY ITSELF"]]


## Would this one hit something of theirs? A ship has sailed on by the time it is down.
func _would_hit() -> bool:
	if int(g.load_now.get(g.kind, 0)) <= 0:
		return false
	var secs := float(g.drop_at[1])
	return g.foes.any(func(f: Foe) -> bool: return f.side == 1 and f.alive() and f.kind in Foe.GROUND and f.gap_to((g.drop_at[0] as Vector3) - f.vel * secs) < (4.0 if g.kind == "deep" else 14.0))


func draw(c: Control, w: float, h: float) -> void:
	var hud := c.get_parent() as Hud
	if hidden > 0:
		for f in g.foes:
			if f.ducks > 0.0 and f.alive():
				var q := hud._see(f.position + Vector3.UP * minf(f.box.size.y * 0.5, 12.0))
				if q.z > 0.0:                         # a lid on it
					var at := Vector2(q.x, q.y - 9.0).round()
					for i in 4:
						c.draw_rect(Rect2(at.x - i, at.y - 4 + i, i * 2 + 1, 1), Pix.GREEN)
					c.draw_rect(Rect2(at.x - 5, at.y, 11, 1), Pix.GREEN)
	if pulls:
		Pix.text(c, Vector2(w * 0.5, h * 0.27), "PULLING OUT", Pix.PAPER, 1, 1)
	elif hidden > 0:
		Pix.text(c, Vector2(w * 0.5, h * 0.27), "%d GUN%s IN COVER" % [hidden, "" if hidden == 1 else "S"], Pix.GREEN, 1, 1)
	if g.arm != "bomb" or g.drop_at.is_empty() or not dives() or pulls:
		return
	var spot := hud._see(g.drop_at[0])
	if spot.z > 0.0 and g.view != "top":              # four marks round the ring, wide enough for the circle of AIM: red = that would hit
		var col := Pix.RED if _would_hit() else Pix.GOLD
		for i in 4:
			var out := Vector2.from_angle(i * PI * 0.5)
			Pix.line(c, Vector2(spot.x, spot.y) + out * 17.0, Vector2(spot.x, spot.y) + out * 23.0, col)
	for f in g.foes:                                  # where a ship will be when the bomb is down: there the ring belongs
		if f.side == 1 and f.alive() and f.kind in ["sea", "bot"] and f.vel.length() > 2.0 and f.position.distance_to(g.player.position) < 2500.0:
			var q := hud._see(f.position + f.vel * float(g.drop_at[1]))
			if q.z > 0.0:
				hud._ring(c, Vector2(q.x, q.y), 4.0, Pix.GOLD)
