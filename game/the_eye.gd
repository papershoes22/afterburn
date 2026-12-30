class_name TheEye
extends Node3D
## WHAT LOOKS BACK: a hill of stone at the bottom of the trench. Whoever stays near it too long, or calls with the sonar, sees it open. It follows him with its eye, and then its arms come out of the ground.
## Nobody can kill it. A torpedo into the open eye makes it blink, and that is time to get away. It reaches so far up (`FAR`), and no further.

const R := 23.0
const ARMS := 7
const NEAR := 175.0
const FAR := 430.0
const HURTS := 30.0

var g: Game
var awake := false
var act := "asleep"               # asleep, wakes, looks, rages, blinks, sleeps
var act_t := 0.0
var open := 0.0                   # its lids: 0 shut .. 1
var stir := 0.0                   # how long he has been about
var told := false                 # the mission wakes it, nobody else (kit_emperor.gd)
var ball: MeshInstance3D
var lids: Array[MeshInstance3D] = []
var skins: Array[ShaderMaterial] = []
var arms: Array[Dictionary] = []
var gaze := Vector3.UP
var next_t := 3.0
var hit_t := 0.0
var beat_t := 0.0
var quick := 1.0


func _init(game: Game, at: Vector3) -> void:
	g = game
	position = Vector3(at.x, Beasts.ground(at) + 1.0, at.z)


func _ready() -> void:
	set_meta("what", "eye")
	ball = _part("eye_ball")
	for i in 2:
		lids.append(_part("eye_lid"))
	_part("eye_folds")
	for i in ARMS:
		var a := {"a": TAU * (i + 0.5) / ARMS, "mats": [] as Array[ShaderMaterial], "pts": PackedVector3Array(), "ups": PackedVector3Array(), "out": 0.0, "to": Vector3.ZERO, "tip": Vector3.ZERO, "t": -1.0, "luck": randf() * TAU}
		a.n = Beast.bent("kraken_arm", 38.0, 4.4, a.mats)
		(a.n as Node3D).top_level = true
		(a.n as MeshInstance3D).custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
		(a.n as Node3D).visible = false
		add_child(a.n)
		for m: ShaderMaterial in a.mats:
			m.set_shader_parameter("tint", Vector3(0.46, 0.40, 0.52))
		a.pts.resize(Beast.JOINTS)
		a.ups.resize(Beast.JOINTS)
		a.root = position + Vector3(cos(a.a), 0, sin(a.a)) * 68.0
		a.root.y = Beasts.ground(a.root) - 9.0
		a.tip = a.root
		arms.append(a)
	_lids()


func _part(what: String) -> MeshInstance3D:
	var n := Beast.bent(what, 1.0, 1.0, skins, false)
	for m in skins:
		m.set_shader_parameter("flap_from", 1000.0)
	add_child(n)
	return n


## Woken: by the story, by a call, or because he doesn't go away.
func wake() -> void:
	if awake:
		return
	awake = true
	_do("wakes")
	next_t = 5.0 if not told else 2.6                 # (in the story there is no time to look at each other)
	quick = 1.0 if not told else 2.0
	g.beasts._in_the_log("eye", Trench.FLOOR)
	Snd.play("deepone", 4.0)
	Snd.rumble(1.0, 0.4, 2.5)
	g.shake = maxf(g.shake, 0.8)
	g.beasts.toast = ["THE GROUND IS MOVING", "", 0.0]


func called() -> void:
	if not told:
		wake()


func _do(what: String) -> void:
	act = what
	act_t = 0.0


func tick(dt: float) -> void:
	var me := g.player.position
	var d := me.distance_to(position)
	act_t += dt
	hit_t -= dt
	if not awake:
		if not told and g.kit.deep() and d < NEAR and g.state == "fly":
			stir += dt
			if stir > 7.0:
				wake()
		return
	beat_t -= dt
	if beat_t <= 0.0 and d < 900.0:
		beat_t = 1.5 if act != "rages" else 1.0
		Snd.play("heart", -4.0 - d * 0.012)
	match act:
		"wakes":
			open = move_toward(open, 1.0, dt / 3.2 * quick)
			if act_t > 5.0 / quick:
				_do("looks")
		"looks":
			if act_t > 2.0 / quick:
				_do("rages")
				Snd.play("deepone", 2.0, 1.25)
		"blinks":
			open = move_toward(open, 0.0, dt * 4.0) if act_t < 4.5 else move_toward(open, 1.0, dt)
			if act_t > 6.5:
				_do("rages")
		"sleeps":
			open = move_toward(open, 0.0, dt / 2.5)
			if act_t > 6.0:
				awake = false
				stir = 0.0
				_do("asleep")
	if act in ["looks", "rages", "blinks"] and (d > FAR * 1.6 or g.state != "fly") and act_t > 3.0 and not told:
		_do("sleeps")
	var to := (me - position).normalized()
	to.y = maxf(to.y, 0.30)
	gaze = gaze.slerp(to.normalized(), 1.0 - exp(-2.4 * dt)).normalized()
	var side := gaze.cross(Vector3.FORWARD).normalized() if absf(gaze.z) < 0.95 else gaze.cross(Vector3.RIGHT).normalized()
	ball.transform = Transform3D(Basis(side, gaze, side.cross(gaze)).orthonormalized(), Vector3(0, -R * 0.45, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, R * 0.45, 0))
	_lids()
	if open > 0.3 and fmod(g.fx.now, 0.35) < dt:
		g.fx.light(position + gaze * 40.0, 210.0 * open, 0.6)
	if act != "blinks" and open > 0.5 and g.kit is Diver:
		for q: Dictionary in (g.kit as Diver).eels:
			if (q.n as Node3D).position.distance_to(position) < R + 9.0:
				q.t = 99.0
				_do("blinks")
				Snd.play("deepone", 3.0, 1.6)
				g.hands.say("IT BLINKS: AWAY FROM HERE", Pix.GREEN)
				g.score += 1500
				break
	_arms(dt, me)


