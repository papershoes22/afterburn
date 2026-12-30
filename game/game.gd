class_name Game
extends Stage
## One sortie: the player's jet, everyone else, what they fire, the cameras, and the story's steps. (What it is made of: stage.gd.
## Bombs, what they destroy and the bomb camera: strike.gd.)



const WAR_STEPS: Array[String] = ["siege", "town", "hives", "bots", "convoy", "shelter", "empty", "plenty", "seat", "raze", "hold", "until", "home", "flood", "dark"]
const ISLE_STEPS: Array[String] = ["trip", "ours", "landing", "take", "invasion", "repelled", "bombed", "man", "run", "through", "airraid", "stopped"]


# ---------------------------------------------------------------- starting

func begin(which: int) -> void:
	sortie = which
	jets = 3
	if which >= 0:
		data = Sorties.LIST[which] if which != Sorties.ISLE else Orders.data
		data = kit.mission(SeaFight.mission(data))    # (the battleship's: through the waters he picked; and some planes fly it in a way of their own)
		if which == Sorties.FREE:                     # ... in the town he picked
			data = data.duplicate()
			data.merge(Sorties.PLACES[Sorties.place], true)
		steps = data.steps
		skill = data.skill
		jets = data.get("jets", 3)
	else:
		data = {"name": "ENDLESS", "day": "noon", "start": "air", "near": "field", "par": 0, "wing": false}
		steps = []
		skill = 0.15
	world.set_day(data.day)
	for d: String in (data.get("days", []) if which >= 0 else DAYS_ON):      # (those it can become in the middle of a flight)
		World.shade(d)
	veil.murk = data.get("murk", 1.0)
	veil.dark = data.get("night", false)
	if data.has("clouds"):
		world.raise_clouds(data.clouds)
	middle = place_of(data.near) if not data.has("spot") else Vector3(data.spot[0], 0, data.spot[1])      # (a convoy is nowhere in particular)
	settle_home(data.get("home", "field"), middle if data.has("isle") else Vector3.INF)
	_crew_in()
	if data.start == "runway":
		state = "fly"
		player.ground = field.y + 0.8
		var end := 1.0 if way_in <= 0.0 else -1.0     # (away from the mountain, if there is one)
		player.position = field + Vector3(0, 0.8 + player.leg, 430 * end)
		player.speed = 0.0
		player.face(Vector3.FORWARD * end)
		player.wheels = true
		player.gear_out = true
		player.gear = 1.0
		hands.fresh_on_the_ground()
	else:
		state = "fly"
		var from := middle + Vector3(0, 0, 2300).rotated(Vector3.UP, randf() * TAU)
		if data.has("from_sea"):                      # an island of the war: in from the water
			from = beach.off(minf(float(data.from_sea), beach.room() * 0.4 if data.has("high") else 1e9), randf_range(-500, 500))
		if data.has("back"):                          # flying home, from the south
			from = field + Vector3(0, 0, float(data.back)).rotated(Vector3.UP, randf_range(-0.12, 0.12))
		elif data.has("out") and not data.has("from_sea"):      # a long way to a base: we come from Haven's side
			from = middle + (Vector3(field.x - middle.x, 0, field.z - middle.z).normalized() * float(data.out)).rotated(Vector3.UP, randf_range(-0.5, 0.5))
		elif data.has("from"):                        # from this side of it
			from = middle + Vector3(data.from[0], 0, data.from[1])
		from.y = maxf(World.floor_y(from.x, from.z) + 260.0, 520.0)
		if data.has("from"):
			from.y = World.floor_y(from.x, from.z) + float(data.from[2])
		elif data.has("low"):
			from.y = World.floor_y(from.x, from.z) + 120.0
		player.position = from
		if data.has("back"):
			from.y = 1100.0
			player.position = from
		if plane.has("gunship"):                      # it is slow: it starts nearer, and higher
			from = middle + (from - middle).limit_length(1900.0)
			from.y = maxf(World.floor_y(from.x, from.z), World.floor_y(middle.x, middle.z)) + float(plane.get("perch", 900.0))
			player.position = from
		if player.rotor and not data.has("back"):     # slow, and at home close to the ground: it starts nearer, and low
			if not data.has("from") and not data.has("from_sea"):
				from = middle + ((from - middle) * Vector3(1, 0, 1)).limit_length(2600.0 if data.has("out") else 1700.0)
			from.y = _clear_of(from, middle, 60.0)
			player.position = from
		player.speed = player.cruise
		player.face(Vector3(middle.x - from.x, 0, middle.z - from.z).normalized() * (1.0 if not data.has("high") else -1.0))      # (an invasion comes from the sea)
		if plane.has("gunship") and not data.has("back"):         # already on its circle
			var out := ((from - middle) * Vector3(1, 0, 1)).normalized()
			player.position = middle + out * (1150.0 if not plane.has("perch") else 850.0) + Vector3.UP * (from.y - middle.y)
			player.face(out.rotated(Vector3.UP, PI * 0.5))
		Snd.bladed = player.rotor != null
		hands.fresh_in_the_air()
	a_lag = player.frame
	b_lag = player.frame
	if data.wing:
		wing = spawn("bishop", player.position + player.frame.x * 55.0 + Vector3(0, 6, 22), player.ahead())
		wing.side = 0
		if player.wheels:
			wing.position = field + Vector3(-160, 240, 1500.0 * (1.0 if way_in <= 0.0 else -1.0))
	banner = data.name if which != Sorties.FREE else data.town_name
	banner_t = 3.2
	if data.has("isle"):
		beach.begin()
	war.begin()
	world.breathe(player.position, 0.0)


func _crew_in() -> void:
	ground = Ground.new(middle, 8.0 if data.get("wide", false) else 4.0)
	town = Town.new(self)
	add_child(town)
	strike = Strike.new(self)
	add_child(strike)
	hands = Hands.new(self)
	add_child(hands)
	machines = Machines.new(self)
	add_child(machines)
	siege = Siege.new(self)
	add_child(siege)
	beach = Beach.new(self)
	add_child(beach)
	convoy = Convoy.new(self)
	add_child(convoy)
	raiders = Raiders.new(self)
	add_child(raiders)
	crew = Crew.new(self)
	pods = Pods.new(self)


var table_cam := Turntable.new()  # ... seen from here


## The hangar shows this plane. (Only behind the menus.)
func show_plane(id: String) -> void:
	var p := Planes.find(id)
	showing = true
	if is_instance_valid(wing):
		drop(wing)
		wing = null
	if p.id == plane.id and state == "demo" and shown_id == id and not p.has("ship"):
		return
	shown_id = id
	var plane_was := plane
	plane = p
	var old := player
	if plane_was.has("ship"):                         # (she lies in the water, and in her own weather)
		world.set_day(["dawn", "noon", "afternoon", "sunset"].pick_random())
	player = _new_jet()
	player.position = old.position
	player.position.y = maxf(player.position.y, World.floor_y(player.position.x, player.position.z) + 300.0)
	player.speed = player.cruise
	player.face(old.ahead())
	old.queue_free()
	dress_shade()
	player.gear_out = false
	player.gear = 0.0
	if p.has("ship"):                                 # she lies in the waters he is looking at, in the weather of today
		ship.pose()


## A quiet flight behind the title.
func demo() -> void:
	state = "demo"
	middle = field
	_crew_in()
	world.set_day(["dawn", "noon", "afternoon", "sunset"].pick_random())
	player.position = field + Vector3(-900, 420, 2600)
	player.face(Vector3(0.3, 0, -1).normalized())
	a_lag = player.frame
	b_lag = player.frame
	wing = spawn("bishop", player.position + player.frame.x * 42.0 + Vector3(0, 5, 26), player.ahead())
	wing.side = 0


# ---------------------------------------------------------------- questions others ask

# ---------------------------------------------------------------- every frame

func tick(dt: float) -> void:
	if slowmo > 0.0:
		slowmo -= dt
		dt *= 0.35
	state_t += dt
	Snd.bladed = player.rotor != null and state != "demo" and seats.at == "pilot"
	world.breathe(cam.position, dt)
	if world.tick(dt):
		Snd.play("thunder%d" % randi_range(1, 2), -4.0, randf_range(0.85, 1.1), randf_range(0.2, 1.4))
	fx.now = world.clock
	if state != "won" and state != "lost" and state != "demo":
		clock += dt
	exposed = 0.0 if low_enough() else exposed + dt
	spy.tick(dt)
	_run_steps(dt)
	match state:
		"fly": _fly(dt)
		"eject": _eject(dt)
		"chute": _chute(dt)
		"pickup": _pickup(dt)
		"crash": _crashed(dt)
		"lost": _drift(dt)
		"won", "demo":
			if trident.has() and state == "won":
				trident.coast(dt)
			else:
				_cruise(dt)
	if player.visible:
		player.show_body(dt, fx.now)
		_show_legs()
		hands.show_drogue(dt)
	_foes(dt)
	_pieces(dt)
	_shots(dt)
	_rockets(dt)
	kit.always(dt)
	strike.tick(dt)
	town.tick(dt)
	machines.tick(dt)
	siege.tick(dt)
	beach.tick(dt)
	convoy.tick(dt)
	raiders.tick(dt)
	ship.tick(dt)
	war.tick(dt)
	if flood:
		flood.tick(dt)
	ground.tick(dt)
	_talk(dt)
	seats.tick(dt)
	_camera(dt)
	fx.show_lights(dt, cam.position)
	sun_cam.tick()
	_shadow()
	hands.sounds(dt)
	var flyers: Array = [player] if player.visible else []
	for f in foes:
		if f.kind in ["air", "drone", "path"] and f.position.distance_squared_to(cam.position) < 2.2e6:
			flyers.append(f)
	fx.draw_trails(flyers)
	crew.tick(dt)
	pods.tick(dt)
	fx.draw_tracers(shots + pods.glow() if pods.has() else (shots if not kit is Diver else shots + (kit as Diver).needles), seats.shells + beach.post.shells + ship.sea.rounds, seats.bounces)
	for e: Array in feed:
		e[2] += dt
	while not feed.is_empty() and feed[0][2] > 3.0:
		feed.pop_front()
	hurt = maxf(hurt - dt * 1.6, 0.0)
	shake = maxf(shake - dt * 1.9, 0.0)
	banner_t -= dt
	hint_t -= dt
	chain_t -= dt
	cut = maxf(cut - dt * 1.8, 0.0)
	if chain_t <= 0.0:
		chain = 0


