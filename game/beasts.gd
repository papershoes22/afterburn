class_name Beasts
extends Node3D
## LIFE UNDER WATER: who lives where, who is there just now, and THE LOG, in which everything he has found stands for good (Snd.opt.deep: what it is -> how deep it was).
## Nothing of it exists while nobody dives. In the trench everything has its depth (`_lay_out`, a little different every time); in any other sea shoals, kelp, now and then a ray or a whale come and go round him.

## what it is, what it is called, how deep it lives (what the log says while he hasn't found it), and one line about it.
const LOG: Array = [
	["shoal", "SILVER SHOAL", "0 TO 100 M", "Two hundred fish that turn as one. They part in front of you and close behind you."],
	["manta", "MANTA", "20 TO 150 M", "Seven meters across, and it flies better than most of us."],
	["whale", "HUMPBACK", "50 TO 200 M", "He sings, and somebody a thousand miles away sings back."],
	["jelly", "LAMP JELLIES", "250 TO 700 M", "A field of lamps where the daylight ends. Look, don't touch."],
	["shark", "MEGALODON", "500 TO 950 M", "Extinct for three million years. Nobody has told it."],
	["string", "STRING OF LIGHTS", "700 TO 2,000 M", "Longer than a football field, and one single animal. Or a thousand: ask it."],
	["angler", "LANTERN JAW", "1,400 M AND DEEPER", "A light in the dark is a friend. This one is a mouth."],
	["kraken", "KRAKEN", "2,700 TO 3,700 M", "Ten arms. It only lets go of what hurts."],
	["bones", "WHALE FALL", "ABOUT 3,900 M", "This is where the singers go. They feed a whole town for fifty years."],
	["serpent", "SILVER SERPENT", "5,300 TO 8,000 M", "The sailors were right. They only had the size wrong."],
	["isopod", "THE CLEANERS", "THE BOTTOM", "Lice as long as a bus. Polite, as long as you move."],
	["eye", "WHAT LOOKS BACK", "10,935 M", "It was here before the sea was."],
]
const SHOAL := preload("res://shoal.gdshader")
const COMES := 520.0              # so near something is there ...
const GOES := 800.0               # ... and so far away it isn't any more

var g: Game
var slots: Array[Dictionary] = []      # {what, at, d: how deep, n: who or what is there now, done}
var swims: Array[Beast] = []      # all who are there now
var laid := false
var asks_t := 0.0
var toast: Array = []             # what is just being announced (kit_diver.gd: draw): [the name, the line below, for how long already]
var found_now: Array[String] = [] # in this sortie
var kelp: MultiMeshInstance3D
var kelp_at := Vector3.INF
var reefs: Array[Dictionary] = [] # shoals in an ordinary sea
var visit_t := 20.0
var visitor: Beast
var smoke_t := 0.0
var stung_t := 0.0
var story := false                # the mission says who is there (kit_diver.gd: step), not chance
var eye: TheEye
var warmed := false
var eye_told := false             # it sleeps until the story wakes it


func _init(game: Game) -> void:
	g = game


## Somebody in this mission dives: every shader down there is drawn once now, as a speck, and every sound is read, or the picture would stand still when the first one comes.
func warm() -> void:
	if warmed:
		return
	warmed = true
	var specks: Array[Node3D] = []
	var list: Array[ShaderMaterial] = []
	specks.append(Beast.bent("fish", 1.0, 1.0, list, false))
	specks.append(Beast.bent("fish", 1.0, 1.0, list, true))
	for m in list.slice(2):
		var line := PackedVector3Array()
		var up := PackedVector3Array()
		for i in Beast.JOINTS:
			line.append(Vector3(0, 0, i * 0.04))
			up.append(Vector3.UP)
		m.set_shader_parameter("spine", line)
		m.set_shader_parameter("ups", up)
	for q: Array in [["fish", SHOAL, false], ["fish", Beast.SKIN, true]]:
		var i := _many(q[0], 1, q[1], q[2])
		i.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
		remove_child(i)
		specks.append(i)
	for i in specks.size():
		g.cam.add_child(specks[i])
		specks[i].position = Vector3(i * 0.06 - 0.1, -0.2, -6.0)
		specks[i].scale = Vector3.ONE * 0.02
		get_tree().create_timer(0.5).timeout.connect(specks[i].queue_free)
	if Snd.me and not Snd.deaf:
		for what: String in ["whale", "roar", "chomp", "zap", "needle", "heart", "deepone", "sonar", "creak", "deep", "screw", "ping"]:
			Snd.me._stream(what)


