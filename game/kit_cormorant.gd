extends FishKit
## CORMORANT: six guns that lay a wide, dense stream, an engine whose torque pulls it to the left as long as it is slow, one torpedo (fish_kit.gd), and runways of ours that
## are in pieces: it needs so little of one that they are home to it like whole ones.

const ROLLS := 0.105              # what the torque does with the throttle wide open and hardly any speed: rolling, it turns the nose so fast (rad/s) ...
const LEANS := 0.13               # ... and in the air it leans the plane so fast; with nobody helping faster still
const FREE := Vector2(26.0, 74.0) # from this speed on (m/s) the tail gets hold of it, and from that one nothing is left of it
const GUNS := Vector3(5.70, -1.15, -5.0)      # the inner pair; the next ones GAP further out
const GAP := 0.67
const MEETS := 420.0              # the streams cross so far ahead
const HOLES := [Vector2(-13, -150), Vector2(9, -96), Vector2(-5, -40), Vector2(14, 22), Vector2(-11, 74), Vector2(6, 132)]      # the middle of a bombed runway: 300 m are left at each end
const HOLE := 8.5

var pair := 0
var holes: Array[Vector3] = []
var craters: Array[Node3D] = []
var strip_was := Vector3.INF      # the runway that has been looked at last
var bump_t := 0.0


## The nearest runway is in pieces? Then it starts from that one, not from the air.
func mission(data: Dictionary) -> Dictionary:
	if not data.has("ruined"):
		return data
	var out := data.duplicate()
	out["isle"] = (data.isle as Dictionary).duplicate()
	out.isle["others"] = (data.isle.others as Array).filter(func(q: Array) -> bool: return q[0] != data.ruined)
	if data.home != data.ruined and not data.isle.nowhere:
		out.isle.others.append([data.home, Isles.OURS, true])
	out.isle["nowhere"] = false
	out["home"] = data.ruined
	out["start"] = "runway"
	return out


func any_strip() -> bool:
	return true


func tips() -> Array:
	return [["kit_cormorant_fish", 5.0, "%s: TORPEDO IN HAND.  LOW AND SLOW, THEN AGAIN" % Main.key("rocket")],
		["kit_cormorant_torque", 1e9, "THE ENGINE PULLS TO THE LEFT.  HOLD IT STRAIGHT"], ["kit_cormorant_holes", 1e9, "THEY HAVE BOMBED IT.  ROUND THE HOLES, OR STOP BEFORE THEM"]]


# ---------------------------------------------------------------- the engine

## How hard it pulls now: 0 .. 1.
func torque() -> float:
	if Snd.easy() or g.strike.watching:
		return 0.0
	return smoothstep(0.30, 1.0, g.player.thrust) * (1.0 - smoothstep(FREE.x, FREE.y, g.player.speed))


func flies(dt: float) -> bool:
	var p := g.player
	var k := torque()
	if k > 0.0:
		var yaw := ROLLS * k * clampf(p.speed / 7.0, 0.0, 1.0) if p.wheels else 0.035 * k
		var roll := 0.0 if p.wheels else LEANS * k * (1.4 if p.bare else 1.0)
		p.att = (p.att * Basis(Vector3.UP, yaw * dt) * Basis(Vector3.BACK, roll * dt)).orthonormalized()
		if p.wheels and k > 0.4:
			_tip("kit_cormorant_torque")
	return false


# ---------------------------------------------------------------- six guns

## Two at a time, one on each side, from the inside outwards and from the start again. They are set to cross ahead of it.
func trigger(_dt: float) -> bool:
	if g.pad.swap or g.pad.swap_back:                 # (his other hand is at the switch)
		return false
	if g.pad.rocket and g.arm == "missile":
		return release()
	if g.jammed or g.gun_t > 0.0:
		return true
	var gun: Dictionary = g.plane.gun
	g.gun_t = maxf(g.gun_t, -0.02) + float(gun.gap)      # (what a picture came too late is not lost: a dense stream)
	g.heat += float(gun.heat)
	if g.heat >= 1.0:
		g.heat = 1.0
		g.jammed = true
		Snd.play("jam", -4.0)
	pair = (pair + 1) % 3
	var p := g.player
	var b := p.body.global_basis.orthonormalized()
	var to := p.position + g._assist() * MEETS
	for side: float in [-1.0, 1.0]:
		g.fired += 1
		var s := Shot.new()
		s.pos = p.position + b * Vector3((GUNS.x + GAP * pair) * side, GUNS.y + 0.2 * pair, GUNS.z)
		s.vel = ((to - s.pos).normalized() + Fx.anywhere() * 0.005).normalized() * Stage.GUN_FAST + p.vel
		s.life = 1.05
		s.dmg = float(gun.dmg) * 0.5
		s.fat = 0.42
		g.shots.append(s)
		g.fx.puff(s.pos + b * Vector3(0, 0, -1.5) + p.vel * 0.016, p.vel, 1.1, 1.7, 0.05, Color(1.0, 0.86, 0.4), 5, 0.0, 0.01)
	g.veil.noise()
	Snd.play("gun", -8.0, randf_range(0.80, 0.90))
	g.shake = maxf(g.shake, 0.14)
	return true


# ---------------------------------------------------------------- runways in pieces

func tick(dt: float) -> void:
	super.tick(dt)
	if g.field != strip_was:
		strip_was = g.field
		_look_at_the_strip()
	if holes.is_empty() or not g.player.wheels:
		return
	bump_t -= dt
	if g.on_strip(g.player.position):
		_tip("kit_cormorant_holes")
	for q in holes:
		if bump_t <= 0.0 and g.player.speed > 9.0 and Vector2(q.x - g.player.position.x, q.z - g.player.position.z).length() < HOLE:
			bump_t = 1.0
			g.player.speed *= 0.80
			g.hit_me(float(g.plane.hull) * 0.10, q, true, "a hole in the runway")
			g.say_feed("A HOLE IN THE RUNWAY", Pix.RED)


## Has the runway that is home now been bombed? (Where we have cut one ourselves, its ruins lie there already.)
func broken() -> bool:
	if not g.data.has("isle"):
		return false
	for q: Array in g.data.isle.others:
		if q[0] == g.home_at:
			return not q[2]
	if g.home_at == g.data.get("ruined", ""):
		return true
	return g.home_at == g.data.near and not g.data.isle.plan in ["blind", "cut", "low", "raid"] and g.beach.runway_gone()


func _look_at_the_strip() -> void:
	for n in craters:
		n.queue_free()
	craters.clear()
	holes.clear()
	if not broken():
		return
	for q: Vector2 in HOLES:
		var at := g.field + Vector3(q.x, 0.86, q.y)
		var m := Models.make("crater", 0.62, 0.0)
		add_child(m)
		m.position = at
		m.rotation.y = q.x
		craters.append(m)
		holes.append(at)