func _fly(dt: float) -> void:
	safe = maxf(safe - dt, 0.0)
	if trident.has():
		trident.fly(dt)
		return
	if beach.post.on():
		beach.post.work(dt)
		return
	if ship.flies(dt):
		return
	if not seats.gunning():
		_view_keys()
	var s: Vector2 = kit.stick(pad.steer)
	if int(pad.trick) > 0:
		used["trick"] = true
		kit.trick(int(pad.trick) == 2)
		pad.trick = 0
	if s.length() > 0.5 or (Snd.aims() and (pad.aim as Vector2).length() + (pad.aim_mouse as Vector2).length() * 40.0 > 0.4):
		used["steer"] = true
	aim.tick(dt)
	if strike.watching or seats.gunning():
		player.by_lever = false                       # nobody has his hands on anything: it flies on by itself
		player.low = player.position.y - player.leg - World.floor_y(player.position.x, player.position.z)
	else:
		hands.work(dt)
		hands.teach()
	player.auto = true
	player.guided = false
	player.effort = 1.0
	if strike.watching:
		strike.fly_on()
	elif seats.gunning():
		seats.fly(dt, s)
	elif player.rotor:
		hands.fly_rotor(s)
	elif view == "sight" and not player.wheels:
		strike.sight_stick(s, dt)
	elif view == "top" and not player.wheels:
		player.want = _top_stick(s) if not player.hop_in else hands.from_above(s)
	elif Snd.easy():
		player.want = s.limit_length(1.0)
	elif player.hop_in and player.hop == 1 and not player.wheels:      # standing on its engine, a computer along
		player.auto = false
		player.stick = hands.hop_stick(s)
	elif Snd.aims():
		player.auto = false
		player.guided = not player.wheels and player.hover < 0.4
		player.stick = aim.on_the_wheels(s) if player.wheels else (s if player.guided else hands.aim_hover(s))
	else:
		player.auto = false
		player.stick = s
	if player.boost:
		used["boost"] = true
		shake = maxf(shake, 0.08)
	flare_t -= dt
	if pad.roll and plane.has("flares"):
		_flares()
	elif pad.roll and player.spin <= 0.0 and not plane.has("rocket") and not player.wheels:
		used["roll"] = true
		var way := signf(s.x) if absf(s.x) > 0.1 else (1.0 if randf() > 0.5 else -1.0)
		player.roll_over(way)
		Snd.play("roll", -5.0, randf_range(0.95, 1.05))
		for m in rockets:
			if not m.mine and m.target == player and m.position.distance_to(player.position) < 330.0:
				m.lost = true
				say_feed("MISSILE DODGED", Pix.BLUE)
	if xplane.held:                                   # still hanging under the bomber
		xplane.carry(dt)
	elif not kit.flies(dt):
		player.fly(dt)
	kit.tick(dt)
	wounds.tick(dt)
	if data.has("gusts") and not player.wheels and not kit.deep():
		_gusts(dt)
	xplane.tick(dt)
	veil.tick(dt)
	_look_ahead()
	_mach(dt)
	if not strike.watching and not seats.gunning() and not plane.has("rocket"):
		_guns(dt)
	choice.locks(dt)
	if plane.has("tail_gun") and not seats.dome():
		_tail_gunner(dt)
	strike.hands(dt)
	_refill(dt)
	if not kit.touch():
		_touch(dt)
	if state == "fly":
		_ground_crew(dt)
	if state != "fly":
		return
	if absf(player.drop_side) > 0.25:
		shake = maxf(shake, 0.45)
	elif player.stalled and player.position.y < 12000.0:
		shake = maxf(shake, 0.22)
	elif player.bare and player.aoa > Craft.STALL * 0.86 and player.hover < 0.1:      # it shakes before it lets go
		shake = maxf(shake, 0.16)
	elif absf(player.gee) > player.gmax * 0.86:
		shake = maxf(shake, 0.10)
	if hull < plane.hull * 0.45:
		smoke_t -= dt
		if smoke_t <= 0.0:
			smoke_t = 0.045
			fx.puff(player.position + player.frame.z * 9.0, player.vel * 0.15 + Fx.anywhere() * 2.0, 1.4, 4.2, 1.1, Color(0.20, 0.19, 0.22), 0, 3.0, 1.4)


func _view_keys() -> void:
	if pad.view and not strike.watching:
		pad.view = false
		used["view"] = true
		var all := views()
		set_view(all[(all.find(view) + 1) % all.size()])


func set_view(v: String) -> void:
	if v == view:
		return
	view_was = view
	view = v
	view_t = 0.0
	if v == "sight":
		strike.open_sight()
	Snd.play("whoosh", -14.0, 1.3)


func _top_stick(s: Vector2) -> Vector2:
	## Seen from above the stick points where to go; the height looks after itself.
	var out := Vector2.ZERO
	var f := Vector2(player.ahead().x, player.ahead().z).normalized()
	if s.length() > 0.25:
		out.x = clampf(f.angle_to(Vector2(s.x, -s.y)) * 2.3, -1.0, 1.0)
	var low := 0.0
	for i in range(1, 11):                            # what lies ahead of us, a good way out, and where the turn is taking us
		var on := player.vel * i * 0.65
		low = maxf(low, solid(player.position.x + on.x, player.position.z + on.z))
		on = on.rotated(Vector3.UP, -out.x * minf(i * 0.16, 1.3))
		low = maxf(low, solid(player.position.x + on.x, player.position.z + on.z))
	var high := 520.0
	if mark and is_instance_valid(mark) and mark.alive():
		high = mark.position.y if mark.kind in ["air", "drone", "path", "part"] else mark.position.y + 170.0
	high = maxf(high, low + 170.0)
	var slope := clampf((high - player.position.y) / 380.0, -0.42, 1.0)       # from high up it comes down on a slope, not nose first
	out.y = clampf((slope - player.vel.y / maxf(player.speed, 1.0)) * 3.4, -0.9, 1.0)
	if player.position.y < low + 60.0:                # too close: up first, then round
		out.x *= 0.35
	return out


## How long until we hit something if nobody pulls: for the warning.
func _look_ahead() -> void:
	impact = 99.0
	var p := player.position
	if kit.deep():
		pull_up = false
		return
	var sink := player.vel
	if p.y - 700.0 > 900.0 and sink.y > -200.0:
		pull_up = false
		return
	for i in range(1, 15):
		var t := i * 0.3
		var q := p + sink * t
		if q.y < World.solid_y(q.x, q.z) + 4.0 and not kit.swims(q) or town.inside(q) != null:
			impact = t
			break
	if player.rotor:                                  # (it only has to stop sinking, or to turn away)
		pull_up = impact < (2.4 if player.speed > 25.0 else 1.1) and (sink.y < -4.0 or player.speed > 25.0)
		return
	# what the jet needs to get out of it
	var turn := minf(player.gmax * Craft.G, 0.6125 * Craft.air(p.y) * player.speed * player.speed * player.grip)
	var down := asin(clampf(-player.vel.y / maxf(player.speed, 1.0), 0.0, 1.0))
	pull_up = impact < 98.0 and impact < 1.2 + (down + 0.15) * player.speed / maxf(turn, 5.0) and not _comes_down_softly(p + sink * impact)


## Wheels out (or standing on its engine), slowly down, and level ground below: that is a landing, nobody has to shout.
func _comes_down_softly(at: Vector3) -> bool:
	if player.vel.y < -7.0 or not (player.gear_out or player.hover > 0.5 or kit.soft(at)):
		return false
	var on := at + Vector3(player.vel.x, 0, player.vel.z).limit_length(60.0)
	return town.inside(at) == null and absf(World.solid_y(on.x, on.z) - World.solid_y(at.x, at.z)) < 3.0


## Crossing the speed of sound, and what the air does near it.
func _mach(dt: float) -> void:
	mach_t -= dt
	var m := player.mach
	if m >= 1.0 and mach_was < 1.0 and mach_t <= 0.0:
		mach_t = 5.0
		shake = 1.0
		fx.shock(player.position, player.vel, player.att)
		Snd.play("sonic", 2.0)
		Snd.rumble(1.0, 1.0, 0.45)
		say_feed("SOUND BARRIER BROKEN", Pix.GOLD)
		if not used.has("mach1") and data.get("id", "") != "sable":
			used["mach1"] = true
			say("mach1")
	elif m > 0.955 and m < 1.0:
		shake = maxf(shake, 0.20 + (m - 0.955) * 5.0)
	mach_was = m
	var h := player.position.y
	var damp := 1.0 - smoothstep(4500.0, 9000.0, h)
	var k := exp(-pow((m - 0.995) / 0.034, 2.0)) * damp
	vapor.visible = k > 0.03
	(vapor.material_override as ShaderMaterial).set_shader_parameter("k", k)
	trail_c -= dt
	var b := player.pose() * float(plane.size)
	if h > 7500.0 and h < 19000.0 and player.thrust > 0.15 and trail_c <= 0.0:       # the engines' breath freezes
		trail_c = 0.022
		for f: Vector3 in plane.flames:
			fx.puff(player.position + b * (f + Vector3(0, 0, 6)), player.vel * 0.02, 3.2, 11.0, randf_range(7.0, 10.0), Color(0.98, 0.99, 1.0), 0, 0.0, 0.6)
	elif damp > 0.2 and player.gee > maxf(player.gmax * 0.66, 5.0) and trail_c <= 0.0:       # and the air over the wings
		trail_c = 0.022
		var w: Vector3 = plane.tips
		for side: float in [-1.0, 1.0]:
			fx.puff(player.position + b * Vector3(w.x * side * randf_range(0.25, 0.75), 0.7, w.z * 0.45 + randf_range(-1.5, 1.0)), player.vel * 0.93 + player.att.y * 3.0, 1.5, 3.2, randf_range(0.10, 0.20), Color(1, 1, 1), 0, 0.0, 0.4)
	var hard := smoothstep(player.gmax * 0.94, player.gmax * 1.25, player.gee)      # it takes a long, very hard pull
	dim = move_toward(dim, hard, dt * (0.08 if hard > dim else 0.8))
	for s: Array in [["high1", 10000.0], ["high2", 20000.0]]:
		if h > s[1] and not used.has(s[0]):
			used[s[0]] = true
			say(s[0])
			say_feed("%d,000 METERS" % int(s[1] / 1000.0), Pix.BLUE)


# ---------------------------------------------------------------- touching things

## The points of the jet that can hit something.
func _touch(dt: float) -> void:
	scrape_t -= dt
	var p := player.position
	if player.wheels:
		_on_the_ground()
		return
	if player.gear > 0.9 and _wheels_meet():
		return
	if p.y < 720.0 and not (player.gear > 0.2 and player.air_t < 2.5):        # (just off the runway the tail hangs low)
		var back := player.vel * dt * 0.5
		var all := _corners()
		for i in all.size():
			for k in 2:                               # and where it was half a moment ago: a thin ridge at Mach 1
				var q := all[i] - back * k
				if i > 2 and (q.y < World.roof_y(q.x, q.z) and not kit.swims(q) or _in_a_building(q) or town.inside(q) != null) and wounds.clips(1 if i == 3 else -1, q):      # only a wing tip
					if state != "fly":
						return
					break
				if _in_a_building(q):
					_smash(q, false)
					return
				var wall := town.inside(q)
				if wall != null and wall.kind != "c_trees":
					town.wound(wall, q, 12.0, 2.6, 0, 1.0)
					town.ignite(wall, 40.0, q)
					town.hurt(wall, 260.0, q)
					_smash(q, false, "building")
					return
				var y := World.roof_y(q.x, q.z)
				if q.y < y:
					_meet_ground(q, y)
					if state != "fly":
						return
	for f in foes:
		if not f.alive() or f.t.has("flat") or (f == ship.foe and ship.jet.over_pad(p)) or kit.on_us(f):
			continue
		var d := f.position.distance_to(p)
		if not f.big():
			if d < 8.5 and f.side == 1:               # (Bishop always gets out of the way)
				harm(f, 9999.0, f.position)
				_smash(p, false, f.type)
				return
		elif d < 260.0 and (f.struck(p, p + player.vel * 0.03) != null or f.struck(p + player.frame.x * 8.0, p - player.frame.x * 8.0) != null):
			harm(f, 90.0, p)
			_smash(p, f.kind == "sea", f.type)
			return