## Everything away: the mission is over.
func clear() -> void:
	for q in slots:
		_take(q)
	slots.clear()
	for b in swims.duplicate():
		_gone(b)
	swims.clear()
	for r in reefs:
		(r.n as Node3D).queue_free()
	reefs.clear()
	if kelp:
		kelp.visible = false
	kelp_at = Vector3.INF
	laid = false
	story = false
	eye = null
	eye_told = false


## Every moment, for a plane that swims (kit_diver.gd: always).
func tick(dt: float) -> void:
	var me := g.player.position
	var deep := g.kit.deep()
	if not deep and swims.is_empty() and reefs.is_empty():
		return
	if deep and not laid and Trench.over(me):
		_lay_out()
	if laid:
		for q in slots:
			_look_after(q, me)
	for b in swims.duplicate():
		if not is_instance_valid(b) or b.gone:
			swims.erase(b)
			continue
		if not b in g.foes and b.dying < 0.0:         # the harmless ones: nobody else thinks for them
			b.think(g, dt)
			b.show_foe(dt, g.fx.now)
		if b.type == "kraken" and b.visible and b.dying < 0.0:
			b.wave_arms(dt)
	_shallows(dt, me, deep and not Trench.over(me) or deep and me.y > -90.0)
	if eye:
		eye.tick(dt)
	if not toast.is_empty() and g.saying.is_empty():      # (it waits until nobody talks)
		toast[2] = float(toast[2]) + dt
		if float(toast[2]) > 3.4:
			toast = []
	if deep:
		_little_things(dt, me)
		asks_t -= dt
		if asks_t <= 0.0:
			asks_t = 0.25
			_seen()


# ---------------------------------------------------------------- the trench

## Who lives where this time.
func _lay_out() -> void:
	laid = true
	if story:
		return
	for i in 3:
		put("shoal", randf_range(24.0, 110.0), randf_range(-1700, 1700), randf_range(-0.6, 0.6))
	put("manta", randf_range(50.0, 130.0), randf_range(-900, 900), 0.0)
	put("whale", randf_range(110.0, 190.0), randf_range(-900, 900), 0.0)
	for i in 3:
		put("jelly", 260.0 + i * 190.0 + randf_range(-50, 50), randf_range(-1300, 1300), randf_range(-0.3, 0.3))
	put("shark", randf_range(560.0, 880.0), randf_range(-900, 900), 0.0)
	put("string", randf_range(1050.0, 1300.0), randf_range(-1000, 1000), 0.0)
	put("string", randf_range(1750.0, 2050.0), randf_range(-1000, 1000), 0.0)
	put("angler", randf_range(1500.0, 1700.0), randf_range(-900, 900), 0.4)
	put("angler", randf_range(2350.0, 2550.0), randf_range(-900, 900), -0.4)
	put("angler", randf_range(4700.0, 5100.0), randf_range(-900, 900), 0.4)
	put("kraken", randf_range(3050.0, 3450.0), randf_range(-700, 700), 0.0)
	put("serpent", randf_range(5900.0, 6500.0), randf_range(-900, 900), 0.0)
	put("string", randf_range(8300.0, 9200.0), randf_range(-1000, 1000), 0.0)
	things()


