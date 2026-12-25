extends RefCounted
## Test pilot (--bot): flies a sortie by itself, takes pictures, prints what happened. Never part of a player's game.
##   --sortie N (0-12 campaign, 13-18 bombing missions, -1 endless)  --kind iron|cluster|fire|deep|smart|giant  --bombcam  --camonly  --view chase|cockpit|top|sight|cycle  --shots DIR,EVERY_S  --fast N  --secs S  --lose  --god  --easy  --full (full real)

var m: Main
var started := false
var clock := 0.0
var last_shot := -99.0
var n := 0
var o := {}
var state := ""
var fast := 1
var frames := 0
var gpu := 0.0
var worst := 0.0
var cpu := 0.0
var cpu_top := 0.0
var view_t := 0.0
var step_was := -1
var ended := false
var end_t := 0.0
var dodge := 0.0
var out := 0.0
var away := 0.0
var home := false
var lane := 0.0
var final := false
var watch := 0.0
var swap_t := 0.0
var want_push := 0.0
var want_brake := false
var want_speed := 0.0
var flap_t := 0.0


func _init(main: Main) -> void:
	m = main
	var a := Main.args
	for i in a.size():
		if a[i].begins_with("--"):
			o[a[i].substr(2)] = a[i + 1] if i + 1 < a.size() and not a[i + 1].begins_with("--") else "1"
	fast = int(o.get("fast", "1"))
	Snd.opt.steer = 0 if o.has("easy") else (2 if o.has("full") else 1)
	m.save.plane = o.get("plane", "merlin")
	seed(int(o.get("seed", "7")))
	if o.has("vol"):
		var v: PackedStringArray = (o.vol as String).split(",")
		Snd.opt.music = int(v[0])
		Snd.opt.sound = int(v[1])
		Snd.opt.voice = int(v[2])
		Snd.volumes()
	RenderingServer.viewport_set_measure_render_time(m.sv.get_viewport_rid(), true)


func pace(dt: float) -> float:
	return 1.0 / 60.0 if fast > 1 or o.has("shots") else dt


func times() -> int:
	return fast


func right_stick() -> Vector2:
	return Vector2.ZERO


func play(g: Game, dt: float) -> void:
	want_push = 0.0
	want_brake = false
	_play(g, dt)
	if started and g.state == "fly" and not g.strike.watching:
		_give(g, dt * fast)


## Works the throttle and the flaps the way a person would.
func _give(g: Game, dt: float) -> void:
	var me := g.player
	var p := g.pad
	p.brake = want_brake
	if Snd.easy():
		p.more = want_push
		return
	var to := 1.1 if want_push > 0.6 else (1.0 if want_push > 0.0 else 0.0)
	if want_push <= 0.0 and not me.wheels:            # hold a speed
		var hold := want_speed if want_speed > 0.0 else float(me.cruise)
		to = clampf(me.lever_for(hold) + (hold - me.speed) * 0.02 + me.vel.y / maxf(me.speed, 1.0) * 1.2, 0.0, 1.0)
	want_speed = 0.0
	if not me.burner:
		to = minf(to, 1.0)
	p.more = clampf((to - me.lever) * 9.0, 0.0, 1.0)
	p.less = 1.0 if me.lever > to + 0.04 else 0.0
	flap_t -= dt
	if me.jump or flap_t > 0.0 or g.hands.flaps_gone:
		return
	var limits: Array = g.plane.flaps
	var step := 0
	if g.landing or home:
		step = 3 if me.gear_out and me.ias * 3.6 < float(limits[2]) * 0.93 else (2 if me.ias * 3.6 < float(limits[1]) * 0.9 and me.gear_out else 0)
	elif me.wheels or me.air_t < 3.5:
		step = 2
	elif int(limits[0]) > 0 and me.gee > 5.0 and me.ias * 3.6 < float(limits[0]) * 0.85 and me.hold_now < me.gmax * 0.9:
		step = 1
	elif me.notch == 1 and me.ias * 3.6 < float(limits[0]) * 0.9 and me.gee > 3.0:
		step = 1
	if step != me.notch:
		p.flaps = signi(step - me.notch)
		flap_t = 0.5
	if me.gear_out and not me.wheels and me.air_t > 2.5 and not g.landing and not home:       # in full real nobody else pulls them up
		p.gear = true
		flap_t = 0.5