## Hangars, the terminal, the tower and the tanks at Haven (tools/models.py: airfield).
## Rolling: over the strip, the grass, or off the edge of the world.
func _on_the_ground() -> void:
	var p := player.position
	var y := World.floor_y(p.x, p.z) + (0.8 if on_strip(p) else 0.0)
	var on := p + player.vel.normalized() * 9.0
	if World.land(p.x, p.z) < -0.5 and not on_strip(p):
		player.wheels = false
		_smash(p, true)
		return
	for c in _corners():
		if _in_a_building(c):
			player.wheels = false
			_smash(c, false)
			return
	if player.speed > 22.0 and World.solid_y(on.x, on.z) - y > 4.5:
		player.wheels = false
		_smash(on, false)
		return
	if y < player.ground - 0.7 and player.speed > 40.0:      # the ground drops away: we are flying
		player.wheels = false
		return
	player.ground = lerpf(player.ground, y, 0.35)
	if not on_strip(p):
		shake = maxf(shake, clampf(player.speed / 130.0, 0.0, 0.4))
	elif player.speed > 20.0:
		shake = maxf(shake, player.speed * 0.0011)


## The wheels are down: do they touch, and how hard? True = something came of it.
func _wheels_meet() -> bool:
	var p := player.position
	var y := World.floor_y(p.x, p.z) + (0.8 if on_strip(p) else 0.0)
	if p.y - player.leg > y or player.air_t < 0.8:
		return false
	var wet := y <= 0.05
	var up := Vector3(World.floor_y(p.x - 12, p.z) - World.floor_y(p.x + 12, p.z), 24.0, World.floor_y(p.x, p.z - 12) - World.floor_y(p.x, p.z + 12)).normalized()
	var into := -player.vel.dot(up)
	var tilt := absf(atan2(player.att.x.y, player.att.y.y))
	if player.pods and player.nozzle < 0.55:          # its blades are longer than its legs
		_smash(p + Vector3.DOWN * player.leg, wet, "rotors")
		return true
	var most := 17.0 if not player.rotor else 10.5
	if wet or up.y < 0.965 or into > most or tilt > 0.55 or player.ahead().y < -0.26 or World.solid_y(p.x, p.z) > y + 3.0 or player.rotor and player.speed > 32.0:
		_smash(p + Vector3.DOWN * player.leg, wet)
		return true
	touch_v = maxf(into, 0.0)
	player.ground = y
	player.position.y = y + player.leg
	player.speed = Vector3(player.vel.x, 0, player.vel.z).length()
	player.wheels = true
	Snd.play("touch", 0.0, randf_range(0.95, 1.05))
	Snd.rumble(0.6, 0.8, 0.2)
	shake = maxf(shake, 0.25 + into * 0.05)
	for side: float in [-1.0, 1.0]:
		for i in 5:
			fx.puff(p + player.frame.x * side * 4.0 + Vector3.DOWN * (player.leg - 0.6), player.vel * 0.25 + Fx.anywhere() * 3.0 + Vector3.UP * 2.0, 1.2, 6.0, randf_range(0.7, 1.3), Color(0.86, 0.86, 0.88), 0, 1.5, 1.8)
	if into > most * 0.56:
		hit_me(plane.hull * 0.04 * (into - most * 0.47), p + Vector3.DOWN * 10.0, true, "hard landing")
		say_feed("HARD LANDING", Pix.RED)
	elif on_strip(p):
		say_feed("PERFECT LANDING" if into < 2.6 else "GOOD LANDING", Pix.GREEN)
	elif player.rotor or player.pods:
		say_feed("DOWN SAFELY", Pix.GREEN)
	return true


## A bomber does not roll. It throws out burning flares, and the missiles go for those.
func _flares() -> void:
	if flare_t > 0.0 or player.wheels:
		return
	flare_t = 3.5
	used["roll"] = true
	Snd.play("missile", -10.0, 1.5)
	for i in 14:
		var side := -1.0 if i % 2 else 1.0
		var v := player.vel * 0.45 + player.att.x * side * randf_range(18, 46) + player.att.y * randf_range(-30, 6)
		var at := player.position + player.att.x * side * 5.0 + player.att.z * randf_range(0, 14)
		fx.puff(at, v, 2.6, 1.6, randf_range(1.4, 2.6), Color(1.0, 0.90, 0.65), 3, -14.0, 0.9)
		fx.puff(at, v * 0.8, 1.5, 7.0, randf_range(1.2, 2.4), Color(0.95, 0.95, 0.97), 0, 1.0, 1.0)
	for m in rockets:
		if not m.mine and m.target == player and m.position.distance_to(player.position) < 1100.0:
			m.lost = true
			say_feed("MISSILE FOOLED", Pix.BLUE)


func _gear(out: bool) -> void:
	player.gear_out = out
	if out and view == "sight":                       # nobody lands through a bomb sight
		set_view("chase")
	Snd.play("gear", -3.0, 1.0 if out else 1.12)
	say_feed("WHEELS DOWN" if out else "WHEELS UP", Pix.PAPER)


## A storm throws the plane about: up, down and sideways, and it rolls a little. Near the ground less, so that one can still land.
func _gusts(dt: float) -> void:
	var t := clock
	var low := clampf((player.position.y - World.floor_y(player.position.x, player.position.z)) / 160.0, 0.35, 1.0)
	var hit := (0.55 + 0.45 * sin(t * 0.37)) * low * float(data.gusts) * clampf(14.0 / float(plane.gmax), 0.6, 1.3)
	player.position += (player.frame.x * sin(t * 1.9 + 2.0 * sin(t * 0.7)) * 4.0 + Vector3.UP * sin(t * 2.7 + 1.0 + 1.7 * sin(t * 1.1)) * 5.0) * hit * dt
	player.att = (player.att * Basis(Vector3.BACK, sin(t * 2.3 + 1.6 * sin(t * 0.9)) * 0.16 * hit * dt)).orthonormalized()
	shake = maxf(shake, 0.10 * hit * absf(sin(t * 3.1)))


## Standing still at Haven: repaired, reloaded, and off again.
func _ground_crew(dt: float) -> void:
	var p := player.position
	var home := player.wheels and player.speed < 4.0 and (kit.mends() > 0.0 or kit.berth() != Vector3.INF or absf(p.x - field.x) < 70.0 and absf(p.z - field.z) < 560.0)      # (whoever has a berth is only `wheels` when he lies there)
	var needs := hull < float(plane.hull) or bombs < Planes.bombs(plane) or landing or kit.needs() or wounds.on and wounds.hurt()
	var off := player.lever > (0.12 if not player.rotor else 0.60) if player.by_lever else player.push > 0.0
	if not home or clock < 1.0 or off or (service == 0.0 and not needs):
		service = 0.0 if not home else service
		return
	if service < 0.0:
		return
	service += dt / 3.2 * (kit.mends() if kit.mends() > 0.0 else 1.0)
	if service >= 1.0:
		service = -1.0
		_like_new()
		hands.mended()
		Snd.play("clunk", 0.0)
		say_feed("REPAIRED AND RELOADED", Pix.GREEN)
		if landing:
			landed_ok = true
			score += 1500 if touch_v < 2.6 else 1000
			say_feed("LANDING BONUS  +%d" % (1500 if touch_v < 2.6 else 1000), Pix.GOLD)


func _tail_gunner(dt: float) -> void:
	tail_t -= dt
	if tail_t > 0.0:
		return
	tail_t = 0.11
	var best: Foe = null
	var far := 760.0
	var domes := 2.0 if plane.has("top_seat") else 0.1            # (guns on the back and the belly see all round)
	for f in foes:
		if f.kind == "air" and f.side == 1 and f.alive():
			var to := f.position - player.position
			if to.length() < far and player.ahead().dot(to.normalized()) < domes and kit.covers(to):
				far = to.length()
				best = f
	if best == null or fmod(clock, 1.9) > 1.1:
		return
	var from := player.position + player.att * ((plane.rear_seat as Vector3) * float(plane.size) if plane.has("rear_seat") else Vector3(0, 2, float(plane.tail) * 1.5))
	if plane.has("top_seat") and player.ahead().dot((best.position - player.position).normalized()) > -0.5:
		from = player.position + player.att * ((plane.top_seat if best.position.y > player.position.y else plane.belly_seat) as Vector3) * float(plane.size)
	var lead := best.position - from + (best.vel - player.vel) * (far / 800.0)
	var s := Shot.new()
	s.pos = from
	s.vel = (lead.normalized() + Fx.anywhere() * 0.016).normalized() * 800.0 + player.vel
	s.life = 1.1
	s.dmg = 3.0
	s.counts = false
	s.col = Color(1.0, 0.82, 0.45)
	shots.append(s)
	Snd.play("gun", -17.0, 0.86)


func _meet_ground(at: Vector3, y: float) -> void:
	var up := Vector3(World.solid_y(at.x - 8, at.z) - World.solid_y(at.x + 8, at.z), 16.0, World.solid_y(at.x, at.z - 8) - World.solid_y(at.x, at.z + 8)).normalized()
	var into := -player.vel.dot(up)
	var wet := y <= 0.05
	if plane.has("boat") and World.wet(at.x, at.z) or wet and kit.swims(at):      # (a flying boat's tail and floats may touch it: hull.gd. And who dives in anyway doesn't scrape along on it)
		return
	var tilt := absf(atan2(player.att.x.y, player.att.y.y))
	if into > (13.0 if not wet else 10.0) or tilt > 0.8 or at.y < y - 10.0 or y > World.floor_y(at.x, at.z) + 3.0:
		_smash(at, wet)
		return
	# a touch, not a crash: it scrapes along and jumps back up
	player.position.y += y - at.y + 0.4
	player.vel += up * (maxf(into, 0.0) * 1.25 + 3.0)
	player.vel *= 0.97
	if wet:
		fx.splash(Vector3(at.x, 0.5, at.z), 5.0)
	else:
		fx.sparks(at, 9, 45.0, player.vel * 0.7)
		fx.puff(at, player.vel * 0.3 + Vector3.UP * 6.0, 3.0, 12.0, 1.2, Color(0.62, 0.55, 0.44), 0, 3.0, 1.6)
	if scrape_t <= 0.0:
		scrape_t = 0.35
		Snd.play("crash", -4.0, randf_range(0.9, 1.2))
		var on_strip := absf(at.x - field.x) < 24.0 and absf(at.z - field.z) < 470.0
		hit_me(plane.hull * (0.05 if on_strip else 0.12), at, true, "ground")


## The jet is gone, all at once.
func _smash(at: Vector3, wet: bool, into := "ground") -> void:
	if state != "fly":
		return
	hurt_by["crash: " + into] = float(hurt_by.get("crash: " + into, 0.0)) + 1.0
	hull = 0.0
	jets -= 1
	lost_jets += 1
	chain = 0
	mark = null
	lock = 0.0
	state = "crash"
	state_t = 0.0
	in_pieces = true
	wreck = at
	if at.y > -100.0 and at.y < 60.0 or at.y > 0.0 and at.y < World.floor_y(at.x, at.z) + 20.0:
		wreck.y = World.floor_y(at.x, at.z)
	wreck_way = Vector3(player.vel.x, 0, player.vel.z)
	wreck_way = wreck_way.normalized() if wreck_way.length() > 10.0 else Vector3.FORWARD
	pick_dir = wreck_way
	player.visible = false
	for a: Array in player.trail_a:
		a.clear()
	for m in rockets:
		if m.target == player:
			m.lost = true
	radio.clear()
	slowmo = 1.1
	shake = 1.0
	hurt = 0.0
	Snd.rumble(1.0, 1.0, 0.9)
	Snd.play("crash", 2.0, 0.8)
	Snd.play("boom3", 2.0, 0.9)
	if wet:
		Snd.play("splash", 2.0, 0.7)
	if at.y < -100.0:                                 # crushed (kit_diver.gd)
		(kit as Diver).shoved(Vector3.ZERO, 0.0)
	else:
		fx.crash(wreck, player.vel, wet)
		_scatter(at, player.vel, 13)
	if jets > 0:
		say(kit.loss(false) if kit.loss(false) != "" else (["crash1", "crash2"].pick_random() if not trident.has() else ("tl" if trident.act == "home" else "tn")))