## What doesn't move: wrecks and bones on the ledges, and the bottom.
func things() -> void:
	for q: Array in [["freighter_x", 190.0, 700.0, 1.0], ["destroyer", 610.0, -600.0, -1.0], ["gunboat", 1290.0, 300.0, 1.0], ["viper", 420.0, 1150.0, -1.0], ["freighter", 2150.0, 200.0, -1.0], ["albatross", 2900.0, -900.0, 1.0], ["cruiser", 4400.0, 500.0, 1.0]]:
		slots.append({"what": "wreck", "d": q[1], "at": Vector3.ZERO, "z": q[2], "side": q[3], "part": q[0], "n": null, "done": false})
	slots.append({"what": "bones", "d": 3890.0, "at": Vector3.ZERO, "z": randf_range(-500, 500), "side": [-1.0, 1.0].pick_random(), "n": null, "done": false})
	for i in 7:
		var a := i * TAU / 7.0 + 0.3
		put("vent", Trench.FLOOR, 330.0 * sin(a) * 1.5, 0.62 * cos(a))
	put("isopod", Trench.FLOOR, 240.0, 0.3)
	put("isopod", Trench.FLOOR, -330.0, -0.3)
	put("eye", Trench.FLOOR, 0.0, 0.0)


## One more: how deep, how far along the trench, how far off its middle (share of the way to the wall). where: right there instead.
func put(what: String, d: float, z: float, off: float, where := Vector3.INF) -> Dictionary:
	var at := where
	if not at.is_finite():
		at = Trench.here(g.player.position) + Vector3(Trench.mid(z, d) + off * Trench.wide(d) * 0.72, -d, z)
	var q := {"what": what, "d": d, "at": at, "n": null, "done": false}
	slots.append(q)
	return q


func _look_after(q: Dictionary, me: Vector3) -> void:
	var up := absf(me.y + float(q.d))
	if q.n == null:
		if not q.done and up < (COMES if q.what != "serpent" else 900.0) and me.y < 0.0:
			_bring(q)
		return
	if q.n is Beast:
		var b := q.n as Beast
		if not is_instance_valid(b) or b.gone:
			q.n = null
			q.done = true
		elif b.position.distance_to(me) > (GOES if b.type != "serpent" else 1500.0) and up > COMES:
			q.done = q.done or b.leaves
			_take(q)
	elif up > GOES and q.what != "eye":
		_take(q)


func _take(q: Dictionary) -> void:
	if q.n == null:
		return
	if is_instance_valid(q.n):
		if q.n is Beast:
			_gone(q.n)
		else:
			(q.n as Node).queue_free()
	q.n = null


func _gone(b: Beast) -> void:
	swims.erase(b)
	if is_instance_valid(b):
		if b in g.foes or b in g.falling:
			g.drop(b)
		else:
			b.gone = true
			b.queue_free()


func _bring(q: Dictionary) -> void:
	match str(q.what):
		"shoal": q.n = shoal(q.at, 190, randf_range(13.0, 21.0))
		"jelly": q.n = _jellies(q.at)
		"vent": q.n = _vent(q)
		"wreck": q.n = _wreck(q)
		"bones": q.n = _bones(q)
		"isopod": q.n = _cleaners(q.at)
		"eye":
			eye = TheEye.new(g, q.at)
			eye.told = eye_told
			add_child(eye)
			q.n = eye
		_: q.n = hatch(q.what, q.at)


## Somebody new, alive.
func hatch(what: String, at: Vector3) -> Beast:
	var b := Beast.new()
	add_child(b)
	b.hatch(g, what, at, Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized())
	swims.append(b)
	if what in ["shark", "angler", "kraken", "serpent"]:
		g.foes.append(b)
	return b


## Does another one have him already?
func somebody_else(b: Beast) -> bool:
	for q in swims:
		if q != b and is_instance_valid(q) and q.act in ["strike", "hold", "reach"]:
			return true
	return eye != null and eye.awake


## It has had enough: that counts as much as killing it.
func driven_off(b: Beast) -> void:
	g.score += int(b.t.pts)
	g.kills += 1
	g.say_feed("%s DRIVEN OFF  +%d" % [b.t.title, int(b.t.pts)], Pix.GOLD)
	Snd.at("roar", b.position, g.cam, 0.0)


## Killed (Game.harm): it sinks.
func falls(b: Beast) -> void:
	b.dying = 11.0
	b.twirl = 0.0
	g.falling.append(b)
	Snd.at("roar", b.position, g.cam, 3.0)