func _play(g: Game, dt: float) -> void:
	if not started:
		started = true
		if o.has("sortie"):
			m.fly(int(o.sortie))
		return
	if g.state == "demo":
		return
	clock += dt * fast
	if g.step_i != step_was:
		step_was = g.step_i
		if g.step_i < g.steps.size():
			print("AB %6.1f step %d %s hull %d jets %d foes %d" % [g.clock, g.step_i, str(g.steps[g.step_i]).left(90), int(g.hull), g.jets, g.hostiles()])
	if g.state != state:
		state = g.state
		print("AB %6.1f state %s" % [g.clock, state])
		if state == "crash":
			var at := g.wreck
			print("AB        at %d east, %d south of the runway, %d m up, the ground there %d, %d m/s, sinking %.1f, wheels %.1f" % [int(at.x - g.field.x), int(at.z - g.field.z), int(g.player.position.y - g.field.y), int(World.solid_y(at.x, at.z) - g.field.y), int(g.player.speed), -g.player.vel.y, g.player.gear])
	if o.has("god"):
		g.hull = 100.0
	var p := g.pad
	for k: String in p:
		match typeof(p[k]):
			TYPE_BOOL: p[k] = false
			TYPE_INT: p[k] = 0
			TYPE_FLOAT: p[k] = 0.0
			TYPE_VECTOR2: p[k] = Vector2.ZERO
			TYPE_VECTOR3: p[k] = Vector3.ZERO
	view_t += dt * fast
	if o.has("head"):                                 # --head 0.4,0.1: look that way
		var hd: PackedStringArray = (o.head as String).split(",")
		p.head = Vector2(float(hd[0]), float(hd[1]))
	var want_view: String = o.get("view", "chase")
	if want_view == "cycle":
		if view_t > 9.0:
			view_t = 0.0
			p.view = true
	elif g.view != want_view and g.state == "fly" and g.view_t >= 1.0 and not (want_view == "sight" and (g.landing or home or not "sight" in g.views())):
		p.view = true
	if g.state == "fly" and g.player.wheels and not g.landing and not home:
		want_push = 1.0 if g.state_t > 1.0 else 0.0
		p.steer = Vector2(0, 0.6 if g.player.speed > 64.0 else 0.0)
		return
	if o.has("land") and g.player.air_t > 5.0 and not g.player.wheels and lane == 0.0 and not home:
		home = true
	if home and not o.has("land") and not g.player.wheels and g.bombs >= Planes.bombs(g.plane):      # a new jet came with new bombs
		home = false
	if g.state == "fly" and (g.landing or home):
		_land(g, dt * fast)
		return
	if g.state != "fly" or o.has("lose"):
		return
	if o.has("up"):                                   # --up 20000: as fast and as high as it goes
		var want_h := float(o.up)
		want_push = 1.0
		var low := g.player.position.y < 900.0
		var y := 0.0 if g.player.mach < 0.93 and not low else (0.75 if g.player.position.y < want_h - 1500.0 else clampf((want_h - g.player.position.y) * 0.0004 - g.player.vel.y * 0.002, -0.3, 0.3))
		if low:
			y = 0.2
		g.player.aim_at(Vector3(g.player.ahead().x, 0, g.player.ahead().z).normalized() + Vector3.UP * y, 2.0)
		_raw(g)
		return
	if o.has("dive"):                                 # --dive: straight into the ground
		g.player.aim_at(Vector3(g.player.ahead().x, -0.5, g.player.ahead().z), 2.0)
		_raw(g)
		return
	# pick somebody and go after them
	var who: Foe = null
	var far := 1e9
	for f in g.foes:
		if f.side == 1 and f.alive() and not f.shut and f.kind != "boss":
			var d := f.position.distance_to(g.player.position)
			if f.type == g.goal_of:
				d *= 0.45
			if f == g.mark:
				d *= 0.7
			if g.plane.has("tail_gun") and f.kind == "air":
				d += 6000.0
			if f.kind in ["site", "sea"] and f.type != g.goal_of and g.goal_of != "":
				d += 1500.0
			if f.type == "lev_gun":
				d *= 1.3
			if d < far:
				far = d
				who = f
	var me := g.player
	if o.has("bombcam") and not g.strike.drops.is_empty() and g.strike.drops.back().kind != "bomblet" and g.strike.drops.back().age > 1.2 and not g.strike.watching:
		watch = 14.0
	if watch > 0.0:                                   # look at what it does, hands off
		watch -= dt * fast
		p.look = g.strike.drops.size() > 0 or g.strike.hit_age < 5.0
		if not p.look:
			watch = 0.0
		return
	if who and (who.kind == "site" or who.type == "dock") and not o.has("nobombs") and who.type != "mast":
		if g.bombs <= 0 and who.t.has("armor"):
			home = true
			print("AB %6.1f out of bombs, going home" % g.clock)
		elif g.bombs > 0:
			_bomb(g, who, dt * fast)
			return
	if g.arm == "bomb":
		p.swap = true
	if who == null:
		me.aim_at(Vector3(me.ahead().x, 0.06 if me.position.y < 520 else -0.05, me.ahead().z), 1.5)
		_hands(g)
		return
	var lead := g.lead_to(who)
	if who.type == "lev_core" and lead.length() > 380.0:
		lead += Vector3.UP * 190.0                      # come at it from above
	var dist := lead.length()
	if who.big() and dist < maxf(210.0, me.speed * 1.75) and me.ahead().angle_to(lead) < 0.7:
		dodge = 1.8
	if g.boss and is_instance_valid(g.boss) and g.boss.alive():             # the airship itself is in the way more often than not
		var hull_at := g.boss.position - me.position
		if hull_at.length() < me.speed * 1.7 + 90.0 and me.ahead().angle_to(hull_at) < 0.6 and who.hull_part == null:
			dodge = 1.2
	dodge -= dt * fast
	out -= dt * fast
	var flat := who.kind in ["sea", "site", "part"]
	if me.ahead().angle_to(lead) > (0.9 if flat else 1.3) and dist < (1200.0 if flat else 240.0) and out < (-5.0 if flat else -4.0):
		out = (8.5 if who.type in ["mast", "destroyer"] else 5.5) if flat else 3.2                                     # too close to turn on: fly out and come back
	if out > 0.0:
		me.aim_at(Vector3(me.ahead().x, 0.10 if me.position.y < 420.0 else 0.0, me.ahead().z), 1.5)
	elif dodge > 0.0:
		me.aim_at(Vector3(me.ahead().x, 0.55, me.ahead().z).normalized() + me.frame.x * 0.6, 2.0)
	else:
		me.aim_at(lead, 3.2)
	if g.view == "top":
		p.steer = Vector2(lead.x, -lead.z).normalized()
	else:
		_hands(g)
	var nose := me.ahead().angle_to(lead)
	if o.has("log") and int(clock / 2.0) != int((clock - dt * fast) / 2.0):
		print("AB  t%4d %s d%5d nose %3d  me %3d m/s %4.1fG h%5d aoa %2d thr %.2f brk %s | he %3d m/s %4.1fG h%5d %s" % [int(clock), who.type, int(dist), int(rad_to_deg(nose)), int(me.speed), me.gee, int(me.position.y), int(rad_to_deg(me.aoa)), me.lever, me.brake, int(who.speed), who.gee, int(who.position.y), who.mode])
	p.fire = nose < 0.09 and dist < 950.0 and not g.jammed and g.heat < 0.9
	p.rocket = g.lock >= 1.0 and g.rack >= 1.0 and nose < 0.35 and dist < 1300.0 and dist > 200.0 and randf() < 0.03
	want_push = 1.0 if dist > 1300.0 or me.speed < 170.0 else 0.0
	want_brake = dist < 450.0 and nose < 0.6 and (me.vel - who.vel).dot(lead.normalized()) > 45.0
	for r in g.rockets:
		if not r.mine and not r.lost and r.target == me and r.position.distance_to(me.position) < 200.0 and randf() < 0.25:
			p.roll = true