## Pieces of a jet, tumbling and smoking.
func _crashed(dt: float) -> void:
	smoke_t -= dt
	if smoke_t <= 0.0 and wreck.y > 0.05 and wreck.y < World.floor_y(wreck.x, wreck.z) + 1.0:
		smoke_t = 0.07
		var o := Vector3(randf_range(-7, 7), 1.0, randf_range(-7, 7))
		fx.puff(wreck + o, Vector3.UP * 7.0, 3.5, 6.5, 0.7, Color.WHITE, 1, 7.0, 1.0)
		fx.puff(wreck + o + Vector3.UP * 7.0, Vector3.UP * 11.0 + Vector3(2, 0, 1), 6.0, 24.0, 3.6, Color(0.13, 0.12, 0.14), 0, 11.0, 0.5)
	var quick: bool = pad.fire or pad.rocket or pad.roll
	if state == "crash" and state_t > (4.2 if not quick else 1.5) and not ship.away and not kit.fishes():      # (the ship fishes him out: deck_jet.gd, kit_roc.gd)
		if jets <= 0:
			lose(kit.loss(true) if kit.loss(true) != "" else ("lost" if not trident.has() else "tm"))
		else:
			_fresh_jet()


## After a crash there is nobody to pick up: the next jet comes in from the side, high enough to be safe.
func _fresh_jet() -> void:
	var to := middle - wreck
	to.y = 0.0
	if mark == null and to.length() < 900.0:
		to = wreck_way
	to = to.normalized()
	var from := wreck - to * (1300.0 if not player.rotor else 700.0)
	var top := 0.0
	for i in 26:
		var q := from + to * i * 110.0
		top = maxf(top, World.floor_y(q.x, q.z))
	from.y = maxf(top + 330.0, 520.0) if not player.rotor else top + 70.0
	state = "fly"
	state_t = 10.0
	in_pieces = false
	cut = 1.0
	player.visible = true
	player.position = from
	player.speed = player.cruise
	player.face(to)
	player.spin = 0.0
	player.steer = Vector2.ZERO
	player.thrust = 0.5
	player.wheels = false
	player.gear_out = false
	player.gear = 0.0
	hands.fresh_in_the_air()
	_like_new()
	safe = 3.0
	a_lag = player.frame
	b_lag = player.frame
	view_t = 1.0
	say_feed("NEW JET  %d LEFT" % (jets - 1) if jets > 1 else "LAST JET", Pix.BLUE if jets > 1 else Pix.RED)
	xplane.again()
	trident.again()
	kit.again()


func _guns(dt: float) -> void:
	gun_t -= dt
	rack = minf(rack + dt / float(plane.reload), float(plane.rack))
	heat = maxf(heat - dt * (0.42 if not pad.fire or jammed else 0.0), 0.0)
	if jammed and heat < 0.35:
		jammed = false
	if plane.has("rotors"):
		hands.arms()
		return
	if pad.fire and not player.wheels and kit.trigger(dt):
		used["gun"] = true
		return
	if pad.fire and plane.has("gunship"):
		if gun_t <= 0.0:
			gun_t = 3.0
			say_feed("ITS GUNS ARE %s.  %s: GUNNER" % ["ON THE LEFT" if not plane.has("below") else "UNDER THE BELLY", Main.key("seat")], Pix.GOLD)
	elif pad.fire and plane.gun.has("none"):
		used["gun"] = true
		if plane.has("crew"):
			hands.word()
		elif gun_t <= 0.0:
			gun_t = 3.0
			say_feed("NO GUN FOR THE PILOT." + ("  %s: TAIL GUNNER" % Main.key("seat") if plane.has("seats") else "  MISSILES AND BOMBS ONLY"), Pix.GOLD)
	elif pad.fire and not jammed and not player.wheels:
		used["gun"] = true
		if gun_t <= 0.0:
			gun_t = plane.gun.gap
			heat += float(plane.gun.heat)
			if heat >= 1.0:
				heat = 1.0
				jammed = true
				Snd.play("jam", -4.0)
			fired += 1
			var s := Shot.new()
			var side := -1.0 if fired % 2 else 1.0
			var rb := player.body.global_basis.orthonormalized()
			s.pos = player.position + rb * Vector3(2.1 * side, -0.3, -9.0)
			var dir := _assist()
			dir = (dir + Fx.anywhere() * 0.0045).normalized()
			s.vel = dir * GUN_FAST + player.vel
			s.life = 1.05
			s.dmg = plane.gun.dmg
			s.fat = 0.5 + 0.05 * (s.dmg - 4.0)
			shots.append(s)
			veil.noise()
			fx.puff(s.pos + player.vel * dt, player.vel, 1.6, 2.4, 0.05, Color(1.0, 0.86, 0.4), 5, 0.0, 0.01)
			Snd.play("gun", -9.0, randf_range(0.94, 1.06) * (0.72 if s.dmg > 8.0 else 1.0))
			shake = maxf(shake, 0.13)
	if pad.swap or pad.swap_back:
		used["swap"] = true
		next_arm(1 if pad.swap else -1)
		pad.swap = false
		pad.swap_back = false
	if pad.rocket and arm == "missile" and not player.wheels:
		missile_away()


## Where bullets really go: straight ahead, bent a little towards a target that is nearly in the sights.
func _assist() -> Vector3:
	var nose := -player.att.z
	var best := nose
	var close := deg_to_rad(4.6 if view != "top" else 11.0)
	for f in foes:
		if f.side == 0 or not f.alive() or f.shut or f.kind == "boss" or f.t.has("flat"):
			continue
		var lead := lead_to(f)
		if lead.length() > 1050.0:
			continue
		var d := lead.normalized()
		var a := nose.angle_to(d)
		if view == "top":
			a = absf(Vector2(nose.x, nose.z).angle_to(Vector2(d.x, d.z)))
		if a < close:
			close = a
			best = d
	return best


func lead_to(f: Foe) -> Vector3:
	var to := f.position - player.position
	if f.kind == "sea":
		to.y += f.box.size.y * 0.3
	elif f.kind == "site":
		to.y += f.box.size.y * 0.4
	var t := to.length() / GUN_FAST
	return to + (f.vel - player.vel) * t


func _foes(dt: float) -> void:
	tokens_t -= dt
	if tokens_t <= 0.0:                               # who may go for the kill
		tokens_t = 0.9
		var near: Array[Foe] = []
		for f in foes:
			if f.kind == "air" and f.side == 1 and f.alive():
				near.append(f)
		near.sort_custom(func(a: Foe, b: Foe) -> bool: return a.position.distance_squared_to(player.position) < b.position.distance_squared_to(player.position))
		var n := 1 + int(skill * 1.9) + kit.hunted()
		for f in near:
			f.hunt = n > 0 or f.type == "vulture"
			n -= 1
	for f in foes.duplicate():
		if f.dying >= 0.0:
			continue
		f.think(self, dt)
		if f.kind == "air" and f.mode != "takeoff" and not f.fled and f.position.y < World.floor_y(f.position.x, f.position.z) + 1.5:
			harm(f, 9999.0, f.position, f.tailed > 0.4 or f == mark)      # they can crash too
			continue
		f.show_foe(dt, fx.now)
		if f.fled and f.position.distance_to(player.position) > 3500.0:
			drop(f)
			continue
		if f.kind == "air" and f.side == 1 and f.position.distance_to(player.position) < 60.0 and whoosh_t <= 0.0:
			whoosh_t = 1.5
			Snd.play("whoosh", -5.0, randf_range(0.9, 1.2))
	whoosh_t -= dt
	for f in falling.duplicate():
		if f.fall(self, dt):
			falling.erase(f)
			var at: Vector3 = f.position
			if f.kind == "sea":
				fx.splash(Vector3(at.x, 2, at.z), 30.0)
			elif f.kind == "boss":
				for i in 7:
					fx.boom(at + Vector3(randf_range(-30, 30), randf_range(0, 40), randf_range(-100, 100)), 40.0)
				fx.splash(Vector3(at.x, 2, at.z), 70.0)
				shake = 1.0
				world.flash = 1.0
				Snd.play("boom3", 3.0, 0.7)
			elif at.y < 8.0 and World.land(at.x, at.z) < 0.0:
				fx.splash(Vector3(at.x, 1, at.z), 14.0)
				Snd.at("splash", at, cam, 0.0)
			else:
				fx.boom(at, f.t.boom, f.vel * 0.3)
				bang(at, 0.8)
				if f.kind == "air":                   # what comes down in a town comes down on somebody's house
					town.blast(at, 90.0, 15.0, 0.6)
				if f.t.has("ruin") and town.inside(at) == null:
					var m := Models.make(f.t.ruin, float(f.t.size), 0.0)
					m.position = Vector3(at.x, World.floor_y(at.x, at.z) + (0.5 if not town.blocks.is_empty() else 0.1), at.z)
					m.basis = Basis(Vector3.UP, randf() * TAU) * m.basis
					strike.add_child(m)
			drop(f)


func foe_shoots(f: Foe, from: Vector3, dir: Vector3, fast: float, heavy := false) -> void:
	var s := Shot.new()
	s.pos = from
	s.mine = f.side == 0
	s.credit = false
	s.by = f.type
	var loose := (lerpf(0.030, 0.012, skill) + (0.008 if heavy else 0.0)) * veil.blur() * kit.blur(f) if f.side == 1 else 0.02
	s.vel = (dir + Fx.anywhere() * loose).normalized() * fast
	s.life = 1.9 if heavy else 1.4
	s.dmg = (3.6 + 1.4 * skill) * float(f.t.get("sting", 1.0)) if f.side == 1 else (2.0 if f.kind != "site" else 5.0)      # (ours: Bishop, and the flak on our islands)
	s.col = Color(1.0, 0.42, 0.24) if f.side == 1 else Color(0.6, 0.9, 1.0)
	s.fat = 0.9 if heavy else 0.55
	s.tall = 7.0 if heavy else 11.0
	shots.append(s)
	Snd.at("gun2" if not heavy else "flak", from, cam, -5.0)


func foe_rocket(f: Foe, who: Craft, from := Vector3.INF, dir := Vector3.ZERO) -> void:
	var m := Missile.new()
	m.mine = f.side == 0
	m.credit = false
	m.by = f.type
	m.target = who
	m.position = f.position + f.ahead() * 12.0 if from == Vector3.INF else from
	m.vel = (f.ahead() if dir == Vector3.ZERO else dir) * 150.0
	m.turn = (0.95 + skill * 0.30) * (veil.grip() if who == player else 1.0)
	m.life = 8.0
	add_child(m)
	rockets.append(m)
	Snd.at("missile", m.position, cam, 0.0)