func _lids() -> void:
	for i in lids.size():
		var c := Vector3(0, -R * 0.45, 0)
		lids[i].transform = Transform3D(Basis(Vector3.UP, PI * i), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, -open * 1.28), c) * Transform3D(Basis.IDENTITY, -c)


## They come out of the ground, stand and sway; every few seconds one of them goes for him.
func _arms(dt: float, me: Vector3) -> void:
	var on := act in ["looks", "rages"] or told and act == "wakes" and act_t > 0.8
	var far := FAR if not told else FAR * 1.7        # (when it has been robbed it comes further up)
	next_t -= dt
	if act == "rages" and next_t <= 0.0 and me.y - position.y < far and g.safe <= 0.0 and g.state == "fly":
		var best: Dictionary = {}
		for a in arms:
			if float(a.t) < 0.0 and float(a.out) > 0.8 and (best.is_empty() or (a.tip as Vector3).distance_to(me) < (best.tip as Vector3).distance_to(me)):
				best = a
		if not best.is_empty():
			next_t = 1.7 if not told else 1.0
			best.t = 0.0
			best.to = me + g.player.vel * 1.35
			Snd.at("roar", best.tip, g.cam, -4.0)
	for a in arms:
		a.out = move_toward(a.out, 1.0 if on else 0.0, dt / (2.6 if on else 1.6))
		var n := a.n as Node3D
		n.visible = float(a.out) > 0.01
		if not n.visible:
			continue
		var luck: float = a.luck + g.fx.now * 0.6
		var off := Vector3(cos(a.a), 0, sin(a.a))
		var root: Vector3 = a.root
		var rest := root + Vector3.UP * (125.0 + 26.0 * sin(luck)) * float(a.out) + off * (12.0 + 30.0 * sin(luck * 0.7)) + off.cross(Vector3.UP) * 34.0 * sin(luck * 0.9)
		var goal := rest
		var come := 1.6
		if float(a.t) >= 0.0:                         # 0.8 s it draws back, then it comes
			a.t += dt
			if float(a.t) < 0.8:
				goal = rest + (rest - (a.to as Vector3)).normalized() * 26.0
				come = 4.0
			elif float(a.t) < 2.3:
				if float(a.t) < 1.1:
					a.to = (a.to as Vector3).lerp(me + g.player.vel * 0.35, 1.0 - exp(-4.0 * dt))
				goal = a.to
				if goal.distance_to(root) > far:
					goal = root + (goal - root).normalized() * far
				come = 5.0
			else:
				a.t = -1.0
		a.tip = (a.tip as Vector3).lerp(goal, 1.0 - exp(-come * dt))
		var tip: Vector3 = a.tip
		var high := maxf(tip.y - root.y, 20.0)
		var b1 := root + Vector3.UP * high * 0.55 + off * 16.0
		var b2 := tip + Vector3.DOWN * high * 0.12 + off * 30.0 * sin(luck * 1.1) + off.cross(Vector3.UP) * 22.0 * cos(luck)
		var least := 1e9
		for i in Beast.JOINTS:
			var k := i / float(Beast.JOINTS - 1)
			var q := root.bezier_interpolate(b1, b2, tip, k) + (off * sin(luck * 2.0 - k * 6.0) + off.cross(Vector3.UP) * cos(luck * 1.7 - k * 6.0)) * 5.0 * k
			a.pts[i] = q
			a.ups[i] = off
			if k > 0.25:
				least = minf(least, q.distance_to(me) - 4.5 * (1.0 - k))
		for m: ShaderMaterial in a.mats:
			m.set_shader_parameter("spine", a.pts)
			m.set_shader_parameter("ups", a.ups)
		if least < 9.0 and hit_t <= 0.0 and g.kit.deep() and g.state == "fly":
			hit_t = 1.6
			var way := (me - position).normalized()
			way.y = -0.4
			g.hit_me(HURTS, tip, true, "what lives at the bottom")
			(g.kit as Diver).shoved(way.normalized(), 26.0)
			g.shake = 1.0
			Snd.play("chomp", 0.0, 0.6)