## Level over the target, and let go when the sight is on it.
func _bomb(g: Game, who: Foe, dt: float) -> void:
	var me := g.player
	var p := g.pad
	var kind := _kind_for(g, who)
	if (g.arm != "bomb" or g.kind != kind) and swap_t <= 0.0:
		p.swap = true
		swap_t = 0.2
	swap_t -= dt
	var to := who.position - me.position
	var flat := Vector3(to.x, 0, to.z)
	var f := Vector3(me.ahead().x, 0, me.ahead().z).normalized()
	var dir := flat.normalized()
	if away <= 0.0 and flat.length() < 1500.0 and f.dot(dir) < 0.90:       # past it, or too close to turn: fly on, then come round
		away = 1.0
	elif away > 0.0 and flat.length() > 2700.0:
		away = 0.0
	if away > 0.0:
		dir = f
	if o.has("log") and int(clock / 3.0) != int((clock - dt) / 3.0):
		var miss_by := -1
		if not g.drop_at.is_empty():
			miss_by = int(Vector2(g.drop_at[0].x - who.position.x, g.drop_at[0].z - who.position.z).length())
		print("AB  bomb t%4d %s d%5d turn %4d h%4d %3d m/s away %d bombs %d in %d of %d hull %d miss %d" % [int(clock), who.type, int(flat.length()),
			int(rad_to_deg(f.signed_angle_to(flat.normalized(), Vector3.UP))), int(me.position.y), int(me.speed), int(away), g.bombs, g.bombs_in, g.bombs_out, int(g.hull), miss_by])
	var high := 460.0 + World.floor_y(me.position.x + f.x * 900.0, me.position.z + f.z * 900.0)
	me.aim_at((dir * 900.0 + Vector3.UP * clampf(high - me.position.y, -260.0, 330.0)).normalized(), 3.0)
	_hands(g)
	if g.view == "sight":                             # through the sight the stick only nudges
		p.steer = Vector2(clampf(-f.signed_angle_to(dir, Vector3.UP) * 9.0, -1.0, 1.0), clampf((high - g.strike.hold) / 80.0, -1.0, 1.0))
	want_push = 1.0 if me.speed < 150.0 else 0.0
	if not g.drop_at.is_empty() and g.arm == "bomb" and g.kind == kind:
		var hit: Vector3 = g.drop_at[0]
		var on := false
		for f2 in g.foes:                             # whichever of them the sight is on
			if f2.side == 1 and f2.alive() and f2.kind in ["site", "sea"] and (f2.type == g.goal_of or f2 == who):
				var room := 1.0 if f2.t.has("flat") or kind == "deep" else (90.0 if kind == "smart" else 14.0)
				on = on or f2.gap_to(hit) < room
		for b in g.strike.drops:                      # one is on its way there already: see what it does first
			if b.kind in ["deep", "giant", "smart", "cluster", "fire"] and (Bomb.aim(b.position, b.vel)[0] as Vector3).distance_to(hit) < 60.0:
				on = false
		p.release = on
		p.rocket = on