func _shots(dt: float) -> void:
	var keep: Array[Shot] = []
	for s in shots:
		s.life -= dt
		if s.life <= 0.0:
			continue
		var a := s.pos
		var b := a + s.vel * dt
		s.pos = b
		var spent := false
		if s.mine:
			for f in foes:
				if f.side == 0 or f.dying >= 0.0 or f.position.distance_squared_to(b) > 40000.0:
					continue
				var hit: Variant = f.struck(a, b)
				if hit != null:
					spent = true
					var at: Vector3 = hit
					fx.sparks(at, 3, 40.0, f.vel)
					if f.kind == "boss" or f.shut:
						Snd.at("tink", at, cam, -8.0)
					else:
						if s.credit and s.counts:
							landed += 1
						gun_harm(f, s.dmg * float(f.t.get("armor", 1.0)) * (0.35 if (not s.credit and s.by != "flak" or s.by == "post") and f.kind in ["sea", "part"] else 1.0), at, s.credit)
					break
			if not spent and minf(a.y, b.y) < maxf(town.roofs, 80.0):
				spent = _into_a_wall(s, a, b)
		else:
			if state == "fly" and a.distance_squared_to(player.position) < 30000.0:
				var p := Geometry3D.get_closest_point_to_segment(player.position, a, b)
				var d := p.distance_to(player.position)
				if d < 7.0:
					spent = true
					if player.spin > 0.0 and randf() < 0.85:
						fx.sparks(p, 2, 50.0)
						Snd.play("tink", -8.0)
					else:
						hit_me(s.dmg, a - s.vel * 0.3, false, s.by)
				elif d < 26.0 and randf() < 0.5:
					Snd.play("zip", -12.0, randf_range(0.8, 1.3))
			if is_instance_valid(ferry) and ferry.alive() and not spent and ferry.position.distance_squared_to(b) < 10000.0:
				var hit: Variant = ferry.struck(a, b)
				if hit != null:
					spent = true
					fx.sparks(hit, 3, 40.0, ferry.vel)
					harm(ferry, s.dmg * 0.75, hit, false)
			if beach.on != "" and not spent:          # our ships and transports, or what we have built
				for f in beach.exposed():
					if f.position.distance_squared_to(b) < 6400.0 and f.struck(a, b) != null:
						spent = true
						fx.sparks(b, 3, 40.0, f.vel)
						harm(f, s.dmg * 1.1, b, false)
						break
		if not spent and b.y < 700.0:
			var low := World.land(b.x, b.z)
			if b.y < maxf(low, 0.0):
				spent = true
				if low <= 0.0:
					fx.puff(Vector3(b.x, 1, b.z), Vector3.UP * 14.0, 1.0, 4.5, 0.5, Color(0.95, 0.98, 1.0), 4, -8.0, 1.0)
				else:
					fx.puff(b, Vector3.UP * 5.0, 1.0, 4.0, 0.6, Color(0.62, 0.55, 0.44), 0, 2.0, 1.0)
		if not spent:
			keep.append(s)
	shots = keep


## Our bullets against the town: walls chip and windows break; tents, trucks and drums go up; no building falls.
func _into_a_wall(s: Shot, a: Vector3, b: Vector3) -> bool:
	var w := town.struck(a, b)
	if not w.is_empty():
		var q: Town.Block = w[0]
		var at: Vector3 = w[1]
		fx.sparks(at, 2, 34.0)
		if randf() < 0.35:
			fx.debris(at, 2, 16.0, 0.8, q.k.dust)
		town.peck(q, at, s.dmg * (0.8 if s.credit else 0.2), s.credit)
		if s.credit and s.counts:
			landed += 1
		return true
	if town.hit_house(b, s.dmg, true):
		fx.sparks(b, 2, 34.0)
		return true
	return false


func _rockets(dt: float) -> void:
	for m: Missile in rockets.duplicate():
		var was := m.position
		var done := m.step(dt, fx)
		var at := m.position
		var who: Foe = null
		if m.mine:
			for f in foes:
				if f == boss and is_instance_valid(m.target) and m.target is Foe and (m.target as Foe).hull_part == f:
					continue                          # it finds its way round the hull
				if f.side == 1 and f.dying < 0.0 and f.position.distance_squared_to(at) < 40000.0:
					var hit: Variant = f.struck(was, at + m.vel.normalized() * 6.0)
					if hit == null and not f.big() and at.distance_to(f.position) < 16.0:
						hit = at if m.punch <= 0.0 or not f.kind in Foe.GROUND else f.position + Vector3.UP * f.foot.get_center().y      # (one made for tanks bursts on it, not 16 m before it: that cost it up to half of what it does, more or less from picture to picture)
					if hit != null:
						done = true
						at = hit
						who = f
						if not f.shut and f.kind != "boss" and m.punch > 0.0 and f.kind in Foe.GROUND:      # made against tanks: thick walls count for little
							strike.blast(at, m.punch, m.punch * 1.9, 15.0, false, 0.4)
						elif not f.shut and f.kind != "boss":
							harm(f, (62.0 if m.punch <= 0.0 else 40.0) * m.small * lerpf(float(f.t.get("armor", 1.0)), 1.0, 0.4), at, m.credit)
						break
		elif is_instance_valid(m.target) and not m.lost and at.distance_to(m.target.position) < (13.0 if m.target == player else 26.0):
			done = true
			if m.target == player:
				if state == "fly":
					hit_me(24.0 * lerpf(0.2, 1.0, m.small), was, false, m.by + " rocket")
			elif m.target is Foe:
				harm(m.target as Foe, 34.0, at, false)
		var wall := town.struck(was, at)
		if at.y < World.floor_y(at.x, at.z) or not wall.is_empty():
			if not wall.is_empty():
				at = wall[1]
			if m.mine:
				strike.blast(at, maxf(70.0, m.punch) * m.small, maxf(20.0, m.punch * 1.9) * m.small, 16.0 * m.small, false, 0.4 * m.small)
			else:
				town.blast(at, 60.0, 14.0, 0.2, false)
			done = true
		if done:
			fx.boom(at, 7.0 * lerpf(0.3, 1.0, m.small), m.vel * 0.1)
			bang(at, 0.6 * lerpf(0.3, 1.0, m.small))
			strike.arrived(m, at, who)
			rockets.erase(m)
			m.queue_free()


# ---------------------------------------------------------------- hurting

## Bullets, up to 25 mm. A building loses its windows and some strength, and stands.
func gun_harm(f: Foe, dmg: float, at: Vector3, credit := true) -> void:
	if f.type in Foe.BUILDINGS:
		town.wound_foe(f, at, 1.7, 0.42, Town.SMALL, 0.12)
		dmg = minf(dmg, f.hp - f.full * Foe.BULLET_PROOF)
		if dmg <= 0.0:
			f.blink = maxf(f.blink, 0.3)
			return
	harm(f, dmg, at, credit)


func harm(f: Foe, dmg: float, at: Vector3, credit := true) -> void:
	if not f.alive() or f.type == "bishop":
		return
	if f == ship.foe:                                 # she has her own way of being hurt
		ship.hit(dmg * 0.02 if dmg < 12.0 else dmg * 0.06, at, "bullet" if dmg < 12.0 else "shell")
		return
	f.hp -= dmg
	f.blink = 1.0
	f.soot(clampf(1.0 - f.hp / f.full, 0.0, 1.0) * 0.8)
	if f.kind in ["air", "path"] and f.hp < f.full * 0.45 and (f.hp <= 0.0 or f.hp + dmg >= f.full * 0.45) and randf() < (0.8 if f.hp <= 0.0 else 0.4):
		Wounds.rip(self, f, f.hp > 0.0)
	Snd.at("hit", at, cam, -7.0)
	if f.type == "vulture":
		f.hp = maxf(f.hp, f.full * 0.10 if data.get("id", "") == "sable" else 0.0)
		if randf() < 0.05 and f.mode != "dodge":
			f.roll_over([-1.0, 1.0].pick_random())
	if f.kind == "drone":
		f.lively = true
	if f.hp > 0.0:
		return
	f.dying = 0.0
	foes.erase(f)
	if f == mark:
		mark = null
	if f.side == 0:
		fx.boom(f.position, f.t.boom)
		bang(f.position, 1.0)
		if f.kind == "site":                          # something we have built
			strike.wreck(f)
			beach.relight()
			return
		f.dying = 6.0
		falling.append(f)
		if f == ferry:
			lose("lostf")
		return
	if credit:
		kills += 1
		chain = chain + 1 if chain_t > 0.0 else 1
		chain_t = 9.0
		var combo := mini(chain, 5) if f.kind in ["air", "path", "drone", "part"] else 1      # (only in a dogfight)
		var worth: int = int(f.t.pts) * combo
		score += worth
		if f.kind in ["bot", "site", "sea"]:
			damage += float(f.t.pts) * 0.012
		if f.kind == "bot":
			broken += 1
		if f.type == "marcher":                       # they come by the dozen: one line for all
			feed.erase(bot_line)
			say_feed("ROBOTS DESTROYED  %d" % broken, Pix.GOLD)
			bot_line = feed.back()
		else:
			say_feed("%s  +%d" % [f.t.title, worth] + ("  x%d" % combo if combo > 1 else ""), Pix.GOLD)
	else:
		say_feed("%s DOWN" % f.t.title, Pix.BLUE)
	if f.kind == "beast":                             # (it lives: no fireball)
		beasts.falls(f as Beast)
		return
	fx.boom(f.position, float(f.t.boom) * (0.6 if f.kind in ["air", "path"] else 1.0), f.vel * 0.5)
	bang(f.position, 1.0)
	if randf() < 0.45 and quiet_t <= 0.0 and f.kind in ["air", "path"] and f.type != "vulture":
		say(["kill1", "kill2", "kill3"].pick_random() if data.wing else "kill2")
	match f.kind:
		"air", "drone":
			f.dying = randf_range(0.4, 2.6) if randf() < 0.75 else 0.02
			f.spin_way = [-1.0, 1.0].pick_random()
			if f.type == "vulture":
				f.dying = 4.0
		"path": f.dying = 7.0
		"sea": f.dying = 9.0 if f.type != "gunboat" else 4.0
		"boss": f.dying = 12.0
		_: f.dying = 0.0
	if f.kind == "bot":
		machines.falls(f)
		drop(f)
		return
	if f.t.has("chain"):                              # fuel: it takes its neighbours along
		var here := f.position
		var hot: float = f.t.chain
		var tw := create_tween()
		tw.tween_interval(randf_range(0.18, 0.5))
		tw.tween_callback(func() -> void: strike.blast(here, hot, hot, f.t.get("spread", 80.0)))
	if f.kind == "site":
		strike.wreck(f)
		if f.type in ["turbines", "grid"]:
			strike.power_cut()
	elif f.kind == "part":
		for i in 5:
			fx.boom(f.position + Fx.anywhere() * f.box.size.length() * 0.2, float(f.t.boom) * 0.5)
		drop(f)
	else:
		falling.append(f)
	if f.type == "lev_core":
		_break_boss()
	elif f.type == "lev_engine":
		f.hull_part.speed *= 0.8
		slowmo = 0.5
		if count("lev_engine") == 0:
			for c in foes:
				if c.type == "lev_core":
					c.shut = false
	elif hostiles() == 0 and f.kind != "drone":
		slowmo = 0.8


func _break_boss() -> void:
	for p in foes.duplicate():
		if p.kind == "part":
			fx.boom(p.position, 18.0)
			drop(p)
	boss.dying = 11.0
	foes.erase(boss)
	falling.append(boss)
	slowmo = 1.2
	world.flash = 1.0


## Our own shells on the people we are here for.
func friendly_fire(q: Town.Block, dmg: float) -> void:
	if state != "fly" or dmg < 8.0:
		return
	if not used.has("own"):
		used["own"] = true
		say("own" if q.kind == "c_stadium" else "own2")
	if clock - own_t > 1.0:
		say_feed("CEASE FIRE! THAT IS THE SHELTER" if q.kind == "c_stadium" else "CEASE FIRE! THOSE ARE OURS", Pix.RED)
	own_t = clock
	hurt = maxf(hurt, 0.4)
	score = maxi(score - int(dmg), 0)
	if q.hp < dmg:
		used["ownlost"] = true