## The sonar's wave has just come from here to there. reached: whom it has got to already.
func called(at: Vector3, from: float, to: float, reached: Dictionary) -> int:
	var n := 0
	for b in swims:
		var d := b.position.distance_to(at)
		if d < to and b.dying < 0.0 and not reached.has(b.get_instance_id()):      # (not "between here and there": whoever swims towards it slipped through between two pictures)
			reached[b.get_instance_id()] = true
			b.known = 9.0
			n += 1
			if b.type == "serpent" and d < 170.0 and b.act == "roam" and b._may():
				b._do("strike")
				g.hands.say("IT HAS HEARD YOU", Pix.RED)
				Snd.at("roar", b.position, g.cam, 6.0)
	if eye and eye.position.distance_to(at) >= from and eye.position.distance_to(at) < to:
		eye.called()
		n += 1
	return n


## The shock: whoever is that near feels it.
func shocked(at: Vector3, far: float) -> int:
	var n := 0
	for b in swims:
		var d := b.reach_to(at)
		if d < far and b.dying < 0.0:
			n += 1
			b.shocked(12.0)
			if b in g.foes:
				g.harm(b, 110.0 * (1.0 - 0.5 * d / far), b.position)
	return n


# ---------------------------------------------------------------- the small ones

func _many(part: String, n: int, shader: Shader, ink := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Models.mesh(part)
	mm.instance_count = n
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = shader
	if ink:
		var o := ShaderMaterial.new()
		o.shader = Beast.INK
		m.next_pass = o
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	return i


func shoal(at: Vector3, n: int, wide: float) -> MultiMeshInstance3D:
	var i := _many("fish", n, SHOAL)
	for k in n:
		i.multimesh.set_instance_transform(k, Transform3D.IDENTITY)
		i.multimesh.set_instance_custom_data(k, Color(randf(), sqrt(randf()), randf_range(-1, 1), randf()))
	i.custom_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
	i.position = at
	var m := i.material_override as ShaderMaterial
	m.set_shader_parameter("wide", wide)
	m.set_shader_parameter("tall", wide * 0.45)
	m.set_shader_parameter("big", randf_range(1.1, 1.9))
	i.set_meta("what", "shoal")
	return i


func _jellies(at: Vector3) -> MultiMeshInstance3D:
	var i := _many("jelly", 26, Beast.SKIN, true)
	var spots := PackedVector3Array()
	for k in 26:
		var q := Vector3(randf_range(-95, 95), randf_range(-80, 80), randf_range(-130, 130))
		if Trench.room(at + q) < 9.0:
			q *= 0.4
		spots.append(q)
		var up := Vector3(randf_range(-0.4, 0.4), 1.0, randf_range(-0.4, 0.4)).normalized()
		i.multimesh.set_instance_transform(k, Transform3D(Basis.looking_at(up, Vector3.RIGHT).scaled_local(Vector3.ONE * randf_range(0.8, 1.9)), q))
		i.multimesh.set_instance_custom_data(k, Color(randf(), 0, 0, 0))
	for m: ShaderMaterial in [i.material_override, i.material_override.next_pass]:
		m.set_shader_parameter("long", 16.0)
		m.set_shader_parameter("puff", 0.16)
		m.set_shader_parameter("wave", Vector2(1.1, 0.8))
		m.set_shader_parameter("beat", Vector3(1.5, 0.9, 0.0))
		m.set_shader_parameter("flap_from", 1000.0)
	i.custom_aabb = AABB(Vector3.ONE * -190.0, Vector3.ONE * 380.0)
	i.position = at
	i.set_meta("what", "jelly")
	i.set_meta("spots", spots)
	return i


func _cleaners(at: Vector3) -> MultiMeshInstance3D:
	var i := _many("isopod", 12, Beast.SKIN, true)
	var all: Array = []
	for k in 12:
		var q := at + Vector3(randf_range(-80, 80), 0, randf_range(-90, 90))
		all.append([q, randf() * TAU, randf_range(0.8, 1.5)])
	i.set_meta("all", all)
	i.set_meta("what", "isopod")
	i.top_level = true
	for m: ShaderMaterial in [i.material_override, i.material_override.next_pass]:
		m.set_shader_parameter("long", 10.0)
		m.set_shader_parameter("wave", Vector2(0.10, 0.05))
		m.set_shader_parameter("beat", Vector3(5.0, 1.0, 0.6))
		m.set_shader_parameter("flap_from", 1000.0)
	i.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	i.position = Vector3.ZERO
	for k in 12:
		_crawl(i, k, 0.0)
	return i


func _crawl(i: MultiMeshInstance3D, k: int, dt: float) -> void:
	var q: Array = (i.get_meta("all") as Array)[k]
	var at: Vector3 = q[0]
	var to: Vector3 = g.player.position
	if at.distance_to(to) < 70.0:                     # it gets out of the way of a light
		q[1] = lerp_angle(q[1], atan2(-(at.x - to.x), -(at.z - to.z)), minf(dt * 1.5, 1.0))
	var on := Vector3(-sin(q[1]), 0, -cos(q[1]))
	at += on * dt * (1.6 if at.distance_to(to) < 70.0 else 0.5)
	at.y = ground(at)
	q[0] = at
	var ahead := at + on * 4.0
	ahead.y = ground(ahead)
	i.multimesh.set_instance_transform(k, Transform3D(Basis.looking_at((ahead - at).normalized(), Vector3.UP).scaled_local(Vector3.ONE * float(q[2])), at + Vector3.UP * 0.9))
	i.multimesh.set_instance_custom_data(k, Color(k * 0.083, 0, 0, 0))


## The trench's floor at this place.
static func ground(at: Vector3) -> float:
	var o := at - Trench.here(at)
	return -(Trench.FLOOR - 13.0 - 9.0 * Trench._wob(o.z / 140.0, o.x / 120.0) - 4.0 * Trench._wob(o.z / 47.0, o.x / 53.0))


func _stands(part: String, size := 1.0) -> MeshInstance3D:
	var list: Array[ShaderMaterial] = []
	var n := Beast.bent(part, 1.0, 1.0, list, false)
	for m in list:
		m.set_shader_parameter("flap_from", 1000.0)
	n.scale = Vector3.ONE * size
	return n


func _vent(q: Dictionary) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var at: Vector3 = q.at
	at.y = ground(at) - 0.6
	n.position = at
	var big := randf_range(1.0, 2.1)
	n.add_child(_stands("vent", big))
	n.set_meta("top", at + Vector3(0, 21.0 * big, 0))
	n.set_meta("what", "vent")
	for i in 5:
		var w := _stands("worms", randf_range(1.0, 2.2))
		var a := randf() * TAU
		w.position = Vector3(cos(a), 0, sin(a)) * randf_range(6.5, 13.0) * big
		w.position.y = ground(at + w.position) - at.y - 0.2
		n.add_child(w)
	return n


func _wreck(q: Dictionary) -> Node3D:
	var me := g.player.position
	var at := Trench.shelf(q.z, q.d, q.side, me)
	var n := Models.make(q.part, 1.35 if q.part in ["viper", "albatross"] else 1.15, 0.0)
	var m := n.material_override as ShaderMaterial
	m.set_shader_parameter("tint", Vector3(0.42, 0.50, 0.46))
	m.set_shader_parameter("burn", 0.55)
	m.set_shader_parameter("glow", 0.0)
	m.set_shader_parameter("shade", 0.0)
	add_child(n)
	n.position = at + Vector3.UP * 2.5
	n.basis = Basis(Vector3.UP, 0.25 * q.side) * Basis(Vector3.BACK, 0.42 * float(q.side)) * Basis(Vector3.RIGHT, -0.10) * n.basis
	n.set_meta("what", "wreck")
	q.at = at
	return n


func _bones(q: Dictionary) -> Node3D:
	var at := Trench.shelf(q.z, q.d, q.side, g.player.position)
	var n := _stands("bones", 1.25)
	add_child(n)
	n.position = at + Vector3.UP * 0.9
	n.rotation.y = randf_range(-0.3, 0.3)
	n.set_meta("what", "bones")
	q.at = at
	return n


## Smoke over the vents, stings of the jellies, the cleaners' small steps.
func _little_things(dt: float, me: Vector3) -> void:
	smoke_t -= dt
	stung_t -= dt
	var puff := smoke_t <= 0.0
	if puff:
		smoke_t = 0.13
	for q in slots:
		if q.n == null or q.n is Beast or not is_instance_valid(q.n):
			continue
		var n := q.n as Node3D
		match str(q.what):
			"vent":
				var top: Vector3 = n.get_meta("top")
				if puff and top.distance_to(me) < 420.0:
					g.fx.puff(top + Fx.anywhere() * 1.5, Vector3.UP * 9.0 + Fx.anywhere(), 3.0, 17.0, 5.0, Color(0.045, 0.035, 0.040), 0, 7.0, 0.35)
					if randf() < 0.3:
						g.fx.light(top + Vector3.UP * 4.0, 95.0, 0.7)
			"shoal":
				((n as MultiMeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("fear", me - n.position)
			"isopod":
				_crawl(n as MultiMeshInstance3D, Engine.get_process_frames() % 12, dt * 12.0)
			"jelly":
				if puff and n.position.distance_to(me) < 260.0 and randf() < 0.35:
					var spots: PackedVector3Array = n.get_meta("spots")
					g.fx.light(n.position + spots[randi() % spots.size()], 38.0, 1.2, false, 2)
				if stung_t <= 0.0 and n.position.distance_to(me) < 220.0:
					for s: Vector3 in n.get_meta("spots"):
						if (n.position + s).distance_to(me) < 8.0:
							stung_t = 1.2
							g.hit_me(9.0, n.position + s, true, "a jelly")
							Snd.play("zap", -3.0)
							g.hands.say("IT STINGS", Pix.GOLD)
							break


# ---------------------------------------------------------------- any other sea

## Shoals and kelp round him, and now and then somebody big who is only passing.
func _shallows(dt: float, me: Vector3, on: bool) -> void:
	for r in reefs.duplicate():
		var n := r.n as MultiMeshInstance3D
		(n.material_override as ShaderMaterial).set_shader_parameter("fear", me - n.position)
		n.position += (r.v as Vector3) * dt
		if not on or n.position.distance_to(me) > 340.0:
			reefs.erase(r)
			n.queue_free()
	if visitor and (not is_instance_valid(visitor) or visitor.gone or not g.kit.deep() or visitor.position.distance_to(me) > 620.0):
		if is_instance_valid(visitor) and not visitor.gone:
			_gone(visitor)
		visitor = null
		visit_t = randf_range(25.0, 60.0)
	if not on:
		if kelp and kelp.visible:
			kelp.visible = false
			kelp_at = Vector3.INF
		return
	if reefs.size() < 3 and randf() < dt * 0.8:
		var way := Vector3(g.player.ahead().x, 0, g.player.ahead().z).normalized().rotated(Vector3.UP, randf_range(-0.9, 0.9))
		var at := me + way * randf_range(150.0, 230.0)
		var low := World.land(at.x, at.z)
		if low < -14.0:
			at.y = randf_range(maxf(low + 9.0, -48.0), -8.0)
			reefs.append({"n": shoal(at, 150, randf_range(8.0, 15.0)), "v": Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 2.0})
	visit_t -= dt
	if visit_t <= 0.0 and visitor == null and not laid:
		var way := g.player.ahead().rotated(Vector3.UP, randf_range(-0.7, 0.7))
		var at := me + Vector3(way.x, 0, way.z).normalized() * 230.0
		if World.land(at.x, at.z) < -44.0:
			at.y = -30.0
			visitor = hatch("whale" if randf() < 0.45 else "manta", at)
		else:
			visit_t = 6.0
	_weeds(me)


## Kelp stands where the floor is green, no deeper than the light reaches.
func _weeds(me: Vector3) -> void:
	if kelp_at.is_finite() and Vector2(me.x - kelp_at.x, me.z - kelp_at.z).length() < 26.0:
		return
	kelp_at = me
	if kelp == null:
		kelp = _many("kelp", 190, Beast.SKIN)
		for m: ShaderMaterial in [kelp.material_override]:
			m.set_shader_parameter("long", 14.0)
			m.set_shader_parameter("wave", Vector2(1.5, 1.2))
			m.set_shader_parameter("beat", Vector3(0.7, 0.35, 0.0))
			m.set_shader_parameter("flap_from", 1000.0)
		kelp.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
		kelp.top_level = true
	kelp.visible = true
	var mm := kelp.multimesh
	var n := 0
	const CELL := 15.0
	var cx := floori(me.x / CELL)
	var cz := floori(me.z / CELL)
	for i in range(-9, 10):
		for j in range(-9, 10):
			if n >= mm.instance_count:
				break
			var luck := World._hash(cx + i + 700, cz + j + 300)
			var x := (cx + i + luck) * CELL
			var z := (cz + j + fposmod(luck * 17.0, 1.0)) * CELL
			var y := World.land(x, z)
			if y > -11.0 or y < -36.0 or World.climate(x, z).y > 0.5:
				continue
			if World.noise_img.get_pixel(posmod(int(x / 233.0 * 256.0), 256), posmod(int(z / 233.0 * 256.0), 256)).g < 0.53:
				continue
			var tall := minf(0.75 + 0.5 * fposmod(luck * 31.0, 1.0), (-y - 2.5) / 14.0)
			mm.set_instance_transform(n, Transform3D(Basis.looking_at(Vector3(0.02, 1.0, 0.02).normalized(), Vector3.RIGHT.rotated(Vector3.UP, luck * 40.0)).scaled_local(Vector3(1.3, 1.3, tall)), Vector3(x, y - 0.3, z)))
			mm.set_instance_custom_data(n, Color(luck, 0, 0, 0))
			n += 1
	mm.visible_instance_count = n


# ---------------------------------------------------------------- the log

static func found(what: String) -> bool:
	return (Snd.opt.deep as Dictionary).has(what)


static func how_many() -> int:
	var n := 0
	for q: Array in LOG:
		n += int(found(q[0]))
	return n


static func title(what: String) -> String:
	for q: Array in LOG:
		if q[0] == what:
			return q[1]
	return what.to_upper()


## What is there before his eyes just now? The first time it goes into the log.
func _seen() -> void:
	if g.state != "fly":
		return
	for b in swims:
		if b.dying < 0.0 and (not found(b.type) or not b.type in found_now) and _sees(b.position, float(b.t.see) * 1.15, b.known > 0.0 or b.type in ["string", "serpent"]) :
			_in_the_log(b.type, -b.position.y)
	for q in slots:
		if q.n == null or q.n is Beast or not is_instance_valid(q.n) or not str(q.what) in ["shoal", "jelly", "bones", "isopod", "eye"] or str(q.what) in found_now:
			continue
		var what := str(q.what)
		if what == "eye" and not eye.awake:
			continue
		if _sees(q.at if what != "eye" else eye.position, {"shoal": 95.0, "jelly": 190.0, "bones": 95.0, "isopod": 130.0, "eye": 420.0}[what], what in ["jelly", "eye"]):
			_in_the_log(what, float(q.d))
	for r in reefs:
		if not "shoal" in found_now and _sees((r.n as Node3D).position, 90.0, false):
			_in_the_log("shoal", -(r.n as Node3D).position.y)


## Near enough, in the picture, and light enough to tell what it is.
func _sees(at: Vector3, far: float, shines: bool) -> bool:
	var d := at.distance_to(g.player.position)
	if d > far:
		return false
	var to := (at - g.cam.position).normalized()
	if to.dot(-g.cam.global_basis.z) < 0.72 and d > 40.0:
		return false
	return shines or g.world.dark_down < 0.55 or d < 45.0 or d < 120.0 and (at - g.player.position).normalized().dot(-g.player.att.z) > 0.80


func _in_the_log(what: String, d: float) -> void:
	if what in found_now:
		return
	found_now.append(what)
	var fresh := not found(what)
	if fresh:
		Snd.opt.deep[what] = roundi(d)
		g.score += 1000
		toast = [title(what), "NEW IN THE LOG: %d OF %d" % [how_many(), LOG.size()], 0.0]
		Snd.play("accept", -2.0, 0.8)
	else:
		g.say_feed(title(what), Pix.BLUE)