## Which bomb for which target.
func _kind_for(g: Game, who: Foe) -> String:
	if o.has("kind") and int(g.load_now.get(o.kind, 0)) > 0:
		return o.kind
	var order := ["iron", "smart", "fire", "cluster", "deep", "giant"]
	if who.type in ["jet", "parked", "flak", "sam", "barracks"]:
		order = ["cluster", "fire", "iron", "smart", "deep", "giant"]
	elif who.t.has("flat"):
		order = ["iron", "smart", "deep", "giant"]
	elif float(who.t.get("armor", 1.0)) <= 0.2:
		order = ["deep", "giant", "iron", "smart"] if who.hp > 500.0 else ["iron", "smart", "deep"]
	for k: String in order:
		if int(g.load_now.get(k, 0)) > 0:
			return k
	return g.kind


## Comes round to the end of the runway, down the glide path, and stops.
func _land(g: Game, dt: float) -> void:
	var me := g.player
	var p := g.pad
	if me.wheels:
		want_brake = true
		p.steer = Vector2(clampf((g.field.x - me.position.x) * 0.05 * -signf(me.ahead().z) - me.ahead().x * -signf(me.ahead().z) * 2.0, -0.5, 0.5), 0)
		if home and (g.service < 0.0 or me.speed < 1.0 and g.bombs >= Planes.bombs(g.plane) and g.hull >= float(g.plane.hull)):
			home = false
			lane = 0.0
			print("AB %6.1f loaded up again, bombs %d" % [g.clock, g.bombs])
		return
	if lane == 0.0:
		lane = 1.0 if me.position.z > g.field.z else -1.0
		final = false
	var d := (me.position.z - g.field.z) * lane - 470.0          # how far to the runway's end
	var x := me.position.x - g.field.x
	if o.has("log") and int(clock / 3.0) != int((clock - dt) / 3.0):
		print("AB  land final %s lane %d d %6d x %5d h %4d  %3d m/s sink %.1f aoa %2d gear %.1f bank %3d" % [final, int(lane), int(d), int(x), int(me.position.y - g.field.y), int(me.speed), -me.vel.y, int(rad_to_deg(me.aoa)), me.gear, int(rad_to_deg(me.bank))])
	if not final:
		if me.gear_out and me.ias * 3.6 > float(g.plane.wheels) * 0.85:       # going round again: put them away
			p.gear = true
		var start := g.field + Vector3(0, 330, lane * (470.0 + 4300.0))
		var to := start - me.position
		to.y = clampf(to.y, -350.0, 350.0)
		me.aim_at(to, 2.5)
		want_brake = to.length() < 2500.0 and me.position.y > start.y - 70.0
		want_push = 0.8 if me.position.y < start.y - 70.0 else 0.0
		want_speed = 150.0
		_hands(g)
		if Vector2(to.x, to.z).length() < 700.0 and me.position.y > start.y - 70.0:        # (there is a hill under the way in from the south)
			final = true
		return
	if not me.gear_out and me.ias * 3.6 < float(g.plane.wheels) * 0.96:
		p.gear = true
	want_speed = clampf(me.stall_speed() * 1.75, 66.0, 84.0)
	want_brake = me.speed > 100.0
	var look := 650.0
	var goal := Vector3(g.field.x, g.field.y + 5.0 + maxf(d - look + 180.0, 0.0) * 0.0612, me.position.z - lane * look)
	if d < 120.0:
		goal.y = g.field.y - 1.0 + (me.position.y - g.field.y) * 0.5
	var dir := (goal - me.position).normalized() + Vector3.UP * me.aoa
	if d < 700.0:                                     # over the last trees: by how fast we sink
		var high := me.position.y - me.leg - g.field.y - 0.8
		var path := maxf(d + 60.0, 0.0) * 0.0612
		var sink := clampf(5.0 + (high - path) * 0.35, 1.5, 8.0) if d > 60.0 else clampf(high * 0.42, 1.6, 6.0)
		dir = Vector3(goal.x - me.position.x, 0, goal.z - me.position.z).normalized() + Vector3.UP * (me.aoa * 0.97 - sink / maxf(me.speed, 50.0))
	me.aim_at(dir, 4.0)
	if d < -700.0 or (d < 900.0 and absf(x) > 90.0):            # missed it: round again
		final = false
		lane = 0.0
	_raw(g)


