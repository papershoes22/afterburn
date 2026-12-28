extends RefCounted
## The test pilot in the small shuttle (kit_x37b.gd): lets go, opens and shuts the bay, flies up to their satellite, brakes when the mark is on Haven, keeps the
## dot in the ring and follows the gates. TRIDENT and the last straight way in are bot.gd's own (_trident, _glide_in).
## --miss 900: he lights the engine so many km too late (or, with a minus, too early). --lazy: on the way down he does nothing.
## --clumsy: there he looks at the ring only every 0.9 s, and never quite gets it.
## --at orbit, meet, turn, fire or glide: the mission begins there.

var b: RefCounted                 # bot.gd
var jumped := false
var slow_t := 0.0
var slow := Vector2.ZERO
var log_t := 0.0


func _init(bot: RefCounted) -> void:
	b = bot


## Straight to that step of the story.
func _jump(g: Game) -> void:
	var k := g.kit
	jumped = true
	g.radio.clear()
	k._start_orbit()
	if b.o.at != "orbit":
		k.held = false
		k.stage.visible = false
		k.at = {"meet": 0.27, "turn": 0.575, "fire": 0.655, "glide": 1.0}[b.o.at]
	if b.o.at == "meet":
		k.open = true
	elif b.o.at == "glide":
		k._start_glide(true)
	k._on_to("off" if b.o.at == "orbit" else b.o.at)


func play(g: Game, dt: float) -> void:
	var k := g.kit
	var p := g.pad
	var me := g.player
	if b.o.has("log"):
		log_t += dt
		if log_t > 3.0:
			log_t = 0.0
			_tell(g)
	match String(k.act):
		"orbit", "brake": _up_there(g)
		"down":
			if b.o.has("lazy"):
				return
			var off: Vector2 = k.ring() - k.dot()
			if Snd.full():
				p.steer = Vector2(off.x * 3.0, off.y * 4.0).limit_length(1.0)
			else:
				p.steer = Vector2(clampf(k.ask.x / 66.0, -1.0, 1.0), clampf(off.y * 4.0, -1.0, 1.0))
			if b.o.has("clumsy"):
				slow_t -= dt
				if slow_t <= 0.0:
					slow_t = 0.9
					slow = (p.steer * randf_range(0.6, 1.3) + Vector2(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3))).limit_length(1.0)
				p.steer = slow
		"glide":
			if me.wheels:
				p.brake = true
				p.gear = me.speed > 40.0 and not me.para
				var on := -signf(me.ahead().z)
				p.steer = Vector2(clampf((g.field.x - me.position.x) * 0.05 * on - me.ahead().x * on * 2.0, -0.5, 0.5), 0)
			elif k.ahead_of >= k.path.size():
				b._glide_in(g)
			else:
				_follow(g)


func _up_there(g: Game) -> void:
	var k := g.kit
	var p := g.pad
	var s: Dictionary = g.steps[g.step_i] if g.step_i < g.steps.size() else {}
	match String(s.get("k", "")):
		"off", "drop": p.rocket = g.step_t > 2.0
		"open": p.trick = 1 if not k.open and g.step_t > 1.0 else 0
		"shut": p.trick = 1 if k.open and g.step_t > 1.0 else 0
		"until": p.roll = not k.quick and g.step_t > 1.0
		"look", "bring":
			var to: Vector3 = k.spy_at - k.off
			var on: Vector3 = to.normalized()
			var speed: float = k.drift.dot(on)
			var want := clampf((to.length() - 31.0) * 0.10, -3.0, 20.0)
			p.more = clampf((want - speed) * 0.8, 0.0, 1.0)
			p.less = clampf((speed - want) * 0.8, 0.0, 1.0)
			var r := on.cross(Vector3.UP).normalized()
			p.steer = Vector2(-k.drift.dot(r), -k.drift.dot(r.cross(on))).limit_length(1.0) * 0.6 if Snd.full() else Vector2.ZERO
			p.rocket = s.k == "bring" and k._by_it()
		"brake": p.release = k.miss() > float(b.o.get("miss", "0")) or k.burnt > 0.0


## From gate to gate: the nose where the next but one is, the air brake when it is too high or too fast for it.
func _follow(g: Game) -> void:
	var k := g.kit
	var me := g.player
	var to: Vector3 = k.path[mini(k.ahead_of + 1, k.path.size() - 1)] - me.position
	var flat := Vector3(to.x, 0, to.z)
	b._to(g, flat.normalized() + Vector3.UP * (clampf(to.y / maxf(flat.length(), 200.0), -0.9, 0.2) + me.aoa * 0.8), 2.5)
	g.pad.brake = k.over_path() > 400.0 or me.speed > 240.0 and me.position.y < 7000.0
	b._raw(g)


func _tell(g: Game) -> void:
	var k := g.kit
	var me := g.player
	match String(k.act):
		"orbit", "brake": print("AB  t%4d %-6s round %.3f x%4.1f doors %.1f sail %.1f  %s  burnt %.2f miss %6d  %s" % [int(g.clock), k.act, k.at, k.pace, me.doors, k.sail, "their satellite %4d m, %.1f m/s, %d pictures" % [int((k.spy_at - k.off).length()), k.drift.length(), k.pictures] if is_instance_valid(k.spy) else "", k.burnt, int(k.miss()), g.goal_text])
		"down": print("AB  t%4d down   v %4d h %5.1f km  haven %5d km off %5d  lean %4d ring %4d dev %5.1f ring %5.1f  course %5.2f beside %5.1f skin %4d hull %3d  up %5d" % [int(g.clock), int(k.v), me.position.y / 1000.0, int(k.to_go), int(k.too_far()), int(k.lean), int(k.ask.x), k.dev, k.ask.y, k.course, k.beside, int(k.skin), int(g.hull), int(me.vel.y)])
		"glide": print("AB  t%4d glide  %4d m/s ias %3d h %5d m, %6d m over the gates (%d of %d)  aoa %.2f nose %.2f gee %.1f  %5.1f km from Haven  up %4d brake %s" % [int(g.clock), int(me.speed), int(me.ias), int(me.position.y), int(k.over_path()), k.ahead_of, k.path.size(), me.aoa, me.ahead().y, me.gee,
			Vector2(me.position.x - g.field.x, me.position.z - g.field.z).length() / 1000.0, int(me.vel.y), me.brake])