func shelter_gone() -> void:
	if guard:
		if town.shelter.kind != "c_stadium":
			lose("lostp")
		else:
			lose("losts" if not used.has("ownlost") else "losto")


func hit_me(dmg: float, from: Vector3, crash := false, by := "crash") -> void:
	if state != "fly" or safe > 0.0 or ship.struck(dmg):
		return
	if not crash:
		dmg *= 0.8                                    # it takes a little more than it used to
	hurt_by[by] = float(hurt_by.get(by, 0.0)) + dmg
	hull -= dmg
	player.blink = 1.0
	player.soot(clampf(1.0 - hull / float(plane.hull), 0.0, 1.0) * 0.8)
	if player.bare:                                   # holes in one wing: it pulls to that side a little
		player.lopsided = clampf(player.lopsided + randf_range(-1.0, 1.0) * dmg / float(plane.hull) * 0.9, -1.0, 1.0)
	hurt = minf(hurt + 0.12 + dmg / 45.0, 1.0)
	hurt_from = from
	shake = maxf(shake, 0.35 + dmg / 60.0)
	Snd.play("hurt" if not crash else "crash", -2.0, randf_range(0.9, 1.1))
	Snd.rumble(0.5, 1.0, 0.18 + dmg * 0.006)
	fx.sparks(player.position, 5, 50.0, player.vel)
	if not crash and hull > 0.0 and not beach.post.on():
		wounds.hit(dmg, from)
		if state != "fly":
			return
	if hull <= 0.0 and beach.post.on():
		beach.post.gone()
	elif hull <= 0.0:
		if kit.deep():                                # nobody gets out down there
			_smash(player.position, true, "the sea")
		else:
			_go_down()
	elif hull < plane.hull * 0.35 and not used.has("low") and data.get("wing", false):
		used["low"] = true
		say("low")


# ---------------------------------------------------------------- down, and up again

func _go_down() -> void:
	if player.rocket:                                 # up there nobody gets out
		_smash(player.position, false, "came apart")
		return
	hull = 0.0
	jets -= 1
	lost_jets += 1
	state = "eject"
	state_t = 0.0
	chain = 0
	mark = null
	lock = 0.0
	radio.clear()
	fx.boom(player.position, 13.0, player.vel * 0.4)
	Snd.play("boom2", 0.0)
	Snd.play("eject", 0.0)
	Snd.rumble(1.0, 1.0, 0.7)
	shake = 1.0
	# the old jet falls away as wreckage
	var old := Foe.new()
	add_child(old)
	old.set_up("bishop", 0.0)
	old.redress(plane)
	old.soot(1.0)
	if wounds.on and player.torn:
		Wounds.dress(old.mats, wounds._cuts())
	old.side = 0
	old.position = player.position
	old.frame = player.frame
	old.att = player.att
	old.speed = player.speed
	old.vel = player.vel
	old.dying = 3.0
	falling.append(old)
	player.visible = false
	for a: Array in player.trail_a:
		a.clear()
	seat = Node3D.new()
	add_child(seat)
	seat.add_child(Models.make("seat", 1.5))
	var man := Models.make("pilot", 1.5)
	man.name = "man"
	seat.add_child(man)
	chute = Models.make("chute", 1.5)
	chute.visible = false
	seat.add_child(chute)
	seat.position = player.position + Vector3.UP * 5.0
	pick_dir = Vector3(player.ahead().x, 0, player.ahead().z).normalized()
	if pick_dir.length() < 0.5:
		pick_dir = Vector3.FORWARD
	seat_vel = pick_dir * 55.0 + Vector3.UP * 95.0
	for m in rockets:
		if m.target == player:
			m.lost = true
	if jets > 0:
		say("eject3" if jets == 1 else ("eject2" if data.wing and randf() < 0.5 else "eject1"))


func _eject(dt: float) -> void:
	seat_vel = seat_vel.lerp(Vector3(pick_dir.x * 14.0, 6.0, pick_dir.z * 14.0), 1.0 - exp(-1.1 * dt))
	seat.position += seat_vel * dt
	seat.basis = Basis.looking_at(pick_dir, Vector3.UP) * Basis(Vector3.RIGHT, state_t * 1.6)
	if state_t < 1.0:
		for i in 2:
			fx.puff(seat.position - seat_vel * dt * i * 0.5 + Vector3.DOWN * 2.0, seat_vel * 0.05, 1.3, 4.2, 1.6, Color(0.96, 0.96, 0.98), 0, 0.5, 1.0)
		fx.puff(seat.position + Vector3.DOWN * 3.0, seat_vel * 0.8, 2.0, 1.0, 0.09, Color.WHITE, 1)
	if state_t > 1.75:
		state = "chute"
		state_t = 0.0
		seat.basis = Basis.looking_at(pick_dir, Vector3.UP)
		chute.visible = true
		chute.scale = Vector3(0.2, 1.2, 0.2) * 1.5
		seat.get_child(0).visible = false
		Snd.play("chute", 0.0)
		# somewhere the new jet can fly in level
		var low := World.floor_y(seat.position.x, seat.position.z)
		if seat.position.y < low + 170.0:
			seat_vel = Vector3.UP * minf((low + 170.0 - seat.position.y) * 0.35, 40.0)
		else:
			seat_vel = Vector3.ZERO
		var best := -1e9
		for i in 12:
			var d := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 12.0)
			var room := 1e9
			for k in range(-6, 10):
				var q := seat.position + d * k * 90.0
				room = minf(room, seat.position.y - World.floor_y(q.x, q.z))
			room += d.dot(pick_dir) * 30.0
			if room > best:
				best = room
				pick_dir = d


func _chute(dt: float) -> void:
	chute.scale = chute.scale.lerp(Vector3.ONE * 1.5, 1.0 - exp(-7.0 * dt))
	seat_vel = seat_vel.lerp(Vector3(2.0, -7.0, 1.0), 1.0 - exp(-0.8 * dt))
	seat.position += seat_vel * dt
	seat.rotation.z = sin(state_t * 1.7) * 0.13
	var quick: bool = pad.fire or pad.rocket or pad.roll
	if state_t > (3.4 if not quick else 1.0) and not ship.away:
		if jets <= 0:
			lose("lost")
			return
		state = "pickup"
		state_t = 0.0
		player.visible = true
		player.speed = minf(165.0, float(plane.top) * 0.95)
		player.face(pick_dir)
		player.spin = 0.0
		player.steer = Vector2.ZERO
		player.gear_out = false
		player.gear = 0.0
		_like_new()


func _pickup(dt: float) -> void:
	const T := 2.3
	player.by_lever = false
	player.push = 1.0
	var k := state_t / T
	var drop_k := clampf((state_t - (T - 0.75)) / 0.75, 0.0, 1.0)
	seat.position += Vector3(2.0, -7.0, 1.0) * dt * (1.0 - drop_k)
	var meet := seat.position + Vector3.DOWN * 11.0
	var v := minf(165.0, float(plane.top) * 0.95)
	player.position = meet - pick_dir * v * (T - state_t) + Vector3.DOWN * 34.0 * pow(1.0 - minf(k, 1.0), 2.0)
	player.vel = pick_dir * v
	player.boost = k < 0.7 and player.burner
	if drop_k > 0.0:                                  # out of the straps and into the seat
		var man := seat.get_node("man") as Node3D
		man.position.y = -9.0 * drop_k * drop_k
		chute.position.y += 9.0 * dt
		chute.scale = chute.scale.lerp(Vector3(0.7, 1.7, 0.7), 1.0 - exp(-3.0 * dt))
	if state_t >= T:
		player.speed = v
		player.face(pick_dir)
		hands.fresh_in_the_air()
		state = "fly"
		state_t = 10.0
		safe = 3.2
		a_lag = player.frame
		b_lag = player.frame
		view_was = "pickup"
		view_t = 0.0
		Snd.play("clunk", 2.0)
		Snd.rumble(0.7, 0.3, 0.25)
		say_feed("NEW JET  %d LEFT" % (jets - 1) if jets > 1 else "LAST JET", Pix.BLUE if jets > 1 else Pix.RED)
		var man := seat.get_node("man") as Node3D
		man.visible = false
		var s := seat
		var tw := create_tween()
		tw.tween_property(s, "position:y", s.position.y - 60.0, 4.0)
		tw.tween_callback(s.queue_free)
		seat = null
		xplane.again()


func _drift(dt: float) -> void:
	if ship.ended(dt):
		return
	if in_pieces:
		_crashed(dt)
	elif is_instance_valid(seat):
		seat_vel = seat_vel.lerp(Vector3(2.0, -7.0, 1.0), 1.0 - exp(-0.8 * dt))
		seat.position += seat_vel * dt
		seat.position.y = maxf(seat.position.y, World.floor_y(seat.position.x, seat.position.z) + 6.0)
	else:
		_cruise(dt)
	if state_t > 6.0 and state_t - dt <= 6.0:
		over.emit(result(data.has("isle") and beach.reached()))


func _cruise(dt: float) -> void:
	if ship.ended(dt) or plane.has("ship"):           # (in the hangar she lies on the water)
		return
	player.by_lever = false
	player.notch = 0
	if beach and beach.post.gun:                      # we won at one of the guns
		if state == "won" and state_t > 5.0 and state_t - dt <= 5.0:
			over.emit(result(true))
		return
	if player.wheels:                                 # we won standing on the runway
		player.auto = true
		player.want = Vector2.ZERO
		player.push = 0.0
		player.brake = true
		player.fly(dt)
		if state == "won" and state_t > 4.0 and state_t - dt <= 4.0:
			over.emit(result(true))
		return
	var up := -player.ahead().y * 1.4
	var low := World.floor_y(player.position.x + player.vel.x * 3.0, player.position.z + player.vel.z * 3.0)
	if player.position.y < low + 190.0:
		up += 0.5
	elif player.position.y > 760.0:
		up -= 0.25
	player.auto = true
	if state == "won" and town.roofs > 0.0:           # not into a tower
		var top := 0.0
		for i in 9:
			top = maxf(top, town.roof_at(player.position.x + player.vel.x * i * 0.6, player.position.z + player.vel.z * i * 0.6, 14.0))
		if player.position.y < top + 60.0:
			up += 0.8
	player.want = Vector2(sin(state_t * 0.31) * (0.16 if not showing else 0.012), clampf(up, -0.3, 0.7))
	player.push = 1.0 if state == "won" and state_t < 2.5 else 0.0
	player.brake = false
	if player.rocket and state == "demo":             # behind the hangar's screen it needs no fuel
		player.glide(dt)
		return
	if player.hover > 0.1:                            # we won standing still in the air: stay there
		player.want = Vector2.ZERO
		player.push = 0.0
	if not kit.flies(dt):
		player.fly(dt)
	if state == "won" and state_t > 5.0 and state_t - dt <= 5.0:
		over.emit(result(true))


func win() -> void:
	if state == "won" or state == "lost":
		return
	state = "won"
	state_t = 0.0
	banner = "SORTIE COMPLETE" if not data.has("isle") else beach.outcome()
	banner_t = 5.0
	Snd.sting("win")


func lose(why: String) -> void:
	if state == "won" or state == "lost":
		return
	state = "lost"
	state_t = 0.0
	radio.clear()
	say(why)
	banner = "SORTIE FAILED" if sortie >= 0 else "SHOT DOWN"
	if data.has("isle") and (beach.reached() or beach.rocket() and beach.up_there()):      # the last jet, but the day is won all the same
		banner = beach.outcome()
	banner_t = 6.0
	Snd.sting("lose")