## Flies by the same stick a person has: roll and pull (or the easy steering with --easy). Looks where it is going.
func _hands(g: Game) -> void:
	var me := g.player
	var low := 0.0
	for i in range(0, 7):
		var q := me.position + me.vel * i * 0.6
		low = maxf(low, World.solid_y(q.x, q.z))
	var soon := me.position + me.vel * 1.3
	var danger := low + 85.0 - minf(me.position.y, soon.y)
	if danger > 0.0:
		var f := Vector3(me.ahead().x, 0, me.ahead().z).normalized() + Vector3.UP * clampf(0.3 + danger / 110.0, 0.3, 2.2)
		me.aim_at(f, 3.2)
	_raw(g)


func _raw(g: Game) -> void:
	var me := g.player
	if is_instance_valid(g.boss) and g.boss.alive():             # not through the airship
		var b := g.boss.body.global_transform.orthonormalized()
		for i in range(1, 9):
			var q := b.affine_inverse() * (me.position + me.vel * i * 0.28)
			if Vector2(q.x, q.y).length() < 62.0 and absf(q.z) < 165.0:
				var out_dir := b.basis * (Vector3(q.x, q.y + 12.0, 0).normalized())
				me.aim_at(me.ahead() * 0.5 + out_dir, 3.2)
				break
	var w := me.want.limit_length(1.0)
	if Snd.easy():
		g.pad.steer = w
		return
	me.want = w
	var most := 0.6125 * Craft.air(me.position.y) * me.speed * me.speed * me.grip * me.more_lift()
	var c := me._autopilot(most, me.vel.normalized())
	if me.bare:                                       # by hand: the wing's angle that gives this pull at this speed
		var carry := maxf(most, 1.0)
		var hi := minf(1.25, me.gmax * 1.35 * Craft.G / carry)
		var lo := maxf(-0.62, me.gmin * 1.35 * Craft.G / carry)
		var mid := clampf(me.trim.x * 0.5 + me._off_trim(), lo, hi)
		var x := clampf(c.y * Craft.G / carry, -0.5, 0.92)
		var k := (x - mid) / maxf(hi - mid, 0.01) if x > mid else (x - mid) / maxf(mid - lo, 0.01)
		var r := c.x - me.trim.z * 0.35 - me.lopsided * 0.16
		g.pad.steer = Vector2(signf(r) * pow(minf(absf(r), 1.0), 1.0 / 1.4), signf(k) * pow(clampf(absf(k), 0.0, 1.0), 1.0 / 1.3))
		return
	var tilt := atan2(me.att.x.y, me.att.y.y)
	var flat := sqrt(maxf(1.0 - me.att.z.y * me.att.z.y, 0.0))
	var hold := lerpf(cos(tilt), 1.0 / maxf(cos(tilt), 0.26), 1.0 - smoothstep(1.15, 1.5, absf(tilt))) * flat
	var y := inverse_lerp(hold, me.gmax, c.y) if c.y > hold else -inverse_lerp(hold, me.gmin, c.y)
	g.pad.steer = Vector2(signf(c.x) * pow(absf(c.x), 0.69), signf(y) * pow(clampf(absf(y), 0.0, 1.0), 0.8))


