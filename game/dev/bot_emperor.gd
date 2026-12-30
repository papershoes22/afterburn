extends RefCounted
## The test pilot in the trench (EMPEROR, and DIPPER in the free dive): down where the mission wants him, round the bridges, the shock when something has him, needles at whatever comes, still beside LIMPET, and up again.
## He is no hero: --clumsy N makes his hand unsteady.

const NEEDS := {"trench": true, "dive": true}

var throttles := false
var b: RefCounted
var log_t := 0.0
var press_t := 0.0
var held_t := 0.0
var turned := false


func _init(bot: RefCounted) -> void:
	b = bot


func play(g: Game, dt: float) -> bool:
	if not NEEDS.has(g.data.get("id", "")) or not g.kit is Diver:
		return false
	var k := g.kit as Diver
	var me := g.player
	log_t -= dt
	press_t -= dt
	var o := me.position - Trench.here(me.position)
	var at := -me.position.y
	if b.o.has("log") and log_t <= 0.0:
		log_t = 3.0
		var near := ""
		for q in g.beasts.swims:
			if q.position.distance_to(me.position) < 400.0:
				near += " %s:%s %d m (%d)" % [q.type, q.act, int(q.position.distance_to(me.position)), int(q.hp)]
		print("AB  t%4d %s %d m, along %d, room %d, %d m/s | hull %d, jets %d | %s |%s | log %d" % [int(b.clock), "under" if k.under else "above", int(at), int(o.z), int(Trench.room(me.position)), int(me.speed), int(g.hull), g.jets, g.goal_text, near, Beasts.how_many()])
	g.pad.trick = 0
	g.pad.fire = false
	g.pad.look = false
	if not k.under:
		if g.data.id == "dive" and k.was_deep:        # home
			g.pad.look = true
			b._to(g, Vector3(me.ahead().x, 0.12, me.ahead().z), 1.4)
			b._hands(g)
			return true
		var to := (k.mark_at if k.mark_at.is_finite() else Trench.here(me.position)) - me.position
		var flat := Vector3(to.x, 0, to.z)
		if g.step_t < 0.0 or flat.length() > 700.0:
			b._to(g, flat.normalized() + Vector3.UP * clampf((330.0 - me.position.y) / 700.0, -0.3, 0.3), 1.6)
			b._hands(g)
			return true
		if press_t <= 0.0 and k.by_itself == 0:
			press_t = 3.0
			g.pad.trick = 1
		if k.by_itself == -1:
			g.pad.steer = Vector2.ZERO
			return true
		b._to(g, Vector3(me.ahead().x, 0.0, me.ahead().z), 1.4)
		b._hands(g)
		return true
	# ---- under water
	var up: bool = k.get("saved") == true or g.data.id == "dive" and (at > minf(k.crush, Trench.FLOOR) - 110.0 or turned)
	turned = up or turned
	var most := minf(k.crush, Trench.FLOOR - 60.0)
	var deep_to: float = k.deep_to if k.deep_to > 0.0 and not up else (0.0 if up else most)
	if g.data.id == "dive" and not up:
		deep_to = most
	var on := Trench.way_on(me.position, -80.0 if up else (80.0 if at < deep_to - 40.0 else 8.0))
	var lever := 1.1 if up or at < deep_to - 200.0 else 0.6
	var held: bool = k.gripped > 0.0
	var foe: Beast = null
	for q in g.beasts.swims:
		if q.act in ["strike", "hold", "reach", "after"] and q.position.distance_to(me.position) < 180.0:
			foe = q
	if held:
		held_t += dt
	else:
		held_t = 0.0
	if k.get("shock_t") != null and k.shock_t <= 0.0 and press_t <= 0.0 and (held and held_t > 1.2 or foe != null and foe.act == "strike" and foe.position.distance_to(me.position) < 58.0):
		press_t = 1.0
		g.pad.trick = 2
	elif held and k.get("shock_t") == null:           # DIPPER has none: shake it
		g.pad.steer = Vector2(1.0 if fmod(b.clock, 0.3) < 0.15 else -1.0, 0.0)
		return true
	if foe != null and foe.type in ["shark", "kraken"] and not up:
		on = (foe._nearest(me.position) - me.position).normalized()
		lever = 0.5
		g.pad.fire = true
		if press_t <= 0.0 and k.tubes >= 1.0 and foe.position.distance_to(me.position) > 60.0 and k.get("shock_t") != null:
			press_t = 2.5
			g.pad.rocket = true
	elif foe != null and foe.type == "angler":
		lever = 1.1
	if k.mark_at.is_finite() and k.mark_at.y < -100.0 and foe == null:
		var to := k.mark_at - me.position
		on = (on + to.normalized() * 1.6).normalized() if to.length() > 260.0 else to.normalized()
		lever = clampf((to.length() - 20.0) / 160.0, 0.0, 0.7)
	if g.data.id == "trench" and k.get("ping_t") != null and k.ping_t <= 0.0 and press_t <= 0.0 and fmod(b.clock, 9.0) < 0.1 and not "NO SONAR" in g.goal_text:
		press_t = 1.0
		g.pad.trick = 1
	_steer(g, on, lever)
	return true


func _steer(g: Game, on: Vector3, lever: float) -> void:
	var k := g.kit as Diver
	var a := wrapf(atan2(-on.x, -on.z) - k.yaw, -PI, PI) if Vector2(on.x, on.z).length() > 0.06 else 0.0
	var up := asin(clampf(on.y, -1.0, 1.0)) - k.pitch
	var shaky := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * float(b.o.get("clumsy", "0"))
	if Snd.aims():
		g.aim.look_at_dir((on + Vector3(shaky.x, shaky.y, 0)).normalized())
		g.pad.steer = Vector2.ZERO
	else:
		g.pad.steer = Vector2(clampf(-a * 2.2, -1, 1), clampf(up * 2.6, -1, 1)) + shaky
	g.player.lever = lever
	g.pad.boost = lever > 1.0
	g.player.push = 1.0 if lever > 1.0 else clampf((lever - 0.35) / 0.65, 0.0, 0.55)