func result(won: bool) -> Dictionary:
	var acc := float(landed) / maxf(fired, 1.0)
	var par: float = data.get("par", 0)
	var g := 100.0 - 16.0 * lost_jets - clampf((clock - par) / maxf(par, 1.0), 0.0, 1.0) * 30.0 - 8.0 * base_hits + (6.0 if acc > 0.35 else 0.0) - (1.0 - clampf(hull / float(plane.hull), 0.0, 1.0)) * 8.0
	if landed_ok:
		g += 5.0
	g -= trident.faults() if trident.has() else kit.faults()
	if ship.on:
		g = ship.grade()
	var out := {"won": won, "grade": Sorties.grade(g) if won else "-", "sortie": sortie, "score": score, "time": clock, "kills": kills, "accuracy": acc, "jets_lost": lost_jets, "wave": wave}
	out.merge({"razed": razed, "broken": broken, "damage": damage, "bombs_out": bombs_out, "bombs_in": bombs_in})
	out.merge({"waves": siege.beaten if siege else 0, "tons": town.tons if town else 0.0, "wrecked": town.wrecked if town else {}})
	if data.has("isle"):
		out["isle"] = beach.report(won).merged(kit.report())
	out.rocket = [xplane.peak, xplane.fastest, xplane.hottest] if plane.has("rocket") else []
	out.ship = ship.tally() if ship.on else []
	out.booster = [trident.peak, trident.land_v, trident.land_off] if trident.has() else []
	kit.tally(out)
	return out


## Free fire: the bomb bay fills itself up again.
func _refill(dt: float) -> void:
	refill_t -= dt
	if not plenty or (plane.load as Dictionary).is_empty() or refill_t > 0.0 or bombs > 0 and int(load_now.get(kind, 0)) > 0:
		return
	refill_t = 2.5
	for k: String in load_now:
		load_now[k] = maxi(int(load_now[k]), int(ceilf(float(plane.load[k]) * 0.5)))
	say_feed("BOMBS RELOADED" if not pods.has() else "ROCKETS RELOADED", Pix.GREEN)


func bombs_away(f: Foe) -> void:
	if f.fled:                                        # it has dropped them already
		return
	if sortie < 0:                                    # nothing to defend in Endless: they circle for another pass
		f.goal = player.position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 2200.0
		f.goal.y = 520.0
		return
	f.fled = true
	var isle := data.has("isle")
	if raiders.on:
		raiders.dropped(f)
	if isle and is_instance_valid(f.prey) and (f.prey as Foe).kind == "site":
		beach.bombed(f.prey as Foe)
		return
	base_hits += 1
	for i in 6:
		var at := field + Vector3(randf_range(-40, 130), 3, randf_range(-300, 300))
		var tw := create_tween()
		tw.tween_interval(0.25 * i + 1.0)
		tw.tween_callback(func() -> void:
			fx.boom(at, 26.0)
			bang(at, 1.0))
	if raiders.on:                                    # (what it has cost the rules say afterwards)
		return
	var most := 3 if not isle else beach.bombs_it_takes()
	say_feed("RUNWAY HIT  %d OF %d" % [base_hits, most] if base_hits <= (most if isle else 2) else "RUNWAY HIT", Pix.RED)
	if isle:                                          # (the war goes on without it: Beach.report)
		return
	if base_hits >= 3:
		lose("lostb")
	elif base_hits == 1:
		say("3d")


# ---------------------------------------------------------------- the story

func _run_steps(dt: float) -> void:
	if state in ["demo", "won", "lost"]:
		return
	step_t += dt
	step_dt = dt
	if sortie < 0:
		_endless()
		return
	for guard in 12:
		if step_i >= steps.size() or not _step(steps[step_i]):
			return
		step_i += 1
		step_t = 0.0


## Does one step. True = go on to the next.
func _step(s: Dictionary) -> bool:
	if s.has("foes"):
		spawn_group(s)
	elif s.has("goal"):
		goal_text = s.goal
		goal_of = ""
		goal_spare = 0
	elif s.has("say"):
		say(data.hello if s.say == "hello" else s.say)
	elif s.has("hint"):
		if used.has(s.hint) and s.hint != "view":
			return true
		hint = s.hint
		hint_t = 9.0
	elif s.has("heal"):
		heal(s.heal)
	elif s.has("ferry"):
		var d := Vector3(player.ahead().x, 0, player.ahead().z).normalized()
		ferry = spawn("ferry", player.position + d * 420.0 + Vector3(0, 30, 0), d)
		ferry.side = 0
		ferry.goal = player.position + d * 60000.0 + Vector3(0, 60, 0)
		ferry.position.y = maxf(ferry.position.y, 640.0)
		ferry.goal.y = ferry.position.y
	elif s.has("boss"):
		raise_boss()
	elif s.has("targets"):
		strike.build(s)
	elif s.has("x") or s.has("k"):
		return xplane.step(s) if s.has("x") else kit.step(s)
	elif s.has("t") or s.has("s"):
		return trident.step(s) if s.has("t") else ship.step(s)
	elif s.keys()[0] in WAR_STEPS:
		return _war_step(s)
	elif s.keys()[0] in ISLE_STEPS:
		return beach.step(s)
	elif s.has("scramble"):                           # their fighters take off, one after another, until the runway is cut
		strike.launch = {"type": s.scramble, "most": s.most if not data.has("gusts") else maxi(int(s.most) / 2, 1), "every": s.every if not data.has("gusts") else float(s.every) * 1.6, "t": s.get("first", 6.0), "spare": s.spare, "at": s.at}
	elif s.has("timer"):
		strike.clock_left = s.timer
		strike.clock_of = s.of
	elif s.has("land"):
		if data.has("isle") and (data.isle.nowhere and (not beach.taken or beach.no_strip()) or data.home == data.near and beach.no_strip()):      # there is nothing left to land on
			return true
		if not landing:
			landing = true
			landed_ok = false
			goal_text = "LAND AT %s" % Sorties.home_name(home_at)
			goal_of = "home"
			hint = "gear"
			hint_t = 12.0
			service = 0.0
			choice.release(false)                     # (whatever he hunted, it is over now)
		if state != "fly":
			return false
		var d := Vector2(player.position.x - field.x, player.position.z - field.z).length()
		if d < 4200.0 and not used.has("land1") and not player.wheels:
			used["land1"] = true
			say("land1" if home_at == "field" else "land3")
		skip_t = skip_t + step_dt if pad.look and not strike.watching and not choice.takes_look() else 0.0
		if landed_ok:
			say("land2")
		if landed_ok or skip_t > 1.1:
			landing = false
			goal_of = ""
			return true
		return false
	elif s.has("flee"):
		for f in foes:
			if f.type == s.flee:
				f.fled = true
	elif s.has("wait"):
		return step_t > s.wait
	elif s.has("air"):
		if player.wheels:
			hint = ("boost" if player.speed < 52.0 else "pull") if not (player.rotor or player.pods) else "lift"
			hint_t = 1.0
		return state == "fly" and not player.wheels and player.air_t > 2.6
	elif s.has("near"):
		for f in foes:
			if f.side == 1 and f.alive() and f.position.distance_to(player.position) < s.near:
				return true
		return false
	elif s.has("half"):
		goal_of = s.half
		for f in foes:
			if f.type == s.half and f.alive():
				return f.hp <= f.full * float(s.at)
		return true
	elif s.has("clear"):
		goal_of = s.get("of", "")
		goal_spare = s.get("spare", 0)
		if s.has("near"):                             # ... or simply getting there
			for f in foes:
				if f.meant(goal_of) and f.position.distance_to(player.position) < float(s.near):
					return true
		return (count(goal_of) if goal_of != "" else hostiles()) - goal_spare <= int(s.clear) and state == "fly"
	elif s.has("win"):
		if state != "fly" or not radio.is_empty() or not saying.is_empty():
			return false
		if strike.watching and strike.hit_age < 9.0:  # let him look at it first
			return false
		win()
	return true


## The steps that only the war has.
func _war_step(s: Dictionary) -> bool:
	if s.has("town"):                               # a whole town, streets and all ("here": the one this sortie is about)
		town.raise_city(place_of(data.near if s.town == "here" else s.town), data.near if s.town == "here" else s.town)
	elif s.has("siege"):                              # waves without end: the player says when it is over
		if not siege.on and state != "won":
			siege.start(town.centre)
		return false
	elif s.has("dark"):                               # these have lost their radar
		for f in foes:
			if f.type == s.dark:
				f.dark = true
		say_feed("THEIR LAUNCHERS ARE BLIND", Pix.GREEN)
	elif s.has("flood"):                              # wait until the water has come so far
		return flood != null and flood.share() >= float(s.flood)
	elif s.has("hives"):
		machines.land_hives(s)
	elif s.has("bots"):
		machines.send(s)
	elif s.has("convoy"):
		machines.convoy(s)
	elif s.has("shelter"):                            # people are in there: it must not fall. (Not in a town: what it is, and where)
		guard = true
		if s.shelter is String:
			town.raise([[s.shelter, s.at[0], s.at[1], 0.0]], middle)
		town.guard_shelter()
	elif s.has("empty"):                              # everything has been dropped already
		for k: String in load_now:
			load_now[k] = 0
		if arm == "bomb":
			arm = "missile"
	elif s.has("plenty"):
		plenty = true
	elif s.has("seat"):
		if s.seat in seats.all():
			seats.sit(s.seat)
	elif s.has("raze"):                               # so much of the city has to come down
		goal_of = "raze"
		goal_share = float(s.raze) * (0.3 if plane.has("gunship") or plane.has("rotors") else 1.0)      # (shells and rockets take a building apart piece by piece, bombs all at once)
		return town.share() >= goal_share and state == "fly"
	elif s.has("hold"):                               # stay alive, or keep somebody else alive, for so long
		if state == "fly" or state == "crash" or state == "eject" or state == "chute" or state == "pickup":
			hold_left = maxf(float(s.hold) - step_t, 0.0)
		if step_t > float(s.hold):
			hold_left = -1.0
			return true
		return false
	elif s.has("until"):                              # ... until these are gone, or the time is up
		goal_of = s.until
		hold_word = "MORE IN"
		hold_left = maxf(float(s.secs) - step_t, 0.0)
		if count(s.until) == 0 or step_t > float(s.secs):
			hold_left = -1.0
			return state == "fly"
		return false
	elif s.has("home"):                               # the way home: as far as this from the runway
		goal_of = "home"
		return Vector2(player.position.x - field.x, player.position.z - field.z).length() < float(s.home) and state == "fly"
	return true


func _endless() -> void:
	if hostiles() > 0 or state != "fly":
		step_t = 0.0
		return
	if step_t < (2.6 if wave > 0 else 1.0):
		return
	step_t = 0.0
	wave += 1
	if wave > 1:
		heal(25.0)
		if wave % 4 == 1 and jets < 3:
			jets += 1
			say_feed("SPARE JET", Pix.GREEN)
	if wave % 3 == 1 and wave > 1:                    # the day moves on
		var days := DAYS_ON.duplicate()
		days.erase(world.day)
		world.set_day(days.pick_random())
		world.flash = 0.5
	skill = clampf(0.12 + wave * 0.055, 0.0, 0.95)
	banner = "WAVE %d" % wave
	banner_t = 2.6
	goal_text = "SURVIVE"
	var budget := 2.0 + wave * 0.9
	var pick := {}
	var price := {"viper": 1.0, "hornet": 1.7, "bomber": 1.8, "vulture": 5.0}
	if wave % 5 == 0:
		pick["vulture"] = 1
		budget -= 4.0
	while budget >= 1.0:
		var can: Array[String] = ["viper", "viper"]
		if wave > 2 and budget >= 1.7:
			can.append("hornet")
		if wave > 3 and budget >= 1.8 and pick.get("bomber", 0) < 2:
			can.append("bomber")
		var c: String = can.pick_random()
		pick[c] = pick.get(c, 0) + 1
		budget -= price[c]
	for type: String in pick:
		spawn_group({"foes": {type: pick[type]}, "side": ["front", "around", "front", "behind"].pick_random(), "far": randf_range(1900, 2500), "to": "field"} if type == "bomber"
			else {"foes": {type: pick[type]}, "side": ["front", "around"].pick_random(), "far": randf_range(1900, 2400)})
	if wave > 1:
		say(["end1", "end2", "end3"].pick_random())