func after(dt: float) -> void:
	frames += 1
	var t := RenderingServer.viewport_get_measured_render_time_gpu(m.sv.get_viewport_rid())
	gpu += t
	worst = maxf(worst, t)
	cpu += m.think_ms
	cpu_top = maxf(cpu_top, m.think_ms) if frames > 60 else 0.0
	if o.has("shots"):
		var s: PackedStringArray = (o.shots as String).split(",")
		var every := float(s[1]) if s.size() > 1 else 2.0
		var c := clock if m.game.state != "demo" else float(frames) * dt
		if (o.has("from") and c < float(o.from)) or (o.has("camonly") and not (m.game.strike and m.game.strike.watching)):
			c = last_shot
		if c - last_shot >= every:
			last_shot = c
			var img := m.get_viewport().get_texture().get_image()
			img.save_png("%s/s%03d.png" % [s[0], n])
			n += 1
	if m.screens.up and m.screens.page == "debrief" and not ended:
		ended = true
		m.screens.res["hurt"] = m.game.hurt_by
		print("AB RESULT ", JSON.stringify(m.screens.res))
	if ended:
		end_t += dt
	if (ended and end_t > (2.5 if o.has("shots") else 0.1)) or clock > float(o.get("secs", "400")) or float(frames) * dt > float(o.get("secs", "400")) * 2.0 + 60.0:
		print("AB END clock %.0f frames %d gpu avg %.2f ms worst %.2f ms, thinking avg %.2f ms worst %.2f ms, puffs %d, nodes %d" % [clock, frames, gpu / frames, worst, cpu / frames, cpu_top, m.game.fx.next, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
		m.get_tree().quit()