# ---------------------------------------------------------------- the cameras

func rig(which: String) -> Array:
	## Where a camera would be right now: [place, basis, field of view].
	var p := player.position
	if trident.has() and state in ["fly", "won"]:
		return trident.rig()
	if ship.aboard():
		return ship.rig()
	var its := kit.rig(which)
	if not its.is_empty():
		return its
	match which:
		"cockpit":
			var b := player.pose()
			return [p + b * (plane.eye as Vector3) * float(plane.size), b * head_turn(), (66.0 + clampf((player.speed - 200.0) * 0.02, 0.0, 6.0)) * lerpf(1.0, 0.45, aim.zoom)]
		"sight":
			return strike.sight_rig()
		"seat":
			return seats.rig()
		"top":
			var lead_off := Vector3(player.vel.x, 0, player.vel.z) * 0.42
			return [p + Vector3(0, 380, 0) + lead_off, Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), 50.0]
		"pickup", "chute":
			var c: Vector3 = seat.position if is_instance_valid(seat) else p
			var side := pick_dir.rotated(Vector3.UP, 0.62 + orbit)
			var q := c + side * 42.0 + Vector3.UP * 13.0
			return [q, Basis.looking_at(c + Vector3.UP * 2.0 - q, Vector3.UP), 60.0]
		"eject":
			var q := seat.position - pick_dir * 62.0 + Vector3.UP * (9.0 - state_t * 6.0)
			return [q, Basis.looking_at(seat.position - q + Vector3.DOWN * 9.0, Vector3.UP), 64.0]
		"hangar":
			return table_cam.rig(self)
		"title":
			var a := orbit * 0.11 + 0.5
			var q := p + Vector3(cos(a) * 46.0, 9.0 + 7.0 * sin(orbit * 0.17), sin(a) * 46.0)
			return [q, Basis.looking_at(p + player.ahead() * 4.0 + Vector3.UP * 3.0 - q, Vector3.UP), 58.0]
		"won":
			var q := p - player.ahead() * 38.0 + Vector3(cos(orbit * 0.3), 0.32, sin(orbit * 0.3)) * 34.0
			return [q, Basis.looking_at(p - q, Vector3.UP), 60.0]
		"crash":
			var a := orbit * 0.16
			var q := wreck + (wreck_way.rotated(Vector3.UP, 2.5 + a) * (74.0 + minf(state_t, 6.0) * 7.0)) + Vector3.UP * (24.0 + minf(state_t, 6.0) * 5.0)
			q.y = maxf(q.y, World.solid_y(q.x, q.z) + 9.0)
			return [q, Basis.looking_at(wreck + Vector3.UP * 12.0 - q, Vector3.UP), 60.0]
	var back := 41.0 + 10.0 * player.thrust + 6.0 * smoothstep(0.9, 1.1, player.mach)
	var far_k: float = float(plane.get("look", plane.nose)) / 9.6
	var turn := Basis(Vector3.UP, -head.x * 1.15) * Basis(Vector3.RIGHT, clampf(head.y, -0.9, 0.9))      # look around the jet
	var over := over_k                                # with the bomb sight on, look over the plane at the ground
	var low := Basis(Vector3.RIGHT, -kit.dips())
	if choice.shown():
		return choice.rig()
	if Snd.aims() and state == "fly" and not player.wheels:                     # AIM: the camera looks at the circle, the jet turns in front of it
		var e := aim.eye.slerp(hop_eye, smoothstep(0.0, 1.0, hop_k)) * turn * Basis(Vector3.RIGHT, -0.13 * over)
		return [p + e * Vector3(0, (11.0 + 9.0 * over) * far_k, back * far_k), e * low, (60.0 + clampf((player.speed - 150.0) * 0.045, 0.0, 14.0) + (5.0 if player.boost else 0.0)) * lerpf(1.0, 0.40, aim.zoom)]
	var behind := a_lag if hop_k <= 0.0 else a_lag.slerp(hop_eye, smoothstep(0.0, 1.0, hop_k))
	var at := p + behind * (turn * Vector3(0, (11.5 + 11.0 * over) * far_k, back * far_k))
	turn = turn * Basis(Vector3.RIGHT, -0.20 * over)
	if pad.look and is_instance_valid(mark) and not strike.watching:          # keep both of us in the picture
		var to := (mark.position - p).normalized()
		var from := p - to * 46.0 + Vector3.UP * 14.0
		return [from, Basis.looking_at(mark.position - from, Vector3.UP if absf(to.y) < 0.95 else Vector3.BACK), 62.0]
	return [at, (b_lag if hop_k <= 0.0 else b_lag.slerp(hop_eye, smoothstep(0.0, 1.0, hop_k))) * turn * low, (60.0 + clampf((player.speed - 150.0) * 0.045, 0.0, 14.0) + (5.0 if player.boost else 0.0)) * lerpf(1.0, 0.42, aim.zoom)]


func head_turn() -> Basis:
	return Basis(Vector3.UP, -head.x) * Basis(Vector3.RIGHT, head.y)


## The pilot turns his head: with the right stick, or to the target while the look button is held.
func _look_around(dt: float) -> void:
	var s: Vector2 = pad.head if not spy.on else Vector2.ZERO
	looks_free = (looks_free + dt if s.length() > 0.25 or looks_free >= 0.12 else 0.0) if pad.look else 0.0
	var to := Vector2(s.x * 2.35, s.y * (1.25 if s.y > 0.0 else 0.75))
	if view == "cockpit" and aim.on() and not player.wheels and not pad.look:      # he looks at the circle
		var c := player.pose().inverse() * aim.dir()
		to = Vector2(clampf(atan2(c.x, -c.z), -2.2, 2.2), clampf(asin(clampf(c.y, -1.0, 1.0)), -0.35, 1.2))
	if pad.look and is_instance_valid(mark) and view == "cockpit" and not strike.watching:
		var l := player.pose().inverse() * (mark.position - cam.position).normalized()
		to = Vector2(clampf(atan2(l.x, -l.z), -2.6, 2.6), clampf(asin(clampf(l.y, -1, 1)), -0.6, 1.3))
	head = head.lerp(to, 1.0 - exp(-9.0 * dt))
	over_k = move_toward(over_k, 1.0 if arm == "bomb" and not player.wheels and state == "fly" else 0.0, dt * 1.6)
	sun_here = lerpf(sun_here, world.sun_at(player.position), 1.0 - exp(-8.0 * dt))


func _camera(dt: float) -> void:
	orbit += dt
	_look_around(dt)
	var body := player.frame if player.auto else player.att       # flown by hand, the camera banks along
	if player.rotor:                                  # (a helicopter nods and leans all the time: the camera stays level behind it)
		body = Basis.looking_at(Vector3(player.ahead().x, player.ahead().y * 0.3, player.ahead().z).normalized(), Vector3.UP)
	a_lag = a_lag.slerp(body, 1.0 - exp(-4.6 * dt)).orthonormalized()
	b_lag = b_lag.slerp(body, 1.0 - exp(-6.5 * dt)).orthonormalized()
	if player.rotor and player.rotor.own and state == "fly":
		a_lag = aim.behind(dt)
		b_lag = a_lag
	hop_k = move_toward(hop_k, 1.0 if hovers() else 0.0, dt / 0.85)
	if hop_k > 0.0:                                   # over to a helicopter's camera, and back
		hop_eye = aim.behind(dt)
	var which := view
	match state:
		"eject": which = "eject"
		"chute", "pickup": which = "chute"
		"crash": which = "crash"
		"lost": which = "crash" if in_pieces else ("chute" if is_instance_valid(seat) else "won")
		"won": which = "won"
		"demo": which = "hangar" if showing else "title"
		"fly": which = ("chase" if view in ["top", "sight"] and (player.wheels or kit.deep()) else view) if not seats.gunning() else "seat"
	var r := rig(which)
	view_t = minf(view_t + dt / 0.85, 1.0)
	var k := view_t
	if k < 1.0 and state == "fly" and (seats.gunning() or seats.since < 0.9):       # changing seats: a cut
		view_t = 1.0
		cam.fov = r[2]
	elif k < 1.0 and state == "fly":
		var was := rig(view_was if view_was != "sight" or not player.wheels else "chase")
		k = k * k * (3.0 - 2.0 * k)
		r = [(was[0] as Vector3).lerp(r[0], k), (was[1] as Basis).orthonormalized().slerp((r[1] as Basis).orthonormalized(), k), lerpf(was[2], r[2], k)]
	if state == "won" and state_t < 1.6:
		var was := rig(view)
		var e := smoothstep(0.0, 1.6, state_t)
		r = [(was[0] as Vector3).lerp(r[0], e), (was[1] as Basis).orthonormalized().slerp((r[1] as Basis).orthonormalized(), e), lerpf(was[2], r[2], e)]
	if strike.watching:
		r = strike.rig()
		if strike.watch_t < 0.1:                      # a cut, not a flight
			cam.fov = r[2]
	elif shell_eye().on:
		r = shell_eye().rig()
		if shell_eye().since < 0.1:
			cam.fov = r[2]
	elif spy.on:
		r = spy.rig()
		if spy.since < 0.1:
			cam.fov = r[2]
	var at: Vector3 = r[0]
	if kit.deep():                                    # under water with him, between the ground and the surface
		at = Trench.clear_of(at, 3.4)
		at.y = minf(at.y, -1.5)
	else:
		at.y = maxf(at.y, World.floor_y(at.x, at.z) + 4.0)
	if not seats.gunning() and state == "fly" and view == "chase":        # not through a house
		var wall := town.inside(at)
		if wall != null and wall.kind != "c_trees":
			at.y = maxf(at.y, wall.at.y + wall.tall + 3.0)
	var jolt := shake * shake * (0.30 if seats.at == "guns" else 1.0) * (0.5 / spy.power if spy.on else 1.0) * (beach.post.jolt() if not ship.on else ship.jolt())
	var b: Basis = r[1]
	b = b * Basis(Vector3.RIGHT, randf_range(-1, 1) * 0.026 * jolt) * Basis(Vector3.UP, randf_range(-1, 1) * 0.026 * jolt) * Basis(Vector3.BACK, randf_range(-1, 1) * 0.03 * jolt)
	cam.transform = Transform3D(b.orthonormalized(), at + Fx.anywhere() * jolt * 0.5)
	cam.fov = lerpf(cam.fov, r[2], 1.0 - exp(-6.0 * dt))
	world.view(cam.fov, tall_px, cam.position)
	world.under(cam.position)
	_see_from_inside(inside())
	mist = lerpf(mist, 1.0 if world.in_cloud(at + b * Vector3(0, 0, -6)) else 0.0, 1.0 - exp(-9.0 * dt))
